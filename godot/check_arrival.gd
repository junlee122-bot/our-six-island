extends SceneTree
## The first day: by boat, along with it, by way of the sea, straight in, broken off half way; by night and in rain; and nobody arrives twice.
##   godot --headless --path godot --script check_arrival.gd      It plays in a folder of its own and never touches the real book.
const DIR := "user://check_arrival"
var bad := 0
var asked := 0
var m: Node3D
var st: Story
var ar: Arrival
var way: Array = []
func ok(what: String, yes: bool, show := false) -> void:
	asked += 1
	if not yes:
		bad += 1
	if not yes or show:
		print("  ok   " if yes else "PROBLEM ", what)
func secs(t: float) -> void:
	for i in int(t / .05):
		m.tick(.05)
func where(w: String) -> Vector2:
	return ar.one(w).p
func belongs(w: String) -> Vector2: # by the hour it is now
	return Nests.spot(m, w, Nests.where(m, w))[0]
func key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	m._unhandled_input(e)
## As a friend who starts the game: a new book or the one that is there.
func start(new_: bool, hour := "day", weather := "clear", who := "gangjae") -> void:
	if new_:
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
		m.purse.clear()
	st.stop()
	m.reread()
	m.title.open()
	if new_:
		m.become(who)
	m.choose(hour, weather, true)
	m.title.enter()
	if m.title.boarding.visible: # how to look comes first; the boat is what is tried here
		m.title.boarding.go({})
		m.title.sail() # the crossing itself is in check_boarding.gd
	else:
		m.title.wake()
	m.choose(hour, weather, true)
## Reads and answers until it is over; `picks` in turn. `walks`: you go along; otherwise you stand still.
func play(picks: Array, walks := true, until := "") -> Array:
	var read := []
	var n := 0
	way = []
	for i in 6000:
		if not st.running() or until and ar.stage == until:
			return read
		m.tick(.05)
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
			_:
				if walks and ar.stage == "pier": # in his footsteps
					var g := "nasera" if ar.hers else "jjajang"
					if way.is_empty() or way[-1].distance_to(where(g)) > .4:
						way.append(where(g))
					if not m.talking and way.size() > 4:
						m.P.p = Place.slide(m.P.p, m.P.p + (way[0] - m.P.p).normalized() * minf(.16, m.P.p.distance_to(way[0])), Place.walk_y(m.P.p.x, m.P.p.y), .22)
						if m.P.p.distance_to(way[0]) < .25:
							way.pop_front()
	if until != "square": # that one is meant to wait
		ok("it goes on: %s %s %s, you %s, he %s to %s" % [ar.stage, st.mode, st.who, m.P.p, where("jjajang"), st.walk], false)
	return read
## Steps, not a leap: how fast, how high above whatever is under you, and how many feet are put down.
func ashore(who: String, hurried: bool) -> void:
	start(true, "day", "clear", who)
	if hurried:
		secs(.7)
		key(KEY_W)
	var cam_z := 99.
	var back := 0.
	var turns := 0
	for i in 900:
		if ar.stage != "boat":
			break
		m.tick(.05)
		if st.mode == "talk":
			m.next_line()
	ok(who + " goes ashore only when the board is laid", ar.stage == "land" and ar.out >= 1.)
	var was: Vector3 = m.P.fig.root.position
	var phase: float = m.P.fig.phase
	var top := 0.
	var off := 0.
	var n := 0
	cam_z = m.cam.position.z
	while ar.stage == "land" and n < 400:
		m.tick(1. / 60.)
		n += 1
		var p: Vector3 = m.P.fig.root.position
		top = maxf(top, Vector2(p.x - was.x, p.z - was.z).length() * 60.)
		was = p
		back = maxf(back, absf(m.cam.position.z - cam_z))
		cam_z = m.cam.position.z
		var e: Array = ar._ends()
		var deck: float = ar.boat.position.y + Arrival.DECK.y
		if p.z > e[0].z and p.z <= e[0].z + .46: # up onto the step at the side
			off = maxf(off, maxf(deck - p.y, p.y - maxf(deck, e[0].y)))
			continue
		var on: float = ar.boat.position.y + Arrival.DECK.y if p.z > e[0].z + .46 else lerpf(e[0].y, e[1].y, clampf((e[0].z - p.z) / (e[0].z - e[1].z), 0., 1.)) if p.z > e[1].z else Place.walk_y(p.x, p.z)
		off = maxf(off, absf(p.y - on))
	ok("%s: %.2f s, %.2f m/s at the most, %.1f feet put down" % [who, n / 60., top, (m.P.fig.phase - phase) / PI], top < 3.4 and n < 192 and m.P.fig.phase - phase > 5.5 * PI and m.P.fig.phase - phase < 9. * PI)
	ok("%s: never more than %.3f off the boards" % [who, off], off < .09)
	ok("%s: the picture does not jump, %.2f m in a frame at the most" % [who, back], back < .15)
	ok("%s ends where they always stood" % who, Vector2(was.x, was.z).distance_to(Arrival.DOCK) < .01 and m.P.p == Arrival.DOCK and m.P.stride == 0.)
	for i in 30:
		turns += int(ar.stage != "pier")
		m.tick(.05)
	ok("%s stays on the pier" % who, turns == 0)
	st.stop()
func at_home() -> bool:
	return m.shop.id == m.homes.my_home()
func settled(what: String) -> void: # everybody where they belong, everything of yours again
	secs(26. if ar.boat else .2)
	ok(what + ": nobody is left over, %s %s %s %s %s" % [ar.old, ar.boat, ar.card, ar.one("jjajang").p, ar.one("hyungman").p], ar.old.is_empty() and ar.boat == null and ar.card == null and ar.one("jjajang").p.distance_to(belongs("jjajang")) < .1 and ar.one("hyungman").p.distance_to(belongs("hyungman")) < .1 and ar.one("jjajang").fig.brace.is_empty())
	ok(what + ": the island is yours", not st.running() and not m.talking and ar.stage == "" and ar.eye < .01 and m.hud.bars.all(func(b): return b.visible))
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	m = Node3D.new() # dressed as the game below; a whole one would leave its first set of pages lying about
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\nfunc _lay_all() -> void: pass\n" % DIR
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	st = m.story
	ar = st.arrival
	# ---- along with it
	start(true)
	ok("a new friend comes by boat", ar.stage == "boat" and not at_home() and st.running())
	secs(3.)
	ok("on the deck, not in the water", m.P.fig.root.position.y > .3 and m.P.fig.root.position.distance_to(ar.boat.position) < 1.6)
	ok("the sign is the wrong way round", absf(ar.flip - PI) < .01 and ar.card != null)
	key(KEY_W)
	secs(1.)
	var said := play([0, 0, 0])
	ok("eleven lines or so: %d" % said.size(), said.size() >= 11, true)
	ok("by name, and never a bare mark", said[2].contains("강재 님") and not said.any(func(l): return l.contains("{")))
	ok("you walked there", m.P.p.distance_to(Arrival.SQUARE) < 6.)
	ok("the sign was turned", absf(ar.flip) < .01)
	ok("your own house on the map", m.c.wide and ar.at() == 3)
	ok("they have told you their names", ["fortune", "jjajang", "hyungman"].all(func(w): return m.bond.met(w) and int(m.bond.of(w).n) == 0))
	ok("nothing else was given", m.purse.mine().beom == Purse.START and m.purse.mine().bag.is_empty() and m.purse.mine().post.box.is_empty())
	m.c.wide = false
	secs(14.)
	ok("신짜장 goes back in at the post office, on his feet", not ar.old.has("jjajang") and where("jjajang").distance_to(belongs("jjajang")) < .1)
	m.go(Vector2(-100., 50.))
	m.P.p = Vector2(-100., 50.)
	settled("after it")
	# ---- not twice
	start(false)
	ok("the next day you wake at home", at_home() and ar.stage == "" and not st.running())
	secs(1.)
	# ---- by way of the sea
	start(true)
	said = play([1, 1], false)
	ok("he waves back and goes ahead", ar.at() == 2 and said.any(func(l): return l.contains("제 인사")) and said[-1].contains("분수 옆"))
	ok("the island is yours meanwhile", not st.running() and not m.talking and m.P.p.distance_to(Arrival.DOCK) < 1.)
	secs(2.)
	m.go(Vector2(1., 7.))
	m.P.p = Vector2(1., 7.)
	secs(.3)
	ok("by the fountain it goes on", st.running() and ar.stage == "square")
	said = play([1])
	ok("he saw where you went first", said[0].contains("바다 먼저") and ar.at() == 3 and not m.c.wide)
	# ---- broken off while they wait, and another day
	start(true)
	play([0, 1])
	start(false)
	ok("you wake at home; they still wait", at_home() and ar.at() == 2)
	secs(.5)
	ok("by the fountain, out of your sight", ar.old.has("hyungman"))
	m.go(Vector2(1., 7.))
	m.P.p = Vector2(1., 7.)
	secs(.3)
	play([1])
	ok("and then it is done", ar.at() == 3)
	# ---- broken off on the pier: from the boat again
	start(true)
	play([0], true, "pier")
	secs(1.)
	ok("on the pier", ar.at() == 1)
	start(false)
	ok("he meets you once more", ar.stage == "boat")
	# ---- straight in, from each place where you may
	key(KEY_ESCAPE)
	ok("Esc on the boat: home, for good", at_home() and ar.at() == 4)
	settled("after Esc")
	start(false)
	ok("and no boat again", at_home())
	for picks in [[2], [0, 2]]:
		start(true)
		play(picks)
		ok("straight in at %d" % picks.size(), ar.at() == 4 and not m.talking and m.P.p.distance_to(Arrival.DOCK) < 3.)
		m.go(Vector2(-100., 50.))
		m.P.p = Vector2(-100., 50.)
		settled("after going straight in")
	# ---- you do not follow
	start(true)
	said = play([0, 0], false, "square")
	ok("he waits, and in the end goes ahead", where("jjajang").distance_to(Arrival.WAY[-1]) < .5 and st.running())
	m.go(Vector2(1., 7.))
	m.P.p = Vector2(1., 7.)
	play([1])
	ok("late is not lost", ar.at() == 3)
	# ---- every hour: they go in at their own shop's door, on their feet, and are found where they belong afterwards
	for h in ["day", "dusk", "night"]:
		for w in ["clear", "rain"] if h == "night" else ["clear"]:
			start(true, h, w)
			said = play([0, 0, 1])
			ok("%s: along with it: %d lines" % [h, said.size()], ar.at() == 3)
			for q in ["jjajang", "hyungman"]:
				ok("%s: %s has a door on the island to walk to: %s" % [h, q, ar._door(q)], absf(ar._door(q).x) < 200. and ar._door(q).distance_to(where(q)) < 45.)
			var outside := true
			var n := 0
			while ar.old and n < 1200:
				m.P.p = m.P.p.move_toward(where(ar.old.keys()[0]) + Vector2(3., 0.), .2) # you look after them
				m.tick(.05)
				n += 1
				outside = outside and ar.old.keys().all(func(q): return absf(where(q).x) < 200.)
			ok("%s: they are in after %.1f s" % [h, n * .05], n < 900 and outside, true)
			settled(h)
			start(true, h, w)
			play([0], true, "pier")
			st.stop()
			settled(h + ", broken off")
			start(true, h, w)
			play([2])
			m.go(Vector2(-100., 50.))
			settled(h + ", straight in")
			start(true, h, w)
			key(KEY_ESCAPE)
			settled(h + ", skipped")
	for q in [["night", "day"], ["dusk", "night"]]: # the hour turns while they walk back
		start(true, q[0])
		play([0, 0, 1])
		m.choose(q[1], "clear", true)
		secs(40.)
		settled("%s, then %s" % q)
	# ---- 호현: 나세라 meets him, and nobody else does
	for q in [[0, "day", "clear"], [1, "night", "clear"], [1, "dusk", "rain"]]:
		start(true, q[1], q[2], "hohyeon")
		ok("%s: 나세라 is on the pier, without a sign" % q[1], ar.old.keys() == ["nasera"] and ar.card == null and ar.boat != null)
		var side := 0.
		for i in 400:
			m.tick(.05)
			if st.mode == "talk":
				m.next_line()
				m.next_line()
			side = maxf(side, absf(m.P.p.x - Arrival.DOCK.x))
			if st.mode == "ask":
				break
		ok("they made way to the same side, and stand before each other: %.2f, %.2f up, %.2f apart" % [side, m.P.fig.root.position.y, m.P.p.distance_to(where("nasera"))], side > .3 and absf(m.P.p.x - Arrival.DOCK.x) < .3 and m.P.p.distance_to(where("nasera")) > 1. and m.P.fig.root.position.y > 1. and Place.walk_y(m.P.p.x, m.P.p.y) > 1.)
		ok("and she asks: %s" % m.full, m.full == "실례지만… 저희, 어디서 만났던가요?" and int(m.bond.of("nasera").met) < 0)
		said = play([q[0], 0, 1])
		ok("%s: to the fountain, %d lines" % [q[1], said.size()], ar.at() == 3 and said.size() >= 5 and said.any(func(l): return l.contains("착각" if q[0] == 0 else "통 생각")) and not said.any(func(l): return l.contains("{")), true)
		ok("forty, once, and what he said is kept", int(m.bond.of("nasera").n) == 40 and int(m.bond.of("nasera").pier) == q[0] and not ["jjajang", "hyungman", "fortune"].any(func(w): return m.bond.met(w)))
		ok("two cups are out for him: %s" % [st.seeds.things.keys()], st.seeds.things.has("cup0") and st.seeds.things.has("cup1"))
		m.go(Vector2(-100., 50.))
		m.P.p = Vector2(-100., 50.)
		settled("after her")
		ok("she is back where she belongs", where("nasera").distance_to(belongs("nasera")) < .1 and not ar.one("nasera").has("secret"))
		m.shop.id = "seed"
		var o: Dictionary = m.bond.opening("nasera")
		ok("in her shop she sees the second cup", o.key == "cups" and o.l[1].contains("두 개"))
		m.bond.heard()
		ok("once; and not as if to a stranger or to somebody she has waited for", not m.bond.opening("nasera").key in ["cups", "hello", "14", "30"])
		m.shop.id = ""
		start(false, "day", "clear", "hohyeon")
		ok("kept in the book", int(m.bond.of("nasera").pier) == q[0] and int(m.bond.of("nasera").n) == 40 and at_home())
	start(true, "day", "clear", "hohyeon")
	play([0, 1], false)
	ok("by way of the sea: she waits by the fountain", ar.at() == 2 and not st.running())
	start(false, "night")
	secs(.5)
	m.go(Vector2(1., 7.))
	m.P.p = Vector2(1., 7.)
	secs(.3)
	said = play([0])
	ok("another night: it goes on from there and she does not ask again: %s" % [said], ar.at() == 3 and said[0].contains("오셨습니까") and not said.any(func(l): return l.contains("어디서 만났")))
	start(true, "day", "clear", "hohyeon")
	for i in 900:
		m.tick(.05)
		if st.mode == "talk":
			m.next_line()
		elif st.mode == "ask":
			m.pick(0)
		if m.bond.met("nasera"):
			break
	start(false)
	said = play([0, 0, 1])
	ok("broken off on the way: she is on the pier again and does not ask twice: %s" % [said], said[0].contains("분수까지") and int(m.bond.of("nasera").n) == 40)
	start(true, "day", "clear", "hohyeon")
	key(KEY_ESCAPE)
	secs(.3)
	ok("Esc on the boat: they have not met", ar.at() == 4 and not m.bond.met("nasera") and m.bond.opening("nasera").l[1] == "실례지만… 저희, 어디서 만났던가요?")
	start(true, "day", "clear", "hohyeon")
	play([2])
	ok("straight in after she asked: no answer is made up", ar.at() == 4 and int(m.bond.of("nasera").pier) == 2 and int(m.bond.of("nasera").n) == 40)
	m.go(Vector2(-100., 50.))
	m.P.p = Vector2(-100., 50.)
	settled("straight in, hers")
	# ---- 민재: the same welcome, another boat
	start(true, "day", "clear", "minjae")
	ok("민재 comes on a boat with a face", ar.carved != null and ar.boat.is_ancestor_of(ar.carved) and ar.old.has("jjajang") and ar.card != null)
	secs(3.)
	ok("on its deck", m.P.fig.root.position.distance_to(ar.boat.position) < 1.6)
	said = play([0, 0, 1])
	ok("and has not met 요동이 by that", ar.at() == 3 and said[2].contains("민재 님"))
	settled("민재")
	start(true, "day", "clear", "chaerin")
	ok("nobody else has it", ar.boat.find_child("ferry", true, false) == null)
	st.stop()
	# ---- the weather and the hour
	start(true, "night")
	said = play([0, 0, 1])
	ok("at night he keeps his voice down", said[2].contains("환영합… 아") and said.any(func(l): return l.contains("안 자고")) and said.size() < 12)
	start(true, "day", "rain")
	said = play([0, 0, 1])
	ok("rain on the sign", said.any(func(l): return l.contains("빗물")) and said.any(func(l): return l.contains("오래 산대요")))
	# ---- the way ashore: over the deck, up the board, along the planks, with feet under you all the way
	for q in [["gangjae", false], ["minjae", false], ["hohyeon", false], ["gangjae", true]]:
		ashore(q[0], q[1])
	# ---- broken off on the board itself
	start(true)
	play([0], true, "land")
	secs(1.)
	ok("half way up it", ar.stage == "land" and m.P.fig.root.position.z < 40. and m.P.fig.root.position.z > 36.)
	st.stop()
	m.tick(.05)
	ok("broken off there: no board, no boat, no step taken without you", ar.ramp == null and ar.boat == null and ar.road == null and ar.landed == 0. and m.P.stride <= 0. and ar.eye == 0.)
	settled("broken off on the board")
	start(false)
	ok("and the boat comes once more, from the start: %s" % ar.stage, ar.at() < 2 and ar.stage == "boat" and ar.landed == 0. and ar.out == 0.)
	st.stop()
	# ---- bed in the middle of it
	start(true)
	play([0], true, "pier")
	st.stop()
	settled("broken off")
	# ---- who was here before there was a boat
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/island.json"))
	for w in j.all:
		j.all[w].erase("arrive")
	j.been = true
	var f := FileAccess.open(DIR + "/island.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(j))
	f.close()
	start(false)
	ok("an old friend wakes at home", at_home() and ar.at() == 3)
	st.stop()
	print("asked %d, problems %d" % [asked, bad])
	quit(1 if bad else 0)
