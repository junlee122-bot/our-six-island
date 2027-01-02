extends SceneTree
## Which fish is where and when: every shore there is, every month and hour, the turn of the hour while a line is out, the page of the notebook,
## the pot, the museum, and the same book read again.
##   godot --headless --path godot --script check_waters.gd
const HOURS := ["day", "dusk", "night", "dawn"]
var m: Node3D
var n := 0
var bad := 0
func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func seoul(month: int, day: int, hour: int, minute := 0, second := 0) -> float:
	return Time.get_unix_time_from_datetime_dict({year = 2027, month = month, day = day, hour = hour, minute = minute, second = second}) - 9. * 3600.
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	seed(5)
	Kst.pin = seoul(6, 10, 20, 50)
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	m.become("gangjae")
	m.begin()
	m.title.visible = false
	tables()
	var at := shores()
	clock(at.river)
	for k in Fish.KINDS:
		catch(k, at.get(Fish.KINDS[k].get("water", "coast" if Fish.KINDS[k].sea else "river")))
	page()
	pots()
	again()
	print("asked %d problems %d" % [n, bad])
	m.free()
	quit(int(bad > 0))
# ---- the table by itself
func tables() -> void:
	var met := {}
	for w in Fish.WATERS:
		for sea in ([false, true] if w == "mouth" else [w == "coast"]):
			for month in range(1, 13):
				for h in HOURS:
					var l := Fish.here(sea, w, month, h)
					ok("somebody is always there: %s %d %s" % [w, month, h], l.size() >= (2 if sea else 3))
					ok("the old ones everywhere they were", (["mackerel", "seabream"] if sea else ["minnow", "crucian", "carp"]).all(func(k): return k in l))
					for k in l:
						met[k] = true
					for i in 6:
						ok("only one that is there", Fish.pick(sea, w, month, h) in l)
	ok("every kind can be met somewhere: %d" % met.size(), met.size() == Fish.KINDS.size())
	var q := func(k, w, month, h): return k in Fish.here(Fish.KINDS[k].sea, w, month, h)
	ok("the catfish by night, from May to October, in the river", q.call("catfish", "river", 5, "night") and q.call("catfish", "river", 10, "dawn") and not q.call("catfish", "river", 7, "dusk") and not q.call("catfish", "river", 4, "night") and not q.call("catfish", "river", 11, "night") and not q.call("catfish", "lake", 7, "night"))
	ok("the salmon in autumn, where the river ends", q.call("salmon", "mouth", 9, "day") and q.call("salmon", "mouth", 11, "night") and not q.call("salmon", "mouth", 12, "day") and not q.call("salmon", "river", 10, "day"))
	for k in Fish.KINDS:
		var d: Dictionary = Fish.KINDS[k]
		ok(k + " is whole", d.w > 0 and d.cm[0] < d.cm[1] and d.ways in ["calm", "dart", "sink", "float", "mixed"] and d.bite > .6 and Fish.SEE.has(k) and d.say.length() < 30)
	var rich := {}
	for w in Fish.WATERS: # what a catch is worth on the average, if every one is landed
		var l := []
		for month in range(1, 13):
			for h in HOURS:
				var o := Fish.here(w == "coast", w, month, h)
				l.append(o.reduce(func(s, k): return s + Fish.KINDS[k].w * Fish.KINDS[k].sell, 0.) / o.reduce(func(s, k): return s + Fish.KINDS[k].w, 0.))
		rich[w] = [roundi(l.min()), roundi(l.max())]
	print("worth of a catch ", rich)
# ---- every place where a line can be cast
func shores() -> Dictionary:
	var at := {}
	var many := {}
	for x in range(-130, 131, 2):
		for z in range(-130, 131, 2):
			var p := Vector2(x, z)
			if not Place.stand(p) or Place.shore(p, 0.) == null:
				continue
			m.P.p = p
			m.sea.start(p, float(Place.shore(p, 0.)))
			var o := Vector2(m.sea.out_.x, m.sea.out_.z)
			var w := Place.pond(o)
			many[w] = many.get(w, 0) + 1
			ok("water under the float at %s: %.2f" % [p, Place.water(o.x, o.y) - Place.ground(o.x, o.y)], Place.water(o.x, o.y) - Place.ground(o.x, o.y) > .45)
			ok("%s is the sea, or it is not: %s" % [o, w], w == "mouth" or (w == "coast") == (m.sea.out_.y < .35))
			if not at.has(w):
				at[w] = p
			m.sea.stop()
	print("shores ", many, " ", at)
	ok("all five waters can be reached", Fish.WATERS.keys().all(func(w): return many.get(w, 0) >= 3))
	return at
# ---- the hour turns while you wait
func clock(p: Vector2) -> void:
	for q in [[32, 59, "day"], [33, 0, "dusk"], [43, 11, "dusk"], [43, 12, "night"], [56, 59, "night"], [57, 0, "dawn"], [59, 59, "dawn"], [60, 0, "day"]]:
		Kst.pin = seoul(6, 10, 20, 0) + q[0] * 60 + q[1]
		m.sky.aim = Net.light(Kst.now())
		m.choose(Net.sky(Kst.now())[0], "clear", true)
		m.sky.aim = Net.light(Kst.now())
		ok("%d:%02d is %s: %s" % [q[0], q[1], q[2], m.sea.hour()], m.sea.hour() == q[2])
	m.P.p = p
	for i in 300: # until a catfish is on its way
		Kst.pin = seoul(6, 10, 20, 59, 58)
		m.choose("night", "clear", true)
		m.sky.aim = Net.light(Kst.now())
		m.sea.start(p, float(Place.shore(p, 0.)))
		if m.sea.kind == "catfish":
			break
		m.sea.stop()
	ok("a catfish in the last light of the night", m.sea.kind == "catfish")
	Kst.pin += 10.
	m.choose("day", "clear", true)
	m.sky.aim = Net.light(Kst.now())
	m.sea.bot = true
	var t := 0.
	while m.sea.on and m.sea.phase != "show" and m.sea.phase != "miss" and t < 90.:
		m.sea.step(.033)
		t += .033
	ok("day has come and it is still the catfish", m.sea.hour() == "day" and m.sea.kind == "catfish")
	m.sea.stop()
	m.purse.mine().bag.clear()
	m.purse.mine().best.clear()
# ---- each of them, from the water to the bag
func catch(k: String, p: Vector2) -> void:
	m.P.p = p
	m.P.act = "fish"
	m.sea.start(p, float(Place.shore(p, 0.)))
	m.sea.kind = k
	m.sea._go("strike")
	m.sea._go("land")
	ok("%s is yours as soon as it lands" % k, m.purse.held().get("k") == k and m.purse.mine().best.has(k) and m.sea.cm >= Fish.KINDS[k].cm[0] and m.sea.cm <= Fish.KINDS[k].cm[1])
	for i in 60:
		m.sea.step(.033)
		m.sea.draw(.033)
	ok("%s is shown" % k, m.sea.phase == "show" and m.sea.fish.visible and m.hud.card.visible)
	for i in 30:
		m.sea.step(.033)
		m.sea.draw(.033)
	m.sea.press()
	ok("and goes into the bag, once", m.sea.phase == "stow" and m.purse.mine().bag.filter(func(q): return q.k == k)[0].n == 1)
	m.sea.stop()
	m.P.act = "idle"
	var b := Fish.make(k)
	var eyes := b.get_children().filter(func(c): return c is MeshInstance3D and c.mesh is SphereMesh).size()
	ok(k + " has its eyes", eyes == 6)
	b.free()
# ---- its page
func page() -> void:
	ok("when: %s %s %s" % [FishPage.months("catfish"), FishPage.months("salmon"), FishPage.months("goldfish")], FishPage.months("catfish") == "5~10월" and FishPage.months("salmon") == "9~11월" and FishPage.months("goldfish") == "일 년 내내" and FishPage.hours("catfish") == "밤과 새벽빛" and FishPage.hours("carp") == "언제든")
	var best: Dictionary = m.purse.mine().best.duplicate()
	var held: Array = m.purse.mine().bag
	for known in [true, false]:
		if not known:
			m.purse.mine().best = {}
			m.purse.mine().bag = []
		m.open_book("fish")
		for i in Fish.KINDS.size():
			m.book.sel = i
			m.book.draw_all()
			var k: String = FishPage.order()[i]
			var all := words(m.book.stage)
			ok("%s by its name only when you have met it" % k, all.has(Fish.KINDS[k].name) == known and all.any(func(s): return "만나지 못했어요" in s) == not known)
			for l in m.book.stage.find_children("*", "Label", true, false):
				var wide: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
				ok("it fits: %s %d in %d" % [l.text, wide, l.size.x], wide <= l.get_meta("room", l.size.x) + 1. or l.autowrap_mode != TextServer.AUTOWRAP_OFF)
		ok("how many: %s" % known, words(m.book.stage).has("%d가지 가운데 %d가지" % [Fish.KINDS.size(), Fish.KINDS.size() if known else 0]))
		for l in m.book.stage.get_children().filter(func(c): return c is Button):
			ok("the tab is there", l.position.x + l.size.x < 130. + 1262.) # short of the button that closes the book
		m.book.close()
	m.purse.mine().best = best
	m.purse.mine().bag = held
	shelves()
func words(c: Node) -> Array:
	return c.find_children("*", "Label", true, false).map(func(l): return l.text)
# ---- insects, and what is picked up: three pages, and three different things said of each
func shelves() -> void:
	var p: Dictionary = m.purse.mine()
	var was := p.duplicate(true)
	var museum: Dictionary = m.purse.museum.duplicate()
	ok("every kind the museum takes is on one page, once", FishPage.list("fish").size() == 10 and FishPage.list("bug").size() == 6 and FishPage.list("pick").size() == 13 and (FishPage.list("fish") + FishPage.list("bug") + FishPage.list("pick")).all(func(k): return k in Hall.TAKES))
	p.bag = []
	p.known = []
	p.erase("met")
	m.purse.museum = {tiger = "hohyeon", wood = m.me.who}
	m.purse.add("cicada", 0.) # in the bag from before such days were written down
	p.known.append("honey")
	m.play.gain("rhino")
	m.play.gain("fossil")
	m.purse.add("glass", 0.) # from a friend
	m.purse.add("carrot", 0.)
	m.purse.meet("carrot")
	m.purse.meet("carp")
	ok("only what you found yourself has a day: %s" % [p.met], p.met == {rhino = Purse.day(), fossil = Purse.day()})
	ok("five ways of knowing: %s" % [["rhino", "cicada", "honey", "wood", "tiger", "glass"].map(func(k): return FishPage.had(m, k))], ["rhino", "cicada", "honey", "wood", "tiger", "glass"].map(func(k): return FishPage.had(m, k)) == ["met", "bag", "sold", "gave", "", "bag"])
	m.open_book("fish")
	for s in ["bug", "pick"]:
		FishPage.part = s
		for i in FishPage.list().size():
			m.book.sel = i
			m.book.draw_all()
			var k: String = FishPage.list()[i]
			var all := words(m.book.stage)
			ok("%s by its name only when it is known" % k, all.has(Goods.about(k).name) == (FishPage.had(m, k) != ""))
			for l in m.book.stage.find_children("*", "Label", true, false):
				var wide: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
				ok("it fits: %s %d in %d" % [l.text, wide, l.size.x], wide <= l.get_meta("room", l.size.x) + 1. or l.autowrap_mode != TextServer.AUTOWRAP_OFF)
			if k == "tiger":
				ok("somebody else's stands there and the page is still empty", "박물관에는 호현이 맡긴 것이 있어요" in all and "아직 만나지 못했어요" in all)
			if k == "rhino":
				ok("its day: %s" % [all.filter(func(t): return "처음 만났" in t)], all.any(func(t): return "일에 처음 만났어요" in t) and "박물관에는 아직 없어요" in all)
		ok("how many of them: %s" % s, words(m.book.stage).has("%d가지 가운데 1가지" % FishPage.list().size()))
	m.book.close()
	FishPage.part = "fish"
	p.met.whale = 3 # from a game newer than this one
	m.purse.save("user://shelf.json")
	var q := Purse.new()
	ok("read again it is the same, and what this game does not know is kept", q.open("user://shelf.json") == "ok" and q.all[m.me.who].met == p.met)
	DirAccess.remove_absolute("user://shelf.json")
	p.clear()
	p.merge(was)
	m.purse.museum = museum
# ---- who goes into a pot, and who is asked about first
func pots() -> void:
	var bag: Array = m.purse.mine().bag
	var l: Array = m.play.dishes({stew = {fish = 1}})
	var in_: Array = l.map(func(q): return q[1].keys().filter(func(k): return Fish.KINDS.has(k))[0])
	ok("no goldfish and no sculpin in the pot: %s" % [in_], in_.size() == Fish.KINDS.size() - 2 and not "goldfish" in in_ and not "sculpin" in in_)
	ok("the last one of a kind is kept for the museum, stand or no stand", m.play.dear("carp") and m.play.dear("salmon"))
	m.hall.takes = Hall.FIRST
	ok("walking alone asks no island", m.play.dear("salmon") and m.hall.kinds().size() == 29)
	m.hall.takes = Hall.TAKES
	m.purse.mine().bag = [{k = "goldfish", n = 2, cm = 9.}]
	ok("nor when it is the only one you have", m.play.have("fish") == 0 and not m.purse.use("fish", 1) and m.purse.mine().bag[0].n == 2)
	m.purse.mine().bag = bag
	m.go(Shop.base("museum") + Vector2(0., -.95))
	m.tick(.033)
	ok("the museum takes all ten: %s" % [m.shop.fresh_ones()], m.shop.fresh_ones().size() == 10)
# ---- and the same book, read again
func again() -> void:
	var at := "user://waters.json"
	m.purse.save(at)
	var p := Purse.new()
	ok("the same when it is read again", p.open(at) == "ok" and p.all.gangjae.best.size() == Fish.KINDS.size() and p.all.gangjae.bag.size() == m.purse.mine().bag.size())
	DirAccess.remove_absolute(at)
