class_name Room extends Node3D
## The inside of a shop: the baked shapes, its lights, the clothes that hang there.
var info: Dictionary
var env := Environment.new()
var sun := DirectionalLight3D.new()
var lamps: Array = [] # [light, how strong]
static var pane: ShaderMaterial
static var over: Sky # the island's own sky, over every room

func _init(id: String, isle: Island) -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://baked/rooms.json"))[id]
	var shell := (load("res://baked/room-%s.scn" % id) as PackedScene).instantiate()
	for n in shell.get_children():
		var k: String = n.get_meta("k")
		if k == "wall":
			n.set_meta("k", "clay")
			n.set_meta("wall", true)
		elif k == "stand":
			n.set_meta("k", "metal")
			n.set_meta("stand", true)
		elif k.begins_with("mirror"):
			n.set_meta("k", "clay")
			n.set_meta("mirror", int(k.trim_prefix("mirror")) - 1)
	isle.dress(shell)
	for n in shell.get_children():
		if n.get_meta("k") == "paper": # every pane looks out on the island
			if pane == null:
				pane = ShaderMaterial.new()
				pane.shader = preload("res://shaders/window.gdshader")
			n.material_override = pane
		if n.has_meta("wall"):
			n.layers = 4 # a mirror's eye stands behind the wall and must see through it
		elif n.has_meta("mirror"):
			_mirror(n, info.mirrors[n.get_meta("mirror")])
	add_child(shell)
	for g in info.glows:
		_lamp(Vector3(g[0], g[1], g[2]), g[3], g[4], Color("#ffd9a0"))
	if info.fire:
		_lamp(Vector3(info.fire[0], info.fire[1], info.fire[2]), 3.2, 2.2, Color("#ff9a4a"))
	# daylight falls in where the roof and the near wall are cut away
	sun.rotation = Vector3(-.98, .42, 0)
	sun.light_color = Color("#fff0d8")
	sun.light_energy = .8
	sun.shadow_enabled = true
	sun.shadow_blur = 2.4
	sun.directional_shadow_max_distance = 40.
	add_child(sun)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#efe3cf")
	env.background_energy_multiplier = 1.3
	if over:
		env.background_mode = Environment.BG_SKY
		env.background_energy_multiplier = 1.
		env.sky = over
		env.fog_enabled = true # the far trees go soft
		env.fog_density = .0035
		env.fog_sky_affect = 0.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffeedd")
	env.ambient_light_energy = .8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.1
	env.glow_enabled = true
	env.glow_intensity = .3
	env.glow_hdr_threshold = 1.5
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true
	env.ssao_radius = .6
	env.ssao_intensity = 1.9
	env.ssil_enabled = true
	env.ssil_radius = 2.5
	env.ssil_intensity = .7
	_live()
	var shop := ["t_marine", "t_burgundy", "t_linen", "t_vest", "t_cable", "t_barn"]
	for i in info.rails.size(): # what the shop really sells, on the rail
		var q: Array = info.rails[i]
		var m := garment(shop[i % shop.size()], "top")
		m.rotation.y = -PI / 2 + .5
		m.position = Vector3(q[0], q[1] - .12 - m.mesh.get_aabb().end.y, q[2])
		add_child(m)
	for i in info.forms.size():
		var q: Array = info.forms[i]
		for p in [[["t_blouse", "b_wrap"], ["t_ribbon", "b_cotton"]][i % 2]]:
			for k in 2:
				var m := garment(p[k], ["top", "bottom"][k])
				m.rotation.y = q[2]
				m.position = Vector3(q[0], .42, q[1])
				add_child(m)

## What moves in the room or can change: fish under the floor, steam, things in pots and in glass cases.
var swims: Array = []
var puffs: Array = []
var pond: Pond # fresh water under the floor, with what was given in it
var cases := {} # kind -> [the stand's place, what stands there now]
func _live() -> void:
	var more: Dictionary = info.get("more", {})
	for q in more.get("fish", []): # x, y, z, how wide a round, kind, how long, where it starts
		var f := Fish.make(q[4])
		f.scale = Vector3.ONE * q[5]
		add_child(f)
		swims.append([f, Vector3(q[0], q[1], q[2]), q[3], float(q[6])])
	if more.has("pool"): # a round pane to stand on, with water under it
		var n := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = more.pool[2]
		c.bottom_radius = more.pool[2]
		c.height = .01
		c.radial_segments = 64
		n.mesh = c
		n.position = Vector3(more.pool[0], -.005, more.pool[1])
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(.72, .92, .95, .13)
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.roughness = .08
		n.material_override = mt
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		if more.pool.size() > 3:
			mt.albedo_color = Color(.72, .93, .9, .07)
			mt.roughness = .3 # the lamp is not to lie in it like an egg
			mt.metallic_specular = .25
			pond = Pond.new(more.pool[2], more.pool[3])
			pond.position = Vector3(more.pool[0], 0, more.pool[1])
			add_child(pond)
	for q in more.get("steam", []):
		for i in 5:
			var b := Feel.ball(.05, "#fffffe", true)
			(b.material_override as StandardMaterial3D).albedo_color.a = .2
			add_child(b)
			puffs.append([b, Vector3(q[0], q[1], q[2]), i / 5., q[3] if q.size() > 3 else 1.])
	for q in more.get("goods", []): # kind, x, y, z, size
		var n := Goods.make(q[0])
		n.position = Vector3(q[1], q[2], q[3])
		n.scale = Vector3.ONE * q[4]
		add_child(n)
	for q in more.get("cases", []): # x, y, z, which way, kind
		cases[q[4]] = [Vector3(q[0], q[1], q[2]), float(q[3]), null]
var clock := 0.
func stir(dt: float) -> void:
	clock += dt
	if pond:
		pond.step(dt)
	for q in swims:
		var a: float = clock * .32 / q[2] * (1. if q[0].kind != "crucian" else -1.) + q[3]
		var way := 1. if q[0].kind != "crucian" else -1.
		q[0].position = q[1] + Vector3(cos(a) * q[2], .05 * sin(clock * .8 + q[3]), sin(a) * q[2])
		q[0].rotation.y = atan2(-sin(a) * way, cos(a) * way)
		q[0].swim(dt, .5, .55)
	for q in puffs:
		var o := fposmod(clock * .28 + q[2], 1.)
		q[0].position = q[1] + Vector3(sin(clock * 1.1 + q[2] * 9.) * .05 * (1. + o * 2.), o * .8 * q[3], cos(clock * .9 + q[2] * 7.) * .03)
		q[0].scale = Vector3.ONE * maxf(.01, sin(o * PI) * (.7 + o)) * q[3]
## Puts what was given to the museum on its stand.
func fill(given: Dictionary) -> void:
	if pond:
		pond.fill(Pond.of(given.keys(), "fresh"))
	for k in cases:
		if not given.has(k) and cases[k][2] != null: # an older book was opened again, or another island's
			cases[k][2].get_parent().queue_free()
			cases[k][2] = null
		if given.has(k) and cases[k][2] == null:
			var n := Goods.make(k)
			var hold := Node3D.new() # as large as the glass allows, its foot on the stand
			hold.add_child(n)
			var b := _size(n)
			var fit := minf(3.2, minf(.36 / maxf(b.size.x, b.size.z), .32 / maxf(b.size.y, .01)))
			n.position = Vector3(-b.get_center().x, -b.position.y, -b.get_center().z)
			hold.scale = Vector3.ONE * fit
			hold.position = cases[k][0] + Vector3(0, -.05, 0)
			hold.rotation.y = cases[k][1]
			add_child(hold)
			cases[k][2] = n

static func _size(n: Node3D, t := Transform3D.IDENTITY) -> AABB:
	var o := AABB()
	for c in n.get_children():
		if c is Node3D:
			var u: Transform3D = t * c.transform
			var b := _size(c, u)
			if c is MeshInstance3D and c.mesh:
				b = b.merge(u * c.mesh.get_aabb()) if b.has_volume() else u * c.mesh.get_aabb()
			if b.size != Vector3.ZERO:
				o = o.merge(b) if o.size != Vector3.ZERO else b
	return o
## A real mirror: a second eye on the other side of the glass, drawn flipped.
var eyes: Array = []
func _mirror(n: MeshInstance3D, m: Array) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(1280, 720)
	v.msaa_3d = Viewport.MSAA_4X
	v.use_hdr_2d = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var c := Camera3D.new()
	c.cull_mask = 1 | 2
	c.environment = env.duplicate()
	c.environment.background_color = Color("#ecc9c1")
	c.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR # the room's own eye does the toning, once
	c.environment.adjustment_enabled = false
	c.environment.ssao_enabled = false
	c.environment.ssil_enabled = false
	c.environment.glow_enabled = false
	v.add_child(c)
	add_child(v)
	var mt := ShaderMaterial.new()
	mt.shader = Shader.new()
	mt.shader.code = """shader_type spatial; render_mode unshaded; uniform sampler2D seen : filter_linear; uniform float live = 0.; varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() { // from further off only the sheen of glass; close by, you
	float g = fract((at.x + at.y * .55) * 1.1);
	vec3 sheen = mix(vec3(.62, .7, .72), vec3(.86, .9, .9), smoothstep(.0, 2., at.y)) + .1 * smoothstep(.3, .34, g) * smoothstep(.52, .48, g) + .07 * smoothstep(.58, .6, g) * smoothstep(.66, .64, g);
	ALBEDO = sheen;
	if (live > 0.) { // before it was drawn for the first time the picture holds anything at all, even what is no number: never let that through
		vec3 s = texture(seen, vec2(1. - SCREEN_UV.x, SCREEN_UV.y)).rgb;
		if (all(greaterThanEqual(s, vec3(0.))) && all(lessThan(s, vec3(64.)))) { ALBEDO = mix(sheen, s * vec3(1.4, 1.45, 1.43) + vec3(.02), live); }
	} }"""
	mt.set_shader_parameter("seen", v.get_texture())
	n.material_override = mt
	n.layers = 4
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eyes.append([c, Vector3(m[0], m[1], m[2]), Vector3(sin(m[3]), 0, cos(m[3])), v, mt, 0.])

## Keeps every mirror's eye opposite yours.
func watch(cam: Camera3D) -> void:
	for e in eyes:
		var n: Vector3 = e[2]
		var t := global_transform.affine_inverse() * cam.global_transform
		var at := t.origin - 2. * n * n.dot(t.origin - e[1])
		var f := -t.basis.z
		var u := t.basis.y
		e[0].fov = cam.fov
		e[0].global_transform = global_transform * Transform3D(Basis(), at).looking_at(at + f - 2. * n * n.dot(f), u - 2. * n * n.dot(u))

## A mirror draws the room once more, so it only wakes when you come close to it.
func near(p: Vector2, close: bool, dt: float) -> void:
	for e in eyes:
		var d := p.distance_to(Vector2(e[1].x, e[1].z))
		e[5] = move_toward(e[5], 1. if d < (4.4 if close else 3.6) else 0., dt * 2.5)
		e[4].set_shader_parameter("live", e[5])
		var to := SubViewport.UPDATE_ALWAYS if e[5] > 0. or d < (4.6 if close else 3.8) else SubViewport.UPDATE_DISABLED
		if e[3].render_target_update_mode != to:
			e[3].render_target_update_mode = to
func sleep(yes: bool) -> void:
	visible = not yes
	for e in eyes:
		e[5] = 0.
		e[3].render_target_update_mode = SubViewport.UPDATE_DISABLED
func fine(q: int) -> void:
	env.ssao_enabled = q < 2
	env.ssil_enabled = q == 0
	for e in eyes:
		e[3].size = [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(640, 360)][q]
	for i in lamps.size():
		lamps[i][0].shadow_enabled = i < [9, 2, 0][q]
## Day, dusk and night: daylight sinks away and the lamps take over. Rain only dims it.
func hour(night: float, rain: float) -> void:
	sun.light_energy = 1. * (1. - .88 * night) * (1. - .3 * rain)
	sun.light_color = Color("#fff0d8").lerp(Color("#8fa6e0"), night)
	env.background_color = Color("#efe3cf").lerp(Color("#c9cfd2"), rain * .6).lerp(Color("#e6b58f"), smoothstep(0., .45, night)).lerp(Color("#3f4350"), smoothstep(.55, 1., night)) # cream, apricot, dark blue
	env.fog_light_color = Color("#dfe9e4").lerp(Color("#e9b590"), smoothstep(0., .45, night)).lerp(Color("#2c3a5c"), smoothstep(.55, 1., night)).lerp(Color("#b9c4c8"), rain * .6)
	env.ambient_light_color = Color("#ffeedd").lerp(Color("#f3cfae"), night)
	env.ambient_light_energy = lerpf(.66, .5, night)
	for l in lamps:
		l[0].light_energy = l[1] * lerpf(1., 1.75, night)

func _lamp(at: Vector3, r: float, e: float, c: Color) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = r
	l.light_energy = e * .55
	l.light_color = c
	l.light_size = .15
	l.shadow_enabled = true
	add_child(l)
	lamps.append([l, l.light_energy])

static func garment(id: String, slot: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = load("res://people/%s-%s.res" % [Figure.kit.stand.get(id, id), slot])
	var tex: Array = m.mesh.get_meta("tex")
	for i in tex.size():
		var mt := ShaderMaterial.new()
		mt.shader = preload("res://shaders/doll.gdshader")
		mt.set_shader_parameter("tex", tex[i])
		mt.set_shader_parameter("lift", .08)
		m.set_surface_override_material(i, mt)
	return m
