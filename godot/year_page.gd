class_name YearPage extends RefCounted
## The calendar. In the hall it hangs on the wall and says what is everybody's; in your notebook it is the same month with your own days in it.
const WOOD := Color("#a97b4c")
const RED := Color("#b5503f")
const TINT := [Color("#dbe6ea"), Color("#f7dcd9"), Color("#d3e6d2"), Color("#f3dcb4")] # winter, spring, summer, autumn
const MARKS := {cake = "생일", moon = "명절", flag = "행사", bell = "모임", home = "이사", heart = "만난 날", sprout = "마당"}

static func today(b: Book) -> void:
	_leaf(b, Kst.today())
static func _leaf(b: Book, d: int) -> void:
	var o := Kst.date(d)
	b.day = d
	b.leaf = d - int(o.day) + 1
static func _go(b: Book, by: int) -> void:
	var o := Kst.date(b.leaf + 40 if by > 0 else b.leaf - 5)
	var first := Kst.number(o.year, o.month, 1)
	if absi(first - Kst.today()) > 800: # as far as anybody needs to look
		return
	b.leaf = first
	var n := Kst.today()
	b.day = n if n >= first and n < first + Kst.length(o.year, o.month) else first
	b.draw_all()

static func draw(b: Book) -> void:
	var main: Node3D = b.main
	var mine: bool = b.mode == "diary"
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	if not mine: # it hangs in a frame of wood
		var s: StyleBoxFlat = p.get_theme_stylebox("panel")
		s.border_color = WOOD
		s.set_border_width_all(12)
		for x in [36., 1304.]:
			FolkPages.dot(p, Vector2(x, 6), 4.)
	FolkPages.fold(p)
	var o := Kst.date(b.leaf)
	var now := Kst.today()
	var strip := Strip.new()
	strip.at = Year.season(o.month)
	strip.position = Vector2(300, 22)
	strip.size = Vector2(330, 96)
	p.add_child(strip)
	b._words(p, "%d월" % o.month, Rect2(104, 26, 150, 70), 54, Book.INK, true, true)
	b._words(p, str(o.year), Rect2(104, 92, 150, 28), 20, Book.SOFT, true)
	b._press(p, "‹", Rect2(48, 42, 48, 48), func(): _go(b, -1))
	b._press(p, "›", Rect2(262, 42, 48, 48), func(): _go(b, 1))
	for i in 7:
		b._words(p, Kst.WEEK[i], Rect2(44 + i * 84, 132, 80, 28), 20, RED if i == 6 else Book.SOFT, true)
	var n := Kst.length(o.year, o.month)
	var used := {}
	for i in n:
		var d: int = b.leaf + i
		var at: int = int(o.weekday) + i
		var r := Rect2(44 + (at % 7) * 84, 164 + (at / 7) * 78, 80, 74)
		var l := Year.on(d, main, mine)
		var c := b._cell(p, r, d == b.day, func(): b.day = d; b.draw_all())
		c.name = "Day%d" % (i + 1)
		if l.any(func(q): return q.k == "flag") and d != b.day: # the days of a feast run on like a ribbon
			c.add_theme_stylebox_override("normal", b._style(TINT[strip.at].lerp(Book.CELL, .35), 16))
		if d == now:
			var ring := Panel.new()
			var s := b._style(Color.TRANSPARENT, 17, FolkPages.CORAL, 3)
			s.draw_center = false
			ring.add_theme_stylebox_override("panel", s)
			ring.position = Vector2(25, 4)
			ring.size = Vector2(30, 32)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(ring)
		b._words(c, str(i + 1), Rect2(0, 5, 80, 30), 21, RED if at % 7 == 6 or l.any(func(q): return q.k == "moon") else Book.INK if d >= now else Book.SOFT, true)
		var ks := []
		for q in l:
			used[q.k] = true
			if not q.k in ks:
				ks.append(q.k)
		ks = ks.slice(0, 3)
		for j in ks.size():
			mark(c, ks[j], Vector2(40 + (j - (ks.size() - 1) / 2.) * 24, 53), 23.)
	var x := 52.
	for k in MARKS:
		if used.has(k):
			mark(p, k, Vector2(x + 10, 648), 22.)
			b._words(p, MARKS[k], Rect2(x + 26, 638, 90, 28), 18, Book.SOFT)
			x += 50. + MARKS[k].length() * 18.
	var still := now > Kst.day() # after midnight, and the island has not turned its page yet
	b._words(p, "섬은 아직 %d일이에요. 새벽 5시에 바뀌어요" % Kst.date().day if still else "섬의 하루는 한국 시각 새벽 5시에 바뀌어요", Rect2(48, 696, 590, 30), 18, FolkPages.CORAL if still else Book.SOFT)
	# ---- the day
	var t := Kst.date(b.day)
	b._words(p, "%d월 %d일 %s요일" % [t.month, t.day, Kst.WEEK[t.weekday]], Rect2(716, 36, 560, 62), 44, Book.INK, false, true)
	b._words(p, far(b.day - now), Rect2(718, 98, 400, 30), 21, FolkPages.CORAL if b.day == now else Book.SOFT)
	var l := Year.on(b.day, main, mine)
	var y := 148.
	var signs := Year.born(b.day).filter(func(w): return SignPage.has(main, SignPage.id(w, t.year)) or main.shared.books.has(SignPage.id(w, t.year)))
	for q in l.slice(0, 4 if signs else 5):
		var r := Rect2(712, y, 582, 88)
		var c := FolkPages.plate(b, p, r, Book.CELL.lightened(.25), 18)
		var disc := FolkPages.plate(b, c, Rect2(12, 12, 64, 64), TINT[Year.season(t.month)], 32)
		if q.has("who"):
			FolkPages.portrait(c, q.who, Rect2(12, 8, 64, 68))
			disc.modulate.a = .8
		else:
			mark(c, q.k, Vector2(44, 44), 38.)
		b._words(c, q.t, Rect2(94, 12, 470, 34), 25)
		b._words(c, q.s, Rect2(94, 48, 470, 30), 19, Book.SOFT)
		y += 98.
	for i in signs.size(): # the books of that birthday, while they lie open; one's own for good
		b._press(p, "%s의 방명록 펼치기" % main.NAMES[signs[i]], Rect2(712 + i * 296, y, 286, 48), func(): SignPage.open(main, signs[i], t.year, b.mode)).name = "Signs%d" % i
	y += 58. if signs else 0.
	var paper: Dictionary = main.purse.mine().get("deeds", {}).get("paper-%d" % t.year, {})
	if int(paper.get("day", -1)) == b.day:
		b._press(p, "물결 종이 펼치기", Rect2(712, y, 286, 48), func(): LightsPage.year = t.year; b.to("paper")).name = "Paper"
		y += 58.
	if l.is_empty():
		b._words(p, "적힌 일이 없어요", Rect2(712, 176, 582, 50), 34, Book.INK, true, true)
		b._words(p, "아무 약속도 없는 날이에요. 그런 날도 좋아요.", Rect2(712, 232, 582, 34), 21, Book.SOFT, true)
		y = 290.
	if l.size() < 5:
		var q := Year.next(maxi(b.day, now), main, mine)
		if q:
			var u := Kst.date(q[0])
			b._press(p, "다음은 %d월 %d일, %s" % [u.month, u.day, q[1].t], Rect2(712, y + 8, 582, 50), func(): _leaf(b, q[0]); b.draw_all()).name = "Next"
	b._words(p, Year.soon(main), Rect2(712, 666, 582, 28), 18, Book.SOFT)
	if mine and not Year.FRIENDS.has(main.me.who) and l.size() < 5:
		b._words(p, "%s의 생일은 아직 비어 있어요. 들으면 적어 둘게요." % main.NAMES[main.me.who], Rect2(712, 636, 582, 28), 18, Book.SOFT)
	b._words(p, Year.now(main), Rect2(712, 696, 582, 30), 19, Book.BLUE).name = "Hour"
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
static func far(n: int) -> String:
	return "오늘" if n == 0 else "내일" if n == 1 else "어제" if n == -1 else "%d일 뒤" % n if n > 0 else "%d일 전" % -n

static func mark(p: Control, k: String, at: Vector2, s: float) -> void:
	var m := Mark.new()
	m.k = k
	m.size = Vector2(s, s)
	m.position = at - m.size / 2.
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(m)
## The little drawings, on a field of 24 by 24.
class Mark extends Control:
	var k := ""
	func _dot(x: float, y: float, r: float, c: Color) -> void:
		draw_circle(Vector2(x, y), r, c, true, -1., true)
	func _line(l: Array, c: Color, w := 2.) -> void:
		draw_polyline(PackedVector2Array(l), c, w, true)
	func _shape(l: Array, c: Color) -> void:
		draw_colored_polygon(PackedVector2Array(l), c)
		_line(l + [l[0]], c, 1.)
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0., size / 24.)
		match k:
			"cake":
				_line([Vector2(12, 4.5), Vector2(12, 10)], Color("#7fa3a0"), 2.2)
				_dot(12, 3.4, 1.9, Color("#f0a33c"))
				_shape([Vector2(4, 11), Vector2(20, 11), Vector2(20, 21), Vector2(4, 21)], Color("#d98a7a"))
				_shape([Vector2(4, 10), Vector2(20, 10), Vector2(20, 12.6), Vector2(4, 12.6)], Color("#fffaf0"))
				for x in [6.7, 12., 17.3]:
					_dot(x, 12.8, 2.3, Color("#fffaf0"))
				_line([Vector2(3, 21.5), Vector2(21, 21.5)], Color("#a3695c"), 1.6)
			"moon":
				_line([Vector2(12, 1), Vector2(12, 5)], Color("#a97b4c"), 1.6) # a paper lantern
				_shape([Vector2(8, 5), Vector2(16, 5), Vector2(20.5, 11), Vector2(16, 17), Vector2(8, 17), Vector2(3.5, 11)], Color("#dd7b5e"))
				_shape([Vector2(10.5, 5), Vector2(13.5, 5), Vector2(15, 11), Vector2(13.5, 17), Vector2(10.5, 17), Vector2(9, 11)], Color("#f3c777"))
				_line([Vector2(8, 4.6), Vector2(16, 4.6)], Color("#8a5a3c"), 2.)
				_line([Vector2(8, 17.4), Vector2(16, 17.4)], Color("#8a5a3c"), 2.)
				_line([Vector2(12, 18), Vector2(12, 23)], Color("#dd7b5e"), 1.8)
			"flag":
				_line([Vector2(6, 3), Vector2(6, 22)], Color("#a97b4c"), 2.2)
				_shape([Vector2(7, 4), Vector2(20, 8), Vector2(7, 13)], Color("#5b9a8f"))
			"bell":
				_dot(12, 10, 6., Color("#d9a441"))
				_shape([Vector2(6, 10), Vector2(18, 10), Vector2(20, 18), Vector2(4, 18)], Color("#d9a441"))
				_dot(12, 20, 2.2, Color("#a97b4c"))
			"home":
				_shape([Vector2(5, 11), Vector2(19, 11), Vector2(19, 21), Vector2(5, 21)], Color("#e9c998"))
				_shape([Vector2(2.5, 12), Vector2(12, 3), Vector2(21.5, 12)], Color("#b5604a"))
				_shape([Vector2(10, 15), Vector2(14, 15), Vector2(14, 21), Vector2(10, 21)], Color("#7d5a3c"))
			"heart": # two leaves of one clover, rather than a heart: it is only that you met
				for q in [[8., 8.5], [16., 8.5], [12., 15.]]:
					_dot(q[0], q[1], 4.6, Color("#7fb069"))
				_line([Vector2(12, 12), Vector2(12.5, 17), Vector2(14.5, 22)], Color("#5c8a4c"), 1.8)
			"sprout":
				_line([Vector2(12, 21), Vector2(12, 11)], Color("#5c8a4c"), 2.2)
				_shape([Vector2(12, 12), Vector2(10, 6), Vector2(3, 5), Vector2(5, 10.5)], Color("#7fb069"))
				_shape([Vector2(12, 11), Vector2(14, 5), Vector2(21, 3), Vector2(19, 9)], Color("#93c27c"))
				_line([Vector2(4, 21.5), Vector2(20, 21.5)], Color("#a97b4c"), 2.2)
## The island at the head of the month, with what falls from the sky at that time of the year.
class Strip extends Control:
	var at := 0
	func _draw() -> void:
		var w := size.x
		var far_ := PackedVector2Array([Vector2(0, 88)])
		var near_ := PackedVector2Array([Vector2(26, 90)])
		for i in 33:
			var u := i / 32.
			far_.append(Vector2(w * u, 88. - 30. * sin(u * PI) - 9. * sin(u * 9.)))
			near_.append(Vector2(26. + (w - 60.) * u, 90. - 26. * pow(sin(u * PI), .7) - 5. * sin(u * 7. + 1.)))
		far_.append(Vector2(w, 88))
		near_.append(Vector2(w - 34., 90))
		draw_circle(Vector2(w * .3, 40), 17., [Color("#f3ead2"), Color("#f2b8a8"), Color("#f2c46a"), Color("#e8a06a")][at], true, -1., true)
		draw_colored_polygon(far_, YearPage.TINT[at].darkened(.06))
		draw_colored_polygon(near_, [Color("#9fb9bd"), Color("#9cc08b"), Color("#6fa57c"), Color("#c79a5b")][at])
		draw_line(Vector2(4, 91), Vector2(w - 4, 91), Color("#8fb3bd"), 2., true)
		# the shell lighthouse and two roofs
		var x := w * .7
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 66), Vector2(x + 8, 66), Vector2(x + 5, 34), Vector2(x - 5, 34)]), Color("#fffaf0"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7, 52), Vector2(x + 7, 52), Vector2(x + 6.2, 45), Vector2(x - 6.2, 45)]), Color("#d98a7a"))
		draw_circle(Vector2(x, 32), 5.5, Color("#f2c46a"), true, -1., true)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 30), Vector2(x + 8, 30), Vector2(x, 20)]), Color("#b5604a"))
		for q in [[.42, 66.], [.5, 63.]]:
			var h := Vector2(w * q[0], q[1])
			draw_rect(Rect2(h, Vector2(17, 12)), Color("#fffaf0"))
			draw_colored_polygon(PackedVector2Array([h + Vector2(-3, 1), h + Vector2(20, 1), h + Vector2(8.5, -9)]), Color("#b5604a"))
		var fall: Color = [Color.WHITE, Color("#eaa0a0"), Color("#fff3c4"), Color("#c96f3d")][at]
		for i in 11:
			var c := Vector2(fposmod(i * 71.3 + 12., w - 16.) + 8., 6. + fposmod(i * 37.7, 52.))
			if at == 0:
				draw_circle(c, 2.6, Color("#b9cdd4"), true, -1., true)
			elif at == 2:
				draw_circle(c, 1.7, Color("#e9b84e"), true, -1., true)
			else:
				draw_set_transform(c, i * .9, Vector2(1., .55))
				draw_circle(Vector2.ZERO, 4., fall, true, -1., true)
				draw_set_transform(Vector2.ZERO, 0., Vector2.ONE)
