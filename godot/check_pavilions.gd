extends SceneTree
## godot --headless --path godot --script check_pavilions.gd : the tent, the tower and the shed: every button, every slip, every sky, and that nothing of it is ever written down
var bad := 0
var n := 0
var m
func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func run(s: float) -> void:
	for i in int(s / .04):
		m.tick(.04, false)
func _init() -> void:
	_go.call_deferred()
func _enter(k: String) -> void:
	_leave()
	m.go(m.shop.doors.filter(func(d): return d.id == k)[0].out)
	run(.2)
	m.doing("act")
	run(1.6)
	ok("inside %s" % k, m.shop.id == k)
func _leave() -> void:
	if m.book.visible:
		m.book.close()
	if m.shop.id:
		m.go(m.shop.mats[m.shop.id])
		run(.2)
		m.doing("act")
		run(1.6)
		ok("outside again", m.shop.id == "")
## Walk up to it, and press what is offered.
func _do(k: String) -> void:
	if m.book.visible:
		m.book.close()
	run(6.) # a card that is up has gone
	m.hud.title.text = "" if "text" in m.hud.title else null
	var t: Array = Pavilions.ROOMS[m.shop.id].touch.filter(func(e): return e[0] == k)[0]
	m.go(Shop.base(m.shop.id) + Vector2(t[1], t[2]))
	run(.3)
	ok("%s is offered: %s" % [k, m.nearest()], m.nearest().size() == 2 and m.nearest()[0] == k and m.nearest()[1] == t[4])
	m.doing("act")
	run(3.)
	ok("%s is over and done" % k, m.play.job.is_empty())
func _before(house: String) -> Vector2:
	var q: Vector2 = m.shop.pav.front(house)
	for i in 40:
		var o := q + Vector2.from_angle(i * 2.4) * .2 * sqrt(i)
		if Place.stand(o, .3):
			return o
	return Vector2.INF
func _esc(key := KEY_ESCAPE) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.pressed = true
	m._unhandled_input(e)
func _page() -> String:
	var s := ""
	for l in m.book.stage.find_children("*", "Label", true, false) + m.book.stage.find_children("*", "Button", true, false):
		if not l.is_queued_for_deletion():
			s += l.text + "|"
	return s
func _go() -> void:
	var day := Kst.number(2027, 5, 12)
	Kst.pin = Kst.dawn(day) + 3600. * 6
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	var v: Pavilions = m.shop.pav
	# where they stand in the row of rooms: at the very end, and nobody else has moved
	ok("the last three places: %s" % [Shop.order_().slice(55)], Shop.order_().slice(55).map(func(k): return String(k)) == ["clue_room", "wind_room", "fruit_room"])
	for p in Pavilions.SLIPS:
		ok("%s stands on the island, with free ground before it" % p[1], m.isle.info.places.any(func(b): return b.id == p[0] and b.name == p[1]) and _before(p[0]).distance_to(v.front(p[0])) < 2.)
		ok("%s has a shape" % p[4], not Pavilions.Pricks.lines(p[4]).is_empty())
	# nine friends, nine slips, nine days
	for d in range(day, day + 40):
		var l := {}
		for i in 9:
			l[Pavilions.slip_of(i, d)[0]] = true
		ok("day %d: nobody has the same" % d, l.size() == 9)
	for i in 9:
		var l := {}
		for d in 9:
			l[Pavilions.slip_of(i, day + d)[0]] = true
		ok("friend %d sees all nine in nine days" % i, l.size() == 9)
	m.purse.mine().bag.clear()
	m.keep()
	var before: String = JSON.stringify(m.purse.mine())

	# the tent
	_enter("clue_room")
	_do("clue_light")
	ok("no slip yet: the lamp opens nothing", not m.book.visible and v.drawn.is_empty())
	_do("clue_book")
	ok("nor the book", not m.book.visible)
	_do("clue_draw")
	var s := v.slip()
	ok("the slip is open and says its line", m.book.visible and m.book.mode == "slip" and s[2] in _page() and not "모양이에요" in _page())
	_esc()
	ok("Esc puts it away", not m.book.visible)
	_do("clue_draw")
	ok("drawn again: the same", v.slip() == s)
	_esc(KEY_E)
	ok("E puts it away", not m.book.visible)
	_do("clue_light")
	ok("lit: the shape, in words as well", m.book.visible and "%s 모양이에요" % s[4] in _page())
	_leave()
	for p in Pavilions.SLIPS:
		if p != s:
			m.go(_before(p[0]))
			run(.2)
			ok("%s is not it" % p[1], not v.drawn.found)
	m.go(_before(s[0]))
	run(.2)
	ok("before the door it is found", v.drawn.found)
	_enter("clue_room")
	_do("clue_draw")
	ok("and the slip says so", s[5] in _page())
	m.become("minseo") # somebody else at the same computer
	ok("another friend has drawn nothing", v.slip().is_empty() and v.drawn.is_empty())
	m.become("dowon")
	_enter("clue_room")
	_do("clue_draw")
	var was := v.slip()
	Kst.pin += 86400.
	ok("in the morning it is gone, and the next is another", v.slip().is_empty() and Pavilions.slip_of(1, Purse.day()) != was)
	m.book.draw_all()
	await process_frame
	ok("a page left open overnight closes", not m.book.visible)
	Kst.pin -= 86400.

	# the tower
	_enter("wind_room")
	for t in ["day", "dusk", "night"]:
		for w in ["clear", "rain", "snow"]:
			m.choose(t, w, true)
			ok("the gauge has words for %s %s" % [t, w], v.measured().size() > 1 and v.seen().size() > 1)
			ok("and the glass a picture", v.glass().get_shader_parameter("up") is Color)
	m.choose("day", "rain", true)
	_do("wind_meter")
	ok("by hand there is no next sky", v.skies()[1] == [] and v.skies()[0] == ["day", "rain"])
	_do("wind_board")
	ok("and the board says why", "혼자 있을 때는" in _page() and "우산 챙겨 갈까요?" in _page() and not "다음 하늘까지" in _page())
	m.book.stage.find_children("*", "Button", true, false).filter(func(b): return b.text == "내 우산 보기" and not b.is_queued_for_deletion())[0].pressed.emit()
	ok("to my umbrellas", m.book.visible and m.book.mode == "wardrobe" and m.book.slot == "brolly")
	m.book.close()
	m.net.url = "https://isle.invalid" # as if on the island: the sky goes by the clock
	m.net.state = "on"
	for h in 48:
		Kst.pin = Kst.dawn(day) + 3600. * h + 1800.
		var l := v.skies()
		ok("hour %d: the next is what will be" % h, l[1] == Net.sky(m.net.now() + 3600.) and l[2] >= 1 and l[2] <= 60)
	Kst.pin = Kst.dawn(day) + 3600. * 6 + 3600. - 30.
	m.open_book("sky")
	ok("the page tells the minutes: %s" % _page(), "다음 하늘까지 1분" in _page())
	m.book.close()
	m.net.url = ""
	m.net.state = ""
	_do("wind_scope")
	ok("the glass is up", m.book.visible and m.book.mode == "scope")
	_esc()
	ok("and down", not m.book.visible)

	# the shed
	_enter("fruit_room")
	_do("fruit_sort")
	ok("an apple rolls", is_instance_valid(v.fruit) and m.purse.mine().bag.is_empty())
	_do("fruit_card")
	ok("neither", "급할 것 없어요" in v.recipe())
	m.purse.add("apple", 0.)
	ok("only the apple", "꿀 한 숟갈이면" in v.recipe() and "사과 1, 꿀 0" in v.recipe())
	m.purse.add("honey", 0.)
	ok("both: and where there is a kitchen", "그릇 하나 더" in v.recipe() and "빵집" in v.recipe())
	while m.purse.mine().bag.size() < 200 and m.purse.add("cone", 0.):
		pass
	var full: int = m.purse.mine().bag.size()
	for i in 5:
		_do("fruit_fold")
	await process_frame
	ok("a full bag folds as well, and it takes nothing", m.purse.mine().bag.size() == full)
	ok("one bird, and no more", m.shop.room.get_children().filter(func(c): return c is MeshInstance3D and c.material_override is StandardMaterial3D and c.material_override.vertex_color_use_as_albedo and is_equal_approx(c.scale.x, 1.35)).size() == 1)
	_leave()
	_enter("fruit_room")
	m.purse.mine().bag.clear()
	m.keep()
	var after: Dictionary = m.purse.mine()
	for k in after:
		if k in ["post", "away"]: # the days went by: letters came, and when you were last here is noted (welcome.gd)
			continue
		ok("%s: nothing of all this is written down" % k, JSON.stringify(after[k]) == JSON.stringify(JSON.parse_string(before).get(k)) or JSON.parse_string(JSON.stringify(after[k])) == JSON.parse_string(before).get(k))
	_leave()
	print("asked %d   problems %d" % [n, bad])
	quit(1 if bad else 0)
