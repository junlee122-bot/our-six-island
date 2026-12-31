extends SceneTree
## 뚜깡 and 차롱 come to live here (settle.gd, ledger.gd): nothing of it where everyone lives; on an island that begins with eight the embers and the tea that
## takes a night, with both answers and broken off at every step; the flag, what the island may answer, the morning their things come; how each friend is
## met by what they themselves did; and the chapters of the rooms, which open then and not before.
##   godot --headless --path godot --script check_settle.gd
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
## Through it, or until `quit` things have been waited for; then you leave.
func through(pick: int, quit := -1, how := "") -> int:
	var n := 0
	var was := ""
	for i in 3000:
		if not st.running() or st.mode == "home":
			break
		var now := "%s %s %s" % [st.mode, m.full if st.mode == "talk" else "", st.prompt if st.mode == "press" else ""]
		if now != was and st.mode in ["talk", "ask", "press"]:
			was = now
			n += 1
			if n - 1 == quit:
				match how:
					"bed": st.stop()
					"title": m.title.open()
					"friend": m.become("chaerin")
					"walk": at(Vector2(-60., 20.))
				secs(.3)
				return n
		match st.mode:
			"talk":
				m.typed = m.full.length()
				m.next_line()
			"ask":
				m.pick(pick)
			"press":
				var p: Vector2 = Settle.POT + Vector2(.1, 1.) if st.who == "ttukkang" else Shop.base("tea") + Settle.AT.charong
				if m.P.p.distance_to(p) > .1:
					ok("one can stand there", Place.stand(p, .2))
					at(p)
				m.tick(.05)
				ok("the button is there: " + st.prompt, m.nearest() == ["story", st.prompt])
				m.doing("story")
		m.tick(.05)
	return n
func meet(w: String) -> String: # where they work; and what they begin with
	m.end_talk()
	at(Vector2(0, 12) if w == "ttukkang" else m.shop.mats.tea)
	secs(.3)
	return say_to(w)
func story(done: int, pick := 0) -> Dictionary:
	var o := {done = done, day = Purse.day() - 5, picks = {}, note = 0}
	for i in done:
		o.picks[str(Bond.STEPS[i])] = pick
	return o
func close(w: String, n := 40, more := {}) -> Dictionary: # two chapters behind them, and all of it spoken of
	var r := know(w, n, {story = story(2)}.merged(more, true))
	for k in ["story14", "story30", "invited", "45", "60"]:
		r.said[k] = Purse.day() - 3
	return r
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
	var S: Settle = st.settle
	var rooms := {ttukkang = "mend", charong = "pantry"}

	# ---- where everyone lives there is nothing of this
	for w in Settle.WHO:
		m.become("seungjun")
		hour("day")
		close(w)
		meet(w)
		ok("%s lives here: nothing to be asked, %s" % [w, labels()], not labels().any(func(k): return str(k).begins_with("settle")) and not S.may_do(w) and not S.may_ask(w) and m.ledger.lives(w))
		m.end_talk()
		close(w, 40, {stay = {did = 1, pick = 0, word = 1}})
		secs(.2)
		ok("nor anything standing about, whatever the page says", S.pot == null and S.jar == null and S.here.is_empty() and not st.stay.may_flip() and S.opening(w).is_empty())
	hour("night")
	ok("the forge is never shut", S.shut == null)
	ok("the door is hers", st.tales.after_line("ttukkang", 30, 0, "x") != "뒷문이 너무 조용해. 빈방인 게 이제야 티가 나.")

	# ---- an island that begins with eight
	isle(FIRST)
	hour("night")
	secs(.2)
	var fire := func(): return m.sky.spots.filter(func(q): return Vector2(q[0], q[2]).distance_to(Settle.HEARTH) < .8)
	ok("its light on the road is one lamp", fire.call().size() == 1)
	ok("the forge is shut while nobody is there", S.shut != null and fire.call()[0][4] == 0. and away(body("ttukkang")) and away(body("charong")))
	hour("day")
	secs(.2)
	ok("and open by day", S.shut == null and fire.call()[0][4] > 1.)
	for w in Settle.WHO:
		for pick in 2:
			m.become(["dowon", "gangjae"][pick] if ["dowon", "gangjae"].all(func(q): return q in m.FRIENDS) else m.FRIENDS[pick])
			hour("day")
			know(w, 40, {story = story(1)})
			meet(w)
			ok("%s: not before the second chapter" % w, not "settle_do" in labels())
			close(w, 29)
			ok("%s: nor before thirty" % w, not S.may_do(w))
			close(w)
			meet(w)
			ok("%s: then you may ask, %s" % [w, m.shown.map(func(q): return q[0])], "settle_do" in labels())
			m.pick(labels().find("settle_do"))
			ok("%s: and it begins" % w, S.on == w and st.running())
			var n := through(pick)
			ok("%s: to its end (%d)" % [w, n], S.on == "" and int(S.rec(w).did) == Purse.day() and int(S.rec(w).pick) == pick and (S.pot if w == "ttukkang" else S.jar) != null)
			secs(14.)
			ok("%s: back at work, and your hands are free" % w, not st.running() and body(w).p.distance_to(st.tales.home(w)[0][0]) < .3 and not body(w).get("secret", false) and m.P.act == "idle" and not m.talking and m.hud.bars[0].visible)
			meet(w)
			ok("%s: once, and no word of a house on the same day" % w, not "settle_do" in labels() and not "settle_home" in labels())
			m.end_talk()
			ok("%s: read as it was written" % w, JSON.stringify(Bond.clean(JSON.parse_string(JSON.stringify(b.all())))[w].stay) == JSON.stringify(S.rec(w)))
			S.rec(w).did -= 1
			var l := meet(w)
			ok("%s: the next day, %s" % [w, l], l == Settle.NEXT[w][pick])
			ok("%s: then you may say it" % w, "settle_home" in labels())
			m.pick(labels().find("settle_home"))
			ok("%s: not settled before it is said to the end" % w, int(S.rec(w).word) < 0)
			read()
			ok("%s: they told you of the flag" % w, int(S.rec(w).word) == Purse.day() and w in S.flags() and st.stay.may_flip())
			meet(w)
			ok("%s: asked once" % w, not "settle_home" in labels())
			m.end_talk()
		m.become("yuchan")
		secs(.1)
		ok("%s: nobody else sees any of it" % w, not S.has(w) and S.pot == null and S.jar == null and not st.stay.may_flip())
		for how in ["bed", "title", "friend", "walk"]:
			for quit in 9:
				m.become("dowon")
				m.title.visible = false
				for v in Settle.WHO:
					b.all().erase(v)
				hour("day")
				close(w)
				at(Vector2(0, 12) if w == "ttukkang" else m.shop.mats.tea)
				secs(.2)
				at(body(w).p + Vector2(.9, .7))
				m.talk_to(body(w))
				S.answer("settle_do")
				var n := through(quit % 2, quit, how)
				if st.running() and st.mode == "home" or n <= quit:
					continue
				m.title.visible = false
				m.become("dowon")
				secs(.3)
				ok("%s, %s at %d: nothing is written, and nothing left %s" % [w, how, quit, [st.running(), S.on, S.rec(w), S.pot, S.jar, body(w).get("secret", false), m.talking]], not st.running() and S.on == "" and int(S.rec(w).did) < 0 and S.pot == null and S.jar == null and not body(w).get("secret", false) and not m.talking)
	m.end_talk()

	# ---- the model of the island
	m.become("minjae")
	hour("day")
	close("ttukkang", 40, {stay = {did = Purse.day() - 2, pick = 0, word = Purse.day()}})
	close("charong", 40, {stay = {did = Purse.day() - 2, pick = 1, word = Purse.day() - 1}})
	at(Shop.base("realty") + Vector2(2.35, 2.2))
	secs(.3)
	ok("who told you first comes first: %s" % [m.nearest()], m.nearest() == ["model", "찻집에 깃발 세우기"])
	know("naru", 20, {stay = {boat = Purse.day() - 4, pick = 0, word = Purse.day() - 3, last = Purse.day() - 4}})
	secs(.1)
	ok("나루 too: %s" % [m.nearest()], m.nearest() == ["model", "빈집의 깃발 뒤집기"])
	b.all().erase("naru")
	m.doing("model")
	secs(1.6)
	ok("without the island nothing is settled", int(S.rec("charong").flag) < 0 and st.stay.may_flip())
	for why in ["one at a time", "so soon after the last", "not close enough", "far", "not yet to be asked"]:
		st.stay._flipped("charong", why)
		ok("nor when it says: " + why, int(S.rec("charong").flag) < 0 and st.stay.flag() == "charong")
	st.stay._flipped("charong", "")
	ok("it says yes, and it was you", int(S.rec("charong").flag) == Purse.day() and int(S.rec("ttukkang").flag) < 0)
	isle(FIRST, {folk = "charong", nest = "pantry", day = Purse.day()})
	ok("a flag on the model, and it says whose: " + st.stay.tells([""])[0], S.here.size() == 1 and st.stay.tells([""])[0].contains("찻집") and st.stay.flag() == "ttukkang")
	hour("night")
	ok("one last night on the boat %s %s %s %s" % [body("charong").p, Nests.where(m, "charong"), m.talking, st.who], away(body("charong")) and st.nests.where(m, "charong") == Nests.BOAT)
	at(m.shop.mats.tea)
	secs(.3)
	st.nests.knock("pantry")
	ok("and nobody behind the door", st.nests.out.is_empty() and m.play.job.is_empty())

	# ---- they come, one and then the other
	for w in ["charong", "ttukkang"]:
		var k: String = rooms[w]
		var live: Array = FIRST + (["charong", "ttukkang"] if w == "ttukkang" else ["charong"])
		m.become("minjae")
		close(w, 100, {story = story(2 if w == "charong" else 3)})
		isle(live.slice(0, -1))
		ok("%s: near as can be, and no chapter without the room" % w, st.ready(w) == 0)
		if w == "charong":
			S.marks()
		isle(live, null, 0)
		ok("%s: the next one opens with the room: %d" % [w, st.ready(w)], st.ready(w) == {charong = 45, ttukkang = 60}[w])
		ok("%s: a name and what the boat brought (%d)" % [w, S.here.size()], S.here.size() == 2 * live.filter(func(v): return v in Settle.WHO).size())
		hour("day")
		ok("%s: the name is theirs" % w, S.here.any(func(n): return n.find_children("*", "Label3D", true, false).any(func(o): return o.text == b.name_of(w))))
		var d: Dictionary = m.shop.doors.filter(func(o): return o.id == {ttukkang = "smithy", charong = "tea"}[w] or o.id == {ttukkang = "mend", charong = "tea"}[w])[0]
		ok("%s: and the way to the door is free" % w, Place.stand(d.out, .3) and range(1, 8).all(func(i): return Place.stand(d.out + Vector2(sin(d.a), cos(d.a)) * .35 * i, .3)))
		for q in [["flag", {stay = {did = 1, pick = 0, word = 1, flag = 1}}, Settle.FLAG[w][0]], ["told, but another put up the flag", {stay = {did = 1, pick = 1, word = 1}}, Settle.DID[w][1][0]], ["did", {stay = {did = 1, pick = 0}}, Settle.DID[w][0][0]], ["knows them", {}, Settle.KNOWN[w][0]]]:
			m.become("hohyeon")
			close(w, 40, q[1])
			b.of(w).said.kept = Purse.day() - 1
			var l := meet(w)
			ok("%s, %s: %s" % [w, q[0], l], l == q[2])
			m.end_talk()
			ok("%s: and only once" % w, S.opening(w).is_empty() or S.opening(w)[0] != "moved")
		b.all().erase(w)
		var l := meet(w)
		ok("%s, somebody new: %s" % [w, l], l == b._line(w, "hello"))
		m.end_talk()
		secs(.2)
		ok("%s: neither pot nor jar any more" % w, (S.pot if w == "ttukkang" else S.jar) == null)
		close(w, 40)
		b.of(w).said.moved = Purse.day() - 1
		m.ledger.day += 1
		ok("%s: the day after, %s" % [w, S.opening(w)], S.opening(w) == ["settled", [Settle.SETTLED[w]]])
		m.ledger.day -= 1
		hour("night")
		ok("%s: at home at night %s %s %s %s" % [w, body(w).p, Nests.where(m, w), m.talking, st.who], Shop.inside_at(body(w).p) == k)
		m.become("minjae")
		close(w, 100, {story = story(2 if w == "charong" else 3)})
		at(m.shop.mats[k])
		secs(.3)
		m.talk_to(body(w))
		read()
		ok("%s: and the chapter can be begun there: %s" % [w, labels()], "story" in labels())
		m.end_talk()
	hour("night")
	secs(.2)
	ok("now there is a fire in the forge at night", S.shut == null and fire.call()[0][4] > 1.)
	isle(FIRST + ["charong", "ttukkang"], null, 2)
	ok("the crates are unpacked, the names stay", S.here.size() == 2)

	# ---- back where everyone lives
	m.ledger.hear(null)
	secs(.3)
	ok("and an island without such a book has none of it", S.here.is_empty() and S.shut == null and S.pot == null and S.jar == null)
	print("asked %d problems %d" % [asked, bad])
	quit(int(bad > 0))
