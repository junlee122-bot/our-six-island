class_name Studio extends SubViewport
## Takes a small picture of a real model for the notebook and the shops. One at a time; each is kept.
var kept := {}
var queue: Array[String] = []
var busy := false
var stage := Node3D.new()
var eye := Camera3D.new()

func _init() -> void:
	size = Vector2i(288, 288)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff3e0")
	env.ambient_light_energy = .5
	eye.environment = env
	add_child(eye)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.75, .5, 0)
	sun.light_energy = .72
	add_child(sun)

static func plan_side(k: String) -> float:
	return maxf(Haul.KINDS[k].w, Haul.KINDS[k].d) * 2.3
## "fish:carp" or "top:t_rib".
func icon(key: String) -> ImageTexture:
	if not kept.has(key):
		kept[key] = ImageTexture.create_from_image(Image.create(288, 288, false, Image.FORMAT_RGBA8))
		if DisplayServer.get_name() != "headless":
			queue.append(key)
			_next()
	return kept[key]

func _next() -> void:
	if busy or queue.is_empty() or not is_inside_tree():
		return
	busy = true
	while queue:
		var key: String = queue.pop_front()
		var p := key.split(":")
		var box: AABB
		if p[0] == "fish":
			var f := Fish.make(p[1])
			f.scale = Vector3.ONE
			f.rotation = Vector3(0, -PI * .5 + .25, 0)
			stage.add_child(f)
			box = AABB(Vector3(-.52, -.36, -.4), Vector3(1.24, .72, .8))
		elif p[0] == "good":
			var g := Goods.make(p[1])
			g.rotation = Vector3(.5, .5, 0)
			stage.add_child(g)
			box = AABB(Vector3(-.15, -.05, -.15), Vector3(.3, .3, .3))
		elif p[0] == "find": # for the page of what one meets: all of it, however large, and an insect from above with its wings open
			var bug := Bug.KINDS.has(p[1])
			var g := Bug.body(p[1]) if bug else Goods.make(p[1])
			if bug and Bug.KINDS[p[1]].flaps > 0.:
				(g.get_node("R") as Node3D).rotation.z = .12
				(g.get_node("L") as Node3D).rotation.z = -.12
			var turn := Node3D.new()
			turn.rotation = Vector3(1.05, .45, 0) if bug else Vector3(.5, .5, 0)
			turn.add_child(g)
			stage.add_child(turn)
			box = (turn.transform * Room._size(g)).grow(.012)
		elif p[0] in ["frame", "camera"]:
			var g := Frames.camera() if p[0] == "camera" else Frames.make(p[1])
			g.rotation = Vector3(.3, -.5, 0) if p[0] == "camera" else Vector3(.06, -.25, 0)
			stage.add_child(g)
			box = (AABB(Vector3(-.15, -.14, -.1), Vector3(.3, .3, .3))) if p[0] == "camera" else AABB(Vector3(-Frames.size_of(p[1]).x / 2., -.3, -.2), Vector3(Frames.size_of(p[1]).x, .6, .4))
		elif p[0] == "home": # furniture, seen a little from above, as large as it is
			var g := Goods.make(p[1])
			var turn := Node3D.new()
			turn.rotation = Vector3(.42, -.55, 0)
			turn.add_child(g)
			stage.add_child(turn)
			box = turn.transform * Room._size(g)
		elif p[0] == "plan": # furniture from straight above, its front toward you, on a square as wide as plan_side() (room_page.gd)
			var g := Goods.make(p[1])
			var turn := Node3D.new()
			turn.rotation.x = PI / 2.
			turn.add_child(g)
			stage.add_child(turn)
			box = AABB(Vector3(-.5, -.5, 1.) * plan_side(p[1]) / 1.08, Vector3(1., 1., .1) * plan_side(p[1]) / 1.08)
		elif p[0] == "brolly": # open, seen a little from the side
			var g := Brolly.make(p[1])
			g.rotation = Vector3(.42, .2, -.3)
			stage.add_child(g)
			box = AABB(Vector3(-.54, -.38, -.6), Vector3(1.96, 1.96, 1.2))
		elif p[0] in Trinket.NAMES: # as they hang on the wall: a cap a little from above and the side, a bag from behind whoever carries it
			var g := Goods.make("w_" + p[1]) if p[1] else Node3D.new()
			var turn := Node3D.new()
			turn.rotation = Vector3(.3, -.6, 0) if p[0] == "cap" else Vector3(.12, -.42, 0)
			turn.add_child(g)
			stage.add_child(turn)
			box = turn.transform * (AABB(Vector3(-.46, .3, -.46), Vector3(.92, .5, 1.1)) if p[0] == "cap" else AABB(Vector3(-.15, -.15, 0), Vector3(.3, .34, .14)) if p[1].begins_with("bag_blue") else AABB(Vector3(-.11, -.11, 0), Vector3(.22, .16, .08)))
		elif p[0] == "quilt": # on a bed, seen from its foot
			var g := Goods.make("cot")
			(g.find_child("Quilt", true, false) as Quilt).look("cot", p[1])
			var turn := Node3D.new()
			turn.rotation = Vector3(.75, -.4, 0)
			turn.add_child(g)
			stage.add_child(turn)
			box = turn.transform * AABB(Vector3(-.6, .2, -.9), Vector3(1.2, .7, 1.85))
		elif p[0] == "cut": # your own face under that hair
			var own := p[1] == p[2]
			var l := [[p[2] if own else "bare-" + p[2], "head"], [p[1], "hair"]] + ([] if own else [["bare-" + p[2], "brow"]]) + ([[p[1], "tie"]] if "tie" in Figure.kit.people[p[1]].slots else []) + ([[p[2], "glasses"]] if p.size() > 3 and "glasses" in Figure.kit.people[p[2]].slots else [])
			for q in l:
				var m := MeshInstance3D.new()
				m.mesh = load("res://people/%s-%s.res" % q)
				var tex: Array = m.mesh.get_meta("tex")
				for i in tex.size():
					var mt := ShaderMaterial.new()
					mt.shader = preload("res://shaders/doll.gdshader")
					mt.set_shader_parameter("tex", tex[i])
					mt.set_shader_parameter("lift", .1)
					if q[1] == "hair" and not own:
						Salon.paint(mt, p[1], p[2], "", "")
					if q[1] == "brow":
						mt.set_shader_parameter("tint", Salon.brow(p[2], ""))
					m.set_surface_override_material(i, mt)
				stage.add_child(m)
			for q in stage.get_children():
				(q as Node3D).rotation.y = .55
			box = AABB(Vector3(-.5, .62, -.5), Vector3(1., 1.06, 1.))
		elif p[0] == "look": # three things together, on you: whose head, top, bottom, shoes
			var props := (load("res://people/me.scn") as PackedScene).instantiate()
			var f := Figure.friend(p[1], props)
			for q in f.parts:
				f.parts[q].visible = false
			f.dress({top = p[2], bottom = p[3], shoes = p[4]})
			f.root.rotation.y = .35
			stage.add_child(f.root)
			box = AABB(Vector3(-.5, -.02, -.5), Vector3(1., 1.72, 1.))
		else:
			var from: String = Figure.kit.stand.get(p[1], p[1])
			var m := MeshInstance3D.new()
			m.mesh = load("res://people/%s-%s.res" % [from, p[0]])
			var tex: Array = m.mesh.get_meta("tex")
			for i in tex.size():
				var mt := ShaderMaterial.new()
				mt.shader = preload("res://shaders/doll.gdshader")
				mt.set_shader_parameter("tex", tex[i])
				mt.set_shader_parameter("lift", .1)
				m.set_surface_override_material(i, mt)
			m.rotation.y = .3
			stage.add_child(m)
			box = m.transform * m.mesh.get_aabb()
		var c := box.get_center()
		eye.size = maxf(box.size.x, box.size.y) * 1.08
		eye.position = c + Vector3(0, 0. if p[0] == "plan" else .35, 3.)
		eye.look_at(c)
		render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var im := get_texture().get_image()
		if im and not im.is_empty():
			(kept[key] as ImageTexture).set_image(im)
		for q in stage.get_children():
			stage.remove_child(q)
			q.queue_free()
	busy = false
