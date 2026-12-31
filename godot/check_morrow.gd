extends SceneTree
## The day after: what is left standing for everybody, what you see in it, and the neighbour who remembers you, and only you who were there.
##   godot --headless --path godot --script check_morrow.gd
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
static func seoul(mo: int, d: int, h := 12, y := 2027) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = mo, day = d, hour = h, minute = 0, second = 0}) - 9. * 3600.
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
func to(mo: int, d: int, h := 12) -> void:
	at(Vector2(0, 40))
	Kst.pin = seoul(mo, d, h)
	run(2.4)
func knows(w: String) -> void:
	m.bond.all().erase(w)
	var r: Dictionary = m.bond.of(w)
	r.n = 10
	r.met = Purse.day() - 40
	r.last = Purse.day() - 1
func _go() -> void:
	Kst.pin = seoul(4, 1)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.set_process(false)
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	m.G.wait = 1e6
	var W: Morrow = m.morrow
	# ---- the table
	to(8, 1)
	ok("nothing on a day like any other", W.left.is_empty())
	to(8, 2)
	ok("nor on the day itself: the cake", W.left.is_empty() and m.feast.n != null)
	m.feast._note("dowon")
	Kst.pin = seoul(8, 3)
	at(Feast.AT + Vector2(3, 0))
	run(3.)
	ok("nothing is changed while you stand there", m.feast.n != null and W.left.is_empty())
	at(Vector2(0, 40))
	run(3.)
	ok("then the cake is gone and the table still there", m.feast.n == null and W.left.has("cake") and W.left.cake.get_child_count() == 4 and Place.solid(Feast.AT, .3))
	at(Feast.AT + Vector2(sin(Feast.FACE), cos(Feast.FACE)) * 1.15)
	run(.3)
	ok("it can be looked at: %s" % [m.nearest()], m.nearest() and m.nearest()[1] == "치우다 만 탁자 보기")
	press()
	ok("my candle: " + W._seen("cake"), W._seen("cake").begins_with("내가 불을 켠"))
	knows("frieren")
	var o: Dictionary = m.bond.opening("frieren")
	ok("프리렌 saw it: %s" % [o.l], o.key.begins_with("morrow") and "도원" in o.l[0])
	m.bond.of("frieren").said[o.key] = Purse.day()
	ok("once", not m.bond.opening("frieren").key.begins_with("morrow"))
	m.become("yuchan")
	knows("frieren")
	ok("somebody who was not there hears nothing", W.opening("frieren").is_empty() and W._seen("cake").begins_with("부스러기"))
	m.become("minseo")
	ok("whose day it was, but who did not come: nothing either", W.opening("frieren").is_empty())
	m.become("seungjun")
	to(8, 4)
	ok("a day later it is all cleared away", W.left.is_empty() and not Place.solid(Feast.AT, .3))
	# ---- the bay
	to(8, 17)
	ok("no pail where the server knows of no lights", not W.left.has("pail"))
	m.shared.hear({plan = {lights = [Kst.number(2028, 8, 10), Kst.number(2028, 8, 16)]}, rounds = {}, books = {}, was = {}}, true)
	at(Vector2(0, 40))
	run(3.)
	ok("a pail on the seventeenth", W.left.has("pail"))
	var b := Vector2.ZERO
	for i in 24:
		var q := Morrow.PAIL + Vector2.from_angle(i * TAU / 24.) * .9
		if not Place.solid(q, .3) and b == Vector2.ZERO:
			b = q
	at(b)
	run(.3)
	ok("it can be looked into: %s" % [m.nearest()], b != Vector2.ZERO and m.nearest() and m.nearest()[1] == "물통 들여다보기")
	press()
	ok("not as if you had been there", W._seen("pail").begins_with("타고"))
	knows("gabung")
	ok("nor from 가붕", W.opening("gabung").is_empty())
	m.purse.mine().get_or_add("deeds", {})["lights-%d-1" % (Kst.day() - 1)] = {v = "star/coral", with = [], day = Kst.day() - 1}
	ok("but if you were", W._seen("pail").begins_with("어젯밤") and W.opening("gabung").size() == 2)
	to(8, 18)
	ok("gone the day after", W.left.is_empty() and W.opening("gabung").is_empty())
	# ---- each of the others, with a mark of yesterday, of the day before, with none
	for q in [["danchu", 4, func(d): return ["wing-2027", d]], ["bongmison", 10, func(d): return ["name-2027-seungjun", d]]]:
		to(q[1], 12)
		for ago in [0, 1, 2, -1]:
			knows(q[0])
			var e: Array = q[2].call(Kst.day() - ago)
			m.purse.mine().get_or_add("deeds", {}).erase(e[0])
			if ago >= 0:
				m.purse.mine().deeds[e[0]] = {v = "", with = [], day = e[1]}
			ok("%s, %d days ago" % [q[0], ago], W.opening(q[0]).is_empty() == (ago != 1))
	to(12, 22)
	knows("jjajang")
	m.letters._put(["to", "2027"], {gwen = {day = Kst.day() - 1, v = "s0", s = "비밀"}})
	ok("신짜장 carried it, and says nothing of what was in it", W.opening("jjajang").size() == 2 and not "비밀" in str(W.opening("jjajang")) and not "그웬" in str(W.opening("jjajang")))
	m.letters.book().to["2027"].gwen.day = Kst.day() - 2
	ok("not two days later", W.opening("jjajang").is_empty())
	to(1, 10)
	for part in ["bowl", "none"]:
		knows("hyungman")
		m.shared.was = {soup = {id = "x", day = Kst.day() - 1, at = 0., did = {add = {}, eat = {seungjun = "warm"} if part == "bowl" else {gangjae = "warm"}}}}
		m.shared.was[Hearth.KIND] = m.shared.was.soup
		ok("형만 and the soup, %s (%s)" % [part, Shared.part(m.shared.was.soup, "seungjun")], W.opening("hyungman").is_empty() == not (Shared.part(m.shared.was.soup, "seungjun") in ["warm", "kept"]))
	# ---- the day you met
	ok("the first day", load("res://folk.gd").since(Purse.day()) == "오늘 처음 만났어요" and load("res://folk.gd").since(Kst.number(2027, 4, 1)) == "처음 만난 날  2027년 4월 1일")
	print("asked ", asked, ", problems ", bad)
	quit(1 if bad else 0)
