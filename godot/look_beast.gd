extends SceneTree
## godot --path godot --script look_beast.gd -- <out folder> <still|walk|ride> : 요동이 on a plain floor, beside 민재, to look at
var isle: Island
var cam := Camera3D.new()
func _init() -> void:
	_go.call_deferred(OS.get_cmdline_user_args())
func person(who: String, at: Vector3, a: float) -> Figure:
	var props := (load("res://people/me.scn") as PackedScene).instantiate()
	isle.dress(props, true)
	var f := Figure.friend(who, props)
	for n in f.parts:
		f.parts[n].visible = false
	f.root.position = at
	f.root.rotation.y = a
	root.add_child(f.root)
	return f
func shot(out: String, from: Vector3, to: Vector3, fov := 24.) -> void:
	cam.fov = fov
	cam.position = from
	cam.look_at(to)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
func _go(a: PackedStringArray) -> void:
	isle = Island.new()
	Goods.isle = isle
	for k in {g_snow = 0., g_wet = 0., g_glow = 0., g_lit = 1., g_cut = 0.}:
		RenderingServer.global_shader_parameter_set(k, 1. if k == "g_lit" else 0.)
	var floor_ := MeshInstance3D.new()
	var b := PlaneMesh.new()
	b.size = Vector2(60, 60)
	floor_.mesh = b
	var s := StandardMaterial3D.new()
	s.albedo_color = Color("#d9cfbd")
	s.roughness = .95
	floor_.material_override = s
	root.add_child(floor_)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.9, .6, 0)
	sun.shadow_enabled = true
	sun.light_energy = .8
	root.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#fdf6ec")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff3e4")
	env.ambient_light_energy = .55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	root.add_child(cam)
	var y := Yodongi.new()
	root.add_child(y)
	var o := a[0] + "/yo-"
	match a[1]:
		"still":
			var f := person("minjae", Vector3(1.35, 0, .3), 0.)
			for i in 30:
				f.update(.033, 0., "idle", 0., 0., 0.)
				y.step(.033, 0.)
			await shot(o + "side.png", Vector3(-9, 1.3, .1), Vector3(0, .55, .1))
			await shot(o + "front.png", Vector3(.2, 1.2, 9), Vector3(.3, .6, 0), 20.)
			await shot(o + "three.png", Vector3(-6, 2.6, 6.5), Vector3(.1, .5, .1))
			await shot(o + "back.png", Vector3(-5, 3.6, -7), Vector3(0, .4, 0))
		"ride": # sat upon: standing, at a run, and half way up
			var f := person("minjae", Vector3.ZERO, 0.)
			f.pose = "ride"
			f.sit_u = 1.
			for q in [[0., "sit", Vector3(-6.4, 2., 5.4)], [0., "side", Vector3(-8.5, 1.2, .1)], [10.4, "go", Vector3(-7.5, 1.5, 4.)], [0., "face", Vector3(.6, 1.6, 8.4)]]:
				for i in 40:
					y.step(.033, q[0])
					var p := y.seat()
					f.root.position = p.origin
					f.root.rotation = Vector3(p.basis.get_euler(EULER_ORDER_YXZ).x * .6 + .1 * y.run, 0, 0)
					Ride.hold(f, y, 1., 1.)
					f.update(.033, 0., "ride", 0., 0., 0.)
				await shot(o + "ride-%s.png" % q[1], q[2], Vector3(0, .75, .1), 20.)
		"seam":
			for i in 40:
				y.step(.033, 2.)
			for k in 2:
				for i in 100:
					var was: float = y.beat
					y.step(.01, 2.)
					if floorf(was * 2.) != floorf(y.beat * 2.):
						break
				await shot(o + "seam%d.png" % k, Vector3(-3.4, .8, -.1), Vector3(0, .4, .15))
		"walk":
			for q in [[2., "slow"], [8., "run"], [10.4, "fast"]]:
				for i in 40:
					y.step(.033, q[0])
				for k in 4:
					for i in 100:
						var was := y.beat
						y.step(.01, q[0])
						if floorf(was * 8.) != floorf(y.beat * 8.):
							break
					await shot(o + "%s%d.png" % [q[1], k], Vector3(-9, 1.1, 1.5), Vector3(0, .5, .1))
	quit()
