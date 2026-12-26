class_name Place extends RefCounted
## The lie of the land: heights, water, what blocks you, bridges and floors.
static var d: Dictionary
static var h: PackedFloat32Array
static var w: PackedFloat32Array
static var hash := {}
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

static func solids_add(x: float, z: float, r: float) -> void:
	var q := Vector2i(floori(x / 4.), floori(z / 4.))
	for i in range(-1, 2):
		for k in range(-1, 2):
			var c := q + Vector2i(i, k)
			if not hash.has(c):
				hash[c] = []
			hash[c].append([x, z, r, 0., 0.])

static func _at(g: PackedFloat32Array, x: float, z: float) -> float:
	var nx := int(d.nx)
	var u := clampf((x + d.hx) / d.cell, 0., nx - 1.001)
	var v := clampf((z + d.hz) / d.cell, 0., d.nz - 1.001)
	var i := int(u)
	var k := int(v)
	var a := u - i
	var q := k * nx + i
	return lerpf(lerpf(g[q], g[q + 1], a), lerpf(g[q + nx], g[q + nx + 1], a), v - k)

static func ground(x: float, z: float) -> float:
	return _at(h, x, z)
static func water(x: float, z: float) -> float:
	return _at(w, x, z)

static func span(x: float, z: float) -> Dictionary:
	for s in d.spans:
		var a := Vector2(s.a[0], s.a[1])
		var v := Vector2(s.b[0], s.b[1]) - a
		var p := Vector2(x, z) - a
		var t := p.dot(v) / v.length_squared()
		var o := absf(p.cross(v)) / v.length()
		if t > -.01 and t < 1.01 and o < s.w:
			var c := clampf(t, 0., 1.)
			return {y = lerpf(s.y0, s.y1, c) + float(s.get("up", 0.)) * 4. * c * (1. - c), edge = s.w - o, arch = s.kind == "arch", t = t}
	return {}

## Height you would stand at.
static func walk_y(x: float, z: float) -> float:
	var s := span(x, z)
	if s:
		return maxf(s.y, ground(x, z)) if s.arch else s.y
	for f in d.floors:
		if Vector2(x - f[0], z - f[1]).length() < f[2]:
			return f[3]
	return ground(x, z)

static func _ok(p: Vector2, q: Vector2, y: float, r: float) -> bool:
	var s := span(q.x, q.y)
	if s and s.edge < .26 and s.t > .03 and s.t < .97:
		return false
	var ny := walk_y(q.x, q.y)
	if absf(ny - y) > .55:
		return false
	if not s:
		if water(q.x, q.y) - ny > .22 or ny < -.25:
			return false
		var g := maxf(p.distance_to(q), .02)
		if (ny - y) / g > 1.5 and ny - y > .08:
			return false
	for c in hash.get(Vector2i(floori(q.x / 4.), floori(q.y / 4.)), []):
		var dx: float = q.x - c[0]
		var dz: float = q.y - c[1]
		if c[3]:
			var cs := cos(c[4])
			var sn := sin(c[4])
			if absf(dx * cs - dz * sn) < c[2] + r and absf(dx * sn + dz * cs) < c[3] + r:
				return false
		elif dx * dx + dz * dz < (c[2] + r) * (c[2] + r):
			return false
	return true

static func slide(p: Vector2, q: Vector2, y: float, r := .3) -> Vector2:
	if _ok(p, q, y, r):
		return q
	var v := q - p
	for a in [.6, -.6, 1.15, -1.15]:
		var t: Vector2 = p + v.rotated(a) * cos(a)
		if _ok(p, t, y, r):
			return t
	return p

## The top of whatever stands here, for the camera.
static func top(x: float, z: float) -> float:
	for b in d.places:
		var dx: float = x - b.x
		var dz: float = z - b.z
		if absf(dx) < 7. and absf(dz) < 7.:
			var cs := cos(b.r)
			var sn := sin(b.r)
			if absf(dx * cs - dz * sn) < b.w / 2. + .8 and absf(dx * sn + dz * cs) < b.d / 2. + .8:
				return b.y + b.h
	return ground(x, z)

## Which way there is water to fish, or null.
static func shore(p: Vector2, facing: float) -> Variant:
	for i in [0, 1, -1, 2, -2, 3, -3, 4]:
		var a: float = facing + i * PI / 4.
		var q := p + Vector2(sin(a), cos(a)) * 2.6
		if not span(q.x, q.y) and water(q.x, q.y) - ground(q.x, q.y) > .45:
			return a
	return null

static func region(p: Vector2) -> String:
	var x := p.x
	var z := p.y
	if Vector2(x - 84., z - 50.).length() < 13.:
		return "등대 곶"
	if Vector2(x - 57., z + 31.).length() < 17.:
		return "호수"
	if Vector2(x + 8., z + 41.).length() < 12.:
		return "폭포"
	if z < -50.:
		return "뒷산"
	if x > 53. and z < 24.:
		return "동쪽 숲"
	if z > 27. and x > 35.:
		return "항구"
	if z < -23. and x < -20.:
		return "언덕 주택가"
	if z < -22.:
		return "산기슭 마을"
	if z > 37.:
		return "남쪽 해변"
	if x > 14. and z < 14.:
		return "시장 거리"
	if x < -24. and z < 23.:
		return "우리 농장"
	if x < -24.:
		return "목장·과수원"
	if z > 22. and x < -4.:
		return "강변 캠프"
	return "마을 광장"
