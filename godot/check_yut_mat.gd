extends RefCounted
## The mat itself: whole games against 예림이, played by the buttons; getting up half way; by day nobody is there. Called by check_yut.gd.
func run(c: SceneTree) -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	c.root.add_child(m)
	await c.process_frame
	await c.process_frame
	m.G.wait = 1e6
	m.begin()
	var y: YutTable = m.yut
	var secs := func(t: float) -> void:
		for i in int(t / .05):
			m.tick(.05, false)
	m.choose("night", "clear", true)
	secs.call(.2)
	var her: Dictionary = y._her()
	c.ok("in the evening she is in the 놀이집", Shop.inside_at(her.p) == "playhouse")
	m.go(Shop.base("playhouse") + Vector2(-.75, 1.85))
	secs.call(1.)
	c.ok("the button says so: %s" % [m.nearest()], m.nearest()[0] == "yut")
	m.doing("yut")
	secs.call(1.)
	c.ok("both sit", y.on and not y.alone and y.phase == "ready" and her.act == "sit" and m.P.act == "sit")
	y.begin(2)
	var won := [0, 0]
	var wrong := 0
	for game in 6:
		var n := 0
		while y.phase != "over" and n < 12000:
			n += 1
			m.tick(.05, false)
			if y.phase == "aim" and y.g.turn == 0 and y.t > .2:
				if y.power < 0.:
					y._hold(true)
				elif y.power > .3:
					y._hold(false)
			elif y.phase == "choose" and y.g.turn == 0 and y.opts.size() > 1 and y.t > .2:
				if y.list.get_child_count() != y.opts.size() or y.rings.size() != y.opts.size():
					wrong += 1
				y.choose(n % y.opts.size())
			if y.phase == "aim" and y.t > 1. and y.power < 0.: # they stand where the rules say
				for s in 2:
					for i in y.men[s].size():
						var mark := Yut.at(y.g.men[s][i])
						var to: Vector3 = YutTable._tray(s, i, mark == Yut.DONE) if mark in [Yut.HOME, Yut.DONE] else YutTable.spot(mark)
						if y.men[s][i].position.distance_to(to) > .12:
							wrong += 1
		if y.phase != "over":
			c.ok("a game that stood still at %s, turn %s" % [y.phase, y.g.turn], false)
			break
		won[y.g.won] += 1
		if game == 0:
			c.ok("the end is said: %s / %s" % [y.big.text, y.say.text], y.big.text != "", true)
		y._ready_()
		y.begin(4 if game % 3 == 1 else 2)
	c.ok("six games to the end, won %s; every man on his mark, every choice shown: %d wrong" % [won, wrong], won[0] + won[1] == 6 and wrong == 0, true)
	for i in 4: # what the sticks show is what was thrown
		y.let_go(.5)
		var s: Array = y.fell.duplicate()
		while y.phase == "fly":
			m.tick(.05, false)
		c.ok("the sticks lie as they fell", range(4).all(func(k): return absf(cos(y.rods[k].n.rotation.x) - (1. if s[k] else -1.)) < .01))
		if y.phase != "aim":
			y.phase = "aim"
			y.g = Yut.fresh(2)
			y._clear()
	y.stand()
	secs.call(1.)
	c.ok("up again, half way: she stands where she stood, and so do you", not y.on and her.act != "sit" and her.p.distance_to(Shop.base("playhouse") + YutTable.STAND) < .1 and m.P.act == "idle" and Place.stand(m.P.p, .2) and m.hud.bars.all(func(b): return b.visible) and y.near < .3)
	c.ok("nothing is left on the mat", y.rods.is_empty() and y.get_children().filter(func(n): return not n.is_queued_for_deletion()).is_empty())
	m.choose("day", "clear", true)
	m.shop.hours(true)
	secs.call(.2)
	c.ok("by day she is on the square, or at home every other day", Nests.where(m, "jeong") in ["", "plum"] and her.p.distance_to(Nests.spot(m, "jeong", Nests.where(m, "jeong"))[0]) < .1)
	m.doing("yut")
	secs.call(.5)
	c.ok("alone one may still throw", y.on and y.alone and y.phase == "aim")
	for i in 5:
		y._hold(true)
		secs.call(.4)
		y._hold(false)
		secs.call(1.8)
		c.ok("a word for it: %s" % y.big.text, y.big.text != "" and y.phase == "aim")
	m.stop() # something else gets you up
	secs.call(.2)
	c.ok("and that ends it too", not y.on)
	# it grows dark while you are in there
	m.choose("dusk", "clear", true)
	secs.call(.3)
	c.ok("she comes in at the door", Shop.inside_at(her.p) == "playhouse" and her.p.distance_to(m.shop.mats.playhouse) < 1.2)
	var last: Vector2 = her.p
	var jump := 0.
	for i in 200:
		m.tick(.05, false)
		jump = maxf(jump, her.p.distance_to(last))
		last = her.p
	c.ok("and walks to her place, no jump: %.2f" % jump, her.p.distance_to(Shop.base("playhouse") + YutTable.STAND) < .1 and jump < .1 and m.shop.coming.is_empty())
	m.go(Vector2(1., 6.5))
	secs.call(.3)
	# the steps of the hall
	for b in m.isle.info.marks.perch:
		m.P.p = Vector2(b[0], b[2]) + Vector2(0, .45)
		m.doing("rest")
		c.ok("a seat on the steps %s" % [b], m.P.act == "sit" and m.P.fig.pose == "chair")
		secs.call(2.)
		c.ok("on it", m.P.p.distance_to(Vector2(b[0], b[2])) < .1 and absf(m.P.fig.seat - b[4]) < .01 and absf(m.P.fig.root.position.y + b[4] - b[1] - 0.) < .45)
		m.doing("act")
		secs.call(1.)
		var free := range(8).filter(func(i): return Place.slide(m.P.p, m.P.p + Vector2.from_angle(i * PI / 4) * .2, m.P.fig.root.position.y) != m.P.p).size()
		c.ok("and up, with a way on: %d" % free, m.P.act == "idle" and free > 2)
	m.shop.ring_bell()
	secs.call(.5)
	c.ok("the bell swings", m.shop.bell != null and not m.shop.bell.transform.is_equal_approx(Transform3D.IDENTITY))
	secs.call(8.)
	c.ok("and hangs still again", m.shop.bell.transform.is_equal_approx(Transform3D.IDENTITY))
	m.queue_free()
