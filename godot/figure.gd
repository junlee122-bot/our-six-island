class_name Figure extends RefCounted
## One skeleton and one set of motions for everyone; the person is what hangs on it.
var root: Node3D
var sk: Skeleton3D
var bone := {}
var wears := {}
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
	leg = o.leg
	seat = o.seat
	size = o.size
	hold_right = o.right
	hold_pose = o.pose
	hold_fore = o.fore
	if isle == null:
		return
	root = (load("res://people/%s.scn" % who) as PackedScene).instantiate()
	isle.dress(root, true)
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

## A friend: head and hair are their own; clothes may come from anyone's shelf.
static var kit: Dictionary
static func friend(who: String, props: Node3D) -> Figure:
	if kit.is_empty():
		kit = JSON.parse_string(FileAccess.get_file_as_string("res://people/friends.json"))
		var real: Array = kit.people.keys()
		kit.stand = {} # friends whose new model is still to come borrow one that is ready
		for q in ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan"]:
			if not q in real:
				kit.stand[q] = real[kit.stand.size() % real.size()]
				kit.people[q] = kit.people[kit.stand[q]]
	if not kit.has("legs"): # one pair of legs serves everyone, tinted to the wearer
		kit.legs = "body" if kit.people.has("body") else ""
		for q in kit.people:
			if kit.legs == "" and "legs" in kit.people[q].slots:
				kit.legs = q
	var f := Figure.new(null, who, {leg = kit.joints.hips[1], seat = .5, size = 1.05, right = false, pose = Vector3(-.9, 0, -.42), fore = -1.35})
	f.root = Node3D.new()
	f.sk = Skeleton3D.new()
	f.root.add_child(f.sk)
	var up := {hips = "", chest = "hips", head = "chest", legL = "hips", legR = "hips", shinL = "legL", shinR = "legR", armL = "chest", armR = "chest", foreL = "armL", foreR = "armR", handL = "foreL", handR = "foreR"}
	var next := {armL = "foreL", armR = "foreR", foreL = "handL", foreR = "handR"}
	var world := {}
	var skin := Skin.new()
	for n in kit.joints:
		var i := f.sk.add_bone(n)
		f.bone[n] = i
	for n in kit.joints:
		var q: Array = kit.joints[n]
		var at := Vector3(q[0], q[1], q[2])
		var turn := Basis.IDENTITY
		var from: String = next.get(n, "")
		if n.begins_with("hand"):
			turn = world[up[n]].basis
		elif from:
			var to: Array = kit.joints[from]
			turn = Basis(Quaternion(Vector3.DOWN, (Vector3(to[0], to[1], to[2]) - at).normalized()))
		world[n] = Transform3D(turn, at)
	for n in kit.joints:
		var i: int = f.bone[n]
		var local: Transform3D = world[n]
		if up[n]:
			f.sk.set_bone_parent(i, f.bone[up[n]])
			local = (world[up[n]] as Transform3D).affine_inverse() * local
			local.origin = (world[n] as Transform3D).origin - (world[up[n]] as Transform3D).origin
			if n.begins_with("fore") or n.begins_with("hand"):
				local.origin = Vector3(0, -local.origin.length(), 0)
		f.sk.set_bone_rest(i, local)
		f.sk.set_bone_pose_position(i, local.origin)
		skin.add_named_bind(n, (world[n] as Transform3D).affine_inverse())
	f.root.set_meta("skin", skin)
	for a in {scarf = "chest", umbrella = "handL", rod = "handR", bun = "handR"}.keys():
		var hold := BoneAttachment3D.new()
		f.sk.add_child(hold)
		hold.bone_name = {scarf = "chest", umbrella = "handL", rod = "handR", bun = "handR"}[a]
		var p := props.find_child("part_" + a, true, false) as Node3D
		p.get_parent().remove_child(p)
		p.owner = null
		hold.add_child(p)
		f.parts[a] = p
	f.parts.scarf.position = Vector3(0, -.13, .01)
	f.dress({hair = who, head = who, glasses = who, top = who, bottom = who, shoes = who})
	return f

## Trousers under someone else's top: the waist drawn in and pulled up so no gap or edge shows.
static var ins := {}
static func tucked(who: String, m: ArrayMesh) -> ArrayMesh:
	if ins.has(who):
		return ins[who]
	var o := ArrayMesh.new()
	var high := m.get_aabb().end.y
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var p := v[k]
			var t := smoothstep(.38, .45, p.y)
			var s := 1. - .12 * t
			if p.y > .42:
				p.y = .42 + (p.y - .42) * maxf(1., .14 / (high - .42))
			v[k] = Vector3(p.x * s, p.y, p.z * s)
		a[Mesh.ARRAY_VERTEX] = v
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ins[who] = o
	return o

## A top worn into a skirt: its hem drawn in and up out of the way. Long coats hang over instead.
static func into_skirt(who: String, m: ArrayMesh) -> ArrayMesh:
	if ins.has(who):
		return ins[who]
	var o := ArrayMesh.new()
	var low := m.get_aabb().position.y
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var p := v[k]
			var t := (1. - smoothstep(.5, .58, p.y)) * (1. - smoothstep(.22, .26, absf(p.x)))
			if low >= .42 and t > 0.:
				p.y = lerpf(p.y, .58 - (.58 - p.y) * minf(1., .09 / (.58 - low)), t)
				v[k] = Vector3(p.x * (1. - .14 * t), p.y, p.z * (1. - .14 * t))
		a[Mesh.ARRAY_VERTEX] = v
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ins[who] = o
	return o

## What hangs in the shop: id -> slot, name, price, a line about it.
static var goods := {}
static func rail() -> Dictionary:
	if goods.is_empty() and FileAccess.file_exists("res://people/clothes.json"):
		goods = JSON.parse_string(FileAccess.get_file_as_string("res://people/clothes.json"))
	return goods

## What a villager carries: a thing in the left hand, and one that hangs plumb from the right.
var held: MeshInstance3D
var plumb: BoneAttachment3D
var weighing := false # the hanging thing comes out only for work, such as weighing seed
## Theirs is a light: it comes out with the dark. What it throws, the glass, its fire.
const LANTERNS := {gabung = ["#ffc46a", "#ffdf9a", "#ffb347"], thresh = ["#6ff0b4", "#b9ffdf", "#2fd896"]}
## What comes out of a pocket to greet somebody: how far it leans away, how far it rocks, how fast.
const GREET := {lux = [.45, .4, 22.], fortune = [.1, .06, 5.], jjajang = [.15, .05, 6.], hyungman = [0., .25, 14.], beatrice = [.12, .04, 4.], shanks = [.12, .1, 6.],
	frieren = [.1, .05, 3.], gwen = [.1, .12, 16.], muzan = [.05, .08, 4.], valkyrie = [.15, .2, 9.],
	lumi = [.35, .12, 8.], jeong = [.08, .05, 3.], bongmison = [0., .1, 7.], volibas = [.1, .45, 12.], himmel = [.2, .08, 4.], makima = [.05, .1, 4.]}
const FAIR := ["lux", "fortune", "beatrice", "shanks", "frieren", "thresh", "gwen", "valkyrie", "lumi", "volibas", "himmel", "makima"] # light or bright hair keeps its own colour
var dusk := 0.
var cast := {} # how to stand while fishing: Fishing.STANCE
const RING := Vector3(-.405, .505, .09) # where the hanging thing is held, in its own drawing
func _carry(act: String) -> void:
	if held:
		held.visible = not act in ["dance", "wave", "fish", "eat"]
	if plumb:
		var light := plumb.get_node_or_null("Light") as OmniLight3D
		var greet: Array = GREET.get(wears.head, [])
		plumb.visible = w.wave > .35 if greet else (dusk > .25 if light else weighing) and act in ["idle", "sit"]
		var q := plumb.global_basis.get_rotation_quaternion().inverse() * root.global_basis.get_rotation_quaternion()
		if greet:
			q *= Quaternion(Vector3(0, 0, 1), greet[0] + greet[1] * sin(t * greet[2]))
		var m := plumb.get_child(0) as Node3D
		m.quaternion = q
		m.position = Vector3(0, -.05, 0) - q * RING
		if light:
			light.light_energy = 1.25 * dusk * (1. + .05 * sin(t * 11.) * sin(t * 6.1))
			light.position = m.position + q * (RING + Vector3(0, -.14, .02))

## Puts on clothes: slot -> whose. Arms come with the top, legs with the bottom.
func dress(what: Dictionary) -> void:
	for slot in what:
		if slot != "who":
			wears[slot] = what[slot]
	for c in sk.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	if plumb:
		plumb.queue_free()
	plumb = null
	held = null
	var mine: Array = kit.people[wears.head].tones.get("head", [215, 165, 120])
	# Somebody else's cut, or a colour of your own choosing: then your whole face is needed, forehead, brows and all.
	var done_up: bool = Salon.list().friends.has(wears.head) and (wears.hair != wears.head or wears.get("dye", "") != "" or wears.get("tips", "") != "")
	for part in [["hair", "hair"], ["tie", "hair"], ["head", "head"], ["brow", "head"], ["glasses", "glasses"], ["hat", "head"], ["held", "head"], ["hang", "head"], ["top", "top"], ["arms", "top"], ["bottom", "bottom"], ["legs", "bottom"], ["shoes", "shoes"]]:
		var from: String = wears.get(part[1], "")
		if done_up and part[1] == "head" and part[0] in ["head", "brow"]:
			from = "bare-" + from
		if from == "" or not part[0] in kit.people[from].slots:
			continue
		if part[0] == "legs":
			from = kit.legs
		var m := MeshInstance3D.new()
		m.mesh = load("res://people/%s-%s.res" % [kit.stand.get(from, from), part[0]])
		var tint := Vector3.ONE
		if part[0] in ["arms", "legs"]:
			var t: Array = kit.people[from].tones.get(part[0], mine)
			tint = Vector3(pow(mine[0] / t[0], 2.2), pow(mine[1] / t[1], 2.2), pow(mine[2] / t[2], 2.2))
		var tex: Array = m.mesh.get_meta("tex")
		if part[0] == "bottom" and wears.bottom != wears.top and not rail().get(from, {}).has("skirt"):
			m.mesh = tucked(from, m.mesh)
		if part[0] == "top" and rail().get(wears.get("bottom", ""), {}).has("skirt"):
			m.mesh = into_skirt(from + ":in", m.mesh)
		for i in tex.size():
			var mt := ShaderMaterial.new()
			mt.shader = preload("res://shaders/doll.gdshader")
			mt.set_shader_parameter("tex", tex[i])
			mt.set_shader_parameter("tint", tint)
			if part[0] == "hair" and done_up:
				Salon.paint(mt, from, wears.head, wears.get("dye", ""), wears.get("tips", ""))
			elif part[0] == "brow":
				mt.set_shader_parameter("tint", Salon.brow(wears.head, wears.get("dye", "")))
			elif part[0] == "hair" and not from in FAIR: # the evening sun is warm: keep black hair black, not brown
				mt.set_shader_parameter("tint", Vector3(.84, .93, 1.16))
			mt.set_shader_parameter("rough", .5 if part[0] in ["hair", "glasses", "tie"] else .66)
			mt.set_shader_parameter("soft", .0 if part[0] in ["hair", "tie", "brow", "glasses", "hat", "held", "hang", "top", "bottom", "shoes"] else .16)
			mt.set_shader_parameter("slim", .004 if part[0] in ["arms", "legs"] else 0.)
			mt.set_shader_parameter("lift", .3 if part[0] in ["head", "arms", "legs"] else .06)
			m.set_surface_override_material(i, mt)
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if part[0] == "hang":
			var at := BoneAttachment3D.new()
			sk.add_child(at)
			at.bone_name = "handR"
			at.add_child(m)
			if LANTERNS.has(from):
				var l := OmniLight3D.new()
				l.name = "Light"
				l.light_color = Color(LANTERNS[from][0])
				l.omni_range = 6.5
				l.shadow_enabled = false
				at.add_child(l)
				var glow := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = .043
				c.bottom_radius = .043
				c.height = .09
				c.radial_segments = 20
				glow.mesh = c
				glow.position = RING + Vector3(0, -.14, 0)
				var g := StandardMaterial3D.new()
				g.albedo_color = Color(LANTERNS[from][1])
				g.emission_enabled = true
				g.emission = Color(LANTERNS[from][2])
				g.emission_energy_multiplier = 2.4
				glow.material_override = g
				m.add_child(glow)
			plumb = at
			continue
		if part[0] == "held":
			held = m
		m.skin = root.get_meta("skin")
		sk.add_child(m)
		m.skeleton = NodePath("..")

func _rot(n: String, x: float, y := 0., z := 0.) -> void:
	if sk:
		if n == "armL" or n == "armR":
			z += .26 if n == "armL" else -.26 # clear of the clothes
		sk.set_bone_pose_rotation(bone[n], Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ).get_rotation_quaternion())
		return
	(j[n] as Node3D).basis = Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ)
func _upright(n: Node3D, h: Vector3) -> void:
	var q := (n.get_parent() as Node3D).global_basis.get_rotation_quaternion().inverse()
	n.quaternion = q
	n.position = q * h

## Returns the count of footfalls so far.
func update(dt: float, speed: float, act: String, hold: float, look_y: float, glow: float) -> int:
	dusk = glow
	_carry.call_deferred(act)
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
	if sk: # sleeves are one with the shirt, so arms go up in front, close in and not all the way
		aL = Vector3(maxf(aL.x, -2.2), aL.y, minf(aL.z, .1))
		var out: float = .42 * w.wave if GREET.has(wears.head) else 0. # what they hold, clear of the face
		aR = Vector3(maxf(aR.x, -2.2) + out, aR.y, maxf(aR.z, -.1) - out * 1.5)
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
		var q: Dictionary = cast if cast else Fishing.STANCE.hold
		var jg := sin(t * 1.3) * .03
		aL = aL.lerp(q.aL + Vector3(jg, 0, 0), w.fish)
		aR = aR.lerp(q.aR + Vector3(jg, 0, 0), w.fish)
		fL = lerpf(fL, q.fL, w.fish)
		fR = lerpf(fR, q.fR, w.fish)
		lean = lerpf(lean, q.lean, w.fish)
		tw = lerpf(tw, q.tw, w.fish)
		hx = lerpf(hx, q.hx, w.fish)
		hz = lerpf(hz, q.hz, w.fish)
		bz = lerpf(bz, q.bz, w.fish)
		hy = lerpf(hy, q.hy, w.fish)
		L = L.lerp(q.L, w.fish)
		K = K.lerp(q.K, w.fish)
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
	if sk:
		sk.set_bone_pose_position(bone.hips, Vector3(0, leg + hy, 0))
	else:
		j.hips.position.y = leg + hy
	_rot("hips", 0, tw * .5, bz)
	_rot("chest", lean + br * .008, -tw)
	look = lerpf(look, clampf(look_y, -1., 1.), 1. - exp(-dt * 6.))
	_rot("head", hx - lean * .7 + br * .012, look + tw * .4, hz + sin(t * .7) * .02)
	blink -= dt
	if blink < -.12:
		blink = randf_range(1.8, 4.8)
	smile = maxf(0., smile - dt)
	if not sk:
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
