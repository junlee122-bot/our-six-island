class_name Wing extends RefCounted
## A butterfly of petals: three to eight of them laid on one half of a handkerchief; folded over, they are its other half too. It is written in a few signs,
## four to a petal (which, across, up, turned how), so that it is the same on every screen, on cloth in April and in the sky in August.
const KINDS := ["벚꽃잎", "유채 꽃잎", "제비꽃잎", "새잎"]
const TINT := [Color("#f29fb8"), Color("#f2b93c"), Color("#9280d0"), Color("#86b25f")]
const SIGNS := "0123456789abcdefghijklmnopqrstuvwxyz"
const LEAST := 3
const MOST := 8
const SPAN := .54 # how long a petal is, where the half is 1 wide and 2 high
static func fits(v) -> bool:
	return v is String and parse(v).size() >= LEAST
## [{k, p, t}]: p across from the fold (0) to the edge (1), and up (-1 to 1).
static func parse(v: String) -> Array:
	var l := []
	if v.length() % 4 or v.length() > MOST * 4:
		return []
	for i in v.length() / 4:
		var s := v.substr(i * 4, 4)
		var x := SIGNS.find(s[1])
		var y := SIGNS.find(s[2])
		if not s[0] in "0123" or not s[3] in "01234567" or x < 0 or y < 0:
			return []
		l.append({k = int(s[0]), p = Vector2(x / 35., y / 17.5 - 1.), t = int(s[3])})
	return l
static func write(l: Array) -> String:
	return "".join(l.map(func(q): return "%d%s%s%d" % [q.k, SIGNS[clampi(roundi(q.p.x * 35.), 0, 35)], SIGNS[clampi(roundi((q.p.y + 1.) * 17.5), 0, 35)], posmod(q.t, 8)]))
## The edge of a petal, its foot at the origin and its tip up. Each kind can be told by its shape alone.
static func edge(k: int) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 28:
		var a := i / 28. * TAU
		var c := cos(a)
		var u := (1. - c) * .5 # 0 at the foot, 1 at the tip
		var w: float = [.36 * pow(maxf(u, 0.), .35), .40, .20, .23 * pow(maxf(u, 0.), .2)][k]
		var y := u
		if k == 0:
			y -= .17 * exp(-pow(sin(a) / .32, 2.)) * smoothstep(.6, 1., u) # the notch
		if k == 1:
			y = .1 + u * .74
		o.append(Vector2(sin(a) * w * (1. if k != 3 else sqrt(maxf(0., 1. - u * .75))), y) * SPAN)
	return o
static func place(q: Dictionary, side := 1.) -> Transform2D:
	var a: float = q.t * PI / 4.
	var t := Transform2D(a, Vector2(q.p.x * .86 + .07, q.p.y * .86)) * Transform2D(0., Vector2(0, -SPAN * .45))
	return Transform2D(Vector2(side, 0), Vector2(0, 1), Vector2.ZERO) * t
## [[its edge, colour, its vein]] of one half; side -1 is the one that was laid, 1 its print. y is up.
static func petals(v: String, side: float) -> Array:
	return parse(v).map(func(q):
		var t := place(q, side)
		return [t * edge(q.k), TINT[q.k], [t * Vector2(0, SPAN * .12), t * Vector2(0, SPAN * .62)]])

## In the plane of a sheet: one unit is `s`, y goes down there.
static func draw(on: CanvasItem, v: String, at: Vector2, s: float, side: float, soft := 1.) -> void:
	var t := Transform2D(Vector2(s, 0), Vector2(0, -s), at)
	for q in petals(v, side):
		var c: Color = q[1]
		c.a = soft
		on.draw_colored_polygon(t * q[0], c)
		on.draw_polyline(t * (q[0] + PackedVector2Array([q[0][0]])), Color(c.darkened(.12), soft), 1.5, true)
		on.draw_line(t * q[2][0], t * q[2][1], Color(c.lightened(.35), soft * .8), 2., true)
static func body(on: CanvasItem, at: Vector2, s: float, u := 1.) -> void:
	var c := Color("#6b5141")
	c.a = u
	on.draw_colored_polygon(PackedVector2Array(range(20).map(func(i): return at + Vector2(sin(i / 20. * TAU) * .038, cos(i / 20. * TAU) * .42) * s)), c)
	for side in [-1., 1.]:
		on.draw_polyline(PackedVector2Array(range(9).map(func(i): return at + Vector2(side * (.02 + .16 * pow(i / 8., 1.6)), -.38 - .26 * sin(i / 8. * 1.7)) * s)), c, 2.2, true)
		on.draw_circle(at + Vector2(side * .18, -.38 - .26 * sin(1.7)) * s, .022 * s, c)
## The same as something to be hung up: one half, facing +z, its fold on the y axis.
static func mesh(v: String, side: float, s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := 0.
	for q in petals(v, side):
		z += .0012
		var e: PackedVector2Array = q[0]
		for i in Geometry2D.triangulate_polygon(e):
			st.set_color((q[1] as Color).srgb_to_linear())
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(e[i].x * s, e[i].y * s, z))
	return st.commit()
static var paint: StandardMaterial3D
static func half(v: String, side: float, s: float) -> MeshInstance3D:
	if paint == null:
		paint = StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.roughness = .9
		paint.backlight_enabled = true # in the shade of the trees yellow is still yellow
		paint.backlight = Color(.7, .7, .7)
	var n := MeshInstance3D.new()
	n.mesh = mesh(v, side, s)
	n.material_override = paint
	return n
