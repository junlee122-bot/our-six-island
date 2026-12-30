extends SceneTree
## 몽글's visit (H07): asked for, refused, put off, walked out of, and seen to its end in each size of home.
##   godot --headless --path godot --script check_visit.gd
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var v: Visit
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
func fresh(who: String, day: int, n := 40) -> void:
	m.become(who)
	Purse.ahead = day
	m.bond.greet("mongeul")
	var r: Dictionary = m.bond.of("mongeul")
	r.n = n
	r.reached = {}
	r.erase("visit")
	r.said = {"14": 1, "30": 1}
	r.story = {done = 2, day = day - 9, picks = {"14": 0, "30": 0}, note = 30}
	r.said.story14 = 1
	r.said.story30 = 1
	m.choose("day", "clear", true)
func talk() -> String:
	at(Story.HOME + Vector2(.9, .9))
	m.talk_to(m.neighbour())
	var s: String = m.full
	for i in 6:
		m.next_line()
	return s
func say_yes(yes := true) -> void:
	m.pick(0 if yes else 1)
	for i in 4:
		m.next_line()
func go_home() -> void:
	secs(.5)
	at(v.my_door().out)
	secs(.2)
	at(m.shop.mats[m.homes.my_home()] + Vector2(0, -.3))
	secs(.4)
## Lets it run and answers. `picks` in turn; at `leave` lines read, walks out of the house.
func play(picks: Array, leave := -1) -> Array:
	var read := []
	var n := 0
	for i in 5000:
		if not st.running():
			return read
		m.tick(.05)
		if st.running() and st.her().get("lost", 0.) > 1.1:
			ok("nothing in her way at %s to %s" % [st.her().p, st.walk], false)
		if read.size() == leave:
			m.end_talk()
			at(v.my_door().out)
			secs(.3)
			return read
		match st.mode:
			"talk":
				if not m.full in read:
					read.append(m.full)
				m.next_line()
				if st.mode == "talk":
					m.next_line()
			"ask":
				m.pick(picks[mini(n, picks.size() - 1)])
				n += 1
			"press":
				m.P.p = v.mine
				var o: Array = m.nearest()
				ok("the button says %s: %s" % [st.prompt, o], o.size() == 2 and o[1] == st.prompt)
				m.doing("story")
			"until":
				if v.inside_ and st.walk == null and m.P.p.distance_to(st.her().p) > 2.5:
					m.P.p = v.mine
	return read
func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.title.visible = false
	m.started = true
	st = m.story
	v = st.visit
	print("when she asks")
	fresh("minseo", 20, 29)
	ok("29: not yet", not v.wants())
	fresh("minseo", 20, 30)
	ok("30: she does", v.wants())
	m.choose("day", "rain", true)
	ok("never of a sky that is not there", not v.wants())
	m.choose("dusk", "clear", true)
	ok("nor in the evening", not v.wants())
	m.choose("day", "clear", true)
	m.bond.of("mongeul").story.done = 1
	ok("her own chapter first", st.ready("mongeul") == 30 and not v.wants())
	m.bond.of("mongeul").story.done = 2
	var n0: int = m.bond.of("mongeul").n
	var first := talk()
	ok("she begins it: " + first, first == Visit.ASK[0])
	ok("two answers, above what you may ask: %s" % str(m.asks_of("mongeul").map(func(q): return q[0])), m.hud.picks.get_child(0).text == "그래, 우리 집으로 와" and m.hud.picks.get_child(1).text == "오늘은 어려워" and m.asks_of("mongeul").size() > 3)
	say_yes(false)
	ok("no is an answer", not m.talking and v.stage == "" and int(v.rec().next) == Purse.day() + 3 and not v.wants() and v.asks().is_empty())
	Purse.ahead = 23
	ok("three days later she may ask again", v.wants())
	talk()
	m.end_talk()
	ok("walked off without an answer: nothing is settled", not v.rec().yes == Purse.day())
	at(Vector2(0, 5))
	secs(1.)
	ok("and she stays with her sheep", st.mongeul().p == Story.HOME)
	print("at each home")
	var k := 0
	for size in 3:
		for a in 2:
			var who: String = ["minseo", "yuchan"][a]
			fresh(who, 30 + k * 5)
			k += 1
			var h: Dictionary = m.homes.of(who)
			h.size = size
			if size == 1:
				h.box = {cloudseat = 1}
			talk()
			say_yes()
			ok("agreed", int(v.rec().yes) == Purse.day())
			go_home()
			ok("inside", m.shop.id == m.homes.my_home())
			if size == 1 and a == 0:
				m.homes.take_out("cloudseat")
			secs(1.)
			ok("she waits outside the door", v.stage == "door" and st.mongeul().p.distance_to(v.my_door().out) < 2.4 and st.mongeul().get("secret", false))
			ok("no knock yet", v.offer().is_empty())
			secs(2.)
			ok("two knocks: %s" % str(m.nearest()), v.knock_t > 0. and m.nearest() == ["story", "문 열어 주기"])
			m.doing("story")
			var read := play([0, a, a])
			ok("size %d, answer %d: %d lines" % [size, a + 1, read.size()], not st.running() and int(v.rec().done) == Purse.day() and int(v.rec().n) == 2 + a and "잠깐, 뒤에 붙은 저건 꼬리로 치자." in read, true)
			ok("her word for your answer", ("그럼 딱 맞네. 네가 한 마리 더 맡아 줬구나." if a else "응. 둘. 꼬리는 덤이야.") in read)
			ok("your hands are free", not m.talking and m.P.fig.clip == "" and m.hud.bars[0].visible and m.play.job.is_empty())
			secs(3.)
			ok("the eye is back, the sky empty, and she is home", v.near < .01 and v.stage == "" and st.mongeul().p == Story.HOME and not st.mongeul().get("secret", false))
			ok("not a point of 정 for it, nor a thing", int(m.bond.of("mongeul").n) <= n0 + 12 and int(m.bond.of("mongeul").story.done) == 2)
			ok("she does not ask twice", not v.wants())
			Purse.ahead += 1
			secs(6.)
			ok("on another clear day they come past by themselves", v.sheep.size() == 4 and v.passed == Purse.day() and not st.running())
			at(Vector2(0, 5))
			secs(1.)
			ok("and are gone", v.sheep.is_empty())
			var word := talk()
			ok("she remembers: " + word, word == Visit.AFTER[2 + a])
			m.end_talk()
			ok("once", v.opening().is_empty())
	print("otherwise")
	for a in [1, 2]:
		fresh("dowon", 80 + a * 5)
		talk()
		say_yes()
		go_home()
		secs(3.2)
		m.doing("story")
		var read := play([a])
		ok("at the door, answer %d: %s" % [a + 1, read.back()], int(v.rec().done) < 0 and int(v.rec().next) == Purse.day() + 2 and v.stage == "" and not v.wants())
	fresh("dowon", 100)
	talk()
	say_yes()
	at(v.my_door().out + Vector2(0, 60))
	secs(.5)
	ok("not out of thin air: she comes while nobody looks", v.stage == "door")
	at(st.mongeul().p + Vector2(.9, .9))
	ok("met outside: %s" % str(m.nearest()), m.nearest() == ["story", "몽글 맞이하기"])
	m.doing("story")
	for i in 60:
		m.tick(.05)
		if st.mode == "talk":
			m.next_line()
		elif st.mode == "ask":
			m.pick(0)
			break
	ok("she will come in after you", st.mode == "until" and not m.talking)
	at(m.shop.mats[m.homes.my_home()] + Vector2(0, -.3))
	secs(.4)
	var r2 := play([0, 0])
	ok("and so she does: %d" % r2.size(), int(v.rec().done) == Purse.day() and not "나야. 구름 보러 왔어. 들어가도 돼?" in r2)
	fresh("dowon", 110)
	talk()
	say_yes()
	go_home()
	secs(3.2)
	m.doing("story")
	play([0, 0], 4)
	ok("walked out in the middle: it is over, and nothing is written", not st.running() and v.stage == "" and int(v.rec().done) < 0 and v.sheep.is_empty() and not m.talking)
	secs(2.)
	ok("the eye let go", v.near < .01 and m.P.fig.clip == "")
	fresh("dowon", 120)
	talk()
	say_yes()
	at(Vector2(0, 5))
	secs(1.)
	m.choose("dusk", "clear", true)
	secs(1.)
	ok("the light went: she goes home and means to ask again", v.stage == "" and st.mongeul().p == Story.HOME and int(v.rec().missed) == 1 and int(v.rec().yes) < 0)
	m.choose("day", "clear", true)
	Purse.ahead = 121
	ok("in other words: " + talk(), m.full == Visit.AGAIN[1] or m.full == Visit.AGAIN[0])
	say_yes()
	go_home()
	secs(1.5)
	m.become("hohyeon")
	secs(.5)
	ok("another friend's door is not knocked at", v.stage == "" and not st.mongeul().get("secret", false) and not v.has())
	fresh("dowon", 130)
	var hh: Dictionary = m.homes.of("dowon")
	hh.size = 0
	hh.put = [["cot", 0, -2.2, -1.2, 0.], ["sofa", 0, .9, -1.6, 0.], ["sofa", 0, .9, -.6, 0.], ["table", 0, .3, .2, 0.]].filter(func(q): return Haul.KINDS.has(q[0]))
	talk()
	say_yes()
	go_home()
	secs(3.2)
	m.doing("story")
	var r3 := play([0])
	ok("no room at the window: %s" % r3.back(), int(v.rec().done) < 0 and "창가에 발 둘 데가 없네. 괜찮아. 다음에 또 올게." in r3 and v.stage == "")
	print("kept")
	m.become("yuchan")
	m.purse.save("user://test_visit.json")
	var p := Purse.new()
	p.open("user://test_visit.json")
	ok("in the book", int(p.all.yuchan.bond.mongeul.visit.n) == 3 and int(p.all.minseo.bond.mongeul.visit.n) == 2)
	DirAccess.remove_absolute("user://test_visit.json")
	var odd := Visit.clean({done = "x", n = 9, next = 3., missed = 4, junk = 1})
	ok("nonsense is left out", odd == {next = 3, yes = -1, done = -1, n = 0, missed = 1} and Visit.clean(3).n == 0)
	Purse.ahead = 0
	print("asked %d   problems %d" % [asked, bad])
	quit(bad)
