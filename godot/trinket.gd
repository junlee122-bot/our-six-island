class_name Trinket extends RefCounted
## Hats and bags (handover/design/island-3d/48-outside-and-little-things.md). Nothing but how somebody looks: a bag holds no more, and no walk is quicker.
## What hair or coat is worn changes all the time, so nobody has a place written down: hair is laid flat under a hat and out over a bag on the back,
## and a belt or a strap goes around whatever cloth there is today. The hair and the clothes themselves are never changed.
##   me.cap = "cap_shore"; me.bag = "bag_blue" on the back, "bag_blue:side" across the shoulder. "" is none.
const KINDS := { # slot, name, price, a line about it, and the colour of its straps. What costs nothing is everybody's from the start, in the wardrobe and not on the head
	cap_shore = ["cap", "물결 챙모자", 0, "테를 한 바퀴 도는 바느질이 물결처럼 오르내려요."],
	bag_pocket = ["bag", "단추 주머니", 0, "허리에 차는 납작한 반달. 단추 하나로 잠가요.", "#8a5433"],
	bag_blue = ["bag", "밤배 등가방", 680, "덮개에 닻 하나를 실로 그렸어요. 옆으로도 멜 수 있어요.", "#8a5a3c"],
}
const NAMES := {cap = "모자", bag = "가방"}
const AT := {cap_shore = Vector3(0, 1.208, -.022)} # the middle of the hat, as it is drawn (godot-forge/goods/little.js, SIT)
const TILT := -.15
const R := Vector3(.398, .276, .402)

static func kind(v: String) -> String:
	return v.get_slice(":", 0)
static func ok(slot: String, v) -> bool:
	return v is String and (v == "" or KINDS.has(kind(v)) and KINDS[kind(v)][0] == slot and (v == kind(v) or v == "bag_blue:side"))
static func called(slot: String, v: String) -> String:
	return ("모자 벗기" if slot == "cap" else "가방 벗기") if v == "" else KINDS[kind(v)][1] + (", 옆으로" if v.ends_with(":side") else "")
static func price(v: String) -> int:
	return KINDS[kind(v)][2] if KINDS.has(kind(v)) else 0
static func free_(slot: String, v: String) -> bool: # everybody's
	return ok(slot, v) and v != "" and price(v) == 0
static func all(slot: String) -> Array:
	return KINDS.keys().filter(func(k): return slot in ["", KINDS[k][0]]).map(func(k): return str(k))

# ---- put on, after the clothes (Figure.dress)
static var laid := {} # hair as it lies under this hat and over this bag
static func put_on(f: Figure) -> void:
	var cap: String = f.wears.get("cap", "")
	var bag: String = f.wears.get("bag", "")
	if cap and not ok("cap", cap):
		cap = ""
	if bag and not ok("bag", bag):
		bag = ""
	if cap == "" and bag == "":
		return
	var g: Dictionary = girth(f, bag) if bag else {back = 0.}
	var back: float = g.back
	for m: MeshInstance3D in f.skins():
		if m.get_meta("part", "") in ["hair", "tie"] and (cap or back):
			m.set_meta("bare", m.mesh) # how an umbrella is held goes by the hair as it is (brolly.gd)
			m.mesh = flat(m.mesh, cap, back)
	if cap:
		_hold(f, "head", cap) # it is drawn from that joint
	if bag == "bag_pocket":
		_hold(f, "hips", bag).transform = g.at
	elif bag == "bag_blue":
		var n := _hold(f, "chest", "bag_blue")
		n.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, .665, -back) - _joint("chest"))
	elif bag == "bag_blue:side":
		_hold(f, "hips", "bag_blue").transform = g.at
	for m in g.get("straps", []):
		f.sk.add_child(_strap(f, m))
## What is different for every coat and skirt, but the same each time it is worn: how far out the back comes, where the bag lies, and the bands.
static var girths := {}
static func girth(f: Figure, bag: String) -> Dictionary:
	var key := bag
	for m: MeshInstance3D in f.skins():
		if m.get_meta("part", "") in Cloth.OF:
			key += " %d" % m.mesh.get_rid().get_id()
	if girths.has(key):
		return girths[key]
	if girths.size() > 60:
		girths.erase(girths.keys()[0])
	var body := Cloth.new(f)
	var o := {back = 0., straps = []}
	var c := Color(KINDS[kind(bag)][4])
	match bag:
		"bag_pocket":
			o.straps.append(_band(body, body.ring(Vector3(0, .5, 0), Vector3.UP, Vector3.BACK, .0065), .011, .0038, c))
			o.at = _lay(body, "hips", Vector3(0, .495, 0), .72, 1.)
		"bag_blue":
			for q in [[0., .66], [-.09, .58], [.09, .58], [-.09, .74], [.09, .74]]:
				o.back = maxf(o.back, body.reach(Vector3(q[0], q[1], 0), Vector3.FORWARD))
			o.back += .004
			for s in [-1., 1.]:
				o.straps.append(_band(body, body.loop(s, o.back), .0145, .0055, c))
		"bag_blue:side": # from the right shoulder, down across to the left hip
			o.straps.append(_band(body, body.ring(Vector3(.045, .63, 0), Vector3(.70, .71, 0).normalized(), Vector3.BACK, .007), .0125, .0045, c))
			o.at = _lay(body, "hips", Vector3(0, .47, 0), .86, .74)
	girths[key] = o
	return o
static func _joint(n: String) -> Vector3:
	var q: Array = Figure.kit.joints[n]
	return Vector3(q[0], q[1], q[2])
static func _hold(f: Figure, bone: String, k: String) -> Node3D:
	var h := BoneAttachment3D.new()
	f.sk.add_child(h)
	h.bone_name = bone
	h.set_meta("trinket", KINDS[k][0])
	var n := Goods.make("w_" + k)
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	h.add_child(n)
	f.trinkets.append(h)
	return n
## A bag against the left hip, `way` round from straight ahead, as it would hang from its strap.
static func _lay(body: Cloth, bone: String, at: Vector3, way: float, size: float) -> Transform3D:
	var d := Vector3(sin(way), 0, cos(way))
	var side := Vector3(cos(way), 0, -sin(way))
	var far := 0.
	for s in [-.06, 0., .06]:
		for y in [-.06, 0.]:
			far = maxf(far, body.reach(at + side * s * size + Vector3(0, y * size, 0), d))
	return Transform3D(Basis(Vector3.UP, way).scaled(Vector3.ONE * size), at + d * (far + .003) - _joint(bone))
## In bed and in the water they are put aside, and on a chair a bag for the back is taken off; after that they are worn again.
static func see(f: Figure, act: String) -> void:
	var away: bool = act in ["swim", "dive"] or f.pit > .2 or f.bed > 0. and act == "sit" or act == "sit" and f.pose in ["lie", "snug", "bedup"]
	var chair: bool = act == "sit" and f.pose == "chair" and f.wears.get("bag", "") == "bag_blue" or act == "lean"
	for n: Node3D in f.trinkets:
		n.visible = not (away or chair and n.get_meta("trinket", "") == "bag")
		if n is BoneAttachment3D and n.bone_name == "hips": # sat down, it lies on the lap instead of in it
			var c: Node3D = n.get_child(0)
			if not c.has_meta("at"):
				c.set_meta("at", c.position)
			c.position = c.get_meta("at") + (Vector3(.01, .05, .02) if act == "sit" else Vector3.ZERO)

## The hair as it lies: inside the hat above its rim, and where a bag is on the back, out behind it.
static func flat(m: ArrayMesh, cap: String, back: float) -> ArrayMesh:
	var key := "%d %s %d" % [m.get_rid().get_id(), cap, roundi(back * 200.)]
	if laid.has(key):
		return laid[key]
	if laid.size() > 60:
		laid.erase(laid.keys()[0])
	var at: Vector3 = AT.get(cap, Vector3.ZERO)
	var turn := Basis(Vector3.RIGHT, TILT)
	var o := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			var p := v[i]
			if cap:
				var q := (p - at) * turn
				var u := smoothstep(-.05, .008, q.y)
				if u > 0.:
					var r := Vector3(q.x / R.x, maxf(q.y, 0.) / R.y, q.z / R.z).length()
					if r > .955:
						var k := .93 + .025 * (1. - .955 / r) # what lay outside stays outside, by a hair
						p = at + turn * q.lerp(Vector3(q.x * k / r, q.y if q.y < 0. else q.y * k / r, q.z * k / r), u)
			if back > 0. and p.z < .02:
				var wide := 1. - smoothstep(.145, .2, absf(p.x))
				var high := smoothstep(.47, .54, p.y) * (1. - smoothstep(.83, .9, p.y))
				var far := -(back + .142)
				p.z = lerpf(p.z, minf(p.z, far + .12 * clampf(p.z + .32, 0., .32)), wide * high)
			v[i] = p
		a[Mesh.ARRAY_VERTEX] = v
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	laid[key] = o
	return o

## What is worn about the body now, without its sleeves: how far out it comes in any direction.
class Cloth extends RefCounted:
	const OF := ["top", "over", "bottom", "legs"]
	var box := {} # which of them lie in each small cube
	var v := PackedVector3Array()
	var b: Array = [] # beside each: whose bones, and how much
	func _init(f: Figure) -> void:
		for m: MeshInstance3D in f.skins():
			if not m.get_meta("part", "") in OF:
				continue
			var arms := range(m.skin.get_bind_count()).map(func(i): return str(m.skin.get_bind_name(i)).left(3) in ["arm", "for", "han"])
			for s in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(s)
				var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var k := B.size() / V.size()
				for i in V.size():
					var arm := 0.
					for j in range(i * k, i * k + k):
						if arms[B[j]]:
							arm += W[j]
					if arm < .45 and V[i].y > .36:
						var c := Vector3i((V[i] / .05).floor())
						if not box.has(c):
							box[c] = PackedInt32Array()
						box[c].append(v.size())
						v.append(V[i])
						b.append([B, W, i * k, k])
	func reach(from: Vector3, way: Vector3, wide := .026) -> float:
		var far := 0.
		for p in v:
			var d := p - from
			var l := d.dot(way)
			if l > far and (d - way * l).length_squared() < wide * wide:
				far = l
		return far
	func near(p: Vector3) -> Array:
		var best := 9.
		var o: Array = []
		var c := Vector3i((p / .05).floor())
		for far in [1, 3, 6]:
			for x in range(-far, far + 1):
				for y in range(-far, far + 1):
					for z in range(-far, far + 1):
						for i in box.get(c + Vector3i(x, y, z), []):
							var d := v[i].distance_squared_to(p)
							if d < best:
								best = d
								o = b[i]
			if o:
				break
		return o
	## A band around everything, in the plane through `mid` that `n` stands up from, pulled tight: it crosses hollows and lies on what sticks out.
	func ring(mid: Vector3, n: Vector3, ahead: Vector3, off: float) -> Array:
		var x := ahead.cross(n).normalized() * -1.
		var z := x.cross(n).normalized() * (1. if x.cross(n).dot(ahead) > 0. else -1.)
		var flat_ := PackedVector2Array()
		for p in v:
			var d := p - mid
			if absf(d.dot(n)) < .016:
				flat_.append(Vector2(d.dot(x), d.dot(z)))
		var hull := Geometry2D.convex_hull(flat_)
		if hull.size() < 4:
			return []
		var grown := Geometry2D.offset_polygon(hull, off, Geometry2D.JOIN_ROUND)
		return _even(grown[0], 72).map(func(q): return [mid + x * q.x + z * q.y, n])
	## One strap of a bag on the back: from its top over the shoulder, down the chest, under the arm and back to its foot.
	func loop(o: float, back: float) -> Array:
		var pts := [Vector3(.062 * o, .775, -back - .01)]
		for q in [[.098, .0, Vector3(0, .8, -.9)], [.108, .0, Vector3(0, 1., -.25)], [.11, .0, Vector3(0, .9, .6)], [.112, -.01, Vector3(0, .45, 1.)], [.114, -.045, Vector3(0, 0, 1.)], [.118, -.08, Vector3(0, 0, 1.)], [.0, -.112, Vector3(.82 * o, 0, .6)], [.0, -.14, Vector3(1. * o, 0, .1)], [.0, -.158, Vector3(1. * o, 0, -.5)]]:
			var from := Vector3(q[0] * o if q[2].x == 0. else .07 * o, .745 + q[1], 0)
			var w: Vector3 = q[2].normalized()
			var p := from + w * (reach(from, w, .022) + .008)
			p.y = minf(p.y, .838) # under a hood, not over it
			pts.append(p)
		pts.append(Vector3(.1 * o, .575, -back - .008))
		var l: Array = []
		for i in pts.size() - 1:
			for u in 6:
				var t := u / 6.
				var p: Vector3 = pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], t)
				l.append([p, Vector3(1, 0, 0) if i < 6 else Vector3(0, 1, 0).lerp(Vector3(1, 0, 0), .4).normalized()])
		l.append([pts[-1], Vector3(0, 1, 0)])
		return l
	static func _even(p: PackedVector2Array, n: int) -> Array:
		var long := 0.
		for i in p.size():
			long += p[i].distance_to(p[(i + 1) % p.size()])
		var o: Array = []
		var i := 0
		var gone := 0.
		for k in n + 1:
			var want := long * k / n
			while i < p.size() and gone + p[i % p.size()].distance_to(p[(i + 1) % p.size()]) < want - .00001:
				gone += p[i % p.size()].distance_to(p[(i + 1) % p.size()])
				i += 1
			var a := p[i % p.size()]
			var c := p[(i + 1) % p.size()]
			o.append(a.lerp(c, clampf((want - gone) / maxf(a.distance_to(c), .00001), 0., 1.)))
		return o
## A flat band along [[where, which way is its width], …], moving with the cloth it lies on.
static func _strap(f: Figure, m: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.set_meta("part", "strap")
	n.set_meta("k", "clay")
	n.set_meta("trinket", "bag")
	n.mesh = m
	n.skin = f.root.get_meta("skin")
	n.skeleton = NodePath("..")
	if Goods.isle:
		Goods.isle.dress(n, true)
	f.trinkets.append(n)
	return n
static func _band(body: Cloth, l: Array, half: float, thick: float, c: Color) -> ArrayMesh:
	var m := ArrayMesh.new()
	if l.size() < 3:
		return m
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	for q in [[Mesh.ARRAY_VERTEX, PackedVector3Array()], [Mesh.ARRAY_NORMAL, PackedVector3Array()], [Mesh.ARRAY_COLOR, PackedColorArray()], [Mesh.ARRAY_BONES, PackedInt32Array()], [Mesh.ARRAY_WEIGHTS, PackedFloat32Array()], [Mesh.ARRAY_INDEX, PackedInt32Array()]]:
		a[q[0]] = q[1]
	const SHAPE := [[-1., -.6], [-1., .6], [-.86, 1.], [.86, 1.], [1., .6], [1., -.6]]
	for i in l.size():
		var p: Vector3 = l[i][0]
		var t: Vector3 = ((l[mini(i + 1, l.size() - 1)][0] as Vector3) - (l[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var w: Vector3 = ((l[i][1] as Vector3) - t * t.dot(l[i][1])).normalized()
		var up := t.cross(w)
		if up.dot(p - Vector3(0, minf(p.y, .74), 0)) < 0.:
			up = -up
		var who := body.near(p)
		var most: Array = range(who[3]).map(func(j): return [who[1][who[2] + j], who[0][who[2] + j]]) if who else [[1., 0]] # there may be eight of them; four are kept
		most.sort_custom(func(x, y): return x[0] > y[0])
		most = most.slice(0, 4)
		var all: float = most.reduce(func(r, q): return r + q[0], 0.)
		for s in SHAPE:
			a[Mesh.ARRAY_VERTEX].append(p + w * s[0] * half + up * s[1] * thick)
			a[Mesh.ARRAY_NORMAL].append((w * (s[0] if absf(s[0]) == 1. else 0.) * .7 + up * maxf(s[1], .2)).normalized())
			a[Mesh.ARRAY_COLOR].append(c if s[1] > 0. else c.darkened(.2))
			for j in 4:
				a[Mesh.ARRAY_BONES].append(most[j][1] if j < most.size() else 0)
				a[Mesh.ARRAY_WEIGHTS].append(most[j][0] / all if j < most.size() else 0.)
		if i:
			for s in SHAPE.size():
				var q0 := (i - 1) * SHAPE.size() + s
				var q1 := (i - 1) * SHAPE.size() + (s + 1) % SHAPE.size()
				a[Mesh.ARRAY_INDEX].append_array([q0, q1, q0 + SHAPE.size(), q1, q1 + SHAPE.size(), q0 + SHAPE.size()])
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
