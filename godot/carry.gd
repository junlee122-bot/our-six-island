class_name Carry extends Node3D
## Things that lie about, and things that go from hand to hand.
const TAKE := .36 # when the hand closes on it
const STOW := .9
const DONE := 1.38
const PASS := .74 # when a present leaves one pair of hands
const GOT := 1.0
var main: Node3D
var lying := {} # number of today's thing -> its node
var of := "" # whose, and which day
var pick := {} # {i, k, t, item, from}
var deals := [] # what is being handed over: {t, item, a, b, mood, then}
var kept: Node3D # what somebody still holds while they speak
var keeper: Figure
var satchel: Node3D
var quick := false

func setup(m: Node3D) -> void:
	main = m
	Goods.isle = m.isle

## Puts out today's things for whoever you are now.
func lay() -> void:
	var d := Purse.day()
	var tag := "%s %d" % [main.me.who, d]
	if tag == of:
		return
	of = tag
	for n in lying.values():
		n.queue_free()
	lying = {}
	var l := Goods.today(d, main.me.who)
	for i in l.size():
		if i in main.purse.found(d):
			continue
		var n := Goods.make(l[i][0])
		n.position = Vector3(l[i][1], Place.walk_y(l[i][1], l[i][2]), l[i][2])
		n.rotation.y = i * 2.1
		n.set_meta("k", l[i][0])
		add_child(n)
		lying[i] = n

## The nearest thing within reach.
func near(p: Vector2, reach := 1.05) -> int:
	var o := -1
	for i in lying:
		var n: Node3D = lying[i]
		var d := p.distance_to(Vector2(n.position.x, n.position.z))
		if d < reach:
			reach = d
			o = i
	return o

func grab(i: int) -> bool:
	var n: Node3D = lying[i]
	var k: String = n.get_meta("k")
	if not main.purse.fits(k):
		main.toast("가방이 꽉 찼어요. 등불 잡화점에서 비우고 오세요")
		return false
	var P = main.P
	var at := Vector2(n.position.x, n.position.z)
	main.face(P, at)
	var gap: float = P.p.distance_to(at)
	if gap > .05: # a step nearer or back, so it lies before the toes
		var to: Vector2 = at + (P.p - at) / gap * .4
		if Place.stand(to):
			main.glide(to)
	pick = {i = i, k = k, t = 0., item = n, from = n.global_transform}
	P.act = "pick"
	P.fig.clip = "pick"
	return true

## Broken off: what is already in the hand is yours, what is not stays where it lies.
func leave() -> void:
	if pick.is_empty():
		return
	var q := pick
	pick = {}
	main.P.fig.clip = ""
	if q.t >= TAKE:
		_mine(q)
	else:
		q.item.global_transform = q.from
	if satchel:
		satchel.visible = false

func _mine(q: Dictionary) -> void:
	if not lying.has(q.i):
		return
	lying.erase(q.i)
	q.item.queue_free()
	if of == "%s %d" % [main.me.who, Purse.day()]: # picked up over five in the morning it was still yesterday's
		main.purse.found().append(q.i)
	main.purse.add(q.k, 0.)
	main.purse.meet(q.k)
	main.hud.gain("+ " + Goods.about(q.k).name)
	main.keep()

## From one to another. `then` is called when it has been taken and felt.
func deal(k: String, a: Figure, b: Figure, mood: String, then: Callable) -> void:
	drop()
	var n := Goods.make(k)
	n.scale = Vector3.ONE * .01
	add_child(n)
	a.clip = "give"
	deals.append({t = 0., item = n, a = a, b = b, mood = mood, then = then})
func busy() -> bool:
	return not deals.is_empty()
func hurry() -> void:
	quick = true

## They put away what they were given.
func drop() -> void:
	if kept:
		kept.queue_free()
	kept = null
	if keeper:
		keeper.clip = ""
	keeper = null

## Broken off half way: the thing was only ever a picture of itself.
func cancel() -> void:
	for q in deals:
		q.item.queue_free()
		for f in [q.a, q.b]:
			if f.clip in ["give", "take"]:
				f.clip = ""
	deals = []
	quick = false
	drop()

func step(dt: float) -> void:
	if not pick.is_empty():
		_picking(dt)
	if not deals.is_empty():
		_dealing(dt * (3. if quick else 1.))
	if kept and keeper:
		kept.global_position = kept.global_position.lerp(_held(keeper), 1. - exp(-dt * 30.))
		kept.rotation.y = keeper.root.rotation.y + keeper.spin
	# a glint now and then, so an eye that is looking finds them
	var tm: float = main.sky.clock
	for i in lying:
		if pick.get("i", -1) != i:
			var u := maxf(0., sin(tm * 1.1 + i * 1.7) - .93) / .07
			lying[i].scale = Vector3.ONE * (1.15 + .12 * u)

func _held(f: Figure) -> Vector3:
	return f.palm() - Vector3(0, .05, 0)

func _picking(dt: float) -> void:
	var P = main.P
	var q := pick
	q.t += dt
	var item: Node3D = q.item
	if q.t > TAKE - .08:
		var u := smoothstep(TAKE - .08, TAKE + .06, q.t)
		var hand: Vector3 = P.fig.palm("R") - Vector3(0, .04, 0)
		item.global_position = (q.from.origin as Vector3).lerp(hand, u)
		item.rotation = Vector3(0, P.a + sin(q.t * 3.) * .5, 0)
		item.scale = Vector3.ONE * lerpf(1.15, .95, u)
	if q.t > STOW:
		if satchel == null:
			satchel = Goods.make("satchel")
			add_child(satchel)
		satchel.visible = true
		var hip: Vector3 = P.fig.sk.global_transform * (P.fig.sk.get_bone_global_pose(P.fig.bone.hips) * Vector3(.21, -.12, .06))
		var s := smoothstep(STOW, STOW + .09, q.t) * (1. - smoothstep(DONE - .05, DONE + .08, q.t))
		satchel.global_position = hip
		satchel.rotation.y = P.a + .9
		satchel.scale = Vector3.ONE * maxf(.01, s * (1. + .16 * sin(clampf((q.t - STOW) / .22, 0., 1.) * PI)))
		var u := smoothstep(STOW + .12, STOW + .34, q.t)
		item.global_position = item.global_position.lerp(hip + Vector3(0, .17 + .12 * sin(u * PI), 0), u)
		item.scale = Vector3.ONE * maxf(.01, .95 * (1. - smoothstep(.55, 1., u)))
	if q.t >= DONE:
		pick = {}
		satchel.visible = false
		P.fig.clip = ""
		if P.act == "pick":
			P.act = "idle"
		_mine(q)

func _dealing(dt: float) -> void:
	var q: Dictionary = deals[0]
	var was: float = q.t
	q.t += dt
	if quick: # their hands keep up
		q.a.clip_t += dt * .667
		q.b.clip_t += dt * .667
	var item: Node3D = q.item
	if was < PASS - .3 and q.t >= PASS - .3:
		q.b.mood = q.mood
		q.b.clip = "take"
	var u := smoothstep(PASS, GOT, q.t)
	var at: Vector3 = _held(q.a).lerp(_held(q.b), u)
	item.global_position = at + Vector3(0, .07 * sin(u * PI), 0)
	item.rotation.y = lerp_angle(q.a.root.rotation.y, q.b.root.rotation.y + q.b.spin, u)
	item.scale = Vector3.ONE * maxf(.01, smoothstep(0., .22, q.t))
	if was < GOT and q.t >= GOT:
		q.a.clip = ""
		q.a.nod = 1.
	if q.t >= GOT + (.95 if q.mood == "love" else .5):
		deals.pop_front()
		quick = false
		kept = item
		keeper = q.b
		q.then.call()
