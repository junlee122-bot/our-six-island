extends SceneTree
## Leaving the game, every way there is: by the menu, by the window's cross in the middle of anything, thinking better of it, and when nothing can be written
## down. What was asked and taken back never comes later, at the next time you go to bed.
##   godot --headless --path godot --script check_quit.gd      A folder of its own, no line to anywhere.
const DIR := "user://check_quit"
var bad := 0
var asked := 0
var m
var sc := GDScript.new()
var main_ := GDScript.new()
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func abs_(p: String) -> String:
	return ProjectSettings.globalize_path(p)
func block(on: bool) -> void: # a folder where the file should go: nothing can be written there
	if on:
		DirAccess.make_dir_recursive_absolute(abs_(DIR + "/island.json.new"))
	elif DirAccess.dir_exists_absolute(abs_(DIR + "/island.json.new")):
		DirAccess.remove_absolute(abs_(DIR + "/island.json.new"))
func wipe(p: String) -> void:
	for f in DirAccess.get_files_at(p):
		DirAccess.remove_absolute(abs_(p + "/" + f))
	for d in DirAccess.get_directories_at(p):
		wipe(p + "/" + d)
		DirAccess.remove_absolute(abs_(p + "/" + d))
func words(n: Node) -> String:
	var s := ""
	if n is Label or n is Button:
		s += n.text + " | "
	for c in n.get_children():
		if not c.is_queued_for_deletion():
			s += words(c)
	return s
func press(t: String) -> void:
	for b in m.nap.card.find_children("*", "Button", true, false) if m.nap.card else []:
		if b.text == t and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	ok("there is a button '%s'" % t, false)
func pass_(s: float) -> void:
	for i in int(s * 20.):
		m.tick(.05, false)
func key(k: int, s: float) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		if down:
			pass_(s)
func cross() -> void:
	m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
func lit(what: String) -> void:
	var n = m.nap
	ok("%s: in the light, the keys are back and nothing is left waiting (%.2f %.2f '%s')" % [what, n.dark.modulate.a, n.word.modulate.a, n.step], n.dark.modulate.a < .01 and n.word.modulate.a < .01 and n.step == "" and m.hud.bars[0].visible and not n.after.is_valid() and not n.off.is_valid() and not n.held)
func bed_() -> void: # an ordinary night in your own bed
	var id: String = m.homes.my_home()
	if m.shop.id != id:
		m.shop.lay_floor(id)
		m.go(m.shop.mats[id])
		m.shop.step(0.)
		pass_(.2)
	m.homes.lie_down(m.nap.own())
	pass_(.2)
func saved() -> int:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/island.json"))
	return int(d.all.hohyeon.beom) if d is Dictionary else -1
func fresh() -> void:
	if m:
		root.remove_child(m)
		m.free()
	m = Node3D.new()
	m.set_script(main_)
	root.add_child(m)
	m.set_process(false)
	m.purse.been = true
	await process_frame
	m.become("hohyeon")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	pass_(.2)
	m.stop()
	m.nap.step = ""
	m.go(Vector2(1., 5.4))
	pass_(.3)
func _init() -> void:
	run.call_deferred()
func run() -> void:
	DirAccess.make_dir_recursive_absolute(abs_(DIR))
	wipe(DIR)
	main_.source_code = "extends \"res://main.gd\"\nvar ends := 0\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\nfunc the_end() -> void: ends += 1\n" % DIR
	ok("made", main_.reload() == OK)
	sc.source_code = "extends Net\nvar how := \"\"\nvar puts := 0\nvar waits := []\nfunc ask(path: String, method: int, body: String, then: Callable) -> void:\n\tif method == HTTPClient.METHOD_PUT: puts += 1\n\tif how == \"wait\": waits.append(then)\n\telif method == HTTPClient.METHOD_PUT: then.call(200, {rev = 1. + puts})\n\telse: then.call(200, {rev = 0., at = 0.})\nfunc walk() -> void: pass\nfunc step(_dt: float) -> void: pass\n"
	ok("made", sc.reload() == OK)
	await fresh()

	print("P4-2 asked from the menu, and then you walk off; the next night is only a night")
	for act in ["sit", "dance", "idle", "lean"]:
		for at in [0., .1, .3, .6, 1.5, 3., 4.4]:
			m.go(Vector2(1., 5.4))
			pass_(.2)
			match act:
				"sit":
					m.P.act = "sit"
					m.P.fig.pose = "chair"
					m.P.fig.seat = .48
				"dance": m.feel(Feel.ALL.keys()[0])
				"lean": m.P.act = "lean"
			pass_(.1)
			var n := [0]
			m.nap.night(func(): n[0] += 1)
			pass_(at)
			key(KEY_W, .8)
			pass_(.8)
			ok("%s, off after %.1f: not gone" % [act, at], n[0] == 0)
			lit("%s, off after %.1f" % [act, at])
			if at in [.1, 1.5]:
				bed_()
				pass_(10.)
				ok("%s %.1f: the next night one sleeps, and that is all (%s)" % [act, at, m.nap.step], n[0] == 0 and m.nap.step == "asleep" and m.nap.dark.modulate.a < .01)
				m.nap.rise()
				pass_(8.)
				m.stop()
				pass_(.5)
	print("and left alone it comes, once")
	for twice in [false, true]:
		m.go(Vector2(1., 5.4))
		pass_(.3)
		var l := []
		m.nap.night(func(): l.append("first"))
		if twice:
			pass_(.2)
			m.nap.night(func(): l.append("then"))
			ok("asked again: not at once", l.is_empty())
		pass_(9.)
		ok("once: %s" % [l], l == (["then"] if twice else ["first"]))
		pass_(5.)
		ok("and never again", l.size() == 1)
		lit("after it")
	print("a door that is being gone through is no change of mind")
	var door = m.shop.doors.filter(func(d): return d.id == "bakery")[0]
	m.go(door.out)
	pass_(.3)
	m.shop.through("bakery", true)
	var went := [0]
	m.nap.night(func(): went[0] += 1)
	pass_(9.)
	ok("through the door and home: %d" % went[0], went[0] == 1)

	print("P4-1 the window's cross, in the middle of anything")
	for when in ["walking", "sitting", "through a door", "in bed", "on the way to bed", "talking", "the book", "first page", "asleep and going"]:
		await fresh()
		m.purse.mine().beom = 4321
		var late := [0]
		match when:
			"walking": m.P.v = 2.
			"sitting":
				m.P.act = "sit"
				m.P.fig.pose = "chair"
			"through a door":
				m.go(door.out)
				pass_(.3)
				m.shop.through("bakery", true)
			"in bed":
				bed_()
				pass_(3.)
			"on the way to bed":
				m.nap.night(func(): late[0] += 1)
				pass_(.2)
			"talking": m.talk_to(m.crowd[0])
			"the book": m.open_book("bag")
			"first page": m.title.open()
			"asleep and going":
				m.nap.night(func(): late[0] += 1)
				pass_(3.5)
		cross()
		if when != "first page":
			cross()
		cross()
		for i in 30:
			m.tick(.05, false)
			await process_frame
		ok("%s: shut once (%d), and written down (%d)" % [when, m.ends, saved()], m.ends == 1 and saved() == 4321)
		ok("%s: no bed for it" % when, late[0] == 0 and not m.nap.after.is_valid())

	print("P4-4 nothing can be written down")
	await fresh()
	m.keep()
	var before := saved()
	m.purse.mine().beom = 5555
	block(true)
	cross()
	await process_frame
	ok("it says so and stays: %s" % (words(m.nap.card) if m.nap.card else ""), m.ends == 0 and m.nap.card and "아직 저장하지 못했어요" in words(m.nap.card) and not "저장 없이" in words(m.nap.card) and saved() == before)
	press("돌아가기")
	ok("back: you are where you were, and it is all there", m.nap.card == null and m.ends == 0 and m.purse.mine().beom == 5555 and not m.going)
	key(KEY_W, .6)
	ok("and can walk", m.P.act == "idle")
	m.nap.night(m.bye)
	pass_(9.)
	ok("from the menu too", m.ends == 0 and m.nap.card != null)
	press("다시 저장하고 끝내기")
	ok("still not; now it may be shut without", m.ends == 0 and "저장 없이 끝내기" in words(m.nap.card))
	block(false)
	press("다시 저장하고 끝내기")
	await process_frame
	ok("there is room again: written, and shut (%d)" % saved(), m.ends == 1 and saved() == 5555)
	await fresh()
	block(true)
	cross()
	cross()
	press("저장 없이 끝내기")
	ok("nobody is held here", m.ends == 1)
	block(false)

	print("somebody waits beside the bed: a new game, and you get up")
	await fresh()
	var l2 := {went = 0, off = 0}
	m.nap.night(func(): l2.went += 1, func(): l2.off += 1)
	pass_(.2)
	key(KEY_W, .1)
	m.stop()
	pass_(1.)
	ok("told once that nothing comes of it: %s" % l2, l2.off == 1 and l2.went == 0)
	lit("after the new game")
	m.nap.night(func(): l2.went += 1, func(): l2.off += 1)
	pass_(3.)
	cross()
	await process_frame
	ok("or the cross: %s, %d" % [l2, m.ends], l2.off == 2 and l2.went == 0 and m.ends == 1)

	print("and the island is slow to answer")
	await fresh()
	m.net.set_script(sc)
	m.net.main = m
	m.net.url = "https://nowhere.invalid"
	m.net.key = "k"
	m.net.who = "hohyeon"
	m.net.page = Pages.new(m.net)
	m.net.how = "wait"
	m.purse.mine().beom = 6000
	cross()
	for i in 20:
		await create_timer(.05).timeout
	ok("one sees what it waits for: %s" % m.nap.word.text, m.ends == 0 and m.nap.word.modulate.a == 1. and "이 기기에는 저장했어요" in m.nap.word.text and saved() == 6000)
	ok("it is known by name already", not Shelf.read(m.net.page._leaf(), Pages._sound).page.get("sent", {}).is_empty())
	for i in 45:
		await create_timer(.05).timeout
	ok("and shuts all the same, once: %d" % m.ends, m.ends == 1 and m.net.puts == 1)
	print("asked %d problems %d" % [asked, bad])
	root.remove_child(m)
	m.free()
	wipe(DIR)
	DirAccess.remove_absolute(abs_(DIR))
	quit(1 if bad else 0)
