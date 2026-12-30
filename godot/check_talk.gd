extends SceneTree
## What can be answered: for everybody, in their room, behind their counter and outside, every answer is drawn, is on the paper, and does what it says,
## also when the sky turned after it was drawn. "See you" is always the last and always there.
##   godot --headless --path godot --script check_talk.gd
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func body(who: String) -> Dictionary:
	return m.crowd.filter(func(q): return q.who == who)[0]
func at(p: Vector2) -> void:
	m.go(p)
	m.P.p = p
	m.P.act = "idle"
	m.shop.going = {}
func buttons() -> Array:
	return m.hud.picks.get_children().filter(func(b): return b.visible)
func labels() -> Array:
	return buttons().map(func(b): return b.text)
func talk(who: String) -> void:
	m.end_talk()
	m.play.leave()
	m.talk_to(body(who))
	for i in 14:
		if m.hud.picks.visible:
			return
		m.typed = m.full.length()
		m.next_line()
func bring(who: String, k: String) -> void: # into this room, or outside
	at(m.shop.mats[k] if k else Vector2(0, 12))
	m.shop.step(.05)
	m.shop.settle(body(who), Nests.spot(m, who, k), k)
	at(body(who).p + Vector2(.5, .8))
	m.shop.step(.05)
func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.title.visible = false
	m.started = true
	m.become("minseo")
	var most := 0
	var rows := 0
	for size_ in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = size_
		await process_frame
		for q in m.crowd:
			var who: String = q.who
			var places := [""]
			for k in Shop.ROOMS:
				if Shop.ROOMS[k].get("folk", {}).has(who):
					places.append(k)
			var r: Dictionary = m.bond.of(who)
			r.met = Purse.day() - 30
			r.n = 40
			r.said = {"14": 1, "30": 1, "known": 1, "invited": 1}
			for k: String in places:
				if k == "" and Nests.spot(m, who, "").is_empty():
					continue
				m.choose("night", "clear", true)
				r.erase("nest")
				bring(who, k)
				talk(who)
				var want: Array = m.asks_of(who).map(func(o): return o[0])
				most = maxi(most, want.size())
				ok("%s in '%s': all is drawn: %s, %s" % [who, k, want, labels()], labels() == want)
				await process_frame
				await process_frame
				var paper: Rect2 = m.hud.box.get_global_rect()
				ok("%s in '%s' at %s: on the paper" % [who, k, size_], buttons().all(func(b): return paper.encloses(b.get_global_rect()) and b.get_global_rect().size.y > 20.) and m.hud.root.get_global_rect().encloses(paper))
				for a in buttons():
					for b in buttons():
						if a != b and a.get_global_rect().intersects(b.get_global_rect()):
							ok("%s: two answers on one spot" % who, false)
				var line: Rect2 = m.hud.line.get_global_rect()
				rows += int(buttons()[0].position.y != buttons()[-1].position.y)
				ok("%s: below the words" % who, buttons().all(func(b): return b.get_global_rect().position.y > line.position.y + 30.))
				if size_.x != 1600:
					continue
				# each one does what is on it
				for i in want.size():
					bring(who, k)
					talk(who)
					var ask: Array = m.shown[i]
					ok("%s: the %dth is still '%s'" % [who, i, want[i]], labels()[i] == want[i])
					(m.hud.picks.get_child(i) as Button).pressed.emit()
					if i == want.size() - 1:
						for j in 6:
							if m.talking:
								m.typed = m.full.length()
								m.next_line()
						ok("%s: the last says goodbye ('%s')" % [who, want[i]], not m.talking)
					elif ask[1] is String:
						ok("%s: '%s' opens" % [who, want[i]], m.book.visible or m.story.running())
						m.story.stop()
						if m.book.visible:
							m.book.close()
					elif not m.story.running():
						ok("%s: '%s' is answered" % [who, want[i]], m.talking and m.full != "" and not m.hud.picks.visible)
					m.end_talk()
					m.stop()
					m.P.act = "idle"
				# the sky turns between the drawing and the press
				for i in want.size():
					m.choose("night", "clear", true)
					bring(who, k)
					talk(who)
					var ask: Array = m.shown[i]
					m.sky.time = "day"
					m.sky.weather = "rain"
					(m.hud.picks.get_child(i) as Button).pressed.emit()
					if i == want.size() - 1:
						for j in 6:
							if m.talking:
								m.typed = m.full.length()
								m.next_line()
						ok("%s: goodbye, whatever the sky does" % who, not m.talking)
					elif not ask in m.asks_of(who) and not m.story.running():
						ok("%s: '%s' has gone by, and the rest is drawn anew" % [who, ask[0]], m.talking and m.hud.picks.visible and not ask[0] in labels() and labels() == m.asks_of(who).map(func(o): return o[0]))
					m.story.stop()
					if m.book.visible:
						m.book.close()
					m.end_talk()
					m.P.act = "idle"
	# 몽글 looks at the stars: not by day, not in the clouds; once begun it goes on
	for w in [["day", "clear", false], ["dusk", "clear", false], ["night", "rain", false], ["night", "clear", true]]:
		m.bond.of("mongeul").erase("nest")
		m.choose("night", "clear", true)
		bring("mongeul", "loft")
		m.sky.time = w[0]
		m.sky.weather = w[1]
		ok("the stars, %s %s" % [w[0], w[1]], (m.story.nests.asks("mongeul").size() == 1) == w[2])
		m.story.nests.begin("mongeul")
		ok("and begun only then", m.story.running() == w[2])
		if w[2]:
			m.sky.time = "day"
			m.tick(.05)
			ok("it goes on into the morning", m.story.running())
		m.story.stop()
	print("asked %d, problems %d; at most %d answers, two rows %d times" % [asked, bad, most, rows])
	ok("more than seven happens", most >= 8)
	quit(1 if bad else 0)
