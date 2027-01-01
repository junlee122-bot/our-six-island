class_name Ankle extends RefCounted
## Where long trousers meet shoes. Everybody mixes what they like, so no pair is written down: the hem is measured,
## and what stands out of it above the instep (a collar, a sock, a loop) is drawn in under the cloth. The sole, the toe and bare ankles stay as they are.
const FROM := .085 # below this it is the shoe itself
const TO := .12
const BOOT := .21 # higher than this it is a boot and worn over them
const ROUND := 24
static var hems := {} # of each trousers: {[side, direction, height]: how far out the cloth comes}
static var done := {}

static func _cell(p: Vector3) -> Vector3i:
	var o := signf(p.x)
	return Vector3i(int(o), posmod(floori((atan2(p.z, p.x - o * .1) + PI) / TAU * ROUND), ROUND), floori(p.y / .012))
static func _far(p: Vector3) -> float:
	return Vector2(p.x - signf(p.x) * .1, p.z).length()
static func hem(m: Mesh) -> Dictionary:
	var id := m.get_rid().get_id()
	if not hems.has(id):
		var t := {}
		for s in m.get_surface_count():
			for p in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if p.y < .24 and absf(p.x) > .004:
					var c := _cell(p)
					t[c] = maxf(t.get(c, 0.), _far(p))
		for c in t.keys(): # a gap between two points of the cloth is still cloth
			for d in [Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1)]:
				var n := Vector3i(c.x, posmod(c.y + d.y, ROUND), c.z + d.z)
				if not t.has(n):
					t[n] = t[c]
		hems[id] = t
	return hems[id]
## The shoes as they look under these trousers: the same ones, if nothing stands out.
static func under(shoes: ArrayMesh, trousers: Mesh) -> ArrayMesh:
	if shoes.get_aabb().end.y > BOOT or trousers.get_aabb().position.y > .16:
		return shoes
	var key := "%d %d" % [shoes.get_rid().get_id(), trousers.get_rid().get_id()]
	if done.has(key):
		return done[key]
	if done.size() > 80:
		done.erase(done.keys()[0])
	var t := hem(trousers)
	var o := ArrayMesh.new()
	var any := false
	for s in shoes.get_surface_count():
		var a := shoes.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			var p := v[i]
			if p.y > FROM and absf(p.x) > .004:
				var r := _far(p)
				var in_: float = t.get(_cell(p), 9.) - .007
				if r > in_:
					var k := lerpf(1., maxf(in_, .02) / r, smoothstep(FROM, TO, p.y))
					var x := signf(p.x) * .1
					v[i] = Vector3(x + (p.x - x) * k, p.y, p.z * k)
					any = true
		a[Mesh.ARRAY_VERTEX] = v
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	done[key] = o if any else shoes
	return done[key]
