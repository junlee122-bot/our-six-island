extends SceneTree
## godot --headless --path godot --script check_loss.gd : nothing that is yours is counted wrong: a full bag, a full store room, the island's page
## that this computer cannot write down, a writing that was asked twice, the letter's key, and where the rooms stand
const DIR := "user://check_loss"
## Where each room stood in the build the friends have (115550e). A friend who is in one of them is seen in it by every game, so these never move; new rooms come after them.
const FIRST := ["lamps", "clothes", "bakery", "post", "antique", "tavern", "harbor", "seed", "wood", "tea", "museum", "realty", "light", "lens",
	"home0", "home1", "home2", "home3", "home4", "home5", "home6", "home7", "home8", "up0", "up1", "up2", "up3", "up4", "up5", "up6", "up7", "up8", "hall", "playhouse", "mend", "pantry", "plum"]
var bad := 0
var asked := 0
var turns := 0
var parts := 0
var m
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
func bag() -> String:
	return JSON.stringify(m.purse.mine().bag)
func count(k: String) -> int:
	return m.purse.mine().bag.reduce(func(n, q): return n + (q.n if q.k == k else 0), 0)
func full(but := 0) -> void: # every pocket taken, `but` left free
	m.purse.mine().bag = range(Purse.POCKETS - but).map(func(_i): return {k = "stone", n = Purse.PILE, cm = 0.})
func abs_(p: String) -> String:
	return ProjectSettings.globalize_path(p)
func wipe() -> void:
	DirAccess.make_dir_recursive_absolute(abs_(DIR))
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(abs_(DIR + "/" + f))
	for f in DirAccess.get_directories_at(DIR):
		for q in DirAccess.get_files_at(DIR + "/" + f):
			DirAccess.remove_absolute(abs_(DIR + "/" + f + "/" + q))
		DirAccess.remove_absolute(abs_(DIR + "/" + f))

func _go() -> void:
	wipe()
	m = Node3D.new() # dressed as the game below; a whole one would leave its first set of pages lying about
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\n" % DIR
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.set_meta("no_boat", true)
	m.become("hohyeon")
	m.begin()
	m.choose("day", "clear", true)
	m.G.wait = 1e6
	m.alone = 1e6
	rooms()
	garden()
	letters()
	pot()
	earth()
	store()
	home()
	pages()
	door()
	ok("all nine parts came to their end: %d" % parts, parts == 9)
	wipe()
	DirAccess.remove_absolute(abs_(DIR))
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))

func rooms() -> void:
	var l: Array = Shop.order_()
	for i in FIRST.size():
		ok("%s still stands where it stood" % FIRST[i], l[i] == FIRST[i] and Shop.base(l[i]) == Vector2(1000. + 60. * i, 0.) and Shop.inside_at(Vector2(1000. + 60. * i, 0.)) == FIRST[i])
	ok("each room once: %d" % l.size(), l.all(func(k): return l.count(k) == 1 and Shop.inside_at(Shop.base(k)) == k))
	ok("a room only a newer game has is nowhere here", Shop.inside_at(Vector2(1000. + 60. * l.size(), 0.)) == "")
	parts += 1

## Radishes come three or four at a time.
func garden() -> void:
	var h: Dictionary = m.haul.home("hohyeon")
	var at := Vector2.INF
	for i in 400:
		var p := Vector2(h.x, h.z) + Vector2.from_angle(i * 2.4) * .4 * sqrt(float(i))
		if at == Vector2.INF and m.play.plot(p):
			at = p
	ok("a place to sow", at != Vector2.INF)
	var both := 0
	for w in m.FRIENDS: # a stool and a seed keep to the same line
		m.me.who = w
		var o: Dictionary = m.haul.home(w)
		var stool := {k = "stool", who = w, n = Node3D.new()}
		for i in 300:
			var p := Vector2(o.x, o.z) + Vector2.from_angle(i * 2.4) * .72 * sqrt(float(i))
			var yes: bool = m.haul.in_yard(w, p)
			both += int(m.play.plot(p) and not yes or m.haul.fits(stool, p, 0.) and not yes)
		stool.n.free()
	for i in m.FRIENDS.size(): # along the line half way between two homes it is one's or the other's, never both
		for j in i:
			var a: Dictionary = m.haul.home(m.FRIENDS[i])
			var b: Dictionary = m.haul.home(m.FRIENDS[j])
			var mid := Vector2(a.x + b.x, a.z + b.z) * .5
			var to_ := Vector2(b.x - a.x, b.z - a.z)
			for u in range(-60, 61):
				for v in range(-4, 5):
					var p: Vector2 = mid + to_.orthogonal().normalized() * u * .1 + to_.normalized() * v * .003
					both += int(m.FRIENDS.filter(func(w): return m.haul.in_yard(w, p)).size() > 1)
	for p in [Vector2(85., 36.8), Vector2(85.8, 36.84)]: # measured on Windows: 유하 and 호현 both had it
		ok("one owner at %s" % p, m.FRIENDS.filter(func(w): return m.haul.in_yard(w, p)).size() == 1)
	m.me.who = "hohyeon"
	ok("nothing is sown or set down on a neighbour's ground: %d" % both, both == 0)
	for k in Play.CROPS:
		var n: int = Play.CROPS[k].n + 1
		for left in [0, n - 1, n]:
			m.purse.mine().crops = [[k, at.x, at.y, Purse.day() - 90, true]]
			m.play.lay()
			full(1)
			if left:
				m.purse.mine().bag.append({k = k, n = Purse.PILE - left, cm = 0.})
			else:
				full()
			var was := bag()
			m.go(at + Vector2(.42, 0))
			m.play.harvest(0)
			pass_(3.)
			m.stop()
			if left < n:
				ok("%s, room for %d of %d: nothing is taken and nothing is lost" % [k, left, n], bag() == was and m.purse.mine().crops.size() == 1)
			else:
				ok("%s, room for all %d: all of them" % [k, n], count(k) == Purse.PILE and m.purse.mine().bag.size() == Purse.POCKETS and (m.purse.mine().crops.size() == 1) == (Play.CROPS[k].again > 0 and Field.season(k)))
	m.purse.mine().crops = []
	m.play.lay()
	parts += 1

func letters() -> void:
	for s in Bond.INSIDE:
		var l: Array = s.split(":")
		var i: Array = Bond.INSIDE[s]
		var q := {w = l[0], k = l[1], d = 1, read = true, re = -1}
		if m.bond.inside(q).is_empty(): # 나세라 writes something else to 호현
			continue
		full(1)
		m.purse.mine().bag.append({k = i[0], n = Purse.PILE - int(i[1]) + 1, cm = 0.})
		var was := bag()
		ok("%s: not all of it goes in, so it stays in the envelope" % s, not m.bond.take_out(q) and bag() == was and not q.get("out", false))
		m.purse.mine().bag[-1].n -= 1
		ok("%s: room for all of it" % s, m.bond.take_out(q) and count(i[0]) == Purse.PILE and q.out)
		was = bag()
		ok("%s: once" % s, m.bond.take_out(q) and bag() == was)
	parts += 1

## What goes in makes room for what comes out.
func pot() -> void:
	for of in [[Play.COOK, "kitchen", ["chop", "stir"]], [Play.CRAFT, "workbench", ["hammer", "hammer"]]]:
		for i in of[0].size():
			var k: String = of[0].keys()[i]
			var need: Dictionary = of[0][k]
			for spare in [0, 1]:
				full(need.size())
				for u in need:
					m.purse.mine().bag.append({k = "minnow" if u == "fish" else u, n = need[u] + spare, cm = 0.})
				m.play.pick_n = i
				m.play.make_(of[0], of[1], of[2])
				if m.play.job.is_empty(): # the only minnow: asked once
					m.play.make_(of[0], of[1], of[2])
				pass_(14.)
				m.stop()
				ok("%s with a full bag, %d over: %d" % [k, spare, count(k)], count(k) == 1 - spare and m.purse.mine().bag.size() <= Purse.POCKETS and need.keys().all(func(u): return count("minnow" if u == "fish" else u) == (need[u] + 1 if spare else 0)))
	parts += 1

## The cracks of the day stay where they are, whichever of them are done.
func earth() -> void:
	m.purse.mine().dug = [Purse.day(), []]
	m.play.crack_of = ""
	m.play.lay()
	var all: Array = m.play.cracks.map(func(q): return [q.i, q.p])
	ok("six in a day: %d" % all.size(), all.size() == 6)
	for i in range(1, 7):
		m.purse.mine().dug = [Purse.day(), [i]]
		m.play.crack_of = ""
		m.play.lay()
		ok("without number %d the others have not moved" % i, m.play.cracks.map(func(q): return [q.i, q.p]) == all.filter(func(q): return q[0] != i))
	m.purse.mine().dug = [0, []]
	# begun before five in the morning, done after it: it was yesterday's, and today's stays
	for late in [false, true]:
		m.purse.mine().bag = []
		m.purse.mine().found = [0, []]
		m.carry.of = ""
		m.carry.lay()
		if late:
			m.carry.of = "hohyeon %d" % (Purse.day() - 1)
		m.carry._mine({i = m.carry.lying.keys()[0], k = "shell", item = m.carry.lying.values()[0]})
		ok("picked up %s five" % ("over" if late else "before"), count("shell") == 1 and m.purse.found().size() == int(not late))
	m.carry.of = ""
	m.carry.lay()
	parts += 1

func store() -> void:
	var h: Dictionary = m.homes.of("hohyeon")
	m.purse.mine().beom = 1000000
	h.box.stool = Homes.MOST - 1
	ok("one more goes in", m.homes.buy("stool") and h.box.stool == Homes.MOST)
	var had: int = m.purse.mine().beom
	ok("and then no money is taken", not m.homes.buy("stool") and m.purse.mine().beom == had and h.box.stool == Homes.MOST)
	h.box.stool = 137 # put away one by one, or bought before there was an end to it
	m.keep()
	var p := Purse.new()
	p.open(m.book_at())
	ok("however many there were, they are there again: %s" % p.all.hohyeon.home.box.stool, p.all.hohyeon.home.box.stool == 137)
	h.box = {stool = 1, piano = 1, nightstand = 1, floorlamp = 1}
	parts += 1

func home() -> void:
	var id := "home%d" % m.FRIENDS.find("hohyeon")
	m.go(m.shop.mats[id])
	pass_(.3)
	var H = m.homes
	ok("at home: %s %s" % [m.shop.id, H.here], H.mine())
	for k in ["stool", "piano", "nightstand", "floorlamp"]:
		m.go(m.shop.mats[id])
		ok("puts out the " + k, H.take_out(k))
	var by := func(k: String) -> Dictionary: return m.haul.all.filter(func(q): return q.k == k and q.has("room"))[0]
	# not from under you
	var s: Dictionary = by.call("stool")
	for a in 16:
		var at: Vector2 = s.p + Vector2.from_angle(a * PI / 8) * (maxf(Haul.KINDS.stool.w, Haul.KINDS.stool.d) + .4)
		if m.P.act != "sit" and Place.stand(at, .22):
			m.go(at)
			var seat: Array = m.haul.seat(at)
			if seat and seat[3] == s:
				m.doing("rest")
				pass_(1.2)
	ok("sits on it", m.P.act == "sit")
	H.deco = true
	m.doing("away")
	ok("the stool you sit on stays", H.of("hohyeon").box.get("stool", 0) == 0 and m.haul.all.has(s))
	m.stop()
	pass_(.6)
	H.deco = false
	# a lamp is a lamp
	for k in ["nightstand", "floorlamp"]:
		var it: Dictionary = by.call(k)
		var lamp: OmniLight3D = it.n.get_children().filter(func(q): return q is OmniLight3D)[0]
		H.step(.1)
		var was := lamp.light_energy
		for lit in [false, true]:
			for a in 8:
				var at: Vector2 = it.p + Vector2.from_angle(a * PI / 4) * .55
				if Place.stand(at, .2):
					m.go(at)
					m.face(m.P, it.p)
					m.P.a = m.P.want
					if H.thing() == it:
						break
			H.use()
			pass_(2.6)
			ok("%s: %s %.2f %.2f" % [k, "on" if lit else "off", was, lamp.light_energy], lamp.light_energy > .1 if lit else lamp.light_energy == 0.)
		H.put_away(it)
	# a piano is not a guitar
	var it: Dictionary = by.call("piano")
	for a in 24:
		var at: Vector2 = it.p + Vector2(sin(it.a + (a - 12) * .1), cos(it.a + (a - 12) * .1)) * .75
		if Place.stand(at, .2):
			m.go(at)
			m.face(m.P, it.p)
			m.P.a = m.P.want
			if H.thing() == it:
				break
	H.use()
	pass_(.6)
	ok("at the piano: %s %s" % [m.play.tune, m.P.fig.clip], m.play.tune == "piano" and m.P.act == "tune" and m.P.fig.clip == "piano" and m.P.fig.tool_k == "" and m.play.spots.guitar.visible)
	for i in 8:
		m.play.hit_note(i)
		pass_(.2)
	m.play.doing("drop_tune")
	pass_(.3)
	ok("and up from it", m.play.tune == "" and m.P.act == "idle" and m.play.spots.guitar.visible)
	m.go(Vector2(1., 5.4))
	pass_(.4)
	parts += 1

## The page on the island, with an island made of nothing that answers when it is told to.
func pages() -> void:
	var net = m.net
	var sc := GDScript.new()
	sc.source_code = "extends Net\nvar calls := []\nfunc ask(path: String, method: int, body: String, then: Callable) -> void:\n\tcalls.append([path, method, body, then])\nfunc answer(st: int, o := {}) -> void:\n\tvar q: Array = calls.pop_front()\n\tq[3].call(st, o)\n"
	sc.reload()
	net.set_script(sc)
	net.main = m
	net.url = "https://nowhere.invalid"
	net.key = "k"
	net.who = "hohyeon"
	net.state = "wait"
	var p := Pages.new(net)
	net.page = p
	# asked twice, and something new in between
	m.purse.mine().beom = 100
	p.write()
	var first: String = net.calls[0][2]
	net.answer(0)
	m.purse.mine().beom = 200
	p.changed()
	p.write()
	ok("word for word the second time", net.calls[0][2] == first and JSON.parse_string(first).page.mine.beom == 100.)
	net.answer(200, {rev = 1})
	ok("the island has the older one, so the newer is still owed", p.owed and p.rev == 1)
	p.write()
	ok("and goes after it", net.calls.size() == 1 and JSON.parse_string(net.calls[0][2]).page.mine.beom == 200. and JSON.parse_string(net.calls[0][2]).base == 1.)
	net.answer(200, {rev = 2})
	ok("then nothing is owed", not p.owed and net.calls.is_empty())
	# two pages, and this computer cannot write
	m.keep()
	var theirs: Dictionary = JSON.parse_string(JSON.stringify(p.now()))
	theirs.mine.beom = 7777.
	var here := FileAccess.get_file_as_string(m.book_at())
	var stuck := func(yes: bool) -> void:
		if yes:
			DirAccess.make_dir_absolute(abs_(m.book_at() + ".new"))
		else:
			DirAccess.remove_absolute(abs_(m.book_at() + ".new"))
	stuck.call(true)
	p.theirs = {rev = 3, page = theirs, at = 0.}
	m.title.visible = true
	m.title.step = "two"
	m.title._choose(true)
	ok("cannot be written: the question stays, %s" % m.title.step, m.title.step == "two" and p.theirs.get("rev") == 3 and FileAccess.get_file_as_string(m.book_at()) == here and m.purse.mine().beom == 200)
	ok("and says why", m.title.trouble.find_children("*", "Label", true, false).any(func(l): return l.text == Title.STUCK))
	m.title.step = "asking"
	m.title._welcome()
	net.answer(200, {rev = 3, page = theirs, turned = true})
	ok("at the door too: %s" % m.title.step, m.title.step == "far" and m.purse.mine().beom == 200 and FileAccess.get_file_as_string(m.book_at()) == here)
	stuck.call(false)
	p.theirs = {rev = 3, page = theirs, at = 0.}
	m.title.step = "two"
	m.title._choose(true)
	ok("and the island is asked once more", m.title.step == "asking" and net.calls.size() == 1)
	net.answer(200, {rev = 3, page = theirs})
	ok("and later it can: %s" % m.purse.mine().beom, m.title.step == "out" and p.theirs.is_empty() and m.purse.mine().beom == 7777 and p.rev == 3)
	# the letter opens the door once: its key is not let go of
	m.title.visible = false
	var leaf: String = net._leaf()
	for f in ["", ".bak"]:
		if FileAccess.file_exists(leaf + f):
			DirAccess.remove_absolute(abs_(leaf + f))
	DirAccess.make_dir_absolute(abs_(leaf + ".new"))
	net.calls = []
	net.join("ABCD", func(_r, _n): pass)
	net.answer(200, {who = "hohyeon", key = "the-key"})
	ok("the key could not be written down, and it is known", net.key == "the-key" and net.loose and not FileAccess.file_exists(leaf))
	net._hold(11.)
	ok("still not, and you are told: %s" % m.hud.toast.text, net.loose and m.hud.toast.text.contains("아직 저장하지 못했어요"))
	DirAccess.remove_absolute(abs_(leaf + ".new"))
	net._hold(11.)
	ok("written down after all", not net.loose and JSON.parse_string(FileAccess.get_file_as_string(leaf)).key == "the-key")
	net.state = ""
	net.url = ""
	net.key = ""
	net.page = null
	parts += 1

## A game made for an island whose address is missing: no key opens what the buttons do not.
func door() -> void:
	m.net.astray = true
	m.title.visible = true
	for been in [false, true]:
		m.purse.been = been
		for k in [KEY_E, KEY_ENTER, KEY_SPACE]:
			m.title.step = "press"
			m.title.go("list")
			var e := InputEventKey.new()
			e.physical_keycode = k
			e.pressed = true
			m.title.input(e)
			m.title.enter()
			ok("astray: key %d leads nowhere, %s" % [k, m.title.step], m.title.step == "list")
	m.net.astray = false
	parts += 1
