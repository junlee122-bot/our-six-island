extends SceneTree
## The round of a day without anybody at the keys: a bag filled, sold, taken back, clothes tried on, bought, kept.
##   godot --headless --path godot --script check_shop.gd
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("  ok   " if yes else "PROBLEM ", what)
func _init() -> void:
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	var p: Purse = m.purse
	print("counting")
	ok("everybody starts alike", p.mine().beom == Purse.START and p.mine().bag.is_empty())
	for i in 25:
		p.add("crucian", 10. + i)
	ok("25 of one kind fill two pockets, 20 and 5", p.mine().bag.map(func(q): return q.n) == [20, 5] and p.mine().best.crucian == 34.)
	ok("cannot sell what is not there", p.sell(1, 6) == -1 and p.sell(7, 1) == -1 and p.sell(0, 0) == -1 and p.mine().beom == Purse.START)
	ok("selling pays the price on the list", p.sell(1, 5) == 750 and p.mine().beom == Purse.START + 750 and p.mine().bag.size() == 1)
	ok("and can be taken back once", p.undo() and p.mine().beom == Purse.START and p.mine().bag.size() == 2 and not p.undo())
	ok("your own first clothes are yours", p.has("top", "seungjun") and not p.has("top", "dowon") and p.cost({top = "seungjun"}) == 0)
	var fit := [Kst.number(2027, 11, 1)] # a day on which both hang in the clothes shop
	while not (Racks.may("t_jacket", "clothes", fit[0]) and Racks.may("s_loafer", "clothes", fit[0])):
		fit[0] += 1
	ok("not enough, nothing happens", p.buy({top = "t_jacket", shoes = "s_loafer"}, "clothes", fit[0]) == -1 and p.mine().own.is_empty() and p.mine().beom == Purse.START)
	p.mine().beom = 5000
	ok("enough: both at once", p.buy({top = "t_jacket", shoes = "s_loafer", bottom = "seungjun"}, "clothes", fit[0]) == 4400 and p.mine().beom == 600 and p.has("top", "t_jacket"))
	ok("never pays twice", p.buy({top = "t_jacket"}) == 0 and p.mine().own.size() == 2)
	var d := Purse.day()
	var four := Racks.lamps(d)
	ok("four things a day, all different, the same when asked again", four.size() == 4 and four == Racks.lamps(d) and four.all(func(k): return four.count(k) == 1 and Figure.rail().has(k)))
	var kept_one := 0
	for i in 40:
		if Racks.lamps(d + i + 1).any(func(k): return k in Racks.lamps(d + i)):
			kept_one += 1
	ok("something from yesterday stays, 40 days of 40: %d" % kept_one, kept_one == 40)
	print("keeping")
	p.who = "minseo"
	p.add("carp", 50.)
	p.save("user://test_island.json")
	var q := Purse.new()
	q.open("user://test_island.json")
	q.who = "seungjun"
	ok("the same after closing the game", q.mine().beom == 600 and q.has("shoes", "s_loafer") and q.mine().bag.size() == 2 and q.mine().bag[0].n == 20)
	q.who = "minseo"
	ok("each friend has their own", q.mine().beom == Purse.START and q.mine().own.is_empty() and q.mine().bag[0].k == "carp")
	FileAccess.open("user://test_island.json", FileAccess.WRITE).store_string("{\"all\": {\"seungjun\": {\"beom\": -9, \"bag\": [{\"k\": \"whale\", \"n\": 3}, 4], \"own\": [\"top:gone\", 7]}}}")
	q = Purse.new()
	q.open("user://test_island.json")
	ok("a spoilt file does no harm", q.mine().beom == 0 and q.mine().bag.is_empty() and q.mine().own.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_island.json"))
	p.who = "seungjun"
	print("in the shops")
	var go := func(s: float) -> void:
		var t := 0.
		while t < s:
			m.tick(.033)
			t += .033
	m.story.days.life.done.makima = Purse.day() # what she is at for her own sake is another matter (check_living.gd)
	for w in [["thresh", 3], ["makima", 1]]:
		for n in m.crowd:
			if n.who == w[0]:
				m.P.p = n.p + Vector2(sin(n.home), cos(n.home)) * 1.6
		go.call(.2)
		m.doing("act")
		ok("%s talks" % w[0], m.talking and m.mate.who == w[0])
		m.next_line(); m.next_line(); m.next_line()
		ok("offers %d pages, then the talk" % w[1], m.hud.picks.visible and Talk.asks(w[0]).size() == 5 + w[1] and (m.hud.picks.get_child(0) as Button).text == Talk.asks(w[0])[0][0])
		var wide: float = m.hud.picks.get_combined_minimum_size().x
		ok("the choices fit in the box: %d of 904" % int(wide), wide > 300. and wide <= 904.)
		var had: int = p.mine().beom
		m.pick(0)
		ok("the page opens", m.book.visible and not m.hud.box.visible)
		if w[0] == "thresh":
			m.book._sell(1)
			ok("one sold", p.mine().beom == had + 150)
			m.book._sell_all()
			ok("all sold", p.mine().bag.is_empty() and p.mine().beom == had + 150 * 25)
		else:
			ok("something on every rack", ["today", "friends", "later"].all(func(s): m.book.rail = s; return m.book.rack().size() > 5))
			var was: Dictionary = m.me.duplicate()
			m.book._try("top", "t_marine"); m.book._try("bottom", "b_satin")
			go.call(1.)
			ok("worn, not paid", m.P.fig.wears.top == "t_marine" and p.mine().beom == had and m.me == was)
			m.book.close()
			ok("back in what you came in", m.P.fig.wears.top == was.top and m.P.fig.wears.bottom == was.bottom)
			m.next_line(); m.next_line()
			m.pick(0)
			m.book._try("top", "t_marine"); m.book._try("shoes", "dowon")
			m.book._pay()
			go.call(1.)
			ok("bought what was tried on", p.mine().beom == had - 1700 - 1200 and m.me.top == "t_marine" and m.P.fig.wears.shoes == "dowon")
		m.book.close()
		ok("over the counter it goes", m.carry.busy())
		go.call(4.6)
		m.next_line(); m.next_line()
		ok("and back to the talk", m.talking and m.hud.picks.visible)
		m.end_talk()
	print("the wardrobe and the bag")
	m.doing("wardrobe")
	m.book.slot = "top"
	ok("only your own hangs here, and what everybody has from the first day", m.book.rack().map(func(r): return r[1]).filter(func(k): return not Figure.rail().get(k, {}).get("set")) == ["seungjun", "t_jacket", "t_marine"])
	m.book._try("top", "t_jacket")
	go.call(1.)
	m.book.close()
	ok("changed", m.me.top == "t_jacket" and m.P.fig.wears.top == "t_jacket" and not m.talking)
	p.add("carp", 61.)
	m.doing("bag")
	ok("the bag opens", m.book.visible and m.book.mode == "bag")
	m.hold_up("carp", 61.)
	go.call(1.2)
	ok("held up", m.sea.phase == "show" and m.nearest() == ["hook", "가방에 넣기"])
	m.doing("act")
	go.call(1.2)
	ok("put away, still one", m.P.act == "idle" and not m.sea.on and p.mine().bag.size() == 1 and p.mine().bag[0].n == 1)
	while p.room():
		p.mine().bag.append({k = "minnow", n = 20, cm = 9.})
	m.P.p = Vector2(60, -27)
	m.doing("fish")
	ok("a full bag: you may fish all the same", m.P.act == "fish" and m.sea.on)
	m.stop()
	var g := Purse.new() # what the museum was given is kept, and nonsense is not
	g.museum = {carp = "hohyeon", nothing_like_it = "minjae"}
	g.save("user://check-museum.json")
	var h := Purse.new()
	h.open("user://check-museum.json")
	ok("the museum is kept: %s" % [h.museum], h.museum == {"carp": "hohyeon"})
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://check-museum.json"))
	# an umbrella of another colour: tried, bought once, kept, changed in the wardrobe
	p.mine().beom = 700
	p.mine().bag.clear()
	m.open_book("brolly")
	ok("the stand by the door: %d of them" % m.book.rack().size(), m.book.visible and m.book.rack().size() == Brolly.KINDS.size() + 1)
	m.sky.rain = 0.
	go.call(.4)
	ok("you stand under it to choose", m.P.fig.parts.umbrella.visible)
	m.book._try("brolly", "mint2")
	go.call(1.)
	ok("tried on, not yours", m.P.fig.wears.brolly == "mint2" and m.me.brolly == "" and p.mine().beom == 700)
	m.book.close()
	go.call(.4)
	ok("back in the stand", m.P.fig.wears.brolly == "" and not m.P.fig.parts.umbrella.visible)
	m.open_book("brolly")
	m.book._try("brolly", "mint2")
	m.book._pay()
	ok("bought: %s left" % p.mine().beom, m.me.brolly == "mint2" and p.mine().beom == 0 and p.has("brolly", "mint2"))
	m.book._try("brolly", "navy")
	m.book._pay()
	ok("no money, no umbrella", m.me.brolly == "mint2" and not p.has("brolly", "navy"))
	m.book.close()
	go.call(.4)
	ok("still the one that was paid for", m.P.fig.wears.brolly == "mint2")
	m.open_book("wardrobe")
	m.book.slot = "brolly"
	m.book.draw_all()
	ok("the wardrobe has two: %s" % [m.book.rack()], m.book.rack() == [["brolly", ""], ["brolly", "mint2"]])
	m.book._try("brolly", "")
	m.book.close()
	ok("the yellow one again, for nothing", m.me.brolly == "" and m.P.fig.wears.get("brolly", "") in ["", "mint2"])
	p.mine().own.append("brolly:from_next_year")
	p.me = m.me
	p.save("user://check-brolly.json")
	var u := Purse.new()
	u.open("user://check-brolly.json")
	u.who = p.who
	ok("kept: %s" % [u.mine().own], "brolly:mint2" in u.mine().own and not "brolly:from_next_year" in u.mine().own)
	u.save("user://check-brolly.json")
	ok("one this game does not know is handed on", "from_next_year" in FileAccess.get_file_as_string("user://check-brolly.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://check-brolly.json"))
	ok("a friend's umbrella is seen as it is, an unknown one stays yellow", Mate.known(m, {brolly = "navy2"}).get("brolly") == "navy2" and not Mate.known(m, {brolly = "zebra"}).has("brolly"))
	print("problems ", bad)
	quit(bad)
