extends SceneTree
## The small field: when what is sown, the hoe, six squares and twelve, compost and the odd ones, and that the yard as it was before loses nothing (design paper 46).
##   godot --headless --path godot --script check_farm.gd
var bad := 0
var m
var p: Purse
var f: Field
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("  ok   " if yes else "PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func run(t: float) -> void:
	for i in ceili(t / .05):
		m.tick(.05)
func at(y: int, mo: int, d: int, h := 7.) -> void:
	Kst.pin = Kst.dawn(Kst.number(y, mo, d)) + 3600. * h
func bag(k: String) -> int:
	return p.mine().bag.reduce(func(a, q): return a + (q.n if q.k == k else 0), 0)
func to(q: Vector2, look: Vector2) -> void:
	m.stop()
	m.P.p = q
	m.P.v = 0.
	m.P.goal = null
	m.face(m.P, look)
	m.P.a = m.P.want
	run(.1)
func look_(q: Vector2, a: float) -> void: # the same without the time it takes
	m.P.p = q
	m.P.a = a
	m.P.want = a
func before(i: int) -> void: # in front of a square
	var s := Field.spot(f.page(), i)
	for k in 16:
		var q := s + Vector2.from_angle(k * PI / 8. + 1.3) * .62
		if Place.stand(q, .28):
			to(q, s)
			if f.ahead() == i:
				return
func give(k: String, n: int) -> void:
	for i in n:
		p.add(k, 0.)
func press(k: String) -> bool: # if that is what the button says now
	var o: Array = m.nearest()
	if o.is_empty() or o[0] != k:
		print("      (", k, " but ", o, ")")
		return false
	m.doing(k)
	return true

func _go() -> void:
	at(2027, 10, 5)
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	p = m.purse
	f = m.play.field
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.alone = 9999.
	p.mine().beom = 20000
	dates()
	old()
	lot()
	rows_()
	dung()
	late()
	each()
	paper()
	neighbours()
	print("problems ", bad)
	quit(1 if bad else 0)

func dates() -> void:
	print("what is sown when")
	var at_five := func(y: int, mo: int, d: int) -> Array:
		Kst.pin = Kst.dawn(Kst.number(y, mo, d)) - 60.
		var a := Play.on_sale()
		Kst.pin += 60.
		return [a, Play.on_sale()]
	var q: Array = at_five.call(2028, 3, 1)
	ok("peas from five o'clock on the first of March, not a minute before", not "pea" in q[0] and "pea" in q[1])
	ok("and after a leap day", Kst.number(2028, 3, 1) - Kst.number(2028, 2, 28) == 2)
	q = at_five.call(2027, 6, 1)
	ok("in June tomatoes for peas", "pea" in q[0] and not "tomato" in q[0] and "tomato" in q[1] and not "pea" in q[1])
	q = at_five.call(2027, 9, 1)
	ok("in September sweet potatoes and cabbage for tomatoes", "tomato" in q[0] and "sweetpotato" in q[1] and "cabbage" in q[1] and not "tomato" in q[1])
	q = at_five.call(2027, 12, 1)
	ok("in December what stands the cold: %s" % [q[1].slice(4)], "sweetpotato" in q[0] and q[1].slice(4) == [&"cabbage", &"spinach", &"scallion", &"pansy", "compost"])
	table()
	ok("the four of before on every day, and compost", range(0, 800).all(func(i): return Play.on_sale(Kst.number(2027, 1, 1) + i).slice(0, 4).map(func(k): return str(k)) == ["strawberry", "carrot", "radish", "pumpkin"] and Play.on_sale(Kst.number(2027, 1, 1) + i)[-1] == "compost"))
	at(2027, 10, 5)
	ok("the next day for peas is the first of March", Field.date(Field.next("pea")) == "3월 1일" and Field.next("cabbage") == Kst.day())
	ok("cabbage until the end of February, over the year", Field.date(SeedPage.until("cabbage")) == "2월 29일")
	var had: int = p.mine().beom
	ok("peas are not sold in October", not m.play.buy("pea") and bag("seed_pea") == 0 and p.mine().beom == had)
	Kst.pin = Kst.dawn(Kst.number(2027, 12, 1)) - 2.
	var l := Play.on_sale()
	Kst.pin += 4.
	ok("nor sweet potatoes by a page drawn before five", "sweetpotato" in l and not m.play.buy("sweetpotato") and p.mine().beom == had)
	at(2027, 10, 5)

## As it was agreed: seed, seed back, days, how many, again in, worth, the odd one, when, a flower.
const TABLE := {
	strawberry = [40, 20, 3, 4, 2, 130, "눈딸기", "", false], carrot = [30, 15, 3, 3, 0, 130, "갈래 당근", "", false], radish = [50, 25, 3, 2, 0, 180, "연두 무", "", false], pumpkin = [150, 70, 5, 1, 0, 620, "별골 호박", "", false],
	lettuce = [25, 10, 2, 3, 0, 90, "분홍 상추", "spring", false], potato = [40, 20, 3, 4, 0, 110, "자주 감자", "spring", false], pea = [45, 20, 3, 3, 0, 100, "다섯알 완두", "spring", false], wheat = [60, 30, 4, 4, 0, 140, "쌍이삭 밀", "spring", false],
	tomato = [70, 35, 4, 2, 3, 150, "노랑 토마토", "summer", false], pepper = [50, 25, 3, 3, 3, 120, "노을 고추", "summer", false], cucumber = [40, 20, 3, 3, 3, 110, "흰 오이", "summer", false], eggplant = [75, 35, 4, 2, 0, 190, "줄무늬 가지", "summer", false],
	corn = [80, 40, 4, 3, 0, 190, "알록 옥수수", "summer", false], watermelon = [240, 120, 7, 1, 0, 780, "달수박", "summer", false], sweetpotato = [55, 25, 4, 3, 0, 140, "보라 고구마", "autumn", false], sorghum = [55, 25, 4, 4, 0, 150, "흰 수수", "autumn", false],
	grape = [125, 60, 5, 3, 3, 180, "청포도", "autumn", false], cabbage = [90, 45, 5, 2, 0, 260, "노란 속배추", "autumn,winter", false], spinach = [35, 15, 3, 3, 0, 130, "붉은 줄기 시금치", "autumn,winter", false], scallion = [30, 15, 2, 2, 0, 110, "쌍대파", "autumn,winter", false],
	tulip = [50, 25, 3, 2, 0, 130, "겹튤립", "spring", true], sunflower = [70, 35, 4, 2, 0, 170, "갈색 해바라기", "summer", true], cosmos = [35, 15, 3, 3, 0, 90, "두빛 코스모스", "autumn", true], pansy = [45, 20, 3, 2, 0, 140, "눈테 팬지", "winter", true]}
func table() -> void:
	var eat := TABLE.keys().filter(func(k): return not TABLE[k][8])
	ok("twenty to eat and four flowers, counted apart", eat.size() == 20 and TABLE.size() == 24 and Play.CROPS.size() == 24 and Play.CROPS.keys().all(func(k): return TABLE.has(k) and Play.CROPS[k].has("flower") == TABLE[k][8]))
	for k in TABLE:
		var t: Array = TABLE[k]
		var c: Dictionary = Play.CROPS[k]
		ok("%s: %s, %s" % [k, Goods.about(k).name, t[7] if t[7] else "all year"], [c.price, int(Goods.about("seed_" + k).sell), c.days, c.n, c.again, int(Goods.about(k).sell)] == t.slice(0, 6) and ",".join(c.get("when", [])) == t[7] and Field.ODD[k][0] == t[6]
			and range(0, 800).all(func(i): return Field.season(k, Kst.number(2027, 1, 1) + i) == (t[7] == "" or Racks.term(Kst.number(2027, 1, 1) + i) in t[7].split(",")))
			and ["p_" + k, "v_" + k, k].all(func(g): return ResourceLoader.exists("res://goods/%s.scn" % g)) and (Field.FRUIT[k][0] == "" or ResourceLoader.exists("res://goods/%s.scn" % Field.FRUIT[k][0])))
		ok("%s: no seed is worth more back than it cost, and a plant always gives more than its seed" % k, t[1] < t[0] and t[3] * t[5] > t[0])

## Each of them once round: sown on its first day, ripe on its day and not before, as many as agreed, one more for the water, the odd one for the compost, and again or not.
func each() -> void:
	print("each of them once round")
	for k in TABLE:
		var t: Array = TABLE[k]
		at(2027, {"spring": 3, "summer": 6, "autumn": 9, "winter": 12, "": 5}[t[7].get_slice(",", 0)], 1)
		p.mine().crops = []
		p.mine().bag = []
		f.own().more = {}
		f.own().odd = []
		m.play.lay()
		give("seed_" + k, 1)
		before(0)
		var did := press("sow")
		run(3.)
		if p.mine().crops.size() != 1:
			ok("%s: sown" % k, false)
			continue
		f.own().more[Field.key(p.mine().crops[0])] = 1
		p.mine().crops[0][4] = true
		Kst.pin += 86400. * (t[2] - 1)
		m.play.lay()
		var early: bool = m.play.ripe(p.mine().crops[0])
		Kst.pin += 86400.
		m.play.lay()
		before(0)
		did = press("harvest") and did
		run(3.5)
		var left: Array = p.mine().crops
		ok("%s: %d on day %d, the odd one found, %s" % [k, bag(k), t[2], "and again" if t[4] else "and bare earth"], did and not early and bag(k) == t[3] + 1 and f.page().odd.size() == 1 and k in f.page().odd and f.page().more.is_empty() and (left.is_empty() if t[4] == 0 else left.size() == 1 and left[0][3] == Kst.day() - t[2] + t[4]))

func old() -> void:
	print("a yard of before")
	ok("nobody has a field unasked", not p.mine().has("farm"))
	var h: Dictionary = m.haul.home("dowon")
	give("seed_carrot", 17)
	var n := 0
	for i in 600:
		var q := Vector2(h.x, h.z) + Vector2.from_angle(i * 2.4) * (3.6 + i * .012)
		if n >= 16 or not Place.stand(q, .3):
			continue
		to(q, q + Vector2(0, 1))
		if m.play.bare() != Vector2.INF:
			m.play.sow()
			run(2.6)
			n += 1
	ok("sixteen are sown anywhere: %d" % p.mine().crops.size(), p.mine().crops.size() == 16 and bag("seed_carrot") == 1)
	m.play.sow()
	run(2.6)
	ok("the seventeenth costs no seed", p.mine().crops.size() == 16 and bag("seed_carrot") == 1)
	var q: Array = p.mine().crops[0]
	q[3] -= 3
	to(Vector2(q[1], q[2]) + Vector2(.45, 0), Vector2(q[1], q[2]))
	m.play.harvest(0)
	run(3.)
	ok("나세라 will hear of it", f.page().fresh and not f.page().hoe and p.mine().crops.size() == 15)
	ok("nobody else asks", f.opening("gwen").is_empty() and f.opening("nasera").size() == 2)
	var r: Dictionary = m.bond.of("nasera")
	r.n = 20
	r.met = Purse.day() - 30
	r.hi = Purse.day()
	r.last = Purse.day()
	for k in ["hello", "known", "14", "30", "60", "100", "invited", "heart"]:
		r.said[k] = Purse.day() - 1
	m.talk_to(m.crowd.filter(func(v): return v.who == "nasera")[0])
	var said := ""
	for i in 12: # up to the choices
		if m.hud.picks.visible:
			break
		said += m.full + " "
		m.next_line()
	ok("she says it: " + said, "괭이" in said)
	var l: Array = m.shown.map(func(v): return v[1])
	ok("나세라 does, and there are two answers: %s" % [m.shown], "hoe_yes" in l and "hoe_no" in l)
	m.pick(l.find("hoe_no"))
	run(.5)
	m.end_talk()
	run(.5)
	ok("no is an answer: nothing changes, and she does not ask again", not f.page().hoe and f.opening("nasera").is_empty() and p.mine().crops.size() == 15)
	f.get_hoe()
	ok("from the book in the shop it is to be had any day", f.page().hoe and f.stand != Vector2.INF and f.hoe != null)

func lot() -> void:
	print("six squares")
	var keep: Array = p.mine().crops.duplicate(true)
	to(f.stand + Vector2(.3, .3), f.stand)
	ok("the hoe by the letter box: %s" % [m.nearest()], press("f_hoe") and f.on)
	run(.2)
	ok("over the shoulder", m.P.fig.tool_k == "hoe" and f.hoe == null)
	# wherever it says yes there is room, and a yard full of carrots says why not
	var h: Dictionary = m.haul.home("dowon")
	var yes := 0
	var no := {}
	var wrong := ""
	for i in 500:
		var q := Vector2(h.x, h.z) + Vector2.from_angle(i * 2.4) * .42 * sqrt(i)
		if not Place.stand(q, .28) or not m.haul.in_yard("dowon", q, 1.):
			continue
		for a in 4:
			look_(q, a * PI / 2.)
			f.turned = i % 4
			var t := f.offer()
			if t[0] == "f_mark":
				yes += 1
				var w := f.wish()
				for s in Field.squares(w):
					var c := Field.spot(w, s)
					if not Place.stand(c, .1) or keep.any(func(v): return Vector2(v[1], v[2]).distance_to(c) < .42) or Haul.on_road(c, .1):
						wrong = "%s" % c
			else:
				no[t[1].get_slice(".", 0)] = true
	print("      ", yes, " places, and not for: ", no.keys())
	ok("a place beside fifteen carrots, none of them in a square " + wrong, yes > 0 and wrong == "")
	ok("a reason for every no", no.size() >= 2)
	p.mine().crops = []
	m.play.lay()
	var at_: Vector2
	var found := false
	for i in 900:
		if found:
			break
		var q := Vector2(h.x, h.z) + Vector2.from_angle(i * 2.4) * .3 * sqrt(i)
		if Place.stand(q, .28) and m.haul.in_yard("dowon", q, 1.):
			for a in 8:
				look_(q, a * PI / 4.)
				for t in 4:
					f.turned = t
					if f.offer() and f.offer()[0] == "f_mark":
						f.own().merge(f.wish(), true)
						var big := f.wider()
						f.own().at = []
						if big and not found:
							found = true
							at_ = q
							press("f_mark")
							break
				if found:
					break
	ok("laid out", found and f.page().at.size() == 2 and f.page().tilled.is_empty())
	before(1)
	var o: Array = m.nearest()
	ok("one square is turned over: %s" % [o], press("f_till"))
	run(.35)
	ok("not before the clod goes over", f.page().tilled.is_empty())
	run(1.)
	ok("then it is, that one and no other: %s" % [f.page().tilled], f.page().tilled == [1])
	before(1)
	ok("once only", m.nearest()[0] != "f_till")
	# stopped half way
	before(0)
	press("f_till")
	run(.2)
	m.stop()
	run(1.)
	ok("walking away before that leaves the grass", f.page().tilled == [1])
	f.held = true
	before(0)
	press("f_till")
	run(5.)
	f.held = false
	run(1.5)
	ok("kept down, the row and not the next one: %s" % [f.page().tilled], f.page().tilled == [0, 1, 2])
	for i in [4, 5, 6]:
		before(i)
		press("f_till")
		run(1.4)
	ok("all six: %s" % [f.page().tilled], f.page().tilled == [0, 1, 2, 4, 5, 6])
	ok("the yard's things keep off it", f.tiles.all(func(t): return not t.visible) and m.haul.all.filter(func(it): return it.who == "dowon" and it.k == "stool").all(func(it): return not m.haul.fits(it, Field.spot(f.page(), 1), 0.)))
	# taken back, and turned over again
	f.what = 1
	before(6)
	ok("back to grass", press("f_cover"))
	run(1.4)
	ok("one less", f.page().tilled == [0, 1, 2, 4, 5])
	f.what = 0
	before(6)
	press("f_till")
	run(1.4)
	ok("and again", f.page().tilled.size() == 6)
	f.what = 2
	before(1)
	ok("then it can be twelve: %s" % [m.nearest()], press("f_widen"))
	var t: Array = f.page().tilled
	ok("the six stay where they are: %s" % [t], f.page().n == 1 and Field.squares(f.page()).size() == 12 and t.size() == 6)
	f.held = true
	for r in 3:
		for c in 4:
			if not c + r * 4 in f.page().tilled:
				before(c + r * 4)
				press("f_till")
				run(7.)
	f.held = false
	ok("twelve turned over: %d" % f.page().tilled.size(), f.page().tilled.size() == 12)
	m.play.empty() # X
	run(.2)
	ok("empty hands", not f.on and m.P.fig.tool_k == "" and f.hoe != null)

func rows_() -> void:
	print("sown in rows")
	p.mine().bag = []
	give("seed_sweetpotato", 5)
	give("seed_pea", 2)
	f.held = true
	before(0)
	ok("only what is sown now", m.play.sowable() == ["seed_sweetpotato"])
	press("sow")
	run(14.)
	f.held = false
	run(3.)
	var l: Array = p.mine().crops
	ok("four in a row with the key kept down: %d" % l.size(), l.size() == 4 and bag("seed_sweetpotato") == 1)
	ok("in the middle of their squares", range(4).all(func(i): return f.plant(i) >= 0 and Vector2(l[f.plant(i)][1], l[f.plant(i)][2]).distance_to(Field.spot(f.page(), i)) < .02))
	before(4)
	press("sow")
	run(3.)
	ok("one press, one seed", l.size() == 5 and bag("seed_sweetpotato") == 0)
	before(5)
	var o: Array = m.play.offer_near()
	ok("seeds for another season wait and say when: %s" % [o], o and o[0] == "wait_seed" and "3월 1일" in o[1])
	m.doing("wait_seed")
	run(1.)
	ok("and stay in the bag", bag("seed_pea") == 2 and l.size() == 5)
	f.held = true
	before(3)
	ok("watering goes along the row", press("water"))
	run(14.)
	f.held = false
	run(3.)
	ok("four of five: %d" % l.filter(func(q): return q[4]).size(), l.filter(func(q): return q[4]).size() == 4)
	before(0)
	m.play.water(m.play.target())
	run(3.)
	ok("twice changes nothing", l.filter(func(q): return q[4]).size() == 4)

func dung() -> void:
	print("compost")
	p.mine().bag = []
	p.mine().crops = []
	f.own().more = {}
	m.play.lay()
	var had: int = p.mine().beom
	give("seed_carrot", 1)
	ok("bought at the counter", m.play.buy("compost") and p.mine().beom == had - 30 and bag("compost") == 1)
	give("compost", 2)
	before(0)
	press("sow")
	run(3.)
	before(0)
	ok("water first", press("water"))
	run(3.)
	before(0)
	var o: Array = m.nearest()
	ok("then it says what will come: %s" % [o], o and o[0] == "feed" and "갈래 당근이" in o[1])
	press("feed")
	run(.6)
	m.stop()
	run(1.)
	ok("walking away in between costs nothing", bag("compost") == 3 and not f.fed(p.mine().crops[0]))
	before(0)
	press("feed")
	run(2.5)
	ok("a handful, once", bag("compost") == 2 and f.fed(p.mine().crops[0]))
	before(0)
	ok("no second for the same one", m.play.offer_near().is_empty() or m.play.offer_near()[0] != "feed")
	at(2027, 10, 8)
	m.play.lay()
	# a full bag
	p.mine().bag = range(Purse.POCKETS).map(func(i): return {k = "compost", n = Purse.PILE, cm = 0.})
	before(0)
	press("harvest")
	run(3.)
	ok("a full bag: it stays, and so does its compost", p.mine().crops.size() == 1 and f.fed(p.mine().crops[0]) and f.page().odd.is_empty())
	p.mine().bag = []
	before(0)
	press("harvest")
	run(.5)
	m.play.harvest(0)
	run(3.)
	ok("four carrots, no more for the compost: %d" % bag("carrot"), bag("carrot") == 4 and p.mine().crops.is_empty())
	ok("the forked one is known, and no note is left: %s %s" % [f.page().odd, f.page().more], f.page().odd == ["carrot"] and f.page().more.is_empty())
	ok("found once", f.took(["carrot", 1., 2., 3, true]) == [false, false])
	for k in Play.CROPS: # each of them has one
		var s := Field.spot(f.page(), 0)
		p.mine().crops = [[k, s.x, s.y, Kst.day() - 9, false]]
		f.own().more = {Field.key(p.mine().crops[0]): 1}
		m.play.lay()
		var b: Node3D = m.play.beds[0]
		ok("%s: %s is to be seen" % [k, Field.ODD[k][0]], b.find_children("*", "MeshInstance3D", true, false).size() >= 2 and ResourceLoader.exists("res://goods/%s.scn" % Play.held_(k, true)) and (Field.FRUIT[k][0] == "" or ResourceLoader.exists("res://goods/%s.scn" % Field.FRUIT[k][0])))
	# all of it once: six squares of carrots with everything
	p.mine().crops = []
	p.mine().bag = []
	f.own().more = {}
	var beom: int = p.mine().beom
	var n := 0
	for i in 6:
		p.mine().beom -= 30 + 30
		var s := Field.spot(f.page(), i)
		p.mine().crops.append(["carrot", s.x, s.y, Kst.day() - 3, true])
		f.own().more[Field.key(p.mine().crops[-1])] = 1
	m.play.lay()
	for i in 6:
		before(i)
		n += int(press("harvest"))
		run(3.)
	var got: int = bag("carrot") * int(Goods.about("carrot").sell)
	ok("six with water and compost: %d carrots, %d, and %d is left of it" % [bag("carrot"), got, got + p.mine().beom - beom], n == 6 and bag("carrot") == 24 and got == 3120 and got + p.mine().beom - beom == 2760)

func late() -> void:
	print("when the season is over")
	p.mine().crops = []
	p.mine().bag = []
	f.own().more = {}
	at(2028, 8, 30)
	give("seed_tomato", 1)
	give("compost", 1)
	m.play.lay()
	before(0)
	press("sow")
	run(3.)
	before(0)
	m.play.water(m.play.target())
	run(3.)
	before(0)
	press("feed")
	run(3.)
	at(2028, 9, 3)
	m.play.lay()
	before(0)
	var o: Array = m.nearest()
	ok("sown on the thirtieth of August it is ripe in September, and says so: %s" % [o], o[0] == "harvest" and "정리" in o[1])
	press("harvest")
	run(3.)
	ok("three tomatoes, and then bare earth", bag("tomato") == 3 and p.mine().crops.is_empty() and f.soil(0) and "tomato" in f.page().odd)
	at(2028, 7, 1)
	give("seed_tomato", 1)
	before(0)
	press("sow")
	run(3.)
	f.own().more[Field.key(p.mine().crops[0])] = 1
	at(2028, 7, 5)
	before(0)
	press("harvest")
	run(3.)
	ok("in July it bears again in three days, without the compost of the last time", p.mine().crops.size() == 1 and p.mine().crops[0][3] == Kst.day() - 1 and not f.fed(p.mine().crops[0]))
	# five in the morning in between
	p.mine().crops = []
	p.mine().bag = []
	m.play.lay()
	Kst.pin = Kst.dawn(Kst.number(2028, 9, 1)) - .5
	give("seed_tomato", 2)
	before(0)
	press("sow")
	Kst.pin += 1.
	run(3.)
	ok("five o'clock with the seed in your fingers: it stays a seed", p.mine().crops.is_empty() and bag("seed_tomato") == 2)
	Kst.pin = Kst.dawn(Kst.number(2028, 8, 20)) - 300.
	before(0)
	press("sow")
	run(3.)
	var d: int = p.mine().crops[0][3]
	Kst.pin += 600.
	ok("sown five minutes before five it is a day old at five", d == Kst.day() - 1)

func paper() -> void:
	print("on paper")
	var was: Dictionary = p.mine().duplicate(true)
	p.mine().farm.sprinkler = 3 # from a newer game
	p.save("user://check_farm.json")
	var back := Purse.new()
	ok("opened", back.open("user://check_farm.json") == "ok")
	var mine: Dictionary = back.all.dowon
	ok("read back as it was", JSON.stringify(mine.farm) == JSON.stringify(was.farm) and JSON.stringify(mine.crops) == JSON.stringify(was.crops))
	back.save("user://check_farm.json")
	ok("what a newer game wrote is handed on", FileAccess.get_file_as_string("user://check_farm.json").contains("sprinkler"))
	p.mine().farm.erase("sprinkler")
	for o in [null, 3, "x", [], {at = 3}, {at = [1]}, {at = ["a", 2]}, {at = [NAN, 2.]}, {at = [1, 2], a = "x"}, {at = [1, 2], tilled = {}}, {tilled = [1, 2]}, {more = [], odd = {}}, {at = [1, 2], n = 99, tilled = [0, 0, -1, 55, "c", 2]}]:
		var c := Field.clean(o)
		if c.keys() != Field.blank().keys() or not c.tilled.all(func(i): return i in Field.squares(c)) or c.tilled.any(func(i): return c.tilled.count(i) > 1):
			ok("nonsense: %s gives %s" % [o, c], false)
	ok("nonsense is read as nothing", true)

func neighbours() -> void:
	print("seen by a friend")
	var s := Field.spot(f.page(), 0)
	p.mine().crops = [["cabbage", s.x, s.y, Kst.day() - 9, true], ["carrot", s.x + 1.9, s.y, Kst.day(), false]]
	f.own().more = {Field.key(p.mine().crops[0]): 1}
	var page := {size = 0, crops = p.mine().crops.duplicate(true), odd = [0], farm = {at = f.page().at, a = f.page().a, n = 1, tilled = [0, 1, 2]}}
	page.crops.insert(0, ["moonmelon", s.x, s.y, 3, true]) # from a newer game
	page.odd = [1]
	var c: Dictionary = m.homes.clean("dowon", page)
	ok("the field and the odd one, past what this game does not know: %s" % [c.odd], c.farm.tilled == [0, 1, 2] and c.crops.size() == 2 and c.odd == [0])
	ok("nonsense about it is left out", not m.homes.clean("dowon", {farm = {at = [9999., 0.], a = 0., n = 0, tilled = [0]}}).has("farm") and m.homes.clean("dowon", {odd = "x", crops = 3}).odd == [])
	m.become("hohyeon")
	f = m.play.field
	m.homes.seen.dowon = c
	m.play.lay_for("dowon")
	ok("rows, pegs and plants in the neighbour's yard", f.others.dowon.size() == 3 + 4 and m.play.others.dowon.size() == 2)
	ok("and nothing of it is yours", not p.mine().has("farm") and f.mine.is_empty() and f.hoe == null)
	m.homes.seen.erase("dowon")
	m.play.lay_for("dowon")
	ok("gone when they are not known", f.others.dowon.is_empty())
