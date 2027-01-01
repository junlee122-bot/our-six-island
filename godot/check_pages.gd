extends SceneTree
## One friend, two computers, and answers that go astray. The island here is made of nothing but keeps its page the way moshi-server/src/books.ts does; the other
## computer is a word said to it. No page is ever lost, nobody is asked without need, and what was played last goes on being written there.
##   godot --headless --path godot --script check_pages.gd      A folder of its own, no line to anywhere.
const DIR := "user://check_pages"
var bad := 0
var asked := 0
var m
var sc := GDScript.new()
var main_ := GDScript.new()
class Isle: # books.ts: one page, whose writings are known by name
	var rev := 0
	var id := ""
	var page = null
	var writes := {}
	var olds := []
	var mode := "" # "before": the line is cut before it is written, "after": after it, "late": written, and the answer waits, "slow": neither yet, 423, 426
	var waits := []
	var puts := 0
	func write(base: int, id_: String, p: Dictionary, over := false) -> Array:
		if id == id_:
			return [200, {rev = float(rev), at = 0.}]
		if base != rev:
			return [409, {rev = float(rev), at = 0.}]
		if page != null:
			olds.append([rev, page, over])
		rev += 1
		id = id_
		page = JSON.parse_string(JSON.stringify(p))
		writes[id_] = rev
		return [200, {rev = float(rev), at = 0.}]
	func answer(path: String, method: int, body: String, then: Callable) -> void:
		if method == HTTPClient.METHOD_GET:
			if mode in ["before", "after"]:
				then.call(0, {})
			elif page == null:
				then.call(200, {rev = 0., at = 0.})
			else:
				then.call(200, {rev = float(rev), at = 0., turned = id.begins_with("turned"), had = writes.has(path.get_slice("?id=", 1)), page = page.duplicate(true)})
			return
		puts += 1
		var o: Dictionary = JSON.parse_string(body)
		var w := func() -> Array: return write(int(o.base), o.id, o.page, o.over)
		match mode:
			"before": then.call(0, {})
			"after": w.call(); then.call(0, {})
			"late":
				var a: Array = w.call()
				waits.append(func(): then.call(a[0], a[1]))
			"slow": waits.append(func():
				var a: Array = w.call()
				then.call(0, {}))
			"423": then.call(423, {})
			"426": then.call(426, {})
			_:
				var a: Array = w.call()
				then.call(a[0], a[1])
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func abs_(p: String) -> String:
	return ProjectSettings.globalize_path(p)
func wipe(p: String) -> void:
	for f in DirAccess.get_files_at(p):
		DirAccess.remove_absolute(abs_(p + "/" + f))
	for d in DirAccess.get_directories_at(p):
		wipe(p + "/" + d)
		DirAccess.remove_absolute(abs_(p + "/" + d))
func words(n: Node) -> String:
	var s := ""
	if (n is Label or n is Button) and n.visible:
		s += n.text + " | "
	for c in n.get_children():
		if not c.is_queued_for_deletion():
			s += words(c)
	return s
func press(t: String) -> void:
	for b in m.title.trouble.find_children("*", "Button", true, false):
		if b.text.begins_with(t) and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	ok("there is a button '%s' (%s)" % [t, words(m.title.trouble)], false)

var I: Isle
func game() -> void: # switched on
	m = Node3D.new()
	m.set_script(main_)
	root.add_child(m)
	m.set_process(false)
	await process_frame
	m.net.set_script(sc)
	m.net.main = m
	m.net.isle = I
	m.net.url = "https://nowhere.invalid"
	m.net.key = "k"
	m.net.who = "hohyeon"
	m.net.page = Pages.new(m.net)
func off() -> void: # switched off, whatever was under way
	m.net.isle = Isle.new()
	root.remove_child(m)
	m.free()
	I.waits = []
func again() -> void:
	off()
	await game()
func knock() -> void:
	m.title.visible = true
	m.title.go("asking")
	m.title._welcome()
	for i in 40: # an answer may still be on its way
		if m.title.step != "asking" or m.net.page.busy and I.waits:
			break
		await create_timer(.05).timeout
	if m.title.step == "out":
		m.title.visible = false
		m.net.state = "on"
func beom() -> int:
	return int(m.purse.mine().beom)
func there() -> int:
	return int(I.page.mine.beom)
func rich(n: int) -> void:
	m.purse.mine().beom = n
	m.keep()
func put() -> void:
	m.net.page.t = 99.
	m.net.page.step(0.)
func home() -> void: # to the first page: what was asked is not taken back
	m.net.state = ""
	m.title.visible = true
	m.title.go("list")
var other_n := 0
func other(n: int) -> void: # the other computer, which has read what is there
	other_n += 1
	var p: Dictionary = I.page.duplicate(true)
	p.mine.beom = n
	I.write(I.rev, "other-%d" % other_n, p)
func begin() -> void: # seven writings in, and both agree
	if m:
		off()
	wipe(DIR)
	I = Isle.new()
	await game()
	m.purse.been = true
	m.become("hohyeon")
	m.purse.mine().arrive = 4
	m.set_meta("no_boat", true)
	m.purse.mine().beom = 700
	m.keep()
	await knock()
	put()
	ok("both have the same to begin with: %s, %d %s" % [m.title.step, I.rev, [m.net.page.owed, m.net.page.busy, m.net.page.clash, m.net.page.old, m.net.who, m.me.who, m.net.key, m.net.page.t, m.net.page.mark, m.net.page.rev, I.puts, I.mode]], m.title.step == "out" and I.rev == 1 and there() == 700 and m.net.page.rev == 1)
## It goes on: what is done now arrives, in one writing, without the game being switched off and on.
func lives(what: String, n: int) -> void:
	I.mode = ""
	var r := I.rev
	rich(n)
	put()
	ok("%s: what is played now arrives (%d, %d after %d, clash %s)" % [what, there(), I.rev, r, m.net.page.clash], there() == n and I.rev == r + 1 and m.net.page.unsettled() == "")
func _init() -> void:
	run.call_deferred()
func run() -> void:
	DirAccess.make_dir_recursive_absolute(abs_(DIR))
	main_.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\n" % DIR
	main_.reload()
	sc.source_code = "extends Net\nvar isle\nfunc ask(path: String, method: int, body: String, then: Callable) -> void:\n\tif path.begins_with(\"/book\"): isle.answer(path, method, body, then)\n\telse: then.call(0, {})\nfunc walk() -> void: pass\nfunc step(_dt: float) -> void: pass\n"
	ok("made", sc.reload() == OK)

	print("P2-1 away to the other computer with something unanswered, and back, all without switching off")
	for cut in ["before", "slow"]:
		await begin()
		I.mode = cut
		rich(800)
		put()
		var waiting: Array = I.waits
		I.waits = []
		home()
		I.mode = ""
		if cut == "before":
			other(900)
			await knock()
			ok("asked, for both went on", m.title.step == "two")
			press("섬에 있는 기록")
			await knock_end()
			ok("the island's: %d, and it is the one they have in common" % beom(), m.title.step == "out" and beom() == 900 and m.net.page.rev == 2)
			lives("back at the first", 950)
			ok("and the other's is laid by there", I.olds.any(func(o): return o[1].mine.beom == 900.))
		else: # the answer comes only after the question
			other(900)
			knock() # waits beside it
			await create_timer(.3).timeout
			ok("no question before the answer", m.title.step == "asking")
			for w in waiting:
				w.call()
			await create_timer(.5).timeout
			ok("then the question", m.title.step == "two" and there() == 900)
			press("이 기기에 있는 기록")
			await knock_end()
			put()
			ok("mine was chosen: %d" % there(), there() == 800 and I.olds.any(func(o): return o[1].mine.beom == 900. and o[2]))
			lives("after choosing", 850)

	print("P2-2 an answer that comes after everything else")
	await begin()
	I.mode = "late"
	rich(800)
	put()
	var late: Array = I.waits
	I.waits = []
	home()
	I.mode = ""
	m.net.page.busy = false # the question gave up waiting; the answer comes all the same
	other(900)
	await knock()
	ok("only the island's has changed since: no question", m.title.step == "out" and beom() == 900 and m.net.page.rev == 3)
	rich(950)
	for w in late:
		w.call()
	ok("the old answer changes nothing: rev %d, %d" % [m.net.page.rev, beom()], m.net.page.rev == 3 and beom() == 950 and m.net.page.owed and not m.net.page.busy)
	lives("and after it", 960)

	print("P3-1 written there, and only the answer was lost")
	for how in ["on", "off"]:
		for more in [false, true]:
			await begin()
			I.mode = "after"
			rich(800)
			put()
			ok("it did arrive", there() == 800 and m.net.page.rev == 1)
			if more:
				rich(850)
			I.mode = ""
			if how == "off":
				await again()
			else:
				home()
			await knock()
			ok("%s, %s: no question (%s), and nothing of it lost" % [how, more, m.title.step], m.title.step == "out" and beom() == (850 if more else 800) and m.net.page.rev == 2)
			var r := I.rev
			put()
			ok("%s, %s: one writing more at most" % [how, more], I.rev == r + int(more) and there() == beom() and m.net.page.unsettled() == "")
			lives("afterwards", 990)

	print("P3-2 the same, and another computer has written since")
	for more in [false, true]:
		await begin()
		I.mode = "after"
		rich(800)
		put()
		if more:
			rich(850)
		I.mode = ""
		other(900)
		await again()
		await knock()
		if not more:
			ok("only the island went on: its page, without a question", m.title.step == "out" and beom() == 900)
			ok("and what was here is laid by", DirAccess.get_files_at(DIR).size() and Array(DirAccess.get_files_at(DIR)).any(func(f): return "before-island" in f))
		else:
			var here := FileAccess.get_file_as_string(DIR + "/island.json")
			ok("both went on: asked", m.title.step == "two")
			ok("neither is put forward: " + words(m.title.trouble), "이 기기와 섬에 다른 기록이 있어요" in words(m.title.trouble) and "900범" in words(m.title.trouble) and "850범" in words(m.title.trouble))
			var l: Array = m.title.trouble.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion())
			ok("two of a size, and the way back is the one in hand", l.size() == 3 and l[0].custom_minimum_size == l[1].custom_minimum_size and l[0].get_theme_font_size("font_size") == l[1].get_theme_font_size("font_size") and l[2].has_focus())
			press("돌아가기")
			ok("back: both are as they were", there() == 900 and FileAccess.get_file_as_string(DIR + "/island.json") == here)
			await knock()
			ok("and asked again", m.title.step == "two")
		lives_or_choose(more)

	print("P3-3 what else may come between")
	await begin() # while you look at the two, the other goes on
	rich(800)
	other(900)
	await knock()
	ok("asked", m.title.step == "two")
	other(910)
	press("이 기기에 있는 기록")
	await knock_end()
	ok("it has changed meanwhile: asked anew, %s" % words(m.title.trouble), m.title.step == "two" and there() == 910 and "910범" in words(m.title.trouble))
	press("이 기기에 있는 기록")
	await knock_end()
	m.net.page.t = 99.
	var off_then := I.rev
	await again() # switched off before it was written
	await knock()
	put()
	ok("chosen once is chosen: %s %d" % [m.title.step, there()], m.title.step == "out" and there() == 800 and I.rev == off_then + 1 and I.olds.any(func(o): return o[1].mine.beom == 910. and o[2]))
	lives("and on", 820)
	for code in ["423", "426"]:
		await begin()
		I.mode = code
		rich(800)
		put()
		ok("%s: not taken, and still owed (%s)" % [code, m.net.page.unsettled()], there() == 700 and m.net.page.owed and beom() == 800)
		I.mode = ""
		home()
		await knock()
		ok("%s: in again without a question" % code, m.title.step == "out" and beom() == 800)
		lives(code, 830)
	await begin() # the owner turned it back while an answer was lost
	I.mode = "after"
	rich(800)
	put()
	I.mode = ""
	var was: Dictionary = I.page.duplicate(true)
	was.mine.beom = 700
	I.write(I.rev, "turned back to 1", was)
	await again()
	await knock()
	ok("turned back by hand: that is what counts, %d" % beom(), m.title.step == "out" and beom() == 700 and m.net.page.rev == 3)
	lives("after that", 720)
	await begin() # somebody else's page
	var strange: Dictionary = I.page.duplicate(true)
	strange.who = "minjae"
	strange.mine.beom = 5
	I.write(I.rev, "strange-1", strange)
	home()
	await knock()
	ok("another friend's page is not taken for yours", beom() == 700 and m.me.who == "hohyeon")
	await begin() # what both have in common cannot be written down
	DirAccess.make_dir_recursive_absolute(abs_(DIR + "/page.json.new"))
	I.mode = "after"
	rich(800)
	put()
	I.mode = ""
	rich(850)
	DirAccess.remove_absolute(abs_(DIR + "/page.json.new"))
	await again()
	await knock()
	ok("nothing was noted: then it asks, and takes nothing for agreed (%s)" % m.title.step, m.title.step == "two" and beom() == 850 and there() == 800)
	# a writing that arrives after the next has been begun
	await begin()
	I.mode = "slow"
	rich(800)
	put()
	var slow: Array = I.waits
	I.waits = []
	await again()
	I.mode = ""
	await knock()
	ok("it has not come yet: in", m.title.step == "out" and m.net.page.rev == 1)
	for w in slow: # now it does, before the next
		I.write(1, str(m.net.page.sent.id), m.net.page.now())
	rich(870)
	put()
	ok("your own, come late: no quarrel over it", not m.net.page.clash and m.net.page.rev == 2)
	put()
	ok("and the newer after it: %d" % there(), there() == 870 and m.net.page.unsettled() == "")
	# and a real quarrel in the middle of a walk
	other(900)
	rich(880)
	put()
	ok("a real one: nothing is written over it", m.net.page.clash and there() == 900 and beom() == 880)
	var n := I.puts
	put()
	ok("nor tried again", I.puts == n)
	home()
	await knock()
	ok("but asked", m.title.step == "two")
	print("asked %d problems %d" % [asked, bad])
	off()
	wipe(DIR)
	DirAccess.remove_absolute(abs_(DIR))
	quit(1 if bad else 0)
func knock_end() -> void:
	for i in 20:
		if m.title.step != "asking":
			break
		await create_timer(.05).timeout
	if m.title.step == "out":
		m.title.visible = false
		m.net.state = "on"
func lives_or_choose(choose: bool) -> void:
	if choose:
		press("섬에 있는 기록")
		ok("the island's, then: %d" % beom(), beom() == 900 and m.title.step == "out")
	lives("and on from there", 905)
