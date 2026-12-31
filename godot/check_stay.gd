extends SceneTree
## Who lives here, and 나루 (stay.gd, ledger.gd): the race with both answers and broken off at every step; an island where everyone lives, one that begins
## with eight, and the same one after 나루 has come; the shops, the doors and the letters by day and by night; and spoilt words from the island.
##   godot --headless --path godot --script check_stay.gd
const FIRST := ["fortune", "jjajang", "hyungman", "bongmison", "gabung", "nasera", "thresh", "jeong"]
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
	if r.has("stay"):
		r.stay = Settle.clean(r.stay) if w in Settle.WHO else Stay.clean(r.stay)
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
func isle(live: Array, coming = null, since := 3) -> void:
	var l := {}
	for w in live:
		l[w] = ["house", Purse.day() - since]
	m.ledger.hear({way = "few", day = Purse.day(), live = l, coming = coming})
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
func away(q: Dictionary) -> bool:
	return q.p.y < -2000.
## The race, to its end or until `quit` things have been waited for; then you leave in one of three ways.
func race(pick: int, quit := -1, how := "") -> int:
	var n := 0
	var was := ""
	for i in 3000:
		if not st.running():
			break
		var now := "%s %s %s" % [st.mode, m.full if st.mode == "talk" else "", st.prompt if st.mode == "press" else ""]
		if now != was and st.mode in ["talk", "ask", "press"]:
			was = now
			n += 1
			if n - 1 == quit:
				match how:
					"bed": m.story.stop()
					"title": m.title.open()
					"friend": m.become("chaerin")
				return n
		match st.mode:
			"talk":
				m.typed = m.full.length()
				m.next_line()
			"ask":
				m.pick(pick)
			"press":
				at(Vector2(10.6, 36.9))
				m.tick(.05)
				ok("the button is there: " + st.prompt, m.nearest() == ["story", st.prompt])
				m.doing("story")
		m.tick(.05)
	return n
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
	var S: Stay = st.stay

	# ---- an island where everyone lives: only the race is new
	ok("without a word from anybody everyone lives here", not m.ledger.few() and m.ledger.lives("charong") and m.ledger.lives("gabung") and not m.ledger.lives("naru") and not m.ledger.lives("danchu"))
	ok("nobody knocks at the empty house", not m.shop.doors.any(func(d): return d.id == "dock") and S.left.is_empty())
	for pick in 2:
		var me: String = ["seungjun", "minjae"][pick]
		m.become(me)
		hour("day")
		know("naru", 8)
		say_to("naru")
		ok("not before you know each other", not "stay_race" in labels())
		m.end_talk()
		know("naru", 20)
		for q in [["rain", "day"], ["clear", "dusk"]]:
			hour(q[1], q[0])
			ok("not in the rain, nor away from the pier", not S.may_race())
		hour("day")
		say_to("naru")
		ok("then you may ask: %s" % [labels()], "stay_race" in labels())
		m.pick(labels().find("stay_race"))
		ok("and it begins", S.on and st.running())
		var steps := race(pick)
		ok("it is run to the end (%d)" % steps, not st.running() and not S.on and S.boats.is_empty() and int(S.rec().boat) == Purse.day() and int(S.rec().pick) == pick)
		ok("they are back at their post", body("naru").p.distance_to(Vector2(8.6, 35.55)) < .1 and not body("naru").get("secret", false) and m.P.fig.get("grip") != true)
		secs(1.5)
		ok("and the picture is yours again", S.side == 0.)
		say_to("naru")
		ok("once a day", not "stay_race" in labels() and not "stay_home" in labels())
		m.end_talk()
		S.rec().boat = Purse.day() - 1
		S.rec().last = Purse.day() - 1
		var l := say_to("naru")
		ok("they come back to it: " + l, l.begins_with(["네 배 말려", "동시 도착 말이야"][pick]))
		ok("here nobody is asked to stay", not "stay_home" in labels() and not S.may_flip())
		ok("one more is always welcome: %s" % [m.shown.map(func(q): return q[0])], "stay_race" in labels() and m.shown[labels().find("stay_race")][0] == "한 판 더 할래")
		m.pick(labels().find("stay_race"))
		race(1 - pick)
		ok("another race, and the first one is still the first", not st.running() and int(S.rec().pick) == pick and int(S.rec().boat) == Purse.day() - 1 and int(S.rec().last) == Purse.day() and not S.may_race())
		m.end_talk()
		ok("the page is read as it was written", JSON.stringify(Bond.clean(JSON.parse_string(JSON.stringify(b.all()))).naru.stay) == JSON.stringify(S.rec()))
	m.become("yuchan")
	ok("nobody else has any of it", not b.all().has("naru") or not b.all().naru.has("stay"))
	for how in ["bed", "title", "friend"]:
		for quit in 10:
			m.become("dowon")
			m.title.visible = false
			b.all().erase("naru")
			hour("day")
			know("naru", 20)
			S._race()
			var over := race(0, quit, how) <= quit
			m.title.visible = false
			secs(.3)
			m.become("dowon")
			ok("left at %d by %s: nothing is written, nobody floats about" % [quit, how], not S.on and not st.running() and S.boats.is_empty() and int(S.rec().boat) < 0 and not body("naru").get("secret", false) and S.side == 0. or over)

	# ---- it begins with eight
	m.become("seungjun")
	var before := {}
	for t in ["day", "dusk", "night"]:
		hour(t)
		for q in m.crowd:
			before[t + q.who] = q.p
	isle(FIRST)
	ok("eight live here", m.ledger.few() and FIRST.all(func(w): return m.ledger.lives(w)) and not m.ledger.lives("charong"))
	ok("the house by the pond is shut", S.left.size() == 1 and not m.shop.doors.any(func(d): return d.id == "dock"))
	for t in ["day", "dusk", "night"]:
		hour(t)
		for q in m.crowd:
			if q.who in m.FRIENDS:
				ok("friends are nobody's neighbours: " + q.who, q.p == before[t + q.who])
			elif q.who in FIRST:
				ok("%s %s as ever" % [q.who, t], q.p.distance_to(before[t + q.who]) < .01)
			elif q.who in ["naru", "danchu"]:
				ok("the guests as ever", away(q) == (t == "night"))
			elif t != "night":
				ok("%s is here by %s" % [q.who, t], not away(q) and Nests.room_of(q.who) != Shop.inside_at(q.p))
			else:
				ok("%s has gone home, or keeps the night" % q.who, Shop.inside_at(q.p) == {muzan = "antique", shanks = "tavern"}[q.who] if q.who in ["muzan", "shanks"] else away(q))
	hour("day")
	for w in ["charong", "lux", "gwen", "ttukkang", "muzan"]:
		know(w, 40)
	ok("nobody invites you to a room they do not have", ["charong", "lux", "gwen", "ttukkang"].all(func(w): return st.nests.opening(w).is_empty()))
	ok("they write no letters yet; those who live here do", b.next_letter("charong") == "" and not know("thresh", 40).is_empty() and b.next_letter("thresh") != "")
	know("charong", 100, {story = {done = 1, day = Purse.day() - 5, picks = {"14": 0}, note = 14}})
	ok("a chapter in the tea house is open to everybody", st.ready("charong") == 30)
	b.of("charong").story.done = 2
	ok("one in her own room waits until she has it", st.ready("charong") == 0)
	know("ttukkang", 100, {story = {done = 2, day = Purse.day() - 5, picks = {}, note = 30}})
	ok("the wall is outside: that one is open", st.ready("ttukkang") == 45)
	b.of("ttukkang").story.done = 3
	ok("and the mending room is not", st.ready("ttukkang") == 0)
	know("mongeul", 40, {story = {done = 1, day = Purse.day() - 5, picks = {"14": 0}, note = 14}})
	hour("night")
	ok("몽글 stays with the sheep while she has something for you", not away(body("mongeul")))
	at(m.shop.mats.tea)
	secs(.5)
	at(Nests.before("pantry"))
	secs(.2)
	var o: Array = m.nearest()
	ok("the small door is there: %s" % [o], o and o[0] == "knock")
	st.nests.knock("pantry")
	ok("and nobody behind it", st.nests.out.is_empty() and m.play.job.is_empty() and m.shop.id == "tea")
	at(Vector2(0, 12))
	secs(.3)

	# ---- somebody asks 나루
	hour("day")
	know("naru", 14, {stay = {boat = Purse.day() - 1, pick = 0, word = -1, last = Purse.day() - 1}})
	b.of("naru").said.raced = Purse.day() - 1
	ok("one more day together first", not S.may_ask())
	b.of("naru").n = 15
	var l0 := say_to("naru")
	ok("they nearly missed the boat: " + l0, l0.begins_with("어제 막배"))
	ok("then you may ask: %s" % [labels()], "stay_home" in labels())
	m.pick(labels().find("stay_home"))
	ok("nothing is settled before it is said to the end", int(S.rec().word) < 0)
	read()
	ok("they told you of the flag", int(S.rec().word) == Purse.day() and S.may_flip())
	say_to("naru")
	ok("asked once", not "stay_home" in labels())
	m.end_talk()
	at(m.shop.mats.realty)
	secs(.5)
	var p := Shop.base("realty") + Vector2(2.35, 2.2)
	at(p)
	secs(.2)
	ok("the model has a flag to turn: %s" % [m.nearest()], m.nearest() == ["model", "빈집의 깃발 뒤집기"])
	m.doing("model")
	secs(1.6)
	ok("without the island nothing turns, and nothing is lost", not S.asking and S.may_flip() and not S.expected())
	isle(FIRST, {folk = "naru", nest = "nh3", day = Purse.day()})
	ok("the island says yes: a flag on the model", S.expected() and not S.may_flip() and S.left.size() == 2 and S.tells([""])[0].contains("빨간 쪽"))
	ok("and nobody has moved yet", not S.lives() and not m.shop.doors.any(func(d): return d.id == "dock"))
	at(Vector2(0, 12))
	hour("night")
	ok("one last night on the boat", away(body("naru")))

	# ---- the morning after
	isle(FIRST + ["naru"], null, 0)
	hour("day")
	ok("a name, the crates, and a door", S.lives() and S.left.size() == 2 and m.shop.doors.filter(func(d): return d.id == "dock").size() == 1)
	ok("they are at the pier, as every day", body("naru").p.distance_to(Vector2(8.6, 35.55)) < .1)
	S.rec().flag = Purse.day() - 1
	l0 = say_to("naru")
	ok("to the one who turned the flag: " + l0, l0.begins_with("왔어! 어젯밤엔"))
	m.end_talk()
	m.become("hohyeon")
	hour("day")
	know("naru", 20)
	l0 = say_to("naru")
	ok("to anybody else they know: " + l0, l0.begins_with("나 이제 여기 살아!"))
	m.end_talk()
	know("naru", 20, {stay = {boat = Purse.day() - 4, pick = 0, word = -1, last = Purse.day() - 4}})
	l0 = say_to("naru")
	ok("to one who won against them: " + l0, l0.contains("지난번에 진 거"))
	m.end_talk()
	b.all().erase("naru")
	l0 = say_to("naru")
	ok("to somebody new: " + l0, l0.begins_with("나루야. 연꽃못"))
	m.end_talk()
	know("naru", 20)
	ok("who comes late can still have a race of their own", S.may_race())
	hour("dusk")
	ok("by the red bridge in the evening", body("naru").p.distance_to(Vector2(-13.1, .1)) < .1)
	hour("night")
	ok("and at home at night, like anybody", Shop.inside_at(body("naru").p) == "dock" and away(body("danchu")))
	ok("no word of a last boat any more", not (b._line("naru", "night") + b._line("naru", "long")).contains("배 시간") and not b._line("naru", "long").contains("원정"))
	know("naru", 20, {"said": {"known": 1, "moved": Purse.day() - 1, "14": 1}})
	m.ledger.day += 1
	ok("the day after: " + str(S.opening("naru")), S.opening("naru") and S.opening("naru")[1][0].contains("이불도 세모로"))
	m.ledger.day -= 1
	know("naru", 40)
	b.of("naru").said.moved = 1
	ok("now they invite you", st.nests.opening("naru") and st.nests.opening("naru")[0] == "invited")
	for pick in 2:
		m.become(["hohyeon", "jaemin"][pick])
		know("naru", 40, {"said": {"known": 1, "moved": 1, "invited": 1, "14": 1, "30": 1}})
		hour("night")
		var d: Dictionary = m.shop.doors.filter(func(q): return q.id == "dock")[0]
		at(d.out)
		secs(.2)
		ok("you can knock: %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "enter" and m.nearest()[1].contains("두드리기"))
		m.doing("enter")
		secs(4.)
		ok("and are let in", m.shop.id == "dock")
		say_to("naru")
		ok("why is it always you: %s" % [labels()], "nest" in labels())
		m.pick(labels().find("nest"))
		for i in 1500:
			if not st.running():
				break
			match st.mode:
				"talk":
					m.typed = m.full.length()
					m.next_line()
				"ask":
					m.pick(pick)
				"press":
					at(Shop.base("dock") + Vector2(3.5, -.65))
					m.tick(.05)
					m.doing("story")
			m.tick(.05)
		ok("the third line is written", not st.running() and int(b.of("naru").nest.pick) == pick and int(b.of("naru").nest.done) == Purse.day())
		ok("and the board says so", st.nests.tells("dk_board", ["x"])[0].begins_with(["셋째 줄에", "1등 칸에"][pick]))
	isle(FIRST + ["naru"], null, 2)
	ok("the crates are unpacked", S.left.size() == 1)

	# ---- everyone is moved in while you stand about; and back again
	at(m.shop.mats.dock)
	secs(.4)
	m.ledger.hear(null)
	secs(.3)
	ok("back on an island without such a book you can still walk out", m.shop.id == "dock")
	at(m.shop.mats.dock)
	m.doing("leave")
	secs(2.5)
	ok("by the door", m.shop.id == "")
	for t in ["day", "dusk", "night"]:
		hour(t)
		var astray: Array = m.crowd.filter(func(q): return not q.who in m.FRIENDS and q.p.distance_to(before[t + q.who]) > .01).map(func(q): return [q.who, q.p, before[t + q.who]])
		ok("and everybody is where they always were by %s %s" % [t, astray], astray.is_empty())
	for w in [{}, [], 7, {way = "some"}, {way = "few"}, {way = "few", day = 1, live = []}, {way = "few", day = 1, live = {naru = 3}}, {way = "few", day = 1, live = {naru = ["nh3"]}}, {way = "few", day = "1", live = {}}, {way = "few", day = 1, live = {}, coming = {folk = 7}}]:
		isle(FIRST)
		m.ledger.hear(w)
		ok("nonsense from the line is nothing: %s" % [w], not m.ledger.few() and m.ledger.lives("charong"))
	print("asked ", asked, " problems ", bad)
	quit(1 if bad else 0)
