class_name Hud extends CanvasLayer
signal time_picked(k: String)
signal weather_picked(k: String)
signal did(k: String)
signal wide_toggled
signal quality_picked(q: int)
signal talk_tapped
signal picked(i: int)
signal travel(at: Vector2)
signal spoke(s: String)
const TEAL := Color("#1f5c57")
const RED := Color("#c8412f")
const PAPER := Color("#fbfcfa")
const INK := Color("#1d2b2b")
const INK_ := Color("#3a322b")
const CREAM := Color("#fbf4e4")
signal menu_called
signal title_called
signal quit_called
var icons := {} # the row at the lower right, by name
var hour := Badge.new()
var hour_t := Label.new()
var money := Label.new()
var menu := Control.new()
var settings := VBoxContainer.new()
var ui: Font = load("res://fonts/GothicA1-Bold.ttf")
var sign_font: Font = load("res://fonts/YeonSung.ttf")
var root := Control.new()
var act := Button.new()
var act2 := Button.new() # what else can be done, beside it
var tags := []
var toast := Label.new()
var hint := Label.new()
var fps := Label.new()
var bars: Array[Control] = []
var box := Control.new()
var line := Label.new()
var more := Label.new()
var picks := HFlowContainer.new()
var pic := TextureRect.new()
var moods := VBoxContainer.new()
var nm := Label.new()
var segs := {}
var wide := Button.new()
var where := Label.new()
var spots: Array = []
var where_t := 0.
var title: Label
var card := PanelContainer.new() # what you caught
var card_l: Array[Label] = []

## One face on a button, drawn with a few strokes.
class Mood extends Button:
	var k := ""
	var no := 0
	var font: Font
	func _draw() -> void:
		var c := Vector2(size.x * .5, 40)
		var ink := Color("#4a2b25")
		draw_circle(c, 26., Color("#fbdcc8"), true, -1., true)
		if k in ["shy", "joy", "laugh", "hooray", "angry"]:
			for s in [-1., 1.]:
				draw_circle(c + Vector2(17. * s, 7), 5.5 if k == "shy" else 4.5, Color(.93, .5, .45, .75 if k == "shy" else .42), true, -1., true)
		for s in [-1., 1.]:
			var e: Vector2 = c + Vector2(11. * s, -2)
			match k:
				"joy", "laugh", "hooray", "clap": draw_arc(e + Vector2(0, 3), 5., PI * 1.12, PI * 1.88, 10, ink, 2.4, true)
				"shy", "sleepy", "sad": draw_arc(e - Vector2(0, 3), 5., PI * .12, PI * .88, 10, ink, 2.4, true)
				"angry":
					draw_circle(e + Vector2(0, 1), 3.2, ink, true, -1., true)
					draw_line(e + Vector2(5. * s, -9), e + Vector2(-4. * s, -5), ink, 2.4, true)
				"think": draw_circle(e + Vector2(2, -2), 3.4, ink, true, -1., true)
				_: draw_circle(e, 4.2, ink, true, -1., true)
		var m := c + Vector2(0, 11)
		match k:
			"laugh", "hooray":
				var pts := PackedVector2Array()
				for i in 13:
					pts.append(m + Vector2(cos(PI * i / 12.), sin(PI * i / 12.)) * Vector2(8, 9) - Vector2(0, 3))
				draw_colored_polygon(pts, Color("#b8433a"))
			"gasp": draw_circle(m + Vector2(0, 1), 4., Color("#b8433a"), true, -1., true)
			"sad", "angry": draw_arc(m + Vector2(0, 6), 6., PI * 1.2, PI * 1.8, 10, ink, 2.2, true)
			"think": draw_line(m + Vector2(-4, 1), m + Vector2(5, -1), ink, 2.2, true)
			"sleepy": draw_circle(m + Vector2(9, -3), 6., Color(.6, .84, .92, .9), true, -1., true)
			_: draw_arc(m - Vector2(0, 5), 7., PI * .2, PI * .8, 10, ink, 2.2, true)
		if k == "sad":
			draw_circle(c + Vector2(-13, 8), 3.4, Color("#7cc3de"), true, -1., true)
		elif k == "hooray" or k == "clap":
			for s in [-1., 1.]:
				var h: Vector2 = c + (Vector2(27. * s, -15) if k == "hooray" else Vector2(6. * s, 24))
				draw_circle(h, 6.5, Color("#f6cdb6"), true, -1., true)
		elif k == "gasp":
			draw_line(c + Vector2(25, -26), c + Vector2(23, -15), Color("#d8582c"), 4., true)
			draw_circle(c + Vector2(22.4, -9), 2.4, Color("#d8582c"), true, -1., true)
		var n: String = Feel.ALL[k].name
		var w := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(font, Vector2((size.x - w) * .5, size.y - 13), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
		draw_string(font, Vector2(8, 18), str(no), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#1f5c57"))

## A round button with a small drawing on it, its name and key written underneath. All of one size, standing in one row.
class Icon extends Button:
	var k := ""
	var word := ""
	var key := ""
	var font: Font
	func _init(k_: String, word_: String, key_: String, font_: Font) -> void:
		k = k_
		word = word_
		key = key_
		font = font_
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(72, 92)
		for q in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(q, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func _draw() -> void:
		var c := Vector2(size.x * .5, 34)
		var on := is_hovered() or button_pressed
		draw_circle(c + Vector2(0, 2.5), 32., Color(.1, .07, .03, .2), true, -1., true)
		draw_circle(c, 32., TEAL if button_pressed else Color("#fffaf0") if on else CREAM, true, -1., true)
		var i := CREAM if button_pressed else TEAL
		var w := 3.2
		match k:
			"bag":
				draw_polyline([c + Vector2(-13, -5), c + Vector2(-15, 13), c + Vector2(15, 13), c + Vector2(13, -5), c + Vector2(-13, -5)], i, w, true)
				draw_arc(c + Vector2(0, -6), 7., PI, TAU, 14, i, w, true)
				draw_line(c + Vector2(-6, 2), c + Vector2(6, 2), i, w, true)
			"closet":
				draw_polyline([c + Vector2(-5, -13), c + Vector2(-16, -7), c + Vector2(-12, 1), c + Vector2(-8, -1), c + Vector2(-8, 13), c + Vector2(8, 13), c + Vector2(8, -1), c + Vector2(12, 1), c + Vector2(16, -7), c + Vector2(5, -13)], i, w, true)
				draw_arc(c + Vector2(0, -13), 5., 0., PI, 10, i, w, true)
			"mood":
				draw_arc(c, 15., 0., TAU, 40, i, w, true)
				for q in [-1., 1.]:
					draw_circle(c + Vector2(5.4 * q, -4), 2.2, i, true, -1., true)
				draw_arc(c + Vector2(0, 1), 7., PI * .15, PI * .85, 14, i, w, true)
			"map":
				draw_polyline([c + Vector2(-15, -9), c + Vector2(-5, -13), c + Vector2(5, -9), c + Vector2(15, -13), c + Vector2(15, 9), c + Vector2(5, 13), c + Vector2(-5, 9), c + Vector2(-15, 13), c + Vector2(-15, -9)], i, w, true)
				draw_line(c + Vector2(-5, -12), c + Vector2(-5, 8), i, 2.4, true)
				draw_line(c + Vector2(5, -8), c + Vector2(5, 12), i, 2.4, true)
			"snap":
				draw_polyline([c + Vector2(-15, -7), c + Vector2(-7, -7), c + Vector2(-4, -12), c + Vector2(4, -12), c + Vector2(7, -7), c + Vector2(15, -7), c + Vector2(15, 11), c + Vector2(-15, 11), c + Vector2(-15, -7)], i, w, true)
				draw_arc(c + Vector2(0, 2), 5.6, 0., TAU, 24, i, w, true)
			"deco":
				draw_polyline([c + Vector2(-9, -14), c + Vector2(-9, 13)], i, w, true)
				draw_polyline([c + Vector2(-9, 1), c + Vector2(10, 1), c + Vector2(10, 13)], i, w, true)
				draw_line(c + Vector2(-9, -11), c + Vector2(-9, -2), i, 5., true)
			"ride": # its head from the side: a blunt nose, three crests, an eye and the round cheek
				for q in [[-2, -8, -9, -20, 6, -10], [-8, -5, -18, -13, -3, -9], [-11, 1, -21, -4, -8, -5]]:
					draw_colored_polygon(PackedVector2Array([c + Vector2(q[0], q[1]), c + Vector2(q[2], q[3]), c + Vector2(q[4], q[5])]), i)
				var pts := PackedVector2Array()
				for q in [[-12, 14], [-13, 4], [-10, -4], [-3, -9], [6, -9], [14, -5], [18, 0], [17, 4], [11, 7], [3, 9], [0, 14]]:
					pts.append(c + Vector2(q[0], q[1]))
				draw_colored_polygon(pts, i)
				pts.append(pts[0])
				draw_polyline(pts, i, 2., true)
				var hole := TEAL if button_pressed else CREAM
				draw_circle(c + Vector2(5, -3), 2.8, hole, true, -1., true)
				draw_circle(c + Vector2(-4, 3), 3.8, hole, true, -1., true)
			"menu":
				for q in [-8., 0., 8.]:
					draw_line(c + Vector2(-12, q), c + Vector2(12, q), i, w + .4, true)
		var t := word
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var at := Vector2((size.x - tw) * .5, 86)
		draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(.1, .13, .13, .75))
		draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		if key:
			var kw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.
			var kr := Rect2(c + Vector2(30. - kw * .5, -34), Vector2(kw, 20))
			draw_style_box(Hud.flat(INK_, 6, Vector2.ZERO), kr)
			draw_string(font, kr.position + Vector2(6, 15), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREAM)

## The hour and the weather, drawn; and a coin.
class Badge extends Control:
	var k := "day"
	func _draw() -> void:
		var c := size * .5
		match k:
			"day":
				draw_circle(c, 6.5, Color("#e2a03a"), true, -1., true)
				for i in 8:
					var d := Vector2.from_angle(i * PI / 4)
					draw_line(c + d * 10., c + d * 13.5, Color("#e2a03a"), 2.6, true)
			"dusk":
				draw_circle(c + Vector2(0, 1), 8., Color("#e2703a"), true, -1., true)
				draw_rect(Rect2(c + Vector2(-14, 3), Vector2(28, 9)), CREAM)
				draw_line(c + Vector2(-13, 4), c + Vector2(13, 4), Color("#e2703a"), 2.6, true)
				draw_line(c + Vector2(-7, 9), c + Vector2(7, 9), Color("#e2703a"), 2.6, true)
			"night":
				draw_circle(c, 10., Color("#4c6a9a"), true, -1., true)
				draw_circle(c + Vector2(5, -3), 8.5, CREAM, true, -1., true)
			"rain", "snow":
				for q in [[-6., 0., 5.], [0., -3., 7.], [7., 0., 5.]]:
					draw_circle(c + Vector2(q[0], q[1] - 1), q[2], Color("#7f98a4"), true, -1., true)
				for q in [-6., 0., 6.]:
					if k == "rain":
						draw_line(c + Vector2(q, 8), c + Vector2(q - 2, 13), Color("#4f8fb0"), 2.4, true)
					else:
						draw_circle(c + Vector2(q, 10), 1.9, Color("#8fb4c6"), true, -1., true)
			"coin":
				draw_circle(c, 11., Color("#d9a441"), true, -1., true)
				draw_circle(c, 8., Color("#f0c569"), true, -1., true)
				draw_line(c + Vector2(-3.4, -3), c + Vector2(-3.4, 4), Color("#a87a2a"), 2.2, true)
				draw_line(c + Vector2(3.4, -3), c + Vector2(3.4, 4), Color("#a87a2a"), 2.2, true)
				draw_line(c + Vector2(-3.4, .6), c + Vector2(3.4, .6), Color("#a87a2a"), 2.2, true)

static func flat(c: Color, r := 8, pad := Vector2(16, 9)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	s.anti_aliasing_size = .6
	return s

func _btn(b: Button, t: String, bg := PAPER, fg := INK, r := 8) -> Button:
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui)
	b.add_theme_font_size_override("font_size", 20)
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var on: bool = k in ["pressed", "hover_pressed"]
		var s := flat(TEAL if on and b.toggle_mode else bg.darkened(.06) if k == "hover" else bg, r)
		b.add_theme_stylebox_override(k, s)
	for k in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Color.WHITE if b.toggle_mode else fg)
	return b

func _label(l: Label, size: int, c := Color.WHITE, bg := Color(.08, .13, .14, .8), f: Font = null) -> Label:
	l.add_theme_font_override("font", f if f else ui)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if bg.a > 0.:
		l.add_theme_stylebox_override("normal", flat(bg, 6, Vector2(14, 7)))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _seg(opts: Array, sig: Callable, id: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	if not segs.has(id):
		segs[id] = {}
	h.add_theme_constant_override("separation", 6)
	for o in opts:
		var b := Button.new()
		b.toggle_mode = true
		_btn(b, o[1], Color("#f0e6cb"), INK_, 12)
		b.custom_minimum_size = Vector2(104, 44)
		b.pressed.connect(func(): sig.call(o[0]))
		h.add_child(b)
		if not segs[id].has(o[0]):
			segs[id][o[0]] = []
		segs[id][o[0]].append(b)
	return h

## One sheet: what you can do on the left, how the game looks on the right.
func _menu() -> void:
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false
	menu.z_index = 15
	root.add_child(menu)
	var dim := ColorRect.new()
	dim.color = Color(.07, .11, .13, .5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(dim)
	var p := PanelContainer.new()
	var st := flat(CREAM, 28, Vector2(44, 34))
	st.shadow_color = Color(.1, .07, .03, .3)
	st.shadow_size = 18
	p.add_theme_stylebox_override("panel", st)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	p.add_child(v)
	var t := _label(Label.new(), 44, INK_, Color(0, 0, 0, 0), sign_font)
	t.text = "메뉴"
	v.add_child(t)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 48)
	v.add_child(h)
	var l := VBoxContainer.new()
	l.add_theme_constant_override("separation", 10)
	h.add_child(l)
	for o in [["계속하기", func(): menu.visible = false, true], ["지도 보기", func(): menu.visible = false; wide_toggled.emit(), false], ["조작법 보기", func(): keys.visible = not keys.visible; settings.visible = not keys.visible, false], ["자고 첫 화면으로", func(): menu.visible = false; title_called.emit(), false], ["자고 게임 끝내기", func(): menu.visible = false; quit_called.emit(), false]]:
		var b := _btn(Button.new(), o[0], TEAL if o[2] else Color("#f0e6cb"), Color.WHITE if o[2] else INK_, 14)
		b.custom_minimum_size = Vector2(230, 54)
		b.pressed.connect(o[1])
		l.add_child(b)
	var r := Control.new()
	r.custom_minimum_size = Vector2(520, 506)
	h.add_child(r)
	settings.add_theme_constant_override("separation", 7)
	r.add_child(settings)
	fill_settings(settings, true)
	keys.columns = 2
	keys.add_theme_constant_override("h_separation", 26)
	keys.add_theme_constant_override("v_separation", 7)
	keys.visible = false
	r.add_child(keys)
	for o in [["걷기, 달리기", "WASD, Shift"], ["하기, 말 걸기", "E"], ["앉기, 눕기, 기대기", "X"], ["마음, 몸짓", "F"], ["사진 찍기 (사진기가 있으면)", "P"], ["잡은 물고기 놓아주기", "G"], ["헤엄치기", "Z"], ["잠자리채", "N"], ["살금살금", "Ctrl"], ["둘러보기", "끌기 (낚시할 땐 오른쪽 단추)"], ["가까이, 멀리", "휠"], ["내 집 꾸미기", "B, R, T"], ["허풍 카드", "1~5, Enter, L, Space, V"]]:
		for i in 2:
			var q := _label(Label.new(), 19, INK_ if i == 0 else TEAL, Color(0, 0, 0, 0))
			q.text = o[i]
			keys.add_child(q)
var keys := GridContainer.new()
## Something new lies in there: its corner lifts, once, and nothing is laid over what you are looking at.
func lift(k: String) -> void:
	var b: Control = icons[k]
	b.pivot_offset = Vector2(b.size.x * .5, 66)
	var t := b.create_tween()
	for a in [-.16, .12, 0.]:
		t.tween_property(b, "rotation", 0. if Prefs.now.calm else a, .16).set_trans(Tween.TRANS_SINE)
func _tap(k: String) -> void:
	if k == "map":
		wide_toggled.emit()
	elif k == "menu":
		menu_called.emit()
	else:
		did.emit({ride = "ride", deco = "deco", bag = "bag", closet = "wardrobe", mood = "feel", snap = "snap"}[k])
## Rows with the name on the left and the choices on the right, all starting on the same line. The first screen has them too.
func prefer(k: String, q) -> void:
	Prefs.put(k, q, keeps)
	mark(k, q)
	if k == "text" and root.is_inside_tree():
		root.get_window().content_scale_factor = q
var keeps := false # tests and photographs leave no trace
func fill_settings(v: VBoxContainer, all: bool) -> void:
	var rows: Array = [["그래픽", [[0, "높음"], [1, "보통"], [2, "낮음"]], func(q): quality_picked.emit(q), "quality"], ["화면", [[false, "창"], [true, "전체 화면"]], func(q): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if q else DisplayServer.WINDOW_MODE_WINDOWED); mark("full", q), "full"]]
	for r in Prefs.ROWS:
		rows.append([r[0], r[2], func(q): prefer(r[1], q), r[1]])
	if all and not together:
		rows += [["시간", [["day", "낮"], ["dusk", "노을"], ["night", "밤"]], func(q): time_picked.emit(q), "time"], ["날씨", [["clear", "맑음"], ["rain", "비"], ["snow", "눈"]], func(q): weather_picked.emit(q), "weather"]]
	for o in rows:
		var h := HBoxContainer.new()
		var l := _label(Label.new(), 21, INK_, Color(0, 0, 0, 0))
		l.text = o[0]
		l.custom_minimum_size = Vector2(176, 40)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
		h.add_child(_seg(o[1], o[2], o[3]))
		v.add_child(h)
		if o[3] in ["time", "weather"]:
			trial.append(h)
	for r in Prefs.ROWS:
		mark(r[1], Prefs.now[r[1]])
	mark("full", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.get_name() != "headless" else false)
	if all:
		_label(fps, 18, Color("#7d7164"), Color(0, 0, 0, 0))
		v.add_child(fps)
		var l := _label(Label.new(), 17, Color("#7d7164"), Color(0, 0, 0, 0))
		l.text = "시간과 날씨는 시험하는 동안만 고를 수 있어요."
		trial.append(l)
		v.add_child(l)
## With the others: one sky for all, so nobody turns it; who is here; and what is said.
var together := false
var trial: Array[Control] = []
var here := HBoxContainer.new()
var talk_log := VBoxContainer.new()
var line_in := LineEdit.new()
var sheets := {} # who -> their bubble
func alone(yes: bool) -> void:
	together = not yes
	line_in.visible = false # also when alone, or typing() would hold the legs
	for q in trial:
		q.visible = yes
	if yes:
		return
	here.add_theme_constant_override("separation", 8)
	here.position = Vector2(28, 82)
	here.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(here)
	talk_log.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	talk_log.grow_vertical = Control.GROW_DIRECTION_BEGIN
	talk_log.offset_left = 28
	talk_log.offset_bottom = -30
	talk_log.offset_top = -30
	talk_log.add_theme_constant_override("separation", 5)
	talk_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(talk_log)
	line_in.max_length = 80
	line_in.placeholder_text = "하고 싶은 말   Enter 보내기 · Esc 닫기"
	line_in.custom_minimum_size = Vector2(620, 56)
	line_in.add_theme_font_override("font", ui)
	line_in.add_theme_font_size_override("font_size", 22)
	line_in.add_theme_color_override("font_color", INK_)
	line_in.add_theme_color_override("caret_color", TEAL)
	line_in.add_theme_color_override("font_placeholder_color", Color("#9a8d7a"))
	for k in ["normal", "focus"]:
		var s := flat(CREAM, 26, Vector2(24, 10))
		s.set_border_width_all(3)
		s.border_color = TEAL
		line_in.add_theme_stylebox_override(k, s)
	line_in.text_submitted.connect(func(s):
		shut_line()
		spoke.emit(s))
	line_in.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			line_in.accept_event()
			shut_line())
	line_in.focus_exited.connect(shut_line)
	_center(line_in, -150)
func write() -> void:
	moods.visible = false
	line_in.text = ""
	line_in.visible = true
	hint.visible = false
	line_in.grab_focus()
func shut_line() -> void:
	if line_in.visible:
		line_in.visible = false
		line_in.release_focus()
		line_in.text = ""
var field: LineEdit # one on a page of the book
func typing() -> bool:
	return line_in.visible or is_instance_valid(field) and field.is_inside_tree() and field.has_focus()
## Names of those who are here; null when not walking together, with a word on why.
func friends(names, why := "") -> void:
	if not together:
		return
	for q in here.get_children():
		here.remove_child(q)
		q.queue_free()
	for s in ([why] if why else [] if names == null else ["나 혼자 있어요"] if names.is_empty() else names):
		var l := _label(Label.new(), 18, INK_, Color(0, 0, 0, 0))
		l.text = s
		var st := flat(Color(CREAM, .92), 16, Vector2(13, 4))
		l.add_theme_stylebox_override("normal", st)
		here.add_child(l)
func said(name_: String, s: String, mine: bool) -> void:
	var l := _label(Label.new(), 19, Color.WHITE if not mine else Color("#ffe9c4"), Color(.08, .13, .14, .62))
	l.text = "%s  %s" % [name_, s]
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = clampf(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 32., 100., 534.)
	l.set_meta("t", 12.)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	talk_log.add_child(l)
	while talk_log.get_child_count() > 6:
		var q := talk_log.get_child(0)
		talk_log.remove_child(q)
		q.queue_free()
func bubble(who: String, s: String) -> void:
	hush(who)
	var l := balloon(s)
	root.add_child(l)
	sheets[who] = l
## Lines that end where a word ends: 답할게요 is not to be cut in two. A word too long for a line is still cut.
func whole_words(s: String, size: int, wide: float) -> String:
	var all: Array[String] = [""]
	for w in s.split(" ", false):
		var n: String = (all[-1] + " " + w).strip_edges()
		if all[-1] and ui.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide:
			all.append(w)
		else:
			all[-1] = n
	return "\n".join(all)
## What somebody says, over their head; who it belongs to is for whoever asks for it.
func balloon(s: String) -> Label:
	var l := _label(Label.new(), 21, INK_, Color(0, 0, 0, 0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = whole_words(s, 21, 330.)
	if ui.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x > 330.:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 366.
	var st := flat(CREAM, 20, Vector2(18, 10))
	st.shadow_color = Color(.1, .07, .03, .22)
	st.shadow_size = 6
	st.shadow_offset = Vector2(0, 3)
	l.add_theme_stylebox_override("normal", st)
	l.draw.connect(func(): l.draw_colored_polygon(PackedVector2Array([Vector2(l.size.x * .5 - 9, l.size.y - 1), Vector2(l.size.x * .5 + 9, l.size.y - 1), Vector2(l.size.x * .5, l.size.y + 11)]), CREAM))
	l.draw.connect(func(): # pushed up by others': then it says whose it is
		if l.get_meta("up", 0.) < 34. or not l.has_meta("of"):
			return
		var w := ui.get_string_size(l.get_meta("of"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var tab := flat(Color(.08, .13, .14, .92), 9)
		l.draw_style_box(tab, Rect2(16, -14, w + 16, 21))
		l.draw_string(ui, Vector2(24, 2), l.get_meta("of"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE))
	l.set_meta("t", 3.2 + .09 * s.length())
	l.visible = false
	return l
## An envelope with a round seal, drawn once.
static var envelope_: ImageTexture
static func envelope() -> ImageTexture:
	if envelope_:
		return envelope_
	var im := Image.create(192, 192, false, Image.FORMAT_RGBA8)
	for y in 192:
		for x in 192:
			var q := Vector2(x - 95.5, y - 95.5)
			var e := Vector2(maxf(absf(q.x) - 66., 0.), maxf(absf(q.y) - 42., 0.)).length() # a rounded box
			var a := clampf(16.5 - e, 0., 1.)
			if a <= 0.:
				continue
			var c := Color("#b98a45") if e > 9. else Color("#ffeec4")
			var flap := absf(q.y - (-46. + (70. - absf(q.x)) * .72))
			if e <= 9. and absf(q.x) < 72. and flap < 2.6:
				c = Color("#b98a45")
			var r := (q - Vector2(0, 5)).length()
			c = c.lerp(Color("#e8705f"), clampf(17. - r, 0., 1.))
			c.a = a
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	envelope_ = ImageTexture.create_from_image(im)
	return envelope_
## A small heart over somebody's head when you have come a little closer.
class Heart extends Control:
	var t := 0.
	var who: Node3D
	var up := 1.95
	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in 40:
			var a := i * TAU / 40.
			pts.append(Vector2(16. * pow(sin(a), 3.), -(13. * cos(a) - 5. * cos(2. * a) - 2. * cos(3. * a) - cos(4. * a))) * .95)
		var big := pts.duplicate()
		for i in big.size():
			big[i] = big[i] * 1.28 + Vector2(0, -.6)
		draw_colored_polygon(big, Color("#fffaf0"))
		draw_colored_polygon(pts, Color("#e8705f"))
var hearts: Array[Heart] = []
func heart(f: Figure) -> void:
	if f:
		heart_over(f.root, 1.95)
func heart_over(n: Node3D, up: float) -> void:
	var h := Heart.new()
	h.who = n
	h.up = up
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.visible = false
	root.add_child(h)
	hearts.append(h)
func hearts_at(cam: Camera3D, dt: float, seen := true) -> void:
	for h in hearts.duplicate():
		h.t += dt
		if h.t > 1.7 or not is_instance_valid(h.who):
			hearts.erase(h)
			h.queue_free()
			continue
		var at: Vector3 = h.who.global_position + Vector3(0, h.up + .28 * smoothstep(0., 1.7, h.t), 0)
		h.visible = seen and h.who.is_visible_in_tree() and at.distance_to(cam.global_position) < 26. and not cam.is_position_behind(at)
		h.position = cam.unproject_position(at)
		h.scale = Vector2.ONE * (.4 + .6 * smoothstep(0., .22, h.t)) * (1. + .1 * sin(h.t * 9.))
		h.modulate.a = 1. - smoothstep(1.2, 1.7, h.t)
## The first time the two meet: whose present it is, and what to do now. No lines puts it away.
var gift_ := PanelContainer.new()
func gift(lines: Array, picked: Callable) -> void:
	for q in gift_.get_children():
		gift_.remove_child(q)
		q.queue_free()
	gift_.visible = not lines.is_empty()
	if lines.is_empty():
		return
	if gift_.get_parent() == null:
		var b := flat(CREAM, 26, Vector2(34, 24))
		b.shadow_color = Color(.1, .07, .03, .25)
		b.shadow_size = 12
		gift_.add_theme_stylebox_override("panel", b)
		gift_.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP) # up here it covers neither of the two
		gift_.grow_horizontal = Control.GROW_DIRECTION_BOTH
		gift_.offset_top = 84
		root.add_child(gift_)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	gift_.add_child(v)
	for i in lines.size():
		var l := _label(Label.new(), 25 if i == 0 else 19, INK_ if i == 0 else TEAL, Color(0, 0, 0, 0))
		l.text = lines[i]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 640.
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	for o in [["올라타기   H", true], ["조금 더 보기", false]]:
		var b := _btn(Button.new(), o[0], TEAL if o[1] else PAPER, CREAM if o[1] else INK_, 22)
		b.pressed.connect(func(): picked.call(o[1]))
		h.add_child(b)
	gift_.reset_size()
## Somebody looks out of a door: their small portrait and name beside it.
var peep_ := PanelContainer.new()
var peep_from := Vector3.ZERO
func peep(who: String, place: String, at: Vector3) -> void:
	peep_.visible = false
	if who == "":
		return
	if peep_.get_parent() == null:
		var b := flat(CREAM, 22, Vector2(10, 8))
		b.set_border_width_all(3)
		b.border_color = TEAL
		peep_.add_theme_stylebox_override("panel", b)
		peep_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(peep_)
	for q in peep_.get_children():
		peep_.remove_child(q)
		q.queue_free()
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	peep_.add_child(v)
	var frame := Control.new() # from the chest up
	frame.clip_contents = true
	frame.custom_minimum_size = Vector2(150, 138)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(frame)
	var at_ := "res://people/portrait-%s.webp" % who
	var t: Texture2D = load(at_) if ResourceLoader.exists(at_) else ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8)) # no picture of them yet
	var p := TextureRect.new()
	p.texture = t
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var im := t.get_image() # drawn this small it needs its smaller copies
	if im.is_compressed():
		im.decompress()
	im.generate_mipmaps()
	p.texture = ImageTexture.create_from_image(im)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var wide_ := 250.
	p.size = Vector2(wide_, wide_ * t.get_height() / t.get_width())
	p.position = Vector2((150. - wide_) * .5, -6.)
	frame.add_child(p)
	var l := _label(Label.new(), 17, INK_, Color(0, 0, 0, 0))
	l.text = NAMES_[who] if NAMES_.has(who) else place
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	peep_.reset_size()
	peep_from = at
	peep_.visible = true
var NAMES_ := {gabung = "가붕"} # residents, as main knows them
func peep_at(cam: Camera3D) -> void:
	if peep_.visible and peep_.get_parent():
		var q := cam.unproject_position(peep_from)
		peep_.position = (q + Vector2(46, -peep_.size.y * .75)).clamp(Vector2(16, 90), root.size - peep_.size - Vector2(16, 120))
func hush(who: String) -> void:
	if sheets.has(who):
		sheets[who].queue_free()
		sheets.erase(who)
func bubbles_at(where: Callable) -> void:
	var occupied: Array[Rect2] = []
	for w in sheets:
		var at = where.call(w)
		sheets[w].visible = at != null
		if at != null:
			var l: Label = sheets[w]
			l.position = at - Vector2(l.size.x * .5, l.size.y + 12)
			if not l.has_meta("friend_chat"):
				_clear(w, l)
				occupied.append(l.get_rect())
	for w in sheets:
		var l: Label = sheets[w]
		if not l.visible or not l.has_meta("friend_chat"):
			continue
		var first := l.position.y
		for i in occupied.size() + 1:
			var y := l.position.y
			for rect in occupied:
				if rect.intersects(l.get_rect().grow(5.)):
					l.position.y = rect.position.y - l.size.y - 20.
			if l.position.y == y:
				break
		if (l.get_meta("up", 0.) < 34.) != (first - l.position.y < 34.):
			l.queue_redraw()
		l.set_meta("up", first - l.position.y)
		l.visible = l.position.y > 76. and l.position.x >= 6. and l.get_rect().end.x < root.size.x - 6.
		if l.visible:
			occupied.append(l.get_rect())
## Two stand close together: what the one says does not lie over the name of the other. It goes up above it, and says whose it is.
var names := Callable() # for a neighbour's line: the name tags of all the others that are to be seen now
func _clear(who: String, l: Label) -> void:
	if not names.is_valid():
		return
	var first := l.position.y
	for r: Rect2 in names.call(who):
		if r.grow(3.).intersects(l.get_rect()) and r.position.y - l.size.y - 16. > 76.:
			l.position.y = r.position.y - l.size.y - 16.
	if not l.has_meta("of") and NAMES_.has(who):
		l.set_meta("of", NAMES_[who])
	if (l.get_meta("up", 0.) < 34.) != (first - l.position.y < 34.):
		l.queue_redraw()
	l.set_meta("up", first - l.position.y)
func talk_step(dt: float) -> void:
	for w in sheets.keys():
		var l: Label = sheets[w]
		l.set_meta("t", l.get_meta("t") - dt)
		l.modulate.a = clampf(l.get_meta("t") * 3., 0., 1.)
		if l.get_meta("t") <= 0.:
			hush(w)
	for l in talk_log.get_children():
		l.set_meta("t", l.get_meta("t") - dt)
		l.modulate.a = clampf(l.get_meta("t"), 0., 1.)
		if l.get_meta("t") <= 0.:
			l.queue_free()

## Called every tick; writes only what has changed.
func tell(time: String, weather: String, beom: int) -> void:
	var k := time if weather == "clear" else weather
	if hour.k != k or hour_t.text == "":
		hour.k = k
		hour.queue_redraw()
	hour_t.text = {day = "낮", dusk = "노을", night = "밤"}[time] + {clear = "", rain = " · 비", snow = " · 눈"}[weather]
	money.text = Purse.num(beom) + "범"

func mark(id: String, k) -> void:
	for o in segs[id]:
		for b in segs[id][o]:
			b.set_pressed_no_signal(o == k)

func _init() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for t in ["나", "가붕"]:
		var l := _label(Label.new(), 17, Color.WHITE, Color(.08, .13, .14, .74))
		l.text = t
		root.add_child(l)
		tags.append(l)
	title = Label.new() # the name of the game stands on the first screen now
	title.visible = false
	root.add_child(title)
	# Upper left, one pill each: the hour, and what is in your purse.
	var tl := HBoxContainer.new()
	tl.add_theme_constant_override("separation", 12)
	tl.position = Vector2(26, 22)
	root.add_child(tl)
	for q in [[hour, hour_t], [Badge.new(), money]]:
		var pill := PanelContainer.new()
		var st := flat(CREAM, 24, Vector2(16, 7))
		st.shadow_color = Color(.1, .07, .03, .16)
		st.shadow_size = 5
		st.shadow_offset = Vector2(0, 2)
		pill.add_theme_stylebox_override("panel", st)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 9)
		pill.add_child(h)
		if q[1] == money:
			q[0].k = "coin"
		q[0].custom_minimum_size = Vector2(30, 32)
		h.add_child(q[0])
		h.add_child(_label(q[1], 21, INK_, Color(0, 0, 0, 0)))
		tl.add_child(pill)
	# Lower right, one row.
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 8)
	br.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	br.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br.grow_vertical = Control.GROW_DIRECTION_BEGIN
	br.offset_right = -26
	br.offset_left = -26
	br.offset_bottom = -16
	root.add_child(br)
	for o in [["ride", "요동이", "H"], ["deco", "꾸미기", "B"], ["bag", "가방", "Tab"], ["closet", "옷장", "C"], ["mood", "마음", "F"], ["snap", "사진기", "P"], ["map", "지도", "M"], ["menu", "메뉴", "Esc"]]:
		var b := Icon.new(o[0], o[1], o[2], ui)
		b.pressed.connect(_tap.bind(o[0]))
		br.add_child(b)
		icons[o[0]] = b
	icons.deco.visible = false
	icons.ride.visible = false
	icons.snap.visible = false
	_btn(wide, "가까이 보기   M", CREAM, INK_, 24)
	wide.pressed.connect(func(): wide_toggled.emit())
	_center(wide, -28)
	_menu()
	_btn(act, "", RED, Color.WHITE)
	act.add_theme_font_size_override("font_size", 22)
	act.pressed.connect(func(): did.emit("act"))
	_center(act, -92)
	_btn(act2, "", CREAM, INK_)
	act2.add_theme_font_size_override("font_size", 22)
	act2.pressed.connect(func(): did.emit("free"))
	_center(act2, -92)
	_center(_label(hint, 18), -160)
	hint.text = "WASD 걷기 · Shift 달리기 · 누른 곳으로 걸어가요 · X 앉기, 눕기, 기대기 · F 마음 · Ctrl 살금살금 · Z 헤엄 · 끌면 하늘까지 둘러봐요"
	# Ten small faces in a row: a key each, or a press.
	moods.add_theme_constant_override("separation", 10)
	moods.alignment = BoxContainer.ALIGNMENT_CENTER
	var faces := HBoxContainer.new()
	faces.add_theme_constant_override("separation", 6)
	moods.add_child(faces)
	var moves := HBoxContainer.new()
	moves.alignment = BoxContainer.ALIGNMENT_CENTER
	moves.add_theme_constant_override("separation", 10)
	moods.add_child(moves)
	for o in [["wave", "인사하기   R"], ["dance", "춤추기   Q"], ["rest", "앉아 쉬기   X"]]:
		var b := _btn(Button.new(), o[1], CREAM, INK_, 22)
		b.pressed.connect(func(): moods.visible = false; did.emit(o[0]))
		moves.add_child(b)
	moods.visible = false
	_center(moods, -122)
	for i in Feel.ORDER.size():
		var b := Mood.new()
		b.k = Feel.ORDER[i]
		_btn(b, "", PAPER, INK, 12)
		b.custom_minimum_size = Vector2(88, 104)
		b.font = ui
		b.no = (i + 1) % 10
		b.pressed.connect(func(): did.emit("feel-" + b.k))
		faces.add_child(b)
	_label(toast, 20, Color.WHITE, INK)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = 92
	toast.visible = false
	root.add_child(toast)
	bars = [tl, br]
	# Talk: the original drawing of whoever speaks, standing behind a paper box.
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -480
	box.offset_right = 480
	box.offset_top = -196
	box.offset_bottom = -22
	box.visible = false
	root.add_child(box)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	box.resized.connect(stand)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	var paper := Button.new()
	paper.focus_mode = Control.FOCUS_NONE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ps := flat(PAPER, 10)
	ps.border_color = TEAL
	ps.border_width_top = 6
	for k in ["normal", "hover", "pressed"]:
		paper.add_theme_stylebox_override(k, ps)
	paper.pressed.connect(func(): talk_tapped.emit())
	box.add_child(paper)
	_label(nm, 28, Color.WHITE, RED, sign_font)
	nm.position = Vector2(24, -26)
	box.add_child(nm)
	_label(line, 23, INK, Color(0, 0, 0, 0))
	line.position = Vector2(28, 36)
	box.add_child(line)
	_label(more, 17, TEAL, Color(0, 0, 0, 0))
	more.text = "눌러서 계속"
	more.position = Vector2(850, 134)
	box.add_child(more)
	picks.mouse_filter = Control.MOUSE_FILTER_IGNORE # between the buttons a press still reaches the paper
	picks.add_theme_constant_override("v_separation", 8)
	picks.position = Vector2(28, 108)
	box.add_child(picks)

## Who is speaking: the original drawing, the name, and what you may ask.
func speaker(who: String, name: String, asks: Array) -> void:
	face(who, "")
	nm.text = name
	nm.reset_size()
	offers(asks)
## As many answers as there are. A little smaller when there are many; when one row will not hold them the paper grows by another.
func offers(asks: Array) -> void:
	for i in range(picks.get_child_count(), asks.size()):
		var b := _btn(Button.new(), "", PAPER, TEAL)
		for k in ["normal", "hover"]:
			var s: StyleBoxFlat = flat(PAPER if k == "normal" else Color("#dcebe6"))
			s.border_color = TEAL
			s.set_border_width_all(2)
			b.add_theme_stylebox_override(k, s)
		b.pressed.connect(func(): picked.emit(i))
		picks.add_child(b)
	for i in picks.get_child_count():
		var b := picks.get_child(i) as Button
		b.visible = i < asks.size()
		b.text = asks[i][0] if b.visible else ""
	var gap := 10 if asks.size() < 7 else 7
	picks.add_theme_constant_override("h_separation", gap)
	var l := picks.get_children().slice(0, asks.size())
	var long := func(px: int) -> float:
		var w := -float(gap)
		for b in l:
			b.add_theme_font_size_override("font_size", px)
			b.reset_size()
			w += b.get_combined_minimum_size().x + gap
		return w
	var px := 20
	while px > 17 and long.call(px) > WIDE:
		px -= 1
	var two: bool = long.call(px) > WIDE
	if two:
		px = 18
		long.call(px)
	picks.custom_minimum_size.x = WIDE
	picks.size = Vector2(WIDE, 0)
	box.offset_top = -196 - (l[0].get_combined_minimum_size().y + 8 if two else 0.)
const WIDE := 904.
## What is said, laid on the paper: two rows at the most, and broken where one would draw breath. A line-break takes the place of a space, so that
## every letter keeps its number. More than two rows is told in more than one breath: [what fits, what fits next, ...].
func breaths(t: String) -> Array:
	var f := line.get_theme_font("font")
	var px := line.get_theme_font_size("font_size")
	var long := func(q: String) -> float: return f.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var o: Array = []
	var rest := t.strip_edges()
	while rest:
		if long.call(rest) <= WIDE:
			o.append(rest)
			break
		var gaps: Array = [] # where a row may end
		for i in rest.length():
			if rest[i] == " ":
				gaps.append(i)
		var first: Array = gaps.filter(func(i): return long.call(rest.substr(0, i)) <= WIDE)
		if first.is_empty(): # one word longer than the paper: there is none, but nothing may stand still for it
			o.append(rest)
			break
		var stops := func(l: Array, from: int) -> Array: # after a sentence or at a comma, and not too soon
			return l.filter(func(i): return rest[i - 1] in ".?!…,’”" and long.call(rest.substr(from, i - from)) > WIDE * .4)
		var whole: Array = first.filter(func(i): return long.call(rest.substr(i + 1)) <= WIDE)
		if whole: # two rows
			var good: Array = stops.call(whole, 0)
			var at: int = good[-1] if good else whole[-1]
			if not good and long.call(rest.substr(at + 1)) < WIDE * .22: # not one word alone below
				for i in whole:
					if long.call(rest.substr(i + 1)) < WIDE * .45:
						at = i
						break
			o.append(rest.substr(0, at) + "\n" + rest.substr(at + 1))
			break
		var a: int = first[-1] # it goes on after this breath: two rows full, ended where a sentence ends if one does
		var second: Array = gaps.filter(func(i): return i > a and long.call(rest.substr(a + 1, i - a - 1)) <= WIDE)
		var ends: Array = second.filter(func(i): return rest[i - 1] in ".?!…")
		var early: Array = first.filter(func(i): return rest[i - 1] in ".?!…" and long.call(rest.substr(0, i)) > WIDE * .5)
		var cut: int = ends[-1] if ends else early[-1] if early else second[-1] if second else a
		o.append(rest.substr(0, cut) if cut <= a else rest.substr(0, a) + "\n" + rest.substr(a + 1, cut - a - 1))
		rest = rest.substr(cut + 1).strip_edges()
	return o if o else [""]

## A word at the lower left for two breaths: what came in, what went out.
var gained := Label.new()
func gain(t: String) -> void:
	if not gained.is_inside_tree():
		_label(gained, 24, Color("#3a322b"), Color("#fbf4e4"))
		gained.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		gained.grow_vertical = Control.GROW_DIRECTION_BEGIN
		gained.offset_left = 24
		gained.offset_bottom = -84
		gained.offset_top = -84
		gained.z_index = 5
		root.add_child(gained)
	gained.text = t
	gained.reset_size()
	gained.modulate.a = 1.
	if gained.has_meta("tw"):
		(gained.get_meta("tw") as Tween).kill()
	var w := create_tween()
	w.tween_interval(1.7)
	w.tween_property(gained, "modulate:a", 0., .4)
	gained.set_meta("tw", w)

func hold(on: bool) -> void: # the notebook is open: what you were being told waits under it, and goes on when it is shut
	if not gained.is_inside_tree() or gained.visible != on:
		return
	gained.visible = not on
	var w: Tween = gained.get_meta("tw") if gained.has_meta("tw") else null
	if w and w.is_valid():
		if on:
			w.pause()
		else:
			w.play()
## A small card with a sentence or two on it: what the drawer held, what the page said.
var card2 := PanelContainer.new()
func note(what: String, t: String) -> void:
	if card2.get_child_count() == 0:
		var b := flat(Color("#fbf4e4"), 10, Vector2(28, 16))
		b.border_color = Color("#d9a441")
		b.border_width_left = 5
		card2.add_theme_stylebox_override("panel", b)
		card2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card2.add_child(v)
		v.add_child(_label(Label.new(), 24, TEAL, Color(0, 0, 0, 0), sign_font))
		v.add_child(_label(Label.new(), 21, Color("#3a322b"), Color(0, 0, 0, 0)))
		card2.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP) # up here it never covers whoever stands at the front
		card2.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card2.offset_top = 88
		root.add_child(card2)
	if t == "":
		note_t = 0.
		return
	var v := card2.get_child(0)
	(v.get_child(0) as Label).text = what
	(v.get_child(1) as Label).text = t
	card2.reset_size()
	note_t = 5.2
	where_t = 0.
var note_t := 0.
func note_step(dt: float, hide_: bool) -> void:
	note_t = 0. if hide_ else maxf(0., note_t - dt)
	card2.visible = note_t > 0.
	card2.modulate.a = clampf(minf(note_t * 2.5, (5.2 - note_t) * 5.), 0., 1.)

func add_tag(name: String, loud := false) -> Label:
	var l := _label(Label.new(), 24 if loud else 17, Color.WHITE, Color("#d9503f") if loud else Color(.08, .13, .14, .74))
	l.text = name
	root.add_child(l)
	return l

## Place names over the whole island; press one to go there.
func signposts(places: Array) -> void:
	_label(where, 40, Color.WHITE, Color(0, 0, 0, 0), sign_font)
	where.add_theme_color_override("font_outline_color", Color(.08, .13, .14, .85))
	where.add_theme_constant_override("outline_size", 12)
	where.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	where.grow_horizontal = Control.GROW_DIRECTION_BOTH
	where.offset_top = 142
	where.modulate.a = 0.
	root.add_child(where)
	for p in places:
		if p.name == "" or p.name == "주민 집":
			continue
		var b := _btn(Button.new(), p.name, Color(.98, .985, .98, .93), INK, 5)
		b.add_theme_font_size_override("font_size", 16)
		for k in ["normal", "hover", "pressed"]:
			var s := flat(PAPER if k == "normal" else Color("#dcebe6"), 5, Vector2(8, 3))
			b.add_theme_stylebox_override(k, s)
		b.pressed.connect(func(): travel.emit(Vector2(p.door[0], p.door[1])))
		b.visible = false
		root.add_child(b)
		spots.append([b, Vector3(p.x, p.y + 4., p.z)])

## Every name inside the window, clear of the others and of the keys. Laid again only when the view has moved.
var signs_at := ""
func lay_signs(cam: Camera3D, on: bool) -> void:
	for s in spots:
		s[0].visible = on
	if not on:
		signs_at = ""
		return
	var key := "%s %s %s" % [cam.unproject_position(Vector3.ZERO).round(), cam.unproject_position(Vector3(90, 0, 90)).round(), root.size]
	if key == signs_at:
		return
	signs_at = key
	var laid: Array[Rect2] = []
	for b in bars + [wide]:
		if b.is_visible_in_tree():
			for q in b.get_children() if b in bars else [b]:
				if q is Control and q.visible:
					laid.append(q.get_global_rect().grow(4.))
	var all := Rect2(Vector2.ZERO, root.size).grow(-6.)
	var l := spots.duplicate()
	l.sort_custom(func(a, b): return a[1].z > b[1].z) # from the shore up: whoever has to give way goes up
	for s in l:
		var z: Vector2 = s[0].size
		var at := cam.unproject_position(s[1]) - z * Vector2(.5, 1.)
		var best := Rect2(at.clamp(all.position, all.end - z), z)
		var least := INF
		for i in 9: # up, then down, a little to either side
			for x in [0., -.55, .55, -1.05, 1.05]:
				var q := Rect2((at + Vector2(z.x * x, -(z.y + 3.) * [0, 1, -1, 2, -2, 3, -3, 4, 5][i])).clamp(all.position, all.end - z), z)
				var far := q.position.distance_to(at)
				if far < least and not laid.any(func(r): return r.grow(2.).intersects(q)):
					least = far
					best = q
			if least < (z.y + 3.) * [0, 1, 1, 2, 2, 3, 3, 4, 5][i] + 1.:
				break
		laid.append(best)
		s[0].position = best.position

func enter(name: String) -> void:
	where.text = name
	where_t = 3.2

## Beside the angler, on whichever side has room.
func reel_at(r: Control, at: Vector2) -> void:
	if r.visible:
		var s := root.size
		r.position = Vector2(clampf(at.x + 120., 20., s.x - r.size.x - 20.), clampf(at.y - r.size.y * .62, 20., s.y - r.size.y - 40.))

func catch_card(name: String, cm: float, say: String, more: bool, new := true, foot := "") -> void:
	if not card_l:
		var b := StyleBoxFlat.new()
		b.bg_color = PAPER
		b.set_corner_radius_all(10)
		b.border_color = TEAL
		b.border_width_top = 4
		b.shadow_color = Color(0, 0, 0, .18)
		b.shadow_size = 8
		b.content_margin_left = 26
		b.content_margin_right = 26
		b.content_margin_top = 12
		b.content_margin_bottom = 14
		card.add_theme_stylebox_override("panel", b)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		card.add_child(v)
		for q in [[sign_font, 30, TEAL], [ui, 17, RED], [ui, 16, INK], [ui, 15, INK]]:
			var l := Label.new()
			l.add_theme_font_override("font", q[0])
			l.add_theme_font_size_override("font_size", q[1])
			l.add_theme_color_override("font_color", q[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
			card_l.append(l)
		card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card.grow_vertical = Control.GROW_DIRECTION_BEGIN
		card.offset_bottom = -138
		card.offset_top = -138
		root.add_child(card)
	card_l[0].text = name + ("를" if (name.unicode_at(name.length() - 1) - 0xAC00) % 28 == 0 else "을") + " 낚았어요!" if new else name
	card_l[1].text = "%.1f cm" % cm + ("  ·  지금까지 가장 커요" if more else "")
	card_l[2].text = say
	card_l[3].text = foot
	card_l[3].visible = foot != ""
	card.reset_size()
	card.visible = true

func _center(c: Control, y: float) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_bottom = y
	c.offset_top = y
	c.visible = false
	root.add_child(c)

## The large drawing of whoever speaks, with the feeling of the moment if that one has been drawn.
var shown := ""
## Where the drawing stands: in the left corner, on the lower edge of the window, its shoulder behind the paper, so that the two who talk keep the middle.
## In a narrow window there is no corner: there it looks over the paper, smaller.
const TALL := 440.
## What they wear on the head takes its share of the height: these are drawn larger, until face and shoulders are as large as anybody's.
const MORE := {nasera = 1.24, fortune = 1.16, beatrice = 1.08, mongeul = 1.06}
var speaks := ""
var stood := Vector2.ZERO
func stand() -> void:
	if not box.is_inside_tree():
		return
	var s := box.get_viewport_rect().size
	stood = s
	var free := (s.x - 960.) * .5 # beside the paper
	var aside := clampf(free - 24., 0., 64.) # the paper makes a little room
	box.offset_left = -480. + aside
	box.offset_right = 480. + aside
	var t := pic.texture
	if t == null:
		return
	var w := t.get_width() / float(t.get_height())
	var more_: float = MORE.get(speaks, 1.)
	var h := TALL * more_
	var corner := free + aside > TALL * w * .7 # the same for everybody: it does not jump when another speaks
	if not corner:
		h = minf(TALL, s.y * .34) * more_
	var down := s.y if corner else s.y + box.offset_top + 30.
	pic.size = Vector2(h * w, h)
	pic.position = Vector2(8. if corner else maxf(8., free + aside + 8.), down - h) - Vector2(s.x * .5 + box.offset_left, s.y + box.offset_top)
## Up to where the drawing reaches, and from what height down, in the window: what stands there cannot be seen.
func taken() -> Rect2:
	if box.get_viewport_rect().size != stood:
		stand()
	return pic.get_global_rect() if box.visible and pic.texture else Rect2()
func face(who: String, k: String, close := false) -> void:
	var at := Faces.path(who, Faces.on.get(who, ""), k, close)
	speaks = who
	if at != shown:
		shown = at
		pic.texture = load(at) if at else null
		stand()
