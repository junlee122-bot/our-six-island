class_name Atmosphere extends Node3D
## Hour and weather, and what Godot does with them: bounced light, fog that
## catches the lamps, reflections in puddles, rain that stops at the eaves.
const TIMES := {
	day = {dir = Vector3(-.62, .86, .5), sun = "#ffeccb", si = 2.1, amb = "#cfe2ee", ak = .95, top = "#a5cfe0", bot = "#eeeadb", glow = 0., lit = 1., fog = .0, ex = 1., zen = "#4d9bd8", mid = "#93cdea", rim = "#eaf1ea", cl = "#ffffff", cd = "#b9cbe0", orb = "#fff3d0", at = Vector3(-.62, .62, .5)},
	dusk = {dir = Vector3(-.93, .4, .42), sun = "#ffa564", si = 3.1, amb = "#93a4dc", ak = .62, top = "#7e7fa8", bot = "#f0ae82", glow = .55, lit = .72, fog = .003, ex = 1.05, zen = "#45508f", mid = "#c983a4", rim = "#ffb878", cl = "#ffc3a0", cd = "#86699a", orb = "#ffb066", at = Vector3(-.93, .13, .42)},
	dawn = {dir = Vector3(.8, .42, -.5), sun = "#ffc79a", si = 2.0, amb = "#a9b4dc", ak = .74, top = "#8d97c4", bot = "#f3c3a6", glow = .5, lit = .74, fog = .003, ex = 1.02, zen = "#54699f", mid = "#d9a3b4", rim = "#ffcfa0", cl = "#ffd6c0", cd = "#8d7fae", orb = "#ffd09a", at = Vector3(.9, .1, -.46)}, # only ever borrowed, by a story
	night = {dir = Vector3(.5, .88, .32), sun = "#8fb0ff", si = .6, amb = "#4668b4", ak = .24, top = "#1a2a54", bot = "#22385a", glow = 1., lit = .2, fog = .006, ex = .84, zen = "#0f1b44", mid = "#24407c", rim = "#4c78a8", cl = "#4a639c", cd = "#1c2a58", orb = "#fff4d6", at = Vector3(.5, .5, .32)},
}
var time := "day"
var weather := "clear"
var scene_sky := "" # and its weather
var scene := "" # an hour borrowed by a story: only how it looks here. The island's own clock goes on
var w := {day = 1., dusk = 0., dawn = 0., night = 0.}
var aim := {} # on the island's own clock: how the lights should lie now (Net.light). {}: the hour that was chosen, and nothing between
var orb_k := 1. # the sun goes down and the moon comes up; neither slides across to where the other stood
var mist := 0. # one morning at the pasture: story.gd
var rain := 0.
var snowing := 0.
var snow := 0.
var lie := 0. # and how much of it lies on the island, now or still (season.gd)
var wet := 0.
var glow := 0.
var clock := 0.
var quality := 0
var env := Environment.new()
var sky_mat := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var lamps: Array[OmniLight3D] = []
var fill := OmniLight3D.new()
var beam := SpotLight3D.new()
var pivot := Node3D.new()
var ray := MeshInstance3D.new() # the same light, seen in the air
var flick := 1. # 가붕 can make it blink
var cover := GPUParticlesCollisionHeightField3D.new()
var spots: Array = []
var share_t := 0.
var flakes: GPUParticles3D
var drops: GPUParticles3D
var cam_attr := CameraAttributesPractical.new()

func setup(isle: Island) -> void:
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
	env.sdfgi_min_cell_size = .2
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
	# Far more lamps than lights: the nearest ones are lit for real.
	spots = isle.info.lamps
	for i in 24:
		_lamp()
	beam.spot_range = 70.
	beam.spot_angle = 9.
	beam.spot_attenuation = .6
	beam.light_color = Color("#ffe9b8")
	beam.light_volumetric_fog_energy = 9.
	beam.light_specular = 0.
	for p in isle.info.places:
		if p.id == "lighthouse":
			beam.position = Vector3(p.x, p.get("y", 5.2) + 10.75, p.z) # the lens
	add_child(beam)
	var cone := CylinderMesh.new()
	cone.height = 120.
	cone.top_radius = .42
	cone.bottom_radius = 10.
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 40
	ray.mesh = cone
	ray.rotation.x = PI / 2
	ray.position.z = -60.
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/beam.gdshader")
	ray.material_override = rm
	pivot.add_child(ray)
	add_child(pivot)
	flakes = _fall(5200, Vector3(15, .1, 14), 7.5, .017, false)
	drops = _fall(2200, Vector3(14, .1, 13), .75, .012, true)
	cover.size = Vector3(34, 26, 34)
	cover.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	cover.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	add_child(cover)
	for p in isle.info.smoke:
		_steam(Vector3(p[0], p[1], p[2]), .1, 16)
	var ct: Array = isle.info.marks.cart[0]
	_steam(Vector3(ct[0], ct[1] + 1.5, ct[2]), .4, 24)
	fill.omni_range = 9.
	fill.omni_attenuation = 1.
	fill.light_color = Color("#c9d4ff")
	fill.light_specular = 0.
	fill.light_volumetric_fog_energy = 0.
	add_child(fill)
	set_quality(0)

func _lamp() -> void:
	var l := OmniLight3D.new()
	l.omni_attenuation = 1.25
	l.light_color = Color("#ffb066")
	l.light_size = .12
	l.shadow_bias = .05
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.shadow_caster_mask = 1
	l.light_volumetric_fog_energy = 2.2
	l.light_specular = .15
	l.visible = false
	add_child(l)
	lamps.append(l)

## Hands the real lights to the lamps nearest to where you are.
func _share(focus: Vector3) -> void:
	var near := []
	for i in spots.size():
		var q: Array = spots[i]
		var d: float = Vector3(q[0], q[1], q[2]).distance_to(focus) - float(q[3]) * 1.5
		if d < 26.:
			near.append([d, i])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var take := {}
	var shades := 0
	for n in near.slice(0, [24, 16, 8][quality]):
		take[n[1]] = shades < [6, 3, 0][quality] and spots[n[1]][5] > 0
		if take[n[1]]:
			shades += 1
	for l in lamps:
		var i: int = l.get_meta("i", -1)
		if take.has(i):
			l.shadow_enabled = take[i]
			take.erase(i)
		else:
			l.set_meta("i", -1)
	for l in lamps:
		if l.get_meta("i") < 0 and take.size():
			var i: int = take.keys()[0]
			var q: Array = spots[i]
			l.set_meta("i", i)
			l.set_meta("e", q[4])
			l.set_meta("on", 0.)
			l.position = Vector3(q[0], q[1], q[2])
			l.omni_range = q[3]
			l.shadow_enabled = take[i]
			take.erase(i)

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

## Light that goes round corners and mist with a body both count in one kind of picture (R32_UINT, atomic). A graphics card that has none falls over at the
## first frame, so there these two, and only these two, are left out. The card itself is asked, not its name: wherever they worked, they stay.
static var able := -1
static func can() -> bool:
	if able < 0:
		var d := RenderingServer.get_rendering_device()
		able = int(d == null or d.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R32_UINT, RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_ATOMIC_BIT))
	return able == 1
func set_quality(q: int) -> void:
	quality = q
	var vp := get_viewport()
	env.sdfgi_enabled = q == 0 and can()
	env.ssil_enabled = q == 0
	env.ssao_enabled = q < 2
	env.ssr_enabled = q < 2
	env.volumetric_fog_enabled = q < 2 and can()
	cam_attr.dof_blur_far_enabled = q < 2
	cam_attr.dof_blur_near_enabled = q < 2
	vp.scaling_3d_scale = [1., 1., .75][q]
	vp.msaa_3d = [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED][q]
	RenderingServer.directional_shadow_atlas_set_size([4096, 2048, 2048][q], false)
	share_t = 0.

func choose(t: String, wt: String, now := false) -> void:
	if t != "":
		time = t
	if wt != "":
		weather = wt
	if now:
		for k in w:
			w[k] = float(aim[k]) if aim and k in aim else 1. if k == time else 0.
		rain = 1. if weather == "rain" else 0.
		snowing = 1. if weather == "snow" else 0.
		snow = snowing
		lie = snow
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
		w[k] = move_toward(w[k], (1. if k == scene else 0.) if scene else float(aim[k]) if aim else 1. if k == time else 0., dt * .55)
	var over := scene_sky if scene_sky else weather
	rain = move_toward(rain, 1. if over == "rain" else 0., dt * .5)
	snowing = move_toward(snowing, 1. if over == "snow" else 0., dt * .5)
	snow = move_toward(snow, 1. if over == "snow" else 0., dt * (.11 if over == "snow" else .22))
	wet = move_toward(wet, 1. if over == "rain" else 0., dt * (.28 if over == "rain" else .07))
	clock += dt
	var dull := maxf(rain, snowing * .3)
	var g0 := _mix("glow")
	glow = clampf(g0 + dull * .3 * (1. - g0), 0., 1.)
	var lit := _mix("lit") * (1. - .22 * dull)
	# By day there is one sun and it travels; the moon is another light. Between them, for a moment, neither: the blue hour.
	var all: float = w.day + w.dusk + w.dawn + w.night
	var moon: float = w.night / maxf(all, .001)
	orb_k = smoothstep(0., .8, absf(1. - 2. * moon))
	var d := Vector3.ZERO
	var at := Vector3.ZERO
	for k in w:
		if (k == "night") == (moon > .5):
			d += TIMES[k].dir * w[k]
			at += TIMES[k].at * w[k]
	at = at.normalized() - Vector3(0, .26 * (minf(moon, 1. - moon) * 2.), 0)
	sun.look_at_from_position(d.normalized() * 30., Vector3.ZERO)
	sun.light_color = _mixc("sun").linear_to_srgb()
	sun.light_energy = _mix("si") * (1. - .72 * dull) * orb_k
	sun.light_volumetric_fog_energy = 1.2
	var grey := Color("#8d9aa6").srgb_to_linear() * (.3 + .7 * lit)
	var top := _mixc("top").lerp(grey, dull * .6)
	var bot := _mixc("bot").lerp(grey * 1.6, dull * .6)
	sky_mat.set_shader_parameter("top", top.linear_to_srgb())
	sky_mat.set_shader_parameter("bot", bot.linear_to_srgb())
	sky_mat.set_shader_parameter("amb", _mixc("amb").linear_to_srgb())
	sky_mat.set_shader_parameter("amb_k", _mix("ak") * (1. + 1.15 * (1. - orb_k)) * (1. + .35 * dull * lit) * (1.25 if quality > 0 else 1.))
	for q in {zen = "zen", mid = "mid", rim = "rim", lit = "cl", dim = "cd", orb = "orb"}: # a wet sky is grey right up
		var of: String = {zen = "zen", mid = "mid", rim = "rim", lit = "cl", dim = "cd", orb = "orb"}[q]
		var hue: Color = _mixc(of).lerp(grey * {zen = .8, mid = 1.05, rim = 1.4, lit = 1.35, dim = .75, orb = 1.}[q], dull * .85)
		if q == "orb":
			hue *= orb_k
		sky_mat.set_shader_parameter(q, hue.linear_to_srgb())
		if q in ["rim", "mid", "orb"]: # the sea gives them back
			RenderingServer.global_shader_parameter_set("g_" + q, Vector3(hue.r, hue.g, hue.b) * ((1. - dull) if q == "orb" else 1.))
	sky_mat.set_shader_parameter("orb_k", orb_k)
	sky_mat.set_shader_parameter("at", at.normalized())
	RenderingServer.global_shader_parameter_set("g_at", at.normalized())
	sky_mat.set_shader_parameter("dusk", w.dusk)
	sky_mat.set_shader_parameter("night", w.night)
	sky_mat.set_shader_parameter("dull", dull)
	sky_mat.set_shader_parameter("cover", lerpf(.22, .95, dull))
	sky_mat.set_shader_parameter("now", clock)
	sky_mat.set_shader_parameter("cheap", 1. if quality > 1 else 0.)
	env.tonemap_exposure = _mix("ex") * (1. - .2 * lie * lit)
	env.volumetric_fog_density = (_mix("fog") + .005 * rain + .003 * snowing) * (1. - .85 * far) + .075 * mist
	env.fog_enabled = mist > .004 # what lies further off than the soft kind reaches
	env.fog_light_color = Color(.86, .9, .93) * (.35 + .65 * _mix("lit"))
	env.fog_density = .055 * mist
	env.fog_sky_affect = .9 * mist
	env.volumetric_fog_albedo = Color(.9, .93, 1.)
	share_t -= dt
	if share_t <= 0.:
		share_t = .4
		_share(focus)
	for l in lamps:
		var on: bool = l.get_meta("i") >= 0
		if on:
			l.set_meta("on", minf(1., float(l.get_meta("on", 0.)) + dt * 2.5))
			var late := fposmod(l.get_meta("i") * .618, 1.) * .36
			l.light_energy = l.get_meta("e") * 1.9 * glow * glow * smoothstep(late, late + .12, glow) * (1. - .35 * lie) * l.get_meta("on")
			l.light_specular = lerpf(.15, .012, wet) # in a puddle it is a shimmer, not a fire standing in the grass
		l.visible = on and glow > .02
	beam.rotation = Vector3(-.045, clock * .35, 0)
	beam.light_energy = 14. * glow * glow * flick
	beam.visible = glow > .3 and quality < 2
	pivot.position = beam.position
	pivot.rotation = Vector3(-.045, beam.rotation.y, 0)
	pivot.visible = glow > .15
	ray.material_override.set_shader_parameter("power", glow * glow * flick)
	RenderingServer.global_shader_parameter_set("g_beam", Vector4(beam.position.x, beam.position.z, wrapf(beam.rotation.y + PI, -PI, PI), glow * glow * flick))
	var cell := (focus / 6.).round() * 6.
	if cover.position.distance_to(Vector3(cell.x, focus.y + 6., cell.z)) > 3.:
		cover.position = Vector3(cell.x, focus.y + 6., cell.z)
	for k in {g_snow = snow, g_wet = wet, g_rain = rain, g_time = clock, g_wind = .5 + rain * .7, g_glow = glow, g_lit = lit}.keys():
		RenderingServer.global_shader_parameter_set(k, {g_snow = snow, g_wet = wet, g_rain = rain, g_time = clock, g_wind = .5 + rain * .7, g_glow = glow, g_lit = lit}[k])
	fill.position = focus + Vector3(1.2, 3.1, 3.8)
	fill.light_energy = .5 * w.night * (1. - .6 * lie)
	fill.visible = w.night > .02
	flakes.emitting = snowing > .05
	drops.emitting = rain > .05
	flakes.position = focus + Vector3(0, 9, 0)
	drops.position = focus + Vector3(-.8, 9, 0)
