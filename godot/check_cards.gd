extends SceneTree
## godot --headless --path godot --script check_cards.gd : sits down, plays whole matches to the end, gets up in every way there is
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
	ok("shut by day", not C.on)
	m.choose("dusk", "clear", true)
	var steps := 0
	var plays := 0
	var rounds := 0
	for who in ["hohyeon", "chaerin", "minseo"]:
		m.become(who)
		m.go(Shop.base("tavern") + Vector2(.7, 2.35))
		pass_(.2)
		ok("offered %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "cards")
		m.doing("act")
		pass_(1.)
		ok("sitting", C.on and m.P.act == "sit" and C.figs.size() == 4)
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
	pass_(1.)
	key(KEY_ESCAPE)
	ok("asks first", C.on and C.asked)
	key(KEY_ESCAPE)
	pass_(.8)
	ok("then lets you go", not C.on)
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
	quit()
