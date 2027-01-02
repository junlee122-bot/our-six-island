extends SceneTree
## 뚜깡's and 차롱's chapters: when they open, both answers, a right beat and a wrong one, walking away, being put to bed, what they say the next time;
## and two friends with two different answers, neither of whom hears, sees or loses anything of the other's.
##   godot --headless --path godot --script check_tales.gd
const PLACE := {ttukkang = "깡, 깡깡", charong = "손님 칸"}
var bad := 0
var asked := 0
var askew := 0.
var worked := 0
var dropped := 0
var m: Node3D
var st: Story
var b: Bond
func ok(what: String, yes: bool, show := false) -> void:
	asked += 1
	if not yes:
		bad += 1
	if not yes or show:
		print("  ok   " if yes else "PROBLEM ", what)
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
func know(w: String, n := 16, done := {}) -> void:
	var r := Bond.fresh()
	r.n = n
	r.met = Purse.day() - 20
	r.last = Purse.day() - 1
	r.said = {"14": Purse.day() - 2, "30": Purse.day() - 2, "invited": Purse.day() - 2, "known": 1}
	if done:
		r.story = done
	b.all()[w] = r
func by(w: String) -> void: # to where they are, outside or in the tea house
	at(Vector2(0, 12) if w == "ttukkang" else m.shop.mats.tea)
	st.days.beat = 0. # nobody is out yet on something of their own (days.gd)
	m.shop.hours(true)
	secs(.2)
	at(body(w).p + Vector2(-.3, 1.3))
	secs(.1)
## As if the first `i` had been lived through, all with the same answer.
func before(w: String, i: int, pick: int) -> void:
	var o := {done = i, day = Purse.day() - 3, picks = {}, note = 0}
	for j in i:
		o.picks[str(Bond.STEPS[j])] = pick
	know(w, 100, o)
	for j in 5:
		b.of(w).said[str(Bond.STEPS[j])] = 1
		if j < i:
			b.of(w).said["story%d" % Bond.STEPS[j]] = Purse.day() - 1
	st.marks()
func when(w: String, k: int, sky: String) -> String: # makes it the hour for it; returns the room, if it is one
	var r := Tales.room_for(w, k)
	m.choose("day" if r in ["", "tea"] else "night" if r == "mend" or sky == "rain" else "dusk", sky, true)
	return r
func come(w: String, r: String) -> void:
	m.end_talk()
	if r in ["", "tea"]:
		open(w)
		return
	at(Vector2(0, 12))
	st.days.beat = 0. # nobody is out yet on something of their own (days.gd)
	m.shop.hours(true)
	secs(.2)
	at(m.shop.mats[r])
	secs(.3)
	m.talk_to(body(w))
	read()
func labels() -> Array:
	return m.hud.picks.get_children().filter(func(q): return q.visible).map(func(q): return q.text)
func read() -> String: # everything to its end; returns the first line
	var first: String = m.full
	for i in 14:
		if not m.talking or m.hud.picks.visible:
			break
		m.typed = m.full.length()
		m.next_line()
	return first
func open(w: String) -> String:
	by(w)
	m.end_talk()
	m.talk_to(body(w))
	var first := read()
	return first
## Plays it through. `gaps`: how long between one stroke and the next; `quit`: after so many things pressed you go away, by `how`.
func play(pick: int, gaps := [1., .4], quit := -1, how := "walk") -> Array:
	var l := []
	var hits := 0
	var pressed := 0
	var idle := 0.
	for i in 4000:
		if not st.running():
			return l
		m.tick(.05)
		if st.who == "":
			continue
		var it := body(st.who)
		var to_: Vector2 = Tales.ANVIL if st.who == "ttukkang" else st.tales.tea(Tales.CUP.x, Tales.CUP.y)
		if st.step_ == 14 and it.fig.clip in ["clang", "drawer"] and it.fig.clip_t > .1: # what the hands do, the rest of her does too
			askew = maxf(askew, absf(rad_to_deg(angle_difference(it.fig.root.rotation.y, atan2(to_.x - it.p.x, to_.y - it.p.y)))))
			worked += 1
		if st.who == "ttukkang" and it.fig.clip == "" and it.fig.tool_k == "" and st.tales.ring.any(func(o): return o[2] == null and o[1] == it.fig) and st.tales.ring.size() < 4:
			dropped += 1 # between one stroke and the next
		idle += .05
		if idle > 30.:
			ok("it goes on (%s %s)" % [st.mode, st.prompt], false)
			st.stop()
			return l
		match st.mode:
			"talk":
				if m.talking:
					m.typed = m.full.length()
					if m.full and (l.is_empty() or l[-1] != m.full):
						l.append(m.full)
					m.next_line()
					idle = 0.
			"ask":
				ok("two answers: %s" % [labels()], labels().size() == 2)
				m.pick(pick)
				idle = 0.
			"press":
				if pressed == quit:
					if how == "walk":
						at(Vector2(-60., 20.))
					elif how == "bed":
						st.stop()
					secs(1.)
					continue
				if st.prompt == "깡" and hits % 3:
					secs(gaps[hits % 3 - 1] - .1)
				elif st.prompt != "깡":
					for q in [Tales.STAND + Vector2(.2, .4), Tales.DOOR + Vector2(.1, .5), st.tales._by_wall(.3), st.tales.tea(Tales.BY.x, Tales.BY.y), st.tales.inn("mend", 1.0, -1.45), st.tales.inn("mend", -2.1, -1.5), st.tales.inn("pantry", -3.05, .5), st.tales.inn("pantry", 0., 1.8), st.tales.inn("pantry", 2.6, .4), st.tales.inn("pantry", .2, -1.6)]:
						m.P.p = q
						if st.press_at.call():
							ok("one can stand there", Place.stand(q, .2))
							break
					m.tick(.05)
				var o: Array = m.nearest()
				ok("the button says it: %s" % [o], o == ["story", st.prompt])
				hits += int(st.prompt == "깡")
				m.doing("story")
				pressed += 1
				idle = 0.
	return l
func resting(w: String) -> void:
	secs(14.)
	for i in 2400: # in the rain 차롱 may have gone to the window to listen (life.gd): she too comes back by herself
		if not st.days.life.has(w):
			break
		m.tick(.05)
	ok("%s has nothing else in hand" % w, not st.days.life.has(w))
	var h: Array = st.tales.home(w)
	ok("%s is back at work: %s" % [w, [body(w).p - h[0][0], body(w).get("secret", false), body(w).act, body(w).fig.clip, st.days.spare.now.get(w)]], body(w).p.distance_to(h[0][0]) < .3 and not body(w).get("secret", false) and body(w).act == "idle" and body(w).fig.clip in ["", "hammer", "act_look", "act_shift", "act_rest"]) # the last three: only a breath taken (spare.gd _breathe)
	ok("your hands are free", not st.running() and not m.talking and m.P.act == "idle" and m.P.fig.tool_k == "" and m.P.fig.cup == null and st.tales.ring.is_empty() and m.hud.bars[0].visible)
func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.title.visible = false
	m.started = true
	m.G.wait = 1e6
	m.alone = 1e6
	st = m.story
	b = m.bond
	m.choose("day", "clear", true)
	Purse.ahead = 0
	print("the anvil")
	for q in [[Tales.STAND, "before the anvil"], [Tales.BARREL + Vector2(.2, .8), "by the barrel"], [Vector2(36.3, -37.9), "before 뚜깡"], [st.tales.tea(Tales.BY.x, Tales.BY.y), "at the cupboard"], [st.tales.tea(Tales.HERS.x, Tales.HERS.y), "beside it"]]:
		ok("room to stand %s" % q[1], Place.stand(q[0], .22))
	at(Tales.BARREL + Vector2(.25, .75))
	m.doing("rest")
	secs(1.)
	ok("the barrel is for sitting on", m.P.act == "sit" and m.P.fig.pose == "chair" and m.P.p.distance_to(Tales.BARREL) < .1)
	m.doing("act")
	secs(1.)
	ok("and one gets up from it onto the ground", m.P.act == "idle" and Place.stand(m.P.p, .15))
	print("when they open")
	m.become("seungjun")
	for w in ["ttukkang", "charong"]:
		ok("%s: nothing for a stranger" % w, st.ready(w) == 0)
		know(w, 13)
		ok("%s: not before fourteen" % w, st.ready(w) == 0)
		know(w, 14)
		b.of(w).reached = {"14": Purse.day()}
		ok("%s: not on the day itself" % w, st.ready(w) == 0)
		know(w, 100)
		ok("%s: the first" % w, st.ready(w) == 14)
		know(w, 59, {done = 3, day = Purse.day() - 9, picks = {"14": 0, "30": 0, "45": 0}, note = 45})
		ok("%s: and the fourth not before sixty" % w, st.ready(w) == 0 and st.asks(w).is_empty())
	for w in ["ttukkang", "charong", "mongeul"]:
		know(w)
	b.post().day = Purse.day() - 1
	var notes := 0
	for d in 3:
		Purse.ahead = d
		b.morning()
		var now: int = b.post().box.filter(func(q): return str(q.k).begins_with("note")).size()
		ok("one note in a morning (%d)" % now, now == notes + 1)
		notes = now
	ok("each has its words", b.post().box.filter(func(q): return str(q.k).begins_with("note")).all(func(q): return b.letter(q)[0].length() > 8))
	Purse.ahead = 0
	print("where")
	know("ttukkang")
	know("charong")
	by("ttukkang")
	ok("뚜깡 by day before the smithy", st.asks("ttukkang") == [["방금 그거, 나한테 친 거야?", "story"]])
	m.choose("day", "rain", true)
	by("ttukkang")
	ok("in the rain she waits outside", Shop.inside_at(body("ttukkang").p) == "" and st.asks("ttukkang").size() == 1)
	m.choose("night", "clear", true)
	at(Vector2(0, 12))
	st.days.beat = 0. # nobody is out yet on something of their own (days.gd)
	m.shop.hours(true)
	ok("nobody hammers by night", st.asks("ttukkang").is_empty() and Shop.inside_at(body("ttukkang").p) == "mend")
	m.choose("day", "clear", true)
	at(Vector2(0, 12))
	ok("차롱's is not begun out of doors", st.asks("charong").is_empty())
	print("hailed")
	know("ttukkang")
	st.tales.stop()
	by("ttukkang")
	st.tales.stop()
	st.tales.hailed = {}
	var heard := 0
	var was := 9.
	for i in 80:
		m.tick(.05)
		var f: Figure = body("ttukkang").fig
		var now: float = f.clip_t if f.clip == "clang" else 9.
		heard += int(now < was)
		was = now
	ok("three strokes as you come by, and the hammer is put down: %d" % heard, heard == 3 and body("ttukkang").fig.tool_k == "" and body("ttukkang").fig.clip != "clang")
	print("both answers, one friend each")
	var lines := {}
	for w in ["ttukkang", "charong"]:
		for pick in 2:
			var me: String = ["seungjun", "minjae"][pick]
			m.become(me)
			know(w)
			var had: int = b.of(w).n
			open(w)
			ok("%s to %s: %s" % [w, me, labels()], labels()[0] == Story.COLD[w][14] and labels()[-1] == "또 봐")
			m.pick(0)
			ok("begun", st.running() and st.step_ == 14)
			lines[w + me] = play(pick, [1., .4] if pick == 0 else [.4, .4])
			ok("%s, answer %d: to its end, %d lines" % [w, pick, lines[w + me].size()], not st.running() and st.pick_of(w, 14) == pick and int(st.rec(w).done) == 1 and lines[w + me].size() >= 6, true)
			ok("nothing gained or lost by the answer", int(b.of(w).n) <= had + 2)
			resting(w)
			ok("not twice", st.ready(w) == 0 and st.asks(w).is_empty())
			ok("%s keeps something of it" % me, not st.kept.is_empty() if w == "ttukkang" else is_instance_valid(st.tales.cup) and st.tales.cup != null)
		ok("%s says different things to different answers" % w, lines[w + "seungjun"] != lines[w + "minjae"])
	ok("they look at what they are doing: %.1f degrees off at most, in %d looks" % [askew, worked], askew < 6. and worked > 40, true)
	ok("the hammer stays in her hand from the first stroke to the last (%d)" % dropped, dropped == 0)
	ok("a right beat is told so", lines.ttukkangseungjun.any(func(l): return l.contains("‘왔냐’야")) and not lines.ttukkangseungjun.any(func(l): return l.contains("불났다")))
	print("the next time")
	Purse.ahead = 1
	for w in ["ttukkang", "charong"]:
		for pick in [1, 0]:
			m.become(["seungjun", "minjae"][pick])
			ok("%s remembers %s's answer" % [w, m.me.who], open(w) == Story.AFTER[w][14][pick])
			m.end_talk()
			ok("once", st.after(w).is_empty())
	# a third friend, for whom nothing of it has happened
	m.become("yuchan")
	know("ttukkang")
	know("charong")
	ok("a third friend can begin both", st.ready("ttukkang") == 14 and st.ready("charong") == 14 and st.kept.is_empty())
	by("charong")
	ok("the cup is still nobody's", st.tales.cup != null and st.pick_of("charong", 14) == -1)
	m.become("hohyeon")
	secs(.2)
	ok("and a fourth, whom they do not know, sees no cup and no hammer", st.tales.cup == null and st.kept.is_empty() and st.tales.offer().is_empty())
	print("a greeting a day")
	m.become("seungjun")
	st.tales.hailed = {}
	b.of("ttukkang").said.erase("anvil_reply")
	for d in 6:
		Purse.ahead = 2 + d
		by("ttukkang")
		at(Tales.STAND)
		secs(2.)
		ok("day %d: you may knock: %s" % [d, m.nearest()], m.nearest() == ["story", "깡, 깡깡"])
		m.doing("story")
		m.hud.toast.text = ""
		secs(6.)
		ok("day %d: she answers: %s" % [d, m.hud.toast.text], m.hud.toast.text.contains("깡, 깡깡") and m.P.fig.tool_k == "" and body("ttukkang").fig.tool_k == "", true)
		ok("once a day", m.nearest() != ["story", "깡, 깡깡"])
	Purse.ahead = 8
	by("ttukkang")
	at(Tales.STAND)
	secs(2.)
	m.doing("story")
	secs(.3)
	m.talk_to(body("ttukkang")) # too soon: she has not answered yet
	secs(.3)
	m.end_talk()
	secs(4.)
	ok("spoken to before she could answer: you may knock again: %s" % [st.tales.offer()], st.tales.offer() == ["story", "깡, 깡깡"])
	m.doing("story")
	secs(6.)
	ok("and then it is done for the day", st.tales.offer().is_empty())
	m.become("dowon")
	m.become("seungjun")
	secs(.2)
	at(Tales.STAND)
	secs(.3)
	ok("also when you have been away and come back", st.tales.offer().is_empty())
	m.become("minjae")
	Purse.ahead = 9
	by("ttukkang")
	at(body("ttukkang").p + Vector2(0., 2.6))
	secs(3.)
	st.tales.hailed = {}
	secs(.4)
	ok("the other one gets a nod, and gives one", body("ttukkang").fig.clip == "nod" and m.P.fig.clip == "nod")
	secs(3.)
	ok("and both are done with it", body("ttukkang").fig.clip != "nod" and m.P.fig.clip == "" and m.P.fig.tool_k == "")
	print("the wall of cups")
	for q in [["seungjun", "잎사귀"], ["minjae", "손잡이"]]:
		m.become(q[0])
		m.choose("night", "clear", true)
		at(m.shop.mats.pantry)
		secs(.2)
		ok("%s's cup is in its place by night: %s" % [q[0], st.tales.tells("p_gap", ["x"])[0]], st.tales.cup_key.contains("pantry") and st.tales.tells("p_gap", ["x"])[0].contains(q[1]) and st.tales.tells("p_cups", ["a", "b", "c"])[1].contains("스물넷이에요"))
		m.choose("day", "clear", true)
		secs(.2)
		ok("and out by day", st.tales.cup_key.contains("tea") and st.tales.tells("p_gap", ["x"])[0].contains("찻집"))
	print("broken off")
	Purse.ahead = 20
	m.become("dowon")
	for w in ["ttukkang", "charong"]:
		for how in ["walk", "bed", "other"]:
			for n in [0, 1] if w == "ttukkang" else [0]:
				know(w)
				open(w)
				m.pick(0)
				play(0, [1., .4], n, "walk" if how == "walk" else "bed")
				if how == "other":
					m.become("gangjae")
					ok("another friend: nothing goes on", not st.running())
					m.become("dowon")
				secs(1.)
				ok("%s, %s after %d: nothing is written, and it waits" % [w, how, n], not st.running() and st.pick_of(w, 14) == -1 and st.ready(w) == 14 and not body(w).get("secret", false) and m.P.fig.tool_k == "" and body(w).fig.tool_k == "")
	know("ttukkang")
	open("ttukkang")
	m.pick(0)
	var l := play(0, [.35, .35])
	ok("a hurried beat, twice, is still a greeting: %d lines" % l.size(), l.any(func(q): return q.contains("불났다")) and l.any(func(q): return q.contains("너밖에 없어")) and st.pick_of("ttukkang", 14) == 0)
	know("ttukkang")
	open("ttukkang")
	m.pick(0)
	l = play(0, [4., 1.2])
	ok("a slow one is not called a hurried one", l.any(func(q): return q.contains("기다려 준")) and not l.any(func(q): return q.contains("급하네") or q.contains("뛰어왔네")) and st.pick_of("ttukkang", 14) == 0)
	Purse.ahead = 30
	know("ttukkang")
	st.tales.hailed = {}
	at(Vector2(0, 12))
	secs(.2)
	at(body("ttukkang").p + Vector2(-1., 1.2))
	secs(.4) # she has just begun to hail you
	var waiting: int = st.tales.ring.size()
	m.talk_to(body("ttukkang"))
	read()
	m.pick(0)
	var most := 0
	for i in 200:
		if m.talking and m.full:
			m.typed = m.full.length()
			m.next_line()
		m.tick(.05)
		most = maxi(most, st.tales.ring.size())
	ok("begun in the middle of her greeting (%d left): only the one showing is heard, %d" % [waiting, most], waiting > 0 and most == 4)
	st.stop()
	print("the four that follow")
	st.stop()
	for w in ["ttukkang", "charong"]:
		for i in range(1, 5):
			var k: int = Bond.STEPS[i]
			var next := []
			for pick in 2:
				for sky in ["clear", "rain"] if pick else ["clear", "snow"]:
					m.become(["seungjun", "minjae"][pick])
					before(w, i, pick)
					var where: String = when(w, k, sky)
					ok("%s: number %d opens" % [w, i + 1], st.ready(w) == k)
					if w == "ttukkang" and k == 30:
						secs(.1)
						ok("a blue thread on your own doorstep: %s" % st.tales.thread, is_instance_valid(st.tales.thread) and st.tales.thread != null and m.shop.doors.any(func(d): return d.id == m.homes.my_home() and d.out.distance_to(Vector2(st.tales.thread.position.x, st.tales.thread.position.z)) < .7))
					come(w, where)
					ok("%s: asked for by name: %s" % [w, labels()], labels()[0] == Story.COLD[w][k])
					var seen: String = str(st.tales.things.keys())
					m.pick(0)
					var said := play(pick)
					next.append(said)
					ok("%s %d, answer %d, %s: to its end, %d lines" % [w, k, pick, sky, said.size()], not st.running() and st.pick_of(w, k) == pick and int(st.rec(w).done) == i + 1 and said.size() >= 7 and not said.any(func(q): return q.contains("{")), true)
					if w == "charong" and k == 30:
						ok("she says what she sees: %s" % said[1], said[1].contains({clear = "볕", rain = "소매", snow = "귀 끝"}[sky]))
					resting(w)
					ok("nothing is left in your hands or on the way: %s" % seen, m.P.fig.prop == null and st.tales.eye_to == 0. and body(w).fig.cup == null and m.tea == 0)
					Purse.ahead += 1
					if w == "ttukkang" and k == 30 and pick == 0: # nobody is caught yawning by somebody who never came
						ok("not a word of a visit there never was: %s" % st.after(w)[1], st.after(w)[1].begins_with("문이 너무 조용해."))
						st.rec(w).came = true
					ok("and the next day they speak of it", st.after(w)[1] == Story.AFTER[w][k][pick])
					Purse.ahead -= 1
			ok("%s %d: two answers, two tales" % [w, k], next[0] != next[2])
	_thread()
	_two()
	ok("whoever has seen all five has seen them all", st.ready("ttukkang") == 0 and st.ready("charong") == 0)
	print("things as your own story has left them")
	for q in [[0, "seungjun"], [1, "minjae"], [-1, "yuchan"]]:
		m.become(q[1])
		for w in ["ttukkang", "charong"]:
			before(w, 5 if q[0] >= 0 else 0, maxi(q[0], 0))
		st.marks()
		var t: Dictionary = st.tales.things
		ok("%s: loupe %s, bundle %s, pot %s" % [q[1], t.has("loupe"), t.has("bundle"), t.pot.get_child(0).name], t.has("loupe") == (q[0] != 1) and t.has("bundle") == (q[0] < 0) and str(t.pot.get_child(0).name).begins_with({0: "potgold", 1: "potgold2", -1: "potcracked"}[q[0]]))
		ok("%s: what the pot and the shelf tell" % q[1], st.tales.tells("m_pot", ["a", "b"])[0].contains("놋쇠") == (q[0] >= 0) and st.tales.tells("p_bundle", ["a"])[0].contains("비었") == (q[0] >= 0))
	m.choose("day", "clear", true)
	for q in [["minjae", 1], ["seungjun", 0]]: # who left the creak in it
		m.become(q[0])
		at(m.shop.mats.mend)
		secs(.2)
		before("ttukkang", 2, q[1])
		st.echo = Vector3.ZERO
		at(Tales.DOOR)
		secs(.2)
		ok("%s: the door %s" % [q[0], "creaks" if q[1] else "is still"], (st.echo != Vector3.ZERO) == (q[1] == 1))
	for w in ["ttukkang", "charong"]: # broken off, at each thing there is to press
		for i in range(1, 5):
			var k: int = Bond.STEPS[i]
			for n in 5:
				var how: String = ["walk", "bed"][n % 2]
				m.become("dowon")
				before(w, i, n % 2)
				come(w, when(w, k, "clear"))
				m.pick(0)
				play(0, [], n, how)
				secs(1.)
				if st.pick_of(w, k) >= 0: # there was less to press than that
					break
				ok("%s, %d, %s after %d: it waits" % [w, k, how, n], not st.running() and st.ready(w) == k and not body(w).get("secret", false) and m.P.fig.cup == null and m.P.fig.prop == null and m.P.fig.tool_k == "" and body(w).fig.cup == null and body(w).act == "idle" and m.tea == 0 and st.tales.eye_to == 0. and (k == 100 or st.tales.things.pot.position.distance_to(st.tales._in("mend", Tales.MANTEL)) < .1))
	Purse.ahead = 30
	m.purse.save("user://test_tales.json")
	var p := Purse.new()
	p.open("user://test_tales.json")
	ok("the book holds it, each in their own", ["ttukkang", "charong"].all(func(w): return int(p.all.seungjun.bond[w].story.picks["14"]) == 0 and int(p.all.minjae.bond[w].story.picks["14"]) == 1 and p.all.yuchan.bond[w].story.picks.is_empty()))
	DirAccess.remove_absolute("user://test_tales.json")
	print("asked %d   problems %d" % [asked, bad])
	quit(1 if bad else 0)

## Only who has stood before the blue thread can speak of it; and only who went in at the oiled door has been there.
func _thread() -> void:
	print("what you have really seen")
	for seen in [false, true]:
		m.become("yuchan")
		before("ttukkang", 1, 0)
		when("ttukkang", 30, "clear")
		secs(.1)
		if seen:
			at(Vector2(st.tales.thread.position.x, st.tales.thread.position.z) + Vector2(.3, .3))
			secs(.2)
		ok("looked at the doorstep: %s" % seen, st.rec("ttukkang").has("thread") == seen)
		come("ttukkang", "")
		m.pick(0)
		var asked_ := ""
		for i in 900:
			if st.mode == "ask":
				asked_ = str(labels()[0])
				break
			if st.mode == "talk":
				m.typed = m.full.length()
				m.next_line()
			m.tick(.05)
		ok("you say what you know: " + asked_, asked_ == ("문 앞에 파란 실이 떨어져 있던데." if seen else "근데 왜 그렇게 빨리 아니래?"))
		m.pick(0)
		ok("and she answers that: " + m.full, m.full.begins_with("…바람이" if seen else "원래 남의 일은"))
		play(0)
	ok("the page keeps both", str(Bond.clean(JSON.parse_string(JSON.stringify(b.all()))).ttukkang.story.get("thread")) == "true")
	at(m.shop.mats.mend)
	secs(.3)
	ok("in at the door you oiled: that is written down", st.rec("ttukkang").get("came") == true)
	at(Vector2(0, 12))
	secs(.3)
## 호현 and 나세라 have five of their own, at steps of their own, under a name of their own. How they are played: check_seeds.gd.
func _two() -> void:
	print("the two who have chapters of their own")
	m.become("hohyeon")
	var r := Bond.fresh()
	r.n = 39
	r.met = Purse.day() - 9
	r.last = Purse.day() - 1
	r.story = {done = 1, day = Purse.day() - 9, picks = {"14": 1}, note = 14}
	b.all().nasera = r
	ok("not at 39", st.route("nasera") == "duet" and st.ready("nasera") == 0)
	b.add("nasera", 1)
	ok("nor on the day it was reached", int(r.n) == 40 and int(r.reached.get("40", -1)) == Purse.day() and st.ready("nasera") == 0)
	var picks := {"40": 0, "48": 1, "56": 0, "72": 1, "100": 0}
	for i in 5:
		r.n = Story.DUET[i]
		Purse.ahead += 1
		ok("one after the other, days between them: %d" % Story.DUET[i], st.ready("nasera") == (Story.DUET[i] if i == 0 else 0))
		Purse.ahead += Story.DUET_GAP - 1
		ok("open: %d" % Story.DUET[i], st.ready("nasera") == Story.DUET[i])
		st.who = "nasera"
		st.step_ = Story.DUET[i]
		st._finish(st.run, picks[str(Story.DUET[i])])
		st.who = ""
		st.mode = ""
		st.walk = null
	ok("all five, and no sixth", int(r.duet.done) == 5 and st.ready("nasera") == 0)
	var o: Dictionary = Bond.clean(JSON.parse_string(JSON.stringify(b.all()))).nasera
	ok("kept, every answer: %s" % o.duet.picks, o.duet.picks == picks and int(o.duet.done) == 5)
	ok("and the ordinary ones as they were", int(o.story.done) == 1 and o.story.picks == {"14": 1})
	ok("nothing else gets in", Story.clean({done = 9, picks = {"14": 1, "41": 0, "72": 7}}, "duet").picks == {"72": 1})
	m.become("dowon")
	var q := Bond.fresh()
	q.n = 100
	q.met = Purse.day() - 9
	q.last = Purse.day() - 1
	b.all().nasera = q
	ok("for anybody else her five are the ordinary ones", st.route("nasera") == "story" and st.ready("nasera") == 14 and st.pick_of("nasera", 40) == -1)
	b.add("nasera", 1)
	ok("and nobody else reaches those steps", not q.reached.has("40"))
	Purse.ahead = 0
	m.become("seungjun")
