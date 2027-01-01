extends SceneTree
## Three lines for somebody who was away (welcome.gd): only after seven whole days, once, only what is so, the map only while there is something to see.
##   godot --headless --path godot --script check_welcome.gd
var bad := 0
var asked := 0
var m: Node3D
var W: Welcome
var D := Kst.number(2027, 11, 20)
const WEEK := 7. * 86400.
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func secs(t: float) -> void:
	for i in int(t / .1):
		m.tick(.1)
func box() -> Array:
	return m.bond.post().box.filter(func(q): return Welcome.is_news(q.k))
func clock(t: float) -> void:
	Kst.lived = -1
	Kst.pin = t
func friend(w := "seungjun") -> void:
	m.story.stop()
	if m.book.visible:
		m.book.close()
	m.become(w)
	clock(Kst.dawn(D) + 5. * 3600.)
	var p: Dictionary = m.purse.mine()
	p.erase("away")
	p.errand = Errand.blank()
	p.post = {day = Kst.day(), box = []}
	for q in m.bond.all().keys():
		m.bond.all().erase(q)
	var r := Bond.fresh()
	r.met = Kst.day() - 30
	r.last = Kst.day()
	m.bond.all().jjajang = r
	m.ledger.way = "all"
	m.ledger.live = {}
	m.shared.plan = {}
	m.net.url = ""
	m.hall.heard = false
	m.hall.stands = {}
	secs(6.)
func away(t: float) -> void: # the game shut, and opened again so much later
	var page: Dictionary = JSON.parse_string(JSON.stringify(m.purse.mine()))
	clock(Kst.now() + t)
	m.purse.mine().away = Welcome.clean(page.get("away"))
	W.t = 0.
func _init() -> void:
	go.call_deferred()
func go() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.begin()
	m.title.visible = false
	m.alone = 1e9
	W = m.welcome

	friend()
	ok("the first time nothing is known: only from now on", box().is_empty() and m.purse.mine().away.at > 0.)
	away(WEEK - 60. - 6.)
	secs(1.)
	ok("167 hours and 59 minutes: nothing", box().is_empty())
	friend()
	away(WEEK)
	secs(1.)
	ok("168 hours: one", box().size() == 1)
	secs(30.)
	ok("and only one", box().size() == 1)
	away(3600.)
	secs(6.)
	ok("nor another when you look in again", box().size() == 1)
	ok("it is not read yet, and the flag is up", not box()[0].read and m.flag.visible)
	var n0 := int(m.bond.of("jjajang").n)
	away(WEEK + 5.)
	secs(6.)
	ok("the next time you were away: one more", box().size() == 2)
	# six mornings are not a week, nor seven of them by the calendar
	friend()
	clock(Kst.dawn(D + 1) - 60.)
	m.purse.mine().away = {at = Kst.now()}
	away(WEEK - 3600.)
	ok("seven mornings have come", Kst.day() >= D + 6)
	secs(6.)
	ok("but not 168 hours", box().is_empty())
	# nobody who does not know the postman; nobody in the middle of something
	friend()
	m.bond.all().erase("jjajang")
	away(WEEK * 3)
	secs(6.)
	ok("not from somebody you have not met", box().is_empty())
	friend()
	away(WEEK * 2)
	m.title.visible = true
	secs(6.)
	ok("not at the first page", box().is_empty() and Kst.now() - m.purse.mine().away.at > WEEK)
	m.title.visible = false
	secs(6.)
	ok("but after it", box().size() == 1)
	# a clock that went back
	friend()
	away(-WEEK * 2)
	secs(6.)
	ok("a clock that went back is no absence", box().is_empty())

	# ---- what it says
	friend()
	away(WEEK)
	secs(1.)
	ok("nothing new: %s" % [box()[0].k], box()[0].k == "news:none" and W.way(box()[0].k).is_empty())
	friend()
	m.purse.mine().errand.on.ER27_4 = {day = D, part = 0, seen = [], pick = 0}
	away(WEEK)
	secs(1.)
	ok("the errand you took on", box()[0].k == "news:ask:ER27_4" and W.lines(box()[0].k)[1].contains("모루 밑의 단추"))
	ok("with a way there", W.way(box()[0].k)[0] == "수첩에서 보기")
	W.way(box()[0].k)[1].call()
	ok("to that page", m.book.visible and m.book.mode == "folk" and FolkPages.order(m.book)[m.book.sel] == "ttukkang")
	m.book.close()
	m.purse.mine().errand.on = {}
	ok("once it is done there is no button", W.way(box()[0].k).is_empty())
	for k in Year.TOGETHER:
		friend()
		m.shared.plan = {k: [D + 3, D + 9]}
		away(WEEK)
		secs(1.)
		ok("what is on now: " + k, box()[0].k == "news:feast:" + k and W.way(box()[0].k)[0] == "달력 보기")
		away(3 * 86400.)
		ok("over: no button", W.way(box()[0].k).is_empty())
		friend()
		m.shared.plan = {k: [D - 3, D + 9]}
		away(WEEK)
		secs(1.)
		ok("one that you had seen begin is no news", box()[0].k == "news:none")
	# the museum
	friend()
	m.net.url = "http://127.0.0.1:9"
	m.net.state = "off"
	m.hall.hear({shown = {carp = ["dowon"], shell = ["seungjun"]}, takes = Hall.TAKES})
	W.t = 0.
	secs(1.)
	ok("what stood there when you left: %s" % [m.purse.mine().away], m.purse.mine().away.shown == ["carp", "shell"])
	away(WEEK)
	m.hall.hear({shown = {carp = ["dowon"], shell = ["seungjun"], goldfish = ["minseo"], wood = ["seungjun"]}, takes = Hall.TAKES})
	secs(1.)
	ok("the goldfish: %s" % [W.lines(box()[0].k)], box()[0].k == "news:hall:goldfish" and W.lines(box()[0].k)[1] == "박물관에 금붕어가 왔습니다.")
	ok("who brought it is not said", not "".join(W.lines(box()[0].k)).contains("민서"))
	W.way(box()[0].k)[1].call()
	secs(1.)
	ok("the museum on the map", m.c.wide and m.sought == "door:museum" and m.sought_tags[1].visible and not m.sought_tags[0].visible)
	m.look_wide()
	secs(1.)
	ok("and folded again", m.sought == "" and not m.sought_tags[1].visible)
	away(WEEK)
	secs(6.)
	ok("not told twice", box()[1].k == "news:none")
	friend()
	m.net.url = "http://127.0.0.1:9"
	m.net.state = "off"
	m.hall.heard = false
	m.purse.mine().away = {at = Kst.now(), shown = ["carp"]}
	away(WEEK)
	secs(20.)
	ok("the island has not said what stands there: it waits", box().is_empty())
	secs(40.)
	ok("but not for ever, and then it says nothing of it", box().size() == 1 and box()[0].k == "news:none" and m.purse.mine().away.shown == ["carp"])
	# somebody moved in
	friend()
	m.ledger.way = "few"
	m.ledger.live = {ttukkang = ["smith", D - 9], charong = ["tea", D + 4]}
	away(WEEK)
	secs(1.)
	ok("who moved in meanwhile: %s" % [W.lines(box()[0].k)], box()[0].k == "news:home:charong" and W.way(box()[0].k).size() == 2)

	# ---- every letter that can be: three lines, each on one line of the sheet, and read from the book
	var all := ["news:none"]
	all.append_array(Hall.TAKES.map(func(k): return "news:hall:" + k))
	all.append_array(Year.TOGETHER.keys().map(func(k): return "news:feast:" + k))
	all.append_array(Cast.ids().map(func(k): return "news:home:" + k))
	all.append_array(Errand.words().keys().map(func(k): return "news:ask:" + k))
	all.append_array(["news:hall:what_is_this", "news:later:x", "news:home", "news"])
	friend()
	m.bond.post().box = all.map(func(k): return {w = "jjajang", k = k, d = Kst.day(), read = false, re = -1, out = false, v = -1})
	var back := Bond.clean_post(JSON.parse_string(JSON.stringify(m.bond.post())))
	ok("they come back as they were", back.box == m.bond.post().box)
	for k in all:
		var l: Array = W.lines(k)
		ok("three lines: " + k, l.size() == 3 and l.all(func(s): return s.length() > 4 and not s.contains("어제") and not s.contains("일 만") and m.hud.ui.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x < 486.))
	m.open_book("mail")
	for i in all.size():
		FolkPages.read(m.book, m.bond.post().box[all.size() - 1 - i], i)
		ok("no answer is asked for: " + all[all.size() - 1 - i], not m.book.find_children("*", "Button", true, false).any(func(x): return x.text in Bond.ANSWERS))
	ok("all read", m.bond.unread() == 0)
	m.book.close()
	ok("and nobody is fonder for it", int(m.bond.of("jjajang").n) == n0)
	# the page: when you were last here is no change by itself
	var a := Pages.fingerprint(m.net.page.now() if m.net.page else {mine = m.purse.mine()})
	m.purse.mine().away = {at = 5., shown = ["x"]}
	ok("nothing to agree on again", a == Pages.fingerprint(m.net.page.now() if m.net.page else {mine = m.purse.mine()}))
	# a page nobody has played on is still such a one when the game has only looked about
	var P: Purse = m.purse
	P.all.chaerin = Purse.fresh()
	ok("nothing has happened to her", not P.touched("chaerin"))
	var clean_ := Pages.fingerprint({mine = P.all.chaerin})
	for q in [["errand", Errand.blank()], ["farm", Field.blank()], ["gifts", Presents.blank()], ["fold", {}], ["away", {at = 99., shown = []}]]:
		P.all.chaerin[q[0]] = q[1]
		ok("nor by a leaf that was laid in: " + q[0], not P.touched("chaerin") and Pages.fingerprint({mine = JSON.parse_string(JSON.stringify(P.all.chaerin))}) == clean_)
	P.all.chaerin.errand.offer = {"ER27_4": 0}
	ok("but by what stands on one", P.touched("chaerin") and Pages.fingerprint({mine = P.all.chaerin}) != clean_)
	P.all.chaerin.errand = Errand.blank()
	P.all.chaerin.farm.hoe = true
	ok("a hoe, too", P.touched("chaerin"))
	P.all.erase("chaerin")
	for junk in [null, 3, [], {}, {at = "x"}, {at = -4}, {at = NAN}]:
		ok("a spoilt one: %s" % [junk], Welcome.clean(junk).is_empty())
	m.net.url = ""
	print("asked %d, problems %d" % [asked, bad])
	m.queue_free()
	await process_frame
	quit(1 if bad else 0)
