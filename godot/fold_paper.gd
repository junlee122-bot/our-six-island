class_name FoldPaper extends RefCounted
## A letter wrapped in one square of paper, its four corners folded to the middle and a string round it. The writer says which corner opens last; under it stands what they wanted to say.
## A star, a mitten or a boat is folded into it. In a few signs, "g2coral": the same on every screen, and on the string by the post office (moshi-server/src/shared.ts, paper).
## Everything is a list of [edge, colour] in a field 2 wide and 1.6 high, y up, as in long_name.gd.
const SHAPES := {s = "별", g = "장갑", b = "작은 배"}
const CORNERS := ["위", "오른쪽", "아래", "왼쪽"]
const SNOW := 6
const TINT := {s = Color("#efc25a"), g = Color("#cf7480"), b = Color("#6f9fb5")}
const OUT := Color("#d6ae80")
const IN := Color("#fff8ea")
const CORD := Color("#c9543f")
const A := .4 # half of what is wrapped; opened it is twice as wide from tip to tip
## What each can say, if you would rather not write yourself.
const LINES := {
	s = ["제일 작은 별은 네 쪽에 뒀어.", "밤이 길어졌으니까, 하나 더 넣었어.", "올해도 네 덕에 자주 웃었어."],
	g = ["추운 쪽 손부터 넣어.", "한 짝은 네 거, 한 짝은 내 거.", "손 시리면 우리 집으로 와."],
	b = ["돌아오는 길에도 네 자리는 비워 둘게.", "천천히 가도 다 같은 바다야.", "내년에도 같은 배 타자."]}

static func parse(v) -> Dictionary:
	if not v is String or v.length() < 2 or not SHAPES.has(v[0]) or not v[1] in "0123":
		return {}
	var k: String = v.substr(2)
	return {shape = v[0], corner = int(v[1]), mark = k} if marks(k) else {}
static func marks(k: String) -> bool:
	return k == "" or k in ["c", "p"] or LongName.INKS.has(k) or Wing.fits(k) or k.length() == 2 and k[0] == "f" and k[1] in "012345"
static func write(o: Dictionary) -> String:
	return "%s%d%s" % [o.shape, o.corner, o.mark]

# ---- one's own mark: petals of the spring, a ring of the summer's sea, a stamp of the harvest, a snowflake
static func mark(k: String, c: Vector2, s: float, u := 1.) -> Array:
	if k == "":
		return []
	if k in ["c", "p"]:
		return LongName.front(k).slice(0, -9).map(func(e): return [Transform2D(Vector2(s, 0), Vector2(0, s), c + Vector2(0, s * .12)) * e[0], Color(e[1], u)])
	if k[0] == "f" and k.length() == 2:
		return snow(int(k[1]), c, s, Color(Color("#5f93b3"), u))
	return LongName.corner(k, c, s, u)
static func snow(k: int, c: Vector2, s: float, col: Color) -> Array:
	var l := []
	for i in 6:
		var way := Vector2(0, 1).rotated(i * PI / 3.)
		var side := way.orthogonal()
		l.append([LongName.stroke(c + way * s * .1, c + way * s * .95, s * .06), col])
		var at: Array = [[.55], [.4, .7], [.68], [.35, .55, .75], [.5], [.62]][k]
		for u in at:
			var long: float = s * [.3, .22, .36, .16, .28, .2][k] * (1.25 - u * .5)
			for q in [-1., 1.]:
				l.append([LongName.stroke(c + way * s * u, c + way * (s * u + long * .8) + side * q * long * .75, s * .045), col])
		if k in [2, 4]:
			l.append([LongName.oval(c + way * s * .95, Vector2.ONE * s * .1, 0., 10), col])
		if k in [1, 5]:
			l.append([LongName.stroke(c + way.rotated(PI / 6.) * s * .22, c + way.rotated(PI / 6.) * s * .4, s * .05), col])
	l.append([LongName.oval(c, Vector2.ONE * s * [.16, .12, .14, .18, .2, .13][k], 0., 12), col])
	return l

# ---- what is folded into it; the last of it (u) comes when the last corner opens: a tip, a thumb, a sail
static func shape(k: String, u := 1., c := Vector2.ZERO, s := .32) -> Array:
	var t := Transform2D(Vector2(s, 0), Vector2(0, s), c)
	var col: Color = TINT[k]
	var dark := col.darkened(.16)
	var light := col.lightened(.28)
	var l := []
	match k:
		"s":
			for i in 5:
				var a := i * TAU / 5.
				var tip := Vector2(0, lerpf(.42, 1., u) if i == 0 else 1.).rotated(-a)
				for q in [-1., 1.]:
					l.append([t * PackedVector2Array([Vector2.ZERO, tip, Vector2(0, .42).rotated(-a + q * PI / 5.)]), light if q < 0. else col])
				l.append([t * LongName.stroke(Vector2.ZERO, tip * .96, .012), Color(dark, .7)])
			if u > 0. and u < 1.: # a thin light along the crease
				l.append([t * LongName.stroke(Vector2(0, .2), Vector2(0, lerpf(.42, 1., u)), .03), Color(1, 1, .9, .9 * (1. - u))])
		"g":
			l.append([t * _soft([Vector2(-.42, -.45), Vector2(.42, -.45), Vector2(.5, .35), Vector2(.36, .82), Vector2(0, .98), Vector2(-.36, .82), Vector2(-.5, .35)]), col])
			if u > .02:
				var way := Vector2(.52, .42) * u
				l.append([t * LongName.stroke(Vector2(.34, -.02), Vector2(.34, -.02) + way, .17), col])
				l.append([t * LongName.stroke(Vector2(.42, .02), Vector2(.38, .02) + way * .8, .03), Color(light, u)])
			l.append([t * PackedVector2Array([Vector2(-.5, -.92), Vector2(.5, -.92), Vector2(.46, -.42), Vector2(-.46, -.42)]), light])
			for i in 6: # the last knot becomes the pattern of the cuff
				l.append([t * LongName.stroke(Vector2(-.4 + i * .16, -.82), Vector2(-.4 + i * .16, -.52), .022), dark])
			if u > .5:
				l.append_array(snow(0, t * Vector2(-.06, .3), s * .24 * smoothstep(.5, 1., u), Color(1, 1, 1, .9)))
		"b":
			l.append([t * PackedVector2Array([Vector2(-1., -.22), Vector2(1., -.22), Vector2(.62, -.8), Vector2(-.62, -.8)]), col])
			l.append([t * PackedVector2Array([Vector2(-1., -.22), Vector2(0., -.22), Vector2(-.3, -.8), Vector2(-.62, -.8)]), light])
			var h := lerpf(-.2, .92, u) # the sail lay pressed flat and stands up
			if u > .02:
				l.append([t * PackedVector2Array([Vector2(-.06, -.2), Vector2(-.06, h), Vector2(-.72, -.2)]), Color("#fffdf6").lerp(light, .25)])
				l.append([t * PackedVector2Array([Vector2(.06, -.2), Vector2(.06, lerpf(-.2, .7, u)), Vector2(.6, -.2)]), light])
			l.append([t * LongName.stroke(Vector2(0, -.2), Vector2(0, maxf(h, -.16) + .04), .028), dark])
	return l
static func _soft(p: Array) -> PackedVector2Array: # the same outline with its points rounded off
	var o := PackedVector2Array()
	for i in p.size():
		var a: Vector2 = (p[i - 1] + p[i]) / 2.
		var b: Vector2 = (p[i] + p[(i + 1) % p.size()]) / 2.
		for j in 6:
			var u := j / 6.
			o.append(a.lerp(p[i], u).lerp(p[i].lerp(b, u), u))
	return o

# ---- opening it. The thumb pushes the corner; the string slips away from it; the paper takes a breath and opens; and last of all the corner that was kept
const PUSH := .3
const SLIP := .8
const LAST := 1.7
const OPEN := 2.3 # the kept corner lies open: now the words may be read
const LONG := 3.4
static func way(i: int) -> Vector2:
	return Vector2(0, 1).rotated(-i * PI / 2.)
## t < 0: it lies there wrapped.
static func at(o: Dictionary, t: float) -> Array:
	var l := []
	var breath := .015 * sin(clampf((t - SLIP) / .5, 0., 1.) * PI)
	var a := A * (1. + breath)
	var kept: int = o.corner
	l.append([PackedVector2Array([Vector2(-a, -a), Vector2(a, -a), Vector2(a, a), Vector2(-a, a)]), IN.darkened(.03)])
	var grown := smoothstep(OPEN - .15, OPEN + .45, t)
	if t > SLIP:
		l.append_array(shape(o.shape, grown, Vector2.ZERO, .3))
	var order := range(4).filter(func(i): return i != kept)
	order.push_front(kept) # it is drawn first of all when open, and lies on top while shut
	var turned := {}
	for i in 4:
		var n := (i - kept + 4) % 4
		turned[i] = smoothstep(0., 1., (t - SLIP - (n - 1) * .14) / .62) if n else smoothstep(0., 1., (t - LAST) / (OPEN - LAST))
	order.sort_custom(func(x, y): return turned[x] > turned[y] or turned[x] == turned[y] and (y == kept and x != kept))
	for i in order:
		var u: float = turned[i]
		var w := way(i)
		var s := w.orthogonal()
		var push := .05 * sin(clampf(t / PUSH, 0., 1.) * PI) if i == kept and t > 0. else 0.
		var tip: Vector2 = w * a * (1. - cos(u * PI) + push)
		var up := cos(u * PI) > 0.
		var edge := PackedVector2Array([w * a - s * a, w * a + s * a, tip])
		if absf(cos(u * PI)) < .04:
			continue
		var c := OUT if up else IN
		l.append([edge, c.darkened(.13 * sin(u * PI) + (.035 * (i % 2) if up else 0.))])
		var m := w * a * (1. - cos(u * PI) * .42)
		if o.mark and absf(cos(u * PI)) > .75:
			if up:
				l.append_array(mark(o.mark, m, .085, .85))
			elif i == kept:
				l.append_array(mark(o.mark, m, .1, smoothstep(.75, 1., -cos(u * PI))))
		l.append([LongName.stroke(w * a - s * a, w * a + s * a, .004), Color(OUT.darkened(.25), .5)])
	var gone := clampf((t - PUSH) / (SLIP - PUSH), 0., 1.)
	if gone < 1.: # away from the kept corner
		var off := -way(kept) * gone * gone * .5
		var col := Color(CORD, 1. - gone * gone)
		for w in [Vector2(1, 0), Vector2(0, 1)]:
			l.append([LongName.stroke(off - w * a, off + w * a, .012), col])
		for q in [-1., 1.]:
			var r := (1. - gone)
			for e in LongName.ring(off + Vector2(q * .075, .035), .055 * r + .008, .011, .72):
				l.append([e, col])
			l.append([LongName.stroke(off, off + Vector2(q * (.07 + .1 * gone), -.12), .01), col])
		l.append([LongName.oval(off, Vector2(.026, .022), 0., 12), Color(col.darkened(.12), col.a)])
	if o.shape == "b" and LongName.INKS.has(o.mark) and t > OPEN + .35: # last summer's sea answers a little late
		var v := t - OPEN - .35
		if v < 1.4:
			for e in LongName.ring(Vector2(0, -.24), .12 + v * .24, .012, .28):
				l.append([e, Color(LongName.INKS[o.mark], .85 * (1. - v / 1.4))])
	return l
