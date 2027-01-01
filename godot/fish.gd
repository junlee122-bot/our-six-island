class_name Fish extends Node3D
## Fish built from a profile: nose at +z, one unit long, then scaled. Every kind has its own outline, fins and markings.
## profile rows: [along 0 (nose) to 1 (tail), half height, half width, middle's height]
const KINDS := {
	minnow = {name = "피라미", sell = 90, sea = false, w = 70, cm = [6, 15], bite = 1.2, ways = "dart", hard = 12, size = .36, say = "여울에서 반짝 튀어 올랐어요.",
		rows = [[0., .012, .01, 0.], [.06, .062, .045, 0.], [.2, .115, .068, 0.], [.42, .135, .07, -.005], [.66, .095, .05, 0.], [.86, .045, .024, .004], [1., .034, .012, .004]],
		top = "#5f8f96", side = "#dfe9ea", low = "#fbfaf5", mark = "#e8957c", fin = "#e9b38f", tail = [.17, .13, .55], back = [.42, .6, .1], under = [.6, .78, .085]},
	crucian = {name = "붕어", sell = 150, sea = false, w = 60, cm = [10, 30], bite = 1.1, ways = "calm", hard = 15, size = .5, say = "느긋하게 올라와서 눈을 끔벅해요.",
		rows = [[0., .02, .02, -.01], [.05, .085, .062, 0.], [.16, .165, .098, .012], [.36, .225, .115, .02], [.6, .19, .088, .012], [.82, .085, .04, 0.], [1., .066, .016, 0.]],
		top = "#6d6a35", side = "#c3a24f", low = "#f0dca0", mark = "#7d6a30", fin = "#a98444", tail = [.2, .17, .28], back = [.3, .74, .12], under = [.64, .78, .1]},
	carp = {name = "잉어", sell = 450, sea = false, w = 24, cm = [30, 70], bite = .95, ways = "calm", hard = 30, size = .86, say = "묵직해요! 수염이 두 쌍이에요.",
		rows = [[0., .024, .026, -.025], [.05, .07, .06, -.015], [.15, .125, .092, 0.], [.36, .168, .108, .012], [.62, .135, .082, .006], [.84, .066, .038, 0.], [1., .054, .014, 0.]],
		top = "#5d4a2a", side = "#c98a3c", low = "#f3dba6", mark = "#6f4b20", fin = "#c4662f", tail = [.2, .16, .42], back = [.34, .76, .1], under = [.7, .82, .09], beard = true},
	mackerel = {name = "고등어", sell = 220, sea = true, w = 60, cm = [25, 45], bite = 1., ways = "dart", hard = 35, size = .66, say = "등에 파도 무늬가 새겨져 있어요.",
		rows = [[0., .008, .008, 0.], [.07, .056, .044, 0.], [.22, .102, .076, 0.], [.44, .118, .084, 0.], [.68, .078, .054, 0.], [.88, .026, .018, 0.], [1., .02, .01, 0.]],
		top = "#1f6b78", side = "#cfe0e4", low = "#fbfbf7", mark = "#123f52", fin = "#5e8790", tail = [.17, .17, .82], back = [.3, .44, .085], under = [.62, .74, .05], waves = true, finlets = true},
	seabream = {name = "참돔", sell = 2300, sea = true, w = 9, cm = [30, 90], bite = .75, ways = "mixed", hard = 55, size = .84, say = "파란 별이 박힌 붉은 몸이에요!",
		rows = [[0., .03, .024, -.05], [.05, .1, .062, -.03], [.15, .19, .1, .01], [.34, .235, .112, .02], [.6, .175, .08, .01], [.84, .068, .034, 0.], [1., .05, .014, 0.]],
		top = "#c23f3d", side = "#ee8d78", low = "#fde7da", mark = "#4fb0e0", fin = "#e0604f", tail = [.2, .2, .62], back = [.24, .8, .13], under = [.62, .8, .09], stars = true},
	# From here on a kind also says which water it lives in, in which months (none: all year) and at which hours (none: always). It can only be met where all three hold.
	catfish = {name = "메기", sell = 700, sea = false, water = "river", months = [5, 6, 7, 8, 9, 10], times = ["night", "dawn"], w = 12, cm = [24, 75], bite = .95, ways = "sink", hard = 33, size = .88, say = "수염이 먼저 인사해요. 밤에만 나와요.",
		rows = [[0., .003, .008, -.014], [.012, .024, .06, -.012], [.05, .05, .1, -.008], [.14, .084, .122, 0.], [.27, .1, .1, .006], [.45, .088, .062, .004], [.68, .066, .036, 0.], [.88, .04, .02, 0.], [1., .032, .012, 0.]],
		top = "#3d4136", side = "#74765a", low = "#e6dfc2", mark = "#2f332b", fin = "#5b5f49", tail = [.11, .085, -.5], back = [.27, .345, .1], under = [.5, .95, .062], smooth = true, mottle = .5, eye = [.1, .62, .62],
		whisk = [[.055, .1, .1, .36], [.075, -.5, .05, .15]]},
	goldfish = {name = "금붕어", sell = 1200, sea = false, water = "lake", w = 8, cm = [5, 18], bite = 1., ways = "calm", hard = 34, size = .42, pot = false, say = "꼬리가 물속에서 한 박자 늦게 따라와요.",
		rows = [[0., .004, .005, -.006], [.014, .045, .04, -.005], [.05, .1, .082, 0.], [.15, .175, .128, .006], [.34, .225, .15, .004], [.58, .185, .11, 0.], [.82, .078, .044, .012], [1., .05, .022, .02]],
		top = "#e2541f", side = "#f78a35", low = "#fff0d2", mark = "#fff6e6", fin = "#ffab5e", tail = [.44, .27, .5], back = [.24, .74, .2], under = [.68, .8, .13], veil = true, patch = true, eye = [.1, .28, 1.3], fan = 1.35},
	sculpin = {name = "둑중개", sell = 480, sea = false, water = "hill", w = 17, cm = [6, 18], bite = 1.1, ways = "sink", hard = 22, size = .39, pot = false, say = "돌인 줄 알았는데 눈을 떴어요.",
		rows = [[0., .003, .008, -.022], [.012, .036, .07, -.02], [.05, .08, .125, -.01], [.15, .125, .168, 0.], [.3, .125, .135, .004], [.5, .09, .08, 0.], [.78, .05, .036, 0.], [1., .042, .016, 0.]],
		top = "#5a5140", side = "#95835c", low = "#ece2c6", mark = "#3b3429", fin = "#b9a273", tail = [.16, .09, -.3], back = [.3, .48, .1], back2 = [.52, .88, .1], under = [.56, .88, .07], smooth = true, mottle = .85, eye = [.14, .74, 1.15], fan = 2., spine = true},
	salmon = {name = "연어", sell = 1400, sea = false, water = "mouth", months = [9, 10, 11], w = 7, cm = [47, 94], bite = .9, ways = "mixed", hard = 44, size = .94, say = "먼 바다에서 이 강으로 돌아왔어요.",
		rows = [[0., .01, .012, .004], [.04, .042, .034, 0.], [.13, .088, .064, 0.], [.3, .128, .082, .01], [.52, .122, .076, .006], [.76, .072, .046, 0.], [.9, .046, .026, 0.], [1., .046, .014, 0.]],
		top = "#566b62", side = "#d98a86", low = "#f6e6dc", mark = "#2e3a3a", fin = "#8c7f78", tail = [.17, .17, .3], back = [.43, .56, .09], back2 = [.79, .825, .035], under = [.68, .79, .07], spots = true, kype = true, eye = [.095, .3, .8]},
	olive_flounder = {name = "광어", sell = 850, sea = true, water = "coast", w = 11, cm = [26, 78], bite = .95, ways = "sink", hard = 36, size = .78, say = "두 눈이 한쪽에 모여 있어요.",
		rows = [[0., .004, .003, 0.], [.014, .036, .015, 0.], [.06, .085, .028, 0.], [.18, .17, .04, 0.], [.4, .228, .046, 0.], [.64, .175, .038, 0.], [.86, .065, .022, 0.], [1., .05, .01, 0.]],
		top = "#8a7448", side = "#a68d5b", low = "#f7f2e6", mark = "#54472e", fin = "#a3895a", tail = [.15, .13, -.28], back = [.1, .93, .062], under = [.24, .93, .062], flat = true, mottle = .8}}
## Where they are met, as it is called on the page; and what is worth seeing when one swims by.
const WATERS := {river = "강", hill = "산 위 물", lake = "호수와 연못", mouth = "강 하구", coast = "바다"}
const SEE := {
	minnow = "물살을 비스듬히 가르며 옆줄이 한 번 번쩍인다.",
	crucian = "물풀 앞에서 기다리다 입을 오물거리며 떠오른다.",
	carp = "두 쌍의 수염으로 둥근 자갈을 훑고 큰 원을 그린다.",
	mackerel = "길게 내달리다 몸을 틀면 등 위의 파도 무늬가 보인다.",
	seabream = "잠깐 멈춘 뒤 붉은 등에 박힌 푸른 점을 보이며 솟는다.",
	catfish = "수염 끝이 바닥에 닿을 때 얕은 모래 구름이 인다.",
	goldfish = "방향을 바꾼 뒤에도 얇은 꼬리 끝은 한 박자 더 흐른다.",
	sculpin = "돌에 붙은 듯 가만히 있다가 한 칸 옆으로 옮긴다.",
	salmon = "아래에서 올라온 긴 그림자가 물살을 거슬러 오른다.",
	olive_flounder = "납작한 몸 가장자리를 잔물결처럼 움직이며 떠오른다."}
var kind := ""
var mat := ShaderMaterial.new()
var pace := 1.
static var skins := {}

## Whether any cook would put it in a pot.
static func cooks(k: String) -> bool:
	return KINDS.has(k) and KINDS[k].get("pot", true)
## Whether the museum has a stand for it. The newer kinds have none yet.
static func stands(k: String) -> bool:
	return KINDS.has(k) and not KINDS[k].has("water")
## Whether it can be met now, in this month and at this hour.
static func out(k: String, month: int, hour: String) -> bool:
	var q: Dictionary = KINDS[k]
	return (not q.has("months") or month in q.months) and (not q.has("times") or hour in q.times)
## Who is in this water now: the five that are always there, by its height, and those of the place.
static func here(sea: bool, water := "", month := 0, hour := "") -> Array:
	return KINDS.keys().filter(func(k): return KINDS[k].sea == sea if not KINDS[k].has("water") else KINDS[k].water == water and out(k, month, hour))
static func pick(sea: bool, water := "", month := 0, hour := "") -> String:
	var l := here(sea, water, month, hour)
	var n: float = l.reduce(func(s, k): return s + KINDS[k].w, 0.)
	var r := randf() * n
	for k in l:
		r -= KINDS[k].w
		if r <= 0.:
			return k
	return l[0]

static func _row(rows: Array, u: float) -> Array:
	for i in rows.size() - 1:
		if u <= rows[i + 1][0]:
			var a: Array = rows[maxi(0, i - 1)]
			var b: Array = rows[i]
			var c: Array = rows[i + 1]
			var d: Array = rows[mini(rows.size() - 1, i + 2)]
			var t: float = (u - b[0]) / (c[0] - b[0])
			return [cubic_interpolate(b[1], c[1], a[1], d[1], t), cubic_interpolate(b[2], c[2], a[2], d[2], t), cubic_interpolate(b[3], c[3], a[3], d[3], t)]
	return [rows[-1][1], rows[-1][2], rows[-1][3]]

## The skin: left 3/4 of the picture is the body, nose to tail, belly to back; the last quarter is fin.
static func _skin(k: String) -> ImageTexture:
	if skins.has(k):
		return skins[k]
	var q: Dictionary = KINDS[k]
	var top := Color(q.top)
	var side := Color(q.side)
	var low := Color(q.low)
	var mark := Color(q.mark)
	var fin := Color(q.fin)
	var W := 320
	var H := 112
	var rough := FastNoiseLite.new()
	rough.seed = 3
	rough.frequency = .035
	var im := Image.create(W, H, false, Image.FORMAT_RGB8)
	for y in H:
		var v := y / (H - 1.) # 0 belly .. 1 back
		for x in W:
			var c: Color
			if x >= 240:
				var r := (x - 240) / 79.
				c = fin.lerp(low, .35 * (1. - v)).darkened(.16 * pow(absf(sin(r * 34.)), 6.))
			elif q.has("flat"): # once round the body: the side that looks up, then the one that lies on the sand
				var u := x / 239.
				var lit := smoothstep(.0, .03, v) * smoothstep(.53, .5, v)
				var n := rough.get_noise_2d(x * 1.3, absf(v - .25) * 300.) * .5 + .5
				c = side.lerp(top, smoothstep(.35, .6, n)).lerp(mark, q.mottle * smoothstep(.6, .72, rough.get_noise_2d(x * 2.6 + 90., absf(v - .25) * 560.) * .5 + .5))
				var g := Vector2(fposmod(u * 9., 1.) - .5, fposmod(v * 16., 1.) - .5)
				c = c.lerp(low, .3 * float(int(floorf(u * 9.) * 3. + floorf(v * 16.) * 5.) % 7 < 2) * smoothstep(.2, .08, g.length()) * smoothstep(.15, .3, u))
				c = low.lerp(c, lit)
				if absf(u - .2 - .03 * sin(v * TAU * 2.)) < .007:
					c = c.darkened(.22 * lit + .06)
			else:
				var u := x / 239.
				c = low.lerp(side, smoothstep(.12, .42, v)).lerp(top, smoothstep(.6, .9, v))
				var gill := .2 + .035 * sin(v * PI)
				if u > gill: # scales: rows that overlap
					var sx := u * 30.
					var sy := v * 11.
					sx += .5 * (int(sy) % 2)
					var e := Vector2(fposmod(sx, 1.) - .15, (fposmod(sy, 1.) - .5) * .9).length()
					if not q.has("waves") and not q.has("smooth"):
						c = c.darkened(.16 * smoothstep(.5, .72, e) * smoothstep(.95, .8, u)).lightened(.1 * smoothstep(.4, .1, e))
				if q.has("waves") and v > .56:
					var s := sin(u * 62. + sin(v * 13.) * 1.7)
					c = c.lerp(mark, smoothstep(.1, .5, s) * smoothstep(.56, .64, v) * smoothstep(.12, .2, u))
				if q.has("stars") and v > .45 and u > .22 and u < .9:
					var g := Vector2(fposmod(u * 17. + .5 * (int(v * 10.) % 2), 1.) - .5, fposmod(v * 10., 1.) - .5)
					c = c.lerp(mark, smoothstep(.2, .1, g.length()) * .9)
				if q.has("mottle"):
					c = c.lerp(mark, q.mottle * smoothstep(.54, .68, rough.get_noise_2d(x * 1.6, y * 2.2) * .5 + .5) * smoothstep(.2, .5, v))
				if q.has("patch"): # where the gold has not reached
					c = c.lerp(mark, .9 * smoothstep(.6, .66, rough.get_noise_2d(x * .8 + 40., y * 1.1) * .5 + .5) * smoothstep(.24, .34, u))
				if q.has("spots") and v > .52 and u > .14:
					var at := Vector2(u * 26., v * 11.)
					var g := at - at.floor() - Vector2(.5 + .22 * sin(floorf(at.x) * 7.3 + floorf(at.y) * 3.1), .5 + .22 * cos(floorf(at.x) * 2.7 + floorf(at.y) * 9.1))
					c = c.lerp(mark, .85 * smoothstep(.2, .11, g.length()) * smoothstep(.52, .7, v))
				if k == "minnow":
					c = c.lerp(mark, .55 * smoothstep(.12, .03, absf(v - .46)) * smoothstep(.25, .4, u) * smoothstep(.95, .7, u))
				if absf(u - gill) < .008:
					c = c.darkened(.3)
				if u < .17 and absf(v - .3 - u * .5) < .025 and u < .09: # mouth
					c = c.darkened(.45)
			im.set_pixel(x, H - 1 - y, c)
	im.generate_mipmaps()
	skins[k] = ImageTexture.create_from_image(im)
	return skins[k]

static func make(k: String) -> Fish:
	var f := Fish.new()
	f.kind = k
	var q: Dictionary = KINDS[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 40
	var M := 24
	for i in N + 1:
		var u := i / float(N)
		var r := _row(q.rows, u)
		for j in M + 1:
			var a := j / float(M) * TAU
			var s := sin(a)
			st.set_smooth_group(0)
			st.set_uv(Vector2(u * .745, 1. - (cos(a) * .5 + .5) if not q.has("flat") else 1. - j / float(M)))
			st.add_vertex(Vector3(s * r[1] * (1. - .12 * cos(a)), r[2] + cos(a) * r[0], .5 - u))
	for i in N:
		for j in M:
			var o := i * (M + 1) + j
			for e in [o, o + 1, o + M + 1, o + 1, o + M + 2, o + M + 1]:
				st.add_index(e)
	var made := [(N + 1) * (M + 1)] # a list, so the strips below can count on
	# A fin: a strip between a root on the body and an edge, bent a little so light finds it.
	var strip := func(root: Callable, edge: Callable, seg: int) -> void:
		for i in seg + 1:
			var t := i / float(seg)
			for w in [0., .5, 1.]:
				var p: Vector3 = (root.call(t) as Vector3).lerp(edge.call(t), w)
				p.x += .006 * sin(w * PI)
				st.set_uv(Vector2(.76 + .23 * t, 1. - (.25 + .7 * w)))
				st.add_vertex(p)
		for i in seg:
			for w in 2:
				var o: int = made[0] + i * 3 + w
				for e in [o, o + 1, o + 3, o + 1, o + 4, o + 3]:
					st.add_index(e)
		made[0] += (seg + 1) * 3
	var on := func(u: float, up: float) -> Vector3:
		var r := _row(q.rows, u)
		return Vector3(0, r[2] + r[0] * up * .9, .5 - u)
	var b: Array = q.back
	var spiky: float = .3 if q.has("spine") else .08
	for o in [b, q.get("back2", [])]:
		if o:
			strip.call(func(t): return on.call(lerpf(o[0], o[1], t), 1.), func(t): return on.call(lerpf(o[0], o[1], t), 1.) + Vector3(0, o[2] * pow(sin(PI * clampf(.16 + t * .84, 0., 1.)), .6) * (1. + spiky * cos(t * 40.)), minf(-.05, -.4 * o[2]) - .03 * t), 14 if spiky < .1 else 28)
	var d: Array = q.under
	strip.call(func(t): return on.call(lerpf(d[0], d[1], t), -1.), func(t): return on.call(lerpf(d[0], d[1], t), -1.) + Vector3(0, -d[2] * pow(sin(PI * clampf(.2 + t * .8, 0., 1.)), .7), -.05), 8 if not q.has("flat") else 20)
	if q.has("finlets"):
		for g in 4:
			for up in [1., -1.]:
				var u: float = .68 + g * .06
				strip.call(func(t): return on.call(u + t * .025, up), func(t): return on.call(u + .03, up) + Vector3(0, .028 * up, -.02), 2)
	var tl: Array = q.tail
	for side in [-1., 1.] if q.has("veil") else [0.]: # one tail, or two that float apart
		strip.call(func(t): return Vector3(0, q.rows[-1][3] + (t - .5) * 2. * q.rows[-1][1], -.49), func(t): return Vector3(0, q.rows[-1][3] + (t - .5) * 2. * tl[1], -.5 - tl[0] * (1. - tl[2] * (1. - pow(absf(t - .5) * 2., 1.3)))) + side * Vector3(.05 + .11 * (1. - t), 0, 0) - absf(side) * Vector3(0, .05 + .03 * sin(t * 9.), 0), 16)
	var wide: float = q.get("fan", 1.)
	for e in [-1., 1.]:
		var r := _row(q.rows, .26)
		var p0 := Vector3(e * r[1] * .92, r[2] - r[0] * .32, .24)
		strip.call(func(t): return p0 + Vector3(0, (t - .5) * .035 * wide, 0), func(t): return p0 + Vector3(e * .085 * wide, -.05 + (t - .5) * .1 * wide, (-.12 - .03 * sin(PI * t)) * minf(wide, 1.3)), 6 if wide < 1.5 else 14)
		var r2 := _row(q.rows, .44)
		var p1 := Vector3(e * r2[1] * .45, r2[2] - r2[0] * .86, .06)
		strip.call(func(t): return p1 + Vector3(0, 0, (t - .5) * .04), func(t): return p1 + Vector3(e * .04, -.075, -.06 + (t - .5) * .07), 5)
	var tube := func(l: Array, thick: float) -> void: # a thing as thin as a whisker, through these places
		for i in l.size():
			for j in 6:
				var along: Vector3 = ((l[mini(i + 1, l.size() - 1)] as Vector3) - l[maxi(i - 1, 0)]).normalized()
				var x := along.cross(Vector3.UP).normalized()
				st.set_uv(Vector2(.05, 1. - .85))
				st.add_vertex(l[i] + (x * cos(j * TAU / 5.) + x.cross(along) * sin(j * TAU / 5.)) * thick * (1. - .8 * i / (l.size() - 1.)))
		for i in l.size() - 1:
			for j in 5:
				var o: int = made[0] + i * 6 + j
				for e in [o, o + 1, o + 6, o + 1, o + 7, o + 6]:
					st.add_index(e)
		made[0] += l.size() * 6
	for g in q.get("whisk", []): # [along, how high on the head, how far out, how long]
		var r := _row(q.rows, g[0])
		for e in [-1., 1.]:
			var p0 := Vector3(e * r[1] * .86, r[2] + r[0] * g[1], .5 - g[0])
			tube.call(range(9).map(func(i): return p0 + Vector3(e * g[2] * sin(i / 8. * 2.), -.05 * sin(i / 8. * PI) - .03 * i / 8., -g[3] * pow(i / 8., 1.25))), .0085)
	if q.has("kype"): # the lower jaw of one that is on its way home
		tube.call([Vector3(0, -.022, .44), Vector3(0, -.03, .49), Vector3(0, -.012, .512), Vector3(0, .008, .513)], .013)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	f.mat.shader = preload("res://shaders/fish.gdshader")
	f.mat.set_shader_parameter("skin", _skin(k))
	m.material_override = f.mat
	m.name = "body"
	f.add_child(m)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("#1c2026")
	ink.roughness = .15
	var ball := func(p: Vector3, s: Vector3, col: Material) -> void:
		var i := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.
		sp.height = 2.
		sp.radial_segments = 18
		sp.rings = 9
		i.mesh = sp
		i.scale = s
		i.position = p
		i.material_override = col
		f.add_child(i)
	var ring := StandardMaterial3D.new()
	ring.albedo_color = Color("#f6d98a") if not q.sea else Color("#f7f2df")
	ring.roughness = .3
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color.WHITE
	var ey: Array = q.get("eye", [.115, .3, 1.])
	var er := _row(q.rows, ey[0])
	var es: float = (.036 + er[0] * .09) * ey[2]
	if q.has("flat"):
		es *= .74
	for e in [-1., 1.]:
		var p := Vector3(e * er[1] * (.9 if ey[1] < .4 else .97 * sqrt(1. - ey[1] * ey[1])), er[2] + er[0] * ey[1], .5 - ey[0])
		if q.has("flat"): # both look up
			p = Vector3(er[1] * .9, .045 if e > 0 else -.035, .4 if e > 0 else .385)
			e = 1.
		ball.call(p, Vector3(es * .42, es, es), ring)
		ball.call(p + Vector3(e * es * .2, 0, .002), Vector3(es * .36, es * .72, es * .72), ink)
		ball.call(p + Vector3(e * es * .52, es * .28, es * .22), Vector3(es * .1, es * .2, es * .2), shine)
		if q.has("beard"):
			for g in 2:
				var wh := MeshInstance3D.new()
				var cy := CylinderMesh.new()
				cy.top_radius = .006
				cy.bottom_radius = .002
				cy.height = .06 + .03 * g
				wh.mesh = cy
				wh.position = Vector3(e * (.03 + .012 * g), -.055 - .012 * g, .47 - .03 * g)
				wh.rotation = Vector3(.5, 0, e * .6)
				wh.material_override = m.material_override.duplicate()
				(wh.material_override as ShaderMaterial).set_shader_parameter("swing", 0.)
				f.add_child(wh)
	f.scale = Vector3.ONE * q.size
	return f

func swim(dt: float, how: float, fast := 1.) -> void:
	pace += dt * fast
	mat.set_shader_parameter("phase", pace)
	mat.set_shader_parameter("swing", how)
