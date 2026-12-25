class_name Atmosphere extends Node3D
## Hour and weather, and what Godot does with them: bounced light, fog that
## catches the lamps, reflections in puddles, rain that stops at the eaves.
const TIMES := {
	day = {dir = Vector3(-.62, .86, .5), sun = "#ffeccb", si = 2.1, amb = "#cfe2ee", ak = .95, top = "#a5cfe0", bot = "#eeeadb", glow = 0., lit = 1., fog = .0, ex = 1.},
	dusk = {dir = Vector3(-.93, .4, .42), sun = "#ffa564", si = 3.1, amb = "#93a4dc", ak = .62, top = "#7e7fa8", bot = "#f0ae82", glow = .55, lit = .72, fog = .003, ex = 1.05},
	night = {dir = Vector3(.5, .88, .32), sun = "#8fb0ff", si = .6, amb = "#4668b4", ak = .24, top = "#0c1428", bot = "#22385a", glow = 1., lit = .2, fog = .006, ex = .92},
}
var time := "day"
var weather := "clear"
var w := {day = 1., dusk = 0., night = 0.}
var rain := 0.
var snowing := 0.
var snow := 0.
var wet := 0.
var glow := 0.
var clock := 0.
var quality := 0
var env := Environment.new()
var sky_mat := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var lamps: Array[OmniLight3D] = []
var fill := OmniLight3D.new()
var flakes: GPUParticles3D
var drops: GPUParticles3D
var cam_attr := CameraAttributesPractical.new()
var shapes: Shapes

func setup(sh: Shapes) -> void:
	shapes = sh
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	var sk := Sky.new()
	sk.sky_material = sky_mat
	sk.radiance_size = Sky.RADIANCE_SIZE_128
	sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.1
	env.glow_enabled = true
	env.glow_intensity = .7
	env.glow_bloom = .04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_radius = .7
	env.ssao_intensity = 2.2
	env.ssil_radius = 3.
	env.ssil_intensity = .8
	env.ssr_max_steps = 48
	env.ssr_fade_in = .1
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = .45
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = .15
	env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.sdfgi_energy = 1.05
	env.volumetric_fog_length = 48.
	env.volumetric_fog_gi_inject = .5
	env.volumetric_fog_ambient_inject = .1
	env.volumetric_fog_sky_affect = 0.
	env.volumetric_fog_anisotropy = .35
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.light_angular_distance = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 60.
	sun.shadow_bias = .04
	sun.shadow_normal_bias = 1.2
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(sun)
	# Every lamp is a real light here.
	for l in sh.info.lamps:
		_lamp(Vector3(l[0], l[1] - .22, l[2]), 6.5, 1.5, true)
	for i in 5:
		_lamp(Vector3(-1.2 + i * 2.2, 2.45, -4.5), 4.6, .55, false)
	for i in 4:
		_lamp(Vector3(8.6 + i * .38, 2.45, -3. + i * 2.2), 4.6, .5, false)
	_lamp(Vector3(-6, 1.9, -5.0), 9., 3.6, true)
	_lamp(Vector3(9.2, 1.9, -5.7), 6., 1.7, false)
	_lamp(Vector3(8.6, 2.2, 2.65), 6., 2.4, true)
	_lamp(Vector3(-.9, 1.14, -5.35), 4., .8, false)
	flakes = _fall(5200, Vector3(15, .1, 14), 7.5, .017, false)
	drops = _fall(2200, Vector3(14, .1, 13), .75, .012, true)
	var hf := GPUParticlesCollisionHeightField3D.new()
	hf.size = Vector3(37, 14, 29)
	hf.position = Vector3(0, 5, 0)
	hf.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	add_child(hf)
	_steam(Vector3(sh.info.steam[0], sh.info.steam[1], sh.info.steam[2]), .45, 26)
	_steam(Vector3(sh.info.chimney[0], sh.info.chimney[1], sh.info.chimney[2]), .12, 18)
	fill.omni_range = 9.
	fill.omni_attenuation = 1.
	fill.light_color = Color("#c9d4ff")
	fill.light_specular = 0.
	fill.light_volumetric_fog_energy = 0.
	add_child(fill)
	set_quality(0)

func _lamp(p: Vector3, r: float, e: float, sh: bool) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = r
	l.omni_attenuation = 1.25
	l.light_color = Color("#ffb066")
	l.light_size = .12
	l.shadow_enabled = sh
	l.shadow_bias = .05
	l.light_volumetric_fog_energy = 2.2
	l.light_specular = .15
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.shadow_caster_mask = 1
	l.set_meta("e", e)
	l.set_meta("sh", sh)
	add_child(l)
	lamps.append(l)

func _dot(soft: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.set_offset(0, soft)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(.5, .5)
	t.fill_to = Vector2(.5, 0.)
	t.width = 64
	t.height = 64
	return t

func _fall(n: int, ext: Vector3, life: float, size: float, is_rain: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.visibility_aabb = AABB(Vector3(-20, -14, -18), Vector3(40, 28, 36))
	p.local_coords = false
	p.emitting = false
	p.collision_base_size = .01
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = ext
	m.gravity = Vector3.ZERO
	m.direction = Vector3(.12, -1, 0)
	m.spread = 1. if is_rain else 9.
	m.initial_velocity_min = 13. if is_rain else 1.1
	m.initial_velocity_max = 16. if is_rain else 1.9
	m.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	m.scale_min = .6
	m.scale_max = 1.5
	if not is_rain:
		m.turbulence_enabled = true
		m.turbulence_noise_strength = .35
		m.turbulence_noise_scale = 3.
		m.turbulence_influence_min = .01
		m.turbulence_influence_max = .035
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(size, .3) if is_rain else Vector2(size * 2., size * 2.)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_texture = _dot(.35 if is_rain else .4)
	s.albedo_color = Color(.85, .92, 1., .22 if is_rain else .95)
	s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if is_rain else BaseMaterial3D.BILLBOARD_PARTICLES
	s.billboard_keep_scale = true
	s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if not is_rain else BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = s
	p.draw_pass_1 = q
	add_child(p)
	return p

func _steam(at: Vector3, spread: float, n: int) -> void:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 4.2
	p.preprocess = 4.
	p.position = at
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(spread, .02, .12)
	m.direction = Vector3(.15, 1, 0)
	m.spread = 8.
	m.gravity = Vector3(.05, .03, 0)
	m.initial_velocity_min = .25
	m.initial_velocity_max = .42
	m.turbulence_enabled = true
	m.turbulence_noise_strength = .25
	var c := Curve.new()
	c.add_point(Vector2(0, .25))
	c.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(.2, Color(1, 1, 1, .3))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(.7, .7)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_texture = _dot(0.)
	s.vertex_color_use_as_albedo = true
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	s.proximity_fade_enabled = true
	s.proximity_fade_distance = .4
	q.material = s
	p.draw_pass_1 = q
	add_child(p)

func set_quality(q: int) -> void:
	quality = q
	var vp := get_viewport()
	env.sdfgi_enabled = q == 0
	env.ssil_enabled = q == 0
	env.ssao_enabled = q < 2
	env.ssr_enabled = q < 2
	env.volumetric_fog_enabled = q < 2
	cam_attr.dof_blur_far_enabled = q < 2
	cam_attr.dof_blur_near_enabled = q < 2
	vp.scaling_3d_scale = [1., 1., .75][q]
	vp.msaa_3d = [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED][q]
	RenderingServer.directional_shadow_atlas_set_size([4096, 2048, 2048][q], false)
	for l in lamps:
		l.shadow_enabled = l.get_meta("sh") and q < 2

func choose(t: String, wt: String, now := false) -> void:
	if t != "":
		time = t
	if wt != "":
		weather = wt
	if now:
		for k in w:
			w[k] = 1. if k == time else 0.
		rain = 1. if weather == "rain" else 0.
		snowing = 1. if weather == "snow" else 0.
		snow = snowing
		wet = rain

func _mix(k: String) -> float:
	var s := 0.
	var n := 0.
	for q in w:
		s += TIMES[q][k] * w[q]
		n += w[q]
	return s / n
func _mixc(k: String) -> Color:
	var s := Color(0, 0, 0)
	var n := 0.
	for q in w:
		s += Color(TIMES[q][k]).srgb_to_linear() * w[q]
		n += w[q]
	s /= n
	s.a = 1.
	return s

func step(dt: float, focus: Vector3, far := 0.) -> void:
	for k in w:
		w[k] = move_toward(w[k], 1. if k == time else 0., dt * .55)
	rain = move_toward(rain, 1. if weather == "rain" else 0., dt * .5)
	snowing = move_toward(snowing, 1. if weather == "snow" else 0., dt * .5)
	snow = move_toward(snow, 1. if weather == "snow" else 0., dt * (.11 if weather == "snow" else .22))
	wet = move_toward(wet, 1. if weather == "rain" else 0., dt * (.28 if weather == "rain" else .07))
	clock += dt
	var dull := maxf(rain, snowing * .3)
	var g0 := _mix("glow")
	glow = clampf(g0 + dull * .3 * (1. - g0), 0., 1.)
	var lit := _mix("lit") * (1. - .22 * dull)
	var d := Vector3.ZERO
	for k in w:
		d += TIMES[k].dir * w[k]
	sun.look_at_from_position(d.normalized() * 30., Vector3.ZERO)
	sun.light_color = _mixc("sun").linear_to_srgb()
	sun.light_energy = _mix("si") * (1. - .72 * dull)
	sun.light_volumetric_fog_energy = 1.2
	var grey := Color("#8d9aa6").srgb_to_linear() * (.3 + .7 * lit)
	var top := _mixc("top").lerp(grey, dull * .6)
	var bot := _mixc("bot").lerp(grey * 1.6, dull * .6)
	sky_mat.set_shader_parameter("top", top.linear_to_srgb())
	sky_mat.set_shader_parameter("bot", bot.linear_to_srgb())
	sky_mat.set_shader_parameter("amb", _mixc("amb").linear_to_srgb())
	sky_mat.set_shader_parameter("amb_k", _mix("ak") * (1. + .35 * dull * lit) * (1.25 if quality > 0 else 1.))
	sky_mat.set_shader_parameter("star", w.night * (1. - dull))
	env.tonemap_exposure = _mix("ex") * (1. - .1 * snow * lit)
	env.volumetric_fog_density = (_mix("fog") + .005 * rain + .003 * snowing) * (1. - .85 * far)
	env.volumetric_fog_albedo = Color(.9, .93, 1.)
	for l in lamps:
		l.light_energy = l.get_meta("e") * 1.9 * glow * glow * (1. - .35 * snow)
		l.visible = glow > .02
	for k in {g_snow = snow, g_wet = wet, g_rain = rain, g_time = clock, g_wind = .5 + rain * .7, g_glow = glow, g_lit = lit}.keys():
		RenderingServer.global_shader_parameter_set(k, {g_snow = snow, g_wet = wet, g_rain = rain, g_time = clock, g_wind = .5 + rain * .7, g_glow = glow, g_lit = lit}[k])
	fill.position = focus + Vector3(1.2, 3.1, 3.8)
	fill.light_energy = 1.1 * w.night * (1. - .6 * snow)
	fill.visible = w.night > .02
	flakes.emitting = snowing > .05
	drops.emitting = rain > .05
	flakes.position = Vector3(focus.x, 9., focus.z)
	drops.position = Vector3(focus.x - .8, 9., focus.z)
