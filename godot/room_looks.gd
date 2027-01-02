class_name RoomLooks extends RefCounted
## How a room of your own stands, kept three times over, and how it stood before it was last changed in one go (design paper 58).
## Only where the furniture stands: what you own, what you paid and what you were given is never in here, so nothing can be had twice by it.
## In your own page, mine().rooms: {"<whose>/home/main/<floor>": {slots: {"0": how it stood}, back: how it stood before the last change}}, and how it stood is
## {v, st: [size, stairs], name, day, shut: [what could not be walked to even then], rows: [[what, floor, x, z, turned]]}; of `back` also to: what it was changed into.
## It goes nowhere but into your own book: to a friend the room is only ever as it stands.
const V := 1
const SLOTS := 3
const LONG := 12 # a name
const EASE := .02
var main: Node3D
func _init(m: Node3D) -> void:
	main = m

# ---- what is kept
static func clean(o) -> Dictionary: # a room or a kind this game does not know stays as it is
	var c := {}
	if not o is Dictionary:
		return c
	for k in o:
		if not o[k] is Dictionary:
			continue
		var q := {slots = {}}
		if o[k].get("slots") is Dictionary:
			for i in o[k].slots:
				var s := _clean(o[k].slots[i])
				if s:
					q.slots[str(i)] = s
		var b := _clean(o[k].get("back"))
		if b and b.has("to"):
			q.back = b
		if q.slots or q.has("back"):
			c[str(k)] = q
	return c
static func _clean(o) -> Dictionary:
	if not o is Dictionary or not o.get("rows") is Array or not o.get("st") is Array or o.st.size() != 2 or not o.st.all(_num):
		return {}
	var c := {v = int(o.v) if _num(o.get("v")) else V, st = [int(o.st[0]), int(o.st[1])], name = str(o.get("name", "")).left(LONG), day = int(o.day) if _num(o.get("day")) else 0, rows = _rows(o.rows)}
	if o.get("shut") is Array and o.shut:
		c.shut = o.shut.filter(func(k): return k is String)
	if o.get("to") is Array:
		c.to = _rows(o.to)
	return c
static func _num(v) -> bool:
	return (v is float or v is int) and is_finite(v)
static func _rows(l: Array) -> Array:
	return l.filter(func(q): return q is Array and q.size() >= 5 and q[0] is String and q.slice(1, 5).all(_num)).map(func(q): return [q[0], int(q[1]), float(q[2]), float(q[3]), float(q[4])] + q.slice(5))
func floor_() -> int:
	return 1 if main.homes.here.begins_with("up") else 0
static func key(who: String, f: int) -> String:
	return "%s/home/main/%d" % [who, f]
func _key() -> String:
	return key(main.me.who, floor_())
func mine() -> Dictionary: # only to be read
	return main.purse.mine().get("rooms", {}).get(_key(), {})
func slot(i: int) -> Dictionary:
	return mine().get("slots", {}).get(str(i), {})
static func shape(h: Dictionary, f: int) -> Array: # what the walls and the stairs were: the room under the roof is always the same
	return [0, 0] if f == 1 else [int(h.size), int(h.up)]
func _home() -> Dictionary:
	return main.homes.of(main.me.who)
func rows() -> Array:
	var f := floor_()
	return _home().put.filter(func(q): return int(q[1]) == f)
## The room as it stands now.
func now() -> Dictionary:
	var o := {v = V, st = shape(_home(), floor_()), name = "", day = Purse.day(), rows = rows().duplicate(true)}
	var l := _shut(o.rows).keys()
	if l:
		o.shut = l
	return o
static func same(a: Array, b: Array) -> bool:
	return a.size() == b.size() and _sign(a) == _sign(b)
static func _sign(l: Array) -> Array:
	var o := l.map(func(q): return "%s %d %.3f %.3f %.3f" % [q[0], q[1], q[2] + 0., q[3] + 0., fposmod(snappedf(q[4], .001) + .0001, TAU)])
	o.sort()
	return o
## Set up by you, and not only the bed and the kitchen that were here from the first day.
static func yours(l: Array) -> bool:
	return l.any(func(q): return not q[0] in ["cot", "kitchen"])

# ---- whether it can be done now: "" or why not
func wait_() -> String:
	if not main.homes.mine():
		return "내 집 안에서 볼 수 있어요"
	if main.haul.busy():
		return "손에 든 것을 먼저 내려놓아요"
	if main.story.running() or main.story.visit.stage == "in" or main.talking:
		return "손님과 하던 일을 마치고 바꿀게요"
	if not main.shop.going.is_empty() or main.nap.step != "" or not main.play.job.is_empty() or main.P.act == "sit":
		return "하던 일을 마치고 바꿀게요"
	return ""
## Everything that is written down at once: if the disk will not have it, nothing was changed.
func _write(change: Callable) -> bool:
	var m: Dictionary = main.purse.mine()
	var h := _home()
	var was := [h.put, h.box, m.get("rooms", {}).duplicate(true), m.get("stamps", {}).duplicate(true), main.stamps.stir]
	change.call(m.get_or_add("rooms", {}).get_or_add(_key(), {slots = {}}))
	if main.keep():
		return true
	h.put = was[0]
	h.box = was[1]
	for i in 2: # as it was, and not there when it was not there
		var k: String = ["rooms", "stamps"][i]
		if was[i + 2]:
			m[k] = was[i + 2]
		else:
			m.erase(k)
	main.stamps.stir = was[4]
	main.stamps._faces()
	return false
## Into one of the three. Its name stays with it.
func keep(i: int) -> bool:
	if wait_() or i < 0 or i >= SLOTS:
		return false
	var o := now()
	o.name = slot(i).get("name", "")
	return _write(func(r): r.get_or_add("slots", {})[str(i)] = o)
func drop(i: int) -> bool:
	return not slot(i).is_empty() and _write(func(r): r.slots.erase(str(i)))
func call_it(i: int, name_: String) -> bool:
	var s := name_.strip_edges().left(LONG)
	return not slot(i).is_empty() and (slot(i).name == s or _write(func(r): r.slots[str(i)].name = s))
## How it stood before, as long as nothing has been moved since.
func back() -> Dictionary:
	var b: Dictionary = mine().get("back", {})
	return b if b and b.st == shape(_home(), floor_()) and same(b.to, rows()) else {}

# ---- what would come of it. Nothing in the room is touched.
## {rows: what will stand, state: of each of them stay, move or new, box: the store room after it, out and into: {what: how many}, short and stuck: rows that stay empty,
##  where: {what: how many of it are on the other floor}, held: what stays where it is of itself, grown, odd: how many things this game does not know, same, block: why it cannot be}
func plan(q: Dictionary) -> Dictionary:
	var h := _home()
	var f := floor_()
	var st := shape(h, f)
	var was := rows()
	var o := {rows = [], state = [], box = {}, out = {}, into = {}, short = [], stuck = [], where = {}, held = [], grown = q.st[0] < st[0], odd = 0, same = false, block = ""}
	if int(q.v) > V or q.st[0] > st[0]:
		o.block = "새 판에서 담은 모습이에요. 게임을 새로 받은 뒤에 놓을 수 있어요"
		return o
	var want: Array = q.rows.filter(func(r): return Haul.KINDS.has(r[0]))
	o.odd = q.rows.size() - want.size()
	want = Homes.grown(want, q.st[0], st[0]) if f == 0 else want.duplicate(true)
	# nobody is left without a bed or a kitchen: the one that stands here stays, when there would be no other
	var else_: Array = h.put.filter(func(r): return int(r[1]) != f)
	for is_ in [func(k): return Haul.KINDS[k].has("lie"), func(k): return k == "kitchen"]:
		if not (want + else_).any(func(r): return is_.call(r[0])):
			for r in was.filter(func(x): return is_.call(x[0])):
				want.push_front(r.duplicate())
				o.held.append(r[0])
	var have: Dictionary = h.box.duplicate()
	for r in was:
		have[r[0]] = int(have.get(r[0], 0)) + 1
	# first what stands where it should already, then beds and kitchens, then the rest in the order it was kept
	var left := was.duplicate()
	var here := []
	var more := []
	for r in want:
		var i := left.find_custom(func(x): return same([x], [r]))
		if i >= 0:
			here.append(r)
			left.remove_at(i)
		else:
			more.append(r)
	var first := more.filter(func(r): return Haul.KINDS[r[0]].has("lie") or r[0] == "kitchen")
	var go := [] # [row, state]
	for r in here + first + more.filter(func(x): return not x in first):
		if int(have.get(r[0], 0)) < 1:
			o.short.append(r)
			o.where[r[0]] = else_.filter(func(x): return x[0] == r[0]).size()
			continue
		have[r[0]] -= 1
		go.append(r)
	# all of it put up where nobody can see it, and the room walked through
	var H: Homes = main.homes
	var b := Shop.base(H.here)
	var lifted := []
	for it in main.haul.all:
		if it.get("room", "") == H.here and Place.moving.has(it.n):
			lifted.append([it.n, Place.moving[it.n]])
			Place.drop_solid(it.n)
	var keys := []
	for i in go.size():
		var r: Array = go[i]
		var it := {k = r[0], who = main.me.who, room = H.here, n = "look%d" % i}
		var p := b + Vector2(r[2], r[3])
		if i < here.size() or main.haul.fits(it, p, r[4], EASE):
			if not Haul.KINDS[r[0]].has("flat"):
				Place.put_solid(it.n, [p.x, p.y, Haul.KINDS[r[0]].w, Haul.KINDS[r[0]].d, r[4]])
				keys.append(it.n)
			o.rows.append(r)
			var k := left.find_custom(func(x): return x[0] == r[0]) if i >= here.size() else -1
			o.state.append("stay" if i < here.size() else "move" if k >= 0 else "new")
			if k >= 0:
				left.remove_at(k)
			elif i >= here.size():
				o.out[r[0]] = int(o.out.get(r[0], 0)) + 1
		else:
			o.stuck.append(r)
			have[r[0]] += 1
	for k in _shut(o.rows):
		if not k in q.get("shut", []) and not o.block:
			o.block = {bed = "침대까지 걸어갈 길이 막혀요", kitchen = "부엌 앞에 설 자리가 없어요", stair = "계단까지 걸어갈 길이 막혀요"}[k]
	if not o.block:
		o.block = _friends(o.rows)
	for k in keys:
		Place.drop_solid(k)
	for l in lifted:
		Place.put_solid(l[0], l[1])
	for r in left:
		o.into[r[0]] = int(o.into.get(r[0], 0)) + 1
	if o.stuck.any(func(r): return Haul.KINDS[r[0]].has("lie") or r[0] == "kitchen") and not o.block: # that is no room to live in
		o.block = "침대나 부엌이 설 자리가 안 나요"
	for k in have:
		if have[k] > 0:
			o.box[k] = have[k]
	o.same = same(o.rows, was)
	return o
## What cannot be walked to from the door. What stands in the room is whatever is solid just now.
func _shut(l: Array) -> Dictionary:
	var H: Homes = main.homes
	var b := Shop.base(H.here)
	var o := {}
	for r in l:
		var k: Dictionary = Haul.KINDS.get(r[0], {})
		var p := b + Vector2(r[2], r[3])
		if k.has("lie") and not o.has("bed") and not H.reached(p, k.w + .4):
			o.bed = true
		if r[0] == "kitchen" and not Homes.WORK.any(func(x): return H.reached(p + Vector2(x, .84).rotated(-r[4]), .25)):
			o.kitchen = true
	if floor_() == 0 and _home().up and not H.reached(b + H.stair_at(int(_home().size)) + Vector2(0, 1.35), .45):
		o.stair = true
	return o
## Nobody has a chair drawn from under them, or a cupboard set down on their feet.
func _friends(l: Array) -> String:
	var H: Homes = main.homes
	var b := Shop.base(H.here)
	for w in main.net.mates:
		var q = main.net.mates[w]
		if Shop.inside_at(q.p) != H.here:
			continue
		if q.is_.act == "sit":
			for it in main.haul.all:
				if it.get("room", "") == H.here and Haul.KINDS[it.k].has("seat") and Haul.gap(it, q.p) < .25 and not l.any(func(r): return r[0] == it.k and it.p.distance_to(b + Vector2(r[2], r[3])) < .003 and absf(angle_difference(r[4], it.a)) < .003):
					return "%s 일어나면 바꿀게요" % Talk.subject(main.NAMES[w])
		elif not Place.stand(q.p, .12) or not H.reached(q.p, .45):
			return "%s 서 있는 자리예요. 비켜 주면 바꿀게요" % Talk.subject(main.NAMES[w])
	return ""

# ---- and doing it
## What was shown is what is done: if the room or the store room has changed meanwhile, it is looked through again first.
func put(q: Dictionary, shown: Dictionary, some := false, undo := false) -> bool:
	if wait_():
		return false
	var p := plan(q)
	if p.same or p.block or not some and (p.short or p.stuck or p.odd) or shown and (not same(shown.rows, p.rows) or shown.box != p.box):
		return false
	var h := _home()
	var f := floor_()
	var b := now()
	b.to = p.rows.duplicate(true)
	if not _write(func(r):
		h.put = h.put.filter(func(x): return int(x[1]) != f) + p.rows
		h.box = p.box
		if undo:
			r.erase("back")
		else:
			r.back = b):
		return false
	main.homes.sync()
	if main.homes.walled(): # shut in by it: back to the door
		main.go(main.shop.mats[main.homes.here])
	main.presents.did("decorate")
	return true

# ---- how it is said
const MANY := ["", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉", "열"]
static func many(n: int) -> String:
	return "%s 개" % (MANY[n] if n < MANY.size() else str(n))
static func things(l: Dictionary) -> String:
	var o := []
	for k in l:
		if o.size() == 2 and l.size() > 3:
			break
		o.append("%s %s" % [Haul.KINDS[k].name, many(l[k])])
	if o.size() < l.size():
		var n := 0
		for k in l.keys().slice(o.size()):
			n += l[k]
		o.append("그 밖에 %s" % many(n))
	return ", ".join(o)
static func said(p: Dictionary) -> String: # a long list is only counted: the plan shows which
	var a := things(p.out)
	var b := things(p.into)
	if a.length() + b.length() > 34:
		a = "가구 " + many(p.out.values().reduce(func(x, y): return x + y, 0))
		b = ("" if p.out else "가구 ") + many(p.into.values().reduce(func(x, y): return x + y, 0))
	if p.out and p.into:
		return "%s를 꺼내고, %s는 창고에 넣을게요." % [a, b]
	if p.out:
		return "%s를 창고에서 꺼낼게요." % a
	if p.into:
		return "%s를 창고에 넣을게요." % b
	return "지금 있는 가구의 자리만 옮길게요."
## "작은 의자 하나가 2층에 있어요."
func missing(p: Dictionary) -> String:
	var l := {}
	for r in p.short:
		l[r[0]] = int(l.get(r[0], 0)) + 1
	var o := []
	for k in l:
		var up: int = mini(int(p.where.get(k, 0)), l[k])
		o.append("%s %s가 %s에 있어요" % [Haul.KINDS[k].name, many(up), "1층" if floor_() else "2층"] if up else "%s %s가 지금은 없어요" % [Haul.KINDS[k].name, many(l[k])])
	return ". ".join(o.slice(0, 2)) + ("." if o else "")
