extends SceneTree
## godot --headless --path godot --script check_hill.gd : on a slope the camera still sees you, however low you hold it, and nobody stands with a bank inside their shoulder
var bad := 0
var asked := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		if bad < 20:
			print("BAD ", what)

func _init() -> void:
	_go.call_deferred()

## Of four points up the body, how many the land hides.
static func hidden(eye: Vector3, feet: Vector3) -> int:
	var n := 0
	for up in [.2, .5, .8, 1.05]:
		var b := feet + Vector3(0, up, 0)
		var far := eye.distance_to(b)
		var i := .25
		while i < far - .3:
			var f := eye.lerp(b, i / far)
			if f.y < Place.ground(f.x, f.z) - .01:
				n += 1
				break
			i += .25
	return n

func _go() -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.c.wide = false
	for i in 3:
		m.tick(.05, true)
	seed(5)
	var spots := [Vector2(20, 18.5), Vector2(11, 15.5), Vector2(5, 14), Vector2(8, 17)] # either side of the pier, where it was first seen
	for q in spots:
		ok("the face of the bank is no place to stand: %s" % q, not Place.stand(q))
	spots = spots.map(func(q): return Place.free_near(q))
	while spots.size() < 90:
		var q := Vector2(randf_range(-180., 180.), randf_range(-150., 110.))
		if Place.stand(q) and absf(Place.ground(q.x + 3., q.y) - Place.ground(q.x - 3., q.y)) + absf(Place.ground(q.x, q.y + 3.) - Place.ground(q.x, q.y - 3.)) > .9:
			spots.append(q)
	# From the sea below, with the camera level, the brow of a bank hides the shins of whoever stands at its edge, as it should: so not at pitch 0 there
	var tot := {}
	var hid := {}
	var pier := spots.slice(0, 4)
	for p in spots:
		m.P.p = p
		m.P.fig.root.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
		for pit in [.1, .2, .25, .3, .36] if p in pier else [0., .1, .2, .25, .3, .36]:
			for k in 6:
				m.c.zoom = [7., 13.5, 20.][k % 3]
				m.c.dist = m.c.zoom
				m.c.pitch = pit
				m.c.yaw = k * TAU / 6.
				m.c.free = 99.
				for n in 2:
					m.move_cam(.05, true)
				if not m.P.fig.root.visible: # through your own eyes
					continue
				tot[pit] = tot.get(pit, 0) + 1
				if hidden(m.cam.position, m.P.fig.root.position) >= 2:
					hid[pit] = hid.get(pit, 0) + 1
					if pit > .15 and OS.get_cmdline_user_args():
						print([pit, m.c.zoom, snappedf(m.c.yaw, .01), p, "free", snappedf(m.c.free, .1), "lift", snappedf(m.c.lift, .01)])
	for pit in tot:
		print("pitch %.2f: half hidden %d of %d" % [pit, hid.get(pit, 0), tot[pit]])
		ok("pitch %.2f hides you %d times in %d" % [pit, hid.get(pit, 0), tot[pit]], hid.get(pit, 0) <= tot[pit] * (.01 if pit < .05 else .004))
	var inside := 0
	var face := 0
	var all := 0
	for i in 60000:
		var q := Vector2(randf_range(-190., 190.), randf_range(-160., 120.))
		if Place.ground(q.x, q.y) > -.2 and Place.stand(q):
			all += 1
			inside += int(Place.bank(q, Place.walk_y(q.x, q.y)) > Place.BANK)
			face += int(Place.steep(q, Place.walk_y(q.x, q.y)))
	ok("nobody stands with a bank in their shoulder: %d of %d" % [inside, all], all > 5000 and inside == 0)
	ok("nor on the face of one: %d" % face, face == 0)
	print("asked ", asked, " problems ", bad)
	m.free()
	quit(int(bad > 0))
