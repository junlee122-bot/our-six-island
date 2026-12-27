extends Node
## Test driver: godot --path . -- jobs.json  (each job sets things up, waits, saves a picture)
func _init() -> void:
	name = "Probe"
func _ready() -> void:
	var m := get_parent()
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	await get_tree().process_frame
	m.begin()
	m.hint_t = 0.
	m.hud.hint.visible = false
	for j in jobs:
		if j.has("q"):
			m.quality(int(j.q))
		if j.has("sky"):
			m.choose(j.sky[0], j.sky[1], true)
		if j.has("P"):
			m.P.p = Vector2(j.P[0], j.P[1])
			m.P.a = j.P[2]
			m.P.want = j.P[2]
		if j.has("G"):
			m.G.p = Vector2(j.G[0], j.G[1])
			m.G.a = j.G[2]
			m.G.want = j.G[2]
			m.G.wait = 999.
			m.G.goal = null
		if j.has("zoom"):
			m.c.zoom = j.zoom
			m.c.dist = j.zoom
		if j.has("pitch"):
			m.c.pitch = j.pitch
		if j.has("bare"):
			m.hud.visible = false
		m.hud.visible = not j.has("bare")
		m.c.wide = j.has("wide")
		if m.talking and not j.has("still"):
			m.end_talk()
		for g in j.get("gd", []): # calls on the game itself
			var e := Expression.new()
			if e.parse(g) != OK:
				print("cannot read ", g)
			e.execute([], m)
			if e.has_execute_failed():
				print("cannot do ", g, " ", e.get_error_text())
		if j.has("do"):
			m.doing(j.do)
		if j.has("snap"):
			m.started = true
		for kc in j.get("keys", []):
			_key(OS.find_keycode_from_string(kc), true)
		if j.has("pick"):
			m.pick(int(j.pick))
		if j.has("yaw"):
			m.c.yaw = j.yaw
		if j.has("cast"): # {phase, kind, t, steps}
			m.P.act = "fish"
			m.P.want = float(Place.shore(m.P.p, m.P.a))
			m.P.a = m.P.want
			m.sea.start(m.P.p, m.P.want)
			m.sea.skip(j.cast.phase, j.cast.get("kind", ""), j.cast)
		for q in j.get("wore", []):
			if q[0] == "who": # q[1] steps along the friends
				m.become(m.FRIENDS[posmod(m.FRIENDS.find(m.me.who) + int(q[1]), m.FRIENDS.size())])
			else:
				m.me[q[0]] = q[1]
				m.put_on(m.me)
		if j.has("bag"): # {beom, fish: [[kind, cm] ...], own: ["top:t_rib" ...]}
			m.purse.all.erase(m.me.who)
			m.purse.mine().beom = int(j.bag.get("beom", Purse.START))
			for q in j.bag.get("fish", []):
				m.purse.add(q[0], q[1])
			m.purse.mine().own = j.bag.get("own", [])
		if j.has("book"): # {mode, slot, rail, try: [[slot, id] ...], sel}
			m.started = true
			if m.book.visible:
				m.book.close()
			if j.book.has("who"):
				m.end_talk()
				m.talk()
				m.open_book(j.book.mode)
			else:
				m.open_book(j.book.mode)
			for q in ["slot", "rail", "sel"]:
				if j.book.has(q):
					m.book.set(q, j.book[q])
			for q in j.book.get("try", []):
				m.book._try(q[0], q[1])
			m.book.draw_all()
		if j.has("give"): # hands over what is in that pocket to whoever you are talking to
			m.open_book("gift")
			m.give(int(j.give))
		var crew: Array = [m.P.fig]
		for q in m.crowd:
			crew.append(q.fig)
		for q in j.get("crew", []):
			if q.has("wear"):
				crew[q.i].dress(q.wear)
			crew[q.i].weighing = q.has("weighing")
			if q.has("act") and q.i > 0:
				m.crowd[int(q.i) - 1].act = q.act
		for i in int(j.get("run", 0)): # time passes, nothing is drawn
			m.tick(float(j.get("dt", .033)), not j.has("soft"))
		var n := int(j.get("frames", 24))
		var t0 := Time.get_ticks_msec()
		for i in n:
			m.tick(float(j.get("dt", .033)), not j.has("soft"))
			for q in j.get("crew", []):
				var r: Node3D = crew[q.i].root
				r.position = Vector3(q.at[0], Place.walk_y(q.at[0], q.at[1]) + float(q.get("up", 0.)), q.at[1])
				r.rotation.y = q.at[2]
				if q.has("speed"):
					crew[q.i].update(float(j.get("dt", .033)), q.speed, q.get("pose", "idle"), 0., 0., 0.)
			if j.has("cam"):
				var gy := Place.walk_y(j.cam[3], j.cam[5])
				m.cam.attributes = null
				m.cam.look_at_from_position(Vector3(j.cam[0], gy + j.cam[1], j.cam[2]), Vector3(j.cam[3], gy + j.cam[4], j.cam[5]))
			await get_tree().process_frame
			if j.has("film"): # every picture kept; `film` steps of time between them
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/film-%s-%03d.png" % [j.out, j.name, i])
				for s in int(j.film) - 1:
					m.tick(float(j.get("dt", .033)), not j.has("soft"))
		for kc in j.get("keys", []):
			_key(OS.find_keycode_from_string(kc), false)
		if j.has("log"):
			print(j.log, " P=", m.P.p.snapped(Vector2(.01, .01)), " act=", m.P.act, " gab=", m.G.p.snapped(Vector2(.1, .1)), "/", m.G.act, " talk=", m.talking, " line=", m.hud.line.text, " btn=", m.hud.act.text if m.hud.act.visible else "-", " toast=", m.hud.toast.text if m.hud.toast.visible else "-", " picks=", m.hud.picks.visible, " me=", m.me, " press=", m.ground_at(m.cam.unproject_position(m.P.fig.root.position + Vector3(1, 0, 0))), " feet=", m.P.fig.root.position)
			continue
		if j.has("name"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(j.out + "/g-" + j.name + ".png")
		print(j.get("name", "-"), " ", (Time.get_ticks_msec() - t0) / n, "ms/frame ", m.P.p, " ", m.P.act, " line=", m.hud.line.text, " tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

func _key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
