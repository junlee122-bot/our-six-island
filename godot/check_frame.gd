extends SceneTree
## A camera of your own, and frames on the walls at home (frames.gd): bought once, without it nobody is asked, pictures of yourself and of the view from all over the island;
## every wall of every home, windows and frames apart, a larger home, taking down, a page from elsewhere, and the home of a friend.
##   godot --headless --path godot --script check_frame.gd
var bad := 0
var asked := 0
var m: Node3D
var N: Snap
var F: Frames
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
## The camera in the hands: out, up, click, a look, and away; and whatever comes between leaves nothing in them.
func hands() -> void:
	var f: Figure = m.P.fig
	var N: Snap = m.snap
	var seen: Array = []
	var watch := func(secs: float) -> void:
		for i in int(secs * 30.):
			m.tick(1. / 30.)
			if seen.is_empty() or seen[-1] != f.clip:
				seen.append(f.clip)
	m.stop()
	run(3.)
	for own in [false, true]:
		for sit in [false, true]:
			for net in ["", "net", "hoe"]:
				if sit and net:
					continue
				var w := "%s %s %s" % ["view" if own else "me", "sitting" if sit else "standing", net]
				m.stop()
				run(.2)
				if sit:
					m.P.act = "sit"
				if net:
					f.take(net)
				seen.clear()
				N.alone()
				ok("%s: it opens" % w, N.stage == "pose")
				ok("%s: out of the bag" % w, f.clip == "cam_out" and not f.feel_on)
				N.bare = own
				watch.call(1.6)
				ok("%s: %s" % [w, f.clip], f.clip == "cam_look" and f.tool_k == "camera" if own else (f.clip.begins_with("snap_") or sit and f.clip == "") and f.tool_k != "camera")
				N.snap()
				watch.call(7.)
				var all := ["cam_out", "cam_look", "cam_click", "cam_peek", "cam_away"] if own else ["cam_out", "cam_peek", "cam_away"]
				ok("%s: one after the other %s" % [w, seen], seen.filter(func(c): return c.begins_with("cam_")) == all)
				ok("%s: and the hands are as they were (%s)" % [w, f.tool_k], f.clip == "" and f.tool_k == net and not f.grip and N.tidy.is_empty() and N.had == "")
				N.drop(N.mine()[-1].id)
				if net:
					f.take("")
	m.stop()
	N.alone()
	run(.3)
	N.stop()
	run(2.)
	ok("no picture after all: only put away", f.clip == "" and f.tool_k == "" and not f.grip)
	N.alone()
	run(1.2)
	N.snap()
	run(2.9)
	ok("looking at it", f.clip.begins_with("cam_"))
	m.P.v = 0.
	m.P.act = "swim"
	run(.1)
	ok("in the water it is gone from the hands", not f.clip.begins_with("cam_") and f.tool_k == "")
	m.P.act = "idle"
	N.drop(N.mine()[-1].id)
	m.choose("day", "rain", true)
	run(1.)
	if f.parts.umbrella.visible:
		N.alone()
		run(.5)
		ok("under the umbrella no hand is free for it", not f.clip.begins_with("cam_") and f.tool_k == "")
		N.stop()
	m.choose("day", "clear", true)
	run(.5)
	await process_frame
func run(s: float) -> void:
	for i in roundi(s / .05):
		m.tick(.05)
func key(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	m._unhandled_input(e)
func into(k: String) -> void:
	m.shop._move("")
	m.shop._move(k)
	m.P.p = Shop.base(k)
	run(.2)
func before(w: String, s: float) -> void:
	var p := F.plan()
	var v: Vector2 = Vector2(s, -p[2] + .6) if w == "B" else Vector2((-p[1] + .6) * (1. if w == "L" else -1.), s)
	m.P.p = Shop.base(m.homes.here) + v
	m.P.a = {B = PI, L = -PI / 2., R = PI / 2.}[w]
	m.P.want = m.P.a
func press(n: String) -> Button:
	return m.book.stage.find_child(n, true, false)
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	for i in 3:
		await process_frame
	N = m.snap
	F = m.frames
	m.become("minseo")
	m.begin()
	m.title.visible = false
	m.alone = 1e9
	m.bond.post().day = Purse.day()
	m.choose("day", "clear", true)
	m.shop.hours(true)
	var me: Dictionary = m.purse.mine()
	me.erase("frames")
	me.erase("snaps")
	run(.2)
	# ---- without one
	key(KEY_P)
	ok("no camera: said so", N.stage == "" and m.hud.toast.visible and not m.hud.icons.snap.visible)
	m.bond.of("gabung").met = Purse.day()
	m.bond.of("gabung").n = 40
	m.P.p = m.G.p + Vector2(0, 1.2)
	m.talk_to({who = "gabung", name = "가붕", p = m.G.p, fig = m.G.fig})
	for i in 30:
		if m.hud.picks.visible:
			break
		m.typed = m.full.length()
		m.next_line()
		m.tick(.05)
	var can: int = m.shown.find_custom(func(a): return a[1] is String and a[1] == "snap")
	if can >= 0:
		m.pick(can)
		ok("no camera: where to get one, and the talk goes on", N.stage == "" and m.full.contains("담이"))
		m.typed = m.full.length()
		m.next_line()
		ok("back at what you can answer", m.hud.picks.visible)
	m.end_talk()
	# ---- at the counter
	ok("he sells them", Talk.COUNTER.dami.any(func(q): return q[1] == "photo"))
	me.beom = Frames.CAMERA - 1
	m.book.open("photo")
	await process_frame
	ok("one beom short", press("Buy").disabled and not F.buy("cam") and me.beom == Frames.CAMERA - 1)
	me.beom = 20000
	m.book.draw_all()
	await process_frame
	press("Buy").pressed.emit()
	await process_frame
	ok("bought", F.mine().cam and me.beom == 20000 - Frames.CAMERA)
	ok("and only once", not F.buy("cam") and me.beom == 20000 - Frames.CAMERA and press("Buy") == null)
	for k in Frames.KINDS:
		press("Kind_" + k).pressed.emit()
		await process_frame
		var had: int = me.beom
		press("Buy").pressed.emit()
		await process_frame
		ok("a frame, %s" % k, int(F.mine().have[k]) == 1 and me.beom == had - Frames.KINDS[k].price)
	m.book.close()
	run(.1)
	ok("its button", m.hud.icons.snap.visible)
	# ---- all over the island, yourself and the view
	var spots := []
	for d in (m.shop.doors.slice(0, 2) if OS.get_cmdline_user_args().has("quick") else m.shop.doors):
		spots.append([d.id, d.out])
	var tight := 0
	for q in spots:
		m.P.p = q[1]
		m.P.slip = Vector2.ZERO
		m.stop()
		run(.15)
		var l0: int = N.mine().size()
		N.alone()
		ok("%s: out with it" % q[0], N.stage == "pose" and not m.hud.root.visible)
		run(.9)
		var s: Vector2 = m.get_viewport().get_visible_rect().size
		var r := Snap.crop(s)
		if (N.at[0] as Vector3).distance_to(N.at[1]) < 2.4:
			tight += 1
		ok("%s: the camera is above ground" % q[0], N.at[0].y > maxf(Place.ground(N.at[0].x, N.at[0].z), Place.top(N.at[0].x, N.at[0].z)))
		var h: Vector3 = m.P.fig.root.global_position + Vector3(0, 1.15, 0)
		ok("%s: your face is in it" % q[0], not m.cam.is_position_behind(h) and r.has_point(m.cam.unproject_position(h)))
		ok("%s: you look into it" % q[0], absf(angle_difference(m.P.fig.root.rotation.y, N.toward(m.P.p))) < .35)
		N.snap()
		run(2.6)
		ok("%s: one picture, and you can walk on" % q[0], N.mine().size() == l0 + 1 and N.mine()[-1].w == "" and m.hud.root.visible and m.P.fig.posed == [] and N.panel == null and m.P.p == q[1])
		N.drop(N.mine()[-1].id)
	print("  close to a wall at %d of %d doors" % [tight, spots.size()])
	await hands()
	N.alone()
	(N.panel.find_child("Bare", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	run(.9)
	ok("the view: you are not in it", N.bare and not m.P.fig.root.visible and N.panel.find_child("Face_wink", true, false) == null)
	for size in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(2560, 1080)]:
		root.size = size
		for b in [true, false]:
			N.bare = b
			await process_frame
			N.draw()
			await process_frame
			await process_frame
			for c in N.panel.find_children("*", "Button", true, false):
				ok("%s: %s is on the screen" % [size, c.text], Rect2(Vector2.ZERO, m.hud.root.size).encloses(c.get_global_rect()) and not Snap.crop(m.hud.root.size).intersects(c.get_global_rect()))
	N.bare = true
	var far_: float = N.far
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	m._unhandled_input(e)
	ok("the wheel", N.far < far_)
	N.snap()
	run(2.6)
	ok("a view is kept as one, and you are there again", N.mine()[-1].get("o") == true and m.P.fig.root.visible)
	var view: String = N.mine()[-1].id
	for k in [KEY_ESCAPE, KEY_P]:
		N.alone()
		key(k)
		ok("put away with %d" % k, N.stage == "" and m.hud.root.visible and m.P.fig.posed == [])
	N.alone()
	m.open_book("bag")
	run(.1)
	ok("called away: it is put away", not N.on())
	m.book.close()
	N.alone()
	N.snap()
	run(2.6)
	var self_: String = N.mine()[-1].id
	# ---- the walls
	var hung := 0
	for size in (0 if OS.get_cmdline_user_args().has("quick") else 3):
		me.home.size = size
		me.home.up = size == 2
		m.shop.rebuilt("minseo")
		for k in ["home%d" % m.FRIENDS.find("minseo")] + (["up%d" % m.FRIENDS.find("minseo")] if size == 2 else []):
			into(k)
			m.homes.deco = true
			var p := F.plan()
			for kind in Frames.KINDS:
				F.mine().hang = []
				F.mine().have = {kind: 40}
				for w in ["B", "L", "R"]:
					var z := Frames.ends(p, w)
					var s: float = z[0] + .3
					while s < z[1] - .2:
						before(w, s)
						ok("%d %s %s: this wall" % [size, k, w], not F.before().is_empty() and F.before()[0] == w)
						if F.hang(kind, view):
							hung += 1
						s += .55
				var l: Array = F.mine().hang
				ok("%d %s: %d of %s" % [size, k, l.size(), kind], l.size() >= (4 if kind != "big" else 1) and l.size() <= Frames.MOST and l.size() + int(F.mine().have.get(kind, 0)) == 40)
				for i in l.size():
					var a := Rect2(Vector2(l[i][2], l[i][3]) - Frames.size_of(kind) / 2., Frames.size_of(kind))
					for q in Frames.WINDOWS[p[0]]:
						ok("beside the window", q[0] != l[i][1] or not a.intersects(Rect2(q[1] - q[3] / 2., q[2] - q[4] / 2., q[3], q[4])))
					for j in i:
						ok("beside each other", l[i][1] != l[j][1] or l[i][0] != l[j][0] or not a.intersects(Rect2(Vector2(l[j][2], l[j][3]) - Frames.size_of(kind) / 2., Frames.size_of(kind))))
				run(.1)
				ok("and there they are", F.hung.size() == l.size())
				if l:
					before(l[0][1], l[0][2])
					m.homes.deco = true
					ok("deco: this one", F.near() >= 0 and F.offer()[1].begins_with("사진 바꾸기"))
					m.homes.deco = false
					ok("otherwise: look at it", F.offer() == ["look_frame", "사진 보기"])
					m.homes.deco = true
	print("  hung %d" % hung)
	# ---- by hand
	var k: String = m.homes.here
	me.home.size = 0
	me.home.up = false
	me.home.put = []
	m.shop.rebuilt("minseo")
	into("home%d" % m.FRIENDS.find("minseo"))
	m.homes.deco = true
	F.mine().hang = []
	F.mine().have = {oak = 1, shell = 2}
	before("B", -1.6)
	F.doing()
	await process_frame
	ok("which picture", m.book.visible and m.book.mode == "frame")
	press("Shot_" + self_).pressed.emit()
	await process_frame
	press("Kind_shell").pressed.emit()
	await process_frame
	press("Hang").pressed.emit()
	run(.2)
	ok("it hangs", F.mine().hang.size() == 1 and F.mine().hang[0][4] == "shell" and F.mine().hang[0][5] == self_ and F.mine().have == {oak = 1, shell = 1} and not m.book.visible)
	N.put_away()
	m.doing("look_frame")
	ok("close up", N.stage == "seen" and N.seen != null)
	N.put_away()
	F.doing()
	await process_frame
	press("Shot_" + view).pressed.emit()
	await process_frame
	press("Change").pressed.emit()
	run(.2)
	ok("another picture in it", F.mine().hang[0][5] == view)
	N.drop(view)
	run(.1)
	ok("a picture taken out of the book: the frame stays, empty", F.of("minseo")[0][5].is_empty() and F.hung.size() == 1)
	before("B", F.mine().hang[0][2])
	m.doing("away")
	ok("T: back in the store room", F.mine().hang.is_empty() and F.mine().have == {oak = 1, shell = 2})
	m.book.open("framed")
	await process_frame
	ok("the store room has a page for them", press("Kind_shell") != null)
	F.mine().hang = range(Frames.MOST).map(func(i): return [0, "B", 0., 1.66, "oak", self_])
	m.book.draw_all()
	await process_frame
	ok("and one for each on the walls", press("Hung_23") != null and press("Hung_23").get_global_rect().end.x < m.book.stage.get_global_rect().end.x)
	press("Hung_3").pressed.emit()
	await process_frame
	ok("which leads to it", m.book.mode == "frame" and F.which == 3 and press("Down") != null)
	F.mine().hang = []
	m.book.close()
	# ---- a larger home: none is lost
	before("B", -1.6)
	F.hang("oak", self_)
	before("R", .5)
	F.hang("shell", self_)
	before("L", 1.9)
	F.hang("shell", self_)
	var all := func() -> int: return F.mine().hang.size() + F.mine().have.values().reduce(func(a, b): return a + b, 0)
	for o in [[0, 1], [1, 2]]:
		F.moved(o[0], o[1])
		me.home.size = o[1]
		m.shop.rebuilt("minseo")
		into("home%d" % m.FRIENDS.find("minseo"))
		var p := F.plan()
		ok("%d: all three are still yours, %d on the wall" % [o[1], F.mine().hang.size()], all.call() == 3 and F.mine().hang.size() == 3)
		for i in F.mine().hang.size():
			var q: Array = F.mine().hang[i]
			ok("and hang well", F.fits(p, q[1], q[2], q[3], q[4], i))
	# ---- kept
	ok("read back as it was", JSON.stringify(Frames.clean(JSON.parse_string(JSON.stringify(F.mine())))) == JSON.stringify(F.mine()))
	for x in [null, 3, [], {cam = 1, have = {oak = -2, zzz = 3, ink = "x"}, hang = [3, [0, "X", 0., 1., "oak", ""], [0, "B", NAN, 1., "oak", ""], [0, "B", 0., 1., "zzz", ""]]}]:
		ok("nonsense is left out: %s" % str(x), Frames.clean(x) == Frames.fresh())
	for x in [null, 3, [3], [[0, "B", 90., 1., "oak", {}]], [[0, "B", 0., 1., "zzz", {}]]]:
		ok("heard nonsense: %s" % str(x), Frames.heard(x).is_empty())
	# ---- at a friend's
	var pic := {id = "1-a", w = "lux", d = 20449, f = ["glad", "plain"], p = ["wave", "still"], coat = "", wear = {}}
	m.homes.hear("dowon", 3, {size = 1, up = false, look = {}, put = [], yard = [], crops = [], wear = {}, hang = [[0, "B", -2.9, 1.66, "oak", pic], [0, "L", 1.2, 1.66, "big", {id = "1-b", w = "", o = true, d = 3, f = [], p = []}], [0, "R", 0., 1.66, "ink", {}]]})
	m.homes.settle()
	m.homes.deco = false
	into("home%d" % m.FRIENDS.find("dowon"))
	run(3.)
	ok("three hang there", F.hung.size() == 3)
	ok("drawn anew, with them in it", m.album.shoot.figs.has("dowon") and F.got.has("dowon1-a"))
	before("B", -2.9)
	ok("you may look", F.offer() == ["look_frame", "사진 보기"])
	m.doing("look_frame")
	ok("and do", N.seen != null)
	N.put_away()
	before("R", 0.)
	ok("nothing in it, nothing to look at", F.offer().is_empty())
	m.P.a = 0.
	before("B", -2.)
	m.doing("away")
	ok("and take nothing down", m.homes.of("dowon").hang.size() == 3)
	into("")
	ok("outside none of it is held", F.got.is_empty() and F.hung.is_empty())
	m.album.shoot.clear()
	me.erase("frames")
	me.erase("snaps")
	var d := DirAccess.open(N.folder())
	if d and N.folder().ends_with("-test"):
		for f in d.get_files():
			d.remove(f)
	print("asked %d, problems %d" % [asked, bad])
	m.queue_free()
	await process_frame
	quit(1 if bad else 0)
