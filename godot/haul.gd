class_name Haul extends Node3D
## What stands about a yard: light things are carried, heavy ones pushed, and all of it stays where you leave it.
## Half sizes, height; `seat` is how high you sit on it.
const KINDS := {
	crate = {name = "사과 상자", of = "사과 상자", w = .25, d = .2, h = .34, heavy = false},
	kitchen = {name = "작은 부엌", w = .74, d = .34, h = 1.2, heavy = true}, # in every home from the first day, and never sold (homes.gd)
	stool = {name = "걸상", of = "걸상", w = .2, d = .2, h = .38, heavy = false, seat = .36, price = 600},
	planter = {name = "화분", of = "화분", w = .28, d = .15, h = .28, heavy = false, price = 700},
	deck = {name = "평상", of = "평상", w = .94, d = .58, h = .4, heavy = true, seat = .385, lie = true},
	drawers = {name = "서랍장", of = "서랍장", w = .52, d = .27, h = .86, heavy = true, price = 2400},
	table = {name = "둥근 탁자", of = "둥근 탁자", w = .53, d = .53, h = .59, heavy = true, price = 1800},
	# for a home: `price` puts it in the shop, `flat` is walked over, `one` seats one looking its own way, `spots` more than one
	cot = {name = "포근한 침대", w = .55, d = .97, h = .6, heavy = true, seat = .5, lie = true, price = 2400}, bigbed = {name = "넓은 침대", w = .88, d = 1.03, h = .6, heavy = true, seat = .5, lie = true, price = 6500},
	canopy = {name = "휘장 침대", w = .92, d = 1.05, h = .6, heavy = true, seat = .5, lie = true, price = 14000}, futon = {name = "솜 이부자리", w = .56, d = .97, h = .2, heavy = true, seat = .15, lie = true, price = 1800},
	chair = {name = "살대 의자", w = .23, d = .24, h = .86, heavy = false, seat = .4, one = true, price = 900}, rocker = {name = "흔들의자", w = .29, d = .42, h = 1., heavy = true, seat = .39, one = true, price = 3000},
	stampbox = {name = "도장 보관함", w = .215, d = .16, h = .44, heavy = false, gift = true}, # from the notebook (stamps.gd)
	cloudseat = {name = "양털 구름 방석", w = .33, d = .3, h = .22, heavy = false, seat = .15, gift = true},
	sofa = {name = "두 사람 소파", w = .9, d = .4, h = .8, heavy = true, seat = .42, spots = [-.345, .345], price = 4200}, desk = {name = "편지 책상", w = .61, d = .31, h = .66, heavy = true, price = 2600},
	nightstand = {name = "머리맡 협탁", w = .25, d = .22, h = .5, heavy = false, price = 1000}, shelf = {name = "책장", w = .47, d = .16, h = 1.5, heavy = true, price = 2800},
	wardrobe = {name = "두 짝 옷장", w = .6, d = .31, h = 1.8, heavy = true, price = 3600}, ruground = {name = "동그란 깔개", w = .67, d = .67, h = .03, heavy = true, flat = true, price = 1500},
	ruglong = {name = "줄무늬 깔개", w = .97, d = .6, h = .03, heavy = true, flat = true, price = 1700}, floorlamp = {name = "키 큰 스탠드", w = .18, d = .18, h = 1.5, heavy = false, price = 1400},
	bigplant = {name = "넓은잎 화분", w = .22, d = .22, h = 1.2, heavy = false, price = 1100}, phonograph = {name = "축음기", w = .29, d = .25, h = 1.2, heavy = true, price = 5200},
	fireplace = {name = "벽돌 벽난로", w = .74, d = .26, h = 1., heavy = true, price = 7800}, fishbowl = {name = "어항 탁자", w = .32, d = .21, h = .95, heavy = true, price = 3400}, piano = {name = "작은 피아노", w = .73, d = .32, h = 1.1, heavy = true, price = 12000}}
## Where they first stand, seen from the house: across, toward the road.
const FIRST := [["deck", -2.5, 5.9], ["table", 3.1, 6.4], ["drawers", 4.0, 1.4], ["stool", 1.9, 6.9], ["crate", -.9, 4.4], ["planter", 1.6, 3.4]]
const REACH := 10.5 # a yard ends here
const STANDS := [[-8.6, 3.4, 1.35], [26.6, -40.2, -.3]] # where tea is poured: x, z, which way it faces
const GRAB := .4
const DOWN := .62
var main: Node3D
var all: Array = [] # {k, who, p, a, n}
var hold := {} # what is in your arms: {it, t, down, to, a, from}
var shove := {} # what you push: {it, dir, side, t, v}
var ghost := MeshInstance3D.new()
var stands: Array[Vector2] = []

func setup(m: Node3D) -> void:
	main = m
	Goods.isle = m.isle
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	ghost.mesh = q
	var t := StandardMaterial3D.new()
	t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.material_override = t
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.visible = false
	add_child(ghost)
	for s in STANDS:
		var at := Vector2(s[0], s[1])
		var n := Goods.make("teastand")
		n.position = Vector3(at.x, Place.walk_y(at.x, at.y), at.y)
		n.rotation.y = s[2]
		add_child(n)
		Place.put_solid(n, [at.x, at.y, .6, .32, s[2]])
		stands.append(at)

func home(who: String) -> Dictionary:
	return Place.d.places.filter(func(p): return p.id == "home%d" % main.FRIENDS.find(who))[0]

## Puts everybody's things out: where they were left, or where they first stood.
func lay() -> void:
	cancel()
	for it in all:
		Place.drop_solid(it.n)
		it.n.queue_free()
	all = []
	for who in main.FRIENDS:
		lay_for(who)
	if main.homes.main:
		main.homes.spawn()
## One friend's yard. A friend's things stand where the friend put them; only your own look for a better place when something is in the way.
func lay_for(who: String) -> void:
	for it in all.filter(func(q): return q.who == who and not q.has("room")):
		if main.P.act == "sit" and gap(it, main.P.p) < .4:
			main.stop()
		Place.drop_solid(it.n)
		it.n.queue_free()
		all.erase(it)
	var h := home(who)
	var kept: Array = main.homes.of(who).get("yard", []) if who != main.me.who and (main.homes.seen.has(who) or main.homes.told) else main.purse.all.get(who, {}).get("yard", [])
	var sure: bool = who != main.me.who and main.homes.seen.has(who)
	for f in FIRST:
		var was: Array = kept.filter(func(v): return v[0] == f[0])
		var it := {k = f[0], who = who, p = Vector2.ZERO, a = float(h.r), n = Goods.make(f[0])}
		add_child(it.n)
		all.append(it)
		if was and (sure or fits(it, Vector2(was[0][1], was[0][2]), was[0][3], .02)):
			_at(it, Vector2(was[0][1], was[0][2]), was[0][3])
			continue
		var c := cos(h.r)
		var s := sin(h.r)
		for i in 260: # the first free place, looking outward in a spiral
			var r := .22 * sqrt(float(i) * 2.)
			var u: float = f[1] + cos(i * 2.4) * r
			var v: float = f[2] + sin(i * 2.4) * r
			var q := Vector2(h.x + u * c + v * s, h.z - u * s + v * c)
			if fits(it, q, h.r):
				_at(it, q, h.r)
				break
func clear_room() -> void:
	for it in all:
		if it.has("room"):
			Place.drop_solid(it.n)
			it.n.queue_free()
	all = all.filter(func(it): return not it.has("room"))
func _at(it: Dictionary, p: Vector2, a: float) -> void:
	it.p = p
	it.a = a
	it.n.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
	it.n.rotation = Vector3(0, a, 0)
	var k: Dictionary = KINDS[it.k]
	if k.has("flat"): # one over another without a shimmer
		it.n.position.y = .004 + .003 * (all.find(it) % 5)
		return
	Place.put_solid(it.n, [p.x, p.y, k.w, k.d, a])
func note() -> void:
	if main.homes.here:
		main.homes.note()
		return
	main.purse.mine().yard = all.filter(func(it): return it.who == main.me.who and not it.has("room")).map(func(it): return [it.k, snappedf(it.p.x, .001), snappedf(it.p.y, .001), snappedf(it.a, .001)])
	main.keep()

## Whose ground it is: what stands there and what grows there keep to the same line, nearer to this home than to any other and off every doorstep.
func in_yard(who: String, p: Vector2, ease_ := 0.) -> bool:
	var h := home(who)
	var far := p.distance_to(Vector2(h.x, h.z))
	if far > REACH + ease_:
		return false
	for w in main.FRIENDS:
		var o := home(w)
		var d := p.distance_to(Vector2(o.x, o.z)) - far
		if d < -.01 - ease_ or ease_ == 0. and w != who and absf(d) <= .01 and main.FRIENDS.find(w) < main.FRIENDS.find(who): # just between two homes it is one's and not the other's
			return false
	for b in Place.d.places:
		if b.has("door") and p.distance_to(Vector2(b.door[0], b.door[1])) < 1.3 - ease_:
			return false
	return true
## In your own yard, on level dry ground, clear of doors, roads and everything else.
func fits(it: Dictionary, p: Vector2, a: float, ease_ := 0.) -> bool: # ease_: a hair of grace for what was already standing there
	if it.has("room"):
		return _fits_in(it, p, a, ease_)
	if not in_yard(it.who, p, ease_):
		return false
	var k: Dictionary = KINDS[it.k]
	if on_road(p, k.d - ease_):
		return false
	if main.play.main and (main.play.crop_at(p, maxf(k.w, k.d) + .2) >= 0 or it.who == main.me.who and main.play.field.under(p, minf(k.w, k.d))):
		return false
	var held: Array = Place.moving.get(it.n, [])
	Place.drop_solid(it.n)
	var yes := not clash(p, k.w - ease_, k.d - ease_, a)
	var lo := 99.
	var hi := -99.
	var c := cos(a)
	var s := sin(a)
	var nx := maxi(2, ceili(k.w * 2. / .3))
	var nz := maxi(2, ceili(k.d * 2. / .3))
	for i in nx + 1:
		for j in nz + 1:
			var u: float = lerpf(-k.w, k.w, float(i) / nx)
			var v: float = lerpf(-k.d, k.d, float(j) / nz)
			var q := p + Vector2(u * c + v * s, -u * s + v * c)
			var y := Place.walk_y(q.x, q.y)
			lo = minf(lo, y)
			hi = maxf(hi, y)
			if not Place.stand(q, .03 - ease_) or Place.stair(q.x, q.y):
				yes = false
				break
		if not yes:
			break
	if held:
		Place.put_solid(it.n, held)
	return yes and hi - lo < .2 + ease_

## Indoors: all of it on the floor, off the mat and the foot of the stair, and nothing through anything.
func _fits_in(it: Dictionary, p: Vector2, a: float, ease_: float) -> bool:
	var k: Dictionary = KINDS[it.k]
	var flat: bool = k.has("flat")
	var c := cos(a)
	var s := sin(a)
	var nx := maxi(2, ceili(k.w * 2. / .2))
	var nz := maxi(2, ceili(k.d * 2. / .2))
	for i in nx + 1:
		for j in nz + 1:
			var u: float = lerpf(-k.w, k.w, float(i) / nx) * (1. - .02)
			var v: float = lerpf(-k.d, k.d, float(j) / nz) * (1. - .02)
			if Place._tile(p.x + u * c + v * s, p.y - u * s + v * c) != 0:
				return false
	if flat:
		return true
	var b := Shop.base(it.room)
	var keep := [main.shop.mats[it.room]]
	var h: Dictionary = main.homes.of(it.who)
	if it.room.begins_with("home") and h.up:
		keep.append(b + main.homes.stair_at(int(h.size)) + Vector2(0, 1.35))
	for q in keep:
		var o := (q - p as Vector2).rotated(a)
		if Vector2(maxf(0., absf(o.x) - k.w), maxf(0., absf(o.y) - k.d)).length() < .42 - ease_:
			return false
	var held: Array = Place.moving.get(it.n, [])
	Place.drop_solid(it.n)
	var yes := not clash(p, k.w - ease_ - .005, k.d - ease_ - .005, a)
	if held:
		Place.put_solid(it.n, held)
	return yes

static func on_road(p: Vector2, more: float) -> bool:
	for r in Place.d.roads:
		for i in r.c.size() - 1:
			var u := Vector2(r.c[i][0], r.c[i][1])
			if absf(u.x - p.x) < 14. and absf(u.y - p.y) < 14. and Geometry2D.get_closest_point_to_segment(p, u, Vector2(r.c[i + 1][0], r.c[i + 1][1])).distance_to(p) < r.w + more:
				return true
	return false

## Whether a rectangle on the ground touches anything solid: posts and people are rounds, walls, fences and furniture rectangles.
static func clash(p: Vector2, w: float, d: float, a: float) -> bool:
	var seen := {}
	var far := Vector2(w, d).length()
	for i in range(floori((p.x - far) / 4.), floori((p.x + far) / 4.) + 1):
		for j in range(floori((p.y - far) / 4.), floori((p.y + far) / 4.) + 1):
			for s in Place.hash.get(Vector2i(i, j), []):
				if seen.has(s):
					continue
				seen[s] = true
				var o := Vector2(s[0], s[1])
				if s[3] == 0.:
					var q := (o - p).rotated(a)
					if Vector2(maxf(0., absf(q.x) - w), maxf(0., absf(q.y) - d)).length() < s[2] + .02:
						return true
					continue
				if meet(p, w, d, a, o, s[2], s[3], s[4]):
					return true
	return false
## Two rectangles, each by its middle, its half sizes and its turn. One straight line between them is enough to keep them apart.
static func meet(p: Vector2, w: float, d: float, a: float, o: Vector2, ow: float, od: float, oa: float) -> bool:
	for t in [a, a + PI * .5, oa, oa + PI * .5]:
		var n := Vector2.RIGHT.rotated(-t)
		var mine: float = absf(n.dot(Vector2.RIGHT.rotated(-a))) * w + absf(n.dot(Vector2.DOWN.rotated(-a))) * d
		var its: float = absf(n.dot(Vector2.RIGHT.rotated(-oa))) * ow + absf(n.dot(Vector2.DOWN.rotated(-oa))) * od
		if absf(n.dot(o - p)) > mine + its + .01:
			return false
	return true

## How far a point is from the side of a thing.
static func gap(it: Dictionary, p: Vector2) -> float:
	var k: Dictionary = KINDS[it.k]
	var q := (p - it.p as Vector2).rotated(it.a)
	return Vector2(maxf(0., absf(q.x) - k.w), maxf(0., absf(q.y) - k.d)).length()
func near(p: Vector2, a: float, reach := .95) -> Dictionary:
	var o := {}
	for it in all:
		if it.p.distance_to(p) > 2.4 or it.who != main.me.who or it.has("room") and not main.homes.deco:
			continue
		var g := gap(it, p) + (.3 if KINDS[it.k].has("flat") else 0.) # a rug comes after what stands on it
		var ahead := Vector2(sin(a), cos(a)).dot((it.p - p as Vector2).normalized())
		if g < reach and (ahead > .1 or g < .4):
			reach = g
			o = it
	return o
func busy() -> bool:
	return not hold.is_empty() or not shove.is_empty()
func carrying() -> bool:
	return not hold.is_empty() and not hold.down

## A seat near you: where to sit, which way to look, how high, and what it is.
func seat(p: Vector2, reach := .9) -> Array:
	var best := []
	for it in all:
		if it.p.distance_to(p) > 2.4 or not KINDS[it.k].has("seat") or hold.get("it") == it or gap(it, p) > reach:
			continue
		reach = gap(it, p)
		var k: Dictionary = KINDS[it.k]
		var q := (p - it.p as Vector2).rotated(it.a)
		if k.has("one"):
			best = [it.p, it.a, k.seat, it]
			continue
		if k.has("spots"):
			best = [it.p + Vector2(k.spots[0] if q.x < 0. else k.spots[1], .06).rotated(-it.a), it.a, k.seat, it]
			continue
		if it.has("room") and k.has("lie"): # on the edge you come from
			var e := 1. if q.x >= 0. else -1.
			best = [it.p + Vector2(e * (k.w - .16), clampf(q.y, -k.d + .6, k.d - .4)).rotated(-it.a), it.a + e * PI / 2, k.seat, it]
			continue
		if it.k == "stool":
			best = [it.p, atan2(p.x - it.p.x, p.y - it.p.y) if q.length() > .05 else it.a, k.seat, it]
			continue
		var out := Vector2(0, 1 if q.y >= 0. else -1) # along the long sides
		var at := Vector2(clampf(q.x, -k.w + .3, k.w - .3), out.y * (k.d - .16))
		best = [it.p + at.rotated(-it.a), it.a + (0. if out.y > 0. else PI), k.seat, it]
	return best

# ---- light things
func lift(it: Dictionary) -> void:
	var P = main.P
	main.face(P, it.p)
	var k: Dictionary = KINDS[it.k]
	var way: Vector2 = (it.p - P.p).normalized() if P.p.distance_to(it.p) > .05 else Vector2(sin(P.a), cos(P.a))
	var to: Vector2 = it.p - way * (maxf(k.d, .2) + .3)
	if Place.stand(to, .12):
		main.glide(to)
	hold = {it = it, t = 0., down = false, from = it.n.global_transform, a = 0., back = [it.p, it.a]}
	P.act = "haul"
	P.fig.clip = "lift"
func put() -> bool:
	var P = main.P
	if hold.is_empty() or hold.t < 1.:
		return false
	var at := _place()
	if not fits(hold.it, at[0], at[1]):
		main.toast("벽과 문 앞을 비켜 빈자리에 놓아 주세요" if hold.it.has("room") else "내 마당의 평평하고 빈 자리에만 놓을 수 있어요")
		return false
	hold.down = true
	hold.t = 0.
	hold.to = at
	P.goal = null
	P.act = "haul"
	P.fig.clip = "set"
	return true
## Where it would come to stand.
func _place() -> Array:
	var P = main.P
	var k: Dictionary = KINDS[hold.it.k]
	return [P.p + Vector2(sin(P.a), cos(P.a)) * (.42 + maxf(k.d, .2 if fposmod(hold.a, PI) < .1 else k.w * .8)), P.a + hold.a]
func turn() -> void:
	if carrying():
		hold.a = fposmod(hold.a + PI / 4., TAU)
	elif not shove.is_empty():
		var it: Dictionary = shove.it
		if fits(it, it.p, it.a + PI / 4.):
			_at(it, it.p, fposmod(it.a + PI / 4., TAU))
			_grip(it)
			note()
		else:
			main.toast("좁아서 돌릴 수 없어요")

# ---- heavy things
func push(it: Dictionary) -> void:
	main.P.goal = null
	_grip(it)
	main.P.act = "push"
## Hands to the middle of the nearest side.
func _grip(it: Dictionary) -> void:
	var P = main.P
	var k: Dictionary = KINDS[it.k]
	var q := (P.p - it.p as Vector2).rotated(it.a)
	var n := Vector2(signf(q.x), 0) if absf(q.x) / k.w > absf(q.y) / k.d else Vector2(0, signf(q.y))
	if n == Vector2.ZERO:
		n = Vector2(0, 1)
	var side := clampf(q.y, -k.d * .5, k.d * .5) if n.x else clampf(q.x, -k.w * .6, k.w * .6)
	var far: float = (k.w if n.x else k.d) + (.5 if k.h < .5 else .43)
	shove = {it = it, dir = (-n).rotated(-it.a), off = (n * far + Vector2(n.y, n.x).abs() * side).rotated(-it.a), t = 0., v = 0., sour = 0.}
	P.fig.low = k.h < .5
	P.want = atan2(shove.dir.x, shove.dir.y)
	main.glide(it.p + shove.off)
## You push with the way you want to walk. False when you have let go.
func shoving(d: Vector2, dt: float) -> bool:
	var P = main.P
	if shove.is_empty():
		return false
	var q := shove
	var with := d.dot(q.dir)
	P.fig.stuck = false
	if d == Vector2.ZERO:
		q.t = 0.
		q.v = 0.
	elif with < .5:
		q.sour += dt
		if q.sour > .1:
			let_go()
			return false
	else:
		q.sour = 0.
		q.t += dt
		if q.t < .4: # the feet slip before it gives
			P.fig.stuck = true
		else:
			q.v = lerpf(q.v, 1.05, 1. - exp(-dt * 9.))
			var to: Vector2 = q.it.p + q.dir * q.v * dt
			if fits(q.it, to + q.dir * .02, q.it.a):
				_at(q.it, to, q.it.a)
				P.p = to + q.off
				q.told = false
			else:
				q.v = 0.
				P.fig.stuck = true
				if q.t > .9 and not q.get("told", false):
					q.told = true
					main.toast("더는 안 밀려요")
	P.v = q.v
	return true
func let_go() -> void:
	if shove.is_empty():
		return
	shove = {}
	main.P.fig.stuck = false
	main.P.fig.tip_v += 2.6 # a step too many before the balance is back
	if main.P.act == "push":
		main.P.act = "idle"
	note()

## Broken off by walking away: before it leaves the ground it stays, after that it is yours to carry.
func leave() -> void:
	let_go()
	if hold.is_empty():
		return
	var f: Figure = main.P.fig
	if hold.down:
		_landed()
		f.clip = ""
	elif hold.t < GRAB:
		cancel()
	else:
		hold.t = maxf(hold.t, 1.)
		f.load_on = true
		if f.clip == "lift":
			f.clip = ""
## Put back where it was: you are somewhere else now.
func cancel() -> void:
	let_go()
	ghost.visible = false
	if hold.is_empty():
		return
	var it: Dictionary = hold.it
	var to: Array = hold.back
	hold = {}
	main.P.fig.load_on = false
	main.P.fig.clip = ""
	if main.P.act == "haul":
		main.P.act = "idle"
	_at(it, to[0], to[1])
func _landed() -> void:
	var it: Dictionary = hold.it
	var to: Array = hold.to
	hold = {}
	ghost.visible = false
	main.P.fig.load_on = false
	if main.P.act == "haul":
		main.P.act = "idle"
	_at(it, to[0], fposmod(to[1], TAU))
	note()

static func in_arms(f: Figure, k: Dictionary, a: float) -> Transform3D:
	var chest: Transform3D = f.sk.global_transform * f.sk.get_bone_global_pose(f.bone.chest)
	return Transform3D(Basis(chest.basis.orthonormalized()) * Basis(Vector3.UP, a), chest * Vector3(0, -.11 if k.h < .36 else -.14, .17 + maxf(k.d, .2 if fposmod(a, PI) < .1 else k.w * .8)))
func step(dt: float) -> void:
	ghost.visible = false
	if hold.is_empty():
		return
	var P = main.P
	var f: Figure = P.fig
	hold.t += dt
	var it: Dictionary = hold.it
	var k: Dictionary = KINDS[it.k]
	var arms := in_arms(f, k, hold.a)
	if not hold.down:
		if hold.t < GRAB:
			return
		Place.drop_solid(it.n)
		f.load_on = true
		var u := smoothstep(GRAB, .86, hold.t)
		it.n.global_transform = (hold.from as Transform3D).interpolate_with(arms, u)
		if hold.t >= 1. and P.act == "haul":
			P.act = "idle"
			f.clip = ""
		if hold.t >= 1.:
			var at := _place()
			var good := fits(it, at[0], at[1])
			ghost.visible = true
			ghost.position = Vector3(at[0].x, Place.walk_y(at[0].x, at[0].y) + .075, at[0].y)
			ghost.rotation.y = at[1]
			ghost.scale = Vector3(k.w * 2.1, 1, k.d * 2.1)
			(ghost.material_override as StandardMaterial3D).albedo_color = Color(.2, .55, .5, .5) if good else Color(.85, .35, .25, .5)
	else:
		var to: Array = hold.to
		var end := Transform3D(Basis(Vector3.UP, to[1]), Vector3(to[0].x, Place.walk_y(to[0].x, to[0].y), to[0].y))
		var u := smoothstep(.2, .5, hold.t) * .93 + .07 * smoothstep(.5, DOWN, hold.t) # slow for the last of it
		it.n.global_transform = arms.interpolate_with(end, u)
		if hold.t >= DOWN:
			_landed()
