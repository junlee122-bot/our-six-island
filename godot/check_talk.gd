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
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 3, day = 2, hour = 3, minute = 0, second = 0}) # a season without small scenes of its own (check_faces has those)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.title.visible = false
	m.started = true
	m.become("minseo")
	m.purse.mine().frames = Frames.fresh().merged({cam = true}, true)
	for w in Presents.words(): # their presents are a talk of their own: check_presents.gd
		m.purse.mine().own.append("top:" + Presents.words()[w].id)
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
				# the drawing: all of it in the window, its face clear of the paper, and nobody in the talk behind it
				m.P.fig.root.position = Vector3(m.P.p.x, Place.walk_y(m.P.p.x, m.P.p.y), m.P.p.y)
				m.P.fig.root.force_update_transform()
				m.move_cam(0., true)
				var pic: Rect2 = m.hud.pic.get_global_rect()
				ok("%s in '%s' at %s: the drawing is in the window %s" % [who, k, size_, pic], m.hud.root.get_global_rect().grow(1.).encloses(pic) and m.hud.pic.texture != null)
				var face := Rect2(pic.position + pic.size * Vector2(.3, .12), pic.size * Vector2(.36, .5))
				ok("%s at %s: the face is not behind the paper" % [who, size_], not paper.intersects(face))
				for f in [m.P.fig, body(who).fig]:
					var h: Vector3 = f.root.global_position + Vector3(0, .95, 0)
					if f.root.is_visible_in_tree() and not m.cam.is_position_behind(h):
						ok("%s in '%s' at %s: a head behind the drawing: %s in %s" % [who, k, size_, m.cam.unproject_position(h), pic], not pic.has_point(m.cam.unproject_position(h)))
				var line: Rect2 = m.hud.line.get_global_rect()
				ok("%s: the words are on the paper: %s" % [who, m.hud.line.text], paper.encloses(line))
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
					elif ask[1] is String and ask[1] == "snap":
						for j in 4:
							if not m.snap.on():
								m.typed = m.full.length()
								m.next_line()
						ok("%s: you stand before the camera" % who, m.snap.on())
						m.snap.stop()
						ok("%s: and need not" % who, m.talking and m.hud.picks.visible and not m.snap.on())
					elif ask[1] is String and m.trade.asks(who, ask[1]): # not their hour: they say so, and the talk goes on
						ok("%s: '%s' is for another hour" % [who, want[i]], not m.book.visible and m.talking and m.full != "")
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
	# everything there is to say, and every other sentence in the game besides, laid on the paper: two rows, inside it, not a letter lost
	var all := {}
	var dig := func(d, me: Callable) -> void:
		for q in d.values() if d is Dictionary else d if d is Array else [d]:
			if q is String:
				all[q] = true
			else:
				me.call(q, me)
	dig.call(JSON.parse_string(FileAccess.get_file_as_string("res://words/lines.json")), dig)
	var quoted := RegEx.create_from_string("\"([^\"\\n%]*[가-힣][^\"\\n%]*)\"")
	for n in DirAccess.get_files_at("res://"):
		if n.ends_with(".gd") and not n.begins_with("check"):
			for q in quoted.search_all(FileAccess.get_file_as_string("res://" + n)):
				all[q.get_string(1)] = true
	var f: Font = m.hud.line.get_theme_font("font")
	var px: int = m.hud.line.get_theme_font_size("font_size")
	var folded := 0
	for q: String in all:
		var t := q.replace("{me}", "호현").strip_edges()
		var l: Array = m.hud.breaths(t)
		folded += int(l[0].contains("\n"))
		if " ".join(l).replace("\n", " ") != t or not l.all(func(b): return b.split("\n").size() <= 2 and Array(b.split("\n")).all(func(r): return f.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= Hud.WIDE)):
			ok("on the paper: %s" % [l], false)
	ok("%d sentences, %d of them in two rows" % [all.size(), folded], all.size() > 2000 and folded > 30)
	ok("and two rows end above the answers", m.hud.line.position.y + 2. * f.get_height(px) <= m.hud.picks.position.y + 1.)
	var very := "처음부터 다시 말씀드리겠습니다. ".repeat(9).strip_edges()
	ok("what is longer still is told in more than one breath: %s" % [m.hud.breaths(very)], m.hud.breaths(very).size() > 1 and " ".join(m.hud.breaths(very)).replace("\n", " ") == very)
	print("asked %d, problems %d; at most %d answers, two rows %d times" % [asked, bad, most, rows])
	ok("more than seven happens", most >= 8)
	quit(1 if bad else 0)
