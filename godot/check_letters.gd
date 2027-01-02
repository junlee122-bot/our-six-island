extends SceneTree
## Letters in December: the paper and every moment of its opening, to those who live here and their answers, to yourself in a year (kept, taken out early, late by two years), what is seen of a friend's before both are sent,
## a friend beside you, writing without walking off, the shelf and 차롱, the calendar, the week's edges, nonsense in the save.
##   godot --headless --path godot --script check_letters.gd
var bad := 0
var asked := 0
var m
class Played extends Letters:
	var wishes := []
	var why := ""
	func on() -> bool:
		return known
	func ask(o: Dictionary, then := Callable()) -> void:
		wishes.append(o)
		if then.is_valid():
			then.call(why)
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
static func seoul(d: int, y := 2027, h := 12) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = 12, day = d, hour = h, minute = 0, second = 0}) - 9. * 3600.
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
func find(n: String): # a button, mostly
	return m.book.stage.find_child(n, true, false)
func press(n: String) -> void:
	var b = find(n)
	ok("%s is there and can be pressed" % n, b != null and not b.disabled)
	if b and not b.disabled:
		b.pressed.emit()
func says() -> String:
	return " ".join(m.book.stage.find_children("*", "Label", true, false).map(func(l): return l.text))
func island(y := 0) -> Dictionary:
	var a := Kst.number(y if y else Kst.date().year, 12, 19)
	return {plan = {fold = [a, a + 6]}, books = {}}
func to(d: int, y := 2027, h := 12) -> void:
	Kst.pin = seoul(d, y, h)
	m.shared.hear(island(), true)
	run(1.2)
func be(who: String) -> void:
	m.book.close()
	m.P.p = Vector2(0, 40)
	m.become(who)
	m.shared.hear(island(), true)
	m.letters.hear(null, true)
	run(1.2)
func shelf() -> void:
	m.book.close()
	m.P.p = Letters.SHELF + Vector2(-.3, 1.)
	run(1.2)
	var w := word()
	m.doing("act")
	run(.2)
	ok("the page is open: " + w, m.book.visible and m.book.mode == "letter")
func over() -> Array: # labels that say more than fits
	return m.book.stage.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and l.text_overrun_behavior == 0 and not l.clip_text and (l.get_line_count() * l.get_line_height() > l.size.y + 14. or l.autowrap_mode == 0 and l.get_minimum_size().x > l.get_meta("room", l.size.x) + 1.)).map(func(l): return l.text)
func _go() -> void:
	# ---- the paper
	for v in ["s0", "g3c", "b1coral", "s2f5", "s00f801n612gb2"]:
		ok("a paper: " + v, FoldPaper.write(FoldPaper.parse(v)) == v)
	for v in ["", "s", "s4", "x0", "s0f6", "s0blue", "s0 c", "s0f", "s0ff", 3, null, {}, "S1"]:
		ok("no paper: %s" % [v], FoldPaper.parse(v).is_empty())
	var whole := true
	var most := 0.
	for v in ["s0f1", "g1coral", "b2teal", "s3c", "g20f801n612gb2", "b0p", "s1"]:
		for t in range(-1, 46):
			for e in FoldPaper.at(FoldPaper.parse(v), t / 10.):
				whole = whole and Geometry2D.triangulate_polygon(e[0]).size() >= 3
				for c in e[0]:
					most = maxf(most, maxf(absf(c.x), absf(c.y)))
	ok("every moment of it can be drawn", whole)
	ok("and stays on the page: %.2f" % most, most < .92)
	for i in 4: # the corner that is kept is the last, and always the same one
		var o := FoldPaper.parse("s%d" % i)
		ok("corner %d is shut until the end" % i, FoldPaper.at(o, FoldPaper.LAST - .05).filter(func(e): return e[1].is_equal_approx(FoldPaper.OUT) or e[1].is_equal_approx(FoldPaper.OUT.darkened(.035))).size() == 1)
	ok("their lines fit", FoldPaper.LINES.values().all(func(l): return l.size() == 3 and l.all(func(s): return s.length() <= 30)) and LetterPage.NEXT.size() == 3)
	ok("everybody answers", Cast.ids().all(func(w): return Letters.REPLY.has(w) and Letters.REPLY[w].length() <= 110) and Letters.REPLY.size() == Talk.WORDS.size())
	# ---- the save
	ok("nonsense in the save is nothing", Letters.clean(null).is_empty() and Letters.clean({to = 3, next = [1], got = {a = {v = "s0"}}, draft = {dowon = {v = "z", s = "a"}}}).is_empty())
	var good := {to = {"2027": {charong = {v = "s0", s = "안녕", day = 5, back = true}}}, next = {"2027": {v = "g1", s = "안녕", day = 5, out = false, read = false}}, got = {x = {v = "b1", s = "ㄱ", day = 4, from = "dowon", read = true, may = false}}, draft = {dowon = {v = "s0", s = "ㄴ", day = 4, may = true}}}
	ok("what is sound stays as it is, through the file too", Letters.clean(JSON.parse_string(JSON.stringify(good))) == good)
	# ---- on the island
	Kst.pin = seoul(18, 2027)
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 4:
		await process_frame
	m.set_process(false)
	m.G.wait = 1e6
	m.letters = Played.new(m)
	m.letters.changed.connect(func(): LetterPage.heard(m.book))
	var L: Played = m.letters
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.P.act = "idle"
	to(18)
	m.P.p = Letters.SHELF + Vector2(0, 5)
	run(1.2)
	ok("nothing stands there before the week", L.n == null and L.offer().is_empty())
	to(19, 2027, 4)
	ok("nor at four in the morning", not L.up())
	to(19, 2027, 5)
	m.P.p = Vector2(0, 40)
	run(1.2)
	ok("at five it does", L.up() and L.n != null and L.lay == "week")
	to(20)
	ok("차롱 is there by day", m.story.days.stop("charong") == "f1.0" and Nests.where(m, "charong") == "out:f1.0")
	var way: Array = m.story.days.path("door:tea", "out:f1.0")
	ok("and there is a road to it: %d" % way.size(), way.size() > 1 and Place.stand(way[-1], .3))
	ok("뚜깡 is not at his table", m.story.days.stop("ttukkang") != "f0.0")
	ok("the post office's door is free", Place.stand(Vector2(19.27, -7.5), .3) and not m.shop.door_near(Vector2(19.27, -7.4)).is_empty())
	m.P.p = Vector2(19.27, -7.4)
	ok("in front of the door it is the door: " + word(), "우체국" in word())
	# ---- to those who live here
	shelf()
	ok("nobody to write to when you know nobody", "아직 인사를" in says() and L.folk().is_empty())
	for w in ["charong", "ttukkang", "naru"]:
		m.bond.of(w).met = Kst.day() - 9
	m.bond.post().day = Kst.day()
	shelf()
	press("To_charong")
	press("Shape_g")
	press("Corner2")
	press("Mark1")
	ok("what is chosen lies there: " + LetterPage.paper(), LetterPage.paper() == "g2coral")
	press("Send")
	ok("no letter without a word", L.wrote("charong").is_empty())
	press("Line1")
	ok("a ready line", find("Field").text == FoldPaper.LINES.g[1])
	press("Shape_b")
	ok("goes with its shape", LetterPage.s == FoldPaper.LINES.b[1])
	press("Shape_g")
	press("Try")
	ok("it opens for a try", LetterPage.t == 0.)
	var beom: int = m.purse.mine().beom
	var near: int = m.bond.of("charong").n
	press("Send")
	ok("sent, and nothing is won or spent by it", L.wrote("charong").s == FoldPaper.LINES.g[1] and m.purse.mine().beom == beom and m.bond.of("charong").n == near)
	ok("once a year", not L.to_folk("charong", "s0", "또") and find("Send") == null and "답장은 다음 날" in says())
	press("To_ttukkang")
	ok("the next one begins empty", LetterPage.s == "" and find("Send") != null)
	ok("nobody you have not met", not L.to_folk("gabung", "s0", "안녕") and not L.to_folk("dowon", "s0", "안녕"))
	# ---- writing does not walk off
	var f: LineEdit = m.book.stage.find_child("Field", true, false)
	f.grab_focus()
	ok("typing", m.hud.typing())
	f.text = "제 손으로 쓴 말"
	f.text_changed.emit(f.text)
	L.hear({open = false, ready = [], pairs = {}, got = [], sent = [], shown = []})
	ok("news of the island does not take the pen from you", m.book.stage.find_child("Field", true, false) == f and f.has_focus() and LetterPage.late)
	f.release_focus()
	await process_frame
	await process_frame
	ok("afterwards it is all still there", not m.hud.typing() and m.book.stage.find_child("Field", true, false).text == "제 손으로 쓴 말")
	press("Shape_s")
	ok("your own words stay whatever the shape", LetterPage.s == "제 손으로 쓴 말")
	press("Send")
	m.book.close()
	# ---- to yourself
	shelf()
	press("Tab_next")
	press("Line0")
	press("Send")
	ok("left for next year", L.book().next["2027"].s == LetterPage.NEXT[0] and find("Send").disabled)
	press("Line2")
	press("Send")
	ok("written anew within the week", L.book().next["2027"].s == LetterPage.NEXT[2])
	press("Tab_got")
	ok("it lies there, not yet come", L.unread() == 0 and L.box().is_empty() and find("Early_2027") != null and not LetterPage.NEXT[2] in says())
	# ---- the next morning
	m.book.close()
	var had: int = m.bond.unread()
	m.save() if m.has_method("save") else null
	to(21)
	m.bond.morning()
	var l: Array = m.bond.post().box.filter(func(q): return str(q.k) == "fold-2027")
	ok("both answered: %d" % l.size(), l.size() == 2 and m.bond.unread() >= had + 2 and l.all(func(q): return m.bond.letter(q)[0] == Letters.REPLY[q.w]))
	ok("once", L.morning() == 0)
	m.open_book("mail")
	m.book.sel = -1
	m.book.draw_all()
	var row: int = m.book.scroll.get_child(0).get_child_count()
	ok("in the notebook with the others", row == m.bond.post().box.size())
	FolkPages.read(m.book, l[0], m.bond.post().box.size() - 1 - m.bond.post().box.find(l[0]))
	ok("an answer asks for no answer", not "답장하기" in says() and "주전자" in says() or "난로" in says())
	m.book.close()
	m.story.nests.body("charong")
	var o: Array = L.opening("charong")
	ok("she says what she did while reading it: %s" % [o], o and "주전자" in o[1][1])
	m.bond.of("charong").said[o[0]] = 1
	ok("then, that she sent off the others", L.opening("charong") and "모서리" in L.opening("charong")[1][0] and L.opening("ttukkang").is_empty())
	# ---- 차롱 and her one corner
	run(70.) # she walks there
	var q: Dictionary = m.story.nests.body("charong")
	if L.here():
		ok("a question for her", L.asks("charong")[0][1] == "fold_why" and L.asks("ttukkang").is_empty())
		m.P.p = q.p + Vector2(0, 1.)
		m.mate = q
		m.talking = true
		L.answer("fold_why")
		ok("two answers", L.asks("charong").size() == 2)
		L.answer("fold_leaf")
		ok("kept for the year", int(L.note().foldpick) == 2 and L.asks("charong")[0][1] is Array)
		m.end_talk()
	else:
		ok("차롱 has come: %s %s going %s" % [q.get("node"), q.p, m.story.days.going.get("charong")], false)
	# ---- friends
	L.hear(null)
	shelf()
	press("Tab_friend")
	ok("without the island there is no exchange", "이어져 있을 때" in says() and find("Takes").disabled)
	var state := {open = false, ready = [], pairs = {}, got = [], sent = [], shown = []}
	L.hear(state)
	press("To_dowon")
	ok("first your own yes to letters", "받기를 켜" in says() and find("Send") == null)
	press("Takes")
	ok("asked", L.wishes == [{k = "open"}])
	state.open = true
	L.hear(state)
	ok("then theirs", "아직 편지를 받지 않아요" in says())
	state.ready = ["dowon"]
	L.hear(state)
	press("Line0")
	press("May")
	press("Send")
	ok("off it goes: %s" % [L.wishes[-1]], L.wishes[-1] == {k = "put", to = "dowon", paper = LetterPage.paper(), words = FoldPaper.LINES.s[0], may = true})
	ok("and a copy is yours", L.book().draft.dowon.s == FoldPaper.LINES.s[0])
	state.pairs = {dowon = {mine = {paper = LetterPage.paper(), words = LetterPage.s, may = true, n = 100.}, n = 0, yes = false, theirs = false}}
	L.hear(state)
	ok("waiting for theirs", "기다려요" in says() and find("Sure") == null and find("Back") != null)
	state.pairs.dowon.n = 200.
	L.hear(state)
	press("Sure")
	ok("yes to the very two: %s" % [L.wishes[-1]], L.wishes[-1] == {k = "sure", to = "dowon", n = 100., m = 200.})
	state.pairs.dowon.yes = true
	L.hear(state)
	ok("their turn", "함께 도착해요" in says() and find("Sure") == null)
	press("Corner3")
	ok("another corner is another letter", find("Send") != null and "다시 한 번" in says())
	press("Corner0")
	L.why = "changed"
	press("Back")
	L.why = ""
	state.pairs = {}
	L.hear(state)
	m.book.close()
	shelf()
	press("Tab_friend")
	press("To_dowon")
	ok("taken back, and nothing is lost", LetterPage.s == FoldPaper.LINES.s[0] and LetterPage.may)
	ok("in the file too", Letters.clean(JSON.parse_string(JSON.stringify(m.purse.mine().fold))).draft.dowon.s == FoldPaper.LINES.s[0])
	# ---- both were sent
	state.got = [{id = "fold-2027-seungjun-dowon", from = "dowon", paper = "b1teal", words = "비밀 한 줄", may = false, at = Kst.pin * 1000., watch = "", aloud = false}]
	state.sent = [{id = "fold-2027-seungjun-dowon", to = "dowon", may = true}]
	L.hear(state)
	ok("yours for good, and unread", L.unread() == 1 and L.book().got.size() == 1 and not L.book().draft.has("dowon") and "바꿨어요" in says() and not "비밀 한 줄" in says())
	L.hear(null)
	ok("also without the island", L.box()[0].s == "비밀 한 줄")
	L.hear(state)
	ok("heard again it is still one", L.box().size() == 1)
	press("Tab_got")
	press("Got_fold-2027-seungjun-dowon")
	ok("wrapped, and nothing to be read yet", LetterPage.t < 0. and m.book.stage.find_child("Words", true, false).modulate.a == 0. and "아직 열지 않았어요" in says())
	press("Open")
	ok("read", L.unread() == 0)
	var show: Control = m.book.stage.find_child("Show", true, false)
	show._process(1.)
	ok("not before the last corner", m.book.stage.find_child("Words", true, false).modulate.a == 0.)
	show._process(3.)
	ok("then", m.book.stage.find_child("Words", true, false).modulate.a == 1. and LetterPage.t > 0.)
	m.net._mate("chaerin")
	m.book.draw_all()
	ok("their words are not yours to show", find("With_chaerin") != null and find("Aloud") == null)
	press("With_chaerin")
	ok("the paper only: %s" % [L.wishes[-1]], L.wishes[-1] == {k = "show", id = "fold-2027-seungjun-dowon", to = "chaerin", on = true, aloud = false})
	press("Mine")
	ok("of your own you decide any day", L.wishes[-1] == {k = "may", id = "fold-2027-seungjun-dowon", to = "dowon", may = false})
	# ---- beside a friend
	state.shown = [{id = "fold-2027-chaerin-minseo", by = "chaerin", paper = "s1", from = "minseo", words = "우리 둘의 말"}]
	L.hear(state)
	m.book.close()
	m.P.p = Vector2(0, 30)
	m.net.mates.chaerin.p = Vector2(1., 30)
	ok("asked, not shown: " + word(), "채린" in word() and not m.book.visible)
	m.doing("act")
	ok("their letter", m.book.visible and "우리 둘의 말" in says() and find("Tab_folk") == null)
	state.shown = [{id = "fold-2027-chaerin-minseo", by = "chaerin", paper = "s1"}]
	L.hear(state)
	ok("covered at once", not "우리 둘의 말" in says() and "두 사람만" in says())
	state.shown = []
	L.hear(state)
	ok("and shut when they put it away", not m.book.visible)
	# ---- every page, and nothing runs over
	for w in Talk.WORDS:
		m.bond.of(w).met = Kst.day() - 20
	for k in ["folk", "friend", "next", "got"]:
		shelf()
		press("Tab_" + k)
		if k in ["folk", "friend"]:
			for w in L.folk() if k == "folk" else ["dowon", "hohyeon", "chaerin"]:
				LetterPage.turn_to(m.book, k, w)
				ok("%s %s: %s" % [k, w, over()], over().is_empty())
		ok("%s: %s" % [k, over()], over().is_empty())
	# ---- on the string
	var b := island()
	b.books = {"fold-2027": {dowon = "s2coral", hohyeon = "b1", minseo = "nonsense"}}
	m.shared.hear(b)
	run(1.2)
	ok("two hang there and no names", L.hung.size() == 2 and L.n.find_children("*", "Label3D", true, false).is_empty())
	# ---- the calendar
	ok("in the hall and in your notebook", Year.on(Kst.day(), m).any(func(e): return e.t == "모서리를 열어 봐") and Year.on(Kst.number(2027, 12, 20), m, true).any(func(e): return "차롱" in e.s and "뚜깡" in e.s) and Year.on(Kst.day(), m, true).any(func(e): return "도원과 편지를 바꿨어요" in e.s))
	ok("and nobody else's", not Year.on(Kst.number(2027, 12, 20), m).any(func(e): return "부쳤어요" in e.s))
	# ---- the last morning, and the day after
	to(26, 2027, 4)
	ok("until five", L.up())
	to(26)
	m.book.close()
	m.P.p = Vector2(0, 40)
	run(1.2)
	ok("the shelf is gone; the string lies wound up", not L.up() and L.lay == "after" and L.offer().is_empty() and m.story.days.stop("charong") != "f1.0")
	ok("nothing more is sent", not L.to_folk("gabung", "s0", "늦었다") and not L.to_next("s0", "늦었다"))
	be("dowon")
	ok("for one who had no part in it there is nothing", L.lay == "" and L.box().is_empty() and L.book().to.is_empty())
	be("seungjun")
	ok("and yours is yours", L.box().size() == 1)
	to(27)
	m.P.p = Vector2(0, 40)
	run(1.2)
	ok("one day only", L.lay == "")
	# ---- sooner than meant
	var keep: Dictionary = m.purse.mine().fold.duplicate(true)
	LetterPage.to_read(m, "")
	press("Early_2027")
	ok("it says what that means", "다시 배달되지는" in says() and L.unread() == 0)
	press("Early_2027")
	ok("now it is out", L.book().next["2027"].out and LetterPage.one.year == 2027)
	m.book.close()
	to(19, 2028, 6)
	ok("and does not come again", L.unread() == 0)
	m.purse.mine().fold = keep
	to(19, 2028, 4)
	ok("a year later, not yet at four", L.unread() == 0)
	to(19, 2028, 6)
	ok("but at six", L.unread() == 1 and L.box()[0].year == 2027)
	ok("and 차롱 knows", not L.here() or "그날 접은 데" in L.opening("charong")[1][0])
	to(3, 2029)
	ok("still there a year too late", L.unread() == 1)
	L.read("next-2027")
	ok("read once", L.unread() == 0 and L.box().size() == 2)
	Kst.pin = 0.
	print("asked ", asked, " problems ", bad)
	quit(1 if bad else 0)
