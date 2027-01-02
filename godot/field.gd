class_name Field extends Node3D
## The small field by the house, for whoever would like one (design paper 46): six squares in rows, later twelve, turned over one by one with a hoe.
## Sowing anywhere in the yard stays what it was; the field is only a place where rows are straight. Everything that grows is in mine().crops as before, five things in a row,
## so that an older game reads it. What is only about the field lies beside it in mine().farm:
##   hoe: it stands by the letter box. at, a, n: the middle of the first square, how it is turned, how large. tilled: which squares are turned over.
##   more: {"carrot 1.20 3.40 20930": 1}, what had its compost, by the plant and the day it counts from: what comes after it in the same square begins anew.
##   odd: the odd ones you have taken in, each once. told: when 나세라 heard of your first harvest. fresh: that there is something to tell her.
const STEP := .95
const SIZES := [Vector2i(3, 2), Vector2i(4, 3)]
const WIDE := 4 # squares are counted in rows of four however large it is, so none changes its number when it grows
const DUNG := 30 # a handful of compost
## The odd one of each kind: its name, and the pattern that is drawn after it.
const ODD := {strawberry = ["눈딸기", "씨앗 물방울"], carrot = ["갈래 당근", "두 갈래 잎"], radish = ["연두 무", "초록 어깨"], pumpkin = ["별골 호박", "둥근 세로 골"],
	pea = ["다섯알 완두", "콩알 다섯"], tomato = ["노랑 토마토", "별꼭지"], sweetpotato = ["보라 고구마", "얇은 뿌리"], cabbage = ["노란 속배추", "겹깃"],
	lettuce = ["분홍 상추", "물결 끝단"], potato = ["자주 감자", "점박이 단추"], wheat = ["쌍이삭 밀", "빗살 테두리"], pepper = ["노을 고추", "비스듬한 줄"], cucumber = ["흰 오이", "옅은 세로 줄"], eggplant = ["줄무늬 가지", "두 톤 곡선"],
	corn = ["알록 옥수수", "알갱이 격자"], watermelon = ["달수박", "달과 지그재그"], sorghum = ["흰 수수", "작은 술"], grape = ["청포도", "포도 한 송이"], spinach = ["붉은 줄기 시금치", "붉은 땀"], scallion = ["쌍대파", "짙어지는 초록"],
	tulip = ["겹튤립", "봉오리 셋"], sunflower = ["갈색 해바라기", "작은 해"], cosmos = ["두빛 코스모스", "꽃잎 여덟 장"], pansy = ["눈테 팬지", "나비 깃"]}
## What is seen on a plant when it is ripe: as usual, and the odd one; how large, where. With true the whole plant is the odd one, instead of the usual.
const UP := Vector3(0, .03, 0)
const FRUIT := {strawberry = ["strawberry", "v_strawberry", .62, Vector3(.1, .03, .11)], carrot = ["", "v_carrot", .8, Vector3(.13, .03, .16)], radish = ["", "v_radish", .72, Vector3(.13, .0, .16)], pumpkin = ["pumpkin", "v_pumpkin", 1.15, Vector3(.1, .03, .11)],
	pea = ["f_pea", "v_pea", 1.25, Vector3(0, .03, 0)], tomato = ["f_tomato", "v_tomato", 1.25, Vector3(0, .03, 0)], sweetpotato = ["f_sweetpotato", "v_sweetpotato", 1.05, Vector3(.13, .05, .2)], cabbage = ["", "v_cabbage", 1.25, UP, true],
	lettuce = ["", "v_lettuce", 1.25, UP, true], potato = ["f_potato", "v_potato", 1.25, UP], wheat = ["", "v_wheat", 1.25, UP, true], pepper = ["f_pepper", "v_pepper", 1.25, UP], cucumber = ["f_cucumber", "v_cucumber", 1.25, UP], eggplant = ["f_eggplant", "v_eggplant", 1.25, UP],
	corn = ["f_corn", "v_corn", 1.25, UP], watermelon = ["f_watermelon", "v_watermelon", 1.25, UP], sorghum = ["", "v_sorghum", 1.25, UP, true], grape = ["f_grape", "v_grape", 1.25, UP], spinach = ["", "v_spinach", 1.25, UP, true], scallion = ["", "v_scallion", 1.25, UP, true],
	tulip = ["", "v_tulip", 1.25, UP, true], sunflower = ["", "v_sunflower", 1.25, UP, true], cosmos = ["", "v_cosmos", 1.25, UP, true], pansy = ["", "v_pansy", 1.25, UP, true]}
const SAY := ["첫 수확을 하셨다고 들었습니다. 흙이 마음에 든 모양입니다.", "줄을 맞춰 심어 보시겠습니까. 괭이 하나를 우체통 옆에 두고 가겠습니다. 지금처럼 심으셔도 잘 자랍니다."]
var main: Node3D
var on := false # the hoe is over your shoulder
var turned := 0 # quarter turns while you look for a place
var what := 0 # which of the things to do with it, turned over with R
var held := false # the key is kept down; a test sets it
var asking := false # 나세라 has asked and waits
var mine: Array = []
var others := {}
var tiles: Array[MeshInstance3D] = [] # where it would be
var hoe: Node3D
var stand := Vector2.INF # where the hoe leans

func setup(m: Node3D) -> void:
	main = m
	for i in WIDE * 3:
		var t := MeshInstance3D.new()
		t.mesh = PlaneMesh.new()
		t.mesh.size = Vector2.ONE * (STEP - .07)
		t.material_override = StandardMaterial3D.new()
		t.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.visible = false
		add_child(t)
		tiles.append(t)

# ---- on paper
static func blank() -> Dictionary:
	return {v = 1, hoe = false, at = [], a = 0., n = 0, tilled = [], more = {}, odd = [], told = -1, fresh = false}
static func clean(o) -> Dictionary:
	var c := blank()
	if not o is Dictionary:
		return c
	var n := func(v) -> bool: return (v is float or v is int) and is_finite(v)
	c.hoe = is_same(o.get("hoe"), true)
	c.fresh = is_same(o.get("fresh"), true)
	c.told = int(o.told) if n.call(o.get("told")) else -1
	if o.get("at") is Array and o.at.size() == 2 and o.at.all(n) and n.call(o.get("a", 0.)):
		c.at = [float(o.at[0]), float(o.at[1])]
		c.a = float(o.get("a", 0.))
		c.n = clampi(int(o.get("n", 0)), 0, SIZES.size() - 1) if n.call(o.get("n", 0)) else 0
		for i in o.get("tilled", []) if o.get("tilled") is Array else []:
			if n.call(i) and squares(c).has(int(i)) and not c.tilled.has(int(i)):
				c.tilled.append(int(i))
	if o.get("more") is Dictionary:
		for k in o.more:
			if n.call(o.more[k]):
				c.more[str(k)] = int(o.more[k])
	if o.get("odd") is Array:
		for k in o.odd:
			if k is String and not c.odd.has(k):
				c.odd.append(k)
	return c
func page() -> Dictionary: # to read
	return main.purse.mine().get("farm", blank())
func own() -> Dictionary: # to write
	return main.purse.mine().get_or_add("farm", blank())
static func squares(f: Dictionary) -> Array:
	var l := []
	if f.get("at", []):
		for r in SIZES[f.n].y:
			for c in SIZES[f.n].x:
				l.append(c + r * WIDE)
	return l
static func spot(f: Dictionary, i: int) -> Vector2:
	return Vector2(f.at[0], f.at[1]) + Vector2(i % WIDE, i / WIDE).rotated(-f.a) * STEP
static func key(q: Array) -> String:
	return "%s %.2f %.2f %d" % [q[0], q[1], q[2], q[3]]
func fed(q: Array) -> bool:
	return page().more.has(key(q))
static func season(k: String, d := Purse.day()) -> bool: # whether it is sown in these weeks
	return not Play.CROPS[k].has("when") or Racks.term(d) in Play.CROPS[k].when
## The first day on which it can be sown again, or today.
static func next(k: String, d := Purse.day()) -> int:
	return d if season(k, d) else Play.CROPS[k].when.map(func(t): return Racks.till(t, d)).min()
static func date(d: int) -> String:
	var o := Kst.date(d)
	return "%d월 %d일" % [o.month, o.day]

# ---- where things are
## The square at p, whether turned over or not; or -1.
func at(p: Vector2, f := page(), r := STEP * .5) -> int:
	for i in squares(f):
		var d: Vector2 = (p - spot(f, i)).rotated(f.a)
		if maxf(absf(d.x), absf(d.y)) <= r:
			return i
	return -1
func plant(i: int) -> int: # what grows in that square, as its place in mine().crops
	return main.play.crop_at(spot(page(), i), .3)
## The square before your feet: the one you look at, or the one you stand on.
func ahead() -> int:
	var i := at(main.play._ahead(.5))
	return i if i >= 0 else at(main.P.p, page(), .3)
func soil(i: int) -> bool: # turned over, and nothing in it
	return i >= 0 and i in page().tilled and plant(i) < 0
## Whether something as large as this would stand on turned soil.
func under(p: Vector2, r: float) -> bool:
	var f := page()
	return f.tilled.any(func(i):
		var d: Vector2 = (p - spot(f, i)).rotated(f.a)
		return maxf(absf(d.x), absf(d.y)) < STEP * .5 + r)
## Why there can be no square here, in a few words, or nothing.
func trouble(p: Vector2, a: float) -> String:
	var lo := 99.
	var hi := -99.
	for o in [Vector2.ZERO, Vector2(-.4, -.4), Vector2(.4, -.4), Vector2(-.4, .4), Vector2(.4, .4)]:
		var q: Vector2 = p + o.rotated(-a)
		if not main.haul.in_yard(main.me.who, q):
			return "마당 끝이나 문 앞이에요"
		if Haul.on_road(q, .1):
			return "길이 지나가요"
		lo = minf(lo, Place.walk_y(q.x, q.y))
		hi = maxf(hi, Place.walk_y(q.x, q.y))
		if Place.stair(q.x, q.y):
			return "계단이 있어요"
	if Haul.clash(p, .43, .43, a):
		return "놓인 물건이 있어요"
	if not Place.stand(p, .1) or hi - lo > .22:
		return "땅이 고르지 않아요"
	for q in main.purse.mine().crops:
		var d: Vector2 = (Vector2(q[1], q[2]) - p).rotated(a)
		if maxf(absf(d.x), absf(d.y)) < STEP * .5 + .12 and d.length() > .06:
			return "먼저 심은 것이 자라요"
	if p.distance_to(main.mailbox()) < .9:
		return "우체통 앞이에요"
	return ""
## Where it would be if you said yes now.
func wish() -> Dictionary:
	var a: float = wrapf(float(main.haul.home(main.me.who).r) + turned * PI / 2., -PI, PI)
	var mid: Vector2 = main.play._ahead(1.75)
	var o: Vector2 = mid - (Vector2(SIZES[0] - Vector2i.ONE) * .5 * STEP).rotated(-a)
	return {at = [snappedf(o.x, .01), snappedf(o.y, .01)], a = snappedf(a, .001), n = 0, tilled = []}
## Twelve squares with the six where they are: to one side or the other, in front or behind, whichever is free first. Empty when none is.
func wider() -> Dictionary:
	var f := page()
	for c in [0, 1]:
		for r in [0, 1]:
			var o := spot(f, 0) - Vector2(c, r).rotated(-f.a) * STEP
			var g := {at = [snappedf(o.x, .01), snappedf(o.y, .01)], a = f.a, n = 1, tilled = f.tilled.map(func(i): return i + c + r * WIDE)}
			if squares(g).all(func(i): return i in g.tilled or trouble(spot(g, i), g.a) == ""):
				return g
	return {}
func bad(f: Dictionary) -> String:
	for i in squares(f):
		if not i in f.tilled:
			var t := trouble(spot(f, i), f.a)
			if t:
				return t
	return ""

# ---- the button
## With the hoe out: what it can do here, or nothing, and then everything else is as always.
func jobs() -> Array:
	var f := page()
	if f.at.is_empty():
		return ["mark"]
	if f.tilled.is_empty():
		return ["till", "move"]
	return ["till", "cover"] + (["widen"] if f.n == 0 and f.tilled.size() == 6 else [])
func offer() -> Array:
	if not on or main.shop.inside():
		return []
	var f := page()
	var l := jobs()
	var k: String = l[posmod(what, l.size())]
	var more := "   R %s   X 넣기" % ("돌리기" if k == "mark" else "다른 일")
	if k == "mark":
		if not main.haul.in_yard(main.me.who, main.P.p, 1.):
			return []
		var t := bad(wish())
		return ["f_no", "%s. 조금 옮겨 서 볼까요" % t + more] if t else ["f_mark", "여섯 칸을 여기에 두기" + more]
	if squares(f).all(func(i): return spot(f, i).distance_to(main.P.p) > 1.9):
		return []
	var i := ahead()
	match k:
		"till":
			if i >= 0 and not i in f.tilled:
				var t := trouble(spot(f, i), f.a)
				return ["f_no", "이 칸은 아직 못 갈아요 · " + t + more] if t else ["f_till", "흙 갈기 · 꾹 누르면 한 줄" + more]
			return ["f_no", ("모두 갈았어요" if f.tilled.size() == squares(f).size() else "갈지 않은 칸 앞에 서 보세요") + more]
		"cover":
			if i >= 0 and i in f.tilled:
				var c := plant(i)
				return ["f_cover", "풀밭으로 되돌리기" + more] if c < 0 else ["f_no", "%s 자라는 칸이에요" % Talk.subject(Goods.about(main.purse.mine().crops[c][0]).name) + more]
			return ["f_no", "되돌릴 칸 앞에 서 보세요" + more]
		"widen":
			return ["f_widen", "열두 칸으로 넓히기" + more] if wider() else ["f_no", "넓힐 자리가 막혀 있어요. 둘레의 물건을 옮겨 보세요" + more]
	return ["f_move", "다른 자리 찾아보기" + more]
func doing(k: String) -> void:
	match k:
		"f_hoe":
			main.stop()
			on = true
			what = 0
			turned = 0
			main.P.fig.take("hoe")
			lean()
			if page().at.is_empty():
				main.toast("마당을 걸어 보세요. 밭이 될 자리가 바닥에 보여요")
		"f_mark":
			var w := wish()
			if bad(w) == "":
				own().merge(w, true)
				main.keep()
				lay()
				main.toast("좋은 자리예요. 이제 한 칸씩 갈아 볼까요")
		"f_move":
			own().at = []
			main.keep()
			lay()
		"f_widen":
			var w := wider()
			if w:
				own().merge(w, true)
				what = 0
				main.keep()
				lay()
				main.toast("열두 칸이 됐어요. 마당에 심는 것까지 모두 %d포기예요" % Play.PLOTS)
		"f_till", "f_cover":
			stroke(ahead(), k == "f_till")
## One square and one only: it is turned over when the clod goes over, and not before.
func stroke(i: int, up: bool) -> void:
	if i < 0:
		return
	var p := spot(page(), i)
	near(p)
	main.play._work("hoe", func():
		var f := own()
		if f.at.is_empty() or spot(f, i) != p or (i in f.tilled) == up: # another page has come in between
			return
		if up and trouble(p, f.a) == "":
			f.tilled.append(i)
		elif not up and plant(i) < 0:
			f.tilled.erase(i)
		else:
			return
		f.tilled.sort()
		main.keep()
		main.play.clods(p, 8)
		lay(), .43)
	main.play.job.after = func():
		if on:
			main.P.fig.take("hoe")
			var n := beside(i, func(j): return not j in page().tilled and trouble(spot(page(), j), page().a) == "" if up else soil(j))
			if down() and n >= 0:
				step_to(i, n)
				stroke(n, up)
## The next square of the same row for which it holds, the nearest first.
func beside(i: int, yes: Callable) -> int:
	var l := squares(page()).filter(func(j): return j != i and j / WIDE == i / WIDE and yes.call(j))
	l.sort_custom(func(a, b): return absi(a - i) < absi(b - i))
	return l[0] if l else -1
func step_to(i: int, j: int) -> void:
	var to: Vector2 = main.P.p + spot(page(), j) - spot(page(), i)
	if Place.stand(to, .25):
		main.glide(to)
func near(p: Vector2) -> void: # a hoe's length from it
	var P = main.P
	main.face(P, p)
	var d: Vector2 = P.p - p
	var to: Vector2 = p + (d.normalized() if d.length() > .05 else Vector2(0, 1)) * .66
	if Place.stand(to, .25):
		main.glide(to)
	main.face(P, p)
func down() -> bool:
	return held or Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_SPACE)
func other() -> bool: # R
	if not on:
		return false
	if jobs() == ["mark"]:
		turned = (turned + 1) % 4
	else:
		what = (what + 1) % jobs().size()
	return true
func away() -> void:
	if on:
		on = false
		if main.P.fig.tool_k == "hoe":
			main.P.fig.take("")
		lean()

# ---- what is said about it
## Something has been taken in for the first time since there are fields: 나세라 would like to hear of it. Once.
func reaped() -> void:
	if not page().hoe and page().told < 0 and not page().fresh:
		own().fresh = true
		main.toast("첫 수확이에요. 씨앗 가게의 나세라에게도 들려줄까요?")
func opening(w: String) -> Array:
	asking = false
	if w != "nasera" or not main.me.who in main.purse.all or not page().fresh or page().hoe or main.story.running():
		return []
	asking = true
	return ["", SAY]
func asks(w: String) -> Array:
	return [["자리를 볼게", "hoe_yes"], ["지금대로 둘래", "hoe_no"]] if asking and w == "nasera" else []
func answer(k: String) -> void:
	asking = false
	own().fresh = false
	own().told = Purse.day()
	if k == "hoe_yes":
		get_hoe()
	main.keep()
	main.choices()
func get_hoe() -> void: # also from the little book in the shop, any day
	if not page().hoe:
		own().hoe = true
		own().fresh = false
		own().told = Purse.day()
		main.keep()
		lay()
		main.hud.gain("괭이 · 집 앞 우체통 옆에 두었어요")
## With a handful of compost the next of this plant will be the odd one, for sure; as many as always, and worth the same.
func feed(c: int) -> void:
	var q: Array = main.purse.mine().crops[c]
	main.face(main.P, Vector2(q[1], q[2]))
	main.play._work("strew", func():
		var now: Array = main.play._still(q)
		if now.is_empty() or fed(now) or main.play.ripe(now) or not main.purse.use("compost", 1):
			return
		own().more[key(now)] = 1
		main.stamps.did("S24")
		main.keep()
		main.play.lay(), 1.1)
	main.play.job.crumbs = Vector2(q[1], q[2])
## Taken in: whether it was the odd one, and if so, whether the first of its kind.
func took(q: Array) -> Array:
	if not fed(q):
		return [false, false]
	own().more.erase(key(q))
	var first: bool = ODD.has(q[0]) and not q[0] in page().odd
	if first:
		own().odd.append(q[0])
	return [true, first]

# ---- to look at
var blades: Array = [] # every tuft of grass on the island: {mm, at, was}, and which of them are out of the way now
var mown: Array = []
var mown_for := 0
func mow() -> void:
	var all := [page()]
	for w in others:
		if others[w]:
			all.append(main.homes.seen[w].farm)
	all = all.filter(func(f): return not f.tilled.is_empty())
	var as_ := all.map(func(f): return [f.at, f.a, f.tilled]).hash()
	if as_ == mown_for or all.is_empty() and mown.is_empty():
		return
	mown_for = as_
	if blades.is_empty():
		for g in main.isle.tufts:
			var at := PackedVector2Array()
			for i in g.multimesh.instance_count:
				var o: Vector3 = g.global_transform * g.multimesh.get_instance_transform(i).origin
				at.append(Vector2(o.x, o.z))
			blades.append({mm = g.multimesh, at = at})
	for q in mown:
		q[0].set_instance_transform(q[1], q[2])
	mown = []
	for f in all:
		var mid := spot(f, f.tilled[0])
		for b in blades:
			for i in b.at.size():
				if b.at[i].distance_squared_to(mid) < 36. and f.tilled.any(func(j): return b.at[i].distance_squared_to(spot(f, j)) < .36):
					var t: Transform3D = b.mm.get_instance_transform(i)
					mown.append([b.mm, i, t])
					b.mm.set_instance_transform(i, Transform3D(t.basis.scaled(Vector3.ONE * .001), t.origin - Vector3(0, .5, 0)))
func lay() -> void:
	for n in mine:
		n.queue_free()
	mine = _out(page())
	mow()
	lean()
func lay_for(w: String) -> void:
	for n in others.get(w, []):
		n.queue_free()
	others[w] = _out(main.homes.seen[w].farm) if w != main.me.who and main.homes.seen.has(w) and main.homes.seen[w].get("farm") else []
	mow()
func _out(f: Dictionary) -> Array:
	var l := []
	for i in f.get("tilled", []):
		var n := Goods.make("tilled")
		var p := spot(f, i)
		n.position = Vector3(p.x, Place.walk_y(p.x, p.y) , p.y)
		n.rotation.y = f.a + PI * (i % 2)
		add_child(n)
		l.append(n)
	if f.get("at", []):
		var s: Vector2i = SIZES[f.n]
		for c in [Vector2(-.56, -.56), Vector2(s.x - .44, -.56), Vector2(-.56, s.y - .44), Vector2(s.x - .44, s.y - .44)]:
			var p: Vector2 = Vector2(f.at[0], f.at[1]) + c.rotated(-f.a) * STEP
			var n := Goods.make("peg")
			n.position = Vector3(p.x, Place.walk_y(p.x, p.y) + .018, p.y)
			add_child(n)
			l.append(n)
	return l
## The hoe leans by the letter box, where there is room for it, unless you have it.
func lean() -> void:
	if hoe:
		hoe.queue_free()
		hoe = null
	stand = Vector2.INF
	if not page().hoe or on:
		return
	var b: Vector2 = main.mailbox()
	for i in range(8, 260):
		var p := b + Vector2.from_angle(i * 2.4) * .2 * sqrt(float(i))
		if Place.stand(p, .28) and not Haul.clash(p, .16, .16, 0.) and not Haul.on_road(p, .1) and main.haul.in_yard(main.me.who, p) and at(p, page(), STEP * .5 + .25) < 0 and main.play.crop_at(p, .6) < 0:
			stand = p
			break
	if stand == Vector2.INF: # a yard filled to the last corner: then right beside the box
		stand = b
	hoe = Node3D.new()
	var n := Goods.make("hoe")
	n.position.y = .27
	n.rotation = Vector3(-.16, .5, .1)
	hoe.add_child(n)
	hoe.position = Vector3(stand.x, Place.walk_y(stand.x, stand.y), stand.y)
	add_child(hoe)
func step(_dt: float) -> void:
	if on and (main.shop.inside() or main.P.act in ["ride", "swim", "sit"]):
		away()
	if on and main.P.fig.clip == "" and main.play.job.is_empty() and main.P.fig.tool_k != "hoe":
		main.P.fig.take("hoe")
	var f := {}
	if on and main.play.job.is_empty() and not main.talking:
		var k: String = jobs()[posmod(what, jobs().size())]
		f = wish() if k == "mark" else wider() if k == "widen" else page()
		if k == "mark" and not main.haul.in_yard(main.me.who, main.P.p, 1.):
			f = {}
	var l := squares(f) if f else []
	var look := ahead() if f and f == page() else -1
	for n in tiles.size():
		var yes: bool = n < l.size() and not l[n] in f.tilled
		tiles[n].visible = yes
		if yes:
			var p := spot(f, l[n])
			tiles[n].position = Vector3(p.x, Place.walk_y(p.x, p.y) + .035, p.y)
			tiles[n].rotation.y = f.a
			var no := trouble(p, f.a) != ""
			tiles[n].material_override.albedo_color = Color("#c9573c", .5) if no else Color("#fff3c4", .62 if l[n] == look else .36)
