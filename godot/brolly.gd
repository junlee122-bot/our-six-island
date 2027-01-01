class_name Brolly extends RefCounted
## Umbrellas: what the lantern shop has in the stand by its door, and how one is held over whatever hair somebody has today.
## Everyone has the yellow one from the start. Another colour is bought once and worn like a coat; "" is the yellow one.
const PRICE := 500 # 임시. 두 색을 이은 것은 200 더
const YELLOW := "처음 우산"
const KINDS := { # name, cloth, and every second panel if it is another colour
	butter = ["버터 우산", "#f2dfa6"], brick = ["벽돌 우산", "#b5563f"], rose = ["마른 장미 우산", "#cf969a"], moss = ["이끼 우산", "#75875a"],
	sky = ["흐린 하늘 우산", "#8fb2c6"], navy = ["밤바다 우산", "#35486e"], lavender = ["라벤더 우산", "#a196bd"], ink = ["먹색 우산", "#45414a"],
	mint2 = ["박하와 크림 우산", "#8fbfa8", "#f6eeda"], navy2 = ["밤바다와 크림 우산", "#3a4f78", "#f6eeda"], tomato2 = ["토마토와 크림 우산", "#c9523f", "#f8eedd"], cocoa2 = ["코코아와 살구 우산", "#7a5546", "#eebf9b"],
}
const PANELS := ["#e8b23a", "#e9b742"] # the yellow one's own, one after the other (godot-forge/goods/tools.js)
static func price(id: String) -> int:
	return PRICE + (200 if KINDS[id].size() > 2 else 0) if KINDS.has(id) else 0
static func called(id: String) -> String:
	return KINDS[id][0] if KINDS.has(id) else YELLOW

static var cut := {} # colour -> its mesh
static func make(id: String) -> Node3D:
	var n := Goods.make("brolly")
	if KINDS.has(id):
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var key: String = id + str((m.mesh as Mesh).get_rid().get_id())
			if not cut.has(key):
				cut[key] = _cloth(m.mesh, id)
			m.mesh = cut[key]
	return n
static func _cloth(from: Mesh, id: String) -> ArrayMesh:
	var o := ArrayMesh.new()
	var was := PANELS.map(func(c): return Color(c))
	var now := [Color(KINDS[id][1]), Color(KINDS[id][-1])]
	for s in from.get_surface_count():
		var a := from.surface_get_arrays(s)
		if a[Mesh.ARRAY_COLOR]:
			var C: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in C.size():
				for k in 2:
					if absf(C[i].r - was[k].r) + absf(C[i].g - was[k].g) + absf(C[i].b - was[k].b) < .02:
						C[i] = now[k]
						break
			a[Mesh.ARRAY_COLOR] = C
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		o.surface_set_material(s, from.surface_get_material(s))
	return o

# ---- how it is held. Hair changes all the time, so nobody has a place of their own written down: it is found from the head as it is now.
const STICK := .05 # this much air at least between the stick and any hair
const TOP := .98 # where the cloth sits on the stick, and how it curves down from there
const WIDE := .87
## The ways to try, the best first: how far out the arm is, how far the stick leans out, how far back. Best is the one whose top
## comes nearest to over the head and is still laid back; where hair is in the way, the next.
static var ways := []
static func _ways(f: Figure) -> Array:
	if ways.is_empty():
		var head := Vector2(Figure.kit.joints.head[0], Figure.kit.joints.head[2])
		for z in [0., .2, .4, .55, .7, .85, 1., 1.2]:
			var grip := _grip(f, z)
			for back in [.1, .15, .2, .25, .3, .36]:
				for o in 12:
					var out := -.1 + o * .05
					var hub := grip + Vector3(out, 1., -back).normalized() * 1.1
					var off := Vector2(hub.x, hub.z).distance_to(head + Vector2(0, -.06))
					ways.append([off + 2.5 * maxf(0., off - .64) + 1.2 * maxf(0., .3 - back) + .1 * absf(z - .85), z, out, back])
		ways.sort_custom(func(a, b): return a[0] < b[0])
	return ways
static var found := {} # what is on the head -> [hold_pose.z, which way it goes up]. The hair there is now was measured beforehand
## (bake_brolly.gd), for when the rain starts everybody opens theirs at once; hair nobody measured yet is measured when it is first needed.
const BOOK := "res://people/brolly.json"
static func key(f: Figure) -> String:
	return "%s %s%s" % [f.wears.get("hair", ""), f.wears.get("coat", ""), " " + f.wears.cap if f.wears.get("cap", "") else ""]
static func fit(f: Figure) -> void:
	if found.is_empty() and FileAccess.file_exists(BOOK):
		found = JSON.parse_string(FileAccess.get_file_as_string(BOOK))
	var k := key(f)
	if not found.has(k):
		found[k] = measure(f)
	var q: Array = found[k]
	f.hold_pose.z = q[0]
	f.slant = Vector3(q[1], 1., -q[2])
static func measure(f: Figure) -> Array:
	return _look(f, f.sk.get_children().filter(func(n): return n is MeshInstance3D and not n.is_queued_for_deletion() and n.skin and n.mesh and n.get_meta("part", "") in ["hair", "tie", "head", "hat"]))
## Where the left hand is, as the bones hang now but for the arm: the chest upright, the arm as it holds.
static func _grip(f: Figure, z: float) -> Vector3:
	var J: Dictionary = Figure.kit.joints
	var at := func(n: String) -> Vector3: return Vector3(J[n][0], J[n][1], J[n][2])
	var up := Basis.from_euler(Vector3(f.hold_pose.x, f.hold_pose.y, z + .26), EULER_ORDER_XYZ)
	var fore := up * Basis.from_euler(Vector3(f.hold_fore, 0, 0), EULER_ORDER_XYZ)
	return at.call("armL") + up * Vector3(0, -at.call("armL").distance_to(at.call("foreL")), 0) + fore * (Vector3(0, -at.call("foreL").distance_to(at.call("handL")), 0) + Vector3(0, -.05, .02))
static func _look(f: Figure, on: Array) -> Array:
	var J: Array = Figure.kit.joints.head
	var neck := Vector3(J[0], J[1], J[2])
	var seen := {} # one point for every bit of hair as big as a finger's breadth
	for n in on:
		var turns := []
		for b in n.skin.get_bind_count():
			turns.append(0 if n.skin.get_bind_name(b) in ["armL", "foreL", "handL"] else 1 if n.skin.get_bind_name(b) == "head" else 2)
		var mesh: Mesh = n.mesh if f.wears.get("cap", "") else n.get_meta("bare", n.mesh) # a bag moves the hair a little: that is not measured
		for s in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(s)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var k := B.size() / V.size()
			for v in range(0, V.size(), maxi(1, V.size() / 5000)):
				if V[v].y < neck.y - .25:
					continue
				var top := v * k
				for j in range(v * k, v * k + k):
					if W[j] > W[top]:
						top = j
				if turns[B[top]] and W[top] > 0.:
					seen[Vector4i(roundi(V[v].x / .022), roundi(V[v].y / .022), roundi(V[v].z / .022), turns[B[top]])] = V[v]
	for h in f.trinkets:
		if is_instance_valid(h) and h.get_meta("trinket", "") == "cap":
			for n in h.find_children("*", "MeshInstance3D", true, false):
				for s in n.mesh.get_surface_count():
					for q in n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
						var v: Vector3 = neck + n.transform * q
						seen[Vector4i(roundi(v.x / .022), roundi(v.y / .022), roundi(v.z / .022), 1)] = v
	var P := PackedVector3Array()
	for c in seen:
		var v: Vector3 = seen[c]
		if c.w == 1: # the head looks about; holding one, it does not turn far (figure.gd, update)
			for a in [-.16, .1, .34]:
				P.append(neck + (v - neck).rotated(Vector3.UP, a))
		else:
			P.append(v)
	var best := [Figure.POSE, Figure.LEAN.x, -Figure.LEAN.z]
	var most := -9.
	var last := Vector3.ZERO # what was in the way last time is most likely in the way again
	for q in _ways(f):
		var grip := _grip(f, q[1])
		var way := Vector3(q[2], 1., -q[3]).normalized()
		var near := 9.
		var bit := Vector3.ZERO
		if most > -9.:
			var p := last - grip
			if p.y > .27 and (p - way * p.dot(way)).length() < minf(STICK, most):
				continue
		for v in P:
			var p := v - grip
			if p.y < .27:
				continue
			var h := p.dot(way)
			var r := (p - way * h).length()
			if r < near:
				near = r
				bit = v
			if r < WIDE: # the cloth from within: closer than this and the hair comes out at the top
				near = minf(near, TOP + remap(r, 0., WIDE, .38, .02) - h - .03)
			if near < STICK and near < most:
				break
		last = bit
		if near > most:
			most = near
			best = [q[1], snappedf(q[2], .01), q[3]]
		if near > STICK:
			break
	return best
