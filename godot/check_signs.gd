extends SceneTree
## The books of a birthday: by the cake, from the calendar for a week, one for each friend, one line each; the one it is for keeps it. An island that knows of none shows none.
##   godot --headless --path godot --script check_signs.gd
var bad := 0
var asked := 0
var m
class Played extends Shared:
	var held := {}
	var far := false
	func state() -> Dictionary:
		return {plan = {}, rounds = {}, was = {}, books = held.duplicate(true)}
	func ask(id: String, _k: String, v: String, then := Callable()) -> void:
		if far:
			then.call("far")
		elif not held.has(id):
			hear(state())
			then.call("not today")
		else:
			if not held[id].has(main.me.who):
				held[id][main.me.who] = v
			hear(state())
			then.call("")
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
static func seoul(mo: int, d: int, h := 12, y := 2027) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = mo, day = d, hour = h, minute = 0, second = 0}) - 9. * 3600.
func run(s: float) -> void:
	for i in ceili(s / .05):
		m._process(.05)
func act() -> void:
	m.P.lock = 0.
	m.P.act = "idle"
	m.doing("act")
	run(3.)
func word() -> String:
	m.P.lock = 0.
	m.P.act = "idle"
	run(.1)
	var o: Array = m.nearest()
	return str(o[1]) if o else ""
func find(n: String) -> Button:
	return m.book.stage.find_child(n, true, false)
func texts() -> Array:
	return m.book.stage.find_children("*", "Label", true, false).map(func(l): return l.text)
func be(who: String) -> void:
	m.P.p = Vector2(0, 30)
	m.become(who)
	m.shared.hear(m.shared.state(), true)
	m.feast.seen = {}
	m.feast.out = false
	run(1.2)
	m.P.p = Feast.AT + Vector2(sin(Feast.FACE), cos(Feast.FACE)) * 1.15
	run(1.2)
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.G.wait = 1e6
	Kst.pin = seoul(8, 2)
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	var F := Played.new(m)
	for c in m.shared.came.get_connections():
		F.came.connect(c.callable)
	m.shared = F
	m.net.url = "ws://nowhere.invalid"
	m.net.state = "on"
	be("seungjun")
	act()
	act()
	ok("a server that knows of no books: candles and then cake: " + word(), word() == "케이크 한 조각 먹기" and m.feast.n.find_children("*", "Label3D", true, false).size() == 2)
	F.held = {"born-2027-dowon": {}, "born-2027-minseo": {}}
	be("yuchan")
	ok("first the candle: " + word(), word() == "도원의 초 켜기")
	act()
	act()
	ok("then the book: " + word(), word() == "도원의 방명록에 적기")
	act()
	ok("open", m.book.visible and m.book.mode == "signs" and "도원의 방명록" in texts() and find("Line5") != null and find("Line6") == null)
	m.book.close()
	run(.2)
	ok("closed again without a word: it does not stand between you and the next: " + word(), word() == "민서의 방명록에 적기")
	act()
	F.far = true
	find("Line2").pressed.emit()
	ok("the line is lost: nothing is said to be written", F.books["born-2027-minseo"].is_empty() and find("Line2") != null and "닿지 않았어요" in m.hud.toast.text and not m.purse.mine().get("deeds", {}).has("born-2027-minseo"))
	F.far = false
	find("Line2").pressed.emit()
	ok("written, in that one alone", F.books["born-2027-minseo"] == {yuchan = "2"} and F.books["born-2027-dowon"].is_empty() and find("Line2") == null and SignPage.LINES[2] in texts())
	m.book.close()
	ok("and then there is cake: " + word(), word() == "케이크 한 조각 먹기")
	var l: Array = Year.own(Kst.day(), m)
	ok("in your own notebook: %s" % [l], l.any(func(q): return q.t == "민서의 생일" and "초에 불을 켜고" in q.s and "방명록" in q.s) and l.any(func(q): return q.t == "도원의 생일" and not "방명록" in q.s))
	ok("not on the calendar of all", not Year.on(Kst.day(), m).any(func(q): return "방명록" in q.s))
	# ---- the one it is for
	be("minseo")
	ok("own candle first: " + word(), word() == "내 초 불기")
	act()
	act()
	ok("own book: " + word(), word() == "내 방명록 보기" or word() == "도원의 방명록에 적기")
	SignPage.open(m, "minseo", 2027)
	ok("what stands in it, and nothing to press", SignPage.LINES[2] in texts() and "유찬" in texts() and find("Line0") == null)
	m.book.close()
	m.hud.toast.text = ""
	F.held["born-2027-minseo"].hohyeon = "0"
	F.hear(F.state())
	ok("told at once: " + m.hud.toast.text, "호현" in m.hud.toast.text)
	F.held["born-2027-dowon"].hohyeon = "0"
	m.hud.toast.text = ""
	F.hear(F.state())
	ok("not of what is written to somebody else", m.hud.toast.text == "")
	# ---- somebody comes three days late: from the calendar
	Kst.pin = seoul(8, 5)
	be("chaerin")
	m.open_book("hall")
	YearPage._leaf(m.book, Kst.number(2027, 8, 2))
	m.book.draw_all()
	ok("both books hang on that day", find("Signs0") != null and find("Signs1") != null and find("Signs2") == null)
	find("Signs1").pressed.emit()
	ok("it opens", m.book.mode == "signs" and m.book.whose[0] == "minseo" and find("Line5") != null)
	find("Line5").pressed.emit()
	ok("late, and written", F.books["born-2027-minseo"].chaerin == "5")
	m.book.close()
	m.shared.hear(F.state(), true)
	# ---- after a week it is closed; whom it was for has it
	be("minseo")
	Kst.pin = seoul(8, 12)
	F.held = {}
	F.hear(F.state())
	ok("kept: %s" % [m.purse.mine().deeds["born-2027-minseo"]], SignPage.has(m, "born-2027-minseo") == {yuchan = "2", hohyeon = "0", chaerin = "5"})
	m.open_book("diary")
	YearPage._leaf(m.book, Kst.number(2027, 8, 2))
	m.book.draw_all()
	ok("one's own, and not the other's", find("Signs0") != null and find("Signs1") == null)
	find("Signs0").pressed.emit()
	ok("three lines to be read again", [2, 0, 5].all(func(k): return SignPage.LINES[k] in texts()))
	m.book.close()
	be("gangjae")
	SignPage.open(m, "minseo", 2027)
	ok("nobody else sees anything of it by then", not "유찬" in texts() and find("Line0") == null)
	m.book.close()
	# ---- all nine lines fit
	F.held = {"born-2027-gangjae": {}}
	for w in m.FRIENDS:
		if w != "gangjae":
			F.held["born-2027-gangjae"][w] = "0"
	F.hear(F.state(), true)
	SignPage.open(m, "gangjae", 2027)
	var last := 0.
	for c in m.book.stage.find_children("*", "Panel", true, false):
		last = maxf(last, c.position.y + c.size.y if c.size.y < 100. else 0.)
	ok("eight friends on one page: %s" % last, last > 0. and last < 740.)
	var font: Font = m.hud.ui
	for s in SignPage.LINES:
		ok("fits: " + s, font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x < 484. and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x < 560.)
	m.book.close()
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = 0.
	m.net.url = ""
	m.net.state = ""
	m.free()
	quit(1 if bad else 0)
