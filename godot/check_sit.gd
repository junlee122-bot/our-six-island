extends SceneTree
## godot --headless --path godot --script check_sit.gd : sit on every bench and on the ground, every way, everyone
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		print("BAD ", what)

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	var tried := 0
	for b in m.isle.info.marks.bench: # every bench: walk up, sit, get up, and still stand somewhere you can walk
		var side := Vector2(sin(b[3]), cos(b[3]))
		m.P.p = Vector2(b[0], b[2]) + side * .9
		m.doing("rest")
		ok("bench %s" % [b], m.P.act == "sit" and m.P.fig.pose == "chair")
		for i in 40:
			m.tick(.05, false)
		ok("on the plank", m.P.p.distance_to(Vector2(b[0], b[2])) < .62 and absf(angle_difference(m.P.a, b[3])) < .05)
		var g: Figure = m.P.fig
		for l in ["legL", "shinL", "legR", "shinR"]: # thighs lie on the planks, and the knees bend beyond the front one
			var at: Vector3 = g.sk.global_transform * g.sk.get_bone_global_pose(g.bone[l]).origin
			ok("%s over the planks %.2f" % [l, at.y - m.P.fig.root.position.y], at.y - m.P.fig.root.position.y > .53)
			if l.begins_with("shin"):
				ok("knee past the edge", (Vector2(at.x, at.z) - Vector2(b[0], b[2])).dot(side) > .33)
		m.doing("act")
		ok("up again", m.P.act == "idle")
		for i in 30:
			m.tick(.05, false)
		var free := 0
		for i in 8:
			free += int(Place.slide(m.P.p, m.P.p + Vector2.from_angle(i * PI / 4) * .2, m.P.fig.root.position.y) != m.P.p)
		ok("bench %s: ways out %d" % [b, free], free > 2)
		tried += 1
	m.P.p = Vector2(3, 8)
	for who in m.FRIENDS:
		m.become(who)
		m.doing("rest")
		ok(who + " sits their own way", m.P.fig.pose == Figure.FLOOR[who])
		for w in 4: # and the other three ways
			for i in 45:
				m.tick(.05, false)
			var f: Figure = m.P.fig
			for l in ["shinL", "shinR"]: # the sole hangs a shin's length under the knee
				var foot: Vector3 = f.sk.get_bone_global_pose(f.bone[l]) * Vector3(0, -.2, 0)
				ok("%s %s %s foot %.2f %s" % [who, f.pose, l, foot.y, f.p], foot.y > -.03 and foot.y < .3)
			var hips: float = f.sk.get_bone_global_pose(f.bone.hips).origin.y
			ok("%s %s hips %.2f" % [who, f.pose, hips], hips > .08 and hips < .2)
			tried += 1
			m.doing("rest")
		m.stop()
		for i in 20:
			m.tick(.05, false)
		ok(who + " stands", m.P.fig.w.sit < .01)
	print("sits ", tried, " problems ", bad)
	quit(int(bad > 0))
