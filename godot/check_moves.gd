extends SceneTree
## godot --headless --path godot --script check_moves.gd : up and down every flight, and over ledges there and back
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		if bad < 25:
			print("BAD ", what)

func _init() -> void:
	seed(3)
	_go.call_deferred()

func walk(m, to: Vector2, most := 14.) -> bool: # straight there, as the mouse would send you
	var took := 0.
	while m.P.p.distance_to(to) > .3 and took < most:
		if m.P.goal == null and m.P.hop.is_empty():
			m.P.goal = to
			m.P.gt = 0.
			m.P.near = .15
			m.P.then = ""
		m.tick(.05, false)
		took += .05
	return m.P.p.distance_to(to) <= .3

func _go() -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	var runs := {}
	for s in Place.d.steps:
		if not runs.has(s[7]):
			runs[s[7]] = []
		runs[s[7]].append(s)
	for r in runs:
		var l: Array = runs[r]
		var a := Vector2(l[0][0], l[0][1]) - Vector2(l[0][2], l[0][3]) * .9
		var b := Vector2(l[-1][0], l[-1][1]) + Vector2(l[-1][2], l[-1][3]) * (.9 if int(r) != 900 else -.2) # the hall's end at its door
		for way in 2:
			var from := a if way == 0 else b
			m.P.p = from
			m.P.goal = null
			m.P.hop = {}
			m.tick(.05, true)
			var feet := 0
			var most := 0.
			var y: float = m.P.fig.root.position.y
			var before: float = m.P.fig.phase
			for s in (l if way == 0 else l.duplicate()):
				pass
			var pts := l.map(func(s): return Vector2(s[0], s[1]))
			if way == 1:
				pts.reverse()
			var fine := true
			for q in pts + [b if way == 0 else a]:
				var took := 0.
				while m.P.p.distance_to(q) > .22 and took < 3.:
					m.P.goal = q
					m.P.gt = 0.
					m.P.near = .1
					m.tick(.05, false)
					took += .05
					most = maxf(most, absf(m.P.fig.root.position.y - y))
					y = m.P.fig.root.position.y
				fine = fine and took < 3.
			ok("flight %d %s" % [r, ["up", "down"][way]], fine)
			ok("flight %d jolt %.2f" % [r, most], most < .27)
			feet = roundi((m.P.fig.phase - before) / PI)
			ok("flight %d: %d footfalls for %d steps" % [r, feet, l.size()], absi(feet - l.size()) <= 6)
	# ledges, all over the island
	var tried := 0
	var over := 0
	while tried < 160:
		var p := Vector2(randf_range(-150, 150), randf_range(-125, 90))
		if not Place.stand(p):
			continue
		var way := Vector2.from_angle(randf() * TAU)
		var to = Place.ledge(p, way, Place.walk_y(p.x, p.y))
		if to == null:
			continue
		tried += 1
		m.P.p = p
		m.P.goal = null
		m.P.hop = {t = 0., from = p, to = to, y0 = Place.walk_y(p.x, p.y), y1 = Place.walk_y(to.x, to.y)}
		m.tick(.05, true)
		var low := 9.
		while m.P.hop:
			m.tick(.03, false)
			low = minf(low, m.P.fig.root.position.y - Place.walk_y(m.P.p.x, m.P.p.y))
		ok("sinks into the bank %.2f at %s" % [low, p], low > -.22)
		var free := 0
		for i in 8:
			free += int(Place.slide(m.P.p, m.P.p + Vector2.from_angle(i * PI / 4) * .2, m.P.fig.root.position.y) != m.P.p)
		ok("landed stuck at %s" % to, free > 2 and m.P.p.distance_to(to) < .01)
		over += int(Place.ledge(to, -way, Place.walk_y(to.x, to.y)) != null or Place.slide(to, to - way * .2, Place.walk_y(to.x, to.y)) != to)
	ok("a way back from every ledge: %d of %d" % [over, tried], over == tried)
	# and at a walk, with nothing but a wish to be on the other side
	var went := 0
	var asked := 0
	while asked < 40:
		var p := Vector2(randf_range(-150, 150), randf_range(-125, 90))
		var way := Vector2.from_angle(randf() * TAU)
		if not Place.stand(p) or not Place.stand(p - way * .8):
			continue
		var to = Place.ledge(p, way, Place.walk_y(p.x, p.y))
		if to == null or Place.walk_y(to.x, to.y) - Place.walk_y(p.x, p.y) < .6 or not Place.stand(to + way * .3):
			continue
		asked += 1
		m.P.p = p - way * .5
		m.P.hop = {}
		m.P.goal = null
		m.tick(.05, true)
		went += int(walk(m, to, 4.) or m.P.p.distance_to(to) < 1.)
	ok("walked at a ledge and got over %d of %d" % [went, asked], went > asked * .8)
	print("over at a walk ", went, "/", asked)
	# off both ends of every bridge and pier, in three lanes, by your own legs: the edge of a deck is lower than the bank in places
	var lanes := 0
	var off := 0
	for s in Place.d.spans:
		var a := Vector2(s.a[0], s.a[1])
		var b := Vector2(s.b[0], s.b[1])
		var along := (b - a).normalized()
		for q in [[b, along], [a, -along]]:
			for o in [0., .45, -.45]:
				var side := Vector2(-along.y, along.x) * float(o)
				var to := Vector2.INF
				for k in [2.2, 1.6, 1.1]:
					if to == Vector2.INF and Place.stand(q[0] + q[1] * k + side, .3):
						to = q[0] + q[1] * k + side
				if to == Vector2.INF:
					continue
				lanes += 1
				m.P.p = q[0] - q[1] * 2. + side
				m.P.hop = {}
				m.P.push = 0.
				m.P.goal = null
				m.tick(.05, true)
				off += int(walk(m, to, 4.) or m.P.p.distance_to(to) < .7)
	ok("off the end of every deck: %d of %d" % [off, lanes], off >= lanes - 1)
	print("decks ", off, "/", lanes)
	print("flights ", runs.size(), " ledges ", tried, " problems ", bad)
	quit(int(bad > 0))
