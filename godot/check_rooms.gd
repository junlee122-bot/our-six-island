extends SceneTree
## godot --headless --path godot --script check_rooms.gd [-- room ...] : in and out of every shop, everyone; every seat, every thing, every corner
## All twelve take a minute and a half; name a few after -- to run them side by side.
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		if bad < 30:
			print("BAD ", what)
var turns := 0
func _process(_dt: float) -> bool: # everything is done within the second frame; still here on the tenth means it broke off half way
	turns += 1
	if turns > 10:
		print("BAD it broke off before the end")
		quit(1)
	return false
func run(m, s: float) -> void:
	for i in int(s / .04):
		m.tick(.04, false)

## An hour when everybody of this room is in it.
func _when(m, k: String) -> void:
	for d in 2:
		for t in ["day", "dusk", "night"]:
			m.choose(t, "clear", true)
			m.sky.time = t
			if Shop.about(k).folk.keys().all(func(w): return Nests.where(m, w) in [k, null]):
				m.shop.hours(true)
				return
		Purse.ahead += 1
	ok("%s: an hour when they are all there" % k, false)
func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.story.days.spare.on = false # somebody at the thing itself would be talked to first (they come and go by check_spare.gd)
	var sh: Shop = m.shop
	var only := OS.get_cmdline_user_args()
	if "dock" in only: # there is such a door only where 나루 lives
		var l := {}
		for w in Nests.HOST.values() + Nests.ALSO.values():
			l[w] = ["house", 0]
		m.ledger.hear({way = "few", day = 1, live = l, coming = null})
	ok("a door for every room and home", sh.doors.size() == Shop.ROOMS.keys().filter(func(k): return Shop.ROOMS[k].door != "" and m.ledger.room_open(k)).size() + m.FRIENDS.size()) # the others are reached from inside: the glass room, the rooms behind the shops
	var n := {seats = 0, things = 0, steps = 0, talks = 0, doors = 0}
	for d in sh.doors:
		if only and not d.id in only:
			continue
		m.tea = 0 # a cup from the room before would be drunk first
		if d.id == "playhouse": # she comes when the lanterns are lit
			m.choose("night", "clear", true)
		if d.id == "antique": # shut by day
			m.go(d.out)
			run(m, .1)
			m.doing("act")
			run(m, 1.4)
			ok("the antique shop is shut by day", sh.id == "")
			m.choose("night", "clear", true)
		if not Shop.is_home(d.id) and Shop.about(d.id).folk and not Nests.HOST.has(d.id):
			_when(m, d.id)
		ok(d.id + ": free ground before the door", Place.stand(d.out, .3))
		# walk to the door, press the button
		for who in m.FRIENDS:
			m.become(who)
			for k in m.carry.lying: # today's flower may lie right at a door, and is picked up first
				m.carry.lying[k].queue_free()
			m.carry.lying = {}
			if Nests.HOST.has(d.id): # somebody's home (check_nests.gd for all the rest): they are in, and know you well
				_when(m, d.id)
				m.bond.of(Nests.HOST[d.id]).met = 1
				m.bond.of(Nests.HOST[d.id]).n = 40
				if d.id == "loft": # her chapters behind her; else she waits in the field
					m.bond.of("mongeul").story = {done = 5, day = 1, picks = {"100": 0}, note = 100, coda = true}
			m.go(d.out)
			run(m, .1)
			ok("%s %s: offered %s" % [who, d.id, m.nearest()], m.nearest().size() == 2 and m.nearest()[0] == "enter")
			m.doing("act")
			run(m, 3.4 if Nests.HOST.has(d.id) else 1.4)
			ok("%s inside %s, %s" % [who, d.id, sh.id], sh.id == d.id and sh.going.is_empty() and Place.stand(m.P.p, .3))
			ok("the island is put away", not m.isle.root.visible and not m.sky.visible and m.cam.environment == sh.room.env)
			ok("the button on the mat says %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "leave")
			ok("called by its name", m.area == Shop.about(d.id).name)
			m.doing("act")
			run(m, 1.4)
			ok("%s outside again" % who, sh.id == "" and m.P.p.distance_to(d.out) < .1 and m.isle.root.visible and m.sky.visible and m.cam.environment == null)
			n.doors += 1
		# what every spot of the floor allows, going out from the mat
		var b := Shop.base(d.id)
		m.go(sh.mats[d.id])
		run(m, .3)
		var from: Vector2 = sh.mats[d.id].snapped(Vector2(.2, .2))
		var seen := {from: Place.walk_y(from.x, from.y)}
		var todo: Array = [from]
		while todo:
			var p: Vector2 = todo.pop_front()
			for v in [Vector2(.2, 0), Vector2(-.2, 0), Vector2(0, .2), Vector2(0, -.2)]:
				var q: Vector2 = (p + v).snapped(Vector2(.2, .2))
				if not seen.has(q) and Place._ok(p, q, seen[p], .3):
					seen[q] = Place.walk_y(q.x, q.y)
					todo.append(q)
					ok("%s: %s is outside the room" % [d.id, q - b], absf(q.x - b.x) < 5.9 and q.y < 3.5 and q.y > -4.7)
		n.steps += seen.size()
		print(d.id, " floor you can reach: %.1f m2" % (seen.size() * .04))
		var reach := func(at: Vector2, r: float) -> Vector2:
			var best := Vector2.INF
			for q in seen:
				if q.distance_to(at) < r and (best == Vector2.INF or q.distance_to(at) < best.distance_to(at)):
					best = q
			return best
		var blind := 0 # from how many places a wall would stand before you, looking straight in
		for q in seen:
			m.P.p = q
			if not sh.sees(sh.yaw_in(0.)):
				blind += 1
		ok("%s: %d places behind a wall" % [d.id, blind], blind < seen.size() * .03)
		# every seat
		for i in sh.room.info.seats.size():
			var s: Array = sh.room.info.seats[i]
			var at := b + Vector2(s[0], s[1])
			if sh.taken(at):
				continue
			var p: Vector2 = reach.call(at + Vector2(sin(s[2]), cos(s[2])) * .4, .9)
			ok("%s seat %d can be reached" % [d.id, i], p != Vector2.INF)
			if p == Vector2.INF:
				continue
			m.go(p)
			run(m, .1)
			ok("%s seat %d offered, %s" % [d.id, i, m.nearest()], m.nearest() and (m.nearest()[0] in ["seat", "talk"]))
			m.doing("rest")
			run(m, 1.3)
			if s.size() > 5: # a cushion, a hammock
				ok("%s seat %d: %s %s %.2f" % [d.id, i, m.P.act, m.P.fig.pose, m.P.fig.bed], m.P.act == "sit" and m.P.fig.pose == {floor = "cross", lie = "lie"}[s[5]] and absf(m.P.fig.root.position.y + m.P.fig.bed - s[3] - s[4]) < .04 and m.P.p.distance_to(at) < .05)
			var up: float = m.P.fig.root.position.y + m.P.fig.seat - s[3] - s[4]
			ok("%s seat %d sat on: %s %.2f %s" % [d.id, i, m.P.act, up, m.P.p - at], m.P.act == "sit" and m.P.p.distance_to(at) < .05 and absf(up) < .04)
			m.doing("act")
			run(m, 1.)
			ok("%s seat %d left: %s %s %s" % [d.id, i, m.P.act, m.P.p - at, Place.walk_y(m.P.p.x, m.P.p.y)], m.P.act == "idle" and Place.stand(m.P.p, .3))
			var free := 0
			for a in 8:
				free += int(Place.slide(m.P.p, m.P.p + Vector2.from_angle(a * PI / 4) * .15, m.P.fig.root.position.y) != m.P.p)
			ok("%s seat %d: ways out %d" % [d.id, i, free], free > 2)
			n.seats += 1
		# everything that can be touched
		for q in Shop.about(d.id).get("touch", []): # a home has only its own things: check_home.gd
			var p: Vector2 = reach.call(b + Vector2(q[1], q[2]), q[3] * .8)
			ok("%s %s can be reached" % [d.id, q[0]], p != Vector2.INF)
			if p == Vector2.INF:
				continue
			m.go(p)
			run(m, .1)
			ok("%s offered at %s: %s" % [q[0], p - b, m.nearest()], m.nearest() and m.nearest()[0] == q[0])
			if q[0].begins_with("seed_") or q[0] == "craft":
				m.purse.mine().bag = []
				m.purse.mine().beom = 500
				for z in 4:
					m.purse.add("shell", 0.)
				m.play.pick_n = 0
			if q[0] == "donate":
				m.purse.mine().bag = []
				m.purse.museum = {}
				for z in ["shell", "carp", "tiger", "apple", "soup"]:
					m.purse.add(z, 0.)
				ok("counts what is new: %s" % [sh.fresh_ones()], sh.fresh_ones().size() == 4)
			if q[0] in ["cards", "yut", "knock"]: # check_cards.gd, check_yut.gd, check_nests.gd
				continue
			if q[0] == "climb": # up to the glass room, with the island itself below, and 가붕 at his light by night
				for hour in ["day", "night"]:
					m.choose(hour, "clear", true)
					m.go(p)
					run(m, .1)
					m.doing("climb")
					run(m, 1.4)
					ok("up in the glass room", sh.id == "lens" and m.isle.root.visible and m.sky.visible and m.cam.environment == null and m.isle.root.position.y < -5. and Place.stand(m.P.p, .3))
					ok("가붕 keeps the light by night: %s" % m.G.post, m.G.post == ("lens" if hour == "night" else "") and (m.G.p.distance_to(Shop.base("lens")) < 3.) == (hour == "night"))
					for z in Shop.ROOMS.lens.touch:
						var w := Vector2.INF
						for e in 80:
							var at_: Vector2 = Shop.base("lens") + Vector2(z[1], z[2]) + Vector2.from_angle(e * 2.4) * (z[3] * .8 * sqrt(e / 80.))
							if w == Vector2.INF and Place.stand(at_, .25):
								w = at_
						ok("lens %s can be reached" % z[0], w != Vector2.INF)
						if w != Vector2.INF:
							m.go(w)
							run(m, .1)
							ok("lens offers %s: %s" % [z[0], m.nearest()], m.nearest() and m.nearest()[0] in [z[0], "seat", "talk"])
							m.doing(z[0])
							run(m, 6.)
							ok("lens %s is over: %s" % [z[0], m.P.act], m.P.act == "idle")
					m.go(sh.mats.lens)
					run(m, .2)
					ok("the way down %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "leave")
					m.doing("leave")
					run(m, 1.4)
					ok("down again", sh.id == "light" and m.isle.root.position == Vector3.ZERO and Place.stand(m.P.p, .3))
				m.choose("day", "clear", true)
				continue
			var beom: int = m.purse.mine().beom
			var had: int = m.purse.mine().bag.reduce(func(a, z): return a + z.n, 0)
			m.doing(q[0])
			run(m, .8)
			if q[0] in ["sell", "clothes", "wardrobe", "pail"]:
				for i in 3:
					if m.talking and not m.book.visible:
						m.next_line()
				run(m, .3)
				ok("%s opens the page, %s" % [q[0], m.book.mode], m.book.visible and m.book.mode == ("pond" if q[0] == "pail" else q[0]))
				ok("the camera stays in front", m.cam.position.z > 0. and absf(m.cam.position.x - b.x) < 9.)
				m.book.close()
				run(m, .3)
				if m.talking:
					m.end_talk()
			else:
				ok("%s does it, %s" % [q[0], m.P.act], q[0] in ["today", "seedbook"] or m.P.act == {bread = "eat", stage = "tune"}.get(q[0], "work"))
				if q[0] == "stage":
					m.doing("rest")
				run(m, 11.)
				var has: int = m.purse.mine().bag.reduce(func(a, z): return a + z.n, 0)
				if q[0].begins_with("seed_"):
					ok("%s bought" % q[0], has == had + 1 and m.purse.mine().beom == beom - Play.CROPS[q[0].trim_prefix("seed_")].price)
				if q[0] == "seedbook":
					ok("this month's seeds", m.book.visible and m.book.mode == "seeds")
					m.book.close()
				if q[0] == "days":
					ok("the calendar on the wall opens", m.book.visible and m.book.mode == "hall")
					m.book.close()
				if q[0] == "record":
					ok("the board opens the page of the fish", m.book.visible and m.book.mode == "fish")
					m.book.close()
				if q[0] == "craft":
					ok("made: %d of %d" % [has, had], has == had - 2)
				if q[0] == "donate":
					ok("given and shown", has == 1 and m.purse.museum.size() == 4 and sh.room.cases.carp[2] != null and sh.room.cases.wood[2] == null)
					for z in sh.room.cases:
						var c: Vector3 = sh.room.cases[z][0]
						var w: Vector2 = reach.call(b + Vector2(c.x, c.z), .8)
						ok("the stand for %s can be reached" % z, w != Vector2.INF)
						if w != Vector2.INF:
							m.go(w)
							run(m, .05)
							ok("something to see at %s: %s" % [z, m.nearest()], m.nearest() and m.nearest()[0] in ["case", "seat", "talk", "donate"])
				if q[0] == "pour":
					ok("tea in hand", m.tea == 4 and m.P.fig.cup != null)
					m.tea = 0
					run(m, .2)
			ok("%s is over: %s %s" % [q[0], m.P.act, m.P.fig.clip], m.P.act == "idle" and m.P.fig.clip == "" and m.P.fig.tool_k == "" and m.play.job.is_empty())
			n.things += 1
		# whoever is there
		for who in Shop.about(d.id).get("folk", []):
			var c: Dictionary = m.crowd.filter(func(q): return q.who == who)[0]
			var p: Vector2 = reach.call(c.p, 2.)
			ok("%s can be reached" % who, p != Vector2.INF)
			m.go(p)
			run(m, .1)
			ok("%s to talk to: %s" % [who, m.nearest()], m.nearest() and m.nearest()[0] == "talk")
			ok("%s is seen" % who, c.fig.root.visible)
			m.doing("talk")
			run(m, 1.)
			ok("%s talks" % who, m.talking and m.mate.who == who)
			ok("no wall before %s" % who, sh.sees(sh.yaw_in(m.c.tyaw)))
			m.purse.add("shell", 0.)
			m.open_book("gift")
			m.give(m.purse.mine().bag.size() - 1)
			run(m, 4.)
			ok("%s took it" % who, m.carry.deals.is_empty())
			m.end_talk()
			run(m, .4)
			n.talks += 1
		# what does not belong indoors
		m.doing("swim")
		run(m, .2)
		ok("no swimming on the floor", not m.play.wet and m.play.dip.is_empty())
		for k in Feel.ORDER:
			m.feel(k)
			run(m, .3)
		m.stop()
		m.choose("night", "rain", true)
		run(m, 2.)
		ok("no umbrella under a roof", not m.P.fig.parts.umbrella.visible and not m.P.fig.parts.scarf.visible)
		m.choose("night" if d.id in ["antique", "playhouse"] else "day", "clear", true)
		m.go(sh.mats[d.id])
		run(m, .2)
		m.doing("leave")
		run(m, 1.4)
		ok("out", sh.id == "")
	# straight from one room to the next, as a friend's visit would
	for k in (only if only else Shop.ROOMS.keys()):
		m.go(sh.mats[k])
		run(m, .2)
		ok("moved to " + k, sh.id == k and sh.room.visible)
	m.go(Vector2(1, 5.4))
	run(m, .2)
	ok("home", sh.id == "" and sh.made.values().all(func(r): return not r.visible))
	print("in and out ", n.doors, " floor squares ", n.steps, " seats ", n.seats, " things ", n.things, " talks ", n.talks, " problems ", bad)
	quit(int(bad > 0))
