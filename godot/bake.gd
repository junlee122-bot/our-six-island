extends SceneTree
## godot --headless --path godot --script bake.gd
## Turns the forge's raw shapes into Godot scenes with levels of detail.
var j: Dictionary
var bin: PackedByteArray
var made := {}

func part(r: Array) -> PackedByteArray:
	return bin.slice(int(r[0]), int(r[0]) + int(r[1]))

func mesh(i: int, lods := true) -> ArrayMesh:
	if made.has(i):
		return made[i]
	var m: Dictionary = j.meshes[i]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = part(m.v).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = part(m.n).to_vector3_array()
	if m.has("c"):
		a[Mesh.ARRAY_COLOR] = part(m.c).to_color_array()
	if m.has("u"):
		a[Mesh.ARRAY_TEX_UV] = part(m.u).to_vector2_array()
	a[Mesh.ARRAY_INDEX] = part(m.i).to_int32_array()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	if lods and a[Mesh.ARRAY_INDEX].size() > 600:
		im.generate_lods(60., 25., [])
	made[i] = im.get_mesh()
	return made[i]

func inst(k: String, m: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh(m, not k in ["river", "lake", "sea", "basin", "fall", "cascade"])
	n.set_meta("k", k)
	return n

func load_raw(name: String) -> void:
	j = JSON.parse_string(FileAccess.get_file_as_string("res://raw/%s.json" % name))
	bin = FileAccess.get_file_as_bytes("res://raw/%s.bin" % name)
	made = {}

## Written down, and then let go of: what was put together here is nobody else's, and would still lie about when the work is done.
func save(root: Node, path: String) -> void:
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	print(path, " ", ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS))
	root.free()

## Which drawings it was baked from (godot-forge/from.mjs): release/build.mjs hands out nothing that is older than they are.
func from(name: String, folder: String) -> void:
	var f := FileAccess.open("res://%s/from-%s.json" % [folder, name], FileAccess.WRITE)
	f.store_string(JSON.stringify({from = str(j.get("from", ""))}))
	f.close()

func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.owner = root
		_own(c, root)

func texture(f: String) -> ImageTexture:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://raw/" + f))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _init() -> void:
	if "people" in OS.get_cmdline_user_args(): # only the wardrobe: `-- people`
		friends()
		sway()
		quit()
		return
	DirAccess.make_dir_recursive_absolute("res://baked")
	if "water" in OS.get_cmdline_user_args(): # only the picture the waters move by: `-- water`
		var im := Image.load_from_file("res://raw/water.png")
		im.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(im), "res://shaders/water.res", ResourceSaver.FLAG_COMPRESS)
		quit()
		return
	if "beasts" in OS.get_cmdline_user_args(): # only 요동이: `-- beasts`
		beasts()
		quit()
		return
	if "goods" in OS.get_cmdline_user_args(): # only what can be picked up: `-- goods`
		goods()
		quit()
		return
	if "season" in OS.get_cmdline_user_args(): # only the trees that know the year, and what lies under them: `-- season`
		season()
		quit()
		return
	if "leans" in OS.get_cmdline_user_args(): # only where you can rest your back: `-- leans`
		leans()
		quit()
		return
	if "sway" in OS.get_cmdline_user_args(): # only how freely hair and hems swing: `-- sway`
		sway()
		quit()
		return
	if "rooms" in OS.get_cmdline_user_args(): # only the insides of the shops: `-- rooms`
		rooms()
		quit()
		return
	load_raw("island")
	var root := Node3D.new()
	root.name = "Island"
	for d in j.nodes:
		if d.has("c"):
			var h := Node3D.new()
			h.name = d.n
			h.position = Vector3(d.p[0], d.p[1], d.p[2])
			h.rotation.y = d.r
			for c in d.c:
				h.add_child(inst(c.k, int(c.m)))
			for s in d.s:
				var q := QuadMesh.new()
				q.size = Vector2(s.w, s.h)
				var n := MeshInstance3D.new()
				n.mesh = q
				n.position = Vector3(s.p[0], s.p[1], s.p[2])
				n.rotation = Vector3(s.r[0], s.r[1], s.r[2])
				n.set_meta("k", "sign")
				n.set_meta("t", texture("s%d.png" % int(s.t)))
				h.add_child(n)
			root.add_child(h)
		else:
			var n := inst(d.k, int(d.m))
			if d.has("p"):
				n.position = Vector3(d.p[0], d.p[1], d.p[2])
			root.add_child(n)
	for g in j.groups:
		for k in j.lib[g.n]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh(int(j.lib[g.n][k]), k != "tree" and k != "tuft")
			mm.instance_count = int(g.c)
			mm.buffer = part(g.d).to_float32_array()
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.set_meta("k", k)
			n.set_meta("n", g.n)
			root.add_child(n)
	save(root, "res://baked/island.scn")
	var img := Image.create_from_data(int(j.sw), int(j.sh), false, Image.FORMAT_RGBA8, part(j.splat))
	ResourceSaver.save(ImageTexture.create_from_image(img), "res://baked/splat.res", ResourceSaver.FLAG_COMPRESS)
	var f := FileAccess.open("res://baked/land.bin", FileAccess.WRITE)
	f.store_buffer(part(j.height))
	f.store_buffer(part(j.water))
	f.close()
	var o := {}
	for k in ["hx", "hz", "cell", "nx", "nz", "solids", "steps", "lamps", "floors", "smoke", "places", "spans", "marks", "roads"]:
		o[k] = j[k]
	var t := FileAccess.open("res://baked/land.json", FileAccess.WRITE)
	t.store_string(JSON.stringify(o))
	from("island", "baked")
	if "island" in OS.get_cmdline_user_args(): # only the land and what stands on it: `-- island`
		t.close()
		leans()
		quit()
		return
	t.close()
	load_raw("people")
	for who in ["me", "gab"]:
		var r := person(j[who])
		r.name = who
		var faces := {}
		for k in j.faces[who]:
			faces[k] = texture("p%d.png" % int(j.faces[who][k]))
		r.set_meta("faces", faces)
		if who == "gab":
			r.set_meta("cape", texture("p%d.png" % int(j.cape)))
		save(r, "res://people/%s.scn" % who)
	friends()
	beasts()
	sway()
	leans()
	quit()

func person(d: Dictionary) -> Node3D:
	var n: Node3D
	if d.has("m"):
		n = inst(d.k, int(d.m))
	else:
		n = Node3D.new()
	if str(d.n) != "":
		n.name = str(d.n)
	var q: Array = d.q
	n.transform = Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3])).scaled_local(Vector3(d.s[0], d.s[1], d.s[2])), Vector3(d.p[0], d.p[1], d.p[2]))
	n.visible = not d.has("hide")
	for c in d.c:
		n.add_child(person(c))
	return n

## The friends' wardrobe: one mesh per owner and slot, all on one skeleton.
func friends() -> void:
	if not FileAccess.file_exists("res://raw/friends/friends.json"):
		return # the finished wardrobe is already in people/
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://raw/friends/friends.json"))
	var o := {joints = f.joints, people = {}}
	for who in f.people:
		var slots := {}
		var tones := {}
		for p in f.people[who]:
			if not slots.has(p.kind):
				slots[p.kind] = []
			slots[p.kind].append(p)
			if p.get("tone") and not tones.has(p.kind):
				tones[p.kind] = p.tone
		var only := Array(OS.get_cmdline_user_args()).slice(1) # `-- people h_airy bare-`: only those are made again
		var faces := only.has("faces") # `-- people faces`: every face and nothing else
		only.erase("faces")
		for k in slots:
			if faces and k != "head" or only and not only.any(func(q): return str(who).begins_with(q)):
				continue
			var im := ImporterMesh.new()
			var tex := []
			var low := 9.
			if k == "hair":
				for p in slots[k]:
					for q in FileAccess.get_file_as_bytes("res://raw/friends/%s.bin" % p.file).slice(0, int(p.v) * 12).to_vector3_array():
						low = minf(low, q.y)
			for p in slots[k]:
				var d := FileAccess.get_file_as_bytes("res://raw/friends/%s.bin" % p.file)
				var v := int(p.v)
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = d.slice(0, v * 12).to_vector3_array()
				a[Mesh.ARRAY_NORMAL] = d.slice(v * 12, v * 24).to_vector3_array()
				a[Mesh.ARRAY_TEX_UV] = d.slice(v * 24, v * 32).to_vector2_array()
				a[Mesh.ARRAY_BONES] = d.slice(v * 32, v * 48).to_int32_array()
				a[Mesh.ARRAY_WEIGHTS] = d.slice(v * 48, v * 64).to_float32_array()
				var ix := d.slice(v * 64).to_int32_array()
				for i in range(0, ix.size(), 3):
					var t := ix[i + 1]
					ix[i + 1] = ix[i + 2]
					ix[i + 2] = t
				a[Mesh.ARRAY_INDEX] = ix
				if k == "hair": # 1 at the crown, 0 at the longest tip: for dyed ends
					var pt: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
					var tall := PackedColorArray()
					for q in pt:
						tall.append(Color(clampf((q.y - low) / (1.5 - low), 0., 1.), 0, 0))
					a[Mesh.ARRAY_COLOR] = tall
				if k == "head":
					closed(a)
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
				tex.append(packed("friends/%s.png" % p.file, k))
			im.generate_lods(60., 25., [])
			var m := im.get_mesh()
			m.set_meta("tex", tex)
			ResourceSaver.save(m, "res://people/%s-%s.res" % [who, k], ResourceSaver.FLAG_COMPRESS)
		o.people[who] = {slots = slots.keys(), tones = tones}
	var some := Array(OS.get_cmdline_user_args()).slice(1)
	if some: # the list keeps everybody who was not made just now: what lies in raw/ need not be all there is
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://people/friends.json"))
		for who in o.people:
			if some.any(func(q): return str(who).begins_with(q)):
				all.people[who] = o.people[who]
		o = all
	var t := FileAccess.open("res://people/friends.json", FileAccess.WRITE)
	t.store_string(JSON.stringify(o, "", false)) # keep the joints in order: the meshes count on it
	t.close()

## A face is modelled round open eyes: sockets, creases, the rim of the lid. When the eyes shut, that relief would still catch the light as rings.
## So every face also carries how it would lie without it: normals drawn in from the skin all around, kept where tangents go. The shader leans on them as the lids come down.
const SOCKET := [Vector2(.156, 1.052), Vector2(.122, .112)] # where, and how far it reaches
static func closed(a: Array) -> void:
	const N := 44
	var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ta := PackedFloat32Array()
	ta.resize(no.size() * 4)
	var sides := []
	for side in [-1., 1.]:
		var c := Vector2(SOCKET[0].x * side, SOCKET[0].y)
		var sum: Array[Vector3] = []
		var n := PackedInt32Array()
		sum.resize(N * N)
		sum.fill(Vector3.ZERO)
		n.resize(N * N)
		for i in no.size():
			var g := (Vector2(uv[i].x * .72 - .36, 1.54 - uv[i].y * .72) - c) / SOCKET[1]
			var q := Vector2i(((g / 1.25 + Vector2.ONE) * .5 * (N - 1)).round())
			if g.length() > 1. and q.x >= 0 and q.y >= 0 and q.x < N and q.y < N and no[i].z > .1:
				sum[q.y * N + q.x] += no[i]
				n[q.y * N + q.x] += 1
		var held := PackedByteArray()
		held.resize(N * N)
		var mean := Vector3.ZERO
		for i in N * N:
			if n[i]:
				sum[i] /= n[i]
				held[i] = 1
				mean += sum[i]
		mean = mean.normalized()
		for i in N * N:
			if not held[i]:
				sum[i] = mean
		for r in 700:
			for y in N:
				for x in N:
					var i := y * N + x
					if not held[i]:
						sum[i] = (sum[y * N + maxi(x - 1, 0)] + sum[y * N + mini(x + 1, N - 1)] + sum[maxi(y - 1, 0) * N + x] + sum[mini(y + 1, N - 1) * N + x]) * .25
		sides.append([c, sum])
	for i in no.size():
		var q := Vector2(uv[i].x * .72 - .36, 1.54 - uv[i].y * .72)
		var v := no[i]
		var s: Array = sides[0 if q.x < 0. else 1]
		var g: Vector2 = (q - s[0]) / SOCKET[1]
		if g.length() < 1.1 and no[i].z > -.2:
			var f := (g / 1.25 + Vector2.ONE) * .5 * (N - 1)
			var b := Vector2i(clampi(int(f.x), 0, N - 2), clampi(int(f.y), 0, N - 2))
			f -= Vector2(b)
			var l: Array = s[1]
			var e: Vector3 = l[b.y * N + b.x].lerp(l[b.y * N + b.x + 1], f.x).lerp(l[(b.y + 1) * N + b.x].lerp(l[(b.y + 1) * N + b.x + 1], f.x), f.y)
			v = v.lerp(e.normalized(), 1. - smoothstep(.92, 1.1, g.length())).normalized()
		ta[i * 4] = v.x
		ta[i * 4 + 1] = v.y
		ta[i * 4 + 2] = v.z
		ta[i * 4 + 3] = 1.
	a[Mesh.ARRAY_TANGENT] = ta
## 요동이: one skin on its own bones. Red marks the eyes, blue the cheeks; the joints travel with the mesh.
func beasts() -> void:
	var at := "res://raw/beasts/yodongi"
	if not FileAccess.file_exists(at + ".json"):
		return # the finished one is already in beasts/
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(at + ".json"))
	var d := FileAccess.get_file_as_bytes(at + ".bin")
	var v := int(f.v)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d.slice(0, v * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = d.slice(v * 12, v * 24).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = d.slice(v * 24, v * 32).to_vector2_array()
	a[Mesh.ARRAY_COLOR] = d.slice(v * 32, v * 48).to_color_array()
	a[Mesh.ARRAY_BONES] = d.slice(v * 48, v * 64).to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = d.slice(v * 64, v * 80).to_float32_array()
	var ix := d.slice(v * 80).to_int32_array()
	for i in range(0, ix.size(), 3):
		var t := ix[i + 1]
		ix[i + 1] = ix[i + 2]
		ix[i + 2] = t
	a[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60., 25., [])
	var m := im.get_mesh()
	m.set_meta("tex", packed("beasts/yodongi.png", "head"))
	f.erase("v")
	m.set_meta("info", f)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://beasts"))
	print("beasts ", ResourceSaver.save(m, "res://beasts/yodongi.res", ResourceSaver.FLAG_COMPRESS))

## A picture as the graphics card keeps it, small versions and all: a quarter or an eighth of the room it took unpacked, and quicker to open.
## Skin and hair, where a soft shade would show steps, get the finer kind.
static func packed(f: String, kind := "") -> PortableCompressedTexture2D:
	return pack(Image.load_from_file(ProjectSettings.globalize_path("res://raw/" + f)), kind)
static func pack(im: Image, kind: String) -> PortableCompressedTexture2D:
	if kind in ["hair", "tie"] and im.get_width() > 1024: # nearly one colour
		im.resize(1024, 1024 * im.get_height() / im.get_width(), Image.INTERPOLATE_LANCZOS)
	im.generate_mipmaps()
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_BPTC if kind in ["head", "arms", "legs", "hair", "tie", "face"] else PortableCompressedTexture2D.COMPRESSION_MODE_S3TC, false, .9)
	return t

## The insides of the shops, one scene each, with a list of lights and places.
func rooms() -> void:
	load_raw("rooms")
	var o := {}
	for id in j.rooms:
		var q: Dictionary = j.rooms[id]
		var root := Node3D.new()
		root.name = id
		for c in q.c:
			root.add_child(inst(c.k, int(c.m)))
		for s in q.s:
			var quad := QuadMesh.new()
			quad.size = Vector2(s.w, s.h)
			var n := MeshInstance3D.new()
			n.mesh = quad
			n.position = Vector3(s.p[0], s.p[1], s.p[2])
			n.rotation = Vector3(s.r[0], s.r[1], s.r[2])
			n.set_meta("k", "sign")
			n.set_meta("t", texture("r%d.png" % int(s.t)))
			root.add_child(n)
		o[id] = {glows = q.glows, places = q.places, rails = q.rails, forms = q.forms, fire = q.fire, mirrors = q.mirrors, seats = q.seats, more = q.more, out = q.out}
		o[id].floor = floor_of(root, q.rails, q.forms, q.more.get("pool", []))
		save(root, "res://baked/room-%s.scn" % id)
	var t := FileAccess.open("res://baked/rooms.json", FileAccess.WRITE)
	t.store_string(JSON.stringify(o))
	t.close()
	from("rooms", "baked")

## A map of the floor seen from above: each square its height in centimetres, 255 where something stands or there is no floor.
const SQUARE := .08
func floor_of(root: Node3D, rails: Array, forms: Array, pool: Array) -> Dictionary:
	var l := []
	for c in root.get_children():
		if c is MeshInstance3D and c.mesh is ArrayMesh:
			l.append([c.transform.affine_inverse(), c.mesh.generate_triangle_mesh(), c.get_meta("k") == "wall"])
	var nx := ceili(13. / SQUARE)
	var nz := ceili(12. / SQUARE)
	var b := PackedByteArray()
	b.resize(nx * nz)
	for k in nz:
		for i in nx:
			var h := -9.
			var gap := false
			for s in [[-.25, -.25], [.25, -.25], [-.25, .25], [.25, .25]]:
				var at := Vector3(-6.5 + (i + .5 + s[0]) * SQUARE, 1.6, -6. + (k + .5 + s[1]) * SQUARE)
				var y := -9.
				for t in l:
					if t[2]: # a wall is higher than where the look starts: from above everything
						var over: Vector3 = t[0] * Vector3(at.x, 9., at.z)
						var hit: Dictionary = t[1].intersect_ray(over, t[0].basis * Vector3.DOWN)
						gap = gap or hit and (t[0].affine_inverse() * hit.position).y > .36
					var r: Dictionary = t[1].intersect_ray(t[0] * at, t[0].basis * Vector3.DOWN)
					if r:
						y = maxf(y, 1.6 - (t[0].affine_inverse() * r.position - at).length())
				if pool and Vector2(at.x - pool[0], at.z - pool[1]).length() < pool[2] + .1: # glass is as good as a floor
					y = maxf(y, 0.)
				h = maxf(h, y)
				gap = gap or y < -.2
			var p := Vector2(-6.5 + (i + .5) * SQUARE, -6. + (k + .5) * SQUARE)
			for q in rails:
				if absf(p.x - q[0]) < .42 and absf(p.y - q[2]) < .3:
					gap = true
			for q in forms:
				if p.distance_to(Vector2(q[0], q[1])) < .3:
					gap = true
			b[k * nx + i] = 255 if gap or h > .36 else clampi(roundi(h * 100.), 0, 254)
	return {x = -6.5, z = -6., nx = nx, nz = nz, cell = SQUARE, map = Marshalls.raw_to_base64(b)}

## How freely every point of the hair and the clothes swings, 0 to 1: one picture a surface, one dot a vertex.
func sway() -> void:
	var of := {}
	for f in DirAccess.get_files_at("res://people"):
		var kind := f.get_basename().get_slice("-", 1)
		if not f.ends_with(".res") or not kind in ["hair", "tie", "top", "bottom"]:
			continue
		var m: ArrayMesh = load("res://people/" + f)
		var l := []
		var most := 0.
		for s in m.get_surface_count():
			var pt: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var b := PackedByteArray()
			b.resize(256 * ceili(pt.size() / 256.))
			for i in pt.size():
				var q := pt[i]
				var w := 0.
				if kind == "hair" or kind == "tie": # tips a little, what hangs below the chin a lot; the fringe hardly, or it would cross the eyes
					w = .16 * smoothstep(1.45, 1.05, q.y) + .84 * smoothstep(1.02, .5, q.y) + .3 * smoothstep(.45, .62, absf(q.x))
					if q.z > .1 and q.y > .9:
						w *= 1. - .75 * smoothstep(.1, .22, q.z)
				elif kind == "top": # coats and long hems
					w = .8 * smoothstep(.47, .18, q.y) * smoothstep(.1, .17, Vector2(q.x, q.z).length())
				else: # skirts: whatever stands away from the legs
					w = smoothstep(.13, .23, Vector2(absf(q.x) - .115, q.z).length()) * smoothstep(.54, .3, q.y)
				b[i] = roundi(clampf(w, 0., 1.) * 255.)
				most = maxf(most, w)
			l.append(b)
		if most < .06:
			continue
		of[f.get_basename()] = l.map(func(b: PackedByteArray) -> ImageTexture: return ImageTexture.create_from_image(Image.create_from_data(256, b.size() / 256, false, Image.FORMAT_R8, b)))
	var r := Resource.new()
	r.set_meta("of", of)
	print("sway ", of.size(), " ", ResourceSaver.save(r, "res://people/sway.res", ResourceSaver.FLAG_COMPRESS))

## The trees that lose their leaves, taken apart: trunk, leaf by leaf, the soft middle of each puff, and the twigs one only sees in winter. And a map of whose leaves lie where.
func season() -> void:
	load_raw("island")
	DirAccess.make_dir_recursive_absolute("res://season")
	for kind in Season.KINDS:
		_bare(kind)
	var w := 832
	var h := 704
	var sum := PackedColorArray()
	sum.resize(w * h)
	sum.fill(Color(0, 0, 0, 0))
	for g in j.groups:
		if not Season.KINDS.has(g.n):
			continue
		var tone := Color(Season.KINDS[g.n][1][0]).lerp(Color(Season.KINDS[g.n][1][1]), .6)
		var b := part(g.d).to_float32_array()
		for i in int(g.c):
			var o := i * (b.size() / int(g.c))
			var at := Vector2(b[o + 3] + j.hx, b[o + 11] + j.hz) * 2.
			var r := (3.1 if g.n != "giant" else 6.5) * Vector3(b[o], b[o + 4], b[o + 8]).length() * 2.
			for y in range(maxi(0, int(at.y - r * 1.5)), mini(h, int(at.y + r * 1.5) + 1)):
				for x in range(maxi(0, int(at.x - r * 1.5)), mini(w, int(at.x + r * 1.5) + 1)):
					var d := Vector2(x + .5, y + .5).distance_to(at) / r
					var k := exp(-d * d * 1.9)
					if k > .015:
						var q := sum[y * w + x]
						sum[y * w + x] = Color(q.r + tone.r * k, q.g + tone.g * k, q.b + tone.b * k, q.a + k)
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for i in sum.size():
		var q := sum[i]
		im.set_pixel(i % w, i / w, Color(q.r / q.a, q.g / q.a, q.b / q.a, minf(1., q.a * 1.7)) if q.a > .01 else Color(.6, .4, .2, 0.))
	print("litter ", ResourceSaver.save(ImageTexture.create_from_image(im), "res://season/litter.res", ResourceSaver.FLAG_COMPRESS))

func _bare(kind: String) -> void:
	var m: Dictionary = j.meshes[int(j.lib[kind].tree)]
	var v := part(m.v).to_vector3_array()
	var n := part(m.n).to_vector3_array()
	var c := part(m.c).to_color_array()
	var ix := part(m.i).to_int32_array()
	var p := range(v.size())
	var find := func(a: int) -> int:
		while p[a] != a:
			p[a] = p[p[a]]
			a = p[a]
		return a
	for i in range(0, ix.size(), 3):
		var a: int = find.call(ix[i])
		p[find.call(ix[i + 1])] = a
		p[find.call(ix[i + 2])] = a
	var of := {}
	for i in v.size():
		var r: int = find.call(i)
		if not of.has(r):
			of[r] = []
		of[r].append(i)
	var at := PackedFloat32Array()
	at.resize(v.size() * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var puffs := []
	var wood: Array[Vector3] = []
	var bark := Color.BLACK
	for r in of:
		var l: Array = of[r]
		var mid := Vector3.ZERO
		for i in l:
			mid += v[i] / l.size()
		var what := 1. if l.size() == 4 else 2. if l.size() == 26 else 0.
		if what == 2.:
			var far := 0.
			for i in l:
				far += v[i].distance_to(mid) / l.size()
			puffs.append([mid, far])
		elif what == 0.:
			bark = c[l[0]]
			for i in l:
				wood.append(v[i])
		var own := what * 2. + rng.randf() * .98
		for i in l:
			for k in 3:
				at[i * 4 + k] = mid[k]
			at[i * 4 + 3] = own
	# the trunk, as the middle of its rings; a branch starts from it below each puff
	var stem := func(y: float) -> Vector3:
		var s := Vector3.ZERO
		var k := 0.
		for q in wood:
			if Vector2(q.x, q.z).length() < .6:
				var near := exp(-pow((q.y - y) * 3.5, 2.))
				s += q * near
				k += near
		return Vector3(s.x / k, y, s.z / k) if k > .01 else Vector3(0, y, 0)
	var tip := 0.
	for q in wood:
		if Vector2(q.x, q.z).length() < .5:
			tip = maxf(tip, q.y)
	var tube := func(a: Vector3, b: Vector3, ra: float, rb: float, root: Vector3, sides := 3) -> void:
		var d := (b - a).normalized()
		var s := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized()
		var t := d.cross(s)
		var o := v.size()
		for e in 2:
			for i in sides:
				var q := (s * cos(i * TAU / sides) + t * sin(i * TAU / sides))
				v.append((b if e else a) + q * (rb if e else ra))
				n.append(q)
				c.append(bark)
				at.append_array([root.x, root.y, root.z, 6. + .5])
		for i in sides:
			var k := (i + 1) % sides
			ix.append_array([o + i, o + k, o + sides + i, o + k, o + sides + k, o + sides + i])
	var big := 2.2 if kind == "giant" else 1.
	for q in puffs:
		var mid: Vector3 = q[0]
		var r: float = q[1] * 1.12
		var from: Vector3 = stem.call(minf(mid.y - r * .75, tip * .9))
		var out := mid - from
		var knee := from + out * .5 + Vector3(out.x * .12, -absf(out.y) * .04, out.z * .12)
		var end := mid + out.normalized() * r * .35
		tube.call(from, knee, .062 * big, .045 * big, from, 5)
		tube.call(knee, end, .045 * big, .02 * big, from, 5)
		var many := 9 if kind != "giant" else 13
		for i in many:
			var u := (i + .5) / many
			var a := i * 2.39996 + rng.randf() * .6
			var base := knee.lerp(end, .15 + .85 * u)
			var dir := (Vector3(cos(a), .35 + .8 * u, sin(a)) + out.normalized() * .35).normalized()
			var b1: Vector3 = base + dir * r * rng.randf_range(.55, .8)
			tube.call(base, b1, .019 * big, .011 * big, base)
			for s in 3:
				var w2 := (dir + Vector3(rng.randf_range(-.75, .75), rng.randf_range(-.1, .7), rng.randf_range(-.75, .75))).normalized()
				var b0 := base.lerp(b1, .45 + .27 * s)
				tube.call(b0, b0 + w2 * r * rng.randf_range(.26, .46), .0095 * big, .0035 * big, b0)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_CUSTOM0] = at
	a[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	im.generate_lods(60., 25., [])
	var o := im.get_mesh()
	print(kind, " ", part(m.v).size() / 12, " -> ", v.size(), " ", ResourceSaver.save(o, "res://season/%s.res" % kind, ResourceSaver.FLAG_COMPRESS))

## Things to pick up and to carry, one small scene each; and what everyone says to a present.
func goods() -> void:
	load_raw("goods")
	DirAccess.make_dir_recursive_absolute("res://goods")
	for id in j.goods:
		var r := Node3D.new()
		r.name = id
		for c in j.goods[id]:
			r.add_child(inst(c.k, int(c.m)))
		save(r, "res://goods/%s.scn" % id)
	from("goods", "goods")
	figurehead()

## The head of 요동이 as he is, cut off at the neck, for the bow of 민재's boat (godot-forge/goods/boats.js). His picture stays with him.
func figurehead() -> void:
	var m: ArrayMesh = load("res://beasts/yodongi.res")
	var a := m.surface_get_arrays(0)
	var joints: Array = m.get_meta("info").joints.keys()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, ix.size(), 3):
		var t := ix[i]
		var part: String = joints[a[Mesh.ARRAY_BONES][4 * t]]
		if v[t].y < .4 or not part in ["fan", "head", "neck"] and (c[t].g < .4 or v[t].y < .66) or c[t].g > .4 and c[t].r < .2:
			continue
		for k in 3:
			var n := ix[i + k]
			st.set_normal(a[Mesh.ARRAY_NORMAL][n])
			st.set_uv(a[Mesh.ARRAY_TEX_UV][n])
			st.set_color(c[n])
			st.add_vertex(v[n])
	st.index()
	print("figurehead ", ResourceSaver.save(st.commit(), "res://beasts/figurehead.res", ResourceSaver.FLAG_COMPRESS))

## Where a back can rest: flat walls felt out with rays, and trunks whose leaves begin above the head.
func leans() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://baked/land.json"))
	Place.setup(info)
	var isle := (load("res://baked/island.scn") as PackedScene).instantiate()
	var walls := []
	for b in info.places:
		var n := isle.get_node_or_null(NodePath(b.id)) as Node3D
		if n == null or b.id.begins_with("lot"):
			continue
		var l := []
		for c in n.get_children():
			if c is MeshInstance3D and c.mesh is ArrayMesh:
				l.append([(n.transform * c.transform).affine_inverse(), c.mesh.generate_triangle_mesh()])
		var turn := Basis(Vector3.UP, b.r)
		for side in 4:
			var out := turn * Basis(Vector3.UP, side * PI / 2.) * Vector3.BACK
			var along := Vector3.UP.cross(out)
			var far: float = (b.d if side % 2 == 0 else b.w) / 2. + 2.4
			var wide: float = (b.w if side % 2 == 0 else b.d) / 2. + 1.
			var u := -wide
			while u <= wide:
				var o := Vector3(b.x, 0, b.z) + out * far + along * u
				u += .55
				var near := 99.
				var last := 0.
				var y := Place.walk_y(o.x - out.x * 1.6, o.z - out.z * 1.6)
				for h in [.35, .7, 1.05, 1.4]:
					for v in [-.34, -.17, 0., .17, .34]:
						var from: Vector3 = Vector3(o.x, y + h, o.z) + along * v
						var hit := 99.
						for t in l:
							var r: Dictionary = t[1].intersect_ray(t[0] * from, t[0].basis * -out)
							if r:
								hit = minf(hit, (t[0].affine_inverse() * r.position - from).length())
						near = minf(near, hit)
						last = maxf(last, hit)
				if near > 5. or last - near > .13:
					continue
				var p := o - out * (near - .41)
				var q := Vector2(p.x, p.z)
				var before := q + Vector2(out.x, out.z) * .45
				if absf(Place.walk_y(q.x, q.y) - y) > .12 or not Place.stand(before, .28):
					continue
				var free := true
				for c in Place.hash.get(Vector2i(floori(q.x / 4.), floori(q.y / 4.)), []):
					if c[2] < 1. and q.distance_to(Vector2(c[0], c[1])) < c[2] + .3:
						free = false
				if free:
					walls.append([snappedf(q.x, .001), snappedf(q.y, .001), snappedf(atan2(out.x, out.z), .001)])
	var trunks := []
	var seen := {}
	for n in isle.get_children():
		if not n is MultiMeshInstance3D or not n.get_meta("n") in ["pine", "cherry", "fresh", "persimmon", "magnolia", "willow", "birch", "giant", "fir", "green", "lilac", "apple"]:
			continue
		var kind: String = n.get_meta("n")
		if not seen.has(kind): # how low the leaves hang within reach of a head
			var low := 9.
			for m in isle.get_children():
				if m is MultiMeshInstance3D and m.get_meta("n") == kind and m.get_meta("k") == "tree":
					for i in m.multimesh.mesh.get_surface_count():
						for v in m.multimesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
							if v.y > .5 and Vector2(v.x, v.z).length() > .42 and Vector2(v.x, v.z).length() < 1.05:
								low = minf(low, v.y)
					break
			seen[kind] = [low, {}, 0]
		var g: PackedFloat32Array = n.multimesh.buffer
		for i in int(n.multimesh.instance_count):
			var a := i * 16
			var x := g[a + 3]
			var z := g[a + 11]
			var at := Vector2(snappedf(x, .01), snappedf(z, .01))
			if seen[kind][1].has(at):
				continue
			seen[kind][1][at] = true
			var s := Vector3(g[a + 1], g[a + 5], g[a + 9]).length()
			for c in Place.hash.get(Vector2i(floori(x / 4.), floori(z / 4.)), []):
				if c[3] == 0. and at.distance_to(Vector2(c[0], c[1])) < .02 and seen[kind][0] * s > 1.5:
					trunks.append([c[0], c[1], c[2]])
					seen[kind][2] += 1
					break
	var flowers := []
	var bushes := []
	var full := {}
	for n in isle.get_children():
		if n is MultiMeshInstance3D and n.get_meta("n") in ["tulipA", "tulipB", "tulipC", "daisy", "bloom", "canola", "lavender", "bedA", "bedB", "bedC", "shrub"]:
			var bush: bool = n.get_meta("n") in ["shrub", "bloom"]
			var g: PackedFloat32Array = n.multimesh.buffer
			for i in int(n.multimesh.instance_count):
				var x := g[i * 16 + 3]
				var z := g[i * 16 + 11]
				var q := [bush, floori(x / (1. if bush else 2.5)), floori(z / (1. if bush else 2.5))]
				if not full.has(q) and Place.water(x, z) - Place.ground(x, z) < .05:
					full[q] = true
					(bushes if bush else flowers).append([snappedf(x, .01), snappedf(z, .01)])
	print("flowers ", flowers.size(), " bushes ", bushes.size())
	for k in seen:
		print(k, " leaves from ", seen[k][0], " of ", seen[k][1].size(), " leaned on ", seen[k][2])
	print("walls ", walls.size(), " trunks ", trunks.size())
	var f := FileAccess.open("res://baked/leans.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({walls = walls, trunks = trunks, flowers = flowers, bushes = bushes}))
	f.close()
	isle.free()
