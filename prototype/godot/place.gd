class_name Place extends RefCounted
## Where you can stand, and how high. Same numbers as the web version.
const HX := 18.
const HZ := 14.
const WATER := -.4
const CART := Vector2(8.6, 2.2)
const BENCH := Vector2(-4.5, 3.2)
const PATHS := [[2., -.4, -6., -4.6], [2., -.4, 10.4, -5.2], [2., -.4, 2., 7.2], [-2.4, 2.4, -6., 6.9], [-3., .2, -18., 1.2], [2., 12.6, 18., 12.9]]
static var solids: Array = []

static func river_z(x: float) -> float:
	return 9.7 + .45 * sin(x * .28 + .6)
static func _seg(x: float, z: float, s: Array) -> float:
	var a := Vector2(s[0], s[1])
	var d := Vector2(s[2], s[3]) - a
	var p := Vector2(x, z)
	return p.distance_to(a + d * clampf((p - a).dot(d) / d.length_squared(), 0., 1.))
static func _n2(x: float, z: float) -> float:
	return sin(x * 1.1 + sin(z * .9) * 1.3) * .5 + sin(z * 1.7 + x * .6 + 2.) * .3 + sin(x * 3.3 + z * 2.9) * .2
static func _path(x: float, z: float) -> float:
	var m := 99.
	for s in PATHS:
		m = minf(m, _seg(x, z, s))
	return m
static func ground_y(x: float, z: float) -> float:
	var flat := smoothstep(6.1, 7.9, Vector2(x - 2., z + .4).length()) * smoothstep(.8, 2., _path(x, z)) * smoothstep(-4.4, -3.4, z)
	return -.95 * (1. - smoothstep(1.4, 2.45, absf(z - river_z(x)))) + .09 * _n2(x * .6, z * .6) * flat
static func on_bridge(x: float, z: float) -> bool:
	return absf(x - 2.) < 1.05 and absf(z - river_z(2.)) < 2.95
static func on_deck(x: float, z: float) -> bool:
	return x > -7.1 and x < -4.9 and z > 6.7 and z < 9.
static func walk_y(x: float, z: float) -> float:
	if on_bridge(x, z):
		return .07 + .72 * (1. - pow((z - river_z(2.)) / 2.95, 2.))
	if on_deck(x, z):
		return .16
	return ground_y(x, z) + (.06 if Vector2(x - 2., z + .4).length() < 5.9 else 0.)
static func _ok(p: Vector2, x: float, z: float, r: float) -> bool:
	if absf(x) > HX - .7 or absf(z) > HZ - .6:
		return false
	var inb := on_bridge(x, z)
	if inb or on_bridge(p.x, p.y):
		if absf(x - 2.) > .73 and absf(z - river_z(x)) < 2.9:
			return false
		if inb:
			return true
	if on_deck(x, z):
		return (x > -6.85 and x < -5.15 and z < 8.65) or z < 7.4
	if absf(z - river_z(x)) < 2.15:
		return false
	for s in solids:
		if s.has("r"):
			if Vector2(x - s.x, z - s.z).length() < s.r + r:
				return false
		elif absf(x - s.x) < s.hx + r and absf(z - s.z) < s.hz + r:
			return false
	return true
## Moves a body along, sliding past whatever is in the way.
static func slide(p: Vector2, n: Vector2, r := .3) -> Vector2:
	if _ok(p, n.x, n.y, r):
		return n
	if _ok(p, n.x, p.y, r):
		return Vector2(n.x, p.y)
	if _ok(p, p.x, n.y, r):
		return Vector2(p.x, n.y)
	return p
static func near_water(x: float, z: float) -> bool:
	return (on_deck(x, z) and z > 7.8) or (not on_bridge(x, z) and absf(z - river_z(x)) < 2.75)
