class_name Place extends RefCounted
## The lie of the land: heights, water, what blocks you, bridges and floors.
static var d: Dictionary
static var h: PackedFloat32Array
static var w: PackedFloat32Array
static var hash := {}
static var treads := {} # steps by 4 m square
const STEP := .5

static func setup(info: Dictionary) -> void:
	d = info
	var b := FileAccess.get_file_as_bytes("res://baked/land.bin")
	var n := int(d.nx) * int(d.nz) * 4
	h = b.slice(0, n).to_float32_array()
	w = b.slice(n, n * 2).to_float32_array()
	for s in d.solids:
		var r := (Vector2(s[2], s[3]).length() if s[3] else float(s[2])) + .5
		for i in range(floori((s[0] - r) / 4.), floori((s[0] + r) / 4.) + 1):
			for k in range(floori((s[1] - r) / 4.), floori((s[1] + r) / 4.) + 1):
				var q := Vector2i(i, k)
				if not hash.has(q):
					hash[q] = []
				hash[q].append(s)

	for s in d.get("steps", []):
		for i in range(floori((s[0] - 3.) / 4.), floori((s[0] + 3.) / 4.) + 1):
			for k in range(floori((s[1] - 3.) / 4.), floori((s[1] + 3.) / 4.) + 1):
				var q := Vector2i(i, k)
				if not treads.has(q):
					treads[q] = []
				treads[q].append(s)

## The step under you: its top, and how far up the flight you are, counted in steps.
static func stair(x: float, z: float) -> Dictionary:
	var o := {}
	for s in treads.get(Vector2i(floori(x / 4.), floori(z / 4.)), []):
		var u: float = (x - s[0]) * s[2] + (z - s[1]) * s[3]
		if absf(u) <= s[4] + .03 and absf((z - s[1]) * s[2] - (x - s[0]) * s[3]) <= s[5] and (o.is_empty() or s[6] > o.y):
			o = {y = s[6], u = s[8] + .5 + u / (2. * s[4]), up = Vector2(s[2], s[3]), run = s[7]}
	return o

static func solids_add(x: float, z: float, r: float) -> void:
	var q := Vector2i(floori(x / 4.), floori(z / 4.))
	for i in range(-1, 2):
		for k in range(-1, 2):
			var c := q + Vector2i(i, k)
			if not hash.has(c):
				hash[c] = []
			hash[c].append([x, z, r, 0., 0.])

## Things that can be moved keep their own entry, so it can be taken out again.
static var moving := {}
static func put_solid(id, s: Array) -> void:
	drop_solid(id)
	moving[id] = s
	var r := Vector2(s[2], s[3]).length() + .5
	for i in range(floori((s[0] - r) / 4.), floori((s[0] + r) / 4.) + 1):
		for k in range(floori((s[1] - r) / 4.), floori((s[1] + r) / 4.) + 1):
			var q := Vector2i(i, k)
			if not hash.has(q):
				hash[q] = []
			hash[q].append(s)
static func drop_solid(id) -> void:
	if not moving.has(id):
		return
	var s: Array = moving[id]
	moving.erase(id)
	var r := Vector2(s[2], s[3]).length() + .5
	for i in range(floori((s[0] - r) / 4.), floori((s[0] + r) / 4.) + 1):
		for k in range(floori((s[1] - r) / 4.), floori((s[1] + r) / 4.) + 1):
			hash[Vector2i(i, k)].erase(s)

## A wall or a trunk to rest your back on: [where you stand, which way you look], or nothing.
static var leans := {}
static func lean_at(p: Vector2, reach := .8) -> Array:
	if leans.is_empty():
		leans = {all = {}}
		var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://baked/leans.json"))
		for k in ["walls", "trunks"]:
			for s in o[k]:
				var q := Vector2i(floori(s[0] / 4.), floori(s[1] / 4.))
				if not leans.all.has(q):
					leans.all[q] = []
				leans.all[q].append([k == "walls", Vector2(s[0], s[1]), s[2]])
	var best := []
	var c := Vector2i(floori(p.x / 4.), floori(p.y / 4.))
	for i in range(-1, 2):
		for k in range(-1, 2):
			for s in leans.all.get(c + Vector2i(i, k), []):
				var at: Vector2 = s[1]
				var a: float = s[2]
				if not s[0]: # any side of a trunk
					if p.distance_to(at) > s[2] + reach + .35:
						continue
					var way := (p - at).normalized() if p != at else Vector2(0, 1)
					a = atan2(way.x, way.y)
					at += way * (s[2] + .33)
				if p.distance_to(at) < reach and stand(at + Vector2(sin(a), cos(a)) * .45, .25):
					reach = p.distance_to(at)
					best = [at, a]
	return best

static func _at(g: PackedFloat32Array, x: float, z: float) -> float:
	var nx := int(d.nx)
	var u := clampf((x + d.hx) / d.cell, 0., nx - 1.001)
	var v := clampf((z + d.hz) / d.cell, 0., d.nz - 1.001)
	var i := int(u)
	var k := int(v)
	var a := u - i
	var q := k * nx + i
	return lerpf(lerpf(g[q], g[q + 1], a), lerpf(g[q + nx], g[q + nx + 1], a), v - k)

# ---- rooms: far beyond the sea, each with its own small map of the floor
const ROOMS_AT := 600.
static var rooms: Array = [] # {at, x, z, nx, nz, cell, map, name}
static func add_room(at: Vector2, f: Dictionary, name: String) -> void:
	for r in rooms:
		if r.at == at:
			return
	rooms.append({at = at, x = at.x + f.x, z = at.y + f.z, nx = int(f.nx), nz = int(f.nz), cell = float(f.cell), map = Marshalls.base64_to_raw(f.map), name = name})
## A room whose walls can move.
static func set_room(at: Vector2, f: Dictionary, name: String) -> void:
	rooms = rooms.filter(func(r): return r.at != at)
	add_room(at, f, name)
## The room around x, and its floor there in centimetres; 255 where nobody can stand.
static func room_at(x: float) -> Dictionary:
	for r in rooms:
		if absf(x - r.at.x) < 20.:
			return r
	return {}
static func _tile(x: float, z: float) -> int:
	var r := room_at(x)
	if r.is_empty():
		return 255
	var i := floori((x - r.x) / r.cell)
	var k := floori((z - r.z) / r.cell)
	return 255 if i < 0 or k < 0 or i >= r.nx or k >= r.nz else r.map[k * r.nx + i]
static func _floor(x: float, z: float) -> float:
	var c := _tile(x, z)
	if c < 255:
		return c * .01
	for d in [.1, .2, .3, .45]: # under a table: as high as beside it
		var best := 255
		for a in 8:
			best = mini(best, _tile(x + cos(a * PI / 4.) * d, z + sin(a * PI / 4.) * d))
		if best < 255:
			return best * .01
	return 0.

static func ground(x: float, z: float) -> float:
	return _at(h, x, z) if x < ROOMS_AT else _floor(x, z)
static func water(x: float, z: float) -> float:
	return _at(w, x, z) if x < ROOMS_AT else -9.

static func span(x: float, z: float) -> Dictionary:
	if x > ROOMS_AT:
		return {}
	var best := {}
	for s in d.spans:
		var a := Vector2(s.a[0], s.a[1])
		var v := Vector2(s.b[0], s.b[1]) - a
		var p := Vector2(x, z) - a
		var t := p.dot(v) / v.length_squared()
		var o := absf(p.cross(v)) / v.length()
		if t > -.01 and t < 1.01 and o < s.w:
			var c := clampf(t, 0., 1.)
			var got := {y = lerpf(s.y0, s.y1, c) + float(s.get("up", 0.)) * 4. * c * (1. - c), edge = s.w - o, arch = s.kind == "arch", t = t}
			if best and absf(got.y - best.y) < .3: # where two decks meet you are as far from the edge as the wider way allows
				best.edge = maxf(best.edge, got.edge)
			elif best.is_empty():
				best = got
	return best

## Height you would stand at.
static func walk_y(x: float, z: float) -> float:
	if x > ROOMS_AT:
		return _floor(x, z)
	var s := span(x, z)
	if s:
		return maxf(s.y, ground(x, z)) if s.arch else s.y
	for f in d.floors:
		if Vector2(x - f[0], z - f[1]).length() < f[2]:
			return f[3]
	var t := stair(x, z)
	return t.y if t else ground(x, z)

static func _ok(p: Vector2, q: Vector2, y: float, r: float) -> bool:
	var s := span(q.x, q.y)
	if s and s.edge < .26 and s.t > .03 and s.t < .97:
		return false
	var ny := walk_y(q.x, q.y)
	if absf(ny - y) > .55:
		return false
	if q.x > ROOMS_AT: # indoors the map says it all; you squeeze between chairs a little closer than between trees
		if _tile(q.x, q.y) == 255 or absf(ny - y) > .36:
			return false
		for a in 8:
			if _tile(q.x + cos(a * PI / 4.) * r * .72, q.y + sin(a * PI / 4.) * r * .72) == 255:
				return false
	elif not s:
		if water(q.x, q.y) - ny > .22 or ny < -.25:
			return false
		var g := maxf(p.distance_to(q), .02)
		if (ny - y) / g > 1.5 and ny - y > .08 and not (ny - y < .34 and (stair(q.x, q.y) or span(p.x, p.y))): # a stair, or off the end of a deck
			return false
		if steep(q, ny) and (p == q or ny < y or not steep(p, y)): # nobody stands on the face of a bank. Whoever is on one may only go up it
			return false
	return not solid(q, r) or _away(p, q, r)
## Where the land is no place to stand: a bank that would reach into your shoulder, and by the water any slope too steep for a beach.
## So a shore is one of two things. On sand you walk in and out; on a bank you are on top of it, or you swim (play.gd, ashore).
const BANK := .45
const SHORE := .28 # as much as the ground may rise in a shoulder's width by the water: about 48 degrees
static func steep(q: Vector2, y: float) -> bool:
	var b := bank(q, y)
	return b > BANK or b > SHORE and _wet_below(q, y)
static func _wet_below(q: Vector2, y: float) -> bool:
	var down := Vector2.ZERO
	for v in SIDE:
		down -= v * ground(q.x + v.x, q.y + v.y)
	down = down.normalized()
	for i in range(0, 13):
		var a := q + down * i * .25
		if water(a.x, a.y) - ground(a.x, a.y) > .22:
			return y - water(a.x, a.y) < 2.8
	return false
## How far the ground beside you rises over your feet, a shoulder's width away.
static func bank(q: Vector2, y: float) -> float:
	var m := 0.
	if stair(q.x, q.y):
		return m
	for a in 8:
		m = maxf(m, ground(q.x + SIDE[a].x, q.y + SIDE[a].y) - y)
	return m
static var SIDE: Array = range(8).map(func(a): return Vector2.from_angle(a * PI / 4.) * .25)
## Something that cannot be walked through, wherever the ground may be.
static func solid(q: Vector2, r: float) -> bool:
	for c in hash.get(Vector2i(floori(q.x / 4.), floori(q.y / 4.)), []):
		var dx: float = q.x - c[0]
		var dz: float = q.y - c[1]
		if c[3]:
			var cs := cos(c[4])
			var sn := sin(c[4])
			if absf(dx * cs - dz * sn) < c[2] + r and absf(dx * sn + dz * cs) < c[3] + r:
				return true
		elif dx * dx + dz * dz < (c[2] + r) * (c[2] + r):
			return true
	return false

## Somebody came to stand where you are, or a thing was put there: you walk out of it, and not further in.
static func _away(p: Vector2, q: Vector2, r: float) -> bool:
	for c in hash.get(Vector2i(floori(q.x / 4.), floori(q.y / 4.)), []):
		var o := Vector2(c[0], c[1])
		if c[3]:
			if solid_one(c, q, r):
				return false
		elif q.distance_to(o) < c[2] + r and not (p.distance_to(o) < c[2] + r and q.distance_to(o) > p.distance_to(o) + .0001 and moving.values().any(func(m): return is_same(m, c))):
			return false
	return true
static func solid_one(c: Array, q: Vector2, r: float) -> bool:
	var dx: float = q.x - c[0]
	var dz: float = q.y - c[1]
	if not c[3]:
		return dx * dx + dz * dz < (c[2] + r) * (c[2] + r)
	var cs := cos(c[4])
	var sn := sin(c[4])
	return absf(dx * cs - dz * sn) < c[2] + r and absf(dx * sn + dz * cs) < c[3] + r
static func slide(p: Vector2, q: Vector2, y: float, r := .3) -> Vector2:
	if _ok(p, q, y, r):
		return q
	var v := q - p
	for a in [.6, -.6, 1.15, -1.15]:
		var t: Vector2 = p + v.rotated(a) * cos(a)
		if _ok(p, t, y, r):
			return t
	return p

## A ledge ahead that can be hopped, up or down: where you land, or null. Never so high that you could not hop back.
const HOP := 1.05
static func ledge(p: Vector2, way: Vector2, y: float, r := .3) -> Variant:
	if span(p.x, p.y) or p.x > ROOMS_AT:
		return null
	for k in [.7, .9, 1.1, 1.3, 1.5]:
		var q: Vector2 = p + way * k
		var ny := walk_y(q.x, q.y)
		if absf(ny - y) < .2 or absf(ny - y) > HOP or not stand(q, r):
			continue
		# there must be room to stand, not only to touch
		var flat := true
		for a in 8:
			var e := q + Vector2.from_angle(a * PI / 4.) * .3
			if absf(walk_y(e.x, e.y) - ny) > .26:
				flat = false
		if flat:
			return q
	return null

## Dry, clear of everything solid, and not on a bridge.
static func stand(q: Vector2, r := .3) -> bool:
	var y := walk_y(q.x, q.y)
	if q.x < ROOMS_AT and (span(q.x, q.y) or water(q.x, q.y) - y > .02 or y < .2):
		return false
	return _ok(q, q, y, r)

## The nearest place to p where you can stand and walk away from.
static func free_near(p: Vector2) -> Vector2:
	for i in 500:
		var q := p + Vector2.from_angle(i * 2.4) * .16 * sqrt(float(i))
		if stand(q, .3) and _leads(q):
			return q
	return p
static func _leads(from: Vector2, far := 3.) -> bool:
	var seen := {Vector2i.ZERO: walk_y(from.x, from.y)}
	var todo := [Vector2i.ZERO]
	while todo:
		var c: Vector2i = todo.pop_back()
		for v in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + v
			var a := from + Vector2(c) * .15
			var b := from + Vector2(n) * .15
			if seen.has(n) or not _ok(a, b, seen[c], .3):
				continue
			if b.distance_to(from) > far:
				return true
			seen[n] = walk_y(b.x, b.y)
			todo.append(n)
	return false

## The top of whatever stands here, for the camera.
## Seen `by` somebody who stands before a house, on its porch or under its eave, its roof does not lie over the open air in front of its door: only what is behind the front counts.
static func top(x: float, z: float, by := Vector2.INF) -> float:
	if x > ROOMS_AT:
		return 0.
	for b in d.places:
		var dx: float = x - b.x
		var dz: float = z - b.z
		if absf(dx) < 7. and absf(dz) < 7.:
			var cs := cos(b.r)
			var sn := sin(b.r)
			var deep := dx * sn + dz * cs
			if absf(dx * cs - dz * sn) < b.w / 2. + .8 and absf(deep) < b.d / 2. + .8:
				if by.is_finite() and b.door:
					var front: float = (b.door[0] - b.x) * sn + (b.door[1] - b.z) * cs - .35
					var at := by - Vector2(b.x, b.z)
					if deep > front and at.x * sn + at.y * cs > front and absf(at.x * cs - at.y * sn) < b.w / 2. + .8 and absf(at.y * cs + at.x * sn) < b.d / 2. + .8:
						continue
				return b.y + b.h
	return ground(x, z)

## Nothing solid within r: no rock where the float should land.
static func bare(q: Vector2, r: float) -> bool:
	for s in hash.get(Vector2i(floori(q.x / 4.), floori(q.y / 4.)), []):
		if q.distance_to(Vector2(s[0], s[1])) < s[2] + r:
			return false
	return true

## Which way there is water to fish, or null.
static func shore(p: Vector2, facing: float) -> Variant:
	for i in [0, 1, -1, 2, -2, 3, -3, 4]:
		var a: float = facing + i * PI / 4.
		var q := p + Vector2(sin(a), cos(a)) * 2.6
		if not span(q.x, q.y) and water(q.x, q.y) - ground(q.x, q.y) > .45:
			return a
	return null

## Whose water it is there: "hill" above the falls (the pool, the star tarn and the stream between them), "lake" (the lily pond too),
## "mouth" where either stream meets the sea, "river", or "coast".
const MOUTHS := [[Vector2(-15.7, 7), Vector2(-15, 19)], [Vector2(42.5, 16), Vector2(37, 25.5)]] # godot-forge/moshi/map.js, RIVERS
static func pond(p: Vector2) -> String:
	var y := water(p.x, p.y)
	if y > 9.:
		return "hill"
	if Vector2(p.x - 72., (p.y + 27.) * 1.15).length() < 15. or Vector2(p.x + 101., (p.y + 15.) * 1.15).length() < 10.5:
		return "lake"
	if MOUTHS.any(func(m): return p.distance_to(Geometry2D.get_closest_point_to_segment(p, m[0], m[1])) < 6.):
		return "mouth"
	return "coast" if y < .35 else "river"

static func region(p: Vector2) -> String:
	if p.x > ROOMS_AT:
		return room_at(p.x).get("name", "")
	var x := p.x
	var z := p.y
	var up := z + x * x / 560.
	if Vector2(x + 14.4, z - 47.).length() < 11.:
		return "정자섬"
	if Vector2(x - 72., z + 27.).length() < 19.:
		return "호수"
	if p.length() < 13.:
		return "광장"
	if z < -84.:
		return "뒷산"
	if Vector2(x + 101., z + 15.).length() < 13.:
		return "연꽃못"
	if x > 122. and z < -24.:
		return "캠핑 숲"
	if x > 52. and z < -8.:
		return "솔숲"
	if x > 124.:
		return "긴 모래사장"
	if x > 60. and z > 14.:
		return "동쪽 곶"
	if x < -92. and z < -20.:
		return "대숲"
	if x < -98.:
		return "꽃 언덕"
	if up < -53.:
		return "셋째 단"
	if up < -27.:
		return "둘째 단"
	if x < -54.:
		return "들판"
	if x < -20. and z < 3.:
		return "서쪽 길"
	return "물가 거리"
