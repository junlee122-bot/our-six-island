extends SceneTree
## Clothes of the season and faces (design paper 40): what each of them wears in every month, that the drawing goes with what they really have on, that nobody changes before your eyes;
## that the three close faces come only when a line asks; and all the small scenes of both seasons, to their end, walked away from, put off, at the edges of the year.
##   godot --headless --path godot --script check_faces.gd            (-- clothes, scenes: one part)
var bad := 0
var asked := 0
var m
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
static func seoul(y: int, mo: int, d: int, h := 12) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = mo, day = d, hour = h, minute = 0, second = 0}) - 9. * 3600.
func run(s: float) -> void:
	for i in ceili(s / .05):
		m._process(.05)
func face() -> String: # which drawing is up
	return m.hud.shown.trim_prefix("res://people/").trim_suffix(".webp")
func names(f: Figure) -> Array:
	return f.sk.find_children("*", "MeshInstance3D", true, false).filter(func(q): return q.mesh and not q.is_queued_for_deletion()).map(func(q): return q.mesh.resource_path.get_file()).filter(func(n): return n.contains("-") and not n.ends_with("-hang.res"))
func all_change() -> void: # nobody is looking
	var was: Vector3 = m.cam.global_position
	for i in 40:
		for q in m.crowd + [{who = "gabung", fig = m.G.fig}]:
			q.fig.root.visible = false
		Faces.step(m)
	for q in m.crowd + [{who = "gabung", fig = m.G.fig}]:
		q.fig.root.visible = true
	m.cam.global_position = was
func _go() -> void:
	Kst.pin = seoul(2027, 4, 15)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.title.visible = false
	var part: Array = OS.get_cmdline_user_args()
	var all: Array = Words.keys()
	ok("everybody on the list", all.size() == Cast.ids().size())
	if part.is_empty() or "clothes" in part:
		clothes(all)
	if part.is_empty() or "scenes" in part:
		scenes(all)
	print("asked ", asked, ", problems ", bad)
	quit(1 if bad else 0)
var Words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://words/moments.json")).season

func clothes(all: Array) -> void:
	# every drawing is there, all six of an outfit the same size, so a head does not jump
	for w in all:
		for o in ["day", "winter"]:
			var size := Vector2.ZERO
			for k in Faces.OPEN + Faces.CLOSE:
				var at := "res://people/face-%s-%s-%s.webp" % [w, o, k]
				ok("drawing " + at, ResourceLoader.exists(at))
				var t: Texture2D = load(at)
				ok("same size " + at, size == Vector2.ZERO or t.get_size() == size)
				size = t.get_size()
	# what each wears in each month, and that the drawing goes with it
	for mo in range(1, 13):
		Kst.pin = seoul(2027, mo, 15)
		all_change()
		var cold := mo in [12, 1, 2]
		for w in all:
			var f: Figure = m.body_of(w)
			if f == null: # guests who are away
				continue
			var on: String = f.wears.get("coat", "")
			var worn := names(f)
			ok("%s in month %d: %s" % [w, mo, on], on == Faces.coat(w) and Faces.on[w] == on)
			ok("%s has a warm coat on in month %d just when it is winter" % [w, mo], (on.ends_with("_w") or w == "volibas" and on == "") == cold or w == "volibas" and mo in [3, 4, 10, 11])
			ok("%s has something round the body in month %d %s" % [w, mo, worn], worn.any(func(n): return n.ends_with("-top.res")) and worn.any(func(n): return n.ends_with("-arms.res")) and worn.size() == Array(worn.reduce(func(a, n): return a if n.get_slice("-", 1) in a else a + [n.get_slice("-", 1)], [])).size())
			ok("%s: drawing in month %d" % [w, mo], Faces.path(w, on, "calm") == "res://people/face-%s-%s-calm.webp" % [w, "winter" if cold or w == "volibas" and on == "" else "day"])
	# no second scarf over the first
	Kst.pin = seoul(2027, 1, 15)
	all_change()
	m.sky.snow = 1.
	m.sky.weather = "snow"
	run(.2)
	for q in m.crowd:
		if Faces.on.has(q.who):
			ok("%s wears one scarf" % q.who, not q.fig.parts.scarf.visible)
	# not before your eyes
	var g: Dictionary = m.crowd.filter(func(q): return q.who == "gwen")[0]
	Kst.pin = seoul(2027, 6, 15)
	for q in m.crowd + [{who = "gabung", fig = m.G.fig}]:
		if q.who != "gwen":
			q.fig.dress({coat = Faces.coat(q.who)})
	g.fig.root.visible = true
	m.cam.global_position = g.fig.root.global_position + Vector3(0, 1.4, 4.)
	m.cam.look_at(g.fig.root.global_position + Vector3(0, .9, 0))
	Faces.step(m)
	ok("nobody changes before your eyes", g.fig.wears.coat == "gwen_w")
	m.cam.look_at(g.fig.root.global_position + Vector3(0, .9, 30.))
	m.mate = g
	m.talking = true
	Faces.step(m)
	ok("nor in the middle of a talk", g.fig.wears.coat == "gwen_w")
	m.hud.face("gwen", "laugh")
	ok("the drawing goes by what is worn, not by the month: " + face(), face() == "face-gwen-winter-laugh")
	m.talking = false
	Faces.step(m)
	ok("behind your back they do", g.fig.wears.coat == "")
	# the close faces only when they are asked for
	for k in Faces.CLOSE:
		m.hud.face("gwen", k)
		ok("not by itself: " + k, face() == "face-gwen-day-calm")
		m.hud.face("gwen", k, true)
		ok("when a line asks: " + k, face() == "face-gwen-day-" + k)
	for w in all: # nothing written so far asks for them but the scenes
		for t in Bond.said[w].values():
			for l in (t if t is Array else [t]):
				ok("%s: no name of a face left in the words" % w, not str(l).contains("{") or str(l).contains("{me}"))
	ok("gladness is laughing", Faces.hear("고마워요, 정말로.") == "laugh" and Faces.hear("어라, 이건 뭐지?") == "gasp" and Faces.hear("오늘은 바람이 부네요.") == "")
	ok("not inside another word", Feel.hear("씨앗은 저 줄입니다.") == "" and Feel.hear("마음, 그리고 어머니.") == "" and Feel.hear("앗, 차가워!") == "gasp" and Feel.hear("그건… 음, 글쎄.") == "think")
	ok("a line that only begins with a bracket is left alone", Faces.named("{me} 씨") == ["", "{me} 씨"] and Faces.named("{shy}…고마워요.") == ["shy", "…고마워요."])

func meet(w: String, n := 20) -> Dictionary:
	var r: Dictionary = m.bond.of(w)
	r.n = n
	r.met = Purse.day() - 40
	r.last = Purse.day() - 1
	r.hi = Purse.day() - 1
	r.said = {known = 0, cups = 0, invited = 0}
	for k in ["14", "30", "60", "100"]:
		r.said[k] = Purse.day()
	for k in ["rain", "snow"]:
		r.said[k] = Purse.day()
	if m.story.titles(w):
		r[m.story.route(w)] = Story.clean({done = 9, day = Purse.day() - 90}, m.story.route(w)) # nothing of a story is waiting
	return r
func fit(when: Array) -> void:
	m.sky.time = "dusk" if "dusk" in when else "night" if "night" in when else "day"
	m.sky.weather = "rain" if "rain" in when else "snow" if "snow" in when else "clear"
func talk(w: String) -> void:
	m.end_talk()
	m.mate = {who = w, name = m.hud.NAMES_.get(w, w), fig = m.body_of(w) if m.body_of(w) else m.crowd[0].fig, p = Vector2.ZERO}
	m.talk_to(m.mate)
func read(seen: Array) -> void: # to the next buttons
	for i in 40:
		if m.hud.picks.visible:
			return
		var f := face()
		if seen.is_empty() or seen[-1] != f:
			seen.append(f)
		m.next_line()
func scenes(all: Array) -> void:
	for w in Presents.words(): # the clothes they give you come first, and have a check of their own
		m.purse.mine().own.append("top:" + Presents.words()[w].id)
	var inside = m.shop.id
	for s in ["summer", "winter"]:
		var day := 5
		for w in all:
			for sort in ["season", "help"]:
				var o: Dictionary = m.moments.book[sort].get(w, {}).get(s, {})
				if o.is_empty():
					continue
				day += 1
				var o2: Dictionary = o
				Kst.pin = seoul(2027, 7 if s == "summer" else 1, 1 + day % 27)
				m.bond.all().clear()
				var r := meet(w, 50 if sort == "help" else 20) # below where 몽글 asks to come home with you
				all_change()
				fit(o.when)
				m.shop.id = "seed" if "in" in o.when else ""
				if sort == "help":
					r.said["m-m-%s-%d" % [s, Moments.year()]] = Purse.day() - 3
				var n: Array = m.moments.next(w)
				ok("%s %s %s is there" % [w, s, sort], n.size() == 3 and n[1] == o2)
				var i := m.moments.opening(w) as Array
				ok("%s %s: begins calm" % [w, s], i.size() == 2 and str(i[1][0]).begins_with("{calm}"))
				talk(w)
				ok("%s %s: comes up on its own %s" % [w, s, m.bond.told], m.moments.on())
				var seen := []
				read(seen)
				for hand in o.hand.filter(func(h): return h != ""):
					ok("%s %s: only the hand and the way out: %s" % [w, s, m.shown], m.shown.size() == 2 and m.shown[0][0] == hand)
					ok("%s: not yet counted" % w, not r.said.keys().any(func(k): return str(k).begins_with("m-%s" % ("h" if sort == "help" else "m")) and int(r.said[k]) == Purse.day()))
					m.pick(0)
					read(seen)
				var outfit := "winter" if s == "winter" else "day"
				var want: Array = (["calm", "flutter", "shy", "tender"] if sort == "help" else Faces.OPEN).map(func(k): return "face-%s-%s-%s" % [w, outfit, k])
				ok("%s %s: faces in turn %s" % [w, s, seen], seen == want)
				ok("%s %s: over, and the usual questions are back" % [w, s], not m.moments.on() and m.shown.size() > 2 and r.said.has("m-%s-%s-%d" % ["h" if sort == "help" else "m", s, Moments.year()]))
				m.end_talk()
				talk(w)
				ok("%s %s: once" % [w, s], not m.moments.on() or m.moments.key.begins_with("m-h"))
				m.end_talk()
	m.shop.id = ""
	# put off, walked away from, three a day, strangers, seasons without one
	Kst.pin = seoul(2027, 7, 10)
	m.bond.all().clear()
	m.moments.later.clear()
	fit(["day"])
	meet("nasera")
	meet("fortune")
	talk("nasera")
	m.end_talk()
	ok("walked away: it waits", not m.moments.on())
	talk("nasera")
	ok("and is offered again", m.moments.on())
	read([])
	m.pick(1)
	ok("something else first: the usual questions at once", not m.moments.on() and m.shown.size() > 2 and m.talking)
	m.end_talk()
	talk("nasera")
	ok("not again today", not m.moments.on())
	m.end_talk()
	Kst.pin += 86400.
	meet("nasera")
	talk("nasera")
	ok("tomorrow, yes", m.moments.on())
	m.end_talk()
	meet("ttukkang")
	m.bond.of("ttukkang")[m.story.route("ttukkang")] = {done = 0, day = -1, picks = {}}
	m.shop.id = "smithy" if m.story.asks("ttukkang").is_empty() else ""
	ok("a chapter that waits comes first", m.story.asks("ttukkang").is_empty() or m.moments.opening("ttukkang").is_empty())
	m.shop.id = ""
	m.bond.all().clear()
	talk("nasera")
	ok("never at the first meeting", not m.moments.on())
	m.end_talk()
	for w in ["gwen", "lux", "makima"]:
		meet(w).said["m-m-summer-2027"] = Purse.day()
	meet("nasera")
	talk("nasera")
	ok("three in a day are enough", not m.moments.on())
	m.end_talk()
	for mo in [3, 5, 9, 11]:
		Kst.pin = seoul(2027, mo, 10)
		ok("none in month %d" % mo, m.moments.next("nasera").is_empty())
	Kst.pin = seoul(2027, 12, 31, 23)
	var y := Moments.year()
	Kst.pin = seoul(2028, 1, 2)
	ok("one winter, though the year turns", y == 2027 and Moments.year() == 2027)
	Kst.pin = seoul(2028, 12, 2)
	ok("and the next is another", Moments.year() == 2028)
	# close enough for the second one?
	meet("beatrice", 44).said["m-m-winter-2028"] = 0
	ok("not at 44", m.moments.next("beatrice").is_empty())
	meet("beatrice", 45).said["m-m-winter-2028"] = 0
	ok("at 45", m.moments.next("beatrice").size() == 3 and m.moments.next("beatrice")[2])
