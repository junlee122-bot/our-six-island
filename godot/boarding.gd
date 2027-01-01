class_name Boarding extends Control
## Before the first boat: how would you like to look? Go just as you are, with one press, or try things on. Nothing is yours, nothing is written and nobody
## else sees any of it until you set off; and all of it can be changed on the island. Once for each friend (purse: first).
var main: Node3D
var title: Title
var page := "" # card, edit
var tab := "set"
var down := {} # how far each page is scrolled
var more := false # all the colours
var draft := {} # slot -> what is being tried on
var t := 0.
var card := PanelContainer.new()
var edit := PanelContainer.new()
var drag := false
const TABS := {set = "한 벌", hair = "머리", dye = "머리색", top = "윗옷", bottom = "아래옷", shoes = "신발", glasses = "안경"}
const HUES := ["ink", "chestnut", "copper", "cream", "ash", "night"]
var quay: Quay # where they stand meanwhile
var veil := ColorRect.new()
var split: Control # where the ticket is torn: on the page that is open
var stamp := 0. # how far the stamp has come down
var low := 0.

func _init(o: Title) -> void:
	title = o
	main = o.main
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	veil.set_anchors_preset(PRESET_FULL_RECT)
	veil.color = Color(.93, .97, .97, 0.)
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(veil)
	for p in [card, edit]:
		var st := StyleBoxEmpty.new()
		for q in [SIDE_LEFT, SIDE_RIGHT]:
			st.set_content_margin(q, 40)
		st.set_content_margin(SIDE_TOP, 0)
		st.set_content_margin(SIDE_BOTTOM, 28)
		p.add_theme_stylebox_override("panel", st)
		p.draw.connect(_ticket.bind(p))
		_lay(p)
		p.mouse_filter = MOUSE_FILTER_STOP
		add_child(p)
func _lay(p: Control) -> void:
	p.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
	p.grow_horizontal = GROW_DIRECTION_BEGIN
	p.grow_vertical = GROW_DIRECTION_BOTH
	p.offset_right = -64
	p.offset_left = -64
func due() -> bool:
	return main.story.arrival.due() and main.purse.mine().get("first", "") == "" and (main.kept() or main.has_meta("boarding"))
## The fourteen sets everybody has from the first day: {name: [ids]}.
static func sets() -> Dictionary:
	var o := {}
	var g := Figure.rail()
	for k in g:
		if g[k].get("set"):
			o.get_or_add(g[k].set, []).append(k)
	return o
func open(p: String) -> void:
	page = p
	t = 0.
	visible = p != ""
	card.visible = p == "card"
	edit.visible = p == "edit"
	if p == "":
		if quay:
			quay.queue_free()
			quay = null
			main.P.stride = 0.
		return
	if quay == null:
		if main.P.act == "sit" or main.P.fig.pose != "":
			main.stop()
			main.P.act = "idle"
			main.P.fig.pose = ""
			main.P.fig.sit_u = 0.
		main.go(Vector2(Quay.AT.x, Quay.AT.z))
		quay = Quay.new(main)
		main.add_child(quay)
		main.P.slip = Vector2.ZERO
		main.P.a = .16
		main.P.want = main.P.a
	stamp = 0.
	veil.color.a = 0.
	if p == "card":
		_lay(card)
		_card()
		main.put_on(main.me)
	elif p == "edit":
		_edit()
		main.put_on(worn())
func worn() -> Dictionary:
	return main.me.merged(draft, true)
func look(cam: Camera3D) -> void:
	if quay:
		quay.look(cam)
func step(dt: float) -> void: # before the figures are moved (main.tick)
	if not visible:
		return
	t += dt
	if quay == null:
		return
	quay.step(dt)
	if page == "leave":
		veil.color.a = quay.veil()
		var u := smoothstep(.55, 1.05, quay.t)
		card.position.y = low + 900. * u * u # the ticket has been taken
		stamp = clampf(quay.t / .16, 0., 1.)
		card.queue_redraw()
		if quay.over():
			title.sail()
func settle() -> void: # and after
	if visible and quay:
		quay.settle()
func input(e: InputEvent) -> void:
	if page == "leave":
		if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed() and not e.is_echo() and t > .6:
			quay.hurry()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		drag = e.pressed
	elif e is InputEventMouseMotion and drag:
		main.P.want += e.relative.x * .011
		main.P.a = main.P.want
	elif e is InputEventKey and e.pressed and not e.echo and t > .7: # not the last press of whatever came before
		if e.physical_keycode == KEY_ESCAPE:
			if page == "edit":
				open("card")
			else:
				title.open()
		elif page == "card" and e.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_E]:
			go({})

# ---- the first card
func _fill(p: PanelContainer) -> VBoxContainer:
	for q in p.get_children():
		p.remove_child(q)
		q.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	return v
func _say(v: Control, s: String, px: int, c: Color, sign_ := false) -> Label:
	var l: Label = main.hud._label(Label.new(), px, c, Color(0, 0, 0, 0), main.hud.sign_font if sign_ else null)
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return l
func _press(v: Control, s: String, act: Callable, strong := false, wide := 460.) -> Button: # a press left over from the page before does nothing here
	var b := title._button(s, func(): if t > .35: act.call(), strong, wide)
	v.add_child(b)
	return b
func _card() -> void:
	var v := _fill(card)
	_head(v, 440.)
	_say(v, "내 모습을 정해요", 44, Hud.INK_, true)
	_say(v, "%s, 배가 곧 떠나요.\n오늘은 어떤 차림으로 갈까요?" % main.NAMES[main.me.who], 23, Hud.INK_)
	_tear(v)
	_press(v, "이대로 출발할래요", go.bind({}), true, 440.)
	_press(v, "직접 꾸밀래요", open.bind("edit"), false, 440.)
	_say(v, "지금은 이대로 가도 좋아요.\n머리는 나중에 미용실에서, 옷은 옷장에서 바꿀 수 있어요.\n어느 쪽이든 시작 옷 열네 벌은 모두 받아요.", 17, Color("#7d7164"))
## The coloured end of the ticket, with what is printed on it.
func _head(v: VBoxContainer, wide: float) -> void:
	var h := Control.new()
	h.custom_minimum_size = Vector2(wide, 58)
	v.add_child(h)
	for q in [["모시모시 섬 가는 배", HORIZONTAL_ALIGNMENT_LEFT, 23], ["첫 배 · %s" % main.NAMES[main.me.who], HORIZONTAL_ALIGNMENT_RIGHT, 19]]:
		var l: Label = main.hud._label(Label.new(), q[2], Color("#fff8ea"), Color(0, 0, 0, 0))
		l.text = q[0]
		l.horizontal_alignment = q[1]
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 2)
		l.size = Vector2(wide, 48)
		h.add_child(l)
func _tear(v: VBoxContainer) -> void:
	split = Control.new()
	split.custom_minimum_size = Vector2(0, 14)
	v.add_child(split)
	split.item_rect_changed.connect((v.get_parent() as Control).queue_redraw)
## Paper with a coloured end, a bite out of either side where it is torn, and dots between the bites.
func _ticket(p: PanelContainer) -> void:
	var s := p.size
	var cut := s.y * .5
	if s.y < 120.: # not laid out yet
		return
	if is_instance_valid(split) and split.is_inside_tree() and p.is_ancestor_of(split):
		cut = split.global_position.y - p.global_position.y + split.size.y * .5
	cut = clampf(cut, 80., s.y - 60.)
	var pts := PackedVector2Array()
	var arc := func(c: Vector2, r: float, a: float, b: float) -> void:
		for i in 13:
			var w := lerpf(a, b, i / 12.)
			pts.append(c + Vector2(cos(w), sin(w)) * r)
	arc.call(Vector2(24, 24), 24., PI, PI * 1.5)
	arc.call(Vector2(s.x - 24, 24), 24., PI * 1.5, TAU)
	arc.call(Vector2(s.x, cut), 15., PI * 1.5, PI * .5)
	arc.call(Vector2(s.x - 24, s.y - 24), 24., 0., PI * .5)
	arc.call(Vector2(24, s.y - 24), 24., PI * .5, PI)
	arc.call(Vector2(0, cut), 15., PI * .5, -PI * .5)
	for i in 3:
		p.draw_set_transform(Vector2(0, 5 + i * 2))
		p.draw_colored_polygon(pts, Color(.1, .08, .12, .07))
	p.draw_set_transform(Vector2.ZERO)
	p.draw_colored_polygon(pts, Hud.CREAM)
	p.draw_polyline(pts + PackedVector2Array([pts[0]]), Hud.CREAM, 1.6, true)
	var top := PackedVector2Array(pts.slice(0, 26))
	top.append(Vector2(s.x, 52))
	top.append(Vector2(0, 52))
	p.draw_colored_polygon(top, Color("#2f7f80"))
	p.draw_line(Vector2(0, 56), Vector2(s.x, 56), Color("#e58b78"), 3.)
	var x := 30.
	while x < s.x - 26.:
		p.draw_circle(Vector2(x, cut), 2.4, Color("#d9c9a5"), true, -1., true)
		x += 12.
	if stamp > 0. and p == card: # 출항: it comes down large and stays, a little crooked
		var k := lerpf(1.7, 1., stamp)
		var red := Color(.78, .29, .2, .94 * stamp)
		p.draw_set_transform(Vector2(s.x * .74, cut - 62.), -.22, Vector2(k, k))
		p.draw_arc(Vector2.ZERO, 58., 0., TAU, 64, red, 6.5, true)
		p.draw_arc(Vector2.ZERO, 49., 0., TAU, 64, red, 2.4, true)
		p.draw_string(main.hud.sign_font, Vector2(-49, 15), "출항", HORIZONTAL_ALIGNMENT_CENTER, 98, 44, red)
		p.draw_set_transform(Vector2.ZERO)

# ---- trying things on
func _edit() -> void:
	var v := _fill(edit)
	v.add_theme_constant_override("separation", 10)
	_head(v, 586.)
	var row := HBoxContainer.new()
	v.add_child(row)
	var h := _say(row, "내 모습을 정해요", 36, Hud.INK_, true)
	h.size_flags_horizontal = SIZE_EXPAND_FILL
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_press(row, "돌아보기", func(): main.P.want += PI * .5, false, 130.)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	var all := TABS.keys().filter(func(k): return (k != "glasses" or "glasses" in Figure.kit.people[main.me.who].slots) and (not k in ["set", "top", "bottom", "shoes"] or sets()))
	if not tab in all:
		tab = all[0]
	for k in all:
		var b: Button = main.hud._btn(Button.new(), TABS[k], Hud.TEAL if k == tab else Color("#f0e6cb"), Color.WHITE if k == tab else Hud.INK_, 20)
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size = Vector2(78, 42)
		b.pressed.connect(func():
			tab = k
			_edit())
		tabs.add_child(b)
	var page_ := ScrollContainer.new()
	page_.custom_minimum_size = Vector2(600, 424)
	page_.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(page_)
	var on := Control.new()
	page_.add_child(on)
	_things(on)
	var was: int = down.get(tab, 0)
	page_.get_v_scroll_bar().value_changed.connect(func(y): down[page_.get_meta("tab")] = int(y))
	page_.set_meta("tab", tab)
	if was:
		page_.set_deferred("scroll_vertical", was)
	_tear(v)
	_press(v, "이 모습으로 출발", func(): go(draft), true, 586.)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 12)
	v.add_child(low)
	_press(low, "처음 모습 보기", func():
		draft = {}
		main.twirl(func(): main.put_on(worn()))
		_edit(), false, 190.)
	_press(low, "나중에 꾸밀래요", go.bind({}), false, 200.)
	_press(low, "뒤로", open.bind("card"), false, 172.)
	why = _say(v, "나중에 꾸며도 시작 옷은 모두 옷장에 들어 있어요.", 17, Color("#7d7164"))
var why: Label
func _things(p: Control) -> void:
	var who: String = main.me.who
	var l := [] # what it is called, its picture, what it puts on
	match tab:
		"set":
			l.append(["입고 온 옷", "top:" + who, {top = who, bottom = who, shoes = who}])
			for k in sets():
				var w := {}
				for id in sets()[k]:
					w[Figure.rail()[id].slot] = id
				l.append([k, "top:" + str(w.top), w])
		"hair":
			for id in [who] + Salon.STARTERS:
				l.append(["내 처음 머리" if id == who else Salon.cuts()[id].name, "cut:%s:%s" % [id, who], {hair = id}])
		"dye":
			for id in Salon.dyes(who) if more else [""] + Salon.ONLY.keys().filter(func(k): return Salon.allowed(who, k)) + HUES:
				l.append([Salon.DYES[id][0] if id else "처음 색", Salon.colour(who, id), {dye = id}])
			if not more:
				l.append(["색 더 보기", null, {}])
		"glasses":
			l = [["내 안경", "cut:%s:%s:on" % [who, who], {glasses = who}], ["안경 벗기", "cut:%s:%s" % [who, who], {glasses = "none"}]]
		_:
			l.append(["입고 온 것", tab + ":" + who, {tab: who}])
			for id in Figure.rail():
				if Figure.rail()[id].get("set") and Figure.rail()[id].slot == tab:
					l.append([Figure.rail()[id].name, tab + ":" + id, {tab: id}])
	var small := tab == "dye"
	var cols := 5 if small else 3 if l.size() > 2 else 2
	var w := (586. - (cols - 1) * 10.) / cols
	var rows := ceili(l.size() / float(cols))
	var h := minf((424. - (minf(rows, 2. if not small else 9.) - 1) * 10.) / minf(rows, 2. if not small else 9.), 142. if small else 207.)
	p.custom_minimum_size = Vector2(586, rows * (h + 10) - 10)
	var now := worn()
	for i in l.size():
		var q: Array = l[i]
		var on: bool = q[2] and q[2].keys().all(func(s): return now[s] == q[2][s])
		var b: Button = main.book._cell(p, Rect2((i % cols) * (w + 10), (i / cols) * (h + 10), w, h), on, func():
			if q[2].is_empty():
				more = true
			else:
				draft.merge(q[2], true)
				main.twirl(func(): main.put_on(q[2]))
			_edit())
		if q[1] is Color or q[1] == null:
			var disc := Panel.new()
			var r := minf(h - 52., 74.)
			disc.add_theme_stylebox_override("panel", main.book._style(q[1] if q[1] else Color("#f0e6cb"), int(r / 2.), Color("#fbf4e4"), 5))
			disc.position = Vector2((w - r) * .5, 12)
			disc.size = Vector2(r, r)
			disc.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(disc)
			if q[1] == null:
				main.book._words(b, "+", Rect2(0, 12 + r * .5 - 24, w, 44), 32, Hud.TEAL, true)
		elif tab == "set" and i: # laid out flat: the top, what goes under it, and the shoes
			main.book._pic(b, "bottom:" + str(q[2].bottom), Rect2(w * .47, h * .25, w * .5, h * .55))
			main.book._pic(b, "shoes:" + str(q[2].shoes), Rect2(w * .05, h * .54, w * .4, h * .28))
			main.book._pic(b, q[1], Rect2(w * .03, 4, w * .6, h * .54))
		else:
			main.book._pic(b, q[1], Rect2(8, 6, w - 16, h - 44))
		main.book._words(b, q[0], Rect2(2, h - 36, w - 4, 30), 17, Hud.INK_, true)

## Written down first, all of it at once; only then the boat. If it cannot be, nothing has changed and it can be tried again.
func go(what: Dictionary) -> void:
	if page == "leave": # on the way already
		return
	var m: Dictionary = main.purse.mine()
	var own: Array = m.own.duplicate()
	var me_: Dictionary = main.me.duplicate()
	for s in what:
		if not Salon.PRICE.has(s) or s == "hair" or Salon.allowed(main.me.who, what[s]):
			if not main.purse.has(s, what[s]):
				m.own.append(s + ":" + what[s])
			main.me[s] = what[s]
	var been: bool = main.purse.been
	main.purse.been = true
	m.first = "done" if Salon.PRICE.keys().any(func(s): return main.me[s] != me_[s]) else "plain"
	if not main.keep():
		m.own = own
		m.first = ""
		main.purse.been = been
		main.me = me_
		if page == "card":
			open("edit")
		why.text = "아직 적어 두지 못했어요. 저장 공간을 확인하고 다시 눌러 주세요."
		why.add_theme_color_override("font_color", Color("#b8502a"))
		return
	main.put_on(main.me)
	leave()
## The ticket is stamped and taken; along the jetty and over the water (quay.gd). Any key: on to the next picture.
func leave() -> void:
	page = "leave"
	t = 0.
	edit.visible = false
	card.visible = true
	_card()
	for b in card.find_children("*", "Button", true, false):
		b.mouse_filter = MOUSE_FILTER_IGNORE
		b.focus_mode = FOCUS_NONE
	low = card.position.y
	quay.leave()
