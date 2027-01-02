class_name Meal extends RefCounted
## One dish by several hands: whoever has fished lays the mackerel by, whoever has a radish adds it, one cuts, one stirs, and it stands on the low table beside the kitchen in the bakery.
## One friend alone can do all of it, or set down what they have cooked for themselves, or, played alone, sit there and eat it.
## Three things are kept apart: what you can do is yours; the dish is the island's, and only the server says how far it is (moshi-server/src/meal.ts); and that you ate it,
## and with whom, is on your own page: r.deeds["meal-…"] = {v: "braised:mackerel:c" (what, what of it was yours, c cut and s stirred), with, day}.
## What you lay by leaves the bag for r.lent = [{id, s, k, n, cm}] in the same breath, and only the server's word lets it out of there again:
## it was cooked, and is gone; or it was taken back, and lies in the bag. Asked again and again until there is an answer, whatever happened in between.
const DISHES := {soup = ["carrot", "carrot"], braised = ["radish", "mackerel"], compote = ["apple", "honey"], stew = []} # as moshi-server/src/meal.ts
const WHOLE := 9
const ROOM := "bakery"
static var TABLE := Vector2.ZERO # in the bakery (_init), on the rug before the oven, a step from the kitchen
const SEATS := [Vector2(-.86, 0), Vector2(.86, 0), Vector2(0, .8), Vector2(0, -.8)]
const HIGH := .275 # of the table's top above the mat
const SHELF := Vector2(-1.04, -.2) # from the kitchen
const AGAIN := 3. # seconds between asking and asking again
const BOWL := 100. # so long a bowl stands before whoever has eaten
var main: Node3D
var known := false # the server has heard of such a thing
var pots: Array = [] # [{id, day, dish, did: {k: {who: v}}}], today's and yesterday's, as they were begun
var table: Node3D
var larder: Node3D
var there: Array = [] # what lies on the shelf and on the table
var looks := ""
var bowls := {} # seat -> {n, t}
var tried := {} # what was asked for, and when
var t := 0.
var beat := 0.
var eating := {} # {t, id, k, seat}
var before := 0 # how many urgent things there were, for R

func _init(m: Node3D) -> void:
	main = m
	TABLE = Shop.base(ROOM) + Vector2(-2.55, 1.72)
	table = Node3D.new()
	main.add_child(table)
	table.position = Vector3(TABLE.x, Place.walk_y(TABLE.x, TABLE.y), TABLE.y)
	for k in ["mealmat", "mealtable"]:
		table.add_child(Goods.make(k))
	Place.put_solid("mealtable", [TABLE.x, TABLE.y, .42, 0., 0.])
	var s: Dictionary = main.play.spots.kitchen
	larder = Goods.make("larder")
	main.add_child(larder)
	var p: Vector2 = s.p + SHELF.rotated(-s.a)
	larder.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
	larder.rotation.y = s.a
	Place.put_solid("larder", [p.x, p.y, .28, .19, s.a])
static func times(v) -> int:
	return int(v) if v is String and v.is_valid_int() else 0
static func day_of(id: String) -> int:
	return int(id.get_slice("-", 1))
static func clean(o) -> Array:
	var l := []
	if o is Array:
		for e in o:
			if e is Dictionary and e.get("id") is String and e.get("k") is String and Shared._whole(e.get("s")) and Shared._whole(e.get("n")) and Shared._whole(e.get("cm")):
				l.append({id = e.id, k = e.k, s = int(e.s), n = int(e.n), cm = float(e.cm), home = e.get("home") == true})
	return l
func lent() -> Array:
	return main.purse.mine().get("lent", [])
func me() -> String:
	return main.me.who

# ---- how it stands
func hear(l, fresh: bool) -> void:
	var was := pots
	known = l is Array
	pots = []
	for q in l if known else []:
		if q is Dictionary and q.get("id") is String and q.get("did") is Dictionary and DISHES.has(q.get("dish")) and Shared._whole(q.get("day")):
			var o := {id = q.id, day = int(q.day), dish = q.dish, did = {}}
			for k in q.did:
				if q.did[k] is Dictionary:
					o.did[k] = Shared._names(q.did[k])
			pots.append(o)
	remember()
	if Knack.on:
		for q in pots:
			if some(q, "stir") and (q.did.stir.has(me()) or q.did.get("cut", {}).has(me())) and q.day >= Kst.day() - 1:
				main.knack.cooked(q.dish, q.id)
	if not fresh:
		for q in pots:
			var b: Array = was.filter(func(o): return o.id == q.id)
			for k in q.did:
				for w in q.did[k]:
					if w != me() and (b.is_empty() or b[0].did.get(k, {}).get(w) != q.did[k][w]):
						_came(q, k, w)
	settle()
func find(id: String) -> Dictionary:
	for q in pots:
		if q.id == id:
			return q
	return {}
static func holder(q: Dictionary, s: int) -> String:
	for w in q.did.get("a%d" % s, {}):
		if times(q.did["a%d" % s][w]) > times(q.did.get("b%d" % s, {}).get(w)):
			return w
	return ""
static func some(q: Dictionary, k: String) -> bool:
	return not q.did.get(k, {}).is_empty()
static func ready(q: Dictionary) -> bool:
	return some(q, "stir") or holder(q, WHOLE) != ""
static func full(q: Dictionary) -> bool:
	return DISHES[q.dish].size() > 0 and range(DISHES[q.dish].size()).all(func(i): return holder(q, i) != "")
static func givers(q: Dictionary) -> Array:
	var l := []
	for s in [0, 1, WHOLE]:
		var w := holder(q, s)
		if w and not w in l:
			l.append(w)
	return l
## Everybody who gave something has eaten, and somebody with somebody: the bowl is empty.
func over(q: Dictionary) -> bool:
	return q.day < Kst.day() or q.did.get("eat", {}).size() > 1 and givers(q).all(func(w): return q.did.eat.has(w))
func open() -> Array: # what is being gathered or cooked today
	return pots.filter(func(q): return q.day == Kst.day() and not ready(q) and givers(q))
func mine_at(id: String, s: int) -> bool:
	return lent().any(func(e): return e.id == id and e.s == s)
func _name(w: String) -> String:
	return main.NAMES.get(w, w)
func _names(l: Array) -> String:
	return ", ".join(l.map(_name))

# ---- what is laid by, and what becomes of it
## The number of a pot of this dish that nobody has begun, or that has been emptied again.
func _fresh(dish: String) -> String:
	for n in 20:
		var id := "meal-%d-%s-%d" % [Kst.day(), dish, n]
		var q := find(id)
		if (q.is_empty() or givers(q).is_empty() and not some(q, "cut") and not some(q, "stir")) and not lent().any(func(e): return e.id == id):
			return id
	return ""
func lend(id: String, s: int, k: String) -> void:
	var m: Dictionary = main.purse.mine()
	var i: int = m.bag.find_custom(func(q): return q.k == k)
	if i < 0 or id == "" or mine_at(id, s):
		return
	main.purse.take(i)
	var cm: float = main.purse.long
	var q := find(id)
	var n := 1 + maxi(times(q.did.get("a%d" % s, {}).get(me())), times(q.did.get("b%d" % s, {}).get(me()))) if q else 1
	if not m.has("lent"):
		m.lent = []
	m.lent.append({id = id, s = s, k = k, n = n, cm = cm, home = false})
	main.keep()
	settle()
func settle() -> void:
	for e in lent().duplicate():
		_settle(e)
func _settle(e: Dictionary) -> void:
	var q := find(e.id)
	var today := day_of(e.id) == Kst.day()
	if q:
		if times(q.did.get("b%d" % e.s, {}).get(me())) >= e.n:
			_home(e)
			return
		if times(q.did.get("a%d" % e.s, {}).get(me())) >= e.n:
			if some(q, "eat" if e.s == WHOLE else "stir"):
				_gone(e)
				return
			if today and (not e.home or some(q, "cut")):
				return
	var k := ("b" if e.home or not today else "a") + str(e.s)
	var key: String = e.id + k + str(e.n)
	if not known or not main.net.on() or t - tried.get(key, -99.) < AGAIN:
		return
	tried[key] = t
	main.shared.ask(e.id, k, str(e.n), func(why): _told(e, k, why))
func _told(e: Dictionary, k: String, why: String) -> void:
	if why in ["far", "not here"] or not lent().has(e):
		return
	if k[0] == "a":
		if why and why != "given back":
			main.toast("그 자리에는 벌써 다른 친구 것이 있어요" if why == "taken" else "그 냄비는 벌써 시작했어요. 도로 담을게요")
		if why:
			e.home = true
			main.keep()
			_settle(e)
	elif why == "":
		_home(e)
	elif why == "cooked":
		_gone(e)
	elif why == "cut":
		e.home = false
		main.keep()
func _gone(e: Dictionary) -> void:
	lent().erase(e)
	_kept()
func _home(e: Dictionary) -> void:
	if not lent().has(e):
		return
	if not main.purse.fits(e.k):
		if t - tried.get("room", -99.) > 60. and main.started:
			tried.room = t
			main.toast("올려 둔 %s, 가방에 자리가 나면 돌려 드릴게요" % Goods.about(e.k).name)
		return
	lent().erase(e)
	main.purse.lay(e.k, e.cm) # as it was: coming back from a shelf is no catch
	main.hud.gain("+ " + Goods.about(e.k).name)
	_kept()
func _kept() -> void:
	if lent().is_empty():
		main.purse.mine().erase("lent")
	main.keep()

# ---- your own page
func remember() -> void:
	var r: Dictionary = main.purse.mine()
	var changed := false
	for q in pots:
		if not q.did.get("eat", {}).has(me()):
			continue
		var gave: Array = DISHES[q.dish].filter(func(k): return holder(q, DISHES[q.dish].find(k)) == me() or q.dish == "soup" and holder(q, 1) == me())
		if holder(q, WHOLE) == me():
			gave = ["whole"]
		var o := {v = "%s:%s:%s" % [q.dish, "+".join(_once(gave)), ("c" if q.did.get("cut", {}).has(me()) else "") + ("s" if q.did.get("stir", {}).has(me()) else "")],
			with = q.did.eat.keys().filter(func(w): return w != me() and w in main.FRIENDS), day = q.day}
		if not r.has("deeds"):
			r.deeds = {}
		if r.deeds.get(q.id) != o:
			r.deeds[q.id] = o
			changed = true
	if changed:
		main.keep()
static func _once(l: Array) -> Array:
	return l.reduce(func(a, k): return a if k in a else a + [k], [])
## What the calendar says of such a day.
static func said(main: Node3D, o: Dictionary) -> Dictionary:
	var v: PackedStringArray = o.v.split(":")
	if v.size() != 3 or not DISHES.has(v[0]):
		return {}
	var what: String = Goods.about(v[0]).name
	var l := ["%s 함께 먹었어요." % Talk.with(", ".join(o.with.map(func(w): return main.NAMES.get(w, w)))) if o.with else "혼자 천천히 먹었어요."]
	if v[1] == "whole":
		l.append("내가 끓여 상에 올렸어요." if o.with else "내가 끓였어요.")
	elif v[1]:
		l.append("%s 내가 보탰어요." % Talk.topic(", ".join(Array(v[1].split("+")).map(func(k): return Goods.about(k).name))))
	elif v[2]:
		l.append("내가 %s 거들었어요." % ("썰고 저어" if v[2] == "cs" else "썰어" if v[2] == "c" else "저어"))
	return {k = "heart", t = what, s = " ".join(l)}

# ---- at the kitchen: what is waiting there comes first, then your own cooking, then what you might begin with others
func urgent() -> Array:
	var l := []
	for q in open() if known and main.net.on() else []:
		if some(q, "cut"):
			l.append({t = "stir", q = q})
		elif full(q):
			l.append({t = "cut", q = q})
		else:
			for s in DISHES[q.dish].size():
				if holder(q, s) == "" and main.play.have(DISHES[q.dish][s]) and not mine_at(q.id, s):
					l.append({t = "add", q = q, s = s, k = DISHES[q.dish][s]})
					break
	return l
func rest() -> Array:
	var l := []
	if not known or not main.net.on():
		return l
	for dish in DISHES:
		var need: Array = DISHES[dish]
		if need.is_empty() or open().any(func(q): return q.dish == dish) or lent().any(func(e): return e.id.begins_with("meal-%d-%s-" % [Kst.day(), dish]) and e.s != WHOLE and find(e.id).is_empty()):
			continue
		var have: Array = range(need.size()).filter(func(s): return main.play.have(need[s]) >= (need.slice(0, s + 1).count(need[s])))
		if have and have.size() < need.size():
			l.append({t = "lend", dish = dish, s = have[0], k = need[have[0]]})
	for e in lent():
		if e.s != WHOLE and not e.home and day_of(e.id) == Kst.day() and find(e.id) and not some(find(e.id), "cut"):
			l.append({t = "back", e = e})
	return l
func _count() -> int:
	return urgent().size() + main.play.dishes(Play.COOK).size() + rest().size()
## Which of your own dishes R has come to (play.gd dish).
func index() -> int:
	return posmod(posmod(main.play.pick_n, _count()) - urgent().size(), main.play.dishes(Play.COOK).size())
## What the kitchen's button does, when it is not your own cooking.
func choice() -> Dictionary:
	var u := urgent()
	var i := posmod(main.play.pick_n, _count())
	if i < u.size():
		return u[i]
	i -= u.size() + main.play.dishes(Play.COOK).size()
	return rest()[i] if i >= 0 else {}
func line(o: Dictionary) -> String:
	var more := "   R 다른 것"
	match o.t:
		"cut":
			return "함께 모은 재료 썰기 · %s%s" % [Goods.about(o.q.dish).name, more]
		"stir":
			return "냄비에 넣고 젓기 · %s%s" % [Goods.about(o.q.dish).name, more]
		"add":
			var who := givers(o.q).filter(func(w): return w != me())
			return "%s 보태기 · %s%s%s" % [Goods.about(o.k).name, Goods.about(o.q.dish).name, " (%s 기다려요)" % Talk.subject(_names(who)) if who else "", more]
		"lend":
			var left: Array = DISHES[o.dish].duplicate()
			left.remove_at(o.s)
			return "%s 먼저 올려 두기 · %s 누구든 보태면 %s%s" % [Goods.about(o.k).name, Talk.topic(Goods.about(left[0]).name), Goods.about(o.dish).name, more]
		"back":
			return "올려 둔 %s 도로 담기%s" % [Goods.about(o.e.k).name, more]
	return ""
func act() -> void:
	var o := choice()
	var s: Dictionary = main.play.spots.kitchen
	var at := func(x: float) -> Vector2: return s.p + Vector2(x, .84).rotated(-s.a)
	match o.get("t", ""):
		"add", "lend":
			var id: String = o.q.id if o.t == "add" else _fresh(o.dish)
			main.face(main.P, Vector2(larder.position.x, larder.position.z))
			main.play._work("plant", func():
				lend(id, o.s, o.k)
				main.play.pick_n = 0, .8)
		"back":
			o.e.home = true
			main.keep()
			settle()
			main.play.pick_n = 0
		"cut":
			main.glide(at.call(-.36))
			main.P.want = s.a + PI
			main.play._work("chop", Callable())
			main.play.stove.board(o.q.dish, beside(o.q.dish))
			main.play.job.after = func(): _done(o.q.id, "cut")
		"stir":
			main.glide(at.call(.36))
			main.P.want = s.a + PI
			main.play._work("stir", Callable())
			main.play.stove.pot(o.q.dish)
			main.play.job.after = func(): _done(o.q.id, "stir")
static func beside(dish: String) -> String:
	return {braised = "mackerel", compote = "honey"}.get(dish, "")
## Cut, or stirred: when the hands have finished. If a friend was a moment quicker it is done all the same.
func _done(id: String, k: String) -> void:
	var who := me()
	main.shared.ask(id, k, "", func(why):
		if who != me():
			return
		if why in ["far", "not here"]:
			main.toast("섬에 닿지 않았어요. 재료는 그대로 있어요")
		elif k == "stir" and find(id) and ready(find(id)):
			main.P.fig.smile = 2.5
			main.stamps.did("S27")
			main.stamps.did("S28")
			main.toast("%s 다 됐어요. 옆 둥근 상에 올려 뒀어요" % Talk.subject(Goods.about(find(id).dish).name)))

# ---- at the table
func near() -> bool:
	return main.P.p.distance_to(TABLE) < 1.75 and main.shop.id == ROOM
func seated() -> bool:
	return main.P.act == "sit" and main.P.p.distance_to(TABLE) < 1.3
func _seats() -> Array: # that nobody sits at, the nearest first
	var l := range(4).filter(func(i): return not main.net.mates.values().any(func(m): return m.here and m.p.distance_to(TABLE + SEATS[i]) < .5))
	l.sort_custom(func(a, b): return main.P.p.distance_to(TABLE + SEATS[a]) < main.P.p.distance_to(TABLE + SEATS[b]))
	return l
func dishes() -> Array: # what stands there
	return pots.filter(func(q): return ready(q) and (q.day == Kst.day() or q.day == Kst.day() - 1 and me() in givers(q) and not q.did.get("eat", {}).has(me()))).slice(-2)
func choices() -> Array:
	var l := []
	if not eating.is_empty():
		return l
	if known and main.net.on():
		for q in pots:
			if ready(q) and not q.did.get("eat", {}).has(me()) and (q in dishes() and not over(q) or me() in givers(q) and q.day >= Kst.day() - 1):
				l.append({t = "eat", q = q, s = "%s 한 그릇 먹기" % Goods.about(q.dish).name})
	for k in DISHES:
		if main.play.have(k):
			if known and main.net.on():
				l.append({t = "lay", k = k, s = "%s 상에 올리기" % Goods.about(k).name})
			else:
				l.append({t = "alone", k = k, s = "%s 꺼내 먹기" % Goods.about(k).name})
	for e in lent():
		var q := find(e.id)
		if e.s == WHOLE and not e.home and q and holder(q, WHOLE) == me() and not some(q, "eat"):
			l.append({t = "back", e = e, s = "%s 도로 담기" % Goods.about(e.k).name})
	return l
func offer() -> Array:
	if not near() or main.P.act == "sit" and not seated():
		return []
	var l := choices()
	return ["meal", l[posmod(main.play.pick_n, l.size())].s + ("   R 다른 것" if l.size() > 1 else "")] if l else []
func pressed() -> void:
	var l := choices()
	if l.is_empty() or not main.play.job.is_empty() or not near():
		return
	var o: Dictionary = l[posmod(main.play.pick_n, l.size())]
	match o.t:
		"eat":
			_sit(o.q.dish, o.q.id)
		"alone":
			_sit(o.k, "")
		"lay":
			main.stop()
			main.face(main.P, TABLE)
			main.play.show_(o.k, 1.05)
			main.play._work("plant", func():
				main.P.fig.give_prop(null)
				lend(_fresh(o.k), WHOLE, o.k)
				main.play.pick_n = 0, .8)
		"back":
			o.e.home = true
			main.keep()
			settle()
func _sit(k: String, id: String) -> void:
	var P = main.P
	var l := _seats()
	if l.is_empty():
		main.toast("상에 빈자리가 없어요. 조금만 기다려요")
		return
	if not seated():
		main.stop()
		P.goal = null
		P.act = "sit"
		P.fig.pose = "cross"
		P.fig.seat = 0.
		P.fig.bed = 0.
		main.glide(TABLE + SEATS[l[0]])
		P.want = atan2(-SEATS[l[0]].x, -SEATS[l[0]].y)
	eating = {t = -.9, id = id, k = k}
## One bowl. Got up half way, nothing was eaten; played alone, the dish is still in the bag then.
func _eat(dt: float) -> void:
	if eating.is_empty():
		return
	if not seated():
		eating = {}
		main.P.fig.clip = "" if main.P.fig.clip == "dine" else main.P.fig.clip
		return
	var was: float = eating.t
	eating.t += dt
	if was < 0. and eating.t >= 0.:
		main.P.fig.clip = "dine"
		_bowl(main.P.p, eating.k)
	if eating.t < Figure.clips().dine.t:
		return
	var o := eating
	eating = {}
	main.P.fig.smile = 3.
	var who := me()
	if o.id: # eaten is what the island has written down; the stamp for it looks at that as well (stamps.gd proof)
		main.shared.ask(o.id, "eat", "", func(why):
			if who != me():
				return
			if why in ["far", "not here"]:
				main.toast("섬에 닿지 않았어요. 그릇은 그대로 있어요")
			elif why == "":
				var with: Array = main.purse.mine().get("deeds", {}).get(o.id, {}).get("with", [])
				main.toast("%s 함께 먹은 %s" % [Talk.with(_names(with)), Goods.about(o.k).name] if with else str(Goods.about(o.k).say)))
	elif main.purse.use(o.k, 1):
		var r: Dictionary = main.purse.mine()
		if not r.has("deeds"):
			r.deeds = {}
		for n in 99:
			if not r.deeds.has("plate-%d-%d" % [Kst.day(), n]):
				r.deeds["plate-%d-%d" % [Kst.day(), n]] = {v = o.k + ":whole:", with = [], day = Kst.day()}
				break
		main.keep()
		main.toast(Goods.about(o.k).say)
func _bowl(p: Vector2, k: String) -> void:
	for i in 4:
		if p.distance_to(TABLE + SEATS[i]) < .4:
			if bowls.has(i):
				bowls[i].n.queue_free()
			var n := Goods.make({soup = "carrotsoup", compote = "mealbowl"}.get(k, k))
			table.add_child(n)
			var q: Vector2 = SEATS[i] * .36
			n.position = Vector3(q.x, HIGH, q.y)
			n.scale = Vector3.ONE * .78
			bowls[i] = {n = n, t = BOWL}
func _came(q: Dictionary, k: String, w: String) -> void:
	if not main.started or main.talking or main.title.visible or main.story.running() or main.story.apart:
		return
	var close: bool = main.shop.id == ROOM
	var dish: String = Goods.about(q.dish).name
	if not close and not me() in givers(q): # only whom it concerns
		return
	if k[0] == "a" and k != "a%d" % WHOLE:
		main.toast("%s %s 보탰어요%s" % [Talk.subject(_name(w)), Talk.object(Goods.about(DISHES[q.dish][int(k.substr(1))]).name), ". 빵집 부엌에서 끓일 수 있어요" if full(q) else ""])
	elif k == "a%d" % WHOLE and close:
		main.toast("%s %s 상에 올렸어요" % [Talk.subject(_name(w)), Talk.object(dish)])
	elif k == "stir":
		main.toast("%s 다 됐어요. 빵집 둥근 상에 있어요" % Talk.subject(dish))
	elif k == "eat" and close:
		main.toast("%s 한 그릇 떴어요" % Talk.subject(_name(w)))

# ---- what stands there to be seen
func step(dt: float) -> void:
	t += dt
	_eat(dt)
	beat += dt
	if beat > 1.:
		beat = 0.
		settle()
	if main.play.at_("kitchen"): # another pot may begin or end while you stand there: R stays on what it was
		var u := urgent().size()
		if u != before and main.play.pick_n > 0:
			main.play.pick_n = maxi(0, main.play.pick_n + u - before)
		before = u
	else:
		before = 0
	for i in bowls.keys():
		bowls[i].t -= dt
		if bowls[i].t <= 0. or not table.visible:
			bowls[i].n.queue_free()
			bowls.erase(i)
	for w in main.net.mates: # theirs, when they take up the sticks
		var m = main.net.mates[w]
		if m.fig.clip == "dine" and m.fig.clip_t < .2 and m.p.distance_to(TABLE) < 1.3:
			_bowl(m.p, m.is_.get("pot", "braised") if DISHES.has(m.is_.get("pot", "braised")) else "braised")
	var o := []
	for q in open():
		if not some(q, "cut"):
			for s in DISHES[q.dish].size():
				if holder(q, s):
					o.append(DISHES[q.dish][s])
	var d := dishes().map(func(q): return "mealbowl" if over(q) else q.dish)
	var now := "%s/%s" % [o, d]
	if now == looks:
		return
	looks = now
	for n in there:
		n.queue_free()
	there = []
	for i in mini(o.size(), 6):
		var n := Goods.make(o[i])
		larder.add_child(n)
		there.append(n)
		n.position = Vector3(-.17 + .17 * (i % 3), .58, -.07 + .15 * (i / 3))
		n.rotation.y = .5 - .3 * i
		n.scale = Vector3.ONE * (.62 if Goods.is_fish(o[i]) else .72)
	for i in d.size():
		var n := Goods.make({soup = "carrotsoup"}.get(d[i], d[i]))
		table.add_child(n)
		there.append(n)
		n.position = Vector3(0. if d.size() == 1 else -.17 + .34 * i, HIGH, 0. if d.size() == 1 else .06 - .12 * i)
		n.scale = Vector3.ONE * (1.15 if d.size() == 1 else .9)
