extends SceneTree
## godot --headless --path godot --script check_share.gd : a friend's home and yard as the island tells of them: the same here as there, changed while you
## are in it, asleep in bed or not, and never a letter of it in your own book. The island is made of nothing here; two real games are in moshi-server/homes.mjs
const DIR := "user://check_share"
var bad := 0
var asked := 0
var turns := 0
var parts := 0
var m
var H
var sc: GDScript
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func _process(_dt: float) -> bool:
	turns += 1
	if turns > 60:
		print("BAD it broke off before the end")
		quit(1)
	return false
func pass_(s: float) -> void:
	for i in int(s * 30.):
		m.tick(1. / 30., false)
func abs_(p: String) -> String:
	return ProjectSettings.globalize_path(p)
func wipe() -> void:
	DirAccess.make_dir_recursive_absolute(abs_(DIR))
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(abs_(DIR + "/" + f))
func into(w: String) -> void:
	m.go(m.shop.mats["home%d" % m.FRIENDS.find(w)])
	pass_(.3)
func room() -> Array: # what stands here: kind and place, in the order of the alphabet
	var b := Shop.base(H.here)
	var l: Array = m.haul.all.filter(func(q): return q.get("room", "") == H.here).map(func(q): return "%s %.2f %.2f %.2f" % [q.k, q.p.x - b.x, q.p.y - b.y, wrapf(q.a, 0., TAU)])
	l.sort()
	return l
func want(put: Array, floor_ := 0) -> Array:
	var l: Array = put.filter(func(q): return q[1] == floor_).map(func(q): return "%s %.2f %.2f %.2f" % [q[0], q[2], q[3], wrapf(q[4], 0., TAU)])
	l.sort()
	return l
func yard(w: String) -> Array:
	return m.haul.all.filter(func(q): return q.who == w and not q.has("room"))

func _go() -> void:
	wipe()
	m = Node3D.new() # dressed as the game below; a whole one would leave its first set of pages lying about
	var g := GDScript.new()
	g.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\n" % DIR
	g.reload()
	m.set_script(g)
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.set_meta("no_boat", true)
	m.become("hohyeon")
	m.begin()
	m.choose("day", "clear", true)
	m.G.wait = 1e6
	m.alone = 1e6
	H = m.homes
	var net = m.net
	sc = GDScript.new()
	sc.source_code = "extends Net\nvar calls := []\nfunc ask(path: String, method: int, body: String, then: Callable) -> void:\n\tcalls.append([path, method, body, then])\nfunc step(_dt: float) -> void:\n\tpass\n"
	sc.reload()
	net.set_script(sc)
	net.main = m
	net.url = "https://nowhere.invalid"
	net.key = "k"
	net.who = "hohyeon"
	net.state = "on"
	m.purse.all.dowon = Purse.fresh() # somebody else once played at this computer
	m.purse.all.dowon.home.size = 2
	var book: String = JSON.stringify(m.purse.all)

	# nothing heard yet
	into("minjae")
	ok("a home nobody has told of: the first bed and the first kitchen, %s, and you are told: %s" % [room(), m.hud.toast.text], room().size() == 2 and m.hud.toast.text.contains("아직 못 들었어요"))
	ok("and nobody's book is begun", not m.purse.all.has("minjae"))
	parts += 1

	# the island tells
	var h: Dictionary = m.haul.home("minjae")
	var put := [["cot", 0, -2.2, -1.2, 0.], ["piano", 0, 1.2, -2.2, 0.], ["stool", 0, 1.2, -1.2, 0.], ["floorlamp", 0, 3.2, 1.2, 0.], ["bigplant", 1, 1.4, -1.2, .7]]
	var first: Array = yard("minjae").map(func(q): return [q.k, q.p.x, q.p.y, q.a])
	var moved: Array = first.duplicate(true)
	moved[3][1] += .6
	var theirs := {size = 1, up = true, look = {wall = "mint", floor = "ondol", quilt = "rose"}, put = put, yard = moved, crops = [["radish", h.x + 4., h.z + 4., Purse.day() - 1, true], ["pumpkin", h.x + 5., h.z + 4., Purse.day() - 60, false]], wear = {top = "minjae", hair = "h_cloud", shoes = "from_the_moon"}}
	H.ask()
	net.calls.filter(func(q): return q[0] == "/homes")[0][3].call(200, JSON.parse_string(JSON.stringify({homes = [{who = "minjae", rev = 7, home = theirs}]})))
	pass_(.2)
	ok("the walls moved out while you were in it: %s" % H.shell(H.here), m.shop.id == "home4" and H.shell("home4") == "home2" and Place.stand(m.P.p, .15))
	ok("everything where it stands there: %s" % [room()], room() == want(put))
	ok("the paper too", H.of("minjae").look == {wall = "mint", floor = "ondol", quilt = "rose"} and H.laid.visible)
	ok("their yard as they left it", yard("minjae").all(func(q): return moved.any(func(v): return v[0] == q.k and Vector2(v[1], v[2]).distance_to(q.p) < .01)))
	ok("what they grow", m.play.others.minjae.size() == 2)
	ok("clothes this game does not know stay on their hanger", H.of("minjae").wear == {top = "minjae", hair = "h_cloud"})
	ok("who has none on the island has the first bed, whatever this computer once knew", H.of("dowon").size == 0 and H.of("dowon").put.size() == 2)
	ok("and not a letter of it in your book", JSON.stringify(m.purse.all) == book and not m.purse.all.has("minjae"))
	parts += 1

	# they are not here: asleep
	pass_(.4)
	ok("asleep in bed: %s" % [H.sleeper.keys()], H.sleeper.get("who") == "minjae" and H.sleeper.fig.pose == "snug" and H.sleeper.fig.wears.get("hair", "h_cloud") == "h_cloud" and H.sleeper.tag.text.contains("자는 중"))
	ok("and the lamps are out", H.lights.size() == 1 and H.lights[0].light_energy == 0.)
	var bed: Dictionary = H.sleeper.bed
	for a in 24:
		var at: Vector2 = bed.p + Vector2.from_angle(a * PI / 12.) * 1.25
		if Place.stand(at, .2):
			m.go(at)
			m.face(m.P, bed.p)
			m.P.a = m.P.want
			break
	pass_(.1)
	ok("you do not climb in with them: %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "hush")
	m.doing("act")
	pass_(1.6)
	ok("a hand on the quilt, and they sleep on: %s" % m.P.act, H.sleeper.get("who") == "minjae" and H.sleeper.fig.smile > 0.)
	m.stop()
	net._hear(JSON.stringify({t = "came", who = "minjae"}))
	pass_(.2)
	net._hear(JSON.stringify({t = "gone", who = "minjae"}))
	pass_(.2)
	m.go(H.sleeper.bed.p + Vector2(1.25, .3) if H.sleeper else m.P.p)
	pass_(.1)
	for i in 4: # X again and again: on the edge at most, never on top of them
		m.doing("rest")
		pass_(1.2)
		ok("beside them, not on them (%s, %s)" % [m.P.act, m.P.fig.pose], H.sleeper.get("who") == "minjae" and not (m.P.act == "sit" and m.P.fig.pose == "lie" and m.P.p.distance_to(H.sleeper.bed.p) < .8))
	m.stop()
	net._hear(JSON.stringify({t = "came", who = "minjae"}))
	pass_(.2)
	ok("they come back: nobody is asleep, and the lamp is lit", H.sleeper.is_empty() and H.lights[0].light_energy > .1)
	parts += 1

	# a wall of shelves goes up between you and the door
	var tell_ := func(o: Dictionary, rev: int) -> void: net._hear(JSON.stringify({t = "home", who = "minjae", rev = rev, home = o}))
	var shut := theirs.duplicate(true)
	var mat: Vector2 = m.shop.mats["home4"] - Shop.base("home4")
	shut.put = []
	for i in 9:
		shut.put.append(["shelf", 0, -4.8 + i * 1.2, mat.y - 1.6, 0.])
	m.go(Shop.base("home4") + Vector2(0, -2.))
	pass_(.2)
	ok("free to go before it", not H.walled())
	tell_.call(shut, 7)
	pass_(.3)
	ok("a guest is never walled in: %s" % [m.P.p - m.shop.mats["home4"]], not H.walled() and m.P.p.distance_to(m.shop.mats["home4"]) < .6)
	tell_.call(theirs, 7)
	pass_(.3)

	# something changes while you sit there
	var tell := func(o: Dictionary, rev: int) -> void: net._hear(JSON.stringify({t = "home", who = "minjae", rev = rev, home = o}))
	var stool: Dictionary = m.haul.all.filter(func(q): return q.k == "stool" and q.has("room"))[0]
	var seat := func() -> bool:
		for a in 16:
			var at: Vector2 = stool.p + Vector2.from_angle(a * PI / 8.) * .7
			if Place.stand(at, .2):
				m.go(at)
				var s: Array = m.haul.seat(at)
				if s and is_same(s[3], stool):
					m.doing("rest")
					pass_(1.2)
					return m.P.act == "sit"
		return false
	ok("you sit on their stool", seat.call())
	var two := theirs.duplicate(true)
	two.put[3] = ["floorlamp", 0, -3.4, 1.4, 0.]
	tell.call(two, 8)
	pass_(.2)
	ok("the lamp is carried across the room and you stay where you are", m.P.act == "sit" and room() == want(two.put) and m.haul.all.has(stool))
	two.put.remove_at(2)
	tell.call(two, 9)
	pass_(1.)
	ok("the stool is put away: you are on your feet, %s" % m.P.act, m.P.act == "idle" and Place.stand(m.P.p, .15) and room() == want(two.put))
	m.go(Shop.base("home4") + Vector2(0., .5))
	two.put.append(["bigplant", 0, 0., .5, 0.])
	tell.call(two, 10)
	pass_(.4)
	ok("something is put down where you stand: you stand beside it", Place.stand(m.P.p, .15) and room() == want(two.put))
	tell.call(theirs, 6)
	pass_(.2)
	ok("yesterday's news changes nothing", room() == want(two.put))
	# upstairs, and it is all taken apart there
	m.shop.climb(true)
	pass_(1.6)
	ok("upstairs: %s %s" % [m.shop.id, room()], m.shop.id == "up4" and room() == want(two.put, 1))
	two.put = two.put.filter(func(q): return q[1] == 0)
	tell.call(two, 11)
	pass_(.3)
	ok("bare above, and you are still there", room().is_empty() and m.shop.id == "up4")
	m.shop.doing("leave")
	pass_(1.6)
	ok("down again", m.shop.id == "home4")
	m.shop.doing("leave")
	pass_(1.6)
	ok("and out", m.shop.id == "" and Place.stand(m.P.p, .2))
	parts += 1

	# in the middle of a door
	into("minjae")
	m.go(m.shop.mats.home4)
	m.shop.doing("leave")
	two.size = 2
	tell.call(two, 12)
	pass_(1.8)
	ok("told while you go out: you are out, and it is as large as they made it", m.shop.id == "" and int(H.of("minjae").size) == 2)
	into("minjae")
	ok("the next time it is that large: %s" % H.shell(H.here), H.shell("home4") == Homes.SIZES[2] and room() == want(two.put))
	# nonsense
	for o in [null, 7, [], {}, {size = "x", put = 5, yard = {}, look = []}, {put = [["cot"], ["cot", 0, INF, 0, 0], ["cot", 0, 900., 0., 0.], ["<b>", 0, 0., 0., 0.]], yard = [["stool", 0., 0., 0.]], crops = [["radish", 0., 0., 1, true]]}]:
		H.hear("gangjae", 3, o)
		pass_(.1)
	ok("nonsense stands nowhere", H.of("gangjae").put.is_empty() and H.of("gangjae").yard.is_empty() and H.of("gangjae").crops.is_empty() and yard("gangjae").size() == Haul.FIRST.size())
	net._hear(JSON.stringify({t = "home", who = "hohyeon", rev = 99, home = theirs}))
	pass_(.1)
	ok("nobody tells you of your own home", not H.seen.has("hohyeon") and JSON.stringify(m.purse.all) == book)
	ok("no moving a friend's things", not H.mine() and m.haul.near(m.P.p, m.P.a, 3.).is_empty())
	parts += 1

	# the next day, and the island does not answer
	pass_(.2)
	var was: Array = H.of("minjae").put.duplicate(true)
	H.seen = {}
	H.told = false
	H.all_told = false
	H.recall()
	pass_(.2)
	ok("as they were last seen", str(H.of("minjae").put) == str(was) and H.of("minjae").size == 2)
	net.url = "https://another.invalid"
	H.seen = {}
	H.recall()
	pass_(.1)
	ok("but not on another island", not H.seen.has("minjae"))
	parts += 1
	# the list and the news come by two roads, and either may be first
	net.url = "https://nowhere.invalid"
	var row := func(o: Dictionary, rev: int) -> Dictionary: return JSON.parse_string(JSON.stringify({homes = [{who = "minjae", rev = rev, home = o}]}))
	var small: Dictionary = theirs.duplicate(true)
	small.size = 0
	small.up = false
	var big := func() -> bool: return int(H.of("minjae").size) == 1 and H.of("minjae").up
	var begin := func() -> Callable: # the line is laid anew; they have a small home as far as we know
		H.hear("minjae", 0, small)
		pass_(.1)
		H.anew()
		return net.calls[-1][3]
	var a_: Callable = begin.call()
	a_.call(200, {homes = []})
	tell_.call(theirs, 8)
	pass_(.1)
	ok("an empty list, then news", H.seen.has("minjae") and big.call())
	a_ = begin.call()
	tell_.call(theirs, 8)
	a_.call(200, {homes = []})
	pass_(.1)
	ok("news, then a list from before it: they are still there", H.seen.has("minjae") and big.call())
	a_ = begin.call()
	tell_.call(theirs, 8)
	pass_(.1)
	a_.call(200, row.call(small, 7))
	pass_(.1)
	ok("news, then an older row: the news stays", big.call())
	a_ = begin.call()
	tell_.call(small, 8)
	a_.call(200, row.call(theirs, 9))
	pass_(.1)
	ok("news, then a newer row: the row", big.call())
	tell_.call(theirs, 9)
	tell_.call(theirs, 9)
	pass_(.1)
	ok("told twice: once", big.call() and H.late.is_empty())
	a_ = begin.call()
	var b_: Callable = begin.call()
	b_.call(200, row.call(theirs, 5))
	a_.call(200, {homes = []})
	pass_(.1)
	ok("an answer to a question from before the line broke is not listened to", H.seen.has("minjae") and big.call())
	H.anew()
	net.calls[-1][3].call(200, row.call(small, 2))
	pass_(.1)
	ok("turned back to an earlier day by the owner: as it is told now, whatever the number", int(H.of("minjae").size) == 0)
	H.anew()
	net.calls[-1][3].call(200, {homes = []})
	pass_(.1)
	ok("and nobody there any more: the first bed", not H.seen.has("minjae"))
	H.anew()
	var n0: int = net.calls.size()
	for i in 6:
		net.calls[-1][3].call(0, {})
		pass_(10.)
	ok("no answer: asked three times more and no oftener: %d" % (net.calls.size() - n0), net.calls.size() - n0 == 3)
	H.anew()
	net.calls[-1][3].call(503, {})
	pass_(3.5)
	net.calls[-1][3].call(200, row.call(theirs, 5))
	pass_(.1)
	ok("a stumble, and then it is told after all", big.call())
	H.told = false
	H.all_told = false
	# an older island that knows of no homes
	H.ask()
	net.calls[-1][3].call(404, {})
	ok("an older island: told so, and nothing breaks", not H.told)
	parts += 1
	ok("all seven parts came to their end: %d" % parts, parts == 7)
	net.url = ""
	net.key = ""
	net.state = ""
	net.page = null
	wipe()
	DirAccess.remove_absolute(abs_(DIR))
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))
