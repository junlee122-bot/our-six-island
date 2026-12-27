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

func save(root: Node, path: String) -> void:
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	print(path, " ", ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS))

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
		quit()
		return
	DirAccess.make_dir_recursive_absolute("res://baked")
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
	for k in ["hx", "hz", "cell", "nx", "nz", "solids", "lamps", "floors", "smoke", "places", "spans", "marks", "roads"]:
		o[k] = j[k]
	var t := FileAccess.open("res://baked/land.json", FileAccess.WRITE)
	t.store_string(JSON.stringify(o))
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
		for k in slots:
			if only and not only.any(func(q): return str(who).begins_with(q)):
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
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
				tex.append(packed("friends/%s.png" % p.file))
			im.generate_lods(60., 25., [])
			var m := im.get_mesh()
			m.set_meta("tex", tex)
			ResourceSaver.save(m, "res://people/%s-%s.res" % [who, k], ResourceSaver.FLAG_COMPRESS)
		o.people[who] = {slots = slots.keys(), tones = tones}
	var t := FileAccess.open("res://people/friends.json", FileAccess.WRITE)
	t.store_string(JSON.stringify(o, "", false)) # keep the joints in order: the meshes count on it
	t.close()

func packed(f: String) -> PortableCompressedTexture2D:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://raw/" + f))
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, .9)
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
		save(root, "res://baked/room-%s.scn" % id)
		o[id] = {glows = q.glows, places = q.places, rails = q.rails, forms = q.forms, fire = q.fire, mirrors = q.mirrors, seats = q.seats}
	var t := FileAccess.open("res://baked/rooms.json", FileAccess.WRITE)
	t.store_string(JSON.stringify(o))
	t.close()
