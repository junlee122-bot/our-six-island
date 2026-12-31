extends SceneTree
## The kitchen: each dish by its own ingredients, which fish goes in is always named, broken off half way costs nothing, and the pot shows what is cooked.
var m
var problems := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		problems += 1
		print("BAD ", what)
	elif "say" in OS.get_cmdline_user_args():
		print("ok  ", what)
func _init() -> void:
	_go.call_deferred()
func run(s: float) -> void:
	for i in ceili(s / .05):
		m._process(.05)
func count(k: String) -> int:
	return m.play.have(k)
func stand() -> void:
	m.stop()
	run(.3)
	var s: Dictionary = m.play.spots.kitchen
	m.P.p = s.p + Vector2(0, .9).rotated(-s.a)
	run(.1)
func pick(k: String, with := "") -> void:
	m.play.pick_n = m.play.dishes(Play.COOK).find_custom(func(d): return d[0] == k and (with == "" or d[1].has(with)))
func bag(of: Dictionary) -> void:
	m.purse.mine().bag = []
	for k in of:
		for i in of[k]:
			m.purse.add(k, 30. if Goods.is_fish(k) else 0.)
func _go() -> void:
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 5, day = 11, hour = 12, minute = 10, second = 0}) - 9. * 3600.
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 4:
		await process_frame
	m.set_process(false)
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	var st: Stove = m.play.stove
	# every dish, by the E key's own way; what is in the pot is that dish and nothing else
	for of in [["soup", {carrot = 3}], ["braised", {radish = 2, mackerel = 2}], ["stew", {minnow = 2}], ["compote", {apple = 2, honey = 2}]]:
		bag(of[1])
		stand()
		pick(of[0])
		ok("%s is offered: %s" % [of[0], m.nearest()], m.nearest() and m.nearest()[0] == "cook" and str(m.nearest()[1]).contains(Goods.about(of[0]).name))
		var where: Vector2 = m.P.p
		m.doing("cook")
		run(1.)
		ok("%s on the board, sliced %d" % [of[0], st.cuts], st.dish == of[0] and st.stump and st.cuts > 0)
		run(2.2)
		ok("%s in the pot" % of[0], st.dish == of[0] and st.done and st.stump == null and count(of[0]) == 0)
		run(4.)
		ok("%s is done once" % of[0], count(of[0]) == 1)
		for k in of[1]:
			ok("%s took its %s" % [of[0], k], count(k) == of[1][k] - (2 if k == "carrot" else 1))
		run(2.)
		ok("and the body stands where the feet are", m.P.fig.step_in < .02 and m.P.p.distance_to(where) < 1.2)
		await process_frame
	# walked off at the board, and at the pot: nothing is gone, nothing is made
	for late in [1., 4.4]:
		bag({radish = 1, mackerel = 1})
		stand()
		pick("braised")
		m.doing("cook")
		run(late)
		m.stop()
		run(1.)
		ok("left after %.1f s costs nothing" % late, count("radish") == 1 and count("mackerel") == 1 and count("braised") == 0 and m.P.fig.tool == null)
	run(Stove.LEFT + 2.)
	ok("a pot left alone is any pot again", st.dish == "" and st.parts.is_empty())
	# not enough of one thing
	bag({radish = 1})
	stand()
	pick("braised")
	m.doing("cook")
	ok("not without the fish", m.play.job.is_empty() and count("radish") == 1)
	# which fish: named before it goes in, and that one only
	bag({seabream = 1, minnow = 2, mackerel = 1})
	stand()
	var seen := []
	for d in m.play.dishes(Play.COOK):
		if d[0] == "stew":
			seen.append(d[1].keys()[0])
	ok("three stews to choose from, the plainest first: %s" % [seen], seen == ["minnow", "mackerel", "seabream"])
	pick("stew", "seabream")
	var line: String = m.play._recipe(Play.COOK, "끓이기")
	ok("the only one, and the museum has none: " + line, line.contains("참돔") and line.contains("한 마리뿐"))
	pick("stew", "minnow")
	ok("no such word about one of two", not m.play._recipe(Play.COOK, "끓이기").contains("한 마리뿐"))
	m.doing("cook")
	run(8.)
	ok("only the one that was named went in", count("seabream") == 1 and count("mackerel") == 1 and count("minnow") == 1 and count("stew") == 1)
	# the names of the dishes, what they are worth, who says what
	ok("more than its parts", Goods.MORE.braised.sell > Goods.MORE.radish.sell + Fish.KINDS.mackerel.sell)
	ok("미스 포츈 has her own word for it", Goods.thanks("fortune", "braised", "도원").contains("무부터") and not Goods.thanks("shanks", "braised", "도원").is_empty())
	for k in ["soup", "braised", "stew", "compote"]:
		ok("a word fits its line: " + k, str(Goods.MORE[k].say).length() < 40)
	print("problems %d" % problems)
	quit(problems)
