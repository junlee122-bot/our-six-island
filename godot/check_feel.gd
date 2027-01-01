extends SceneTree
## godot --headless --path godot --script check_feel.gd : everyone feels everything, standing and sitting; it ends, it breaks off, it spreads and it stops spreading
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		print("BAD ", what)

func _init() -> void:
	_go.call_deferred()

## How far a hand is from covering an eye, in the frame of the head.
func over_eye(f: Figure) -> bool:
	var h := f.sk.get_bone_global_pose(f.bone.head).affine_inverse()
	for s in ["L", "R"]:
		var q: Vector3 = h * (f.sk.get_bone_global_pose(f.bone["hand" + s]) * Vector3(0, -.05, .02)) + Vector3(0, .84, -.01)
		if absf(absf(q.x) - .154) < .09 and q.y > .985 and q.y < 1.12 and q.z > .1:
			return true
	return false

func _go() -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	var all: Array = [["(me)", m.P.fig], ["gabung", m.G.fig]]
	for q in m.crowd:
		all.append([q.who, q.fig])
	var n := 0
	var longest := 0.
	for q in all:
		var f: Figure = q[1]
		ok(q[0] + " has a face that can move", f.skull != null)
		for act in ["idle", "sit"]:
			f.pose = "cross"
			for i in 60:
				f.update(.03, 0., act, 0., .02, 0.)
			var seat_y: float = f.sk.get_bone_pose_position(f.bone.hips).y
			for k in Feel.ORDER:
				Feel.on(q[0], f, k, true)
				var over := 0.
				var most := 0.
				var top := 0.
				var i := 0
				while f.feel and i < 400:
					i += 1
					Feel.clock += .03
					f.update(.03, 0., act, 0., .02, 0.)
					over = over + .03 if over_eye(f) else 0.
					most = maxf(most, over)
					top = maxf(top, absf(f.sk.get_bone_pose_position(f.bone.hips).y - seat_y))
					ok("%s %s stays whole" % [q[0], k], f.sk.get_bone_global_pose(f.bone.handL).is_finite() and f.sk.get_bone_global_pose(f.bone.handR).is_finite())
				longest = maxf(longest, most)
				ok("%s %s %s ends" % [q[0], act, k], i < 400 and f.signs.is_empty())
				ok("%s %s %s covers the eyes %.2f s" % [q[0], act, k, most], most <= .3)
				if act == "sit":
					ok("%s stays on the ground for %s: %.3f" % [q[0], k, top], top < .03)
				for z in 25:
					f.blink = 3.
					f.update(.03, 0., act, 0., .02, 0.)
				ok("%s %s: the face is its own again" % [q[0], k], maxf(f.lids.x, f.lids.y) < .03 and f.lips == Vector4.ZERO or f.clip.begins_with("cam_")) # 담이 goes back to his camera, one eye shut
				n += 1
		for i in 40:
			f.update(.03, 0., "idle", 0., .02, 0.)
	print("feelings shown ", n, ", hand over an eye at most %.2f s" % longest)
	# Walking off lets go within a quarter of a second.
	for k in Feel.ORDER:
		m.P.fig.show_feel(k)
		for i in 20:
			m.P.fig.update(.03, 0., "idle", 0., .02, 0.)
		m.P.fig.feel_on = false
		for i in 9:
			m.P.fig.update(.03, 3., "idle", 0., .02, 0.)
		ok(k + " breaks off", m.P.fig.feel == "")
	# One cheer goes round the square once.
	m.alone = 9999.
	m.P.p = Vector2(1., 5.4)
	for i in 60:
		m.tick(.05, false)
	var got := {}
	m.doing("feel")
	ok("the row of faces opens", m.hud.moods.visible)
	m.doing("feel-hooray")
	ok("and closes", not m.hud.moods.visible)
	var times := {}
	for i in 260:
		m.tick(.05, false)
		for q in m.crowd + [{who = "gabung", fig = m.G.fig}]:
			if q.fig.feel == "hooray" and q.fig.feel_t < .001:
				times[q.who] = times.get(q.who, 0) + 1
	print("one cheer reached ", times.size(), " others")
	ok("a cheer spreads", times.size() >= 4)
	for w in times:
		ok(w + " cheers once", times[w] == 1)
	ok("and then it is over", m.catches.is_empty() and m.crowd.all(func(q): return q.fig.feel == ""))
	# Applause falls into one beat.
	m.doing("feel-clap")
	for i in 36:
		m.tick(.05, false)
	var gaps := []
	for q in m.crowd + [{who = "me", fig = m.P.fig}]:
		if q.fig.feel == "clap" and q.fig.feel_w > .99 and q.fig.feel_on and q.fig.w.hold < .01 and q.get("act", "idle") == "idle":
			gaps.append(q.fig.sk.get_bone_global_pose(q.fig.bone.handL).origin.x - q.fig.sk.get_bone_global_pose(q.fig.bone.handR).origin.x)
	print("clapping together: ", gaps.size(), ", hands apart ", gaps.min(), " to ", gaps.max())
	ok("one beat", gaps.size() >= 3 and gaps.max() - gaps.min() < .03)
	for i in 120:
		m.tick(.05, false)
	# Sadness turns heads.
	m.doing("feel-sad")
	var turned := 0
	for i in 40:
		m.tick(.05, false)
		turned = maxi(turned, m.care.size())
	print("turned toward a sad friend: ", turned)
	ok("somebody cares", turned > 0)
	for i in 120:
		m.tick(.05, false)
	# Sitting stays sitting; other doings end it; not in the middle of a talk.
	m.doing("rest")
	for i in 30:
		m.tick(.05, false)
	m.doing("feel-laugh")
	ok("laughing on the ground", m.P.act == "sit" and m.P.fig.feel == "laugh")
	m.stop()
	m.doing("feel-think")
	m.doing("dance")
	ok("dancing ends thinking", not m.P.fig.feel_on)
	m.stop()
	# What people say: how many of their lines carry a feeling.
	var felt := {}
	var dig := func(v, dig_: Callable) -> void:
		if v is String:
			var k := Feel.hear(v)
			if k:
				felt[k] = felt.get(k, 0) + 1
		elif v is Array:
			for q in v:
				dig_.call(q, dig_)
		elif v is Dictionary:
			for q in v.values():
				dig_.call(q, dig_)
	dig.call(Talk.WORDS, dig)
	print("lines that show on the face: ", felt)
	for q in m.crowd:
		if Talk.WORDS.has(q.who) and q.who != "gabung":
			m.P.p = q.p + Vector2(0, 1.2)
			m.doing("feel-shy")
			m.talk()
			ok("talking to %s puts feelings away" % q.who, m.talking and not m.P.fig.feel_on)
			for i in 6:
				m.tick(.05, false)
			m.next_line()
			m.feel("joy")
			ok("no making faces while they speak", not m.P.fig.feel_on)
			m.end_talk()
	print("problems ", bad)
	quit(1 if bad else 0)
