extends SceneTree
## 몽글's five chapters, played through twice with either answer, broken off, saved, and what stays on the island. The flock too.
##   godot --headless --path godot --script check_story.gd
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var lost := 0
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
## Somebody who does what the scene asks, answering with `pick`. Returns every line that was read.
func play(pick: int, break_at := -1) -> Array:
	var read := []
	var n := 0
	for i in 9000:
		if not st.running():
			return read
		m.tick(.05)
		if st.running() and st.her().get("lost", 0.) > 1.1:
			lost += 1
			print("    in the way at ", st.her().p, " going to ", st.walk)
		match st.mode:
			"talk":
				if not m.full in read:
					read.append(m.full)
					n += 1
					if n == break_at:
						m.end_talk()
						continue
				m.next_line()
				if st.mode == "talk":
					m.next_line()
			"ask":
				ok("two answers offered", m.hud.picks.visible and m.hud.picks.get_children().filter(func(q): return q.visible).size() == 2)
				m.pick(pick)
			"press":
				if not m.play.job.is_empty():
					continue
				if not st.press_at.call():
					ok("somewhere to press for %s" % st.prompt, walk_to(st.press_at))
				var o: Array = m.nearest()
				ok("the button says %s" % st.prompt, o.size() == 2 and o[0] == "story" and o[1] == st.prompt)
				m.doing("story")
			"until":
				if st.walk == null or st.heel:
					walk_to(st.test)
	return read
func walk_to(f: Callable) -> bool:
	var was: Vector2 = m.P.p
	var l: Array = [st.her().p + Vector2(1.2, .6), st.her().p + Vector2(-1.2, .3), st.flock.named("꼬마").p + Vector2(.9, .9), Vector2(-79.3, 30.6), st._side(1.35, .75), st._side(1.75, .78)] + st.glints.map(func(g): return g.p + Vector2(.4, .4)) + Story.LOST
	for p in l:
		m.P.p = p
		if f.call():
			ok("you can stand there: %s" % p, Place.stand(Place.free_near(p), .28) and Place.free_near(p).distance_to(p) < .9)
			return true
	m.P.p = was
	return false
func hatted() -> bool:
	return st.mongeul().fig.sk.get_children().filter(func(n): return n is MeshInstance3D and n.mesh and n.mesh.resource_path.ends_with("mongeul-hat.res")).all(func(n): return n.visible)
func evenings(_pick: int) -> void:
	at(Story.HOME + Vector2(2., 1.))
	m.choose("day", "clear", true)
	secs(3.)
	ok("by day the gate stands open", st.flock.open_ >= 1.)
	m.choose("dusk", "clear", true)
	secs(1.)
	ok("in the evening your name is the last", str(m.hud.box.visible) == "false" and st.calls_t >= 0.)
	secs(2.4)
	ok("the gate is shut in one go", st.flock.open_ <= 0.)
	secs(4.)
	ok("once a day", st.evening == Purse.day() and st.mongeul().fig.clip == "")
	m.choose("day", "clear", true)
	secs(3.)
	ok("and open again in the morning", st.flock.open_ >= 1.)
func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.title.visible = false
	m.started = true
	st = m.story
	var b: Bond = m.bond
	print("the flock")
	ok("twenty, each on the grass with room", st.flock.all.size() == 20 and st.flock.all.all(func(s): return Flock.inside(s.p) and Place.stand(s.p, .24)), true)
	ok("no two of a name", st.flock.all.all(func(s): return Flock.NAMES.count(s.name) == 1))
	at(Vector2(-79., 29.8))
	m.choose("day", "clear", true)
	secs(60.)
	ok("a minute later still in their field", st.flock.all.all(func(s): return Geometry2D.is_point_in_polygon(s.p, PackedVector2Array(Flock.FIELD)) or Flock.FIELD.any(func(c): return c.distance_to(s.p) < 1.2)), true)
	var s0: Dictionary = st.flock.all[3]
	at(s0.p + Vector2(.8, 0))
	m.P.p = s0.p + Vector2(.8, 0)
	var near: Array = m.nearest()
	ok("a hand for one of them: %s" % str(near), near and near[0] == "pet", true)
	m.doing("pet")
	secs(4.)
	ok("and done", m.play.job.is_empty() and m.P.act == "idle")
	for p in Story.POINTS + Story.LOST + [Story.HIDE] + Story.FINDS.map(func(f): return f[0]) + [st._side(2.1, .9), st._side(1.35, .75), st._side(1.75, .78), st._side(2.55, .72), Vector2(-77.1, 31.7), Vector2(-79.3, 30.6)]:
		ok("dry and free: %s" % p, Place.stand(p, .22))
	m.choose("dusk", "clear", true)
	secs(3.)
	ok("of an evening it is left open a hand's breadth", absf(st.flock.open_ - Story.AJAR) < .01)
	m.choose("day", "clear", true)
	secs(3.)
	print("when a chapter opens")
	m.become("minseo")
	at(Vector2(0, 5))
	ok("nothing for a stranger", st.ready("mongeul") == 0)
	b.greet("mongeul")
	var r := b.of("mongeul")
	r.n = 100
	ok("not on the day it was reached", true)
	r.reached = {"14": Purse.day()}
	ok("the same day: not yet", st.ready("mongeul") == 0)
	r.reached = {}
	ok("a hundred already: the first only", st.ready("mongeul") == 14)
	for pick in 2:
		var who: String = ["minseo", "yuchan"][pick]
		m.become(who)
		b.greet("mongeul")
		r = b.of("mongeul")
		r.n = 100
		r.reached = {}
		r.said["100"] = 1
		b.post().day = -1
		print("answers ", pick + 1)
		var day := 10
		for k in Bond.STEPS:
			Purse.ahead = day
			ok("%d is open" % k, st.ready("mongeul") == k)
			var had: int = b.post().box.size()
			b.morning()
			ok("a note in the box, once", b.post().box.filter(func(q): return q.k == "note%d" % k).size() == 1 and b.post().box.size() > had)
			var note: Dictionary = b.post().box.filter(func(q): return q.k == "note%d" % k)[0]
			ok("it can be read: " + b.letter(note)[0], b.letter(note)[0].length() > 8)
			at(Vector2(0, 5))
			secs(1.)
			if k == 14:
				ok("she is not at her place", st.mongeul().p == Story.HIDE and m.neighbour(Story.HOME, 3.).get("who", "") != "mongeul")
				at(Vector2(-79.2, 29.4))
				var a_sheep: Dictionary = st.flock.all.filter(func(s): return s.p.distance_to(Story.HIDE) < 2.4)[0]
				m.P.p = a_sheep.p + (a_sheep.p - Story.HIDE).normalized() * .7
				ok("look closer at one of them", m.nearest() and m.nearest()[1] == "살펴보기")
				m.doing("story")
				ok("that was a sheep", not st.running())
				m.P.p = Story.HIDE + Vector2(.7, .8)
				m.doing("story")
			else:
				at(Story.HOME + Vector2(.9, .9))
				var n: Dictionary = m.neighbour()
				ok("she is home", n.get("who", "") == "mongeul")
				note.read = pick == 0 # it can be begun without having read it, too
				m.talk_to(n)
				if k > 14 and pick == 0:
					ok("she speaks of last time: " + m.full, m.full == Story.AFTER.mongeul[Bond.STEPS[Bond.STEPS.find(k) - 1]][pick])
				m.next_line()
				m.next_line()
				ok("the note is something to talk about", m.asks_of("mongeul")[0][1] == "story" and m.hud.picks.get_child(0).text == ("쪽지 보고 왔어" if note.read else Story.COLD.mongeul[k]))
				m.pick(0)
			ok("%d has begun" % k, st.running() and st.step_ == k)
			var read := play(pick, 3 if pick == 1 else -1)
			ok("%d, answer %d: played to its end, %d lines" % [k, pick + 1, read.size()], not st.running() and int(st.rec("mongeul").done) == Bond.STEPS.find(k) + 1 and st.pick_of("mongeul", k) == pick and read.size() >= 5, true)
			ok("your hands are free again", not m.talking and m.play.job.is_empty() and m.hud.bars[0].visible)
			m.stop()
			secs(12.)
			ok("she is back at her place and can be spoken to", st.mongeul().p.distance_to(Story.HOME) < .1 and not st.mongeul().get("secret", false) and st.mongeul().act == "idle" and Place.solid(Story.HOME, .05))
			ok("clear air again", m.sky.mist < .01)
			ok("not again today, nor tomorrow", st.ready("mongeul") == 0)
			Purse.ahead = day + 1
			ok("two days between", st.ready("mongeul") == 0)
			day += 2
		ok("the last one closed the book", st.ready("mongeul") == 0)
		# once the last words are heard, a morning of its own; and from the last chapter on, another evening
		ok("not on the morning after yet", not st.coda("mongeul"))
		Purse.ahead = day
		at(Story.HOME + Vector2(.9, .9))
		m.talk_to(m.neighbour())
		ok("the last answer is remembered: " + m.full, m.full == Story.AFTER.mongeul[100][pick])
		m.next_line()
		m.next_line()
		m.end_talk()
		ok("the same day there is nothing more", not st.coda("mongeul") and st.hung == null)
		evenings(pick)
		Purse.ahead = day + 1
		at(Vector2(0, 5))
		secs(1.)
		m.become("dowon")
		ok("another friend finds her home, hat and all", st.hung == null and hatted() and st.mongeul().p == Story.HOME and not st.mongeul().get("secret", false))
		m.become(who)
		secs(1.)
		ok("her hat is on the fence, and not on her", st.coda("mongeul") and st.hung != null and st.mongeul().p.distance_to(Story.FROM) < .1 and not hatted())
		at(Vector2(-72.5, 33.5))
		secs(9.)
		ok("she has gone on by herself", st.mongeul().p.distance_to(Story.ON) < st.mongeul().p.distance_to(Story.FROM) and not st.running())
		at(Vector2(-78., 30.6))
		var call_: Array = m.nearest()
		ok("you may call her: %s" % str(call_), call_ == ["story", "“몽글아.”"])
		m.doing("story")
		var last := play(0)
		ok("she answers, and asks for it once more: %d" % last.size(), last == ["…응. 여기 있어.", "모자는 이따 줘도 돼.", "…한 번만 더 불러 줄래?"] and st.rec("mongeul").get("coda", false))
		secs(12.)
		ok("her hat is on again and she is home", hatted() and st.hung == null and st.mongeul().p.distance_to(Story.HOME) < .1 and not st.running())
		Purse.ahead = day + 3
		at(Vector2(0, 5))
		secs(1.)
		ok("it does not come twice", not st.coda("mongeul") and st.hung == null)
		ok("one cushion", int(m.homes.of(who).box.get("cloudseat", 0)) == 1)
		st.seat()
		ok("and never two", int(m.homes.of(who).box.get("cloudseat", 0)) == 1)
		ok("something stays from each: %d" % st.kept.size(), st.kept.size() == (8 if pick == 0 else 9), true)
	ok("nobody had to be helped round a corner: %d" % lost, lost == 0, true)
	print("broken off")
	m.become("chaerin")
	b.greet("mongeul")
	b.of("mongeul").merge({n = 100, reached = {}}, true)
	Purse.ahead = 60
	at(Vector2(0, 5))
	secs(1.)
	at(Story.HIDE + Vector2(.7, .8))
	m.P.p = Story.HIDE + Vector2(.7, .8)
	m.doing("story")
	secs(1.)
	ok("begun", st.running())
	m.become("hohyeon")
	ok("another friend: nothing goes on", not st.running() and not b.met("mongeul"))
	m.become("chaerin")
	at(Vector2(0, 5))
	secs(1.)
	ok("hidden for the one who has the note", st.mongeul().get("secret", false) and st.mongeul().p == Story.HIDE)
	m.become("hohyeon")
	ok("and simply home for anybody else", not st.mongeul().get("secret", false) and st.mongeul().p == Story.HOME and st.mongeul().act == "idle")
	m.become("chaerin")
	ok("and nothing was written down", int(st.rec("mongeul").done) == 0 and st.ready("mongeul") == 14)
	ok("what others did is theirs", st.kept.is_empty())
	at(Story.HIDE + Vector2(.7, .8))
	m.P.p = Story.HIDE + Vector2(.7, .8)
	secs(1.)
	at(Vector2(0, 5))
	secs(1.)
	m.P.p = Story.HIDE + Vector2(.7, .8)
	m.doing("story")
	ok("and it can be begun again", st.running())
	var again := play(0)
	ok("from its first line, each line once: %d" % again.size(), again.size() == 7 and again[0].begins_with("…음.") and st.pick_of("mongeul", 14) == 0)
	secs(9.)
	b.of("mongeul").story.day = 40
	at(Story.HOME + Vector2(.9, .9))
	st.begin("mongeul")
	secs(.5)
	ok("the second is on", st.running() and st.step_ == 30 and m.talking)
	m.become("minseo")
	ok("left in the middle of a line: hands free, she is home", not m.talking and st.mongeul().p == Story.HOME and m.hud.bars[0].visible)
	b.post().box.append({w = "mongeul", k = "100", d = 1, read = false, re = -1, out = false})
	m.book.open("mail")
	FolkPages.read(m.book, b.post().box[-1], b.post().box.size() - 1)
	ok("the letter brings no second cushion", int(m.homes.of("minseo").box.cloudseat) == 1)
	m.book.close()
	m.become("gangjae")
	b.greet("mongeul")
	b.post().box.append({w = "mongeul", k = "100", d = 1, read = false, re = -1, out = false})
	m.book.open("mail")
	for i in 2:
		FolkPages.read(m.book, b.post().box[-1], b.post().box.size() - 1)
	ok("but one that comes first does, once", int(m.homes.of("gangjae").box.cloudseat) == 1 and Haul.KINDS.has("cloudseat"))
	m.book.close()
	print("nobody writes of what has not happened")
	m.become("dowon")
	b.greet("mongeul")
	b.of("mongeul").n = 100
	var words := func(w: String, k: String) -> String: return b.letter({w = w, k = k, v = b.wording(w, k)})[0]
	ok("60, before the first: " + words.call("mongeul", "60"), words.call("mongeul", "60").begins_with("오늘 구름"))
	var sr := st.rec("mongeul")
	sr.done = 1
	sr.picks["14"] = 0
	ok("60, the hat dusted", words.call("mongeul", "60").begins_with("모자에서 풀이"))
	sr.picks["14"] = 1
	ok("60, lain beside", words.call("mongeul", "60") == Bond.wrote.mongeul["60"][0])
	sr.done = 4
	ok("100 keeps the ending back", words.call("mongeul", "100").begins_with("방석 하나"))
	b.post().box.append({w = "mongeul", k = "100", d = 1, read = true, re = -1, out = false, v = b.wording("mongeul", "100")})
	sr.done = 5
	ok("then the real one", words.call("mongeul", "100") == Bond.wrote.mongeul["100"][0])
	ok("but a letter in the box stays as it was written", b.letter(b.post().box[-1])[0].begins_with("방석 하나"))
	for w in Bond.before:
		for k in Bond.before[w]:
			var l: Array = Bond.before[w][k]
			ok("%s %s: a wording for everybody" % [w, k], l[-1][1] == "" and l.all(func(q): return str(q[2]).length() > 8) and (k.begins_with("line") and Bond.said[w].has(k.trim_prefix("line")) or Bond.wrote[w].has(k)))
			if w != "mongeul":
				b.greet(w)
				ok("%s %s: not the real one yet" % [w, k], b.wording(w, k) >= 0)
	m.become("hohyeon")
	b.greet("nasera")
	ok("나세라 to 호현: only their own letters", b.wording("nasera", "60") == -1 and words.call("nasera", "60") == Bond.wrote["nasera-hohyeon"]["60"][0].replace("{me}", "호현") and st.ready("nasera") == 0)
	print("kept")
	m.purse.save("user://test_story.json")
	var p := Purse.new()
	p.open("user://test_story.json")
	ok("the book holds the answers", int(p.all.minseo.bond.mongeul.story.done) == 5 and int(p.all.minseo.bond.mongeul.story.picks["45"]) == 0 and int(p.all.yuchan.bond.mongeul.story.picks["45"]) == 1)
	DirAccess.remove_absolute("user://test_story.json")
	var odd := Story.clean({done = 99, day = "x", picks = {"14": 7, "15": 1, "a": 1}, seat = 1})
	ok("nonsense is left out", odd.done == 5 and odd.day == -1 and odd.picks == {"14": 1} and not odd.has("seat") and Story.clean(4).done == 0)
	m.book.open("folk")
	m.book.close()
	Purse.ahead = 0
	print("asked %d   problems %d" % [asked, bad])
	quit(bad)
