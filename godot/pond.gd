class_name Pond extends Node3D
## Fish that live in a round of water: under the floor of the museum, and in the three waters one looks into there (pond_page.gd). Every kind goes its own way.
## Only what was given is here, and where each of them swims is this game's own affair: the island knows the kinds and nothing more.
const WATERS := {fresh = "개울과 호수", mouth = "물이 만나는 곳", sea = "바닷속 모래"}
const COME := 2.6 # how long they take from the door to their own way
const TURN := 12. # when there are more than fit, one goes and another comes
## Which of the waters a kind lives in.
static func water(k: String) -> String:
	var q: Dictionary = Fish.KINDS[k]
	return "sea" if q.sea else "mouth" if q.get("water", "") == "mouth" else "fresh"
## Which of these belong in this water, in the order of the book.
static func of(given: Array, w: String) -> Array:
	return Fish.KINDS.keys().filter(func(k): return k in given and water(k) == w).map(func(k): return str(k))

var wide := 1.24
var deep := .95
var most := 3
var door := Vector3(0, -.84, -1.32) # where they come from and go to, out of sight
var kinds: Array = [] # all that may swim here
var there: Array = [] # {k, l: [Fish], t, out, was: [Vector3]}
var wait := 0.
var big := 1.
var fresh := true # nothing was put in yet: those of now do not have to come in first

func _init(r := 1.24, d := .95, n := 3) -> void:
	wide = r
	deep = d
	most = n
	door = Vector3(0, .12 - d, -r - .1)
## What was given; anything no longer among it goes at once, a new one comes in first.
func fill(l: Array) -> void:
	for q in there.duplicate():
		if not q.k in l:
			_gone(q)
	var new := l.filter(func(k): return not k in kinds)
	kinds = l.duplicate()
	if fresh:
		for k in kinds.slice(0, most):
			_come(k, 40. + 13. * there.size())
		fresh = kinds.is_empty() and there.is_empty()
	else:
		for k in new:
			call_(k)
## This one, now: another makes room for it.
func call_(k: String) -> void:
	if not k in kinds or there.any(func(q): return q.k == k and q.out < 0.):
		return
	var l := there.filter(func(q): return q.out < 0.)
	if l.size() >= most:
		l[0].out = 0.
	_come(k, 0.)
	wait = 0.
func _come(k: String, t: float) -> void:
	var l := []
	for i in {minnow = 3, mackerel = 3}.get(k, 1):
		var f := Fish.make(k)
		f.scale = Vector3.ONE * (.14 + .46 * float(Fish.KINDS[k].size)) * big * [1., .9, .84][i]
		add_child(f)
		l.append(f)
	there.append({k = k, l = l, t = t, out = -1., was = l.map(func(_f): return Vector3.INF)})
	_move(there[-1], 0.)
func _gone(q: Dictionary) -> void:
	for f in q.l:
		f.queue_free()
	there.erase(q)
func _ready() -> void:
	set_process(get_parent() is SubViewport) # in a room the room counts the time
func _process(dt: float) -> void:
	step(dt)
func step(dt: float) -> void:
	wait += dt
	if kinds.size() > most and wait > TURN:
		wait = 0.
		var idle := kinds.filter(func(k): return not there.any(func(q): return q.k == k))
		if idle:
			call_(idle[0])
			kinds.erase(idle[0]) # and to the end of the row
			kinds.append(idle[0])
	for q in there.duplicate():
		q.t += dt
		if q.out >= 0.:
			q.out += dt
			if q.out > COME:
				_gone(q)
				continue
		_move(q, dt)
## Where the i-th of a kind is after t seconds on its own way.
func way(k: String, t: float, i := 0) -> Vector3:
	var R := wide - .2 * big
	var low := -deep + .1 * big
	match k:
		"goldfish": # near the top: it stays a while where the light falls, and then goes round once
			var u := t * .42
			var a := u - .88 * sin(u) - .9
			return Vector3(cos(a) * R * .74, -deep * .24 + .03 * sin(t * .9), sin(a) * R * .74)
		"catfish": # low over the sand, out from under the stones and back
			var a := -t * .21 + .35 * sin(t * .3)
			return Vector3(cos(a) * R * (.72 + .12 * sin(a * 2.)), low + .03 * sin(t * .7), sin(a) * R * .78)
		"sculpin": # like a stone; now and then it is one place further
			var n := floorf(t / 6.5)
			var s := smoothstep(0., .4, t - n * 6.5)
			var at := func(m: float) -> Vector3:
				var a := 2.1 + sin(m * 1.9) * .75
				return Vector3(cos(a) * R * .62, low - .015 * big, sin(a) * R * .62)
			return at.call(n - 1.).lerp(at.call(n), s) + Vector3(0, .05 * big * sin(s * PI), 0)
		"olive_flounder": # the sand itself, until it moves
			var n := floorf(t / 9.)
			var s := smoothstep(0., 1.5, t - n * 9.)
			var at := func(m: float) -> Vector3: return Vector3(sin(m * 2.3) * R * .5, low - .045 * big, .2 + cos(m * 1.7) * R * .32)
			return at.call(n - 1.).lerp(at.call(n), s) + Vector3(0, .09 * big * sin(s * PI), 0)
		"carp":
			var a := t * .2
			return Vector3(cos(a) * R * .8, -deep * .6 + .05 * sin(t * .5), sin(a) * R * .8)
		"crucian":
			var u := t * .3
			var a := -(u + .5 * sin(u)) + 2.
			return Vector3(cos(a) * R * .55, -deep * .46 + .05 * sin(t * .8), sin(a) * R * .6)
		"salmon": # against the water, in long bows
			var u := t * .34
			return Vector3(sin(u) * R * .86, -deep * .45 + .06 * sin(t * .7), cos(u) * R * .5)
		"seabream":
			var u := t * .34
			var a := -(u + .7 * sin(u)) + .6
			return Vector3(cos(a) * R * .7, -deep * .42 + .06 * sin(t * .6), sin(a) * R * .6)
		"mackerel":
			var a := t * .62 - i * .3
			return Vector3(cos(a) * R * .9, -deep * (.24 + .05 * i) + .03 * sin(t + i), sin(a) * R * (.72 - .1 * i))
	var b := t * .5 + .3 * sin(t * 1.3) - i * .34 + 4. # the small ones together, by starts
	return Vector3(cos(b) * R * (.64 - .07 * i), -deep * (.32 + .05 * (i % 2)), sin(b) * R * (.64 - .07 * i))
func _move(q: Dictionary, dt: float) -> void:
	for i in q.l.size():
		var f: Fish = q.l[i]
		var p := way(q.k, q.t, i)
		var s := smoothstep(0., COME, q.t)
		if q.out >= 0.:
			s = minf(s, 1. - smoothstep(0., COME, q.out))
		p = (door + Vector3(0, 0, -.3 * i)).lerp(p, s)
		var was: Vector3 = q.was[i]
		q.was[i] = p
		f.position = p
		var d := p - was
		var v := d.length() / maxf(dt, .001)
		var flat: bool = Fish.KINDS[q.k].has("flat")
		if was == Vector3.INF:
			d = way(q.k, q.t + .05, i) - p
			v = 0.
		if Vector2(d.x, d.z).length() > .0004:
			var to := atan2(d.x, d.z)
			var turn := wrapf(to - f.rotation.y, -PI, PI)
			f.rotation.y = to if was == Vector3.INF else f.rotation.y + turn * (1. - exp(-dt * 6.))
			f.rotation.z = lerpf(f.rotation.z, clampf(-turn * .5, -.3, .3) if q.k == "salmon" else 0., .1)
		if flat:
			f.rotation.z = PI / 2.
		f.swim(dt, .06 + minf(.32, v * .5), .35 + minf(1.3, v * 2.2))
