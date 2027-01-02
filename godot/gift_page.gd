class_name GiftPage extends RefCounted
## What ten, twenty, thirty and forty stamps bring (stamps.gd): a pressed leaf, a cover for the notebook, a small box and an edge for pictures. All of it is yours to
## lay aside again for nothing; none is ever sold or given away, and none changes what anything is worth or who may see it.
const ALL := [10, 20, 30, 40]
const TEAL := Color("#3f8f8b")
const LINE := Color("#f4ead2")
static var trial := false # the evening around the view that stands in for a picture of yours: only while the page is open, and nowhere else
const SAY := {
	"20": "공책 겉장이에요. 펴면 물결 한 줄, 닫으면 두 줄이 포개져요.",
	"30": "작은 나무 상자예요. 모은 도장 가운데 하나를 앞에 세워 둘 수 있어요.",
	"40": "내 사진첩의 사진에만 덧대요. 찍은 사진은 그대로예요."}

## The row at the foot of the left page.
static func row(b: Book, p: Control, s: Stamps) -> void:
	var pad := FolkPages.plate(b, p, Rect2(44, 498, 580, 196), Color("#f5ecd6"), 22)
	for i in ALL.size():
		var n: int = ALL[i]
		var k := str(n)
		var had: bool = s.gift(n)
		var on: bool = StampPage.pick == k
		var c := b._cell(pad, Rect2(10 + i * 142, 10, 134, 142), on, (func(): StampPage.pick = "" if on else k; b.draw_all()) if had else Callable())
		c.name = "Gift_" + k
		c.clip_contents = true
		_small(b, c, k, s, had)
		b._words(c, Stamps.GIFTS[n].replace(" 사진", "\n사진").replace(" 표지", "\n표지") if had else "도장 %d개" % n, Rect2(2, 92 if had and n in [20, 40] else 104, 130, 46 if had and n in [20, 40] else 28), 17, Book.INK if had else Book.SOFT, true)
		if k in StampPage.just and not on:
			FolkPages.dot(c, Vector2(122, 12), 7.)
	b._words(pad, "어느 쪽 것이든 열 개마다 하나예요. 서두를 것 없어요." if not s.gift(40) else "언제든 바꾸거나 빼 두어도 돼요.", Rect2(10, 160, 560, 28), 18, Book.SOFT, true)
static func _small(b: Book, c: Control, k: String, s: Stamps, had: bool) -> void:
	var n: Control
	match k:
		"10": n = StampPage.art(c, "leaf", true, Rect2(44, 4, 46, 94))
		"20":
			n = Shut.new()
			n.u = 1.
			n.size = Vector2(57, 74)
			n.position = Vector2(38, 9)
			c.add_child(n)
		"30": n = b._pic(c, "home:stampbox", Rect2(17, 0, 100, 100))
		"40":
			n = Glow.new()
			n.size = Vector2(96, 68)
			n.position = Vector2(19, 15)
			n.fill = true
			c.add_child(n)
	if not had:
		n.self_modulate = Color(0, 0, 0, .14) if k in ["10", "30"] else Color(.45, .38, .26, .22)

static func draw(b: Book, p: Control, s: Stamps, k: String) -> void:
	match k:
		"10": StampPage._leaf(b, p, s)
		"20": _cover(b, p, s)
		"30": _box(b, p, s)
		"40": _edge(b, p, s)
static func _head(b: Book, p: Control, k: String) -> void:
	b._words(p, Stamps.GIFTS[int(k)], Rect2(700, 432, 610, 60), 42, Book.INK, true, true)
	b._words(p, SAY[k], Rect2(700, 500, 610, 32), 20, Book.SOFT, true)
static func _foot(b: Book, p: Control, t: String) -> void:
	b._words(p, t, Rect2(700, 690, 610, 30), 20, Book.PERS, true)
static func _cover(b: Book, p: Control, s: Stamps) -> void:
	_head(b, p, "20")
	for i in 2: # side by side: as it has always been, and the waves
		var on: bool = s.cover() == (i == 1)
		var c := b._cell(p, Rect2(732 + i * 284, 96, 262, 312), on, func(): s.dress(i == 1); b.draw_all())
		c.name = ["Plain", "Wave"][i]
		var n := Shut.new()
		n.plain = i == 0
		n.u = 1.
		n.size = Vector2(156, 204)
		n.position = Vector2(53, 24)
		c.add_child(n)
		b._words(c, ["원래 표지", "물결 무늬"][i], Rect2(4, 242, 254, 30), 23, Book.INK, true)
		b._words(c, "지금 표지" if on else "바꾸기", Rect2(4, 274, 254, 26), 18, Book.PERS if on else Book.SOFT, true)
	_foot(b, p, "럭스에게 보여 줄 수도 있어요." if s.asks("lux") else "")
static func _box(b: Book, p: Control, s: Stamps) -> void:
	_head(b, p, "30")
	var d := FolkPages.plate(b, p, Rect2(730, 84, 300, 320), Book.CELL, 30)
	b._pic(d, "home:stampbox", Rect2(0, 10, 300, 300))
	StampPage.art(d, s.front(), true, Rect2(95, 135, 74, 74)).name = "On_it"
	b._words(p, "앞에 세운 도장", Rect2(1050, 92, 250, 30), 21, Book.SOFT, true)
	var f: String = s.front()
	StampPage.art(p, f, true, Rect2(1107, 132, 136, 136)).rotation = 0.
	b._words(p, StampPage.two(Stamps.about(f).name), Rect2(1060, 272, 230, 54), 20, Book.INK, true)
	var l: Array = s.owned()
	for q in [["‹", -1, 1056.], ["›", 1, 1246.]]:
		b._press(p, q[0], Rect2(q[2], 176, 46, 46), func(): s.stand(l[posmod(l.find(f) + q[1], l.size())]); b.draw_all(), false, l.size() > 1).name = "Front_%d" % q[1]
	var at: String = s.box_at()
	b._press(p, {room = "우리 집에 놓여 있어요", store = "창고에 있어요"}.get(at, "우리 집 창고에 넣기"), Rect2(845, 566, 320, 58), func(): s.box_home(); b.draw_all(), at == "", at == "").name = "Home"
	b._words(p, "놓지 않아도 이 쪽에 그대로 있어요. 친구가 놀러 오면 상자만 보여요.", Rect2(700, 636, 610, 30), 18, Book.SOFT, true)
	_foot(b, p, "발키리에게 보여 줄 수도 있어요." if s.asks("valkyrie") else "")
static func _edge(b: Book, p: Control, s: Stamps) -> void:
	_head(b, p, "40")
	var l: Array = b.main.snap.mine()
	var q: Dictionary = l[-1] if l else {}
	var k: String = q.get("id", "view") # without a picture of your own there is a view to try it on
	var on: bool = s.glows(k) if q else trial
	AlbumPage._print(b, p, q if q else {id = "view", o = true}, Rect2(765, 84, 480, 336), on)
	if on and not q:
		AlbumPage.evening(p, Rect2(765, 84, 480, 336))
	b._press(p, "원래대로 보기" if on else "노을빛 둘러 보기", Rect2(742, 566, 250, 58), (func(): s.glow(k); b.draw_all()) if q else (func(): trial = not trial; b.draw_all()), not on).name = "Edge"
	b._press(p, "내 사진첩 펴기", Rect2(1012, 566, 250, 58), func(): b.turn("snaps")).name = "Snaps"
	b._words(p, "사진첩에서 한 장씩 두르고 벗겨요. 회관에 거는 사진은 그대로예요.", Rect2(700, 636, 610, 30), 18, Book.SOFT, true)
	_foot(b, p, "담이에게 보여 줄 수도 있어요." if s.asks("dami") else "")

## The cover around an open page: the two halves side by side, and their lines meet in one.
static func around(b: Book) -> void:
	var c := Cover.new()
	c.name = "Cover"
	c.position = Vector2(106, 50)
	c.size = Vector2(1388, 802)
	b.stage.add_child(c)
static func wave(c: Control, from: Vector2, long: float, high: float, turn: float, w: float, colour := LINE) -> void:
	var l := PackedVector2Array()
	for i in 1 + int(long / 4.):
		l.append(from + Vector2(i * 4., high * sin(i * 4. / (high * 5.) + turn)))
	if l.size() > 1:
		c.draw_polyline(l, colour, w, true)
class Cover extends Control:
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_style_box(Hud.flat(TEAL, 34, Vector2.ZERO), Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(size.x / 2. - 5., 0, 10, size.y), TEAL.darkened(.14)) # its back
		GiftPage.wave(self, Vector2(34, size.y - 11.), size.x - 68., 4., 0., 3.)
## The notebook shut, seen from the front. u: how far the second line has come over the first.
class Shut extends Control:
	var u := 0.
	var plain := false
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := Color("#b88a58") if plain else TEAL
		var w := size.x
		var h := size.y
		draw_style_box(Hud.flat(Color(.1, .07, .03, .16), 9, Vector2.ZERO), Rect2(3, 5, w, h))
		draw_style_box(Hud.flat(c.darkened(.16), 9, Vector2.ZERO), Rect2(0, 0, w, h)) # the half behind
		draw_style_box(Hud.flat(Color("#f7efdc"), 4, Vector2.ZERO), Rect2(w * .06, h * .025, w * .915, h * .95))
		draw_style_box(Hud.flat(c, 9, Vector2.ZERO), Rect2(0, 0, w * .955, h * .985))
		draw_rect(Rect2(w * .075, 0, maxf(1., w * .012), h * .985), c.darkened(.18))
		draw_style_box(Hud.flat(LINE, 4, Vector2.ZERO), Rect2(w * .3, h * .2, w * .44, h * .13))
		if not plain:
			var long := w * .8
			GiftPage.wave(self, Vector2(w * .11, h * .7), long, w * .022, 0., maxf(1.5, w * .018))
			GiftPage.wave(self, Vector2(w * .11, h * lerpf(.99, .78, u)), long, w * .022, lerpf(5., 1.6, u), maxf(1.5, w * .018), Color(LINE, u))
## Put away with that cover on it: small, over the button of the bag, and nothing waits for it.
static func shuts(main: Node3D) -> void:
	var old: Node = main.hud.get_node_or_null("Shut")
	if old:
		main.hud.remove_child(old)
		old.queue_free()
	var n := Shut.new()
	n.name = "Shut"
	n.size = Vector2(118, 154)
	var bag: Control = main.hud.icons.bag
	n.position = bag.global_position + Vector2(bag.size.x / 2. - 59., -168.) # over the bag it goes back into
	n.modulate.a = 0.
	main.hud.add_child(n)
	var w := n.create_tween()
	w.tween_property(n, "modulate:a", 1., .1)
	w.parallel().tween_method(func(v: float): n.u = v; n.queue_redraw(), 0., 1., .55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	w.tween_property(n, "modulate:a", 0., .25)
	w.tween_callback(n.queue_free)

## Light of the evening along the edge of a picture, the warmest outside.
class Glow extends Control:
	var fill := false # with a small view of its own within
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var e := clampf(size.x * .055, 5., 26.)
		var out := [Color("#cf8a8f"), Color("#d9867a"), Color("#ee9a55"), Color("#e59163")] # above left, above right, below right, below left
		var in_ := Color("#ffe6b8")
		var a := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
		var i := [Vector2(e, e), Vector2(size.x - e, e), size - Vector2(e, e), Vector2(e, size.y - e)]
		for k in 4:
			var n := (k + 1) % 4
			draw_polygon([a[k], a[n], i[n], i[k]], [out[k], out[n], in_, in_])
		draw_rect(Rect2(i[0], i[2] - i[0]), Color("#fffaf0", .9), false, 2.)
		if fill:
			draw_polygon([i[0], i[1], i[2], i[3]], [Color("#8fb3c4"), Color("#8fb3c4"), Color("#f2cf9a"), Color("#f2cf9a")])
			draw_circle(Vector2(size.x * .62, size.y * .62), size.y * .1, Color("#fff2cf"))
			draw_colored_polygon([Vector2(i[3].x, i[3].y), Vector2(i[3].x, size.y * .68), Vector2(size.x * .4, size.y * .6), Vector2(size.x * .75, size.y * .74), Vector2(i[2].x, size.y * .66), i[2]], Color("#5f8a78"))
