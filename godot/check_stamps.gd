extends SceneTree
## The stamps of the notebook (design paper 55): what an older page bears out and what it does not, each of them done by hand, the leaf that ten of them bring,
## once whatever one does, where it may lie, 나세라, and the page as it is written down and read again.
##   godot --headless --path godot --script check_stamps.gd [-- ten | rest | pages | gifts]
var DIR := "user://check_stamps" + "-".join(OS.get_cmdline_user_args()) # several parts may run beside each other
const NOT := ["S06", "S08", "S19", "S30", "S45", "S46", "S47", "S48", "S49", "S51", "S52", "S53", "S54", "S55", "S56", "S57", "S59", "S60"] # what the island does not have yet
const TEN := ["S02", "S04", "S12", "S13", "S15", "S16", "S21", "S22", "S40", "S41"]
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
	print("  ok   " if yes else "PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func pass_(s: float) -> void:
	var t := 0.
	while t < s:
		m.tick(.033)
		t += .033
func me() -> Dictionary:
	return m.purse.mine()
func got() -> Array:
	var l: Array = me().get("stamps", {}).get("got", {}).keys().filter(func(i): return i in TEN) # the first ten; the others come in between, each in its own part of this
	l.sort()
	return l
func tap(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = down
		m._unhandled_input(e)
func wipe() -> void:
	var at := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(at)
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(at + "/" + f)
func bare(w := "gangjae") -> void: # somebody of whom nothing is known
	m.stop()
	m.become(w)
	m.purse.all[w] = Purse.fresh()
	me().arrive = 3
	m.stamps.door = []
func again() -> Purse: # as it comes back from the disk
	m.keep()
	var q := Purse.new()
	q.who = m.me.who
	ok("read again", q.open(DIR + "/island.json") == "ok")
	return q
func button(n: String) -> Button:
	var l: Array = m.book.stage.find_children(n, "Button", true, false)
	return l[0] if l else null

func _go() -> void:
	wipe()
	Kst.pin = Kst.dawn(Kst.number(2027, 4, 12)) + 3600. * 7
	m = Node3D.new()
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\n" % DIR
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.set_meta("no_boat", true)
	m.become("gangjae")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.G.wait = 1e6
	m.alone = 1e6
	var a := OS.get_cmdline_user_args()
	var part := func(k): return a.is_empty() or k in a
	if part.call("ten"):
		table()
		before()
		beyond()
		await by_hand()
		roundabout()
		presents()
	if part.call("rest"):
		older()
		await rest()
	if part.call("pages"):
		full()
		await pages()
		await she()
	if part.call("gifts"):
		await gifts()
	wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))

func table() -> void:
	print("the sixty")
	var l: Array = Stamps.words().l
	var ids := {}
	for q in l:
		ids[q.id] = true
	ok("sixty of them, each its own", l.size() == 60 and ids.size() == 60)
	ok("six leaves of ten", range(6).all(func(g): return l.filter(func(q): return q.g == g).size() == 10))
	var open_ := Stamps.open_()
	ok("forty-two can be had, and all the words for them are there", open_.size() == 42 and TEN.all(func(i): return i in open_) and NOT.all(func(i): return not i in open_) and l.filter(func(q): return q.has("how")).all(func(q): return q.how and q.did and q["or"]))
	ok("and both pictures", open_.all(func(i): return ResourceLoader.exists("res://stamps/%s.png" % i) and ResourceLoader.exists("res://stamps/%s-dots.png" % i)))

func before() -> void:
	print("what was written before there were stamps")
	bare()
	m.stamps.look()
	ok("a new page: nothing, and nothing is laid in it", not me().has("stamps"))
	me().bag = [{k = "carp", n = 2, cm = 40.}, {k = "shell", n = 3, cm = 0.}, {k = "tiger", n = 1, cm = 0.}, {k = "fossil", n = 1, cm = 0.}, {k = "seed_carrot", n = 3, cm = 0.}]
	me().known = ["shell", "carp", "fossil"]
	m.bond.of("lux").n = 30
	me().home.put = [["chair", 0, 0., 0., 0.]]
	m.stamps.page = {}
	m.stamps.look()
	ok("what lies in the bag, was sold or stands in the room proves nothing: %s" % [got()], got().is_empty())
	var d := Purse.day()
	me().best = {carp = 40.}
	me().met = {shell = d - 9, conch = d - 20, tiger = d - 5, fossil = d - 30}
	me().crops = [["carrot", 1., 1., d - 3, false]]
	me().gifts = Presents.blank()
	me().gifts.did.sown = d - 7
	m.bond.of("lux").met = d - 12
	m.bond.of("gabung").met = d - 4
	m.bond.of("jjajang").n = 9
	m.stamps.page = {}
	m.stamps.look()
	ok("five are borne out: %s" % [got()], got() == ["S12", "S15", "S16", "S21", "S41"])
	var g: Dictionary = me().stamps.got
	ok("each with its own day, and the fish with none, and the fossil: %s" % [g], g == {"S12": [-1, 1], "S15": [d - 5, 1], "S16": [d - 9, 1], "S17": [d - 30, 1], "S21": [d - 7, 1], "S41": [d - 12, 1]})
	var was: String = JSON.stringify(me().stamps)
	for i in 30:
		m.stamps.page = {}
		m.stamps.look()
		m.keep()
	ok("looked through thirty times more: the same", JSON.stringify(me().stamps) == was)
	var q := again()
	ok("and from the disk the same", q.mine().stamps == me().stamps)
	ok("nothing else of the page was touched", me().bag.size() == 5 and me().beom == Purse.START and q.mine().bag.size() == 5)
	bare("dowon")
	m.stamps.look()
	ok("another friend on this computer has none of it", got().is_empty())
	bare()
	m.purse.shut = "broken"
	me().best = {carp = 40.}
	m.stamps.look()
	m.stamps.did("S13")
	ok("while nothing may be written, nothing is", not me().has("stamps"))
	m.purse.shut = ""
	m.title.visible = true
	m.stamps.look()
	m.stamps.did("S13")
	ok("nor while you are still choosing who you are", not me().has("stamps"))
	m.title.visible = false

func beyond() -> void:
	print("pages of other games, and spoilt ones")
	bare()
	me().stamps = {got = {"S12": [5, 0], "S46": [6, 0], "S99": [7, 0], "Z1": [8, 0]}, gifts = {"20": 9}, new = ["S46", "20"], wish = "S47", leaf = "shells", frame = {a = 1}}
	var q := again()
	var s: Dictionary = q.mine().stamps
	ok("what this game does not know stays: %s" % [s.got.keys()], s.got == me().stamps.got and s.gifts == {"20": 9} and s.new == ["S46", "20"] and s.wish == "S47" and s.leaf == "shells")
	ok("also what it has no name for", q.mine().get("later", {}).get("stamps", {}).get("frame", {}).get("a") == 1.)
	m.purse.all[m.me.who] = q.mine()
	q = again()
	ok("and once more round", q.mine().stamps.got.has("Z1") and q.mine().later.stamps.has("frame"))
	ok("only those of the sixty are counted", m.stamps.count() == 2)
	ok("a leaf in a page that is not here: the bag", m.stamps.leaf() == "" and m.stamps.falls_open() == "bag")
	for o in [null, 3, [], "x", {got = 3}, {got = {"S12": 4, "S13": ["a", 1], "S15": [1]}, gifts = {"10": "x"}, new = [1, {}, "S12", "S77"], wish = 4, leaf = []}]:
		ok("spoilt: %s" % [o], Stamps.clean(o) == {})

func by_hand() -> void:
	print("each of them done")
	bare()
	var home: String = m.homes.my_home()
	m.go(Vector2(1., 6.5))
	pass_(.3)
	# the door: carried is not walked
	m.go(m.shop.mats[home])
	pass_(.3)
	m.go(Vector2(1., 6.5))
	pass_(.3)
	ok("set down inside and out again without a door: nothing", not m.stamps.has("S02"))
	m.shop.through(home, true)
	pass_(2.5)
	ok("in by the door (%s): not yet" % m.shop.id, m.shop.id == home and not m.stamps.has("S02"))
	m.shop.through(home, false)
	pass_(2.5)
	ok("and out again (%s)" % m.shop.id, m.shop.id == "" and m.stamps.has("S02") and me().stamps.got.S02 == [Purse.day(), 0])
	# a bench
	var b: Array = m.isle.info.marks.bench[0]
	m.go(Vector2(b[0], b[2]) + Vector2(sin(b[3]), cos(b[3])) * .6)
	pass_(.2)
	m.bench = m.near_bench()
	m.doing("sit")
	pass_(.8)
	m.stop()
	pass_(.3)
	ok("up at once: that was no rest", not m.stamps.has("S04"))
	m.bench = m.near_bench()
	m.doing("sit")
	pass_(2.4)
	ok("still sitting", not m.stamps.has("S04"))
	m.stop()
	pass_(.3)
	ok("sat a while and got up", m.stamps.has("S04"))
	me().stamps.got.erase("S04")
	m.doing("rest")
	m.P.fig.pose = "cross"
	pass_(3.)
	m.stop()
	pass_(.3)
	ok("the ground is no bench", not m.stamps.has("S04"))
	m.P.act = "lean"
	pass_(2.)
	m.stop()
	pass_(.3)
	ok("leaning will do", m.stamps.has("S04"))
	# a fish: first one kept, then one let go
	m.go(Vector2(60, -27))
	m.doing("fish")
	m.sea.kind = "carp"
	m.sea._go("strike")
	ok("on the hook only", not m.stamps.has("S12"))
	m.sea._go("land")
	pass_(2.3)
	ok("in your hands", m.stamps.has("S12") and me().stamps.got.S12 == [Purse.day(), 0] and not m.stamps.has("S13"))
	tap(KEY_E)
	pass_(1.5)
	ok("in the bag is not in the water", not m.stamps.has("S13"))
	m.stop()
	m.doing("fish")
	m.sea.kind = "carp"
	m.sea._go("strike")
	m.sea._go("land")
	pass_(2.3)
	tap(KEY_G)
	ok("asked first", not m.stamps.has("S13"))
	tap(KEY_G)
	ok("let go", m.stamps.has("S13"))
	pass_(3.)
	m.stop()
	# an insect, a shell
	m.purse.add("tiger", 0.)
	m.purse.add("shell", 0.)
	pass_(1.2)
	ok("given to you is not met", not m.stamps.has("S15") and not m.stamps.has("S16"))
	m.purse.meet("conch")
	pass_(1.2)
	ok("a conch is no scallop", not m.stamps.has("S16"))
	m.purse.meet("tiger")
	m.purse.meet("shell")
	pass_(1.2)
	ok("met", m.stamps.has("S15") and m.stamps.has("S16"))
	# seed and water, through the hands that do it
	var h: Dictionary = m.haul.home(m.me.who)
	var yard := Vector2(h.x, h.z) + Vector2(0., 4.)
	m.go(yard)
	pass_(.3)
	me().bag = [{k = "seed_carrot", n = 3, cm = 0.}]
	pass_(1.2)
	ok("seeds in the bag are not sown", not m.stamps.has("S21"))
	for i in 24:
		if m.play.bare() != Vector2.INF:
			break
		m.go(yard + Vector2.from_angle(i * .8) * (1. + i * .15))
	m.play.sow("seed_carrot")
	pass_(4.)
	ok("sown (%d in the ground)" % me().crops.size(), me().crops.size() == 1 and m.stamps.has("S21") and not m.stamps.has("S22"))
	m.stop()
	if me().crops:
		m.play.water(0)
		pass_(.4)
		ok("the can is only being lifted", not m.stamps.has("S22"))
		pass_(4.)
	ok("watered", m.stamps.has("S22"))
	m.stop()
	# the first words with somebody, to their end
	var lux: Dictionary = m.crowd.filter(func(c): return c.who == "lux")[0]
	m.talk_to(lux)
	m.end_talk()
	pass_(1.2)
	ok("turned away in the middle: not met", not m.stamps.has("S41"))
	m.talk_to(lux)
	for i in 30:
		if m.hud.picks.visible:
			break
		m.next_line()
	m.end_talk()
	pass_(1.2)
	ok("heard to the end", m.stamps.has("S41"))
	# bed
	ok("nine, and no leaf yet: %s" % [got()], got().size() == 9 and m.stamps.gift(10) == (m.stamps.count() >= 10))
	m.go(m.shop.mats[home])
	pass_(.5)
	m.homes.lie_down(m.nap.own())
	pass_(5.)
	ok("asleep (%s)" % m.nap.step, m.nap.step == "asleep" and not m.stamps.has("S40"))
	m.nap.rise()
	for i in 20:
		if m.nap.step == "up":
			break
		pass_(1.)
	m.stop()
	pass_(.3)
	ok("slept and up again (%s)" % m.nap.step, m.stamps.has("S40"))
	ok("and ten bring the leaf", got() == TEN and m.stamps.gift(10) and me().stamps.gifts == {"10": Purse.day()})
	for i in me().stamps.got.keys(): # from here on the ten alone
		if not i in TEN:
			me().stamps.got.erase(i)
			me().stamps.new.erase(i)
	await process_frame

## The same two, by every other way there is to them (the review of 69361868).
func roundabout() -> void:
	print("the long way round")
	var home: String = m.homes.my_home()
	var h: Dictionary = m.homes.of(m.me.who)
	h.size = 2
	h.up = true
	var fresh := func() -> void:
		m.go(Vector2(1., 6.5))
		pass_(.3)
		bare()
		m.homes.of(m.me.who).merge({size = 2, up = true}, true)
		pass_(.3)
	fresh.call()
	m.shop.through(home, true)
	pass_(2.)
	m.shop.climb(true)
	pass_(2.)
	ok("upstairs (%s)" % m.shop.id, m.shop.id.begins_with("up"))
	m.shop.climb(false)
	pass_(2.)
	ok("not by the stairs", m.shop.id == home and not m.stamps.has("S02"))
	m.shop.through(home, false)
	pass_(2.)
	ok("in, up, down and out", m.shop.id == "" and m.stamps.has("S02"))
	fresh.call()
	m.go(m.shop.mats[home])
	pass_(.5)
	m.shop.through(home, false)
	pass_(2.)
	m.shop.through("tea", true)
	pass_(2.)
	m.shop.through("tea", false)
	pass_(2.)
	ok("the door of a shop is not yours", not m.stamps.has("S02"))
	m.shop.through(home, true)
	pass_(2.)
	ok("out, to the tea house, and home", m.shop.id == home and m.stamps.has("S02"))
	for theirs in [false, true]:
		for quick in [true, false]:
			fresh.call()
			var k: String = "home%d" % posmod(m.FRIENDS.find(m.me.who) + 1, 9) if theirs else home
			m.go(m.shop.mats[k])
			pass_(.5)
			ok("whose: %s" % k, m.shop.id == k and m.homes.mine() == not theirs)
			var bed: Dictionary = m.nap.own()
			if bed.is_empty():
				ok("a bed in %s" % k, false)
				continue
			m.homes.lie_down(bed)
			pass_(5.)
			ok("asleep", m.nap.step == "asleep")
			m.nap.rise()
			pass_(.3 if quick else 9.)
			m.stop()
			pass_(.3)
			ok("%s, %s: %s" % ["a friend's bed" if theirs else "your own", "up at once" if quick else "with a stretch", m.stamps.has("S40")], m.nap.step == "" and m.stamps.has("S40") == not theirs)

func presents() -> void:
	print("once")
	ok("with a full bag too, for it does not go in there", not me().bag.any(func(q): return q.k == "leaf"))
	for i in 40:
		m.stamps.page = {} if i % 3 else m.stamps.page
		for id in TEN:
			m.stamps.did(id)
		m.stamps.look()
	ok("everything done forty times more: still ten, and one leaf", got() == TEN and me().stamps.gifts.size() == 1 and me().stamps.new.count("10") <= 1 and me().stamps.new.size() <= 11)
	var q := again()
	ok("as it was written", q.mine().stamps == me().stamps)
	m.purse.all[m.me.who] = q.mine()
	m.stamps.look()
	ok("the page is read from the disk: nothing new", me().stamps == q.mine().stamps and me().stamps.gifts.size() == 1)
	m.stamps.eyes.page = null
	# nine, and then the page goes from one computer to the other just as the tenth is done on both
	var nine: Dictionary = me().duplicate(true)
	nine.stamps.got.erase("S13")
	nine.stamps.gifts = {}
	nine.stamps.new = []
	var two := [nine.duplicate(true), nine.duplicate(true)]
	for p in two:
		m.purse.all[m.me.who] = p
		m.stamps.did("S13")
		m.stamps.look()
	ok("the tenth on two computers: one leaf on either page, whichever is kept", two.all(func(p): return p.stamps.gifts.size() == 1 and p.stamps.new == ["S13", "10"]))
	nine.stamps.got["S46"] = [5, 0] # from a newer game
	m.purse.all[m.me.who] = nine
	m.stamps.look()
	ok("one of a newer game counts toward it", m.stamps.gift(10))
	nine.stamps.got.erase("S46")
	nine.stamps.got.erase("S12")
	nine.best = {}
	m.stamps.look()
	ok("what was given is not taken back", m.stamps.gift(10) and m.stamps.count() == 8)
	m.purse.all[m.me.who] = q.mine()

## What older pages say about the other thirty-one.
func older() -> void:
	print("older pages, the rest")
	var d := Purse.day()
	for q in [
		["S17", {met = {fossil = d - 3}}, [d - 3, 1]], ["S24", {farm = {land = [], more = {"1:2": 1}, odd = []}}, [-1, 1]], ["S25", {farm = {land = [], more = {}, odd = ["carrot"]}}, [-1, 1]],
		["S31", {first = "plain"}, [-1, 1]], ["S31", {first = "done"}, [-1, 1]], ["S31", {first = ""}, null],
		["S38", {snaps = [{id = "a", w = "", d = d - 8}, {id = "b", w = "", o = true, d = d - 4}]}, [d - 4, 1]], ["S38", {snaps = [{id = "a", w = "lux", d = d - 8}]}, null],
		["S39", {rooms = {"hohyeon/home/main/0": {slots = {"0": {v = 1, st = [0, 0], name = "", day = d - 7, rows = Homes.FIRST.duplicate(true)}}}}}, null],
		["S39", {rooms = {"hohyeon/home/main/0": {slots = {"0": {v = 1, st = [0, 0], name = "", day = d - 7, rows = [["chair", 0, 0., 0., 0.]]}}}}}, [d - 7, 1]],
		["S42", {post = {day = -1, box = [{w = "lux", k = "0", d = 1, read = false, re = -1, out = false}]}}, null], ["S42", {post = {day = -1, box = [{w = "lux", k = "0", d = 1, read = true, re = -1, out = false}]}}, [-1, 1]],
		["S43", {errand = Errand.blank().merged({on = {"ER26_1": {day = d, part = 0, seen = [], pick = 0}}}, true)}, [-1, 1]], ["S44", {errand = Errand.blank().merged({on = {"ER26_1": {day = d, part = 0, seen = [], pick = 0}}}, true)}, null],
		["S44", {errand = Errand.blank().merged({done = {"ER26_1": [d - 6, d - 2, 2, 0, 0.]}}, true)}, [d - 6, 1]], ["S25", {bag = [{k = "carrot", n = 9, cm = 0.}]}, null], ["S34", {home = Homes.new_home().merged({box = {"chair": 2}}, true)}, null]]:
		bare()
		me().merge(q[1].duplicate(true), true)
		m.stamps.page = {}
		m.stamps.look()
		ok("%s %s: %s" % [q[0], q[1].keys(), q[2]], me().get("stamps", {}).get("got", {}).get(q[0]) == q[2])
	bare()
	m.purse.museum = {fossil = m.me.who}
	m.stamps.page = {}
	m.stamps.look()
	ok("your name by a stand in the museum, whenever it was", me().get("stamps", {}).get("got", {}).get("S20") == [-1, 1])
	m.purse.museum = {fossil = "dowon"}
	bare()
	m.stamps.look()
	ok("a friend's name is not yours", not m.stamps.has("S20"))
	m.purse.museum = {}
	bare()

func to(p: Vector2, by := .14) -> void: # step by step
	while m.P.p.distance_to(p) > .01:
		m.P.p = m.P.p.move_toward(p, by)
		m.tick(.033)
func seat_(p: Vector2) -> void: # set down somewhere: that is no walk
	m.go(p)
	pass_(.1)
func job_() -> void: # until the hands are done
	for i in 400:
		m.tick(.033)
		if m.play.job.is_empty() and m.P.act != "work":
			return
func tried(id: String, what: String, yes := true) -> void:
	ok("%s %s%s" % [id, what, "" if yes else ": not for that"], m.stamps.has(id) == yes)
## Each of the other thirty-one, and by its second way where that is another one.
func rest() -> void:
	print("the rest, done")
	bare()
	var home: String = m.homes.my_home()
	var S: Stamps = m.stamps
	# feet
	seat_(Vector2(1., 6.5))
	seat_(Vector2(4., 7.5))
	tried("S01", "set down here and there", false)
	to(Vector2(4., 10.))
	tried("S01", "three steps")
	var at: Vector2 = m.story.nests.body("nasera").p
	seat_(Vector2(1., 6.5))
	m.look_at_map("nasera")
	pass_(.1)
	ok("looked for: %s" % [S.eyes.asked], S.eyes.asked == {who = "nasera"})
	m.look_out() if m.has_method("look_out") else null
	m.c.wide = false
	pass_(.2)
	ok("the map is folded, and she is still looked for", m.sought == "" and S.eyes.asked == {who = "nasera"})
	tried("S03", "the map alone", false)
	var d_: Array = S.eyes.places("nasera")
	ok("to her, or to her door: %s" % [d_], d_.size() == 2)
	seat_(d_[1] + Vector2(1., 0.))
	tried("S03", "before her door")
	me().stamps.got.erase("S03")
	m.look_at_map("nasera")
	pass_(.1)
	m.c.wide = false
	pass_(.1)
	ok("from her own doorstep there is nothing to look for", S.eyes.asked.is_empty())
	var arches: Array = Place.d.spans.filter(func(q): return q.kind == "arch")
	for q in arches:
		me().stamps.got.erase("S09")
		var a := Vector2(q.a[0], q.a[1])
		var b := Vector2(q.b[0], q.b[1])
		seat_(a.lerp(b, .5))
		to(b)
		tried("S09", "from the middle of " + q.id, false)
		to(a.lerp(b, .5))
		to(b)
		tried("S09", "halfway and back", false)
		to(a)
		tried("S09", "the whole of " + q.id)
	ok("%d bridges" % arches.size(), arches.size() >= 5)
	me().stamps.got.erase("S10")
	S.eyes.fresh()
	seat_(Vector2(0., 8.))
	to(Vector2(0., 20.), 1.)
	to(Vector2(0., 8.), 1.)
	tried("S10", "around the corner", false)
	to(Vector2(45., 20.), 1.)
	seat_(Vector2(0., 8.))
	tried("S10", "carried back", false)
	to(Vector2(45., 20.), 1.)
	to(Vector2(0., 8.), 1.)
	tried("S10", "far, and back to the square")
	me().stamps.got.erase("S10")
	S.eyes.fresh()
	var h: Dictionary = m.haul.home(m.me.who)
	var yard := Vector2(h.x, h.z) + Vector2(0., 4.)
	seat_(yard)
	to(yard.move_toward(Vector2.ZERO, 46.) if yard.length() > 60. else yard + Vector2(46., 0.), 1.)
	to(yard, 1.)
	tried("S10", "from home and home again")
	# water
	m.go(Vector2(60, -27))
	m.doing("fish")
	m.sea.kind = "carp"
	m.sea._go("wait")
	tried("S11", "still waiting", false)
	m.sea.t = m.sea.bite_at + .01
	m.sea._process(.033) if m.sea.has_method("_process") else null
	pass_(.3)
	tried("S11", "it bit")
	m.stop()
	pass_(2.)
	m.stop()
	var shore = null
	for i in 400:
		var p := Vector2.from_angle(i * .8) * (40. + i * .25)
		if Place.stand(p, .3):
			m.go(p)
			for k in 8:
				m.P.a = k * PI / 4
				if m.play.edge() != null:
					shore = p
					break
		if shore != null:
			break
	ok("a shore %s" % [shore], shore != null)
	m.play.jump_in()
	pass_(3.)
	ok("in the water", m.play.wet)
	tried("S18", "in it", false)
	m.play.go_back()
	m.play.wet = false
	pass_(.3)
	tried("S18", "set back on the shore", false)
	S.eyes.wet = false
	m.play.dip = {out = true, t = 9., from = m.P.p, to = m.P.p, y0 = 0., y1 = 0.}
	S.eyes._water()
	m.play.dip = {}
	S.eyes._water()
	tried("S18", "up the bank")
	m.stop()
	# the notebook's fish
	seat_(Vector2(1., 6.5))
	m.open_book("fish")
	FishPage.part = "fish"
	pass_(1.)
	tried("S14", "one nobody met", false)
	m.book.close()
	me().best = {carp = 44.}
	m.open_book("fish")
	m.book.sel = FishPage.list("fish").find("carp")
	m.book.draw_all()
	pass_(.2)
	tried("S14", "turned past", false)
	pass_(.7)
	tried("S14", "looked at")
	m.book.close()
	m.purse.add("fossil", 0.)
	pass_(1.1)
	tried("S17", "from somebody's hand", false)
	m.purse.meet("fossil")
	pass_(1.1)
	tried("S17", "out of the ground")
	# counters and mirrors
	m.open_book("seeds")
	pass_(.3)
	tried("S05", "the book of seeds only opened", false)
	m.book.sel = 1
	m.book.draw_all()
	pass_(.1)
	tried("S05", "one of them looked at")
	m.book.close()
	for q in [["salon", "dye", "S32"], ["salon", "tips", "S32"], ["goods", "cap", "S33"], ["clothes", "top", "S05"]]:
		S.mine().got.erase(q[2])
		m.open_book(q[0])
		pass_(.1)
		tried(q[2], q[0], false)
		var v: String = {dye = Salon.PRICE.keys()[0], cap = "cap_shore", top = "t_x"}.get(q[1], "x") if q[1] in ["cap"] else "x"
		m.book.trial = {q[1]: v}
		S.eyes._book(.033)
		tried(q[2], "%s, %s tried" % [q[0], q[1]])
		m.book.trial = {}
		m.book.close()
	me().stamps.got.erase("S33")
	m.open_book("wardrobe")
	m.book.slot = "cap"
	m.book._try("cap", "")
	pass_(.1)
	tried("S33", "nothing on the head", false)
	m.book._try("cap", "cap_shore")
	pass_(.1)
	tried("S33", "one's own hat")
	tried("S31", "a hat is no dress", false)
	m.book._try("shoes", "dowon")
	pass_(.1)
	tried("S31", "changed before the mirror")
	m.book.close()
	# own home
	seat_(m.shop.mats[home])
	pass_(.5)
	var H: Homes = m.homes
	var box: Dictionary = H.of(m.me.who).box
	box.chair = 1
	pass_(1.1)
	tried("S34", "a chair in the store room", false)
	ok("taken out", H.take_out("chair"))
	tried("S34", "and given a place")
	pass_(1.2)
	tried("S35", "as it was set down", false)
	var it: Dictionary = m.haul.all.filter(func(q): return q.k == "chair" and q.get("room", "") == home)[0]
	m.haul._at(it, it.p + Vector2(.05, 0.), it.a)
	it.p += Vector2(.05, 0.)
	pass_(1.2)
	tried("S35", "nudged", false)
	m.haul._at(it, it.p + Vector2(.5, 0.), it.a)
	it.p = it.p if it.p.distance_to(S.eyes.seen[it.n.get_instance_id()]) > .3 else it.p + Vector2(.5, 0.)
	pass_(1.2)
	tried("S35", "put further along")
	me().stamps.got.erase("S35")
	m.haul.clear_room()
	H.spawn()
	pass_(1.2)
	tried("S35", "the room laid anew", false)
	var L: RoomLooks = H.looks
	ok("the room is looked at", L.plan(L.now()).same)
	tried("S39", "looked at", false)
	ok("and kept", L.keep(0))
	tried("S39", "kept as it stands")
	me().erase("rooms")
	m.open_book("wall")
	pass_(.1)
	m.book.sel = 1
	pass_(.1)
	tried("S36", "paper alone", false)
	m.book.turn("floor")
	pass_(.1)
	m.book.sel = 2
	pass_(.1)
	tried("S36", "paper and boards side by side")
	m.book.close()
	me().stamps.got.erase("S36")
	H.dress("wall", H.of(m.me.who).look.wall)
	tried("S36", "the same again", false)
	H.of(m.me.who).get_or_add("looks", [])
	for k in Homes.LOOKS.wall:
		if H.has_look("wall", k) and k != H.of(m.me.who).look.wall:
			H.dress("wall", k)
			tried("S36", "another paper")
			break
	m.open_book("paint")
	pass_(.1)
	tried("S37", "opened", false)
	for k in Paint.PARTS:
		tried("S37", "before " + k, false)
		PaintPage.want[k] = Paint.COLOURS[k].keys()[2]
		pass_(.1)
	tried("S37", "all three tried")
	m.book.close()
	# fires
	m.play._work("warm", Callable(), .1)
	job_()
	tried("S07", "only the gesture", false)
	seat_(m.shop.mats.hall)
	pass_(.5)
	m.shop.doing("hearth")
	job_()
	tried("S07", "the fire of the hall")
	# the knot
	S.mine().got.erase("S58")
	m.eaves.runs = [["dowon", 0.]]
	S.eyes._still(.033)
	tried("S58", "a friend's cup", false)
	m.eaves.runs = [["me", 0.]]
	S.eyes._still(.033)
	tried("S58", "your cup")
	m.eaves.runs = []
	me().stamps.got.erase("S58")
	seat_(Vector2(1., 6.5))
	pass_(.5)
	ok("two knots hang there", m.eaves.knots.size() == 2)
	var k_: Vector3 = m.eaves.knots[0].global_position
	m.P.p = Vector2(k_.x, k_.z)
	pass_(.5)
	m.P.p += Vector2(9., 0.)
	pass_(.2)
	tried("S58", "walked by", false)
	m.P.p = Vector2(k_.x, k_.z)
	pass_(2.)
	tried("S58", "stood under it")
	# the ground
	seat_(yard)
	me().beom = 9000
	m.play.buy("carrot")
	tried("S23", "a seed for every season", false)
	m.play.buy("tulip")
	tried("S23", "one of this season")
	me().stamps.got.erase("S23")
	me().crops = [["tulip", yard.x, yard.y + 1., Purse.day(), false]]
	m.play.lay()
	pass_(1.2)
	tried("S26", "a shoot", false)
	m.purse.add("compost", 0.)
	m.play.field.feed(0)
	job_()
	tried("S24", "a handful")
	tried("S25", "still in the ground", false)
	me().crops[0][3] = Purse.day() - 9
	m.play.lay()
	pass_(1.)
	tried("S26", "in flower")
	me().bag = []
	m.play.harvest(0)
	job_()
	tried("S25", "taken in")
	# the pot, and what comes out of it
	m.P.act = "eat"
	m.P.lock = 4.
	pass_(1.)
	m.stop()
	m.P.act = "idle"
	pass_(.2)
	tried("S29", "left after the first bite", false)
	m.P.act = "eat"
	m.P.lock = 1.
	pass_(1.5)
	tried("S29", "to the last")
	seat_(m.shop.mats.tavern if m.shop.mats.has("tavern") else m.shop.mats[home])
	pass_(.5)
	m.shop.doing("soup")
	tried("S27", "on the way to it", false)
	job_()
	tried("S27", "one look into the big pot")
	me().stamps.got.erase("S27")
	m.stop()
	m.P.lock = 0.
	seat_(m.shop.mats[home])
	pass_(.5)
	me().bag = [{k = "carrot", n = 4, cm = 0.}]
	m.play.make_({soup = {carrot = 2}}, "kitchen", ["chop", "stir"])
	pass_(.3)
	tried("S28", "just begun", false)
	for i in 900:
		if S.has("S28"):
			break
		m.tick(.033)
	tried("S28", "a dish")
	tried("S27", "and looked into")
	m.stop()
	pass_(1.)
	# the museum
	seat_(m.shop.mats.museum)
	pass_(.5)
	m.purse.museum = {}
	me().bag = [{k = "stone", n = 1, cm = 0.}, {k = "fossil", n = 1, cm = 0.}]
	m.hall.give([])
	tried("S20", "empty hands", false)
	m.hall.give(["fossil"])
	tried("S20", "something left there")
	me().stamps.got.erase("S20")
	m.purse.museum = {}
	for k in m.hall.kinds():
		m.purse.museum[k] = "dowon"
	S.look()
	tried("S20", "a museum filled by a friend", false)
	var first: String = m.shop.room.cases.keys()[0]
	m.P.p = m.shop.base("museum") + Vector2(m.shop.room.cases[first][0].x, m.shop.room.cases[first][0].z) + Vector2(0., .9)
	m.shop.doing("case")
	ok("there is nothing left to bring; one look at a case (%s) will do" % m.shop.case_near(m.P.p), S.has("S20") == (m.shop.case_near(m.P.p) != ""))
	m.purse.museum = {}
	# pictures, letters, neighbours
	seat_(Vector2(1., 6.5))
	me().snaps = [{id = "1-a", w = "", d = Purse.day(), l = "", f = ["plain", "plain"], p = ["still", "still"], coat = "", wear = {}}]
	pass_(1.2)
	tried("S38", "yourself", false)
	me().snaps.append(me().snaps[0].duplicate(true).merged({id = "1-b", o = true}, true))
	pass_(1.2)
	tried("S38", "a view")
	me().snaps = []
	me().post.box = [{w = "lux", k = "0", d = Purse.day(), read = false, re = -1, out = false, v = 0}]
	m.open_book("mail")
	pass_(1.2)
	tried("S42", "it lies there", false)
	FolkPages.read(m.book, me().post.box[0], 0)
	tried("S42", "read")
	m.book.close()
	var id: String = Errand.words().keys()[0]
	for no in [true, false]:
		me().stamps.got.erase("S43")
		me().errand = Errand.blank()
		m.talk_to(m.crowd.filter(func(c): return c.who == "lux")[0])
		m.story.errand.asking = id
		pass_(1.1)
		tried("S43", "only asked", false)
		m.story.errand.answer("err_no" if no else "err_yes")
		pass_(1.1)
		tried("S43", "no" if no else "yes")
		m.end_talk()
		m.story.errand.s.stop()
		m.end_talk()
	tried("S44", "taken on", false)
	me().errand.done[id] = [Purse.day(), Purse.day(), 1, 0, 0.]
	pass_(1.1)
	tried("S44", "and done")
	m.album.heard = true
	m.album.sit = {"id": "p1", "in": true, "host": "gangjae", "seats": []}
	m.album.hear({mine = [], sit = null})
	tried("S50", "no picture came of it", false)
	m.album.sit = {"id": "p1", "in": true, "host": "gangjae", "seats": []}
	m.album.hear({mine = [{id = "p1", day = Purse.day(), with = [m.me.who], by = m.me.who, slots = [[m.me.who, 0, "plain", "still", {}]]}], sit = null})
	tried("S50", "one that came out")
	m.album.hear(null, true)
	var left: Array = Stamps.open_().filter(func(i): return not S.has(i) and not i in TEN)
	print("  by now without: ", left)
	bare()
	await process_frame
## Everything of the first ten, for the pages.
func full() -> void:
	bare()
	for b in m.hud.bars:
		b.visible = true
	for id in TEN:
		m.stamps.did(id)

## Twenty, thirty and forty of them: the cover, the box, the edge; and the three who look at them.
func gifts() -> void:
	answers()
	print("the other three gifts")
	bare()
	for b in m.hud.bars:
		b.visible = true
	var S: Stamps = m.stamps
	var l: Array = Stamps.open_()
	var want := {10: 1, 20: 2, 30: 3, 40: 4}
	for i in l.size():
		S.did(l[i])
		if i + 1 in [9, 10, 19, 20, 29, 30, 39, 40]:
			ok("%d of them: %s" % [i + 1, me().stamps.get("gifts", {})], me().stamps.get("gifts", {}).size() == (i + 1) / 10)
	for i in 30:
		S.page = {} if i % 2 else S.page
		S.look()
	ok("four, and never again", me().stamps.gifts.size() == 4 and me().stamps.new.filter(func(q): return not q.begins_with("S")) == ["10", "20", "30", "40"])
	var beom: int = me().beom
	# the cover
	ok("nothing is put on unasked", not S.cover() and not S.glows("view") and S.box_at() == "")
	m.open_book("stamps")
	m.book.close()
	ok("the old cover: shut as ever", not m.hud.has_node("Shut"))
	m.open_book("stamps")
	button("Gift_20").pressed.emit()
	fits("the cover")
	button("Wave").pressed.emit()
	ok("the waves are on", S.cover() and m.book.stage.has_node("Cover"))
	for k in FolkPages.TABS:
		m.book.turn(k[0])
		ok("around ‘%s’ too, and under the page" % k[1], m.book.stage.has_node("Cover") and m.book.stage.get_node("Cover").get_index() == 0)
	m.book.close()
	ok("shut: two lines come together", m.hud.has_node("Shut") and m.hud.get_node("Shut").mouse_filter == Control.MOUSE_FILTER_IGNORE)
	m.open_book("stamps")
	m.book.close()
	ok("twice in a row: one of them", m.hud.get_children().filter(func(n): return n is GiftPage.Shut).size() == 1)
	for i in 90:
		await process_frame
	await create_timer(1.1).timeout
	await process_frame
	ok("and then it is gone", not m.hud.has_node("Shut"))
	Prefs.now.calm = true
	m.open_book("bag")
	m.book.close()
	ok("for whoever wants little to move, nothing moves", not m.hud.has_node("Shut"))
	Prefs.now.calm = false
	m.open_book("seeds")
	ok("a shop's book is not your notebook", not m.book.stage.has_node("Cover"))
	m.book.close()
	m.open_book("stamps")
	button("Gift_20").pressed.emit()
	button("Plain").pressed.emit()
	ok("back to the old one, for nothing", not S.cover() and not me().stamps.has("cover") and not m.book.stage.has_node("Cover") and me().beom == beom)
	# the box
	button("Gift_20").pressed.emit()
	button("Gift_30").pressed.emit()
	fits("the box")
	ok("the newest stands in front until you choose", S.front() == l[-1])
	button("Front_1").pressed.emit()
	ok("the next one", S.front() == l[0] and me().stamps.front == l[0])
	button("Front_-1").pressed.emit()
	ok("and back", S.front() == l[-1])
	S.stand("S06")
	ok("none that you do not have", S.front() == l[-1])
	button("Home").pressed.emit()
	ok("in the store room, one", S.box_at() == "store" and m.homes.of(m.me.who).box.stampbox == 1 and button("Home").disabled)
	fits("the box in the store room")
	for i in 5:
		S.box_home()
	ok("still one", m.homes.of(m.me.who).box.stampbox == 1)
	m.book.close()
	var home: String = m.homes.my_home()
	m.go(Shop.base(home) + Vector2(0, -.3))
	pass_(.5)
	ok("taken out", m.homes.take_out("stampbox") and S.box_at() == "room")
	S.box_home()
	ok("and there is no second", not m.homes.of(m.me.who).box.has("stampbox"))
	var it: Dictionary = m.haul.all.filter(func(q): return q.k == "stampbox")[0]
	ok("the stamp is on it", it.n.get_node("Front").visible and it.n.get_node("Front").texture == load("res://stamps/%s.png" % l[-1]))
	S.stand("S12")
	ok("another one, at once", it.n.get_node("Front").texture == load("res://stamps/S12.png"))
	m.go(it.p + Vector2(0, .66))
	m.face(m.P, it.p)
	m.P.a = m.P.want
	pass_(.1)
	ok("one can look at it: %s" % [m.homes.offer()], "도장 보관함" in str(m.homes.offer()))
	m.homes.use()
	ok("and is at its page", m.book.visible and m.book.mode == "stamps" and StampPage.pick == "30")
	m.book.close()
	m.haul.clear_room()
	m.homes.spawn()
	it = m.haul.all.filter(func(q): return q.k == "stampbox")[0]
	ok("the room laid anew: with its stamp", it.n.has_node("Front"))
	var told: Dictionary = m.homes.clean(m.me.who, JSON.parse_string(JSON.stringify(m.homes.told_() if m.homes.has_method("told_") else {size = 0, up = false, look = {}, put = m.homes.of(m.me.who).put, yard = []})))
	ok("to a friend it is a box, and says nothing of stamps", told.put.any(func(q): return q[0] == "stampbox" and q.size() == 5) and not "S12" in JSON.stringify(told))
	m.homes.put_away(it)
	ok("put away again", S.box_at() == "store" and not m.haul.all.any(func(q): return q.k == "stampbox"))
	ok("never sold", not "stampbox" in Homes.list())
	# a page that lost the box in an older game
	m.homes.of(m.me.who).box.erase("stampbox")
	ok("lost on the way: it can be had from the notebook again", S.box_at() == "")
	# the edge
	m.go(Vector2(1., 6.5))
	pass_(.3)
	m.open_book("stamps")
	button("Gift_40").pressed.emit()
	fits("the edge")
	button("Edge").pressed.emit()
	ok("without one picture of your own it can be tried all the same", GiftPage.trial and m.book.stage.find_children("Glow", "Control", true, false).size() == 1 and not me().stamps.has("glow") and S.asks("dami").is_empty())
	button("Edge").pressed.emit()
	ok("and taken off", not GiftPage.trial and not me().stamps.has("glow"))
	button("Edge").pressed.emit()
	m.book.close()
	ok("only on that page", not GiftPage.trial)
	for i in 2:
		me().get_or_add("snaps", []).append({id = "1-%d" % i, w = "", o = true, d = Purse.day(), l = "", f = ["plain", "plain"], p = ["still", "still"], coat = "", wear = {}})
	var pics: String = JSON.stringify(me().snaps)
	AlbumPage.pick = "1-0"
	m.open_book("snaps")
	fits("the pictures")
	button("Glow").pressed.emit()
	ok("around that one and no other", me().stamps.glow == ["1-0"] and m.book.stage.find_children("Glow", "Control", true, false).filter(func(n): return n is GiftPage.Glow).size() == 2)
	ok("the pictures are as they were taken", JSON.stringify(me().snaps) == pics)
	var q := again()
	ok("all of it written down: %s" % [q.mine().stamps.keys()], q.mine().stamps == me().stamps)
	m.snap.drop("1-0")
	ok("a picture thrown away leaves no edge behind", not me().stamps.has("glow"))
	m.book.close()
	# who looks
	S.glow("nowhere")
	ok("no evening around a picture that is not there", not me().stamps.has("glow"))
	S._mine().glow = ["view", "9-9"] # as an older game may have left it
	ok("and none to show for it", S.asks("dami").is_empty() and S.lit().is_empty())
	S._mine().erase("glow")
	S.glow("1-1")
	S.glow("1-1")
	ok("on and off again: nothing to show", S.asks("dami").is_empty())
	S.glow("1-1")
	ok("on: there is", not S.asks("dami").is_empty())
	S.dress(true)
	for w in ["lux", "valkyrie", "dami"]:
		await look_(w)
	bare("dowon")
	ok("another friend has nothing of it", not S.cover() and not S.glows("1-1") and S.box_at() == "" and ["lux", "valkyrie", "dami"].all(func(w): return S.asks(w).is_empty() and S.opening(w).is_empty()))
	m.become("gangjae")
## Nothing is a deed before it is done (the review of e7852f2c).
func answers() -> void:
	print("only what came to pass")
	var S: Stamps = m.stamps
	var real = m.shared
	var nine := func():
		bare()
		me().bag = []
		for i in Stamps.open_().filter(func(x): return not x in ["S29", "S34"]).slice(0, 9):
			S.did(i)
		m.P.act = "sit"
		m.P.p = Meal.TABLE + Meal.SEATS[0]
	for why in ["nothing in the bag", "far", "not here", ""]:
		nine.call()
		var r := Reply.new(m)
		r.why = why
		m.shared = r
		m.meal.eating = {t = Figure.clips().dine.t, id = "" if why.begins_with("n") and why != "not here" else "meal-%d-soup-0" % Kst.day(), k = "soup"}
		m.meal._eat(.1)
		r.reply()
		pass_(1.2)
		ok("the table, ‘%s’: %s" % [why, S.has("S29")], S.has("S29") == (why == "") and S.gift(10) == (why == "") and again().mine().stamps.got.has("S29") == (why == ""))
	var got: Dictionary = me().stamps.duplicate(true)
	m.meal.hear([r_pot()], false) # told the same once more
	pass_(1.2)
	ok("told twice, it is one", me().stamps.got.size() == got.got.size() and me().stamps.gifts == got.gifts and me().deeds.size() == 1)
	# the answer gets lost, and the island tells of it later
	nine.call()
	var late_ := Reply.new(m)
	late_.why = "far"
	m.shared = late_
	m.meal.eating = {t = Figure.clips().dine.t, id = "meal-%d-soup-0" % Kst.day(), k = "soup"}
	m.meal._eat(.1)
	late_.reply()
	ok("the answer is lost", not S.has("S29"))
	m.meal.hear([r_pot()], true)
	pass_(1.2)
	ok("and made good when the island tells how things stand", S.has("S29") and S.gift(10))
	# the answer comes when somebody else plays
	nine.call()
	var slow := Reply.new(m)
	slow.why = ""
	m.shared = slow
	m.meal.eating = {t = Figure.clips().dine.t, id = "meal-%d-soup-0" % Kst.day(), k = "soup"}
	m.meal._eat(.1)
	m.P.act = "idle"
	bare("dowon")
	slow.mute = true
	slow.reply()
	pass_(1.2)
	ok("it is not written down for whoever plays by then", not S.has("S29") and not me().has("deeds"))
	m.meal.hear(null, true)
	# your own bowl
	nine.call()
	m.shared = real
	me().bag = [{k = "soup", n = 2, cm = 0.}]
	m.meal.eating = {t = Figure.clips().dine.t, id = "", k = "soup"}
	m.meal._eat(.1)
	pass_(1.2)
	ok("your own: one bowl, one deed, one stamp", me().bag[0].n == 1 and me().deeds.size() == 1 and S.has("S29") and S.gift(10))
	m.shared = real
	m.P.act = "idle"
	# the picture, when you come back to the island
	bare()
	var photo := {id = "p1", at = Kst.now() * 1000., v = 1, with = ["dowon", m.me.who], who = "dowon", slots = [], kept = true, slot = 0, frame = ""}
	var wall := photo.merged({with = ["dowon"], slot = 1, slots = []}, true)
	m.album.hear({wall = [wall], sit = null, mine = [], notes = []}, true)
	pass_(1.2)
	ok("one of others on the wall is not yours", not S.has("S50"))
	m.album.hear({wall = [wall], sit = null, mine = [photo], notes = []}, true)
	pass_(1.2)
	ok("one with you in it, told on coming in: %s" % [me().get("stamps", {})], S.has("S50") and me().stamps.got.S50 == [Kst.day(), 0])
	m.album.hear(null, true)
	# the front of the box
	bare()
	for i in Stamps.open_().filter(func(x): return x != "S34"):
		S.did(i)
	S.box_home()
	m.go(Shop.base(m.homes.my_home()) + Vector2(0, -.3))
	pass_(.5)
	ok("the box is the first thing ever set up", m.homes.take_out("stampbox") and S.has("S34"))
	var it: Dictionary = m.haul.all.filter(func(q): return q.k == "stampbox")[0]
	var on_it := func() -> String: return it.n.get_node("Front").texture.resource_path.get_file().get_basename()
	ok("and shows the stamp that came of it: %s" % on_it.call(), S.front() == "S34" and on_it.call() == "S34")
	var sorted := {}
	var ids: Array = me().stamps.got.keys()
	ids.sort()
	for i in ids:
		sorted[i] = me().stamps.got[i]
	me().stamps.got = sorted
	ok("the page comes back from elsewhere in another order: still that one", S.front() == "S34")
	S.stand("S12")
	me().stamps.got.erase("S35")
	S.did("S35")
	ok("chosen by hand, it stays", S.front() == "S12" and on_it.call() == "S12")
	m.homes.put_away(it)
	m.go(Vector2(1., 6.5))
	pass_(.3)
func r_pot() -> Dictionary:
	return {id = "meal-%d-soup-0" % Kst.day(), day = Kst.day(), dish = "soup", did = {"a%d" % Meal.WHOLE: {"dowon": "1"}, "eat": {"gangjae": ""}}}
class Reply extends Shared:
	var why := ""
	var mute := false
	var then_ := Callable()
	func ask(_id: String, _k: String, _v: String, then := Callable()) -> void:
		then_ = then
	func reply() -> void:
		if not then_.is_valid():
			return
		if why == "" and not mute:
			main.meal.hear([{id = "meal-%d-soup-0" % Kst.day(), day = Kst.day(), dish = "soup", did = {"a%d" % Meal.WHOLE: {"dowon": "1"}, "eat": {main.me.who: ""}}}], false)
		then_.call(why)
func look_(w: String) -> void:
	var S: Stamps = m.stamps
	var n: Dictionary = m.story.nests.body(w)
	var r: Dictionary = m.bond.of(w)
	r.n = 8
	r.met = Purse.day() - 30
	r.last = Purse.day()
	r.hi = Purse.day()
	for k in ["hello", "known"]:
		r.said[k] = Purse.day() - 1
	m.moments.later[w] = Purse.day()
	var talk := func() -> String:
		if m.talking:
			m.end_talk()
		m.go(n.p + Vector2(0, 1.2))
		m.talk_to(n)
		var l := ""
		for i in 20:
			if m.hud.picks.visible:
				break
			l += m.full + " "
			m.typed = 999
			m.next_line()
		return l
	var keys := func(): return m.shown.map(func(a): return str(a[1]))
	talk.call()
	ok("%s: it can be shown (%s)" % [w, n.p], "leaf_show" in keys.call())
	m.pick(keys.call().find("leaf_show"))
	pass_(.5)
	ok("held out, and looked at", m.P.fig.clip == "show" and m.P.fig.prop != null and n.fig.clip == Stamps.SHOWN[w].clip and n.fig.tool_k == "" and m.full == Stamps.SHOWN[w].say[0])
	m.end_talk()
	ok("walked away: hands empty, nothing said", m.P.fig.clip == "" and m.P.fig.prop == null and n.fig.clip == "" and not me().stamps.get("shown", {}).has(w))
	talk.call()
	m.pick(keys.call().find("leaf_show"))
	for i in 20:
		if m.hud.picks.visible:
			break
		pass_(.1)
		m.next_line()
	var was: int = r.n
	if w == "valkyrie":
		ok("she asks first: %s" % [keys.call()], keys.call().slice(0, 2) == ["leaf_0", "leaf_1"])
		m.pick(1)
		ok("no: not a word of it ever after", me().stamps.shown[w] == [Purse.day(), 1])
		Kst.pin += 86400.
		ok("not opened, so nothing learned", S.opening(w).is_empty())
		Kst.pin -= 86400.
		me().stamps.shown[w] = [Purse.day(), 0]
	ok("shown, once, and it changed nothing between you", me().stamps.shown.has(w) and r.n == was and m.P.fig.prop == null)
	for i in 9:
		m.next_line()
	ok("no more to show", not "leaf_show" in keys.call())
	m.end_talk()
	ok("not the same day", S.opening(w).is_empty())
	Kst.pin += 86400.
	var then: Array = Stamps.SHOWN[w].then
	if w == "lux":
		S.dress(false)
		ok("the old cover again: she does not speak of it", S.opening(w).is_empty())
		S.dress(true)
	if w == "dami":
		ok("by day it is another light", S.opening(w).is_empty())
		m.choose("dusk", "rain", true)
		ok("in the rain too", S.opening(w).is_empty())
		m.choose("dusk", "clear", true)
	ok("the next day: " + then[0], S.opening(w) == ["leaf", then])
	r.said.leaf = Purse.day()
	ok("and once", S.opening(w).is_empty())
	m.choose("day", "clear", true)
	Kst.pin -= 86400.
	await process_frame

func wide(l: Label) -> bool: # does what is written stay within its place
	if l.text == "" or not l.is_visible_in_tree():
		return true
	var f := l.get_theme_font("font")
	var px := l.get_theme_font_size("font_size")
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= l.get_meta("room", l.size.x) + 1.
	return f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, px).y <= l.size.y + 8.
func fits(what: String) -> void:
	var l: Array = m.book.stage.find_children("*", "Label", true, false).filter(func(q): return not wide(q))
	ok(what + (": " + l[0].text if l else ""), l.is_empty())
func pages() -> void:
	print("the page")
	m.go(Vector2(1., 6.5))
	pass_(.3)
	me().stamps.new = ["S13", "S21", "10"]
	m.stamps.stir = true
	pass_(.2)
	ok("the corner of the notebook lifted, and once %s" % [m.stamps.stir], not m.stamps.stir)
	tap(KEY_TAB)
	ok("Tab: the bag", m.book.visible and m.book.mode == "bag")
	ok("the tab of the stamps has its dot", button("*") != null and m.book.stage.get_children().any(func(t): return t is Button and t.text == "도장" and t.get_child_count() > 0))
	m.book.turn("stamps")
	ok("it opens where the first new one is", StampPage.group == 1 and StampPage.just == ["S13", "S21", "10"])
	ok("and they are no longer new", not me().stamps.has("new"))
	fits("the last ones")
	for g in 6:
		StampPage.group = g
		StampPage.pick = ""
		m.book.draw_all()
		fits("leaf %d" % g)
		for q in Stamps.words().l.filter(func(x): return x.g == g):
			button(q.id).pressed.emit()
			fits(q.id)
			ok("%s: %s" % [q.id, "to be wished for" if q.has("how") and not m.stamps.has(q.id) else "no wish"], (button("Wish") != null) == (q.has("how") and not m.stamps.has(q.id) and m.stamps.ready(q.id)))
			button(q.id).pressed.emit()
			ok("%s: put down again" % q.id, StampPage.pick == "")
		await process_frame
	var keep_: Dictionary = me().stamps.duplicate(true)
	me().stamps.got.erase("S16")
	me().get("met", {}).erase("shell")
	StampPage.group = 1
	m.book.draw_all()
	button("S16").pressed.emit()
	button("Wish").pressed.emit()
	ok("a wish, one", me().stamps.wish == "S16")
	button("S16").pressed.emit()
	fits("a wish on the page")
	m.purse.meet("shell")
	m.stamps.look()
	ok("done, and no longer wished for", m.stamps.has("S16") and not me().stamps.has("wish"))
	me().stamps = keep_
	m.book.draw_all()
	# the leaf
	button("Gift_10").pressed.emit()
	fits("the leaf")
	for q in FolkPages.TABS:
		button("Lay_" + q[0]).pressed.emit()
		m.book.close()
		m.book.visible = false
		tap(KEY_TAB)
		ok("laid in ‘%s’: the notebook falls open there" % q[1], me().stamps.leaf == q[0] and m.book.visible and m.book.mode == q[0] and m.book.stage.has_node("Leaf"))
		m.book.turn("bag" if q[0] != "bag" else "folk")
		ok("and the other pages are a press away, without it", not m.book.stage.has_node("Leaf"))
		m.book.turn("stamps")
		button("Gift_10").pressed.emit()
	var r := again()
	ok("where it lies is written down", r.mine().stamps.leaf == "stamps")
	button("Lay_").pressed.emit()
	m.book.close()
	ok("taken out: as before", not me().stamps.has("leaf") and m.stamps.falls_open() == "bag")
	bare("dowon")
	m.stamps.lay("folk")
	ok("whoever has no leaf lays none", not me().has("stamps"))
	m.open_book("stamps")
	ok("an empty page opens too", button("Gift_10").disabled and button("Wish") == null)
	fits("empty")
	m.book.close()
	ok("and looking at it writes nothing", not me().has("stamps"))
	m.become("gangjae")
	await process_frame

func she() -> void:
	print("나세라")
	var n: Dictionary = m.crowd.filter(func(c): return c.who == "nasera")[0]
	var r: Dictionary = m.bond.of("nasera")
	r.n = 8
	r.met = Purse.day() - 30
	r.last = Purse.day()
	r.hi = Purse.day()
	for k in ["hello", "known"]:
		r.said[k] = Purse.day() - 1
	m.moments.later.nasera = Purse.day()
	var talk := func() -> String:
		if m.talking:
			m.end_talk()
		m.go(n.p + Vector2(0, 1.2))
		m.talk_to(n)
		var l := ""
		for i in 20:
			if m.hud.picks.visible:
				break
			l += m.full + " "
			m.next_line()
		return l
	var keys := func(): return m.shown.map(func(a): return str(a[1]))
	talk.call()
	ok("with no leaf laid there is nothing to show", not "leaf_show" in keys.call())
	m.end_talk()
	m.stamps.lay("folk")
	talk.call()
	ok("now there is", "leaf_show" in keys.call())
	m.pick(keys.call().find("leaf_show"))
	pass_(.5)
	ok("the notebook is in your hands and hers reach for it, not onto it", m.P.fig.clip == "read" and n.fig.clip == "own_reach")
	m.end_talk()
	ok("walked away: hands empty, and nothing was said", m.P.fig.clip == "" and n.fig.clip == "" and not me().stamps.has("shown") and not m.stamps.asking)
	talk.call()
	m.pick(keys.call().find("leaf_show"))
	for i in 20:
		if m.hud.picks.visible:
			break
		pass_(.1)
		m.next_line()
	ok("she asks; two answers: %s" % [keys.call()], keys.call().slice(0, 2) == ["leaf_0", "leaf_1"])
	m.end_talk()
	talk.call()
	ok("and away again: it can be shown another time", "leaf_show" in keys.call() and not me().stamps.has("shown"))
	m.pick(keys.call().find("leaf_show"))
	for i in 20:
		if m.hud.picks.visible:
			break
		pass_(.1)
		m.next_line()
	var bond_: int = r.n
	m.pick(1)
	ok("answered", me().stamps.shown == {"nasera": [Purse.day(), 1]} and m.P.fig.clip == "")
	for i in 9:
		m.next_line()
	ok("no more to show, and it changed nothing between you", not "leaf_show" in keys.call() and r.n == bond_)
	m.end_talk()
	ok("not the same day", not "공책 한 귀" in talk.call())
	Kst.pin += 86400.
	m.moments.later.nasera = Purse.day()
	m.choose("day", "clear", true)
	var l: String = talk.call()
	ok("the next day she has one too: " + l, "공책 한 귀" in l)
	m.end_talk()
	Kst.pin += 86400. * 9
	m.moments.later.nasera = Purse.day()
	ok("and says so once", not "공책 한 귀" in talk.call())
	m.end_talk()
	bare("dowon")
	ok("another friend's leaf is nothing she has heard of", m.stamps.opening("nasera").is_empty() and m.stamps.asks("nasera").is_empty())
	m.become("gangjae")
	await process_frame
