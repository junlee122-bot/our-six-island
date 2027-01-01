class_name Frames extends RefCounted
## A camera of your own, and frames for the walls of your home (design paper 50). The pictures are the ones of snap.gd.
## Everything here is in one drawer of your page ("frames"), so that a game that does not know it yet carries it along unread.
## Friends see what hangs there as far as it can be drawn anew from what is known of it; the file itself never leaves the computer.
const KINDS := { # how wide the picture in it is; the bar round it; what it costs, for now
	oak = {name = "나무 액자", w = .5, bar = .046, c = "#a9784c", price = 600},
	cream = {name = "크림 액자", w = .5, bar = .046, c = "#f3ead8", price = 600},
	ink = {name = "먹색 액자", w = .5, bar = .03, c = "#3b3a40", price = 700},
	shell = {name = "조개 액자", w = .5, bar = .06, c = "#dfe7e2", price = 1500},
	big = {name = "큰 나무 액자", w = .9, bar = .06, c = "#8d6242", price = 1600}}
const SELLER := "사진사 담이가 낮에는 회관 앞, 노을에는 꽃 언덕에서 팔아요"
const CAMERA := 1200
const MAT := .03 # of paper between the picture and the wood
const MOST := 24 # on the walls of one home
const FRONT := 2.75 # where the side walls end, towards whoever looks in
const ROWS := [1.66, 2.16, 1.2]
## What is in the walls already: [which wall, along it, how high, how wide, how tall]. As in godot-forge/rooms/homes.js; a cloth hangs on both sides of the square ones.
const WINDOWS := {
	home1 = [["B", .9, 1.85, 2.1, 1.9], ["L", 0., 1.95, 1.15, 1.15]],
	home2 = [["B", -1.5, 1.85, 2.1, 1.9], ["B", 1., 1.85, 2.1, 1.9], ["L", -.475, 1.95, 1.25, 1.25]],
	home3 = [["B", -2.9, 1.85, 2.1, 1.9], ["B", -.2, 1.9, 2.65, 2.], ["L", -.975, 1.9, 2.1, 1.9], ["R", -.075, 1.95, 1.25, 1.25]],
	loft = [["B", 0., 1.5, 1.8, 1.8]]}
var main: Node3D
var room: Node3D
var shown := ""
var hung: Array = [] # [node, the row of it]
var spot: Array = [] # where the one in your hands goes: [floor, wall, along, how high], and then which one it is or -1
var which := -1
var got := {} # the pictures that hang here

func _init(m: Node3D) -> void:
	main = m
static func fresh() -> Dictionary:
	return {cam = false, have = {}, hang = []}
func mine() -> Dictionary: # nothing is written down before something is bought
	return main.purse.mine().get("frames", fresh())
static func clean(o) -> Dictionary:
	var m := fresh()
	if not o is Dictionary:
		return m
	m.cam = is_same(o.get("cam"), true)
	if o.get("have") is Dictionary:
		for k in o.have:
			if KINDS.has(k) and (o.have[k] is float or o.have[k] is int) and int(o.have[k]) > 0:
				m.have[str(k)] = int(o.have[k])
	for q in (o.hang if o.get("hang") is Array else []):
		if q is Array and q.size() == 6 and q[1] in ["B", "L", "R"] and KINDS.has(q[4]) and q[5] is String and [q[0], q[2], q[3]].all(func(v): return (v is float or v is int) and is_finite(v)):
			m.hang.append([clampi(int(q[0]), 0, 1), str(q[1]), float(q[2]), float(q[3]), str(q[4]), q[5]])
	return m
## Everybody's: [floor, wall, along, how high, kind, what is known of the picture or {}]
func of(who: String) -> Array:
	if who == main.me.who:
		var l: Array = main.snap.mine()
		return mine().hang.map(func(q):
			var p := l.filter(func(x): return x.id == q[5])
			return q.slice(0, 5) + [p[0] if p else {}])
	return main.homes.of(who).get("hang", [])
## What a friend's home says hangs there, taken apart.
static func heard(l) -> Array:
	var o := []
	for q in (l if l is Array else []):
		if q is Array and q.size() == 6 and q[1] in ["B", "L", "R"] and KINDS.has(q[4]) and [q[0], q[2], q[3]].all(func(v): return (v is float or v is int) and is_finite(v)) and absf(q[2]) < 7. and q[3] > .5 and q[3] < 3.:
			var p := Snap.clean([q[5]])
			o.append([clampi(int(q[0]), 0, 1), str(q[1]), float(q[2]), float(q[3]), str(q[4]), p[0] if p else {}])
	return o.slice(0, MOST)

# ---- bought
func buy(k: String) -> bool:
	var m: Dictionary = main.purse.mine()
	var f := mine()
	var cost: int = CAMERA if k == "cam" else KINDS[k].price
	if m.beom < cost or k == "cam" and f.cam or k != "cam" and int(f.have.get(k, 0)) >= Homes.MOST:
		return false
	m.beom -= cost
	m.frames = f
	if k == "cam":
		f.cam = true
	else:
		f.have[k] = int(f.have.get(k, 0)) + 1
	main.keep()
	return true

# ---- on a wall
static func size_of(k: String) -> Vector2:
	var q: Dictionary = KINDS[k]
	var e: float = (q.bar + MAT) * 2.
	return Vector2(q.w + e, q.w / 1.5 + e)
func plan() -> Array: # [which room, half its width, how deep it is, which floor]
	var h: String = main.homes.here
	if h.begins_with("up"):
		return ["loft", 4.1, 2.7, 1]
	var s := int(main.homes.of(main.homes.who_of(h)).size)
	return [Homes.SIZES[s], Homes.HALF[s][0], Homes.HALF[s][1], 0]
static func ends(p: Array, w: String) -> Array:
	return [-p[1], p[1]] if w == "B" else [-p[2], FRONT]
## Whether it can hang there: on the wall, beside the windows and beside the others.
func fits(p: Array, w: String, s: float, y: float, k: String, but := -1) -> bool:
	var z := size_of(k)
	var e := ends(p, w)
	if s - z.x / 2. < e[0] + .08 or s + z.x / 2. > e[1] - .08 or y - z.y / 2. < .93 or y + z.y / 2. > (2.34 if p[3] else 2.8):
		return false
	if p[3] and w != "B" and y > 1.5: # the roof comes down there
		return false
	var r := Rect2(Vector2(s, y) - z / 2., z).grow(.03)
	for q in WINDOWS[p[0]]:
		if q[0] == w and r.intersects(Rect2(q[1] - q[3] / 2., q[2] - q[4] / 2., q[3], q[4])):
			return false
	var l: Array = mine().hang
	for i in l.size():
		if i != but and l[i][0] == p[3] and l[i][1] == w and r.intersects(Rect2(Vector2(l[i][2], l[i][3]) - size_of(l[i][4]) / 2., size_of(l[i][4])).grow(.03)):
			return false
	return true
## The wall you stand before: [which, how far along], or [].
func before() -> Array:
	if main.homes.here == "":
		return []
	var p := plan()
	var v: Vector2 = main.P.p - Shop.base(main.homes.here)
	var look := Vector2(sin(main.P.a), cos(main.P.a))
	var l := [["B", v.y + p[2], v.x, Vector2(0, -1)], ["L", v.x + p[1], v.y, Vector2(-1, 0)], ["R", p[1] - v.x, v.y, Vector2(1, 0)]].filter(func(q): return q[1] < 1.15 and look.dot(q[3]) > .6)
	l.sort_custom(func(a, b): return a[1] - look.dot(a[3]) < b[1] - look.dot(b[3]))
	return [l[0][0], l[0][2]] if l else []
## Where one of that kind would go, near where you stand; [] if there is no room.
func place(k: String, but := -1) -> Array:
	var b := before()
	if b.is_empty():
		return []
	var p := plan()
	var best := []
	var least := INF
	for j in ROWS.size():
		for i in range(-14, 15):
			var s: float = b[1] + i * .07
			var c := absf(i * .07) + j * .34
			if c < least and fits(p, b[0], s, ROWS[j], k, but):
				least = c
				best = [p[3], b[0], s, ROWS[j]]
	return best
## The one on the wall before you: which, or -1.
func near() -> int:
	var b := before()
	if b.is_empty():
		return -1
	var l := of(main.homes.who_of(main.homes.here))
	var up := 1 if main.homes.here.begins_with("up") else 0
	var o := -1
	var least := .62
	for i in l.size():
		var c := absf(l[i][2] - b[1]) + absf(l[i][3] - ROWS[0]) * .2
		if l[i][0] == up and l[i][1] == b[0] and c < least:
			least = c
			o = i
	return o
## What E does before a wall.
func offer() -> Array:
	if main.homes.here == "":
		return []
	var i := near()
	if not main.homes.deco:
		return ["look_frame", "사진 보기"] if i >= 0 and of(main.homes.who_of(main.homes.here))[i][5] else []
	if i >= 0:
		return ["frame", "사진 바꾸기   T 떼기"]
	return ["frame", "액자 걸기"] if mine().have and KINDS.keys().any(func(k): return mine().have.has(k) and not place(k).is_empty()) else []
func doing() -> void:
	which = near()
	spot = []
	main.open_book("frame")
func hang(k: String, pic: String) -> bool:
	var f := mine()
	var at := place(k)
	if at.is_empty() or int(f.have.get(k, 0)) < 1 or f.hang.size() >= MOST:
		return false
	f.have[k] = int(f.have[k]) - 1
	if f.have[k] < 1:
		f.have.erase(k)
	f.hang.append(at + [k, pic])
	main.keep()
	return true
func change(i: int, pic: String) -> void:
	if i >= 0 and i < mine().hang.size():
		mine().hang[i][5] = pic
		main.keep()
func take_down(i: int) -> void:
	var f := mine()
	if i < 0 or i >= f.hang.size():
		return
	var k: String = f.hang[i][4]
	f.hang.remove_at(i)
	f.have[k] = int(f.have.get(k, 0)) + 1
	main.keep()
## The walls have moved: every frame as near as it can be to where it was; what finds no room waits in the store room.
func moved(was: int, now: int) -> void:
	if was == now:
		return
	var f := mine()
	var p := [Homes.SIZES[now], Homes.HALF[now][0], Homes.HALF[now][1], 0]
	var old := [Homes.SIZES[was], Homes.HALF[was][0], Homes.HALF[was][1], 0]
	var l: Array = f.hang
	f.hang = l.filter(func(q): return q[0] == 1)
	for q in l:
		if q[0] == 1:
			continue
		var a := ends(old, q[1])
		var b := ends(p, q[1])
		var s := remap(q[2], a[0], a[1], b[0], b[1])
		var done := false
		for i in 120:
			var x := s + (i + 1) / 2 * .07 * (1. if i % 2 else -1.)
			if fits(p, q[1], x, q[3], q[4]):
				f.hang.append([0, q[1], x, q[3], q[4], q[5]])
				done = true
				break
		if not done:
			f.have[q[4]] = int(f.have.get(q[4], 0)) + 1

# ---- what is seen
func step() -> void:
	var h: String = main.homes.here
	if h == "":
		room = null
		got = {}
		hung = []
		shown = ""
		return
	var who: String = main.homes.who_of(h)
	var up := 1 if h.begins_with("up") else 0
	var l := of(who).filter(func(q): return q[0] == up)
	var tex := l.map(func(q): return picture(who, q[5]))
	var mark := JSON.stringify([l.map(func(q): return q.slice(0, 5) + [q[5].get("id", "")]), tex.map(func(t): return t != null)])
	if room == main.shop.room and mark == shown:
		return
	if room == main.shop.room:
		for n in hung:
			if is_instance_valid(n):
				n.queue_free()
	room = main.shop.room
	shown = mark
	hung = []
	var p := plan()
	for i in l.size():
		var q: Array = l[i]
		var n := make(q[4], tex[i], q[5].is_empty())
		n.position = Vector3(q[2], q[3], -p[2] + .004) if q[1] == "B" else Vector3((-p[1] + .004) * (1. if q[1] == "L" else -1.), q[3], q[2])
		n.rotation.y = {B = 0., L = PI / 2., R = -PI / 2.}[q[1]]
		room.add_child(n)
		hung.append(n)
## The picture as it was taken, or, for whoever was not there, drawn anew; null while it is being drawn or cannot be.
func picture(who: String, q: Dictionary) -> Texture2D:
	if q.is_empty():
		return null
	var k := who + str(q.id)
	if not got.has(k): # once drawn it is held for as long as you are in this room
		var t: Texture2D = main.snap.picture(q, who)
		if t == null:
			return null
		got[k] = t
	return got[k]
static var _haze: ImageTexture
## For a view that lies on another computer: only its sky, its sea and its sand.
static func haze() -> Texture2D:
	if _haze == null:
		var im := Image.create(360, 240, false, Image.FORMAT_RGB8)
		for y in 240:
			var c := Color("#b9d3d8").lerp(Color("#f1e3c9"), y / 132.) if y < 132 else Color("#8fb6b5").lerp(Color("#bcd2c4"), (y - 132) / 66.) if y < 198 else Color("#e6d9bb")
			for x in 360:
				im.set_pixel(x, y, c)
		_haze = ImageTexture.create_from_image(im)
	return _haze
static func _mat(c: Color, rough := .8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = .25
	return m
static func make(k: String, tex: Texture2D = null, empty := true) -> Node3D:
	var o := Node3D.new()
	var q: Dictionary = KINDS[k]
	var z := size_of(k)
	var c := Color(q.c)
	var bar := func(at: Vector3, s: Vector3, m: Material) -> void:
		var n := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = s
		n.mesh = b
		n.material_override = m
		n.position = at
		o.add_child(n)
	var wood := _mat(c)
	var lip := _mat(c.darkened(.16))
	for s in [-1., 1.]:
		bar.call(Vector3(0, s * (z.y - q.bar) / 2., .022), Vector3(z.x, q.bar, .044), wood)
		bar.call(Vector3(s * (z.x - q.bar) / 2., 0, .022), Vector3(q.bar, z.y - q.bar * 2., .044), wood)
		bar.call(Vector3(0, s * (z.y / 2. - q.bar - .004), .016), Vector3(z.x - q.bar * 2., .008, .03), lip)
		bar.call(Vector3(s * (z.x / 2. - q.bar - .004), 0, .016), Vector3(.008, z.y - q.bar * 2., .03), lip)
	bar.call(Vector3(0, 0, .008), Vector3(z.x - q.bar, z.y - q.bar, .012), _mat(Color("#f7f1e4"), .95))
	var n := MeshInstance3D.new()
	var f := QuadMesh.new()
	f.size = Vector2(q.w, q.w / 1.5)
	n.mesh = f
	var m := _mat(Color.WHITE if tex else Color("#e9dfc8") if empty else Color("#c9d6d3"), .6)
	m.albedo_texture = tex
	if tex and absf(float(tex.get_width()) / tex.get_height() - 1.5) > .02: # drawn anew it is wider than it was taken
		var u := 1.5 * tex.get_height() / tex.get_width()
		m.uv1_scale = Vector3(u, 1, 1)
		m.uv1_offset = Vector3((1. - u) / 2., 0, 0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	n.material_override = m
	n.position.z = .0155
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.add_child(n)
	if k == "shell": # five picked up on the way home
		for e in [[-.285, .2, .9, .4], [-.25, .205, .6, 1.9], [.285, -.2, 1., -2.4], [.235, -.205, .7, -.8], [.285, .2, .55, -.4]]:
			var s := Goods.make("shell")
			s.scale = Vector3.ONE * .5 * e[2]
			s.rotation = Vector3(PI / 2., 0, e[3])
			s.position = Vector3(e[0], e[1], .046)
			o.add_child(s)
	return o
## The camera: a leather box that folds open, a brass eye.
static func camera() -> Node3D:
	var o := Node3D.new()
	var put := func(mesh: Mesh, at: Vector3, m: Material, turn := Vector3.ZERO) -> void:
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.material_override = m
		n.position = at
		n.rotation = turn
		o.add_child(n)
	var box := func(s: Vector3) -> BoxMesh:
		var b := BoxMesh.new()
		b.size = s
		return b
	var tube := func(a: float, b: float, h: float) -> CylinderMesh:
		var c := CylinderMesh.new()
		c.top_radius = a
		c.bottom_radius = b
		c.height = h
		c.radial_segments = 28
		return c
	var hide := _mat(Color("#5b3c2b"), .85)
	var dark := _mat(Color("#2f2a2b"), .7)
	var brass := _mat(Color("#a87d3c"), .9) # no brighter than this: it must not blaze when it is tipped to the sun
	brass.metallic_specular = .15
	put.call(box.call(Vector3(.2, .145, .07)), Vector3.ZERO, hide)
	for y in [-.072, .072]:
		put.call(box.call(Vector3(.206, .012, .076)), Vector3(0, y, 0), brass)
	put.call(box.call(Vector3(.13, .008, .12)), Vector3(0, -.062, .09), hide)
	for i in 5: # the folds
		var s := .112 - i * .009
		put.call(box.call(Vector3(s, s, .009)), Vector3(0, .004, .042 + i * .015), dark)
	put.call(box.call(Vector3(.074, .074, .014)), Vector3(0, .004, .122), brass)
	put.call(tube.call(.026, .029, .03), Vector3(0, .004, .14), dark, Vector3(PI / 2., 0, 0))
	put.call(tube.call(.02, .02, .004), Vector3(0, .004, .156), _mat(Color("#7fa3b5"), .1), Vector3(PI / 2., 0, 0))
	put.call(box.call(Vector3(.05, .032, .034)), Vector3(0, .094, .006), dark)
	put.call(tube.call(.011, .011, .016), Vector3(.07, .084, 0), brass)
	for e in [-1., 1.]:
		put.call(tube.call(.007, .007, .02), Vector3(e * .104, .05, 0), brass, Vector3(0, 0, PI / 2.))
	return o
