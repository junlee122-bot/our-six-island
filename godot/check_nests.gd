extends SceneTree
## Where residents live (nests.gd): who is where at which hour, knocking, being let in or met outside, what is there to touch,
## the one thing you do together (both answers, walking out of it, being put to bed), what they say of it later, and the page it is kept on.
##   godot --headless --path godot --script check_nests.gd        (-- and names of rooms: only those, to run them side by side; hours: only the day of everybody)
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var n: Nests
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
func fresh(who: String, n_: int, day := 20001) -> void:
	st.stop()
	if m.talking:
		m.end_talk()
	m.play.leave()
	m.P.act = "idle"
	Purse.ahead = 0
	Purse.ahead = day - Purse.day()
	at(Vector2(0, 12))
	var r: Dictionary = m.bond.of(who)
	r.met = day - 30
	r.n = n_
	r.last = day - 1
	r.hi = -1
	r.reached = {}
	r.said = {"14": 1, "30": 1, "known": 1}
	r.erase("nest")
	r.erase("story")
	if who == "mongeul": # her chapters come first: nothing of them is waiting
		r.story = {done = 2, day = day - 9, picks = {"14": 0, "30": 0}, note = 30}
		r.said.story14 = 1
		r.said.story30 = 1
		r.said.visited = 1
		r.visit = {next = -1, yes = day - 9, done = day - 8, n = 2, missed = 0}
	m.shop.going = {}
	secs(.2)
func hour(t: String, w := "clear") -> void:
	m.choose(t, w, true)
	m.sky.time = t
	early(t)
	at(Vector2(0, 12))
	m.shop.hours(true)
	secs(.2)
func early(t: String) -> void: # the hour begins now: nobody is out yet on something of their own (days.gd)
	m.story.days.was = t
	m.story.days.beat = 0.
func body(who: String) -> Dictionary:
	return m.crowd.filter(func(q): return q.who == who)[0]
func room_of(who: String) -> String:
	return Shop.inside_at(body(who).p)
func shop_of(k: String) -> String: # behind which shop
	return Nests.INNER[k][0] if Nests.INNER.has(k) else ""
func before(k: String) -> void: # the door
	at(Nests.before(k) if Nests.INNER.has(k) else m.shop.doors.filter(func(d): return d.id == k)[0].out)
	secs(.2)
## An hour when somebody of this room is in it, or is not. 20001 is an odd day.
func hour_of(k: String, home := true) -> void:
	for d in 2:
		for t in ["night", "dusk", "day"]:
			m.sky.time = t
			m.sky.weather = "clear"
			early(t)
			var w = Nests.where(m, Nests.HOST[k])
			if (w == k) == home and not (shop_of(k) == "antique" and t == "day"):
				hour(t)
				return
		Purse.ahead += 1
	ok("%s: there is such an hour" % k, false)
func button() -> Array:
	return m.nearest()
func knock(k: String) -> void:
	before(k)
	var b := button()
	ok("%s: the button at the door is to knock (%s)" % [k, b], b.size() == 2 and b[1].ends_with("문 두드리기"))
	m.doing(b[0])
	secs(5.)
func read() -> Array: # everything in the box, to its end
	var l := []
	for i in 12:
		if not m.talking or m.hud.picks.visible:
			break
		l.append(m.full)
		m.typed = m.full.length()
		m.next_line()
	return l
## Runs a scene. Presses whatever there is to press where it can be pressed; `a` is the answer; `leave` = after how many presses you walk out.
func play(a: int, spots: Array, leave := -1, how := "door") -> Array:
	var l := []
	var pressed := 0
	var idle := 0
	for i in 4000:
		if n.room == "":
			return l
		m.tick(.05)
		idle += 1
		if idle > 900:
			ok("the scene goes on (%s, %s)" % [st.mode, st.prompt], false)
			return l
		if st.mode == "talk" and m.talking:
			m.typed = m.full.length()
			if m.full and (l.is_empty() or l[-1] != m.full):
				l.append(m.full)
			m.next_line()
			idle = 0
		elif st.mode == "ask":
			m.pick(a)
			idle = 0
		elif st.mode == "press" and idle > 8:
			if pressed == leave:
				if how == "door":
					m.shop.doing("leave")
				else:
					st.stop()
				secs(2.)
				return l
			for p in spots:
				at(Shop.base(m.shop.id) + p)
				m.tick(.05)
				var b := button()
				if b and b[0] == "story":
					m.doing("story")
					pressed += 1
					idle = 0
					break
	return l

func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.title.visible = false
	m.started = true
	st = m.story
	n = st.nests
	m.become("minseo")
	only = Array(OS.get_cmdline_user_args()).filter(func(k): return Nests.HOST.has(k))
	var hours := "hours" in OS.get_cmdline_user_args()
	if only.is_empty():
		only = [] if hours else Nests.HOST.keys()
		hours_()
		dawn()
		keeping()
		m.become("minseo")
	if "dock" in only: # on an island where everybody has moved in: else there is no such door
		m.ledger.hear({way = "few", day = Purse.day(), live = _everybody(), coming = null})
	doors_()
	things()
	scenes()
	Purse.ahead = 0
	print("asked %d   problems %d" % [asked, bad])
	quit(bad)
var only: Array = []
func _everybody() -> Dictionary:
	var l := {}
	for w in Nests.HOST.values() + Nests.ALSO.values():
		l[w] = ["house", 0]
	return l

func hours_() -> void:
	fresh("jeong", 0)
	for d in 2:
		for t in ["day", "dusk", "night"]:
			for w in ["clear", "rain"]:
				hour(t, w)
				for q in m.crowd:
					var k = Nests.where(m, q.who)
					if k == null:
						continue
					ok("%s, %s %s, day %d: at '%s', is '%s'" % [q.who, w, t, d, k, room_of(q.who)], room_of(q.who) == k)
					var y: float = q.fig.root.position.y
					ok("%s stands or sits where they are (%s)" % [q.who, k], absf(y - Place.walk_y(q.p.x, q.p.y)) < .75 and Vector2(q.fig.root.position.x, q.fig.root.position.z).distance_to(q.p) < .1 and (q.act == "sit") == (q.who == "frieren" and k == "bakery"))
				if t == "day":
					ok("by day somebody is behind every counter", Nests.WORK.values().all(func(k): return m.crowd.any(func(q): return room_of(q.who) == k)))
				if t == "night":
					ok("the island is never empty at night (%d)" % d, m.crowd.filter(func(q): return room_of(q.who) == "" and not q.get("secret", false)).size() >= 2)
		Purse.ahead += 1
	hour("day")
	# nobody vanishes before your eyes
	at(body("ttukkang").p + Vector2(1.6, 1.6))
	secs(.2)
	var p: Vector2 = body("ttukkang").p
	m.sky.time = "night"
	secs(2.)
	ok("while you look, 뚜깡 stays", body("ttukkang").p == p)
	at(Vector2(0, 12))
	var t := 0.
	while room_of("ttukkang") != "mend" and t < 90.:
		m.tick(.05)
		t += .05
	ok("and goes in by herself when you are away, %.0f s" % t, room_of("ttukkang") == "mend")
	ok("nobody is there twice", m.crowd.filter(func(q): return q.who == "ttukkang").size() == 1)

func _free(b: Dictionary) -> bool:
	Place.drop_solid(b.who)
	var o := Place.stand(b.p, .2)
	Place.put_solid(b.who, [b.p.x, b.p.y, .3, 0., 0.])
	return o
func doors_() -> void:
	for k: String in only:
		var w: String = Nests.HOST[k]
		var out_ := shop_of(k)
		# not close yet: they come out, and can be talked to and given things
		fresh(w, 5)
		hour_of(k)
		knock(k)
		var b := body(w)
		ok("%s: under 30 you are not let in" % k, m.shop.id == out_ and not n._known(w))
		ok("%s: but %s comes out to you and talks" % [k, w], m.talking and m.mate == b and b.p.distance_to(m.P.p) < 3.5 and m.full == Nests.OUTSIDE[w])
		ok("%s: on ground where one can stand" % k, _free(b))
		read()
		ok("%s: the ordinary talk follows, with everything to choose" % k, m.hud.picks.visible and m.asks_of(w).any(func(o): return o[1] is String and o[1] == "gift"))
		m.end_talk()
		at(Vector2(0, 12))
		m.shop.hours(true)
		secs(.4)
		ok("%s: afterwards they go in again" % k, room_of(w) == k)
		# never met: hello comes first and nothing before it
		m.bond.of(w).met = -1
		knock(k)
		ok("%s: a stranger at the door is greeted as one" % k, m.talking and m.full != Nests.OUTSIDE[w])
		m.end_talk()
		# invited
		fresh(w, 32)
		if w in ["naru"] + Settle.WHO: # the news of the move comes first (check_stay.gd, check_settle.gd)
			m.bond.of(w).said.moved = Purse.day() - 9
			m.bond.of(w).said.settled = Purse.day() - 8
		hour_of(k, false)
		at(b.p + Vector2(.9, .7))
		m.talk_to(b)
		ok("%s: at 30 they say where to knock" % k, m.full == Nests.INVITE[w])
		read()
		m.end_talk()
		m.talk_to(b)
		ok("%s: once" % k, m.full != Nests.INVITE[w])
		m.end_talk()
		# away
		if b.p.distance_to(Nests.before(k) if out_ else m.shop.doors.filter(func(d): return d.id == k)[0].out) < 8.: # right at the door they would simply be talked to
			b.p = Vector2(0, 40)
		before(k)
		m.doing(button()[0])
		var told := false
		for i in 50:
			m.tick(.05)
			told = told or m.hud.card2.visible
		ok("%s: when nobody is in, the door says where they are" % k, m.shop.id == out_ and not m.talking and told)
		hour_of(k)
		ok("%s: at home at that hour" % k, room_of(w) == k)
		knock(k)
		ok("%s: friends are let in (%s)" % [k, m.shop.id], m.shop.id == k and room_of(w) == k)
		ok("%s: and it is remembered" % k, n._known(w))
		ok("%s: greeted" % k, m.hud.sheets.has(w))
		# the hour turns while you are their guest
		m.sky.time = "day" if m.sky.time != "day" else "dusk"
		secs(3.)
		ok("%s: they stay with their guest when the hour turns" % k, room_of(w) == k)
		m.shop.doing("leave")
		secs(2.)
		ok("%s: out again (%s)" % [k, m.shop.id], m.shop.id == out_)
		ok("%s: and then they go where they belong" % k, room_of(w) == Nests.where(m, w))
		ok("%s: you stand where you can walk" % k, Place.stand(m.P.p, .2))

func enter(k: String, w: String, day := 20001) -> void:
	fresh(w, 40, day)
	hour_of(k)
	knock(k)
func things() -> void:
	for k in only:
		var w: String = Nests.HOST[k]
		enter(k, w)
		var tell := 0
		for q in Shop.ROOMS[k].touch:
			at(Shop.base(k) + Vector2(q[1], q[2]))
			secs(.1)
			ok("%s: one can stand by %s" % [k, q[0]], Place.stand(Shop.base(k) + Vector2(q[1], q[2]), .16))
			var b := button()
			ok("%s: %s can be touched (%s)" % [k, q[0], b], b == [q[0], q[4]])
			ok("%s: %s has something to tell" % [k, q[0]], Shop.TELL.has(q[0]) and Shop.TELL[q[0]][4].size() >= 3)
			m.doing(q[0])
			var told := false
			for i in 140:
				m.tick(.05)
				told = told or m.hud.card2.visible
				if m.play.job.is_empty():
					break
			ok("%s: and tells it" % q[0], told and m.play.job.is_empty() and m.P.act != "work")
			tell += 1
		ok("%s: things to touch" % k, tell >= 5)
		var l: Array = m.shop.room.info.seats
		for s_ in l: # the seats
			at(Shop.base(k) + Vector2(s_[0], s_[1]) + Vector2(sin(s_[2]), cos(s_[2])) * .3)
			secs(.1)
			ok("%s: a seat (%s)" % [k, button()], button() == ["seat", "앉기"])
			m.doing("seat")
			secs(.8)
			ok("%s: seated" % k, m.P.act == "sit")
			m.stop()
			secs(.3)
			ok("%s: and up again on the floor" % k, Place.stand(m.P.p, .15))
		at(m.shop.mats[k])
		secs(.1)
		ok("%s: the way out (%s)" % [k, button()], button().size() == 2 and button()[0] == "leave")
		ok("%s on the map stands over a roof" % k, m.shop.on_map(m.P.p).length() > 20.)
		# every free place can be reached from the mat
		var seen := {}
		var todo := [Vector2i.ZERO]
		while todo:
			var c: Vector2i = todo.pop_back()
			if seen.has(c) or not Place.stand(m.shop.mats[k] + Vector2(c) * .15, .2):
				continue
			seen[c] = true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				todo.append(c + d)
		var blind := 0
		for c in seen:
			m.P.p = m.shop.mats[k] + Vector2(c) * .15
			blind += int(not m.shop.sees(m.shop.yaw_in(0.)))
		ok("%s: no wall before you (%d of %d places)" % [k, blind, seen.size()], blind < seen.size() * .03 and seen.size() > 500)
		for q in Shop.ROOMS[k].touch:
			ok("%s: %s can be walked to" % [k, q[0]], seen.keys().any(func(c): return (m.shop.mats[k] + Vector2(c) * .15).distance_to(Shop.base(k) + Vector2(q[1], q[2])) < .4))

const SPOTS := {mend = [Vector2(-2.1, -1.7)], pantry = [Vector2(-3., -1.5), Vector2(-1.0, 1.3), Vector2(1., 1.3)], plum = [Vector2(-.35, -1.7), Vector2(3.05, .4), Vector2(3.4, -1.8)]}
func spots_(k: String) -> Array:
	if SPOTS.has(k):
		return SPOTS[k]
	var l := []
	for o in NestRooms.ALL[k].scene:
		if o[0] == "press":
			l.append(Vector2(o[2][0], o[2][1]))
		if o[0] == "sit":
			for i in [o[2], o[3]]:
				var c: Array = m.shop.floors[k].seats[i]
				l.append(Vector2(c[0] + sin(c[2]) * .5, c[1] + cos(c[2]) * .5))
	return l
func ask_(w: String) -> void:
	at(body(w).p + Vector2(.55, .75))
	m.talk_to(body(w))
	read()
	if m.presents.on(): # something they have for you comes first; it can wait, and then the rest is there
		m.pick(1)
	var i: int = m.asks_of(w).find([Nests.ASK[w], "nest"])
	ok("%s: it can be asked about" % w, i == 0)
	m.pick(maxi(0, i))
func scenes() -> void:
	for k in only:
		var w: String = Nests.HOST[k]
		for a in 2:
			enter(k, w)
			ask_(w)
			ok("%s: the scene begins" % k, n.room == k and st.running())
			var had: int = m.bond.of(w).n
			var spots: Array = spots_(k) if a == 0 else spots_(k).slice(1) + spots_(k).slice(0, 1)
			var l := play(a, spots)
			ok("%s: played to its end with answer %d, %d lines" % [k, a, l.size()], n.done(w) and int(n.rec(w).pick) == a and l.size() >= 5)
			ok("%s: nothing gained or lost by it" % k, m.bond.of(w).n == had)
			ok("%s: they are free again" % k, not st.running() and not body(w).get("secret", false) and not m.talking)
			ok("%s: still in the room, standing or seated where one can" % k, room_of(w) == k)
			secs(1.)
			ok("%s: not offered again" % k, n.asks(w).is_empty())
			for t in Nests.SINCE:
				if Nests.SINCE[t][0] == w:
					ok("%s: %s remembers" % [k, t], n.tells(t, Shop.TELL[t][4])[0] == Nests.SINCE[t][1][a])
			# the same day nothing is said of it; the next day once
			m.stop()
			m.shop.doing("leave")
			secs(2.)
			ok("%s: nothing of it the same day" % k, n.opening(w).is_empty())
			Purse.ahead += 1
			hour_of(k, false)
			var q := body(w)
			ok("%s: on their feet at work" % k, (q.act != "sit" or w == "frieren") and q.fig.bed == 0. and (q.fig.cup == null or q.has("tea")))
			at(q.p + Vector2(.8, .7))
			m.talk_to(q)
			ok("%s: spoken of the next day" % k, m.full == Nests.AFTER[w][a])
			read()
			m.end_talk()
			ok("%s: once" % k, n.opening(w).is_empty())
		# walking out of it, or being taken out of it, writes nothing down and it waits
		for how in ["door", "stop"]:
			enter(k, w)
			ask_(w)
			play(0, spots_(k), 0 if k != "plum" else 1, how)
			ok("%s: broken off by '%s', nothing is written" % [k, how], not n.done(w) and n._known(w) and n.room == "" and not st.running())
			ok("%s: they are at their place again" % k, not body(w).get("secret", false) and body(w).act != "sit")
			hour_of(k)
			knock(k)
			ok("%s: and can be asked once more" % k, m.shop.id == k and n.asks(w).size() == 1)

## Still at home when the hour has just turned: a friend comes in all the same, and is not told to become one.
func dawn() -> void:
	for k in ["pantry", "nest", "quarters"]:
		var w: String = Nests.HOST[k]
		for f in [40, 5]:
			fresh(w, f)
			hour_of(k)
			before(k)
			m.sky.time = "day"
			ok("%s: the day has begun and they are still in" % k, room_of(w) == k and Nests.where(m, w) != k)
			m.hud.toast.text = ""
			m.hud.toast.visible = false
			m.doing(button()[0])
			secs(5.)
			if f == 40:
				ok("%s: come in all the same (%s)" % [k, m.shop.id], m.shop.id == k and room_of(w) == k and not m.talking)
			else:
				ok("%s: not close yet, they come out" % k, m.shop.id != k and m.talking and m.full == Nests.OUTSIDE[w])
			ok("%s: and only strangers are told of friendship" % k, m.hud.toast.text.contains("친해지면") == (f == 5))
			m.end_talk()
	# two live there: you can meet, and give to, either of them
	fresh("bongmison", 5)
	fresh("hyungman", 5)
	var came := []
	for i in 4:
		hour_of("couple")
		knock("couple")
		came.append(m.mate.who)
		read()
		ok("%s comes out with their own word, and takes a present" % m.mate.who, m.talking and m.asks_of(m.mate.who).any(func(o): return o[1] is String and o[1] == "gift"))
		m.end_talk()
	ok("both of them, whoever had not spoken with you first: %s" % [came], came[0] != came[1] and "hyungman" in came and "bongmison" in came)
func keeping() -> void:
	var r := Nests.clean({"in": 5., "done": 7., "pick": 1., "x": 3})
	ok("a page is read", r == {"in": 5, "done": 7, "pick": 1})
	ok("nonsense is left out", Nests.clean({"in": "a", "done": 3, "pick": 9}) == {"in": -1, "done": -1, "pick": -1} and Nests.clean([]) == {"in": -1, "done": -1, "pick": -1})
	var b := Bond.clean(JSON.parse_string(JSON.stringify({ttukkang = {n = 31, met = 1, nest = {"in" = 4, done = 6, pick = 0}}})))
	ok("and comes back with the rest of what is between you", b.ttukkang.nest == {"in": 4, "done": 6, "pick": 0})
	# another friend at the same computer knows nothing of it
	m.become("gangjae")
	m.bond.of("charong").nest = {"in" = 3, done = 4, pick = 1}
	ok("one of you has been there", n._known("charong") and n.done("charong"))
	m.become("dowon")
	ok("another friend has not been there, and has done nothing there", not n._known("charong") and not n.done("charong") and not n.has("charong"))
	m.become("gangjae")
	ok("and back again it is all still so", n._known("charong") and n.done("charong") and int(n.rec("charong").pick) == 1)
	m.become("dowon")
	# the old rooms have not moved
	ok("the new rooms stand behind all the others", Shop.order_().slice(32) == ["hall", "playhouse", "mend", "pantry", "plum"] + NestRooms.ALL.keys() + ["clue_room", "wind_room", "fruit_room"])
