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
const HOUR := {gabung = {14: "night", 30: "day", 45: "night", 60: "dusk", 100: "night"}, lux = {14: "day", 30: "day", 45: "day", 60: "night", 100: "day"}}
func room(w: String, k: int) -> String:
	return Beam.ROOM[w][k]
func fresh(w: String, k := 14, pick := 0) -> void: # near enough for chapter k, and the ones before it told
	var r := Bond.fresh()
	r.n = k
	r.met = Purse.day() - 20
	r.last = Purse.day() - 1
	r.said = {"known": 1}
	r.reached = {}
	var before := Bond.STEPS.filter(func(q): return q < k)
	for q in before + [k]:
		r.reached[str(q)] = Purse.day() - 9
	if before:
		r.story = {done = before.size(), day = Purse.day() - 5, picks = {}, note = before[-1]}
		for q in before:
			r.story.picks[str(q)] = pick
			r.said["story" + str(q)] = Purse.day() - 2
	for q in Beam.WHO:
		b.all().erase(q)
	b.all()[w] = r
	st.marks()
func come(w: String, k := 14) -> void:
	m.end_talk()
	at(Vector2(0, 12))
	secs(.2)
	m.choose(HOUR[w][k], "clear", true)
	st.days.was = m.sky.time
	st.days.beat = 0.
	m.shop.hours(true)
	secs(.3)
	at(m.shop.mats[room(w, k)] if room(w, k) else body(w).p + Vector2(.9, .9))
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
func start(w: String, k := 14) -> bool:
	talk(w)
	var i := labels().find(Beam.COLD[w][k])
	if i < 0:
		return false
	m.pick(i)
	secs(.1)
	return st.running()
func foot(q: Vector2) -> bool: # on the ground, on a floor, or on the planks of the pier
	return Place.stand(q, .2) or Place.span(q.x, q.y) and Place._ok(q, q, Place.walk_y(q.x, q.y), .2)
func spot() -> Vector2:
	if st.press_at.call() and foot(m.P.p): # where you are will do
		return m.P.p
	var c: Vector2 = Shop.base(m.shop.id) if m.shop.inside() else m.P.p
	for r in 60:
		for a in 12:
			var q := c + Vector2.from_angle(a * TAU / 12. + r * .3) * (r * .09)
			if Place.stand(q, .24) and (not m.shop.inside() or Shop.inside_at(q) == m.shop.id):
				m.P.p = q
				if st.press_at.call():
					return q
	return Vector2.INF
var heard: Array = []
var said := {}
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
## `-- tell gabung`, `-- leave lux`, `-- light`: a part of it, so that they can be run side by side. Nothing: all of it.
func part(q: String) -> bool:
	var l := OS.get_cmdline_user_args()
	return l.is_empty() or q in l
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
	for w in Beam.WHO.filter(func(q): return part("tell") and part(q)):
		for k: int in Beam.TITLES[w]:
			var i: int = Bond.STEPS.find(k)
			for pick in 2:
				var name_ := "%s %d/%d" % [w, k, pick]
				m.become("minseo")
				fresh(w, k, pick)
				ok("%s: it opens" % name_, st.ready(w) == k)
				ok("%s: with a note of its own" % name_, st.note(w, k).length() > 10 and not st.note(w, k).contains("{"))
				come(w, k)
				if not start(w, k):
					ok("%s: begun where it is played: '%s', %s" % [name_, m.shop.id, labels()], false)
					continue
				play(pick)
				ok("%s: to its end, %d lines" % [name_, heard.size()], not st.running() and int(st.rec(w).done) == i + 1 and st.pick_of(w, k) == pick and heard.size() >= 7 and not heard.any(func(l): return l.contains("{")))
				said[name_] = heard
				ok("%s: nothing is left hanging: %s" % [name_, [body(w).get("secret", false), m.talking, m.P.fig.prop, m.P.fig.clip, m.P.fig.cup, m.sky.scene, m.sky.scene_sky, B.place, st.beside]], not body(w).get("secret", false) and not m.talking and m.P.fig.prop == null and m.P.fig.cup == null and m.sky.scene == "" and m.sky.scene_sky == "" and B.place == null and not st.beside)
				var lie := B.things.map(func(n): return n.position)
				st.marks()
				ok("%s: what stays is what will be there tomorrow: %s | %s" % [name_, lie, B.things.map(func(n): return n.position)], lie.size() == B.things.size() and lie.size() > 0 and range(lie.size()).all(func(q): return B.things.any(func(n): return n.position.distance_to(lie[q]) < .3)))
				ok("%s: no other on the same day" % name_, st.ready(w) == 0)
				secs(3.)
				ok("%s: nothing of it is said the same day" % name_, st.after(w).is_empty())
				ok("%s: you can walk" % name_, foot(m.P.p) or m.P.act != "idle")
				ok("%s: and they are where the hour has them" % name_, w != "gabung" or m.G.post == {"night": "lens", "dusk": "light", "day": ""}[HOUR[w][k]] and (m.G.post == "" or Shop.inside_at(m.G.p) == m.G.post))
				st.rec(w).day -= 1
				ok("%s: and the next day, once" % name_, st.after(w).size() == 2 and st.after(w)[1] == Beam.AFTER[w][k][pick])
				m.end_talk()
				at(Vector2(0, 12))
				secs(1.)
				m.become("chaerin")
				ok("%s: and only for who was there" % name_, B.things.is_empty())
			ok("%s %d: two answers, two tales" % [w, k], said.get("%s %d/0" % [w, k]) != said.get("%s %d/1" % [w, k]))
	# leaving
	for w in Beam.WHO.filter(func(q): return part("leave") and part(q)):
		for k: int in Beam.TITLES[w]:
			var turn := 0
			for how in ["walk", "bed", "friend", "night"]:
				for quit in [turn % 3, 3 + turn % 2]:
					turn += 1
					m.become("minseo")
					fresh(w, k)
					var had := B.things.size()
					come(w, k)
					if not start(w, k):
						ok("%s %d can be begun again after '%s'" % [w, k, how], false)
						continue
					play(0, quit, how)
					m.become("minseo")
					if int(st.rec(w).done) > Bond.STEPS.find(k):
						continue # it has not so many things to press: played out
					ok("%s %d left at %d by %s: nothing is written down, nothing left: %s" % [w, k, quit, how, [st.running(), B.things.size(), had, m.talking, B.place, m.sky.scene, m.sky.scene_sky]], not st.running() and not st.rec(w).picks.has(str(k)) and B.things.size() == had and not body(w).get("secret", false) and B.place == null and m.sky.scene == "" and m.sky.scene_sky == "")
					m.end_talk()
	if not part("light"):
		print("asked %d problems %d" % [asked, bad])
		quit(int(bad > 0))
		return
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
		for k: int in Beam.TITLES[w]:
			for l in [Beam.NOTES[w][k], Beam.COLD[w][k]] + Beam.AFTER[w][k]:
				ok("on the paper: %s" % l, m.hud.breaths(l).size() == 1)
	print("asked %d problems %d" % [asked, bad])
	quit(int(bad > 0))
