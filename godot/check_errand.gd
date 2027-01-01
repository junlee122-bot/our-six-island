extends SceneTree
## The small errands (errand.gd): all twelve from "무슨 일 있어?" to the end, every answer; broken off at every step by every way of leaving;
## and what is left of it the next day: a word from those who were there, to the friend who did it and to nobody else, once, never before five in the morning.
##   godot --headless --path godot --script check_errand.gd        (-- rules, scenes, quits or names of errands: only those)
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var b: Bond
var E: Errand
var D := Kst.number(2027, 4, 14) # a plain spring day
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
	return st.beam.him() if w == "gabung" else m.crowd.filter(func(q): return q.who == w)[0]
func know(w: String, n := 20) -> void:
	var r := Bond.fresh()
	r.n = n
	r.met = Purse.day() - 20
	r.last = Purse.day() - 1
	r.hi = Purse.day()
	r.said = {known = 1, nested = 1, invited = 1, morrow = 1}
	for k in [14, 30, 60, 100]:
		r.said[str(k)] = 1
	r.story = {done = 5, day = 1, picks = {}, note = 100, coda = true}
	b.all()[w] = r
func friend(k: String, day := D) -> void: # a clean page, on that day, at ten in the morning
	st.stop()
	if m.talking:
		m.end_talk()
	m.become(k)
	Kst.lived = -1
	Kst.pin = Kst.dawn(day) + 5. * 3600.
	m.purse.mine().errand = Errand.blank()
	m.purse.mine().bag = []
	for w in b.all().keys():
		b.all().erase(w)
	for w in Cast.ids():
		know(w)
func hour(t: String, sky := "clear") -> void:
	at(Vector2(0, 12))
	m.choose(t, sky, true)
	m.sky.time = t
	st.days.was = t
	st.days.beat = 0.
	st.days.going = {}
	m.shop.hours(true)
	m.guests.step(0., true)
	secs(.1)
func beside(q: Dictionary) -> void:
	for r in [1.1, 1.5, .8, 2.]:
		for i in 16:
			var p: Vector2 = q.p + Vector2.from_angle(PI / 2. + i * TAU / 16.) * r
			if Place.stand(p, .22) and absf(Place.walk_y(p.x, p.y) - Place.walk_y(q.p.x, q.p.y)) < .4:
				at(p)
				return
	ok("nowhere to stand beside " + str(q.who), false)
func goto(p: Dictionary) -> void: # to where that part can be played, at an hour when it can
	for t in p.get("time", ["day", "dusk", "night"]):
		hour(t)
		if p.place == "*" or Nests.where(m, p.who) == p.place:
			break
	for i in 3: # into the room they are in
		var r := Shop.inside_at(body(p.who).p) if p.who != "gabung" else str(m.G.post)
		if r:
			m.shop.going = {}
			m.go(m.shop.mats[r])
			secs(1.2)
			m.shop.going = {}
		beside(body(p.who))
		secs(.1)
		if (m.shop.id == r if r else not m.shop.inside()):
			break
func read() -> Array:
	var l := []
	for i in 30:
		if not m.talking or m.hud.picks.visible:
			break
		if not l or l[-1] != m.full:
			l.append(m.full)
		m.typed = m.full.length()
		m.next_line()
	return l
func say_to(w: String) -> Array:
	if m.talking:
		m.end_talk()
	m.talk_to(body(w))
	return read()
func labels() -> Array:
	return m.shown.map(func(q): return q[1])
func press(k: String) -> void:
	var l := labels()
	ok("there is a button for %s: %s" % [k, l], l.has(k))
	if l.has(k):
		m.pick(l.find(k))
var heard := []
## Plays what is running. Returns how many steps there were; with quit, leaves at that one.
func through(pick: int, quit := -1, how := "") -> int:
	var n := 0
	var was := ""
	heard = []
	for i in 4000:
		if not E.on:
			return n
		var now := "%s %s %s %d" % [st.mode, m.full if st.mode == "talk" else "", st.prompt if st.mode == "press" else "", E.spots.size()]
		if now != was and st.mode in ["talk", "ask", "press"]:
			was = now
			n += 1
			if st.mode == "talk":
				heard.append(m.full)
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
				ok("as many buttons as answers", m.hud.picks.get_child_count() >= st.offered)
				m.pick(mini(pick, st.offered - 1) if tries == 0 else 1)
				tries += 1
			"press":
				if not st.press_at.call():
					_near()
				ok("the button is there: %s %s (%s)" % [st.prompt, m.nearest(), E.id], m.nearest() == ["story", st.prompt] or st.prompt.begins_with("손 흔들"))
				m.doing("story")
		m.tick(.05)
		if st.mode != "ask":
			pass
	ok("it comes to an end: %s %s %s" % [E.id, st.mode, st.prompt], false)
	st.stop()
	return n
var tries := 0
func _near() -> void: # a place where you could stand for the next press
	if m.P.act == "sit":
		return
	if E.spots: # one of them after the other, the right one last
		var hit: int = -1
		var l: Array = E.part(E.id).scene.filter(func(o): return o[0] == "search")[0][2]
		for k in E.spots.size():
			if not l[E.spots[k].i].get("hit", false) or E.spots.size() == 1:
				hit = k
				break
		_to(E.spots[hit].p)
		return
	for r in 30: # any place from which the press counts
		for i in 20:
			var p: Vector2 = st.her().p + Vector2.from_angle(i * TAU / 20.) * (.5 + r * .3)
			if Place.stand(p, .2):
				m.P.p = p
				if st.press_at.call():
					at(p)
					return
	ok("one can stand where %s is asked for (%s)" % [st.prompt, E.id], false)
func _to(p: Vector2) -> void:
	for r in [0., .4, .7, .95]:
		for i in 16:
			var q: Vector2 = p + Vector2.from_angle(i * TAU / 16.) * r
			if Place.stand(q, .2):
				at(q)
				if st.press_at.call():
					return
	ok("one can get at %s (%s)" % [p, E.id], false)
## Takes it on, from their own mouth, and plays all of it.
func whole(i: String, pick := 0) -> void:
	var e: Dictionary = E.words()[i]
	accept(i)
	tries = 0
	if E.on:
		through(pick)
	for k in e.parts.size():
		if not E.mine().on.has(i):
			break
		for q in e.parts[int(E.mine().on[i].part)].get("need", {}):
			m.purse.mine().bag = [{k = q, n = int(e.use[q]) + 1, cm = 0.}]
		goto(E.part(i))
		say_to(E.part(i).who)
		press("err_go:" + i)
		ok("it goes on: %s %d" % [i, k], E.on)
		tries = 0
		through(pick)
func accept(i: String) -> void:
	var e: Dictionary = E.words()[i]
	E.mine().offer = {i: Purse.day()}
	E.mine().dealt = [Purse.day(), 3]
	goto(e.parts[0])
	say_to(e.who)
	press("err_ask")
	var l := read()
	ok("they say it: %s" % [l], l.size() > 0 and "".join(l).replace(" ", "").contains(str(e.ask).replace(" ", "").substr(0, 8)))
	ok("three answers", labels() == ["err_yes", "err_later", "err_no"])
	press("err_yes")
	ok("taken on: " + i, E.mine().on.has(i) and not E.mine().offer.has(i))
func clean_hands(what: String) -> void:
	ok("nothing is left standing about: " + what, E.props.is_empty() and E.spots.is_empty() and E.cloud.is_empty() and not m.carry.busy() and m.carry.kept == null)
	ok("nobody is missing for the others: " + what, not m.crowd.any(func(q): return q.get("secret", false)))

func _init() -> void:
	go.call_deferred()
func go() -> void:
	Kst.pin = Kst.dawn(D) + 5. * 3600.
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.begin()
	m.title.visible = false
	m.alone = 1e9
	st = m.story
	b = m.bond
	E = st.errand
	Presents.book = {nobody = {deed = "", need = 9999, id = "", say = [], plain = [], worn = []}} # their gifts are looked at elsewhere (check_presents.gd)
	var what := OS.get_cmdline_user_args()
	var ids: Array = E.words().keys()
	var some: Array = ids.filter(func(i): return i in what)
	if what.is_empty() or "rules" in what:
		await rules()
	if what.is_empty() or "scenes" in what or some:
		for i in some if some else ids:
			scene(i)
	if what.is_empty() or "quits" in what or some:
		for i in some if some else ids:
			quits(i)
	print("asked %d, problems %d" % [asked, bad])
	m.queue_free()
	await process_frame
	quit(1 if bad else 0)

func scene(i: String) -> void:
	var e: Dictionary = E.words()[i]
	var picks := 1
	for p in e.parts:
		for o in p.scene:
			if o[0] in ["ask", "pick"]:
				picks = maxi(picks, o[1].size())
	for pick in picks:
		friend("seungjun")
		var had := {}
		for w in e.warm:
			had[w] = int(b.of(w).n)
		whole(i, pick)
		var d: Array = E.mine().done.get(i, [])
		ok("it is done: %s %s" % [i, d], d.size() == 5 and d[1] == Purse.day() and d[2] == 1 and not E.mine().on.has(i))
		for w in e.warm:
			ok("%s is glad: %d" % [w, int(b.of(w).n) - had[w]], int(b.of(w).n) == had[w] + int(e.warm[w]))
		for k in e.get("use", {}):
			ok("just so many were taken: " + k, m.play.have(k) == 1)
		if e.has("first"):
			ok("a seed for it, the first time", m.play.have(e.first.k) == 1)
		secs(8.)
		clean_hands(i)
		if e.has("stay"):
			var right = null
			ok("what you set down is still there", E.kept.size() == 1 and E.kept[0].get_meta("room") == e.stay.room)
			ok("the one you chose", int(d[3]) == pick)
			m.become("chaerin")
			ok("only for your eyes %s" % [right], E.kept.is_empty())
			m.become("seungjun")
			ok("and there again", E.kept.size() == 1)
		# a second time, seven days later
		ok("not again at once", not E.can(i))
		Kst.pin += 6. * 86400.
		ok("nor within the week", not E.can(i))
		Kst.pin += 86400.
		ok("then again, unless it was one of its kind", E.can(i) == (not e.get("once", false)))
		if e.has("first") and not e.get("once", false) and pick == 0:
			m.purse.mine().bag = []
			whole(i, 0)
			ok("no second keepsake", m.play.have(e.first.k) == 0 and E.times(i) == 2)

## Left at every step, in every way: nothing is written down, nothing spent, and it can be taken up again.
func quits(i: String) -> void:
	var e: Dictionary = E.words()[i]
	for p in e.parts.size():
		var n := 99
		for how in ["bed", "title", "friend", "walk"]:
			var k := 0
			while k < n:
				friend("seungjun")
				E.mine().on[i] = {day = Purse.day(), part = p, seen = [], pick = 0}
				for q in e.get("use", {}):
					m.purse.mine().bag = [{k = q, n = int(e.use[q]), cm = 0.}]
				goto(E.part(i))
				say_to(E.part(i).who)
				press("err_go:" + i)
				tries = 1 # the right answer, so that it goes forward
				var was: int = int(b.of(e.who).n)
				var got := through(1, k, how)
				if how == "bed" and got <= k:
					n = got
					break
				if got <= k:
					break
				m.title.visible = false
				if m.me.who != "seungjun":
					m.become("seungjun")
				secs(.2)
				ok("%s, part %d, step %d, %s: not done and still yours" % [i, p, k, how], not E.on and not E.mine().done.has(i) and E.mine().on.has(i) and int(E.mine().on[i].part) == p and int(b.of(e.who).n) == was)
				for q in e.get("use", {}):
					ok("and nothing spent", m.play.have(q) == int(e.use[q]))
				clean_hands("%s %d %s" % [i, k, how])
				k += 1 if how == "bed" else 2
	# and then it can be done after all
	goto(E.part(i))
	say_to(E.part(i).who)
	ok("taken up again: %s %s" % [i, labels()], labels().has("err_go:" + i))

func greet(w: String) -> Array:
	goto({who = w, place = "*"})
	return say_to(w)
func rules() -> void:
	# ---- what is open
	friend("seungjun")
	var l: Array = E.open()
	ok("three, from three: %s" % [l], l.size() == 3 and l.map(func(i): return E.words()[i].who).reduce(func(s, w): return s + int(l.filter(func(j): return E.words()[j].who == w).size() == 1), 0) == 3)
	ok("the same all day", E.open() == l)
	m.become("dowon")
	for w in Cast.ids():
		know(w)
	m.purse.mine().errand = Errand.blank()
	var l2: Array = E.open()
	ok("another friend has their own", l2.size() == 3)
	m.become("seungjun")
	Kst.pin += 86400.
	var l3: Array = E.open()
	ok("the next day they are still there: %s %s" % [l, l3], l3.size() == 3 and l.all(func(i): return i in l3))
	Kst.pin += 86400.
	ok("and the day after others", E.open().size() == 3 and E.open() != l)
	friend("seungjun")
	for w in Cast.ids():
		b.all().erase(w)
	ok("nobody you have not met", E.open().is_empty())
	know("gwen")
	ok("nor anything that needs somebody you have not met", E.open().is_empty())
	know("ttukkang")
	ok("then there is: %s" % [E.open()], E.open().size() == 2)
	# skipping, later, and how many
	friend("seungjun")
	E.mine().offer = {ER10_3 = Purse.day()}
	E.mine().dealt = [Purse.day(), 3]
	goto(E.words().ER10_3.parts[0])
	say_to("bongmison")
	press("err_ask")
	read()
	press("err_later")
	read()
	ok("later: still to be had", labels().has("err_ask") and not E.mine().on.has("ER10_3"))
	press("err_ask")
	read()
	press("err_no")
	read()
	ok("not today: nobody asks today", not labels().has("err_ask") and E.open().is_empty())
	Kst.pin += 86400.
	ok("tomorrow again", not E.open().is_empty())
	friend("seungjun")
	E.mine().took = [Purse.day(), 3]
	ok("three in a day", E.open().size() == 3 and not Cast.ids().any(func(w): return E.offer(w) != ""))
	friend("seungjun")
	E.mine().on = {ER19_3 = {day = Purse.day() - 50, part = 0, seen = [], pick = 0}, ER26_1 = {day = Purse.day() - 50, part = 0, seen = [], pick = 0}}
	ok("two at once", not Cast.ids().any(func(w): return E.offer(w) != ""))
	E.open()
	ok("what was taken on waits for ever", E.mine().on.size() == 2)

	# ---- yesterday
	for i in E.words():
		var e: Dictionary = E.words()[i]
		for w in e.yday:
			friend("seungjun")
			E.mine().done[i] = [Purse.day(), Purse.day(), 1, 0, Kst.now()]
			ok("not the same day: %s" % w, not greet(w).any(func(s): return s in flat(e.yday[w])))
			b.of(w).said.erase(Errand.GREET)
			Kst.pin += 86400.
			var h := greet(w)
			ok("the next day, both lines: %s %s" % [w, h], flat(e.yday[w]).all(func(s): return s in h) )
			ok("once: %s" % w, not greet(w).any(func(s): return s in flat(e.yday[w])))
			b.of(w).said.erase(Errand.GREET)
			Kst.pin += 86400.
			h = greet(w)
			ok("two days later it is no longer 어제: %s %s" % [w, h], flat([e.far[w]]).all(func(s): return s in h) and not h.any(func(s): return s in flat(e.yday[w])))
			b.of(w).said.erase(Errand.GREET)
			Kst.pin += 86400. * 5
			h = greet(w)
			ok("after a week it is an old story", not h.any(func(s): return s in flat([e.far[w]]) or s in flat(e.yday[w])))
			# somebody who was not there
			m.become("dowon")
			know(w)
			Kst.pin = Kst.dawn(D + 1) + 5. * 3600.
			h = greet(w)
			ok("nobody else hears of it: %s %s" % [w, h], not h.any(func(s): return s in flat([e.far[w]]) or s in flat(e.yday[w])))
			ok("far words never say 어제", not str(e.far[w]).contains("어제") and str(e.yday[w][0]).contains("어제"))
	# five in the morning
	friend("seungjun")
	Kst.pin = Kst.dawn(D + 1) - 60.
	E.mine().done.ER27_4 = [Purse.day(), Purse.day(), 1, 0, Kst.now()]
	Kst.pin += 120.
	var h := greet("ttukkang")
	ok("two minutes past it is another day, and still not 어제: %s" % [h], Purse.day() == D + 1 and not h.any(func(s): return s.begins_with("어제")))
	Kst.pin += 3600.
	h = greet("ttukkang")
	ok("an hour later it is: %s" % [h], h.any(func(s): return s.begins_with("어제")))
	# left before the second line: then it was not heard
	friend("seungjun")
	E.mine().done.ER27_4 = [Purse.day() - 1, Purse.day() - 1, 1, 0, Kst.now() - 86400.]
	goto({who = "ttukkang", place = "*"})
	m.end_talk()
	m.talk_to(body("ttukkang"))
	m.end_talk()
	ok("gone in the middle: not heard yet", not b.of("ttukkang").said.has(Errand.GREET))
	h = say_to("ttukkang")
	ok("so it comes again: %s" % [h], h.size() >= 2 and h[0].begins_with("어제"))
	# at most three in a day
	friend("seungjun")
	for i in ["ER27_4", "ER10_3", "ER16_2", "ER28_2"]:
		E.mine().done[i] = [Purse.day() - 1, Purse.day() - 1, 1, 0, Kst.now() - 86400.]
	var n := 0
	for w in ["ttukkang", "bongmison", "mongeul", "charong"]:
		n += int(greet(w).any(func(s): return s.begins_with("어제")))
	ok("three of them in a day, not four: %d" % n, n == 3)

	# ---- the page
	friend("seungjun")
	E.mine().done = {ER27_4 = [D - 3, D - 2, 2, 1, 1800000000.5], ER_new = [1, 2, 3, 4, 5.]}
	E.mine().on = {ER10_3 = {day = D, part = 0, seen = [0, 1], pick = 2}, ER_other = {day = 3, part = 7, seen = [], pick = 0}}
	E.mine().owe = {seed_radish = 1}
	E.mine().offer = {ER16_2 = D, ER_third = D}
	var q: Dictionary = JSON.parse_string(JSON.stringify(E.mine()))
	ok("it comes back as it was: %s" % [Errand.clean(q)], Errand.clean(q) == E.mine())
	E.open()
	ok("what only a newer game knows stays", E.mine().done.has("ER_new") and E.mine().on.has("ER_other") and E.mine().offer.has("ER_third"))
	for junk in [null, 3, "x", [], {on = [1]}, {on = {a = 3}}, {done = {a = [1, 2]}}, {done = {a = ["x", 1, 1, 1, 1]}}, {took = "x"}, {owe = {a = -3}}, {offer = {a = "b"}}]:
		ok("a spoilt page: %s" % [junk], Errand.clean(junk) == Errand.blank())
	# a bag without room: owed, and paid later
	friend("seungjun")
	E.mine().owe = {seed_radish = 1}
	m.purse.mine().bag = []
	for i in Purse.POCKETS:
		m.purse.mine().bag.append({k = "shell", n = 99, cm = 0.})
	ok("no room: owed", E.pay() == "" and E.mine().owe.size() == 1)
	m.purse.mine().bag = []
	ok("room: paid, once", E.pay() != "" and m.play.have("seed_radish") == 1 and E.pay() == "" and m.play.have("seed_radish") == 1)
	# the soup goes elsewhere while it is being handed over
	friend("seungjun")
	E.mine().on.ER19_3 = {day = Purse.day(), part = 0, seen = [], pick = 0}
	m.purse.mine().bag = [{k = "soup", n = 1, cm = 0.}]
	goto(E.part("ER19_3"))
	say_to("gabung")
	press("err_go:ER19_3")
	secs(.5)
	m.purse.mine().bag = []
	through(0)
	ok("no soup, no supper", not E.mine().done.has("ER19_3") and E.mine().on.has("ER19_3"))
	# the notebook
	friend("seungjun")
	E.mine().on.ER05_4 = {day = Purse.day(), part = 1, seen = [], pick = 0}
	ok("the notebook says where: %s" % E.line("gwen"), E.line("gwen").contains("뚜깡") and E.line("ttukkang").contains("뚜깡"))
	hour("day")
	for w in ["gwen", "ttukkang"]:
		m.open_book("folk")
		m.book.sel = FolkPages.order(m.book).find(w)
		m.book.draw_all()
		ok("and the page is drawn", m.book.visible)
		m.book.close()
func flat(l: Array) -> Array: # as the box breaks them
	var o := []
	for s in l:
		for q in m.hud.breaths(Faces.named(str(s))[1]):
			o.append(q.replace("\n", " "))
	return o
