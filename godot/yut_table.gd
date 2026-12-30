class_name YutTable extends Node3D
## The mat in the 놀이집: four sticks that are held, thrown and fall, men that walk the board, and 예림이 across from you once it is evening.
## The rules are Yut's. Nothing is staked and nothing is counted from one evening to the next.
const HOST := "jeong"
const BOARD := Vector3(0, .1, .42) # the middle of the cloth
const HALF := .72
const MINE := Vector2(-1.42, 1.55)
const HERS := Vector2(1.42, 1.55)
const STAND := Vector2(2.35, .4) # where she stands while nobody plays
const PLUM := "#6a4364"
const SAYS := {
	ready = ["앉아. 윷은 손이 아니라 숨으로 던지는 거야.", "멍석은 털어 놨어. 짧게 할래, 제대로 할래?", "내기는 없어. 웃고 일어나면 그게 이긴 거지."],
	mine = ["네 차례야. 누르고 있다가 놓아. 천천히.", "던져 봐. 급할 것 없어.", "자, 네 손이야."],
	hers = ["내가 던질게.", "어디 보자.", "이번엔 나네."],
	again = ["한 번 더. 이런 날도 있어야지.", "또 던져. 멍석이 널 좋아하네."],
	four = ["윷이네. 한 번 더 던져.", "네 가락이 다 누웠어. 윷이야."], five = ["모! 소리부터 다르지?", "모야. 이건 나도 부럽다, 얘."],
	back = ["빽도. 한 걸음 물러서는 것도 수야.", "어머, 빽도네. 뒤도 돌아봐야지."], nobody = ["빽도인데 나간 말이 없네. 그냥 넘어가자.", "물러설 말도 없어. 다음 차례야."],
	pick = ["어느 말로 갈래? 천천히 봐.", "길은 두 갈래야. 급한 길, 편한 길."],
	took = ["어머, 잡혔네. 한 번 더 던져, 너.", "그 자리를 볼 줄 아네. 한 번 더."], taken = ["미안. 거기 서 있길래. 나 한 번 더.", "길목에 오래 서 있으면 이렇게 돼, 얘."],
	rode = ["업고 가네. 든든하겠다.", "둘이 가면 빠르지. 잡히면 둘 다지만."], out = ["하나 났네. 콩 하나 놓아 둘게.", "하나 나갔다. 이제 좀 가볍지?"],
	won = ["네가 이겼어. 차 한 잔 더 하고 가.", "졌네. 오랜만에 기분 좋게 졌어."], lost = ["이번엔 나네. 판은 졌어도 자리는 안 졌어, 너.", "내가 났어. 한 판 더 하면 모르지."],
	quit = ["그래, 오늘은 여기까지. 말은 그대로 재워 둘게.", "일어날래? 방석은 안 치울게."]}
var main: Node3D
var on := false
var near := 0.
var g := {}
var phase := "" # ready, aim, fly, choose, walk, over; alone: nobody is across from you, and you only throw
var t := 0.
var alone := false
var power := -1. # how long the hand has been held; under nought it is open
var lift := .5
var fell: Array = [] # the sticks as they will lie
var rng := RandomNumberGenerator.new()
var rods: Array = [] # {n, from, to, spin}
var men: Array = [[], []] # the pieces
var trail: Array = [] # places the walking ones still come by
var going: Array = []
var sent: Array = [] # who is carried home afterwards
var opts: Array = []
var sel := 0
var rings: Array = []
var ui := Control.new()
var say := Label.new()
var big := Label.new()
var hint := Label.new()
var bar := ProgressBar.new()
var col := VBoxContainer.new()
var list := VBoxContainer.new()
var before := {} # where she was
var best_ := 0

func setup(m: Node3D) -> void:
	main = m
	rng.randomize()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.visible = false
	main.hud.root.add_child(ui)
	var h = main.hud
	h._label(say, 25, Hud.INK_, Color("#fbf4e4"))
	say.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	say.grow_horizontal = Control.GROW_DIRECTION_BOTH
	say.offset_top = 26
	ui.add_child(say)
	h._label(big, 74, Color("#fff6e4"), Color(0, 0, 0, 0), h.sign_font)
	big.add_theme_color_override("font_outline_color", Color("#7d4f74"))
	big.add_theme_constant_override("outline_size", 20)
	big.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	big.grow_horizontal = Control.GROW_DIRECTION_BOTH
	big.offset_top = 92
	ui.add_child(big)
	h._label(hint, 19, Color.WHITE, Color(.08, .13, .14, .74))
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -26
	ui.add_child(hint)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(240, 16)
	bar.max_value = 1.
	bar.add_theme_stylebox_override("background", Hud.flat(Color(.08, .13, .14, .55), 8, Vector2.ZERO))
	bar.add_theme_stylebox_override("fill", Hud.flat(Color("#e2b65a"), 8, Vector2.ZERO))
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -76
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bar)
	for c in [col, list]:
		c.add_theme_constant_override("separation", 10)
		c.grow_vertical = Control.GROW_DIRECTION_BEGIN
		ui.add_child(c)
	col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.offset_right = -24
	col.offset_bottom = -22
	list.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	list.offset_left = 24
	list.offset_bottom = -22
func _buttons(l: Array) -> void: # [words, what then, strong]
	for q in col.get_children():
		col.remove_child(q)
		q.queue_free()
	for q in l + [["일어나기  Esc", stand, false]]:
		col.add_child(_button(q[0], q[1], q[2]))
func _button(s: String, act: Callable, strong := false) -> Button:
	var b: Button = main.hud._btn(Button.new(), s, Hud.TEAL if strong else Hud.CREAM, Color.WHITE if strong else Hud.INK_, 24)
	b.add_theme_font_size_override("font_size", 21)
	b.custom_minimum_size = Vector2(170, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(act)
	return b
func _says(k: String) -> void:
	if alone:
		return
	var l: Array = SAYS[k]
	say.text = "예림이   " + l[rng.randi() % l.size()]
	say.reset_size()

# ---- the things on the mat
static func spot(mark: int) -> Vector3: # of a mark of the board, over the floor of the room
	var c := [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]
	var p := Vector2.ZERO
	if mark < 20:
		p = (c[mark / 5] as Vector2).lerp(c[(mark / 5 + 1) % 4], (mark % 5) / 5.)
	elif mark < 28:
		p = (c[1] if mark < 24 else c[2]) * [2. / 3., 1. / 3., -1. / 3., -2. / 3.][(mark - 20) % 4]
	return BOARD + Vector3(p.x * HALF, 0, p.y * HALF)
static func _tray(side: int, i: int, out: bool) -> Vector3: # beside the board: those who wait near it, those who are round further off
	var s := -1. if side == 0 else 1.
	return Vector3(s * (1.52 if out else 1.18), .065, -.42 + i * .24)
static func _shape(profile: Array, n := 20) -> ArrayMesh: # [radius, height, colour] turned round
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in profile.size() - 1:
		for k in n:
			var q := func(j: int, a: int) -> void:
				var p: Array = profile[j]
				st.set_color(Color(profile[i][2]))
				st.add_vertex(Vector3(cos(a * TAU / n) * p[0], p[1], sin(a * TAU / n) * p[0]))
			q.call(i, k); q.call(i, k + 1); q.call(i + 1, k)
			q.call(i, k + 1); q.call(i + 1, k + 1); q.call(i + 1, k)
	st.generate_normals()
	return st.commit()
static func _wood(rough := .55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	return m
static func pawn(c: String) -> MeshInstance3D: # a small wooden man with a round head
	var n := MeshInstance3D.new()
	var pale := "#" + Color(c).lerp(Color("#fff3dc"), .72).to_html(false)
	var l := [[0., 0., c], [.062, 0., c], [.068, .012, c], [.062, .028, c], [.044, .055, c], [.031, .088, pale], [.034, .1, pale], [.026, .108, c]]
	for i in 9:
		var a := -1.05 + i / 8. * (PI / 2. + 1.05)
		l.append([.043 * cos(a), .15 + .043 * sin(a), c])
	n.mesh = _shape(l, 24)
	n.material_override = _wood(.4)
	return n
static func rod(marked: bool) -> MeshInstance3D: # half a round stick; its flat side is at height nought and looks up
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := .058
	var l := .24
	var n := 12
	var bark := Color("#9a6238")
	var pale := Color("#f0d9ac")
	var p := func(x: float, a: float, thin := 1.) -> Vector3: return Vector3(x, -sin(a) * r * thin, cos(a) * r * thin)
	st.set_smooth_group(0)
	for k in n:
		var a := k * PI / n
		var b := (k + 1) * PI / n
		for q in [[-l, 1., -l * .9, 1.], [-l * .9, 1., l * .9, 1.], [l * .9, 1., l, 1.]]:
			st.set_color(bark)
			for v in [p.call(q[0], a), p.call(q[2], b), p.call(q[2], a), p.call(q[0], a), p.call(q[0], b), p.call(q[2], b)]:
				st.add_vertex(v)
	st.set_smooth_group(-1)
	for e in [-1., 1.]:
		for k in n:
			st.set_color(pale)
			var a: Vector3 = p.call(e * l, k * PI / n)
			var b: Vector3 = p.call(e * l, (k + 1) * PI / n)
			for v in ([Vector3(e * l, 0, 0), a, b] if e < 0. else [Vector3(e * l, 0, 0), b, a]):
				st.add_vertex(v)
	var flat := func(x0: float, z0: float, x1: float, z1: float, w: float, c: Color, y: float) -> void: # a stroke on the flat side
		var d := Vector2(x1 - x0, z1 - z0).normalized() * w
		var s := Vector2(-d.y, d.x)
		st.set_color(c)
		var A := Vector3(x0 + s.x, y, z0 + s.y)
		var B := Vector3(x1 + s.x, y, z1 + s.y)
		var C := Vector3(x1 - s.x, y, z1 - s.y)
		var D := Vector3(x0 - s.x, y, z0 - s.y)
		for v in ([A, D, C, A, C, B]):
			st.add_vertex(v)
	flat.call(-l, 0., l, 0., r, pale, 0.)
	var ink := Color("#7a4a30")
	for i in ([-1, 0, 1] if not marked else [0]): # three crosses; the marked one has a red one alone
		var c := ink if not marked else Color("#c9483a")
		var k := .024 if not marked else .032
		flat.call(i * .13 - k, -k, i * .13 + k, k, .0055, c, .001)
		flat.call(i * .13 - k, k, i * .13 + k, -k, .0055, c, .0012)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _wood(.6)
	(m.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
func _ring() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = .088
	m.outer_radius = .118
	n.mesh = m
	var q := StandardMaterial3D.new()
	q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	n.material_override = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n
func _her() -> Dictionary:
	for q in main.crowd:
		if q.who == HOST:
			return q
	return {}
func _color(side: int) -> String:
	return ["#4f8fb0", "#e2796a", "#5d6b82", "#dd8fa0", "#7dbba0", "#e07a45", "#83b4d3", "#dfa74a", "#cf5b48"][maxi(0, main.FRIENDS.find(main.me.who))] if side == 0 else PLUM

# ---- sitting down and getting up
func sit() -> void:
	if on:
		return
	main.play.empty()
	main.stop()
	main.hud.note("", "")
	position = Vector3(Shop.base("playhouse").x, 0, Shop.base("playhouse").y)
	on = true
	ui.visible = true
	var q := _her()
	alone = q.is_empty() or q.p.distance_to(Shop.base("playhouse") + STAND) > .6
	_seat()
	for b in main.hud.bars:
		b.visible = false
	if not alone:
		before = {p = q.p, home = q.home, act = q.act, a = q.fig.root.rotation.y}
		Place.drop_solid(HOST)
		q.act = "sit"
		q.fig.pose = "cross"
		q.fig.seat = 0.
		q.fig.bed = 0.
		q.p = Shop.base("playhouse") + HERS
		q.home = -PI / 2.
		q.fig.root.position = Vector3(q.p.x, Place.walk_y(q.p.x, q.p.y), q.p.y)
		q.fig.root.rotation.y = -PI / 2.
	for i in 4:
		var n := rod(i == 0)
		add_child(n)
		rods.append({n = n})
	_lay([true, false, true, false])
	_ready_()
func _seat() -> void:
	var P = main.P
	P.goal = null
	P.act = "sit"
	P.fig.pose = "cross"
	P.fig.seat = 0.
	P.fig.bed = 0.
	P.want = PI / 2.
	main.glide(Shop.base("playhouse") + MINE)
func _ready_() -> void:
	g = {}
	_clear()
	big.text = ""
	best_ = 0
	if alone:
		phase = "aim"
		g = Yut.fresh(1)
		say.text = "윷 네 가락이 놓여 있어요. 해가 지면 예림이가 와서 상대해 줘요"
		say.reset_size()
		_buttons([])
	else:
		phase = "ready"
		_says("ready")
		_buttons([["짧게, 말 둘  1", begin.bind(2), true], ["제대로, 말 넷  2", begin.bind(4), false]])
func begin(n: int) -> void:
	_clear()
	g = Yut.fresh(n)
	for s in 2:
		for i in n:
			var p := pawn(_color(s))
			add_child(p)
			p.position = _tray(s, i, false)
			men[s].append(p)
	_buttons([])
	_next(true)
func _clear() -> void:
	for l in men:
		for p in l:
			p.queue_free()
	men = [[], []]
	for r in rings:
		r.queue_free()
	rings = []
	going = []
	trail = []
	sent = []
	opts = []
	_options()
func stand() -> void:
	if not on:
		return
	on = false
	power = -1.
	_clear()
	for q in rods:
		q.n.queue_free()
	rods = []
	g = {}
	phase = ""
	ui.visible = false
	var q := _her()
	if before and q:
		q.p = before.p
		q.home = before.home
		q.act = before.act
		q.fig.pose = "chair"
		q.fig.root.position = Vector3(q.p.x, Place.walk_y(q.p.x, q.p.y), q.p.y)
		q.fig.root.rotation.y = before.home
		Place.put_solid(HOST, [q.p.x, q.p.y, .3, 0., 0.])
	before = {}
	main.stop()
	for b in main.hud.bars:
		b.visible = true

# ---- a turn
func _next(first := false) -> void:
	t = 0.
	power = -1.
	if g.won >= 0:
		phase = "over"
		_says("won" if g.won == 0 else "lost")
		big.text = "이겼어요!" if g.won == 0 else "예림이가 이겼어요"
		big.reset_size()
		main.P.fig.smile = 5.
		if g.won == 0:
			main.feel("joy")
		_buttons([["한 판 더  Enter", _ready_, true]])
		return
	if g.due > 0:
		phase = "aim"
		if alone:
			return
		if g.has.is_empty() and not g.last.get("took", 0) or first:
			_says("mine" if g.turn == 0 else "hers")
	else:
		phase = "choose"
		opts = Yut.options(g)
		sel = 0
		if g.turn == 0:
			if opts.size() == 1: # nothing to choose
				t = -.35
			else:
				_says("pick")
				big.text = " · ".join(g.has.map(func(n): return Yut.NAMES[n]))
				big.reset_size()
				_options()
				_mark()
const SLOTS := [Vector3(-.36, 0, 1.68), Vector3(.2, 0, 1.82), Vector3(-.2, 0, 2.08), Vector3(.38, 0, 2.24)]
func _lay(s: Array) -> void: # how they lie when nothing moves
	for i in 4:
		var q: Dictionary = rods[i]
		q.to = SLOTS[i] + Vector3(rng.randf_range(-.07, .07), 0, rng.randf_range(-.04, .04))
		q.yaw = rng.randf_range(-.55, .55)
		q.up = s[i]
		_put(q, 1.)
func _put(q: Dictionary, k: float) -> void: # k: how far on its way, 1 it lies
	var rest: Vector3 = q.to + Vector3(0, .068 + (.058 if q.up else .004), 0)
	if k >= 1.:
		q.n.position = rest
		q.n.rotation = Vector3(0. if q.up else PI, q.yaw, 0)
		return
	var high: float = (.75 + .95 * lift) * 4. * k * (1. - k)
	q.n.position = (q.from as Vector3).lerp(rest, k) + Vector3(0, high, 0)
	q.n.rotation = Vector3((0. if q.up else PI) + (1. - k) * q.spin, q.yaw + (1. - k) * q.turn, (1. - k) * q.tilt)
func let_go(p := -1.) -> void: # the sticks leave the hand
	if phase != "aim":
		return
	lift = clampf(p if p >= 0. else rng.randf_range(.35, .8), 0., 1.)
	power = -1.
	fell = Yut.sticks(rng)
	var side: float = -1. if g.turn == 0 else 1.
	var order := range(4)
	for i in 4:
		var q: Dictionary = rods[i]
		q.from = Vector3(side * .98, .62, 1.62) + Vector3(0, i * .03, (i - 1.5) * .05)
		q.to = SLOTS[order[i]] + Vector3(rng.randf_range(-.07, .07), 0, rng.randf_range(-.04, .04))
		q.yaw = rng.randf_range(-.6, .6)
		q.up = fell[i]
		q.spin = TAU * (2 + rng.randi() % 3) * (1 if i % 2 else -1)
		q.turn = rng.randf_range(-4., 4.)
		q.tilt = rng.randf_range(-.8, .8)
	big.text = ""
	phase = "fly"
	t = 0.
	var f: Figure = main.P.fig if g.turn == 0 else _her().fig
	f.clip = "give"
func _landed() -> void:
	var side: int = g.turn
	if alone:
		var n := Yut.worth(fell)
		best_ = best_ + 1 if n >= 4 else 0
		big.text = Yut.NAMES[n] + ("!" if n >= 4 else "")
		big.reset_size()
		say.text = "%d번 이어서 던졌어요. 손이 풀렸나 봐요" % best_ if best_ > 1 else {5: "모! 네 가락이 모두 엎드렸어요", 4: "윷! 네 가락이 모두 누웠어요", -1: "빽도. 표시된 가락만 누웠어요"}.get(n, "누운 가락이 %d개예요" % n)
		say.reset_size()
		phase = "aim"
		t = 0.
		return
	g.passed = false
	var n := Yut.throw(g, fell)
	big.text = Yut.NAMES[n] + ("!" if n >= 4 else "")
	big.reset_size()
	if n >= 4:
		_says("five" if n == 5 else "four")
		(main.P.fig if side == 0 else _her().fig).smile = 2.5
	elif n < 0:
		_says("nobody" if g.passed else "back")
	phase = "rest"
	t = 0.
func _label(o: Dictionary) -> String:
	var k: int = g.men[g.turn].filter(func(q): return Yut.at(q) == o.from).size() if o.from != Yut.HOME else 1
	var s: String = "새 말" if o.from == Yut.HOME else "업은 말 %s" % ["", "", "둘", "셋", "넷"][k] if k > 1 else "참먹이의 말" if o.from == 0 else "앞선 말" if Yut.left(g.men[g.turn][o.m]) == g.men[g.turn].filter(func(q): return not Yut.at(q) in [Yut.HOME, Yut.DONE]).map(Yut.left).min() else "뒤의 말"
	var e: String = "나요!" if o.mark == Yut.DONE else "잡아요!" if o.took else "업어요" if o.on else "지름길 앞" if o.mark in [5, 10] else "한가운데" if o.mark == 28 else ""
	return "%s · %s%s" % [Yut.NAMES[o.n], s, " → " + e if e else ""]
func _options() -> void:
	for q in list.get_children():
		list.remove_child(q)
		q.queue_free()
	if phase != "choose" or g.is_empty() or g.turn != 0:
		return
	for i in opts.size():
		var b := _button("%d  %s" % [i + 1, _label(opts[i])], choose.bind(i), i == sel)
		b.mouse_entered.connect(func(): _point(i))
		list.add_child(b)
func _point(i: int) -> void:
	if phase == "choose" and g.turn == 0 and i != sel and i < opts.size():
		sel = i
		for k in list.get_child_count():
			main.hud._btn(list.get_child(k), (list.get_child(k) as Button).text, Hud.TEAL if k == sel else Hud.CREAM, Color.WHITE if k == sel else Hud.INK_, 24)
		_mark()
func _where(o: Dictionary) -> Vector3:
	return spot(0) + Vector3(.2, 0, .2) if o.mark == Yut.DONE else spot(o.mark)
func _mark() -> void: # rings where one could come to stand, the chosen one bright
	for r in rings:
		r.queue_free()
	rings = []
	for i in opts.size():
		var r := _ring()
		r.position = _where(opts[i]) + Vector3(0, .012 + .002 * i, 0)
		r.scale = Vector3.ONE * (1.15 if i == sel else .8)
		(r.material_override as StandardMaterial3D).albedo_color = Color("#2f8f86") if i == sel else Color("#c9b9a4")
		r.set_meta("i", i)
		rings.append(r)
func choose(i: int) -> void:
	if phase != "choose" or i < 0 or i >= opts.size():
		return
	var o: Dictionary = opts[i]
	var side: int = g.turn
	going = range(g.men[side].size()).filter(func(q): return Yut.at(g.men[side][q]) == o.from and (o.from != Yut.HOME or q == o.m))
	sent = range(g.men[1 - side].size()).filter(func(q): return o.took and Yut.at(g.men[1 - side][q]) == o.mark)
	trail = _path(g.men[side][o.m], o)
	g.passed = false
	Yut.move(g, o)
	var said: Dictionary = g.last.duplicate()
	phase = "walk"
	walker = side
	t = 0.
	opts = []
	_options()
	for r in rings:
		r.queue_free()
	rings = []
	after = "took" if said.took and side == 0 else "taken" if said.took else "out" if said.out else "rode" if said.on else ""
	leg = 0
	for k in going:
		men[side][k].set_meta("from", men[side][k].position)
var walker := 0
var after := ""
var leg := 0
static func _path(m: Dictionary, o: Dictionary) -> Array: # every mark on the way
	if o.n < 0:
		return [spot(o.mark)]
	var q := Yut._turned(m)
	var l := []
	for i in range(q.i + 1, q.i + 1 + int(o.n)):
		if i < Yut.WAYS[q.w].size():
			l.append(spot(Yut.WAYS[q.w][i]))
	return l + ([spot(0) + Vector3(.2, 0, .2)] if o.mark == Yut.DONE else [])
func _settle(dt: float) -> void: # everybody where the rules say; those on one mark close together
	for s in men.size():
		for i in men[s].size():
			if phase == "walk" and (s == walker and i in going or s != walker and i in sent):
				continue
			var m: Dictionary = g.men[s][i]
			var mark := Yut.at(m)
			var to: Vector3 = _tray(s, i, mark == Yut.DONE) if mark in [Yut.HOME, Yut.DONE] else spot(mark) + _huddle(s, i, mark)
			var p: Node3D = men[s][i]
			var d := p.position.distance_to(to)
			p.position = p.position.lerp(to, 1. - exp(-dt * 9.))
			p.position.y = lerpf(p.position.y, to.y + minf(.25, d * .5), .5) if d > .05 else to.y
func _huddle(s: int, i: int, mark: int) -> Vector3:
	var l := range(g.men[s].size()).filter(func(q): return Yut.at(g.men[s][q]) == mark)
	if l.size() < 2:
		return Vector3.ZERO
	return Vector3.RIGHT.rotated(Vector3.UP, l.find(i) * TAU / l.size() + .4) * .055

func run(dt: float) -> void:
	near = lerpf(near, 1. if on else 0., 1. - exp(-dt * 4.))
	if not on:
		return
	main.hud.where.visible = false
	if main.P.act != "sit":
		stand()
		return
	t += dt
	bar.visible = power >= 0.
	var mine: bool = alone or g and g.turn == 0
	match phase:
		"aim":
			if power >= 0.:
				power = minf(1., power + dt * .9)
				bar.value = power
				for i in 4: # rolled between the palms
					var q: Dictionary = rods[i]
					q.n.position = q.n.position.lerp(Vector3(-.98, .55 + .03 * i, 1.62 + (i - 1.5) * .05), 1. - exp(-dt * 12.))
					q.n.rotation = Vector3(sin(t * 16. + i) * .5, 1.5 + sin(t * 12.) * .1, .12 * (i - 1.5))
			elif not mine and t > 1.1:
				for i in 4:
					var q: Dictionary = rods[i]
					q.n.position = q.n.position.lerp(Vector3(.98, .55 + .03 * i, 1.62 + (i - 1.5) * .05), 1. - exp(-dt * 9.))
				if t > 1.9:
					let_go()
		"fly":
			for i in 4:
				_put(rods[i], clampf((t - .03 * i) / (.85 + .35 * lift), 0., 1.))
			if t > .98 + .35 * lift:
				_landed()
		"rest":
			if t > (1.25 if g.won < 0 and not g.get("passed", false) else 2.0):
				_next()
		"choose":
			if g.turn == 0:
				if opts.size() == 1 and t > .1:
					choose(0)
			else: # the better her move, the slower she speaks; whoever watches her knows
				var o := Yut.best(g, rng, 1.2)
				if t > clampf(.8 + (o.took * 1.1 + float(o.mark == Yut.DONE) * .5 + Yut.value(g, o) * .03 if o else 0.), .8, 2.6):
					choose(opts.find(opts.filter(func(q): return q.k == o.k and q.m == o.m)[0]))
		"walk":
			var one := .2
			var k: int = mini(int(t / one), trail.size())
			var f := fmod(t, one) / one
			for c in going.size():
				var p: Node3D = men[walker][going[c]]
				var by := Vector3.RIGHT.rotated(Vector3.UP, c * TAU / maxi(1, going.size()) + .4) * (.055 if going.size() > 1 else 0.)
				var a: Vector3 = p.get_meta("from") if k == 0 else trail[k - 1] + by
				var b: Vector3 = trail[mini(k, trail.size() - 1)] + by
				p.position = (a.lerp(b, smoothstep(0., 1., f)) + Vector3(0, .13 * 4. * f * (1. - f), 0)) if k < trail.size() else trail[-1] + by
			if k >= trail.size():
				for s in sent:
					men[1 - walker][s].position += Vector3(0, .12, 0)
				going = []
				sent = []
				if after:
					_says(after)
				phase = "rest"
				t = .35 if after else .8
	if g and men[0]:
		_settle(dt)
	for r in rings:
		r.position.y = BOARD.y + .014 + (.02 * absf(sin(t * 4.)) if r.get_meta("i") == sel else 0.)
	hint.text = "" if phase in ["fly", "walk", "rest", "over"] else "Space를 누르고 있다가 놓으면 던져요" if phase == "aim" and mine else "← → 고르기   Space 정하기   판 위를 눌러도 돼요" if phase == "choose" and mine else ""
	hint.visible = hint.text != ""
	hint.reset_size()

func look(cam: Camera3D, _dt: float) -> void:
	if near < .002:
		return
	var b := Shop.base("playhouse")
	var o := Vector3(b.x, 0, b.y)
	var to := Transform3D(Basis.IDENTITY, o + Vector3(0, 3.25, 5.15)).looking_at(o + Vector3(0, .12, .98))
	var k := smoothstep(0., 1., near)
	cam.global_transform = cam.global_transform.interpolate_with(to, k)
	cam.fov = lerpf(cam.fov, 38., k)
func input(e: InputEvent) -> void:
	var mine: bool = alone or g and g.turn == 0
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if phase == "aim" and mine:
			_hold(e.pressed)
		elif phase == "choose" and mine and e.pressed:
			var best := 60. * main.get_viewport().get_visible_rect().size.y / 720.
			var hit := -1
			for i in opts.size():
				var d: float = main.cam.unproject_position(to_global(_where(opts[i]))).distance_to(e.position)
				if d < best:
					best = d
					hit = i
			if hit >= 0:
				choose(hit)
	elif e is InputEventKey and not e.echo:
		var k: int = e.physical_keycode
		if k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			if phase == "aim" and mine:
				_hold(e.pressed)
			elif e.pressed and phase == "choose" and mine:
				choose(sel)
			elif e.pressed and phase == "over":
				_ready_()
		elif not e.pressed:
			return
		elif k == KEY_ESCAPE:
			stand()
		elif phase == "ready" and k in [KEY_1, KEY_2]:
			begin(2 if k == KEY_1 else 4)
		elif phase == "choose" and mine:
			if k in [KEY_LEFT, KEY_A, KEY_UP, KEY_W]:
				_point(posmod(sel - 1, opts.size()))
			elif k in [KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S]:
				_point((sel + 1) % opts.size())
			elif k >= KEY_1 and k <= KEY_9:
				choose(k - KEY_1)
func _hold(yes: bool) -> void:
	if yes and power < 0. and t > .15:
		power = 0.
	elif not yes and power >= 0.:
		let_go(power)
