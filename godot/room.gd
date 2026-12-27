class_name Room extends Node3D
## The inside of a shop: the baked shapes, its lights, the clothes that hang there. A draft; the game does not open it yet.
var info: Dictionary
var env := Environment.new()

func _init(id: String, isle: Island) -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://baked/rooms.json"))[id]
	var shell := (load("res://baked/room-%s.scn" % id) as PackedScene).instantiate()
	for n in shell.get_children():
		var k: String = n.get_meta("k")
		if k == "wall":
			n.set_meta("k", "clay")
			n.set_meta("wall", true)
		elif k.begins_with("mirror"):
			n.set_meta("k", "clay")
			n.set_meta("mirror", int(k.trim_prefix("mirror")) - 1)
	isle.dress(shell)
	for n in shell.get_children():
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
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.98, .42, 0)
	sun.light_color = Color("#fff0d8")
	sun.light_energy = .8
	sun.shadow_enabled = true
	sun.shadow_blur = 2.4
	sun.directional_shadow_max_distance = 40.
	add_child(sun)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#efe3cf")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffeedd")
	env.ambient_light_energy = .8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.03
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

## A real mirror: a second eye on the other side of the glass, drawn flipped.
var eyes: Array = []
func _mirror(n: MeshInstance3D, m: Array) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(1600, 900)
	v.msaa_3d = Viewport.MSAA_4X
	v.use_hdr_2d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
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
	mt.shader.code = "shader_type spatial; render_mode unshaded; uniform sampler2D seen : filter_linear; void fragment() { ALBEDO = texture(seen, vec2(1. - SCREEN_UV.x, SCREEN_UV.y)).rgb * vec3(1.4, 1.45, 1.43) + vec3(.02); }"
	mt.set_shader_parameter("seen", v.get_texture())
	n.material_override = mt
	n.layers = 4
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eyes.append([c, Vector3(m[0], m[1], m[2]), Vector3(sin(m[3]), 0, cos(m[3]))])

## Keeps every mirror's eye opposite yours.
func watch(cam: Camera3D) -> void:
	for e in eyes:
		var n: Vector3 = e[2]
		var t := cam.global_transform
		var at := t.origin - 2. * n * n.dot(t.origin - e[1])
		var f := -t.basis.z
		var u := t.basis.y
		e[0].fov = cam.fov
		e[0].global_transform = Transform3D(Basis(), at).looking_at(at + f - 2. * n * n.dot(f), u - 2. * n * n.dot(u))

func _lamp(at: Vector3, r: float, e: float, c: Color) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = r
	l.light_energy = e * .55
	l.light_color = c
	l.light_size = .15
	l.shadow_enabled = true
	add_child(l)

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
