extends SceneTree
## The stamps of the notebook (design paper 55): what an older page bears out and what it does not, each of the ten done by hand, the leaf that ten of them bring,
## once whatever one does, where it may lie, 나세라, and the page as it is written down and read again.
##   godot --headless --path godot --script check_stamps.gd
const DIR := "user://check_stamps"
const TEN := ["S02", "S04", "S12", "S13", "S15", "S16", "S21", "S22", "S40", "S41"]
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
	print("  ok   " if yes else "PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func pass_(s: float) -> void:
	var t := 0.
	while t < s:
		m.tick(.033)
		t += .033
func me() -> Dictionary:
	return m.purse.mine()
func got() -> Array:
	var l: Array = me().get("stamps", {}).get("got", {}).keys()
	l.sort()
	return l
func tap(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = down
		m._unhandled_input(e)
func wipe() -> void:
	var at := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(at)
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(at + "/" + f)
func bare(w := "gangjae") -> void: # somebody of whom nothing is known
	m.stop()
	m.become(w)
	m.purse.all[w] = Purse.fresh()
	me().arrive = 3
	m.stamps.door = []
func again() -> Purse: # as it comes back from the disk
	m.keep()
	var q := Purse.new()
	q.who = m.me.who
	ok("read again", q.open(DIR + "/island.json") == "ok")
	return q
func button(n: String) -> Button:
	var l: Array = m.book.stage.find_children(n, "Button", true, false)
	return l[0] if l else null

func _go() -> void:
	wipe()
	Kst.pin = Kst.dawn(Kst.number(2027, 4, 12)) + 3600. * 7
	m = Node3D.new()
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\n" % DIR
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.set_meta("no_boat", true)
	m.become("gangjae")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.G.wait = 1e6
	m.alone = 1e6
	table()
	before()
	beyond()
	await by_hand()
	roundabout()
	presents()
	await pages()
	await she()
	wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))

func table() -> void:
	print("the sixty")
	var l: Array = Stamps.words().l
	var ids := {}
	for q in l:
		ids[q.id] = true
	ok("sixty of them, each its own", l.size() == 60 and ids.size() == 60)
	ok("six leaves of ten", range(6).all(func(g): return l.filter(func(q): return q.g == g).size() == 10))
	ok("ten can be had, and all the words for them are there", Stamps.open_() == TEN and l.filter(func(q): return q.has("how")).all(func(q): return q.how and q.did and q["or"]))
	ok("and both pictures", TEN.all(func(i): return ResourceLoader.exists("res://stamps/%s.png" % i) and ResourceLoader.exists("res://stamps/%s-dots.png" % i)))

func before() -> void:
	print("what was written before there were stamps")
	bare()
	m.stamps.look()
	ok("a new page: nothing, and nothing is laid in it", not me().has("stamps"))
	me().bag = [{k = "carp", n = 2, cm = 40.}, {k = "shell", n = 3, cm = 0.}, {k = "tiger", n = 1, cm = 0.}, {k = "fossil", n = 1, cm = 0.}, {k = "seed_carrot", n = 3, cm = 0.}]
	me().known = ["shell", "carp", "fossil"]
	m.bond.of("lux").n = 30
	me().home.put = [["chair", 0, 0., 0., 0.]]
	m.stamps.page = {}
	m.stamps.look()
	ok("what lies in the bag, was sold or stands in the room proves nothing: %s" % [got()], got().is_empty())
	var d := Purse.day()
	me().best = {carp = 40.}
	me().met = {shell = d - 9, conch = d - 20, tiger = d - 5, fossil = d - 30}
	me().crops = [["carrot", 1., 1., d - 3, false]]
	me().gifts = Presents.blank()
	me().gifts.did.sown = d - 7
	m.bond.of("lux").met = d - 12
	m.bond.of("gabung").met = d - 4
	m.bond.of("jjajang").n = 9
	m.stamps.page = {}
	m.stamps.look()
	ok("five are borne out: %s" % [got()], got() == ["S12", "S15", "S16", "S21", "S41"])
	var g: Dictionary = me().stamps.got
	ok("each with its own day, and the fish with none: %s" % [g], g == {"S12": [-1, 1], "S15": [d - 5, 1], "S16": [d - 9, 1], "S21": [d - 7, 1], "S41": [d - 12, 1]})
	var was: String = JSON.stringify(me().stamps)
	for i in 30:
		m.stamps.page = {}
		m.stamps.look()
		m.keep()
	ok("looked through thirty times more: the same", JSON.stringify(me().stamps) == was)
	var q := again()
	ok("and from the disk the same", q.mine().stamps == me().stamps)
	ok("nothing else of the page was touched", me().bag.size() == 5 and me().beom == Purse.START and q.mine().bag.size() == 5)
	bare("dowon")
	m.stamps.look()
	ok("another friend on this computer has none of it", got().is_empty())
	bare()
	m.purse.shut = "broken"
	me().best = {carp = 40.}
	m.stamps.look()
	m.stamps.did("S13")
	ok("while nothing may be written, nothing is", not me().has("stamps"))
	m.purse.shut = ""
	m.title.visible = true
	m.stamps.look()
	m.stamps.did("S13")
	ok("nor while you are still choosing who you are", not me().has("stamps"))
	m.title.visible = false

func beyond() -> void:
	print("pages of other games, and spoilt ones")
	bare()
	me().stamps = {got = {"S12": [5, 0], "S46": [6, 0], "S99": [7, 0], "Z1": [8, 0]}, gifts = {"20": 9}, new = ["S46", "20"], wish = "S47", leaf = "shells", frame = {a = 1}}
	var q := again()
	var s: Dictionary = q.mine().stamps
	ok("what this game does not know stays: %s" % [s.got.keys()], s.got == me().stamps.got and s.gifts == {"20": 9} and s.new == ["S46", "20"] and s.wish == "S47" and s.leaf == "shells")
	ok("also what it has no name for", q.mine().get("later", {}).get("stamps", {}).get("frame", {}).get("a") == 1.)
	m.purse.all[m.me.who] = q.mine()
	q = again()
	ok("and once more round", q.mine().stamps.got.has("Z1") and q.mine().later.stamps.has("frame"))
	ok("only those of the sixty are counted", m.stamps.count() == 2)
	ok("a leaf in a page that is not here: the bag", m.stamps.leaf() == "" and m.stamps.falls_open() == "bag")
	for o in [null, 3, [], "x", {got = 3}, {got = {"S12": 4, "S13": ["a", 1], "S15": [1]}, gifts = {"10": "x"}, new = [1, {}, "S12", "S77"], wish = 4, leaf = []}]:
		ok("spoilt: %s" % [o], Stamps.clean(o) == {})

func by_hand() -> void:
	print("each of them done")
	bare()
	var home: String = m.homes.my_home()
	m.go(Vector2(1., 6.5))
	pass_(.3)
	# the door: carried is not walked
	m.go(m.shop.mats[home])
	pass_(.3)
	m.go(Vector2(1., 6.5))
	pass_(.3)
	ok("set down inside and out again without a door: nothing", not m.stamps.has("S02"))
	m.shop.through(home, true)
	pass_(2.5)
	ok("in by the door (%s): not yet" % m.shop.id, m.shop.id == home and not m.stamps.has("S02"))
	m.shop.through(home, false)
	pass_(2.5)
	ok("and out again (%s)" % m.shop.id, m.shop.id == "" and m.stamps.has("S02") and me().stamps.got.S02 == [Purse.day(), 0])
	# a bench
	var b: Array = m.isle.info.marks.bench[0]
	m.go(Vector2(b[0], b[2]) + Vector2(sin(b[3]), cos(b[3])) * .6)
	pass_(.2)
	m.bench = m.near_bench()
	m.doing("sit")
	pass_(.8)
	m.stop()
	pass_(.3)
	ok("up at once: that was no rest", not m.stamps.has("S04"))
	m.bench = m.near_bench()
	m.doing("sit")
	pass_(2.4)
	ok("still sitting", not m.stamps.has("S04"))
	m.stop()
	pass_(.3)
	ok("sat a while and got up", m.stamps.has("S04"))
	me().stamps.got.erase("S04")
	m.doing("rest")
	m.P.fig.pose = "cross"
	pass_(3.)
	m.stop()
	pass_(.3)
	ok("the ground is no bench", not m.stamps.has("S04"))
	m.P.act = "lean"
	pass_(2.)
	m.stop()
	pass_(.3)
	ok("leaning will do", m.stamps.has("S04"))
	# a fish: first one kept, then one let go
	m.go(Vector2(60, -27))
	m.doing("fish")
	m.sea.kind = "carp"
	m.sea._go("strike")
	ok("on the hook only", not m.stamps.has("S12"))
	m.sea._go("land")
	pass_(2.3)
	ok("in your hands", m.stamps.has("S12") and me().stamps.got.S12 == [Purse.day(), 0] and not m.stamps.has("S13"))
	tap(KEY_E)
	pass_(1.5)
	ok("in the bag is not in the water", not m.stamps.has("S13"))
	m.stop()
	m.doing("fish")
	m.sea.kind = "carp"
	m.sea._go("strike")
	m.sea._go("land")
	pass_(2.3)
	tap(KEY_G)
	ok("asked first", not m.stamps.has("S13"))
	tap(KEY_G)
	ok("let go", m.stamps.has("S13"))
	pass_(3.)
	m.stop()
	# an insect, a shell
	m.purse.add("tiger", 0.)
	m.purse.add("shell", 0.)
	pass_(1.2)
	ok("given to you is not met", not m.stamps.has("S15") and not m.stamps.has("S16"))
	m.purse.meet("conch")
	pass_(1.2)
	ok("a conch is no scallop", not m.stamps.has("S16"))
	m.purse.meet("tiger")
	m.purse.meet("shell")
	pass_(1.2)
	ok("met", m.stamps.has("S15") and m.stamps.has("S16"))
	# seed and water, through the hands that do it
	var h: Dictionary = m.haul.home(m.me.who)
	var yard := Vector2(h.x, h.z) + Vector2(0., 4.)
	m.go(yard)
	pass_(.3)
	me().bag = [{k = "seed_carrot", n = 3, cm = 0.}]
	pass_(1.2)
	ok("seeds in the bag are not sown", not m.stamps.has("S21"))
	for i in 24:
		if m.play.bare() != Vector2.INF:
			break
		m.go(yard + Vector2.from_angle(i * .8) * (1. + i * .15))
	m.play.sow("seed_carrot")
	pass_(4.)
	ok("sown (%d in the ground)" % me().crops.size(), me().crops.size() == 1 and m.stamps.has("S21") and not m.stamps.has("S22"))
	m.stop()
	if me().crops:
		m.play.water(0)
		pass_(.4)
		ok("the can is only being lifted", not m.stamps.has("S22"))
		pass_(4.)
	ok("watered", m.stamps.has("S22"))
	m.stop()
	# the first words with somebody, to their end
	var lux: Dictionary = m.crowd.filter(func(c): return c.who == "lux")[0]
	m.talk_to(lux)
	m.end_talk()
	pass_(1.2)
	ok("turned away in the middle: not met", not m.stamps.has("S41"))
	m.talk_to(lux)
	for i in 30:
		if m.hud.picks.visible:
			break
		m.next_line()
	m.end_talk()
	pass_(1.2)
	ok("heard to the end", m.stamps.has("S41"))
	# bed
	ok("nine, and no leaf yet: %s" % [got()], got().size() == 9 and not m.stamps.gift(10))
	m.go(m.shop.mats[home])
	pass_(.5)
	m.homes.lie_down(m.nap.own())
	pass_(5.)
	ok("asleep (%s)" % m.nap.step, m.nap.step == "asleep" and not m.stamps.has("S40"))
	m.nap.rise()
	for i in 20:
		if m.nap.step == "up":
			break
		pass_(1.)
	m.stop()
	pass_(.3)
	ok("slept and up again (%s)" % m.nap.step, m.stamps.has("S40"))
	ok("and ten bring the leaf", got() == TEN and m.stamps.gift(10) and me().stamps.gifts == {"10": Purse.day()})
	await process_frame

## The same two, by every other way there is to them (the review of 69361868).
func roundabout() -> void:
	print("the long way round")
	var home: String = m.homes.my_home()
	var h: Dictionary = m.homes.of(m.me.who)
	h.size = 2
	h.up = true
	var fresh := func() -> void:
		m.go(Vector2(1., 6.5))
		pass_(.3)
		bare()
		m.homes.of(m.me.who).merge({size = 2, up = true}, true)
		pass_(.3)
	fresh.call()
	m.shop.through(home, true)
	pass_(2.)
	m.shop.climb(true)
	pass_(2.)
	ok("upstairs (%s)" % m.shop.id, m.shop.id.begins_with("up"))
	m.shop.climb(false)
	pass_(2.)
	ok("not by the stairs", m.shop.id == home and not m.stamps.has("S02"))
	m.shop.through(home, false)
	pass_(2.)
	ok("in, up, down and out", m.shop.id == "" and m.stamps.has("S02"))
	fresh.call()
	m.go(m.shop.mats[home])
	pass_(.5)
	m.shop.through(home, false)
	pass_(2.)
	m.shop.through("tea", true)
	pass_(2.)
	m.shop.through("tea", false)
	pass_(2.)
	ok("the door of a shop is not yours", not m.stamps.has("S02"))
	m.shop.through(home, true)
	pass_(2.)
	ok("out, to the tea house, and home", m.shop.id == home and m.stamps.has("S02"))
	for theirs in [false, true]:
		for quick in [true, false]:
			fresh.call()
			var k: String = "home%d" % posmod(m.FRIENDS.find(m.me.who) + 1, 9) if theirs else home
			m.go(m.shop.mats[k])
			pass_(.5)
			ok("whose: %s" % k, m.shop.id == k and m.homes.mine() == not theirs)
			var bed: Dictionary = m.nap.own()
			if bed.is_empty():
				ok("a bed in %s" % k, false)
				continue
			m.homes.lie_down(bed)
			pass_(5.)
			ok("asleep", m.nap.step == "asleep")
			m.nap.rise()
			pass_(.3 if quick else 9.)
			m.stop()
			pass_(.3)
			ok("%s, %s: %s" % ["a friend's bed" if theirs else "your own", "up at once" if quick else "with a stretch", m.stamps.has("S40")], m.nap.step == "" and m.stamps.has("S40") == not theirs)

func presents() -> void:
	print("once")
	ok("with a full bag too, for it does not go in there", not me().bag.any(func(q): return q.k == "leaf"))
	for i in 40:
		m.stamps.page = {} if i % 3 else m.stamps.page
		for id in TEN:
			m.stamps.did(id)
		m.stamps.look()
	ok("everything done forty times more: still ten, and one leaf", got() == TEN and me().stamps.gifts.size() == 1 and me().stamps.new.count("10") <= 1 and me().stamps.new.size() <= 11)
	var q := again()
	ok("as it was written", q.mine().stamps == me().stamps)
	m.purse.all[m.me.who] = q.mine()
	m.stamps.look()
	ok("the page is read from the disk: nothing new", me().stamps == q.mine().stamps and me().stamps.gifts.size() == 1)
	# nine, and then the page goes from one computer to the other just as the tenth is done on both
	var nine: Dictionary = me().duplicate(true)
	nine.stamps.got.erase("S13")
	nine.stamps.gifts = {}
	nine.stamps.new = []
	var two := [nine.duplicate(true), nine.duplicate(true)]
	for p in two:
		m.purse.all[m.me.who] = p
		m.stamps.did("S13")
		m.stamps.look()
	ok("the tenth on two computers: one leaf on either page, whichever is kept", two.all(func(p): return p.stamps.gifts.size() == 1 and p.stamps.new == ["S13", "10"]))
	nine.stamps.got["S46"] = [5, 0] # from a newer game
	m.purse.all[m.me.who] = nine
	m.stamps.look()
	ok("one of a newer game counts toward it", m.stamps.gift(10))
	nine.stamps.got.erase("S46")
	nine.stamps.got.erase("S12")
	nine.best = {}
	m.stamps.look()
	ok("what was given is not taken back", m.stamps.gift(10) and m.stamps.count() == 8)
	m.purse.all[m.me.who] = q.mine()

func wide(l: Label) -> bool: # does what is written stay within its place
	if l.text == "" or not l.is_visible_in_tree():
		return true
	var f := l.get_theme_font("font")
	var px := l.get_theme_font_size("font_size")
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= l.size.x + 1.
	return f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, px).y <= l.size.y + 8.
func fits(what: String) -> void:
	var l: Array = m.book.stage.find_children("*", "Label", true, false).filter(func(q): return not wide(q))
	ok(what + (": " + l[0].text if l else ""), l.is_empty())
func pages() -> void:
	print("the page")
	m.go(Vector2(1., 6.5))
	pass_(.3)
	me().stamps.new = ["S13", "S21", "10"]
	m.stamps.stir = true
	pass_(.2)
	ok("the corner of the notebook lifted, and once", not m.stamps.stir)
	tap(KEY_TAB)
	ok("Tab: the bag", m.book.visible and m.book.mode == "bag")
	ok("the tab of the stamps has its dot", button("*") != null and m.book.stage.get_children().any(func(t): return t is Button and t.text == "도장" and t.get_child_count() > 0))
	m.book.turn("stamps")
	ok("it opens where the first new one is", StampPage.group == 1 and StampPage.just == ["S13", "S21", "10"])
	ok("and they are no longer new", not me().stamps.has("new"))
	fits("the last ones")
	for g in 6:
		StampPage.group = g
		StampPage.pick = ""
		m.book.draw_all()
		fits("leaf %d" % g)
		for q in Stamps.words().l.filter(func(x): return x.g == g):
			button(q.id).pressed.emit()
			fits(q.id)
			ok("%s: %s" % [q.id, "to be wished for" if q.has("how") and not m.stamps.has(q.id) else "no wish"], (button("Wish") != null) == (q.has("how") and not m.stamps.has(q.id)))
			button(q.id).pressed.emit()
			ok("%s: put down again" % q.id, StampPage.pick == "")
		await process_frame
	var keep_: Dictionary = me().stamps.duplicate(true)
	me().stamps.got.erase("S16")
	me().met.erase("shell")
	StampPage.group = 1
	m.book.draw_all()
	button("S16").pressed.emit()
	button("Wish").pressed.emit()
	ok("a wish, one", me().stamps.wish == "S16")
	button("S16").pressed.emit()
	fits("a wish on the page")
	m.purse.meet("shell")
	m.stamps.look()
	ok("done, and no longer wished for", m.stamps.has("S16") and not me().stamps.has("wish"))
	me().stamps = keep_
	m.book.draw_all()
	# the leaf
	button("Gift").pressed.emit()
	fits("the leaf")
	for q in FolkPages.TABS:
		button("Lay_" + q[0]).pressed.emit()
		m.book.close()
		m.book.visible = false
		tap(KEY_TAB)
		ok("laid in ‘%s’: the notebook falls open there" % q[1], me().stamps.leaf == q[0] and m.book.visible and m.book.mode == q[0] and m.book.stage.has_node("Leaf"))
		m.book.turn("bag" if q[0] != "bag" else "folk")
		ok("and the other pages are a press away, without it", not m.book.stage.has_node("Leaf"))
		m.book.turn("stamps")
		button("Gift").pressed.emit()
	var r := again()
	ok("where it lies is written down", r.mine().stamps.leaf == "stamps")
	button("Lay_").pressed.emit()
	m.book.close()
	ok("taken out: as before", not me().stamps.has("leaf") and m.stamps.falls_open() == "bag")
	bare("dowon")
	m.stamps.lay("folk")
	ok("whoever has no leaf lays none", not me().has("stamps"))
	m.open_book("stamps")
	ok("an empty page opens too", button("Gift") == null and button("Wish") == null)
	fits("empty")
	m.book.close()
	ok("and looking at it writes nothing", not me().has("stamps"))
	m.become("gangjae")
	await process_frame

func she() -> void:
	print("나세라")
	var n: Dictionary = m.crowd.filter(func(c): return c.who == "nasera")[0]
	var r: Dictionary = m.bond.of("nasera")
	r.n = 8
	r.met = Purse.day() - 30
	r.last = Purse.day()
	r.hi = Purse.day()
	for k in ["hello", "known"]:
		r.said[k] = Purse.day() - 1
	m.moments.later.nasera = Purse.day()
	var talk := func() -> String:
		if m.talking:
			m.end_talk()
		m.go(n.p + Vector2(0, 1.2))
		m.talk_to(n)
		var l := ""
		for i in 20:
			if m.hud.picks.visible:
				break
			l += m.full + " "
			m.next_line()
		return l
	var keys := func(): return m.shown.map(func(a): return str(a[1]))
	talk.call()
	ok("with no leaf laid there is nothing to show", not "leaf_show" in keys.call())
	m.end_talk()
	m.stamps.lay("folk")
	talk.call()
	ok("now there is", "leaf_show" in keys.call())
	m.pick(keys.call().find("leaf_show"))
	pass_(.5)
	ok("the notebook is in your hands and hers reach for it, not onto it", m.P.fig.clip == "read" and n.fig.clip == "own_reach")
	m.end_talk()
	ok("walked away: hands empty, and nothing was said", m.P.fig.clip == "" and n.fig.clip == "" and not me().stamps.has("shown") and not m.stamps.asking)
	talk.call()
	m.pick(keys.call().find("leaf_show"))
	for i in 20:
		if m.hud.picks.visible:
			break
		pass_(.1)
		m.next_line()
	ok("she asks; two answers: %s" % [keys.call()], keys.call().slice(0, 2) == ["leaf_0", "leaf_1"])
	m.end_talk()
	talk.call()
	ok("and away again: it can be shown another time", "leaf_show" in keys.call() and not me().stamps.has("shown"))
	m.pick(keys.call().find("leaf_show"))
	for i in 20:
		if m.hud.picks.visible:
			break
		pass_(.1)
		m.next_line()
	var bond_: int = r.n
	m.pick(1)
	ok("answered", me().stamps.shown == {"nasera": [Purse.day(), 1]} and m.P.fig.clip == "")
	for i in 9:
		m.next_line()
	ok("no more to show, and it changed nothing between you", not "leaf_show" in keys.call() and r.n == bond_)
	m.end_talk()
	ok("not the same day", not "공책 한 귀" in talk.call())
	Kst.pin += 86400.
	m.moments.later.nasera = Purse.day()
	m.choose("day", "clear", true)
	var l: String = talk.call()
	ok("the next day she has one too: " + l, "공책 한 귀" in l)
	m.end_talk()
	Kst.pin += 86400. * 9
	m.moments.later.nasera = Purse.day()
	ok("and says so once", not "공책 한 귀" in talk.call())
	m.end_talk()
	bare("dowon")
	ok("another friend's leaf is nothing she has heard of", m.stamps.opening("nasera").is_empty() and m.stamps.asks("nasera").is_empty())
	m.become("gangjae")
	await process_frame
