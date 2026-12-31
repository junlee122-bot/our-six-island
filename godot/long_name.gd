class_name LongName extends RefCounted
## A picture of a carrot or a pumpkin and the name it goes by. One friend draws it and gives it a first word; everybody who comes by may add one of theirs, and there it grows.
## The words are the island's own, in three kinds, and stand in the name in that order and then as they came: so it can always be said aloud.
## Everything that is drawn is a list of [edge, colour] in a field 2 wide and 1.6 high, y up: the same on a page and on the line.
const NOUN := {c = "당근", p = "호박"}
const WORDS := [
	"어제", "한밤중에", "노을 질 때", "비 오는 날", "언덕에서", "부두까지", "아무도 모르게", "셋째 날에",
	"살금살금", "뒤뚱뒤뚱", "데굴데굴", "콩콩", "느릿느릿", "나란히", "하품하며", "노래하며",
	"졸린", "길 잃은", "돌아온", "두 발로 온", "아직 자는", "집에 가기 싫은", "간지럼 타는", "안아 줘야 하는"]
const KINDS := ["언제, 어디서", "어떻게", "어떤"]
const INKS := {coral = Color("#ec7f69"), teal = Color("#3fa79c"), honey = Color("#dc9b2e"), violet = Color("#8d78c6")}
const FLOOR := -.6
const SHADE := Color("#5a3526")
const WARM := Color("#f8d391")

## {veg, word, open, mark} of what an owner has written, or {}.
static func parse(v) -> Dictionary:
	if not v is String or v.length() < 4 or not v[0] in "cp" or not v[3] in "ox" or not number(v.substr(1, 2)):
		return {}
	var k: String = v.substr(4)
	return {veg = v[0], word = int(v.substr(1, 2)), open = v[3] == "o", mark = k} if k == "" or INKS.has(k) or Wing.fits(k) else {}
static func number(v) -> bool:
	return v is String and v.length() == 2 and v[0] in "0123456789" and v[1] in "0123456789" and int(v) < WORDS.size()
static func write(o: Dictionary) -> String:
	return "%s%02d%s%s" % [o.veg, o.word, "o" if o.open else "x", o.mark]
## The whole of it, from what the island's server has: {who, veg, open, mark, came: [[who, word]] as they came, words: the same in the order of the name}.
static func of(who: String, l: Dictionary) -> Dictionary:
	var o := parse(l.get(who))
	if o.is_empty():
		return {}
	o.who = who
	o.came = [[who, o.word]]
	for w in l:
		if w != who and number(l[w]):
			o.came.append([w, int(l[w])])
	o.words = []
	for k in 3:
		o.words.append_array(o.came.filter(func(q): return q[1] / 8 == k))
	return o
static func said(o: Dictionary) -> String:
	return " ".join(o.words.map(func(q): return WORDS[q[1]])) + " " + NOUN[o.veg]

# ---- shapes
static func oval(c: Vector2, r: Vector2, turn := 0., n := 26) -> PackedVector2Array:
	return PackedVector2Array(range(n).map(func(i): return c + (Vector2(cos(i * TAU / n), sin(i * TAU / n)) * r).rotated(turn)))
static func stroke(a: Vector2, b: Vector2, w: float) -> PackedVector2Array: # with round ends
	var way := (b - a).angle()
	var o := PackedVector2Array()
	for i in 7:
		o.append(b + Vector2(w, 0).rotated(way - PI / 2. + i * PI / 6.))
	for i in 7:
		o.append(a + Vector2(w, 0).rotated(way + PI / 2. + i * PI / 6.))
	return o
static func ring(c: Vector2, r: float, w: float, flat := 1.) -> Array: # in pieces, so that each is a plain shape
	var l := []
	for i in 24:
		var a := i * TAU / 24.
		var b := (i + 1) * TAU / 24.
		var q := func(u: float, v: float) -> Vector2: return c + Vector2(cos(u) * v, sin(u) * v * flat)
		l.append(PackedVector2Array([q.call(a, r - w), q.call(b, r - w), q.call(b, r + w), q.call(a, r + w)]))
	return l
static func root(long := 1., fat := 1.) -> PackedVector2Array: # of a carrot: its tip at 0, its shoulders `long` above
	var o := PackedVector2Array()
	for s in [1., -1.]:
		for i in 13:
			var u: float = i / 12. if s > 0. else 1. - i / 12.
			var w := .27 * pow(u, .62) * (1. if u < .86 else sqrt(maxf(.0, 1. - pow((u - .86) / .145, 2.)))) + .012
			o.append(Vector2(s * w * fat, u * long))
	return o
static func leaf(at: Vector2, a: float, l: float, w: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for s in [1., -1.]:
		for i in 10:
			var u: float = i / 9. if s > 0. else 1. - i / 9.
			o.append(at + (Vector2(s * (w * sin(pow(u, .8) * PI) * (1. + .16 * sin(u * 19.)) + .008), u * l)).rotated(a))
	return o
## The drawing itself, in crayon.
static func front(veg: String) -> Array:
	var l := []
	if veg == "c":
		var t := Transform2D(-.16, Vector2(-.05, -.66))
		for q in [[.5, .5, .1], [-.42, .52, .1], [.06, .62, .115]]:
			l.append([t * leaf(Vector2(0, .8), q[0], q[1], q[2]), Color("#93ac58") if q[0] else Color("#7f9c49")])
		l.append([t * root(.84, 1.09), Color("#c9682b")])
		l.append([t * Transform2D(0., Vector2(0, .025)) * root(.8), Color("#ee9145")])
		for q in [[.2, .06, .2], [-.21, -.05, .34], [.08, .22, .5], [-.22, -.07, .62], [.02, .2, .7]]:
			l.append([t * stroke(Vector2(q[0] * (.6 + q[2] * .6), q[2]), Vector2(q[1] * (.6 + q[2] * .6), q[2] - .02), .011), Color("#d8752f")])
		l.append([t * stroke(Vector2(.09, .28), Vector2(.15, .62), .016), Color("#f7b67c")])
	else:
		l.append([leaf(Vector2(.03, .3), -1.2, .5, .12), Color("#93ac58")])
		for q in [[.46, .3, "#d98a2c"], [-.46, .3, "#d98a2c"], [.27, .33, "#e69c38"], [-.27, .33, "#e69c38"], [0., .3, "#f0ae4c"]]:
			l.append([oval(Vector2(q[0], -.18), Vector2(q[1] * .8, .44 - absf(q[0]) * .12)), Color("#b96d22")])
			l.append([oval(Vector2(q[0], -.18), Vector2(q[1] * .8 - .022, .418 - absf(q[0]) * .12)), Color(q[2])])
		l.append([stroke(Vector2(-.09, -.02), Vector2(-.11, -.32), .015), Color("#f8c777")])
		l.append([stroke(Vector2(.0, .22), Vector2(.03, .38), .05), Color("#7d8b46")])
		l.append([stroke(Vector2(.03, .38), Vector2(.1, .46), .036), Color("#7d8b46")])
	for i in 9: # the ground, drawn in one go
		l.append([stroke(Vector2(-.74 + i * .165, FLOOR - .1 + .012 * sin(i * 2.4)), Vector2(-.74 + (i + 1) * .165, FLOOR - .1 + .012 * sin((i + 1) * 2.4)), .012), Color("#c9b58c")])
	return l
## The little thing in the corner.
static func corner(mark: String, c := Vector2(.76, .56), s := .17, u := 1.) -> Array:
	if INKS.has(mark):
		return ring(c, s * .85, s * .11).map(func(e): return [e, Color(INKS[mark], u)]) + [[oval(c, Vector2.ONE * s * .4), Color(INKS[mark], u)]]
	return flying(mark, c, s, 1., u) if mark else []
static func flying(mark: String, c: Vector2, s: float, wide: float, u := 1.) -> Array:
	var l := []
	for side in [-1., 1.]:
		for q in Wing.petals(mark, side):
			l.append([Transform2D(Vector2(s * wide, 0), Vector2(0, s), c) * q[0], Color(q[1], u)])
	l.append([oval(c, Vector2(.035, .4) * s), Color("#6b5141", u)])
	return l

# ---- what goes on behind it
const LONG := 6.2 # turned round, looked at, and back
const BEGIN := .75 # the sheet has come round
const STEP := .32
const HIT := 1.85 # when the pumpkin is at the knot
const LATE := .35 # the answer of last summer's sea, if you carry it with you
## How far the sheet has turned at t: 0 the drawing, 1 its back.
static func turned(t: float) -> float:
	return smoothstep(0., .7, t) * (1. - smoothstep(LONG - .7, LONG, t))
static func cloth() -> Array:
	var l := [[PackedVector2Array([Vector2(-1, -.8), Vector2(1, -.8), Vector2(1, .8), Vector2(-1, .8)]), WARM]]
	for i in 5: # the lamp behind it
		l.append([oval(Vector2(.05, .05), Vector2(.94, .76) * (1. - i * .17)), Color(1., .93, .74, .2)])
	return l
static func shade(o: Dictionary, t: float) -> Array:
	var u := t - BEGIN
	var n: int = o.words.size()
	var l := carrot(u, n) if o.veg == "c" else pumpkin(u, n)
	var from := Vector2(.34, FLOOR) if o.veg == "c" else Vector2(.42, FLOOR + .1)
	var w := u - (3. * STEP if o.veg == "c" else HIT) - LATE
	if w > 0. and INKS.has(o.mark):
		for i in 3:
			var v := w - i * .22
			if v > 0. and v < 1.5:
				for e in ring(from, .08 + v * .33, .016, .3):
					l.append([e, Color(INKS[o.mark], .85 * (1. - v / 1.5))])
	elif w > 0. and o.mark:
		var v := minf(w, 3.4)
		var at := Vector2(.1 + .5 * sin(v * 1.35), minf(-.1 + v * .26, .5) + .05 * sin(v * 5.))
		l.append_array(flying(o.mark, at, .2, .25 + .75 * absf(sin(v * 7.)), clampf(w * 3., 0., 1.) * .9))
	return l
## Three steps on two feet; the leaves nod when it has long stood still.
static func carrot(u: float, n: int) -> Array:
	var feet := [-.5, -.38]
	var up := [0., 0.]
	var goal := [[0, -.2], [1, .06], [0, .34]]
	for i in 3:
		var k := clampf(u / STEP - i, 0., 1.)
		var f: int = goal[i][0]
		var a: float = feet[f]
		feet[f] = lerpf(a, goal[i][1], smoothstep(0., 1., k))
		up[f] = maxf(up[f], .13 * sin(k * PI))
	var on := clampf(u / STEP, 0., 3.)
	var walks := on > 0. and on < 3.
	var hip := Vector2((feet[0] + feet[1]) / 2., FLOOR + .24 + (.035 * absf(sin(on * PI)) if walks else 0.))
	var after := maxf(0., u - 3. * STEP)
	var lean := (-.13 + .09 * sin(on * PI)) if walks else -.13 * exp(-after * 5.) * cos(after * 11.)
	var long := .58 * (1. + .045 * (n - 1)) # the longer its name, the longer it is
	var body := Transform2D(lean, hip + Vector2(0, -.13))
	var l := []
	for i in 2:
		var foot := Vector2(feet[i], FLOOR + .03 + up[i])
		l.append([stroke(hip + Vector2(-.05 + .1 * i, .03), foot, .03), SHADE])
		l.append([stroke(foot, foot + Vector2(.075, .012), .034), SHADE])
	for q in [[1, 1], [2, 0]]: # where it has been
		if on > q[0]:
			l.append([oval(Vector2([-.38, -.2][q[0] - 1], FLOOR - .055), Vector2(.075, .022)), Color(SHADE, .5)])
	var late := maxf(0., u - 3. * STEP - .26)
	var nod := .16 * sin(on * PI + 1.) if walks else -.5 * exp(-late * 2.6) * sin(late * 8.) if late > 0. else .1
	for q in [[-.78, .27], [-.36, .36], [.04, .4], [.42, .35], [.82, .26]]:
		l.append([body * leaf(Vector2(-q[0] * .06, long * .93), q[0] + nod, q[1], .046), SHADE])
	l.append([body * root(long, .92), SHADE])
	return l
## Along a string to the knot in it, and once back.
static func pumpkin(u: float, n: int) -> Array:
	var r := .25 + .016 * (n - 1) # it too is the bigger for a long name
	var line := FLOOR + .1
	var stop := .42 - r
	var x := lerpf(-.56, stop, pow(clampf(u / HIT, 0., 1.), 1.7))
	var after := u - HIT
	var flat := 0.
	if after > 0.:
		flat = .2 * exp(-after * 9.) * cos(after * 16.)
		var k := clampf((after - .06) / .9, 0., 1.)
		x = stop - .34 * 4. * k * (1. - k) if k < .5 else stop - .34 + .1 * smoothstep(.5, 1., k)
	var a := -(x + .56) / r
	var l := [[stroke(Vector2(-.96, line - .012), Vector2(.96, line - .012), .009), SHADE], [oval(Vector2(.42, line + .012), Vector2(.05, .042)), SHADE]]
	var t := Transform2D(Vector2(1. - flat, 0), Vector2(0, 1. + flat), Vector2(x, line)) * Transform2D(a, Vector2(0, r))
	l.append([t * stroke(Vector2(0, r * .7), Vector2(r * .06, r * 1.22), r * .13), SHADE])
	l.append([t * stroke(Vector2(r * .06, r * 1.22), Vector2(r * .34, r * 1.36), r * .1), SHADE])
	for q in [-.62, -.32, 0., .32, .62]:
		l.append([t * oval(Vector2(q * r, 0), Vector2(r * .46, r * (.97 - absf(q) * .22)), 0., 20), SHADE])
	for q in [-.62, -.22, .22, .62]: # the light comes through between its ribs
		for i in 6:
			var e := func(v: float) -> Vector2: return Vector2(q * r * sqrt(1. - v * v), v * r * .8)
			l.append([t * stroke(e.call(-.9 + i * .3), e.call(-.6 + i * .3), .007), Color(WARM, .6)])
	return l

# ---- on a page, and on the line
static func draw(on: CanvasItem, l: Array, at: Vector2, s: float, wide := 1.) -> void:
	var t := Transform2D(Vector2(s * wide, 0), Vector2(0, -s), at)
	for q in l:
		on.draw_colored_polygon(t * q[0], q[1])
static func mesh(l: Array, s: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for i in l.size():
		var e: PackedVector2Array = l[i][0]
		var hue: Color = (l[i][1] as Color).srgb_to_linear()
		for k in Geometry2D.triangulate_polygon(e):
			v.append(Vector3(e[k].x * s, e[k].y * s, .0045 + i * .00004))
			c.append(hue)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	if v:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
