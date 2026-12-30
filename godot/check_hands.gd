extends SceneTree
## godot --headless --path godot --script check_hands.gd : pick up a day's things, give everything to everybody, sell, buy
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		if bad < 25:
			print("BAD ", what)

func _init() -> void:
	_go.call_deferred()

func run(m, s: float) -> void:
	for i in int(s / .04):
		m.tick(.04, false)
func count(m) -> int:
	return m.purse.mine().bag.reduce(func(n, q): return n + q.n, 0)

func _go() -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.purse.all.erase(m.me.who)
	m.carry.of = ""
	m.carry.lay()
	# what lies about, for twenty days and two friends: enough of each, on dry ground
	var least := 99
	for d in 20:
		for w in ["seungjun", "minseo"]:
			var l := Goods.today(d, w)
			least = mini(least, l.size())
			for k in Goods.KINDS:
				ok("day %d: no %s" % [d, k], l.any(func(q): return q[0] == k))
	print("things a day, at least ", least)
	ok("the same all day", Goods.today(9, "dowon") == Goods.today(9, "dowon"))
	ok("not the same for all", Goods.today(9, "dowon") != Goods.today(9, "minjae"))
	# all of today's, one after another
	var all: int = m.carry.lying.size()
	var hand := 0.
	for i in m.carry.lying.keys():
		var n: Node3D = m.carry.lying[i]
		var at := Vector2(n.position.x, n.position.z)
		var from := at
		for a in 8:
			from = at + Vector2.from_angle(a * PI / 4) * .8
			if Place.stand(from):
				break
		m.P.p = from
		m.P.hop = {}
		m.tick(.04, true)
		ok("offered", m.nearest().size() == 2 and m.nearest()[0] == "pick" or m.neighbour().size() > 0)
		m.doing("pick")
		run(m, .5)
		hand = maxf(hand, n.global_position.distance_to(m.P.fig.palm("R")))
		run(m, 1.1)
		ok("picked %s" % n, not m.carry.lying.has(i))
	ok("all in the bag: %d of %d" % [count(m), all], count(m) == all)
	ok("in the hand, not beside it: %.2f" % hand, hand < .09)
	m.carry.of = ""
	m.carry.lay()
	ok("they do not grow back today", m.carry.lying.is_empty())
	# walking off half way
	m.purse.mine().found = [0, []]
	m.carry.of = ""
	m.carry.lay()
	var had := count(m)
	var k0: Array = m.carry.lying.keys()
	for q in [[.2, 0], [.6, 1]]:
		var n: Node3D = m.carry.lying[k0[q[1]]]
		m.P.p = Vector2(n.position.x, n.position.z) + Vector2(.5, 0)
		m.carry.grab(k0[q[1]])
		run(m, q[0])
		m.stop()
		run(m, 1.5)
		ok("broken off at %.1f" % q[0], count(m) == had + (1 if q[0] > .4 else 0) and m.carry.lying.has(k0[q[1]]) == (q[0] < .4) and m.P.fig.clip == "")
		had = count(m)
	# a full bag
	m.purse.mine().bag = []
	for i in Purse.POCKETS:
		m.purse.mine().bag.append({k = "carp", n = 20, cm = 40.})
	ok("full", not m.carry.grab(m.carry.lying.keys()[0]))
	# presents: every kind to everybody
	var given := 0
	var moods := {love = 0, like = 0, hate = 0}
	for p in [{who = "gabung", p = m.G.p}] + m.crowd:
		if not Talk.WORDS.has(p.who):
			continue
		var loves: Array = Goods.LOVE.get(p.who, ["shell"])
		var hates: Array = Goods.HATE.get(p.who, [])
		for k in [loves[0], hates[0] if hates else "cone"]:
			m.purse.mine().bag = [{k = k, n = 2, cm = 30.}]
			var at: Vector2 = m.G.p if p.who == "gabung" else p.p
			for a in 8:
				m.P.p = at + Vector2.from_angle(a * PI / 4) * 1.4
				if Place.stand(m.P.p):
					break
			m.G.wait = 99.
			m.talk()
			if not m.talking or m.mate.who != p.who:
				m.end_talk() if m.talking else null
				continue
			m.open_book("gift")
			ok("the bag opens", m.book.visible)
			m.give(0)
			ok("on its way", m.carry.busy() and not m.book.visible)
			run(m, 1.2)
			var gap: float = m.carry.deals[0].item.global_position.distance_to(m.mate.fig.palm()) if m.carry.busy() else 0.
			run(m, 1.6)
			ok("%s has %s (%.2f)" % [p.who, k, gap], not m.carry.busy() and m.carry.kept != null and m.full == Goods.thanks(p.who, k, "승준") and gap < .16)
			moods[Goods.taste(p.who, k)] += 1
			ok("one fewer", count(m) == 1)
			m.end_talk()
			ok("hands down", m.carry.kept == null and m.mate.fig.clip == "" and m.P.fig.clip == "")
			run(m, .3)
			given += 1
	# over the counter and back
	for p in m.crowd:
		if p.who == "thresh":
			m.purse.mine().bag = [{k = "apple", n = 1, cm = 0.}]
			m.P.p = p.p + Vector2(0, 1.4)
			m.talk()
			m.open_book("sell")
			m.book._sell(1)
			m.book.close()
			run(m, 4.4)
			ok("a pouch in your hands", m.carry.keeper == m.P.fig and m.hud.box.visible)
			m.end_talk()
	# kept over a night
	m.purse.mine().bag = [{k = "glass", n = 3, cm = 0.}]
	m.purse.save("user://hands_test.json")
	var again := Purse.new()
	again.open("user://hands_test.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://hands_test.json"))
	ok("kept", again.mine().bag == m.purse.mine().bag and again.found() == m.purse.found())
	print("picked ", all, " given ", given, " ", moods, " problems ", bad)
	quit(int(bad > 0))
