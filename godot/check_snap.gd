extends SceneTree
## Pictures with the neighbours (snap.gd): everybody, where they are at noon, in the evening and behind their counter; both in the picture and nobody else who plays, you back where you stood and nothing left on either of you;
## giving up, a full book, taking one out, a page from elsewhere, and one whose picture is on another computer.
##   godot --headless --path godot --script check_snap.gd
var bad := 0
var asked := 0
var m: Node3D
var N: Snap
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func run(s: float) -> void:
	for i in roundi(s / .05):
		m.tick(.05)
func body(w: String) -> Dictionary:
	return m.story.nests.body(w) if w != "gabung" else {who = "gabung", name = "가붕", p = m.G.p, fig = m.G.fig}
## Beside them, wherever one can stand.
func come(q: Dictionary) -> bool:
	for r in [1., 1.2, 1.5, 1.9]:
		for i in 16:
			var p: Vector2 = q.p + Vector2.from_angle(i * TAU / 16. + PI / 2.) * r
			if Snap.room_for(p) and absf(Place.walk_y(p.x, p.y) - Place.walk_y(q.p.x, q.p.y)) < .3:
				m.P.p = p
				m.P.slip = Vector2.ZERO
				return true
	return false
func talk(q: Dictionary) -> void:
	m.talk_to(q)
	for i in 30:
		if m.hud.picks.visible:
			break
		m.typed = m.full.length()
		m.next_line()
		m.tick(.05)
func can() -> int:
	return m.shown.find_custom(func(a): return a[1] is String and a[1] == "snap")
## Both of them, head to knee, inside what is cut out of the screen.
func framed(what: String) -> void:
	var s: Vector2 = m.get_viewport().get_visible_rect().size
	var r := Snap.crop(s)
	var x := []
	for f in [m.P.fig, N.mate.fig]:
		for h in [.3, 1.2]:
			var w: Vector3 = f.root.global_position + Vector3(0, h, 0)
			ok("%s: before the camera" % what, not m.cam.is_position_behind(w))
			var p: Vector2 = m.cam.unproject_position(w)
			ok("%s: in the frame at %.1f, %s in %s" % [what, h, p, r], r.grow(12.).has_point(p))
			if h > 1.:
				x.append(p.x)
	ok("%s: two faces side by side, %d apart" % [what, absf(x[0] - x[1])], absf(x[0] - x[1]) > r.size.x * .13)
func one(w: String, when: String) -> void:
	var q := body(w)
	if q.is_empty() or q.p.y < Guests.AWAY.y * .5 or q.get("secret", false):
		return
	if not come(q):
		ok("%s %s: a place beside them" % [when, w], false)
		return
	m.bond.of(w).met = Purse.day()
	m.bond.of(w).n = 30
	run(.2)
	var stood: Vector2 = m.P.p
	var had: int = N.of(w).size()
	talk(q)
	if can() < 0 and m.shown.any(func(a): return a[1] is String and a[1] == "gift_no"): # something for you comes first
		m.pick(1)
		m.end_talk()
		talk(q)
	var i := can()
	ok("%s %s is asked" % [when, w], i >= 0 and i < m.shown.size() - 1)
	if i < 0:
		print(m.shown)
		m.end_talk()
		return
	m.pick(i)
	m.typed = m.full.length()
	ok("%s %s says yes in their own words" % [when, w], m.full == Faces.named(Snap.words(w).yes)[1])
	m.next_line()
	m.tick(.05)
	ok("%s %s: before the camera, %d ways" % [when, w, N.views.size()], N.stage == "pose" and not m.hud.root.visible)
	if N.views.size() == 1 and N.views[0].size() == 3:
		print("  no good place: ", when, " ", w, " ", q.p)
	run(1.)
	for k in N.views.size():
		for f in [m.P.fig] + ([q.fig] if q.get("act") != "sit" else []):
			ok("%s %s %d: turned to the camera" % [when, w, k], absf(angle_difference(f.root.rotation.y, N.toward(Vector2(f.root.position.x, f.root.position.z)))) < .3)
		if N.lift > 0.:
			ok("%s %s: no lower than they are behind the counter" % [when, w], absf(m.P.fig.root.position.y - q.fig.root.position.y) < .06)
		if q.p.x > Place.ROOMS_AT and k == 0:
			N.walls = []
			for f in [m.P.fig, q.fig]:
				var h := N.hidden(N.at[0], f.root.position)
				if h > 1:
					print("  behind something: %s %s %d" % [when, w if f == q.fig else "you beside " + w, h])
		framed("%s %s %d" % [when, w, k])
		for o in m.crowd:
			if o.who != w and o.fig.root.visible:
				ok("%s %s: %s is not in the way" % [when, w, o.who], Geometry2D.get_closest_point_to_segment(o.p, (m.P.p + q.p) * .5, Vector2(m.cam.position.x, m.cam.position.z)).distance_to(o.p) > .5)
		N.other(1)
		run(.9)
	N.snap()
	run(2.6)
	ok("%s %s: one picture" % [when, w], N.of(w).size() == had + 1 and N.stage == "seen" and FileAccess.file_exists(N.file(N.of(w)[-1])))
	ok("%s %s: you stand where you stood" % [when, w], m.P.p == stood and m.hud.root.visible and m.hud.box.visible and N.panel == null)
	ok("%s %s: and nothing is left on your faces" % [when, w], m.P.fig.posed == [] and q.fig.posed == [] and not m.P.fig.clip.begins_with("snap") and not q.fig.clip.begins_with("snap"))
	ok("%s %s has a word for it" % [when, w], m.full == Faces.named(Snap.words(w).after)[1])
	m.typed = m.full.length()
	m.next_line()
	ok("%s %s: and you can go on talking" % [when, w], m.hud.picks.visible and can() >= 0)
	m.end_talk()
	N.put_away()
	if when != "noon":
		N.drop(N.of(w)[-1].id)
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	Kst.pin = Kst.dawn(Kst.number(2027, 4, 14)) + 7.5 * 3600.
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	for i in 3:
		await process_frame
	N = m.snap
	m.become("minseo")
	m.begin()
	m.title.visible = false
	m.alone = 1e9
	m.bond.post().day = Purse.day()
	m.choose("day", "clear", true)
	m.shop.hours(true)
	m.purse.mine().erase("snaps")
	m.purse.mine().frames = Frames.fresh().merged({cam = true}, true)
	run(.2)
	var all: Array = ["gabung"] + m.crowd.map(func(q): return q.who).filter(func(w): return not w in m.FRIENDS)
	for w in all:
		var l := Snap.words(w)
		ok("%s has two words of their own" % w, Cast.row(w).has("snap") and l.yes != l.after and Snap.POSE.has(l.pose) and Shoot.FACES.has(l.face))
	for k in Snap.POSE:
		ok("the pose %s is there" % k, k == "still" or Figure.clips().has("snap_" + k) and Figure.clips()["snap_" + k].loop)
	# ---- not before you are easy with each other
	m.shop.at_once("") if m.shop.has_method("at_once") else null
	var q0 := body("gabung")
	come(q0)
	m.bond.of("gabung").met = Purse.day()
	for n in [0, 14, 29, 30, 100]:
		m.bond.of("gabung").n = n
		ok("at %d: %s" % [n, N.asks("gabung")], N.asks("gabung").is_empty() == (n < 30))
	# ---- everybody
	for w in all:
		one(w, "noon")
	m.choose("night", "clear", true)
	Kst.pin += 9. * 3600.
	run(.5)
	for w in all:
		one(w, "night")
	m.choose("day", "rain", true)
	run(3.)
	for w in all:
		one(w, "rain")
	m.choose("day", "clear", true)
	run(.3)
	# ---- a friend beside you is not in it
	var l0: int = N.mine().size()
	ok("one of each at noon: %d" % l0, l0 >= 20)
	come(q0)
	var you := Mate.new(m, "dowon")
	m.net.mates.dowon = you
	talk(body("gabung"))
	m.pick(can())
	m.typed = m.full.length()
	m.next_line()
	you.fig.root.visible = true
	N.step(.05)
	ok("the friend beside you is not in the picture", not you.fig.root.visible)
	# ---- thought better of it
	for k in ["KEY_ESCAPE", "button", "end"]:
		if N.stage != "pose":
			m.pick(can())
			m.typed = m.full.length()
			m.next_line()
		ok("%s: posing" % k, N.stage == "pose")
		if k == "KEY_ESCAPE":
			var e := InputEventKey.new()
			e.physical_keycode = KEY_ESCAPE
			e.pressed = true
			m._unhandled_input(e)
		elif k == "button":
			(N.panel.find_child("Stop", true, false) as Button).pressed.emit()
		else:
			m.end_talk()
			m.tick(.05)
		ok("%s: no picture, and all as it was" % k, N.stage == "" and N.mine().size() == l0 and m.hud.root.visible and m.P.fig.posed == [] and m.G.fig.posed == [])
		ok("%s: %s" % [k, "the talk is over" if k == "end" else "the talk goes on"], m.talking == (k != "end") and m.hud.box.visible == (k != "end"))
	m.net.mates.erase("dowon")
	you.fig.root.queue_free()
	you.tag.queue_free()
	# ---- the buttons
	talk(body("gabung"))
	m.pick(can())
	m.typed = m.full.length()
	m.next_line()
	for size in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(2560, 1080)]:
		root.size = size
		await process_frame
		N.draw()
		await process_frame
		await process_frame
		var s: Vector2 = m.hud.root.size
		for b in N.panel.find_children("*", "Button", true, false):
			ok("%s: %s is on the screen" % [size, b.text], Rect2(Vector2.ZERO, s).encloses(b.get_global_rect()) and not Snap.crop(s).intersects(b.get_global_rect()))
	for k in ["Face_wink", "Pose_chin"]:
		(N.panel.find_child(k, true, false) as Button).pressed.emit()
		await process_frame
		await process_frame
	run(1.1) # the camera is out of the bag first
	ok("the face and the pose are as you chose", N.face == "wink" and N.pose == "chin" and m.P.fig.posed == Shoot.FACES.wink and m.P.fig.clip == "snap_chin")
	(N.panel.find_child("Go", true, false) as Button).pressed.emit()
	run(2.6)
	ok("another one, as chosen", N.mine().size() == l0 + 1 and N.mine()[-1].f[0] == "wink" and N.mine()[-1].p[0] == "chin" and N.mine()[-1].wear.size() > 2)
	m.end_talk()
	N.put_away()
	# ---- the pages
	m.open_book("folk")
	m.book.sel = FolkPages.order(m.book).find("gabung")
	m.book.draw_all()
	var b: Button = m.book.stage.find_child("Snaps", true, false)
	ok("the page of a neighbour leads to the pictures: %s" % (b.text if b else ""), b != null and b.text == "사진 2장")
	b.pressed.emit()
	await process_frame
	ok("only his", m.book.mode == "snaps" and m.book.stage.find_children("Shot_*", "", true, false).size() == 2)
	m.book.stage.find_child("All", true, false).pressed.emit()
	await process_frame
	ok("the newest first on the page, and the record stays as it was", N.mine()[-1].p[0] == "chin" and m.book.stage.find_children("Shot_*", "", true, false)[0].name == "Shot_" + N.mine()[-1].id)
	ok("all of them, eight to a page", m.book.stage.find_children("Shot_*", "", true, false).size() == 8)
	m.book.stage.find_child("After", true, false).pressed.emit()
	await process_frame
	var l: Array = m.book.stage.find_children("*", "Button", true, false).filter(func(x): return x.text and x.is_visible_in_tree() and x.size.x < 700.)
	for i in l.size():
		for j in i:
			ok("'%s' and '%s' are apart" % [l[i].text, l[j].text], not l[i].get_global_rect().grow(-2.).intersects(l[j].get_global_rect().grow(-2.)))
	AlbumPage.pick = N.mine()[0].id
	m.book.draw_all()
	await process_frame
	var gone: Dictionary = N.mine()[0]
	m.book.stage.find_child("Gone", true, false).pressed.emit()
	ok("once is a question", N.mine().size() == l0 + 1)
	await process_frame
	m.book.stage.find_child("Gone", true, false).pressed.emit()
	if FileAccess.file_exists(N.file(gone)) or N.mine().any(func(x): return x.id == gone.id):
		print(gone, " ", N.mine().map(func(x): return x.id), AlbumPage.pick, AlbumPage.sure)
	ok("twice and it is gone, the file too", N.mine().size() == l0 and not N.mine().any(func(x): return x.id == gone.id) and not FileAccess.file_exists(N.file(gone)))
	m.book.close()
	# ---- on another computer
	var q: Dictionary = N.mine()[0]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(N.file(q)))
	N.textures = {}
	var was: String = Faces.on.get(q.w, "")
	ok("it is not here: drawn from what is known", N.picture(q) == null)
	for i in 60:
		m.album.shoot.step(.05)
	ok("the same two, drawn anew", N.picture(q) != null and m.album.shoot.figs.has(q.w) and m.album.shoot.figs.has("minseo"))
	ok("and what the real one has on is not forgotten", Faces.on.get(q.w, "") == was)
	m.album.shoot.clear()
	# ---- the page that is kept
	var page = JSON.parse_string(JSON.stringify(N.mine()))
	ok("read back as it was", JSON.stringify(Snap.clean(page)) == JSON.stringify(N.mine()))
	for x in [null, 3, "x", {}, [3], [{}], [{id = "../a", w = "lux", d = 3}], [{id = "a/b", w = "lux", d = 3}], [{id = "a", w = 3, d = 3}], [{id = "a", w = "lux"}]]:
		ok("nonsense is left out: %s" % str(x), Snap.clean(x).is_empty())
	var odd := Snap.clean([{id = "a", w = "later", d = 3, f = ["x", 3], p = "q", wear = 4}, {id = "a", w = "lux", d = 4}])
	ok("half of it is made whole", odd.size() == 1 and odd[0].f == ["plain", "plain"] and odd[0].p == ["still", "still"])
	# ---- a full book
	m.purse.mine().snaps = range(Snap.MOST).map(func(i): return {id = "x%d" % i, w = "lux", d = 1, l = "", f = ["plain", "plain"], p = ["still", "still"], coat = "", wear = {}})
	talk(body("gabung"))
	m.pick(can())
	m.typed = m.full.length()
	m.next_line()
	ok("a full book: said so, nothing lost", N.stage == "" and N.mine().size() == Snap.MOST and m.hud.toast.visible and m.hud.picks.visible)
	m.end_talk()
	m.purse.mine().erase("snaps")
	var d := DirAccess.open(N.folder())
	if d and N.folder().ends_with("-test"):
		for f in d.get_files():
			d.remove(f)
	print("asked %d, problems %d" % [asked, bad])
	m.queue_free()
	await process_frame
	quit(1 if bad else 0)
