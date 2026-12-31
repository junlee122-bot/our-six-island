extends SceneTree
## Rain: nobody's umbrella goes through them. Every friend and every resident, standing and walking, looking ahead and looking round;
## the stick stays clear of head and body, and the top stays over the one who holds it.
##   godot --headless --path godot --script check_brolly.gd
var bad := 0
var asked := 0
var m
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
## Every fourth point of head and body, as they are posed now, seen from the grip.
func points(f: Figure, to: Transform3D) -> Array:
	var out := []
	for n in f.sk.find_children("*", "MeshInstance3D", true, false):
		if n.skin == null or n.mesh == null or not n.visible or n.is_queued_for_deletion():
			continue
		var T := []
		var arm := []
		for b in n.skin.get_bind_count():
			var i: int = f.sk.find_bone(n.skin.get_bind_name(b)) if n.skin.get_bind_name(b) else n.skin.get_bind_bone(b)
			T.append(to * f.sk.get_bone_global_pose(i) * n.skin.get_bind_pose(b))
			arm.append(f.sk.get_bone_name(i) in ["armL", "foreL", "handL"])
		for s in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var k := B.size() / V.size()
			for v in range(0, V.size(), 4):
				var top := v * k
				for j in range(v * k, v * k + k):
					if W[j] > W[top]:
						top = j
				if not arm[B[top]]:
					out.append(T[B[top]] * V[v])
	return out
func look(who: String, f: Figure, how: String) -> void:
	# the thing in the hand follows a frame later: where it is going to be, from the bones themselves
	var grip := Transform3D(Basis(Vector3.UP, 0.), f.sk.get_bone_global_pose(f.bone.handL) * Vector3(0, -.05, .02))
	var near := 9.
	var mid := Vector3.ZERO
	var n := 0
	for p in points(f, grip.affine_inverse()):
		if p.y > (.3 if how.begins_with("looking") else -.1) and p.y < .95: # how far from the stick, which leans out a little: goods/tools.js. The loose ends of long hair may brush it by the hand when they look away
			near = minf(near, Vector2(p.x - .18 * p.y, p.z - .087 * p.y).length())
		if p.y > .5:
			mid += p
			n += 1
	mid /= maxi(n, 1)
	ok("%s, %s: the stick is %.3f from them" % [who, how, near], near > .011)
	ok("%s, %s: the top is %.2f from over them" % [who, how, Vector2(mid.x + .23, mid.z + .12).length()], Vector2(mid.x + .23, mid.z + .12).length() < .25)
func round_of(who: String, f: Figure) -> void:
	f.parts.umbrella.visible = true
	for how in [["standing", 0., 0.], ["looking to the left", 0., 1.], ["looking to the right", 0., -1.], ["walking", 1.4, 0.], ["running", 3.4, 0.]]:
		for i in 40:
			f.update(.05, how[1], "idle", 1., how[2], 0.)
		for k in (3 if how[1] > 0. else 1):
			for i in 3:
				f.update(.05, how[1], "idle", 1., how[2], 0.)
			look(who, f, how[0])
func _go() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.begin()
	m.title.visible = false
	m.stop()
	m.P.act = "idle"
	for who in ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]:
		m.become(who)
		m._process(.05)
		await process_frame
		round_of(who, m.P.fig)
	for q in m.crowd:
		if not Figure.LANTERNS.has(q.who) and not q.who in ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]:
			round_of(q.who, q.fig)
			await process_frame
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
