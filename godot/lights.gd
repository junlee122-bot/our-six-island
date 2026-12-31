class_name Lights extends RefCounted
## 'The sea is one beat late': a week in August, three times a day by the clock in Seoul, ninety seconds over the bay before the fishing hut.
## What each friend has made (a butterfly of petals, or one of three shapes) opens in the sky, and the water gives it back a third of a second later; then the sea answers
## in the other order, all of it opens once, and what is left are ripples in the colours the friends chose. Nothing is sent for each firework: the server holds who sent
## what, and the rest follows from the clock, so everybody sees the same, whenever they come. It never takes the camera, the keys or a talk from anybody.
const KIND := "lights"
const OPEN := -600.
const LOCK := 20.
const TURN := 44.
const LAST := 64.
const FINALE := 65.6
const REST := 70.
const OVER := 90.
const SLOT := 2.4
const RISE := 1.6 # from the beginning of a place in the row until it opens
const LATE := .35 # and until the water has it
const STAND := Vector2(23.6, 13.9)
const SPOT := Vector2(28.6, 17.4) # the middle of the walk from which it is seen
const SKY := [Vector3(25, 17.5, 57), Vector3(37, 14, 56), Vector3(13, 15, 55)]
const SHAPES := {coral = "산호빛 꽃", ring = "청록 고리", star = "꿀빛 별"}
const HUES := {coral = Color("#ff7d6e"), teal = Color("#46d3c4"), honey = Color("#ffc857"), violet = Color("#a78bff")}
const HUE_NAME := {coral = "산호빛", teal = "청록빛", honey = "꿀빛", violet = "제비꽃빛"}
const POOL := 6
var main: Node3D
var n: Node3D # the stand
var stage: Node3D
var pool: Array = []
var sea: MeshInstance3D
var lamps: Array = []
var beat := 1.
var plan_of := [] # what the row was worked out from
var row: Array = []
var layers := {}
var looked := ""
var turn := {} # the head being lifted: yaw, pitch, how far
var bar: Control
var asked := {}
var told := {}
var felt := {}
var since_built := false
var rings := {} # who -> when their colour was seen to fall in

func _init(m: Node3D) -> void:
	main = m
func on_today() -> bool:
	var p: Array = main.shared.plan.get(KIND, [])
	return p.size() == 2 and Kst.day() >= p[0] and Kst.day() <= p[1] and not main.shared.now(KIND).is_empty()
func tonight() -> Dictionary:
	return main.shared.now(KIND)
func since(q: Dictionary) -> float:
	return Kst.now() - q.at if q else -1e9

# ---- shapes: points in a circle of one, and their colours
static func points(v: String) -> Array:
	var l := []
	match v:
		"coral":
			for i in 7:
				var e := Wing.edge(0)
				for j in range(0, 28, 2):
					l.append([(Vector2(0, .3) + e[j] / Wing.SPAN * Vector2(.52, .72)).rotated(i * TAU / 7.), HUES.coral])
			for i in 9:
				l.append([Vector2.from_angle(i * TAU / 9.) * .13, HUES.honey])
		"ring":
			for i in 66:
				l.append([Vector2.from_angle(i * TAU / 66.), HUES.teal])
			for i in 40:
				l.append([Vector2.from_angle(i * TAU / 40.) * .58, HUES.teal.lerp(Color.WHITE, .25)])
		"star":
			for i in 10:
				var a := Vector2.from_angle(PI / 2. + i * TAU / 10.) * (1. if i % 2 == 0 else .45)
				var b := Vector2.from_angle(PI / 2. + (i + 1) * TAU / 10.) * (.45 if i % 2 == 0 else 1.)
				for j in 11:
					l.append([a.lerp(b, j / 11.), HUES.honey])
		_:
			for side in [-1., 1.]:
				var P := Wing.petals(v, side)
				var each := maxi(1, ceili(28. * P.size() * 2. / 190.)) # as many for three petals as for eight
				for q in P:
					for j in range(0, 28, each):
						l.append([q[0][j] / 1.12, (q[1] as Color).lerp(Color.from_hsv((q[1] as Color).h, .75, 1.), .7)])
			var far: float = l.reduce(func(a, q): return maxf(a, q[0].length()), 0.) # petals laid right out at the corners
			if far > 1.2:
				l = l.map(func(q): return [q[0] * 1.2 / far, q[1]])
			for i in 7:
				l.append([Vector2(0, -.3 + i * .1), Color("#ffe2b0")])
	return l
static func named(v: String) -> String:
	return SHAPES.get(v, "나비")
static func picture(v: String) -> Image:
	var im := Image.create_empty(96, 96, false, Image.FORMAT_RGBAH)
	im.fill(Color(0, 0, 0, 1))
	for q in points(v):
		var c: Vector2 = (Vector2(q[0].x, -q[0].y) / 1.3 * .5 + Vector2(.5, .5)) * 96.
		for x in range(-3, 4):
			for y in range(-3, 4):
				var p := Vector2i(c) + Vector2i(x, y)
				if p.x >= 0 and p.y >= 0 and p.x < 96 and p.y < 96:
					var f := exp(-(Vector2(p) + Vector2(.5, .5) - c).length_squared() / 3.2) * .8
					var o := im.get_pixelv(p)
					var k: Color = q[1].srgb_to_linear()
					im.set_pixelv(p, Color(maxf(o.r, k.r * f), maxf(o.g, k.g * f), maxf(o.b, k.b * f), 1))
	return im

# ---- the row: [when it opens, shape, where, how large, how bright, how long the water keeps it, whose]
static func rows(q: Dictionary) -> Array:
	var send: Dictionary = q.get("did", {}).get("send", {})
	var who: Array = send.keys()
	var first := []
	for i in 9:
		var of: Array
		if who.is_empty(): # nobody sent anything: three shapes that are everybody's, small, with breath between them
			of = [] if i % 2 else [SHAPES.keys()[(i / 2) % 3], .72, ""]
		elif i < who.size():
			of = [send[who[i]], 1., who[i]]
		else: # the places left over: smaller, and now and then nothing
			of = [] if (i - who.size()) % 3 == 2 else [send[who[i % who.size()]], .7, who[i % who.size()]]
		first.append(of)
	var l := []
	for i in 9:
		var o: Array = first[i]
		if o:
			var at: Vector3 = SKY[1 + i % 2] if who.size() == 2 else SKY[i % 3]
			l.append([LOCK + SLOT * i + RISE, o[0], at + Vector3(0, .5 * sin(i * 2.1), 0), 6.8 * o[1], 1., 2.7, o[2]])
	for i in 9: # and the sea's answer: from the last to the first, low over the water and quieter
		var o: Array = first[8 - i]
		if o:
			var at: Vector3 = SKY[1 + (8 - i) % 2] if who.size() == 2 else SKY[(8 - i) % 3]
			l.append([TURN + SLOT * i + RISE, o[0], Vector3(50. - at.x, 8.4 + .6 * sin(i * 1.7), at.z - 4.), 4.6 * o[1], .6, 3.5, o[2]])
	var f := finale(q)
	for s in [-1., 1.]:
		l.append([FINALE + RISE, "ring" if f != "ring" else "star", SKY[0] + Vector3(s * 15., -6.5, -1.), 3., .7, 2.6, ""])
	l.append([FINALE + RISE, f, SKY[0] + Vector3(0, 1.2, 0), 8.4, 1.1, 4.2, ""])
	return l
static func finale(q: Dictionary) -> String:
	var send: Array = q.get("did", {}).get("send", {}).values()
	return send[absi(str(q.id).hash()) % send.size()] if send else "coral"

func step(dt: float) -> void:
	beat += dt
	var q := tonight()
	var t := since(q)
	_look(dt)
	var seen: bool = main.started and not main.title.visible and not main.shop.inside() and not (main.story and main.story.apart)
	if seen and t > -45. and t < OVER + 20.:
		_show(q, t)
		_folk(t)
	elif stage:
		stage.visible = false
		if t > OVER + 20. or t < -60.:
			stage.queue_free()
			stage = null
			pool = []
			lamps = []
			plan_of = []
			rings = {}
	if bar and (t >= LAST or not seen or main.talking or main.book.visible):
		bar.queue_free()
		bar = null
	if beat < 1.:
		return
	beat = fmod(beat, 1.)
	if (n != null) != on_today() and (main.shop.inside() or main.P.p.distance_to(STAND) > (26. if n else 2.6) or not main.started):
		_lay()
	if not seen or q.is_empty():
		return
	if t > 66.5 and t < 88. and main.P.p.distance_to(SPOT) < 60. and not main.shared.did(q, "see") and asked.get(q.id, 0) < 6:
		asked[q.id] = asked.get(q.id, 0) + 1
		main.shared.ask(q.id, "see", "", func(why):
			if why == "":
				_paper(q))
	if main.talking or main.nap.step != "" or main.story.running() or main.book.visible:
		return
	if t > OPEN and t < 0. and told.get("day") != q.day:
		told.day = q.day
		main.toast("%s에 낚시 기록소 앞 바다에서 불꽃이 떠요" % Year.hour(Kst.clock(q.at)))
	elif t > -25. and t < 0. and told.get("soon") != q.id and main.P.p.distance_to(SPOT) < 24.:
		told.soon = q.id
		main.toast("곧 시작해요. 바다가 한 박자 늦게 대답할 거예요")

func _build() -> void:
	since_built = false
	stage = Node3D.new()
	main.add_child(stage)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	for i in POOL:
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = MultiMesh.new()
		mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mm.multimesh.use_colors = true
		mm.multimesh.use_custom_data = true
		mm.multimesh.mesh = quad
		mm.multimesh.instance_count = 260
		for j in 260:
			mm.multimesh.set_instance_transform(j, Transform3D())
		var mt := ShaderMaterial.new()
		mt.shader = preload("res://shaders/bloom.gdshader")
		mm.material_override = mt
		mm.custom_aabb = AABB(Vector3(-14, -24, -14), Vector3(28, 40, 28))
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mm.visible = false
		stage.add_child(mm)
		pool.append({n = mm, m = mt, i = -1})
	sea = MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(84, 52)
	sea.mesh = pl
	sea.position = Vector3(26, .11, 41)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ms := ShaderMaterial.new()
	ms.shader = preload("res://shaders/answer.gdshader")
	ms.render_priority = 2
	ms.set_shader_parameter("waves", preload("res://shaders/water.res"))
	sea.material_override = ms
	stage.add_child(sea)
	for i in 9: # little lamps set on the water
		var o := Goods.make("waterlamp")
		stage.add_child(o)
		o.position = Vector3(10. + i * 4., 0., 37. + 7. * absf(sin(i * 2.3)))
		var g := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = .1
		b.height = .22
		g.mesh = b
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_color = Color(1.9, 1.25, .62)
		g.material_override = gm
		g.position.y = .2
		o.add_child(g)
		lamps.append(o)
func low() -> bool:
	return main.sky.get("quality") == 2 if "quality" in main.sky else false
func _fill(p: Dictionary, o: Array, i: int) -> void:
	p.i = i
	var mm: MultiMesh = p.n.multimesh
	var pts := points(o[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 977 + 5
	var few := low()
	var j := 0
	for k in mini(pts.size(), 200):
		if few and k % 2:
			continue
		mm.set_instance_custom_data(j, Color(pts[k][0].x, pts[k][0].y, rng.randf(), 0.))
		mm.set_instance_color(j, pts[k][1])
		j += 1
	for k in 12 if few else 40:
		var b: Array = pts[rng.randi() % pts.size()]
		var at: Vector2 = b[0] * rng.randf_range(.7, 1.08)
		mm.set_instance_custom_data(j, Color(at.x, at.y, rng.randf(), 1.))
		mm.set_instance_color(j, b[1])
		j += 1
	for k in 7:
		mm.set_instance_custom_data(j, Color(0, 0, k / 7., 2.))
		mm.set_instance_color(j, Color.WHITE)
		j += 1
	mm.visible_instance_count = j
	var at: Vector3 = o[2]
	p.n.position = at
	p.n.rotation.y = atan2(SPOT.x - at.x, SPOT.y - at.z) # it turns its face to the walk
	p.m.set_shader_parameter("size", o[3])
	p.m.set_shader_parameter("high", at.y - .3)
	p.m.set_shader_parameter("soft", o[4] * (.6 if Prefs.now.calm else 1.))
	p.m.set_shader_parameter("calm", 1. if Prefs.now.calm else 0.)
func _show(q: Dictionary, t: float) -> void:
	if stage == null:
		_build()
	stage.visible = true
	var key: Array = [q.id, q.did.get("send", {}).duplicate(), Prefs.now.calm, low()]
	if plan_of != key:
		plan_of = key
		row = rows(q)
		for p in pool:
			p.i = -1
		layers = {}
		var im: Array[Image] = []
		for o in row:
			if not layers.has(o[1]):
				layers[o[1]] = im.size()
				im.append(picture(o[1]))
		var ta := Texture2DArray.new()
		ta.create_from_images(im)
		sea.material_override.set_shader_parameter("shapes", ta)
		sea.material_override.set_shader_parameter("calm", 1. if Prefs.now.calm else 0.)
	var ms: ShaderMaterial = sea.material_override
	var spot := PackedVector4Array()
	var what := PackedVector4Array()
	for i in POOL:
		spot.append(Vector4.ZERO)
		what.append(Vector4(-1, 0, 0, 1))
	for p in pool:
		if p.i >= 0 and (t < row[p.i][0] - .8 or t > row[p.i][0] + 5.):
			p.i = -1
			p.n.visible = false
	for i in row.size():
		var o: Array = row[i]
		var age: float = t - o[0]
		if age < -.75 or age > 5.:
			continue
		var have: Array = pool.filter(func(p): return p.i == i)
		if have.is_empty():
			have = pool.filter(func(p): return p.i < 0)
			if have.is_empty():
				continue
			_fill(have[0], o, i)
		have[0].n.visible = age < 3.4
		have[0].m.set_shader_parameter("age", age)
		var k := pool.find(have[0])
		spot[k] = Vector4(o[2].x, o[2].y, o[2].z, o[3])
		what[k] = Vector4(age - LATE if age >= LATE else -1., layers[o[1]], (1.5 if t < TURN or t > FINALE else 1.9) * (.6 if low() else 1.), o[5] * (1.35 if o[6] == main.me.who else 1.))
	ms.set_shader_parameter("spot", spot)
	ms.set_shader_parameter("what", what)
	ms.set_shader_parameter("time", fmod(t + 60., 600.))
	var ring := PackedVector4Array()
	var wave: Dictionary = q.did.get("wave", {})
	var i := 0
	for w in wave: # each falls in once when it is given, and once more in the quiet at the end
		if not rings.has(w):
			rings[w] = t if since_built else t - 60. # what was given before you came has fallen already
		var again := t - REST - i * 1.5
		var c: Color = HUES.get(wave[w], HUES.honey)
		ring.append(Vector4(c.r, c.g, c.b, again if again >= 0. else t - rings[w] if rings[w] <= t and t < LAST + 6. else -1.))
		i += 1
	since_built = true
	while ring.size() < 12:
		var pale := t - REST - ring.size() * 1.5
		ring.append(Vector4(.8, .85, .9, pale if wave.is_empty() and ring.size() < 5 else -1.) * Vector4(.5, .5, .5, 1.))
	ms.set_shader_parameter("ring", ring)
	var up := clampf(minf((t + 45.) / 40., (OVER + 18. - t) / 14.), 0., 1.)
	for k in lamps.size():
		var u := clampf(up * lamps.size() - k, 0., 1.)
		lamps[k].visible = u > .01
		lamps[k].scale = Vector3.ONE * maxf(.01, u) * 3.
		lamps[k].position.y = .02 + .04 * sin(t * 1.1 + k * 1.9)
		lamps[k].rotation = Vector3(.05 * sin(t * .9 + k), k * 1.3 + .1 * sin(t * .3 + k), .05 * cos(t * .8 + k * 2.))

# ---- the stand: a table with paper, and a bowl of water to try a shape over
func _lay() -> void:
	if n:
		n.queue_free()
		n = null
		Place.drop_solid("lightstand")
		return
	n = Goods.make("lightstand")
	main.add_child(n)
	n.position = Vector3(STAND.x, Place.walk_y(STAND.x, STAND.y), STAND.y)
	n.rotation.y = .5
	Place.put_solid("lightstand", [STAND.x, STAND.y, .5, 0., 0.])
func near() -> bool:
	return n != null and main.P.p.distance_to(STAND) < 1.7
func offer() -> Array:
	if main.shop.inside() or not on_today():
		return []
	var q := tonight()
	var t := since(q)
	if t >= LOCK and t < LAST and not main.shared.did(q, "wave") and bar == null and (near() or main.P.p.distance_to(SPOT) < 6.5 and looked == q.id):
		return ["lights", "물결에 색 보태기"]
	if near():
		return ["lights", "하늘에 보낼 모양 고르기"]
	if t > -25. and t < REST and looked != q.id and main.P.p.distance_to(SPOT) < 6.5:
		return ["lights", "바다 쪽 바라보기"]
	return []
func pressed() -> void:
	var o := offer()
	if o.is_empty():
		return
	main.stop()
	if o[1].begins_with("물결"):
		_waves()
	elif o[1].begins_with("바다"):
		looked = tonight().id
		var to: Vector2 = Vector2(SKY[0].x, SKY[0].z) - main.P.p
		turn = {yaw = atan2(to.x, to.y) + PI, pitch = -.03, u = 0.}
		main.face(main.P, main.P.p + to)
	else:
		main.face(main.P, STAND)
		main.play._work("drawer", func(): pass, .5)
		main.play.job.after = func(): LightsPage.open(main)
## Who stands by the bay turns to it, and once when all of it opens and once when the water has it something comes over them, each in their own way. Nobody is brought here for it.
func gaze(p: Dictionary) -> bool:
	return stage != null and stage.visible and p.act == "idle" and p.get("v", 0.) < .1 and p.p.distance_to(SPOT) < 30. and since(tonight()) > LOCK and since(tonight()) < OVER
func _folk(t: float) -> void:
	for p in main.crowd:
		if not gaze(p) or main.talking and main.mate.who == p.who or main.story.busy_with(p.who) or p.fig.feel != "":
			continue
		var late: float = .2 + absi(p.who.hash()) % 100 / 60. # not all in one breath
		for k in [["sky", LOCK + RISE], ["sea", FINALE + RISE + LATE]]:
			if t > k[1] + late and t < k[1] + late + 1.5 and felt.get(p.who) != tonight().id + k[0]:
				felt[p.who] = tonight().id + k[0]
				Feel.on(p.who, p.fig, "gasp" if k[0] == "sky" else ["clap", "joy", "hooray"][absi(p.who.hash()) % 3])
## The head goes up once because you asked for it; the first move of your own hand ends it.
func _look(dt: float) -> void:
	var there: bool = looked != "" and looked == tonight().get("id") and since(tonight()) < OVER and main.P.p.distance_to(SPOT) < 7.5 and main.P.v < .3 and not main.talking and not main.shop.inside()
	main.c.bay = lerpf(main.c.get("bay", 0.), 1. if there else 0., 1. - exp(-dt * 2.2))
	if turn.is_empty():
		return
	var c: Dictionary = main.c
	if turn.has("was") and (absf(angle_difference(c.yaw, turn.was[0])) > .002 or absf(c.pitch - turn.was[1]) > .002):
		turn = {}
		return
	turn.u += dt
	var k := 1. - exp(-dt * 3.4)
	c.yaw = lerp_angle(c.yaw, turn.yaw, k)
	c.pitch = lerpf(c.pitch, turn.pitch, k)
	turn.was = [c.yaw, c.pitch]
	if turn.u > 2.4:
		turn = {}
## Four colours along the lower edge: the sky stays free.
func _waves() -> void:
	var q := tonight()
	bar = PanelContainer.new()
	bar.name = "WaveBar"
	bar.add_theme_stylebox_override("panel", Hud.flat(Color("#fbf3e1"), 26, Vector2(20, 12)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	bar.add_child(h)
	for k in HUES:
		var b := Button.new()
		b.name = "Wave_" + k
		b.text = HUE_NAME[k]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(132, 54)
		b.add_theme_font_override("font", main.hud.ui)
		b.add_theme_font_size_override("font_size", 20)
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, Hud.flat(HUES[k].lerp(Color.WHITE, .35 if s == "normal" else .15), 18, Vector2(10, 6)))
		for s in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(s, Color("#3c2f2a"))
		b.pressed.connect(func():
			main.shared.ask(q.id, "wave", k, func(why): main.toast("%s 물결이 퍼져요" % HUE_NAME[k] if why == "" else "물결은 벌써 바다로 갔어요" if why == "not the hour" else "섬에 닿지 않았어요. 잠시 뒤에 다시 해 봐요"))
			if bar:
				bar.queue_free()
				bar = null)
		h.add_child(b)
	main.hud.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 96)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH

# ---- what stays
## A paper that has lain on that water: one for each year, and the last shape of your own is the one on it.
func _paper(q: Dictionary) -> void:
	var r: Dictionary = main.purse.mine()
	if not r.has("deeds"):
		r.deeds = {}
	var id := "paper-%d" % Kst.date(q.day).year
	var now := tonight() if tonight().get("id") == q.id else q
	var mine: String = now.did.get("send", {}).get(main.me.who, "")
	if mine or not r.deeds.has(id):
		var fresh: bool = not r.deeds.has(id)
		r.deeds[id] = {v = mine if mine else finale(now), with = now.did.get("wave", {}).values(), day = q.day}
		main.keep()
		if fresh:
			main.toast("물결 종이 한 장이 수첩에 끼워졌어요")
func _once(who: String, k: String) -> bool:
	return not main.bond.of(who).said.has(k)
func opening(who: String) -> Array:
	var r: Dictionary = main.purse.mine().get("deeds", {})
	var y: int = Kst.date().year
	if who == "mongeul": # the day after, and only to somebody who was there
		var l: Array = r.keys().filter(func(id): return id.begins_with("lights-%d-" % (Kst.day() - 1)))
		if l and _once(who, "lights%d" % (Kst.day() - 1)):
			var v := ""
			for id in l:
				v = r[id].v.get_slice("/", 0) if r[id].v.get_slice("/", 0) else v
			return ["lights%d" % (Kst.day() - 1), ["어제 네 %s, 물에선 %s." % ["나비" if not SHAPES.has(v) else {coral = "꽃", ring = "고리", star = "별"}[v], "날개가 더 컸어" if not SHAPES.has(v) else "더 컸어"] if v else "어제 불꽃 봤지? 난 물만 봤어. 목이 덜 아파."]]
	if not on_today() or main.shop.inside():
		return []
	var t := since(tonight())
	match who:
		"mongeul":
			if not r.has(FoldPage.id()) and _once(who, "fold%d" % y):
				return ["fold%d" % y, ["봄에 못 왔어? 그럼 지금 접자. 아직 여름이잖아.", "기록소 앞에 종이 있어."]]
		"gabung":
			if t > OPEN and t < OVER and _once(who, "lights%d" % y):
				return ["lights%d" % y, ["거기서 반 발만 이쪽. 물속에 뜨는 것도 보여."]]
		"lux":
			if t > OPEN and t < LAST and _once(who, "lights%d" % y):
				return ["lights%d" % y, ["고르기 어렵지? 난 눈 감고 하나 집었어."]]
		"miku":
			if t > LOCK and t < REST and _once(who, "hush%d" % y):
				return ["hush%d" % y, ["쉿, 바다 차례야."]]
			if t >= REST and t < 1800. and _once(who, "lights%d" % y):
				return ["lights%d" % y, ["쟤, 박자 늦는 줄 알았는데 내 뒤에 화음 넣네!"]]
	return []
