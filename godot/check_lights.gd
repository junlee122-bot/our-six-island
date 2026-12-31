extends SceneTree
## Ninety seconds of fireworks: who has which place, what may be done when, coming late, looking away, what is written down and what is said the day after.
##   godot --headless --path godot --script check_lights.gd
var bad := 0
var asked := 0
var m
class Played extends Shared:
	var held := {} # kind -> who -> what
	var far := false
	var known := true
	var start := 0.
	func state() -> Dictionary:
		var d := Kst.at(start)
		var r := {id = "lights-%d-1" % d, day = d, at = start * 1000., did = held.duplicate(true)}
		return {plan = {lights = [Kst.number(2027, 8, 10), Kst.number(2027, 8, 16)]}, rounds = {lights = [r]} if d == Kst.day() else {}, was = {lights = r} if d == Kst.day() - 1 else {}, books = {}} if known else {}
	func ask(_id: String, k: String, v: String, then := Callable()) -> void:
		var t := Kst.now() - start
		if far:
			then.call("far")
			return
		if not {send = t >= -600. and t < 20., wave = t >= 20. and t < 64., see = t >= 66. and t < 90.}[k]:
			then.call("not the hour")
			return
		if not held.has(k):
			held[k] = {}
		if k == "send" or not held[k].has(main.me.who):
			held[k][main.me.who] = v if v else "yes"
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
func at(t: float) -> void:
	Kst.pin = m.shared.start + t
	run(.1)
func alive() -> Array:
	return m.lights.pool.filter(func(p): return p.i >= 0).map(func(p): return p.i)
func be(who: String, p := Vector2(0, 40)) -> void:
	m.P.p = p
	m.become(who)
	m.lights.looked = ""
	m.shared.hear(m.shared.state(), true)
	run(1.2)
func deeds() -> Dictionary:
	return m.purse.mine().get("deeds", {})
func _go() -> void:
	# ---- shapes and the row
	var A := "0fr10mm21ff31c02"
	var B := "2hu12qp12uh21ea31mb32aa11zz0"
	ok("these are butterflies", Wing.fits(A) and Wing.fits(B))
	for v in ["coral", "ring", "star", A, B, "0001000100010001000100010001000z".left(12)]:
		var l := Lights.points(v)
		ok("%s: %d points, all within the picture" % [v, l.size()], l.size() >= 40 and l.size() <= 200 and l.all(func(q): return q[0].length() < 1.3))
	ok("a picture has light in it and none at its edge", Lights.picture("star").get_pixel(48, 48).r == 0. and Lights.picture("ring").get_pixel(48 + 36, 48).g > .1 and Lights.picture("coral").get_pixel(0, 48).r < .01)
	ok("names", Lights.named("ring") == "청록 고리" and Lights.named(A) == "나비")
	var F9 := ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]
	for n in [0, 1, 2, 4, 9]:
		var send := {}
		for i in n:
			send[F9[i]] = [A, "ring", "ring", B, "star"][i % 5]
		var q := {id = "lights-21042-1", day = 21042, at = 0., did = {send = send}}
		var r := Lights.rows(q)
		var up := r.filter(func(o): return o[0] < 44.)
		var back := r.filter(func(o): return o[0] > 44. and o[0] < 65.)
		var all := r.filter(func(o): return o[0] > 65.)
		ok("%d friends: each has one whole place, in the order they came" % n, range(n).all(func(i): return up[i][6] == F9[i] and up[i][1] == send[F9[i]] and up[i][3] > 6.7 and is_equal_approx(up[i][0], 21.6 + 2.4 * i)))
		ok("%d friends: nobody is named who sent nothing" % n, r.all(func(o): return o[6] == "" or send.has(o[6])) and (n > 0 or r.all(func(o): return o[6] == "")))
		ok("%d friends: the sea answers from the last to the first, smaller and quieter" % n, back.size() == up.size() and range(up.size()).all(func(i): return back[i][1] == up[-1 - i][1] and back[i][3] < up[-1 - i][3] and back[i][4] < 1. and back[i][2].y < 10.))
		ok("%d friends: all of it at 67.20, and nothing after" % n, all.size() == 3 and all.all(func(o): return is_equal_approx(o[0], 67.2)) and (send.is_empty() or all[2][1] in send.values()) and r.all(func(o): return o[0] < 67.21))
		ok("%d friends: never more at once than there is room for" % n, range(200, 760).all(func(k): return r.filter(func(o): return k / 10. - o[0] > -.75 and k / 10. - o[0] < 5.).size() <= Lights.POOL))
	# ---- the island
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.G.wait = 1e6
	m.G.p = Vector2(0, 60)
	Kst.pin = seoul(8, 12, 19)
	m.become("chaerin")
	m.begin()
	m.title.visible = false
	var F := Played.new(m)
	for c in m.shared.came.get_connections():
		F.came.connect(c.callable)
	m.shared = F
	F.start = seoul(8, 12, 20) + 3000.
	m.net.url = "ws://nowhere.invalid"
	m.net.state = "on"
	F.known = false
	be("chaerin")
	ok("an island that knows of none has no stand", m.lights.n == null and Year.on(Kst.day(), m).all(func(l): return l.t != "한 박자 늦는 바다"))
	F.known = true
	be("chaerin")
	ok("there it stands, and in the calendar for a week", m.lights.n != null and range(7).all(func(i): return Year.on(Kst.number(2027, 8, 10 + i), m).any(func(l): return l.t == "한 박자 늦는 바다")) and not Year.on(Kst.number(2027, 8, 17), m).any(func(l): return l.t == "한 박자 늦는 바다"))
	ok("not in the way of any road", Place.stand(Lights.SPOT) and Lights.STAND.distance_to(Vector2(29.6, 13.)) > 4.)
	ok("a clear sky for it, at noon as well", [12, 20, 21].all(func(h): return range(10, 17).all(func(d): return Net.sky(seoul(8, d, h) + 3000.) == ["night", "clear"])))
	# ---- hours before: a shape is tried, nothing is sent
	be("chaerin", Lights.STAND + Vector2(0, 1.3))
	ok("the stand: " + word(), word() == "하늘에 보낼 모양 고르기")
	act()
	ok("three shapes, no sending yet", m.book.visible and m.book.mode == "lights" and find("Shape2") != null and find("Shape3") == null and find("Send") == null and texts().any(func(t): return "오후 8시 50분" in t))
	# somebody who missed the spring folds now
	find("Fold").pressed.emit()
	ok("folding in summer", m.book.mode == "fold" and m.book.visible)
	FoldPage.petals = Wing.parse(A)
	m.book.draw_all()
	find("Fold").pressed.emit()
	ok("no line to hang it on now", find("Hang") == null and deeds()["wing-2027"].v == A)
	find("Done").pressed.emit()
	ok("and back, with the butterfly chosen", m.book.mode == "lights" and LightsPage.pick == A and find("Shape3") != null)
	m.book.close()
	at(-500.)
	run(1.)
	ok("said once that day", m.lights.told.get("day") == Kst.day())
	act()
	F.far = true
	find("Send").pressed.emit()
	ok("no answer from the island: not sent", not F.held.has("send") and not find("Send").disabled)
	F.far = false
	find("Send").pressed.emit()
	ok("sent", F.held.send == {chaerin = A} and find("Send").disabled and find("Send").text == "하늘에 보냈어요")
	find("Shape1").pressed.emit()
	find("Send").pressed.emit()
	ok("thought better of", F.held.send == {chaerin = "ring"})
	find("Shape3").pressed.emit()
	find("Send").pressed.emit()
	m.book.close()
	F.held.send.dowon = "star"
	F.hear(F.state())
	# ---- it begins
	at(-20.)
	m.P.p = Lights.SPOT
	var c0 := [m.c.yaw, m.c.pitch]
	run(1.2)
	ok("little lamps on the water, and nobody's head is turned", m.lights.stage != null and m.lights.lamps.any(func(l): return l.visible) and [m.c.yaw, m.c.pitch] == c0 and m.c.get("bay", 0.) < .001)
	ok("one may look: " + word(), word() == "바다 쪽 바라보기")
	m.doing("act")
	run(3.)
	ok("then it is turned, once", absf(m.c.pitch + .03) < .02 and m.lights.turn.is_empty() and m.c.bay > .9)
	at(19.9)
	ok("nothing up yet", alive() == [])
	m.P.p = Lights.STAND + Vector2(0, 1.3)
	run(.1)
	act()
	ok("at the last moment", find("Send") != null)
	Kst.pin = F.start + 20.
	m.book.draw_all()
	ok("twenty seconds: the row is fixed", find("Send") == null)
	m.book.close()
	m.P.p = Lights.SPOT
	at(20.5)
	ok("now the ripples: " + word(), word() == "물결에 색 보태기")
	at(21.)
	ok("the first spark climbs", alive() == [0] and not (m.lights.sea.material_override.get_shader_parameter("what")[0].x >= 0.))
	at(21.8)
	ok("it is open and the water has not got it yet", m.lights.pool[0].m.get_shader_parameter("age") > .1 and m.lights.sea.material_override.get_shader_parameter("what")[0].x < 0.)
	at(21.96)
	ok("a third of a second later it has", m.lights.sea.material_override.get_shader_parameter("what")[0].x >= 0. and m.lights.sea.material_override.get_shader_parameter("what")[0].x < .1)
	m.doing("act")
	run(.1)
	var bar: Control = m.lights.bar
	ok("four colours along the edge", bar != null and bar.find_child("Wave_violet", true, false) != null and not m.book.visible)
	bar.find_child("Wave_violet", true, false).pressed.emit()
	run(.1)
	ok("given", F.held.wave == {chaerin = "violet"} and m.lights.bar == null and word() != "물결에 색 보태기")
	ok("it falls in at once", m.lights.sea.material_override.get_shader_parameter("ring")[0].w >= 0.)
	# ---- the neighbours by the bay
	var by: Array = m.crowd.filter(func(p): return p.act == "idle")
	var one: Dictionary = by[0]
	var stood: Vector2 = one.p
	one.p = Lights.SPOT + Vector2(-2, 1)
	one.fig.root.position = Vector3(one.p.x, 0, one.p.y)
	var felt := []
	for i in 80:
		Kst.pin = F.start + 66.5 + i * .05
		m._process(.05)
		if one.fig.feel and not one.fig.feel in felt:
			felt.append(one.fig.feel)
	ok("%s looks at the bay and is moved by it: %s" % [one.who, felt], felt.size() > 0 and absf(angle_difference(one.fig.root.rotation.y, atan2(Lights.SKY[0].x - one.p.x, Lights.SKY[0].z - one.p.y))) < .3)
	ok("who is elsewhere goes on as before", m.crowd.all(func(p): return p.p.distance_to(Lights.SPOT) < 30. or not m.lights.gaze(p)))
	one.p = stood
	F.held.erase("see")
	m.purse.mine()["deeds"] = {}
	# ---- somebody comes in the middle of it
	at(47.3)
	var mine := alive()
	var ages: Array = m.lights.pool.filter(func(p): return p.i >= 0).map(func(p): return p.m.get_shader_parameter("age"))
	be("dowon", Lights.SPOT)
	m.lights.stage.queue_free()
	m.lights.stage = null
	m.lights.pool = []
	m.lights.plan_of = []
	at(47.3)
	ok("the same places at the same age for whoever comes late: %s %s" % [mine, alive()], alive() == mine and m.lights.pool.filter(func(p): return p.i >= 0).map(func(p): return p.m.get_shader_parameter("age")) == ages)
	# ---- other things go on
	m.go(Vector2(28.6, 19.))
	m.stop()
	m.P.act = "fish"
	run(.5)
	ok("a rod in hand stays in hand", m.P.act == "fish" and m.nearest() == m.sea.button())
	m.P.act = "idle"
	at(63.9)
	m.P.p = Lights.SPOT
	m.lights.looked = F.state().rounds.lights[0].id
	run(.1)
	ok("a colour still", word() == "물결에 색 보태기")
	m.doing("act")
	run(.1)
	ok("open", m.lights.bar != null)
	at(64.)
	ok("no more, and the colours are put away", m.lights.bar == null and word() != "물결에 색 보태기")
	at(66.)
	ok("nobody is written down before it", not F.held.has("see"))
	at(67.3)
	run(2.2)
	ok("dowon saw it: %s" % [deeds()], F.held.see == {dowon = "yes"} and deeds()["lights-%d-1" % Kst.day()] == {v = "star/", with = [], day = Kst.day()})
	ok("and has a paper with the star on it", deeds()["paper-2027"].v == "star" and deeds()["paper-2027"].with == ["violet"])
	# chaerin looks on from the hall's door; yuchan is indoors, seungjun far off in the hills
	be("yuchan", Vector2(-100, 30))
	m.go(m.shop.mats.hall)
	run(1.5)
	ok("not seen from a room", m.shop.inside() and not F.held.see.has("yuchan"))
	be("seungjun", Vector2(-100, 30))
	run(2.2)
	ok("not seen from the far meadow", not F.held.see.has("seungjun"))
	be("chaerin", Lights.SPOT + Vector2(-20, -8))
	run(2.2)
	ok("chaerin saw it, with dowon", F.held.see.has("chaerin") and deeds()["lights-%d-1" % Kst.day()] == {v = A + "/violet", with = ["dowon"], day = Kst.day()})
	ok("the paper has the butterfly", deeds()["paper-2027"].v == A)
	be("dowon", Lights.SPOT)
	ok("and dowon's page now says so too", deeds()["lights-%d-1" % Kst.day()].with == ["chaerin"])
	at(71.)
	ok("only ripples now", m.lights.row.all(func(o): return o[0] < 67.3) and m.lights.sea.material_override.get_shader_parameter("ring")[0].w > .9)
	at(130.)
	run(.2)
	await process_frame
	ok("and all of it is gone", m.lights.stage == null and m.c.get("bay", 0.) < 1.)
	# ---- the notes
	ok("in the notes: %s" % [Year.own(Kst.day(), m)], Year.own(Kst.day(), m).any(func(l): return l.t == "한 박자 늦는 바다" and "채린" in l.s and "꿀빛 별" in l.s))
	m.open_book("diary")
	m.book.day = Kst.day()
	m.book.draw_all()
	ok("a button for the paper", find("Paper") != null)
	if find("Paper"):
		find("Paper").pressed.emit()
	ok("the paper", m.book.mode == "paper" and "2027년의 물결 종이" in texts())
	m.book.close()
	# ---- two at the same moment: the answer to the first is older than the news of the second
	m.net.newer({turn = 5.}, "shared", true)
	ok("younger news is heard, and the older answer after it is not", m.net.newer({turn = 7.}, "shared") and not m.net.newer({turn = 6.}, "shared") and m.net.newer({turn = 7.}, "shared") and m.net.newer({turn = 1.}, "isle"))
	m.net.newer({}, "shared", true)
	ok("an island that does not count is believed", m.net.newer({}, "shared"))
	# ---- a quiet way to look, and a story of one's own
	Prefs.now.calm = true
	at(30.)
	ok("quietly: the same places", alive().size() > 0 and m.lights.pool.all(func(p): return p.i < 0 or p.m.get_shader_parameter("calm") == 1.))
	Prefs.now.calm = false
	m.story.apart = true
	Kst.pin = F.start + 30.2
	m.lights.step(.05)
	ok("not in the middle of a story of your own", not m.lights.stage.visible)
	m.story.apart = false
	at(30.4)
	ok("and where it is now when you come out", m.lights.stage.visible and alive().size() > 0)
	# ---- the day after
	Kst.pin = seoul(8, 13, 14)
	F.hear(F.state(), true)
	run(.2)
	ok("몽글 the day after: %s" % [m.lights.opening("mongeul")], m.lights.opening("mongeul").size() == 2 and m.lights.opening("mongeul")[1] == ["어제 네 별, 물에선 더 컸어."])
	be("chaerin")
	ok("to chaerin: %s" % [m.lights.opening("mongeul")], m.lights.opening("mongeul")[1] == ["어제 네 나비, 물에선 날개가 더 컸어."])
	be("seungjun")
	ok("to somebody who was not there: only the paper", not m.lights.opening("mongeul").any(func(l): return l[0].begins_with("어제 네")))
	ok("nothing written for them", deeds().keys().all(func(k): return not k.begins_with("lights-") and not k.begins_with("paper-")))
	m.stop()
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = 0.
	m.net.url = ""
	m.net.state = ""
	m.free()
	quit(1 if bad else 0)
