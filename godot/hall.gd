class_name Hall extends RefCounted
## What stands in the museum. On an island there is one for everybody, and the island keeps it (moshi-server/src/museum.ts); walking alone you have your own (purse.museum).
## A gift is out of the bag before anybody is asked: it is written down as `gift` on your own page, {id, l: [[kind, length], ...]}, and the island is asked once that page lies there.
## Its word is the last one: of each kind, it stands there now, or somebody was first and it is in your bag again. Until then it is in neither, and it is written which; so
## whatever goes out in between, a line or a computer, nothing is lost and nothing is there twice.
const AGAIN := 6.
## What is taken, which is not the same as what has a stand: the stands of the room are as many as there is wall, and what swims needs none (pond.gd). The island has the same
## list (TAKES in museum.ts) and sends its own; what is not on both is not asked for. One that sends none is from when there were twenty-four.
const FIRST := ["minnow", "crucian", "carp", "mackerel", "seabream", "tiger", "dragon", "cicada", "hopper", "firefly", "rhino", "shell", "glass", "stone", "camellia", "daisy", "wood", "cone", "apple", "honey", "fossil", "conch", "urchin", "abalone"]
const TAKES := FIRST + ["catfish", "goldfish", "sculpin", "salmon", "olive_flounder"]
## What she says of those who came after the stands were built, when the first of them arrives.
const SAYS := {
	catfish = "돌 밑에 없다고? 수염부터 찾아보는 거야.",
	goldfish = "저 꼬리, 펼치면 부채만 한 거야. 내 손보다 조금 작지만.",
	sculpin = "돌이 하나 줄었지? 저쪽에 하나 늘어난 거야.",
	salmon = "잠깐 보는 거야. 물결하고 반대로 가잖아.",
	olive_flounder = "모래가 눈을 깜빡였다고? 제대로 본 거야."}
var takes: Array = TAKES
var main: Node3D
var heard := false # an island has told what stands there
var stands := {} # kind -> [who brought it first]; of before there was one for all, everybody who had
var busy := false
var t := 99.
var told := false # that there was no room for it

func _init(m: Node3D) -> void:
	main = m
func alone() -> bool:
	return main.net.url == "" or main.net.state == "" and not heard
## Whether it can be said at all what stands there.
func known() -> bool:
	return heard or alone()
func has(k: String) -> bool:
	return main.purse.museum.has(k) if alone() else stands.has(k)
## Whether one of these is wanted here at all, now or once it has been given.
func wants(k: String) -> bool:
	return k in (TAKES if alone() else takes)
func kinds() -> Array: # all that are counted
	return TAKES.filter(wants)
func who(k: String) -> Array:
	if alone():
		return [main.purse.museum[k]] if main.purse.museum.has(k) else []
	return stands.get(k, [])
func all() -> Dictionary: # for the stands of the room
	return main.purse.museum if alone() else stands
func hear(o) -> void: # from the island; null from one that has none yet
	heard = o is Dictionary and o.get("shown") is Dictionary
	stands = {}
	takes = FIRST
	if heard:
		if o.get("takes") is Array:
			takes = o.takes.filter(func(k): return k is String)
		for k in o.shown:
			var l: Array = o.shown[k].filter(func(w): return w in main.FRIENDS) if o.shown[k] is Array else []
			if l:
				stands[str(k)] = l
	if main.shop.id == "museum" and main.shop.room:
		main.shop.room.fill(all())
static func clean(o) -> Dictionary:
	if not o is Dictionary or not o.get("id") is String or not o.get("l") is Array:
		return {}
	var l: Array = o.l.filter(func(q): return q is Array and q.size() == 2 and q[0] is String and Shared._whole(q[1])).map(func(q): return [q[0], float(q[1])])
	return {id = o.id, l = l, home = o.get("home") == true} if l else {}
func gift() -> Dictionary: # on its way there, or home again
	return main.purse.mine().get("gift", {})

## Why nothing can be given now, or "".
func shut() -> String:
	if alone():
		return ""
	if gift():
		return "맡긴 것을 적고 있는 거야. 잠깐만 기다리는 거야."
	if not main.net.on():
		return "섬 장부를 펼 수가 없는 거야. 다시 이어지면 받는 거야. 그건 가방에 잘 넣어 두는 거야."
	return "" if heard else "전시 기록을 아직 확인하는 중인 거야. 그건 가방에 잘 넣어 두는 거야."
## One of each of these kinds.
func give(l: Array) -> void:
	var p: Purse = main.purse
	if alone():
		var got := []
		for k in l:
			if wants(k) and not p.museum.has(k) and p.use(k, 1):
				p.museum[k] = main.me.who
				got.append(k)
		if got:
			main.stamps.did("S20")
		main.shop.room.fill(all())
		main.keep()
		_thank(got, [])
		return
	if shut():
		return
	var g := []
	for k in l:
		var i: int = p.mine().bag.find_custom(func(q): return q.k == k)
		if i >= 0 and wants(k) and not has(k):
			p.take(i)
			g.append([k, p.long])
	if g.is_empty():
		return
	p.mine().gift = {id = "gift-%x-%x" % [int(Time.get_unix_time_from_system() * 1000.), randi()], l = g, home = false}
	main.keep()
	told = false
	t = 99.
	step(0.)
func step(dt: float) -> void:
	t += dt
	var g := gift()
	if g.is_empty() or busy or t < AGAIN:
		return
	if g.home:
		_home(g)
	elif heard and main.net.on() and main.net.page:
		t = 0.
		busy = true
		main.net.page.flush(func(): # the island reads it on your page
			if not is_same(gift(), g) or not main.net.on():
				busy = false
				return
			main.net.ask("/gift", HTTPClient.METHOD_POST, JSON.stringify({id = g.id, tab = main.parcel.tab()}), func(st, o):
				busy = false
				main.parcel.lines(o.get("lines"))
				if o.get("museum") is Dictionary and main.net.newer(o, "museum"):
					hear(o.museum)
				if st == 200 and o.get("got") is Array and is_same(gift(), g):
					_settled(g, o.got)))
func _settled(g: Dictionary, got: Array) -> void:
	var back: Array = g.l.filter(func(q): return not q[0] in got)
	_thank(got.filter(func(k): return not Goods.about(str(k)).is_empty()), back.map(func(q): return q[0]))
	g.l = back
	g.home = true
	if got:
		main.stamps.did("S20")
	_home(g)
func _home(g: Dictionary) -> void:
	t = 0.
	var n: int = g.l.size()
	for q in g.l.duplicate():
		if Goods.about(q[0]).is_empty() or not main.purse.fits(q[0]):
			continue
		main.purse.lay(q[0], q[1])
		g.l.erase(q)
	if g.l.is_empty():
		main.purse.mine().erase("gift")
	elif not told:
		told = true
		main.toast("가방에 자리가 나면 %s 돌려받을게요" % Talk.object(Goods.about(g.l[0][0]).name))
	if n == 0 or g.l.size() < n:
		main.keep()
static func names(l: Array, of: Dictionary) -> String:
	var n: Array = l.map(func(w): return of.get(w, w))
	return n[0] if n.size() == 1 else ", ".join(n.slice(0, -2).map(func(q): return q) + [Talk.with(n[-2]) + " " + n[-1]])
func _thank(got: Array, back: Array) -> void:
	var s := ""
	if got:
		var swims: Array = got.filter(func(k): return SAYS.has(k))
		s = "%s. 받침에 이름도 적어 두는 거야." % ", ".join(got.map(func(k): return Goods.about(k).name))
		if swims:
			s = "%s. %s %s" % [", ".join(got.map(func(k): return Goods.about(k).name)), {fresh = "발밑 연못에 놓아준 거야.", mouth = "물안경통으로 들여다보면 있는 거야.", sea = "물안경통으로 들여다보면 있는 거야."}[Pond.water(swims[0])], SAYS[swims[0]]]
	if back:
		var by := who(back[0])
		s += (" " if s else "") + "%s %s 먼저 맡긴 거야. 도로 넣어 두는 거야." % [Talk.topic(", ".join(back.map(func(k): return Goods.about(k).name))), Talk.subject(names(by, main.NAMES)) if by and back.size() == 1 else "다른 이웃이"]
	if s == "":
		return
	if main.shop.id == "museum":
		main.shop.say("고마운 거야" if got else "한발 늦은 거야", s)
	else:
		main.toast("박물관에 맡겼어요: " + ", ".join(got.map(func(k): return Goods.about(k).name)) if got else "박물관에 벌써 있어서 도로 가져왔어요")
