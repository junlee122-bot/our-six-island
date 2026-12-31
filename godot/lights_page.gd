class_name LightsPage extends RefCounted
## At the stand by the fishing hut: a shape is chosen and tried over a bowl of water, at any time of that week; and in the ten minutes before, it is sent up.
static var pick := ""
static var phase := ""
static var year := 0 # of the paper that is looked at
static func open(main: Node3D) -> void:
	var q: Dictionary = main.lights.tonight()
	var mine: String = FoldPage.mine(main)
	if pick == "" or not Lights.SHAPES.has(pick) and pick != mine:
		pick = q.get("did", {}).get("send", {}).get(main.me.who, mine if mine else "star")
	main.book.to("lights")
static func state(main: Node3D) -> String:
	var q: Dictionary = main.lights.tonight()
	var t: float = main.lights.since(q)
	return "" if q.is_empty() else "early" if t < Lights.OPEN else "open" if t < Lights.LOCK else "on" if t < Lights.OVER else "over"
static func draw(b: Book) -> void:
	var main: Node3D = b.main
	var q: Dictionary = main.lights.tonight()
	phase = state(main)
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	var c := Bowl.new()
	c.name = "Bowl"
	c.position = Vector2(40, 50)
	c.size = Vector2(660, 660)
	c.b = b
	p.add_child(c)
	b._words(p, "하늘에 보낼 모양", Rect2(740, 44, 480, 70), 48, Book.INK, false, true)
	b._words(p, "물그릇에 먼저 띄워 봐요. 물은 한 박자 늦게 대답해요.", Rect2(742, 116, 560, 30), 19, Book.SOFT)
	var mine: String = FoldPage.mine(main)
	var l: Array = Lights.SHAPES.keys()
	if mine:
		l.append(mine)
	for i in l.size():
		var v: String = l[i]
		var o := b._cell(p, Rect2(740 + i * 138, 162, 126, 150), v == pick, func(): pick = v; b.draw_all())
		o.name = "Shape%d" % i
		var pic := Dots.new()
		pic.v = v
		pic.position = Vector2(13, 10)
		pic.size = Vector2(100, 100)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		o.add_child(pic)
		b._words(o, Lights.SHAPES.get(v, "내 나비"), Rect2(0, 114, 126, 28), 17, Book.SOFT, true)
	b._press(p, "나비 새로 접기" if mine else "꽃잎으로 나비 접기", Rect2(740, 330, 540, 56), func(): FoldPage.open(main); FoldPage.back = "lights").name = "Fold"
	var sent: String = q.get("did", {}).get("send", {}).get(main.me.who, "")
	var n: int = q.get("did", {}).get("send", {}).size()
	var when := Year.hour(Kst.clock(q.at)) if q else ""
	b._words(p, {"early": "다음 불꽃은 %s이에요." % when, "open": "%s, 낚시 기록소 앞 바다." % when, "on": "지금 하늘에 떠 있어요.", "over": "오늘 불꽃은 다 떴어요. 물그릇은 언제든 써도 돼요."}.get(phase, ""), Rect2(742, 436, 560, 36), 24)
	if phase == "open":
		b._words(p, "%d명이 보탰어요. 시작하고 20초까지는 바꿀 수 있어요." % n if n else "아직 아무도 안 보냈어요. 혼자 보내도 바다가 대답해요.", Rect2(742, 474, 560, 30), 19, Book.SOFT)
		b._press(p, "하늘에 보냈어요" if sent == pick else "이걸로 바꾸기" if sent else "하늘에 보내기", Rect2(740, 640, 540, 68), func(): send(b), sent != pick, sent != pick).name = "Send"
	elif phase == "early":
		b._words(p, "시작하기 10분 전부터 보낼 수 있어요. 그냥 구경만 해도 좋아요.", Rect2(742, 474, 560, 30), 19, Book.SOFT)
static func send(b: Book) -> void:
	var main: Node3D = b.main
	var q: Dictionary = main.lights.tonight()
	main.shared.ask(q.id, "send", pick, func(why):
		main.toast("하늘에 보냈어요" if why == "" else "이번 모양은 정해졌어요. 물결에 색을 보탤 수 있어요" if why == "not the hour" else "섬에 닿지 않았어요. 잠시 뒤에 다시 해 봐요")
		if b.visible and b.mode == "lights":
			b.draw_all())
## A page of your own notes: the shape, and what became of it on the water.
static func paper(b: Book) -> void:
	var main: Node3D = b.main
	var o: Dictionary = main.purse.mine().get("deeds", {}).get("paper-%d" % year, {})
	var p := b._sheet(Rect2(430, 60, 740, 780))
	b._press(p, "×", Rect2(662, 24, 52, 52), b.close)
	b._words(p, "%d년의 물결 종이" % year, Rect2(0, 30, 740, 60), 40, Book.INK, true, true)
	if o:
		var c := Paper.new()
		c.v = o.v
		c.hues = o.with
		c.position = Vector2(90, 110)
		c.size = Vector2(560, 600)
		p.add_child(c)
		var d := Kst.date(int(o.get("day", 0)))
		b._words(p, "%d월 %d일, 낚시 기록소 앞 바다" % [d.month, d.day], Rect2(0, 722, 740, 32), 19, Book.SOFT, true)

static func dots(on: CanvasItem, v: String, at: Vector2, r: float, e := 1., u := 1., head := 1.) -> void:
	for q in Lights.points(v):
		var c: Color = q[1]
		on.draw_circle(at + Vector2(q[0].x, -q[0].y * head) * r * e, r * .034 + 1., Color(c, u), true, -1., true)
## Head down and cut into level strokes, as water does.
static func strokes(on: CanvasItem, v: String, at: Vector2, r: float, u := 1., t := 0.) -> void:
	for q in Lights.points(v):
		var c: Color = q[1]
		var y: float = q[0].y * .8
		var x: float = q[0].x + .05 * sin(y * 13. + t * 2.2)
		on.draw_line(at + Vector2(x - .055, y) * r, at + Vector2(x + .055, y) * r, Color(c, u * (.55 + .35 * sin(y * 31. + t * 1.7))), r * .03 + .6, true)
class Dots extends Control:
	var v := ""
	func _draw() -> void:
		draw_style_box(Hud.flat(Color("#26385a"), 14, Vector2.ZERO), Rect2(Vector2.ZERO, size))
		LightsPage.dots(self, v, size / 2., size.x * .38)
class Paper extends Control:
	var v := ""
	var hues: Array = []
	func _draw() -> void:
		draw_style_box(Hud.flat(Color("#fffaf1"), 10, Vector2.ZERO), Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(18, 18, size.x - 36, size.y * .5 - 18), Color("#26385a"))
		draw_rect(Rect2(18, size.y * .5, size.x - 36, size.y * .5 - 18), Color("#2f5b78"))
		LightsPage.dots(self, v, Vector2(size.x / 2., size.y * .27), size.x * .2)
		LightsPage.strokes(self, v, Vector2(size.x / 2., size.y * .72), size.x * .2, 1., 1.)
		for i in hues.size():
			var c: Color = Lights.HUES.get(hues[i], Color.WHITE)
			var y := size.y * .93 - i * 9.
			for k in 9:
				var x := size.x * (.09 + .095 * k + .03 * sin(k * 2.1 + i))
				draw_line(Vector2(x, y + 2.5 * sin(k + i * 1.3)), Vector2(x + size.x * .055, y + 2.5 * sin(k + .6 + i * 1.3)), Color(c, .9), 3., true)
## The bowl: it opens above, and the water has it a moment later, over and over.
class Bowl extends Control:
	const ROUND := 5.2
	var b: Book
	var t := 0.
	func _process(dt: float) -> void:
		t = fmod(t + dt, ROUND)
		queue_redraw()
		if LightsPage.state(b.main) != LightsPage.phase and b.mode == "lights":
			b.draw_all.call_deferred()
	func _draw() -> void:
		draw_style_box(Hud.flat(Color("#1e2f4d"), 20, Vector2.ZERO), Rect2(Vector2.ZERO, size))
		var m := Vector2(size.x / 2., size.y * .74)
		var ring := func(rx: float, ry: float) -> PackedVector2Array: return PackedVector2Array(range(64).map(func(i): return m + Vector2(cos(i / 64. * TAU) * rx, sin(i / 64. * TAU) * ry)))
		draw_colored_polygon(ring.call(size.x * .44, size.y * .225), Color("#b98a5e"))
		draw_colored_polygon(ring.call(size.x * .41, size.y * .2), Color("#2f6480"))
		var calm: bool = Prefs.now.calm
		var a := t - .6
		var show_ := func(q: float) -> float: return smoothstep(0., .8 if calm else .12, q) * (1. - smoothstep(2.4, 3.6, q))
		if a < 0. and not calm:
			draw_circle(Vector2(size.x / 2., lerpf(size.y * .6, size.y * .3, clampf(t / .6, 0., 1.))), 4., Color("#ffd9a0"), true, -1., true)
		if a > 0.:
			LightsPage.dots(self, LightsPage.pick, Vector2(size.x / 2., size.y * .28 + maxf(0., a - 1.) * maxf(0., a - 1.) * 5.), size.x * .2, 1. if calm else 1. - exp(-a * 4.2), show_.call(a))
		if a > Lights.LATE:
			var u: float = show_.call(a - Lights.LATE)
			draw_set_transform(m, 0., Vector2(1., .72))
			LightsPage.strokes(self, LightsPage.pick, Vector2.ZERO, size.x * .19, u, t)
			draw_set_transform(Vector2.ZERO)
