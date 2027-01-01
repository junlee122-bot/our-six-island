extends SceneTree
## The hours of the shops (trade.gd): who sells when, what never waits for anybody, who is out and back again, who stays late, and the boards at the doors.
##   godot --headless --path godot --script check_trade.gd
var m: Node3D
var asked := 0
var bad := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func run(s: float) -> void:
	for i in roundi(s / .05):
		m.tick(.05)
func _init() -> void:
	go.call_deferred()
## An instant of the island's hour, as if there were a server: the sky goes with it.
func at(d: int, minute: float) -> void:
	Kst.pin = d0 + d * 86400. + minute * 60.
	m.net.url = "x"
	m.choose("night" if minute >= Trade.NIGHT else "dusk" if minute >= Trade.DUSK else "day", "clear", true)
	m.net.loose = false
	m.story.days.clear()
	m.shop.hours(true)
var d0 := 0.
func talk(who: String) -> void:
	m.end_talk()
	var q: Dictionary = m.story.nests.body(who)
	m.P.p = q.p + Vector2(0, 1.2)
	m.talk_to(q)
	for i in 30:
		if m.hud.picks.visible:
			break
		m.typed = m.full.length()
		m.next_line()
		m.tick(.05)
func choose(k: String) -> bool:
	var i: int = m.shown.find_custom(func(a): return a[1] is String and a[1] == k)
	if i >= 0:
		m.pick(i)
	return i >= 0
func go() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	m.become("minseo")
	m.begin()
	m.title.visible = false
	d0 = Kst.dawn(Kst.number(2027, 4, 14)) + 7. * 3600.
	var T: Trade = m.trade
	for w in Cast.ids():
		if w != "gabung" and w in m.bond.PEOPLE if "PEOPLE" in m.bond else w != "gabung":
			m.bond.of(w).met = Purse.day() - 3
			m.bond.of(w).n = 9 # nobody waits with a chapter
	print("the hours")
	for who in Trade.KEEPERS:
		var k: Dictionary = Trade.KEEPERS[who]
		ok("%s: long enough, and it ends before they go to their rooms" % who, k.to - k.from >= 35. and k.to <= Trade.NIGHT)
		for why in ["shut", "out"]:
			ok("%s: words for %s" % [who, why], k[why].size() == 2 and k[why].all(func(s): return s.length() > 12 and s.length() < 80))
		for mode in k.modes:
			ok("%s has that on the counter: %s" % [who, mode], Talk.COUNTER[who].any(func(a): return a[1] == mode))
	ok("your catch never waits", not "sell" in Trade.KEEPERS.thresh.modes)
	var shut := 0.
	for d in 6:
		for who in Trade.KEEPERS:
			var n := 0.
			var l := 0.
			for i in 240: # the longest one has to wait
				at_minute(d, i % 240 * .25)
				n = 0. if T.hours(who) else n + .25
				l = maxf(l, n)
			shut = maxf(shut, l)
	ok("nobody waits longer than %.1f minutes" % shut, shut < 24.)
	print("through the day")
	var outs := {}
	for d in 8:
		for minute in [1., 8., 15., 27., 31., 36., 41.5, 45., 50., 58.]:
			at(d, minute)
			for who in Trade.KEEPERS:
				var s: String = T.state(who)
				var k: Dictionary = Trade.KEEPERS[who]
				if minute >= k.from and minute < k.to:
					ok("%s day %d %.1f: at the counter, or out (%s)" % [who, d, minute, s], s == ("" if T.there(who) else "out"))
					if s == "out":
						outs[who] = outs.get(who, 0) + 1
						ok("%s is out on the island" % who, who == "dami" or m.story.days.place(who) != "" or m.story.days.going.has(who))
				elif s == "":
					ok("%s %.1f: late, and there" % [who, minute], who in T.late() and T.there(who))
				ok("%s: when again: %s" % [who, T.again(who)], s == "" or T.again(who).length() > 4)
			await process_frame
	print("  out at those moments: ", outs)
	ok("they do go out", outs.size() >= 4)
	var some := {}
	for d in 3:
		at(d, 50.)
		some[T.late()[0]] = true
		for who in T.late():
			ok("%s stays tonight: %s" % [who, m.story.days.tell(who)], T.state(who) == "" and Shop.inside_at(m.story.nests.body(who).p) == Trade.KEEPERS[who].shop)
		ok(T.tonight(), T.tonight().contains(Shop.ROOMS[Trade.KEEPERS[T.late()[0]].shop].name))
	ok("another one every night", some.size() == 3)
	print("a moment away")
	var gone := {}
	for d in 4:
		for u in [Days.AWAY_AT[0] + 90., Days.AWAY_AT[1] + 90.]:
			at(d, u / 60.)
			var b: Dictionary = m.story.days.away(u)
			gone[b.who] = true
			var q: Dictionary = m.story.nests.body(b.who)
			Place.drop_solid(b.who) # they are in their own way
			ok("%s is where it says: %s" % [b.who, q.p], q.get("node", "") == "out:" + b.id and Place.stand(q.p, .2))
			ok("%s: back in %.0f s" % [b.who, m.story.days.back(b.who)], m.story.days.back(b.who) > 60. and m.story.days.back(b.who) < 260.)
			ok("%s: the board says so" % b.who, T.plate(Trade.SHOPS.find_key(b.who)) == ("" if b.who == "hyungman" else "잠깐 외출"))
			ok("%s: has something to say of it" % b.who, m.story.days.opening(b.who)[1] == b.talk)
			at(d, (u + 200.) / 60.)
			ok("%s is back" % b.who, m.story.days.away(u + 200.).is_empty() and not m.story.nests.body(b.who).get("node", "").begins_with("out:b"))
	ok("each of the four", gone.size() == 4)
	m.choose("day", "rain", true)
	ok("nobody for a walk in the rain", T.minute() >= 0. and m.story.days.stop("thresh", Days.AWAY_AT[0] + 9.) == "" and m.story.days.stop("nasera", Days.AWAY_AT[0] + 9.) == "")
	print("at the counter")
	for who in Trade.KEEPERS:
		for mode in Trade.KEEPERS[who].modes:
			if who == "dami":
				continue
			at(1, 20.)
			if T.state(who) == "":
				talk(who)
				ok("%s, %s: open" % [who, mode], choose(mode) and m.book.visible and m.book.mode == mode)
				Kst.pin = d0 + 86400. + 50. * 60. # the hour turns while you choose
				m.sky.time = "night"
				m.tick(.05)
				ok("%s, %s: what was begun is not taken out of your hands" % [who, mode], m.book.visible)
				m.book.close()
			at(0 if who != "thresh" else 1, 50.)
			while who in T.late():
				Kst.pin += 86400.
				m.shop.hours(true)
			m.P.p = m.story.nests.body(who).p + Vector2(0, 1.)
			talk(who)
			if choose(mode):
				ok("%s, %s: shut, in their words: %s" % [who, mode, m.full], not m.book.visible and m.full in Trade.KEEPERS[who].shut)
				for i in 6:
					if m.hud.picks.visible:
						break
					m.typed = m.full.length()
					m.next_line()
					m.tick(.05)
				ok("%s: and you can go on talking" % who, m.talking and m.hud.picks.visible)
			else:
				ok("%s: they can be asked at night" % who, false)
			m.end_talk()
			await process_frame
	at(1, 50.)
	while "thresh" in T.late():
		Kst.pin += 86400.
	talk("thresh")
	ok("the catch is taken at any hour", choose("sell") and m.book.visible)
	m.book.close()
	m.end_talk()
	print("off the shelf")
	for q in [["lamps", "today", "furniture"], ["lamps", "brolly", "brolly"], ["clothes", "clothes", "clothes"]]:
		for open in [true, false]:
			at(1, 20. if open else 50.)
			while not open and Trade.SHOPS[q[0]] in T.late():
				Kst.pin += 86400.
				m.shop.hours(true)
			if open and T.state(Trade.SHOPS[q[0]]):
				continue
			m.shop.id = q[0]
			m.P.p = m.shop.mats[q[0]]
			m.hud.toast.visible = false
			m.shop.doing(q[1])
			run(1.6)
			if open:
				var there: bool = m.book.visible or m.talking
				ok("%s %s: open" % [q[0], q[1]], there)
			else:
				ok("%s %s: shut, and told when: %s" % [q[0], q[1], T.note(q[0])], not m.book.visible and not m.talking and m.hud.toast.visible)
			if m.book.visible:
				m.book.close()
			m.end_talk()
			m.stop()
	at(1, 50.)
	m.shop.id = "lamps"
	m.P.p = m.shop.mats.lamps
	m.shop.doing("sell")
	run(.3)
	ok("the scales work at night", m.book.visible and m.book.mode == "sell" or m.talking)
	if m.book.visible:
		m.book.close()
	m.end_talk()
	m.shop.id = ""
	print("the boards")
	for d in m.shop.doors:
		if not Trade.SHOPS.has(d.id):
			continue
		m.P.p = d.out
		for minute in [20., 50.]:
			at(2, minute)
			T.tick = 0.
			m.tick(.05)
			ok("%s: %s" % [d.id, T.boards[d.id].l.text], T.boards[d.id].n.visible and T.boards[d.id].l.text == (T.plate(d.id) if T.plate(d.id) else "열었어요"))
			ok("%s: at a height to read" % d.id, absf(T.boards[d.id].n.position.y - Place.walk_y(d.out.x, d.out.y) - 1.2) < .6)
	ok("a board at each", T.boards.size() == Trade.SHOPS.size())
	print("in the notebook")
	for minute in [20., 50.]:
		at(1, minute)
		m.book.open("folk")
		var l: Array = m.bond.met_all() if m.bond.has_method("met_all") else []
		for i in 40:
			if i >= Cast.ids().size():
				break
			m.book.sel = i
			m.book.draw_all()
			await process_frame
			var w = m.book.find_child("Work", true, false)
			if w == null:
				continue
			var f: Font = w.get_theme_font("font")
			var long: float = f.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w.get_theme_font_size("font_size")).x
			ok("it has room: %s %.0f" % [w.text, long], long <= 346.)
			var o = m.book.find_child("Told", true, false)
			ok("and the line below: %s" % o.text, f.get_string_size(o.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x <= 590.)
		m.book.close()
	print("alone, where the sky is yours")
	m.net.url = ""
	for t in ["day", "dusk", "night"]:
		m.choose(t, "clear", true)
		m.shop.hours(true)
		for who in Trade.KEEPERS:
			ok("%s, %s" % [who, t], T.hours(who) == (t != "night" or who in T.late()) and T.again(who).length() > 4 and T.line(who).length() > 4)
	print("asked %d, problems %d" % [asked, bad])
	quit(1 if bad else 0)
func at_minute(d: int, minute: float) -> void:
	Kst.pin = d0 + d * 86400. + minute * 60.
	m.net.url = "x"
	m.sky.time = "night" if minute >= Trade.NIGHT else "dusk" if minute >= Trade.DUSK else "day"
