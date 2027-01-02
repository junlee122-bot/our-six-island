class_name Title extends Control
## The first screen. A mark on cream, the island at the hour it is with you on the bench by the sea, one key, a short list, and you wake up at home.
var main: Node3D
var step := "" # mark, press, list, who, set; trouble: the book cannot be read; code, asking, far, old: at the island's door
var t := 0.
var sheet := ColorRect.new()
var mark := Control.new()
var name_ := Control.new()
var fill := Control.new() # the letters' faces, light above and warm below
var petal: StandardMaterial3D
var extra := Node3D.new() # a cherry tree by the bench and its petals; only here
var press := Label.new()
var list := VBoxContainer.new()
var who := Control.new()
var setting := PanelContainer.new()
var new_here := true
var boarding: Boarding

func setup(m: Node3D) -> void:
	main = m
	visible = false
	z_index = 30
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	gui_input.connect(func(e): input(e))
	var shade := TextureRect.new() # the words stand out against any sky
	var g := Gradient.new()
	g.set_color(0, Color(.1, .07, .12, .1))
	g.set_color(1, Color(.1, .07, .12, 0.))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	shade.custom_minimum_size.y = 460
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	name_.set_anchors_preset(PRESET_FULL_RECT)
	name_.mouse_filter = MOUSE_FILTER_IGNORE
	name_.draw.connect(_name)
	add_child(name_)
	fill.set_anchors_preset(PRESET_FULL_RECT)
	fill.mouse_filter = MOUSE_FILTER_IGNORE
	fill.draw.connect(func(): _letters(func(f, ch, px, _k): fill.draw_string(f, Vector2.ZERO, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE), fill))
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform float px = 150.; varying float y; void vertex() { y = clamp(-VERTEX.y / px, 0., 1.); } void fragment() { COLOR.rgb = mix(vec3(1., .80, .56), vec3(1., .985, .93), smoothstep(.02, .52, y)); }"
	fill.material = ShaderMaterial.new()
	fill.material.shader = sh
	name_.add_child(fill)
	_scenery()
	main.hud._label(press, 30, Color.WHITE, Color(0, 0, 0, 0))
	press.text = "아무 키나 눌러 섬으로"
	press.add_theme_color_override("font_outline_color", Color("#27696f"))
	press.add_theme_constant_override("outline_size", 12)
	_low(press, -150, SIDE)
	list.add_theme_constant_override("separation", 14)
	_low(list, -64, SIDE)
	_who()
	setting.add_theme_stylebox_override("panel", Hud.flat(Hud.CREAM, 26, Vector2(38, 30)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	setting.add_child(v)
	main.hud.fill_settings(v, false)
	if main.kept():
		v.add_child(_button("지난 기록 보기", func(): go("past")))
	v.add_child(_button("돌아가기", func(): go("list")))
	var made: Label = main.hud._label(Label.new(), 17, Color("#a39480"), Color(0, 0, 0, 0)) # so that a friend can say which one they have
	made.text = "판 %s%s%s" % [Renew.shown() + "  " if Renew.shown() else "", main.net.build, {"test": " · 시험 섬"}.get(main.net.stage, "")]
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(made)
	_low(setting, -56)
	trouble.add_theme_stylebox_override("panel", Hud.flat(Hud.CREAM, 26, Vector2(42, 32)))
	_low(trouble, -56)
	boarding = Boarding.new(self)
	add_child(boarding)
	sheet.color = Color("#fbf4e4")
	sheet.set_anchors_preset(PRESET_FULL_RECT)
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sheet)
	mark.set_anchors_preset(PRESET_FULL_RECT)
	mark.mouse_filter = MOUSE_FILTER_IGNORE
	mark.draw.connect(_mark)
	add_child(mark)
	if main.kept():
		open.call_deferred(true)

const SIDE := .635 # the words keep to the right of the bench
func _low(c: Control, y: float, x := .5) -> void:
	c.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	c.anchor_left = x
	c.anchor_right = x
	c.grow_horizontal = GROW_DIRECTION_BOTH
	c.grow_vertical = GROW_DIRECTION_BEGIN
	c.offset_bottom = y
	c.offset_top = y
	c.visible = false
	add_child(c)
func _button(s: String, act: Callable, strong := false, wide := 380.) -> Button:
	var b: Button = main.hud._btn(Button.new(), s, Hud.TEAL if strong else Hud.CREAM, Color.WHITE if strong else Hud.INK_, 30)
	b.add_theme_font_size_override("font_size", 25 if strong else 21)
	b.custom_minimum_size = Vector2(wide, 66 if strong else 54)
	for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var st := Hud.flat((Color("#1f5c57") if k == "normal" else Color("#2b746c")) if strong else Color(.985, .957, .894, .94) if k == "normal" else Color("#fffdf6"), 33 if strong else 27, Vector2(24, 8))
		st.shadow_color = Color(.12, .07, .1, .22)
		st.shadow_size = 7
		st.shadow_offset = Vector2(0, 4)
		st.set_border_width_all(3 if strong else 0)
		st.border_color = Color("#fff4dc")
		b.add_theme_stylebox_override(k, st)
	b.pressed.connect(act)
	b.draw.connect(func(): # a blossom at either end of the one you want, or of the one you are over
		if strong or b.is_hovered():
			for x in [30., b.size.x - 30.]:
				_blossom(b, Vector2(x, b.size.y * .5), 9.))
	return b

## The island's cherry, placed to frame the page, and petals on the evening wind.
func _scenery() -> void:
	main.isle.root.add_child(extra)
	extra.visible = false
	var a := 2.12
	var left := Vector2(-cos(a), sin(a))
	var far := Vector2(-sin(a), -cos(a))
	var seen := []
	for n in main.isle.root.get_children():
		if n is MultiMeshInstance3D and n.get_meta("n", "") == "cherry" and not n.get_meta("k") in seen:
			seen.append(n.get_meta("k"))
			for q in [[left * 3.5 + far * .9, 1.02, 1.4], [left * 5.2 + far * 5., .8, 4.]]:
				var m := MeshInstance3D.new()
				m.mesh = n.multimesh.mesh
				m.set_meta("k", n.get_meta("k"))
				m.set_meta("n", "cherry")
				main.isle.dress(m)
				var at := Vector2(-124., 63.) + Vector2(q[0])
				m.position = Vector3(at.x, Place.walk_y(at.x, at.y) - .04, at.y)
				m.rotation.y = q[2]
				m.scale = Vector3.ONE * float(q[1])
				extra.add_child(m)
	var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var v := Vector2(x - 15.5, y - 15.5) / 15.5
			var d := Vector2(v.x / (.62 - .2 * v.y), v.y).length() + (.34 * maxf(0., 1. - absf(v.x) * 7.) if v.y > .55 else 0.)
			im.set_pixel(x, y, Color(1, 1, 1, clampf((1. - d) * 9., 0., 1.)))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(im)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # lit through, never a dark speck against the sun
	petal = mat
	var leaf := QuadMesh.new()
	leaf.size = Vector2(.075, .095)
	leaf.material = mat
	var fall := CPUParticles3D.new()
	fall.mesh = leaf
	fall.amount = 70
	fall.lifetime = 9.
	fall.preprocess = 9.
	fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(4.2, .8, 4.2)
	fall.direction = Vector3(-left.x, -.3, -left.y)
	fall.spread = 30.
	fall.gravity = Vector3(-left.x * .03, -.05, -left.y * .03)
	fall.initial_velocity_min = .3
	fall.initial_velocity_max = .75
	fall.particle_flag_rotate_y = true
	fall.angle_max = 360.
	fall.angular_velocity_min = -70.
	fall.angular_velocity_max = 70.
	fall.scale_amount_min = .7
	fall.scale_amount_max = 1.25
	fall.color = Color("#fbc6cf")
	var o := Vector2(-124., 63.) + left * 2.6 - far * 1.4
	fall.position = Vector3(o.x, Place.walk_y(-124., 63.) + 3.6, o.y)
	extra.add_child(fall)
	visibility_changed.connect(func(): extra.visible = visible)

## By the clock on the wall.
static func hour() -> String:
	var h: int = Time.get_datetime_dict_from_system().hour
	return "night" if h < 6 or h >= 20 else "dusk" if h >= 17 else "day"
func open(first := false) -> void:
	main.net.leave() # on the first page you are not on the island
	main.stop()
	if main.shop.inside():
		main.go(Vector2(1., 5.4))
	main.c.wide = false
	main.hud.note("", "")
	for b in main.hud.bars:
		b.visible = false
	if first:
		main.choose(hour(), "clear", true)
		main.net.step(0.)
	var b: Array = main.isle.info.marks.bench.filter(func(q): return absf(q[0] + 124.) < .5)[0]
	var fwd := Vector2(sin(b[3]), cos(b[3]))
	main.go(Vector2(b[0], b[2]) + fwd * .9)
	main.bench = b
	main.P.act = "sit"
	main.P.fig.pose = "chair"
	main.P.fig.seat = .48
	main.P.fig.sit_u = 1.
	main.P.want = b[3]
	main.P.a = b[3]
	main.P.p = Vector2(b[0], b[2]) + fwd * .06
	main.P.slip = Vector2.ZERO
	visible = true
	go("mark" if first else "list")
func go(s: String) -> void:
	if main.purse.shut and s in ["press", "list"]:
		s = "trouble"
	if main.kept():
		new_here = not main.purse.been
	step = s
	t = 0.
	press.visible = s == "press"
	setting.visible = s == "set"
	who.visible = s in ["who", "sure"]
	who.get_child(0).get_child(0).visible = s == "who"
	sure.visible = s == "sure"
	list.visible = s == "list"
	name_.visible = s != "look" # the page is about somebody else
	boarding.open("card" if s == "look" else "")
	if s == "newer": # the page was written by a newer game than this
		s = "old"
		step = s
	trouble.visible = s in ["trouble", "code", "far", "old", "asking", "two", "past", "loose"]
	if s == "trouble":
		_trouble()
	elif trouble.visible:
		_door(s)
	if s == "list":
		for q in list.get_children():
			list.remove_child(q)
			q.queue_free()
		if main.net.astray:
			list.add_child(_note("이 판에는 섬 주소가 빠져 있어요. 보내 준 친구에게 새 파일을 받아 주세요."))
		elif main.net.url:
			list.add_child(_button("%s, 섬으로" % main.NAMES[main.me.who], _knock, true) if main.net.key else _button("초대 코드로 들어가기", func(): go("code"), true))
		elif new_here:
			list.add_child(_button("섬으로 들어가기", func(): go("who"), true))
		else:
			list.add_child(_button("%s, 이어하기" % main.NAMES[main.me.who], enter, true))
		var two := HBoxContainer.new()
		two.add_theme_constant_override("separation", 14)
		two.add_child(_button("설정", func(): go("set"), false, 183.))
		two.add_child(_button("끝내기", main.bye, false, 183.))
		list.add_child(two)
		if main.net.newest and main.net.newest != main.net.build and main.renew.p == null:
			list.add_child(_note("새 판이 나왔어요. 받아 두면 다음부터 새 모습이에요."))
	name_.queue_redraw()
	fill.queue_redraw()
func _note(s: String) -> Label:
	var l: Label = main.hud._label(Label.new(), 19, Color.WHITE, Color(.05, .16, .18, .6))
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
func input(e: InputEvent) -> void:
	if step == "look":
		boarding.input(e)
	var hit: bool = (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed() and not e.is_echo()
	if not hit:
		return
	if step == "look":
		return
	if step == "mark":
		t = maxf(t, 1.9)
	elif step == "press":
		go("list")
	elif e is InputEventKey and e.physical_keycode == KEY_ESCAPE and step in ["who", "set", "sure", "code", "far", "two", "past"]:
		go("who" if step == "sure" else "list")
	elif e is InputEventKey and e.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_E] and step == "list":
		if main.net.astray: # made for an island whose address is missing: the keys open nothing the buttons do not
			pass
		elif main.net.url:
			if main.net.key:
				_knock()
			else:
				go("code")
		elif new_here:
			go("who")
		else:
			enter()
	elif step == "out":
		pass

## Your island could not be read. Nothing has been written, and nothing will be until you say what to do.
var trouble := PanelContainer.new()
## At the island's door, once there is a server: the letter with your name on it, or why it does not open now.
var why := ""
var code := LineEdit.new()
func nobody() -> bool: # the bench stays empty until it is known who comes
	return visible and main.net.url != "" and main.net.key == "" and not main.known and not main.purse.been
func _door(s: String) -> void:
	var v := _sheet()
	match s:
		"code":
			_line(v, "초대 코드를 넣어 주세요", 34, Hud.INK_, main.hud.sign_font)
			_line(v, why if why else "코드에는 이름이 적혀 있어요. 한 번만 넣으면 이 컴퓨터가 기억해요.", 20, Color("#b8502a") if why else Color("#7d7164"))
			why = ""
			code = LineEdit.new()
			code.placeholder_text = "ABCD-EFGH-JKMN"
			code.max_length = 20
			code.alignment = HORIZONTAL_ALIGNMENT_CENTER
			code.custom_minimum_size = Vector2(440, 64)
			code.add_theme_font_override("font", main.hud.ui)
			code.add_theme_font_size_override("font_size", 30)
			code.add_theme_color_override("font_color", Hud.INK_)
			code.add_theme_color_override("caret_color", Hud.TEAL)
			code.add_theme_color_override("font_placeholder_color", Color("#c9bda3"))
			for k in ["normal", "focus"]:
				var st := Hud.flat(Color("#fffdf6"), 18, Vector2(20, 10))
				st.set_border_width_all(3)
				st.border_color = Color("#d8cba9") if k == "normal" else Hud.TEAL
				code.add_theme_stylebox_override(k, st)
			code.text_submitted.connect(func(_s): _enter_code())
			code.gui_input.connect(func(e):
				if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
					code.accept_event()
					go("list"))
			v.add_child(code)
			v.add_child(_button("들어가기", _enter_code, true, 440.))
			v.add_child(_row([_button("돌아가기", func(): go("list"), false, 200.)]))
			if code.is_inside_tree():
				(func(): if code.is_inside_tree(): code.grab_focus()).call_deferred() # another page may have come by then
		"loose":
			_line(v, "이 기기에 초대 정보를 저장하지 못했어요", 34, Hud.INK_, main.hud.sign_font)
			_line(v, why if why else "초대 코드는 한 번만 쓸 수 있어요. 저장하지 못한 채 끄면 다음에 새 초대 코드를 받아야 할 수도 있어요.", 20, Color("#b8502a") if why else Color("#7d7164"))
			_line(v, "저장 공간이 남아 있는지, 다른 프로그램이 게임 폴더를 막고 있지 않은지 봐 주세요.", 20, Color("#7d7164"))
			why = ""
			v.add_child(_button("다시 저장해 보기", func():
				if main.net.again():
					_go_on()
				else:
					why = "아직 저장되지 않았어요."
					go("loose"), true, 440.))
			v.add_child(_row([_button("그래도 끝내기" if closing else "저장 없이 들어가기", _go_on, false, 320.)]))
		"asking":
			_line(v, "섬에 묻고 있어요…", 34, Hud.INK_, main.hud.sign_font)
		"far":
			_line(v, {elsewhere = "다른 컴퓨터에서 들어왔어요", stuck = "기록을 옮겨 적지 못했어요", turned = "기록을 지난 날로 되돌렸어요"}.get(cause, "섬에 닿지 못했어요"), 34, Hud.INK_, main.hud.sign_font)
			cause = ""
			_line(v, why if why else "인터넷을 확인하고 다시 해 주세요. 혼자 걷는 동안에는 친구들이 보이지 않아요.", 20, Color("#7d7164"))
			why = ""
			v.add_child(_button("다시 해 보기", _knock, true, 440.))
			v.add_child(_row(([_button("혼자 걷기", enter, false, 200.)] if main.known or main.purse.been else []) + [_button("돌아가기", func(): go("list"), false, 200.)]))
		"two":
			_line(v, "이 기기와 섬에 다른 기록이 있어요", 34, Hud.INK_, main.hud.sign_font)
			_line(v, why if why else "두 기록을 살펴보고 골라 주세요. 고르지 않은 것도 지우지 않고 따로 남겨 둬요.", 20, Color("#b8502a") if why else Color("#7d7164"))
			why = ""
			var there: Dictionary = main.net.page.theirs
			v.add_child(_button("섬에 있는 기록\n%s" % _tell(there.page.mine, there.at / 1000.), func(): _choose(true), false, 640.))
			v.add_child(_button("이 기기에 있는 기록\n%s" % _tell(main.purse.mine(), FileAccess.get_modified_time(main.book_at())), func(): _choose(false), false, 640.))
			var back := _button("돌아가기", func(): go("list"), true, 240.)
			v.add_child(_row([back]))
			back.focus_mode = Control.FOCUS_ALL
			if back.is_inside_tree():
				back.grab_focus()
		"past":
			_line(v, "지난 기록", 34, Hud.INK_, main.hud.sign_font)
			var l: Array = Shelf.days(main.book_at(), Purse.sound).slice(0, 7)
			_line(v, "켠 날마다 하나씩 남겨요. 되돌려도 지금 기록은 따로 남아요." if l else "아직 남은 기록이 없어요. 켠 날마다 하나씩 남겨요.", 20, Color("#7d7164"))
			for q in l:
				var d: PackedStringArray = q.day.split("-")
				v.add_child(_button("%d월 %d일 처음 켰을 때   %s" % [int(d[1]), int(d[2]), _tell(q.page.all.get(main.me.who, {}), 0.)], func(): main.to_day(q.path); go("list"), false, 560.))
			v.add_child(_row([_button("돌아가기", func(): go("list"), false, 200.)]))
		"old":
			_line(v, "게임이 조금 오래됐어요", 34, Hud.INK_, main.hud.sign_font)
			_line(v, why if why else "새 판이면 다시 들어올 수 있어요. 기록은 그대로 남아 있어요.", 20, Color("#7d7164"))
			why = ""
			if main.renew.p and not main.renew.whole:
				v.add_child(_button("새 판 받아서 열기", main.renew.anew, true, 440.)) # the first screen fetches it
			elif main.renew.whole:
				_line(v, "이번에는 새 설치 파일이 필요해요. 보내 준 링크에서 한 번만 받아 주세요.", 20, Color("#7d7164"))
			v.add_child(_row([_button("돌아가기", func(): go("list"), false, 200.), _button("끝내기", main.bye, false, 200.)]))
var cause := ""
## 12,300범 · 집 2번째 크기 · 3월 4일 21시 05분
func _tell(m: Dictionary, at: float) -> String:
	var s := "%s범" % Purse.num(int(m.get("beom", 0)))
	var l := int(m.get("bag", []).size())
	if l:
		s += " · 가방 %d칸" % l
	if at > 0.:
		var d := Time.get_datetime_dict_from_unix_time(int(at) + Time.get_time_zone_from_system().bias * 60)
		s += " · %d월 %d일 %d시 %02d분" % [d.month, d.day, d.hour, d.minute]
	return s
func _choose(island: bool) -> void:
	if not main.net.page.choose(island):
		why = STUCK
		go("two")
		return
	if main.net.key and main.net.url: # somebody may have written there while you were looking: once more, and if so you are asked anew
		go("asking")
		_welcome()
	else:
		enter()
const STUCK := "이 컴퓨터에 옮겨 적지 못했어요. 두 기록 모두 그대로예요. 저장 공간을 확인하고 다시 골라 주세요."
func _enter_code() -> void:
	var s := code.text
	if s.strip_edges() == "" or step != "code":
		return
	go("asking")
	main.net.join(s, func(r, wait):
		if step != "asking":
			return
		if r == "ok":
			if main.net.loose:
				loose(false)
			else:
				_welcome()
			return
		why = {no = "맞지 않는 코드예요. 이미 쓴 코드일 수도 있어요.", wait = "여러 번 틀렸어요. %d분 뒤에 다시 해 주세요." % maxi(1, wait), far = "섬에 닿지 못했어요. 인터넷을 확인해 주세요."}.get(r, "")
		if r == "old":
			why = "초대 코드는 아직 쓰지 않았어요. 새 판에서 그대로 넣으면 돼요."
		go("old" if r == "old" else "code"))
## The key from the letter could not be written down. Said at once, and once more before the game shuts.
var closing := false
func loose(shutting: bool) -> void:
	closing = shutting
	if not visible:
		open()
	go("loose")
func _go_on() -> void:
	if closing:
		main.bye()
	else:
		go("asking")
		_welcome()
func _knock() -> void:
	go("asking")
	main.net.knock(func(r):
		if step != "asking":
			return
		if r == "ok":
			_welcome()
		else:
			if r == "code":
				why = "이 컴퓨터의 열쇠가 바뀌었어요. 새 초대 코드를 받아 주세요."
			go(r))
## The server has said who this is.
func _welcome() -> void:
	main.become(main.net.who)
	main.net.page.meet(func(r):
		if step != "asking":
			return
		if r == "far": # the door is open, but not the page: it is better not to play on over something unseen
			why = "섬에 있는 기록을 아직 읽지 못했어요. 잠시 뒤에 다시 해 주세요."
		if r == "code":
			main.net._forget()
			why = "이 컴퓨터의 열쇠가 바뀌었어요. 새 초대 코드를 받아 주세요."
		if r == "stuck":
			cause = r
			why = "이 컴퓨터의 저장 공간을 확인하고 다시 해 주세요. 섬의 기록도, 여기 기록도 그대로 있어요."
			go("far")
			return
		if r != "ok":
			go(r)
			return
		main.purse.been = true
		main.keep()
		enter())
func sent_back(r: String) -> void: # the line was cut from the other side
	open()
	cause = r
	why = {elsewhere = "그래서 여기는 자리를 비켰어요. 여기서 다시 하려면 아래를 눌러 주세요.", turned = "운영자가 되돌려 둔 기록이 기다리고 있어요. 다시 들어가면 그 기록으로 이어져요.", code = "이 컴퓨터의 열쇠가 바뀌었어요. 새 초대 코드를 받아 주세요."}.get(r, "")
	go("far" if r in ["elsewhere", "turned"] else r)
func _sheet() -> VBoxContainer:
	for q in trouble.get_children():
		trouble.remove_child(q)
		q.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	trouble.add_child(v)
	return v
func _line(v: VBoxContainer, s: String, px: int, c: Color, f: Font = null) -> void:
	var l: Label = main.hud._label(Label.new(), px, c, Color(0, 0, 0, 0), f)
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
func _row(l: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	for b in l:
		h.add_child(b)
	return h
func _trouble() -> void:
	for q in trouble.get_children():
		trouble.remove_child(q)
		q.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	trouble.add_child(v)
	var say := func(s: String, px: int, c: Color, f: Font = null) -> void:
		var l: Label = main.hud._label(Label.new(), px, c, Color(0, 0, 0, 0), f)
		l.text = s
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var newer: bool = main.purse.shut == "newer"
	var last := Shelf.before(main.book_at(), Purse.sound)
	say.call("더 새로운 게임에서 적은 기록이에요" if newer else "지난 기록을 읽지 못했어요", 34, Hud.INK_, main.hud.sign_font)
	say.call("기록은 그대로 두었어요. 게임을 새로 받으면 이어서 할 수 있어요." if newer else "걱정 마세요. 파일은 그대로 두었고, 아직 아무것도 새로 적지 않았어요.", 20, Color("#7d7164"))
	if newer:
		pass
	elif last.state == "ok":
		var z: int = Time.get_time_zone_from_system().bias * 60
		var d := Time.get_datetime_dict_from_unix_time(FileAccess.get_modified_time(main.book_at() + ".bak") + z)
		say.call("바로 전에 적은 기록이 남아 있어요. %d월 %d일 %d시 %02d분." % [d.month, d.day, d.hour, d.minute], 20, Color("#7d7164"))
		v.add_child(_button("바로 전 기록으로 이어하기", func(): main.turn_back(); go("list"), true, 460.))
	else:
		say.call("바로 전 기록은 찾지 못했어요. 처음부터 시작해도 읽지 못한 파일은 따로 남겨 둬요.", 20, Color("#7d7164"))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	h.add_child(_button("다시 읽기", func(): main.reread(); go("list"), newer, 200.))
	if not newer and last.state != "ok":
		h.add_child(_button("처음부터 시작하기", func(): main.start_over(); go("list"), false, 260.))
	h.add_child(_button("끝내기", main.bye, false, 200.))
	v.add_child(h)

## The first time only: who you are. This computer remembers, and there is no way to change it. Once there is a server the invitation says it instead.
var sure := VBoxContainer.new()
func _ask(w: String) -> void:
	main.become(w) # they are on the bench already
	for q in sure.get_children():
		sure.remove_child(q)
		q.queue_free()
	var l: Label = main.hud._label(Label.new(), 34, Hud.INK_, Color(0, 0, 0, 0), main.hud.sign_font)
	l.text = "%s, 맞나요?" % main.NAMES[w]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sure.add_child(l)
	var n: Label = main.hud._label(Label.new(), 20, Color("#7d7164"), Color(0, 0, 0, 0))
	n.text = "이 컴퓨터는 앞으로 늘 %s의 섬이에요. 나중에 바꿀 수 없어요." % main.NAMES[w]
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sure.add_child(n)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	h.add_child(_button("네, 저예요", enter, true, 300.))
	h.add_child(_button("다시 고르기", func(): go("who"), false, 220.))
	sure.add_child(h)
	go("sure")
func _who() -> void:
	who.set_anchors_preset(PRESET_FULL_RECT)
	who.mouse_filter = MOUSE_FILTER_IGNORE
	who.visible = false
	add_child(who)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Hud.flat(Hud.CREAM, 28, Vector2(34, 26)))
	p.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BEGIN
	p.offset_bottom = -44
	who.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	sure.add_theme_constant_override("separation", 18)
	p.add_child(sure)
	var q: Label = main.hud._label(Label.new(), 34, Hud.INK_, Color(0, 0, 0, 0), main.hud.sign_font)
	q.text = "누가 왔나요?"
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(q)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for w in main.FRIENDS:
		var b: Button = main.hud._btn(Button.new(), "", Color("#f0e6cb"), Hud.INK_, 18)
		b.custom_minimum_size = Vector2(124, 156)
		b.pressed.connect(func():
			_ask(w))
		var im := TextureRect.new()
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.position = Vector2(4, 4)
		im.size = Vector2(116, 112)
		im.mouse_filter = MOUSE_FILTER_IGNORE
		im.set_meta("key", "cut:%s:%s:on" % [w, w])
		b.add_child(im)
		var l: Label = main.hud._label(Label.new(), 21, Hud.INK_, Color(0, 0, 0, 0))
		l.text = main.NAMES[w]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 118)
		l.size = Vector2(124, 30)
		b.add_child(l)
		h.add_child(b)
	visibility_changed.connect(func(): # drawn while the first page is looked at
		if visible:
			for b in h.get_children():
				b.get_child(0).texture = main.book.studio.icon(b.get_child(0).get_meta("key")))

## Home, in bed; and up.
func enter() -> void:
	if step == "out" or main.net.astray:
		return
	if boarding.due():
		boarding.draft = {}
		go("look")
		return
	go("out")
	main.purse.been = true
	main.keep()
	new_here = false
## From the landing: the crossing has been seen already, and the arrival takes it up where it is.
func sail() -> void:
	new_here = false
	main.purse.been = true
	boarding.open("")
	wake(true)
func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	petal.albedo_color = {day = Color(1.05, 1., 1.), dusk = Color(1.08, .8, .8), night = Color(.5, .52, .8)}.get(main.sky.time, Color.WHITE)
	press.modulate.a = .55 + .45 * sin(t * 2.4)
	match step:
		"mark":
			sheet.color.a = 1. - smoothstep(2.1, 3.2, t)
			mark.modulate.a = smoothstep(.15, .7, t) * (1. - smoothstep(1.7, 2.2, t))
			name_.modulate.a = smoothstep(2.6, 3.6, t)
			if t > 3.6:
				go("press")
		"out":
			sheet.color.a = smoothstep(0., .6, t)
			if t > .7:
				wake()
		_:
			sheet.color.a = 0.
			mark.modulate.a = 0.
			name_.modulate.a = 1.
## The day went on without you: nobody sets out only now because you have opened your eyes. The island's own sky first, for where everybody is goes by it.
func settle() -> void:
	if main.net.url:
		var l := Net.sky(main.net.now())
		main.sky.aim = Net.light(main.net.now())
		main.choose(l[0], l[1], true)
	main.shop.hours(true)
func wake(sailing := false) -> void:
	visible = false
	step = ""
	sheet.color.a = 0.
	main.begin()
	settle()
	if main.story.arrival.due() and main.kept():
		main.story.arrival.begin()
		if not sailing: # out of the dark, unless the boat is before your eyes already
			main.shop.going = {t = Shop.DARK + .12, to = Arrival.DOCK, a = PI, went = true}
	else:
		home()
## In your own bed, as every day but the first.
func home() -> void:
	main.stop()
	main.P.act = "idle"
	main.P.fig.bed = 0.
	var id: String = main.homes.my_home()
	main.shop.lay_floor(id)
	main.go(main.shop.mats[id])
	main.shop.step(0.)
	for b in main.hud.bars:
		b.visible = true
	main.c.yaw = 0.
	main.c.pitch = .36
	main.shop.going = {t = Shop.DARK + .12, to = main.shop.mats[id], a = 0., went = true} # the cream lifts
	main.net.walk()
	if not main.nap.morning():
		main.toast("%s, 어서 와요" % main.NAMES[main.me.who])

# ---- what is drawn
## A crescent of island with one light on it.
func _mark() -> void:
	var c := size * .5 - Vector2(0, 40)
	mark.draw_circle(c, 74., Color("#27696f"), true, -1., true)
	mark.draw_circle(c + Vector2(24, -20), 62., Color("#fbf4e4"), true, -1., true)
	mark.draw_circle(c + Vector2(26, -14), 9., Color("#e2703a"), true, -1., true)
	var f: Font = main.hud.sign_font
	var s := "모시모시 섬"
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	mark.draw_string(f, c + Vector2(-w * .5, 142), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("#3a322b"))
static func _blossom(on: CanvasItem, at: Vector2, r: float, turn := 0., c := Color("#f7aebb"), eye := Color("#ffd77a")) -> void:
	for i in 5:
		on.draw_circle(at + Vector2.from_angle(turn + i * TAU / 5. - PI * .5) * r * .72, r * .56, c, true, -1., true)
	on.draw_circle(at, r * .4, eye, true, -1., true)
## Each letter stands by itself, a little up or down, a little to one side.
const DANCE := [[-5., 0.], [3.5, -9.], [-2., -13.], [4., -7.], [-3.5, 3.], [6., -8.]] # the long foot of the third stays off the ribbon
func _letters(ink: Callable, on: Control) -> Dictionary:
	var f: Font = main.hud.sign_font
	var k := minf(size.x / 1600., size.y / 900.)
	var small := step in ["who", "set", "sure", "trouble", "code", "far", "old", "asking", "loose"]
	var px := int((112 if small else 176) * k)
	fill.material.set_shader_parameter("px", float(px))
	var word := "범타듀밸리2"
	var gap := px * -.015
	var w := -gap
	for ch in word:
		w += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + gap
	var x := size.x * (.5 if small else SIDE) - w * .5
	var y := (150. if small else 262.) * k
	var left := x
	for i in word.length():
		var cw := f.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var turn := deg_to_rad(DANCE[i][0])
		var mid := Vector2(x + cw * .5, y + DANCE[i][1] * k * px / 150. - px * .36)
		on.draw_set_transform(mid - Vector2(cw * .5, -px * .36).rotated(turn), turn)
		ink.call(f, word[i], px, k)
		x += cw + gap
	on.draw_set_transform(Vector2.ZERO)
	return {left = left, right = x, y = y, px = px, k = k, f = f}
func _name() -> void:
	var cut := func(wide: float, c: Color, drop := 0.) -> Dictionary:
		return _letters(func(f, ch, px, k): name_.draw_string_outline(f, Vector2(0, drop * k), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(wide * k * px / 150.), c), name_)
	cut.call(46., Color(.2, .08, .12, .1), 12.)
	cut.call(38., Color(.2, .08, .12, .16), 9.)
	cut.call(38., Color("#fff4dc"))
	cut.call(25., Color("#17494b"), 3.)
	var l: Dictionary = cut.call(24., Color("#27696f"))
	var k: float = l.k * l.px / 150.
	var f: Font = l.f
	_blossom(name_, Vector2(l.left - 8 * k, l.y - 118 * k), 25 * k, .2, Color("#fff4dc"), Color("#fff4dc"))
	_blossom(name_, Vector2(l.left - 8 * k, l.y - 118 * k), 19 * k, .2)
	_blossom(name_, Vector2(l.right + 12 * k, l.y - 4 * k), 18 * k, .7, Color("#fff4dc"), Color("#fff4dc"))
	_blossom(name_, Vector2(l.right + 12 * k, l.y - 4 * k), 13 * k, .7, Color("#fbd0a0"), Color("#e2703a"))
	# the ribbon beneath
	var u := "모시모시 섬"
	var up := int(42 * k)
	var uw := f.get_string_size(u, HORIZONTAL_ALIGNMENT_LEFT, -1, up).x
	var mid := Vector2((l.left + l.right) * .5, l.y + 92 * k)
	var hw := uw * .5 + 34 * k
	var hh := 31 * k
	var bend := func(x: float) -> float: return 5. * k * (x / hw) * (x / hw)
	var band := func(off: Vector2, grow: float, c: Color) -> void:
		var pts := PackedVector2Array()
		for i in 25:
			var x := lerpf(-hw - grow, hw + grow, i / 24.)
			pts.append(mid + off + Vector2(x, bend.call(x) - hh - grow))
		for i in 25:
			var x := lerpf(hw + grow, -hw - grow, i / 24.)
			pts.append(mid + off + Vector2(x, bend.call(x) + hh + grow))
		name_.draw_colored_polygon(pts, c)
		name_.draw_polyline(pts + PackedVector2Array([pts[0]]), c, 1.4, true)
	for sx in [-1., 1.]:
		for q in [[4. * k, Color("#fff4dc")], [0., Color("#b8502a")]]:
			var g: float = q[0]
			var a := mid + Vector2(sx * (hw - 20 * k - g), 15 * k - hh - g)
			var tail := PackedVector2Array([a, a + Vector2(sx * (64 * k + g * 3.), 4 * k), a + Vector2(sx * (46 * k + g), hh + g + 4 * k), a + Vector2(sx * (64 * k + g * 3.), hh * 2. + g * 2. + 4 * k), a + Vector2(0, hh * 2. + g * 2.)])
			name_.draw_colored_polygon(tail, q[1])
			name_.draw_polyline(tail + PackedVector2Array([tail[0]]), q[1], 1.4, true)
	band.call(Vector2(0, 5 * k), 4 * k, Color(.2, .08, .12, .18))
	band.call(Vector2.ZERO, 4 * k, Color("#fff4dc"))
	band.call(Vector2.ZERO, 0., Color("#e2703a"))
	name_.draw_string(f, mid + Vector2(-uw * .5, up * .36), u, HORIZONTAL_ALIGNMENT_LEFT, -1, up, Color("#fff8e8"))
## Behind the bench, a little to one side, breathing very slowly.
func look(cam: Camera3D, _dt: float) -> void:
	if step == "look":
		boarding.look(cam)
		return
	var s: float = main.sky.clock
	var b := Vector2(-124., 63.)
	var y := Place.walk_y(b.x, b.y)
	var a := 2.12 + .07 * sin(s * .09)
	var eye := Vector3(b.x + sin(a) * 6.4, y + 1.35 + .12 * sin(s * .13), b.y + cos(a) * 6.4)
	eye += Vector3(cos(a), 0, -sin(a)) * 1.55 * minf(1., main.get_viewport().get_visible_rect().size.aspect() / 1.7) # the bench stands to the left
	cam.fov = 46.
	cam.look_at_from_position(eye, eye + Vector3(-sin(a) * cos(.13), sin(.13), -cos(a) * cos(.13)))
	main.sky.cam_attr.dof_blur_far_enabled = false
	main.sky.cam_attr.dof_blur_near_enabled = false
