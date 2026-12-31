extends SceneTree
## godot --headless --path godot --script check_cards.gd [-- table, only the gathering and the soot] : sits down, plays whole matches to the end, gets up in every way there is
var m
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		print("BAD ", what)
func pass_(s: float) -> void:
	for i in int(s / .05):
		m.tick(.05, false)
func _initialize() -> void:
	_go.call_deferred()
func key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	m.cards.input(e)
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	var C: CardTable = m.cards
	m.choose("day", "clear", true)
	m.go(m.shop.mats.tavern)
	pass_(.3)
	C.sit()
	ok("by day it is practice", C.on)
	var finish := func() -> void:
		var k := 0
		while C.v.phase != "over" and k < 6000:
			C._move(LiarsBar.advance(C.g) if LiarsBar.actor(C.g) < 0 else LiarsBar.act(C.g, LiarsBar.actor(C.g), LiarsBar.bot(LiarsBar.view(C.g, LiarsBar.actor(C.g)))))
			pass_(.05)
			k += 1
	key(KEY_P)
	var kept := func() -> String: # the season's sheet may be laid out; nothing may stand on it
		var c: Dictionary = m.purse.cards
		return "%s %s %s" % [c.get("n", 0), c.get("l", {}), c.get("f", {})]
	var was: String = kept.call()
	ok("with the residents", C.practice and C.v.phase == "play")
	m.choose("dusk", "clear", true)
	finish.call()
	ok("nothing is written down, and no soot goes home with you, whatever the hour is by then", kept.call() == was and C.soot == 0. and C.board.visible)
	key(KEY_ENTER)
	ok("the next one is an evening's", not C.practice and C.v.phase == "play")
	m.choose("day", "clear", true)
	finish.call()
	ok("dealt in the evening it counts, though the sun is up", C.v.phase == "over" and kept.call() != was and C.standing().size() >= 4)
	key(KEY_ENTER)
	ok("and the one after is practice again", C.practice)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	pass_(.8)
	ok("up", not C.on)
	C.wash()
	m.purse.cards = {}
	m.choose("dusk", "clear", true)
	var steps := 0
	var plays := 0
	var rounds := 0
	for who in ([] if "table" in OS.get_cmdline_user_args() else ["hohyeon", "chaerin", "minseo"]):
		m.become(who)
		m.go(Shop.base("tavern") + Vector2(.7, 2.35))
		pass_(.2)
		ok("offered %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "cards")
		m.doing("act")
		pass_(1.)
		ok("sitting", C.on and m.P.act == "sit" and C.figs.size() == 1 and C.v.is_empty())
		key(KEY_ENTER)
		pass_(4.)
		ok("not alone", C.v.is_empty() and not C.ready_[0])
		key(KEY_P)
		ok("the residents come", C.figs.size() == 4 and C.v.phase == "play")
		for match_ in 3:
			while C.v.phase != "over" and steps < 200000:
				pass_(.25)
				steps += 1
				var secret := str(C.v)
				if C.v.phase != "over":
					ok("no chamber shows", C.v.chamber == null and C.v.salt == null)
				if C.v.legal.play:
					var n := mini(C.v.legal.max, 1 + randi() % 3)
					for i in n:
						key(KEY_1 + i)
					ok("picked %d" % C.picked.size(), C.picked.size() == n)
					var left: int = C.cards.size() - n
					if C.v.legal.call and randf() < .4:
						key(KEY_L)
						ok("called", C.v.phase == "reveal")
					else:
						key(KEY_ENTER)
						plays += 1
						ok("in the hand %d of %d" % [C.cards.size(), left], C.cards.size() == left)
				elif C.v.legal.call:
					key(KEY_L)
				elif C.v.legal.trigger:
					pass_(1.)
					key(KEY_SPACE)
					ok("pulled", C.v.phase == "shot")
			ok("it ends", C.v.phase == "over" and C.board.visible)
			ok("four places", C.fell.size() == 3)
			for i in 4:
				ok("the promise holds", LiarsBar.verify(C.v, i))
			rounds += C.v.round
			ok("standings %s" % [C.standing()], C.standing().size() >= 4 and C.standing()[0][1] >= C.standing()[-1][1])
			if match_ < 2:
				key(KEY_ENTER)
				ok("another", C.v.phase == "play" and C.v.round == 1 and not C.board.visible)
		key(KEY_ESCAPE)
		pass_(.8)
		ok("up again", not C.on and m.P.act == "idle" and Place.stand(m.P.p, .15) and m.P.fig.root.visible and m.P.fig.clip == "")
	# in the middle of a match it asks once
	C.sit()
	key(KEY_P)
	pass_(1.)
	key(KEY_ESCAPE)
	ok("asks first", C.on and C.asked)
	key(KEY_ESCAPE)
	pass_(.8)
	ok("then lets you go", not C.on)
	# friends: two, three and four of them, one who comes late, one who goes home
	m.become("yuchan")
	for n in [2, 3, 4]:
		C.sit()
		var l := ["chaerin", "minjae", "hohyeon"].slice(0, n - 1)
		for w in l:
			ok("a chair for " + w, C.join(w))
			ok("nobody twice", not C.join(w))
		ok("in order round the table %s" % [C.chair], C.chair == [0] + ([2] if n == 2 else [1, 2] if n == 3 else [1, 2, 3]))
		pass_(.5)
		key(KEY_ENTER)
		pass_(4.)
		ok("waits for everyone", C.v.is_empty() and C.count == 0.)
		for w in l:
			C.set_ready(w, true)
		pass_(1.)
		key(KEY_ENTER)
		pass_(3.)
		ok("a moment, please", C.v.is_empty())
		key(KEY_ENTER)
		pass_(3.3)
		ok("dealt to %d" % n, not C.v.is_empty() and C.v.alive.size() == n)
		ok("late", not C.join("minseo") and C.line == ["minseo"])
		var k := 0
		while C.v.phase != "over" and k < 6000:
			C._move(LiarsBar.advance(C.g) if LiarsBar.actor(C.g) < 0 else LiarsBar.act(C.g, LiarsBar.actor(C.g), LiarsBar.bot(LiarsBar.view(C.g, LiarsBar.actor(C.g)))))
			pass_(.05)
			k += 1
		ok("it ends for %d" % n, C.v.phase == "over" and C.fell.size() == n - 1)
		ok("two lists", m.purse.cards.f.is_empty() == (n < 3))
		key(KEY_ENTER)
		pass_(.2)
		ok("again, everyone is asked %s %s" % [C.who, C.line], C.v.is_empty() and not true in C.ready_ and (("minseo" in C.who) if n < 4 else C.line == ["minseo"]))
		C.leave("chaerin")
		ok("one goes home", not "chaerin" in C.who and C.figs.size() == C.who.size() and C.chair.size() == C.who.size())
		key(KEY_P)
		for w in C.who:
			C.set_ready(w, true)
		pass_(3.3)
		ok("the rest is filled %s" % [C.who], C.who.size() == 4 and not C.v.is_empty() and C.human.count(true) == n and C.line.is_empty())
		key(KEY_ESCAPE)
		key(KEY_ESCAPE)
		pass_(.6)
		ok("home", not C.on)
	# soot
	m.choose("dusk", "clear", true)
	C.sit()
	key(KEY_P)
	C.g.merge({phase = "trigger", shooter = 0, chamber = [0, 5, 5, 5], pulls = [0, 1, 0, 2]}, true)
	C._show()
	pass_(1.)
	key(KEY_SPACE)
	pass_(.2)
	ok("out with a face full", not C.v.alive[0] and C.soot > 0. and C.smear.visible and C.fast_.visible)
	var before: int = m.purse.cards.l.get("yuchan", []).size()
	key(KEY_ESCAPE)
	pass_(.6)
	ok("up without being asked, and it counts", not C.on and m.purse.cards.l.yuchan.size() == mini(before + 1, 10) and not C.smear.visible)
	ok("still sooty", C.soot > 0.)
	m.go(Vector2(2.6, 3.))
	pass_(.2)
	ok("a fountain %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "wash")
	m.doing("act")
	pass_(4.)
	ok("clean", C.soot <= 0. and (not m.nearest() or m.nearest()[0] != "wash"))
	C.soot = 1.
	pass_(1.5)
	ok("or it wears off", C.soot <= 0.)
	for w in C.standing():
		ok("ten evenings at most", w[2] <= CardTable.BEST)
	var path := "user://check_cards.json"
	m.purse.save(path)
	var p := Purse.new()
	p.open(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for w in m.purse.cards.l:
		ok("the standings are kept: %s %s" % [p.cards.l.get(w), m.purse.cards.l[w]], str(p.cards.l.get(w)) == str(m.purse.cards.l[w]))
	print("matches 9 rounds ", rounds, " plays ", plays, " problems ", bad)
	quit(int(bad > 0))
