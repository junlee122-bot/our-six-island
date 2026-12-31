class_name FoldPage extends RefCounted
## The handkerchief before you: petals are laid on one half of it with the hand, it is folded over, and there is a butterfly. As often as you like; nothing is used up.
## What is hung on the line can be seen by everybody, and that is also the leave to borrow its half. Your own stays in your own page.
static var petals: Array = [] # as Wing.parse gives them
static var kind := 0
static var turned := 1
static var folded := ""
static var other := "" # whose half lies on the right, or nobody's
static var back := "" # where one came from
static func year() -> int:
	return Kst.date().year
static func id() -> String:
	return "wing-%d" % year()
static func mine(main: Node3D) -> String: # the last one you folded, of whatever year
	var l: Array = main.purse.mine().get("deeds", {}).keys().filter(func(k): return k.begins_with("wing-"))
	l.sort()
	return main.purse.mine().deeds[l[-1]].v if l else ""
static func open(main: Node3D) -> void:
	petals = []
	kind = 0
	turned = 1
	folded = ""
	other = ""
	back = ""
	main.book.to("fold")

static func draw(b: Book) -> void:
	var main: Node3D = b.main
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	var c := Cloth.new()
	c.name = "Cloth"
	c.position = Vector2(40, 50)
	c.size = Vector2(660, 660)
	c.b = b
	p.add_child(c)
	var line: Dictionary = main.shared.books.get(id(), {})
	if folded:
		b._words(p, "나비 한 마리", Rect2(740, 60, 480, 70), 48, Book.INK, false, true)
		b._words(p, "%s 한쪽씩 놓았어요. 둘 다 하나씩 가져요." % Talk.with(main.NAMES[other]) if other else "펼쳐 보니 두 날개가 됐어요.", Rect2(742, 136, 540, 34), 21, Book.SOFT)
		b._words(p, "이 모양은 내 수첩에 남아요. 여름에 다시 쓸 데가 있어요.", Rect2(742, 170, 560, 34), 19, Book.SOFT)
		var y := 250.
		if main.shared.books.has(id()):
			var up: bool = line.get(main.me.who, "") == folded
			b._press(p, "빨랫줄에 걸려 있어요" if up else "빨랫줄에 걸기", Rect2(740, y, 540, 66), func(): hang(b), not up, not up).name = "Hang"
			b._words(p, "걸어 두면 모두가 보고, 한쪽을 빌려 접을 수 있어요.", Rect2(742, y + 74, 540, 30), 18, Book.SOFT)
			y += 124.
		b._press(p, "새로 접기", Rect2(740, y, 260, 58), func(): petals = []; folded = ""; other = ""; b.draw_all()).name = "Again"
		b._press(p, "그림으로 돌아가기" if back == "name" else "모양 고르러 가기" if back else "그만 접기", Rect2(1020, y, 260, 58), leave.bind(b)).name = "Done"
		return
	b._words(p, "꽃잎 놓기", Rect2(740, 44, 480, 70), 48, Book.INK, false, true)
	b._words(p, "왼쪽 절반에 셋에서 여덟 장. 놓은 꽃잎을 누르면 도로 집어요.", Rect2(742, 116, 560, 30), 19, Book.SOFT)
	for k in 4:
		var q := b._cell(p, Rect2(740 + k * 138, 162, 126, 132), k == kind, func(): kind = k; b.draw_all())
		q.name = "Petal%d" % k
		var pic := Pic.new()
		pic.k = k
		pic.t = turned
		pic.position = Vector2(13, 6)
		pic.size = Vector2(100, 88)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.add_child(pic)
		b._words(q, Wing.KINDS[k], Rect2(0, 98, 126, 26), 17, Book.SOFT, true)
	b._press(p, "꽃잎 돌리기", Rect2(740, 312, 264, 52), func(): turned = posmod(turned + 1, 8); b.draw_all()).name = "Turn"
	b._press(p, "모두 치우기", Rect2(1016, 312, 264, 52), func(): petals = []; b.draw_all(), false, not petals.is_empty()).name = "Clear"
	var near: Array = main.FRIENDS.filter(func(w): return w != main.me.who and Wing.fits(line.get(w)))
	var y := 392.
	if near:
		b._words(p, "빌려 온 한쪽", Rect2(742, y, 400, 30), 20, Book.INK)
		for i in near.size():
			var w: String = near[i]
			b._press(p, main.NAMES[w], Rect2(740 + (i % 4) * 138, y + 36 + (i / 4) * 54, 126, 46), func(): other = "" if other == w else w; b.draw_all(), other == w).name = "Half_" + w
		y += 48. + ceilf(near.size() / 4.) * 54.
	var able := petals.size() >= Wing.LEAST
	b._press(p, "손수건 접기" if able else "꽃잎 %d장 더" % (Wing.LEAST - petals.size()), Rect2(740, 640, 540, 68), func(): fold(b), able, able).name = "Fold"
static func leave(b: Book) -> void:
	if back == "lights":
		LightsPage.pick = folded
		b.main.spring.born = []
		LightsPage.open(b.main)
	elif back == "name":
		b.main.spring.born = []
		if folded:
			NamePage.o.mark = folded
		b.to("name")
	else:
		b.close()
static func half_of(main: Node3D) -> String:
	var v = main.shared.books.get(id(), {}).get(other, "") if other else ""
	return v if Wing.fits(v) else ""
static func fold(b: Book) -> void:
	if petals.size() < Wing.LEAST:
		return
	var main: Node3D = b.main
	folded = Wing.write(petals)
	var with := half_of(main)
	if with == "":
		other = ""
	var r: Dictionary = main.purse.mine()
	if not r.has("deeds"):
		r.deeds = {}
	r.deeds[id()] = {v = folded, with = ["%s:%s" % [other, with]] if other else [], day = Kst.day()}
	main.keep()
	b.draw_all()
	(b.stage.find_child("Cloth", true, false) as Cloth).t = 0.
	main.spring.born = [folded, with]
static func hang(b: Book) -> void:
	var main: Node3D = b.main
	main.shared.ask(id(), "hang", folded, func(why):
		main.toast("빨랫줄에 걸었어요" if why == "" else "빨랫줄은 벌써 걷었어요" if why == "not today" else "섬에 닿지 않았어요. 잠시 뒤에 다시 해 봐요")
		if b.visible and b.mode == "fold":
			b.draw_all())

class Pic extends Control:
	var k := 0
	var t := 0
	func _draw() -> void:
		var s := 126.
		var o := Transform2D(t * PI / 4., Vector2.ZERO) * Transform2D(0., Vector2(0, -Wing.SPAN * .45))
		var e := Transform2D(Vector2(s, 0), Vector2(0, -s), size / 2.) * (o * Wing.edge(k))
		draw_colored_polygon(e, Wing.TINT[k])
		draw_polyline(e + PackedVector2Array([e[0]]), Wing.TINT[k].darkened(.14), 1.5, true)

class Cloth extends Control:
	var b: Book
	var t := 9. # since it was folded: over, and open again
	var over := Vector2.INF
	func unit() -> float:
		return size.x * .43
	func _process(dt: float) -> void:
		if t < 2.:
			t += dt
			queue_redraw()
	## Where on the half a point of the sheet is, or nowhere.
	func spot(at: Vector2) -> Vector2:
		var q := (at - size / 2.) / unit()
		var o := Vector2((-q.x - .07) / .86, -q.y / .86)
		return Vector2(clampf(o.x, 0., 1.), clampf(o.y, -1., 1.)) if q.x < 0. and o.x < 1.12 and absf(o.y) < 1.12 else Vector2.INF
	func press(at: Vector2) -> void:
		if FoldPage.folded:
			return
		var q := spot(at)
		if q == Vector2.INF:
			return
		for i in range(FoldPage.petals.size() - 1, -1, -1):
			var c := Wing.place(FoldPage.petals[i], -1.) * Vector2(0, Wing.SPAN * .45)
			if (Vector2(c.x, -c.y) * unit() + size / 2.).distance_to(at) < unit() * .09:
				FoldPage.petals.remove_at(i)
				b.draw_all()
				return
		if FoldPage.petals.size() < Wing.MOST:
			FoldPage.petals.append({k = FoldPage.kind, p = q, t = FoldPage.turned})
			FoldPage.petals = Wing.parse(Wing.write(FoldPage.petals)) # as it will be remembered
			b.draw_all()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			press(e.position)
		elif e is InputEventMouseMotion:
			over = e.position
			queue_redraw()
	func _sheet(l: float, r: float, c: Color) -> void:
		var m := size / 2.
		var w := size.x * .47
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(16)
		s.border_color = Color("#e6b8bf")
		s.set_border_width_all(3)
		draw_style_box(s, Rect2(m.x + l * w, m.y - w, (r - l) * w, w * 2.))
	func _draw() -> void:
		var m := size / 2.
		var u := unit()
		var with := FoldPage.half_of(b.main)
		var linen := Color("#fffaf1")
		if FoldPage.folded == "" or t > 1.7:
			_sheet(-1., 1., linen)
		if FoldPage.folded == "":
			for i in 22: # where it will be folded
				draw_line(m + Vector2(0, -size.x * .45 + i * size.x * .0415), m + Vector2(0, -size.x * .45 + (i + .5) * size.x * .0415), Color("#d9b9a5"), 2.)
			var v := Wing.write(FoldPage.petals)
			Wing.draw(self, v, m, u, -1.)
			if with:
				Wing.draw(self, with, m, u, 1., .9)
			else:
				Wing.draw(self, v, m, u, 1., .13) # a breath of what it will be
			var q := spot(over) if over != Vector2.INF else Vector2.INF
			if q != Vector2.INF and FoldPage.petals.size() < Wing.MOST:
				Wing.draw(self, Wing.write([{k = FoldPage.kind, p = q, t = FoldPage.turned}]), m, u, -1., .45)
			return
		var o := clampf(t / .7, 0., 1.) # the right half comes over
		var back := clampf((t - .95) / .7, 0., 1.)
		if t <= 1.7:
			var k := cos(smoothstep(0., 1., o) * PI) if t < .95 else cos(smoothstep(0., 1., 1. - back) * PI)
			_sheet(-1., 0., linen)
			Wing.draw(self, FoldPage.folded, m, u, -1.)
			_sheet(minf(0., k), maxf(0., k), linen.darkened(.05 * (1. - absf(k))))
			if t > .95 and k > .05:
				draw_set_transform(m, 0., Vector2(k, 1.))
				Wing.draw(self, with if with else FoldPage.folded, Vector2.ZERO, u, 1.)
				draw_set_transform(Vector2.ZERO)
			return
		Wing.draw(self, FoldPage.folded, m, u, -1.)
		Wing.draw(self, with if with else FoldPage.folded, m, u, 1.)
		Wing.body(self, m, u, clampf((t - 1.7) / .25, 0., 1.) if t < 2. else 1.)
