extends SceneTree
## The day of the residents (days.gd): every road there is, who is out on which day, the hour turning before your eyes and behind your back,
## by day and by night, on an island where everyone lives and on one that begins with eight; talking to somebody on the way; being in the way;
## a room you are in while they come and go; the boat; and where the notebook says they are.
##   godot --headless --path godot --script check_days.gd      (-- roads, turns, rooms or today: one part of it)
const FIRST := ["fortune", "jjajang", "hyungman", "bongmison", "gabung", "nasera", "thresh", "jeong"]
var bad := 0
var asked := 0
var m: Node3D
var d: Days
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
func wants(q: Dictionary) -> Array: # [where they should be]; nothing for the friends who stand about here
	var k = Nests.where(m, q.who)
	if k == null and Guests.is_guest(q.who):
		k = "" if Guests.due(q.who, m.sky.time) else Nests.BOAT
	return [] if k == null else [Nests.spot(m, q.who, k)[0], k]
func astray() -> Array:
	return m.crowd.filter(func(q): var w := wants(q); return w and q.p.distance_to(w[0]) > .6 and not m.story.days.spare.now.has(q.who)).map(func(q): return "%s %s %s" % [q.who, wants(q)[1], q.p])
## Until everybody is where they belong; meanwhile nobody jumps, walks through a wall or is seen to vanish.
func turn(what: String, most := 260.) -> float:
	var t := 0.
	var seen := {}
	var jumps := []
	var walls := []
	var gone := []
	while t < most:
		for q in m.crowd:
			seen[q.who] = [q.p, q.fig.root.position]
		m.tick(.05)
		t += .05
		var dark: bool = m.shop.shut > .9
		for q in m.crowd:
			var a: Vector2 = seen[q.who][0]
			var near: bool = m.P.p.distance_to(a) < 22. and (a.x < Place.ROOMS_AT) == (m.P.p.x < Place.ROOMS_AT)
			var step := a.distance_to(q.p)
			if d.spare.eased.has(q.who): # on to a seat, or up from it: what one sees of it
				step = Vector2(seen[q.who][1].x, seen[q.who][1].z).distance_to(Vector2(q.fig.root.position.x, q.fig.root.position.z))
			if step > .3 and near and not dark: # only at a door, or off the deck
				var door: bool = m.shop.doors.any(func(o): return o.p.distance_to(a) < 3.3) or Shop.inside_at(a) != "" and (a.distance_to(m.shop.mats[Shop.inside_at(a)]) < .8 or Nests.INNER.keys().any(func(k): return Nests.before(k).distance_to(a) < .8))
				if not door:
					jumps.append("%s %s>%s" % [q.who, a, q.p])
			if d.going.has(q.who) and d.going[q.who].stage != "wait" and q.p.x < Place.ROOMS_AT and q.p.y < Days.PIER.y + .3 and q.p.y > -2000. and Place.solid(q.p, -.1) and not m.shop.doors.any(func(o): return o.p.distance_to(q.p) < 3.2):
				walls.append("%s %s" % [q.who, q.p])
			if step < .3 and seen[q.who][1].distance_to(q.fig.root.position) > 1. and near:
				gone.append(q.who)
		if t > 20. and d.going.is_empty() and d.boat == null:
			break
	ok("%s: everybody is there after %.0f s: %s" % [what, t, astray()], t < most and astray().is_empty())
	ok("%s: nobody jumped: %s" % [what, jumps.slice(0, 4)], jumps.is_empty())
	ok("%s: nor went through anything: %s" % [what, walls.slice(0, 4)], walls.is_empty())
	ok("%s: nor left their body behind: %s" % [what, gone.slice(0, 4)], gone.is_empty())
	return t
func few(yes: bool) -> void:
	var l := {}
	for w in FIRST:
		l[w] = ["x", 1]
	m.ledger.hear({way = "few", day = 1, live = l, coming = null} if yes else null)
func _init() -> void:
	go.call_deferred()
func go() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.begin()
	m.title.visible = false
	d = m.story.days
	var only := OS.get_cmdline_user_args() # four parts, to be run side by side
	for part in ["roads", "turns", "rooms", "today"]:
		if only.is_empty() or part in only:
			few(false)
			Purse.ahead = 0
			m.choose("day", "clear", true)
			at(Vector2(0, 12))
			m.shop.hours(true)
			await call(part)
	print("asked ", asked, " problems ", bad)
	quit(1 if bad else 0)

func roads() -> void:
	# ---- the roads themselves
	var steps := 0
	for k in Days.WAYS.ways:
		var l := Days.path(k.get_slice(">", 0), k.get_slice(">", 1))
		var y := Place.walk_y(l[0].x, l[0].y)
		var p: Vector2 = l[0]
		var fine := true
		for i in range(1, l.size()):
			var n := ceili(l[i - 1].distance_to(l[i]) / .25)
			for j in range(1, n + 1):
				var q: Vector2 = l[i - 1].lerp(l[i], float(j) / n)
				if j < n and i > 1 and absf(Place.walk_y(q.x, q.y) - y) > .6:
					fine = false
				y = Place.walk_y(q.x, q.y)
				p = q
				steps += 1
		ok("a road to walk on: " + k, fine and l.size() > 1)
	print("roads ", Days.WAYS.ways.size(), ", steps ", steps)

	# ---- who is out, for four weeks
	var times := {}
	for n in 42:
		var l := Days.today(20000 + n)
		var who: Array = l.reduce(func(o, q): return o + Days.who_of(q), [])
		ok("two or three on day %d: %s" % [n, who], l.size() == 2 and who.size() in [2, 3] and who.all(func(w): return who.count(w) == 1 and Days.SOLO.has(w) and not w in FIRST))
		ok("not yesterday's again", n == 0 or who != Days.today(20000 + n - 1).reduce(func(o, q): return o + Days.who_of(q), []))
		for w in who:
			times[w] = int(times.get(w, 0)) + 1
	ok("in six weeks everybody has been out: %s" % times, times.size() == 14 and times.values().min() >= 3)
	for w in Days.SOLO:
		var o: Dictionary = Days.SOLO[w]
		ok("%s has two places and words for them" % w, o.stops.size() == 2 and o.say.size() == 2 and o.talk.size() == 2 and o.stops.all(func(q): return q[3] == "" or Figure.clips().has(q[3])))

func turns() -> void:
	# ---- the hour turns: from the square, from the pier, from inside a shop; everyone at home, and only eight
	for way in [false, true]:
		few(way)
		for from in [Vector2(0, 12), Vector2(13.3, 30.), Vector2(38., -5.)]:
			at(Vector2(0, 12))
			m.choose("day", "clear", true)
			m.shop.hours(true)
			at(from)
			for t in ["dusk", "night", "day"]:
				m.choose(t, "clear", true)
				turn("%s, %s, %s" % ["eight" if way else "all", from, t])
				await process_frame # what was put off for a frame must not pile up for a whole day
	few(false)
func rooms() -> void:
	# in a room while its people leave and come back
	for k in ["tea", "clothes", "tavern", "museum"]:
		m.choose("dusk", "clear", true)
		at(Vector2(0, 12))
		m.shop.hours(true)
		at(m.shop.mats[k])
		secs(.4)
		for t in ["night", "day"]:
			m.choose(t, "clear", true)
			turn("in the %s, %s" % [k, t])
			await process_frame
	# their own room, and you their guest: they stay
	at(Vector2(0, 12))
	m.choose("night", "clear", true)
	m.shop.hours(true)
	at(m.shop.mats.mend)
	secs(.4)
	m.choose("day", "clear", true)
	secs(30.)
	ok("nobody walks out on a guest", Shop.inside_at(body("ttukkang").p) == "mend")
	at(Vector2(0, 12))
	turn("and goes when you have gone")

	# ---- on the way
	at(Vector2(0, 12))
	m.choose("night", "clear", true)
	m.shop.hours(true)
	m.choose("day", "clear", true)
	secs(1.)
	var w := "ttukkang"
	for i in 400:
		m.tick(.05)
		if d.going.has(w) and d.going[w].stage == "road":
			break
	m.choose("dusk", "clear", true)
	at(Vector2(0, 12))
	m.shop.hours(true)
	m.choose("night", "clear", true)
	for i in 1200:
		m.tick(.05)
		if d.going.has("himmel") and d.going.himmel.stage == "road" and d._rest_of("himmel") < 25.: # near home, and still far enough from the door not to be gone in while we look
			break
	var q := body("himmel")
	ok("힘멜 is on the road, and the notebook says so: " + d.tell("himmel"), d.going.has("himmel") and d.tell("himmel") == "집에 가는 길이에요")
	at(q.p + Vector2(sin(q.home), cos(q.home)).rotated(.0) * 1.2)
	var gap := 9.
	var p0: Vector2 = q.p
	for i in 60:
		m.tick(.05)
		gap = minf(gap, q.p.distance_to(m.P.p))
	ok("somebody in the way is walked round: %.2f, %.1f further" % [gap, q.p.distance_to(p0)], gap > .3 and q.p.distance_to(p0) > 1.5)
	at(q.p + Vector2(.9, .3))
	m.talk_to(q)
	p0 = q.p
	secs(4.)
	ok("they stop for a word", q.p.distance_to(p0) < .2 and m.talking)
	ok("out on the road, all of it", q.p.x < Place.ROOMS_AT and m.P.p.x < Place.ROOMS_AT)
	m.end_talk()
	turn("and go on")
	# a chapter takes them off the road
	m.choose("day", "clear", true)
	secs(4.)
	for v in d.going.keys():
		body(v).secret = true
	secs(.1)
	ok("whoever is in a story is not on a road", d.going.is_empty())
	for v in m.crowd:
		v.erase("secret")
	turn("and afterwards everybody finds back", 200.)

func today() -> void:
	# ---- what is on today, all through the day
	for n in 3:
		Purse.ahead = n
		few(n == 1)
		at(Vector2(0, 12))
		m.choose("night", "clear", true)
		m.shop.hours(true)
		m.choose("day", "clear", true)
		m.shop.hours(true)
		d.beat = 0.
		var out := d.out_today()
		var been := {}
		var said := {}
		for i in 1960:
			for j in 4:
				m.tick(.25)
			for v in out:
				if body(v).get("node", "").begins_with("out:") and not d.going.has(v):
					been.get_or_add(v, {})[body(v).node] = true
					if not said.has(v) and i % 5 == 0:
						var o := d.opening(v)
						said[v] = o.size() == 2 and o[1] == Days.SOLO[v].talk and d.tell(v).ends_with("에 있어요")
		ok("day %d: each was where they meant to be: %s" % [n, been], out.all(func(v): return been.has(v) and been[v].size() == (2 if Days.today(d.day()).any(func(o): return o.get("solo", "") == v) else 1)))
		ok("day %d: with something to say about it: %s" % [n, said], out.all(func(v): return said.get(v, false)))
		ok("day %d: and is back at work in the end: %s" % [n, astray()], astray().is_empty() and out.all(func(v): return d.stop(v) == ""))
	Purse.ahead = 0
	few(false)
	var one: String = d.out_today()[-1]
	var r := Bond.fresh()
	r.n = 100
	r.met = Purse.day() - 9
	r.last = Purse.day() - 1
	m.bond.all().charong = r
	Purse.ahead = 0
	for n in 20:
		Purse.ahead = n
		if "charong" in d.out_today():
			break
	r.met = Purse.day() - 9
	d.beat = Days.START[0] + 5.
	m.choose("day", "clear", true)
	d.was = "day"
	for i in 2:
		d.beat = Days.START[i] + 5.
		ok("whoever has a chapter for you does not go out on you", d.place("charong") == "")
	r.story = {done = 5, day = 1, picks = {}, note = 100}
	var goes := false
	for i in 2:
		d.beat = Days.START[i] + 5.
		goes = goes or d.place("charong") != ""
	ok("else she does", goes)
	Purse.ahead = 0

	# ---- the notebook and the map
	at(Vector2(0, 12))
	for t in ["day", "dusk", "night"]:
		for way in [false, true]:
			few(way)
			m.choose(t, "clear", true)
			m.shop.hours(true)
			m.guests.step(0., true)
			for v in Cast.ids():
				var s_: String = d.tell(v)
				ok("%s, %s: %s" % [v, t, s_], s_ != "" and (s_.ends_with("요")) and not s_.begins_with("에"))
				var seen: bool = v == "gabung" or body(v).p.y > -2000.
				ok("%s can be looked for: %s" % [v, seen], m.look_at_map(v, true) == (seen or m.ledger.lives(v)))
	few(false)
	m.choose("night", "clear", true)
	m.shop.hours(true)
	m.open_book("folk")
	m.look_at_map("charong")
	secs(5.)
	ok("the map opens with her name on it", m.c.wide and m.sought_tags[0].visible and m.sought_tags[0].text == "차롱" and not m.book.visible)
	m.look_wide()
	secs(3.)
	ok("and folds without it", not m.c.wide and not m.sought_tags[0].visible and m.sought == "")
