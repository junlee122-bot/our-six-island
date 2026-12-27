class_name Hud extends CanvasLayer
signal time_picked(k: String)
signal weather_picked(k: String)
signal did(k: String)
signal wide_toggled
signal quality_picked(q: int)
signal talk_tapped
signal picked(i: int)
signal travel(at: Vector2)
const TEAL := Color("#1f5c57")
const RED := Color("#c8412f")
const PAPER := Color("#fbfcfa")
const INK := Color("#1d2b2b")
var ui: Font = load("res://fonts/GothicA1-Bold.ttf")
var sign_font: Font = load("res://fonts/YeonSung.ttf")
var root := Control.new()
var act := Button.new()
var tags := []
var toast := Label.new()
var hint := Label.new()
var fps := Label.new()
var bars: Array[Control] = []
var box := Control.new()
var line := Label.new()
var more := Label.new()
var picks := HBoxContainer.new()
var pic := TextureRect.new()
var moods := HBoxContainer.new()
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
	segs[id] = {}
	for o in opts:
		var b := Button.new()
		b.toggle_mode = true
		_btn(b, o[1], PAPER, INK, 6)
		b.pressed.connect(func(): sig.call(o[0]))
		h.add_child(b)
		segs[id][o[0]] = b
	return h

func mark(id: String, k) -> void:
	for o in segs[id]:
		segs[id][o].set_pressed_no_signal(o == k)

func _init() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for t in ["나", "가붕"]:
		var l := _label(Label.new(), 17, Color.WHITE, Color(.08, .13, .14, .74))
		l.text = t
		root.add_child(l)
		tags.append(l)
	title = _label(Label.new(), 32, Color.WHITE, TEAL, sign_font)
	title.text = "범타듀밸리2"
	title.position = Vector2(22, 18)
	var ts := flat(TEAL, 4, Vector2(18, 9))
	ts.border_color = RED
	ts.border_width_bottom = 5
	title.add_theme_stylebox_override("normal", ts)
	root.add_child(title)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.offset_top = 18
	top.offset_right = -22
	top.offset_left = -22
	root.add_child(top)
	top.add_child(_seg([["day", "낮"], ["dusk", "노을"], ["night", "밤"]], func(k): time_picked.emit(k), "time"))
	top.add_child(_seg([["clear", "맑음"], ["rain", "비"], ["snow", "눈"]], func(k): weather_picked.emit(k), "weather"))
	var bl := HBoxContainer.new()
	bl.add_theme_constant_override("separation", 12)
	bl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bl.offset_left = 22
	bl.offset_bottom = -20
	root.add_child(bl)
	wide.toggle_mode = true
	_btn(wide, "전체 보기")
	wide.pressed.connect(func(): wide_toggled.emit())
	bl.add_child(wide)
	var gl := _label(Label.new(), 18, Color.WHITE)
	gl.text = "그래픽"
	bl.add_child(gl)
	bl.add_child(_seg([[0, "높음"], [1, "보통"], [2, "낮음"]], func(k): quality_picked.emit(k), "quality"))
	_label(fps, 18)
	bl.add_child(fps)
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 12)
	br.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	br.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br.grow_vertical = Control.GROW_DIRECTION_BEGIN
	br.offset_right = -22
	br.offset_left = -22
	br.offset_bottom = -20
	root.add_child(br)
	for o in [["bag", "가방 Tab"], ["wardrobe", "옷장"]]:
		var b := _btn(Button.new(), o[1], TEAL, Color.WHITE)
		b.pressed.connect(func(): did.emit(o[0]))
		br.add_child(b)
	for o in [["wave", "인사"], ["dance", "춤"], ["rest", "쉬기 X"], ["feel", "마음 F"]]:
		var b := _btn(Button.new(), o[1])
		b.pressed.connect(func(): did.emit(o[0]))
		br.add_child(b)
	_btn(act, "", RED, Color.WHITE)
	act.add_theme_font_size_override("font_size", 22)
	act.pressed.connect(func(): did.emit("act"))
	_center(act, -92)
	_center(_label(hint, 18), -160)
	hint.text = "WASD 걷기 · Shift 달리기 · 누른 곳으로 걸어가요 · X 앉기, 눕기, 기대기 · F 마음 · Ctrl 살금살금 · Z 헤엄 · 끌면 하늘까지 둘러봐요"
	# Ten small faces in a row: a key each, or a press.
	moods.add_theme_constant_override("separation", 6)
	moods.visible = false
	_center(moods, -78)
	for i in Feel.ORDER.size():
		var b := Mood.new()
		b.k = Feel.ORDER[i]
		_btn(b, "", PAPER, INK, 12)
		b.custom_minimum_size = Vector2(88, 104)
		b.font = ui
		b.no = (i + 1) % 10
		b.pressed.connect(func(): did.emit("feel-" + b.k))
		moods.add_child(b)
	_label(toast, 20, Color.WHITE, INK)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = 92
	toast.visible = false
	root.add_child(toast)
	bars = [top, bl, br]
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
	pic.position = Vector2(-14, -412)
	pic.size = Vector2(544, 440)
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
	picks.add_theme_constant_override("separation", 10)
	picks.position = Vector2(28, 108)
	box.add_child(picks)
	for i in 7:
		var b := _btn(Button.new(), "", PAPER, TEAL)
		for k in ["normal", "hover"]:
			var s: StyleBoxFlat = flat(PAPER if k == "normal" else Color("#dcebe6"))
			s.border_color = TEAL
			s.set_border_width_all(2)
			b.add_theme_stylebox_override(k, s)
		b.pressed.connect(func(): picked.emit(i))
		picks.add_child(b)

## Who is speaking: the original drawing, the name, and what you may ask.
func speaker(who: String, name: String, asks: Array) -> void:
	face(who, "")
	nm.text = name
	nm.reset_size()
	for i in picks.get_child_count():
		var b := picks.get_child(i) as Button
		b.visible = i < asks.size()
		if b.visible:
			b.text = asks[i][0]
	# a shopkeeper has more to offer: a little smaller, so it all stays on the paper
	var px := 20
	picks.add_theme_constant_override("separation", 10 if asks.size() < 7 else 7)
	while px >= 15:
		for b in picks.get_children():
			b.add_theme_font_size_override("font_size", px)
			b.reset_size()
		if picks.get_combined_minimum_size().x <= 900.:
			break
		px -= 1
	picks.reset_size()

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

func add_tag(name: String) -> Label:
	var l := _label(Label.new(), 17, Color.WHITE, Color(.08, .13, .14, .74))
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
		spots.append([b, Vector3(p.x, 6., p.z)])

func enter(name: String) -> void:
	where.text = name
	where_t = 3.2

## Beside the angler, on whichever side has room.
func reel_at(r: Control, at: Vector2) -> void:
	if r.visible:
		var s := root.size
		r.position = Vector2(clampf(at.x + 120., 20., s.x - r.size.x - 20.), clampf(at.y - r.size.y * .62, 20., s.y - r.size.y - 40.))

func catch_card(name: String, cm: float, say: String, more: bool, new := true) -> void:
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
		for q in [[sign_font, 30, TEAL], [ui, 17, RED], [ui, 16, INK]]:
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
func face(who: String, k: String) -> void:
	k = {joy = "laugh", hooray = "laugh", clap = "laugh", sleepy = "sad"}.get(k, k)
	var at := "res://people/portrait-%s-%s.webp" % [who, k]
	if k == "" or not ResourceLoader.exists(at):
		at = "res://people/portrait-%s.webp" % who
	if at != shown:
		shown = at
		pic.texture = load(at)
