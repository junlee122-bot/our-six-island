class_name Bug extends Node3D
## Small lives about you: each with its own place, its own way of moving and its own way of leaving.
const KINDS := {
	tiger = {name = "호랑나비", sell = 320, say = "날개에 파란 점이 숨어 있어요.", at = "flower", night = false, big = 1.35, flaps = 11.},
	dragon = {name = "고추잠자리", sell = 280, say = "멈췄다 휙, 멈췄다 휙.", at = "shore", night = false, big = 1.5, flaps = 34.},
	cicada = {name = "참매미", sell = 250, say = "손안에서 배가 부르르 떨려요.", at = "trunk", night = false, big = 1.35, flaps = 0.},
	hopper = {name = "방아깨비", sell = 230, say = "뒷다리로 인사를 해요.", at = "grass", night = false, big = 1.35, flaps = 0.},
	firefly = {name = "반딧불이", sell = 700, say = "손가락 사이로 빛이 새어 나와요.", at = "shore", night = true, big = 1.3, flaps = 0.},
	rhino = {name = "장수풍뎅이", sell = 1900, say = "작은데 힘이 장사예요!", at = "trunk", night = true, big = 1.3, flaps = 0.}}
const FEW := 5
var main: Node3D
var all: Array = [] # {k, n, wings, home, at, to, st, t, a}
var wait := 1.
var places := {}

static func body(k: String) -> Node3D:
	var hold := Node3D.new()
	hold.add_child(Goods.make(k, true))
	if KINDS[k].flaps > 0.:
		for s in [1., -1.]:
			var w := Goods.make(k + "_w")
			w.scale.x = s
			w.position = Vector3(0, .046 if k == "dragon" else .036, .012)
			w.name = "R" if s > 0. else "L"
			hold.add_child(w)
	if k == "firefly":
		var l := OmniLight3D.new()
		l.light_color = Color("#e9f59a")
		l.omni_range = 1.7
		l.light_energy = 0.
		l.shadow_enabled = false
		l.position = Vector3(0, .05, -.05)
		l.name = "Glow"
		hold.add_child(l)
	return hold
static func flap(n: Node3D, k: String, t: float, still: bool) -> void:
	if KINDS[k].flaps > 0.:
		var up: float = (1.15 + .22 * sin(t * 2.)) if still and k == "tiger" else -.06 if still else .35 + .85 * sin(t * KINDS[k].flaps) if k == "tiger" else .06 + .3 * sin(t * KINDS[k].flaps)
		(n.get_node("R") as Node3D).rotation.z = up
		(n.get_node("L") as Node3D).rotation.z = -up
	elif k == "cicada" and still:
		n.position.x += sin(t * 70.) * .0016
	if k == "firefly":
		(n.get_node("Glow") as OmniLight3D).light_energy = 1.5 * pow(.5 + .5 * sin(t * 2.3), 3.)

func setup(m: Node3D) -> void:
	main = m
	places = JSON.parse_string(FileAccess.get_file_as_string("res://baked/leans.json"))
func night() -> bool:
	return main.sky.glow > .5

func step(dt: float) -> void:
	wait -= dt
	var P = main.P
	if wait <= 0.:
		wait = 1.2
		if all.size() < FEW and P.p.x < Place.ROOMS_AT and main.sky.rain < .3 and maxf(main.sky.snow, main.sky.lie) < .3:
			come()
	for b in all.duplicate():
		_live(b, dt)
		if b.st == "gone" or P.p.distance_to(Vector2(b.at.x, b.at.z)) > 24. or b.st != "flee" and KINDS[b.k].night != night():
			b.n.queue_free()
			all.erase(b)

## One more, somewhere it would like to be: not under your nose, not out of sight.
func come(kind := "", near_ := Vector2.INF) -> bool:
	var P = main.P
	var l := KINDS.keys().filter(func(k): return KINDS[k].night == night())
	var k: String = kind if kind else l.pick_random()
	var at := Vector3.INF
	var a := randf() * TAU
	match KINDS[k].at:
		"flower":
			var f: Array = places.flowers.filter(func(q): return absf(q[0] - P.p.x) < 14. and absf(q[1] - P.p.y) < 14. and P.p.distance_to(Vector2(q[0], q[1])) > 4.)
			if f:
				var q: Array = f.pick_random()
				at = Vector3(q[0], Place.walk_y(q[0], q[1]) + .42, q[1])
		"trunk":
			var f: Array = places.trunks.filter(func(q): return absf(q[0] - P.p.x) < 14. and absf(q[1] - P.p.y) < 14. and P.p.distance_to(Vector2(q[0], q[1])) > 3.5)
			if f:
				var q: Array = f.pick_random()
				a = atan2(P.p.x - q[0], P.p.y - q[1]) + randf_range(-1., 1.)
				at = Vector3(q[0] + sin(a) * (q[2] * .78), Place.ground(q[0], q[1]) + randf_range(.75, 1.05), q[1] + cos(a) * (q[2] * .78))
		_:
			for i in 14:
				var q: Vector2 = P.p + Vector2.from_angle(randf() * TAU) * randf_range(5., 12.)
				if not Place.stand(q, .3) or KINDS[k].at == "shore" and Place.shore(q, 0.) == null or KINDS[k].at == "grass" and Place.region(q) == "광장":
					continue
				at = Vector3(q.x, Place.walk_y(q.x, q.y) + (.9 if KINDS[k].at == "shore" else 0.), q.y)
				break
	if near_ != Vector2.INF:
		at = Vector3(near_.x, Place.walk_y(near_.x, near_.y) + (.8 if KINDS[k].flaps else 0.), near_.y)
	if at == Vector3.INF:
		return false
	var n := body(k)
	n.scale = Vector3.ONE * KINDS[k].big
	n.position = at
	n.rotation.y = a
	if KINDS[k].at == "trunk" and near_ == Vector2.INF:
		n.rotation = Vector3(-PI / 2, a, 0) # nose up the bark
	add_child(n)
	all.append({k = k, n = n, home = at, at = at, to = at, st = "rest", t = randf() * 3., a = a, tm = randf() * 9.})
	return true

func _live(b: Dictionary, dt: float) -> void:
	var P = main.P
	var k: String = b.k
	var kind: Dictionary = KINDS[k]
	b.t -= dt
	b.tm += dt
	var d: float = P.p.distance_to(Vector2(b.at.x, b.at.z))
	if b.st != "flee" and (P.v > 4. and d < 3.2 or P.v > .7 and not main.play.sneaking and d < 1.3 or P.v > .3 and d < .5):
		scare(b)
	if b.st == "flee":
		var way: Vector3 = b.to
		b.at += way * dt * (3.6 if k != "hopper" else 2.6)
		b.at.y += dt * (1.9 if kind.flaps or k in ["cicada", "firefly", "rhino"] else sin(b.tm * 9.) * 1.5)
		if b.t <= 0.:
			b.st = "gone"
	elif kind.at == "trunk":
		pass
	elif k == "hopper":
		if b.st == "hop":
			var u: float = clampf(1. - b.t / .45, 0., 1.)
			var q: Vector3 = (b.home as Vector3).lerp(b.to, u)
			b.at = q + Vector3(0, .55 * 4. * u * (1. - u), 0)
			if b.t <= 0.:
				b.home = b.to
				b.st = "rest"
				b.t = randf_range(2.5, 6.)
		elif b.t <= 0.:
			b.a += randf_range(-1.4, 1.4)
			var q := Vector2(b.at.x, b.at.z) + Vector2(sin(b.a), cos(b.a)) * randf_range(.6, 1.2)
			if Place.stand(q, .1):
				b.to = Vector3(q.x, Place.walk_y(q.x, q.y), q.y)
				b.st = "hop"
				b.t = .45
			else:
				b.t = .4
	else: # what flies: there and back about its place, a rest between
		if b.t <= 0.:
			if b.st == "rest":
				b.st = "fly"
				b.t = randf_range(3., 7.) if k != "dragon" else randf_range(1.4, 3.)
			else:
				b.st = "rest"
				b.t = randf_range(2., 4.)
				b.to = b.home
			b.turn = 0.
		if b.st == "fly":
			b.turn = b.get("turn", 0.) - dt
			if b.turn <= 0.:
				b.turn = randf_range(.5, 1.1) if k != "dragon" else randf_range(.7, 1.6)
				b.to = b.home + Vector3(randf_range(-1.8, 1.8), randf_range(.05, .75), randf_range(-1.8, 1.8))
		var go: Vector3 = b.to - b.at
		var quick := 9. if k == "dragon" else 2.2
		b.at += go * (1. - exp(-dt * quick * (.5 if k == "firefly" else 1.)))
		if Vector2(go.x, go.z).length() > .12:
			b.a = lerp_angle(b.a, atan2(go.x, go.z), 1. - exp(-dt * 8.))
	var n: Node3D = b.n
	n.position = b.at
	if kind.at != "trunk" or b.st == "flee":
		n.rotation = Vector3(0, b.a, 0)
		if b.st == "fly" and k != "dragon":
			n.position.y += .09 * sin(b.tm * 7.) + .05 * sin(b.tm * 11.3)
	flap(n, k, b.tm, b.st == "rest")

func scare(b: Dictionary) -> void:
	var P = main.P
	var way: Vector2 = (Vector2(b.at.x, b.at.z) - (P.p as Vector2)).normalized().rotated(randf_range(-.5, .5))
	b.st = "flee"
	b.t = 2.2
	b.to = Vector3(way.x, 0, way.y)
	b.a = atan2(way.x, way.y)

## What the net comes down upon.
func under(p: Vector2, r := .62) -> Dictionary:
	var o := {}
	for b in all:
		var d: float = p.distance_to(Vector2(b.at.x, b.at.z))
		if d < r and b.at.y - Place.walk_y(p.x, p.y) < 1.8 and b.st != "flee":
			r = d
			o = b
	return o
func near(p: Vector2, r: float) -> bool:
	return all.any(func(b): return b.st != "flee" and p.distance_to(Vector2(b.at.x, b.at.z)) < r)
func take(b: Dictionary) -> void:
	b.n.queue_free()
	all.erase(b)
