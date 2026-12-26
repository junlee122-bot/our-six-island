class_name Figure extends RefCounted
## One skeleton and one set of motions for everyone; the person is what hangs on it.
var root: Node3D
var j := {}
var rest := {}
var parts := {}
var faces := {}
var face_mat := ShaderMaterial.new()
var cape_mat: ShaderMaterial
var glass_mat: StandardMaterial3D
var lamp: OmniLight3D
var leg: float
var seat: float
var size: float
var hold_right: bool
var hold_pose: Vector3
var hold_fore: float
var t := 0.
var phase := 0.
var v := 0.
var blink := 2.
var smile := 0.
var look := 0.
var w := {sit = 0., dance = 0., fish = 0., wave = 0., eat = 0., hold = 0.}

func _init(isle: Island, who: String, o: Dictionary) -> void:
	root = (load("res://people/%s.scn" % who) as PackedScene).instantiate()
	isle.dress(root, true)
	leg = o.leg
	seat = o.seat
	size = o.size
	hold_right = o.right
	hold_pose = o.pose
	hold_fore = o.fore
	for n in ["hips", "chest", "head", "legL", "legR", "shinL", "shinR", "armL", "armR", "foreL", "foreR", "handL", "handR"]:
		j[n] = root.find_child(n, true, false)
		rest[n] = j[n].position
	for n in ["scarf", "umbrella", "rod", "bun"]:
		var p := root.find_child("part_" + n, true, false)
		if p:
			parts[n] = p
	faces = root.get_meta("faces")
	face_mat.shader = preload("res://shaders/face.gdshader")
	face_mat.set_shader_parameter("tex", faces.open)
	(root.find_child("face", true, false) as MeshInstance3D).material_override = face_mat
	var cape := root.find_child("cape", true, false) as MeshInstance3D
	if cape:
		cape_mat = ShaderMaterial.new()
		cape_mat.shader = preload("res://shaders/cape.gdshader")
		cape_mat.set_shader_parameter("tex", root.get_meta("cape"))
		cape.material_override = cape_mat
		cape.custom_aabb = AABB(Vector3(-.8, -.8, -1.), Vector3(1.6, 1.6, 2.))
		glass_mat = StandardMaterial3D.new()
		glass_mat.albedo_color = Color("#ffe3a0")
		glass_mat.emission_enabled = true
		glass_mat.emission = Color("#ffb347")
		glass_mat.roughness = .3
		var g := root.find_child("glass", true, false) as MeshInstance3D
		g.material_override = glass_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp = OmniLight3D.new()
		lamp.light_color = Color("#ffb35c")
		lamp.omni_range = 9.
		lamp.omni_attenuation = 1.3
		lamp.shadow_enabled = true
		lamp.light_size = .08
		lamp.position = Vector3(0, -.28, 0)
		lamp.shadow_bias = .04
		root.find_child("lantern", true, false).add_child(lamp)

func _rot(n: String, x: float, y := 0., z := 0.) -> void:
	(j[n] as Node3D).basis = Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ)
func _upright(n: Node3D, h: Vector3) -> void:
	var q := (n.get_parent() as Node3D).global_basis.get_rotation_quaternion().inverse()
	n.quaternion = q
	n.position = q * h

## Returns the count of footfalls so far.
func update(dt: float, speed: float, act: String, hold: float, look_y: float, glow: float) -> int:
	t += dt
	var f := 1. - exp(-dt * 10.)
	v = lerpf(v, speed, 1. - exp(-dt * 12.))
	phase += v * dt * 3.35 / size
	for k in ["sit", "dance", "fish", "wave", "eat"]:
		w[k] = lerpf(w[k], 1. if act == k else 0., f)
	w.hold = lerpf(w.hold, hold, f)
	var run := clampf((v - 3.) / 2., 0., 1.)
	var s := sin(phase)
	var c := cos(phase)
	var W: float = clampf(v / 2.2, 0., 1.) * (1. - w.sit)
	var br := sin(t * 2.1)
	var amp: float = (.62 + .35 * run) * W
	var kn: float = (.75 + .6 * run) * W
	var L: Vector2 = Vector2(s * amp, -s * amp)
	var K: Vector2 = Vector2(maxf(0., -c) * kn, maxf(0., c) * kn)
	var aL: Vector3 = Vector3(-s * amp * .9, 0, .13 + .05 * W)
	var aR: Vector3 = Vector3(s * amp * .9, 0, -.13 - .05 * W)
	var fL: float = -(.18 + .3 * W + .8 * run)
	var fR: float = fL
	var hy: float = absf(c) * .035 * W - .012 * W
	var lean: float = .05 * W + .14 * run
	var tw: float = s * .12 * W
	var hx := 0.
	var hz := 0.
	var bz := 0.
	if w.dance > .01:
		var q: float = w.dance
		var u := sin(t * 7.4)
		var u2 := sin(t * 3.7)
		hy += absf(u) * .07 * q
		tw += u2 * .4 * q
		hz += u * .12 * q
		bz += u2 * .07 * q
		aL = aL.lerp(Vector3(-2.35 + u * .35, 0, .55 + u2 * .4), q)
		aR = aR.lerp(Vector3(-2.35 - u * .35, 0, -.55 + u2 * .4), q)
		fL = lerpf(fL, -.6 - u * .4, q)
		fR = lerpf(fR, -.6 + u * .4, q)
		L = L.lerp(Vector2(maxf(0., u), maxf(0., -u)) * -.55, q)
		K = K.lerp(Vector2(maxf(0., u), maxf(0., -u)) * .9, q)
	if w.wave > .01:
		aR = aR.lerp(Vector3(-2.75, 0, -.45 + sin(t * 11.) * .22), w.wave)
		fR = lerpf(fR, -.35, w.wave)
		hz -= .08 * w.wave
	if w.sit > .01:
		L = L.lerp(Vector2(-1.5, -1.5), w.sit)
		K = K.lerp(Vector2(1.42 + br * .06, 1.42 - br * .06), w.sit)
		hy = lerpf(hy, seat - leg, w.sit)
		aL = aL.lerp(Vector3(-.55, 0, .12), w.sit)
		aR = aR.lerp(Vector3(-.55, 0, -.12), w.sit)
		fL = lerpf(fL, -.5, w.sit)
		fR = lerpf(fR, -.5, w.sit)
		lean *= 1. - w.sit
	if w.fish > .01:
		var jg := sin(t * 1.3) * .04
		aL = aL.lerp(Vector3(-.95 + jg, 0, -.22), w.fish)
		aR = aR.lerp(Vector3(-1.05 + jg, 0, .16), w.fish)
		fL = lerpf(fL, -.6, w.fish)
		fR = lerpf(fR, -.5, w.fish)
		lean += .06 * w.fish
		hx += .12 * w.fish
	if w.eat > .01:
		var m := sin(t * 6.) * .05
		aR = aR.lerp(Vector3(-1.35 + m, 0, .42), w.eat)
		fR = lerpf(fR, -1.55, w.eat)
		aL = aL.lerp(Vector3(-1.35 + m, 0, -.42), w.eat)
		fL = lerpf(fL, -1.55, w.eat)
		hx += .1 * w.eat + m
	if w.hold > .01:
		if hold_right:
			aR = aR.lerp(hold_pose, w.hold)
			fR = lerpf(fR, hold_fore, w.hold)
		else:
			aL = aL.lerp(hold_pose, w.hold)
			fL = lerpf(fL, hold_fore, w.hold)
	_rot("legL", L.x)
	_rot("legR", L.y)
	_rot("shinL", K.x)
	_rot("shinR", K.y)
	_rot("armL", aL.x, aL.y, aL.z)
	_rot("armR", aR.x, aR.y, aR.z)
	_rot("foreL", fL)
	_rot("foreR", fR)
	j.hips.position.y = leg + hy
	_rot("hips", 0, tw * .5, bz)
	_rot("chest", lean + br * .008, -tw)
	look = lerpf(look, clampf(look_y, -1., 1.), 1. - exp(-dt * 6.))
	_rot("head", hx - lean * .7 + br * .012, look + tw * .4, hz + sin(t * .7) * .02)
	blink -= dt
	if blink < -.12:
		blink = randf_range(1.8, 4.8)
	smile = maxf(0., smile - dt)
	face_mat.set_shader_parameter("tex", faces.smile if act in ["dance", "eat"] or smile > 0. else faces.blink if blink < 0. else faces.open)
	if parts.has("umbrella") and parts.umbrella.visible:
		_upright(parts.umbrella, Vector3(0, .3, 0))
	if cape_mat:
		var sp := clampf(v / 4., 0., 1.)
		cape_mat.set_shader_parameter("speed", sp)
		cape_mat.set_shader_parameter("phase", phase)
		var lan := lamp.get_parent() as Node3D
		_upright(lan, Vector3.ZERO)
		lan.rotate_object_local(Vector3(0, 0, 1), sin(phase) * .12 * sp + sin(t * 1.4) * .04)
		var fl := 1. + .06 * sin(t * 13.) * sin(t * 7.3)
		glass_mat.emission_energy_multiplier = (.3 + 5. * glow) * fl
		lamp.light_energy = 5. * glow * fl
		lamp.visible = glow > .02
	return int(floor(phase / PI))
