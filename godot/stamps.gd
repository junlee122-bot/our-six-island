class_name Stamps extends RefCounted
## What you have done on the island, which the notebook notices a little later (design paper 55, words/stamps.json). Sixty are named there; those with a `how`
## can be had now, the others are a corner folded down. Nothing is counted for its own sake: each is for having done a thing once, alone and on any day.
## In your own page, mine().stamps: got {id: [the day, 1 when it was found in what was written before, -1 for a day nobody wrote down]}, gifts {"10": day},
## new [what you have not looked at yet], wish: the one you would like to do next, leaf: the page the pressed leaf lies in, shown {who: [the day, what you answered]}.
## It is in nobody else's page, nobody else is told, and there is no list of who has how many.
const GIFTS := {10: "잎맥 책갈피"}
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
	for k in ["wish", "leaf"]:
		if o.get(k) is String and o[k]:
			c[k] = o[k]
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
		"S31":
			return -1 if m.get("first", "") in ["plain", "done"] else null
		"S38":
			var d: Array = m.get("snaps", []).filter(func(q): return q.get("o", false)).map(func(q): return int(q.d))
			return d.min() if d else null
		"S42":
			return -1 if m.post.box.any(func(q): return q.get("read", false)) else null
		"S43":
			return -1 if m.get("errand", {}).get("done", {}) or m.get("errand", {}).get("on", {}) else null
		"S44":
			var d: Array = m.get("errand", {}).get("done", {}).values().map(func(q): return int(q[0]))
			return d.min() if d else null
	return null
static func _first(met: Dictionary, is_it: Callable):
	var d := met.keys().filter(is_it).map(func(k): return int(met[k]))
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
				var old: bool = before or id == "S20" # the museum's book comes from the island a little later than the page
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
	_new(id)
	if m.get("wish", "") == id:
		m.erase("wish")
	stir = true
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
func asks(who: String) -> Array:
	if who != "nasera" or not leaf() or mine().get("shown", {}).has(who):
		return []
	return [["책갈피 보여 주기", "leaf_show"]] if not asking else [[ANSWERS[0][0], "leaf_0"], [ANSWERS[1][0], "leaf_1"]]
var asking := false
func drop() -> void:
	if asking or held:
		asking = false
		held = false
		for f in [main.P.fig, main.mate.fig]:
			if f.clip in ["read", "own_reach"]:
				f.clip = ""
var held := false
func answer(k: String) -> void:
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
	if who != "nasera" or q.is_empty() or Purse.day() <= q[0] or main.bond.of(who).said.has("leaf"):
		return []
	return ["leaf", ["저도 공책 한 귀를 열어 두었습니다.", "제 것은 아직 보고 싶은 쪽에 있습니다."]]
