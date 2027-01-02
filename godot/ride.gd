class_name Ride extends Node3D
## 요동이, and only for 민재: called, got on, ridden, got off, greeted. One place holds what is going on:
##   "" away · come running up · meet the first time · by standing beside · up getting on · on · halt · off getting down · go leaving
const OWNER := "minjae"
const EASY := 8. # metres a second; on foot it is 3.2, and 6.4 at a run
const FULL := 10.4
const COME := .4
const UP := .6
const SURE := .4333 # from here on you are on it, whatever is pressed
const DOWN := .5
const BODY := .42 # how wide a way it needs
const NOSE := .95 # and how far ahead its head goes
const GIFT := ["민재야, 네가 섬에 심어 둔 반짝임 하나가 어느 날 꼬리를 달고 널 따라다니더라.", "모시모시 섬의 특수효과를 만들어 준 민재에게, 고마운 마음을 담아."]
const WORDS := RideWords.ALL
const LOOK := .62 # how long somebody looks out of the door before you go in
var main: Node3D
var y: Yodongi
var step := ""
var t := 0.
var a := 0. # which way it faces
var p := Vector2.ZERO # where it stands
var from := Vector3.ZERO # where a movement began
var from_a := 0.
var to := Vector2.ZERO # where feet will land
var then := Callable()
var ground := 0.
var stood := 0. # the land under it a moment ago
var jolt := 0. # what is left of the last step it went up or down
var tilt := Vector2.ZERO
var hi := -1. # seconds into the greeting of the two
var seen := {} # who saw it answer, and how long that is fresh
var told := {} # the line being read: {who, k, day}
var eyes := 0. # it looks down at the handle, or shuts its eyes, for this long
var down_ := false
var near_t := 0.
var hush := 0. # nobody calls out again just yet
var door := {} # who looked out of which door as you got down: {who, id, sky, t, called}
var stars: Array = []
static var spark: ImageTexture

func setup(m: Node3D) -> void:
	main = m
func on() -> bool: # you sit on it
	return step in ["on", "halt"]
func busy() -> bool: # your body belongs to it
	return step in ["up", "on", "halt", "off"]
func mine() -> bool:
	return main.me.who == OWNER
func notes() -> Dictionary:
	var m: Dictionary = main.purse.mine()
	if not m.get("yodongi") is Dictionary:
		m.yodongi = {v = 1, met = false, talk = {}}
	return m.yodongi

# ---- called
## Why it cannot come now, or nothing.
func why() -> String:
	var P = main.P
	if main.shop.inside() or not main.shop.going.is_empty():
		return "요동이는 집 밖에서 만나요"
	if main.talking or main.book.visible or main.c.wide or main.cards.on or main.yut.on or main.title.visible or main.hud.menu.visible or main.nap.step != "":
		return " "
	if main.play.wet or not main.play.dip.is_empty() or not P.hop.is_empty():
		return "물 밖 평평한 땅에서 불러요"
	if main.haul.busy() or main.carry.busy() or main.sea.busy() or main.tea > 0 or P.fig.tool_k or not main.play.job.is_empty() or main.play.tune:
		return "두 손이 비면 불러요"
	if Place.span(P.p.x, P.p.y) or Place.stair(P.p.x, P.p.y):
		return "다리와 계단을 벗어나서 불러요"
	return ""
func call_() -> void: # H, or the same button
	if not mine():
		return
	match step:
		"on":
			down()
		"come", "meet":
			go()
		"up":
			back_off()
		"by":
			var no := why()
			if no:
				main.toast(no)
			elif main.P.p.distance_to(p) < 3.4:
				mount()
			else:
				_come()
		"", "go":
			var no := why()
			if no:
				main.toast(no)
			else:
				_come()
func _come() -> void:
	var P = main.P
	var at := _room()
	if at.is_empty():
		main.toast("요동이가 옆에 설 자리가 조금 더 필요해요")
		return
	main.stop()
	P.goal = null
	_solid(false)
	if y == null:
		y = Yodongi.new()
		y.under = func(x: float, z: float) -> float: return Place.walk_y(x, z)
		main.add_child(y)
		y.stopped_.connect(_last_beat)
		y.foot.connect(func(q: Vector3): _print(q))
	p = at.p
	a = at.a
	var way := Vector2(sin(a), cos(a))
	var back := .6
	while back < 3.4 and Place._ok(p - way * back, p - way * (back + .4), Place.walk_y(p.x - way.x * back, p.y - way.y * back), .3):
		back += .4
	from = Vector3(p.x - way.x * back, 0, p.y - way.y * back)
	ground = Place.walk_y(from.x, from.z)
	step = "come"
	t = 0.
	y.visible = true
	y.look = Vector2.ZERO
	y.crouch_to = 0.
	_put(Vector2(from.x, from.z), a, 0., true)
## A place beside you with room for all of it, facing much as you do.
func _room() -> Dictionary:
	var P = main.P
	for turn in [0., .5, -.5, 1.1, -1.1, 1.8, -1.8, PI]:
		var b: float = P.a + turn
		var way := Vector2(sin(b), cos(b))
		for side in [1., -1.]:
			for far in [.95, 1.2]:
				var q: Vector2 = P.p + Vector2(way.y, -way.x) * side * far
				if _fits(q, way):
					return {p = q, a = b}
	return {}
func _someone(q: Vector2, r: float) -> bool: # a resident or a friend stands there
	if q.distance_to(main.G.p) < r or main.crowd.any(func(o): return q.distance_to(o.p) < r):
		return true
	return main.net.mates.values().any(func(o): return o.here and q.distance_to(o.p) < r)
func _fits(q: Vector2, way: Vector2) -> bool:
	if not Place.stand(q, BODY): # the five below are its length, a little apart; this is where it moves from, and as wide as it is when it moves
		return false
	var h := Place.walk_y(q.x, q.y)
	if absf(h - Place.walk_y(main.P.p.x, main.P.p.y)) > .3:
		return false
	for z in [-.8, -.2, .4, .9, 1.3]:
		var e: Vector2 = q + way * z
		if Place.span(e.x, e.y) or Place.stair(e.x, e.y) or absf(Place.walk_y(e.x, e.y) - h) > .4 or not Place.stand(e, .28) or _someone(e, .72):
			return false
	return true

# ---- on
func mount() -> void:
	var P = main.P
	main.stop()
	P.goal = null
	P.v = 0.
	P.want = a
	_solid(false)
	step = "up"
	t = 0.
	from = P.fig.root.position
	from_a = P.a
	P.act = "ride"
	P.fig.pose = "ride"
	P.fig.sit_u = 0.
	P.fig.bed = 0.
	main.hud.gift([], Callable())
	y.crouch_to = 1.
## Changed your mind in time.
func back_off() -> void:
	if step == "up" and t < SURE:
		_feet(Vector2(from.x, from.z))
		main.P.a = from_a
		main.P.want = from_a
		step = "by"
		t = 0.
		y.crouch_to = 0.
		_solid(true)
func _feet(q: Vector2) -> void: # on your own again
	var P = main.P
	P.act = "idle"
	P.v = 0.
	P.p = q
	P.fig.brace = {}
	P.fig.root.rotation = Vector3(0, P.a, 0)
	P.fig.sit_u = minf(P.fig.sit_u, .3)

# ---- down
func down(after := Callable()) -> void:
	if step != "on":
		return
	if _landing() == null:
		main.toast("여긴 발 디딜 곳이 좁아요. 조금 더 가서 내려요")
		return
	then = after
	main.P.goal = null
	step = "halt"
## Dry ground beside it, level with it, with somewhere to go from there. Null on bridges and jetties.
func _landing() -> Variant:
	var P = main.P
	if Place.span(P.p.x, P.p.y) or Place.stair(P.p.x, P.p.y):
		return null
	var h := Place.walk_y(P.p.x, P.p.y)
	for far in [.95, 1.1, 1.25]:
		for turn in [PI / 2., -PI / 2., PI * .72, -PI * .72, PI * .36, -PI * .36]:
			var way := Vector2(sin(P.a + turn), cos(P.a + turn))
			var q: Vector2 = P.p + way * far
			if Place.stand(q, .3) and absf(Place.walk_y(q.x, q.y) - h) <= .2 and not _someone(q, .55) and _clear(P.p + way * .35, q) and _leaves(q):
				return q
	return null
func _clear(q0: Vector2, q1: Vector2) -> bool:
	for i in range(1, 7):
		var q := q0.lerp(q1, i / 6.)
		if not Place._ok(q, q, Place.walk_y(q.x, q.y), .24):
			return false
	return true
func _leaves(q: Vector2) -> bool: # a metre to walk away in, and not only back under the creature
	for i in 8:
		var way := Vector2.from_angle(i * PI / 4.)
		if way.dot(main.P.p - q) <= 0. and _clear(q, q + way):
			return true
	return false

# ---- away
func go() -> void: # trots off by itself
	if step in ["come", "meet", "by"]:
		main.hud.gift([], Callable())
		_solid(false)
		step = "go"
		t = 0.
## At once: you are somewhere else, asleep, or indoors.
func away() -> void:
	if step == "" and y == null:
		return
	if busy():
		main.P.act = "idle"
		main.P.fig.brace = {}
		main.P.fig.root.rotation = Vector3(0, main.P.a, 0)
		main.P.fig.sit_u = 0.
	main.hud.gift([], Callable())
	_solid(false)
	step = ""
	hi = -1.
	then = Callable()
	seen = {}
	if y:
		y.visible = false
func _solid(yes: bool) -> void: # while it stands there nobody walks through it
	Place.drop_solid(self)
	if yes:
		Place.put_solid(self, [p.x, p.y, .3, .95, a])

# ---- the way
## Called with the way the keys or the goal point. It turns as it goes, and slows for a sharp bend; it never slides sideways.
func steer(d: Vector2, fast: bool, dt: float) -> void:
	var P = main.P
	if step == "halt" or main.talking or hi >= 0.:
		d = Vector2.ZERO
	var flight := Place.stair(P.p.x, P.p.y)
	var want := 0.
	if d != Vector2.ZERO:
		P.want = atan2(d.x, d.y)
		var off := angle_difference(P.a, P.want)
		var turn: float = lerpf(6.2, 4.2, clampf(P.v / FULL, 0., 1.)) * dt
		P.a += clampf(off, -turn, turn)
		want = (FULL if fast else EASY) * (.74 if flight else 1.) * clampf(cos(off) * 1.15, .1, 1.)
		if P.goal != null: # come up to it, not past it
			want = minf(want, maxf(1.2, (P.p.distance_to(P.goal) - P.near) * 5.))
	P.v = lerpf(P.v, want, 1. - exp(-dt * (6. if want > P.v else 9.)))
	if P.v < .05 and want == 0.:
		P.v = 0.
	var way := Vector2(sin(P.a), cos(P.a))
	var went := 0.
	var n := maxi(1, ceili(P.v * dt / .12))
	for i in n:
		var one: float = P.v * dt / n
		if one <= 0.:
			break
		var q := _next(P.p, way, one)
		went += q.distance_to(P.p)
		if q == P.p:
			P.v *= .4
			break
		P.p = q
	P.stride = went / dt
	if step == "halt" and P.v < .4:
		var q = _landing()
		if q == null:
			step = "on"
			main.toast("여긴 발 디딜 곳이 좁아요. 조금 더 가서 내려요")
			return
		P.v = 0.
		to = q
		p = P.p
		a = P.a
		from = P.fig.root.position
		step = "off"
		t = 0.
		y.crouch_to = 1.
func _next(q: Vector2, way: Vector2, far: float) -> Vector2:
	for turn in [0., .5, -.5, 1., -1., 1.35, -1.35]:
		var e := q + way.rotated(turn) * far * cos(turn)
		if _open(q, e, way):
			return e
	return q
func _open(q: Vector2, e: Vector2, way: Vector2) -> bool:
	var h := Place.walk_y(q.x, q.y)
	if not Place._ok(q, e, h, BODY):
		return false
	var s := Place.span(e.x, e.y)
	if s and s.edge < .5 and s.t > .03 and s.t < .97: # nearer the rail only if it was there already and comes away
		var was := Place.span(q.x, q.y)
		if not was or s.edge <= was.edge:
			return false
	if e.distance_to(main.G.p) < 1. and e.distance_to(main.G.p) < q.distance_to(main.G.p):
		return false
	return _nose(e, way, h) or not _nose(q, way, h) # with its nose already against something it may still get away
## Its head may hang over water, and not go into a wall or a bank.
## A hill that goes up evenly is no wall, however much higher it is under the nose: then it goes up it with its head raised.
func _nose(q: Vector2, way: Vector2, h: float) -> bool:
	var e := q + way * NOSE
	if Place.solid(e, .22):
		return false
	if Place.walk_y(e.x, e.y) - h < .8:
		return true
	var was := Place.walk_y(q.x, q.y)
	for i in range(1, 7):
		var g := q + way * NOSE * i / 6.
		var y_ := Place.walk_y(g.x, g.y)
		if y_ - was > .2:
			return false
		was = y_
	return true

# ---- every tick, before the bodies are drawn
func run(dt: float) -> void:
	hush = maxf(0., hush - dt)
	for w in seen.keys():
		seen[w] -= dt
		if seen[w] <= 0. or main.P.p.distance_to(main.body_of(w).root.position.x * Vector2.RIGHT + main.body_of(w).root.position.z * Vector2.DOWN) > 9.:
			seen.erase(w)
	_stars(dt)
	_threshold(dt)
	if step == "" or y == null:
		return
	var P = main.P
	if not mine() or main.shop.inside() or main.title.visible:
		away()
		return
	t += dt
	match step:
		"come":
			var u := clampf(t / COME, 0., 1.)
			var q := Vector2(from.x, from.z).lerp(p, 1. - pow(1. - u, 1.6))
			_put(q, a, Vector2(from.x, from.z).distance_to(p) / COME * (1. - u * .7), false, dt)
			y.fade(1. - smoothstep(0., .5, u))
			if u >= 1.:
				t = 0.
				if notes().get("met", false):
					mount()
				else:
					step = "meet"
					_solid(true)
					P.want = atan2(p.x - P.p.x, p.y - P.p.y)
					main.hud.gift(GIFT, func(ride: bool):
						notes().met = true
						main.keep()
						main.hud.gift([], Callable())
						if step == "meet":
							step = "by"
							t = 0.
							if ride:
								mount())
					greet()
		"meet", "by":
			_put(p, a, 0., false, dt)
			_watch(P.p)
			if hi < 0. and P.p.distance_to(p) > 8. or t > 60. and P.p.distance_to(p) > 3.:
				go()
		"up":
			_put(p, a, 0., false, dt)
			if t >= SURE and P.p != p:
				P.p = p
				P.a = a
				P.want = a
			if t >= UP:
				step = "on"
				t = 0.
				y.crouch_to = 0.
		"on", "halt":
			p = P.p
			a = P.a
			_put(p, a, P.stride, false, dt)
			_witness(dt)
		"off":
			_put(p, a, 0., false, dt)
			if t >= DOWN:
				if not Place.stand(to, .3) or _someone(to, .45): # somebody stands there now
					step = "on"
					y.crouch_to = 0.
					P.fig.sit_u = 1.
				else:
					_feet(to)
					step = "by"
					t = 0.
					y.crouch_to = 0.
					_solid(true)
					var next := then
					then = Callable()
					if next.is_valid():
						next.call()
		"go":
			var way := Vector2(sin(a), cos(a))
			var sp := 6.5 * smoothstep(0., .5, t)
			var q := p + way * sp * dt
			if Place._ok(p, q, Place.walk_y(p.x, p.y), .3):
				p = q
			_put(p, a, sp, false, dt)
			y.fade(smoothstep(.7, 1.3, t))
			if t > 1.3:
				step = ""
				y.visible = false
	eyes = maxf(0., eyes - dt)
	y.doze_to = 1. if eyes > 0. and not down_ else 0.
	_hello(dt)
## How the ground lies under it: nose up, leaning. The same in a friend's game (mates.gd).
static func slope(q: Vector2, b: float) -> Vector2:
	var way := Vector2(sin(b), cos(b))
	var f0 := Place.walk_y(q.x + way.x * .7, q.y + way.y * .7)
	var f1 := Place.walk_y(q.x - way.x * .7, q.y - way.y * .7)
	var s0 := Place.walk_y(q.x + way.y * .35, q.y - way.x * .35)
	var s1 := Place.walk_y(q.x - way.y * .35, q.y + way.x * .35)
	return Vector2(clampf(atan2(f0 - f1, 1.4), -.55, .55), clampf(atan2(s0 - s1, .7), -.16, .16) if not Place.span(q.x, q.y) else 0.)
func _put(q: Vector2, b: float, speed: float, now: bool, dt := 0.) -> void:
	var way := Vector2(sin(b), cos(b))
	var h := Place.walk_y(q.x, q.y)
	# Up and down a hill it is on the hill, at any pace; only what comes all at once, a step or the edge of a deck, is taken up softly.
	var leap := h - stood
	if now:
		jolt = 0.
	elif absf(leap) > .06 + speed * dt * 1.5:
		jolt -= leap
	stood = h
	jolt = clampf(lerpf(jolt, 0., 1. - exp(-dt * 16.)), -1.2, 1.2)
	ground = h + jolt
	var lean := slope(q, b)
	tilt = lean if now else tilt.lerp(lean, 1. - exp(-dt * 9.))
	y.tilt = tilt
	y.position = Vector3(q.x, ground, q.y)
	y.rotation.y = b
	if now:
		y.was_a = b
	y.step(maxf(dt, .0001), speed)
## Which way the one in the saddle turns their head.
func gaze() -> float:
	if main.talking and main.mate:
		var d: Vector2 = main.mate.p - main.P.p
		var way := angle_difference(main.P.a, atan2(d.x, d.y))
		y.look_to = Vector2(clampf(way, -1.05, 1.05), -.35 if eyes > 0. and down_ else .16)
		return way
	if on() and hi < 0.:
		y.look_to = Vector2.ZERO
	return 0.
func _watch(q: Vector2) -> void:
	var d := q - p
	var way := angle_difference(a, atan2(d.x, d.y))
	y.look_to = Vector2(clampf(way, -1.05, 1.05) if absf(way) < 2.4 else 0., .3 if d.length() < 2.2 else .08)

## Where the rider's body is. Called after everything else has had its say about it.
func carry(dt: float) -> void:
	var P = main.P
	var r: Node3D = P.fig.root
	if not busy():
		return
	var s := y.seat()
	var sat := s.origin
	var turned := s.basis.get_euler(EULER_ORDER_YXZ)
	var rot := Vector3(turned.x * .6 + .1 * y.run, turned.y, turned.z * .6)
	var hands := 1.
	var feet := 1.
	match step:
		"up": # a hand on the handle, a foot up, over, and settled
			var u := clampf(t / UP, 0., 1.)
			var w := smoothstep(.12, .86, u)
			r.position = Vector3(lerpf(from.x, sat.x, w), lerpf(from.y, sat.y, smoothstep(.05, .72, u)) + .2 * sin(clampf((u - .1) / .85, 0., 1.) * PI), lerpf(from.z, sat.z, w))
			r.rotation = Vector3(rot.x * w, lerp_angle(from_a, turned.y, smoothstep(.05, .7, u)), rot.z * w)
			hands = smoothstep(.12, .4, u)
			feet = smoothstep(.62, .98, u)
		"off":
			var u := clampf(t / DOWN, 0., 1.)
			var w := smoothstep(.1, .8, u)
			var land := Vector3(to.x, Place.walk_y(to.x, to.y), to.y)
			r.position = Vector3(lerpf(sat.x, land.x, w), lerpf(sat.y, land.y, smoothstep(.3, 1., u)) + .16 * sin(clampf(u / .8, 0., 1.) * PI), lerpf(sat.z, land.z, w))
			r.rotation = Vector3(rot.x * (1. - w), turned.y, rot.z * (1. - w))
			hands = 1. - smoothstep(.3, .6, u)
			feet = 1. - smoothstep(0., .25, u)
		_:
			r.position = sat
			r.rotation = rot
	hold(P.fig, y, hands, feet)
	if hi >= 0. and step == "on" and is_instance_valid(P.fig.eyewear): # one hand to the glasses
		var up := smoothstep(0., .14, hi) * (1. - smoothstep(.62, .95, hi))
		var h: Transform3D = P.fig.sk.global_transform * P.fig.sk.get_bone_global_pose(P.fig.bone.head)
		var rim := h * Vector3(-.215, .17, .33)
		var b: Array = P.fig.brace.handR
		P.fig.brace.handR = [(b[0] as Vector3).lerp(rim, up), b[1]]
## Five places where the two meet: the seat, two hands on the handle, two feet by the edge of the cloth.
static func hold(f: Figure, beast: Yodongi, hands: float, feet: float) -> void:
	var g := Yodongi.GRIP
	var q := Yodongi.REST
	f.brace = {handL = [beast.on_body(g), hands], handR = [beast.on_body(g * Vector3(-1, 1, 1)), hands], footL = [beast.on_body(q), feet], footR = [beast.on_body(q * Vector3(-1, 1, 1)), feet]}
	f.brace_way = beast.sk.global_basis.orthonormalized()

# ---- at a door
## Gets down, and whoever is inside looks out for a moment. Then in.
func to_door(id: String) -> void:
	if step != "on":
		return
	down(func():
		door = {who = _doorkeeper(id), id = id, sky = main.sky.weather, t = 0., called = false}
		if door.who:
			_record(door.who).door = int(notes().get("doors", 0)) + 1
			notes().doors = int(notes().get("doors", 0)) + 1
			main.hud.peep(door.who, main.shop.about(id).name, _door_at(id)))
## Of those who are in there now: first who has not spoken of it yet, then who looked out longest ago.
func _doorkeeper(id: String) -> String:
	var best := ""
	var least := INF
	var o := Shop.base(id)
	for q in [{who = "gabung", p = main.G.p}] + main.crowd:
		if not WORDS.has(q.who) or q.p.distance_to(o) > 9.:
			continue
		var r := _record(q.who)
		var n := (1e6 if r.get("met", false) else 0.) + float(r.get("door", 0))
		if n < least:
			least = n
			best = q.who
	return best
func _door_at(id: String) -> Vector3:
	var d: Dictionary = main.shop.doors.filter(func(q): return q.id == id)[0]
	return Vector3(d.p.x, Place.walk_y(d.out.x, d.out.y) + 1.5, d.p.y)
func _threshold(dt: float) -> void:
	if door.is_empty():
		return
	var P = main.P
	var in_: bool = main.shop.inside()
	if in_ and main.shop.id != door.id: # up in the glass room, or somewhere else: that is another visit
		door = {}
		return
	if in_:
		if not door.called and main.shop.going.is_empty() and door.who:
			door.called = true
			hush = 0. # whoever called out elsewhere, this one has just seen you
			_call_out(door.who)
		return
	if not main.shop.going.is_empty():
		return
	door.t += dt
	if door.t < 5. and door.who and step == "by": # it looks at who is looking
		var d := _door_at(door.id)
		_watch(Vector2(d.x, d.z))
	if door.has("in") or P.v > .3 or door.t > 1.5 or step != "by": # it did not open, you came out again, or walked off
		main.hud.peep("", "", Vector3.ZERO)
		door = {}
	elif door.t >= (LOOK if door.who else 0.):
		door["in"] = true
		main.hud.peep("", "", Vector3.ZERO)
		var id: String = door.id
		main.shop.through(id, true)

# ---- what others see
func _last_beat() -> void: # the feet have stopped, the tail has not
	if step != "on":
		return
	_star(y.tip(), .3)
	_star(y.tip() + Vector3(.16, .14, 0), .15)
	var w := _seer(6.5)
	if w:
		_call_out(w)
func _seer(far: float) -> String:
	var best := far
	var who := ""
	for q in [{who = "gabung", p = main.G.p}] + main.crowd:
		var d: float = main.P.p.distance_to(q.p)
		if WORDS.has(q.who) and d < best and _sees(q.p):
			best = d
			who = q.who
	return who
func _sees(q: Vector2) -> bool: # no house between
	var me_: Vector2 = main.P.p
	var h := Place.walk_y(me_.x, me_.y) + 1.2
	for i in range(1, 8):
		var e := me_.lerp(q, i / 8.)
		if Place.top(e.x, e.y) > maxf(h, Place.walk_y(q.x, q.y) + 1.2) + .6:
			return false
	return true
func _witness(dt: float) -> void:
	var w := _seer(3.8)
	near_t = near_t + dt if w and not main.talking else 0.
	if near_t > .35 and main.P.v < 2.:
		_call_out(w)
func _call_out(w: String) -> void:
	if hush > 0. or main.talking or not WORDS.has(w):
		return
	var r := _record(w)
	if int(r.get("spot", -1)) == Purse.day():
		return
	r.spot = Purse.day()
	hush = 12.
	main.hud.bubble(w, WORDS[w].spot)
	main.body_of(w).smile = 2.
func _record(w: String) -> Dictionary:
	var n := notes()
	if not n.get("talk") is Dictionary:
		n.talk = {}
	if not n.talk.get(w) is Dictionary:
		n.talk[w] = {met = false}
	return n.talk[w]
## The line they say instead of the usual one, if there is one for today. Only what is read to its end counts as heard.
func word(w: String) -> String:
	told = {}
	var out := on()
	if not WORDS.has(w) or not out and not (door.get("who", "") == w and main.shop.inside() and main.shop.id == door.id):
		return ""
	var r := _record(w)
	var weather: String = main.sky.weather if out else door.sky
	var k := ""
	if not r.get("met", false):
		k = "first"
	elif out and seen.has(w) and WORDS[w].has("signal") and int(r.get("signal", -1)) != Purse.day():
		k = "signal"
	elif int(r.get("line", -1)) != Purse.day():
		k = weather if weather in ["rain", "snow"] else "again"
	if k == "":
		return ""
	told = {who = w, k = k, day = Purse.day()}
	if out and k != "signal": # and it answers in its own way
		match w:
			"lumi":
				y.flick = -.35
			"ttukkang":
				eyes = 1.6
				down_ = true
			"mongeul":
				eyes = 2.2
				down_ = false
	return WORDS[w][k]
func heard() -> void: # read, and gone on from
	if told.is_empty():
		return
	var r := _record(told.who)
	if told.k == "signal":
		r["signal"] = told.day
		seen.erase(told.who)
	else:
		r.met = true
		r.line = told.day
	told = {}
	main.keep()

# ---- the greeting of the two
func greet() -> void:
	if hi < 0. and (step == "meet" or step == "on" and main.P.v < .3):
		hi = 0.
	elif step == "on":
		main.toast("잠깐 멈추면 같이 인사할 수 있어요")
func _hello(dt: float) -> void:
	if hi < 0.:
		return
	var was := hi
	hi += dt
	var at := func(x: float) -> bool: return was < x and hi >= x
	var side := 1. if y.look.x >= 0. else -1.
	if at.call(.16) and step == "on":
		_star(main.P.fig.palm("R") + Vector3(0, .05, 0), .16)
	if at.call(.35):
		y.chin_to = 1.
		y.wink_to = 1.
		y.look_to = Vector2(0, .1) if step == "on" else y.look_to
	if at.call(.45):
		y.shine = 1.
		_star(y.cheek(1.), .34)
		_star(y.cheek(-1.), .34)
		var w := _seer(6.) if step == "on" else ""
		if w:
			seen[w] = 8.
			main.body_of(w).nod = 1.
	if at.call(.72):
		y.flick = -.02
	if at.call(.85):
		y.wink_to = 0.
	if at.call(1.) and step != "on":
		_star(y.tip(), .3)
	if hi >= 1.2:
		hi = -1.
		y.chin_to = 0.
		y.wink_to = 0.

# ---- four-pointed stars
func _star(at: Vector3, size: float) -> void:
	if spark == null:
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for j in 64:
			for i in 64:
				var u := absf(i - 31.5) / 31.5
				var v := absf(j - 31.5) / 31.5
				var d := pow(u, .55) + pow(v, .55)
				im.set_pixel(i, j, Color(1., .95, .74, clampf((1.02 - d) * 7., 0., 1.)))
		spark = ImageTexture.create_from_image(im)
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = spark
	m.albedo_color = Color(1.6, 1.45, 1.1)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * .001
	stars.append([n, 0., size])
func _stars(dt: float) -> void:
	for s in stars.duplicate():
		s[1] += dt
		var u: float = s[1] / .45
		if u >= 1.:
			s[0].queue_free()
			stars.erase(s)
			continue
		s[0].scale = Vector3.ONE * maxf(.001, s[2] * sin(sqrt(u) * PI))
		s[0].position.y += dt * .12
func _print(q: Vector3) -> void:
	if step in ["on", "halt", "come"] and main.sky.lie >= .55 and not Place.span(q.x, q.z):
		main.paw(Vector2(q.x, q.z), a)
