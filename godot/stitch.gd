class_name Stitch extends RefCounted
## What you have found in your field, sewn by 그웬 on what you wear: by the breast pocket or at the cuff (design paper 46). One on each garment, free, to change or take off any day.
## It is cut out of the garment itself — the same cloth, the same bones, a hair above it — so that it bends and hangs as the garment does.
##   mine().trim: {garment: "carrot:chest"}. What the others see is the same word, under `sew`.
const PLACE := {chest = "가슴 주머니", hem = "소매 끝"}
const SIZE := {chest = .078, hem = .066}
const EDGE := "#f6eedb"
## Each in thread: a light run underneath, so that it reads on dark cloth and on pale, then the strokes one beside the other.
const THREAD := {
	carrot = [["M50 66 C41 52 27 46 20 24", "#5f8b4c", 7], ["M50 66 C59 52 73 46 80 24", "#7ba25d", 7], ["M34 48 L24 50 M29 40 L18 40 M25 32 L16 29 M39 55 L30 60", "#5f8b4c", 4.5], ["M66 48 L76 50 M71 40 L82 40 M75 32 L84 29 M61 55 L70 60", "#7ba25d", 4.5], ["M50 64 L42 88 M50 64 L58 88 M50 66 L50 76", "#d9793d", 8]],
	strawberry = [["M50 22 C50 30 44 34 44 40 A6 7 0 0 0 56 40 C56 34 50 30 50 22", "#8fb6c9", 5], ["M26 48 C26 55 21 58 21 64 A5 6 0 0 0 31 64 C31 58 26 55 26 48", "#c9a24e", 4.5], ["M74 48 C74 55 69 58 69 64 A5 6 0 0 0 79 64 C79 58 74 55 74 48", "#c9a24e", 4.5], ["M50 64 C50 71 45 74 45 80 A5 6 0 0 0 55 80 C55 74 50 71 50 64", "#8fb6c9", 4.5]],
	radish = [["M24 42 C34 26 66 26 76 42", "#6f9a58", 9], ["M28 52 C38 40 62 40 72 52", "#94b878", 7], ["M34 62 C42 54 58 54 66 62 M42 72 L58 72", "#e8e2cc", 6]],
	pumpkin = [["M50 26 C34 26 24 38 24 54 C24 70 34 80 50 80 C66 80 76 70 76 54 C76 38 66 26 50 26", "#d08a3c", 5.5], ["M50 27 C42 40 42 66 50 79 M50 27 C58 40 58 66 50 79 M37 31 C30 44 30 62 37 75 M63 31 C70 44 70 62 63 75", "#dda253", 4.5], ["M50 26 C50 20 54 17 59 17", "#6f8f55", 5.5]],
	pea = [["M16 42 C26 76 74 76 84 42 C70 52 30 52 16 42", "#6f9a58", 5.5], ["M31 53 h.1 M41 57 h.1 M50 58 h.1 M59 57 h.1 M69 53 h.1", "#a9c97c", 9], ["M84 42 C88 36 86 30 80 29", "#6f9a58", 4.5]],
	tomato = [["M50 24 L56 42 L75 40 L61 53 L70 71 L50 61 L30 71 L39 53 L25 40 L44 42 Z", "#6f9a58", 5.5], ["M50 52 h.1", "#d9a63c", 13]],
	sweetpotato = [["M20 30 C36 38 62 34 80 44 M24 50 C42 58 60 50 78 62 M34 68 C48 74 58 70 70 78", "#7d5a86", 4.5], ["M44 36 C44 42 40 45 37 47 M62 40 C64 46 62 50 60 53 M50 55 C50 61 46 65 43 68", "#a583ab", 3.5]],
	cabbage = [["M22 30 L50 76 L78 30", "#8fae6c", 6], ["M30 28 L50 62 L70 28", "#c3cf86", 5.5], ["M39 27 L50 47 L61 27", "#e3cf7c", 5.5]]}
static var kept := {}
static var cuts := {}

## Of what is written on a page, or sent by a friend: only what can be sewn.
static func ok(v) -> bool:
	return v is String and (v == "" or v.count(":") == 1 and THREAD.has(v.get_slice(":", 0)) and PLACE.has(v.get_slice(":", 1)))
static func on(page: Dictionary, top: String) -> String:
	return page.get("trim", {}).get(top, "")
static func clean(o) -> Dictionary:
	var c := {}
	if o is Dictionary:
		for k in o:
			if str(k).length() < 25 and ok(o[k]) and o[k] != "":
				c[str(k)] = o[k]
	return c

static func picture(k: String) -> ImageTexture:
	if not kept.has(k):
		var s := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'><g fill='none' stroke-linecap='round' stroke-linejoin='round'>"
		for q in THREAD[k]:
			s += "<path d='%s' stroke='%s' stroke-width='%s'/>" % [q[0], EDGE, q[2] + 4.5]
		for q in THREAD[k]:
			s += "<path d='%s' stroke='%s' stroke-width='%s'/>" % [q[0], q[1], q[2]]
			s += "<path d='%s' stroke='%s' stroke-width='%s' stroke-dasharray='1.1 2.1' stroke-linecap='butt' opacity='.55'/>" % [q[0], "#" + Color(q[1]).darkened(.3).to_html(false), q[2]]
		var i := Image.new()
		i.load_svg_from_string(s + "</g></svg>", 2.56)
		i.fix_alpha_edges()
		i.generate_mipmaps()
		kept[k] = ImageTexture.create_from_image(i)
	return kept[k]

## The piece of the garment that is sewn on, or nothing where there is no cloth for it: a top without sleeves has no cuff.
static func cut(m: ArrayMesh, place: String, hang: Array) -> Array:
	var id := "%s %s" % [m.get_rid().get_id(), place]
	if cuts.has(id):
		return cuts[id]
	var at := Vector3(.072, .688, 0.)
	var n := Vector3(0, 0, 1)
	var up := Vector3(0, 1, 0)
	var all := range(m.get_surface_count()).map(func(i): return m.surface_get_arrays(i))
	if place == "hem":
		var from := Vector3(.148, .748, -.005) # from the shoulder to the hand, as the arm is drawn
		var d := (Vector3(.325, .575, .01) - from).normalized()
		var along := PackedFloat32Array()
		for a in all:
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var step: int = a[Mesh.ARRAY_BONES].size() / v.size()
			for i in range(0, v.size(), 2):
				if a[Mesh.ARRAY_BONES][i * step] in [7, 9, 11] and ((v[i] - from) - d * (v[i] - from).dot(d)).length() < .11:
					along.append((v[i] - from).dot(d))
		along.sort()
		if along.size() < 40 or along[int(along.size() * .97)] < .075:
			cuts[id] = []
			return []
		up = -d
		n = (Vector3(0, 0, 1) + Vector3(d.y, -d.x, 0) * -.35).normalized()
		n = (n - up * n.dot(up)).normalized()
		at = from + d * (along[int(along.size() * .97)] - SIZE.hem * .62)
	else: # as near the breast pocket as it lies flat: below a collar, if there is one
		var least := 99
		for y in [.688, .676, .664, .652, .64]:
			var steps := 0
			var high := {}
			for a in all:
				for p in a[Mesh.ARRAY_VERTEX]:
					if p.z > 0. and absf(p.x - at.x) < .042 and absf(p.y - y) < .042:
						var c := Vector2i(floori((p.x - at.x) / .0105), floori((p.y - y) / .0105))
						high[c] = maxf(high.get(c, 0.), p.z)
			for c in high:
				for d in [Vector2i(1, 0), Vector2i(0, 1)]:
					if high.has(c + d) and absf(high[c + d] - high[c]) > .0085:
						steps += 1
			if steps < least:
				least = steps
				at.y = y
	var side := up.cross(n)
	var s: float = SIZE[place]
	# How far out the cloth comes in each small square: what lies under a collar or an open front is not sewn on.
	var far := {}
	var tell := func(p: Vector3) -> Vector3: return Vector3((p - at).dot(side) / s, (p - at).dot(up) / s, (p - at).dot(n))
	for a in all:
		for p in a[Mesh.ARRAY_VERTEX]:
			var q: Vector3 = tell.call(p)
			if absf(q.x) < .8 and absf(q.y) < .8 and absf(q.z) < .3:
				var c := Vector2i(floori(q.x * 5.), floori(q.y * 5.))
				far[c] = maxf(far.get(c, -9.), q.z)
	var o := ArrayMesh.new()
	var free: Array = []
	for w in all.size():
		var a: Array = all[w]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		var step: int = a[Mesh.ARRAY_BONES].size() / v.size()
		var new := {}
		var b: Array = []
		b.resize(Mesh.ARRAY_MAX)
		for k in [[Mesh.ARRAY_VERTEX, PackedVector3Array()], [Mesh.ARRAY_NORMAL, PackedVector3Array()], [Mesh.ARRAY_TEX_UV, PackedVector2Array()], [Mesh.ARRAY_TEX_UV2, PackedVector2Array()], [Mesh.ARRAY_BONES, PackedInt32Array()], [Mesh.ARRAY_WEIGHTS, PackedFloat32Array()], [Mesh.ARRAY_INDEX, PackedInt32Array()]]:
			b[k[0]] = k[1]
		var swing: Image = hang[w].get_image() if hang else null
		for i in range(0, idx.size(), 3):
			var t := [idx[i], idx[i + 1], idx[i + 2]]
			var q := t.map(func(j): return tell.call(v[j]))
			if q.all(func(r): return r.x < -.5) or q.all(func(r): return r.x > .5) or q.all(func(r): return r.y < -.5) or q.all(func(r): return r.y > .5):
				continue
			var mid: Vector3 = (q[0] + q[1] + q[2]) / 3.
			if absf(mid.z) > .3 or t.reduce(func(r, j): return r + a[Mesh.ARRAY_NORMAL][j].dot(n), 0.) < .6 or mid.z < far.get(Vector2i(floori(mid.x * 5.), floori(mid.y * 5.)), -9.) - .02:
				continue
			for j in t:
				if not new.has(j):
					new[j] = new.size()
					var r: Vector3 = tell.call(v[j])
					b[Mesh.ARRAY_VERTEX].append(v[j] + a[Mesh.ARRAY_NORMAL][j] * .0016)
					b[Mesh.ARRAY_NORMAL].append(a[Mesh.ARRAY_NORMAL][j])
					b[Mesh.ARRAY_TEX_UV].append(Vector2(r.x + .5, .5 - r.y))
					b[Mesh.ARRAY_TEX_UV2].append(Vector2(swing.get_pixel(j % 256, j / 256).r if swing else 0., 0.))
					b[Mesh.ARRAY_BONES].append_array(a[Mesh.ARRAY_BONES].slice(j * step, j * step + step))
					b[Mesh.ARRAY_WEIGHTS].append_array(a[Mesh.ARRAY_WEIGHTS].slice(j * step, j * step + step))
				b[Mesh.ARRAY_INDEX].append(new[j])
		if b[Mesh.ARRAY_INDEX].size() >= 3:
			o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	cuts[id] = [o] if o.get_surface_count() else []
	return cuts[id]
static func sew(m: ArrayMesh, what: String, hang: Array) -> MeshInstance3D:
	var c := cut(m, what.get_slice(":", 1), hang)
	if c.is_empty():
		return null
	var n := MeshInstance3D.new()
	n.mesh = c[0]
	var t := ShaderMaterial.new()
	t.shader = preload("res://shaders/stitch.gdshader")
	t.set_shader_parameter("tex", picture(what.get_slice(":", 0)))
	n.material_override = t
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return n
## Whether what you have on has room for it there.
static func room(f: Figure, place: String) -> bool:
	return f.cloth != null and not cut(f.cloth, place, f.cloth_hang).is_empty()

## 그웬's page: what you have found, and where it goes on what you are wearing now.
static func draw(b: Book) -> void:
	var m: Node3D = b.main
	var page: Dictionary = m.purse.mine()
	var found: Array = m.play.field.page().odd
	var now := on(page, m.me.top).split(":") if on(page, m.me.top) else PackedStringArray(["", "chest"])
	if b.slot in PLACE: # chosen, though nothing is on yet
		now[1] = b.slot
	var p := b._sheet(Rect2(48, 44, 724, 812))
	b._words(p, "내가 찾은 무늬", Rect2(40, 26, 420, 60), 44, Book.INK, false, true)
	b._press(p, "×", Rect2(646, 24, 52, 52), b.close)
	var top: String = m.me.top
	b._words(p, "지금 입은 %s에 수놓아요. 값은 없어요." % (Figure.rail()[top].name if Figure.rail().has(top) else "내 첫 옷"), Rect2(40, 92, 640, 30), 20, Book.SOFT)
	var l := Field.ODD.keys()
	for i in l.size():
		var k: String = l[i]
		var got: bool = k in found
		var c := b._cell(p, Rect2(40 + (i % 4) * 162, 136 + (i / 4) * 216, 152, 204), now[0] == k, (func(): put(b, k, now[1])) if got else Callable())
		var t := b._pic(c, "", Rect2(21, 12, 110, 110))
		t.texture = picture(k)
		if not got:
			t.modulate = Color(.35, .3, .25, .16)
		b._words(c, Field.ODD[k][1] if got else "아직", Rect2(4, 126, 144, 26), 18, Book.INK if got else Book.SOFT, true)
		b._words(c, Field.ODD[k][0] if got else "%s에 거름을 주면" % Goods.about(k).name, Rect2(4, 156, 144, 40), 15, Book.SOFT, true)
	var x := 40
	for q in PLACE:
		var can := room(m.P.fig, q)
		b._press(p, PLACE[q] if can else "소매가 없어요", Rect2(x, 590, 200, 54), func():
			b.slot = q
			if now[0]:
				put(b, now[0], q)
			else:
				b.draw_all(), now[1] == q and can, can)
		x += 214
	b._press(p, "떼기", Rect2(x, 590, 200, 54), func(): put(b, "", now[1]), false, now[0] != "")
	b._words(p, "바늘땀 하나에 한 계절이 들어 있네요! 마음이 바뀌면 떼어 드릴게요." if now[0] else "밭에서 만난 모양은 실로 옮겨 둘 수 있어요. 어디에 놓을까요?", Rect2(40, 690, 644, 66), 21, Book.SOFT, true)
static func put(b: Book, k: String, place: String) -> void:
	var m: Node3D = b.main
	var t: Dictionary = m.purse.mine().get_or_add("trim", {})
	if k and room(m.P.fig, place):
		t[m.me.top] = k + ":" + place
	elif not k:
		t.erase(m.me.top)
	m.twirl(func(): m.put_on({top = m.me.top}))
	m.keep()
	b.draw_all()
