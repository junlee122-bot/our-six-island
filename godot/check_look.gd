extends SceneTree
## godot --headless --path godot --script check_look.gd : look every way, sky and ground, from all over the island, standing and sitting; the camera never ends up under anything
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		if bad < 30:
			print("BAD ", what)

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.c.wide = false
	seed(7)
	var spots: Array = [Vector2(3, 8)]
	for b in m.isle.info.marks.bench:
		spots.append(Vector2(b[0], b[2]) + Vector2(sin(b[3]), cos(b[3])) * .9)
	while spots.size() < 70:
		var q := Vector2(randf_range(-150., 150.), randf_range(-130., 100.))
		if Place.stand(q):
			spots.append(q)
	var looks := 0
	for i in spots.size():
		m.P.p = spots[i]
		m.P.slip = Vector2.ZERO
		if i > 0 and i < 19:
			m.doing("rest")
		for k in 5:
			var yaw := k * TAU / 5.
			for pit in [-1.25, -.5, 0., .25, 1.45]:
				m.c.yaw = yaw
				m.c.pitch = 0.
				m.look_about(Vector2(0, pit / .0032))
				for n in 2:
					m.tick(.05, true)
				var at: Vector3 = m.cam.position
				var floor_ := maxf(Place.top(at.x, at.z), Place.water(at.x, at.z))
				ok("%s yaw %.1f pitch %.2f is under something: %.2f < %.2f" % [spots[i], yaw, pit, at.y, floor_], at.y > floor_ + .02 or at.distance_to(m.P.fig.root.position + Vector3(0, 1.03, 0)) < .2) # or it is their own eyes, under an eave
				if pit < -.3:
					ok("%s yaw %.1f pitch %.2f sees the sky: %.2f" % [spots[i], yaw, pit, m.cam.rotation.x], m.cam.rotation.x > -pit - .15)
				looks += 1
		m.stop()
	m.look_about(Vector2(0, 9999))
	ok("no further than straight down", m.c.pitch <= 1.45)
	print("looks ", looks, " problems ", bad)
	quit(int(bad > 0))
