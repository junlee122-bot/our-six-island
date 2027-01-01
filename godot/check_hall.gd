extends SceneTree
## The museum (hall.gd): walking alone, on an island whose answers come late, never or as no, and what is seen on the stands. The island here is made of nothing.
##   godot --headless --path godot --script check_hall.gd
var bad := 0
var asked := 0
var m: Node3D
var calls := []
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func secs(s: float) -> void:
	for i in int(s / .1):
		m.tick(.1)
	await process_frame
func here(l := {}) -> Dictionary:
	return {shown = l, takes = Hall.TAKES}
## The first of what waits for an answer.
func answer(path: String, st: int, o := {}) -> Array:
	var i := calls.find_custom(func(q): return q[0] == path)
	ok("%s was asked: %s" % [path, calls.map(func(q): return q[0])], i >= 0)
	if i < 0:
		return []
	var q: Array = calls.pop_at(i)
	q[3].call(st, o)
	return q
func page() -> void: # the island takes the page
	var q: Array = answer("/book", 200, {rev = m.net.page.rev + 1})
	if q:
		last = JSON.parse_string(q[2]).page
var last := {}
func n(k: String) -> int:
	return m.play.have(k)
func shown() -> Array:
	return m.shop.room.cases.keys().filter(func(k): return m.shop.room.cases[k][2] != null)
func at(k: String) -> String: # what is read at a stand
	var c: Array = m.shop.room.cases[k]
	var p: Vector2 = m.shop.base("museum") + Vector2(c[0].x, c[0].z)
	for i in 24:
		m.P.p = p + Vector2.from_angle(i * TAU / 24.) * .8
		if m.shop.case_near(m.P.p) == k:
			break
	m.shop.doing("case")
	return m.hud.last_note if "last_note" in m.hud else notes()
func notes() -> String:
	var l := []
	for q in m.hud.find_children("*", "Label", true, false) + m.hud.find_children("*", "RichTextLabel", true, false):
		if q.is_visible_in_tree():
			l.append(q.text)
	return " | ".join(l)
func give() -> void:
	m.shop.doing("donate")
	await secs(1.6)
func _go() -> void:
	seed(3)
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.become("minjae")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.shop._move("museum")
	m.go(m.shop.base("museum") + Vector2(0, .4))
	m.P.p = m.shop.base("museum") + Vector2(0, .4)
	m.purse.museum = {}
	m.shop.room.fill({})
	await secs(.3)

	# alone: your own
	m.purse.mine().bag = []
	for i in 2:
		m.purse.add("carp", 40.)
	ok("alone nothing is in the way", m.hall.known() and m.hall.shut() == "" and m.shop.fresh_ones() == ["carp"])
	await give()
	ok("alone it stands at once: %s" % notes(), n("carp") == 1 and m.purse.museum == {carp = "minjae"} and shown() == ["carp"] and "잉어" in notes())
	ok("and says who: " + at("carp"), "처음 가져온 이웃, 민재" in at("carp"))
	m.purse.museum = {}
	m.shop.room.fill(m.hall.all())
	ok("an older book opened again: the stand is empty to look at too", shown().is_empty() and "무엇이 올까요" in at("carp"))
	m.purse.museum = {carp = "minjae"} # this stays one's own

	# an island
	var net = m.net
	var sc := GDScript.new()
	sc.source_code = "extends Net\nvar calls\nfunc ask(path: String, method: int, body: String, then: Callable) -> void:\n\tcalls.append([path, method, body, then])\nfunc walk() -> void: pass\nfunc step(_dt: float) -> void: pass\n"
	sc.reload()
	net.set_script(sc)
	net.main = m
	net.calls = calls
	net.url = "https://nowhere.invalid"
	net.key = "k"
	net.who = "minjae"
	net.state = "on"
	net.page = Pages.new(net)
	m.purse.mine().bag = []
	m.purse.add("carp", 40.)
	m.purse.add("carp", 41.)
	m.hall.hear(null) # one from before this
	ok("an island that has none: nothing is taken", not m.hall.known() and m.hall.shut() != "" and shown().is_empty())
	await give()
	ok("and she says so: " + notes(), n("carp") == 2 and calls.is_empty() and m.hall.gift().is_empty() and "확인하는 중" in notes())
	ok("the stand too: " + at("carp"), "확인하고 있어요" in at("carp"))
	m.hall.hear(here({shell = ["hohyeon"], conch = ["dowon", "hohyeon", "minseo"], nothing_like_it = ["dowon"], apple = ["nobody"]}))
	ok("the island's, and not one's own: %s" % [shown()], shown().size() == 2 and "shell" in shown() and "conch" in shown() and m.shop.fresh_ones() == ["carp"])
	ok("one name: " + at("shell"), "처음 가져온 이웃, 호현" in at("shell"))
	ok("those from before: " + at("conch"), "함께 맡긴 이웃, 도원, 호현과 민서" in at("conch"))

	# given; the page first, and then the word of the island
	await give()
	var g: Dictionary = m.hall.gift()
	ok("out of the bag, on the page, on no stand: %s" % g, n("carp") == 1 and g.get("l", []).size() == 1 and g.l[0][0] == "carp" and not "carp" in shown())
	ok("nothing more meanwhile: " + m.hall.shut(), "적고 있는" in m.hall.shut())
	page()
	ok("the page has it so: %s" % [last.mine.get("gift")], last.mine.gift.id == g.id and last.mine.bag.size() == 1 and last.mine.bag[0].n == 1)
	var q := answer("/gift", 0)
	ok("asked by its name", q and JSON.parse_string(q[2]).id == g.id)
	await secs(3.)
	ok("no word came: it is as it was", m.hall.gift().id == g.id and n("carp") == 1)
	await secs(4.)
	var again := calls.filter(func(o): return o[0] == "/gift")
	ok("asked again by the same name: %s" % [calls.map(func(o): return o[0])], again.size() == 1 and JSON.parse_string(again[0][2]).id == g.id)
	answer("/gift", 200, {got = ["carp"], museum = here({carp = ["minjae"], shell = ["hohyeon"]}), turn = 5.})
	await secs(.3) # the card comes with the next step of the game
	ok("it stands, and thanks are said: " + notes(), m.hall.gift().is_empty() and n("carp") == 1 and "carp" in shown() and not "conch" in shown() and "잉어. 받침에" in notes())
	ok("one's own is as it was", m.purse.museum == {carp = "minjae"})
	calls.clear()
	net.page.busy = false
	net.page.under = {}

	# somebody was first
	m.purse.add("mackerel", 30.)
	m.purse.mine().bag = [{k = "mackerel", n = 1, cm = 33.}, {k = "apple", n = 2, cm = 0.}]
	m.purse.mine().best.erase("mackerel")
	await give()
	g = m.hall.gift()
	ok("two kinds: %s" % g, g.l.size() == 2 and n("mackerel") == 0)
	m.hall.hear(here({carp = ["minjae"], mackerel = ["chaerin"]}))
	page()
	answer("/gift", 200, {got = ["apple"], museum = here({carp = ["minjae"], mackerel = ["chaerin"], apple = ["minjae"]}), turn = 6.})
	await process_frame
	ok("one stands, one is in the bag again as it was: %s %s" % [m.purse.mine().bag, notes()], n("mackerel") == 1 and n("apple") == 1 and m.purse.mine().bag.any(func(o): return o.k == "mackerel" and o.cm == 33.) and not m.purse.mine().best.has("mackerel") and "채린이 먼저" in notes())
	ok("under the other's name: " + at("mackerel"), "처음 가져온 이웃, 채린" in at("mackerel"))
	calls.clear()
	net.page.busy = false
	net.page.under = {}

	# one that came after the stands: from an older island nothing is asked, from this one it swims under the floor
	m.hall.hear({shown = {carp = ["minjae"]}})
	m.purse.mine().bag = [{k = "goldfish", n = 1, cm = 9.4}, {k = "salmon", n = 1, cm = 71.}]
	ok("an older island takes twenty-four", m.hall.kinds().size() == 24 and m.shop.fresh_ones().is_empty())
	m.hall.give(["goldfish"])
	ok("and is not offered more", m.hall.gift().is_empty() and n("goldfish") == 1)
	m.hall.hear({shown = {carp = ["minjae"], whale = ["dowon"]}, takes = Hall.TAKES + ["whale"]})
	ok("a newer one may know more than is drawn here", m.hall.kinds().size() == 29 and m.hall.has("whale") and shown() == ["carp"])
	m.hall.hear(here({carp = ["minjae"]}))
	ok("this one takes both", m.shop.fresh_ones() == ["goldfish", "salmon"])
	await give()
	page()
	m.hall.hear(here({carp = ["minjae"], goldfish = ["yuchan"]}))
	answer("/gift", 200, {got = ["salmon"], museum = here({carp = ["minjae"], goldfish = ["yuchan"], salmon = ["minjae"]}), turn = 6.5})
	await secs(.3)
	ok("the later goldfish is in the bag again, as long as it was, and once: %s" % [m.purse.mine().bag], m.purse.mine().bag.size() == 1 and m.purse.mine().bag[0].k == "goldfish" and m.purse.mine().bag[0].n == 1 and m.purse.mine().bag[0].cm == 9.4 and m.hall.gift().is_empty())
	ok("she says where the salmon is: " + notes(), "물안경통으로" in notes() and "유찬이 먼저" in notes())
	var pond: Pond = m.shop.room.pond
	ok("under the floor are those of fresh water: %s" % [pond.kinds], pond.kinds == ["carp", "goldfish"])
	for i in 400:
		pond.step(.1)
		for o in pond.there:
			for f in o.l:
				if o.t > Pond.COME and o.out < 0. and (Vector2(f.position.x, f.position.z).length() > pond.wide - .08 or f.position.y > -.08 or f.position.y < -pond.deep):
					ok("%s is in the water: %s" % [o.k, f.position], false)
	pond.fill(["minnow", "crucian", "carp", "catfish", "goldfish", "sculpin"])
	var been := {}
	for i in 1500:
		pond.step(.1)
		var in_ := pond.there.filter(func(o): return o.out < 0.)
		if in_.size() > 3 or i > 40 and pond.there.size() > 4:
			ok("three at once: %s" % [pond.there.map(func(o): return o.k)], false)
		for o in in_:
			been[o.k] = true
			for f in o.l:
				if o.t > Pond.COME and (Vector2(f.position.x, f.position.z).length() > pond.wide - .05 or f.position.y > -.05 or f.position.y < -pond.deep):
					ok("%s is in the water: %s" % [o.k, f.position], false)
	ok("all six come by: %s" % [been.keys()], been.size() == 6)
	pond.fill([])
	ok("an older book opened again: nobody is left", pond.there.is_empty() and pond.get_child_count() == 0 or pond.there.is_empty())
	# looking in
	m.hall.hear(here({carp = ["minjae"], minnow = ["dowon"], salmon = ["minjae"], mackerel = ["chaerin"], olive_flounder = ["dowon"]}))
	m.go(m.shop.base("museum") + Vector2(1.5, 1.75))
	await secs(.3)
	m.shop.doing("pail")
	await secs(1.2)
	ok("the page of the water: %s" % m.book.mode, m.book.visible and m.book.mode == "pond" and m.book.has_node("Tank"))
	for w in Pond.WATERS:
		PondPage.water = w
		PondPage.first = ""
		m.book.draw_all()
		var in_: Array = m.book.get_node("Tank/Pond").kinds
		ok("%s: %s" % [w, in_], in_ == {fresh = ["minnow", "carp"], mouth = ["salmon"], sea = ["mackerel", "olive_flounder"]}[w] and m.book.stage.find_children("Fish_*", "Button", true, false).size() == in_.size())
		for i in 900:
			m.book.get_node("Tank/Pond").step(.1)
			for o in m.book.get_node("Tank/Pond").there:
				for f in o.l:
					if f.position.y > 0. or f.position.y < -PondPage.DEEP:
						ok("%s is in the water: %s" % [o.k, f.position], false)
	m.book.stage.find_child("Fish_olive_flounder", true, false).pressed.emit()
	ok("asked for by name, and who gave it", PondPage.first == "olive_flounder" and m.book.stage.find_children("*", "Label", true, false).any(func(l): return "도원이 맡긴 광어" in l.text))
	m.book.close()
	await process_frame
	ok("put away with the book", not m.book.has_node("Tank"))
	m.go(m.shop.base("museum") + Vector2(0, .4))
	await secs(.3)
	m.hall.hear(here({carp = ["minjae"], mackerel = ["chaerin"], apple = ["minjae"]}))
	calls.clear()
	net.page.busy = false
	net.page.under = {}

	# no room for what comes back
	m.purse.mine().bag = [{k = "crucian", n = 1, cm = 20.}]
	await give()
	page()
	while m.purse.mine().bag.size() < Purse.POCKETS:
		m.purse.mine().bag.append({k = "wood", n = Purse.PILE, cm = 0.})
	answer("/gift", 200, {got = [], museum = here({crucian = ["yuchan"]}), turn = 7.})
	ok("it waits", m.hall.gift().get("home") == true and n("crucian") == 0)
	var text := JSON.stringify(m.purse.mine())
	ok("and is written down so", Hall.clean(JSON.parse_string(text).gift) == m.hall.gift())
	m.purse.mine().bag.pop_back()
	await secs(7.)
	ok("until there is room", m.hall.gift().is_empty() and n("crucian") == 1 and calls.all(func(o): return o[0] != "/gift"))

	# the line is gone
	net.state = "wait"
	m.purse.mine().bag = [{k = "seabream" if Fish.KINDS.has("seabream") else Fish.KINDS.keys()[0], n = 1, cm = 50.}]
	var k: String = m.purse.mine().bag[0].k
	await give()
	ok("without a line nothing is taken: " + notes(), n(k) == 1 and m.hall.gift().is_empty() and "이어지면" in notes())
	ok("what stood there is still to be seen", "crucian" in shown())
	ok("rubbish", [null, 3, {}, {id = 3, l = []}, {id = "x", l = [3, ["a"], [4, 5]]}].all(func(v): return Hall.clean(v) == {}))
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
