extends SceneTree
## Soup in the hall: a whole evening alone, one with friends who come and go, the bowl for whoever is late, the slate and the word of the day after, and what is written down.
## The server is played by a few lines here; the real one with real games is moshi-server/supper.mjs.
##   godot --headless --path godot --script check_hearth.gd
var bad := 0
var asked := 0
var m
var H: Hearth
class Played extends Shared:
	var far := false
	var deeds := {} # round -> {k: {who: v}}
	func _at(day_: int) -> float:
		return (day_ * 86400. - 4. * 3600.) + 15. * 3600. + 50. * 60.
	func state() -> Dictionary:
		var d := Kst.day()
		var a := Kst.number(2027, 1, 14)
		var o := {plan = {soup = [a, a + 3]}, rounds = {}, was = {}, books = {}}
		if d >= a and d <= a + 3:
			o.rounds.soup = [{id = "soup-%d-0" % d, day = d, at = _at(d) * 1000., did = deeds.get(d, {})}]
		if deeds.has(d - 1):
			o.was.soup = {id = "soup-%d-0" % (d - 1), day = d - 1, at = _at(d - 1) * 1000., did = deeds[d - 1]}
		return JSON.parse_string(JSON.stringify(o)) # as it comes over the line
	func put(who: String, k: String, v: String) -> void:
		var d := Kst.day()
		if not deeds.has(d):
			deeds[d] = {}
		if not deeds[d].has(k):
			deeds[d][k] = {}
		if not deeds[d][k].has(who):
			deeds[d][k][who] = v
	func ask(id: String, k: String, v: String, then := Callable()) -> void:
		if far:
			then.call("far")
			return
		var t := Kst.now() - _at(Kst.day())
		var why := ""
		if id != "soup-%d-0" % Kst.day():
			why = "not today"
		elif k == "add" and t >= 60. or k == "stir" and (t < 20. or t >= 62.) or k == "eat" and t < 60.:
			why = "not the hour"
		else:
			put(main.me.who, k, v if k == "add" else "yes" if k == "stir" else "warm" if t < 150. else "kept")
		hear(state())
		then.call(why)
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
static func seoul(d: int, h: int, mi := 0, s := 0.) -> float:
	return Time.get_unix_time_from_datetime_dict({year = 2027, month = 1, day = d, hour = h, minute = mi, second = 0}) - 9. * 3600. + s
func run(s: float) -> void:
	for i in ceili(s / .05):
		m._process(.05)
func act() -> void:
	m.doing("act")
	run(.1)
	var i := 0
	while not m.play.job.is_empty() and i < 200:
		run(.05)
		i += 1
	run(.2)
func said() -> String:
	return m.hud.toast.text
func to(p: Vector2) -> void:
	m.stop()
	m.P.p = Shop.base("hall") + p
	run(.1)
func word() -> String:
	var o: Array = m.nearest()
	return str(o[1]) if o else ""
func into(k: String) -> void:
	m.shop._move("")
	m.shop._move(k)
	m.go(m.shop.mats[k] if k else Vector2(0, 5))
	run(.2)
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.G.wait = 1e6
	Kst.pin = seoul(13, 12)
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.shop.watchman(true)
	H = m.hearth
	var F := Played.new(m)
	m.shared = F
	F.came.connect(H._came)
	# ---- every other day: the kettle, and nothing to press
	into("hall")
	ok("the kettle hangs there", H.kettle_there() and H.pot == null)
	to(Vector2(0, 1.4))
	ok("the fire is what it was: " + word(), word() == "화덕에 손 녹이기")
	F.hear(F.state(), true)
	run(.2)
	ok("the day before: still the kettle, but it is on the calendar", H.kettle_there() and Year.on(Kst.number(2027, 1, 14), m).any(func(q): return q.t == "화롯가 수프"))
	# ---- alone, from the morning to the night
	into("")
	m.net.url = "ws://nowhere.invalid"
	Kst.pin = seoul(14, 10)
	F.hear(F.state(), true)
	into("hall")
	ok("the pot hangs in its place", H.pot != null and not H.kettle_there())
	to(Hearth.BASKETS.carrot + Vector2(.5, 0))
	ok("off the line nothing is begun: " + word(), word() != "당근 한 조각 집기")
	m.net.state = "on"
	for k in Hearth.BASKETS:
		to(Hearth.BASKETS[k] + Vector2(-.5 * signf(Hearth.BASKETS[k].x), 0))
		ok("a basket: " + word(), word() == "%s 한 조각 집기" % Hearth.NAME[k])
		ok("one can stand there", Place.stand(m.P.p, .2))
	act()
	ok("a piece of it in the hand", H.hand == "radish" and m.P.fig.prop != null and H.bits.is_empty())
	to(Vector2(2.6, 1.2))
	ok("carried about", H.hand == "radish" and m.P.fig.prop != null)
	to(Vector2(0, 1.5))
	ok("to the pot: " + word(), word() == "냄비에 무 넣기")
	F.far = true
	act()
	ok("a line that does not answer: nothing swims in the pot, and it is said", H.bits.is_empty() and "닿지 않았어요" in said() and not m.purse.mine().has("deeds"))
	F.far = false
	to(Hearth.BASKETS.carrot + Vector2(.5, 0))
	act()
	to(Vector2(0, 1.5))
	act()
	ok("written, and it falls in", H.bits.has("dowon") and H.hand == "" and m.P.fig.prop == null)
	run(1.)
	ok("and swims", absf(H.bits.dowon.position.y - .752) < .01 and Vector2(H.bits.dowon.position.x - Hearth.FIRE.x, H.bits.dowon.position.z - Hearth.FIRE.y).length() < .27)
	to(Hearth.BASKETS.carrot + Vector2(.5, 0))
	ok("one piece each: " + word(), not "집기" in word())
	to(Vector2(0, 1.5))
	ok("before the hour the fire warms as ever: " + word(), word() == "화덕에 손 녹이기")
	m.toast("")
	Kst.pin = seoul(14, 20, 41)
	run(1.2)
	ok("ten minutes before: " + said(), "10분 뒤" in said() and "8시 50분" in said())
	m.toast("")
	run(2.4)
	ok("once", said() == "")
	Kst.pin = seoul(14, 20, 50, 10.)
	run(1.2)
	ok("not yet to be stirred: " + word(), not "저어" in word())
	Kst.pin = seoul(14, 20, 50, 25.)
	ok("then: " + word(), word() == "국자로 저어 보기")
	to(Vector2(1.03, 1.40))
	m.doing("x")
	m.doing("seat")
	run(.6)
	ok("from the cushion as well: %s %s" % [m.P.act, word()], m.P.act == "sit" and word() == "국자로 저어 보기")
	act()
	ok("up to the pot with the ladle, and written", m.P.p.distance_to(Shop.base("hall") + Hearth.FIRE) < 1.5 and Place.stand(m.P.p, .15) and F.did(F.now("soup"), "stir"))
	ok("nobody eats yet: " + word(), not "수프" in word())
	Kst.pin = seoul(14, 20, 51, 5.)
	m.toast("")
	run(1.2)
	ok("it is done: " + said(), "다 됐어요" in said())
	ok("a bowl: " + word(), word() == "수프 한 그릇 받기")
	F.far = true
	act()
	ok("no bowl before it is written", m.P.fig.cup == null and m.tea == 0)
	F.far = false
	act()
	ok("a bowl of one's own", m.P.fig.cup != null and m.tea == 4 and m.purse.mine().deeds.values() == [{v = "warm", with = []}])
	ok("a cushion beside it: " + word(), word() == "앉기")
	act()
	run(.6)
	ok("the bowl comes along: %s %s" % [m.P.act, word()], m.P.act == "sit" and m.P.fig.cup != null and word() == "한 모금 마시기")
	m.stop()
	run(.2)
	F.put("minseo", "eat", "warm")
	F.put("hohyeon", "eat", "kept")
	F.hear(F.state())
	ok("who sat there too is remembered, who came late is not made one of them", m.purse.mine().deeds.values()[0].with == ["minseo"])
	m.tea = 0
	run(.3)
	ok("one bowl each: " + word(), not "수프" in word())
	ok("in the notebook, not on the calendar of all", Year.on(Kst.day(), m, true).any(func(q): return q.s == "민서와 함께 먹었어요") and not Year.on(Kst.day(), m).any(func(q): return "민서" in q.s))
	# ---- the line stumbles, and comes back
	m.net.state = "wait"
	m.net.pause = 1e6
	run(.3)
	ok("the pot does not vanish with the line", H.pot != null)
	m.net.state = "on"
	F.hear(F.state(), true)
	run(.2)
	ok("nothing twice", F.deeds[Kst.day()].add.size() == 1 and H.bits.size() == 1)
	# ---- another friend puts something in while you look on
	m.toast("")
	Kst.pin = seoul(14, 12)
	F.put("chaerin", "add", "radish")
	F.hear(F.state())
	ok("it falls in before your eyes: " + said(), H.bits.has("chaerin") and said() == "채린이 무 한 조각을 넣었어요")
	# ---- the day after
	Kst.pin = seoul(15, 9)
	F.hear(F.state(), true)
	into("")
	into("hall")
	ok("the slate: %s" % [H.tells()], H.slate != null and H.tells()[-1] == "빈 그릇 3개" and "당근" in H.tells()[0] and "무" in H.tells()[0])
	to(Hearth.SLATE + Vector2(.45, .45))
	ok("is to be read: " + word(), word() == "어젯밤 냄비 보기")
	act()
	ok("a clean pot", H.bits.is_empty() and H.pot != null)
	m.bond.of("bongmison").met = Kst.day() - 9
	m.bond.of("bongmison").said["known"] = 1
	var o: Array = H.opening("bongmison")
	ok("봉미선 has read it: %s" % [o], o and "당근 넣은 사람" in o[1][0])
	m.become("chaerin")
	o = H.opening("bongmison")
	ok("whoever only helped: %s" % [o], o and "그릇은 없던데요" in o[1][0] and "오늘은" in o[1][0])
	m.become("yuchan")
	ok("to whoever was not there she says nothing of it", H.opening("bongmison").is_empty() and H.opening("jeong").is_empty())
	Kst.pin = seoul(16, 9)
	F.hear(F.state(), true)
	ok("two days after it is wiped", H.tells().is_empty())
	# ---- late in the evening
	Kst.pin = seoul(16, 23)
	F.hear(F.state(), true)
	into("")
	into("hall")
	to(Vector2(0, 1.5))
	ok("a bowl laid by: " + word(), word() == "남겨 둔 수프 먹기")
	act()
	ok("eaten alone, and that is what is written", m.purse.mine().deeds.values() == [{v = "kept", with = []}])
	ok("as many as there are friends, each in its own place", _nine())
	# ---- five in the morning strikes while you stand there with a carrot
	m.tea = 0
	m.become("minjae")
	Kst.pin = seoul(17, 4, 59)
	F.hear(F.state(), true)
	H.hand = ""
	into("")
	Kst.pin = seoul(17, 12)
	F.hear(F.state(), true)
	into("hall")
	to(Hearth.BASKETS.carrot + Vector2(.5, 0))
	act()
	ok("a carrot", H.hand == "carrot")
	Kst.pin = seoul(17, 21)
	to(Vector2(0, 1.5))
	act()
	ok("too late for it, and kindly said: " + said(), H.hand == "" and m.P.fig.prop == null and not H.bits.has("minjae") and "늦었어요" in said())
	into("")
	Kst.pin = seoul(18, 6)
	F.hear(F.state(), true)
	into("hall")
	ok("the kettle is back", H.kettle_there() and H.pot == null)
	# ---- the page
	m.become("dowon")
	var path := "user://check_hearth.json"
	m.purse.mine().feast = {"2027": {hohyeon = 1}}
	var was := JSON.stringify(m.purse.mine().deeds)
	ok("kept", m.purse.save(path))
	var p := Purse.new()
	ok("and read again, with the candles too", p.open(path) == "ok" and JSON.stringify(p.all.dowon.get("deeds")) == was and p.all.dowon.get("feast") == {"2027": {hohyeon = 1}} and not p.all.dowon.has("later"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	ok("spoilt lines are left out", Shared.clean({a = 1, b = {v = 1}, c = {v = "warm", with = ["dowon", 3]}}) == {c = {v = "warm", with = ["dowon"]}} and Shared.clean([]) == {})
	for q in [7, [], {rounds = 3, plan = [], was = "x", books = 1}, {rounds = {soup = [3, {id = "x"}]}, plan = {soup = ["a"]}, was = {soup = {}}, books = {b = 4}}]:
		F.hear(q)
		ok("nonsense from the line is nothing", F.now("soup").is_empty() and F.plan.is_empty() and F.was.is_empty() and F.books.is_empty())
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = 0.
	m.net.url = ""
	m.net.state = ""
	m.free()
	quit(1 if bad else 0)
func _nine() -> bool:
	var F: Shared = m.shared
	for w in m.FRIENDS:
		F.put(w, "add", "carrot" if hash(w) % 2 else "radish")
	F.hear(F.state())
	var l: Array = H.bits.values().map(func(n): return Vector2(n.position.x, n.position.z))
	for i in l.size():
		for j in i:
			if l[i].distance_to(l[j]) < .05:
				print("  too near ", i, " ", j, " ", l[i].distance_to(l[j]))
				return false
	return l.size() == 9 and l.all(func(q): return q.distance_to(Hearth.FIRE) < .27)
