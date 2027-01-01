extends SceneTree
## One dish by several hands: laid by, added to, cut, stirred, eaten by two; by one alone, with a server and without; the line that breaks off at every step; a full bag; the next day.
## The server is played by a few lines here (its own rules: moshi-server/check_meal.mjs); the real one with two real games is moshi-server/meal.mjs.
var bad := 0
var asked := 0
var m
var M: Meal
var F: Played
class Played extends Shared:
	var lose := "" # "ask": it never gets there. "answer": it does, and nobody hears.
	var deeds := {} # id -> {k: {who: v}}
	func state() -> Dictionary:
		var l := []
		for id in deeds:
			if Meal.day_of(id) >= Kst.day() - 1:
				l.append({id = id, day = Meal.day_of(id), dish = id.get_slice("-", 2), did = deeds[id]})
		return JSON.parse_string(JSON.stringify({plan = {}, rounds = {}, was = {}, books = {}, meals = l}))
	func rule(who: String, id: String, k: String, v: String) -> String:
		var q := {id = id, dish = id.get_slice("-", 2), did = deeds.get(id, {})}
		var today := Meal.day_of(id) == Kst.day()
		var w := v
		if k[0] in ["a", "b"]:
			var s := int(k.substr(1))
			var a := Meal.times(q.did.get("a%d" % s, {}).get(who))
			var b := Meal.times(q.did.get("b%d" % s, {}).get(who))
			if k[0] == "b":
				if b >= int(v):
					return ""
				if Meal.holder(q, s) == who:
					if Meal.some(q, "eat" if s == 9 else "stir"):
						return "cooked"
					if Meal.some(q, "cut") and today:
						return "cut"
			else:
				if not today:
					return "not today"
				if b >= int(v):
					return "given back"
				if a >= int(v):
					return ""
				if Meal.holder(q, s):
					return "taken"
				if Meal.ready(q) or Meal.some(q, "cut"):
					return "too late"
		elif k == "eat":
			if not Meal.ready(q):
				return "not ready"
			w = "warm" if today else "kept"
		elif k == "cut":
			if not Meal.full(q) or Meal.some(q, "cut"):
				return "done"
			w = "yes"
		elif k == "stir":
			if not Meal.some(q, "cut") or Meal.some(q, "stir"):
				return "done"
			w = "yes"
		if not deeds.has(id):
			deeds[id] = {}
		if not deeds[id].has(k):
			deeds[id][k] = {}
		deeds[id][k][who] = w
		return ""
	func put(who: String, id: String, k: String, v := "1") -> void:
		rule(who, id, k, v)
		hear(state())
	func ask(id: String, k: String, v: String, then := Callable()) -> void:
		if lose == "ask":
			then.call("far")
			return
		var why := rule(main.me.who, id, k, v)
		if lose == "answer":
			then.call("far")
			return
		hear(state())
		then.call(why)
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func run(s: float) -> void:
	for i in ceili(s / .05):
		m._process(.05)
func press(k := "act") -> void:
	m.doing(k)
	run(.1)
	var i := 0
	while not m.play.job.is_empty() and i < 200:
		run(.05)
		i += 1
	run(.2)
func said() -> String:
	return m.hud.toast.text
func word() -> String:
	var o: Array = m.nearest()
	return str(o[1]) if o else ""
func count(k: String) -> int:
	return m.play.have(k)
func bag(of: Dictionary) -> void:
	m.purse.mine().bag = []
	for k in of:
		for i in of[k]:
			m.purse.add(k, 30. if Goods.is_fish(k) else 0.)
func kitchen() -> void:
	m.stop()
	var s: Dictionary = m.play.spots.kitchen
	m.P.p = s.p + Vector2(0, .9).rotated(-s.a)
	run(.1)
func table() -> void:
	m.stop()
	m.P.p = Meal.TABLE + Vector2(-1.1, .5)
	run(.1)
## Turns R until the word for the button begins so.
func turn(to: String) -> bool:
	for i in 12:
		if word().contains(to):
			return true
		m.play.other()
	return false
func id(dish: String, n := 0) -> String:
	return "meal-%d-%s-%d" % [Kst.day(), dish, n]
func deed(i: String) -> Dictionary:
	return m.purse.mine().get("deeds", {}).get(i, {})
func _go() -> void:
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 5, day = 11, hour = 12, minute = 10, second = 0}) - 9. * 3600.
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.G.wait = 1e6
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	M = m.meal
	# ---- played alone: nothing is begun that nobody could finish, and one can sit there and eat
	bag({mackerel = 1})
	kitchen()
	for i in 8:
		ok("off the line only one's own cooking: " + word(), word().contains("끓이기"))
		m.play.other()
	bag({braised = 1})
	table()
	ok("a place to eat: " + word(), word() == "고등어 무조림 꺼내 먹기")
	m.doing("meal")
	run(2.)
	ok("sat down to it", m.P.act == "sit" and m.P.fig.clip == "dine" and M.bowls.size() == 1)
	m.stop()
	run(.5)
	ok("got up half way: it is still in the bag", count("braised") == 1 and m.P.fig.clip == "" and m.P.fig.tool == null and not m.purse.mine().has("deeds"))
	table()
	m.doing("meal")
	run(8.)
	ok("eaten", count("braised") == 0 and deed("plate-%d-0" % Kst.day()) == {v = "braised:whole:", with = [], day = Kst.day()} and m.P.act == "sit")
	ok("on the calendar", Year.on(Kst.day(), m, true).any(func(q): return q.t == "고등어 무조림" and q.s == "혼자 천천히 먹었어요. 내가 끓였어요."))
	# ---- on the line, with a friend
	F = Played.new(m)
	m.shared = F
	m.net.url = "ws://nowhere.invalid"
	m.net.state = "on"
	F.hear({plan = {}, rounds = {}, was = {}, books = {}}, true)
	bag({mackerel = 1})
	kitchen()
	for i in 6:
		ok("a server from before says nothing of it: " + word(), word().contains("끓이기"))
		m.play.other()
	F.hear(F.state(), true)
	m.play.pick_n = 0
	ok("what is offered first is one's own cooking: " + word(), word().contains("끓이기"))
	ok("the mackerel may be laid by: " + word(), turn("고등어 먼저 올려 두기"))
	press("cook")
	ok("it is on the shelf and not in the bag", count("mackerel") == 0 and M.lent().size() == 1 and Meal.holder(M.find(id("braised")), 1) == "dowon" and M.there.size() == 1)
	ok("it can be had back: " + word(), turn("올려 둔 고등어 도로 담기"))
	press("cook")
	ok("there it is, as long as it was", count("mackerel") == 1 and M.lent().is_empty() and m.purse.mine().bag[0].cm == 30. and M.there.is_empty() and not m.purse.mine().has("lent"))
	# a friend's fish that comes back from the shelf is no catch of one's own
	for best: float in [0., 20.]:
		m.purse.mine().bag = [{k = "mackerel", n = 1, cm = 40.}]
		m.purse.mine().best = {"mackerel": best} if best else {}
		turn("고등어 먼저 올려 두기")
		press("cook")
		var e: Dictionary = M.lent()[0]
		M._home(e)
		M._home(e) # and the answer once more
		ok("the longest one caught is still %s: %s" % [best, m.purse.mine().best], float(m.purse.mine().best.get("mackerel", 0.)) == best and count("mackerel") == 1 and m.purse.mine().bag[0].cm == 40. and M.lent().is_empty())
		F.deeds = {}
		F.hear(F.state(), true)
	bag({mackerel = 1})
	ok("again", turn("고등어 먼저 올려 두기"))
	press("cook")
	ok("laid by a second time", Meal.holder(M.find(id("braised")), 1) == "dowon" and count("mackerel") == 0)
	F.put("minseo", id("braised"), "a0")
	run(.1)
	ok("she brings the radish, and one hears of it: " + said(), said().contains("민서가 무를 보탰어요") and M.there.size() == 2)
	m.play.pick_n = 0
	ok("now it can be cut: " + word(), word().begins_with("함께 모은 재료 썰기 · 고등어 무조림"))
	m.doing("cook")
	run(1.)
	m.stop()
	run(.3)
	ok("walked off: nothing is cut", not Meal.some(M.find(id("braised")), "cut"))
	kitchen()
	press("cook")
	ok("cut", Meal.some(M.find(id("braised")), "cut") and M.there.is_empty() and M.lent().size() == 1)
	ok("on to the pot: " + word(), word().begins_with("냄비에 넣고 젓기"))
	F.put("minseo", id("braised"), "stir")
	run(.2)
	ok("she was at the pot first: " + said(), said().contains("다 됐어요") and M.there.size() == 1 and M.lent().is_empty() and count("braised") == 0)
	table()
	ok("a bowl of it: " + word(), word() == "고등어 무조림 한 그릇 먹기")
	press("meal")
	run(1.)
	F.put("minseo", id("braised"), "eat")
	ok("until he has eaten it is hers alone", deed(id("braised")).is_empty())
	run(8.)
	ok("and then both have: " + said(), deed(id("braised")) == {v = "braised:mackerel:c", with = ["minseo"], day = Kst.day()} and said().contains("민서와 함께"))
	ok("the bowl on the table is empty", M.looks.contains("mealbowl"))
	ok("on the calendar with her name", Year.on(Kst.day(), m, true).any(func(q): return q.s == "민서와 함께 먹었어요. 고등어는 내가 보탰어요."))
	ok("몽글's supper knows nothing of it", not m.bond.of("mongeul").has("supper"))
	ok("no more of it: " + word(), not word().contains("먹기"))
	# ---- she has begun, and he has what is wanting; a third who only comes to eat
	bag({carrot = 1, radish = 1})
	F.put("minseo", id("braised", 1), "a1")
	kitchen()
	m.play.pick_n = 0
	ok("what is wanting comes first: " + word(), word() == "무 보태기 · 고등어 무조림 (민서가 기다려요)   R 다른 것")
	press("cook")
	ok("both are there", Meal.full(M.find(id("braised", 1))) and count("radish") == 0)
	for k in ["cut", "stir"]:
		m.play.pick_n = 0
		press("cook")
		ok("one goes on to do both: " + k, Meal.some(M.find(id("braised", 1)), k))
	F.put("chaerin", id("braised", 1), "eat")
	table()
	ok("there is still some: " + word(), turn("고등어 무조림 한 그릇 먹기"))
	m.doing("meal")
	run(8.)
	ok("with whom", deed(id("braised", 1)) == {v = "braised:radish:cs", with = ["chaerin"], day = Kst.day()})
	F.put("minseo", id("braised", 1), "eat")
	ok("she came later, and is written in", deed(id("braised", 1)).with == ["chaerin", "minseo"])
	# ---- one alone does all of it on the line; and sets down what was cooked before
	bag({carrot = 1})
	kitchen()
	ok("one carrot of two", turn("당근 먼저 올려 두기"))
	press("cook")
	m.purse.add("carrot", 0.)
	m.play.pick_n = 0
	ok("the second is one's own as well: " + word(), word().begins_with("당근 보태기 · 당근 수프   R"))
	for i in 3:
		m.play.pick_n = 0
		press("cook")
	ok("soup", Meal.ready(M.find(id("soup"))) and M.lent().is_empty())
	bag({compote = 1})
	table()
	ok("set down: " + word(), turn("사과 꿀조림 상에 올리기"))
	press("meal")
	ok("it stands there", count("compote") == 0 and Meal.ready(M.find(id("compote"))) and M.there.size() == 2)
	ok("and can be had back while nobody has eaten", turn("사과 꿀조림 도로 담기"))
	press("meal")
	ok("back", count("compote") == 1 and M.lent().is_empty())
	turn("사과 꿀조림 상에 올리기")
	press("meal")
	F.put("yuchan", id("compote"), "eat")
	run(.2)
	ok("eaten by another: it does not come back", count("compote") == 0 and M.lent().is_empty() and not turn("도로 담기"))
	# ---- the line breaks off
	for how in ["ask", "answer"]:
		F.deeds = {}
		F.hear(F.state(), true)
		bag({mackerel = 1})
		kitchen()
		F.lose = how
		turn("고등어 먼저 올려 두기")
		press("cook")
		ok("%s lost: it is neither gone nor twice" % how, count("mackerel") == 0 and M.lent().size() == 1)
		var p: Dictionary = JSON.parse_string(JSON.stringify(m.purse.mine()))
		ok("it is written down", Meal.clean(p.lent) == M.lent() and M.lent().size() == 1)
		if how == "ask": # he takes it back before the server ever heard
			M.lent()[0].home = true
			F.lose = ""
			run(5.)
			ok("back in the bag", count("mackerel") == 1 and M.lent().is_empty())
			F.put("dowon", id("braised"), "a1", "1") # and the first word arrives after all
			ok("a word that comes too late lays nothing down", Meal.holder(M.find(id("braised")), 1) == "")
		else:
			F.lose = ""
			run(5.)
			ok("it lies there after all", M.lent().size() == 1 and Meal.holder(M.find(id("braised")), 1) == "dowon")
			F.put("minseo", id("braised"), "a0")
			F.put("minseo", id("braised"), "cut")
			F.put("minseo", id("braised"), "stir")
			run(1.2)
			ok("cooked while he was away", M.lent().is_empty() and count("mackerel") == 0)
	# two lay the same thing down at once
	F.deeds = {}
	F.hear(F.state(), true)
	bag({mackerel = 1})
	kitchen()
	turn("고등어 먼저 올려 두기")
	F.rule("minseo", id("braised"), "a1", "1")
	press("cook")
	run(4.)
	ok("hers was first, and his comes back: " + said(), count("mackerel") == 1 and M.lent().is_empty() and Meal.holder(M.find(id("braised")), 1) == "minseo")
	# nobody ever comes; and the bag is full when it is to come back
	F.deeds = {}
	F.hear(F.state(), true)
	bag({mackerel = 1})
	kitchen()
	turn("고등어 먼저 올려 두기")
	press("cook")
	ok("laid by", count("mackerel") == 0)
	for i in Purse.POCKETS:
		m.purse.mine().bag.append({k = "stone", n = Purse.PILE, cm = 0.})
	Kst.pin += 86400.
	F.hear(F.state(), true)
	run(5.)
	ok("the next day there is no room for it: " + said(), M.lent().size() == 1 and count("mackerel") == 0 and said().contains("자리가 나면"))
	m.purse.mine().bag.pop_back()
	run(5.)
	ok("and then there is", count("mackerel") == 1 and M.lent().is_empty())
	ok("the shelf is empty", M.there.is_empty())
	# the day after: whose bakery it is has seen the bowls
	Kst.pin -= 86400.
	m.purse.mine().deeds = {id("soup"): {v = "soup:carrot:cs", with = ["minseo", "jaemin"], day = Kst.day()}}
	Kst.pin += 86400.
	var h: Array = m.morrow.opening("himmel")
	ok("힘멜 has a word for it: %s" % [h], h and h[1][0].contains("민서, 유하와 먹었지?"))
	m.purse.mine().deeds = {"plate-%d-0" % (Kst.day() - 1): {v = "soup:whole:", with = [], day = Kst.day() - 1}}
	h = m.morrow.opening("himmel")
	ok("and for one who ate alone: %s" % [h], h and h[1][0].contains("빈 그릇이 하나"))
	# the places themselves
	for q in Meal.SEATS:
		ok("one can stand at %s" % q, Place.stand(Meal.TABLE + q, .2) and Place.free_near(Meal.TABLE + q).distance_to(Meal.TABLE + q) < .5)
	ok("the kitchen is free before it", Place.stand(m.play.spots.kitchen.p + Vector2(0, .9).rotated(-m.play.spots.kitchen.a), .3))
	print("asked %d problems %d" % [asked, bad])
	quit(bad)
