class_name RoomPage extends RefCounted
## One leaf at the side of the room you stand in: how it stood, three times over (room_looks.gd). The room itself is not touched until you say so.
static var at := "" # "", pick: into which of them, over: into one that is taken, look: one of them, back: how it stood before, empty: to be emptied, name: to be named
static var i := 0
static var word := "" # a name as it is being written
static var done_ := false # the room has just been changed
const SHEET := Rect2(1010, 56, 548, 788)
const ORDER := ["첫 번째 모습", "두 번째 모습", "세 번째 모습"]

static func fresh() -> void:
	at = ""
	i = 0
	done_ = false
static func name_of(b: Book, k: int) -> String:
	var n: String = b.main.homes.looks.slot(k).get("name", "")
	return n if n else ORDER[k]
static func _date(d: int) -> String:
	var o := Kst.date(d)
	return "%d월 %d일" % [o.month, o.day]
static func draw(b: Book) -> void:
	var main: Node3D = b.main
	var L: RoomLooks = main.homes.looks
	var p := b._sheet(SHEET)
	p.name = "RoomSheet"
	b._words(p, "방 모습", Rect2(34, 22, 150, 56), 40, Book.INK, false, true)
	b._press(p, "×", Rect2(478, 20, 50, 50), b.close).name = "Shut"
	if not main.homes.mine():
		b._words(p, "내 집 안에서 볼 수 있어요", Rect2(34, 300, 480, 40), 24, Book.SOFT, true)
		return
	b._words(p, "우리 집 · %s" % ("2층" if L.floor_() else "1층"), Rect2(190, 40, 270, 34), 22, Book.SOFT)
	if at in ["look", "over", "empty", "name"] and L.slot(i).is_empty() or at == "back" and L.back().is_empty():
		at = ""
	match at:
		"", "pick":
			_list(b, p, L)
		"over":
			_one(b, p, L.slot(i), name_of(b, i))
			b._words(p, "%s 대신 지금 모습을 담을까요?" % name_of(b, i), Rect2(24, 570, 500, 40), 25, Book.INK, true)
			b._words(p, "칸만 바뀌어요. 방과 가구는 그대로예요.", Rect2(24, 612, 500, 34), 20, Book.SOFT, true)
			_two(b, p, "이 모습으로 바꾸기", func(): _keep(b, L), "그대로 두기", func(): at = "")
		"empty":
			_one(b, p, L.slot(i), name_of(b, i))
			b._words(p, "이 칸을 비울까요?", Rect2(24, 570, 500, 40), 25, Book.INK, true)
			b._words(p, "방과 가구는 그대로예요.", Rect2(24, 612, 500, 34), 20, Book.SOFT, true)
			_two(b, p, "칸 비우기", func():
				if L.drop(i):
					at = ""
				else:
					_trouble(main), "그대로 두기", func(): at = "look")
		"name":
			_name(b, p, L)
		"back":
			_look(b, p, L, L.back(), "방금 전 모습")
		_:
			_look(b, p, L, L.slot(i), name_of(b, i))
static func _trouble(main: Node3D) -> void:
	main.toast("적지 못했어요. 방은 그대로예요. 잠시 뒤에 다시 눌러 주세요")
static func _two(b: Book, p: Control, yes: String, go: Callable, no: String, not_: Callable, able := true, y := 700.) -> void:
	b._press(p, yes, Rect2(34, y, 268, 60), func(): go.call(); b.draw_all(), true, able).name = "Yes"
	b._press(p, no, Rect2(314, y, 200, 60), func(): not_.call(); b.draw_all()).name = "No"
static func _keep(b: Book, L: RoomLooks) -> void:
	var why := L.wait_()
	if why:
		b.main.toast(why)
	elif L.keep(i):
		at = ""
		done_ = false
		b.main.toast("지금 모습을 기억해 뒀어요")
	else:
		_trouble(b.main)

static func _list(b: Book, p: Control, L: RoomLooks) -> void:
	for k in RoomLooks.SLOTS:
		var q := L.slot(k)
		var c := b._cell(p, Rect2(28, 96 + k * 176, 492, 164), at == "pick", func():
			i = k
			if at == "pick" or q.is_empty():
				if q.is_empty():
					_keep(b, L)
				else:
					at = "over"
			else:
				at = "look"
			b.draw_all())
		c.name = "Slot_%d" % k
		var v := View.new()
		v.setup(b, L, q.get("rows", []), q.get("st", RoomLooks.shape(b.main.homes.of(b.main.me.who), L.floor_())))
		v.position = Vector2(12, 12)
		v.size = Vector2(186, 140)
		v.modulate.a = 1. if q else .45
		c.add_child(v)
		b._words(c, name_of(b, k) if q else "여기에 담아 둘까요?", Rect2(212, 36 if q else 62, 268, 38), 25 if q else 22, Book.INK if q else Book.SOFT)
		if q:
			b._words(c, "가구 %d개" % q.rows.size(), Rect2(212, 78, 268, 30), 20, Book.SOFT)
			b._words(c, "%s에 담음" % _date(q.day), Rect2(212, 106, 268, 30), 20, Book.SOFT)
	if at == "pick":
		b._words(p, "어느 칸에 담을까요?", Rect2(28, 642, 492, 36), 25, Book.INK, true)
		b._press(p, "그만두기", Rect2(174, 700, 200, 60), func(): at = ""; b.draw_all()).name = "No"
		return
	var back := not L.back().is_empty()
	if back:
		b._words(p, "방을 바꿨어요. 방금 전으로 돌릴 수 있어요." if done_ else "바꾸기 전의 모습으로 한 번 돌릴 수 있어요.", Rect2(20, 640, 508, 34), 20, Book.BLUE, true)
	b._press(p, "지금 모습 기억하기", Rect2(34, 700, 268, 60) if back else Rect2(134, 700, 280, 60), func(): at = "pick"; b.draw_all(), true).name = "Keep"
	if back:
		b._press(p, "되돌리기", Rect2(314, 700, 200, 60), func(): _undo(b, L); b.draw_all()).name = "Back"
static func _undo(b: Book, L: RoomLooks) -> void:
	var why := L.wait_()
	if why:
		b.main.toast(why)
		return
	var q := L.back()
	var o := L.plan(q)
	if o.short or o.stuck or o.odd or o.block: # not quite as it was: seen first
		at = "back"
	elif L.put(q, o, false, true):
		done_ = false
		b.main.toast("방금 전 모습으로 돌려놓았어요")
	else:
		_trouble(b.main)
static func _one(b: Book, p: Control, q: Dictionary, title: String, o := {}) -> View:
	var L: RoomLooks = b.main.homes.looks
	b._words(p, title, Rect2(34, 90, 480, 42), 28, Book.INK)
	var v := View.new()
	v.name = "Plan"
	v.setup(b, L, o.rows if o else q.rows, RoomLooks.shape(b.main.homes.of(b.main.me.who), L.floor_()) if o else q.st, o)
	v.position = Vector2(34, 142)
	v.size = Vector2(480, 300 if o and (o.short or o.stuck or o.odd) else 350)
	p.add_child(v)
	return v

## One of them, and what would come of it.
static func _look(b: Book, p: Control, L: RoomLooks, q: Dictionary, title: String) -> void:
	var main: Node3D = b.main
	var o := L.plan(q)
	_one(b, p, q, title, {} if int(q.v) > RoomLooks.V or q.st[0] > RoomLooks.shape(main.homes.of(main.me.who), L.floor_())[0] else o)
	if at == "look":
		b._press(p, "이름 붙이기", Rect2(104, 732, 166, 44), func(): word = q.name; at = "name"; b.draw_all()).name = "Name"
		b._press(p, "칸 비우기", Rect2(278, 732, 166, 44), func(): at = "empty"; b.draw_all()).name = "Empty"
	var some: bool = o.short or o.stuck or o.odd
	var y := [450. if some else 502.] # where the next line goes
	var say := func(t: String, c: Color, tag: String, px := 20) -> void:
		var two: bool = t.length() > 31
		b._words(p, t, Rect2(34, y[0], 480, 54. if two else 28.), px, c, true).name = tag
		y[0] += 54. if two else 30.
	if o.block:
		say.call(o.block + ".", Book.PERS, "Block")
	elif o.same:
		say.call("지금 이 모습이에요.", Book.BLUE, "Said")
	else:
		say.call(RoomLooks.said(o), Book.INK, "Said")
	if o.short:
		say.call("? " + L.missing(o), Book.PERS, "Short", 19)
	if o.stuck:
		var l := {}
		for r in o.stuck:
			l[r[0]] = int(l.get(r[0], 0)) + 1
		say.call("× %s는 자리가 안 나서 창고에 있어요." % RoomLooks.things(l), Book.PERS, "Stuck", 19)
	if o.odd:
		say.call("이 게임이 모르는 가구 %s는 그대로 적어 둬요." % RoomLooks.many(o.odd), Book.SOFT, "Odd", 19)
	if o.grown and y[0] < 600.:
		say.call("집이 넓어져서 벽을 따라 옮겨 놓아 봤어요.", Book.SOFT, "Grown", 19)
	if (o.out or o.stuck or o.short) and y[0] < 632.:
		b._words(p, "＋ 꺼낼 것   × 못 놓는 것   ? 지금 없는 것", Rect2(34, 632, 480, 26), 17, Book.SOFT, true).name = "Key"
	_two(b, p, "놓을 수 있는 것만 놓기" if some else "이렇게 놓기", func():
		var why := L.wait_()
		if why:
			main.toast(why)
		elif L.put(q, o, some, at == "back"):
			done_ = at != "back"
			at = ""
			if not done_: # the leaf itself says the other
				main.toast("방금 전 모습으로 돌려놓았어요")
		elif L.plan(q).hash() != o.hash():
			main.toast("그사이 방이 바뀌었어요. 다시 봐 주세요")
		else:
			_trouble(main), "더 볼래요", func(): at = "", not o.same and not o.block, 662.)
static func _name(b: Book, p: Control, L: RoomLooks) -> void:
	_one(b, p, L.slot(i), name_of(b, i))
	var f := LineEdit.new()
	f.name = "Field"
	f.max_length = RoomLooks.LONG
	f.text = word
	f.placeholder_text = ORDER[i]
	f.position = Vector2(74, 566)
	f.size = Vector2(400, 62)
	f.context_menu_enabled = false
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.add_theme_font_override("font", b.main.hud.ui)
	f.add_theme_font_size_override("font_size", 25)
	f.add_theme_color_override("font_color", Book.INK)
	f.add_theme_color_override("caret_color", Book.BLUE)
	f.add_theme_color_override("font_placeholder_color", Color("#9a8d7a"))
	for k in ["normal", "focus"]:
		f.add_theme_stylebox_override(k, b._style(Color("#fffdf6"), 14, Book.BLUE if k == "focus" else Color("#d9c9a3"), 2))
	f.text_changed.connect(func(v): word = v)
	f.text_submitted.connect(func(_v): f.release_focus())
	f.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			f.accept_event()
			f.release_focus())
	p.add_child(f)
	b.main.hud.field = f
	b._words(p, "이름은 나만 봐요.", Rect2(34, 636, 480, 30), 19, Book.SOFT, true)
	_two(b, p, "이 이름으로", func():
		if L.call_it(i, word):
			at = "look"
		else:
			_trouble(b.main), "그만두기", func(): at = "look")

## The room from above, its door toward you.
class View extends Control:
	var b: Book
	var rows: Array
	var st: Array
	var o: Dictionary
	var up := false
	func setup(book: Book, L: RoomLooks, rows_: Array, st_: Array, o_ := {}) -> void:
		b = book
		rows = rows_
		st = st_
		o = o_
		up = L.floor_() == 1
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var half: Array = [4.1, 2.7] if up else Homes.HALF[clampi(int(st[0]), 0, 2)]
		var room := Rect2(-half[0], -half[1], half[0] * 2., half[1] + 2.75)
		var k := minf((size.x - 12.) / room.size.x, (size.y - 12.) / room.size.y)
		var mid := size / 2. - room.get_center() * k
		var to := func(v: Vector2) -> Vector2: return mid + v * k
		var r := Rect2(to.call(room.position), room.size * k)
		draw_style_box(b._style(Color("#e2c69a"), 8, Color("#a98a62"), 3), r.grow(3.))
		for i in range(1, int(room.size.y / .42) + 1): # its boards
			draw_line(Vector2(r.position.x + 2., r.position.y + i * .42 * k), Vector2(r.end.x - 2., r.position.y + i * .42 * k), Color(.55, .4, .24, .16), 1.)
		if up:
			_step(to, k, Homes.HATCH, .62, .52)
		else:
			draw_rect(Rect2(to.call(Vector2(-.55, 2.75)) - Vector2(0, 5.), Vector2(1.1 * k, 10.)), Book.PAGE) # the door
			draw_rect(Rect2(to.call(Vector2(-.5, 2.28)), Vector2(1. * k, .36 * k)), Color("#b9795a"))
			if int(st[1]):
				var s := Vector2(Homes.HALF[int(st[0])][0] - .72, -Homes.HALF[int(st[0])][1] + 1.04)
				_step(to, k, s, .5, 1.)
		var l := []
		for i in rows.size():
			l.append([rows[i], o.state[i] if o else ""])
		if o:
			for q in o.short:
				l.append([q, "short"])
			for q in o.stuck:
				l.append([q, "stuck"])
		l = l.filter(func(q): return Haul.KINDS.has(q[0][0]))
		l.sort_custom(func(x, y): return int(Haul.KINDS[x[0][0]].has("flat")) > int(Haul.KINDS[y[0][0]].has("flat")))
		for q in l:
			_thing(to, k, q[0], q[1])
		draw_set_transform(Vector2.ZERO)
		if size.x > 300.:
			for q in l:
				if q[1] in ["new", "short", "stuck"]:
					var p: Vector2 = to.call(Vector2(q[0][2], q[0][3]))
					var c := Book.BLUE if q[1] == "new" else Book.PERS
					draw_circle(p, 12., Color("#fffaf0"))
					draw_arc(p, 12., 0., TAU, 24, c, 2.5, true)
					var t: String = {new = "＋", short = "?", stuck = "×"}[q[1]]
					draw_string(b.main.hud.ui, p + Vector2(-12., 7.), t, HORIZONTAL_ALIGNMENT_CENTER, 24., 19, c)
	func _step(to: Callable, k: float, at_: Vector2, w: float, d: float) -> void:
		var q := Rect2(to.call(at_ - Vector2(w, d)), Vector2(w, d) * 2. * k)
		draw_rect(q, Color("#c69a67"))
		for i in 5:
			draw_line(q.position + Vector2(0, q.size.y * (i + .5) / 5.), q.position + Vector2(q.size.x, q.size.y * (i + .5) / 5.), Color("#8f683f"), 2.)
	func _thing(to: Callable, k: float, q: Array, how: String) -> void:
		var d: Dictionary = Haul.KINDS[q[0]]
		var gone := how in ["short", "stuck"]
		draw_set_transform(to.call(Vector2(q[2], q[3])), -q[4])
		var r := Rect2(-d.w * k, -d.d * k, d.w * 2. * k, d.d * 2. * k)
		if not d.has("flat") and not gone:
			draw_rect(Rect2(r.position + Vector2(1.5, 2.5), r.size), Color(.3, .2, .1, .22))
		var s := Studio.plan_side(q[0]) * k
		draw_texture_rect(b.studio.icon("plan:" + q[0]), Rect2(-s / 2., -s / 2., s, s), false, Color(1, 1, 1, .35 if gone else 1.))
		if size.x > 300. and how in ["new", "short", "stuck"]:
			var c := Book.BLUE if how == "new" else Book.PERS
			if how == "new":
				draw_rect(r.grow(2.), c, false, 2.5)
			else:
				for e in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
					draw_dashed_line(e[0], e[1], c, 2.5, 6.)
