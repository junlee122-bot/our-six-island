extends SceneTree
## Pictures in the hall (album.gd, shoot.gd, album_page.gd) on an island made of nothing: every page in every state, every button asks for just what it says, nobody in the room is moved and
## no talk or page is opened for them, a picture that is taken back is gone from here too, and an island that knows nothing of it stays as it was.
##   godot --headless --path godot --script check_album.gd
var bad := 0
var asked := 0
var m: Node3D
var A: Album
var calls := []
var NOW := 0.
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func secs(s: float) -> void:
	for i in int(s / .1):
		m.tick(.1)
	await process_frame
func b(name: String) -> Button:
	return m.book.stage.find_child(name, true, false) as Button
func press(name: String) -> void:
	await process_frame
	var q := b(name)
	ok("%s can be pressed on %s" % [name, m.book.mode], q != null and not q.disabled)
	if q and not q.disabled:
		q.pressed.emit()
	await process_frame
## The one thing that was asked, and it is answered.
func took(k: String, st := 200, why := "") -> Dictionary:
	ok("one wish, %s: %s" % [k, calls.map(func(q): return q[2])], calls.size() == 1 and calls[0][0] == "/photo")
	if calls.is_empty():
		return {}
	var q: Array = calls.pop_front()
	var o: Dictionary = JSON.parse_string(q[2])
	ok("it is %s: %s" % [k, o], o.k == k)
	q[3].call(st, {error = why} if why else {ok = true})
	await process_frame
	return o
func seat(w: String, yes := false, face := "plain", pose := "still") -> Dictionary:
	return {"who": w, "pose": pose, "face": face, "ready": yes, "wear": {}}
func shot(id: String, l: Array, more := {}) -> Dictionary:
	var s := {"id": id, "who": l[0], "at": NOW - 5000., "v": 1, "with": l, "slots": l.map(func(w): return {"who": w, "pose": "still", "face": "glad", "wear": {}}), "kept": true, "slot": 0, "frame": "paper"}
	s.merge(more, true)
	return s
func says(o: Dictionary, all := false) -> void: # as it comes over the line
	A.hear(JSON.parse_string(JSON.stringify(o)), all)
	await process_frame
func texts() -> String:
	return " | ".join(m.book.stage.find_children("*", "Label", true, false).map(func(l): return l.text))
## Nothing of a page runs over its edges or out of its button.
func fits(what: String) -> void:
	await process_frame
	for q in m.book.stage.find_children("*", "Button", true, false):
		if q.autowrap_mode == TextServer.AUTOWRAP_OFF and q.text:
			ok("%s: '%s' fits its button" % [what, q.text], q.get_theme_font("font").get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, q.get_theme_font_size("font_size")).x <= q.size.x - 2.)
	var l_: Array = m.book.stage.find_children("*", "Button", true, false).filter(func(x): return x.text and x.is_visible_in_tree() and x.size.x < 700.)
	for i in l_.size():
		for j in i:
			ok("%s: '%s' and '%s' are apart" % [what, l_[i].text, l_[j].text], not l_[i].get_global_rect().grow(-2.).intersects(l_[j].get_global_rect().grow(-2.)) or m.book.scroll and is_instance_valid(m.book.scroll) and m.book.scroll.is_ancestor_of(l_[i]) != m.book.scroll.is_ancestor_of(l_[j]))
	for l in m.book.stage.find_children("*", "Label", true, false):
		if l.text and l.size.x > 0.:
			ok("%s: '%s' has room (%d of %d)" % [what, l.text, l.get_content_height() if l.has_method("get_content_height") else l.get_line_count() * l.get_line_height(), l.size.y], l.get_line_count() * l.get_line_height() <= l.size.y + 8. or l.autowrap_mode == TextServer.AUTOWRAP_OFF)
			if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				ok("%s: '%s' is not too long" % [what, l.text], l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x <= l.get_meta("room", l.size.x) + 2.)
func _go() -> void:
	seed(5)
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.become("minjae")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	A = m.album
	NOW = A._now()
	# ---- an island that knows nothing of it
	m.go(Shop.base("hall") + Vector2(0, 2.4))
	await secs(1.)
	ok("in the hall", m.shop.id == "hall")
	m.go(Shop.base("hall") + Vector2(4.35, -1.05))
	await secs(.3)
	var o: Array = m.shop.offer()
	ok("what it always was: %s" % [o], o and o[0] == "photos" and o[1] == "액자 구경하기")
	ok("nothing hangs there", A.hung.is_empty() and not A.up())
	m.shop.doing("photos")
	await secs(1.6)
	ok("only a line, no page", not m.book.visible and calls.is_empty())
	# ---- one that does
	var N := Net_.new()
	N.main = m
	N.calls = calls
	m.net.free()
	m.net = N
	m.add_child(N)
	N.set_process(false)
	N.url = "http://127.0.0.1:1"
	N.key = "k"
	N.who = "minjae"
	N.page = Pages.new(N)
	N.state = "on"
	await says({"sit": null, "mine": [], "wall": [], "notes": []}, true)
	await secs(.3)
	ok("now there is more: %s" % [m.shop.offer()], A.up() and m.shop.offer()[1] == "액자와 쪽지 보기")
	m.shop.doing("photos")
	await secs(1.6)
	ok("the wall", m.book.visible and m.book.mode == "frames")
	await fits("an empty wall")
	for i in 5:
		await press("Frame%d" % (i + 1))
		ok("frame %d" % i, AlbumPage.frame == i)
		await fits("frame %d" % i)
	await press("Camera")
	ok("whom with", m.book.mode == "camera" and "혼자" in texts())
	await fits("alone")
	# ---- alone
	await press("Call")
	var q := await took("call")
	ok("with nobody else", q["with"] == [] and q.id.length() >= 8)
	var id: String = q.id
	await says({"sit": {"id": id, "host": "minjae", "rev": 1, "in": true, "wait": 0, "snap": 0, "seats": [seat("minjae")]}})
	var at: Vector2 = m.P.p
	var look: Transform3D = m.cam.global_transform
	await fits("one stands there")
	ok("a second body for it", A.shoot.figs.has("minjae") and A.shoot.figs.minjae[0] != m.P.fig and A.shoot.figs.minjae[0].root.get_parent() == A.shoot)
	await press("Face_wink")
	q = await took("look")
	ok("a wink", q.face == "wink" and q.pose == "still" and q.id == id)
	await says({"sit": {"id": id, "host": "minjae", "rev": 1, "in": true, "wait": 0, "snap": 0, "seats": [seat("minjae", false, "wink")]}})
	ok("seen at once", A.shoot.figs.minjae[0].posed == ["wink", "smile"] and m.P.fig.posed.is_empty())
	await press("Pose_wave")
	q = await took("look")
	ok("a wave", q.pose == "wave" and q.face == "wink")
	await press("Snap")
	q = await took("snap")
	ok("in what is worn", q.rev == 1 and q.wear is Dictionary)
	for w in q.wear:
		ok("nothing empty is sent", q.wear[w] != "")
	await says({"sit": {"id": id, "host": "minjae", "rev": 1, "in": true, "wait": 0, "snap": A._now() + 2600., "seats": [seat("minjae", true, "wink", "wave")]}})
	AlbumPage.step(m.book)
	ok("three", (m.book.stage.find_child("Count", true, false) as Label).text == "3")
	await fits("counting")
	await says({"sit": null, "mine": [shot(id, ["minjae"])]})
	ok("it is there, and looked at", A.taken == id and m.book.mode == "camera" and b("ToAlbum") != null)
	ok("nobody stands there any more", A.shoot.on.is_empty())
	await fits("just made")
	await secs(.5)
	for i in 30:
		await process_frame
		A.shoot.step(.1)
	ok("drawn", A.shoot.ready_.has(id))
	ok("the real one has not moved", m.P.p.distance_to(at) < .01 and m.cam.global_transform.origin.distance_to(look.origin) < .6)
	await press("ToAlbum")
	ok("the album", m.book.mode == "album" and AlbumPage.pick == id)
	await fits("one in the album")
	ok("the great frame is for more than one", b("Slot1").disabled and not b("Slot2").disabled)
	await press("Slot3")
	await press("Edge_oak")
	await press("Hang")
	q = await took("hang")
	ok("that one, in oak", q.slot == 3 and q.frame == "oak" and q.id == id)
	var solo := shot(id, ["minjae"], {"slot": 3, "frame": "oak"})
	await says({"mine": [solo], "wall": [{"slot": 3, "id": id, "frame": "oak", "at": NOW, "v": 1, "slots": solo.slots}]})
	await secs(.3)
	ok("it hangs in the room: %d" % A.hung.size(), A.hung.size() == 2 and A.hung.all(func(x): return is_instance_valid(x) and x.get_parent() == m.shop.room))
	await fits("it hangs")
	# ---- with two others, of whom one comes
	await press("Wall")
	AlbumPage.with_ = []
	m.book.turn("camera")
	for w in ["dowon", "minseo"]:
		var t := Mate.new(m, w)
		t.p = m.P.p + Vector2(-1, .5)
		t.here = true
		t.off = false
		m.net.mates[w] = t
	m.book.draw_all()
	await fits("two are there")
	await press("With_dowon")
	await press("With_minseo")
	await press("Call")
	q = await took("call")
	ok("both are asked", q["with"] == ["dowon", "minseo"])
	var two: String = q.id
	await says({"sit": {"id": two, "host": "minjae", "rev": 2, "in": true, "wait": A._now() + 30000., "snap": 0, "seats": [seat("minjae"), seat("dowon", true)]}})
	AlbumPage.step(m.book)
	ok("still waiting for an answer", "대답을 기다려요" in texts() and not "민서" in texts())
	await fits("waiting")
	await press("Enough")
	await took("wait")
	await says({"sit": {"id": two, "host": "minjae", "rev": 2, "in": true, "wait": 0, "snap": 0, "seats": [seat("minjae"), seat("dowon", false)]}})
	ok("not before everybody is ready", b("Snap").disabled and b("Enough") == null)
	await says({"sit": {"id": two, "host": "minjae", "rev": 2, "in": true, "wait": 0, "snap": 0, "seats": [seat("minjae"), seat("dowon", true)]}})
	await press("Snap")
	await took("snap", 409, "changed")
	ok("told why not", m.hud.toast_.text.contains("바뀌었어요") if m.hud.get("toast_") else true)
	var pair := shot(two, ["minjae", "dowon"])
	await says({"sit": null, "mine": [pair, solo]})
	await press("ToAlbum")
	ok("there the question is to all", b("Hang").text == "회관에 걸자고 하기" and not b("Slot1").disabled and b("Slot3").disabled)
	await press("Slot1")
	await press("Hang")
	q = await took("hang")
	ok("the great one", q.slot == 1)
	pair.ask = {"by": "minjae", "no": 77, "until": A._now() + 8.e7, "slot": 1, "frame": "paper", "yes": true, "all": false}
	await says({"mine": [pair, solo]})
	ok("and waits", "기다리고" in texts() and b("Unask") != null and b("Hang") == null)
	await fits("it waits")
	# ---- asked oneself: nothing opens by itself
	m.book.close()
	await secs(.5)
	var theirs := shot("another-picture", ["dowon", "minjae"], {"ask": {"by": "dowon", "no": 99, "until": A._now() + 8.e7, "slot": 2, "frame": "oak", "yes": false, "all": false}})
	await says({"mine": [theirs, pair, solo]})
	await secs(.3)
	ok("no page, no talk", not m.book.visible and not m.talking)
	ok("the wall says so: %s" % [m.shop.offer()], m.shop.offer()[1] == "사진에 답하기")
	m.shop.doing("photos")
	await secs(1.6)
	await press("Mine")
	ok("the one that waits for me", AlbumPage.pick == "another-picture" and b("Yes") != null and b("Us") != null and b("Later") != null)
	await fits("may it hang?")
	await press("Later")
	ok("later is no answer", calls.is_empty() and m.book.mode == "frames")
	AlbumPage.pick = "another-picture"
	m.book.turn("album")
	await press("Yes")
	q = await took("yes")
	ok("to that question", q.no == 99)
	await press("Us")
	q = await took("us")
	theirs.erase("ask")
	theirs.shut = A._now() + 8.e7
	await says({"mine": [theirs, pair, solo]})
	ok("among ourselves, and no word of who", "우리끼리 보기로" in texts() and b("Hang") == null and not "도원이" in texts().get_slice("우리끼리", 1))
	await fits("among ourselves")
	# ---- what was written under it goes with it, and with nothing else
	var note := func(nid: String, who: String, kind: String, photo := "") -> Dictionary: return {"id": nid, "who": who, "at": NOW, "until": A._now() + 5.e8, "kind": kind, "photo": photo, "words": "가나다라마바사아자차카타파하 가나다라마바사아자차카타파하 가나다라마바사아자차카타파하 가나다라마바사아자차"}
	var ns := [note.call("note-aaaa", "dowon", "photo", id), note.call("note-bbbb", "minjae", "day"), note.call("note-cccc", "minseo", "together"), note.call("note-dddd", "dowon", "thanks")]
	await says({"notes": ns})
	m.book.turn("frames")
	await fits("notes")
	await secs(.3)
	ok("corners of them in the groove", A.hung.size() == 2 + 4)
	ok("mine to change, theirs to hide", b("Edit_note-bbbb") != null and b("Off_note-bbbb") != null and b("Hush_note-aaaa") != null and b("Off_note-aaaa") == null)
	await press("Hush_note-cccc")
	ok("only for me", calls.is_empty() and A.notes_now().size() == 3 and A.notes.size() == 4)
	var path := "user://check_album.json"
	m.purse.save(path)
	var p := Purse.new()
	p.who = m.purse.who
	ok("and remembered", p.open(path) == "ok" and p.mine().get("hush") == ["note-cccc"])
	AlbumPage.frame = 2
	m.book.draw_all()
	await press("Down")
	await took("down")
	solo.slot = 0
	await says({"mine": [theirs, pair, solo], "wall": [], "notes": ns.slice(1)})
	await secs(.3)
	ok("down, with its note; the others stay: %d" % A.hung.size(), A.hung.size() == 2 and A.notes_now().size() == 2)
	# ---- no longer in it
	AlbumPage.pick = two
	m.book.turn("album")
	await press("Gone")
	ok("asked twice, for it is for good", calls.is_empty() and "되돌릴 수 없어요" in texts())
	await fits("for good?")
	await press("Gone")
	await took("gone")
	A.shoot.ready_[two] = ImageTexture.new()
	await says({"mine": [theirs, solo]})
	ok("and it is nowhere here either", not A.shoot.ready_.has(two))
	# ---- a note of one's own
	m.book.turn("frames")
	await press("Write")
	for k in ["day", "together", "thanks"]:
		await press("Kind_" + k)
		await fits("a note, " + k)
	await press("Line1")
	await press("Pin")
	q = await took("note")
	ok("the line that was chosen", q.words == AlbumPage.LINES.thanks[1] and q.kind == "thanks" and q.photo == "" and m.book.mode == "frames")
	await press("Edit_note-bbbb")
	ok("with what stood there", (m.book.stage.find_child("Field", true, false) as LineEdit).text == ns[1].words)
	await press("Pin")
	q = await took("note", 409, "a little later")
	ok("the same one; refused, and still there", q.id == "note-bbbb" and m.book.mode == "pin" and AlbumPage.words == ns[1].words)
	# ---- asked to come along
	m.book.close()
	await secs(.3)
	await says({"sit": {"id": "their-sitting", "host": "dowon", "rev": 1, "in": false, "wait": A._now() + 30000., "snap": 0, "seats": [seat("dowon")]}})
	await secs(.3)
	ok("only the wall says so", not m.book.visible and not m.talking and m.shop.offer()[1] == "사진 찍자는 말에 답하기")
	m.shop.doing("photos")
	await secs(1.6)
	await press("Answer")
	await fits("asked")
	await press("In")
	await took("in")
	for n in [3, 6, 9]:
		await says({"sit": {"id": "their-sitting", "host": "dowon", "rev": n, "in": true, "wait": 0, "snap": 0, "seats": (["dowon", "minjae"] + m.FRIENDS.filter(func(w): return not w in ["dowon", "minjae"])).slice(0, n).map(func(w): return seat(w))}})
		await fits("%d of them" % n)
		ok("the host's to press", b("Snap") == null and b("Ready") != null)
	await press("Ready")
	q = await took("ready")
	ok("ready for just this", q.rev == 9 and q.on == true)
	# ---- walking out of the hall
	m.book.close()
	m.go(Vector2(0, 8))
	await secs(4.)
	ok("out of the hall is out of the picture: %s" % [calls.map(func(x): return x[2])], calls.size() >= 1 and JSON.parse_string(calls[0][2]).k == "out")
	calls.clear()
	A.busy = false
	# ---- things this game does not know
	await says({"sit": {"id": "x", "host": "nobody", "seats": [3]}, "mine": [{"id": 5}, {"id": "odd-one-here", "who": "dowon", "at": 1, "v": 7, "with": ["dowon", "minjae"], "slots": [{"who": "stranger", "pose": "still", "face": "glad"}], "kept": true, "slot": 0, "frame": "gold"}], "wall": [{"id": "w", "slot": 9}, 4], "notes": [{"id": "n", "who": "dowon", "kind": "other", "words": "x"}]})
	ok("left alone", A.sit.is_empty() and A.mine.size() == 1 and A.wall.is_empty() and A.notes.is_empty())
	AlbumPage.pick = "odd-one-here"
	m.open_book("album")
	await fits("an unknown one")
	m.book.close()
	await says({}, true)
	ok("back on an older island it is as it was", not A.up() and A.mine.is_empty())
	# ---- where they stand
	for n in range(1, 10):
		var l := Shoot.places(n)
		ok("%d places" % n, l.size() == n)
		for i in n:
			for j in i:
				ok("%d: nobody in another" % n, (l[i][0] as Vector3).distance_to(l[j][0]) > .95)
	A.shoot.clear()
	print("asked %d, problems %d" % [asked, bad])
	quit(1 if bad else 0)
class Net_ extends Net:
	var calls: Array
	func ask(path: String, method: int, body: String, then: Callable) -> void:
		if path == "/photo":
			calls.append([path, method, body, then])
