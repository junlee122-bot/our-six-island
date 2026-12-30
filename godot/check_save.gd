extends SceneTree
## godot --headless --path godot --script check_save.gd : a book that is whole, missing, cut short, empty, of another shape, from a newer game, or half written; and who you are
## It plays in a folder of its own (user://check_save) and never touches the real book.
const DIR := "user://check_save"
const BOOK := DIR + "/island.json"
var bad := 0
var turns := 0
var asked := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func _process(_dt: float) -> bool: # every game takes one frame; long after the last something broke off
	turns += 1
	if turns > 120:
		print("BAD it broke off before the end")
		quit(1)
	return false

func text(p: String) -> String:
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""
func put(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(s)
	f.close()
func wipe() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
var m
func again() -> void: # the same as starting it, without building the island anew
	m.me = m.own("seungjun")
	m.purse.who = "seungjun"
	m.purse.clear()
	m.known = false
	m.quick = true # the yards were laid out when it was built
	m.reread()
	m.title.visible = true
	m.title.go("mark")
func start() -> void: # the game, as a friend starts it: it reads and writes
	if m:
		m.free()
	m = Node3D.new() # dressed as the game below; a whole one would leave its first set of pages lying about
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s\"\nvar quick := false\nfunc _lay_all() -> void:\n\tif not quick: super()\n" % BOOK
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	await process_frame
func first_page() -> String: # past the mark to the first thing that can be pressed
	m.title.go("press")
	if m.title.step == "press":
		m.title.go("list")
	return m.title.step
func said() -> String: # what the first page's buttons and lines say
	var l := []
	for q in [m.title.list, m.title.trouble]:
		if q.visible:
			for n in q.find_children("*", "", true, false):
				if n is Button or n is Label:
					l.append(n.text)
	return " / ".join(l)
func close() -> void: # the window's cross on the first page, without closing this check
	m.keep()
func is_hohyeon(what: String) -> void:
	var q: Dictionary = m.purse.mine()
	ok("%s: still 호현, %s" % [what, m.me.who], m.me.who == "hohyeon" and m.purse.who == "hohyeon")
	ok("%s: 8,765범 and the rest, %d %s" % [what, q.beom, q.bag], q.beom == 8765 and q.bag.size() == 1 and q.bag[0].k == "apple" and q.bag[0].n == 3 and q.home.size == 1 and q.home.up and q.home.box.get("stool") == 2)
	ok("%s: the hair they bought, %s" % [what, m.me.hair], m.me.hair == "h_cloud")

func _go() -> void:
	var full := {hohyeon = {beom = 8765, bag = [{k = "apple", n = 3, cm = 0.}], own = ["hair:h_cloud"], best = {}, crops = [], home = {size = 1, up = true, box = {stool = 2}, put = [["cot", 0, -2.2, -1.2, 0.]], own = {wall = [], floor = [], quilt = []}, look = {wall = "", floor = "", quilt = ""}}}}
	var older := JSON.stringify({v = 1, all = full, museum = {}, cards = {n = 4, season = "x", l = {}, f = {}}})
	# nothing at all: a new friend
	wipe()
	await start()
	ok("new: nothing is written only by looking", not FileAccess.file_exists(BOOK))
	ok("new: asked who, %s" % first_page(), m.title.step == "list" and said().contains("섬으로 들어가기"))
	m.title._ask("hohyeon")
	await start()
	ok("only tried on: asked again", first_page() == "list" and said().contains("섬으로 들어가기"))
	m.title._ask("hohyeon")
	m.title.enter()
	# an older book, with who you are on a leaf of its own
	wipe()
	put(BOOK, older)
	put(DIR + "/me.json", "{\"who\":\"hohyeon\",\"hair\":\"h_cloud\"}")
	put(DIR + "/been.txt", "1")
	await start()
	is_hohyeon("older")
	ok("older: untouched until something changes", text(BOOK) == older)
	ok("older: go on, %s" % said(), first_page() == "list" and said().contains("호현, 이어하기"))
	close()
	# whole
	var whole := text(BOOK)
	ok("the one before is kept", text(BOOK + ".bak") == older)
	again()
	is_hohyeon("whole")
	close()
	again()
	close()
	ok("twice open and shut and not a letter is different", text(BOOK) == whole and text(BOOK + ".bak") == whole)
	# the old leaf is harmed, before it was ever copied into the book
	wipe()
	put(BOOK, older)
	put(DIR + "/me.json", "{\"who\":\"hoh")
	put(DIR + "/been.txt", "1")
	again()
	ok("harmed leaf: still 호현, %s" % m.me.who, m.me.who == "hohyeon" and m.purse.mine().beom == 8765)
	ok("harmed leaf: %s" % said(), first_page() == "list" and said().contains("호현, 이어하기"))
	wipe()
	var two := full.duplicate(true)
	two["dowon"] = {beom = 50}
	put(BOOK, JSON.stringify({v = 1, all = two}))
	put(DIR + "/me.json", "")
	put(DIR + "/been.txt", "1")
	again()
	ok("harmed leaf and two friends in the book: asked, never guessed, %s" % said(), first_page() == "list" and said().contains("섬으로 들어가기"))
	# the book itself is harmed
	var harms := {cut = whole.left(whole.length() / 2), tail = whole.left(whole.length() - 3), empty = "", shape = "{\"v\":1,\"all\":[1,2]}", friend = whole.replace("\"bag\":[", "\"bag\":7,\"x\":["), number = "12", zeros = "\n".repeat(400)}
	for k in harms:
		ok(k + " is really harmed", harms[k] != whole)
		wipe()
		put(BOOK, harms[k])
		put(BOOK + ".bak", whole)
		if k == "cut":
			await start()
		else:
			again()
		ok(k + ": the page says so, " + said(), first_page() == "trouble" and said().contains("바로 전 기록으로 이어하기") and not said().contains("처음부터"))
		ok(k + ": still 호현, " + m.me.who, m.me.who == "hohyeon")
		m.purse.mine().beom = 1
		close()
		m.title.input(_key(KEY_ENTER))
		m.title.input(_key(KEY_ESCAPE))
		ok(k + ": no way round the page", m.title.step == "trouble" and m.title.visible)
		ok(k + ": not a letter touched", text(BOOK) == harms[k] and text(BOOK + ".bak") == whole)
		m.reread()
		m.title.go("list")
		ok(k + ": read again, the same", m.title.step == "trouble" and text(BOOK) == harms[k])
		m.turn_back()
		m.title.go("list")
		is_hohyeon(k + " and back")
		ok(k + ": go on, " + said(), m.title.step == "list" and said().contains("호현, 이어하기"))
		close()
		ok(k + ": the harmed one is laid aside", Array(DirAccess.get_files_at(DIR)).any(func(f): return f.contains("broken") and text(DIR + "/" + f) == harms[k]))
		again()
		is_hohyeon(k + " the next day")
	# harmed, and mended by hand while the page is open
	wipe()
	put(BOOK, harms.cut)
	put(BOOK + ".bak", harms.cut)
	again()
	ok("both harmed: %s" % said(), first_page() == "trouble" and said().contains("처음부터") and not said().contains("바로 전 기록으로"))
	put(BOOK, whole)
	m.reread()
	m.title.go("list")
	is_hohyeon("mended")
	ok("mended: go on", m.title.step == "list")
	# both harmed, and a new start
	wipe()
	put(BOOK, harms.cut)
	put(BOOK + ".bak", harms.empty)
	again()
	first_page()
	m.start_over()
	m.title.go("list")
	ok("a new start: still 호현, %s" % said(), m.me.who == "hohyeon" and m.purse.mine().beom == Purse.START and said().contains("호현, 이어하기"))
	ok("a new start: both laid aside", Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.contains("broken")).size() == 2)
	# from a newer game
	var newer := whole.replace("{\"v\":1", "{\"v\":9")
	wipe()
	put(BOOK, newer)
	put(BOOK + ".bak", newer)
	again()
	ok("newer: %s" % said(), first_page() == "trouble" and said().contains("더 새로운") and not said().contains("처음부터") and not said().contains("바로 전 기록으로"))
	close()
	ok("newer: not a letter touched", text(BOOK) == newer and m.me.who == "hohyeon")
	_later()
	# the lights went out while it was being written
	wipe()
	put(BOOK, whole)
	put(BOOK + ".new", harms.cut)
	again()
	is_hohyeon("half a new one beside it")
	wipe()
	put(BOOK + ".new", whole)
	put(BOOK + ".bak", older)
	again()
	is_hohyeon("between the two renames")
	close()
	ok("and whole again", text(BOOK) == whole)
	wipe()
	put(BOOK + ".bak", whole)
	again()
	ok("the book is gone but not the one before", first_page() == "trouble" and said().contains("바로 전 기록으로"))
	# nowhere to write
	wipe()
	put(BOOK, whole)
	again()
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(BOOK + ".new"))
	m.purse.mine().beom = 5
	ok("cannot be written: it says so and the old one stays", not m.keep() and text(BOOK) == whole and m.hud.toast.text.contains("적지 못했어요"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK + ".new"))
	ok("and later it can", m.keep() and m.purse.mine().beom == 5 and text(BOOK).contains("\"beom\":5"))
	wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))
## A page from a game that knows more than this one: nothing of it may be lost by passing through here, and nothing may double.
func _later() -> void:
	var o := Purse.fresh()
	o.beom = 777
	o.bag = [{k = "apple", n = 2, cm = 0.}, {k = "moon_melon", n = 3, cm = 0.}]
	o.own = ["top:t_not_yet", "hair:h_not_yet"]
	o.known = ["moon_melon"]
	o.best = {sun_fish = 90.}
	o.yard = [["merry_go", 1., 2., 3.]]
	o.crops = [["moon_melon", 1., 2., 3, true]]
	o.bond = {sodam = {n = 40, met = 1, story = {done = 2}}, mongeul = {n = 30, dreams = 4}}
	o.post = {day = 5, box = [{w = "sodam", k = "w1", d = 3}]}
	o.home.put = [["stool", 0, 0., 0., 0.], ["moon_bed", 0, 1., 1., 0.]]
	o.home.box = {moon_lamp = 2}
	o.home.own.wall = ["w_moon"]
	o.home.cellar = {jam = 3}
	o.farm = {fields = [1, 2, 3]}
	var book := {v = 1, been = true, me = {who = "hohyeon"}, all = {hohyeon = o}, museum = {moon_shell = "minjae"}, cards = {n = 0, season = "", l = {}, f = {}}, town = {level = 3}}
	var plain := func(d) -> String: return JSON.stringify(Pages._plain(JSON.parse_string(JSON.stringify(d))), "", true)
	var at := DIR + "/later.json"
	put(at, JSON.stringify(book))
	var p := Purse.new()
	ok("a newer game's page opens", p.open(at) == "ok" and p.all.hohyeon.beom == 777)
	var m: Dictionary = p.all.hohyeon
	ok("what is not known here is not used", m.bag.size() == 1 and m.own.is_empty() and not m.bond.has("sodam") and m.home.put.size() == 1 and p.museum.is_empty())
	var l: Dictionary = m.later
	ok("and is laid aside", l.bag[0].n == 3 and l.own.size() == 2 and l.known.size() == 1 and l.best.sun_fish == 90. and l.yard.size() == 1 and l.crops.size() == 1 and l.bond.sodam.story.done == 2 and l.bond.mongeul.dreams == 4 and l.post.box.size() == 1 and l.home.put.size() == 1 and l.home.box.moon_lamp == 2 and l.home.own.wall == ["w_moon"] and l.home.cellar.jam == 3 and l.farm.fields.size() == 3 and p.later.museum.moon_shell == "minjae" and p.later.town.level == 3)
	var first: String = plain.call([p.all, p.later])
	for i in 5: # opened and shut in this game, day after day
		p.save(at)
		p = Purse.new()
		p.open(at)
	ok("five days later there is neither more nor less of it", plain.call([p.all, p.later]) == first)
	# and the day this game does know them: they come out of there by themselves
	var d := Purse.fresh()
	d.bag = [{k = "shell", n = 1, cm = 0.}]
	d.later = {bag = [{k = "apple", n = 2, cm = 0.}], own = ["top:hohyeon"], bond = {mongeul = {n = 30}}, home = {box = {stool = 1}}}
	put(at, JSON.stringify({v = 1, been = true, me = {who = "minjae"}, all = {minjae = d}, museum = {}, cards = {}, later = {museum = {apple = "minjae"}}}))
	p = Purse.new()
	p.open(at)
	m = p.all.minjae
	ok("what is known by now is there again", m.bag.size() == 2 and m.bag[1].n == 2 and m.own == ["top:hohyeon"] and m.bond.mongeul.n == 30 and m.home.box.stool == 1 and p.museum.apple == "minjae" and not m.has("later") and p.later.is_empty())
	var full := Purse.fresh()
	full.bag = range(Purse.POCKETS).map(func(_i): return {k = "apple", n = 20, cm = 0.})
	full.later = {bag = [{k = "shell", n = 4, cm = 0.}]}
	put(at, JSON.stringify({v = 1, all = {minjae = full}}))
	p = Purse.new()
	p.open(at)
	ok("with a full bag it waits", p.all.minjae.bag.size() == Purse.POCKETS and p.all.minjae.later.bag[0].n == 4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(at))
func _key(k: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	return e
