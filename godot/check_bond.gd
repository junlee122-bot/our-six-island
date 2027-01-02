extends SceneTree
## 정, what they say and what they write: the rules, a month with everybody, and the pages of the notebook.
##   godot --headless --path godot --script check_bond.gd
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool, show := false) -> void:
	asked += 1
	if not yes:
		bad += 1
	if not yes or show:
		print("  ok   " if yes else "PROBLEM ", what)
func step(n := 1) -> void:
	for i in n:
		m.tick(.05)
func meet(w: String) -> void: # walk up to them and read to the end of their first words
	m.talk_to(m.crowd.filter(func(q): return q.who == w)[0])
func through() -> void:
	for i in 40:
		if not m.talking or m.hud.picks.visible:
			return
		m.next_line()
func on(d: int) -> void: # that many days from today
	Purse.ahead = d
## Nobody says what is not so: how long it was, what the two of you never did, what does not stand in your yard, what you have not read.
func known(b: Bond, w: String, ago := 1, n := 4) -> Dictionary:
	var r := Bond.fresh()
	r.n = n
	r.met = Purse.day() - ago - 20
	r.last = Purse.day() - ago
	b.all()[w] = r
	return r
func only(b: Bond, w: String, k: String) -> Dictionary: # everything else has been said this week
	for q in b.pool(w):
		if q != k:
			b.of(w).said[q] = Purse.day()
	return b.opening(w)
func context(b: Bond, all: Array) -> void:
	print("only what is so")
	m.become("chaerin")
	on(100)
	b.morning()
	m.choose("day", "clear", true)
	for d in [7, 11, 12, 13, 40]:
		on(100 + d)
		b.post().day = Purse.day() - d
		b.morning()
		known(b, "makima", d)
		var o := b.opening("makima")
		ok("마키마 after %d days: %s" % [d, o.l[0]], o.key == "long" and o.l[0].contains("열이틀") == (d == 12))
	# on the island every day, only not to see them
	on(200)
	b.morning()
	for d in 9:
		on(200 + d)
		b.morning()
	known(b, "gabung", 8)
	ok("nobody welcomes you back who never left", b.opening("gabung").key != "long")
	on(230)
	b.morning()
	known(b, "naru", 22)
	var o := b.opening("naru")
	ok("나루 speaks of no race that never was: %s" % o.l[0], o.key == "long" and not o.l[0].contains("지난번"))
	for w in all + ["naru", "danchu"]:
		for t in ["day", "dusk", "night"]:
			m.sky.time = t
			known(b, w)
			o = only(b, w, "")
			ok("%s, %s, when all is said: %s" % [w, t, o.l[0]], o.key == "" and o.l[0] != "" and o.l[0] != b._line(w, "hello") and not str(o.l).contains("처음 뵙") and not str(o.l).contains("처음 오신"))
	m.sky.time = "day"
	var yard: Array = m.purse.mine().yard
	for q in [[["stool", 1., 1., 0.], false], [["table", 1., 1., 0.], true]]:
		m.purse.mine().yard = [q[0]]
		known(b, "danchu")
		o = only(b, "danchu", "yard")
		ok("단추, with a %s in the yard: %s" % [q[0][0], o.l[0]], o.key == "yard" and o.l[0].contains("탁자") == q[1])
		for w in all:
			known(b, w)
			ok("%s says nothing of a yard they do not stand in" % w, not "yard" in b.pool(w))
	m.purse.mine().yard = yard
	m.sky.weather = "snow"
	for w in all:
		known(b, w)
		ok("%s: no spring while it snows" % w, not "spring" in b.pool(w))
	m.sky.weather = "clear"
	ok("and spring again when it does not", "spring" in b.pool("ttukkang"))
	# her note, read or not
	var r := known(b, "mongeul", 1, 31)
	r.story = {done = 1, day = Purse.day() - 3, picks = {"14": 0}, note = 30}
	r.said = {"14": 1, "story14": Purse.day() - 2}
	b.post().box.append({w = "mongeul", k = "note30", read = false, d = Purse.day(), out = false, re = -9})
	ok("the note is not read: %s" % [m.story.asks("mongeul")], m.story.asks("mongeul")[0][0] == "오늘은 같이 이름 불러 볼까?")
	b.post().box.back().read = true
	ok("now it is", m.story.asks("mongeul")[0][0] == "쪽지 보고 왔어")
	# two chapters behind each other, and nothing of the first is lost
	r = known(b, "mongeul", 1, 45)
	r.story = {done = 2, day = Purse.day() - 1, picks = {"14": 1, "30": 0}, note = 30}
	o = b.opening("mongeul")
	ok("the older answer first, before how near you have come: %s" % o.l[0], o.key == "story14" and o.l[0] == Story.AFTER.mongeul[14][1])
	b.heard()
	ok("one a day", b.opening("mongeul").key != "story30")
	on(231)
	ok("and the next another day", b.opening("mongeul").key == "story30")
func _init() -> void:
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 3, day = 2, hour = 3, minute = 0, second = 0}) # a season without small scenes of its own (check_faces has those)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.story.days.spare.on = false # a free moment has its own words (check_spare.gd)
	m.title.visible = false
	m.started = true
	var b: Bond = m.bond
	var all: Array = Cast.ids().filter(func(w): return not Guests.is_guest(w))
	print("words")
	ok("twenty-two, each with words, letters, work and a name", all.size() == 22 and all.all(func(w): return Bond.said.has(w) and Bond.wrote.has(w) and Talk.WORDS.has(w) and m.hud.NAMES_.has(w)))
	for w in all:
		for k in ["morning", "day", "dusk", "night", "rain", "snow", "spring", "joke", "hello", "long", "reply", "heart", "14", "30", "60", "100", "bye"]:
			ok("%s has something for %s" % [w, k], b._line(w, k).length() > 3)
		for k in ["0", "14", "30", "60", "100"]:
			ok("%s writes at %s, with something in the envelope" % [w, k], Bond.wrote[w].has(k) and Bond.wrote[w][k][0].length() > 8 and Bond.wrote[w][k][1] != "")
	for g in Guests.ALL: # they have no house, so no letters and no word about an answer
		ok("%s, a guest, has words and work" % g[0], Bond.said.has(g[0]) and Talk.WORDS.has(g[0]) and m.hud.NAMES_.has(g[0]) and Cast.has(g[0]) and not Bond.wrote.has(g[0]))
		for k in ["morning", "day", "dusk", "night", "rain", "snow", "spring", "joke", "hello", "long", "heart", "other", "fish", "yard", "play", "14", "30", "60", "100", "bye"]:
			ok("%s has something for %s" % [g[0], k], b._line(g[0], k).length() > 3)
	for k in Bond.INSIDE:
		ok("what is in %s is a real thing" % k, not Goods.about(Bond.INSIDE[k][0]).is_empty())
	print("a day")
	m.become("seungjun")
	on(0)
	ok("nobody is known at first", all.all(func(w): return not b.met(w)))
	ok("and no letter comes", b.morning() == 0 and b.unread() == 0)
	m.choose("day", "clear", true)
	var o := b.opening("mongeul")
	ok("the first words are for somebody new", o.key == "hello" and o.l[0] == b._line("mongeul", "hello"))
	ok("nothing counts before they are read", not b.met("mongeul") and int(b.of("mongeul").n) == 0)
	b.heard()
	ok("read: met, and two closer", b.met("mongeul") and int(b.of("mongeul").n) == 2)
	for i in 6:
		b.opening("mongeul")
		b.heard()
	ok("seven talks in a day are one greeting", int(b.of("mongeul").n) == 2)
	ok("a thing they love: only what is left of the six", b.gave("mongeul", "apple") == 4 and int(b.of("mongeul").n) == 6)
	ok("a second present is taken, and brings nothing", b.gave("mongeul", "daisy") == 0 and b.of("mongeul").tastes.daisy == "love")
	ok("another is another", b.greet("lux") == 2 and b.gave("lux", "daisy") == 3 and int(b.of("lux").n) == 5)
	ok("what they do not like costs nothing", b.gave("ttukkang", "daisy") == 0 and int(b.of("ttukkang").n) == 0)
	on(1)
	ok("tomorrow they are greeted again", b.greet("mongeul") == 2 and int(b.of("mongeul").n) == 8)
	b.of("mongeul").n = 99
	b.of("mongeul").up = 0
	ok("never more than a hundred", b.add("mongeul", 6) == 1 and int(b.of("mongeul").n) == 100 and b.add("mongeul", 6) == 0)
	ok("nothing takes any away", b.add("mongeul", -5) == 0 and int(b.of("mongeul").n) == 100)
	print("friends apart")
	m.become("hohyeon")
	ok("one friend's bonds are not another's", not b.met("mongeul"))
	ok("nasera: 처음 뵙겠습니다, and yet", b.opening("nasera").key in ["hello", "known"])
	b.heard()
	ok("they start at forty, nothing added on the day", int(b.of("nasera").n) == 40 and b.greet("nasera") == 0)
	on(2)
	b.morning()
	ok("and their letter is their own", b.post().box.any(func(q): return q.w == "nasera") and b.letter(b.post().box.filter(func(q): return q.w == "nasera")[0])[0] == Bond.wrote["nasera-hohyeon"]["40"][0].replace("{me}", "호현"))
	o = b.opening("lux")
	ok("Lux knows a face: %s" % o.l[0], o.key == "known")
	b.heard()
	ok("only once", b.opening("lux").key != "known")
	print("a month with everybody")
	m.become("dowon")
	var said := {}
	var again := 0
	var most := 0
	var steps := {}
	for d in 40:
		on(10 + d)
		most = maxi(most, b.morning())
		m.sky.weather = ["clear", "clear", "rain", "clear", "snow"][d % 5]
		m.sky.time = ["day", "dusk", "night"][d % 3]
		for w in all:
			for t in 2:
				var q := b.opening(w)
				ok("%s says something on day %d (%s)" % [w, d, q.key], not q.l.is_empty() and str(q.l[0]).length() > 1 and q.l.all(func(s): return not "{" in Faces.named(s)[1]))
				if q.key and not q.key in ["rain", "snow"]:
					var at: String = w + q.key
					if said.has(at) and d - said[at] < Bond.AGAIN:
						again += 1
					said[at] = d
				b.heard()
			var was := int(b.of(w).n)
			b.gave(w, "conch")
			ok("%s: at most six in a day" % w, int(b.of(w).up) <= 6 and int(b.of(w).n) >= was)
			for l in b.post().box.filter(func(l): return l.w == w and int(l.re) < 0):
				l.read = true
				b.answer(l, d % 3)
			steps[Bond.step(b.of(w).n)] = true
	ok("no line comes back within the week: %d did" % again, again == 0, true)
	ok("every step was passed, and all are at the top", steps.size() == 6 and all.all(func(w): return int(b.of(w).n) == 100), true)
	ok("at most three letters in a morning: %d" % most, most == 3, true)
	var notes: Array = b.post().box.filter(func(q): return str(q.k).begins_with("note"))
	ok("one note for each who has a chapter to tell, and never two in a morning", notes.map(func(q): return q.w + q.k).all(func(k): return k.ends_with("note14")) and notes.size() == Story.TITLES.size() and range(1, notes.size()).all(func(i): return int(notes[i].d) > int(notes[i - 1].d)))
	var box: Array = b.post().box.filter(func(q): return not str(q.k).begins_with("note"))
	ok("every letter came at last, once: %d" % box.size(), box.size() == 110 and box.all(func(q): return box.filter(func(r): return r.w == q.w and r.k == q.k).size() == 1), true)
	ok("in order from each", all.all(func(w): return box.filter(func(q): return q.w == w).map(func(q): return q.k) == ["0", "14", "30", "60", "100"]))
	ok("and never two within two days from one", all.all(func(w):
		var l: Array = box.filter(func(q): return q.w == w)
		return range(1, l.size()).all(func(i): return int(l[i].d) - int(l[i - 1].d) >= 2)))
	on(70)
	b.morning()
	ok("after a long time they say so", b.opening("gwen").key == "long")
	context(b, all)
	print("answers and envelopes")
	m.become("minjae")
	on(0)
	for w in all:
		b.greet(w)
	on(9)
	ok("away nine days: five at most", b.morning() == 5 or b.post().box.size() <= 5)
	ok("not twice in a morning", b.morning() == 0)
	var l: Dictionary = b.post().box[0]
	var n := int(b.of(l.w).n)
	ok("an answer: three closer, once", b.answer(l, 0) == 3 and b.answer(l, 1) == 0 and int(b.of(l.w).n) == n + 3 and int(l.re) == 0)
	ok("and they speak of it", b.opening(l.w).key in ["reply", "long"])
	b.post().box.append({w = "volibas", k = "0", d = 1, read = true, re = -1, out = false})
	l = b.post().box.back()
	var bag: Array = m.purse.mine().bag
	for i in Purse.POCKETS:
		bag.append({k = Goods.KINDS.keys()[i % 6], n = Purse.PILE, cm = 0.})
	ok("a full bag: it stays in the envelope", not b.take_out(l) and not l.out)
	bag.clear()
	ok("room again: out it comes, once", b.take_out(l) and l.out and bag.size() == 1 and b.take_out(l) and bag[0].n == 1)
	print("kept")
	m.purse.save("user://test_bond.json")
	var p := Purse.new()
	p.open("user://test_bond.json")
	ok("the book holds all of it", JSON.stringify(p.all.minjae.bond) == JSON.stringify(m.purse.all.minjae.bond) and p.all.minjae.post.box.size() == m.purse.all.minjae.post.box.size() and int(p.all.dowon.bond.lux.n) == 100)
	DirAccess.remove_absolute("user://test_bond.json")
	var odd := Bond.clean({lux = {n = 900, up = "x", said = [], tastes = {daisy = "adore", glass = "love"}}, nobody = {n = 3}, gwen = 5, shanks = {n = -4, met = true}})
	ok("nonsense is left out", odd.size() == 2 and odd.lux.n == 100 and odd.lux.up == 0 and odd.lux.tastes == {glass = "love"} and odd.shanks.n == 0 and Bond.clean("x").is_empty() and Bond.clean_post([1]).box.is_empty() and Bond.clean_post({day = "a", box = [1, {w = "lux"}, {w = "who", k = "0", d = 1}, {w = "lux", k = "0", d = 3.}]}).box.size() == 1)
	print("in the game")
	step(60)
	m.become("yuchan")
	on(0)
	m.sky.weather = "clear"
	m.sky.time = "day"
	meet("jjajang")
	ok("talking, nothing counted yet", m.talking and not b.met("jjajang"))
	m.end_talk()
	ok("walked away before the end: not met", not b.met("jjajang"))
	meet("jjajang")
	through()
	ok("read through: met, a heart over them", b.met("jjajang") and int(b.of("jjajang").n) == 2 and m.hud.hearts.size() == 1, true)
	step(60)
	ok("the heart goes", m.hud.hearts.is_empty())
	m.purse.add("daisy", 0.)
	m.open_book("gift")
	m.give(0)
	ok("a present through the game", int(b.of("jjajang").n) == 5 and int(b.of("jjajang").gift) == Purse.day())
	m.end_talk()
	step(80)
	on(1)
	step(120)
	ok("the next morning a letter", b.unread() == 1 and m.flag.visible, true)
	var at: Vector2 = m.mailbox()
	m.shop.id = ""
	m.go(at)
	step(10)
	m.P.p = at + (Vector2(0, 0) - at).normalized() * 1.1
	m.P.act = "idle"
	var near: Array = m.nearest()
	ok("at the mailbox: %s" % str(near), near and near[0] == "mail", true)
	m.hud.heart(m.P.fig)
	step(4)
	ok("a heart close by is seen", m.hud.hearts.size() == 1 and m.hud.hearts[0].visible)
	m.doing("mail")
	m.hud.heart(m.P.fig)
	step()
	ok("no heart over the notebook", m.hud.hearts.all(func(h): return not h.visible))
	ok("it opens on the letters", m.book.visible and m.book.mode == "mail")
	FolkPages.read(m.book, b.post().box[0], 0)
	ok("read, and the envelope over the box goes", b.unread() == 0)
	step(100)
	ok("gone", not m.flag.visible)
	m.book.turn("folk")
	for i in Cast.ids().size():
		m.book.sel = i
		m.book.draw_all()
	FolkPages.full = true
	m.book.draw_all()
	FolkPages.full = false
	m.book.turn("bag")
	m.book.turn("mail")
	ok("the pages turn", m.book.mode == "mail" and m.book.sel == -1)
	m.book.close()
	for w in Main_.FRIENDS:
		m.become(w)
		var q: Vector2 = m.mailbox()
		ok("%s has a mailbox where theirs stands" % w, m.isle != null and Place.walk_y(q.x, q.y) > -.1)
	Purse.ahead = 0
	print("asked %d   problems %d" % [asked, bad])
	quit(bad)
const Main_ := preload("res://main.gd")
