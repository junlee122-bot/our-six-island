extends SceneTree
## One day for everybody (kst.gd): five in the morning in Seoul, wherever the computer stands and whatever its clock says; the same number as the island's
## book (moshi-server/src/ledger.ts); months, leap years, the end of a year; and nothing that was given today is given again.
##   godot --headless --path godot --script check_day.gd      once more with TZ=America/New_York and TZ=Pacific/Auckland: the last line must be the same
var bad := 0
var asked := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
static func seoul(y: int, mo: int, d: int, h := 0, mi := 0, s := 0) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = mo, day = d, hour = h, minute = mi, second = s}) - 9. * 3600.
func said(d: Dictionary) -> String:
	return "%d-%d-%d" % [d.year, d.month, d.day]
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	for q in [[2027, 4, 15], [2027, 1, 1], [2028, 3, 1], [2027, 12, 31], [2100, 3, 1], [2027, 5, 1]]:
		Kst.pin = seoul(q[0], q[1], q[2], 4, 59, 59)
		var was := Kst.day()
		var n := Kst.number(q[0], q[1], q[2])
		ok("%s, a second before five: still yesterday, %s" % [q, said(Kst.date())], was == n - 1 and Purse.day() == n - 1)
		Kst.pin += 1.
		ok("%s at five: today, %s" % [q, said(Kst.date())], Kst.day() == n and said(Kst.date()) == "%d-%d-%d" % q)
		ok("and it began now", Kst.dawn(n) == Kst.pin)
		ok("as the island counts", Kst.day() == int(floor((Kst.pin * 1000. + 4. * 3600000.) / 86400000.)))
		Kst.pin = seoul(q[0], q[1], q[2], 23, 59, 59)
		ok("and it is at midnight still, and at one", Kst.day() == n and said(Kst.clock()) == "%d-%d-%d" % q and Kst.at(Kst.pin + 3601.) == n)
	for q in [[2027, 2, 28], [2028, 2, 29], [2100, 2, 28], [2000, 2, 29], [2027, 4, 30], [2027, 12, 31], [2027, 1, 31]]:
		ok("%s days" % [q], Kst.length(q[0], q[1]) == q[2])
	ok("2 August 2027 is a Monday", Kst.date(Kst.number(2027, 8, 2)).weekday == 0)
	ok("and the 7 February a Sunday", Kst.date(Kst.number(2027, 2, 7)).weekday == 6)
	Kst.pin = seoul(2027, 12, 31, 23, 59, 59)
	ok("a second before midnight both are the 31st", Kst.today() == Kst.day())
	Kst.pin += 1.
	ok("at midnight the date turns and the day does not", said(Kst.date(Kst.today())) == "2028-1-1" and said(Kst.date()) == "2027-12-31")
	# what stands on it
	Kst.pin = seoul(2027, 12, 1, 3)
	ok("the clothes and the hair of November until five", Purse.season() == "winter" and Salon.month() == 11)
	Kst.pin = seoul(2028, 1, 1, 2)
	ok("New Year's night belongs to the old year: %s" % CardTable.season(), said(Kst.date()) == "2027-12-31" and CardTable.season() == "2027-겨울")
	# a book from a computer whose clock was further on
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	Kst.pin = seoul(2027, 4, 14, 23)
	var d := Kst.at(Kst.pin)
	var r := Bond.fresh()
	r.merge({n = 20, met = d - 9, last = d + 1, day = d + 1, up = Bond.DAILY, hi = d + 1}, true)
	m.bond.all()["mongeul"] = r
	m.begin()
	ok("it already lived tomorrow: it goes on from there", Purse.day() == d + 1 and m.bond.add("mongeul", 3) == 0)
	Kst.pin += 86400.
	ok("and stays there until the day has come", Purse.day() == d + 1)
	Kst.pin += 86400.
	ok("and then a new one", Purse.day() == d + 2 and m.bond.add("mongeul", 3) == 3)
	Kst.lived = d + 40
	ok("a clock that was a month fast is not believed", Purse.day() == d + 2)
	Kst.lived = -1
	# the server's word goes over this computer's
	Kst.pin = -1.
	m.net.ahead = 9. * 86400. * 1000.
	ok("nine days fast, says the island", Kst.day() == Kst.at(Time.get_unix_time_from_system()) + 9)
	m.net.ahead = 0.
	# the sky goes round and turns no date
	var t := seoul(2027, 4, 14, 20)
	ok("three hours, three nights, one day", range(0, 180, 10).all(func(i): return Kst.at(t + i * 60.) == d) and range(3).all(func(i): return Net.sky(t + i * 3600. + 3000.)[0] == "night" and Net.sky(t + i * 3600.)[0] == "day"))
	Kst.pin = seoul(2027, 4, 15, 4, 59)
	m.news.live = {notice = null, events = [{id = "x", title = "모여요", place = "plaza", at = seoul(2027, 4, 15, 20, 50), until = seoul(2027, 4, 15, 21, 30)}]}
	ok("told in Seoul's hours: " + m.news.calendar(), m.news.calendar().begins_with("4월 15일 20시 50분"))
	print("the same everywhere: ", Kst.day(), " ", said(Kst.date()), " ", Kst.clock().hour, " ", Purse.season(), " ", m.news.calendar())
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
