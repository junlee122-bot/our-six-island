extends SceneTree
## 가붕's and 럭스's chapters (beam.gd), as many as are built: when each opens and where, both answers, every way of leaving in the middle, what stays and
## for whom, what they say the next day; that the great light says what was agreed on, once a night; and that no line stands over the edge of the paper.
##   godot --headless --path godot --script check_beam.gd
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var b: Bond
var B: Beam
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func secs(t: float) -> void:
	for i in int(t / .05):
		m.tick(.05)
func at(p: Vector2) -> void:
	m.go(p)
	m.P.p = p
	m.P.act = "idle"
	m.shop.going = {}
func body(w: String) -> Dictionary:
	return B.him() if w == "gabung" else st.tales.body(w)
func fresh(w: String) -> void: # near enough, and nothing told yet
	var r := Bond.fresh()
	r.n = 14
	r.met = Purse.day() - 20
	r.last = Purse.day() - 1
	r.said = {"known": 1}
	r.reached = {"14": Purse.day() - 3}
	for q in Beam.WHO:
		b.all().erase(q)
	b.all()[w] = r
	st.marks()
func come(w: String, hour := "") -> void:
	m.end_talk()
	at(Vector2(0, 12))
	secs(.2)
	m.choose(hour if hour else "night" if w == "gabung" else "day", "clear", true)
	st.days.was = m.sky.time
	st.days.beat = 0.
	m.shop.hours(true)
	secs(.3)
	var k: String = Beam.ROOM[w][14]
	at(m.shop.mats[k])
	secs(.3)
func labels() -> Array:
	return m.hud.picks.get_children().filter(func(q): return q.visible).map(func(q): return q.text)
func talk(w: String) -> void:
	m.talk_to(body(w))
	for i in 14:
		if not m.talking or m.hud.picks.visible:
			break
		m.typed = m.full.length()
		m.next_line()
func start(w: String) -> bool:
	talk(w)
	var i := labels().find(Beam.COLD[w][14])
	if i < 0:
		return false
	m.pick(i)
	secs(.1)
	return st.running()
func spot() -> Vector2:
	var c: Vector2 = Shop.base(m.shop.id)
	for r in 60:
		for a in 12:
			var q := c + Vector2.from_angle(a * TAU / 12. + r * .3) * (r * .09)
			if Place.stand(q, .24) and Shop.inside_at(q) == m.shop.id:
				m.P.p = q
				if st.press_at.call():
					return q
	return Vector2.INF
var heard: Array = []
var dark: Array = [] # what the light did, as [seconds from the first, dark or not]
func play(pick: int, quit := -1, how := "") -> void:
	heard = []
	var presses := 0
	var idle := 0.
	for i in 6000:
		if not st.running():
			return
		m.tick(.05)
		idle += .05
		if idle > 25.:
			ok("it goes on: %s '%s'" % [st.mode, st.prompt], false)
			st.stop()
			return
		match st.mode:
			"talk":
				if m.talking:
					m.typed = m.full.length()
					if heard.is_empty() or heard[-1] != m.full:
						heard.append(m.full)
					m.next_line()
					idle = 0.
			"ask":
				ok("two answers: %s" % [labels()], labels().size() == 2)
				m.pick(pick)
				idle = 0.
			"press":
				if presses == quit:
					match how:
						"walk": at(Vector2(0, 12))
						"bed": st.stop()
						"friend": m.become("chaerin")
						"night":
							m.nap.night(func(): pass)
							secs(6.)
							m.nap.rise()
							m.nap.leave()
					secs(1.5)
					return
				var q := spot()
				ok("somewhere to stand for '%s'" % st.prompt, q != Vector2.INF)
				if q == Vector2.INF:
					st.stop()
					return
				at(q)
				m.tick(.05)
				ok("and it is what E does there: %s, %s" % [st.prompt, m.nearest()], m.nearest() == ["story", st.prompt])
				m.doing("story")
				presses += 1
				idle = 0.
func signal_() -> Array: # how long each darkness is, watched from the island
	var l: Array = []
	var was := false
	for i in 60:
		m.tick(.05)
		var d: bool = m.sky.flick < .5
		if d and not was:
			l.append(0.)
		if d:
			l[-1] += .05
		was = d
	return l.map(func(q): return snappedf(q, .05))
func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	m.become("minseo")
	m.begin()
	st = m.story
	b = m.bond
	B = st.beam
	st.stop()
	for w in Beam.WHO:
		for pick in 2:
			m.become("minseo")
			fresh(w)
			ok("%s: it opens" % w, st.ready(w) == 14)
			ok("%s: with a note of its own" % w, st.note(w, 14).length() > 10 and not st.note(w, 14).contains("{"))
			come(w)
			ok("%s: begun where it is played: %s" % [w, m.shop.id], start(w))
			play(pick)
			ok("%s/%d: to its end, %d lines" % [w, pick, heard.size()], not st.running() and int(st.rec(w).done) == 1 and st.pick_of(w, 14) == pick and heard.size() >= 7 and not heard.any(func(l): return l.contains("{")))
			ok("%s/%d: nothing is left hanging" % [w, pick], not body(w).get("secret", false) and not m.talking and m.P.fig.prop == null and m.P.fig.clip in ["", "drawer"] and B.things.size() == 1)
			ok("%s/%d: no second one yet" % [w, pick], st.ready(w) == 0)
			secs(1.)
			ok("%s/%d: nothing of it is said the same day" % [w, pick], st.after(w).is_empty())
			st.rec(w).day -= 1
			ok("%s/%d: and the next day, once" % [w, pick], st.after(w).size() == 2 and st.after(w)[1] == Beam.AFTER[w][14][pick])
			m.end_talk()
			at(Vector2(0, 12))
			secs(1.)
			var n: Node3D = B.things[0]
			ok("%s/%d: what stays is in the room: %s" % [w, pick, n.position], Shop.inside_at(Vector2(n.position.x, n.position.z)) == Beam.ROOM[w][14])
			m.become("chaerin")
			ok("%s/%d: and only for who was there" % [w, pick], B.things.is_empty())
	# leaving
	for w in Beam.WHO:
		for how in ["walk", "bed", "friend", "night"]:
			for quit in 2:
				m.become("minseo")
				fresh(w)
				come(w)
				if not start(w):
					ok("%s can be begun again after '%s'" % [w, how], false)
					continue
				play(0, quit, how)
				m.become("minseo")
				ok("%s left at %d by %s: nothing is written down, nothing left: %s" % [w, quit, how, [st.running(), B.things.size(), m.talking]], not st.running() and int(st.rec(w).done) == 0 and B.things.is_empty() and not body(w).get("secret", false))
				m.end_talk()
	# not where it is not played
	for q in [["gabung", "day"], ["lux", "night"]]:
		m.become("minseo")
		fresh(q[0])
		m.end_talk()
		at(Vector2(0, 12))
		secs(.2)
		m.choose(q[1], "clear", true)
		m.shop.hours(true)
		at(body(q[0]).p + Vector2(.6, .6))
		secs(.2)
		ok("%s by %s: not here, not now" % q, not B.here(q[0]) and not st.asks(q[0]).any(func(o): return o[0] == Beam.COLD[q[0]][14]))
	# the great light
	at(Vector2(0, 12))
	m.shop.wink = 2.98
	var three := signal_()
	ok("three times, as ever: %s" % [three], three.size() == 3 and three.all(func(q): return absf(q - .45) < .11))
	for a in 2:
		m.become("minseo")
		fresh("gabung")
		st.rec("gabung").merge({done = 1, day = Purse.day() - 1, picks = {"14": a}}, true)
		st.marks()
		B.greeted = -1
		m.choose("night", "clear", true)
		at(Vector2(0, 12))
		m.end_talk()
		secs(5.)
		ok("not at once", B.greeted == -1 and m.shop.wink <= 0.)
		for i in 100:
			m.tick(.05)
			if m.shop.wink > 0.:
				break
		var l := signal_()
		ok("what was agreed on: %s" % [l], l.size() == 2 and (l[1] > l[0] * 2.5 if a == 0 else absf(l[0] - l[1]) < .11))
		secs(30.)
		ok("once a night", m.shop.wink <= 0. and B.greeted == Purse.day())
	m.choose("day", "clear", true)
	B.greeted = -1
	secs(12.)
	ok("not by day", B.greeted == -1)
	for w in Beam.WHO:
		for l in [Beam.NOTES[w][14], Beam.COLD[w][14]] + Beam.AFTER[w][14]:
			ok("on the paper: %s" % l, m.hud.breaths(l).size() == 1)
	print("asked %d problems %d" % [asked, bad])
	quit(int(bad > 0))
