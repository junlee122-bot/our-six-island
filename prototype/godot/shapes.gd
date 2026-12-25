class_name Shapes extends RefCounted
## Reads the shapes exported from the web version and dresses them in Godot materials.
var info: Dictionary
var bytes: PackedByteArray
var meshes := {}
var mats := {}
const CLAY := preload("res://shaders/clay.gdshader")
const CLAY2 := preload("res://shaders/clay2.gdshader")
const SPEC := {
	clay = {k_puff = .02}, ground = {k_puff = .07, k_ground = 1., k_grain = 1.5, rough = .95}, stone = {k_puff = .03, k_ground = 1., k_grain = 1.3, rough = .8},
	sides = {two = 1, k_snow = .4, k_wet = .2, k_grain = 2., rough = .95}, gloss = {rough = .22, k_grain = .5}, metal = {rough = .34, metal = .55, k_grain = .5},
	paper = {k_glow = 1.35, k_snow = .3}, lamp = {k_glow = 4., k_snow = .4}, sign = {k_snow = .2, k_wet = .2, k_grain = .3, rough = .7},
	leaves = {two = 1, k_sway = .05, rough = .7, leaf = .35}, grass = {two = 1, k_sway = .35, k_bury = .62, leaf = .3}, flowers = {two = 1, k_sway = .22, k_bury = .5, leaf = .25}, fallen = {two = 1, k_bury = 1.},
	c_clay = {rough = .55, k_snow = .12, k_wet = .35, k_grain = .3, sss = .18}, c_metal = {rough = .26, metal = .7, k_snow = .1, k_wet = .2, k_grain = .2}, glass = {k_glow = 0.},
}

func _init() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://data/plaza.json"))
	bytes = FileAccess.get_file_as_bytes("res://data/plaza.bin")

func tex(i: int) -> Texture2D:
	return load("res://data/t%d.png" % i)

func _part(r: Array) -> PackedByteArray:
	return bytes.slice(int(r[0]), int(r[0]) + int(r[1]))

func mesh(i: int) -> ArrayMesh:
	if meshes.has(i):
		return meshes[i]
	var m: Dictionary = info.meshes[i]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _part(m.v).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _part(m.n).to_vector3_array()
	if m.has("c"):
		a[Mesh.ARRAY_COLOR] = _part(m.c).to_color_array()
	if m.has("u"):
		a[Mesh.ARRAY_TEX_UV] = _part(m.u).to_vector2_array()
	a[Mesh.ARRAY_INDEX] = _part(m.i).to_int32_array()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	meshes[i] = am
	return am

func mat(key: String, t := -1) -> Material:
	var id := "%s/%d" % [key, t]
	if mats.has(id):
		return mats[id]
	var m := ShaderMaterial.new()
	if key in ["river", "basin", "cut"]:
		m.shader = preload("res://shaders/water.gdshader")
		if key == "river":
			m.set_shader_parameter("river", 1.)
		if key == "basin":
			m.set_shader_parameter("flow", .1)
			m.set_shader_parameter("clear", 3.)
			m.set_shader_parameter("deep", Color("#3f9a9c"))
			m.set_shader_parameter("shallow", Color("#9adbd0"))
		if key == "cut":
			m.set_shader_parameter("side", 1.)
	elif key == "fall":
		m.shader = preload("res://shaders/fall.gdshader")
	else:
		var s: Dictionary = SPEC.get(key, SPEC.clay)
		m.shader = CLAY2 if s.has("two") else CLAY
		for k in s:
			if k != "two":
				m.set_shader_parameter(k, s[k])
		if t >= 0:
			m.set_shader_parameter("use_tex", true)
			m.set_shader_parameter("tex", tex(t))
	mats[id] = m
	return m

func build(d: Dictionary, person := false) -> Node3D:
	var n: Node3D
	if d.has("inst"):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh(d.m)
		mm.instance_count = int(d.inst[0])
		mm.buffer = _part([d.inst[1], d.inst[2]]).to_float32_array()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		n = mi
	elif d.has("m"):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh(d.m)
		n = mi
	else:
		n = Node3D.new()
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		var key := str(d.k)
		if key != "face" and key != "cape" and key != "glass":
			g.material_override = mat(("c_" + key) if person else key, int(d.get("t", -1)))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d.has("cast") or key == "ground" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key in ["leaves", "flowers", "fallen", "grass"]:
			g.layers = 2
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED if person or d.has("inst") and key != "leaves" or key in ["river", "basin", "cut", "fall"] else GeometryInstance3D.GI_MODE_STATIC
	if str(d.n) != "":
		n.name = str(d.n)
	var q: Array = d.q
	n.transform = Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3])).scaled_local(Vector3(d.s[0], d.s[1], d.s[2])), Vector3(d.p[0], d.p[1], d.p[2]))
	n.visible = not d.has("hide")
	for c in d.c:
		n.add_child(build(c, person))
	return n
