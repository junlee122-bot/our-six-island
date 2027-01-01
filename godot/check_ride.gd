extends SceneTree
## godot --headless --path godot --script check_ride.gd : 요동이 comes to 민재 and to nobody else, carries him, and always sets him down where he can walk on
##   (-- tight: only the narrow places)
var bad := 0
var asked := 0
var turns := 0
var through := 0
var m
var r: Ride
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func _process(_dt: float) -> bool:
	turns += 1
	if turns > 30:
		print("BAD it broke off before the end")
		quit(1)
	return false
func pass_(s: float, hz := 30.) -> void:
	for i in roundi(s * hz):
		m.tick(1. / hz, false)
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(k: int) -> void:
	key(k, true)
	key(k, false)
func at(p: Vector2, a := 0.) -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		key(k, false)
	m.go(p)
	m.P.a = a
	m.P.want = a
	m.P.v = 0.
	m.c.yaw = 0.
	pass_(.2)
func up() -> bool: # called and sat upon
	tap(KEY_H)
	pass_(1.2)
	return r.step == "on"
## Which way there is a long clear run from here.
func clear_run(p: Vector2, far: float) -> Variant:
	for i in 48:
		var way := Vector2.from_angle(i * TAU / 48.)
		var q := p
		var good := true
		for j in int(far / .25):
			var e := q + way * .25
			if not r._open(q, e, way) or Place.stair(e.x, e.y):
				good = false
				break
			q = e
		if good:
			return way
	return null
func face(way: Vector2) -> void: # W then goes that way
	m.c.yaw = atan2(way.x, way.y) + PI

## `-- miku` and so on: only that part, while working on it.
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	Purse.ahead += posmod(Purse.day(), 2) # every other day 예림이 cooks at home (nests.gd); on this one she is on the square
	m.choose("day", "clear", true)
	m.G.wait = 1e6
	m.G.p = Vector2(-9, 6)
	m.alone = 1e6
	r = m.ride
	var only := OS.get_cmdline_user_args()
	if only:
		m.become("minjae")
		r.notes().met = not "meeting" in only
		for k in only:
			call(k)
		print("asked ", asked, " problems ", bad)
		quit(int(bad > 0))
		return
	for k in ["others", "meeting", "in_time", "speed", "miku", "outdoors", "indoors", "bridges", "stairs", "ashore", "doors", "elsewhere", "kept", "tight", "mashing"]:
		call(k)
	ok("all fifteen parts came to their end: %d" % through, through == 15)
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))

func others() -> void:
	for w in m.FRIENDS:
		m.become(w)
		at(Vector2(1., 5.4))
		if w == Ride.OWNER:
			ok("민재 sees the button", m.hud.icons.ride.visible)
			continue
		tap(KEY_H)
		pass_(.6)
		ok("%s: nothing comes, and no button" % w, r.step == "" and r.y == null and not m.hud.icons.ride.visible and m.P.act == "idle")
		ok("%s: E is still their own" % w, m.nearest().is_empty() or m.nearest()[0] != "ride")
	m.become("minjae")
	through += 1

func meeting() -> void:
	at(Vector2(1., 5.4))
	tap(KEY_H)
	pass_(.6)
	ok("the first time it stands there and there is a word with it: " + r.step, r.step == "meet" and m.hud.gift_.visible and not r.notes().met)
	tap(KEY_ESCAPE)
	pass_(1.6)
	ok("sent off: nothing is written down", r.step == "" and not r.notes().met and not m.hud.gift_.visible and not m.hud.menu.visible)
	tap(KEY_H)
	pass_(.6)
	(m.hud.gift_.find_children("*", "Button", true, false)[1] as Button).pressed.emit()
	pass_(.2)
	ok("looking a little longer: it stays", r.step == "by" and r.notes().met and m.P.act == "idle")
	var p: Vector2 = m.P.p
	key(KEY_A, true)
	pass_(.5)
	key(KEY_A, false)
	ok("and you walk about meanwhile", m.P.p.distance_to(p) > .8 or m.P.p.distance_to(r.p) < 1.3)
	pass_(.3)
	ok("then up", up())
	ok("one creature", m.get_children().filter(func(q): return q is Yodongi).size() == 1)
	through += 1

func in_time() -> void:
	for hz in [30., 60., 120.]:
		for late in [false, true]:
			at(Vector2(1., 5.4))
			var was: Vector2 = m.P.p
			tap(KEY_H)
			while r.step != "up":
				m.tick(1. / hz, false)
			while r.t + 1.5 / hz < Ride.SURE:
				m.tick(1. / hz, false)
			if late:
				while r.t < Ride.SURE:
					m.tick(1. / hz, false)
			tap(KEY_ESCAPE)
			pass_(.8, hz)
			if late:
				ok("%d Hz, too late to change your mind: %s" % [hz, r.step], r.step == "on")
			else:
				ok("%d Hz, in time: on your own feet where you were: %s %.2f" % [hz, r.step, m.P.p.distance_to(was)], r.step == "by" and m.P.act == "idle" and m.P.p.distance_to(was) < .02 and m.P.fig.brace.is_empty())
			if m.hud.menu.visible:
				tap(KEY_ESCAPE)
	through += 1

func speed() -> void:
	var from := Vector2.INF
	for i in 700:
		var p := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 5.
		if not Place.stand(p, .4) or clear_run(p, 38.) == null:
			continue
		at(p)
		var c: Dictionary = r._room()
		if c and clear_run(c.p, 38.) != null:
			from = p
			break
	ok("a long clear run somewhere: %s" % from, from != Vector2.INF)
	if from == Vector2.INF:
		return
	for hz in [30., 60., 120.]:
		for fast in [false, true]:
			var way = null
			for go in 8: # neighbours walk about now (days.gd): with one of them just there, it comes to your other side
				at(from)
				if up():
					way = clear_run(m.P.p, 38.)
				if way != null:
					break
				r.away()
				pass_(4.)
			if way == null:
				ok("the run is clear from the saddle too", false)
				continue
			m.P.a = atan2(way.x, way.y)
			face(way)
			key(KEY_SHIFT, fast)
			key(KEY_W, true)
			pass_(1., hz)
			var p: Vector2 = m.P.p
			var s := 0.
			while m.P.p.distance_to(p) < 16. and s < 8.:
				m.tick(1. / hz, false)
				s += 1. / hz
			var per32: float = s / m.P.p.distance_to(p) * 32.
			ok("%d Hz, thirty-two metres %s: %.2f s" % [hz, "at full speed" if fast else "", per32], absf(per32 - (3.08 if fast else 4.)) < .08)
			# the feet that are down stay where they are
			var worst := 0.
			var y: Yodongi = r.y
			var was := {}
			for i in int(hz * .5):
				m.tick(1. / hz, false)
				for f in Yodongi.FEET:
					var q: Vector3 = y.sk.global_transform * y.at[f]
					if y.firm[f] and was.has(f):
						worst = maxf(worst, Vector2(q.x - was[f].x, q.z - was[f].z).length() * hz)
					was[f] = q
					if not y.firm[f]:
						was.erase(f)
			ok("%d Hz: a foot on the ground hardly slides: %.2f m/s" % [hz, worst], worst < .3)
			for s_ in ["L", "R"]:
				var d: float = m.P.fig.palm(s_).distance_to(y.on_body(Yodongi.GRIP * Vector3(1. if s_ == "L" else -1., 1, 1)))
				ok("the hand is on the handle: %.3f" % d, d < .09)
			key(KEY_W, false)
			key(KEY_SHIFT, false)
			var beats := [0]
			var count := func(): beats[0] += 1
			y.stopped_.connect(count)
			pass_(2.5, hz)
			y.stopped_.disconnect(count)
			ok("%d Hz: it stands, and the tail beats once more: %d" % [hz, beats[0]], m.P.v == 0. and beats[0] == 1)
	through += 1

func miku() -> void:
	var her: Dictionary = m.crowd.filter(func(q): return q.who == "lumi")[0]
	r.notes().talk = {}
	for i in 60: # somewhere ten metres off with nothing in between
		var q: Vector2 = her.p + Vector2.from_angle(i * TAU / 60.) * 11.
		if not Place.stand(q, .4):
			continue
		at(q, atan2(her.p.x - q.x, her.p.y - q.y))
		var c: Dictionary = r._room()
		if c.is_empty():
			continue
		var e: Vector2 = c.p
		var way: Vector2 = (her.p - e).normalized()
		while e.distance_to(her.p) > 2.4 and r._open(e, e + way * .25, way):
			e += way * .25
		if e.distance_to(her.p) <= 2.4:
			break
	ok("up in the square", up())
	m.bond.of("lumi").met = 0 # they have met; a stranger says hello first
	m.c.yaw = 0.
	m.P.goal = her.p
	m.P.near = 2.3
	m.P.then = ""
	m.P.gt = 0.
	var p: Vector2 = m.P.p
	var called := false
	for i in 150:
		m.tick(1. / 30., false)
		called = called or m.hud.sheets.has("lumi")
	ok("ten metres to her, and there it stops: %.1f m, %.1f from her" % [m.P.p.distance_to(p), m.P.p.distance_to(her.p)], m.P.p.distance_to(p) > 6. and m.P.p.distance_to(her.p) < 3.)
	ok("she calls out as you come", called)
	ok("E talks to her: %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "talk")
	tap(KEY_E)
	pass_(.2)
	ok("still in the saddle, and she speaks of it: " + m.full, m.talking and r.step == "on" and m.P.act == "ride" and m.full == Ride.WORDS.lumi.first)
	tap(KEY_ESCAPE)
	pass_(.2)
	ok("broken off: she has not told you yet", not r._record("lumi").met)
	tap(KEY_E)
	pass_(.2)
	ok("so she tells you again", m.full == Ride.WORDS.lumi.first)
	m.next_line()
	m.next_line()
	pass_(.1)
	ok("read to its end: now she has, and all she can be asked is there", r._record("lumi").met and m.hud.picks.visible)
	tap(KEY_ESCAPE)
	tap(KEY_E)
	pass_(.2)
	ok("the same day it is an ordinary hello", m.talking and not m.full in Ride.WORDS.lumi.values())
	tap(KEY_ESCAPE)
	pass_(.2)
	tap(KEY_R)
	pass_(1.5)
	ok("the greeting of the two: she saw it", r.seen.has("lumi") and r.step == "on" and r.hi < 0.)
	tap(KEY_E)
	pass_(.2)
	ok("and says so: " + m.full, m.full == Ride.WORDS.lumi["signal"])
	m.next_line()
	m.next_line()
	tap(KEY_ESCAPE)
	r._record("lumi").line = 1
	for w in ["rain", "snow", "clear"]:
		m.choose("day", w, true)
		r._record("lumi").line = 1
		tap(KEY_E)
		pass_(.2)
		ok("another day, %s: %s" % [w, m.full], m.full == Ride.WORDS.lumi["again" if w == "clear" else w])
		m.next_line()
		m.next_line()
		tap(KEY_ESCAPE)
		pass_(.1)
	# what takes both hands: down first, and then on with it
	tap(KEY_E)
	pass_(.2)
	m.next_line()
	m.next_line()
	var asks: Array = Talk.asks("lumi")
	for i in asks.size():
		if asks[i][1] is String:
			m.pick(i)
			pass_(1.6)
			ok("giving something: on your feet, and the bag is open", r.step == "by" and m.P.act != "ride" and m.book.visible)
			m.book.close()
			break
	if m.talking:
		m.end_talk()
	pass_(.3)
	through += 1

## Everyone out of doors, from the saddle: the first time, another day, in rain and snow, and after the greeting of the two.
func outdoors() -> void:
	ok("everybody on the list, 136 lines", Ride.WORDS.size() == Cast.ids().size() and Ride.WORDS.values().reduce(func(a, w): return a + w.size(), 0) == 136)
	for w in Ride.WORDS:
		ok("%s is one of the residents" % w, Talk.WORDS.has(w) and m.body_of(w) != null)
	var met := 0
	for w in ["gabung", "fortune", "lumi", "jeong", "volibas", "ttukkang", "mongeul", "muzan"]:
		m.choose("day", "clear", true)
		at(Vector2(1., 5.4))
		m.shop.hours(true)
		m.G.wait = 1e6
		m.G.goal = null
		up()
		r.notes().talk = {}
		var p: Vector2 = m.G.p if w == "gabung" else m.crowd.filter(func(q): return q.who == w)[0].p
		var here := false
		for i in 40: # beside them, wherever it can stand
			var q := p + Vector2.from_angle(i * 2.4) * (2.1 + i * .015)
			m.P.p = q
			m.P.a = atan2(p.x - q.x, p.y - q.y) + PI / 2.
			var n: Dictionary = m.neighbour(q, 2.9)
			if Place._ok(q, q, Place.walk_y(q.x, q.y), .3) and n and n.who == w:
				here = true
				break
		ok("%s: ridden up to" % w, here)
		m.P.want = m.P.a
		m.P.v = 0.
		pass_(.3)
		for turn in [["clear", "first"], ["clear", "again"], ["rain", "rain"], ["snow", "snow"]]:
			m.choose("day", turn[0], true)
			if r._record(w).has("line"):
				r._record(w).line = 1
			m.bond.of(w).met = 0
			m.talk()
			pass_(.1)
			ok("%s, %s: %s" % [w, turn[1], m.full], m.talking and m.mate.who == w and r.step == "on" and m.full == Ride.WORDS[w][turn[1]])
			m.next_line()
			m.next_line()
			m.end_talk()
			pass_(.1)
		m.choose("day", "clear", true)
		r.hush = 0.
		tap(KEY_R)
		pass_(1.4)
		if not r.seen.has(w): # a neighbour stands nearer
			r.seen[w] = 8.
		m.talk()
		pass_(.1)
		ok("%s, after the greeting: %s" % [w, m.full], m.full == Ride.WORDS[w]["signal"])
		m.next_line()
		m.next_line()
		m.end_talk()
		met += 1
	ok("eight of them", met == 8)
	through += 1

## At every shop: somebody looks out as you get down, that one speaks of it inside, and nobody else does.
func indoors() -> void:
	r.notes().talk = {}
	var spoke := {}
	for turn in 2:
		for d in m.shop.doors:
			var id: String = d.id
			if not Shop.ROOMS.has(id) or id == "lens":
				continue
			var folk: Array = Shop.ROOMS[id].folk.keys() if id != "light" else ["gabung"]
			if turn == 1 and folk.size() < 2 or folk.is_empty() or id == "playhouse" or Nests.HOST.has(id): # nobody keeps the hall, or the playhouse before the lamps are lit
				continue
			m.choose({antique = "night", light = "dusk"}.get(id, "day"), "clear", true)
			var out: Vector2 = (d.out - d.p).normalized()
			at(Vector2(1., 5.4)) # and ridden there
			m.shop.hours(true)
			if not up():
				ok("up before %s: %s" % [id, r.step], false)
				continue
			m.P.p = Place.free_near(d.out + out * .9)
			m.P.a = atan2(-out.x, -out.y)
			m.P.want = m.P.a
			m.P.v = 0.
			pass_(.2)
			m.doing("enter")
			var who := ""
			var looked := false
			for i in 60:
				m.tick(1. / 30., false)
				if m.hud.peep_.visible:
					looked = true
					who = r.door.get("who", "")
			ok("%s: %s looks out" % [id, who], looked and who in folk)
			for i in 90:
				if m.shop.inside() and m.shop.going.is_empty():
					break
				m.tick(1. / 30., false)
			pass_(.2)
			ok("%s: in, on foot, without it" % id, m.shop.id == id and m.P.act == "idle" and not r.y.visible and not m.hud.peep_.visible)
			ok("%s: and calls out" % id, m.hud.sheets.has(who) or r._record(who).get("spot", -1) == Purse.day())
			var crew: Array = [{who = "gabung", name = "가붕", p = m.G.p, fig = m.G.fig}] + m.crowd
			for w in folk:
				var q: Dictionary = crew.filter(func(o): return o.who == w)[0]
				m.bond.of(w).met = 0
				m.talk_to(q)
				var about: bool = m.full in Ride.WORDS[w].values()
				ok("%s in %s %s: %s" % [w, id, "speaks of it" if w == who else "saw nothing", m.full], about == (w == who))
				if w == who:
					ok("%s: the first time" % w, m.full == Ride.WORDS[w].first)
				m.next_line()
				m.next_line()
				m.end_talk()
			ok("%s: heard once" % who, r._record(who).met and not spoke.has(who))
			spoke[who] = true
			m.shop.doing("leave")
			pass_(2.)
			# on foot the same day, and on foot another day: nothing about it
			r._record(who).line = 1
			m.P.p = d.out
			m.doing("enter")
			pass_(2.)
			if m.shop.inside():
				m.talk_to(crew.filter(func(o): return o.who == who)[0])
				ok("%s: come on foot, an ordinary hello" % who, not m.full in Ride.WORDS[who].values())
				m.end_talk()
			else:
				ok("%s: in on foot" % id, false)
			m.shop.doing("leave")
			pass_(2.)
	ok("everyone who is ever indoors: %d %s" % [spoke.size(), spoke.keys()], spoke.size() == 16)
	# walking off while somebody looks out
	m.choose("day", "clear", true)
	var b: Dictionary = m.shop.doors.filter(func(q): return q.id == "bakery")[0]
	at(Place.free_near(b.out + (b.out - b.p).normalized() * 4.))
	if up():
		m.P.p = Place.free_near(b.out + (b.out - b.p).normalized() * .9)
		pass_(.1)
		m.doing("enter")
		while r.step != "by" and r.step != "on":
			m.tick(1. / 30., false)
		face((b.out - b.p).normalized())
		key(KEY_W, true)
		pass_(1.)
		key(KEY_W, false)
		ok("you may still walk off", not m.shop.inside() and r.door.is_empty() and not m.hud.peep_.visible)
	through += 1

func bridges() -> void:
	# up the great jetty and across its head, both ways, never into the water; and nobody gets down there
	for z in range(22, 10, -1):
		at(Place.free_near(Vector2(13.4, z)), 0.)
		if r._room():
			break
	ok("up before the jetty: " + r.step, up())
	var wet := 0
	for leg in [Vector2(13.4, 36.2), Vector2(9.6, 36.2), Vector2(13.4, 36.6), Vector2(17.4, 36.7), Vector2(13.6, 36.7), Vector2(13.4, 34.6), Vector2(13.4, 21.)]:
		m.P.goal = leg
		m.P.near = .6
		m.P.then = ""
		m.P.gt = 0.
		for i in 260:
			m.tick(1. / 30., false)
			if not Place.span(m.P.p.x, m.P.p.y) and Place.water(m.P.p.x, m.P.p.y) - Place.walk_y(m.P.p.x, m.P.p.y) > .23:
				wet += 1
			if m.P.goal == null:
				break
		ok("ridden to %s: %.1f away" % [leg, m.P.p.distance_to(leg)], m.P.p.distance_to(leg) < 1.6)
		if Place.span(m.P.p.x, m.P.p.y):
			tap(KEY_H)
			pass_(.8)
			ok("nobody gets down on the planks", r.step == "on")
	ok("dry all the way", wet == 0)
	# over every bridge of the island, there and back, down the middle
	var over := 0
	for b in Place.d.spans:
		var p0 := Vector2(b.a[0], b.a[1]) if b.get("a") is Array else Vector2.INF
		var p1 := Vector2(b.b[0], b.b[1]) if b.get("b") is Array else Vector2.INF
		if p0 == Vector2.INF or b.kind != "arch":
			continue
		var way := (p1 - p0).normalized()
		for back in [false, true]:
			var s := p1 if back else p0
			var u := -way if back else way
			var from := s - u * 2.2
			if not Place.stand(from, .4):
				continue
			at(from, atan2(u.x, u.y))
			if not r._fits(from, u):
				continue
			r.p = from
			r.a = m.P.a
			if r.y == null:
				continue
			r.mount()
			pass_(.8)
			m.P.goal = (p0 if back else p1) + u * 1.6
			m.P.near = .7
			m.P.then = ""
			m.P.gt = 0.
			var to: Vector2 = m.P.goal
			pass_(5.)
			ok("over the bridge at %s: %.1f left" % [s, m.P.p.distance_to(to)], m.P.p.distance_to(to) < 1.8)
			over += 1
	ok("bridges crossed: %d" % over, over >= 6)
	through += 1

## Up and down every flight of steps, in the saddle.
func stairs() -> void:
	var runs := {}
	for s in Place.d.steps:
		if int(s[7]) > 900: # a ledge to sit on, before the hall
			continue
		if not runs.has(s[7]):
			runs[s[7]] = []
		runs[s[7]].append(s)
	var most := 0.
	for k in runs:
		var l: Array = runs[k]
		l.sort_custom(func(a, b): return a[8] < b[8])
		var up_ := Vector2(l[0][2], l[0][3])
		var low := Vector2(l[0][0], l[0][1]) - up_ * 1.6
		var high := Vector2(l[-1][0], l[-1][1]) + up_ * (1.6 if int(k) < 900 else -.2) # the hall's end at its door
		for way in [[low, high], [high, low]]:
			at(way[0], 0.)
			if r.y == null:
				up()
				at(way[0], 0.)
			r.p = way[0]
			var d: Vector2 = way[1] - way[0]
			r.a = atan2(d.x, d.y)
			r.mount()
			pass_(.8)
			m.P.goal = way[1]
			m.P.near = .6
			m.P.then = ""
			m.P.gt = 0.
			var was: float = r.y.position.y
			for i in 200:
				m.tick(1. / 30., false)
				most = maxf(most, absf(r.y.position.y - was))
				was = r.y.position.y
				if m.P.goal == null:
					break
			ok("flight %s %s: %.1f left" % [k, "up" if way[0] == low else "down", m.P.p.distance_to(way[1])], m.P.p.distance_to(way[1]) < 1.3)
	ok("%d flights, and no jolt: %.2f" % [runs.size(), most], runs.size() > 10 and most < .3)
	through += 1

## Everywhere on the island: called, on, off, and a way to walk from there.
func ashore() -> void:
	var tried := 0
	var came := 0
	var stuck := 0
	var refused := 0
	for i in 1500:
		var p := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 3.4 * Vector2(1.15, .8) + Vector2(0, -20)
		if not Place.stand(p, .3) or not Place._leads(p):
			continue
		tried += 1
		m.P.p = p
		m.P.a = i * .7
		m.P.act = "idle"
		m.P.fig.root.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
		if r._room().is_empty():
			continue
		came += 1
		var c: Dictionary = r._room()
		m.P.p = c.p
		m.P.a = c.a
		var q = r._landing()
		if q == null:
			refused += 1
		elif not Place._leads(q, 2.):
			stuck += 1
			print("   no way on from ", q)
	ok("%d places, it can come to %d, nobody is set down where they cannot walk: %d" % [tried, came, stuck], stuck == 0 and came > tried * .5)
	ok("and hardly ever nowhere to get down where it came: %d" % refused, refused < came * .03)
	# a dozen of them for real
	for i in 14:
		var p := Place.free_near(Vector2.from_angle(i * 1.9) * (14. + i * 5.) * Vector2(1., .8))
		at(p, i * 1.3)
		if r._room().is_empty():
			continue
		if not up():
			ok("up at %s: %s" % [p, r.step], false)
			continue
		var nowhere: bool = r._landing() == null
		tap(KEY_H)
		pass_(1.2)
		if nowhere:
			ok("too narrow at %s, and it says so" % p, r.step == "on")
			continue
		ok("down at %s: %s" % [p, r.step], r.step == "by" and m.P.act == "idle" and Place.stand(m.P.p, .29))
		var far := 0.
		for w in 8:
			var s: Vector2 = m.P.p
			m.P.goal = s + Vector2.from_angle(w * PI / 4.) * 1.5
			m.P.near = .1
			m.P.gt = 0.
			pass_(.7)
			far = maxf(far, m.P.p.distance_to(s))
			m.P.goal = null
		ok("and walks on: %.1f" % far, far > .9)
	through += 1

func doors() -> void:
	for id in ["bakery", "harbor", "post"]:
		var l: Array = m.shop.doors.filter(func(d): return d.id == id)
		if l.is_empty():
			continue
		var d: Dictionary = l[0]
		var out: Vector2 = (d.out - d.p).normalized()
		at(Place.free_near(d.out + out * 5.), atan2(-out.x, -out.y))
		if not up():
			ok("up before the %s: %s" % [id, r.step], false)
			continue
		m.P.goal = d.out + out * .4
		m.P.near = .7
		m.P.then = ""
		m.P.gt = 0.
		pass_(3.)
		ok("%s: E says to get down: %s %.1f" % [id, m.nearest(), m.P.p.distance_to(d.p)], m.nearest() and m.nearest()[0] == "enter")
		tap(KEY_E)
		pass_(4.)
		ok("%s: inside, on foot, and it is not: %s" % [id, r.step], m.shop.inside() and m.P.act == "idle" and not r.y.visible)
		tap(KEY_H)
		pass_(.3)
		ok("%s: it does not come indoors" % id, r.step == "")
		m.shop.doing("leave")
		pass_(4.)
	through += 1

func elsewhere() -> void:
	at(Vector2(1., 5.4))
	ok("up", up())
	key(KEY_W, true)
	pass_(.5)
	m.go(Vector2(26., -36.))
	key(KEY_W, false)
	pass_(.2)
	ok("the map sets you down on your feet: %s" % r.step, r.step == "" and m.P.act == "idle" and not r.y.visible and m.P.fig.brace.is_empty() and m.P.p.distance_to(Vector2(26., -36.)) < .3)
	ok("at your own height", absf(m.P.fig.root.position.y - Place.walk_y(m.P.p.x, m.P.p.y)) < .05)
	at(Vector2(1., 5.4))
	ok("up once more", up())
	for k in ["fish", "dance", "rest", "swim", "deco", "sip", "lean", "net", "tea", "eat", "pick", "feel", "feel-joy"]:
		m.doing(k)
		pass_(.1)
		ok("in the saddle there is no %s" % k, r.step == "on" and m.P.act == "ride" and not m.P.fig.feel_on)
	tap(KEY_TAB)
	pass_(.1)
	ok("nor a bag", not m.book.visible)
	tap(KEY_M)
	pass_(.2)
	ok("but the map can be looked at", m.c.wide)
	tap(KEY_M)
	pass_(1.)
	m.become("dowon")
	pass_(.2)
	ok("somebody else now: it is gone", r.step == "" and m.P.act == "idle")
	m.become("minjae")
	through += 1

func kept() -> void:
	r.notes().met = true
	r._record("lumi").met = true
	r._record("lumi").line = 77
	var a: Dictionary = m.purse.all.minjae.duplicate(true)
	var beom: int = a.beom
	var f := "user://ride-check.json"
	m.purse.save(f)
	var p := Purse.new()
	ok("the page opens again", p.open(f) == "ok")
	ok("they have met, and she has said it: %s" % [p.all.minjae.get("yodongi")], p.all.minjae.yodongi.met and p.all.minjae.yodongi.talk.lumi.line == 77 and p.all.minjae.beom == beom)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))
	for junk in [5, "x", [], {met = "yes", talk = 3}, {talk = {lumi = 4, nobody = {met = true}, gabung = []}}]:
		d.all.minjae.yodongi = junk
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_string(JSON.stringify(d))
		w.close()
		var q := Purse.new()
		ok("nonsense there harms nothing else: %s" % [junk], q.open(f) == "ok" and q.all.minjae.beom == beom and not q.all.minjae.get("yodongi", {}).get("met", false))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	through += 1

## Wherever it comes to stand, it can also set off with somebody on its back. The first spot is one where it once could not: called from beside a post,
## it stood half inside it, and no key moved it until 민재 got down again (found by hand in a review of f20fbaf).
func tight() -> void:
	at(Vector2(2.852125, 11.50509), PI)
	ok("by the post: up", up())
	var p: Vector2 = m.P.p
	ok("and room for all of it: %s" % p, Place.stand(p, Ride.BODY))
	for i in 8:
		m.P.p = p
		m.P.a = r.a
		m.P.want = r.a
		m.P.v = 0.
		face(Vector2.from_angle(i * TAU / 8.))
		key(KEY_W, true)
		pass_(.7)
		key(KEY_W, false)
		ok("off that way, %d: %.2f m" % [i, m.P.p.distance_to(p)], m.P.p.distance_to(p) > .3)
		pass_(.5)
	tap(KEY_H)
	pass_(2.)
	ok("and down again beside it", not r.on() and Place.stand(m.P.p, .3))
	r.away()
	# and all over the island: everywhere it would come to
	seed(11)
	var asks := 0
	var none := 0
	var stuck := []
	var cells: Array = Place.hash.keys().filter(func(c): return c.x * 4. < Place.ROOMS_AT and Place.hash[c])
	for i in 9000:
		var q := Vector2(randf_range(-112., 78.), randf_range(-52., 56.))
		if i % 3: # most of them close to something
			var l: Array = Place.hash[cells[randi() % cells.size()]]
			var c: Array = l[randi() % l.size()]
			q = Vector2(c[0], c[1]) + Vector2.from_angle(randf() * TAU) * (float(c[2]) + randf_range(.35, 1.6))
		if q.x > Place.ROOMS_AT or not Place.stand(q, .3) or Place.span(q.x, q.y) or Place.stair(q.x, q.y):
			continue
		m.P.p = q
		m.P.a = randf() * TAU
		var o: Dictionary = r._room()
		if o.is_empty():
			none += 1
			continue
		asks += 1
		if not _gets_away(o.p):
			stuck.append(o.p)
	ok("of %d places where it came (%d where it said there is no room) it can leave each: %d not, %s" % [asks, none, stuck.size(), stuck.slice(0, 3)], asks > 2500 and stuck.is_empty())
	at(Vector2(1., 5.4))
	through += 1
## Two metres off, by the same steps the keys take.
func _gets_away(from: Vector2) -> bool:
	for i in 16:
		var way := Vector2.from_angle(i * TAU / 16.)
		var q := from
		for j in 34:
			q = r._next(q, way, .1)
		if q.distance_to(from) > 2.:
			return true
	return false

func mashing() -> void:
	seed(7)
	at(Vector2(1., 5.4))
	var keys := [KEY_H, KEY_H, KEY_H, KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_E, KEY_R, KEY_X, KEY_Q, KEY_Z, KEY_SPACE, KEY_ESCAPE]
	var wrong := 0
	for i in 1400:
		var k: int = keys[randi() % keys.size()]
		if randf() < .5:
			tap(k)
		else:
			key(k, randf() < .5)
		if m.hud.menu.visible:
			m.hud.menu.visible = false
		if m.talking and randf() < .3:
			m.end_talk()
		if m.play.wet: # jumped into the fountain's sea by itself
			at(Vector2(1., 5.4))
		m.tick(1. / 30., false)
		m.tick(1. / 30., false)
		var P = m.P
		var good: bool = (P.act == "ride") == r.busy() and P.p.is_finite() and P.fig.root.position.is_finite() and (r.busy() or P.fig.brace.is_empty())
		if r.on() and not (Place._ok(P.p, P.p, Place.walk_y(P.p.x, P.p.y), .3)):
			good = false
		if not good:
			wrong += 1
			if wrong < 4:
				print("   ", i, " ", r.step, " ", P.act, " ", P.p, " ", P.fig.brace.keys())
	ok("every key at every moment: %d wrong" % wrong, wrong == 0)
	ok("still one creature", m.get_children().filter(func(q): return q is Yodongi).size() == 1)
	at(Vector2(1., 5.4))
	through += 1
