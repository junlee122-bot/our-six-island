extends SceneTree
## 담이 and a light nobody has prepared (glint.gd, design paper 54): in the rain over to the awning by the tea house, the camera up and down again, nothing kept; away in time, and packed before the last boat.
## godot --headless --path godot --script check_glint.gd
var bad := 0
var asked := 0
var m
var D: Days
var q: Dictionary
var said := []
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func at(r: int, u: float, weather := "rain", time := "day") -> void:
	Kst.pin = r * Net.DAYS + u
	m.choose(time, weather, true)
	D.was = time
	D.beat = u
	D.town.turn = r
	D.town.r = mini(D.town.r, r)
	m.shop.hours(true)
func run(s: float, d := .1) -> Array: # what the hands were at
	var l := []
	for i in roundi(s / d):
		Kst.pin += d
		m.tick(d, false)
		if l.is_empty() or l[-1] != q.fig.clip:
			l.append(q.fig.clip)
		for w in m.hud.sheets:
			if is_instance_valid(m.hud.sheets[w]) and not m.hud.sheets[w].text in said:
				said.append(m.hud.sheets[w].text)
	return l
func plain(s: String) -> String:
	return s.replace("\n", "").replace(" ", "")
func heard(l: String) -> bool:
	return said.any(func(s): return plain(s) == plain(l))
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.story.days.life.any = true
	m.story.stop()
	m.alone = 999.
	D = m.story.days
	q = m.crowd.filter(func(o): return o.who == "dami")[0]
	m.bond.of("dami").met = 1
	var R := floori(Time.get_unix_time_from_datetime_string("2027-04-12T04:00:00") / Net.DAYS)
	R += posmod(-R, 4)
	var had: String = JSON.stringify(m.purse.mine())
	# when, and when not
	var far := Vector2(22., -30.)
	m.P.p = far
	for o in [[R, 299., "rain", "day", ""], [R, 301., "rain", "day", "g0.0"], [R, 430., "rain", "day", "g0.1"], [R, 511., "rain", "day", ""], [R + 2, 301., "rain", "day", "g1.0"], [R + 2, 430., "rain", "day", "g1.1"], [R + 1, 301., "rain", "day", ""], [R, 400., "clear", "day", ""], [R, 400., "snow", "day", ""], [R, 400., "rain", "dusk", ""], [R, 400., "rain", "night", ""]]:
		at(o[0], o[1], o[2], o[3])
		ok("%s: %s" % [o, D.stop("dami")], D.stop("dami") == o[4])
		ok("and there they are %s" % q.p, o[3] == "night" and q.p.y < -1000. or o[3] != "night" and q.p.distance_to(Days.spot("out:" + o[4])[0] if o[4] else Vector2(Guests.due("dami", o[3])[0], Guests.due("dami", o[3])[1])) < .5)
	ok("half a step between them", Days.path("out:g0.0", "out:g0.1").size() > 1 and Days.path("out:g1.0", "out:g1.1").size() > 1)
	for s in Glint.STOPS:
		var p: Array = Days.spot("out:" + s.id)
		Place.drop_solid("dami")
		ok("%s is where it was meant to be, with room to stand" % s.id, p[0].distance_to(Vector2(s.at[0], s.at[1])) < .05 and Place.stand(p[0], .28))
		for k in ["at:dami", "at:dami.dusk", "pier"]:
			ok("a way from %s to %s" % [k, s.id], not Days.path(k, "out:" + s.id).is_empty())
	# from the square and back again on their own feet, the camera up and down and no more
	for o in [[0, 0, "오늘은 제가 먼저 비켰어요. 빛이 지나가게요."], [2, 1, "오늘은 몇 시쯤 비가 밝아지는지만 알았어요. 그거면 돼요."]]:
		at(R + o[0], 296.)
		said = []
		m.P.p = Vector2(22., -39.2) # within hearing, and not so near that they look round
		ok("still on the square", q.p.distance_to(Vector2(4.8, -9.7)) < .05)
		var most := 0.
		var wet := 0
		var l := []
		for i in 30:
			var was: Vector2 = q.p
			for c in run(4.):
				if l.is_empty() or l[-1] != c:
					l.append(c)
			most = maxf(most, was.distance_to(q.p))
			wet += int(D.glint.there() and q.fig.parts.umbrella.visible)
		ok("on their feet, %.1f m in four seconds at the most" % most, most < 9. and most > 2.)
		ok("out, up, down: %s" % [l], l.filter(func(c): return c.begins_with("cam_")) in [["cam_out", "cam_look", "cam_away"]])
		l = run(95.)
		ok("and once more half a step aside: %s" % [l], q.p.distance_to(Vector2(Glint.SPOT[1][0], Glint.SPOT[1][1])) < .05 and l.filter(func(c): return c.begins_with("cam_")) == ["cam_out", "cam_look", "cam_away"] and q.fig.tool_k == "")
		ok("no umbrella before the picture", wet == 0)
		ok("what they say: %s %s" % [o[2], said], heard(Glint.STOPS[o[1] * 2].say[0]) and heard(o[2]))
		ok("nothing of anybody inside", not said.any(func(s): return "차롱" in s or "뚜깡" in s or "받침" in s))
		run(70.)
		ok("back on the square, well before the next thing of the day", q.p.distance_to(Vector2(4.8, -9.7)) < .05 and D.since() < 620.)
	# a word with them
	at(R, 440.)
	m.P.p = q.p + Vector2(-.9, -.9)
	var v: Array = D.life.opening("dami")
	ok("moved half a step, and not yet done: not a word of what comes", v == ["glint", [Glint.EARLY]])
	at(R, 490.)
	v = D.life.opening("dami")
	ok("what it is about, by which of the two it is", v[0] == "glint" and v[1] == Glint.STOPS[1].talk)
	for t in [[310., 0], [375., 1], [400., 2], [440., 2], [465., 1], [490., 2]]: # the picture not taken: as far as they are with it
		at(R, t[0])
		ok("at %d: %d" % t, D.glint.far() == t[1])
	at(R, 490.)
	ok("two things to ask", D.life.asks("dami").size() == 2)
	m.talk_to(q)
	ok("the camera is down at once", q.fig.clip == "" and q.fig.tool_k == "")
	D.glint.answer("glint_1")
	run(.3)
	m.end_talk()
	ok("no bag is opened here", m.trade.state("dami") == "out" and m.trade.again("dami") != "")
	m.bond.of("dami").said.glint = Purse.day()
	ok("once a day", D.life.opening("dami").is_empty())
	at(R + 24, 600.)
	ok("the next day they remember", D.life.opening("dami") == ["glint_told", [Glint.TOLD[0]]] and D.life.asks("dami").is_empty())
	m.bond.of("dami").said.glint_told = Purse.day()
	ok("and once", D.life.opening("dami").is_empty())
	m.bond.of("dami").said = {}
	ok("nobody else is told anything", D.life.opening("dami").is_empty() and ["charong", "ttukkang", "naru"].all(func(w): return D.glint.opening(w).is_empty() and D.glint.asks(w).is_empty()))
	# the rain stops while they are there
	at(R, 380.)
	run(2.)
	m.choose("day", "clear", true)
	run(60.)
	ok("no rain, no light on the ground: home, and nothing said of it", q.p.distance_to(Vector2(4.8, -9.7)) < .05 and q.fig.tool_k == "")
	# the last boat
	m.net.url = "http://127.0.0.1:9"
	m.P.p = Vector2(-120.5, 66.5)
	at(R, 2592. - 75., "clear", "dusk")
	said = []
	run(30.5)
	ok("packed in time", D.glint.packs() and heard(Glint.BOAT))
	var shots := run(40.)
	ok("no new picture after that: %s" % [shots], not "cam_out" in shots.slice(1) and q.fig.tool_k == "")
	var n: int = said.size()
	run(3.)
	m.choose("night", "clear", false)
	D.was = "dusk"
	var walked := false
	for i in 40:
		run(1.)
		walked = walked or D.going.has("dami") and D.going.dami.stage != "wait" and q.v > .2
	ok("then to the pier on foot", walked)
	m.net.url = ""
	var now_: Dictionary = m.purse.mine().duplicate()
	ok("no picture, no money, nothing owned has changed", now_.get("snaps", []) == JSON.parse_string(had).get("snaps", []) and now_.get("coins") == m.purse.mine().get("coins"))
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = -1.
	m.free()
	quit(mini(bad, 100))
