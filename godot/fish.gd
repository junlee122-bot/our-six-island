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
		top = "#c23f3d", side = "#ee8d78", low = "#fde7da", mark = "#4fb0e0", fin = "#e0604f", tail = [.2, .2, .62], back = [.24, .8, .13], under = [.62, .8, .09], stars = true}}
var kind := ""
var mat := ShaderMaterial.new()
var pace := 1.
static var skins := {}

static func pick(sea: bool) -> String:
	var l := KINDS.keys().filter(func(k): return KINDS[k].sea == sea)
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
	var im := Image.create(W, H, false, Image.FORMAT_RGB8)
	for y in H:
		var v := y / (H - 1.) # 0 belly .. 1 back
		for x in W:
			var c: Color
			if x >= 240:
				var r := (x - 240) / 79.
				c = fin.lerp(low, .35 * (1. - v)).darkened(.16 * pow(absf(sin(r * 34.)), 6.))
			else:
				var u := x / 239.
				c = low.lerp(side, smoothstep(.12, .42, v)).lerp(top, smoothstep(.6, .9, v))
				var gill := .2 + .035 * sin(v * PI)
				if u > gill: # scales: rows that overlap
					var sx := u * 30.
					var sy := v * 11.
					sx += .5 * (int(sy) % 2)
					var e := Vector2(fposmod(sx, 1.) - .15, (fposmod(sy, 1.) - .5) * .9).length()
					if not q.has("waves"):
						c = c.darkened(.16 * smoothstep(.5, .72, e) * smoothstep(.95, .8, u)).lightened(.1 * smoothstep(.4, .1, e))
				if q.has("waves") and v > .56:
					var s := sin(u * 62. + sin(v * 13.) * 1.7)
					c = c.lerp(mark, smoothstep(.1, .5, s) * smoothstep(.56, .64, v) * smoothstep(.12, .2, u))
				if q.has("stars") and v > .45 and u > .22 and u < .9:
					var g := Vector2(fposmod(u * 17. + .5 * (int(v * 10.) % 2), 1.) - .5, fposmod(v * 10., 1.) - .5)
					c = c.lerp(mark, smoothstep(.2, .1, g.length()) * .9)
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
			st.set_uv(Vector2(u * .745, 1. - (cos(a) * .5 + .5)))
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
	strip.call(func(t): return on.call(lerpf(b[0], b[1], t), 1.), func(t): return on.call(lerpf(b[0], b[1], t), 1.) + Vector3(0, b[2] * pow(sin(PI * clampf(.16 + t * .84, 0., 1.)), .6) * (1. + .08 * cos(t * 40.)), -.05 - .03 * t), 14)
	var d: Array = q.under
	strip.call(func(t): return on.call(lerpf(d[0], d[1], t), -1.), func(t): return on.call(lerpf(d[0], d[1], t), -1.) + Vector3(0, -d[2] * pow(sin(PI * clampf(.2 + t * .8, 0., 1.)), .7), -.05), 8)
	if q.has("finlets"):
		for g in 4:
			for up in [1., -1.]:
				var u: float = .68 + g * .06
				strip.call(func(t): return on.call(u + t * .025, up), func(t): return on.call(u + .03, up) + Vector3(0, .028 * up, -.02), 2)
	var tl: Array = q.tail
	strip.call(func(t): return Vector3(0, q.rows[-1][3] + (t - .5) * 2. * q.rows[-1][1], -.49), func(t): return Vector3(0, q.rows[-1][3] + (t - .5) * 2. * tl[1], -.5 - tl[0] * (1. - tl[2] * (1. - pow(absf(t - .5) * 2., 1.3)))), 16)
	for e in [-1., 1.]:
		var r := _row(q.rows, .26)
		var p0 := Vector3(e * r[1] * .92, r[2] - r[0] * .32, .24)
		strip.call(func(t): return p0 + Vector3(0, (t - .5) * .035, 0), func(t): return p0 + Vector3(e * .085, -.05 + (t - .5) * .1, -.12 - .03 * sin(PI * t)), 6)
		var r2 := _row(q.rows, .44)
		var p1 := Vector3(e * r2[1] * .45, r2[2] - r2[0] * .86, .06)
		strip.call(func(t): return p1 + Vector3(0, 0, (t - .5) * .04), func(t): return p1 + Vector3(e * .04, -.075, -.06 + (t - .5) * .07), 5)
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
	var er := _row(q.rows, .115)
	var es: float = .036 + er[0] * .09
	for e in [-1., 1.]:
		var p := Vector3(e * er[1] * .9, er[2] + er[0] * .3, .385)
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
