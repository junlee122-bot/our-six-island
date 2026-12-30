class_name Flock extends Node3D
## The twenty sheep of the laughing pasture, each with a name. They graze, lie down, wander off a little and come when called.
## Nobody is counted here: 몽글 calls them.
const NAMES := ["구름", "보리", "콩떡", "뭉치", "솜", "밤톨", "두부", "누룽지", "이불", "새벽", "하품", "조약돌", "미역", "방울", "도토리", "감자", "고구마", "안개", "호빵", "꼬마"] # the last one is the lamb
const DARK := ["밤톨", "미역"]
## Pasture ground: between the west fence, the south fence and the pen rails beside the barn.
const FIELD := [Vector2(-83., 21.), Vector2(-79.6, 20.6), Vector2(-79.9, 26.6), Vector2(-77.2, 29.4), Vector2(-77., 33.1), Vector2(-84., 32.2)]
const GATE := Vector2(-75.93, 30.92) # the hinge; the gate reaches 1.4 m along the rails
const ALONG := Vector2(.13, .9915)
const HAY := [Vector2(-74.84, 29.7), Vector2(-73.95, 29.35), Vector2(-70.26, 25.98)] # the bales before the barn, a metre high
const SEEN := 62.
var main: Node3D
var all: Array = []
var open_ := 1. # the gate: 1 stands open, 0 is shut
var want_open := 1.
var gate: Node3D

func setup(m: Node3D) -> void:
	main = m
	var turn := atan2(-ALONG.y, ALONG.x)
	for q in [-.78, 2.4]: # rails on either side of the way through
		var p := GATE + ALONG * float(q)
		_put("penrail", p, turn)
		Place.put_solid("pen%.1f" % q, [p.x, p.y, .76, .1, turn])
	for q in [-.02, 1.52]:
		_put("gatepost", GATE + ALONG * float(q), 0.)
	for i in HAY.size():
		Place.put_solid("hay%d" % i, [HAY[i].x, HAY[i].y, .42, 0., 0.])
	gate = _put("pengate", GATE, turn)
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in NAMES.size():
		var s := {name = NAMES[i], i = i, small = i == NAMES.size() - 1, n = Node3D.new(), a = r.randf() * TAU, act = "graze", t = r.randf_range(1., 9.), beat = r.randf() * 9., low = 0., nod = 1., v = 0., goal = null, p = Vector2.ZERO, up = 0.}
		s.p = spot(r, 1.05)
		_build(s)
		add_child(s.n)
		all.append(s)
		if r.randf() < .45:
			lie(s)
			s.low = 1.
		_place(s)
func _put(k: String, p: Vector2, a: float) -> Node3D:
	var n := Goods.make(k)
	add_child(n)
	n.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
	n.rotation.y = a
	return n
func _build(s: Dictionary) -> void:
	var dark: bool = s.name in DARK
	s.body = Node3D.new()
	s.n.add_child(s.body)
	s.body.add_child(Goods.make("sheep_b" if dark else "sheep"))
	s.neck = Node3D.new()
	s.neck.position = Vector3(0, .375, .19)
	s.body.add_child(s.neck)
	s.face = [Goods.make("sheep_bh" if dark else "sheep_h"), Goods.make("sheep_bz" if dark else "sheep_z")]
	for f in s.face:
		s.neck.add_child(f)
	s.legs = []
	for q in [Vector3(-.115, .235, .13), Vector3(.115, .235, .13), Vector3(-.115, .235, -.15), Vector3(.115, .235, -.15)]:
		var l := Goods.make("sheep_leg")
		l.position = q
		s.n.add_child(l)
		s.legs.append(l)
	s.n.scale = Vector3.ONE * (.6 if s.small else 1. + .1 * fmod(s.i * .618, 1.))
	if s.small:
		s.neck.scale = Vector3.ONE * 1.28

static func inside(p: Vector2, room := 0.) -> bool:
	if not Geometry2D.is_point_in_polygon(p, PackedVector2Array(FIELD)):
		return false
	for i in FIELD.size():
		if room and Geometry2D.get_closest_point_to_segment(p, FIELD[i], FIELD[(i + 1) % FIELD.size()]).distance_to(p) < room:
			return false
	return true
func spot(r: RandomNumberGenerator, gap: float) -> Vector2: # a free place on the grass
	for i in 400:
		var q := Vector2(r.randf_range(-84., -77.), r.randf_range(20.6, 33.1))
		if inside(q, .35) and Place.stand(q, .3) and not all.any(func(o): return o.p.distance_to(q) < gap * (1. if i < 250 else .6)):
			return q
	return Vector2(-81., 27.)
func named(k: String) -> Dictionary:
	return all.filter(func(s): return s.name == k)[0]
func lie(s: Dictionary) -> void:
	s.act = "lie"
	s.goal = null
	s.t = randf_range(18., 45.)
func call_(s: Dictionary, to: Vector2) -> void: # by name: they leave what they were doing
	s.act = "come"
	s.goal = to
	s.t = 14.
func look_up(s: Dictionary, t := 2.5) -> void:
	s.up = t
## The one at your knee.
func near(p: Vector2, reach := 1.15) -> Dictionary:
	var o := {}
	for s in all:
		var d: float = p.distance_to(s.p)
		if d < reach and s.n.visible:
			reach = d
			o = s
	return o
func at(s: Dictionary) -> Vector3:
	return s.n.position + Vector3(0, .84 * s.n.scale.y, 0)
func _place(s: Dictionary) -> void:
	s.n.position = Vector3(s.p.x, Place.walk_y(s.p.x, s.p.y), s.p.y)
	s.n.rotation.y = s.a

func step(dt: float) -> void:
	open_ = move_toward(open_, want_open, dt * .8)
	gate.rotation.y = atan2(-ALONG.y, ALONG.x) + 1.3 * smoothstep(0., 1., open_)
	var me: Vector2 = main.P.p
	var far := me.distance_to(Vector2(-80., 27.))
	visible = far < SEEN and not main.shop.inside()
	if not visible:
		return
	var night: bool = main.sky.time == "night"
	for i in all.size(): # wool to wool, but not one inside another
		for k in range(i + 1, all.size()):
			var o: Vector2 = all[i].p - all[k].p
			if o.length_squared() < .58 and o != Vector2.ZERO:
				for q in [[all[i], 1.], [all[k], -1.]]:
					var e: Vector2 = q[0].p + o.normalized() * q[1] * dt * .7
					if not (q[0].act in ["lie", "stay"] and q[0].low > .5) and Place.stand(e, .2) and (inside(e) or not inside(q[0].p)):
						q[0].p = e
	for s in all:
		s.beat += dt
		s.t -= dt
		s.up = maxf(0., s.up - dt)
		var d: Vector2 = s.p - me
		if s.act != "lie" and s.act != "stay" and d.length() < .62 and main.P.act == "idle": # makes way for you
			var q: Vector2 = s.p + d.normalized() * dt * 1.4
			if Place.stand(q, .24):
				s.p = q
		if s.act == "graze" and s.up <= 0. and (randf() < dt * .09 or d.length() < 1.9 and randf() < dt * .8): # a face between two mouthfuls, and more often for you
			s.up = randf_range(2., 5.)
		match s.act:
			"graze", "lie":
				if s.t <= 0.:
					var x := randf()
					if night or x < .3:
						lie(s)
					elif x < .55:
						s.act = "graze"
						s.t = randf_range(6., 14.)
					else:
						for i in 12:
							var q: Vector2 = s.p + Vector2.from_angle(randf() * TAU) * randf_range(.9, 3.)
							if inside(q, .3) and Place.stand(q, .28) and not all.any(func(o): return o != s and o.p.distance_to(q) < .95):
								s.act = "walk"
								s.goal = q
								s.t = 12.
								break
			"walk", "come":
				var e: Vector2 = s.goal - s.p
				var fast := 1.9 if s.act == "come" else .42
				if e.length() < .12 or s.t <= 0.:
					s.act = "stay" if s.act == "come" else "graze"
					s.t = randf_range(5., 12.)
					s.goal = null
					s.v = 0.
				else:
					s.v = move_toward(s.v, minf(fast, e.length() * 2.5 + .15), dt * 5.)
					s.a = lerp_angle(s.a, atan2(e.x, e.y), 1. - exp(-dt * 7.))
					s.p += e.normalized() * minf(s.v * dt, e.length())
		if s.goal == null:
			s.v = 0.
		var low := 1. if s.act == "lie" else 0.
		s.low = move_toward(s.low, low, dt * 1.6)
		var l: float = smoothstep(0., 1., s.low)
		var hop: float = absf(sin(s.beat * 9.)) * .07 * clampf(s.v - .8, 0., 1.)
		s.body.position.y = lerpf(-.02, -.14, l) + hop + .004 * sin(s.beat * 1.9)
		s.body.rotation.x = -.05 * hop * 10.
		for i in 4:
			var g: Node3D = s.legs[i]
			var swing: float = sin(s.beat * (5. + 5. * s.v) + (0. if i in [0, 3] else PI)) * clampf(s.v * 1.3, 0., .62)
			g.rotation.x = lerpf(swing, -1.35 if i < 2 else 1.35, l)
			g.position.y = .235 - .13 * l + hop
			g.visible = l < .96
		# grass, sky, or whoever has come up
		var eats: bool = s.act == "graze" and s.up <= 0.
		s.nod = lerpf(s.nod, 1. if eats else 0., 1. - exp(-dt * 3.))
		s.neck.rotation.x = (.72 + .08 * sin(s.beat * 5.5)) * s.nod - .12 * float(s.up > 0.) + .22 * l * float(s.up <= 0.)
		s.neck.position.y = .375 - .07 * s.nod
		var turn := 0.
		if d.length() < 2.2 and (s.act != "lie" or s.up > 0.) and s.v < .2:
			turn = clampf(angle_difference(s.a, atan2(-d.x, -d.y)), -.9, .9) * (1. - .7 * s.nod)
		s.neck.rotation.y = lerp_angle(s.neck.rotation.y, turn, 1. - exp(-dt * 4.))
		var asleep: bool = s.act == "lie" and s.up <= 0. and s.low > .8
		s.face[0].visible = not asleep
		s.face[1].visible = asleep
		_place(s)
