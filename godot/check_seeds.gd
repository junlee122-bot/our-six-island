extends SceneTree
## 나세라's ten chapters (seeds.gd): five for any friend and five with 호현 alone. When each opens, both answers of each, every way of leaving in the middle,
## what stays afterwards and for whom, what she says the next day; that neither row is ever taken for the other; and what may never be said in them.
##   godot --headless --path godot --script check_seeds.gd [-- story | duet | leave | two]
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var b: Bond
var S: Seeds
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
func her() -> Dictionary:
	return S.body()
## As if the first `i` chapters had been lived through, all with the same answer.
func before(i: int, pick: int, days := 5) -> void:
	var way := st.route("nasera")
	var r := Bond.fresh()
	r.n = 100
	r.met = Purse.day() - 60
	r.last = Purse.day() - 1
	r.said = {"invited": 1, "known": 1}
	for k in Story.steps(way) + Bond.STEPS:
		r.said[str(k)] = 1
		r.reached[str(k)] = 1
	var o := {done = i, day = Purse.day() - days if i else -1, picks = {}, note = 0}
	for j in i:
		o.picks[str(Story.steps(way)[j])] = pick
		r.said[way + str(Story.steps(way)[j])] = Purse.day() - 2
	r[way] = o
	b.all()["nasera"] = r
	st.marks()
func come(k: int) -> void: # to where she is, at an hour when she is there
	m.end_talk()
	at(Vector2(0, 12))
	secs(.2) # nobody goes while you are in their room
	m.choose("day" if S.room_for(k) == "seed" else "night", "clear", true)
	st.days.was = m.sky.time
	st.days.beat = 0.
	m.shop.hours(true)
	secs(.3)
	at(m.shop.mats[S.room_for(k)])
	secs(.3)
	m.talk_to(her())
	read()
func read() -> void:
	for i in 14:
		if not m.talking or m.hud.picks.visible:
			break
		m.typed = m.full.length()
		m.next_line()
func labels() -> Array:
	return m.hud.picks.get_children().filter(func(q): return q.visible).map(func(q): return q.text)
func start(k: int) -> bool:
	come(k)
	var l := labels()
	var i := l.find(S.cold(k))
	if i < 0:
		return false
	m.pick(i)
	secs(.1)
	return st.running()
var heard: Array = []
var presses := 0
var places := {}
func spot() -> Vector2: # somewhere one can stand and press
	var c: Vector2 = Shop.base(m.shop.id) if m.shop.inside() else her().p
	for r in 60:
		for a in 12:
			var q := c + Vector2.from_angle(a * TAU / 12. + r * .3) * (r * .09)
			if Place.stand(q, .24) and (not m.shop.inside() or Shop.inside_at(q) == m.shop.id):
				m.P.p = q
				if st.press_at.call():
					return q
	return Vector2.INF
## Plays it to its end, or until `quit` presses, and then goes away by `how`.
func play(pick: int, quit := -1, how := "") -> void:
	heard = []
	presses = 0
	var idle := 0.
	for i in 6000:
		if not st.running() or st.mode == "home":
			secs(.3)
			return
		m.tick(.05)
		idle += .05
		if idle > 25.:
			ok("it goes on: %s '%s' at %d" % [st.mode, st.prompt, st.step_], false)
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
				if st.step_ == 100 and S.cover:
					rain("under it")
				ok("two answers at %d: %s" % [st.step_, labels()], labels().size() == 2)
				heard.append_array(labels())
				m.pick(pick)
				idle = 0.
			"press":
				if st.prompt.begins_with("우산"):
					secs(.4)
					rain("waiting")
				if presses == quit:
					match how:
						"walk": at(Vector2(0, 12))
						"bed": st.stop()
						"title": m.title.open()
						"friend": m.become("chaerin")
						"night": m.nap.night(func(): pass)
					secs(1.5)
					if how == "title":
						m.title.visible = false
					if how == "night":
						secs(6.)
						m.nap.rise()
						m.nap.leave()
					return
				var q := spot()
				ok("somewhere to stand for '%s' at %d" % [st.prompt, st.step_], q != Vector2.INF)
				if q == Vector2.INF:
					st.stop()
					return
				at(q)
				m.tick(.05)
				ok("and it is what E does there: %s, %s" % [st.prompt, m.nearest()], m.nearest() == ["story", st.prompt])
				m.doing("story")
				presses += 1
				if presses > 40:
					ok("it does not ask for the same for ever: %s, %s" % [st.prompt, heard.slice(-2)], false)
					st.stop()
					return
				idle = 0.
## Under the umbrella: by the tree itself, one over both of you, or one each, held by a hand, and nobody's own opened above it.
func rain(when: String) -> void:
	var t: Vector3 = S.things.tree.position
	ok("%s: it is that tree and no other spot: %s" % [when, S.where], S.where != null and Vector2(t.x, t.z).distance_to(S.where - Vector2(-.1, 1.15)) < .01)
	var own := [m.P.fig, her().fig].filter(func(f): return f.parts.umbrella.visible).size()
	var up := ["umbrella", "umbrella2"].filter(func(k): return S.things.has(k))
	ok("%s: umbrellas %s, and %d of their own" % [when, up, own], own == 0 and up.size() == (2 if S.apart and when == "under it" else 1))
	for k in up:
		var f: Figure = her().fig if k == "umbrella" else m.P.fig
		var n: Node3D = S.things[k]
		var h := f.palm("R")
		ok("%s: %s is in a hand: %.2f off" % [when, k, Vector2(h.x - n.position.x, h.z - n.position.z).length()], Vector2(h.x - n.position.x, h.z - n.position.z).length() < .09 and h.y > n.position.y - .15 and h.y < n.position.y + .3)
		for o in [m.P, her()] if up.size() == 1 and when == "under it" else []:
			ok("%s: it reaches over both" % when, Vector2(o.p.x - n.position.x, o.p.y - n.position.z).length() < .6)
func clean_(what: String) -> void:
	ok("%s: no umbrella is held on to" % what, not S.cover and not st.beside and not m.P.fig.brace.has("handR") and not her().fig.brace.has("handR"))
	ok("%s: nothing is left hanging %s" % [what, [her().get("secret", false), m.sky.scene, m.sky.scene_sky, S.hand, S.where, S.sheet, m.P.fig.cup, m.P.fig.prop, S.gust, st.tales.eye_to]], not her().get("secret", false) and m.sky.scene == "" and m.sky.scene_sky == "" and not S.hand and S.where == null and S.sheet == null and m.P.fig.cup == null and m.P.fig.prop == null and S.gust == 0. and st.tales.eye_to == 0.)
	for n in ["bags", "unsent", "page", "umbrella", "umbrella2"]:
		ok("%s: no %s lying about" % [what, n], not S.things.has(n))
	secs(2.)
	ok("%s: and it is light" % what, S.dim < .01)
	if m.P.act == "idle":
		ok("%s: you can walk" % what, Place.stand(m.P.p, .2))
func all(way: String) -> void:
	var l := Story.steps(way)
	for i in l.size():
		var k: int = l[i]
		for pick in 2:
			before(i, pick)
			ok("%s %d opens" % [way, k], st.ready("nasera") == k)
			ok("%s %d: a note of its own" % [way, k], st.note("nasera", k).length() > 10 and b.letter({w = "nasera", k = "note%d" % k})[0] == st.note("nasera", k))
			if not start(k):
				ok("%s %d can be begun: %s, in %s, she is %s %s, ready %d" % [way, k, labels(), m.shop.id, her().p, Shop.inside_at(her().p), st.ready("nasera")], false)
				continue
			play(pick)
			ok("%s %d/%d is played to its end (%d lines, %d presses)" % [way, k, pick, heard.size(), presses], int(st.rec("nasera").done) == i + 1 and int(st.rec("nasera").picks[str(k)]) == pick and presses > 0 and heard.size() >= 5)
			secs(3.)
			clean_("%s %d/%d" % [way, k, pick])
			ok("%s %d: not the next one on the same day" % [way, k], st.ready("nasera") == 0)
			ok("%s %d: nothing of it is said the same day" % [way, k], st.after("nasera").is_empty())
			st.rec("nasera").day -= 1
			var af := st.after("nasera")
			ok("%s %d/%d: and the next day, once: %s" % [way, k, pick, af], af.size() == 2 and af[1] == (Seeds.DUET_AFTER if way == "duet" else Seeds.AFTER)[k][pick])
			said.append_array(heard + ([af[1]] if af else []) + [st.note("nasera", k)])
var said: Array = []
func _init() -> void:
	var only := OS.get_cmdline_user_args()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	m.become("hohyeon")
	m.begin()
	st = m.story
	b = m.bond
	S = st.seeds
	st.stop()
	if only.is_empty() or "story" in only:
		m.become("minseo")
		ok("anybody has the five", st.route("nasera") == "story" and st.titles("nasera") == Seeds.TITLES)
		all("story")
		before(5, 0)
		ok("after the fifth nothing opens", st.ready("nasera") == 0)
		ok("what stays: %s" % [S.things.keys()], S.things.has("kept") and S.things.has("paper") and S.things.has("gale") and S.things.has("pot") and not S.things.has("cup0") and not S.things.has("tree"))
	if only.is_empty() or "duet" in only:
		m.become("hohyeon")
		ok("호현 has the other five", st.route("nasera") == "duet" and st.titles("nasera") == Seeds.DUET)
		before(0, 0)
		ok("two cups before anything", S.things.has("cup0") and S.things.has("cup1") and not S.things.has("tree"))
		all("duet")
		for i in 6:
			before(i, 0, 1)
			ok("the tree after %d: %s" % [i, S.things.keys()], S.things.has("tree") == (i >= 1) and S.things.has("row") == (i >= 2) and S.things.has("frame") == (i >= 3) and S.things.has("ledger") == (i >= 5))
			if i >= 1:
				var p := S.tree_at()
				ok("it stands in the yard, and one can walk round it", m.haul.in_yard("hohyeon", p) and range(8).filter(func(a): return Place.stand(p + Vector2.from_angle(a * TAU / 8.) * .9, .28)).size() >= 6)
		# what he said on the pier, once, at the very end; and nothing where nothing was said
		for said_ in [0, 1, 2, -1]:
			before(4, 0)
			if said_ >= 0:
				b.of("nasera").pier = said_
			ok("the last opens", start(100))
			play(said_ % 2 if said_ >= 0 else 0)
			var l: Array = Seeds.PIER.keys().filter(func(k): return heard.has(Seeds.PIER[k]))
			ok("answered %d on the pier: she comes back to %s" % [said_, l], l == ([said_] if said_ in [0, 1] else []))
			ok("and asks no more: %s" % [said_], heard.any(func(q): return "까닭을 찾는 일은" in q and ("그날 여쭌" in q) == (said_ in [0, 1])))
		before(1, 0)
		var root_: Vector2 = S.tree_at()
		m.haul.all.append({k = "crate", who = "hohyeon", p = root_ + Vector2(1.1, 0.), a = 0., n = null})
		S.lay()
		ok("a crate put down beside it does not move the tree", S.tree_at() == root_ and Vector2(S.things.tree.position.x, S.things.tree.position.z) == root_)
		m.haul.all.pop_back()
		ok("and it is known where it stands after the book is read again", Story.clean(JSON.parse_string(JSON.stringify(st.rec("nasera"))), "duet").tree == Seeds.TREE.find(root_) and not Story.clean({tree = 2}, "story").has("tree") and Story.clean({tree = 99}, "duet").tree < Seeds.TREE.size())
		# as friends, should there be somebody else by then
		S.apart = true
		for k in [3, 4]:
			before(k, 0)
			ok("it opens all the same", start(Story.DUET[k]))
			play(1)
			ok("and ends, as friends", int(st.rec("nasera").done) == k + 1)
			clean_("as friends")
			ok("nobody holds back, nobody is let go: %s" % [heard], not heard.any(func(l): return "거리" in l or "놓치" in l or "전생" in l or "기다리는 일" in l))
		S.apart = false
	if only.is_empty() or "leave" in only:
		for who in ["minseo", "hohyeon"]:
			m.become(who)
			var way := st.route("nasera")
			for i in 5:
				var k: int = Story.steps(way)[i]
				var n := 0
				for how in ["walk", "bed", "title", "friend", "night"]:
					m.become(who)
					before(i, 0)
					if not start(k):
						ok("%s %d can be begun again after leaving" % [way, k], false)
						continue
					n = mini(n, {14: 0, 30: 0, 45: 0}.get(k, 1) if way == "story" else {40: 0, 48: 1, 56: 1, 72: 1, 100: 0}[k])
					if n < 0: # nothing to press in it: in the middle of what is said
						for j in 60:
							m.tick(.05)
							if st.mode == "talk" and m.talking:
								m.typed = m.full.length()
								m.next_line()
						match how:
							"walk": at(Vector2(0, 12))
							"friend": m.become("chaerin")
							_: st.stop()
						secs(1.5)
						n = 0
					else:
						play(0, n, how)
					m.become(who)
					ok("%s %d left at %d by %s: nothing is written down" % [way, k, n, how], int(st.rec("nasera").done) == i and not st.rec("nasera").picks.has(str(k)) and not st.running())
					clean_("%s %d left by %s" % [way, k, how])
					n = (n + 1) % 2
	if only.is_empty() or "two" in only: # one friend's and the other's
		m.become("minseo")
		before(5, 1)
		var hers := S.things.keys()
		m.become("hohyeon")
		before(3, 0)
		ok("each sees what is theirs: %s | %s" % [hers, S.things.keys()], not S.things.has("pot") and not S.things.has("kept") and not hers.has("tree") and not hers.has("cup0"))
		var r: Dictionary = b.of("nasera")
		ok("and neither is written into the other's place", r.has("duet") and not r.has("story"))
		before(0, 0)
		b.of("nasera").met = Purse.day() - Story.DUET_GAP + 1
		ok("the first cup is not asked about on the heels of the pier", st.ready("nasera") == 0)
		b.of("nasera").met -= 1
		ok("but four days after", st.ready("nasera") == 40)
		var raw := {done = 9, day = 3., picks = {"40": 1., "14": 1., "x": 2}, note = 5}
		ok("a number of the other row is no number here", Story.clean(raw, "duet").picks == {"40": 1} and Story.clean(raw, "duet").done == 5 and Story.clean(raw, "story").picks == {"14": 1})
	for l in said + Seeds.NOTES.values() + Seeds.DUET_NOTES.values() + Seeds.COLD.values() + Seeds.DUET_COLD.values(): # of everything heard in this run
		ok("never in her mouth: %s" % l, not ["여보", "사랑", "좋아합", "고백", "연인", "결혼", "전생에 "].any(func(w): return w in l))
	print("asked %d problems %d" % [asked, bad])
	quit(int(bad > 0))
