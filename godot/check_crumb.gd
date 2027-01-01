extends SceneTree
## 프리렌's five chapters (crumb.gd): both answers of each, getting up in the middle, every way of leaving at every press, what stays and for whom, what she says the
## next day; that the bread of a hundred is cut as you liked it at fourteen, and nothing is made up for a page that does not say.
##   godot --headless --path godot --script check_crumb.gd
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var b: Bond
var C: Crumb
const W := "frieren"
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
	return st.tales.body(w)
func room(w: String, k: int) -> String:
	return Crumb.ROOM[w][k]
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
	b.all()[w] = r
	st.marks()
func come(w: String, k := 14) -> void:
	m.end_talk()
	at(Vector2(0, 12))
	secs(.2)
	m.choose("day", "clear", true)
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
	var i := labels().find(Crumb.COLD[w][k])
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
var up := false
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
				if up and presses == 1: # got up meanwhile
					up = false
					at(Shop.base("bakery") + Vector2(3.9, -2.9))
					m.tick(.05)
					ok("first back on the seat: %s" % st.prompt, st.prompt == "옆에 앉기" and m.nearest() == ["story", "옆에 앉기"])
					m.doing("story")
					secs(.8)
					ok("and there you sit: %s" % st.prompt, C.seated() and st.mode == "press" and st.prompt != "옆에 앉기")
				if m.P.act == "sit":
					ok("E does it from the seat: %s, %s" % [st.prompt, m.nearest()], C.seated() and m.nearest() == ["story", st.prompt])
					m.doing("story")
					presses += 1
					idle = 0.
					continue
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
func signs() -> Array:
	return C.kept.map(func(n): return [str(n.name).rstrip("0123456789"), n.position, n.get_children().filter(func(q): return q is Label3D).map(func(q): return q.text)])
func _init() -> void:
	go.call_deferred()
func go() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	m.become("minseo")
	m.begin()
	st = m.story
	b = m.bond
	C = st.crumb
	st.stop()
	var bag := str(m.purse.mine().bag)
	for k: int in Crumb.TITLES[W]:
		var i: int = Bond.STEPS.find(k)
		for pick in 2:
			var name_ := "%d/%d" % [k, pick]
			m.become("minseo")
			fresh(W, k, pick)
			ok("%s: it opens, with a note of its own" % name_, st.ready(W) == k and st.note(W, k).length() > 10)
			come(W, k)
			up = pick == 1
			if not start(W, k):
				ok("%s: begun where it is played: '%s', %s" % [name_, m.shop.id, labels()], false)
				continue
			var had := C.kept.size()
			ok("%s: what the earlier ones left is there: %d" % [name_, had], had == [0, 1, 2, 3, 4][i])
			play(pick)
			ok("%s: to its end, %d lines" % [name_, heard.size()], not st.running() and int(st.rec(W).done) == i + 1 and st.pick_of(W, k) == pick and heard.size() >= 7 and not heard.any(func(l): return l.contains("{")))
			said[name_] = heard.duplicate()
			ok("%s: nothing is left hanging: %s" % [name_, [body(W).get("secret", false), m.talking, m.P.fig.prop, m.P.fig.clip, body(W).fig.prop, body(W).fig.clip, C.stand]], not body(W).get("secret", false) and not m.talking and m.P.fig.prop == null and m.P.fig.clip == "" and body(W).fig.prop == null and body(W).fig.clip == "" and C.stand == null)
			ok("%s: she sits where she sat" % name_, body(W).act == "sit" and body(W).p.distance_to(Shop.base("bakery") + Vector2(3.35, -4.)) < .1)
			ok("%s: the picture goes back" % name_, st.tales.eye_to == 0.)
			var lie := signs()
			ok("%s: one thing more, or one written further: %s" % [name_, lie], lie.size() == [1, 2, 3, 4, 4][i])
			st.marks()
			ok("%s: and it is there tomorrow" % name_, str(signs()) == str(lie))
			ok("%s: no other on the same day" % name_, st.ready(W) == 0)
			secs(3.)
			ok("%s: nothing of it is said the same day" % name_, st.after(W).is_empty())
			m.stop()
			m.P.act = "idle"
			secs(.5)
			ok("%s: you can get up and walk: %s" % [name_, m.P.p], foot(m.P.p))
			st.rec(W).day -= 1
			ok("%s: and the next day, once" % name_, st.after(W).size() == 2 and st.after(W)[1] == Crumb.AFTER[W][k][pick])
			m.end_talk()
			ok("%s: nothing out of your bag, nothing into it" % name_, str(m.purse.mine().bag) == bag)
			m.become("chaerin")
			ok("%s: and only for who was there" % name_, C.kept.is_empty())
			m.become("minseo")
			ok("%s: and there again" % name_, C.kept.size() == lie.size())
		ok("%d: two answers, two tales" % k, said.get("%d/0" % k) != said.get("%d/1" % k))
	# what you liked at fourteen is what is cut for you at a hundred: also when the others were answered otherwise, and when no page says it
	for first in [0, 1, -1]:
		for pick in 2:
			m.become("minseo")
			fresh(W, 100, 1)
			if first < 0:
				st.rec(W).picks.erase("14")
			else:
				st.rec(W).picks["14"] = first
			st.marks()
			come(W, 100)
			ok("it begins", start(W, 100))
			play(pick)
			var line: String = ["여기가 네 자리잖아.", "여기가 네 자리잖아.", "둘 다 잘라 왔어."][first]
			ok("cut as you like it (%d): %s" % [first, heard], heard.any(func(l): return l.contains(line)) and (first < 0 or heard.any(func(l): return l.contains(["끝부터", "가운데부터"][first]))) and heard.any(func(l): return l.contains("이제부터 알려고")) == (first < 0))
			ok("nothing is made up where nothing was said", C.kept.size() == (3 if first < 0 else 4))
			var names := signs().map(func(q): return q[2])
			ok("the day is written only when you asked for it: %s" % [names], names.any(func(l): return l.size() == 1 and str(l[0]).contains("/")) == (pick == 1 and first >= 0))
	# nine friends on nine cloths
	for f in m.FRIENDS:
		for pick in 2:
			m.become(f)
			fresh(W, 100, pick)
			st.marks()
			var l: Array = C.kept[3].get_children().filter(func(q): return q is Label3D)
			var mine_ := l.filter(func(q): return q.text == m.NAMES[f] and q.font_size > 100)
			ok("%s is on the cloth, the largest" % f, mine_.size() == 1 and l.all(func(q): return q == mine_[0] or q.font_size < mine_[0].font_size) and l.any(func(q): return q.text == "프리렌") == (pick == 1))
			b.all().erase(W)
	m.become("minseo")
	# leaving, at every press by every way
	for k: int in Crumb.TITLES[W]:
		for how in ["walk", "bed", "friend", "night"]:
			for quit_ in 5:
				m.become("minseo")
				fresh(W, k, 1)
				var had := C.kept.size()
				come(W, k)
				if not start(W, k):
					ok("%d can be begun again after '%s': %s %s" % [k, how, m.shop.id, labels()], false)
					continue
				play(quit_ % 2, quit_, how)
				m.become("minseo")
				if int(st.rec(W).done) > Bond.STEPS.find(k):
					break # it has not so many things to press: played out
				ok("%d left at %d by %s: nothing is written down, nothing left: %s" % [k, quit_, how, [st.running(), C.kept.size(), had, m.talking, C.stand, m.P.fig.clip, m.P.fig.prop, body(W).fig.clip, body(W).fig.prop, body(W).get("secret", false), st.tales.eye_to, st.rec(W).picks]], not st.running() and not st.rec(W).picks.has(str(k)) and C.kept.size() == had and not body(W).get("secret", false) and C.stand == null and st.tales.eye_to == 0. and m.P.fig.clip == "" and m.P.fig.prop == null and body(W).fig.clip in ["", "sip"] and body(W).fig.prop == null and not m.talking) # a sip from her own cup is what she does all day
	# not where it is not played
	m.become("minseo")
	fresh(W)
	at(Vector2(0, 12))
	m.choose("night", "clear", true)
	m.shop.hours(true)
	secs(.2)
	ok("by night she is asleep among her seasons", not st.tales.here(W) and not st.asks(W).any(func(o): return o[1] == "story"))
	# what stands about is in nobody's way, and the two of them on the seat neither
	for p in [Vector2(2.75, -2.75), Vector2(3.35, -3.1), Vector2(4.1, -3.1), Vector2(4.3, -2.6)]:
		ok("there is room at %s" % p, Place.stand(Shop.base("bakery") + p, .2))
	for k: int in Crumb.TITLES[W]:
		for l in [Crumb.NOTES[W][k], Crumb.COLD[W][k]] + Crumb.AFTER[W][k]:
			ok("on the paper: %s" % l, m.hud.breaths(l).size() == 1)
	print("asked %d problems %d" % [asked, bad])
	quit(int(bad > 0))
