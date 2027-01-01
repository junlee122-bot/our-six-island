class_name Garden extends Node3D
## What lies round a room: a lawn that rises into soft hills, a path to the mat, flowers, bushes and trees, the island's own. One garden serves every room.
const R := 30.
var isle: Island
func _init(i: Island) -> void:
	isle = i
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_lawn()
	var lib := {} # kind -> [[k, mesh]]
	for n in isle.root.get_children():
		if n is MultiMeshInstance3D:
			var k: String = n.get_meta("n")
			if not lib.has(k):
				lib[k] = []
			if not lib[k].any(func(q): return q[0] == n.get_meta("k")):
				lib[k].append([n.get_meta("k"), n.multimesh.mesh, n.multimesh])
	var put := {}
	var set_ := func(k: String, x: float, z: float, s: float) -> void:
		if not put.has(k):
			put[k] = []
		put[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, height(x, z), z)))
	# Trees behind and to the sides, thicker further off; nothing tall between you and the room.
	for i_ in 230:
		var a := rng.randf_range(-PI, PI)
		var r := rng.randf_range(10.5, R - 2.)
		var x := sin(a) * r
		var z := -cos(a) * r
		if z > 1.5 - absf(x) * .12 or absf(x) < 8.6 and z > -7.8:
			continue
		var kind: String = ["cherry", "fresh", "birch", "green", "magnolia", "lilac", "cherry", "apple"][rng.randi() % 8] if r < 19. else ["pine", "fir", "green", "birch", "cherry"][rng.randi() % 5]
		if put.values().any(func(l): return l.any(func(t): return Vector2(t.origin.x - x, t.origin.z - z).length() < 2.5)):
			continue
		set_.call(kind, x, z, rng.randf_range(.75, 1.05))
	for i_ in 70:
		var x := rng.randf_range(-15., 15.)
		var z := rng.randf_range(-11., 9.)
		if absf(x) < 6.9 and z > -6.4 and z < 5.2 or z > 3. and absf(x) < 5.:
			continue
		set_.call(["shrub", "bloom", "shrub"][i_ % 3], x, z, rng.randf_range(.6, .95) * (.6 if z > 3. else 1.))
	for i_ in 420: # flowers in drifts
		var c := rng.randi() % 14
		var at := Vector2(sin(c * 2.4) * (8.5 + c * .5), -cos(c * 2.4) * (7. + c * .4) + 1.)
		var x: float = at.x + rng.randfn() * 1.1
		var z: float = at.y + rng.randfn() * .8
		if absf(x) < 6.8 and z > -6.3 and z < 4.4 or absf(x) < 1.1 and z > 0.:
			continue
		set_.call(["tulipA", "daisy", "tulipB", "flower", "tulipC", "daisy"][c % 6], x, z, rng.randf_range(.8, 1.15))
	for i_ in 2600:
		var x := rng.randf_range(-19., 19.)
		var z := rng.randf_range(-15., 13.)
		if absf(x) < 6.7 and z > -6.2 and z < 4. or absf(x) < .9 and z > 0.:
			continue
		set_.call("grass", x, z, rng.randf_range(.7, 1.1))
	for i_ in 9: # stepping stones to the door
		set_.call("pebble", sin(i_ * 1.9) * .22, 4.7 + i_ * .95, 1.6)
	for s in [-1., 1.]: # a low fence on either hand
		for i_ in 6:
			var t := Transform3D(Basis(), Vector3(s * (3.1 + i_ * 2.02), height(s * (3.1 + i_ * 2.02), 7.6), 7.6))
			if not put.has("picket"):
				put.picket = []
			put.picket.append(t)
	for k in put:
		for q in lib.get(k, []):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = q[1]
			mm.instance_count = put[k].size()
			for i_ in put[k].size():
				mm.set_instance_transform(i_, put[k][i_])
				mm.set_instance_color(i_, q[2].get_instance_color(i_ * 7 % q[2].instance_count)) # tinted as they are outside
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.set_meta("k", q[0])
			n.set_meta("n", k)
			_own(n)
			n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			n.visibility_range_end = 0.
			if k in ["grass", "tulipA", "tulipB", "tulipC", "daisy", "flower"]:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
## The island's stuff, in a coat of its own: indoors has no moon, so the garden darkens by itself.
var coats := {}
func _own(n: GeometryInstance3D) -> void:
	isle.dress(n)
	var k := n.material_override # one coat for each of the island's stuffs
	if not coats.has(k) and k is ShaderMaterial:
		coats[k] = k.duplicate()
		isle.copies.append(coats[k])
	if coats.has(k):
		n.material_override = coats[k]
func hour(night: float, rain: float) -> void:
	var c := Color(.8, .9, .74).lerp(Color(.98, .72, .6), smoothstep(0., .45, night)).lerp(Color(.2, .27, .5), smoothstep(.5, 1., night)).lerp(Color(.7, .76, .8), rain * .5)
	for k in coats:
		coats[k].set_shader_parameter("k_tint", Vector3(c.r, c.g, c.b))
static func height(x: float, z: float) -> float:
	var r := Vector2(x, z * 1.05).length()
	return -.34 + smoothstep(12., R, r) * 3.4 * (.7 + .3 * sin(x * .21 + 1.) * cos(z * .17)) * smoothstep(9., -4., z)
func _lawn() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 64
	var side := R * 1.5
	for j in n + 1:
		for i in n + 1:
			var x := lerpf(-side, side, float(i) / n)
			var z := lerpf(-side, side, float(j) / n)
			var u := sin(x * .6 + sin(z * .4) * 2.) * .5 + sin(z * .9 + x * .3) * .5
			var c := Color("#a9c878").lerp(Color("#8fb766"), .5 + .5 * u)
			if absf(x + .22 * sin(z)) < 1. and z > 2.6: # trodden to the door
				c = c.lerp(Color("#dcc797"), .75)
			st.set_color(c)
			st.add_vertex(Vector3(x, height(x, z), z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			if absf(lerpf(-side, side, (i + .5) / n)) < 2.2 and absf(lerpf(-side, side, (j + .5) / n) - .7) < 2.2: # under the floor of every room there is none: two of them have water there
				continue
			for q in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(q)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.set_meta("k", "clay")
	_own(m)
	add_child(m)
