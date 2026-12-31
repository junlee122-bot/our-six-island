extends SceneTree
## The long names of October: how they are written and read, alone and with nine, room and no room, the sheet turned round, 뚜깡 and his boards, the calendar, the day after, the year after.
##   godot --headless --path godot --script check_harvest.gd
var bad := 0
var asked := 0
var m
class Played extends Shared:
	var held := {}
	var far := false
	var known := true
	func state() -> Dictionary:
		var y: int = Kst.date().year
		var a := Kst.number(y, 10, 8)
		var on := Kst.day() >= a and Kst.day() <= a + 6
		var b := {}
		for id in held if on else {}:
			if id.begins_with("name-%d-" % y):
				b[id] = held[id].duplicate()
		return {plan = {name = [a, a + 6]} if known else {}, rounds = {}, was = {}, books = b}
	func by(who: String, id: String, k: String, v: String) -> String: # the server's rules, in short
		var whose := id.get_slice("-", 2)
		if k == "hang":
			if held.get(id, {}).size() > 1 and held[id][who].left(3) != v.left(3):
				return "others have joined"
			var l := {who: v}
			l.merge(held.get(id, {}))
			held[id] = l
			return ""
		if not held.has(id) or held[id][whose][3] != "o":
			return "no room"
		held[id][who] = v
		return ""
	func ask(id: String, k: String, v: String, then := Callable()) -> void:
		var why := "far" if far else by(main.me.who, id, k, v)
		if not far:
			hear(state())
		then.call(why)
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
static func seoul(d: int, y := 2027, h := 12) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = 10, day = d, hour = h, minute = 0, second = 0}) - 9. * 3600.
func run(s: float) -> void:
	for i in ceili(s / .05):
		m._process(.05)
func still() -> void:
	m.P.lock = 0.
	m.P.act = "idle"
	run(.1)
func word() -> String:
	still()
	var o: Array = m.nearest()
	return str(o[1]) if o else ""
func find(n: String) -> Button:
	return m.book.stage.find_child(n, true, false)
func press(n: String) -> void:
	var b := find(n)
	ok("%s is there and can be pressed" % n, b != null and not b.disabled)
	if b and not b.disabled:
		b.pressed.emit()
func be(who: String) -> void:
	m.book.close()
	m.P.p = Vector2(0, 40)
	m.become(who)
	m.shared.hear(m.shared.state(), true)
	m.shared.grown = []
	run(1.2)
func table() -> void:
	m.book.close()
	m.P.p = Harvest.TABLE + Vector2(-.5, 1.3)
	var w := word()
	m.doing("act")
	run(.3)
	ok("the page is open: " + w, m.book.visible and m.book.mode == "name")
func heard() -> void: # what others did
	m.shared.hear(m.shared.state())
	run(1.1)
func deed(id := "name-2027-seungjun") -> Dictionary:
	return m.purse.mine().get("deeds", {}).get(id, {})
func to(day: int, y := 2027) -> void:
	Kst.pin = seoul(day, y)
	m.shared.hear(m.shared.state(), true)
	run(1.2)
func host() -> Dictionary:
	return m.story.nests.body("ttukkang")
func _go() -> void:
	# ---- how it is written, and how it sounds
	for v in ["c00o", "p23x", "c16oteal", "p07x0f801n612gb2"]:
		ok("a picture: " + v, LongName.write(LongName.parse(v)) == v)
	for v in ["", "c0o", "c24o", "q01o", "c01", "c01y", "c01oblue", "c01o0f80", "c-1o", 3, null, {}, "c 1o"]:
		ok("not a picture: %s" % [v], LongName.parse(v).is_empty())
	ok("twenty-four different words", LongName.WORDS.size() == 24 and LongName.WORDS.all(func(w): return LongName.WORDS.count(w) == 1 and w.length() <= 8))
	ok("in the order of the name, then as they came: " + LongName.said(LongName.of("dowon", {"dowon": "c17o", "minseo": "08", "yuchan": "00", "hohyeon": "16", "minjae": "09"})), LongName.said(LongName.of("dowon", {"dowon": "c17o", "minseo": "08", "yuchan": "00", "hohyeon": "16", "minjae": "09"})) == "어제 살금살금 뒤뚱뒤뚱 길 잃은 졸린 당근")
	ok("rubbish among them is passed over", LongName.of("dowon", {"dowon": "p17o", "minseo": "99", "yuchan": "hello"}).came.size() == 1 and LongName.of("dowon", {"minseo": "03"}).is_empty())
	# ---- every moment behind the sheet can be drawn
	var whole := true
	var inside := true
	for q in [["c", 1, ""], ["c", 9, "coral"], ["p", 1, "0f801n612gb2"], ["p", 9, "violet"]]:
		var l := {"dowon": "%s16o%s" % [q[0], q[2]]}
		for i in q[1] - 1:
			l["w%d" % i] = "%02d" % (i * 3)
		var o := LongName.of("dowon", l)
		for t in range(0, 63, 2):
			for e in LongName.shade(o, t / 10.) + LongName.front(o.veg) + LongName.corner(o.mark):
				whole = whole and Geometry2D.triangulate_polygon(e[0]).size() >= 3
				for c in e[0]:
					if inside and (absf(c.x) > 1. or absf(c.y) > .8):
						print(q, " at ", t / 10., ": ", c)
						inside = false
	ok("each shape can be filled", whole)
	ok("nothing walks off the sheet", inside)
	ok("it begins and ends with the drawing", LongName.turned(0.) == 0. and LongName.turned(3.) == 1. and LongName.turned(LongName.LONG) == 0.)
	# ----
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.G.wait = 1e6
	Kst.pin = seoul(9)
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	var F := Played.new(m)
	for c in m.shared.came.get_connections():
		F.came.connect(c.callable)
	m.shared = F
	m.net.url = "ws://nowhere.invalid"
	m.net.state = "on"
	F.known = false
	be("seungjun")
	m.P.p = Harvest.TABLE + Vector2(-.5, 1.3)
	run(1.1)
	ok("an island whose server knows nothing of it has nothing there", m.harvest.n == null and not "채소" in word() and Days.new(m.story).stop("ttukkang") != "f0.0" and not Year.on(Kst.day(), m).any(func(l): return "채소" in l.t))
	F.known = true
	be("seungjun")
	ok("there it is", m.harvest.n != null and m.harvest.pics.is_empty() and m.harvest.note().has("name_"))
	ok("a week in the calendar", range(7).all(func(i): return Year.on(Kst.number(2027, 10, 8 + i), m).any(func(l): return l.t == "이름이 긴 채소")) and not Year.on(Kst.number(2027, 10, 15), m).any(func(l): return l.t == "이름이 긴 채소"))
	# ---- alone, with one word
	table()
	ok("the table", m.book.visible and m.book.mode == "name" and find("Of_dowon").disabled and find("Add") == null)
	press("Veg_p")
	press("Word20")
	press("Mark3")
	ok("as it will be: " + LongName.said(NamePage.now(m)), LongName.said(NamePage.now(m)) == "아직 자는 호박" and NamePage.o.mark == "honey")
	press("Turn")
	var sheet: Control = m.book.stage.find_child("Sheet", true, false)
	ok("it can be turned round before it hangs", sheet.t == 0.)
	F.far = true
	press("Hang")
	ok("no answer: nothing hangs, and it can be pressed again", F.held.is_empty() and not find("Hang").disabled and deed().is_empty())
	F.far = false
	press("Hang")
	run(1.2)
	ok("it hangs, and is written on your page", F.held["name-2027-seungjun"] == {seungjun = "p20ohoney"} and m.harvest.pics.has("seungjun") and deed() == {v = "p20ohoney", with = [], day = Kst.day()} and find("Hang").disabled)
	ok("nothing was paid for it", m.purse.mine().beom == Purse.new().fresh().beom if Purse.new().has_method("fresh") else true)
	press("Veg_c")
	press("Word16")
	press("Room")
	press("Hang")
	ok("thought better of", F.held["name-2027-seungjun"].seungjun == "c16xhoney" and deed().v == "c16xhoney")
	m.book.close()
	run(7.)
	run(60.)
	# ---- what is behind it
	m.P.p = m.harvest.at("seungjun") + Vector2(0, .8)
	ok("before the picture: " + word(), word() == "뒤에 뭐가 있어?")
	m.doing("act")
	run(2.2)
	ok("it has turned, and you look at it", absf(m.harvest.pics.seungjun.turn.rotation.y - PI) < .01 and m.harvest.pics.seungjun.back.visible and m.harvest.near > .9)
	ok("뚜깡 was there, and that is remembered", m.harvest.here() and int(m.harvest.note().get("namesaw", 0)) == Kst.day())
	m.P.v = 1.
	m.harvest.step(.05)
	ok("one step, and your eyes are your own", m.harvest.watch == "")
	run(6.)
	ok("and it has turned back", m.harvest.pics.seungjun.turn.rotation.y == 0. and not m.harvest.pics.seungjun.back.visible and m.harvest.near == 0.)
	# ---- 뚜깡
	ok("he stands at the table: %s" % host().get("node", ""), m.harvest.here() and host().p.distance_to(Vector2(48.7, -22.5)) < .5)
	m.P.p = host().p + Vector2(-.3, 1.)
	m.talk_to(host())
	for i in 9:
		if not m.hud.picks.visible:
			m.next_line()
	ok("he asks whether there is room: %s" % [m.shown.map(func(a): return a[0])], m.shown[0][0] == "한 칸 남겨 줘")
	m.pick(0)
	for i in 6:
		if not m.hud.picks.visible:
			m.next_line()
	ok("now there is", F.held["name-2027-seungjun"].seungjun == "c16ohoney" and m.shown[0][0] == "이대로 좋아")
	m.end_talk()
	# ---- the others come by
	m.P.p = Harvest.LINE + Vector2(-1., 2.5)
	F.by("dowon", "name-2027-seungjun", "word", "08")
	heard()
	ok("a word more: the sheet turns for all, and it is said", m.harvest.show.has("seungjun") and m.harvest.pics.seungjun.o.words.size() == 2 and deed().with == ["dowon:08"] and m.shared.grown.is_empty())
	F.by("minseo", "name-2027-seungjun", "word", "00")
	heard()
	ok("three words, and a board behind them; he is at it", m.harvest.pics.seungjun.boards == 1 and m.harvest.work > 0. and host().fig.clip == "hammer")
	run(4.)
	ok("and then it is done", host().fig.clip == "" and m.harvest.pics.seungjun.fresh[0].scale.x == 1.)
	table()
	ok("the plant and its first word stay now", find("Veg_c") == null and find("Word3").disabled and not find("Room").disabled)
	press("Mark1")
	press("Hang")
	ok("the corner is still yours", F.held["name-2027-seungjun"].seungjun == "c16ocoral" and F.held["name-2027-seungjun"].size() == 3)
	# ---- somebody else's
	F.by("chaerin", "name-2027-chaerin", "hang", "p18xteal")
	F.by("hohyeon", "name-2027-hohyeon", "hang", "c05o")
	heard()
	m.book.draw_all()
	press("Of_chaerin")
	ok("no room there: only to be looked at", find("Add") == null and find("Word0").disabled and not find("Turn").disabled)
	press("Of_hohyeon")
	ok("room here", find("Add").disabled)
	press("Word21")
	ok("how it would be: " + LongName.said(NamePage.now(m)), LongName.said(NamePage.now(m)) == "부두까지 집에 가기 싫은 당근")
	F.held["name-2027-hohyeon"].hohyeon = "c05x"
	press("Add")
	ok("in that moment it was closed: said, and nothing lost", not F.held["name-2027-hohyeon"].has("seungjun") and m.book.visible)
	F.held["name-2027-hohyeon"].hohyeon = "c05o"
	heard()
	m.book.draw_all()
	press("Word21")
	press("Add")
	ok("added, and on your own page", F.held["name-2027-hohyeon"].seungjun == "21" and deed("name-2027-hohyeon") == {v = "21", with = ["hohyeon"], day = Kst.day()} and find("Add").disabled)
	press("Word8")
	press("Add")
	ok("another word instead, not a second one", F.held["name-2027-hohyeon"] == {hohyeon = "c05o", seungjun = "08"})
	m.book.close()
	# ---- nine
	for i in 9:
		if m.FRIENDS[i] != "seungjun":
			F.by(m.FRIENDS[i], "name-2027-seungjun", "word", "%02d" % (i * 2 + 1))
	heard()
	run(7.)
	var p: Dictionary = m.harvest.pics.seungjun
	var low := 9.
	for c in p.node.get_children():
		low = minf(low, c.global_position.y)
	ok("nine words, three boards, and off the ground: %s" % [[low, Place.walk_y(Harvest.LINE.x, Harvest.LINE.y), p.o.words.size(), p.boards]], p.o.words.size() == 9 and p.boards == 3 and low - .11 > Place.walk_y(Harvest.LINE.x, Harvest.LINE.y) + .05)
	NamePage.open(m)
	var said: Label = m.book.stage.find_child("Said", true, false)
	await process_frame
	ok("the long name has its place on the page", said.get_line_count() * said.get_line_height() <= 112)
	m.book.close()
	# ---- a corner folded there and then
	table()
	press("Fold")
	ok("to the petals", m.book.mode == "fold")
	FoldPage.petals = Wing.parse("0f80" + "1n61" + "2gb2")
	m.book.draw_all()
	press("Fold")
	press("Done")
	ok("and back with the butterfly", m.book.mode == "name" and NamePage.o.mark == "0f801n612gb2")
	press("Hang")
	ok("it stands in the corner", F.held["name-2027-seungjun"].seungjun == "c160f801n612gb2".insert(3, "o"))
	m.book.close()
	# ---- another evening, another friend
	m.choose("night", "clear", true)
	run(40.)
	m.P.p = m.harvest.at("seungjun") + Vector2(0, .8)
	ok("at night too, without him: " + word(), word() == "뒤에 뭐가 있어?" and not m.harvest.here())
	m.choose("day", "clear", true)
	be("dowon")
	ok("dowon's page has his word and not the picture", deed().v == F.held["name-2027-seungjun"].dowon and deed().with == ["seungjun"])
	ok("only what is theirs: no greeting for what they have not done", m.harvest.opening("ttukkang").is_empty())
	# ---- the day after
	be("seungjun")
	to(10)
	var o: Array = m.harvest.opening("ttukkang")
	ok("the carrot first: %s" % [o], o and o[0] == "namesaw-2027")
	m.bond.of("ttukkang").said["namesaw-2027"] = Kst.day()
	o = m.harvest.opening("ttukkang")
	ok("then how long the name was: %s" % [o], o and "아홉 마디" in o[1][0])
	m.bond.of("ttukkang").said["name-2027"] = Kst.day()
	ok("once", m.harvest.opening("ttukkang").is_empty() and m.harvest.opening("charong").is_empty())
	ok("in the notebook, on its day", Year.on(Kst.number(2027, 10, 9), m, true).any(func(l): return l.t.ends_with("당근") and "이은 이름" in l.s) and Year.on(Kst.number(2027, 10, 9), m, true).any(func(l): return "호현의 채소에" in l.s) and not Year.on(Kst.number(2027, 10, 9), m).any(func(l): return l.t.ends_with("당근")))
	# ---- one who was alone, the next morning
	F.held = {}
	m.purse.mine().erase("deeds")
	be("minjae")
	F.by("minjae", "name-2027-minjae", "hang", "p03o")
	heard()
	to(11)
	m.P.p = Harvest.LINE + Vector2(0, 2.)
	run(1.2)
	o = m.harvest.opening("ttukkang")
	ok("alone is a whole name, and he left a peg: %s" % [o], o and "빈 채로도" in o[1][1] and m.harvest.pics.minjae.v.ends_with(" "))
	# ---- the week is over; the year after
	to(15)
	m.P.p = Vector2(0, 40)
	run(1.2)
	ok("taken in, and he is at his own work", m.harvest.n == null and m.story.days.stop("ttukkang") != "f0.0" and m.shared.books.is_empty())
	ok("the page is still yours", deed("name-2027-minjae").v == "p03o")
	to(8, 2028)
	run(60.)
	o = m.harvest.opening("ttukkang")
	ok("he remembers last year's: %s" % [o], o and "호박을 그렸지. 비 오는 날" in o[1][0])
	ok("cleaned and read again it is the same", Shared.clean(JSON.parse_string(JSON.stringify(m.purse.mine().deeds))) == m.purse.mine().deeds)
	print("asked %d" % asked)
	print("problems %d" % bad)
	quit(1 if bad else 0)
