extends SceneTree
## You walk out of a chapter in the middle of it: into a shop, a friend's house, a neighbour's door, bed, the title page. Nothing looks for a way between two
## houses, nobody takes over where the one before was going, every door and every other chapter is open again, and hers begins from its first word.
##   godot --headless --path godot --script check_stray.gd
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var worst := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func tick(n := 1) -> void:
	for i in n:
		var t := Time.get_ticks_msec()
		m.tick(.05)
		worst = maxi(worst, Time.get_ticks_msec() - t)
func at(p: Vector2) -> void:
	m.go(p)
	m.P.p = p
	m.P.act = "idle"
	tick()
func know(w: String, done := 0) -> void:
	m.bond.greet(w)
	var r: Dictionary = m.bond.of(w)
	r.n = 100
	r.reached = {}
	for k in [14, 30, 45, 60, 100]:
		r.said["story%d" % k] = Purse.day() - 3
	st.rec(w).done = done
	st.rec(w).day = -1
## On until the scene wants something that is not a word. False when it is over.
func on(pick := 0, n := 1200) -> bool:
	for i in n:
		if not st.running():
			return false
		tick()
		match st.mode:
			"talk":
				m.next_line()
			"ask":
				m.pick(pick)
			"press":
				if m.play.job.is_empty() and not m.talking:
					return true
	return st.running()
## Called once, and the lamb has answered.
func in_the_mist(pick: int) -> void:
	know("mongeul", 3)
	at(Story.HOME + Vector2(1.5, 1.))
	st.begin("mongeul")
	ok("the fourth chapter is running", st.running() and st.step_ == 60)
	on(pick)
	m.doing("story")
	for i in 400:
		tick()
		if st.mode == "press" and m.play.job.is_empty():
			break
		if st.mode == "until":
			m.P.p = Story.LOST[0] + Vector2(.5, .5)
	ok("and she runs behind you: '%s'" % st.prompt, st.heel and st.mode == "press" and st.flock.named("꼬마").act == "stay")
func over(what: String) -> void:
	ok(what + ": the chapter is laid by", not st.running() and st.walk == null and st.way.is_empty() and not st.heel and st.mist == 0. and not m.talking)
	ok(what + ": 꼬마 is with the others", st.flock.named("꼬마").act != "stay" and Flock.inside(st.flock.named("꼬마").p))
	ok(what + ": nothing of it is written down", int(st.rec("mongeul").done) == 3 and not st.rec("mongeul").picks.has("60") and st.ready("mongeul") == 60)
	ok(what + ": and she is not for your eyes alone", not st.mongeul().get("secret", false) and Shop.inside_at(st.mongeul().p) in ["", "loft"])
func finish(w: String, pick: int) -> void:
	for i in 9000:
		if not st.running():
			return
		tick()
		match st.mode:
			"talk": m.next_line()
			"ask": m.pick(pick)
			"press":
				if m.play.job.is_empty():
					if not st.press_at.call():
						for p in Story.LOST + [st.her().p + Vector2(1.2, .6), Vector2(-79.3, 30.6), st.flock.named("꼬마").p + Vector2(.9, .9)]:
							m.P.p = p
							if st.press_at.call():
								break
					m.doing("story")
			"until":
				if st.walk == null or st.heel:
					for p in Story.LOST + [Vector2(-79.3, 30.6), st.her().p + Vector2(1.2, .6), st.flock.named("꼬마").p + Vector2(.9, .9)]:
						m.P.p = p
						if st.test.call():
							break
	ok("%s: played to the end" % w, false)
func _init() -> void:
	run.call_deferred()
func run() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.stop()
	m.title.visible = false
	m.started = true
	st = m.story
	Purse.ahead = 10
	m.choose("day", "clear", true)
	tick(5)
	var who := ["minseo", "yuchan"]
	for pick in 2:
		m.become(who[pick])
		print("out of the mist, answer ", pick + 1)
		for way in ["bakery", "home", "nest", "title", "far", "bed"]:
			in_the_mist(pick)
			worst = 0
			Story.widest = 0
			match way:
				"bakery", "home":
					var k: String = "bakery" if way == "bakery" else m.homes.my_home()
					if way == "home":
						m.shop.lay_floor(k)
					at(m.shop.mats[k])
					tick(20)
				"nest": # at a neighbour's door while she waits behind you
					at(m.shop.doors.filter(func(d): return d.id == "prow")[0].out)
					st.nests.knock("prow")
					ok("the door is answered", m.play.job.size() > 0)
					tick(60)
				"title":
					m.title.open()
					tick(5)
				"far":
					at(Vector2(0., 6.))
					tick(5)
				"bed":
					m.nap.night(func(): pass)
					tick(90)
			ok("%s: no moment longer than another (%d ms, %d cells)" % [way, worst, Story.widest], worst < 900 and Story.widest < 25000)
			over(way)
			m.end_talk()
			m.nap.leave()
			m.nap.after = Callable()
			m.title.visible = false
			if way == "title":
				m.title.go("list")
				m.title.visible = false
			at(Vector2(0., 6.))
			tick(5)
		print("the words broken off beside her: she waits, and goes on")
		know("mongeul", 3)
		at(Story.HOME + Vector2(1.5, 1.))
		st.begin("mongeul")
		tick(3)
		m.end_talk()
		tick(3)
		ok("she waits for you", st.running() and st.mode == "press" and st.prompt == "이어서 듣기")
		at(Story.HOME + Vector2(9., 3.))
		tick(20)
		ok("a few steps are not leaving", st.running())
		at(Story.HOME + Vector2(1.5, 1.))
		finish("mongeul", pick)
		ok("and the chapter is done, once", int(st.rec("mongeul").done) == 4 and int(st.rec("mongeul").picks["60"]) == pick)
	print("another's chapter, straight after hers in the field")
	m.become("minseo")
	know("charong")
	for pace_ in [3, 40, 200]: # passed by, for so many moments
		know("mongeul", 5)
		m.bond.of("mongeul").story.coda = false
		st.rec("mongeul").done = 5
		at(Vector2(0., 6.))
		tick(3)
		ok("she has gone in among them", st.hung != null)
		at(st.mongeul().p + Vector2(4., 2.))
		tick(pace_)
		ok("and nobody else is given her way", st.walk == null and st.way.is_empty())
		st.rec("charong").done = 0
		at(Shop.base("tea") + Vector2(3.5, 1.2))
		m.shop.hours(true)
		tick(2)
		var her: Dictionary = st.tales.body("charong")
		ok("차롱 is in the tea house, and has something to tell", Shop.inside_at(her.p) == "tea" and st.ready("charong") == 14)
		Story.widest = 0
		worst = 0
		st.begin("charong")
		var inside := true
		for i in 1500:
			if not st.running() or st.mode == "press" and not m.talking:
				break
			tick()
			inside = inside and Shop.inside_at(her.p) == "tea" and her.p.distance_to(Shop.base("tea")) < 9.
			match st.mode:
				"talk": m.next_line()
				"ask": m.pick(0)
		ok("she keeps to her own room, and nothing stands still (%d ms)" % worst, inside and worst < 900 and st.mode == "press")
		at(Vector2(0., 6.))
		tick(5)
		ok("outside again, and it waits for another day", not st.running() and st.ready("charong") == 14)
		for q in m.crowd:
			ok("%s is somewhere one can be" % q.who, q.p.is_finite())
	print("no way at all")
	ok("none between two houses", st._round(Vector2(0., 6.), Shop.base("tea")).is_empty() and st._round(Shop.base("bakery"), Shop.base("tea")).is_empty() and st._round(Vector2(-70., 28.), Vector2(90., 46.)).is_empty() and st._round(Vector2(0., 6.), Vector2.INF).is_empty())
	print("asked %d problems %d" % [asked, bad])
	m.queue_free()
	await process_frame
	quit(1 if bad else 0)
