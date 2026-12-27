extends SceneTree
## godot --path godot --script look_portrait.gd -- <who> ... : the picture beside the talk box, taken from the model itself, for those who have no drawing
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var isle := Island.new()
	Goods.isle = isle
	for k in ["g_snow", "g_wet", "g_rain", "g_glow", "g_cut"]:
		RenderingServer.global_shader_parameter_set(k, 0.)
	RenderingServer.global_shader_parameter_set("g_lit", 1.)
	var v := SubViewport.new()
	v.size = Vector2i(797, 645)
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff3e6")
	env.ambient_light_energy = .62
	var cam := Camera3D.new()
	cam.environment = env
	cam.fov = 20.
	v.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.16, 4.05), Vector3(0, 1.09, 0))
	for q in [[Vector3(-.6, .55, 0), .75, "#fff4e4"], [Vector3(-.3, -2.4, 0), .35, "#dfe8ff"]]:
		var l := DirectionalLight3D.new()
		l.rotation = q[0]
		l.light_energy = q[1]
		l.light_color = Color(q[2])
		v.add_child(l)
	for who in OS.get_cmdline_user_args():
		var props := (load("res://people/me.scn") as PackedScene).instantiate()
		isle.dress(props, true)
		var f := Figure.friend(who, props)
		for n in f.parts:
			f.parts[n].visible = false
		v.add_child(f.root)
		f.root.rotation.y = .2
		for i in 40:
			f.blink = 3.
			f.update(.03, 0., "idle", 0., .02, 0.)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.save_webp("res://people/portrait-%s.webp" % who, true, .92)
		print("portrait ", who, " ", im.get_used_rect())
		f.root.queue_free()
		await process_frame
	quit()
