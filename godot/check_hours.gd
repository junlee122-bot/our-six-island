extends SceneTree
## A quarter of an hour on the island, whenever it falls: what the notebook, a shut door and a waiting chapter say of the hour, that they say the truth,
## and that what was begun in time may be ended after it.
##   godot --headless --path godot --script check_hours.gd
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
static func seoul(h: int, mi := 0, s := 0.) -> float:
	return Time.get_unix_time_from_datetime_dict({year = 2027, month = 4, day = 12, hour = h, minute = mi, second = 0}) - 9. * 3600. + s
func words(n: Node) -> String:
	var s := ""
	for c in n.get_children():
		if (c is Label or c is Button) and not c.is_queued_for_deletion():
			s += c.text + "\n"
		s += words(c)
	return s
func at(h: int, mi: int, s := 0.) -> void:
	Kst.pin = seoul(h, mi, s)
	m.sky.aim = Net.light(Kst.pin)
	m.choose(Net.sky(Kst.pin)[0], "clear", true)
func said() -> String:
	return m.hud.toast.text
func fresh(w: String, k: int, way := "story") -> void:
	var r := Bond.fresh()
	r.n = k
	r.met = Purse.day() - 60
	r.last = Purse.day() - 1
	r.said = {"known": 1}
	r.reached = {}
	var l := Story.steps(way)
	for q in l.filter(func(q): return q <= k):
		r.reached[str(q)] = Purse.day() - 30
	r[way] = {done = l.find(k), day = Purse.day() - 20, picks = {}, note = k}
	for q in l.slice(0, l.find(k)):
		r[way].picks[str(q)] = 0
	m.bond.all()[w] = r
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.G.wait = 1e6
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	var door: Vector2 = m.shop.doors.filter(func(d): return d.id == "antique")[0].p
	# ---- alone: no clock, no waiting
	m.choose("day", "clear", true)
	ok("alone nobody counts minutes", Year.till(m, "dusk") < 0. and Year.opens(m) == "해가 지면 문을 열어요")
	m.net.url = "ws://nowhere.invalid"
	m.net.state = "on"
	# ---- the four quarters
	for q in [[0, "day", 33 * 60], [15, "day", 18 * 60], [30, "day", 3 * 60], [45, "night", 0]]:
		at(21, q[0])
		ok("at %02d it is %s" % [q[0], q[1]], m.sky.time == q[1])
		if q[2]:
			ok("and evening is so far off", absf(Year.till(m, "dusk") - q[2]) < .01)
	at(21, 32)
	ok("a minute before: " + Year.opens(m), Year.opens(m) == "곧, 오후 9시 33분에 문을 열어요")
	at(21, 20)
	ok("the door says when: " + Year.opens(m), Year.opens(m) == "13분 뒤, 오후 9시 33분에 문을 열어요")
	m.P.p = door
	m.P.act = "idle"
	ok("before you try it: %s" % [m.nearest()], m.nearest() and "해가 지면 열려요 · 13분 뒤" in m.nearest()[1])
	m.shop.through("antique", true)
	ok("and when you do", not m.shop.inside() and m.shop.going.is_empty() and said() == Year.opens(m))
	at(23, 59, 59.)
	ok("over midnight too", absf(Year.till(m, "day") - 1.) < .01 and absf(Year.till(m, "dusk") - 1981.) < .01)
	# ---- the notebook
	at(21, 20)
	m.open_book("diary")
	var s := words(m.book.stage)
	ok("the calendar: what waits for evening", Year.soon(m) in s and "노을까지 13분" in s)
	m.book.close()
	at(21, 50)
	ok("and what is open now", "열려 있어요" in Year.soon(m))
	# ---- every chapter there is: some hour of every hour lets you begin it, and the notebook names a true one
	var n := 0
	var told := {}
	for w in Story.TITLES:
		for k in Story.steps(m.story.route(w)):
			if not m.story.titles(w).has(k):
				continue
			for t in [[21, 5], [21, 36], [21, 50]]:
				at(t[0], t[1])
				fresh(w, k, m.story.route(w))
				if m.story.ready(w) != k:
					ok("%s %d is ready" % [w, k], false)
					continue
				var before: String = m.sky.time
				var l: Array = m.story.when(w)
				ok("%s %d can be begun at some hour: %s" % [w, k, l], not l.is_empty())
				ok("asking turns no clock", m.sky.time == before)
				n += 1
				var line := FolkPages.tale(m, w)
				told[line] = true
				ok("%s %d: %s" % [w, k, line], ("지금" in line) == (before in l) and line != "")
				m.shop.hours(true) # and there they really are
				if before in l:
					var room: String = Beam.ROOM[w].get(k, "") if w in Beam.WHO else m.story.seeds.room_for(k) if w == Seeds.WHO else Tales.room_for(w, k) if Tales.ROOM.has(w) else ""
					var is_: String = m.G.post if w == "gabung" else Shop.inside_at(m.story.tales.body(w).p)
					if not m.sky.time == "day" or w != "gabung":
						ok("%s %d stands there at that hour: %s" % [w, k, is_], is_ == room or w == "gabung" and room == "")
	print("%d hours of chapters, %d different lines" % [n, told.size()])
	for w in Story.TITLES: # as wide as the page
		fresh(w, 14)
	at(21, 5)
	fresh("gabung", 14)
	m.open_book("folk")
	var f := FolkPages.tale(m, "gabung")
	ok("it fits: " + f, m.hud.ui.get_string_size(f, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x < 590. and m.hud.ui.get_string_size(Year.soon(m), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x < 582.)
	m.book.close()
	for w in Story.TITLES:
		m.bond.all().erase(w)
	ok("and says nothing when nothing waits", FolkPages.tale(m, "gabung") == "")
	# ---- the sun comes up over a table
	at(21, 58, 30.)
	m.net.state = "on"
	m.shop.id = "antique"
	m.news.beat = 1.
	m.toast("")
	m.news.step(.01)
	ok("in the shop you are told, and not thrown out", "보던 것은 마저" in said())
	m.toast("")
	m.news.beat = 1.
	m.news.step(.01)
	ok("once", said() == "")
	m.shop.id = ""
	at(22, 58, 30.)
	m.news.beat = 1.
	m.news.step(.01)
	ok("out of doors the sky says it", said() == "")
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = 0.
	m.net.url = ""
	m.net.state = ""
	m.free()
	quit(1 if bad else 0)
