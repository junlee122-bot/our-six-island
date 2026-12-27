extends SceneTree
## godot --path godot --script look_moves.gd -- <out folder> <sits|walk|rest> : people on a plain floor, to look at how they move
var figs := []
var isle: Island
func _init() -> void:
	_go.call_deferred(OS.get_cmdline_user_args())

func person(who: String, x: float, z: float, a := 0.) -> Figure:
	var props := (load("res://people/me.scn") as PackedScene).instantiate()
	isle.dress(props, true)
	var f := Figure.friend(who, props)
	for n in f.parts:
		f.parts[n].visible = false
	f.root.position = Vector3(x, 0, z)
	f.root.rotation.y = a
	root.add_child(f.root)
	figs.append(f)
	return f

func slab(at: Vector3, size: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.roughness = .9
	m.material_override = s
	root.add_child(m)

func _go(a: PackedStringArray) -> void:
	isle = Island.new()
	for k in {g_snow = 0., g_wet = 0., g_glow = 0., g_lit = 1., g_cut = 0.}:
		RenderingServer.global_shader_parameter_set(k, 1. if k == "g_lit" else 0.)
	slab(Vector3(0, -.1, 0), Vector3(60, .2, 40), Color("#b9cf86"))
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.9, .5, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 28.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#dfeadf")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff3e4")
	env.ambient_light_energy = .75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	cam.environment = env
	root.add_child(cam)
	if a[1] == "sits": # everyone on the ground their own way, and on seats of three heights
		var i := 0
		for who in Figure.FLOOR:
			var f := person(who, -4.2 + i * 1.2, 1.1, .42 - i * .12)
			f.pose = Figure.FLOOR[who]
			i += 1
		for q in [["seungjun", .22], ["minseo", .34], ["minjae", .48]]:
			var x := -1.7 + (i - 8) * 1.7
			var f := person(q[0], x, -1.1)
			slab(Vector3(x, q[1] * .5, -1.18), Vector3(.6, q[1], .5), Color("#c99a6c"))
			f.pose = "chair"
			f.seat = q[1]
			i += 1
		cam.look_at_from_position(Vector3(0, 3.1, 11.), Vector3(0, .5, 0))
		for n in 45:
			for f in figs:
				f.update(.05, 0., "sit", 0., .02, 0.)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(a[0] + "/moves-sits.png")
	else:
		# [seconds, act, speed, pose or habit]
		var walk := a[1] == "walk"
		var plan: Array = [[.5, "idle", 0.], [2.2, "idle", 3.2], [1.6, "idle", 6.4], [1.3, "idle", 0.]] if walk else [[.3, "idle", 0.], [1.9, "sit", 0., "cross"], [1.1, "sit", 0., "hug"], [1.2, "sit", 0., "out"], [.9, "idle", 0.], [2.7, "idle", 0., 0], [2.3, "idle", 0., 1], [3.3, "idle", 0., 2], [2.5, "idle", 0., 3]]
		var f := person(a[2] if a.size() > 2 else "minjae", 0., 0., 1.15 if walk else .35)
		var n := 0
		var v := 0.
		for s in plan:
			if s.size() > 3 and s[3] is String:
				f.pose = s[3]
				if f.sit_u > .9:
					f.sit_u = .76
			elif s.size() > 3:
				f.fid = s[3]
				f.fid_t = 0.
			for i in int(s[0] * 20.):
				v = lerpf(v, s[2], 1. - exp(-.05 * 11.))
				f.root.position += Vector3(sin(f.root.rotation.y), 0, cos(f.root.rotation.y)) * v * .05
				f.update(.05, v, s[1], 0., 0., 0.)
				var c := f.root.position
				cam.look_at_from_position(c + Vector3(0, 1.5, 5.2), c + Vector3(0, .72, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/mv-%s-%03d.png" % [a[0], a[1], n])
				n += 1
	quit()
