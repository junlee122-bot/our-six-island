class_name Quilt extends MeshInstance3D
## The quilt of a bed, a thing by itself: it can be pulled up, pushed down, and slept under.
const KINDS := {cot = [.53, .93], bigbed = [.86, .99], canopy = [.84, .97], futon = [.5, .93]} # half width, half length
static var sheet: ArrayMesh
var made := -.41 # the upper edge when the bed is made
var mat := ShaderMaterial.new()
func _init(k: String) -> void:
	name = "Quilt"
	var o: Array = KINDS[k]
	if sheet == null:
		var p := PlaneMesh.new()
		p.size = Vector2.ONE
		p.subdivide_width = 46
		p.subdivide_depth = 58
		sheet = ArrayMesh.new()
		sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p.get_mesh_arrays())
	mesh = sheet
	made = -float(o[1]) + .52
	mat.shader = preload("res://shaders/quilt.gdshader")
	for q in [["half_w", o[0]], ["z0", made], ["z1", o[1] - .02], ["top", made]]:
		mat.set_shader_parameter(q[0], q[1])
	material_override = mat
	position.y = -.33 if k == "futon" else 0. # on the floor
	look(k, "")
	custom_aabb = AABB(Vector3(-o[0] - .1, .2, -o[1]), Vector3(o[0] * 2. + .2, .8, o[1] * 2.))
func lay(top: float, body: float, x: float, breath: float) -> void:
	for q in [["top", top], ["body", body], ["body_x", x], ["breath", breath]]:
		mat.set_shader_parameter(q[0], q[1])
## What it is made of. The first one comes with the bed.
const LOOKS := {
	sage = {name = "숲빛 누비 이불", kind = 0, cover = "#9db39a", second = "#fff5e0", edge = "#f3d9a0", price = 900},
	rose = {name = "해 질 녘 누비 이불", kind = 0, cover = "#d9b2a2", second = "#fff5e0", edge = "#fff3dd", price = 900},
	sky = {name = "바닷바람 줄무늬 이불", kind = 1, cover = "#9fc0cf", second = "#f7f3e6", edge = "#6f97ab", price = 1200},
	check = {name = "소풍 체크 이불", kind = 2, cover = "#e6b86a", second = "#fff3d6", edge = "#c98f45", price = 1200},
	dots = {name = "첫눈 물방울 이불", kind = 3, cover = "#8d9bb8", second = "#f6f4ee", edge = "#dfe4ee", price = 1400},
	patch = {name = "할머니의 조각 이불", kind = 4, cover = "#c98f7a", second = "#f2dcb4", edge = "#8fa58c", price = 2200},
	star = {name = "별밤 이불", kind = 5, cover = "#3f4f78", second = "#f7dc97", edge = "#f7dc97", price = 2400},
	wave = {name = "잔물결 이불", kind = 6, cover = "#7fb3ad", second = "#e9f2e6", edge = "#3f7f7c", price = 1600},
	tomato = {name = "토마토밭 이불", kind = 7, cover = "#f7ecd2", second = "#fff5e0", edge = "#8fae72", price = 1800}}
func look(k: String, id: String) -> void:
	if not LOOKS.has(id):
		id = {bigbed = "rose", canopy = "wave", futon = "patch"}.get(k, "sage")
	var o: Dictionary = LOOKS[id]
	mat.set_shader_parameter("kind", o.kind)
	for q in ["cover", "second", "edge"]:
		mat.set_shader_parameter(q, Color(o[q]))
