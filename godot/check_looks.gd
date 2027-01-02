extends SceneTree
## godot --headless --path godot --script check_looks.gd [-- slots|count|safe|ways|page] : how a room stood (room_looks.gd): three slots on each floor, what is counted,
## a disk that will not write, a friend on the chair, houses that have grown, other versions, the leaf itself, and the stamp for it
const DIR := "user://check_looks"
var bad := 0
var asked := 0
var m
var H: Homes
var L: RoomLooks
var dir := DIR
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
func abs_(p: String) -> String:
	return ProjectSettings.globalize_path(p)
func wipe() -> void:
	DirAccess.make_dir_recursive_absolute(abs_(dir))
	for f in DirAccess.get_directories_at(dir):
		DirAccess.remove_absolute(abs_(dir + "/" + f))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(abs_(dir + "/" + f))
func into(k: String) -> void:
	m.stop()
	if H.here:
		m.shop._move("")
	m.shop._move(k)
	m.go(m.shop.mats[k])
	pass_(.2)
func me() -> Dictionary:
	return m.purse.mine()
func h() -> Dictionary:
	return H.of(m.me.who)
## A home as it is set up there, and everybody in it.
func home(put: Array, box := {}, size := 2, up := false) -> void:
	m.shop._move("") if H.here else pass_(0.)
	me().home = Homes.new_home().merged({size = size, up = up, put = put.duplicate(true), box = box.duplicate()}, true)
	me().erase("rooms")
	m.shop.rebuilt(m.me.who)
	into(H.my_home())
func n_(k: String, f := -1) -> int: # how many stand, on one floor or in the store room
	return int(h().box.get(k, 0)) if f < 0 else h().put.filter(func(q): return q[0] == k and int(q[1]) == f).size()
func all_(k: String) -> int:
	return n_(k) + n_(k, 0) + n_(k, 1)
func everything() -> Dictionary: # of every kind, wherever it is
	var o := {}
	for k in Haul.KINDS:
		if all_(k):
			o[k] = all_(k)
	return o
func stands() -> bool: # what one sees is what is written
	var b := Shop.base(H.here)
	var f := L.floor_()
	return RoomLooks.same(m.haul.all.filter(func(it): return it.get("room", "") == H.here).map(func(it): return [it.k, f, snappedf(it.p.x - b.x, .001), snappedf(it.p.y - b.y, .001), it.a]), L.rows())
func disk() -> Dictionary: # what would be there after a start
	var p := Purse.new()
	p.open(m.book_at())
	return p.all.get(m.me.who, {})
func move(k: String, to: Vector2) -> void: # by hand
	var it: Dictionary = m.haul.all.filter(func(q): return q.get("room", "") == H.here and q.k == k)[-1]
	m.haul._at(it, Shop.base(H.here) + to, it.a)
	m.haul.note()
func full(on: bool) -> void: # a disk that will not take anything
	if on:
		DirAccess.make_dir_absolute(abs_(m.book_at() + ".new"))
	else:
		DirAccess.remove_absolute(abs_(m.book_at() + ".new"))
const BED := ["cot", 0, -3.8, -2.2, 0.]
const POT := ["kitchen", 0, 4.74, 1.41, -PI / 2.]

func _go() -> void:
	var parts := OS.get_cmdline_user_args()
	dir = DIR + "_" + "_".join(parts)
	wipe()
	m = Node3D.new()
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\n" % dir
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
	m.alone = -1e6
	m.title.visible = false
	H = m.homes
	L = H.looks
	for p in ["slots", "count", "safe", "ways", "page"]:
		if parts.is_empty() or p in parts:
			call(p)
			m.book.close()
			await process_frame
	full(false)
	wipe()
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))

## Three downstairs, three upstairs, each friend their own; kept, renamed, emptied; and the stamp.
func slots() -> void:
	home([BED, POT], {chair = 2, table = 1}, 2, true)
	ok("nothing is kept of itself", not me().has("rooms") and L.slot(0).is_empty() and L.back().is_empty())
	ok("the bare room can be kept", L.keep(0) and L.slot(0).rows.size() == 2)
	ok("no stamp for the bed and the kitchen", not m.stamps.has("S39"))
	ok("nothing above 2 or below 0", not L.keep(3) and not L.keep(-1))
	ok("a chair", H.take_out("chair"))
	ok("no stamp for having one", not m.stamps.has("S39"))
	ok("kept with it", L.keep(1))
	ok("and the stamp, in the same writing", m.stamps.has("S39") and disk().stamps.got.has("S39") and disk().rooms[L._key()].slots.has("1"))
	var got: Array = me().stamps.got.S39.duplicate()
	ok("a third", L.keep(2))
	ok("once", me().stamps.got.S39 == got)
	var down: Dictionary = me().rooms[L._key()].slots.duplicate(true)
	into(H.my_home().replace("home", "up"))
	ok("another room under the roof", H.here.begins_with("up") and L.floor_() == 1 and L.slot(0).is_empty() and L.slot(1).is_empty())
	ok("something up there", H.take_out("table") and L.keep(0) and L.slot(0).rows.size() == 1 and L.slot(0).rows[0][0] == "table")
	ok("downstairs is as it was", me().rooms[RoomLooks.key(m.me.who, 0)].slots == down and me().rooms.size() == 2)
	ok("called something", L.call_it(0, "  달 보는 방  ") and L.slot(0).name == "달 보는 방" and disk().rooms[L._key()].slots["0"].name == "달 보는 방")
	ok("kept anew, its name stays", L.keep(0) and L.slot(0).name == "달 보는 방")
	ok("a name is short", L.call_it(0, "가".repeat(40)) and L.slot(0).name.length() == RoomLooks.LONG)
	var before := [h().put.duplicate(true), h().box.duplicate()]
	ok("emptied", L.drop(0) and L.slot(0).is_empty() and not L.drop(0) and [h().put, h().box] == before)
	ok("what was written comes back the same", JSON.stringify(disk().rooms) == JSON.stringify(RoomLooks.clean(me().rooms)))
	# nobody else's
	m.become("dowon")
	into(H.my_home())
	ok("the next friend has none", L.slot(0).is_empty() and L.keep(0) and L._key() == "dowon/home/main/0")
	var i: int = m.FRIENDS.find("hohyeon")
	into("home%d" % i)
	ok("in a friend's home there is nothing to keep or change", L.wait_() != "" and not L.keep(1) and not L.put(me().rooms["dowon/home/main/0"].slots["0"], {}))
	m.become("hohyeon")

## The chairs of the design: two down, one in the store room, one upstairs.
func count() -> void:
	var two := [BED, POT, ["chair", 0, 0., 0., 0.], ["chair", 0, 1., 0., 0.]]
	home(two + [["chair", 1, 0., 0., 0.]], {chair = 1}, 2, true)
	var was := everything()
	var q := L.now()
	q.rows.append(["chair", 0, -1., 0., 0.])
	var p := L.plan(q)
	ok("looking changes nothing", stands() and n_("chair", 0) == 2 and n_("chair") == 1 and Place.moving.keys().all(func(k): return not (k is String and k.begins_with("look"))))
	ok("one comes out: %s" % RoomLooks.said(p), p.out == {chair = 1} and p.into.is_empty() and not p.short and not p.stuck and not p.block and p.state.count("new") == 1)
	ok("three down", L.put(q, p) and n_("chair", 0) == 3 and n_("chair") == 0 and n_("chair", 1) == 1 and everything() == was and stands())
	ok("the same again is nothing", L.plan(q).same and not L.put(q, {}) and n_("chair", 0) == 3)
	ok("it can be turned back", not L.back().is_empty() and disk().rooms[L._key()].has("back"))
	var four := q.duplicate(true)
	four.rows.append(["chair", 0, 2., 0., 0.])
	p = L.plan(four)
	ok("a fourth is upstairs: %s" % L.missing(p), p.short.size() == 1 and p.where.chair == 1 and "2층" in L.missing(p) and not L.put(four, p) and n_("chair", 1) == 1)
	me().beom = 5000
	ok("one is bought", H.buy("chair") and n_("chair") == 1 and everything().chair == 5)
	var paid: int = me().beom
	var back := L.back()
	ok("and turned back: two, two and one", L.put(back, L.plan(back), false, true) and n_("chair", 0) == 2 and n_("chair") == 2 and n_("chair", 1) == 1 and me().beom == paid and stands())
	ok("only once", L.back().is_empty() and everything().chair == 5)
	ok("with one less than it takes, only when one says so", L.plan(four).short.is_empty() and h().box.erase("chair") and L.plan(four).short.size() == 2)
	p = L.plan(four)
	ok("those there are", L.put(four, p, true) and n_("chair", 0) == 2 and everything().chair == 3 or p.same)
	# one box, and the picture on it
	home(two, {stampbox = 1})
	me().stamps = {got = {"S34": [5, 0], "S02": [4, 0]}, gifts = {"30": 5}, front = "S02"}
	ok("the box set up and kept", H.take_out("stampbox") and L.keep(0))
	ok("put away by another room", L.put(L.now().merged({rows = two}, true), {}) and n_("stampbox") == 1 and n_("stampbox", 0) == 0)
	ok("there is one, and it shows what was chosen", L.put(L.slot(0), L.plan(L.slot(0))) and all_("stampbox") == 1 and m.stamps.front() == "S02")
	# what was bought since goes into the store room, a bed never goes of itself
	home(two, {})
	L.keep(0)
	h().box = {table = 1, bigbed = 1}
	H.take_out("table")
	H.take_out("bigbed")
	H.put_away(m.haul.all.filter(func(it): return it.get("room", "") == H.here and it.k == "cot")[0])
	p = L.plan(L.slot(0))
	ok("the table goes, the old bed comes back for the new: %s" % RoomLooks.said(p), p.into == {table = 1, bigbed = 1} and p.out == {cot = 1} and L.put(L.slot(0), p) and stands())
	var bare := L.now()
	bare.rows = [["chair", 0, 0., 0., 0.]]
	p = L.plan(bare)
	ok("without a bed or a kitchen in it, those that stand here stay", p.held.size() == 2 and not p.block and L.put(bare, p) and n_("cot", 0) == 1 and n_("kitchen", 0) == 1 and n_("chair", 0) == 1)
	# any rooms at all: nothing is ever more or less
	var r := RandomNumberGenerator.new()
	r.seed = 8
	home([BED, POT, ["table", 1, 0., 0., 0.]], {chair = 4, table = 2, sofa = 1, shelf = 2, ruground = 2, piano = 1, bigplant = 3, floorlamp = 2, stampbox = 1}, 2, true)
	was = everything()
	var done := 0
	for i in 60:
		var k: Array = h().box.keys()
		match r.randi() % 5:
			0, 1:
				if k:
					H.take_out(k[r.randi() % k.size()])
			2:
				L.keep(r.randi() % 3)
			3:
				var s := L.slot(r.randi() % 3)
				if s:
					done += int(L.put(s, L.plan(s), r.randf() < .5))
			4:
				if L.back():
					done += int(L.put(L.back(), {}, true, true))
				else:
					var l: Array = m.haul.all.filter(func(it): return it.get("room", "") == H.here and not it.k in ["cot", "kitchen"])
					if l:
						H.put_away(l[r.randi() % l.size()])
		if everything() != was or not stands():
			ok("after %d: %s %s" % [i, everything(), stands()], false)
			break
	ok("sixty times this and that, %d changes" % done, done > 8 and disk().home.put.size() == h().put.size())

## Nothing is half done.
func safe() -> void:
	var two := [BED, POT, ["chair", 0, 0., 0., 0.], ["chair", 0, 1., 0., 0.]]
	home(two, {table = 1, chair = 1})
	m.keep()
	full(true)
	var was := JSON.stringify(me())
	ok("the disk is full: not kept, no stamp", not L.keep(0) and JSON.stringify(me()) == was and not m.stamps.has("S39"))
	full(false)
	ok("and then it is", L.keep(0) and m.stamps.has("S39"))
	H.take_out("table")
	var q := L.slot(0)
	full(true)
	was = JSON.stringify(me())
	ok("the room is not changed either", not L.put(q, L.plan(q)) and JSON.stringify(me()) == was and stands() and n_("table", 0) == 1 and L.back().is_empty())
	ok("nor a name, nor is a slot emptied", not L.call_it(0, "새 이름") and not L.drop(0) and JSON.stringify(me()) == was)
	full(false)
	ok("tried again it works", L.put(q, L.plan(q)) and n_("table", 0) == 0 and n_("table") == 1 and not L.back().is_empty())
	full(true)
	was = JSON.stringify(me())
	ok("turning back fails whole and is not used up", not L.put(L.back(), {}, false, true) and JSON.stringify(me()) == was and not L.back().is_empty())
	full(false)
	# started anew: it is still there
	var path: String = m.book_at()
	m.keep()
	ok("read again", m.purse.open(path) == "ok" and not L.back().is_empty() and L.slot(0).rows.size() == 4)
	ok("and turned back after that", L.put(L.back(), {}, false, true) and n_("table", 0) == 1 and stands())
	# moving something by hand ends it
	L.put(L.slot(0), {})
	ok("as long as nothing was moved", not L.back().is_empty())
	move("chair", Vector2(1.5, .4))
	ok("a chair moved: no longer", L.back().is_empty())
	# what was looked at is no longer how it is
	L.keep(1)
	H.take_out("table")
	var p := L.plan(L.slot(1))
	h().box.chair = 2
	ok("something has come since it was shown: it is shown again", not L.put(L.slot(1), p) and n_("table", 0) == 1)
	ok("twice pressed, done once", L.put(L.slot(1), L.plan(L.slot(1))) and not L.put(L.slot(1), {}) and everything() == {cot = 1, kitchen = 1, chair = 4, table = 1})
	# a friend on a chair, a friend on their feet
	home(two + [["sofa", 0, 2., -2.6, 0.]], {table = 1})
	L.keep(0)
	var b := Shop.base(H.here)
	var t := Mate.new(m, "minseo")
	t.p = b + Vector2(1., 0.)
	t.is_ = {act = "sit"}
	m.net.mates["minseo"] = t
	var away := L.now()
	away.rows = away.rows.filter(func(r): return r[0] != "chair" or r[2] != 1.)
	p = L.plan(away)
	ok("민서 sits there: %s" % p.block, "민서" in p.block and not L.put(away, p) and n_("chair", 0) == 2)
	var round_ := L.now()
	round_.rows = round_.rows.filter(func(r): return r[0] != "sofa")
	ok("round about it one may", L.plan(round_).block == "" and L.put(round_, {}) and n_("sofa") == 1)
	t.is_ = {act = "idle"}
	t.p = b + Vector2(-1.5, 1.)
	var on := L.now()
	on.rows.append(["table", 0, -1.5, 1., 0.])
	p = L.plan(on)
	ok("not onto somebody's feet: %s" % p.block, "민서" in p.block and not L.put(on, p))
	m.net.mates.erase("minseo")
	t.drop() if t.has_method("drop") else t.fig.root.queue_free()
	ok("they have gone: it can be", L.put(on, L.plan(on)))
	# your own feet step aside
	var mine := L.now()
	mine.rows.append(["sofa", 0, 2.4, 1.2, 0.])
	m.go(b + Vector2(2.4, 1.2))
	ok("one steps aside oneself", L.put(mine, {}) and Place.stand(m.P.p, .14) and not H.walled())
	# with something in hand, in the middle of something
	m.haul.hold = {it = m.haul.all[0], t = 0., down = false, a = 0.}
	ok("not with full hands", L.wait_() != "" and not L.keep(1) and not L.put(L.slot(0), {}))
	m.haul.hold = {}
	m.P.act = "sit"
	ok("nor from a chair", L.wait_() != "")
	m.P.act = "idle"
	ok("and then yes", L.wait_() == "")

## Doors, beds, stairs; a house that has grown; what this game does not know.
func ways() -> void:
	home([BED, POT], {shelf = 9, drawers = 6, wardrobe = 9, chair = 9, sofa = 9})
	var q := L.now()
	var b: Vector2 = m.shop.mats[H.here] - Shop.base(H.here)
	q.rows.append(["sofa", 0, b.x, b.y - .3, 0.])
	var p := L.plan(q)
	ok("not before the door", p.stuck.size() == 1 and not L.put(q, p))
	ok("the rest of it, when one says so", p.same or L.put(q, p, true))
	q = L.now()
	for i in 3: # a wall of cupboards round the bed
		q.rows.append(["wardrobe", 0, -2.3, -2.99 + i * 1.23, PI / 2.])
		q.rows.append(["wardrobe", 0, -4.4 + i * 1.23, .45, 0.])
	p = L.plan(q)
	ok("the bed must be reached: %s %d %s" % [p.block, p.rows.size(), p.stuck], "침대" in p.block and not L.put(q, p, true))
	q.shut = ["bed"]
	ok("unless it could not be then either", L.plan(q).block == "")
	q = L.now()
	q.rows[q.rows.find_custom(func(r): return r[0] == "cot")] = ["cot", 0, 4.9, -3.6, .7]
	p = L.plan(q)
	ok("a bed in the wall is no room: %s" % p.block, p.block != "" and not L.put(q, p, true))
	# from a small room into the large one
	for to in [1, 2]:
		home(Homes.FIRST + [["chair", 0, .6, .5, 0.], ["drawers", 0, .4, -2.1, 0.]], {}, 0)
		ok("the small room, kept", L.keep(0))
		var old: Array = L.rows().duplicate(true)
		me().beom = 200000
		for i in to:
			ok("built", H.build("size"))
		ok("and the stairs", H.build("up"))
		ok("one cannot go back to before the house was built", L.back().is_empty())
		ok("the slot is still there", L.slot(0).rows.size() == 4)
		move("chair", Vector2(0., 1.))
		p = L.plan(L.slot(0))
		ok("its things go out with the walls: %s" % [p.stuck], p.grown and p.block == "" and p.stuck.is_empty() and L.put(L.slot(0), p) and RoomLooks.same(L.rows(), Homes.grown(old, 0, to)) and stands())
		ok("before the stairs it stays free", H.reached(Shop.base(H.here) + H.stair_at(to) + Vector2(0, 1.35), .45))
	# as it stands it can always be had again: every size, full
	for size in 3:
		for up in [false, true]:
			var f: Array = Homes.grown(Homes.FIRST, 0, size)
			home(f, {shelf = 2, table = 2, chair = 4, ruglong = 1, bigplant = 2, sofa = 1, piano = 1}, size, up)
			for i in 9:
				for k in h().box.keys():
					H.take_out(k)
			var full_: int = L.rows().size()
			ok("kept full", L.keep(0))
			for it in m.haul.all.filter(func(x): return x.get("room", "") == H.here and not x.k in ["cot", "kitchen"]):
				H.put_away(it)
			p = L.plan(L.slot(0))
			ok("size %d %s, %d things: %s %s" % [size, up, full_, p.block, p.stuck], p.block == "" and p.stuck.is_empty() and L.put(L.slot(0), p) and L.rows().size() == full_ and stands())
	# a game that knows more
	home([BED, POT, ["chair", 0, 0., 0., 0.]], {})
	L.keep(0)
	var s: Dictionary = me().rooms[L._key()]
	s.slots["0"].rows.append(["moonlamp", 0, 1., 1., 0., "blue"])
	s.slots["0"].light = "dim"
	s.slots["7"] = {v = 2, st = [2, 0], name = "먼 칸", day = 3, rows = [["chair", 0, 0., 0., 0.]], more = {a = 1}}
	me().rooms["hohyeon/home/cellar/0"] = {slots = {"0": {v = 1, st = [0, 0], name = "지하", day = 3, rows = [["chair", 2, 0., 0., 0.]]}}}
	m.keep()
	var d := disk()
	ok("what it does not know stays in the book", d.rooms[L._key()].slots["0"].rows[-1] == ["moonlamp", 0, 1., 1., 0., "blue"] and d.rooms[L._key()].slots.has("7") and d.rooms.has("hohyeon/home/cellar/0") and d.later.rooms[L._key()].slots["0"].light == "dim" and d.later.rooms[L._key()].slots["7"].more == {a = 1.})
	p = L.plan(L.slot(0))
	ok("it is said: %d" % p.odd, p.odd == 1 and not L.put(L.slot(0), p))
	var newer: Dictionary = L.slot(0).merged({v = 2}, true)
	p = L.plan(newer)
	ok("a later kind of leaf is not guessed at: %s" % p.block, p.block != "" and not L.put(newer, p, true))
	for junk in [null, 3, [], {a = 1}, {a = {slots = [1]}}, {a = {slots = {"0": {rows = [], st = [1]}}}}, {a = {slots = {"0": {rows = [["chair"], ["chair", 0, "x", 0, 0], ["chair", 0, INF, 0, 0]], st = [0, 0]}}}}]:
		var c := RoomLooks.clean(junk)
		ok("junk %s" % [junk], c.is_empty() or c.values().all(func(x): return x.slots.values().all(func(y): return y.rows.is_empty())))

## The leaf, by its buttons.
func press(name_: String) -> void:
	var b = m.book.stage.find_child(name_, true, false)
	ok("there is %s (%s)" % [name_, RoomPage.at], b is Button and not b.disabled)
	if b is Button and not b.disabled:
		b.pressed.emit()
	fits(name_)
func said(name_: String) -> String:
	var l = m.book.stage.find_child(name_, true, false)
	return l.text if l else ""
func fits(where: String) -> void:
	for l in m.book.stage.find_children("*", "Label", true, false):
		if l.has_meta("room") and (l.size.x > float(l.get_meta("room")) + 1. or l.get_line_count() * l.get_line_height() > float(l.get_meta("high", l.size.y)) + 8.):
			ok("room for “%s” after %s" % [l.text, where], false)
	for l in m.book.stage.find_children("*", "Button", true, false):
		if l.text and l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > l.size.x - 10.:
			ok("room on the button “%s” after %s" % [l.text, where], false)
	var s: Control = m.book.stage.find_child("RoomSheet", true, false)
	if s:
		var low := []
		for l in s.get_children():
			if (l is Button or l is Label) and l.visible and not l.name.begins_with("Slot"):
				low.append(Rect2(l.position, l.size).grow(-2.))
				ok("on the leaf: %s after %s" % [l.name, where], Rect2(Vector2.ZERO, s.size).encloses(low[-1]))
				for i in low.size() - 1:
					if low[i].intersects(low[-1]):
						ok("%s lies over another after %s: %s %s" % [l.text, where, low[i], low[-1]], false)
func page() -> void:
	home([BED, POT, ["chair", 0, 0., 0., 0.]], {table = 1, chair = 2}, 2, true)
	m.doing("deco")
	ok("the store room first", m.book.visible and m.book.mode == "store")
	press("Rooms")
	ok("the leaf at the side", m.book.mode == "rooms" and m.book.visible and said("Keep") != "" and not m.book.stage.find_child("Back", true, false))
	press("Slot_1")
	ok("an empty one is filled at once", L.slot(1).rows.size() == 3 and RoomPage.at == "")
	press("Keep")
	press("No")
	press("Keep")
	press("Slot_1")
	ok("a taken one asks", RoomPage.at == "over")
	press("No")
	ok("and is left", RoomPage.at == "" and L.slot(1).rows.size() == 3)
	m.book.close()
	H.take_out("table")
	H.take_out("chair")
	m.doing("deco")
	press("Rooms")
	press("Keep")
	press("Slot_1")
	press("Yes")
	ok("or taken anew", L.slot(1).rows.size() == 5)
	press("Keep")
	press("Slot_0")
	m.book.close()
	for it in m.haul.all.filter(func(x): return x.get("room", "") == H.here and x.k in ["chair", "table"]):
		H.put_away(it)
	H.take_out("chair")
	L.keep(2)
	m.doing("deco")
	press("Rooms")
	press("Slot_1")
	ok("seen first: %s" % said("Said"), RoomPage.at == "look" and "꺼낼" in said("Said") and n_("table", 0) == 0)
	press("No")
	ok("looked at only", n_("table", 0) == 0 and stands())
	press("Slot_1")
	press("Name")
	(m.book.stage.find_child("Field", true, false) as LineEdit).text = "책 읽는 방"
	RoomPage.word = "책 읽는 방"
	press("Yes")
	ok("named", L.slot(1).name == "책 읽는 방" and RoomPage.at == "look")
	press("Yes")
	ok("done, and can be undone", n_("table", 0) == 1 and RoomPage.at == "" and m.book.stage.find_child("Back", true, false) != null)
	press("Back")
	ok("turned back by one press", n_("table", 0) == 0 and not m.book.stage.find_child("Back", true, false) and stands())
	press("Slot_2")
	ok("as it is now: %s" % said("Said"), "지금" in said("Said") and (m.book.stage.find_child("Yes", true, false) as Button).disabled)
	press("Empty")
	press("No")
	press("Empty")
	press("Yes")
	ok("emptied", L.slot(2).is_empty() and RoomPage.at == "")
	# too few, no room, things unknown, all at once
	var s: Dictionary = me().rooms[L._key()].slots["1"]
	s.rows.append_array([["moonlamp", 0, 1., 1., 0.], ["piano", 0, -2., 1., 0.], ["chair", 0, 9., 1., 0.]])
	s.rows.append_array(range(3).map(func(i): return ["shelf", 0, i * 1., -3.5, 0.]))
	h().put.append(["shelf", 1, 0., 0., 0.])
	m.book.draw_all()
	press("Slot_1")
	ok("all said: %s / %s / %s / %s" % [said("Said"), said("Short"), said("Stuck"), said("Odd")], said("Short") and said("Stuck") and said("Odd"))
	press("Yes")
	ok("those that can", n_("table", 0) == 1 and n_("piano", 0) == 0 and stands())
	press("Keep")
	press("No")
	m.keep()
	full(true)
	press("Back")
	full(false)
	ok("nothing on a full disk", n_("table", 0) == 1 and stands() and not L.back().is_empty())
	# the largest heap of words
	h().box = {}
	for k in Haul.KINDS:
		if Haul.KINDS[k].has("price"):
			h().box[k] = 12
	s.rows = L.rows().duplicate(true)
	var i := 0
	for k in h().box:
		s.rows.append([k, 0, -4. + (i % 6) * 1.5, -2. + (i / 6) * 1.1, 0.])
		i += 1
	m.book.draw_all()
	press("Slot_1")
	m.book.close()
	# upstairs, and at somebody else's
	into(H.my_home().replace("home", "up"))
	m.doing("deco")
	press("Rooms")
	ok("under the roof none of them", L.slot(1).is_empty())
	press("Slot_0")
	press("Slot_0")
	press("Shut")
	ok("shut", not m.book.visible)
