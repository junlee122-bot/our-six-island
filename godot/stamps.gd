class_name Stamps extends RefCounted
## What you have done on the island, which the notebook notices a little later (design paper 55, words/stamps.json). Sixty are named there; those with a `how`
## can be had now, the others are a corner folded down. Nothing is counted for its own sake: each is for having done a thing once, alone and on any day.
## In your own page, mine().stamps: got {id: [the day, 1 when it was found in what was written before, -1 for a day nobody wrote down]}, gifts {"10": day},
## new [what you have not looked at yet], wish: the one you would like to do next, leaf: the page the pressed leaf lies in, cover: 1 with the waves on,
## front: the stamp that stands before the box, glow [the pictures of your own with the evening around them], shown {who: [the day, what you answered]}.
## It is in nobody else's page, nobody else is told, and there is no list of who has how many.
const GIFTS := {10: "잎맥 책갈피", 20: "물결 무늬 표지", 30: "도장 보관함", 40: "노을빛 사진 테두리"} # the pages of them: gift_page.gd
const LEAVES := ["bag", "fish", "folk", "mail", "diary", "parcel", "stamps"] # where a leaf may lie
const REST := 1.5 # how long a seat is sat on before it was a rest
static var book := {}
var main: Node3D
var eyes: StampEyes
var page: Dictionary # the page that was looked through last: on another, whatever is found was there before

func _init(m: Node3D) -> void:
	main = m
	words()
	eyes = StampEyes.new(self)
static func words() -> Dictionary:
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string("res://words/stamps.json"))
	return book
static func about(id: String) -> Dictionary:
	for q in words().l:
		if q.id == id:
			return q
	return {}
## Whether it can be done on this very day: one of them needs the island's own server.
func ready(id: String) -> bool:
	return id != "S50" or main.album.up()
static func open_() -> Array: # those that can be had in this game
	return words().l.filter(func(q): return q.has("how")).map(func(q): return q.id)
static func clean(o) -> Dictionary: # what it does not know, of a newer game, stays as it is
	var c := {}
	if not o is Dictionary:
		return c
	var num := func(v): return v is float or v is int
	for k in ["got", "shown"]:
		if o.get(k) is Dictionary:
			for id in o[k]:
				var q = o[k][id]
				if q is Array and q.size() == 2 and q.all(num):
					c.get_or_add(k, {})[str(id)] = [int(q[0]), int(q[1])]
	if o.get("gifts") is Dictionary:
		for t in o.gifts:
			if num.call(o.gifts[t]):
				c.get_or_add("gifts", {})[str(t)] = int(o.gifts[t])
	if o.get("new") is Array:
		for id in o.new:
			if id is String and not id in c.get("new", []) and (c.get("got", {}).has(id) or c.get("gifts", {}).has(id)):
				c.get_or_add("new", []).append(id)
	for k in ["wish", "leaf", "front", "last"]:
		if o.get(k) is String and o[k]:
			c[k] = o[k]
	if num.call(o.get("cover")) and int(o.cover) > 0:
		c.cover = int(o.cover)
	if o.get("glow") is Array and o.glow.any(func(i): return i is String and i):
		c.glow = []
		for i in o.glow:
			if i is String and i and not i in c.glow:
				c.glow.append(i)
	return c
func mine() -> Dictionary: # only to be read: nothing is laid in the page before there is something to write
	return main.purse.mine().get("stamps", {})
func _mine() -> Dictionary:
	return main.purse.mine().get_or_add("stamps", {})
func has(id: String) -> bool:
	return mine().get("got", {}).has(id)
func count() -> int: # of the sixty, whichever game they came from; each is one, however often or in whatever way it was done
	return words().l.filter(func(q): return has(q.id)).size()
func gift(n: int) -> bool:
	return mine().get("gifts", {}).has(str(n))

# ---- what the page itself bears out. The day of it, -1 when the day was not written, null when it says nothing. Owning a thing proves nothing here.
func proof(id: String):
	var m: Dictionary = main.purse.mine()
	match id:
		"S12": # the length of a fish is written only by landing it
			return -1 if not m.best.is_empty() else null
		"S15":
			return _first(m.get("met", {}), func(k): return Bug.KINDS.has(k))
		"S16":
			return _first(m.get("met", {}), func(k): return k == "shell")
		"S21":
			var d: Array = m.crops.map(func(q): return int(q[3]))
			if m.get("gifts", {}).get("did", {}).has("sown"):
				d.append(int(m.gifts.did.sown))
			return d.min() if d else null
		"S41":
			var d: Array = m.bond.values().filter(func(r): return int(r.get("met", -1)) >= 0).map(func(r): return int(r.met))
			return d.min() if d else null
		"S17":
			return _first(m.get("met", {}), func(k): return k == "fossil")
		"S20":
			return -1 if main.hall.known() and main.hall.kinds().any(func(k): return main.me.who in main.hall.who(k)) else null
		"S24":
			return -1 if m.get("farm", {}).get("more", {}) or m.get("farm", {}).get("odd", []) else null
		"S25": # the odd one is known only to whoever took it in
			return -1 if m.get("farm", {}).get("odd", []) else null
		"S29": # a bowl that was eaten out and written down, alone or with the others; and however late the island's answer comes
			return _first(m.get("deeds", {}), _ate.bind(m.get("deeds", {})), true)
		"S31":
			return -1 if m.get("first", "") in ["plain", "done"] else null
		"S50": # you stand in it, and the island has it: on coming back as well as there and then
			var d: Array = main.album.mine.filter(func(q): return q.get("with") is Array and main.me.who in q.with).map(func(q): return Kst.at(float(q.at) / 1000.) if q.get("at") is float or q.get("at") is int else -1) if main.album.heard else []
			return d.min() if d else null
		"S38":
			var d: Array = m.get("snaps", []).filter(func(q): return q.get("o", false)).map(func(q): return int(q.d))
			return d.min() if d else null
		"S39": # a room kept as you set it up
			var d := []
			for k in m.get("rooms", {}):
				for q in m.rooms[k].get("slots", {}).values():
					if RoomLooks.yours(q.rows):
						d.append(int(q.day))
			return d.min() if d else null
		"S42":
			return -1 if m.post.box.any(func(q): return q.get("read", false)) else null
		"S43":
			return -1 if m.get("errand", {}).get("done", {}) or m.get("errand", {}).get("on", {}) else null
		"S44":
			var d: Array = m.get("errand", {}).get("done", {}).values().map(func(q): return int(q[0]))
			return d.min() if d else null
	return null
static func _ate(id: String, l: Dictionary) -> bool:
	return id.begins_with("meal-") or id.begins_with("plate-") or id.begins_with("soup-") and l[id].get("v") in ["warm", "kept"]
static func _first(met: Dictionary, is_it: Callable, deeds := false):
	var d := met.keys().filter(is_it).map(func(k): return int(met[k].get("day", k.get_slice("-", 1) if k.begins_with("soup-") else -1)) if deeds else int(met[k]))
	return d.min() if d else null

# ---- and how it comes to be there
## Looks through the page. It may be done as often as one likes: what is there is not written twice, and a present is given once.
func look() -> bool:
	if main.title.visible or main.purse.shut:
		return false
	var before := not is_same(page, main.purse.mine())
	page = main.purse.mine()
	var any := false
	for id in open_():
		if not has(id):
			var d = proof(id)
			if d != null:
				var old: bool = before or id == "S20" or id in ["S29", "S50"] and d != Purse.day() # the museum's book comes from the island a little later than the page, and so do pictures and bowls
				_put(id, d if old or d >= 0 else Purse.day(), old)
				any = true
	return _gifts() or any
## Something you have just done that leaves no other trace.
func did(id: String) -> void:
	if has(id) or not id in open_() or main.title.visible or main.purse.shut:
		return
	_put(id, Purse.day(), false)
	_gifts()
	main.keep()
func _put(id: String, day: int, before: bool) -> void:
	var m := _mine()
	m.get_or_add("got", {})[id] = [day, int(before)]
	m.last = id # which came last: two of one day cannot be told apart, and a page that has been elsewhere comes back in another order
	_new(id)
	if m.get("wish", "") == id:
		m.erase("wish")
	stir = true
	_faces()
func _new(id: String) -> void:
	if not id in _mine().get_or_add("new", []):
		_mine().new.append(id)
func _gifts() -> bool: # every ten that are there and have not been answered
	var any := false
	var n := count()
	for t in GIFTS:
		if n >= t and not gift(t):
			var m := _mine()
			m.get_or_add("gifts", {})[str(t)] = Purse.day()
			_new(str(t))
			any = true
			stir = true
	return any
func seen() -> void: # you have looked at them
	if mine().get("new"):
		mine().erase("new")
		main.keep()
func wish(id: String) -> void:
	if mine().get("wish", "") == id:
		mine().erase("wish")
	else:
		_mine().wish = id
	main.keep()

# ---- the leaf: the notebook falls open where it lies
func lay(k: String) -> void:
	if not gift(10):
		return
	if k in LEAVES:
		_mine().leaf = k
	else:
		mine().erase("leaf")
	main.keep()
func leaf() -> String:
	return mine().get("leaf", "") if gift(10) and mine().get("leaf", "") in LEAVES else ""
func falls_open() -> String:
	return leaf() if leaf() else "bag"

# ---- the cover, the box and the edge of pictures
func cover() -> bool:
	return gift(20) and int(mine().get("cover", 0)) == 1
func dress(on: bool) -> void:
	if gift(20):
		if on:
			_mine().cover = 1
		else:
			mine().erase("cover")
		main.keep()
func owned() -> Array: # as they are in the book
	return words().l.map(func(q): return q.id).filter(has)
func front() -> String: # the one you chose, or the newest
	var f: String = mine().get("front", "")
	if f and has(f) and not about(f).is_empty():
		return f
	f = mine().get("last", "")
	if f and has(f) and not about(f).is_empty():
		return f
	var l: Array = mine().get("got", {}).keys().filter(func(i): return not about(i).is_empty())
	return l[-1] if l else ""
func stand(id: String) -> void:
	if gift(30) and has(id):
		_mine().front = id
		main.keep()
		_faces()
func _faces() -> void: # the box that stands at home shows at once what the page shows
	for it in main.haul.all if main.haul else []:
		if it.k == "stampbox" and it.who == main.me.who and is_instance_valid(it.n):
			mark(it.n)
## Where the box is: "room" when it stands at home, "store" in the store room, "" when it is only in the notebook.
func box_at() -> String:
	var h: Dictionary = main.homes.of(main.me.who)
	return "room" if h.put.any(func(q): return q[0] == "stampbox") or main.haul.all.any(func(it): return it.k == "stampbox" and it.who == main.me.who) else "store" if int(h.box.get("stampbox", 0)) > 0 else ""
func box_home() -> void: # there is one, however often one asks
	if gift(30) and box_at() == "":
		main.homes.of(main.me.who).box.stampbox = 1
		main.keep()
		main.toast("도장 보관함을 우리 집 창고에 넣어 두었어요")
## The stamp on its paper. Only your own game draws it: to a friend it is a box.
func mark(n: Node3D) -> void:
	var l: Sprite3D = n.get_node_or_null("Front")
	if l == null:
		l = Sprite3D.new()
		l.name = "Front"
		l.pixel_size = .14 / 224.
		l.shaded = true
		l.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		l.position = Vector3(0, .279, .1035)
		n.add_child(l)
	var f := front()
	l.visible = f != ""
	if f:
		l.texture = load("res://stamps/%s.png" % f)
		l.modulate = StampPage.ink(about(f).g)
func glows(id: String) -> bool:
	return gift(40) and id in mine().get("glow", [])
## The pictures of your own that really have the evening around them now. A view to try it on is none, nor is one that has been taken out of the album.
func lit() -> Array:
	return main.snap.mine().filter(func(q): return glows(q.id)).map(func(q): return q.id)
func glow(id: String) -> void: # on, and off again: the picture itself is not touched
	if not gift(40) or not glows(id) and not main.snap.mine().any(func(q): return q.id == id):
		return
	if glows(id):
		mine().glow.erase(id)
		if mine().glow.is_empty():
			mine().erase("glow")
	else:
		_mine().get_or_add("glow", []).append(id)
	main.keep()

# ---- each moment: three things are seen only while they are being done
var stir := false # the corner of the notebook lifts once, when your hands are free
var beat := 0.
var was_id := ""
var door := [] # the ways you have gone through your own front door on your own feet: "in", "out". What lies between them, upstairs or in the town, takes nothing away
var sat := 0.
var slept := false # in your own bed, and not yet out of it; a friend's bed is a friend's
func run(dt: float) -> void:
	if main.title.visible:
		eyes.run(dt)
		was_id = main.shop.id
		door = []
		sat = 0.
		slept = false
		return
	beat += dt
	if beat > 1.:
		beat = 0.
		if look():
			main.keep()
	_door()
	_seat(dt)
	eyes.run(dt)
	if main.nap.step in ["asleep", "stir", "up"]:
		slept = main.homes.mine()
	elif main.nap.step == "" and slept: # and up, with a yawn or without
		slept = false
		if not main.going:
			did("S40")
	if stir and calm():
		stir = false
		main.hud.lift("bag")
func calm() -> bool:
	return not (main.talking or main.sea.busy() or main.carry.busy() or main.book.visible or main.play.wet or not main.play.job.is_empty() or main.nap.step != "" or main.story.running() or main.haul.busy() or not main.hud.bars[0].visible)
func _door() -> void:
	var now: String = main.shop.id
	if now == was_id:
		return
	var home: String = main.homes.my_home()
	var way := "out" if was_id == home and now == "" else "in" if was_id == "" and now == home else ""
	was_id = now
	if way == "" or way in door or main.shop.going.is_empty() or main.nap.step != "" or main.story.arrival.due(): # another door, or carried and not walked
		return
	door.append(way)
	if door.size() == 2:
		did("S02")
func _seat(dt: float) -> void:
	var P = main.P
	var on: bool = P.act == "lean" or P.act == "sit" and P.fig.pose == "chair" and not main.shop.inside() and not main.near_bench().is_empty() and not main.talking
	if on:
		sat += dt
	elif P.act == "idle":
		if sat > REST:
			did("S04")
		sat = 0.
	elif P.act != "sit":
		sat = 0.

# ---- 나세라 sees the leaf only when you hold it out to her, and remembers what you said
const ANSWERS := [["제일 자주 펴는 쪽이야", "그럼 이 잎도 그 쪽을 금방 외우겠습니다."], ["더 보고 싶은 쪽이야", "좋습니다. 잎은 재촉하지 않으니까요."]]
## The other three, each to the one who would look at it: what you say, whether you have it with you, what they say to it, and another day.
const SHOWN := {
	lux = {ask = "공책 표지 보여 주기", clip = "peep", say = ["닫으면 두 줄인데, 펴면 한 줄이에요!"], then = ["아, 제가 닫는 방향을 거꾸로 셌네요!"]},
	valkyrie = {ask = "도장 보관함 보여 주기", clip = "peep", say = ["열어 봐도 되나? 안에는 니가 보여 주고 싶은 것만 꺼내라."], then = ["요렇게 받치믄 소리도 덜 난다."],
		picks = [["응, 열어 봐", "칸이 얌전하네. 경첩도 안 운다."], ["오늘은 겉만 봐 줘", "그래. 겉만 봐도 안다. 잘 짰다."]]},
	dami = {ask = "노을빛 사진 보여 주기", clip = "span", say = ["제일 바깥이 따뜻하니까 안쪽 빛이 더 잘 보여요."], then = ["그때 그 색, 오늘은 유리에 걸렸어요."]}}
func carries(who: String) -> bool:
	return {lux = cover(), valkyrie = gift(30) and box_at() != "room", dami = gift(40) and not lit().is_empty()}.get(who, false)
func _prop(who: String) -> Node3D:
	if who == "lux":
		return Goods.make("wavebook")
	var hold := Node3D.new()
	if who == "valkyrie":
		var n := Goods.make("stampbox")
		n.scale = Vector3.ONE * .55
		n.position.y = -.03 # on both hands, and above any counter
		mark(n)
		hold.add_child(n)
		return hold
	var id: String = lit()[-1]
	var q: Array = main.snap.mine().filter(func(x): return x.id == id)
	var w := MeshInstance3D.new()
	w.mesh = QuadMesh.new()
	w.mesh.size = Vector2(.2, .14)
	var l := Sprite3D.new()
	l.texture = main.snap.picture(q[0]) if q else Frames.haze()
	for k in [[w, Color("#ee9a6a")], [l, Color.WHITE]]:
		hold.add_child(k[0])
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#ee9a6a")
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	w.material_override = mt
	if l.texture:
		l.pixel_size = .178 / l.texture.get_width()
	l.shaded = true
	l.position.z = .002
	return hold
func _show(who: String) -> void:
	main.come_near()
	held = true
	main.P.fig.clip = "show"
	main.P.fig.give_prop(_prop(who))
	main.mate.fig.take("") # whatever they were holding
	main.mate.fig.clip = SHOWN[who].clip
	main.show_lines(SHOWN[who].say, func():
		if SHOWN[who].has("picks"):
			asking = true
		else:
			_shown(who, 0)
		main.choices())
func _shown(who: String, i: int) -> void:
	_mine().get_or_add("shown", {})[who] = [Purse.day(), i]
	drop()
	main.keep()
func asks(who: String) -> Array:
	if SHOWN.has(who):
		var o: Dictionary = SHOWN[who]
		if asking:
			return [[o.picks[0][0], "leaf_0"], [o.picks[1][0], "leaf_1"]]
		return [[o.ask, "leaf_show"]] if carries(who) and not mine().get("shown", {}).has(who) else []
	if who != "nasera" or not leaf() or mine().get("shown", {}).has(who):
		return []
	return [["책갈피 보여 주기", "leaf_show"]] if not asking else [[ANSWERS[0][0], "leaf_0"], [ANSWERS[1][0], "leaf_1"]]
var asking := false
func drop() -> void:
	if asking or held:
		asking = false
		held = false
		for f in [main.P.fig, main.mate.fig]:
			if f.clip in ["read", "own_reach", "show", "span", "peep"]:
				f.clip = ""
		main.P.fig.give_prop(null)
var held := false
func answer(k: String) -> void:
	var w: String = main.mate.who
	if SHOWN.has(w):
		if k == "leaf_show":
			_show(w)
		else:
			_shown(w, int(k[-1]))
			main.show_lines([SHOWN[w].picks[int(k[-1])][1]], main.choices)
		return
	if k == "leaf_show":
		main.come_near()
		held = true
		main.P.fig.clip = "read"
		main.P.fig.take("book")
		var l := Sprite3D.new() # pressed between the two open pages, its stem looking out
		l.texture = load("res://stamps/leaf.png")
		l.pixel_size = .0003
		l.shaded = true
		l.double_sided = true
		l.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		l.rotation = Vector3(-PI / 2., .22, 0)
		l.position = Vector3(.045, .046, .02)
		main.P.fig.tool.add_child(l)
		main.mate.fig.clip = "own_reach"
		main.show_lines(["잎맥만 남았군요. 만지지는 않겠습니다.", "가장 많이 펼치는 쪽입니까, 이제 더 보고 싶은 쪽입니까?"], func():
			asking = true
			main.choices())
		return
	var i := int(k[-1])
	_mine().get_or_add("shown", {})["nasera"] = [Purse.day(), i]
	drop()
	main.keep()
	main.show_lines([ANSWERS[i][1]], main.choices)
func opening(who: String) -> Array: # another day
	var q: Array = mine().get("shown", {}).get(who, [])
	if SHOWN.has(who): # still the same cover; only if the lid was opened to her; and when the light is that light again
		return ["leaf", SHOWN[who].then] if q and Purse.day() > q[0] and not main.bond.of(who).said.has("leaf") and {lux = cover(), valkyrie = q[1] == 0, dami = main.sky.time == "dusk" and main.sky.weather == "clear"}[who] else []
	if who != "nasera" or q.is_empty() or Purse.day() <= q[0] or main.bond.of(who).said.has("leaf"):
		return []
	return ["leaf", ["저도 공책 한 귀를 열어 두었습니다.", "제 것은 아직 보고 싶은 쪽에 있습니다."]]
