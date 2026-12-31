extends SceneTree
## A butterfly folded out of petals in April: laying, taking back, turning, folding, a friend's half, the line, the calendar, the day after, and an island that has no line.
##   godot --headless --path godot --script check_spring.gd
var bad := 0
var asked := 0
var m
class Played extends Shared:
	var held := {}
	var far := false
	func state() -> Dictionary:
		return {plan = {wing = [Kst.number(2027, 4, 8), Kst.number(2027, 4, 14)]} if held else {}, rounds = {}, was = {}, books = held.duplicate(true)}
	func ask(id: String, _k: String, v: String, then := Callable()) -> void:
		if far:
			then.call("far")
		elif not held.has(id):
			hear(state())
			then.call("not today")
		else:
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
	m.P.p = Vector2(0, 40)
	m.become(who)
	m.shared.hear(m.shared.state(), true)
	run(1.2)
	m.P.p = Spring.AT + Vector2(0, 1.)
	run(1.2)
func cloth() -> Control:
	return m.book.stage.find_child("Cloth", true, false)
func lay(x: float, y: float) -> void: # by its place on the half
	var c := cloth()
	c.press(Vector2(-(x * .86 + .07), -y * .86) * c.unit() + c.size / 2.)
func deed() -> Dictionary:
	return m.purse.mine().get("deeds", {}).get("wing-2027", {})
func _go() -> void:
	# ---- how it is written
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var good := true
	for n in 400:
		var l := []
		for i in rng.randi_range(3, 8):
			l.append({k = rng.randi() % 4, p = Vector2(rng.randf(), rng.randf_range(-1., 1.)), t = rng.randi() % 8})
		var v := Wing.write(l)
		var b := Wing.parse(v)
		good = good and Wing.fits(v) and Wing.write(b) == v and b.size() == l.size() and range(l.size()).all(func(i): return b[i].k == l[i].k and b[i].t == l[i].t and b[i].p.distance_to(l[i].p) < .05)
	ok("four hundred butterflies written and read", good)
	for v in ["", "0ab1", "0ab10ab1", "4ab10ab10ab1", "0ab80ab10ab1", "0Ab10ab10ab1", "0ab10ab10ab", "0ab1".repeat(9), 3, null, "0가b10ab10ab1"]:
		ok("not a butterfly: %s" % [v], not Wing.fits(v))
	for k in 4:
		ok("the edge of %s can be filled" % Wing.KINDS[k], Geometry2D.triangulate_polygon(Wing.edge(k)).size() >= 60)
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.G.wait = 1e6
	Kst.pin = seoul(4, 9)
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
	ok("an island without a line has nothing there: " + word(), m.spring.n == null and not "꽃잎" in word() and not Year.on(Kst.day(), m).any(func(l): return "손수건" in l.t))
	F.held = {"wing-2027": {}}
	be("seungjun")
	ok("there it is: " + word(), m.spring.n != null and word() == "꽃잎 접기")
	ok("in the calendar for a week", range(7).all(func(i): return Year.on(Kst.number(2027, 4, 8 + i), m).any(func(l): return l.t == "손수건 나비")) and not Year.on(Kst.number(2027, 4, 15), m).any(func(l): return l.t == "손수건 나비"))
	ok("said once", m.purse.mine().feast["2027"].has("wing_"))
	act()
	ok("the cloth is open", m.book.visible and m.book.mode == "fold" and cloth() != null and find("Fold").disabled)
	# ---- laying them
	lay(.4, .5)
	lay(.7, .3)
	ok("two are not enough", FoldPage.petals.size() == 2 and find("Fold").disabled and find("Fold").text == "꽃잎 1장 더")
	cloth().press(cloth().size * Vector2(.75, .5))
	cloth().press(Vector2(3, 3))
	ok("not on the other half, nor beside it", FoldPage.petals.size() == 2)
	find("Petal2").pressed.emit()
	find("Turn").pressed.emit()
	lay(.5, -.4)
	ok("three: another kind, turned", FoldPage.petals.size() == 3 and FoldPage.petals[2].k == 2 and FoldPage.petals[2].t == 2 and not find("Fold").disabled)
	lay(.5, -.4)
	ok("pressed again it is taken back", FoldPage.petals.size() == 2)
	for i in 9:
		lay(.1 + .3 * (i % 3), -.9 + .5 * (i / 3))
	ok("eight at the most: %d" % FoldPage.petals.size(), FoldPage.petals.size() == 8)
	find("Clear").pressed.emit()
	ok("all away", FoldPage.petals.is_empty() and find("Clear").disabled)
	find("Petal0").pressed.emit()
	for q in [[.4, .5], [.7, .3], [.45, -.4], [.6, -.6]]:
		lay(q[0], q[1])
	find("Fold").pressed.emit()
	var A := FoldPage.folded
	ok("folded and written down: %s" % A, Wing.fits(A) and deed() == {v = A, with = [], day = Kst.day()} and "나비 한 마리" in texts())
	cloth().t = 3.
	cloth().press(cloth().size * Vector2(.3, .5))
	ok("what is folded stays", FoldPage.folded == A and FoldPage.petals.size() == 4)
	# ---- the line
	F.far = true
	find("Hang").pressed.emit()
	ok("no answer from the island: said, and it can be pressed again", F.held["wing-2027"].is_empty() and not find("Hang").disabled)
	F.far = false
	find("Hang").pressed.emit()
	ok("on the line", F.held["wing-2027"] == {seungjun = A} and find("Hang").disabled and find("Hang").text == "빨랫줄에 걸려 있어요")
	find("Done").pressed.emit()
	run(1.5)
	ok("it hangs there, and one flies", m.spring.cloths.keys() == ["seungjun"] and m.spring.fly != null and not m.book.visible)
	for i in 300:
		if m.spring.fly:
			m.spring.fly._process(.05)
	run(.2)
	await process_frame
	ok("and is gone over the trees", m.spring.fly == null)
	ok("in my notes today", Year.own(Kst.day(), m).any(func(l): return l.t == "손수건 나비"))
	# ---- somebody else, with half of his
	be("chaerin")
	act()
	ok("only what hangs can be borrowed, and nothing of one's own", find("Half_seungjun") != null and find("Half_chaerin") == null and find("Half_dowon") == null)
	find("Half_seungjun").pressed.emit()
	for q in [[.3, .6], [.6, .2], [.4, -.5]]:
		lay(q[0], q[1])
	find("Fold").pressed.emit()
	var B := FoldPage.folded
	ok("both halves are written on her page: %s" % [deed()], deed().v == B and deed().with == ["seungjun:" + A])
	ok("and told so", texts().any(func(t): return t.begins_with("승준과 한쪽씩")))
	find("Hang").pressed.emit()
	find("Again").pressed.emit()
	ok("again from the start", FoldPage.petals.is_empty() and FoldPage.folded == "" and FoldPage.other == "")
	for q in [[.2, .2], [.6, .2], [.4, -.2]]:
		lay(q[0], q[1])
	find("Fold").pressed.emit()
	find("Hang").pressed.emit()
	m.book.close()
	run(1.2)
	ok("a new one takes the place of her old one; his is untouched", F.held["wing-2027"].chaerin == FoldPage.folded and FoldPage.folded != B and F.held["wing-2027"].seungjun == A and m.spring.cloths.chaerin[1] == FoldPage.folded)
	# ---- a strange page in the save, and rubbish on the line
	F.held["wing-2027"].dowon = "zzzz"
	F.hear(F.state(), true)
	run(1.2)
	ok("rubbish is not hung", not m.spring.cloths.has("dowon"))
	m.keep()
	var kept: Dictionary = Shared.clean({"wing-2027": {v = A, with = ["seungjun:" + A], day = 4., other = 5}, "wing-2028": {v = 3}})
	ok("a save is read with care: %s" % kept, kept.get("wing-2027", {}) == {v = A, with = ["seungjun:" + A], day = 4} and not kept.has("wing-2028"))
	# ---- the day after
	var had := deed().duplicate(true)
	Kst.pin = seoul(4, 10)
	run(1.2)
	ok("그웬 has seen it: %s" % [m.spring.opening("gwen")], m.spring.opening("gwen").size() == 2 and m.spring.opening("mongle").is_empty())
	Kst.pin = seoul(4, 11)
	ok("only the day after", m.spring.opening("gwen").is_empty())
	# ---- shut in the middle of it
	be("dowon")
	act()
	for q in [[.2, .2], [.6, .2], [.4, -.2]]:
		lay(q[0], q[1])
	m.book.close()
	ok("put away unfolded: nothing", deed().is_empty())
	act()
	ok("and a clean cloth the next time", FoldPage.petals.is_empty())
	for q in [[.2, .2], [.6, .2], [.4, -.2]]:
		lay(q[0], q[1])
	find("Fold").pressed.emit()
	F.held = {}
	F.hear(F.state(), true)
	m.book.draw_all()
	ok("the line is taken in while one stands there: folded all the same", find("Hang") == null and deed().v == FoldPage.folded)
	m.book.close()
	run(1.2)
	m.P.p = Vector2(0, 60)
	run(1.2)
	ok("and gone once one is away", m.spring.n == null and not Place.solid(Spring.LINE + Vector2(Spring.HALF, 0), .1))
	ok("her page is as it was", had.v != "")
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = 0.
	m.net.url = ""
	m.net.state = ""
	m.free()
	quit(1 if bad else 0)
