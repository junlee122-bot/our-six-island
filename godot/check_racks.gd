extends SceneTree
## What is sold where on which day, what is not sold anywhere, and that nothing can be had past the counter (design paper 46).
##   godot --headless --path godot --script check_racks.gd
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("  ok   " if yes else "PROBLEM ", what)
func _init() -> void:
	Kst.pin = Kst.dawn(Kst.number(2027, 7, 10)) + 3600. * 7
	var g := Figure.rail()
	print("by the calendar")
	ok("the seasons turn on the first of March, June, September and December", [[2, 28, "winter"], [3, 1, "spring"], [5, 31, "spring"], [6, 1, "summer"], [8, 31, "summer"], [9, 1, "autumn"], [11, 30, "autumn"], [12, 1, "winter"]].all(func(q): return Racks.term(Kst.number(2027, q[0], q[1])) == q[2]))
	ok("at five in the morning, not at midnight", [Kst.dawn(Kst.number(2027, 9, 1)) - 1., Kst.dawn(Kst.number(2027, 9, 1))].map(func(t): Kst.pin = t; return Racks.term()) == ["summer", "autumn"])
	ok("and when a season comes back", Racks.till("spring", Kst.number(2027, 12, 5)) == Kst.number(2028, 3, 1) and Racks.till("winter", Kst.number(2027, 12, 5)) == Kst.number(2027, 12, 5))
	Kst.pin = Kst.dawn(Kst.number(2027, 7, 10)) + 3600. * 7
	var kinds := {}
	for k in g:
		kinds[Racks.sold(k)] = kinds.get(Racks.sold(k), 0) + 1
	print("  made so far: ", kinds)
	ok("forty-two from the start, eight that are always there", kinds.first == 42 and kinds.always == 8)
	ok("every piece has a place", kinds.keys().all(func(k): return k in ["first", "always", "shoes", "gift"] or k in Racks.TERM))
	ok("a present has somebody whose it is and no price; anything else has a price", g.keys().all(func(k): return (Racks.sold(k) == "gift") == (Racks.from(k) != "") and (Racks.sold(k) not in ["gift"] or Cast.has(Racks.from(k)) and int(g[k].price) == 0) and (Racks.sold(k) in ["gift", "first"] or int(g[k].price) > 0)))
	var wrong := ""
	var often := {}
	for i in 800:
		var d := Kst.number(2027, 1, 1) + i
		var l := Racks.clothes(d)
		var t := Racks.lamps(d)
		var n := 8 + mini(2, Racks.of("shoes").size()) + mini(4, Racks.of(Racks.term(d)).size())
		if l.size() != n or l.any(func(k): return l.count(k) > 1) or t.any(func(k): return not k in l or t.count(k) > 1):
			wrong = "%d: %s %s" % [i, l, t]
		if (l + t).any(func(k): return Racks.sold(k) in ["gift", "first", ""] or Racks.sold(k) in Racks.TERM and Racks.sold(k) != Racks.term(d)):
			wrong = "%d has what it should not" % i
		if not Racks.lamps(d + 1).any(func(k): return k in t):
			wrong = "%d: nothing stays" % i
		for k in l:
			often[k] = often.get(k, 0) + 1
	ok("eight, two and four; at the lantern shop four of these, one of yesterday's stays; 800 days. " + wrong, wrong == "")
	ok("everything that is for sale does come round", g.keys().filter(func(k): return not Racks.sold(k) in ["gift", "first"] and not often.has(k)).is_empty())
	ok("words for when it can be had: %s, %s, %s" % [Racks.when("t_halfcoat"), Racks.when("t_vb13a"), Racks.when("t_marine")], Racks.when("t_halfcoat") == "겨울에 돌아와요" and Racks.when("t_vb13a") == "차롱의 선물" and Racks.when("t_marine") == "")
	print("at the counter, in July")
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	var p: Purse = m.purse
	p.mine().beom = 100000
	for k in g:
		if Racks.sold(k) == "gift" and (p.has(g[k].slot, k) or p.buy({g[k].slot: k}) != -2 or p.buy({g[k].slot: k}, "goods") != -2):
			ok("a present is not owned and not sold: " + k, false)
	ok("no winter coat in July", p.buy({top = "t_halfcoat"}) == -2)
	ok("not one of two when the other is not there", p.buy({top = "t_halfcoat", bottom = "b_denim"}) == -2 and p.mine().own.is_empty())
	ok("nothing in the wrong place", p.buy({top = "b_denim"}) == -2 and p.buy({top = "t_marine"}, "harbor") == -2)
	ok("what somebody else wore first only at the clothes shop", p.buy({top = "dowon"}, "goods") == -2)
	ok("everybody's clothes cost nothing", p.buy({top = Racks.of("first").filter(func(k): return g[k].slot == "top")[0]}) == 0)
	ok("and nothing was paid", p.mine().beom == 100000)
	m.open_book("goods")
	m.book.trial = {top = "t_barn"}
	m.book._pay()
	ok("the lantern shop sells only its four", p.mine().beom == 100000 and not p.has("top", "t_barn"))
	m.book.close()
	m.open_book("clothes")
	for t in ["today", "friends", "later", "looks"]:
		m.book.rail = t
		m.book.draw_all()
		if t != "looks":
			ok("a page is drawn: %s, %d" % [t, m.book.rack().size()], m.book.rack().size() > 0 and (t == "later") == m.book.rack().any(func(r): return not r[1] in m.FRIENDS and not Racks.may(r[1], "clothes")))
	ok("the book of looks: %d of which every piece is made" % Racks.looks().size(), Racks.looks().size() >= 6)
	var some: Dictionary = Racks.looks().filter(func(q): return Racks.sold(q.top) == "gift")[0]
	m.book._look(some)
	for i in 40:
		m.tick(.033)
	ok("a present may be tried on, and is not got by it", m.P.fig.wears.top == some.top and not p.has("top", some.top) and not m.me.top == some.top)
	var left: Dictionary = p.sells(m.book.trial, "clothes")
	m.book._pay()
	ok("paid for what is there today, no more", p.mine().beom == 100000 - p.cost({}) - left.keys().reduce(func(s, k): return s + (0 if g[left[k]].get("set") else int(g[left[k]].price)), 0) and not p.has("top", some.top) and m.me.top != some.top)
	ok("and what was only tried on hangs there again", m.P.fig.wears.top == m.me.top)
	m.book.close()
	# five o'clock while you look
	Kst.pin = Kst.dawn(Kst.number(2027, 7, 11)) - 5.
	m.open_book("clothes")
	m.book._try("top", "t_marine")
	var had: int = p.mine().beom
	Kst.pin += 10.
	m.book._pay()
	ok("five o'clock has come: nothing is paid, the rack is drawn anew", p.mine().beom == had and m.book.visible and m.book.hung == Purse.day() and m.book.trial.get("top") == "t_marine")
	m.book._pay()
	ok("and then it is", p.mine().beom == had - 1700 and p.has("top", "t_marine"))
	m.book.close()
	Kst.pin += 3600. * 180 * 24
	ok("yours in any season", p.has("top", "t_marine") and m.me.top == "t_marine")
	print("seeds and the harvest")
	var go := func(s: float) -> void:
		var t := 0.
		while t < s:
			m.tick(.033)
			t += .033
	go.call(1.)
	m.go(Shop.base("seed") + Vector2(-1.74, -1.9))
	go.call(.1)
	p.mine().beom = 40
	m.doing("seed_strawberry")
	p.mine().beom = 10
	go.call(1.6)
	ok("money is looked at again when the packet is handed over", p.mine().beom == 10 and not p.mine().bag.any(func(q): return q.k == "seed_strawberry"))
	var h: Dictionary = m.haul.home(m.me.who)
	m.go(Vector2(-30, 30))
	var row := func(k: String) -> Array: return [k, h.x + 4., h.z + 4., Purse.day() - 9, true]
	var n := func(k: String) -> int: return p.mine().bag.reduce(func(s, q): return s + (q.n if q.k == k else 0), 0)
	for k in ["carrot", "strawberry"]:
		for how in ["another page comes", "pressed twice", "gone from the other page"]:
			p.mine().bag = []
			p.mine().crops = [row.call(k)]
			m.play.lay()
			m.play.harvest(0)
			if how == "pressed twice":
				m.play.harvest(0)
			else:
				p.all[p.who] = p.mine().duplicate(true)
			if how == "gone from the other page":
				p.mine().crops = []
			go.call(3.)
			var want: int = 0 if how == "gone from the other page" else Play.CROPS[k].n + 1
			ok("%s, %s: %d taken" % [k, how, n.call(k)], n.call(k) == want and p.mine().crops.size() == (1 if Play.CROPS[k].again and Field.season(k) and want else 0) and not p.mine().crops.any(func(q): return m.play.ripe(q)))
	print("what an older game cannot make")
	m.me.hung = {}
	p.mine().own = ["top:t_marine"]
	m._hung({top = "t_from_later"})
	ok("is remembered", m.me.hung == {top = ["t_from_later", m.me.top]})
	var d: Dictionary = m.me.duplicate(true)
	d.hung = {top = ["t_marine", "seungjun"]}
	m.me = m.own("seungjun")
	m._hung(d)
	ok("and put on again once it is known", m.me.top == "t_marine")
	m.me = m.own("seungjun")
	m.me.top = Racks.of("first").filter(func(k): return g[k].slot == "top")[0]
	m._hung(d)
	ok("not when they have changed meanwhile", m.me.top != "t_marine" and not m.me.has("hung"))
	print("problems ", bad)
	quit(1 if bad else 0)
