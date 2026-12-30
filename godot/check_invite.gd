extends SceneTree
## The letter opens the door once. What if this computer cannot write down who came in: told at once, tried again, asked before it shuts, never held back.
##   godot --headless --path godot --script check_invite.gd      A folder of its own, no line to anywhere.
const DIR := "user://check_invite"
var bad := 0
var asked := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func abs_(p: String) -> String:
	return ProjectSettings.globalize_path(p)
func block(on: bool) -> void: # a folder where the file should go: nothing can be written there
	if on:
		DirAccess.make_dir_recursive_absolute(abs_(DIR + "/key.json.new"))
	elif DirAccess.dir_exists_absolute(abs_(DIR + "/key.json.new")):
		DirAccess.remove_absolute(abs_(DIR + "/key.json.new"))
func words(n: Node) -> String:
	var s := ""
	if n is Label or n is Button:
		s += n.text + " | "
	for c in n.get_children():
		if not c.is_queued_for_deletion():
			s += words(c)
	return s
func press(n: Node, t: String) -> void:
	for b in n.find_children("*", "Button", true, false):
		if b.text == t and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	ok("there is a button '%s' (%s)" % [t, words(n)], false)
var sc := GDScript.new()
var main_ := GDScript.new()
func game() -> Node3D:
	var m: Node3D = load("res://main.tscn").instantiate()
	m.set_script(main_)
	root.add_child(m)
	m.set_process(false)
	return m
func line(m) -> void:
	m.net.set_script(sc)
	m.net.main = m
	m.net.url = "https://nowhere.invalid"
	m.net.page = Pages.new(m.net)
func held(m) -> bool: # the game is still there
	return not m.net.quit_
func shut(m) -> void:
	root.remove_child(m)
	m.free()
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(abs_(DIR))
	block(false)
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(abs_(DIR + "/" + f))
	# the end is only noted; and the island is made of nothing
	main_.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\nfunc bye() -> void:\n\tif going: return\n\tkeep()\n\tif not ready_to_go(): return\n\tgoing = true\n\tnet.quit_ = true\n" % DIR
	main_.reload()
	sc.source_code = "extends Net\nvar quit_ := false\nvar n := 0\nfunc ask(path: String, _m: int, _b: String, then: Callable) -> void:\n\tn += 1\n\tif path == \"/join\": then.call(200, {who = \"hohyeon\", key = \"not-a-real-key\"})\n\telif path.begins_with(\"/book\"): then.call(200, {rev = 0., at = 0.})\n\telse: then.call(0, {})\nfunc walk() -> void: pass\nfunc step(dt: float) -> void:\n\tif loose: _hold(dt)\n"
	ok("made", sc.reload() == OK)
	# it goes well
	var m = game()
	await process_frame
	line(m)
	m.title.open()
	m.title.go("code")
	m.title.code.text = "AAAA"
	m.title._enter_code()
	ok("written down at once: '%s'" % m.title.step, not m.net.loose and FileAccess.file_exists(DIR + "/key.json") and m.title.step != "loose")
	await m.bye()
	ok("and it shuts without a word", not held(m))
	shut(m)
	DirAccess.remove_absolute(abs_(DIR + "/key.json"))
	# it cannot be written: said at once
	block(true)
	m = game()
	await process_frame
	line(m)
	m.title.open()
	m.title.go("code")
	m.title.code.text = "AAAA"
	m.title._enter_code()
	ok("told at once (%s)" % words(m.title.trouble), m.net.loose and m.title.step == "loose" and words(m.title.trouble).contains("초대 정보를 저장하지 못했어요") and words(m.title.trouble).contains("새 초대 코드"))
	ok("the key itself is never shown", not words(root).contains("not-a-real-key"))
	press(m.title.trouble, "다시 저장해 보기")
	ok("tried again, still not", m.title.step == "loose" and words(m.title.trouble).contains("아직 저장되지 않았어요"))
	press(m.title.trouble, "저장 없이 들어가기")
	ok("in all the same: '%s'" % m.title.step, m.title.step != "loose" and m.me.who == "hohyeon")
	m.title.home()
	m.title.visible = false
	# and shut a second later
	m.net.step(1.)
	m.bye()
	ok("asked once before it shuts (%s)" % m.title.step, held(m) and m.title.visible and m.title.step == "loose" and words(m.title.trouble).contains("그래도 끝내기"))
	press(m.title.trouble, "다시 저장해 보기")
	ok("still not, and still here", held(m) and m.title.step == "loose")
	press(m.title.trouble, "그래도 끝내기")
	ok("nobody is held back", not held(m) and not FileAccess.file_exists(DIR + "/key.json"))
	shut(m)
	# the window's own cross, twice
	m = game()
	await process_frame
	line(m)
	m.net.join("AAAA", func(_r, _w): pass)
	m.title.open()
	m.bye()
	ok("the cross asks", held(m))
	m.bye()
	ok("the second cross shuts", not held(m))
	shut(m)
	# whatever was in the way is gone when it shuts
	m = game()
	await process_frame
	line(m)
	m.net.join("AAAA", func(_r, _w): pass)
	ok("not yet", m.net.loose)
	block(false)
	m.bye()
	ok("written on the way out, without a question", not held(m) and not m.net.loose and FileAccess.file_exists(DIR + "/key.json"))
	shut(m)
	# next time
	m = game()
	await process_frame
	var got: Dictionary = Shelf.read(m.net._leaf(), Net._sound)
	ok("and there it is next time", got.state == "ok" and got.page.who == "hohyeon")
	shut(m)
	print("asked %d, problems %d" % [asked, bad])
	quit(1 if bad else 0)
