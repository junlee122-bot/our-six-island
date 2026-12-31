extends SceneTree
## The calendar in the hall and the notebook: the friends' birthdays (only the six that were told), the moon's feasts, what is everybody's and what is only yours,
## every day of six years drawn or counted, and the same answer in both.
##   godot --headless --path godot --script check_year.gd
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
static func seoul(y: int, mo: int, d: int, h := 12, mi := 0) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = mo, day = d, hour = h, minute = mi, second = 0}) - 9. * 3600.
func titles(y: int, mo: int, d: int, mine := false) -> String:
	return " / ".join(Year.on(Kst.number(y, mo, d), m, mine).map(func(q): return q.t))
func words(n: Node) -> String:
	var s := ""
	for c in n.get_children():
		if (c is Label or c is Button) and not c.is_queued_for_deletion():
			s += c.text + "\n"
		s += words(c)
	return s
func press(n: String) -> bool:
	var b: Button = m.book.stage.find_child(n, true, false)
	if b:
		b.pressed.emit()
	return b != null
func by_text(t: String) -> bool:
	for b in m.book.stage.find_children("*", "Button", true, false):
		if b.text == t and not b.is_queued_for_deletion():
			b.pressed.emit()
			return true
	return false
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	Kst.pin = seoul(2027, 8, 2, 20, 47)
	m.become("seungjun")
	m.begin()
	# ---- whose day it is
	var got := {}
	for d in range(Kst.number(2027, 1, 1), Kst.number(2028, 1, 1)):
		var b := Year.born(d)
		if b:
			var o := Kst.date(d)
			got["%d/%d" % [o.month, o.day]] = b
	ok("six friends on five days: %s" % got, got.size() == 5 and got["1/22"] == ["seungjun"] and got["7/10"] == ["hohyeon"] and got["8/2"] == ["dowon", "minseo"] and got["10/6"] == ["gangjae"] and got["11/12"] == ["minjae"])
	ok("nothing is guessed of the other three", ["jaemin", "yuchan", "chaerin"].all(func(w): return not Year.FRIENDS.has(w)) and m.FRIENDS.size() == 9)
	ok("two on one day are one line: " + titles(2027, 8, 2), titles(2027, 8, 2) == "도원 · 민서, 함께 맞는 생일")
	ok("still theirs until five in the morning", Year.born(Kst.at(seoul(2027, 8, 3, 4, 59))).size() == 2 and Year.born(Kst.at(seoul(2027, 8, 3, 5))).is_empty() and Year.born(Kst.at(seoul(2027, 8, 2, 4, 59))).is_empty())
	# ---- the moon
	ok("New Year by the moon in 2027 and 2028", titles(2027, 2, 7) == "설날" and titles(2028, 1, 27) == "설날" and titles(2027, 2, 6) == "")
	ok("the harvest moon", titles(2027, 9, 15) == "추석" and titles(2030, 9, 12) == "추석")
	ok("a year without a table says nothing", Year.MOON.keys().max() == 2032 and range(Kst.number(2033, 1, 1), Kst.number(2034, 1, 1)).all(func(d): return Year.on(d, m).all(func(q): return q.k == "cake")))
	for y in Year.MOON: # the full moon a fortnight after the new year, and the harvest in September or the first days of October
		var q: Array = Year.MOON[y]
		ok("%d hangs together" % y, Kst.number(y, q[1][0], q[1][1]) - Kst.number(y, q[0][0], q[0][1]) == 14 and q[3][0] in [9, 10] and Kst.number(y, q[3][0], q[3][1]) - Kst.number(y, q[2][0], q[2][1]) in [97, 98, 99, 127, 128]) # the longer: a fifth month that came twice
	# ---- what is done together: only what this island's server says it can hold (shared.gd)
	ok("none is promised that cannot be had", range(Kst.number(2027, 1, 1), Kst.number(2028, 1, 1)).all(func(d): return Year.on(d, m).all(func(q): return q.k != "flag")))
	m.shared.hear({plan = {soup = [Kst.number(2027, 1, 14), Kst.number(2027, 1, 17)], regatta = [Kst.number(2027, 1, 14), Kst.number(2027, 1, 14)]}})
	ok("four evenings of soup, and nothing this game has never heard of", titles(2027, 1, 13) == "" and titles(2027, 1, 14) == "화롯가 수프" and titles(2027, 1, 17) == "화롯가 수프" and titles(2027, 1, 18) == "")
	m.shared.hear(null)
	ok("another server, and it is gone again", titles(2027, 1, 14) == "")
	# ---- what the owner announces
	m.news.hear({events = [{id = "e", kind = "gather", title = "별 보러 모여요", place = "plaza", at = seoul(2027, 8, 6, 20, 50) * 1000., until = seoul(2027, 8, 6, 21, 30) * 1000.}]})
	ok("a gathering stands on its day: " + titles(2027, 8, 6), titles(2027, 8, 6) == "별 보러 모여요" and Year.on(Kst.number(2027, 8, 6), m)[0].s == "오후 8시 50분, 광장에서 모여요.")
	# ---- only yours
	var now := Kst.day()
	for w in m.bond.all():
		m.bond.all()[w].met = -1
	m.bond.of("mongeul").met = now - 99
	m.bond.of("charong").met = now
	m.bond.of("lux").met = now - 365
	m.purse.mine().crops = [["carrot", 0., 0., now - 1, false], ["carrot", 1., 0., now - 1, false], ["pumpkin", 2., 0., now, false]]
	ok("in the notebook: " + titles(2027, 8, 2, true), titles(2027, 8, 2, true) == "도원 · 민서, 함께 맞는 생일 / 처음 만난 날 / 만난 지 백 일 / 처음 만났던 날")
	ok("and not on the wall", titles(2027, 8, 2) == "도원 · 민서, 함께 맞는 생일")
	ok("carrots the day after tomorrow", Year.on(now + 2, m, true).any(func(q): return q.k == "sprout" and q.s == "당근 2포기") and not Year.on(now + 2, m).any(func(q): return q.k == "sprout"))
	ok("just when they are ripe", m.play.ripe(["carrot", 0., 0., now - 3, false]) and Year.on(now, m, true).all(func(q): return q.k != "sprout"))
	ok("nobody who was not met yet", range(now + 1, now + 60).all(func(d): return Year.on(d, m, true).all(func(q): return q.k != "heart" or q.t != "처음 만난 날")))
	# ---- who moved in
	m.ledger.way = "few"
	m.ledger.live = {gabung = ["lighthouse", now - 9], nasera = ["ward", now - 9], naru = ["nh3", now - 2]}
	ok("Naru came the day before yesterday", titles(2027, 7, 31) == "나루 이사 온 날")
	ok("and those of the first day did not move in", titles(2027, 7, 24) == "")
	m.ledger.way = "all"
	m.ledger.live = {}
	# ---- the pages
	m.open_book("diary")
	var s := words(m.book.stage)
	ok("the notebook opens on today", m.book.visible and "8월 2일 월요일" in s and "함께 맞는 생일" in s and "만난 지 백 일" in s and "오늘" in s)
	ok("with its tabs", "편지\n" in s and "수첩\n" in s)
	ok("the hour in Seoul: " + Year.now(m), "한국 시각 오후 8시 47분" in s and not "섬은" in s)
	ok("thirty-one days", m.book.stage.find_child("Day31", true, false) != null and m.book.stage.find_child("Day32", true, false) == null)
	press("Day12")
	s = words(m.book.stage)
	ok("another day", "8월 12일 목요일" in s and "10일 뒤" in s and "적힌 일이 없어요" in s)
	press("Next")
	s = words(m.book.stage)
	ok("and what comes next: " + s.get_slice("\n", 0), "9월 15일 수요일" in s and "추석" in s)
	for i in 20:
		by_text("›")
	ok("on over two new years", Kst.date(m.book.leaf).year == 2029 and Kst.date(m.book.leaf).month == 5 and m.book.day == m.book.leaf)
	for i in 80:
		by_text("›")
	ok("not for ever", m.book.leaf - now <= 800)
	for i in 120:
		by_text("‹")
	ok("nor back for ever", now - m.book.leaf <= 800)
	m.book.close()
	m.open_book("diary")
	ok("and it opens on today again", m.book.day == now)
	m.book.close()
	m.open_book("hall")
	s = words(m.book.stage)
	ok("on the wall there is nothing of yours", "함께 맞는 생일" in s and not "만난" in s and not "편지\n" in s)
	m.book.close()
	Kst.pin = seoul(2027, 2, 28, 4, 30)
	m.open_book("diary")
	s = words(m.book.stage)
	ok("after midnight the date is the new one, and the island's day still the old", "2월 28일 일요일" in s and "오늘" in s and "섬은 아직 27일이에요" in s and "오전 4시 30분" in s)
	m.book.close()
	Kst.pin = seoul(2027, 2, 28, 5)
	m.open_book("diary")
	ok("at five they are one again", "2월 28일 일요일" in words(m.book.stage) and not "아직 27일" in words(m.book.stage))
	m.book.close()
	# ---- somebody whose day is not known
	m.become("yuchan")
	m.open_book("diary")
	ok("it says so, and asks for nothing", "유찬의 생일은 아직 비어 있어요" in words(m.book.stage))
	m.book.close()
	# ---- the sky, where it is shared
	m.net.url = "x"
	m.net.state = "on"
	for q in [[0, "낮", "노을까지 33분"], [32, "낮", "노을까지 1분"], [33, "노을", "밤까지 11분"], [50, "밤", "아침까지 10분"]]:
		Kst.pin = seoul(2027, 8, 2, 20, q[0]) + .5
		var w := Year.now(m)
		ok("%s" % w, "섬은 " + q[1] in w and (q[2] in w or q[0] == 32 and "까지" in w))
	m.net.url = ""
	m.net.state = "off"
	# ---- in the hall
	Kst.pin = seoul(2027, 8, 2, 20, 47)
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
