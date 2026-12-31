class_name Boarding extends Control
## Before the first boat: how would you like to look? Go just as you are, with one press, or try things on. Nothing is yours, nothing is written and nobody
## else sees any of it until you set off; and all of it can be changed on the island. Once for each friend (purse: first).
var main: Node3D
var title: Title
var page := "" # card, edit
var tab := "set"
var more := false # all the colours
var draft := {} # slot -> what is being tried on
var t := 0.
var card := PanelContainer.new()
var edit := PanelContainer.new()
var drag := false
const TABS := {set = "한 벌", hair = "머리", dye = "머리색", top = "윗옷", bottom = "아래옷", shoes = "신발", glasses = "안경"}
const HUES := ["ink", "chestnut", "copper", "cream", "ash", "night"]
const AT := Vector2(-124., 63.) # the bench of the first screen; they stand on the land side of it, nothing between them and us
static func spot() -> Vector2:
	var f := Vector2(sin(LOOK), cos(LOOK))
	return AT + f * 1.4 - Vector2(f.y, -f.x) * .1

func _init(o: Title) -> void:
	title = o
	main = o.main
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	for p in [card, edit]:
		p.add_theme_stylebox_override("panel", Hud.flat(Hud.CREAM, 28, Vector2(40, 32)))
		p.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
		p.grow_horizontal = GROW_DIRECTION_BEGIN
		p.grow_vertical = GROW_DIRECTION_BOTH
		p.offset_right = -64
		p.offset_left = -64
		p.mouse_filter = MOUSE_FILTER_STOP
		add_child(p)
func due() -> bool:
	return main.story.arrival.due() and main.purse.mine().get("first", "") == "" and (main.kept() or main.has_meta("boarding"))
## The four sets everybody has from the first day: {name: [ids]}.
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
		return
	if main.P.act == "sit" or not main.P.fig.pose == "":
		main.stop()
		main.P.act = "idle"
		main.P.fig.pose = ""
		main.P.fig.sit_u = 0.
	main.go(spot())
	main.P.slip = Vector2.ZERO
	main.P.goal = null
	main.P.a = LOOK + .12
	main.P.want = main.P.a
	if p == "card":
		_card()
		main.put_on(main.me)
	else:
		_edit()
		main.put_on(worn())
func worn() -> Dictionary:
	return main.me.merged(draft, true)
const LOOK := 2.12
## From the land side, the sea behind them, the whole of them from head to foot.
func look(cam: Camera3D) -> void:
	var f := Vector2(sin(LOOK), cos(LOOK))
	var at := spot()
	var y := Place.walk_y(at.x, at.y)
	var side := Vector3(f.y, 0, -f.x)
	var s := minf(1., main.get_viewport().get_visible_rect().size.aspect() / 1.7)
	var eye := Vector3(at.x, y + 1.12, at.y) + Vector3(f.x, 0, f.y) * 3.3 + side * .78 * s
	cam.fov = 40.
	cam.look_at_from_position(eye, eye - Vector3(f.x, .075, f.y))
	main.sky.cam_attr.dof_blur_far_enabled = false
	main.sky.cam_attr.dof_blur_near_enabled = false
func _process(dt: float) -> void:
	if visible:
		t += dt
func input(e: InputEvent) -> void:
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
	_say(v, "내 모습을 정해요", 46, Hud.INK_, true)
	_say(v, "%s, 배가 곧 도착해요.\n오늘은 어떤 차림으로 갈까요?" % main.NAMES[main.me.who], 24, Hud.INK_)
	_press(v, "이대로 출발할래요", go.bind({}), true)
	_press(v, "직접 꾸밀래요", open.bind("edit"))
	_say(v, "지금은 이대로 가도 좋아요.\n머리는 나중에 미용실에서, 옷은 옷장에서 바꿀 수 있어요." + ("\n어느 쪽이든 시작 옷 네 벌은 모두 받아요." if sets() else ""), 19, Color("#7d7164"))

# ---- trying things on
func _edit() -> void:
	var v := _fill(edit)
	v.add_theme_constant_override("separation", 12)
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
	var page_ := Control.new()
	page_.custom_minimum_size = Vector2(586, 452)
	v.add_child(page_)
	_things(page_)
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
	var h := minf((452. - (rows - 1) * 10.) / rows, 142. if small else 221.)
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
		else:
			main.book._pic(b, q[1], Rect2(8, 6, w - 16, h - 44))
		main.book._words(b, q[0], Rect2(2, h - 36, w - 4, 30), 17, Hud.INK_, true)

## Written down first, all of it at once; only then the boat. If it cannot be, nothing has changed and it can be tried again.
func go(what: Dictionary) -> void:
	var m: Dictionary = main.purse.mine()
	var own: Array = m.own.duplicate()
	var me_: Dictionary = main.me.duplicate()
	for s in what:
		if not Salon.PRICE.has(s) or s == "hair" or Salon.allowed(main.me.who, what[s]):
			if not main.purse.has(s, what[s]):
				m.own.append(s + ":" + what[s])
			main.me[s] = what[s]
	m.first = "done" if Salon.PRICE.keys().any(func(s): return main.me[s] != me_[s]) else "plain"
	if not main.keep():
		m.own = own
		m.first = ""
		main.me = me_
		if page == "card":
			open("edit")
		why.text = "아직 적어 두지 못했어요. 저장 공간을 확인하고 다시 눌러 주세요."
		why.add_theme_color_override("font_color", Color("#b8502a"))
		return
	main.put_on(main.me)
	open("")
	title.enter()
