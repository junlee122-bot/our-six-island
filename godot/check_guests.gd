extends SceneTree
## Those who only visit: where they stand by the hour, that nobody goes before your eyes, and that you can walk up and talk.
##   godot --headless --path godot --script check_guests.gd
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
	print("  ok   " if yes else "PROBLEM ", what)
func secs(t: float) -> void:
	for i in int(t / .05):
		m.tick(.05)
## On their own feet now (days.gd): it takes them as long as the road does. Returns the seconds.
func until(yes: Callable, most := 200.) -> float:
	var t := 0.
	while not yes.call() and t < most:
		m.tick(.05)
		t += .05
	return t
func at(p: Vector2) -> void:
	m.go(p)
	m.P.p = p
	m.P.act = "idle"
func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.title.visible = false
	m.started = true
	var g: Guests = m.guests
	at(Vector2(0, 5))
	m.choose("day", "clear", true)
	g.step(0., true)
	for w in Guests.ALL:
		var who: String = w[0]
		for t in ["day", "dusk"]:
			m.choose(t, "clear", true)
			g.step(0., true)
			var q := g.body(who)
			var s := Guests.due(who, t)
			var p := Vector2(s[0], s[1])
			ok("%s, %s: at their place" % [who, t], q.p == p and g.here(who) and absf(q.fig.root.position.y - Place.walk_y(p.x, p.y)) < .01)
			Place.drop_solid(who)
			ok("%s, %s: dry, level, clear of everything" % [who, t], not Place.solid(p, .3) and Place.walk_y(p.x, p.y) > .2 and Place.water(p.x, p.y) < Place.walk_y(p.x, p.y))
			Place.put_solid(who, [p.x, p.y, .3, 0., 0.])
			ok("%s, %s: not in a doorway" % [who, t], Place.d.places.all(func(b): return not b.has("door") or p.distance_to(Vector2(b.door[0], b.door[1])) > 1.6))
			var near := 0
			for a in 16:
				var e := p + Vector2.from_angle(a * TAU / 16.) * 1.2
				if Place._ok(e, e, Place.walk_y(p.x, p.y), .3):
					near += 1
			ok("%s, %s: room to come close, %d of 16" % [who, t, near], near >= 4)
			var fig: Figure = q.fig
			ok("%s: dressed from head to foot" % who, ["hair", "head", "top", "bottom", "shoes", "arms", "hat"].all(func(k): return FileAccess.file_exists("res://people/%s-%s.res" % [who, k])) and fig != null)
		m.choose("night", "clear", true)
		g.step(0., true)
		ok("%s: gone at night, and nothing left to bump into" % who, not g.here(who) and not g.body(who).fig.root.visible and [Guests.due(who, "day"), Guests.due(who, "dusk")].all(func(s): return not Place.solid(Vector2(s[0], s[1]), .1)))
		ok("%s is not offered from afar" % who, m.neighbour(Vector2(0, 5), 9.).get("who", "") != who)
	print("before your eyes")
	m.choose("day", "clear", true)
	g.step(0., true)
	var q := g.body("danchu")
	at(q.p + Vector2(1.4, .8))
	m.choose("night", "clear", true)
	secs(5.)
	ok("night falls while you stand there: she waits", g.here("danchu"))
	m.talk_to(q)
	ok("and says it is time: " + m.full, m.talking)
	m.next_line()
	m.next_line()
	secs(.2)
	ok("met, though she lives elsewhere", m.bond.met("danchu"))
	m.end_talk()
	ok("no letter from someone who has not settled", m.bond.next_letter("danchu") == "")
	at(Vector2(0, 5))
	var t := until(func(): return not g.here("danchu"))
	ok("she goes down to the pier and away with the boat, %.0f s" % t, t > 5. and t < 200.)
	m.choose("day", "clear", true)
	t = until(func(): return g.here("danchu") and g.here("naru") and m.story.days.going.is_empty())
	ok("morning: back again, with the first one: %.0f s" % t, t > 5. and t < 200.)
	at(Vector2(-10, -2))
	m.choose("dusk", "clear", true)
	secs(4.)
	ok("nobody appears beside you", q.p.distance_to(m.P.p) > 20. and g.body("naru").p.distance_to(m.P.p) > 20.)
	at(Vector2(60, -40))
	t = until(func(): return g.body("naru").p.x < 0. and q.p.x < 0. and m.story.days.going.is_empty())
	ok("and they walk to their evening places: %.0f s" % t, t > 5. and t < 200.)
	print("담이 and the camera")
	m.story.days.spare.on = false
	var d: Dictionary = g.body("dami")
	for t0 in ["day", "dusk"]:
		at(Vector2(60, -40))
		m.choose(t0, "clear", true)
		g.step(0., true)
		at(Vector2(Guests.due("dami", t0)[0] + 14., Guests.due("dami", t0)[1] - 6.))
		m.choose(t0, "clear", true)
		g.step(0., true)
		until(func(): return m.story.days.going.is_empty())
		var got: Array = []
		var was := Kst.pin
		var t1 := Kst.now()
		for i in 30 * 40:
			Kst.pin = t1 + i / 30.
			m.tick(1. / 30.)
			if got.is_empty() or got[-1] != d.fig.clip:
				got.append(d.fig.clip)
			if i % 90 == 0:
				await process_frame
		ok("%s: %s" % [t0, got], g.TAKE.all(func(s): return s[0] in got) and got.size() < 14)
		at(d.p + Vector2(1.5, .6))
		secs(1.)
		Kst.pin = was
		ok("%s: put down when you come up" % t0, not d.fig.clip.begins_with("cam_") and d.fig.tool_k == "")
	print("presents")
	for w in [["naru", "wood", "love"], ["naru", "urchin", "hate"], ["danchu", "cone", "love"], ["danchu", "shell", "like"]]:
		ok("%s, %s: %s" % [w[0], w[1], Goods.thanks(w[0], w[1], "민서")], Goods.taste(w[0], w[1]) == w[2] and Goods.thanks(w[0], w[1], "민서").length() > 5)
	print("asked %d   problems %d" % [asked, bad])
	quit(bad)
