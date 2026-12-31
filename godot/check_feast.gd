extends SceneTree
## Birthdays on the plaza: the five days of six friends, one cake with two names, a candle for each, what is written down and for whom,
## five in the morning, the seed shop on the tenth of July and the iguana's hat.
##   godot --headless --path godot --script check_feast.gd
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
static func seoul(y: int, mo: int, d: int, h := 12, mi := 0, s := 0) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = mo, day = d, hour = h, minute = mi, second = s}) - 9. * 3600.
func run(s: float) -> void:
	for i in ceili(s / .05):
		m._process(.05)
func at(p: Vector2) -> void:
	m.P.p = p
	m.P.act = "idle"
	m.P.lock = 0.
	m.P.goal = null
func press() -> void:
	m.doing(m.nearest()[0])
	for i in 160:
		m._process(.05)
		if m.play.job.is_empty() and i > 10:
			break
	run(.2)
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	var F: Feast = m.feast
	var far := Vector2(0, 30)
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	m.G.wait = 1e6
	Kst.pin = seoul(2027, 8, 1)
	at(far)
	run(2.)
	ok("nothing on a day like any other", F.n == null and F.who.is_empty() and Place._ok(Feast.AT + Vector2(1.5, 0), Feast.AT, Place.walk_y(Feast.AT.x, Feast.AT.y), .3))
	Kst.pin = seoul(2027, 8, 2, 4, 59, 58)
	run(1.2)
	ok("two seconds before five it is not there yet", F.n == null)
	Kst.pin = seoul(2027, 8, 2, 5)
	run(1.5)
	ok("at five one cake stands on the plaza", F.n != null and F.up == ["dowon", "minseo"])
	ok("with two names and two candles", F.flames.size() == 2 and F.n.find_children("*", "Label3D", true, false).map(func(l): return l.text) == ["도원", "민서"])
	ok("and they are dark", not F.lit("dowon") and not F.lit("minseo"))
	ok("nobody walks through the table", Place.solid(Feast.AT, .3))
	var b := Feast.AT + Vector2(sin(Feast.FACE), cos(Feast.FACE)) * 1.15
	ok("there is room to stand before it", not Place.solid(b, .3))
	at(b)
	run(.3)
	ok("a candle is lit for one of them: %s" % [m.nearest()], m.nearest() == ["feast", "도원의 초 켜기"])
	press()
	ok("that one burns and the other does not", F.lit("dowon") and not F.lit("minseo") and F.flames.dowon.visible and not F.flames.minseo.visible)
	ok("written down for that one alone", F.book().has("dowon") and not F.book().has("minseo"))
	ok("the notebook remembers it, the hall does not", Year.own(Kst.day(), m).any(func(q): return q.t == "도원의 생일" and "불을 켜" in q.s) and not Year.on(Kst.day(), m).any(func(q): return "불을 켜" in q.s))
	m.P.lock = 0.
	m.P.act = "idle"
	ok("then the other's: %s" % [m.nearest()], m.nearest() == ["feast", "민서의 초 켜기"])
	press()
	ok("both burn", F.lit("dowon") and F.lit("minseo"))
	m.P.lock = 0.
	m.P.act = "idle"
	ok("and then a slice", m.nearest() == ["feast", "케이크 한 조각 먹기"])
	m.doing("feast")
	run(.5)
	ok("it is a slice of cake", m.P.act == "eat" and m.P.fig.food == "cakeslice" and is_instance_valid(m.P.fig.dish))
	# ---- the turn of the day, while you stand there
	Kst.pin = seoul(2027, 8, 3, 4, 59, 59)
	run(1.5)
	ok("it is still there a second before five", F.n != null)
	Kst.pin = seoul(2027, 8, 3, 5)
	run(1.5)
	ok("at five it does not vanish before your eyes", F.n != null)
	at(b)
	m.doing("feast")
	run(1.)
	at(far)
	run(1.5)
	ok("the cake is gone when you look away, and only the cleared table is left (morrow.gd)", F.n == null and m.morrow.left.has("cake") and Place.solid(Feast.AT, .3))
	Kst.pin = seoul(2028, 8, 2)
	run(1.5)
	ok("the year after the candles are dark again", F.n != null and not F.lit("dowon") and m.purse.mine().feast.has("2027"))
	at(b)
	Kst.pin = seoul(2028, 8, 3, 4, 59, 59)
	m.doing("feast")
	Kst.pin += 1.5
	run(4.5)
	ok("a match struck a second before five still lights it", F.book().has("dowon"))
	m.P.lock = 0.
	m.P.act = "idle"
	ok("but none is struck after five: %s" % [m.nearest()], m.nearest() == ["feast", "케이크 한 조각 먹기"] and not F.book().has("minseo"))
	# ---- your own
	at(far)
	m.become("dowon")
	m.begin()
	m.title.visible = false
	Kst.pin = seoul(2027, 8, 2, 9)
	run(2.)
	ok("your own candle burns for you", F.lit("dowon") and not F.lit("minseo"))
	at(b)
	ok("you blow it out: %s" % [m.nearest()], m.nearest() == ["feast", "내 초 불기"])
	press()
	ok("out", not F.lit("dowon") and not F.book().has("dowon"))
	m.P.lock = 0.
	m.P.act = "idle"
	ok("nobody signs for themselves", m.nearest() == ["feast", "민서의 초 켜기"])
	# ---- the others, and the three of whom nobody told us
	at(far)
	for q in [[1, 22, ["seungjun"]], [7, 10, ["hohyeon"]], [10, 6, ["gangjae"]], [11, 12, ["minjae"]]]:
		Kst.pin = seoul(2027, q[0], q[1])
		run(1.5)
		ok("%d월 %d일: %s" % [q[0], q[1], F.up], F.up == q[2] and F.n != null)
	ok("he wears a hat on 민재's day", "minjae" in Feast.who)
	var y := Yodongi.new()
	m.add_child(y)
	y.step(.05, 0.)
	ok("a real one", y.hat != null and y.hat.position.length() < 3.)
	var top: Vector3 = y.hat.global_transform * Vector3(0, .2, 0)
	ok("on top of his head: %s %s" % [y.hat.global_position, top], top.y > y.hat.global_position.y + .2 and y.hat.global_position.z > .3)
	var n := 0
	for d in range(Kst.number(2027, 1, 1), Kst.number(2028, 1, 1)):
		n += Year.born(d).size()
	ok("six birthdays in the year", n == 6)
	# ---- the tenth of July
	Kst.pin = seoul(2027, 7, 10)
	at(far)
	run(3.)
	ok("he has his hat off again", y.hat == null or not "minjae" in Feast.who)
	ok("나세라 is in her own room", Nests.where(m, "nasera") == "ward")
	ok("the board stands by the door", F.board != null and F.board.find_children("*", "Label3D", true, false)[0].text == "개인 기록")
	ok("and is in nobody's way", m.shop.doors.filter(func(d): return d.id == "seed")[0].p.distance_to(Feast.SEED) > .9)
	at(Feast.SEED + Vector2(0, 1.))
	ok("it can be read: %s" % [m.nearest()], m.nearest() == ["feast", "안내판 읽기"])
	press()
	ok("the shop is open", m.shop.open_now("seed"))
	for q in Year.on(Kst.day(), m):
		ok("the calendar does not mention her", not "나세라" in q.t + q.s)
	Kst.pin = seoul(2027, 7, 11)
	at(far)
	run(3.)
	ok("the day after all is as ever", F.board == null and Nests.where(m, "nasera") == "seed")
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = 0.
	m.free()
	quit(1 if bad else 0)
