extends Node3D
## 범타듀밸리2: one island, and the rooms behind its doors.
class Body:
	var p := Vector2.ZERO
	var slip := Vector2.ZERO # where the body still is, seen from p
	var hop := {} # in the air: {t, from, to, y0, y1}
	var push := 0. # how long a ledge has been in the way
	var a := 0.
	var want := 0.
	var v := 0.
	var stride := 0. # how fast the ground really goes by: nothing before a wall
	var act := "idle"
	var lock := 0.
	var wait := 0.
	var reply := 0.
	var stuck := 0.
	var i := 0
	var step := 0
	var fig: Figure
	var goal = null
	var near := .12
	var then := ""
	var gt := 0.
	var post := "" # the room they keep, or nothing
	var home := 0. # which way they stand there
	var errand := {} # {to, way}: off the square for a while (town.gd)
const LAPS := [Vector2(5.2, 4.4), Vector2(6.6, -4), Vector2(1, -7.6), Vector2(-6, -5), Vector2(-6.6, 3), Vector2(-1, 7.4), Vector2(15, 0.5), Vector2(24, -0.8)]
var P := Body.new()
var G := Body.new()
var sky := Atmosphere.new()
var hud := Hud.new()
var cam := Camera3D.new()
var isle: Island
var season: Season
var area := ""
var c := {yaw = 0., tyaw = 0., pitch = .36, dist = 13.5, zoom = 13.5, x = 0., y = 1., z = 0., over = 1., talk = 0., fish = 0., show = 0., mirror = 0., lift = 0., near = 0., up = 0., free = 13.5, sky = 0., wide = false, d = 60., o = 1.}
var started := false
var talking := false
var hint_t := 0.
var toast_t := 0.
var slow := 0.
var auto := true
var sea := Fishing.new()
var bob := Node3D.new()
var prints := MultiMeshInstance3D.new()
var pi_ := 0
var say: Array = []
var after := Callable()
var full := ""
var typed := 0.
var laid := "" # the same words as they lie on the paper: hud.breaths
var drag := 0.
var held := false

func _ready() -> void:
	isle = Island.new()
	season = Season.new(self)
	Goods.isle = isle # the first friend already has an umbrella in hand
	Place.setup(isle.info)
	add_child(isle.root)
	var props := (load("res://people/me.scn") as PackedScene).instantiate()
	isle.dress(props, true)
	P.fig = Figure.friend("seungjun", props)
	var his := (load("res://people/me.scn") as PackedScene).instantiate()
	isle.dress(his, true)
	G.fig = Figure.friend("gabung", his)
	lift(G.fig)
	for q in G.fig.parts:
		G.fig.parts[q].visible = false
	add_child(P.fig.root)
	add_child(G.fig.root)
	P.p = Vector2(1.0, 5.4)
	P.a = .35
	P.want = .35
	G.p = Vector2(3.6, 4.6)
	G.a = -.6
	G.want = -.6
	G.wait = 3.
	add_child(sky)
	sky.setup(isle)
	add_child(hud)
	cart = Vector2(isle.info.marks.cart[0][0], isle.info.marks.cart[0][2])
	hud.signposts(isle.info.places)
	hud.travel.connect(func(at): go(Place.free_near(at)))
	cam.fov = 27
	cam.near = .5
	cam.far = 760
	cam.attributes = sky.cam_attr
	add_child(cam)
	_extras()
	hud.time_picked.connect(func(k): choose(k, ""))
	hud.weather_picked.connect(func(k): choose("", k))
	hud.did.connect(doing)
	hud.wide_toggled.connect(look_wide)
	hud.menu_called.connect(func(): call_menu())
	hud.title_called.connect(func(): nap.night(func(): title.open()))
	hud.quit_called.connect(func(): nap.night(bye))
	get_tree().auto_accept_quit = not kept()
	hud.keeps = kept()
	if kept():
		Prefs.open()
		get_window().content_scale_factor = Prefs.now.text
	for r in Prefs.ROWS:
		hud.mark(r[1], Prefs.now[r[1]])
	hud.quality_picked.connect(func(q): auto = false; quality(q))
	hud.talk_tapped.connect(func(): if not hud.picks.visible: next_line())
	hud.picked.connect(pick)
	choose("day", "clear", true)
	quality(0)
	tick(.016, true)
	if OS.has_feature("editor") and OS.get_cmdline_user_args().size() and OS.get_cmdline_user_args()[0].ends_with(".json"):
		add_child(load("res://probe.gd").new())

## The other friends stand about the plaza until they can really come online.
var crowd: Array = []
const SPOTS := [["dowon", "도원", 3.2, 6.8, -2.6, "idle"], ["gangjae", "강재", -3.4, 6.2, 2.5, "dance"], ["minseo", "민서", -5.2, 2.2, 1.6, "idle"], ["minjae", "민재", 5.6, -1.6, -1.9, "idle"], ["jaemin", "유하", -4.4, 7.2, 2.2, "wave"], ["hohyeon", "호현", 2.0, 8.0, 3.0, "idle"], ["yuchan", "유찬", 6.4, 2.6, -1.4, "idle"], ["chaerin", "채린", -1.2, 8.6, 2.9, "idle"]]
## Villagers, each in front of their own door (cast.gd). 나루 and 단추 only visit: guests.gd.
var VILLAGERS: Array:
	get:
		return Cast.spots()

## A lantern goes up in the right hand after dark.
func lift(f: Figure) -> void:
	f.hold_right = true
	f.hold_pose = Vector3(-1.15, 0, -.3)
	f.hold_fore = -.75

func gather() -> void:
	for s_ in ([] if kept() else SPOTS) + VILLAGERS: # friends are in the village only while they are playing; tests and photographs have stand-ins
		var s: Array = s_.duplicate()
		if not Figure.known(s[0]): # somebody whose body is still to come
			hud.NAMES_[s[0]] = s[1]
			continue
		var room := Shop.home_of(s[0])
		if room: # behind their own counter, not on the doorstep
			s[2] = room[0]
			s[3] = room[1]
			s[4] = room[2]
		var props := (load("res://people/me.scn") as PackedScene).instantiate()
		isle.dress(props, true)
		var f := Figure.friend(s[0], props)
		add_child(f.root)
		f.root.position = Vector3(s[2], Place.walk_y(s[2], s[3]), s[3])
		f.root.rotation.y = s[4]
		f.t = randf() * 9.
		if Figure.LANTERNS.has(s[0]):
			lift(f)
		for q in f.parts:
			f.parts[q].visible = false
		hud.NAMES_[s[0]] = s[1]
		crowd.append({who = s[0], fig = f, act = s[5], tag = hud.add_tag(s[1]), hi = 0., near = false, name = s[1], p = Vector2(s[2], s[3]), home = s[4]})
		if room.size() > 3: # on a seat of the room
			var seat: Array = JSON.parse_string(FileAccess.get_file_as_string("res://baked/rooms.json"))[Shop.inside_at(crowd[-1].p)].seats[room[3]]
			f.pose = "chair"
			f.seat = seat[3]
			f.root.position.y = seat[4]
			crowd[-1].act = "sit"
		else:
			if room:
				f.root.position.y += Shop.RUNG.get(s[0], 0.)
			Place.put_solid(s[0], [s[2], s[3], .3, 0., 0.])

## Who you are and what you wear. Taking a friend's place sends you to stand in for them.
const FRIENDS := ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]
const NAMES := {seungjun = "승준", dowon = "도원", gangjae = "강재", minseo = "민서", minjae = "민재", jaemin = "유하", hohyeon = "호현", yuchan = "유찬", chaerin = "채린"}
var me := own("seungjun")

func own(who: String) -> Dictionary:
	return {who = who, hair = who, dye = "", tips = "", brolly = "", cap = "", bag = "", head = who, glasses = who, top = who, bottom = who, shoes = who}

func become(who: String) -> void:
	if not who in FRIENDS or who == me.who:
		return
	for p in crowd:
		if p.who == who:
			p.who = me.who
			p.tag.text = NAMES[p.who]
			p.fig.dress(own(p.who))
	if story:
		story.stop()
	if snap:
		snap.forget()
	me = own(who)
	purse.who = who
	P.fig.dress(own(who))
	keep()
	if story:
		story.marks()
	if carry.main:
		carry.lay()
	if haul.main:
		haul.lay()
	if play.main:
		play.lay()

var purse := Purse.new()
var book := Book.new()

const WORN := ["top", "bottom", "shoes", "hair", "dye", "tips", "brolly", "glasses", "cap", "bag"] # what can change; the face stays
func put_on(what: Dictionary) -> void:
	var o := {}
	for k in WORN:
		if what.has(k):
			o[k] = what[k]
	if o.has("top"):
		o.sew = Stitch.on(purse.mine(), o.top) if me.who in purse.all else ""
	P.fig.dress(o)
## What can be seen of it: for the others, over the line.
func worn() -> Dictionary:
	var o := {}
	for k in WORN:
		o[k] = me[k]
	o.sew = Stitch.on(purse.mine(), me.top) if me.who in purse.all else ""
	return o

var spin := 0.
var change := Callable()
var turned := 0 # before the mirror: front, side, back
## What is yours, at once, without waiting for the turn: what was chosen is on, and what was only tried on is off.
func as_is() -> void:
	change = Callable()
	put_on(me)
## A turn before the mirror; the clothes change while your back is to it.
func twirl(then: Callable) -> void:
	if change.is_valid():
		change.call()
	change = then
	spin = 1.
func _spin(dt: float) -> void:
	if spin <= 0.:
		return
	spin = maxf(0., spin - dt / .5)
	if spin < .5 and change.is_valid():
		change.call()
		change = Callable()

func kept() -> bool: # photographs and tests leave no trace
	# A game that was handed out always keeps what is done in it, whatever stands behind its name: an updater or a link may add a word of its own.
	return DisplayServer.get_name() != "headless" and (OS.get_cmdline_user_args().is_empty() or not OS.has_feature("editor"))
func book_at() -> String: # where the island's book lies on this computer
	return "user://island.json"
var grumbled := false
func keep() -> bool: # false: it could not be written down
	hud.tags[0].text = NAMES[me.who]
	if stamps: # a stamp is written down with the thing it is for, never before or after
		stamps.look()
	if not kept():
		return true
	if purse.shut:
		return false
	purse.me = me
	if net and net.page:
		net.page.changed()
	if purse.save(book_at()):
		grumbled = false
		return true
	if not grumbled:
		grumbled = true
		toast("기록을 적지 못했어요. 컴퓨터에 빈자리가 있는지 봐 주세요")
	return false

## Opens the book. If it cannot be read, nothing is written until the first page has asked what to do.
func recall() -> void:
	if not kept():
		keep()
		return
	purse.shut = "reading"
	var was := purse.open(book_at())
	if was == "ok":
		Shelf.daily(book_at())
	var d := purse.me
	if d.is_empty(): # older books had this on a leaf of its own
		d = _old_leaf()
		purse.been = purse.been or FileAccess.file_exists(book_at().get_base_dir().path_join("been.txt"))
	if was in ["broken", "newer"]:
		var r := RegEx.create_from_string("\"me\":\\{[^}]*\"who\":\"(\\w+)\"")
		var m := r.search(FileAccess.get_file_as_string(book_at())) if FileAccess.file_exists(book_at()) else null
		d = {who = m.get_string(1)} if m else Shelf.before(book_at(), Purse.sound).page.get("me", d)
	if not d.get("who") in FRIENDS:
		d = {who = purse.only()}
	known = d.who in FRIENDS
	if known:
		become(d.who)
		me = own(d.who)
		if was == "ok":
			for k in WORN:
				if d.get(k) is String and purse.has(k, d[k]):
					me[k] = d[k]
			_hung(d)
		put_on(me)
	else:
		purse.been = false
	purse.shut = was if was in ["broken", "newer"] else ""
	hud.tags[0].text = NAMES[me.who]
## What they had on that this game cannot make (it comes from a newer one): what hangs in its place is worn, and when it is known again and still theirs, it is put back on — unless they have changed meanwhile.
func _hung(d: Dictionary) -> void:
	var l := {}
	for k in WORN:
		var q = d.hung.get(k) if d.get("hung") is Dictionary else null
		if q is Array and q.size() == 2 and q[0] is String and q[1] is String and me[k] == q[1]:
			if purse.has(k, q[0]):
				me[k] = q[0]
			else:
				l[k] = q
		if k in Purse.FIRST and d.get(k) is String and d[k].length() in range(1, 25) and not d[k] in FRIENDS and not Figure.rail().has(d[k]) or k in Trinket.NAMES and d.get(k) is String and d[k].length() in range(1, 25) and not Trinket.ok(k, d[k]):
			l[k] = [d[k], me[k]]
	if l:
		me.hung = l
var known := false # whose island this is, as far as the book tells
func _old_leaf() -> Dictionary:
	var p := book_at().get_base_dir().path_join("me.json")
	var j := JSON.new()
	return j.data if FileAccess.file_exists(p) and j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary else {}
func _bars_back() -> void: # nothing came of it: up again
	nap.rise()
	for b in hud.bars:
		b.visible = true
var going := false
var told_loose := false # the next time it shuts whatever happens
func ready_to_go() -> bool: # who you are here is not written down yet: that is worth one more word
	if net.loose and not net.again() and not told_loose:
		told_loose = true
		title.loose(true)
		return false
	return true
func bye() -> void: # everything is written down, here and, if it answers soon, on the island
	if going:
		return
	if not keep() and not purse.shut: # a book that is not written to at all has been spoken of at the first page
		nap.unsaved()
		return
	if not ready_to_go():
		return
	going = true
	var t0 := Time.get_ticks_msec()
	for i in 2:
		if net.page and net.key and net.page.owed and not net.page.clash and not net.page.busy:
			net.page.write()
		while net.page and net.page.busy and Time.get_ticks_msec() < t0 + 2500: # what is not answered by then is known by its name, and asked after next time
			if Time.get_ticks_msec() > t0 + 300:
				nap.waiting()
			await get_tree().process_frame
	the_end()
func the_end() -> void:
	get_tree().quit()
## The window's own cross, or Alt and F4: written down where you are and shut, without going to bed first. Nothing else you had asked for is left over.
func shut() -> void:
	if going or shutting:
		return
	shutting = true
	nap.drop()
	var t0 := Time.get_ticks_msec()
	while not shop.going.is_empty() and Time.get_ticks_msec() < t0 + 3000: # through the door first
		await get_tree().process_frame
	shutting = false
	await bye()
var shutting := false
func reread() -> void:
	purse.clear()
	recall()
	_lay_all()
func turn_back() -> void: # to the book before the last
	Shelf.turn_back(book_at())
	reread()
func to_day(p: String) -> void: # to how it was on another day
	Shelf.from_day(book_at(), p)
	reread()
func start_over() -> void: # a new book; what could not be read is laid aside. You are still who you were
	Shelf.aside(book_at())
	Shelf.aside(book_at() + ".bak")
	purse.clear()
	purse.been = known
	if known: # you do not arrive twice
		purse.mine().arrive = 3
	purse.shut = ""
	keep()
	_lay_all()
func _lay_all() -> void:
	carry.of = ""
	play.crack_of = ""
	carry.lay()
	haul.lay()
	play.lay()

## Takes the notebook out, or stands you before the mirror.
func open_book(mode: String) -> void:
	if ride.busy() and not talking:
		toast("H를 눌러 먼저 내려요")
		return
	if haul.busy():
		toast("두 손이 차 있어요")
		return
	if play.wet or not play.job.is_empty() or not play.dip.is_empty() or not P.hop.is_empty():
		return
	if sea.busy() or carry.busy() or talking and not mode in ["gift", "sell", "clothes", "goods", "brolly", "salon", "furniture", "house", "paint", "stitch", "photo"]:
		return
	begin()
	if book.visible:
		book.close()
		return
	if P.act != "idle":
		stop()
	P.goal = null
	hud.box.visible = false
	for b in hud.bars:
		b.visible = false
	hud.title.visible = false
	if talking and not mode in ["sell", "gift"]: # the shopkeeper looks on from beside you
		c.yaw = wrapf(atan2(mate.p.x - P.p.x, mate.p.y - P.p.y) + PI + .55, -PI, PI)
	turned = 0
	if purse.held(): # the one in your hands goes in first
		var k: String = purse.held().k
		if purse.pocket():
			hud.gain("%s 한 마리 · 가방에" % Fish.KINDS[k].name)
			keep()
		elif mode == "bag":
			toast("가방에 자리가 없어요. %s 한 마리는 아직 손에 있어요" % Fish.KINDS[k].name)
	book.open(mode)
func book_closed(mode: String, did: bool) -> void:
	hud.title.visible = true
	change = Callable()
	if carry.busy(): # it is on its way to them
		return
	if talking and mode == "gift":
		hud.box.visible = true
		choices()
		return
	if talking and did and not mode in ["salon", "stitch"] and not Book.ROOMS_.has(mode): # what was sold goes over the counter, and what was bought comes back
		var line: String = (Book.SAID.sold if mode == "sell" else Book.SAID.bought[mate.who]).pick_random()
		var told := still(func():
			hud.box.visible = true
			show_lines([line], func(): carry.drop(); choices()))
		come_near()
		if mode == "sell":
			carry.deal(sold, P.fig, mate.fig, "", still(func(): carry.deal("pouch", mate.fig, P.fig, "like", told)))
		else:
			carry.deal("parcel", mate.fig, P.fig, "like", told)
		return
	if talking:
		var l: Array = Book.SAID.sold if mode == "sell" and did else [] if mode == "sell" else Book.SAID["bought" if did else "left"].get(mate.who, [])
		hud.box.visible = true
		show_lines([l.pick_random()] if l else ["천천히 고르세요. 물건이 먼저 손님을 고르기도 하거든요."], choices)
		return
	for b in hud.bars:
		b.visible = true

## Something from your bag to the one you are talking to, and what they make of it.
var sold := "" # the last kind of thing that went over the counter
func give(i: int) -> void:
	var k: String = purse.take(i)
	if k == "":
		return
	come_near()
	kept_face = {love = "laugh", like = "laugh", hate = "angry"}.get(Goods.taste(mate.who, k), "")
	carry.deal(k, P.fig, mate.fig, Goods.taste(mate.who, k), still(func():
		hud.box.visible = true
		show_lines([Goods.thanks(mate.who, k, NAMES.get(me.who, ""))], func(): carry.drop(); choices())))
	bond.gave(mate.who, k)
	bite.owe(mate, k)
	book.close()
	hud.box.visible = false
	keep()
## What they say when it is in their hands, unless you have said goodbye by then.
var chat := 0
func still(then: Callable) -> Callable:
	var c_ := chat
	return func():
		if talking and chat == c_:
			then.call()
		else:
			carry.drop()
## Near enough for hands to meet.
func come_near() -> void:
	var d: Vector2 = P.p - mate.p
	var to: Vector2 = mate.p + d.normalized() * .98
	face(P, mate.p)
	if d.length() > .3 and Place.stand(to, .2):
		glide(to)

## Something from the bag, held up for whoever is near.
func hold_up(k: String, cm: float) -> void:
	book.close()
	P.act = "fish"
	sea.show_off(k, cm)

var carry := Carry.new()
var haul := Haul.new()
var play := Play.new()
var renew := Renew.new()
var feast: Feast
var shared: Shared
var hearth: Hearth
var eaves: Eaves
var meal: Meal
var hall: Hall
var welcome: Welcome
var parcel: Parcel
var album: Album
var snap: Snap
var frames: Frames
var paint: Paint
var knack: Knack # on trial, and off in every game that is handed out
var spring: Spring
var lights: Lights
var harvest: Harvest
var letters: Letters
var moments: Moments
var presents: Presents
var stamps: Stamps
var damp: Damp
var bite: Bite
var morrow: Morrow
var news: News
var trade: Trade
var tea := 0 # sips left in your cup
var sipped := true # this one has been drunk
var how := 1
var dawn := 0.
var shop := Shop.new()
var homes := Homes.new()
var nap := Nap.new()
var cards := CardTable.new()
var yut := YutTable.new()
var title := Title.new()
var net := Net.new()
var ride := Ride.new()
var bond: Bond
var ledger: Ledger # who lives here
var guests: Guests
var flock := Flock.new()
var story: Story
func _extras() -> void:
	shop.setup(self) # the rooms first: some live in them
	add_child(shop)
	gather()
	carry.setup(self)
	add_child(carry)
	book.main = self
	hud.root.add_child(book)
	haul.setup(self)
	homes.setup(self)
	add_child(cards)
	cards.setup(self)
	add_child(yut)
	yut.setup(self)
	add_child(nap)
	nap.setup(self)
	add_child(homes)
	add_child(haul)
	play.setup(self)
	add_child(play)
	recall()
	carry.lay()
	haul.lay()
	play.lay()
	add_child(renew)
	renew.setup(self)
	news = News.new(self)
	trade = Trade.new(self)
	shared = Shared.new(self)
	feast = Feast.new(self)
	knack = Knack.new(self)
	meal = Meal.new(self)
	hall = Hall.new(self)
	welcome = Welcome.new(self)
	parcel = Parcel.new(self)
	paint = Paint.new(self)
	parcel.changed.connect(func(): ParcelPage.heard(book))
	album = Album.new(self)
	snap = Snap.new(self)
	frames = Frames.new(self)
	album.changed.connect(func(): AlbumPage.heard(book))
	hearth = Hearth.new(self)
	eaves = Eaves.new(self)
	spring = Spring.new(self)
	lights = Lights.new(self)
	harvest = Harvest.new(self)
	letters = Letters.new(self)
	moments = Moments.new(self)
	presents = Presents.new(self)
	stamps = Stamps.new(self)
	damp = Damp.new(self)
	bite = Bite.new(self)
	morrow = Morrow.new(self)
	letters.changed.connect(func(): LetterPage.heard(book))
	add_child(net)
	net.setup(self)
	ledger = Ledger.new(self)
	ledger.recall()
	bond = Bond.new(self)
	_flag()
	add_child(flock)
	flock.setup(self)
	story = Story.new(self, flock)
	guests = Guests.new(self)
	guests.step(0., true)
	add_child(ride)
	ride.setup(self)
	hud.alone(net.url == "")
	hud.spoke.connect(net.say)
	net.chat.mount(net)
	title.setup(self)
	hud.root.add_child(title)

	# A stick float: a slim painted body, a thin tip with rings of colour that stands out of the water.
	for q in [[.034, .16, 0., "#e9d9b0"], [.0345, .034, .045, "#1f5c57"], [.007, .2, .15, "#fbf6e8"], [.0085, .035, .24, "#d8582c"], [.0085, .03, .175, "#e2b23c"], [.006, .1, -.12, "#4a3a2a"]]:
		var m := MeshInstance3D.new()
		var s: PrimitiveMesh
		if q[0] == .034:
			s = SphereMesh.new()
			s.radius = q[0]
			s.height = q[1]
		else:
			s = CylinderMesh.new()
			s.top_radius = q[0]
			s.bottom_radius = q[0]
			s.height = q[1]
		m.mesh = s
		m.position.y = q[2]
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(q[3])
		mt.roughness = .3
		m.material_override = mt
		bob.add_child(m)
	bob.visible = false
	add_child(bob)
	add_child(sea)
	sea.setup(self)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := CylinderMesh.new()
	cm.top_radius = .09
	cm.bottom_radius = .09
	cm.height = .004
	cm.radial_segments = 12
	mm.mesh = cm
	mm.instance_count = 240
	mm.visible_instance_count = 0
	prints.multimesh = mm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(.36, .43, .6, .55)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.roughness = 1.
	prints.material_override = fm
	prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prints.custom_aabb = AABB(Vector3(-20, -2, -16), Vector3(40, 4, 32))
	add_child(prints)

func choose(t: String, w: String, now := false) -> void:
	sky.choose(t, w, now)
	hud.mark("time", sky.time)
	hud.mark("weather", sky.weather)
func go(to: Vector2) -> void:
	ride.away()
	c.zoom = 13.5 if (to.x > Place.ROOMS_AT) != (P.p.x > Place.ROOMS_AT) else c.zoom
	haul.cancel()
	play.wet = false
	play.deep = false
	play.dip = {}
	P.act = "idle" if P.act == "swim" else P.act
	stop()
	P.hop = {} # no leap is finished somewhere else
	P.fig.hop = -1.
	P.p = to
	P.goal = null
	P.fig.root.position = Vector3(to.x, Place.walk_y(to.x, to.y), to.y)
	c.x = to.x
	c.z = to.y
	c.y = P.fig.root.position.y + 1.5
	c.wide = false

func quality(q: int) -> void:
	sky.set_quality(q)
	if shop.room: # and the room you are in, at once
		shop.room.fine(q)
	hud.mark("quality", q)
	for g in isle.tufts:
		g.multimesh.visible_instance_count = g.multimesh.instance_count / 2 if q == 2 else -1

func look_wide() -> void:
	begin()
	if not shop.inside() and not talking:
		c.wide = not c.wide
## Somebody on the map: where they are now, wherever they go, and where they live. With `only` it says whether there is anything to show.
var sought := ""
var sought_tags: Array = []
func look_at_map(who: String, only := false) -> bool:
	var q := story.nests.body(who) if who != "gabung" else {p = G.p}
	if q.is_empty():
		return false
	var away: bool = q.p.y < Guests.AWAY.y * .5
	if only:
		return not away or ledger.lives(who)
	book.close()
	sought = who
	if sought_tags.is_empty():
		sought_tags = [hud.add_tag("", true), hud.add_tag("", true)]
	var met := bond.met(who)
	sought_tags[0].text = hud.NAMES_.get(who, who) if met else "아직 모르는 이웃"
	sought_tags[1].text = sought_tags[0].text + "의 집" if met else "불 켜진 집"
	if not c.wide:
		look_wide()
	return true
## A house on the map: where its door is.
func look_at_door(id: String) -> void:
	look_at_map("beatrice") # the same two words over the island
	sought = "door:" + id
	sought_tags[0].visible = false
	sought_tags[1].text = Shop.SHOPS[id].name
func _sought(map: bool) -> void:
	if sought == "":
		return
	if not c.wide: # the map is folded: found, or not looked for any more
		sought = ""
		for l in sought_tags:
			l.visible = false
		return
	if sought.begins_with("door:"):
		var h: Array = shop.doors.filter(func(o): return "door:" + o.id == sought)
		if h:
			_name(sought_tags[1], map, Vector3(h[0].p.x, 8., h[0].p.y), true)
			sought_tags[1].modulate = Color.WHITE
		return
	var q := story.nests.body(sought) if sought != "gabung" else {p = G.p}
	_name(sought_tags[0], map and q.p.y > Guests.AWAY.y * .5, shop.on_map(q.p), true)
	sought_tags[0].modulate = Color.WHITE
	var d: Array = shop.doors.filter(func(o): return o.id == ("light" if sought == "gabung" else Days.node(sought, Nests.room_of(sought)).trim_prefix("door:")))
	var at: Vector3 = Vector3(d[0].p.x, 8., d[0].p.y) if d else Vector3.ZERO
	_name(sought_tags[1], map and not d.is_empty() and ledger.lives(sought) and not (sought != "gabung" and Shop.inside_at(q.p) == Nests.room_of(sought)) and at.distance_to(shop.on_map(q.p)) > 6., at, true)
	sought_tags[1].modulate = Color.WHITE
func call_menu() -> void:
	if not talking and not book.visible:
		hud.menu.visible = not hud.menu.visible
		hud.moods.visible = false
func begin() -> void:
	if not started:
		started = true
		Kst.lived = bond.last_day()
		hud.hint.visible = true
		hint_t = 6.
func toast(s: String) -> void:
	hud.toast.text = s
	hud.toast.visible = true
	toast_t = 2.6
func face(o: Body, p: Vector2) -> void:
	o.want = atan2(p.x - o.p.x, p.y - o.p.y)
func turn(o: Body, dt: float, k: float) -> void:
	o.a = lerp_angle(o.a, o.want, 1. - exp(-dt * k))

var bench: Array = []
var cart := Vector2.ZERO
func near_bench() -> Array:
	for b in isle.info.marks.bench:
		if P.p.distance_to(Vector2(b[0], b[2])) < 1.5:
			return b
	var best := []
	var reach := .95
	for b in isle.info.marks.get("perch", []): # the broad steps of the hall: [x, y, z, which way, how high]
		var d: float = P.p.distance_to(Vector2(b[0], b[2]))
		if d < reach:
			reach = d
			best = [b[0], b[1], b[2], b[3], 1., "", b[4]]
	return best

## Whoever stands close enough to talk to, 가붕 on his rounds or a villager at their door.
func neighbour(at := P.p, reach := 2.1) -> Dictionary:
	var o := {}
	for q in [{who = "gabung", name = "가붕", p = G.p, fig = G.fig}] + crowd:
		var d: float = at.distance_to(q.p)
		if Cast.has(q.who) and d < reach and not q.get("secret", false):
			reach = d
			o = q
	return o

func nearest() -> Array:
	if ride.busy():
		if not ride.on():
			return []
		var who := neighbour(P.p, 2.9)
		var door := shop.door_near(P.p, 2.)
		if door and not (who and who.p.distance_to(P.p) < door.p.distance_to(P.p)) and shop.open_now(door.id):
			return ["enter", "내려서 " + (story.nests.label(door.id) if Nests.HOST.has(door.id) else Shop.about(door.id).name + "에 들어가기")]
		return ["talk", Talk.with(who.name) + " 말하기"] if who else []
	if P.act == "fish":
		return sea.button()
	var o := play.offer()
	if o or play.wet or not play.job.is_empty() or not play.dip.is_empty():
		return o
	if not shop.going.is_empty():
		return []
	if haul.carrying():
		return ["put", "내려놓기   R 돌리기"]
	if P.act == "push":
		return ["stop", "손 떼기   R 돌리기"]
	if P.act == "sit" and story.running() and story.offer(): # they pick up the thread where you sit
		return story.offer()
	if P.act == "sit" and tea == 0 and hearth.offer(true):
		return hearth.offer(true)
	if P.act == "sit" and tea == 0 and meal.seated() and meal.offer():
		return meal.offer()
	if P.act in ["sit", "lean"]:
		return ["sip", "한 모금 마시기"] if tea > 0 and nap.step == "" else ["stop", "일어나기" if P.act == "sit" else "그만 기대기"]
	if P.act in ["pick", "haul"]:
		return []
	var tale := story.offer() if (not shop.inside() or story.running() or story.visit.stage) and not play.at_work() else []
	if tale:
		return tale
	if shop.inside():
		if shop.id == Meal.ROOM and (play.at_work() or meal.offer()): # the kitchen for everybody, and its table
			return play.offer_near() if play.at_work() else meal.offer()
		var in_ := shop.offer()
		return in_ if in_ else ["sip", "한 모금 마시기"] if tea > 0 else []
	if cards.soot > 0. and P.p.length() < 4.6 and play.job.is_empty():
		return ["wash", "분수에서 세수하기"]
	var n := neighbour()
	var way_in := shop.door_near(P.p)
	if way_in and n and way_in.p.distance_to(P.p) < n.p.distance_to(P.p) and Nests.room_of(n.who) != way_in.id: # no knocking while they stand beside you # right at the door, whoever stands beside it
		n = {}
	var left: String = story.days.town.at()
	if left and story.days.town.live(): # two of them stand at something and look round for a hand
		return story.days.town.offer()
	if left and n and story.days.town.helps(left) and story.days.town.props[left].p.distance_to(P.p) < n.p.distance_to(P.p): # what waits for your hand just this once
		return story.days.town.offer()
	var i: int = carry.near(P.p, .8 if n else 1.1)
	if i >= 0:
		return ["pick", Goods.about(carry.lying[i].get_meta("k")).name + " 줍기"]
	if n and not play.at_work():
		return ["talk", Talk.with(n.name) + " 말하기"]
	if way_in:
		return ["enter", story.nests.label(way_in.id) if Nests.HOST.has(way_in.id) else Shop.about(way_in.id).name + (("에 들어가기" + (" · " + trade.plate(way_in.id) if trade.plate(way_in.id) else "")) if shop.open_now(way_in.id) else "은 해가 지면 열려요" + ("" if Year.till(self, "dusk") < 0. else " · " + Year.long(Year.till(self, "dusk"))))]
	if parcel.now.swap and friend_near() == parcel.now.swap.with: # they have laid something out
		return ["friend", "%s 맞바꾸기" % Talk.with(NAMES[friend_near()])]
	var word := (feast.offer() if feast.offer() else spring.offer() if spring.offer() else lights.offer() if lights.offer() else harvest.offer() if harvest.offer() else letters.offer() if letters.offer() else meal.offer() if meal.offer() else morrow.offer() if morrow.offer() else story.days.town.offer() if story.days.town.offer() else news.offer()) if not play.at_work() else [] # after everybody and every door: something new never takes an old thing's place
	if word:
		return word
	o = play.offer_near()
	if o and o[0] != "net":
		return o
	if P.p.distance_to(mailbox()) < 1.5:
		return ["mail", "우체통 열기" + (" · 새 편지 %d통" % bond.unread() if bond.unread() else "")]
	var woolly := flock.near(P.p)
	if woolly:
		return ["pet", woolly.name + " 쓰다듬기"]
	var it := haul.near(P.p, P.a)
	if it:
		var k: Dictionary = Haul.KINDS[it.k]
		return ["push" if k.heavy else "lift", k.name + (" 밀기" if k.heavy else " 들기") + ("   X 앉기" if k.has("seat") else "")]
	if P.p.distance_to(cart) < 1.9:
		return ["eat", "붕어빵 먹기"]
	if tea < 4 and haul.stands.any(func(q): return P.p.distance_to(q) < 1.6):
		return ["tea", "유자차 한 잔 받기"]
	if tea > 0:
		return ["sip", "한 모금 마시기"]
	bench = near_bench()
	if bench:
		return ["sit", "계단에 걸터앉기" if bench.size() > 6 else "벤치에 앉기"]
	if o: # the net
		return o
	if friend_near():
		return ["friend", "%s 주고받기" % Talk.with(NAMES[friend_near()])]
	if Place.shore(P.p, P.a) != null:
		return ["fish", "낚시하기" + ("   Z 헤엄치기" if play.edge() != null else "")]
	if play.offer_last():
		return play.offer_last()
	if P.v < .4 and Place.lean_at(P.p, .6):
		return ["lean", "기대기"]
	return []

func friend_near() -> String:
	var w := ParcelPage.near(self) if parcel.heard else ""
	return w if w and net.mates[w].p.distance_to(P.p) < 1.7 else ""
## Moves you somewhere at once and lets the body glide after.
func glide(to: Vector2) -> void:
	P.slip += P.p - to
	P.p = to

## Hands free and on your feet, but whatever is over the shoulder stays there.
func stop_quiet() -> void:
	stop()
func sneak_key() -> bool:
	return Input.is_physical_key_pressed(KEY_CTRL) or sneak_
var sneak_ := false # held down by a test
func stop() -> void:
	if ride.busy():
		return
	if play.wet or not play.dip.is_empty():
		return
	play.leave()
	carry.leave()
	haul.leave()
	nap.leave()
	if P.act == "lean" or P.act == "sit" and (P.fig.bed > 0. or P.fig.pose == "chair"): # to where feet can stand: straight ahead if they can
		var way := Vector2(sin(P.want), cos(P.want))
		for i in 60:
			var q: Vector2 = P.p + way.rotated([0., .5, -.5, .9, -.9, 1.4, -1.4][i % 7] if i < 21 else i * 2.4) * ((.36 if P.act == "lean" else .66) + i / 7 * .12)
			if Place.stand(q, .3) or i == 59:
				glide(q)
				break
		P.fig.bed = 0.
	P.act = "idle"
	P.lock = 0.
	sea.stop()
	hud.card.visible = false

## Shows what you feel. Sitting stays sitting; whoever is near may catch it.
func feel(k: String) -> void:
	hud.moods.visible = false
	if talking or sea.busy() or carry.busy() or book.visible or not P.hop.is_empty() or play.wet or not play.job.is_empty() or play.tune:
		return
	if haul.busy():
		toast("두 손이 차 있어요")
		return
	if P.fig.clip == "sip":
		P.fig.clip = ""
	if not P.act in ["sit", "lean"]:
		stop()
	P.goal = null
	P.v = 0. # you stand still for it
	P.fig.v = 0.
	P.fig.show_feel(k)
	var nearest_ := ""
	var best := 5.
	var toward := P.p
	for q in [{who = "gabung", p = G.p}] + crowd:
		if P.p.distance_to(q.p) < best:
			best = P.p.distance_to(q.p)
			nearest_ = q.who
			toward = q.p
	if not P.act in ["sit", "lean"]: # toward whoever is near, but never with your back to the camera
		var to := atan2(toward.x - P.p.x, toward.y - P.p.y) if best < 3. else P.a
		P.want = c.yaw + clampf(angle_difference(c.yaw, to), -.75, .75)
	caught = {}
	spread(k, P.p, nearest_)

## From one to the next, each of them once and each a little later than the one before.
var caught := {}
var catches: Array = [] # {who, k, t, on}
func spread(k: String, at: Vector2, sure := "") -> void:
	var back: Array = Feel.ALL[k].back
	for q in [{who = "gabung", p = G.p}] + crowd:
		var d: float = at.distance_to(q.p)
		if d > (7. if k in ["hooray", "clap"] else 5.) or caught.has(q.who):
			continue
		if q.who == sure or randi() % 10 < back[1]:
			caught[q.who] = true
			catches.append({who = q.who, k = back[0], t = .3 + d * .09 + randf() * .25, on = k == "hooray", sad = k == "sad"})
func body_of(who: String) -> Figure:
	if who == "gabung":
		return G.fig
	for q in crowd:
		if q.who == who:
			return q.fig
	return null
func _catching(dt: float) -> void:
	Feel.clock = sky.clock
	for c_ in catches.duplicate():
		c_.t -= dt
		if c_.t > 0.:
			continue
		catches.erase(c_)
		var f := body_of(c_.who)
		if f == null or talking and mate.who == c_.who:
			continue
		if c_.sad: # they do not cry along: they turn, tilt their head and nod
			f.tilt = 1.
			f.nod = 1.
			care[c_.who] = 3.5
			continue
		if c_.who == "gabung":
			if G.act in ["wave", "spin"]:
				continue
			G.act = "idle"
			G.goal = null
			G.wait = Feel.ALL[c_.k].t + .6
			face(G, P.p)
		Feel.on(c_.who, f, c_.k)
		care[c_.who] = Feel.ALL[c_.k].t + .3
		if c_.on:
			for q in crowd:
				if q.who == c_.who:
					spread(c_.k, q.p)
	for w in care.keys():
		care[w] -= dt
		if care[w] <= 0.:
			care.erase(w)
	for q in crowd:
		if q.has("busy") and talking and mate.who == q.who and q.fig.still: # the hands wait, and so does the tune
			pass
		elif q.has("busy"): # a tune does not end by itself
			if q.fig.still:
				q.fig.go_on()
			q.busy -= dt
			if q.fig.clip == "guitar" and int(q.busy * 3.) != int((q.busy + dt) * 3.):
				q.fig.hits[int(q.busy * 3.) % 2] = 1.
			if q.busy <= 0.:
				if Figure.clips().get(q.fig.clip, {}).get("loop", 0):
					q.fig.clip = ""
					q.fig.take("")
				q.erase("busy")
		if q.has("tea"):
			q.tea[1] -= dt
			if q.tea[1] <= 0.:
				if q.tea[0] == 0:
					q.fig.hold_cup(false)
					q.erase("tea")
				elif q.fig.clip == "" and not q.fig.feel_on and not (talking and mate.who == q.who):
					q.tea = [q.tea[0] - 1, randf_range(4., 7.)]
					q.fig.clip = "sip"
				else:
					q.tea[1] = 1.
	# And now and then something comes over somebody all by themselves.
	alone -= dt
	if alone <= 0.:
		alone = randf_range(7., 16.)
		var l := crowd.filter(func(q): return q.p.distance_to(P.p) < 15. and q.p.distance_to(P.p) > 2.4 and q.act in ["idle", "sit"] and q.fig.feel == "" and not bite.at(q) and not q.get("secret", false) and not story.days.life.has(q.who) and not (talking and mate.who == q.who))
		if l:
			var q: Dictionary = l.pick_random()
			var own: Array = Feel.own(q.who)[3]
			if Play.WORK.has(q.who) and not (q.who == "ttukkang" and shop.id == "tea") and randf() < .6 and q.fig.clip == "" and not q.has("tea") and not q.fig.parts.umbrella.visible:
				q.fig.clip = Play.WORK[q.who]
				q.busy = 7.
				return
			if q.who in Feel.DRINK and randf() < .5 and not q.has("tea") and not (Figure.LANTERNS.has(q.who) and sky.glow > .25 and not shop.inside()):
				q.fig.hold_cup(true)
				q.tea = [3, 1.4]
				return
			Feel.on(q.who, q.fig, "sleepy" if sky.glow > .5 and randf() < .5 else own.pick_random(), true)
var care := {} # who is turned toward you, and for how long yet
var alone := 9.

## The mailbox before your own house.
func mailbox() -> Vector2:
	var h := haul.home(me.who)
	var c_ := cos(float(h.r))
	var s := sin(float(h.r))
	return Vector2(h.x + 2.9 * c_ + 4.4 * s, h.z - 2.9 * s + 4.4 * c_)
## Jjajang has been round, once each morning. Looked at again every few seconds, so a night spent awake is not forgotten.
var round_t := 3.
## A hand on one of the flock: it looks up, and now and then says so.
func pet() -> void:
	var s := flock.near(P.p)
	if s.is_empty():
		return
	stop()
	face(P, s.p)
	flock.look_up(s, 4.5)
	play._work("pat", func():
		hud.heart_over(s.n, .95 * s.n.scale.y)
		if s.i % 3 == 0:
			story.voice("매—", flock.at(s)), 1.5)
func post_round(dt: float) -> void:
	round_t -= dt
	if round_t > 0. or title.visible or not started or nap.step != "":
		return
	round_t = 4.
	var n := bond.morning()
	if n:
		keep()
		toast("편지가 %d통 왔어요. 집 앞 우체통을 열어 보세요" % n)
	flag.visible = bond.unread() > 0
	var at := mailbox()
	flag.position = Vector3(at.x, Place.walk_y(at.x, at.y) + 1.62, at.y)
var flag := Sprite3D.new() # a small envelope over it while something is unread
func _flag() -> void:
	flag.texture = Hud.envelope()
	flag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flag.pixel_size = .0021
	flag.shaded = false
	flag.visible = false
	flag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(flag)

func doing(k: String) -> void:
	begin()
	if talking or not shop.going.is_empty() or sea.on and sea.phase == "free": # a second and a half, and it is on its way
		return
	if k.begins_with("feel-") and not ride.busy():
		feel(k.substr(5))
		return
	if k == "ride":
		ride.call_()
		return
	if ride.busy(): # hands are on the handle: talk, greet each other, or get down first
		match k:
			"act":
				var n := nearest()
				if n:
					doing(n[0])
			"talk":
				talk()
			"enter":
				ride.to_door(shop.door_near(P.p, 2.2).get("id", ""))
			"wave":
				ride.greet()
			"stop":
				pass
			_:
				toast("H를 눌러 먼저 내려요")
		return
	if k == "feel":
		hud.moods.visible = not hud.moods.visible
		return
	hud.moods.visible = false
	if not P.hop.is_empty(): # in the air: it is done as soon as there is ground underfoot
		P.hop.do = k
		return
	if k == "swim":
		if haul.busy():
			toast("두 손이 차 있어요")
		elif play.wet:
			play.go_back()
		else:
			play.jump_in()
		return
	if play.wet or not play.dip.is_empty():
		var w := play.offer()
		if k == "act" and w:
			play.doing(w[0])
		return
	if k == "wave" and P.act == "idle" and not haul.busy() and play.other():
		return
	if k == "rest" and (play.empty() or play.tune):
		if play.tune:
			play.put_away()
		return
	if k == "turn" or haul.busy() and k == "wave": # R
		haul.turn()
		return
	if haul.busy() and not k in ["act", "put", "stop"]:
		toast("두 손이 차 있어요")
		return
	if k != "act" and k != "sip":
		P.fig.feel_on = false
	if k in ["enter", "leave", "climb"]:
		shop.doing(k)
		return
	if k == "snap":
		snap.alone()
		return
	if k == "frame":
		frames.doing()
		return
	if k == "look_frame":
		snap.regard()
		return
	if k == "deco":
		if homes.mine() and not homes.deco:
			open_book("store")
		else:
			homes.toggle()
		return
	if k == "away":
		if homes.deco and not haul.busy():
			var gone := haul.near(P.p, P.a, 1.1)
			if gone and P.act == "sit": # not from under you
				toast("일어나서 넣을게요")
			elif not gone and frames.near() >= 0:
				toast(Frames.KINDS[frames.mine().hang[frames.near()][4]].name + ", 창고에 넣었어요")
				frames.take_down(frames.near())
			elif gone:
				toast(Haul.KINDS[gone.k].name + ", 창고에 넣었어요")
				homes.put_away(gone)
		return
	if k == "use":
		homes.use()
		return
	if k == "hush":
		homes.hush()
		return
	if k == "wash":
		play.empty()
		stop()
		face(P, Vector2.ZERO)
		play._work("wash_face", func(): cards.wash("뽀득뽀득. 다시 말간 얼굴이에요"), 1.7)
		return
	if k == "bed":
		var bed: Dictionary = homes.thing()
		if bed:
			homes.lie_down(bed)
		return
	if shop.inside() and not homes.here and (k in ["sell", "clothes", "brolly", "today", "warm", "bread", "seat", "box", "soup", "stage", "record", "pour", "craft", "donate", "pail", "case", "signal", "cards", "yut", "bell", "days", "mugs", "hearth", "knock", "seedbook"] or Shop.TELL.has(k) or k in Pavilions.TOUCH or k.begins_with("seed_")) or shop.inside() and k == "wardrobe" and nearest() and nearest()[0] == k:
		if play.job.is_empty() and not haul.busy():
			play.empty()
			stop()
			shop.doing(k)
		return
	if not haul.busy() and k in ["net", "swing", "sow", "water", "harvest", "dig", "buy_seed", "craft", "cook", "take_tune", "drop_tune", "yut", "snow", "throw", "feed", "wait_seed"] or k.begins_with("f_") and not haul.busy():
		if play.job.is_empty():
			if k == "f_no" or k == "wait_seed": # it only says why
				return
			if not k in ["swing", "throw", "drop_tune"] and not k.begins_with("f_"):
				play.empty()
				stop()
			play.doing(k)
		return
	if not k in ["act", "sip"]:
		play.empty()
	match k:
		"act":
			var n := nearest()
			if n:
				doing(n[0])
		"stop":
			if nap.step == "asleep":
				nap.rise()
			else: # also half way through the yawn
				stop()
		"talk":
			talk()
		"dance", "wave":
			if P.act == k:
				stop()
				return
			stop()
			P.act = k
			P.lock = 1.6 if k == "wave" else 0.
			if k == "wave":
				P.fig.smile = 1.6
				if P.p.distance_to(G.p) < 8.:
					G.reply = .5
		"news":
			news.pressed()
		"feast":
			feast.pressed()
		"morrow":
			morrow.pressed()
		"across":
			story.days.town.pressed()
		"hearth_":
			hearth.pressed()
		"meal":
			meal.pressed()
		"spring":
			spring.pressed()
		"lights":
			lights.pressed()
		"name":
			harvest.pressed()
		"friend":
			ParcelPage.open(book, "", friend_near())
		"letter", "letter_see":
			letters.pressed(k)
		"eat":
			stop()
			face(P, P.p * 2. - cart)
			P.act = "eat"
			P.fig.serve("bun")
			P.lock = 4.
			toast("팥이 꽉 찼어요")
		"lift", "push":
			var it := haul.near(P.p, P.a, 1.3)
			if it:
				stop()
				P.goal = null
				haul.call("push" if Haul.KINDS[it.k].heavy else "lift", it)
		"put":
			haul.put()
		"mail":
			open_book("mail")
		"story":
			story.pressed()
		"pet":
			pet()
		"tea":
			P.fig.hold_cup(true)
			tea = 4
			toast("유자차가 따끈해요. 걸어도, 앉아도 마실 수 있어요")
		"sip":
			if P.act in ["dance", "wave"]:
				stop()
			if P.fig.clip == "" and P.fig.cup and tea > 0:
				P.goal = null
				P.fig.clip = "sip"
				sipped = false
		"lean":
			var at := Place.lean_at(P.p, 1.)
			if at:
				stop()
				P.goal = null
				glide(at[0])
				P.want = at[1]
				P.act = "lean"
		"seat": # on a stool or the edge of the platform
			var at := haul.seat(P.p)
			if at:
				stop()
				P.goal = null
				P.act = "sit"
				P.fig.pose = "chair"
				P.fig.seat = at[2]
				P.want = at[1]
				glide(at[0])
		"sit":
			stop()
			P.act = "sit"
			P.fig.pose = "chair"
			P.fig.seat = bench[6] if bench.size() > 6 else .48
			P.want = bench[3]
			P.goal = null
			var fwd := Vector2(sin(P.want), cos(P.want))
			var side := Vector2(fwd.y, -fwd.x)
			var o := Vector2(bench[0], bench[2])
			glide(o + side * clampf((P.p - o).dot(side), -.5, .5) + fwd * .06 if bench.size() < 7 else o)
		"rest": # on the ground wherever you are; again for another way to sit
			var ways := ["cross", "hug", "out", "lie"]
			if P.act == "lean":
				stop()
				return
			if P.act == "sit" and P.fig.pose != "chair" and P.fig.bed <= 0.:
				var to: String = ways[(ways.find(P.fig.pose) + 1) % 4]
				if to == "lie" and not Place.stand(P.p - Vector2(sin(P.want), cos(P.want)) * .7, .2):
					to = "cross" # something stands where the head would go
				P.fig.pose = to
				P.fig.sit_u = .76
				return
			if P.act == "sit":
				var on: Array = haul.seat(P.p, .3)
				if P.fig.pose == "chair" and on and Haul.KINDS[on[3].k].has("lie") and not is_same(homes.sleeper.get("bed"), on[3]): # from the edge of the platform onto its middle
					var it: Dictionary = on[3]
					var way := Vector2(cos(it.a), -sin(it.a))
					if way.dot(Vector2(sin(c.yaw), cos(c.yaw))) < 0.:
						way = -way
					P.fig.bed = on[2]
					P.fig.pose = "lie"
					P.fig.sit_u = .76
					P.want = atan2(way.x, way.y)
					glide(it.p + way * .2)
					return
				stop()
				return
			if haul.seat(P.p) or shop.seat_near(P.p):
				doing("seat")
				return
			bench = near_bench()
			if bench:
				doing("sit")
				return
			if Place.lean_at(P.p, .7):
				doing("lean")
				return
			stop()
			P.goal = null
			P.act = "sit"
			P.fig.pose = Figure.FLOOR.get(me.who, "cross")
		"pick":
			var i: int = carry.near(P.p, 1.3)
			if i >= 0:
				stop()
				P.goal = null
				carry.grab(i)
		"bag", "wardrobe":
			open_book(k)
		"fish":
			stop()
			if not purse.room() and not sea.full_told and not purse.held():
				sea.full_told = true
				toast("가방이 꽉 찼어요. 들어갈 자리가 없는 물고기는 놓아줄 수 있어요")
			P.want = float(Place.shore(P.p, P.a))
			P.act = "fish"
			sea.start(P.p, P.want)
		"hook":
			sea.press()
		"free":
			sea.give_back()

# ---- talk
var kept_face := "" # what a present put on it
var mate := {} # who you are talking to
func show_lines(l: Array, then: Callable) -> void:
	say = l.duplicate()
	after = then
	full = ""
	typed = 0.
	next_line()
func next_line() -> void:
	if carry.busy():
		carry.hurry()
		return
	if typed < full.length():
		typed = full.length()
		hud.line.text = laid
		return
	if say.is_empty():
		after.call()
		return
	var asked := Faces.named(say.pop_front()) # a line may name the face it is said with
	var l := hud.breaths(asked[1])
	laid = l.pop_front()
	full = laid.replace("\n", " ")
	for i in range(l.size() - 1, -1, -1): # the rest of a long one comes next
		say.push_front(("{%s}" % asked[0] if asked[0] else "") + l[i].replace("\n", " "))
	typed = 0.
	# how it is told: in a low voice, with both hands, or just so
	mate.fig.say = 0
	how = 3 if full.begins_with("쉿") or full.contains("비밀") or full.begins_with("…") else 2 if full.count("!") >= 2 or full.count("!") == 1 and full.length() < 26 else 1
	hud.line.text = ""
	hud.picks.visible = false
	hud.more.visible = true
	var k := Feel.hear(full) # and what the words carry shows on the face, here and in the drawing
	hud.face(mate.who, asked[0] if asked[0] else k if k in ["laugh", "gasp"] else kept_face if kept_face else Faces.hear(full), asked[0] != "")
	if asked[0]:
		k = {gasp = "gasp", laugh = "laugh", flutter = "joy", shy = "shy", tender = "joy"}.get(asked[0], "")
	if k and not mate.fig.still:
		Feel.on(mate.who, mate.fig, k, true)
	else: # with full hands it is only in the face
		mate.fig.smile = 1.4 if k in ["laugh", "joy"] else .6
func choices() -> void:
	kept_face = ""
	hud.more.visible = false
	offer()
	hud.picks.visible = true
## What can be answered is what is drawn. Should the sky turn meanwhile, the buttons are drawn anew, never read by number from another list.
var shown := []
func offer() -> void:
	shown = asks_of(mate.who)
	hud.offers(shown)
func asks_of(who: String) -> Array:
	if moments.on():
		return moments.asks(who)
	if story.errand.asking:
		return story.errand.asks(who)
	if stamps.asking:
		return stamps.asks(who)
	if presents.asks(who):
		return presents.asks(who)
	if play.field.asks(who):
		return play.field.asks(who)
	var l := Talk.asks(who)
	if who == "gwen" and play.field.page().odd: # she would like to sew it
		l.insert(1, ["내가 찾은 무늬", "stitch"])
	return story.asks(who) + story.days.life.asks(who) + story.errand.asks(who) + harvest.asks(who) + letters.asks(who) + stamps.asks(who) + l.slice(0, -1) + snap.asks(who) + l.slice(-1)
func pick(i: int) -> void:
	if story.picked(i):
		return
	if i < 0 or i >= shown.size():
		return
	var ask: Array = shown[i]
	var last := i == shown.size() - 1
	if not last and not ask in asks_of(mate.who): # the moment for it has gone by
		offer()
		return
	if ride.on() and (ask[1] is String or ask.size() > 2): # this takes both hands, or both feet
		var with := mate
		end_talk()
		ride.down(func():
			talk_to(with)
			say = []
			typed = full.length()
			choices()
			pick(shown.find(ask)))
		return
	if mate and mate.fig.still and not (ask[1] is String and ask[1] in ["spare_with", "life_with"]) and (ask[1] is String or ask.size() > 2): # this takes both their hands
		mate.fig.clip = ""
	if ask[1] is String and ask[1] == "story":
		story.begin(mate.who)
		return
	if ask[1] is String and ask[1] == "snap":
		if not frames.mine().cam:
			show_lines(["사진기가 있으면 같이 찍을 수 있어요. " + Frames.SELLER + "."], choices)
			return
		show_lines([Snap.words(mate.who).yes], func(): snap.begin(mate.who))
		return
	if ask[1] is String and ask[1] == "supper":
		story.supper.begin(mate.who)
		return
	if ask[1] is String and ask[1] == "nest":
		story.nests.begin(mate.who)
		return
	if ask[1] is String and (str(ask[1]).begins_with("stay_") or str(ask[1]).begins_with("settle_")):
		story.stay.answer(ask[1])
		return
	if ask[1] is String and str(ask[1]).begins_with("visit_"):
		story.visit.answer(ask[1] == "visit_yes")
		return
	if ask[1] is String and str(ask[1]).begins_with("err_"):
		story.errand.answer(ask[1])
		return
	if ask[1] is String and ask[1] in ["glint_0", "glint_1"]:
		story.days.glint.answer(ask[1])
		return
	if ask[1] is String and ask[1] == "hush_what":
		story.days.hush.answer()
		return
	if ask[1] is String and ask[1] == "spare_with":
		story.days.spare.answer(mate.who)
		return
	if ask[1] is String and ask[1] == "life_with":
		story.days.life.answer(mate.who)
		return
	if ask[1] is String and str(ask[1]).begins_with("moment_"):
		moments.answer(ask[1])
		return
	if ask[1] is String and str(ask[1]).begins_with("leaf_"):
		stamps.answer(ask[1])
		return
	if ask[1] is String and str(ask[1]).begins_with("gift_"):
		presents.answer(ask[1])
		return
	if ask[1] is String and str(ask[1]).begins_with("hoe_"):
		play.field.answer(ask[1])
		return
	if ask[1] is String and str(ask[1]).begins_with("name_"):
		harvest.answer(ask[1])
		return
	if ask[1] is String and str(ask[1]).begins_with("fold_"):
		letters.answer(ask[1])
		return
	if ask[1] is String and mate and trade.asks(mate.who, ask[1]): # the hour, or the place, is not for that
		show_lines([trade.word(mate.who, trade.asks(mate.who, ask[1])), trade.again(mate.who) + "."], choices)
		return
	if ask[1] is String: # the counter
		open_book(ask[1])
		return
	var then: Callable = end_talk if last else choices
	if ask.size() > 2: # they do it with you
		then = func(): end_talk(); doing(ask[2]); G.act = ask[2]; G.wait = 9.
	var l := Talk.by(ask[1], sky)
	if last:
		var own := bond.bye(mate.who)
		l = own if own else l
	elif mate.who == "jjajang" and ask[0] == "내 편지 있어?" and bond.unread():
		l = ["%s 통 있습니다! 우체통에 넣어 두었습니다! 제일 먼저 뛰었습니다!" % ["", "한", "두", "세", "네", "다섯"][mini(5, bond.unread())]]
	show_lines(l, then)
func talk() -> void:
	var n := neighbour(P.p, 3.)
	if not n.is_empty():
		talk_to(n)
func talk_to(n: Dictionary) -> void:
	if haul.busy():
		toast("두 손이 차 있어요")
		return
	if play.wet:
		return
	play.empty()
	mate = n
	story.days.spare.meet(mate.who) # before anything is put down: what are they at?
	talking = true
	chat += 1
	kept_face = ""
	if story.days.keeps(mate): # their hands stay on it
		mate.fig.halt()
	elif Figure.clips().has(mate.fig.clip): # they put down what they were doing
		mate.fig.clip = ""
		mate.fig.take("")
	hud.moods.visible = false
	P.fig.feel_on = false
	mate.fig.feel_on = false
	stop()
	P.goal = null
	if not ride.on():
		face(P, mate.p)
	if mate.who == "gabung":
		G.goal = null
		face(G, P.p)
	story.visit.shown = false
	var o := bond.opening(mate.who) # may put something new among what you can answer
	hud.speaker(mate.who, mate.name, [])
	offer()
	hud.hush(mate.who) # what they called out is over
	hud.box.visible = true
	for b in hud.bars:
		b.visible = false
	var seen: String = "" if o.key in ["known", "hello"] or cards.soot > 0. and not mate.who in cards.told else ride.word(mate.who)
	var first: Array = [seen] if seen else o.l
	if seen:
		bond.instead()
		moments.drop()
		presents.drop()
		play.field.asking = false
		story.visit.shown = false # that can wait
		offer()
	if cards.soot > 0. and not mate.who in cards.told: # one word about your face, once from each
		cards.told.append(mate.who)
		first = [CardTable.SEEN.get(mate.who, "…얼굴에 뭐 묻었어요. 이마랑, 볼이랑, 음, 전부요.")] + first
	if story.nests.word.get("who") == mate.who: # they came out to you
		first = [story.nests.word.l] + first
	if first.is_empty(): # only a look, and what one could ask
		mate.fig.nod = 1.
		say = []
		laid = story.days.spare.nods(mate.who)
		full = laid
		typed = full.length()
		hud.line.text = laid
		after = choices
		bond.heard()
		choices()
		return
	show_lines(first, func():
		if seen:
			ride.heard()
		bond.heard()
		if moments.on() and moments.asks(mate.who).is_empty():
			moments.finish()
		presents.finish()
		choices())
func end_talk() -> void:
	moments.drop()
	stamps.drop()
	presents.drop()
	story.errand.drop()
	play.field.asking = false
	if talking and say.is_empty() and typed >= full.length() and bond.told.get("key", "").substr(1, 1) == ":": # read to its end, and walked away from without a press
		bond.heard()
	talking = false
	carry.drop()
	hud.box.visible = false
	G.wait = 4.
	for b in hud.bars:
		b.visible = true

# ---- input
## Where a press on the screen meets the walkable ground.
func ground_at(at: Vector2):
	var o := cam.project_ray_origin(at)
	var n := cam.project_ray_normal(at)
	var s := 1.
	while s < 90.:
		var q := o + n * s
		if q.y < Place.walk_y(q.x, q.z):
			return q
		s += .15
	return null

func _unhandled_input(e: InputEvent) -> void:
	if going: # it is being shut
		return
	if hud.line_in.visible and e is InputEventKey:
		return
	if story and story.arrival.pressed(e):
		return
	if title.visible:
		title.input(e)
		return
	if snap.on():
		snap.input(e)
		return
	if yut.on:
		yut.input(e)
		return
	if cards.on:
		cards.input(e)
		return
	if hud.menu.visible:
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			hud.menu.visible = false
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E, KEY_SPACE, KEY_ENTER:
				if book.visible:
					if book.mode in Pavilions.PAGES: # nothing in it to choose
						book.close()
					return
				if e.physical_keycode == KEY_ENTER and net.on() and not talking: # to the others
					if not sea.busy() and not story.apart and shop.going.is_empty():
						hud.write()
					return
				if talking:
					if not hud.picks.visible:
						next_line()
				else:
					doing("act")
			KEY_Q:
				doing("dance")
			KEY_R:
				doing("wave")
			KEY_X:
				doing("rest")
			KEY_Z:
				doing("swim")
			KEY_H:
				doing("ride")
			KEY_N:
				play.net()
			KEY_P:
				doing("snap")
			KEY_B:
				doing("deco")
			KEY_T:
				doing("away")
			KEY_F:
				doing("feel")
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				if play.tune:
					if e.physical_keycode <= KEY_8:
						play.hit_note(e.physical_keycode - KEY_1)
					return
				doing("feel-" + Feel.ORDER[e.physical_keycode - KEY_1])
			KEY_0:
				doing("feel-" + Feel.ORDER[9])
			KEY_G:
				doing("free")
			KEY_C:
				open_book("wardrobe")
			KEY_TAB:
				open_book(stamps.falls_open())
			KEY_ESCAPE:
				if book.visible:
					book.close()
				elif talking:
					end_talk()
				elif hud.moods.visible:
					hud.moods.visible = false
				elif c.wide:
					c.wide = false
				elif ride.step in ["come", "meet"]:
					ride.go()
				elif ride.step == "up":
					ride.back_off()
				else:
					call_menu()
			KEY_M:
				look_wide()
			KEY_F11:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			c.zoom = clampf(c.zoom * .9, 3.6, 30.)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			c.zoom = clampf(c.zoom * 1.11, 3.6, 30.)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				held = true
				drag = 0.
				begin()
			else:
				if held and drag < 9. and not talking and not c.wide and not book.visible:
					var hit = ground_at(e.position)
					if hit != null:
						if sea.busy():
							held = false
							return
						if P.act in ["sit", "fish", "dance", "eat", "lean", "push", "haul", "work", "tune"]:
							stop()
						var q := Vector2(hit.x, hit.z)
						P.gt = 0.
						P.goal = q
						P.near = .6 if ride.on() else .12
						P.then = ""
						var way_in := shop.door_near(q, 1.5) if not shop.inside() else {}
						if way_in: # up to the door and in
							P.goal = way_in.out
							P.near = .5
							P.then = "enter"
						var to := neighbour(q, 1.1)
						if to:
							P.goal = to.p
							P.near = 2.6 if ride.on() else 1.5
							P.then = "talk"
				held = false
	elif e is InputEventMouseMotion and (held and not sea.busy() or e.button_mask & MOUSE_BUTTON_MASK_RIGHT): # the right button looks about even with a line out
		drag += e.relative.length()
		if drag > 9. or e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			look_about(e.relative)

# ---- people
## Gather, leap, land. The whole of it is under seven tenths of a second and you keep your way.
const HOP := [.12, .36, .17]
func hopping(o: Body, dt: float) -> bool:
	if o.hop.is_empty():
		return false
	o.hop.t += dt
	var u := clampf((o.hop.t - HOP[0]) / HOP[1], 0., 1.)
	o.p = o.hop.from.lerp(o.hop.to, u)
	o.fig.hop = o.hop.t
	if o.hop.t >= HOP[0] + HOP[1] + HOP[2]:
		var k: String = o.hop.get("do", "")
		o.hop = {}
		o.fig.hop = -1.
		if k:
			doing(k)
	return true

func move_player(dt: float) -> void:
	_steps(dt)
	if P.stride < 0.:
		P.stride = P.v
func _steps(dt: float) -> void:
	P.stride = -1.
	if hopping(P, dt):
		return
	var d := Vector2.ZERO
	if not talking and not hud.typing() and hud.root.is_inside_tree() and not book.mirror() and not title.visible and not hud.menu.visible and not cards.on and not yut.on and not snap.on() and story.beam.boat == null:
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			d.x -= 1.
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			d.x += 1.
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			d.y -= 1.
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			d.y += 1.
	var run := Input.is_physical_key_pressed(KEY_SHIFT)
	if d != Vector2.ZERO:
		begin()
		hud.moods.visible = false
		if P.fig.feel_on: # never shown, so never caught
			P.fig.feel_on = false
			catches.clear()
		if book.visible: # walking off folds it
			book.close()
		P.goal = null
		d = d.normalized()
		var cs := cos(c.yaw)
		var sn := sin(c.yaw)
		d = Vector2(d.x * cs + d.y * sn, d.y * cs - d.x * sn)
		if P.act == "push" or play.wet or not play.dip.is_empty():
			pass
		elif sea.busy():
			d = Vector2.ZERO
		elif P.act != "idle":
			stop()
		if P.fig.clip in ["sip", "set", "shake", "hide", "brush", "shiver"] and not play.wet:
			P.fig.clip = ""
			play.shaken()
	if ride.step in ["up", "off"]:
		if d != Vector2.ZERO:
			ride.back_off()
		return
	if ride.step == "come" and d != Vector2.ZERO:
		ride.go()
	if P.act == "push":
		if haul.shoving(d, dt):
			turn(P, dt, 12.)
			return
	elif P.goal != null:
		var e: Vector2 = P.goal - P.p
		P.gt += dt
		run = run or e.length() > 5.
		if e.length() < P.near or P.gt > 9.:
			P.goal = null
			if P.then == "talk" and e.length() < 2.9:
				talk()
			elif P.then == "enter" and e.length() < 1.6:
				doing("enter")
			P.then = ""
		else:
			d = e.normalized()
	if ride.on():
		ride.steer(d, run, dt)
		return
	if play.wet or not play.dip.is_empty():
		play.paddle(d, run, dt)
		turn(P, dt, 5.)
		return
	if play.sneaking:
		run = false
	var flight := Place.stair(P.p.x, P.p.y)
	var laden := haul.carrying()
	P.v = lerpf(P.v, (6.4 if run and not laden else 3.2) * (.74 if flight else 1.) * (.7 if laden else 1.) * (.42 if play.sneaking else 1.) if d != Vector2.ZERO else 0., 1. - exp(-dt * 11.))
	P.fig.aim = angle_difference(P.a, atan2(d.x, d.y)) if d != Vector2.ZERO else 0.
	if d != Vector2.ZERO:
		P.want = atan2(d.x, d.y)
		var n := P.p + d * P.v * dt
		var gd := n.distance_to(G.p)
		if gd < .72 and gd < P.p.distance_to(G.p):
			P.v = 0.
		else:
			var r := Place.slide(P.p, n, P.fig.root.position.y)
			var y := Place.walk_y(P.p.x, P.p.y)
			var ahead := P.p + d * .42
			var drop := y - Place.walk_y(ahead.x, ahead.y) if not flight else 0.
			# held up by a ledge, or at the brink of one
			P.push = P.push + dt if r.distance_to(P.p) < P.v * dt * .45 or drop > .32 else 0.
			if not laden and not play.sneaking and P.push > (.02 if drop > .32 else .1) and absf(angle_difference(P.a, P.want)) < .5:
				var to = Place.ledge(P.p, d, y)
				P.push = 0.
				if to != null:
					P.hop = {t = 0., from = P.p, to = to, y0 = y, y1 = Place.walk_y(to.x, to.y)}
					return
			P.stride = minf(P.v, r.distance_to(P.p) / dt)
			if r == P.p:
				P.v *= .5
				P.goal = null if P.push == 0. or P.push > .3 else P.goal
			P.p = r
	turn(P, dt, 12.)
	if P.lock > 0.:
		P.lock -= dt
		if P.lock <= 0.:
			P.act = "idle"

func move_gab(dt: float) -> void:
	G.wait -= dt
	var d := P.p.distance_to(G.p)
	var sp := 0.
	if G.errand and not (talking and mate.who == "gabung"):
		G.reply = 0.
		G.goal = null
		sp = 1.45 if G.errand.way.size() > 1 else 0.
	elif G.act == "sit": # on his bench, for as long as the story keeps him there
		pass
	elif talking and mate.who == "gabung":
		face(G, Vector2(snap.at[0].x, snap.at[0].z) if snap.has("gabung") else P.p)
	elif G.reply > 0.:
		G.reply -= dt
		face(G, P.p)
		if G.reply <= 0.:
			G.act = "wave"
			G.wait = 2.
			G.goal = null
	elif P.act == "dance" and d < 7.:
		G.act = "dance"
		G.wait = 1.
		G.goal = null
		face(G, P.p)
	elif G.post:
		if d < 3.2:
			face(G, P.p)
		else:
			G.want = G.home
	elif G.wait <= 0.:
		if sky.weather == "rain" and G.act != "spin" and randf() < .4:
			G.act = "spin"
			G.wait = 3.
			G.goal = null
		elif G.goal == null:
			G.act = "idle"
			G.i = (G.i + 1) % LAPS.size()
			G.goal = LAPS[G.i]
			G.stuck = 0.
	if G.goal != null and not (talking and mate.who == "gabung"):
		var e: Vector2 = G.goal - G.p
		if e.length() < .25 or G.stuck > 1.2 or d < 1.6:
			G.goal = null
			G.wait = 2.5 if d < 1.6 else randf_range(3., 7.)
		else:
			sp = 1.45
			var u := e.normalized()
			var f := G.p
			var fr := f.length()
			if fr < 3.8:
				var sg := signf(f.x * u.y - f.y * u.x)
				if sg == 0.:
					sg = 1.
			if fr < 3.8:
				f /= fr
				var s2 := 1. if f.x * u.y - f.y * u.x >= 0. else -1.
				u = (u + f * (3.8 - fr) * 1.2 + Vector2(-f.y, f.x) * s2 * .8).normalized()
			G.want = atan2(u.x, u.y)
			var r := Place.slide(G.p, G.p + u * G.v * dt, G.fig.root.position.y, .38)
			if r == G.p:
				G.stuck += dt
			G.p = r
	elif not snap.has("gabung") and d < 3.2 and G.act == "idle" and G.errand.is_empty():
		face(G, P.p)
	G.v = lerpf(G.v, sp, 1. - exp(-dt * 8.))
	if G.act == "spin":
		G.a += dt * 9.
		G.want = G.a
	else:
		turn(G, dt, 7.)

func paw(q: Vector2, a: float) -> void: # two at a time, as 요동이 puts them down
	for side in [-.3, .3]:
		var e: Vector2 = q + Vector2(cos(a), -sin(a)) * side
		prints.multimesh.set_instance_transform(pi_ % 240, Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(1.5, 1, 1.1)), Vector3(e.x, Place.walk_y(e.x, e.y) + .08, e.y)))
		pi_ += 1
	prints.multimesh.visible_instance_count = mini(pi_, 240)
func footstep(o: Body, s: float) -> void:
	if sky.lie < .55 or shop.inside() or o == P and story.arrival.stage == "land": # not on the pier while you are still on the board
		return
	var side := s * .11 * (1. if o.step % 2 else -1.)
	var q := o.p + Vector2(cos(o.a), -sin(o.a)) * side
	var mm := prints.multimesh
	mm.set_instance_transform(pi_ % 240, Transform3D(Basis(Vector3.UP, o.a).scaled_local(Vector3(.75 * s, 1, 1.3 * s)), Vector3(q.x, Place.walk_y(q.x, q.y) + .08, q.y)))
	pi_ += 1
	mm.visible_instance_count = mini(pi_, 240)

# ---- camera
## All the way round, from straight above to the sky overhead, standing, sitting or lying.
func look_about(by: Vector2) -> void:
	by *= Prefs.now.look
	c.yaw = wrapf(c.yaw - by.x * .005, -PI, PI)
	c.pitch = clampf(c.pitch + by.y * .0032 * (-1. if Prefs.now.flip else 1.), -1.25, 1.45)

## The drawing of whoever speaks stands in the left corner: the camera turns aside just so far that nobody in the talk is behind it. Between the lines of a story it stays so.
func make_room(dt: float, now: bool) -> void:
	var r := hud.taken()
	var s := get_viewport().get_visible_rect().size
	if r.size.x > 0.:
		var lo := INF
		var hi := -INF
		for f in ([P.fig] + ([mate.fig] if mate and mate.get("fig") != null else [])):
			if not f.root.is_visible_in_tree():
				continue
			for h in [.15, .6, 1.05]:
				var w: Vector3 = f.root.global_position + Vector3(0, h, 0)
				if cam.is_position_behind(w):
					continue
				var e := cam.global_basis.x * (.42 if h > .9 else .32)
				var a := cam.unproject_position(w - e)
				var b := cam.unproject_position(w + e)
				if a.y < r.position.y or a.y > s.y or b.x < 0. or a.x > s.x:
					continue
				lo = minf(lo, a.x)
				hi = maxf(hi, b.x)
		c.aside = clampf(minf(r.end.x + 16. - lo, s.x - 30. - hi), 0., s.x * .2) if lo < INF else 0.
	elif not talking and not story.running():
		c.aside = 0.
	var to: float = c.get("aside", 0.)
	c.turn = to if now else lerpf(c.get("turn", 0.), to, 1. - exp(-dt * 3.4))
	if c.turn > .5:
		cam.rotation.y += atan(c.turn / (s.x * .5) * tan(deg_to_rad(cam.fov) * .5) * s.x / s.y)
const OVER := [Vector3(1, 3, -8), .94, 440.] # the whole island: the middle of it, how steeply, how far
func move_cam(dt: float, now: bool) -> void:
	var k := func(s: float) -> float: return 1. if now else 1. - exp(-dt * s)
	c.over = lerpf(c.over, 1. if c.wide or not started else 0., k.call(1.7))
	c.talk = lerpf(c.talk, 1. if talking else 0., k.call(3.4))
	c.dist = lerpf(c.dist, c.zoom, k.call(7.))
	c.far = lerpf(c.get("far", 0.), 1.4 + 1.6 * clampf(P.v / Ride.FULL, 0., 1.) if ride.on() else 0., k.call(2.5)) # a little further back for the two of them
	c.fish = lerpf(c.fish, 1. if P.act == "fish" else 0., k.call(3.))
	c.show = lerpf(c.show, 1. if sea.phase == "show" or sea.phase == "land" and sea.t > .7 else 0., k.call(4.2))
	c.mirror = lerpf(c.mirror, 1. if book.mirror() else 0., k.call(4.2))
	c.show = maxf(c.show, c.mirror)
	var q: float = c.talk * (1. - c.mirror)
	var o := smoothstep(0., 1., c.over)
	var s := get_viewport().get_visible_rect().size
	var asp := s.x / s.y
	var by: Vector2 = mate.p if mate else P.p
	var m := P.p.lerp((P.p + by) / 2., q)
	if not shop.inside():
		c.x = lerpf(c.x, m.x, k.call(6.))
		c.z = lerpf(c.z, m.y, k.call(6.))
	var room := shop.inside()
	if room: # the room keeps still while you walk about in it, and comes along the closer you look
		var b := Shop.base(shop.id)
		var free := maxf(q, clampf((13. - c.dist) / 4., 0., 1.))
		var mid := b + (m - b) * Vector2(.34, .3) + Vector2(0, -.4)
		var to := mid.lerp(m, free)
		to.x = b.x + clampf(to.x - b.x, -2.2 - 1.2 * q, 2.2 + 1.2 * q) # not too much of what lies beyond the walls
		c.x = lerpf(c.x, to.x, k.call(5.)) if absf(c.x - to.x) < 20. else to.x
		c.z = lerpf(c.z, to.y, k.call(5.)) if absf(c.x - to.x) < 20. else to.y
	c.y = lerpf(c.y, (Place.walk_y(P.p.x, P.p.y) if now else P.fig.root.position.y) + 1.55 - 1.05 * q - .9 * c.fish - (.62 if ride.busy() else 0.), k.call(6.))
	var g := by - P.p
	var ty := clampf(atan2(g.y, -g.x) if g.x < 0. else atan2(-g.y, g.x), -1., 1.)
	if room and talking:
		ty = shop.yaw_talk(by)
	c.tyaw = lerp_angle(c.tyaw, ty if talking else c.yaw, k.call(3.))
	var at := Vector3(lerpf(c.x + sin(P.want) * 1.3 * c.fish, OVER[0].x, o), lerpf(c.y, OVER[0].y, o), lerpf(c.z + cos(P.want) * 1.3 * c.fish, OVER[0].z, o))
	var yaw := lerp_angle(lerp_angle(c.yaw, c.tyaw, q), 0., o) # the map lies still, so a name can be pressed
	if room:
		yaw = shop.yaw_in(yaw)
		if not held:
			c.yaw = lerp_angle(c.yaw, shop.yaw_in(c.yaw), k.call(4.))
	c.near = lerpf(c.near, 1. if book.visible and book.mode == "salon" else 0., k.call(4.2))
	at = at.lerp(P.fig.root.position + Vector3(0, .98 - .1 * c.mirror + .16 * c.near, 0), c.show)
	# Tipped down to the horizon and past it, the camera stays by the ground, comes close and opens its eye: that is how you look at the sky.
	c.up = lerpf(c.up, 0. if talking or c.show > .5 else smoothstep(.2, -.16, c.pitch), k.call(6.))
	var sky_: float = c.up * (1. - o) * (1. - c.show) * (1. - q)
	var pit := lerpf(maxf(lerpf(maxf(c.pitch, .07), .24, q), minf(c.lift, lerpf(1.28, .42, q)) * smoothstep(.05, .2, maxf(c.pitch, q))), OVER[1], o)
	var d := lerpf(lerpf(lerpf(c.dist + c.far, 8.2 + c.far * .5, q), 5.2 - 1.1 * c.near, c.show), OVER[2] * clampf(1.72 / asp, 1., 4.), o)
	cam.far = 760. if o < .01 else maxf(760., d + 420.) # in a tall window the island is far off
	if room:
		pit = lerpf(maxf(c.pitch, .02) + .05, .34, q)
		d = lerpf(lerpf(c.dist, 7.6, q), 4.4 - 1. * c.near, c.show)
	d = lerpf(d, minf(d, 5.2), sky_)
	at.y -= .55 * sky_
	cam.fov = lerpf(34. if room else 27., 52., sky_)
	# Rise over whatever roof or hill stands behind you.
	var need := 0.
	if not room: # a bank right behind you: down to your shoes, over the grass on its edge
		for i in range(1, 9):
			var f := at + Vector3(sin(yaw), 0, cos(yaw)) * i * .5
			need = maxf(need, atan2(Place.ground(f.x, f.z) + .16 - (at.y - 1.4), i * .5) - .06)
	for i in range(2, int(c.dist * 2.)):
		var f := at + Vector3(sin(yaw), 0, cos(yaw)) * i * .5
		need = maxf(need, atan2(Place.top(f.x, f.z, Vector2(at.x, at.z)) + .1 - (at.y - 1.05), i * .5))
	need = clampf(need, 0., 1.28)
	c.lift = lerpf(c.lift, need, k.call(5.)) if need > c.lift else maxf(lerpf(c.lift, need, k.call(2.2)), c.lift - .25 * dt) # up before the hill is in the way, and down again in no hurry
	at -= Vector3(cos(yaw), 0, -sin(yaw)) * (.78 - .12 * c.near) * c.mirror # you to the right, the page to the left
	at += Vector3(cos(yaw), 0, -sin(yaw)) * -.95 * q * clampf(asp - .9, 0., 1.)
	var bay: float = c.get("bay", 0.) * sky_ # watching the fireworks (lights.gd): you to one side, and high enough to see the water over the bank
	at += Vector3(cos(yaw) * 1.7, 1.5, -sin(yaw) * 1.7) * bay
	d = lerpf(d, 9.2, bay)
	pit = lerpf(pit, maxf(.1, minf(c.lift, .8)), c.show * (1. - o))
	if room and nap.near > .002: # beside the bed
		var u := smoothstep(0., 1., nap.near)
		at = at.lerp(P.fig.root.position + Vector3(0, .7, 0) - Vector3(sin(P.a), 0, cos(P.a)) * .28 * smoothstep(.4, .9, nap.tip), u)
		d = lerpf(d, minf(d, 5.3), u)
		pit = lerpf(pit, nap.tip + (c.pitch - .36) * .5, u)
	var out := Vector3(sin(yaw) * cos(pit), sin(pit), cos(yaw) * cos(pit))
	var eye := false
	if not room and o < .5 and c.pitch < .34 and c.show < .5 and q < .4 and c.sky < .05: # low down there is no rising over things: it stops short of them
		var free := d
		var clear := d
		var brow := -9. # the steepest line of sight so far that the land leaves open, from your knees
		for i in range(1, int(d * 4.) + 2):
			var f: Vector3 = at + out * (i / 4.)
			var far_ := Vector2(f.x - at.x, f.z - at.z).length()
			brow = maxf(brow, (Place.ground(f.x, f.z) + .05 - (at.y - 1.2)) / far_)
			if clear == d and i > 10 and sky_ < .5 and (f.y - at.y + 1.2) / far_ < brow: # from here on the hill would hide you
				clear = (i - 1) / 4.
			if f.y < maxf(Place.top(f.x, f.z), Place.water(f.x, f.z)) + .22:
				free = (i - 1) / 4.
				break
		c.clear = lerpf(c.get("clear", d), clear, k.call(7.)) # comes closer gently, as nothing would be walked through
		free = minf(free, c.clear)
		c.free = minf(lerpf(c.free, free, k.call(5.)), free)
		eye = c.free < 1.2 # with your back to a wall you look out through your own eyes
		d = 0. if eye else minf(d, c.free)
	else:
		c.free = d
		c.clear = d
	P.fig.root.visible = not (eye and story.arrival.eye < .05 and title.boarding.quay == null) and not title.nobody() # on a boat the camera is the boat's
	if eye:
		at = P.fig.root.position + Vector3(0, 1.02 if P.act == "sit" else 1.05, 0) - Vector3(out.x, 0, out.z) * .1
	cam.position = at + out * d
	c.sky = lerpf(c.get("sky", 0.), 1. if P.fig.lie_t > 2.5 and not room and not held and not talking and not book.visible and not c.wide else 0., k.call(1.1))
	if c.sky > .002: # from beside the feet, over the face, to the clouds and the stars
		var u := smoothstep(0., 1., c.sky)
		var fwd := Vector3(sin(P.a), 0, cos(P.a))
		var me_: Vector3 = P.fig.root.position + Vector3(0, P.fig.bed, 0)
		cam.position = cam.position.lerp(me_ + fwd * 3.9 + Vector3(0, .8, 0) + Vector3(fwd.z, 0, -fwd.x) * 1.1, u)
		at = at.lerp(me_ - fwd * 1.2 + Vector3(0, 1.22, 0), u)
	if title.visible:
		title.look(cam, dt)
		return
	cam.look_at(at if not eye else at - out)
	if cards.near > .002:
		cards.look(cam, dt)
	if yut.near > .002:
		yut.look(cam, dt)
	story.visit.look(cam)
	story.tales.look(cam)
	story.stay.frame(cam)
	story.errand.look(cam)
	snap.look(cam)
	harvest.look(cam)
	if eye:
		cam.rotation.x = -c.pitch
	elif sky_ > .001 and c.sky < .5:
		cam.rotation.x = lerpf(cam.rotation.x, -minf(c.pitch, .07), sky_ * (1. - c.sky))
	if not eye:
		make_room(dt, now)
	c.d = d
	c.o = o
	if room and shop.id != "lens": # up in the glass room it is the island's own camera
		return
	var a := sky.cam_attr
	c.going = lerpf(c.get("going", 0.), 1. if P.v > .8 and not talking else 0., k.call(2.2)) # on the way you see where you are going; when you stop, whoever is before you stands out
	a.dof_blur_amount = lerpf(lerpf(.07, .022, c.going), .045, o) * (1. - minf(1., sky_ * 2.6))
	a.dof_blur_far_enabled = sky.quality < 2 and o < .5 and sky_ < .35 and not (snap.on() and snap.bare)
	a.dof_blur_near_enabled = a.dof_blur_far_enabled
	a.dof_blur_far_distance = d + 5. # whoever is near you stays clear; only the scenery behind goes soft
	a.dof_blur_far_transition = d * .9 + 2.
	a.dof_blur_near_distance = d * .42
	a.dof_blur_near_transition = d * .3
	story.arrival.look(cam)
	story.beam.look(cam)
	if not room:
		sky.sun.directional_shadow_max_distance = d + 34. + 60. * o

func labels(dt := 0.) -> void:
	var vis: bool = not title.visible and c.o < .25 and c.get("sky", 0.) < .3 and not talking and not book.visible
	var i := 0
	for o in [P, G]:
		var l: Label = hud.tags[i]
		var at: Vector3 = o.fig.root.position + Vector3(0, [2.2, 2.2][i] if o == P and P.fig.parts.umbrella.visible else [1.82, 2.05][i], 0)
		l.visible = vis and story.arrival.eye < .3 and not cam.is_position_behind(at) and not (o == P and nap.step != "") and not cards.on and not yut.on
		l.position = cam.unproject_position(at) - l.size * Vector2(.5, 1.)
		i += 1
	hud.lay_signs(cam, c.wide and c.o > .9)
	for p in crowd:
		var at: Vector3 = p.fig.root.position + Vector3(0, 1.82, 0)
		p.tag.visible = vis and not yut.on and not story.arrival.eye > .3 and not (p.get("secret", false) and p.act == "sit" and not story.running()) and not cam.is_position_behind(at) and at.distance_to(P.fig.root.position) < 16.
		p.tag.position = cam.unproject_position(at) - p.tag.size * Vector2(.5, 1.)
	var map: bool = c.wide and c.o > .9
	_sought(map)
	for w in net.mates: # the others by name, and on the map wherever they are
		var q: Mate = net.mates[w]
		_name(q.tag, q.here and (vis and q.fig.root.visible and q.p.distance_to(P.p) < 40. or map and (q.p.x < Place.ROOMS_AT or Shop.inside_at(q.p) != "")), q.fig.root.position + Vector3(0, 2.2 if q.fig.parts.umbrella.visible else 1.5 if q.is_.act == "sit" else 1.82, 0) if not map else shop.on_map(q.p), map)
	if homes.sleeper:
		var r: Node3D = homes.sleeper.fig.root
		_name(homes.sleeper.tag, vis and not map, r.position + Vector3(-sin(r.rotation.y) * .42, 1.12, -cos(r.rotation.y) * .42), false)
	if net.on():
		_name(hud.tags[0], hud.tags[0].visible or map, P.fig.root.position + Vector3(0, 1.82, 0) if not map else shop.on_map(P.p), map)
		if map: # friends who stand together are listed, not piled
			var laid: Array[Rect2] = []
			for l: Label in [hud.tags[0]] + net.mates.values().map(func(q): return q.tag):
				if l.visible:
					for _i in laid.size():
						for r in laid:
							if r.intersects(Rect2(l.position, l.size)):
								l.position.y = r.end.y + 2.
					laid.append(Rect2(l.position, l.size))
	hud.peep_at(cam)
	hud.hearts_at(cam, dt, not book.visible and not c.wide) # never over the notebook, nor from the far side of the island
	hud.hold(book.visible)
	hud.names = func(w: String) -> Array: return (crowd.filter(func(p): return p.who != w and p.tag.visible).map(func(p): return Rect2(p.tag.position, p.tag.size))
		+ net.mates.values().filter(func(q): return q.tag.visible).map(func(q): return Rect2(q.tag.position, q.tag.size)) + hud.tags.slice(0, 2).filter(func(l): return l.visible and not (w == "gabung" and l == hud.tags[1])).map(func(l): return Rect2(l.position, l.size)))
	hud.bubbles_at(func(w):
		if hud.sheets[w].has_meta("friend_chat") and (net.chat._occupied() or hud.sheets[w].get_meta("room") != net.chat.room()):
			return null
		var f: Figure = P.fig if w == me.who else net.mates[w].fig if net.mates.has(w) and net.mates[w].here else null if net.mates.has(w) else body_of(w)
		var low: bool = f != null and (P.act if w == me.who else str(net.mates[w].is_.act) if net.mates.has(w) else "idle") == "sit"
		var at: Vector3 = f.root.position + Vector3(0, 1.74 if low else 2.05, 0) if f else Vector3.ZERO
		if w == "echo":
			at = story.echo
			return null if c.o > .25 or cam.is_position_behind(at) else cam.unproject_position(at).clamp(Vector2(90, 120), hud.root.size - Vector2(90, 160))
		return null if f == null or not f.root.visible or c.o > .25 or title.visible or cam.is_position_behind(at) or at.distance_to(P.fig.root.position) > 26. else cam.unproject_position(at))
	hud.wide.visible = c.wide and c.o > .5
	hud.icons.deco.visible = homes.mine()
	hud.icons.snap.visible = frames.mine().cam
	hud.icons.ride.visible = ride.mine() and not shop.inside()
	hud.icons.ride.button_pressed = ride.on()
	hud.icons.deco.button_pressed = homes.deco
	hud.icons.map.visible = not shop.inside()
	hud.tell(sky.time, sky.weather, purse.mine().beom)
	var n := nearest() if started and story.arrival.eye < .05 and not title.visible and not nap.after.is_valid() and not cards.on and not yut.on and not talking and not c.wide and not book.visible else []
	hud.act.visible = not n.is_empty() and not hud.moods.visible and (c.get("sky", 0.) < .5 or story.errand.up())
	if n:
		hud.act.text = "E   " + n[1]
		hud.act.modulate = Color(1.25, 1.1, .7) if n[0] == "hook" else Color.WHITE
	hud.act2.visible = hud.act.visible and sea.other() != ""
	if hud.act2.visible:
		hud.act2.text = "G   " + sea.other()
	for q in [[hud.act, -1., hud.act2], [hud.act2, 1., hud.act]]: # side by side
		var off: float = q[1] * (q[2].size.x + 14.) * .5 if hud.act2.visible else 0.
		q[0].offset_left = off
		q[0].offset_right = off

const SHORE := 2.4 # the plaza's height, where the weather was first hung
func _name(l: Label, yes: bool, at: Vector3, pin: bool) -> void:
	l.visible = yes and not cam.is_position_behind(at)
	l.position = cam.unproject_position(at) - l.size * Vector2(.5, 1.)
	l.z_index = 5 if pin else 0
	l.modulate = Color(1.35, .95, .7) if pin else Color.WHITE
func tick(dt: float, now := false) -> void:
	sky.step(dt, Vector3(c.x, 0. if shop.inside() else maxf(0., c.y - 1.55 - SHORE), c.z), c.o) # rain begins above your head on the mountain too
	if shop.going.is_empty() and not story.arrival.stage in ["boat", "land"] and title.boarding.quay == null:
		move_player(dt)
	else:
		P.v = 0.
		turn(P, dt, 12.)
	shop.step(dt)
	season.step(dt)
	post_round(dt)
	guests.step(dt)
	flock.step(dt)
	story.step(dt)
	title.boarding.step(dt)
	var indoors := shop.inside()
	var glow := 0. if indoors else sky.glow # nobody needs a lantern or a scarf under a roof
	var cold := sky.snow > .35 and not indoors
	var pours := sky.rain > .3 and not indoors
	move_gab(dt)
	var pt := P.fig.parts
	pt.scarf.visible = cold
	pt.umbrella.visible = pours and not story.seeds.cover and not damp.caught and not P.act in ["fish", "eat", "dance", "sit", "lean", "push", "haul", "work", "tune", "swim", "ride"] and not haul.busy() and tea == 0 and P.fig.tool_k == "" and title.boarding.page == "" or book.under()
	pt.rod.visible = false
	sea.step(dt)
	_spin(dt)
	if book.mirror():
		P.want = c.yaw + [0., 1.25, PI, -1.25][turned]
	P.fig.cast = sea.pose
	pt.bun.visible = P.act == "eat" and P.fig.food == "bun"
	if not mate.is_empty():
		mate.fig.say = how if talking and hud.box.visible and typed < full.length() and not book.visible else 0
	for o in [P, G]:
		var y := Place.walk_y(o.p.x, o.p.y)
		var r: Node3D = o.fig.root
		o.slip = Vector2.ZERO if now else o.slip * exp(-dt * 7.)
		var nose: Vector2 = o.p + Vector2(sin(o.a), cos(o.a)) * .28
		var next := Place.stair(nose.x, nose.y) if o.v > .3 and o.hop.is_empty() else {}
		if next and next.y - y < .34: # up, and quicker than down, before the leading foot meets the next step
			y = maxf(y, next.y)
		if o.hop: # an arc that clears the edge, whichever way it goes
			var u := clampf((o.hop.t - HOP[0]) / HOP[1], 0., 1.)
			y = lerpf(o.hop.y0, o.hop.y1, smoothstep(0., .8, u) if o.hop.y1 > o.hop.y0 else smoothstep(.25, 1., u)) + .3 * 4. * u * (1. - u)
		if o == P and (play.wet or not play.dip.is_empty()): # the water carries you
			y = play.y
		r.position = Vector3(o.p.x + o.slip.x, y if now or o.hop or o == P and (play.wet or not play.dip.is_empty()) else lerpf(r.position.y, y, 1. - exp(-dt * (24. if next and r.position.y < y else 16.))), o.p.y + o.slip.y)
		var flight := Place.stair(o.p.x, o.p.y) if o.hop.is_empty() else {}
		o.fig.climb = flight.up.dot(Vector2(sin(o.a), cos(o.a))) if flight else 0.
		o.fig.rung = flight.u if flight else 0.
		r.rotation.y = o.a + (TAU * smoothstep(0., 1., spin) if o == P else 0.)
	ride.run(dt)
	ride.carry(dt)
	if ride.busy():
		P.fig.climb = 0.
	var near := P.p.distance_to(G.p) < 3.4
	var look := func(o: Body, q: Body) -> float: return 0. if snap.on() else angle_difference(o.a, atan2(q.p.x - o.p.x, q.p.y - o.p.y)) if near and o.act == "idle" else 0.
	var a := P.fig.update(dt, 0. if ride.busy() else P.stride, P.act, 1. if pt.umbrella.visible else 0., ride.gaze() if ride.busy() else look.call(P, G), glow)
	var b := G.fig.update(dt, G.v, "dance" if G.act == "spin" else G.act, 0. if G.act in ["dance", "spin", "sit"] or sky.glow < .25 else .55 if G.v > .5 else 1., look.call(G, P), sky.glow)
	for p in crowd:
		var d := P.p.distance_to(Vector2(p.fig.root.position.x, p.fig.root.position.z))
		p.fig.root.visible = d <= (30. if indoors else 200.)
		if d > (30. if indoors else 200.): # in another room, or out on the island
			p.near = false
			p.hi = 0.
			continue
		var see: float = angle_difference(p.fig.root.rotation.y, atan2(P.p.x - p.fig.root.position.x, P.p.y - p.fig.root.position.z)) if d < 3.6 else 0.
		p.fig.parts.scarf.visible = cold and not Faces.warm(p.who, p.fig.wears.get("coat", ""))
		var lit: bool = Figure.LANTERNS.has(p.who) and glow > .25
		p.fig.parts.umbrella.visible = pours and not (p.who == Glint.WHO and story.days.glint.there()) and not (story.seeds.cover and p.who == Seeds.WHO) and p.act != "dance" and not Figure.LANTERNS.has(p.who)
		var home: float = p.home if p.act == "sit" else atan2(P.p.x - p.p.x, P.p.y - p.p.y) if talking and mate.who == p.who and not story.visit.view and not story.busy_with(p.who) else p.home
		if snap.has(p.who):
			see = clampf(angle_difference(p.fig.root.rotation.y, snap.toward(p.p)), -.7, .7)
			home = p.home if p.act == "sit" else snap.toward(p.p)
		if lights.gaze(p):
			home = atan2(Lights.SKY[0].x - p.p.x, Lights.SKY[0].z - p.p.y)
		if care.has(p.who) and p.act != "sit":
			home = atan2(P.p.x - p.p.x, P.p.y - p.p.y)
		p.fig.root.rotation.y = lerp_angle(p.fig.root.rotation.y, home, 1. - exp(-dt * 6.))
		p.hi = maxf(0., p.hi - dt)
		if d < 3.4 and not p.near:
			p.hi = 1.8
		p.near = d < (4.4 if p.near else 3.4)
		p.fig.update(dt, p.get("v", 0.), "sit" if p.act == "sit" else "idle" if p.fig.feel_on else "wave" if p.hi > 0. else "idle" if p.act == "wave" else p.act, 1. if p.fig.parts.umbrella.visible or lit else 0., see, glow)
	net.step(dt)
	news.step(dt)
	trade.step(dt)
	feast.step(dt)
	damp.step(dt)
	bite.step(dt)
	hearth.step(dt)
	eaves.step(dt)
	meal.step(dt)
	hall.step(dt)
	parcel.step(dt)
	album.step(dt)
	snap.step(dt)
	AlbumPage.step(book)
	paint.step(dt)
	spring.step(dt)
	lights.step(dt)
	harvest.step(dt)
	letters.step(dt)
	welcome.step(dt)
	morrow.step(dt)
	Faces.step(self)
	renew.step(dt)
	_catching(dt)
	haul.step(dt)
	homes.step(dt)
	frames.step()
	nap.run(dt)
	stamps.run(dt)
	cards.run(dt)
	yut.run(dt)
	play.step(dt)
	if P.fig.clip == "sip" and not sipped and P.fig.clip_t > 1.3: # now it is at the lips
		sipped = true
		tea -= 1
	if tea == 0 and P.fig.cup and P.fig.clip != "sip": # the last of it
		P.fig.hold_cup(false)
		P.fig.smile = 1.6
	carry.step(dt)
	dawn += dt
	if dawn > 20.: # a new day puts out new things
		dawn = 0.
		if carry.pick.is_empty():
			carry.lay()
		if play.job.is_empty():
			play.lay()
	if a != P.step:
		P.step = a
		if P.stride > 1. and P.hop.is_empty():
			footstep(P, 1.)
	if b != G.step:
		G.step = b
		if G.v > .7:
			footstep(G, 1.25)
	if sky.lie < .4:
		prints.multimesh.visible_instance_count = 0
		pi_ = 0
	sea.draw(dt)
	if sea.phase == "show":
		P.want = c.yaw # turn and show it
	hud.reel_at(sea.reel, cam.unproject_position(P.fig.root.position + Vector3(0, .9, 0)))
	var now_in := Place.region(P.p)
	if now_in != area:
		area = now_in
		if started and not c.wide:
			hud.enter(area)
	hud.where_t = maxf(0., hud.where_t - dt)
	hud.where.modulate.a = clampf(minf(hud.where_t, 3.2 - hud.where_t) * 2.5, 0., 1.) if not talking and not book.visible and not title.visible and story.arrival.eye < .3 else 0.
	story.arrival.settle()
	title.boarding.settle()
	story.beam.settle()
	RenderingServer.global_shader_parameter_set("g_player", P.fig.root.position + Vector3(0, .8, 0))
	RenderingServer.global_shader_parameter_set("g_cut", 1. if c.o < .15 and not indoors else 0.)
	hud.note_step(dt, talking or book.visible)
	hud.talk_step(dt)
	if toast_t > 0.:
		toast_t -= dt
		hud.toast.visible = toast_t > 0.
	if hint_t > 0.:
		hint_t -= dt
		hud.hint.visible = hint_t > 0. and hud.talk_log.get_child_count() < 3 and not talking and not hud.typing() and not yut.on and not cards.on
	if talking and typed < full.length():
		var from := int(typed)
		typed = minf(full.length(), typed + dt * 34.)
		for i in range(from, int(typed)):
			if full[i] == "?":
				P.fig.tilt = 1.
			elif full[i] in ".!" and P.fig.nod < .2:
				P.fig.nod = 1.
		hud.line.text = laid.substr(0, int(typed))
	move_cam(dt, now)
	labels(dt)

func _process(raw: float) -> void:
	if has_node("Probe"):
		return
	tick(minf(raw, .05))
	var f := Engine.get_frames_per_second()
	hud.fps.text = "지금 초당 %d장 그리고 있어요" % f
	# Drops the picture a level if this PC cannot keep up; a choice by hand stays.
	if auto and Time.get_ticks_msec() > 6000:
		slow = slow + raw if raw > .03 else maxf(0., slow - raw * .7)
		if slow > 3. and sky.quality < 2:
			slow = 0.
			quality(sky.quality + 1)

## What was made but never came to be shown goes too. A release build trips over things left lying about when it shuts.
func _exit_tree() -> void:
	for n in [hud.card, hud.card2, hud.gained, hud.peep_, hud.gift_, hud.line_in, hud.talk_log, hud.here, title.code]:
		if is_instance_valid(n) and n.get_parent() == null:
			n.free()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and kept():
		hud.menu.visible = false
		shut()
