extends SceneTree
## One bowl of soup for two (supper.gd): from the bed to the pot to the mat; both answers; broken off at every step, by every way of leaving; the soup sold
## or eaten elsewhere meanwhile; nobody else has eaten; the next day and the days after; and the mat itself, with room to walk round it.
##   godot --headless --path godot --script check_supper.gd
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var b: Bond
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
	return m.crowd.filter(func(q): return q.who == w)[0]
func know(w: String, n: int, more := {}) -> Dictionary:
	var r := Bond.fresh()
	r.n = n
	r.met = Purse.day() - 20
	r.last = Purse.day() - 1
	r.said = {known = 1}
	for k in [14, 30, 60, 100]:
		if n >= k:
			r.said[str(k)] = Purse.day() - 2
			r.reached[str(k)] = Purse.day() - 2
	r.merge(more, true)
	b.all()[w] = r
	return r
func hour(t: String, sky := "clear") -> void: # everybody where they belong, with you far away
	at(Vector2(0, 12))
	m.choose(t, sky, true)
	st.days.was = t # the hour begins now: nobody is out yet on something of their own (days.gd)
	st.days.beat = 0.
	m.shop.hours(true)
	m.guests.step(0., true)
	secs(.1)
func labels() -> Array:
	return m.shown.map(func(q): return q[1])
func read() -> String:
	var first: String = m.full
	for i in 14:
		if not m.talking or m.hud.picks.visible:
			break
		m.typed = m.full.length()
		m.next_line()
	return first
func say_to(w: String) -> String:
	at(body(w).p + Vector2(.9, .8) if Place.stand(body(w).p + Vector2(.9, .8), .25) else body(w).p + Vector2(.9, 0.))
	m.end_talk()
	m.talk_to(body(w))
	return read()
var sips := 0
func through(pick: int, quit := -1, how := "") -> int:
	var n := 0
	var was := ""
	for i in 3000:
		if not st.running() or st.mode == "home":
			break
		if st.mongeul().fig.clip == "sip" and st.mongeul().fig.cup and m.P.fig.cup and m.P.act == "sit" and st.mongeul().act == "sit":
			sips += 1
		var now := "%s %s %s" % [st.mode, m.full if st.mode == "talk" else "", st.prompt if st.mode == "press" else ""]
		if now != was and st.mode in ["talk", "ask", "press"]:
			was = now
			n += 1
			if n - 1 == quit:
				match how:
					"bed": st.stop()
					"title": m.title.open()
					"friend": m.become("chaerin")
					"walk": at(Vector2(0., 12.))
				secs(.3)
				return n
		match st.mode:
			"talk":
				m.typed = m.full.length()
				m.next_line()
			"ask":
				m.pick(pick)
			"press":
				var p: Vector2 = st.supper.at(.3, .55)
				if m.P.p.distance_to(p) > .1:
					ok("one can stand there", Place.stand(p, .2))
					at(p)
				m.tick(.05)
				ok("the button is there: %s %s" % [st.prompt, m.nearest()], m.nearest() == ["story", st.prompt])
				m.doing("story")
		m.tick(.05)
	return n
func soup(n: int) -> void:
	m.purse.mine().bag = [{k = "soup", n = n, cm = 0.}] if n else []
func have() -> int:
	return m.play.have("soup")
func _init() -> void:
	go.call_deferred()
func go() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.begin()
	m.title.visible = false
	st = m.story
	b = m.bond
	var S: Supper = st.supper
	var w := "mongeul"

	# ---- the mat, before anything is on it
	ok("the tray stands on the mat", S.tray.position.distance_to(S.mat.position) < 1.)
	for x in [-1., 0., 1.]:
		for z in [-.75, .28, .8]:
			if Vector2(x, z).distance_to(Vector2(0., -.42)) > .7:
				ok("one can walk on it %s" % Vector2(x, z), Place.stand(S.at(x, z), .28))
	var round_ := 0
	for i in 32:
		round_ += int(Place.stand(Supper.MAT + Vector2.from_angle(i * TAU / 32.) * 1.9, .3))
	ok("and all the way round it: %d of 32" % round_, round_ == 32)
	ok("no neighbour's road runs over it", Days.WAYS.ways.values().all(func(l): return range(1, l.size()).all(func(i): return Geometry2D.get_closest_point_to_segment(Supper.MAT, Vector2(l[i - 1][0], l[i - 1][1]), Vector2(l[i][0], l[i][1])).distance_to(Supper.MAT) > 2.)))

	# ---- from the bed to the pot
	m.become("seungjun")
	hour("day")
	m.purse.mine().bag = [{k = "carrot", n = 2, cm = 0.}]
	at(m.play.spots.kitchen.p + Vector2(0, .9).rotated(-m.play.spots.kitchen.a))
	for i in 3:
		m.play.pick_n = i
		if m.play._recipe(Play.COOK, "끓이기").begins_with("당근"):
			break
	m.doing("cook")
	secs(14.)
	ok("two carrots, one soup: %s" % [m.purse.mine().bag], have() == 1 and m.play.have("carrot") == 0)

	# ---- when you may ask
	hour("day")
	know(w, 13, {story = Story.clean({done = 1, day = Purse.day() - 5, picks = {"14": 0}})})
	ok("not before you know each other a little", not S.may(w))
	know(w, 20, {story = Story.clean({done = 1, day = Purse.day() - 5, picks = {"14": 0}})})
	ok("then you may", S.may(w))
	for q in [["day", "rain"], ["day", "snow"], ["night", "clear"]]:
		hour(q[0], q[1])
		ok("not by %s in %s" % q, not S.may(w))
	hour("day")
	soup(0)
	ok("not without soup", not S.may(w))
	know(w, 40, {story = Story.clean({done = 1, day = Purse.day() - 5, picks = {"14": 0}}), said = {"known": 1, "14": 1, "30": 1, "story14": 1}})
	soup(1)
	ok("a chapter of hers comes first (%d)" % st.ready(w), st.ready(w) == 30 and not S.may(w))

	# ---- both answers
	for pick in 2:
		m.become(["dowon", "minseo"][pick])
		hour("day" if pick == 0 else "dusk")
		know(w, 20, {story = Story.clean({done = 1, day = Purse.day() - 5, picks = {"14": 0}}), said = {"known": 1, "14": 1, "story14": 1}})
		soup(2)
		say_to(w)
		ok("the question is there: %s" % [labels()], labels().has("supper"))
		m.pick(labels().find("supper"))
		ok("and it begins", S.on and st.running() and have() == 2)
		sips = 0
		var n := through(pick)
		ok("to its end (%d), and you both ate sitting down (%d)" % [n, sips], not S.on and sips > 30 and S.times() == 1 and int(b.of(w).supper.pick) == pick and int(b.of(w).supper.day) == Purse.day())
		ok("one soup is gone, and only one", have() == 1)
		secs(16.)
		ok("she is back with her sheep, and nothing is left lying about", not st.running() and body(w).p.distance_to(Story.HOME) < .1 and not body(w).get("secret", false) and body(w).fig.cup == null and m.P.fig.cup == null and m.P.fig.prop == null and S.bowls.is_empty() and m.hud.bars[0].visible)
		ok("your own feet carry you", m.P.act in ["sit", "idle"])
		say_to(w)
		ok("once a day", not labels().has("supper"))
		m.end_talk()
		ok("read as it was written", JSON.stringify(Bond.clean(JSON.parse_string(JSON.stringify(b.all())))[w].supper) == JSON.stringify(b.of(w).supper))
		b.of(w).supper.day -= 1
		var l := say_to(w)
		ok("the next day she remembers: " + l, l == Supper.AFTER[pick])
		ok("and there is another soup: %s" % [labels()], labels().has("supper"))
		m.pick(labels().find("supper"))
		ok("she knows what you did: " + m.full, m.full == Supper.AGAIN[pick])
		n = through(1 - pick)
		ok("a second one, shorter (%d), and the first is still the first" % n, S.times() == 2 and int(b.of(w).supper.pick) == pick and have() == 0)
		secs(16.)
		b.of(w).supper.day -= 1
		l = say_to(w)
		ok("it is told once: " + l, l != Supper.AFTER[pick])
		m.end_talk()
	m.become("yuchan")
	ok("nobody else has eaten", not S.has())

	# ---- left half way
	for how in ["bed", "title", "friend", "walk"]:
		for quit in 9:
			m.become("dowon")
			m.title.visible = false
			hour("day")
			know(w, 20, {story = Story.clean({done = 1, day = Purse.day() - 5, picks = {"14": 0}}), said = {"known": 1, "14": 1, "story14": 1}})
			soup(1)
			at(Story.HOME + Vector2(1., 1.))
			S.begin(w)
			var n := through(quit % 2, quit, how)
			if n <= quit:
				secs(16.)
				break # it was over before that
			m.title.visible = false
			m.become("dowon")
			secs(.3)
			ok("%s at %d: the soup is still yours, and nobody has eaten" % [how, quit], have() == 1 and not S.has() and not st.running() and not S.on and S.bowls.is_empty() and m.P.fig.cup == null and m.P.fig.prop == null and body(w).fig.cup == null and not body(w).get("secret", false) and not m.talking)
	hour("day")
	know(w, 20, {story = Story.clean({done = 1, day = Purse.day() - 5, picks = {"14": 0}}), said = {"known": 1, "14": 1, "story14": 1}})
	soup(1)
	at(Story.HOME + Vector2(1., 1.))
	S.begin(w)
	for i in 3000:
		if st.mode == "ask":
			soup(0) # sold on another computer, say
		if not st.running():
			break
		match st.mode:
			"talk":
				m.typed = m.full.length()
				m.next_line()
			"ask":
				m.pick(0)
			"press":
				at(S.at(.3, .55))
				m.tick(.05)
				m.doing("story")
		m.tick(.05)
	ok("without soup it was no supper", not st.running() and not S.has() and have() == 0)
	for junk in [5, [], {}, {n = "x"}, {n = 3}, {n = 1, day = 5, pick = 7}, {n = -1, day = 4, pick = 0}]:
		var c := Supper.clean(junk)
		ok("nonsense is nothing: %s" % [junk], c.n == 0 and c.day == -1 and c.pick == -1)
	print("asked %d problems %d" % [asked, bad])
	quit(int(bad > 0))
