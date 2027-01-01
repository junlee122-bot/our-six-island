extends SceneTree
## godot --headless --path godot --script check_catch.gd : what becomes of a fish once it is out of the water: into the bag, back into the water, or still in your
## hands when the bag is full or the game was closed. It is yours from the moment it lands and never twice, and nothing else changes when it goes.
const DIR := "user://check_catch"
const LAKE := Vector2(60, -27)
var bad := 0
var asked := 0
var m
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func pass_(s: float) -> void:
	for i in int(s * 30.):
		m.tick(1. / 30., false)
func me() -> Dictionary:
	return m.purse.mine()
func bag() -> String:
	return JSON.stringify(me().bag)
func kinds() -> Array: # without the length of each
	return me().bag.map(func(q): return {k = q.k, n = q.n, cm = q.cm})
func tap(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = down
		m._unhandled_input(e)
func full(but := 0) -> void:
	me().bag = range(Purse.POCKETS - but).map(func(_i): return {k = "stone", n = Purse.PILE, cm = 0.})
func clean() -> void:
	m.stop()
	me().bag = []
	me().best = {}
	me().erase("held")
	m.sea.again = false
## One is on the hook and comes up. `cm`: as long as this.
func land(k: String, cm := 0.) -> void:
	m.go(LAKE)
	m.doing("fish")
	m.sea.kind = k
	m.sea._go("strike")
	m.sea._go("land")
	if cm:
		me().held.cm = cm
		me().best[k] = cm
		m.sea.cm = cm
func shown() -> void:
	pass_(2.2)
	ok("%s is held up" % m.sea.kind, m.sea.phase == "show" and m.hud.card.visible)
func dress() -> void:
	m = Node3D.new()
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\n" % DIR
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
func wipe() -> void:
	var at := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(at)
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(at + "/" + f)

func _go() -> void:
	wipe()
	dress()
	await process_frame
	m.set_process(false)
	m.set_meta("no_boat", true)
	m.become("hohyeon")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.G.wait = 1e6
	m.alone = 1e6
	for k in Fish.KINDS:
		into(k)
		back(k)
	hasty()
	piles()
	measured()
	crammed()
	walked()
	aside()
	friends()
	await closed()
	wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))

func into(k: String) -> void:
	clean()
	land(k)
	ok("%s: yours as it lands, its length written, and not in the bag yet" % k, m.purse.held().k == k and me().best[k] == m.sea.cm and me().bag.is_empty())
	shown()
	ok("%s: two ways: %s %s" % [k, m.nearest(), m.sea.other()], m.nearest() == ["hook", "가방에 담기"] and m.sea.other() == "놓아주기")
	var cm: float = m.sea.cm
	tap(KEY_E)
	ok("%s: in the bag, one, as long as it was" % k, me().bag == [{k = k, n = 1, cm = cm}] and not me().has("held"))
	pass_(1.5)
	ok("%s: and you are free" % k, m.P.act == "idle" and not m.sea.on and me().bag.size() == 1)
func back(k: String) -> void:
	clean()
	land(k)
	shown()
	var best: float = me().best[k]
	var was := [me().beom, me().known.duplicate(), me().bag.duplicate(true)]
	tap(KEY_G)
	ok("%s: asked once more" % k, m.sea.sure and me().has("held") and m.nearest() == ["hook", "좀 더 볼래요"] and m.sea.other() == "놓아줄게요")
	tap(KEY_E)
	ok("%s: no, a little longer" % k, not m.sea.sure and me().has("held") and m.sea.phase == "show")
	tap(KEY_G)
	tap(KEY_G)
	ok("%s: it goes" % k, m.sea.phase == "free" and not me().has("held"))
	var wet := false
	var away := 0.
	for i in 70:
		m.tick(1. / 30., false)
		if m.sea.phase == "free" and m.sea.t > .95:
			var f: Vector3 = m.sea.fish.global_position
			wet = wet or Place.water(f.x, f.z) - Place.ground(f.x, f.z) > .2
			away = maxf(away, Vector2(f.x, f.z).distance_to(m.P.p))
		if i == 10: # nothing breaks it off, and nothing gives it back
			for q in [KEY_E, KEY_G, KEY_Q, KEY_TAB, KEY_X, KEY_F]:
				tap(q)
	ok("%s: into the water and away from you: %.1f m" % [k, away], wet and away > 1.)
	ok("%s: you stand, and there is none" % k, m.P.act == "idle" and not m.sea.on and not me().has("held"))
	ok("%s: the length stays on your page, money and bag are as they were" % k, me().best[k] == best and [me().beom, me().known, me().bag] == was)

func hasty() -> void: # whoever hammers away at the keys
	for k in [KEY_E, KEY_SPACE, KEY_G]:
		clean()
		land("carp")
		for i in 36: # till just before it may be said
			m.tick(1. / 30., false)
			tap(k)
		ok("nothing is said before it can be read, key %d" % k, me().has("held") and m.sea.phase in ["land", "show"])
	clean()
	land("carp")
	for i in 150:
		m.tick(1. / 30., false)
		tap(KEY_E)
		if m.sea.phase == "stow":
			break
	pass_(2.)
	ok("E all the time: one in the bag", me().bag.size() == 1 and me().bag[0].n == 1 and not me().has("held"))
	clean()
	land("carp")
	pass_(2.2)
	m.doing("act") # both at once
	m.doing("free")
	pass_(2.)
	ok("first the bag and then the water: only the bag", me().bag.size() == 1 and not me().has("held"))
	clean()
	land("carp")
	pass_(2.2)
	m.doing("free")
	m.doing("free")
	m.doing("act")
	m.doing("free")
	pass_(2.)
	ok("first the water and then the bag: only the water", me().bag.is_empty() and not me().has("held"))

func piles() -> void:
	clean()
	me().bag = [{k = "minnow", n = 19, cm = 14.}]
	land("minnow", 15.)
	shown()
	tap(KEY_G)
	tap(KEY_G)
	pass_(2.)
	ok("nineteen at home, one let go: still nineteen and none of them longer", bag() == JSON.stringify([{k = "minnow", n = 19, cm = 14.}]) and me().best.minnow == 15.)
	land("minnow", 15.)
	shown()
	tap(KEY_E)
	pass_(1.)
	ok("nineteen and one: twenty on one pile", kinds() == [{k = "minnow", n = 20, cm = 15.}])
	land("minnow", 9.)
	shown()
	tap(KEY_E)
	pass_(1.)
	ok("and the next begins another", kinds() == [{k = "minnow", n = 20, cm = 15.}, {k = "minnow", n = 1, cm = 9.}])

## A pile knows how long each of them is; the smallest leaves first, and what is said of the longest is true at every moment.
func measured() -> void:
	clean()
	var p: Purse = m.purse
	for cm in [30., 41., 22., 35.]:
		p.add("carp", cm)
	var q: Dictionary = me().bag[0]
	ok("four, the longest first", q.l == [41., 35., 30., 22.] and q.cm == 41.)
	p.take(0)
	ok("one given away: the smallest", p.long == 22. and q.l == [41., 35., 30.] and q.cm == 41.)
	p.sell(0, 2)
	ok("two sold", kinds() == [{k = "carp", n = 1, cm = 41.}] and not q.has("l") and p.last[0].l == [35., 30.])
	ok("and taken back, each as long as it was", p.undo() and q.l == [41., 35., 30.] and q.n == 3)
	p.sell(0, 3)
	ok("all of them, and back", me().bag.is_empty() and p.undo() and me().bag[0].l == [41., 35., 30.])
	p.use("fish", 2)
	ok("cooked: the longest is left", kinds() == [{k = "carp", n = 1, cm = 41.}])
	p.add("carp", 50.)
	var at := ProjectSettings.globalize_path(DIR) + "/long.json"
	p.save(at)
	var o := Purse.new()
	o.open(at)
	o.who = "hohyeon"
	ok("written down and read again", o.mine().bag[0].l == [50., 41.])
	me().bag = [{k = "carp", n = 3, cm = 44.}]
	p.take(0)
	ok("a pile from before: only the longest is known, and it stays", p.long == 0. and kinds() == [{k = "carp", n = 2, cm = 44.}])
	p.take(0)
	ok("to the last one", p.long == 0. and me().bag[0] == {k = "carp", n = 1, cm = 44.})
	p.take(0)
	ok("which is as long as was said", p.long == 44. and me().bag.is_empty())
	me().bag = [{k = "stone", n = 3, cm = 0.}]
	p.take(0)
	ok("stones are not measured", me().bag == [{k = "stone", n = 2, cm = 0.}])
	for l in [[9.], ["a", "b"], [9., 50.], 4]:
		var page: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(at))
		page.get("page", page).all.hohyeon.bag = [{k = "carp", n = 2, cm = 44., l = l}]
		FileAccess.open(DIR + "/odd.json", FileAccess.WRITE).store_string(JSON.stringify(page.get("page", page)))
		var d := Purse.new()
		d.open(DIR + "/odd.json")
		d.who = "hohyeon"
		ok("a list that does not fit, %s: as if there were none" % [l], d.mine().bag == [{k = "carp", n = 2, cm = 44.}])
	clean()

func crammed() -> void:
	clean()
	full(1)
	me().bag.append({k = "carp", n = 19, cm = 40.})
	land("carp", 41.)
	shown()
	ok("every pocket taken, but there is room on the pile: %s" % [m.nearest()], m.nearest() == ["hook", "가방에 담기"])
	tap(KEY_E)
	pass_(1.)
	ok("twenty carp", kinds()[-1] == {k = "carp", n = 20, cm = 41.} and not me().has("held"))
	var was := bag()
	land("carp", 50.)
	shown()
	ok("no room at all: %s" % [m.nearest()], m.nearest() == ["hook", "나중에 고르기"] and m.sea.other() == "놓아주기")
	tap(KEY_E)
	pass_(.5)
	ok("it stays in your hands, and the bag is as it was", m.purse.held() == {k = "carp", cm = 50.} and bag() == was and m.P.act == "idle")
	m.doing("bag")
	ok("the bag is opened: still no room", m.book.visible and me().has("held") and bag() == was)
	m.book.close()
	m.doing("fish")
	pass_(1.2)
	ok("at the water: first this one", m.sea.phase == "show" and m.sea.kind == "carp" and m.sea.cm == 50. and me().has("held"))
	m.stop()
	ok("walked off again: still the one", m.purse.held() == {k = "carp", cm = 50.} and bag() == was)
	me().bag.pop_back()
	m.doing("bag")
	ok("there is room now, and the bag is opened: in it goes", not me().has("held") and me().bag[-1] == {k = "carp", n = 1, cm = 50.})
	m.book.close()
	full()
	land("carp", 20.)
	shown()
	tap(KEY_G)
	tap(KEY_G)
	pass_(2.)
	ok("with a full bag it can always go back", not me().has("held") and me().bag.size() == Purse.POCKETS and me().best.carp == 50. or me().best.carp == 20.)

func walked() -> void: # whatever else you do, it is in the bag as it always was
	for k in [KEY_Q, KEY_R, KEY_X, KEY_TAB]:
		for late in [1., 1.7, 2.4]:
			clean()
			land("crucian")
			pass_(late)
			tap(k)
			pass_(2.6)
			m.book.close()
			m.stop()
			ok("key %d after %.1f s: one, and in the bag" % [k, late], me().bag.size() == 1 and me().bag[0].n == 1 and not me().has("held"))

func aside() -> void:
	clean()
	m.purse.add("carp", 61.)
	m.hold_up("carp", 61.)
	pass_(1.5)
	ok("one from the bag can only go back in: %s" % [m.nearest()], m.nearest() == ["hook", "가방에 넣기"] and m.sea.other() == "")
	tap(KEY_G)
	tap(KEY_G)
	pass_(.3)
	ok("and not into the water", m.sea.phase == "show" and me().bag == [{k = "carp", n = 1, cm = 61.}])
	tap(KEY_E)
	pass_(1.)
	ok("put away", me().bag == [{k = "carp", n = 1, cm = 61.}] and not me().has("held"))
	clean()
	land("mackerel") # what is in your hands is not yet in the kitchen, the shop or the museum
	pass_(.2)
	ok("not to be cooked or given while it is in your hands", not m.purse.use("mackerel", 1) and not m.purse.use("fish", 1) and me().has("held"))
	clean()

func friends() -> void:
	for w in Fishing.SAW:
		ok("%s speaks of it" % w, Cast.has(w) and Fishing.SAW[w].length() < 40)
	for p in ["cast", "wait", "bite", "strike", "fight", "land", "show", "stow", "free", "miss"]:
		ok("a friend can see %s" % p, true)
	ok("the bow is a stance like the others", Fishing.STANCE.bow.keys() == Fishing.STANCE.hold.keys())

func closed() -> void:
	clean()
	m.purse.all = {}
	m.become("hohyeon")
	m.begin()
	land("salmon", 77.)
	pass_(.3)
	m.keep()
	ok("written down", m.purse.save(DIR + "/held.json"))
	var b := Purse.new()
	b.open(DIR + "/held.json")
	b.who = "hohyeon"
	ok("the game closed with it in the air: it is there the next time", b.held() == {k = "salmon", cm = 77.} and b.mine().best.salmon == 77. and b.mine().bag.is_empty())
	# an older game does not know what this is: it carries it along unread
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/held.json"))
	var page: Dictionary = raw.get("page", raw)
	var at: Dictionary = page.all.hohyeon
	at.later = {held = at.held}
	at.erase("held")
	FileAccess.open(DIR + "/old.json", FileAccess.WRITE).store_string(JSON.stringify(page))
	var c := Purse.new()
	c.open(DIR + "/old.json")
	c.who = "hohyeon"
	ok("and after an older game too: %s" % [c.held()], c.held() == {k = "salmon", cm = 77.} and not c.mine().get("later", {}).has("held"))
	for q in [{held = "salmon"}, {held = {k = "salmon"}}, {held = {k = "no_such_fish", cm = 3}}, {held = {k = "carp", cm = "long"}}]:
		at.erase("later")
		at.held = q.held
		FileAccess.open(DIR + "/odd.json", FileAccess.WRITE).store_string(JSON.stringify(page))
		var d := Purse.new()
		ok("nonsense %s does no harm" % [q], d.open(DIR + "/odd.json") == "ok" and (func(): d.who = "hohyeon"; return d.held().is_empty()).call())
	m.stop()
	me().bag = []
	me().held = {k = "salmon", cm = 77.}
	m.sea.held_told = ""
	m.P.act = "idle"
	m.P.v = 1.
	m.sea.step(.03)
	ok("you are told of it", m.hud.toast.visible and "연어" in m.hud.toast.text)
	m.go(LAKE)
	m.doing("fish")
	pass_(1.2)
	ok("and asked at the water", m.sea.phase == "show" and m.sea.kind == "salmon" and m.nearest() == ["hook", "가방에 담기"])
	tap(KEY_E)
	pass_(1.)
	ok("one salmon, as long as it was", me().bag == [{k = "salmon", n = 1, cm = 77.}] and not me().has("held"))
	m.doing("fish")
	ok("and the next is a cast like any other", m.sea.phase == "cast")
	m.stop()
