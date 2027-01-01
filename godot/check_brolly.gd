extends SceneTree
## Rain: nobody's umbrella goes through them. Every friend and every resident, standing and walking, looking ahead and looking round;
## it goes up from the hand through the middle of its top, laid back over the shoulder, beside the head, and the top is over the one who holds it.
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
	for h in f.trinkets: # a hat, and whatever is on the back
		if h is BoneAttachment3D and is_instance_valid(h):
			for n in h.find_children("*", "MeshInstance3D", true, false):
				var t: Transform3D = to * f.sk.get_bone_global_pose(f.sk.find_bone(h.bone_name)) * h.get_child(0).transform * n.transform
				for s in n.mesh.get_surface_count():
					var V: PackedVector3Array = n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
					for v in range(0, V.size(), 3):
						out.append(t * V[v])
	return out
func look(who: String, f: Figure, how: String) -> void:
	# the thing in the hand follows a frame later: where it is going to be, from the bones themselves
	var grip := Transform3D(Basis(), f.sk.get_bone_global_pose(f.bone.handL) * Vector3(0, -.05, .02))
	var way := f.slant.normalized()
	var near := 9.
	var hit := -9.
	var mid := Vector3.ZERO
	var n := 0
	for p in points(f, grip.affine_inverse()):
		var h: float = p.dot(way)
		var r: float = (p - way * h).length()
		if p.y > .3: # beside the head. Below that it leans on the shoulder, where long hair may fall over it
			near = minf(near, r)
		if r < .87: # the cloth, from within
			hit = maxf(hit, h - .98 - remap(r, 0., .87, .38, .02))
		if p.y > .5:
			mid += p
			n += 1
	mid /= maxi(n, 1)
	var hub := way * 1.1
	ok("%s, %s: the stick is %.3f from the head" % [who, how, near], near > .011)
	ok("%s, %s: %.3f through the cloth" % [who, how, hit], hit < 0.)
	ok("%s, %s: its middle is %.2f from over them, and it reaches .87" % [who, how, Vector2(mid.x - hub.x, mid.z - hub.z).length()], Vector2(mid.x - hub.x, mid.z - hub.z).length() < .85)
	ok("%s, %s: it is laid back: %s" % [who, how, way], way.z < -.09 and way.y > .85)
func round_of(who: String, f: Figure) -> void:
	f.parts.umbrella.visible = true
	f.update(.05, 0., "idle", 1., 0., 0.)
	print("%s: arm %.2f, out %.2f, back %.2f" % [who, f.hold_pose.z, f.slant.x, -f.slant.z])
	for how in [["standing", 0., 0.], ["looking to the left", 0., 1.], ["looking to the right", 0., -1.], ["walking", 1.4, 0.], ["running", 3.4, 0.]]:
		for i in 40:
			f.update(.05, how[1], "idle", 1., how[2], 0.)
		for k in (3 if how[1] > 0. else 1):
			for i in 3:
				f.update(.05, how[1], "idle", 1., how[2], 0.)
			look(who, f, how[0])
## Hair changes all the time: every cut there is, and the friends' own, on one of them, for all heads are alike.
func cuts() -> void:
	var slow := 0
	for who in ["minjae"]: # heads are all the same one
		m.become(who)
		m._process(.05)
		for cut in Salon.cuts().keys() + m.FRIENDS:
			m.P.fig.dress({hair = cut})
			await process_frame
			var t0 := Time.get_ticks_msec()
			var now := Brolly.measure(m.P.fig)
			slow = maxi(slow, Time.get_ticks_msec() - t0)
			ok("%s: measured beforehand, and still so" % cut, Brolly.found.get(Brolly.key(m.P.fig), []) == now)
			round_of(who + " with " + cut, m.P.fig)
	print("the longest it took to find the place: %d ms" % slow)
func colours() -> void:
	for id in Brolly.KINDS:
		var n := Brolly.make(id)
		var is_ := {}
		for q in n.find_children("*", "MeshInstance3D", true, false):
			for s in q.mesh.get_surface_count():
				for c in q.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]:
					is_[(c as Color).to_html(false)] = true
		for c in Brolly.KINDS[id].slice(1):
			ok("%s has its colour %s" % [id, c], is_.has((c as String).trim_prefix("#")))
		ok("%s: no yellow left" % id, not is_.has("e8b23a") and not is_.has("e9b742"))
		n.free()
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
	if "caps" in OS.get_cmdline_user_args(): # only these: every friend and every cut with a hat and a bag on
		for cut in m.FRIENDS + Salon.cuts().keys():
			m.become(cut if cut in m.FRIENDS else "minseo")
			m._process(.05)
			m.P.fig.dress({hair = cut, cap = "cap_shore", bag = "bag_blue"})
			await process_frame
			round_of(cut + " in a cap", m.P.fig)
		print("%d asked, %d problems" % [asked, bad])
		quit(1 if bad else 0)
		return
	for who in ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]:
		m.become(who)
		m._process(.05)
		await process_frame
		round_of(who, m.P.fig)
	for q in m.crowd:
		if not Figure.LANTERNS.has(q.who) and not q.who in ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]:
			round_of(q.who, q.fig)
			await process_frame
	await cuts()
	colours()
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
