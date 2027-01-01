class_name PaintPage extends RefCounted
## At the carpenter's: your own home in a small light of its own, and nine colours for each of its parts. Nothing is paid or changed before the one button says so.
const HOURS := {day = "낮", dusk = "노을", night = "밤"}
const EYES := { # where one stands for each part: turned, raised, how far, what is in the middle
	roof = [.62, .44, 1.16, .56], door = [.34, .1, .56, .24], wall = [.95, .16, 1.08, .42], all = [.5, .24, 1., .46]}
static var part := "roof"
static var hour := "day"
static var want := {}
static var back := false # the one before, for as long as it is held
static var from := 0 # the sets, from which one on

static func begin(b: Book) -> void:
	want = Paint.known(b.main.paint.page().on)
	for k in Paint.PARTS: # one this game does not know stays as it is
		want[k] = b.main.paint.page().on[k]
	part = "roof"
	back = false
	from = 0
static func colour(k: String, v: String, i: int) -> Color:
	return Color(Paint.COLOURS[k][v][1] if Paint.COLOURS[k].has(v) else Paint.WAS[i][Paint.PARTS.find(k)])
static func called(k: String, v: String) -> String:
	return Paint.COLOURS[k][v][0] if Paint.COLOURS[k].has(v) else "처음 그대로"
static func draw(b: Book, p: Panel) -> void:
	var P: Paint = b.main.paint
	var m: Dictionary = b.main.purse.mine()
	var i: int = b.main.FRIENDS.find(b.main.me.who)
	if want.is_empty():
		begin(b)
	var now: Dictionary = P.page().on
	for q in Paint.PARTS.size():
		var k: String = Paint.PARTS[q]
		b._press(p, Paint.NAMES[k], Rect2(48 + q * 132, 116, 122, 50), func(): part = k; b.draw_all(), k == part).name = "Part_" + k
	var l: Array = [""] + Paint.COLOURS[part].keys()
	for q in l.size():
		var v: String = l[q]
		var c := b._cell(p, Rect2(48 + q % 5 * 132, 182 + q / 5 * 142, 122, 132), want[part] == v, func(): want[part] = v; b.draw_all())
		c.name = "Colour_" + (v if v else "was")
		b._dot(c, colour(part, v, i), Rect2(36, 12, 50, 50))
		b._words(c, called(part, v), Rect2(2, 68, 118, 26), 19, b.INK, true)
		var yours := P.has(part, v)
		b._words(c, "지금 색" if now[part] == v else "공짜" if v == "" else "가지고 있어요" if yours else "%s범" % Purse.num(Paint.COLOURS[part][v][2]), Rect2(2, 96, 118, 24), 16, b.BLUE if yours else b.SOFT, true)
	b._words(p, "세 가지를 한 번에", Rect2(48, 478, 300, 40), 26, b.INK, false, true)
	for q in 3:
		var s: Array = Paint.SETS[(from + q) % Paint.SETS.size()]
		var o := {roof = s[1], door = s[2], wall = s[3]}
		var c := b._cell(p, Rect2(48 + q * 220, 522, 210, 118), want == o, func(): want = o.duplicate(); b.draw_all())
		c.name = "Set_%d" % q
		for w in 3:
			b._dot(c, colour(Paint.PARTS[w], o[Paint.PARTS[w]], i), Rect2(38 + w * 48, 12, 38, 38))
		b._words(c, s[0], Rect2(4, 56, 202, 28), 20, b.INK, true)
		b._words(c, "%s범" % Purse.num(P.cost(o)) if P.cost(o) else "공짜", Rect2(4, 84, 202, 24), 16, b.SOFT, true)
	b._press(p, "다른 조합", Rect2(560, 474, 146, 42), func(): from = (from + 3) % Paint.SETS.size(); b.draw_all()).name = "More"
	b._press(p, "처음 집 색으로", Rect2(48, 660, 210, 54), func(): want = Paint.known({}); b.draw_all()).name = "First"
	b._press(p, "고르기 전으로", Rect2(268, 660, 210, 54), func(): begin(b); b.draw_all(), false, want != now).name = "Undo"
	var held := b._press(p, "누르는 동안 지금 모습", Rect2(488, 660, 218, 54), func(): pass, false, want != now)
	held.name = "Before"
	held.add_theme_font_size_override("font_size", 19)
	held.button_down.connect(func(): back = true; show_(b))
	held.button_up.connect(func(): back = false; show_(b))
	# the home itself
	var pic := TextureRect.new()
	pic.position = Vector2(736, 116)
	pic.size = Vector2(556, 372)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture = stand(b).get_texture()
	p.add_child(pic)
	for q in HOURS.size():
		var h: String = HOURS.keys()[q]
		b._press(p, HOURS[h], Rect2(752 + q * 84, 130, 76, 40), func(): hour = h; b.draw_all(), h == hour).name = "Hour_" + h
	show_(b)
	# what it comes to
	var y := 496.
	for k in Paint.PARTS:
		if want[k] != now[k]:
			b._words(p, "%s  %s → %s" % [Paint.NAMES[k], called(k, now[k]), called(k, want[k])], Rect2(746, y, 400, 28), 20, b.INK)
			b._words(p, "가지고 있어요" if P.has(k, want[k]) and want[k] else "공짜" if want[k] == "" else "%s범" % Purse.num(Paint.COLOURS[k][want[k]][2]), Rect2(1130, y, 152, 28), 20, b.BLUE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			y += 31.
	var sum := P.cost(want)
	if want == now:
		b._words(p, "색을 누르면 여기서 먼저 입혀 봐요.\n값은 칠할 때 한 번만 내요. 산 색은 언제든 다시 써요.", Rect2(746, 506, 536, 70), 21, b.SOFT, true)
		return
	if m.beom < sum:
		b._words(p, "%s범이 더 있으면 돼요. 한 군데만 먼저 칠해도 좋아요." % Purse.num(sum - m.beom), Rect2(746, 602, 536, 30), 20, b.SOFT, true)
	elif sum:
		b._words(p, "%s범 → %s범" % [Purse.num(m.beom), Purse.num(m.beom - sum)], Rect2(746, 602, 536, 30), 21, b.BLUE, true)
	b._press(p, "%s범에 이대로 칠할게요" % Purse.num(sum) if sum else "이대로 칠할게요", Rect2(844, 650, 340, 64), func():
		if P.put(want, sum):
			b.done = true
			b.main.toast("집 바깥을 새로 칠했어요")
		b.draw_all(), true, m.beom >= sum).name = "Paint"

# ---- a small stage with nothing on it but your home
static func stand(b: Book) -> SubViewport:
	var v: SubViewport = b.get_node_or_null("Yard")
	if v:
		return v
	v = SubViewport.new()
	v.name = "Yard"
	v.size = Vector2i(1112, 744)
	v.own_world_3d = true
	v.transparent_bg = false
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if DisplayServer.get_name() != "headless" else SubViewport.UPDATE_DISABLED
	b.add_child(v)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.
	var eye := Camera3D.new()
	eye.name = "Eye"
	eye.environment = env
	eye.fov = 30.
	v.add_child(eye)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.
	v.add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = Color("#ffc887")
	lamp.omni_range = 8.
	v.add_child(lamp)
	var lawn := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 5.6
	disc.bottom_radius = 5.9
	disc.height = .5
	disc.radial_segments = 72
	lawn.mesh = disc
	lawn.position.y = -.25
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("#8fb26a")
	grass.roughness = 1.
	lawn.material_override = grass
	v.add_child(lawn)
	var i: int = b.main.FRIENDS.find(b.main.me.who)
	var h: Node3D = b.main.isle.root.get_node("home%d" % i).duplicate()
	h.name = "House"
	h.transform = Transform3D.IDENTITY
	v.add_child(h)
	return v
static func show_(b: Book) -> void:
	var v := stand(b)
	var i: int = b.main.FRIENDS.find(b.main.me.who)
	for c in v.get_node("House").get_children():
		if c is MeshInstance3D and c.get_meta("k", "") == "clay":
			c.mesh = b.main.paint.mixed(i, b.main.paint.page().on if back else want)
	var eye: Camera3D = v.get_node("Eye")
	var e: Array = EYES[part]
	var tall: bool = i in [1, 3, 7, 8]
	var high := 7.2 if tall else 5.2
	var d: float = (17.5 if tall else 15.5) * e[2]
	var at := Vector3({1: .75, 2: -1.2, 4: -1.2}.get(i, 0.) if part == "door" else 0., high * e[3] if part != "door" else 1.45, .8 if part == "door" else 0.)
	eye.position = at + Vector3(sin(e[0]) * cos(e[1]), sin(e[1]), cos(e[0]) * cos(e[1])) * d
	eye.look_at(at)
	var env := eye.environment
	var sun: DirectionalLight3D = v.get_node("Sun")
	var lamp: OmniLight3D = v.get_node("Lamp")
	lamp.position = Vector3(1., 2., 3.2)
	lamp.light_energy = 1.6 if hour == "night" else .5 if hour == "dusk" else 0.
	env.background_color = Color({day = "#cfe6ee", dusk = "#f3c9a4", night = "#28344f"}[hour])
	env.ambient_light_color = Color({day = "#dfeaf5", dusk = "#e6c3b8", night = "#6f84b5"}[hour])
	env.ambient_light_energy = {day = .62, dusk = .5, night = .42}[hour]
	sun.light_color = Color({day = "#fff3de", dusk = "#ff9f5e", night = "#9db4e6"}[hour])
	sun.light_energy = {day = 1.25, dusk = 1.2, night = .28}[hour]
	sun.rotation = Vector3({day = -.85, dusk = -.3, night = -.9}[hour], .85 if hour != "dusk" else 1.05, 0)
static func leave(b: Book) -> void:
	var v := b.get_node_or_null("Yard")
	if v:
		b.remove_child(v)
		v.queue_free()
	want = {}
