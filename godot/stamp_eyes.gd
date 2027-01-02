class_name StampEyes extends RefCounted
## What is noticed only while you do it, for the stamps (stamps.gd) that leave no other trace and have no one place in the code. It looks and never touches anything.
## Being carried somewhere, asleep or by somebody's story, is not going there: a leap of more than a few steps begins every walk anew.
var s: Stamps
var main: Node3D
var page # whose page all of this was seen on
var t := 0.

func _init(of: Stamps) -> void:
	s = of
	main = s.main
func fresh() -> void:
	walked = 0.
	last = Vector2.INF
	asked = {}
	arch = {}
	been = {}
	wet = false
	bite = -1.
	stood = {}
	seen = {}
	opened = {}
func run(dt: float) -> void:
	if main.title.visible or not is_same(page, main.purse.mine()):
		page = main.purse.mine()
		fresh()
		return
	_book(dt)
	_bite(dt)
	t += dt
	if t > .5:
		t = 0.
		_moved()
	if main.going or main.story.running() or main.story.arrival.due() or main.nap.step != "":
		_halt()
		return
	_walk()
	_still(dt)
	_water()

# ---- on your own feet
var walked := 0.
var last := Vector2.INF # where you were out of doors
var asked := {} # somebody you looked for on the map: who, and whether it was far enough to be looking
var arch := {} # the bridge you stepped on, and from which end
var been := {} # the square and your home: where you set out from, and whether you have been far
func _halt() -> void:
	last = Vector2.INF
	arch = {}
	been = {}
func _walk() -> void:
	var p: Vector2 = main.P.p
	var in_: bool = main.shop.inside()
	_sought(p)
	if in_:
		arch = {}
		if main.shop.id == main.homes.my_home():
			_base("home", p)
		return
	var step := p.distance_to(last) if last != Vector2.INF else 0.
	last = p
	if step > 1.5: # not walked
		arch = {}
		been = {}
		return
	if step > 0. and main.P.act == "idle":
		walked += step
		if walked > 2.:
			s.did("S01")
	_arch(p)
	_base("square" if p.length() < 13. else "home" if main.haul.in_yard(main.me.who, p) else "", p)
func places(who: String) -> Array: # where one would have come to them: to themselves, or to their door
	var l := []
	if who.begins_with("door:"):
		return main.shop.doors.filter(func(o): return "door:" + o.id == who).map(func(o): return o.p)
	var q: Dictionary = main.story.nests.body(who) if who != "gabung" else {p = main.G.p}
	if q.is_empty():
		return l
	if q.p.y > Guests.AWAY.y * .5:
		l.append(q.p)
	var k: String = "light" if who == "gabung" else Days.node(who, Nests.room_of(who)).trim_prefix("door:")
	return l + main.shop.doors.filter(func(o): return o.id == k).map(func(o): return o.p)
func _sought(p: Vector2) -> void:
	var near := func(r: float) -> bool: return places(asked.who).any(func(q): return p.distance_to(q) < r)
	if main.sought and main.sought != asked.get("who", ""):
		asked = {who = main.sought}
		if near.call(12.): # one can see that from here
			asked = {}
	elif asked and near.call(4.):
		asked = {}
		s.did("S03")
func _arch(p: Vector2) -> void:
	for q in Place.d.spans:
		if q.kind != "arch":
			continue
		var a := Vector2(q.a[0], q.a[1])
		var d := Vector2(q.b[0], q.b[1]) - a
		var u := (p - a).dot(d) / d.length_squared()
		if absf((p - a).cross(d.normalized())) > q.w + .5 or u < -.12 or u > 1.12:
			if arch.get("id", "") == q.id:
				arch = {}
			continue
		if arch.get("id", "") != q.id:
			if u < .2 or u > .8:
				arch = {id = q.id, from = roundf(u)}
		elif absf(u - arch.from) > .88:
			arch = {}
			s.did("S09")
		return
func _base(k: String, p: Vector2) -> void:
	if k:
		if been.get(k, {}).get("far", false):
			s.did("S10")
		var h: Dictionary = main.haul.home(main.me.who)
		been[k] = {p = Vector2.ZERO if k == "square" else Vector2(h.x, h.z), far = false}
	for b in been:
		if not main.shop.inside() and p.distance_to(been[b].p) > 40.:
			been[b].far = true

# ---- standing a moment before something
var stood := {}
func _dwell(k: String, on: bool, dt: float, long: float) -> void:
	stood[k] = stood.get(k, 0.) + dt if on else 0.
	if stood[k] > long:
		s.did(k)
func _still(dt: float) -> void:
	var p: Vector2 = main.P.p
	var calm: bool = not main.shop.inside() and main.P.v < .1
	_dwell("S26", calm and main.purse.mine().crops.any(func(q): return Play.CROPS.get(q[0], {}).has("flower") and p.distance_to(Vector2(q[1], q[2])) < 2.2 and main.play.ripe(q)), dt, .8)
	var hall: Node3D = main.eaves.knots[0].get_parent() if main.eaves.knots and is_instance_valid(main.eaves.knots[0]) else null
	_dwell("S58", calm and hall != null and Eaves.POSTS.any(func(o): var w: Vector3 = hall.global_transform * o; return p.distance_to(Vector2(w.x, w.z)) < 2.4), dt, 1.6)
	if main.eaves.runs.any(func(r): return r[0] == "me"):
		s.did("S58")
var wet := false
func _water() -> void: # out of it by yourself, and not because the sea had had enough of you
	if main.play.wet or not main.play.dip.is_empty():
		wet = main.play.dip.get("out", false)
	elif wet:
		wet = false
		s.did("S18")
var bite := -1. # how much of it there still is
func _bite(dt: float) -> void:
	if main.P.act == "eat":
		bite = main.P.lock
	elif bite >= 0.:
		if bite <= dt * 1.5 + .02:
			s.did("S29")
		bite = -1.

# ---- your own things: the same one, a little further along
var seen := {} # what stands there: its node -> where
func _moved() -> void:
	if main.haul.busy():
		return
	var now := {}
	for it in main.haul.all:
		if it.who == main.me.who and is_instance_valid(it.n):
			var i: int = it.n.get_instance_id()
			now[i] = it.p
			if seen.has(i) and seen[i].distance_to(it.p) > .25:
				s.did("S35")
	seen = now

# ---- at a counter, and at the mirror
const COUNTERS := ["clothes", "seeds", "brolly", "salon", "furniture", "goods", "photo"]
const LITTLE := ["glasses", "cap", "bag"]
var opened := {} # as it was when the page was opened
func _book(dt: float) -> void:
	var b: Book = main.book
	if not b.visible:
		opened = {}
		stood.S14 = 0.
		return
	var now := [b.sel, not b.trial.is_empty(), FramesPage.kind]
	if opened.get("mode", "") != b.mode:
		opened.merge({mode = b.mode, at = now}, true)
		if not opened.has("me"):
			opened.me = main.me.duplicate()
	elif (b.mode in COUNTERS or b.pages and b._buying()) and (now[0] != opened.at[0] or now[1] or now[2] != opened.at[2]):
		s.did("S05")
	if b.mode in ["wall", "floor"] and now[0] != opened.at[0]:
		opened[b.mode] = true
		if opened.has("wall") and opened.has("floor"):
			s.did("S36")
	if b.mode == "paint" and PaintPage.want and Paint.PARTS.all(func(k): return PaintPage.want[k] != main.paint.page().on[k]):
		s.did("S37")
	if b.trial.get("dye", "") or b.trial.get("tips", ""):
		s.did("S32")
	for k in LITTLE:
		for v in [b.trial.get(k, ""), main.me[k] if main.me[k] != opened.me[k] else ""]:
			if v and v != "none":
				s.did("S33")
	if b.mode == "wardrobe" and ["top", "bottom", "shoes", "hair"].any(func(k): return main.me[k] != opened.me[k]):
		s.did("S31")
	var l: Array = FishPage.list("fish")
	_dwell("S14", b.mode == "fish" and FishPage.part == "fish" and b.sel >= 0 and b.sel < l.size() and FishPage.met(main, l[clampi(b.sel, 0, l.size() - 1)]), dt, .6)
