class_name AlbumPage extends RefCounted
## The pages of the pictures (album.gd): the wall with its five frames and the notes, the pictures you are in, standing before the camera, and a note to write.
const MODES := ["frames", "album", "camera", "pin", "snaps"]
const FACE := {plain = "그대로", glad = "활짝", wink = "윙크", oh = "오!"}
const POSE := {still = "가만히", wave = "손 흔들기"}
const EDGE := {paper = "마른 종이", oak = "느티나무"}
const KIND := {day = "일상", together = "같이 할 일", thanks = "고마워", photo = "사진 밑 한마디"}
const LINES := {
	day = ["오늘 바람이 좋아서 한 바퀴 더 돌았어.", "산 위 물가에서 돌인 줄 알았던 게 움직였어.", "여기 앉으면 불 소리가 제일 잘 들려."],
	together = ["저녁에 수프 같이 끓일 사람?", "내일 벤치에서 노을 볼 사람?", "윷놀이 한 판, 자리 남아 있어."],
	thanks = ["어제 기다려 줘서 고마워.", "두고 간 봉투 잘 받았어. 고마워.", "말 걸어 줘서 좋았어."],
	photo = ["우린 분명 다 눈 뜨기로 했는데.", "이날 웃음이 안 멈췄어.", "다음엔 나도 끼워 줘."]}
static var frame := 0 # which one is looked at
static var pick := "" # which picture of mine
static var page := 0
static var whose := "" # which neighbour's, or everybody's
static var with_ := []
static var slot := 1
static var edge := "paper"
static var sure := "" # pressed once already: it goes for good
static var kind := "day"
static var words := ""
static var writing := "" # a note of mine that is being written over
static var beneath := "" # the picture a note is for

static func open(main: Node3D) -> void:
	var A: Album = main.album
	A.taken = ""
	frame = 0
	for i in 5:
		if A.hanging(i + 1):
			frame = i
			break
	sure = ""
	main.open_book("frames")
static func heard(b: Book) -> void:
	if b.visible and b.mode in MODES and not (b.mode == "pin" and b.main.hud.field and b.main.hud.field.has_focus()):
		b.draw_all()
## Once every picture: the seconds, and everybody as they stand.
static func step(b: Book) -> void:
	var A: Album = b.main.album
	if not b.visible or b.mode != "camera" or not A.sit or not A.sit.in:
		return
	var n := b.stage.find_child("Count", true, false) as Label
	if n:
		var s := A.count()
		n.text = str(clampi(ceili(s), 1, 3)) if s > 0. else "찰칵" if s > -1.5 and float(A.sit.get("snap", 0)) > 0. else ""
	n = b.stage.find_child("Wait", true, false) as Label
	if n:
		n.text = "대답을 기다려요 · %d초" % ceili(A.waits()) if A.waits() > 0. else ""
		if n.text == "" and n.get_meta("was", false):
			b.draw_all.call_deferred()
		n.set_meta("was", n.text != "")

static func _names(main: Node3D, l: Array) -> String:
	if l.size() == main.FRIENDS.size():
		return "아홉 친구 모두"
	return ", ".join(l.map(func(w): return main.NAMES.get(w, "친구")))
static func _day(at) -> String:
	var d := Kst.clock(float(at) / 1000.)
	return "%d년 %d월 %d일" % [d.year, d.month, d.day]
static func _sheet(b: Book) -> Panel:
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close).name = "Close"
	return p
## A picture in its frame; or what is to be seen of it.
static func _photo(b: Book, p: Control, q: Dictionary, r: Rect2, c := "paper", empty := "") -> void:
	var A: Album = b.main.album
	FolkPages.plate(b, p, r, Album.EDGE.get(c, Album.EDGE.paper) if q else Book.CELL, 10)
	var inner := r.grow(-maxf(5., r.size.x * .022))
	var h := inner.size.x * 9. / 16.
	inner = Rect2(inner.position.x, inner.position.y + (inner.size.y - h) / 2., inner.size.x, h)
	var t: Texture2D = A.picture(q) if q else null
	if t:
		var i := b._pic(p, "", inner)
		i.texture = t
	else:
		var s := empty if q.is_empty() else "" if r.size.x < 200. else "덮어 둔 사진이에요" if not q.has("slots") else "새 판에서 이 사진을 볼 수 있어요" if not q.slots or int(q.get("v", 0)) != Shoot.SCENE else "인화하는 중이에요"
		if s:
			b._words(p, s, Rect2(r.position.x, r.get_center().y - 18, r.size.x, 36), 22, Book.SOFT, true)
static func _say(b: Book, p: Control, s: String, r: Rect2, px := 21, c := Book.SOFT) -> void:
	b._words(p, s, r, px, c, true)

static func draw(b: Book) -> void:
	match b.mode:
		"frames": _wall(b)
		"album": _mine(b)
		"camera": _camera(b)
		"pin": _pin(b)
		"snaps": _snaps(b)

# ---- the wall
static func _wall(b: Book) -> void:
	var main: Node3D = b.main
	var A: Album = main.album
	var p := _sheet(b)
	FolkPages.fold(p)
	b._words(p, "회관 벽", Rect2(48, 34, 380, 60), 46, Book.INK, false, true)
	var q := A.hanging(frame + 1)
	_photo(b, p, q, Rect2(48, 108, 572, 340), q.get("frame", "paper"), "")
	if q:
		_say(b, p, "%s · %s" % [_names(main, q.slots.map(func(x): return x.who)), _day(q.at)] if q.slots else _day(q.at), Rect2(48, 454, 572, 30), 20)
		if q.slots.size() == 9:
			_say(b, p, "오늘은 오선 아래에 아홉이 다 섰네.", Rect2(48, 484, 572, 30), 20, Book.PERS)
	else:
		_say(b, p, "가운데 큰 액자가 비어 있어요" if frame == 0 else "작은 그림이 걸려 있어요", Rect2(48, 222, 572, 44), 30, Book.INK)
		_say(b, p, "한 사람부터 담을 수 있대요.\n아홉이 서면 화롯불까지 쏙 들어오고요." if frame == 0 else "바다와 달과 들판이에요. 사진이 오면 자리를 내줄 거예요.", Rect2(98, 276, 472, 64))
	for i in 5:
		var h := A.hanging(i + 1)
		var c := b._cell(p, Rect2(48 + i * 116, 520, 108, 76), i == frame, func(): frame = i; sure = ""; b.draw_all())
		c.name = "Frame%d" % (i + 1)
		if h:
			_photo(b, c, h, Rect2(6, 6, 96, 64), h.get("frame", "paper"))
		else:
			b._words(c, "큰 액자" if i == 0 else "빈자리", Rect2(0, 26, 108, 26), 16, Book.SOFT, true)
	if q and A.mine.any(func(x): return x.id == q.id):
		b._press(p, "벽에서 내리기", Rect2(48, 612, 180, 48), func(): A.ask("down", q.id), false, A.up() and not A.busy).name = "Down"
		b._words(p, "이 사진과 밑에 붙은 쪽지만 내려가요.", Rect2(244, 622, 376, 30), 18, Book.SOFT)
	if q:
		b._press(p, "밑에 한마디", Rect2(478, 676, 142, 52), func(): _write(b, "photo", q.id), false, A.up()).name = "Beneath"
	if A.sit and not A.sit.in and A.waits() > 0.:
		b._press(p, "%s 사진 찍기에 답하기" % Talk.with(main.NAMES[A.sit.host]), Rect2(48, 676, 400, 52), func(): b.turn("camera"), true).name = "Answer"
	else:
		b._press(p, "사진 찍기", Rect2(48, 676, 180, 52), func(): with_ = []; b.turn("camera"), true, A.up()).name = "Camera"
		b._press(p, "내 사진첩 · 답할 것 %d" % A.asks().size() if A.asks() else "내 사진첩", Rect2(240, 676, 226, 52), func(): pick = A.asks()[0].id if A.asks() else A.mine[0].id if A.mine else ""; b.turn("album"), A.asks().size() > 0).name = "Mine"
	# ---- the notes
	b._words(p, "쪽지", Rect2(700, 34, 300, 60), 46, Book.INK, false, true)
	var l := A.notes_now()
	if l.is_empty():
		_say(b, p, "아직 붙은 쪽지가 없어요", Rect2(700, 300, 600, 44), 30, Book.INK)
		_say(b, p, "한 줄 남겨 두면 이레 동안 여기 있어요. 늦게 온 친구도 읽어요.", Rect2(740, 350, 520, 60))
	b.scroll = ScrollContainer.new()
	b.scroll.position = Vector2(696, 108)
	b.scroll.size = Vector2(612, 550)
	b.scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(b.scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	b.scroll.add_child(v)
	for n in l:
		var c := Panel.new()
		c.custom_minimum_size = Vector2(590, 124)
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.add_theme_stylebox_override("panel", b._style(Album.NOTE[n.kind].lightened(.45), 14, Album.NOTE[n.kind].darkened(.12), 2))
		v.add_child(c)
		b._words(c, main.NAMES[n.who], Rect2(20, 10, 90, 28), 20, FolkPages.CORAL)
		b._words(c, (_which(int(A.wall.filter(func(x): return x.id == n.photo)[0].slot)) + " 밑" if A.wall.any(func(x): return x.id == n.photo) else KIND[n.kind]) + " · " + _left(A, n), Rect2(112, 11, 240, 26), 17, Book.SOFT)
		b._words(c, n.words, Rect2(20, 42, 550, 76), 20)
		if n.who == main.me.who:
			b._press(c, "고치기", Rect2(372, 6, 96, 36), func(): _write(b, n.kind, n.photo, n.id, n.words), false, A.up()).name = "Edit_" + n.id
			b._press(c, "떼기", Rect2(476, 6, 96, 36), func(): A.ask("unnote", n.id), false, A.up() and not A.busy).name = "Off_" + n.id
		else:
			b._press(c, "내겐 숨기기", Rect2(440, 6, 132, 36), func(): A.hush(n.id)).name = "Hush_" + n.id
		for x in c.get_children():
			if x is Button:
				x.add_theme_font_size_override("font_size", 17)
	b._scroll_to(b.scroll, b.at)
	b._press(p, "쪽지 쓰기", Rect2(912, 676, 190, 52), func(): _write(b, "day", ""), true, A.up()).name = "Write"
static func _left(A: Album, n: Dictionary) -> String:
	var h := (float(n.until) - A._now()) / 3600000.
	return "%d일 더 있어요" % ceili(h / 24.) if h > 24. else "%d시간 더 있어요" % maxi(1, ceili(h))

# ---- mine
static func _mine(b: Book) -> void:
	var main: Node3D = b.main
	var A: Album = main.album
	var p := _sheet(b)
	FolkPages.fold(p)
	b._words(p, "내 사진첩", Rect2(48, 34, 380, 60), 46, Book.INK, false, true)
	b._press(p, "회관 벽", Rect2(470, 42, 150, 48), func(): b.turn("frames")).name = "Wall"
	if main.snap.mine():
		b._press(p, "내가 찍은 사진", Rect2(276, 42, 184, 48), func(): whose = ""; pick = ""; b.turn("snaps")).name = "Snaps"
	var q := {}
	for x in A.mine:
		if x.id == pick:
			q = x
	if q.is_empty() and A.mine:
		q = A.mine[0]
		pick = q.id
	if A.mine.is_empty():
		_say(b, p, "아직 한 장도 없어요", Rect2(48, 300, 572, 44), 32, Book.INK)
		_say(b, p, "회관 무대 앞에 서면 혼자서도 한 장 남길 수 있어요.", Rect2(48, 352, 572, 32))
		b._press(p, "사진 찍기", Rect2(234, 404, 200, 56), func(): with_ = []; b.turn("camera"), true, A.up()).name = "Camera"
		return
	var pages := ceili(A.mine.size() / 8.)
	page = clampi(page, 0, pages - 1)
	for i in mini(8, A.mine.size() - page * 8):
		var x: Dictionary = A.mine[page * 8 + i]
		var c := b._cell(p, Rect2(48 + (i % 2) * 292, 108 + (i / 2) * 140, 280, 130), x.id == q.id, func(): pick = x.id; sure = ""; b.draw_all())
		c.name = "Shot_" + x.id
		_photo(b, c, x, Rect2(8, 8, 184, 114), x.get("frame", "paper"))
		b._words(c, _day(x.at).get_slice("년 ", 1), Rect2(200, 14, 76, 24), 16, Book.SOFT)
		b._words(c, "혼자" if x.get("with", []).size() < 2 else "%d명" % x["with"].size(), Rect2(200, 40, 76, 24), 17)
		var s := "답할 차례" if x in A.asks() else "걸려 있어요" if int(x.slot) else "묻는 중" if A._open(x) else ""
		b._words(c, s, Rect2(196, 92, 82, 24), 15, Book.PERS if s == "답할 차례" else Book.BLUE)
	if pages > 1:
		b._press(p, "‹", Rect2(240, 682, 56, 46), func(): page -= 1; b.draw_all(), false, page > 0).name = "Before"
		b._words(p, "%d / %d" % [page + 1, pages], Rect2(300, 690, 70, 30), 20, Book.SOFT, true)
		b._press(p, "›", Rect2(374, 682, 56, 46), func(): page += 1; b.draw_all(), false, page < pages - 1).name = "After"
	# ---- the one that is looked at
	_photo(b, p, q, Rect2(700, 92, 600, 352), q.get("frame", "paper"))
	_say(b, p, "%s · %s" % [_names(main, q.get("with", [])), _day(q.at)], Rect2(700, 450, 600, 28), 19)
	var able: bool = A.up() and not A.busy
	var solo: bool = q.get("with", []).size() < 2
	if not q.get("kept", true) or not q.has("slots"):
		_say(b, p, "섬을 되돌린 뒤라 잠시 덮어 뒀어요. 함께 찍은 친구가 모두 펼치면 다시 보여요.", Rect2(740, 500, 520, 60), 20, Book.INK)
		if not q.get("kept", true):
			b._press(p, "나는 펼칠래요", Rect2(900, 570, 200, 54), func(): A.ask("keep", q.id), true, able).name = "Keep"
	elif int(q.slot):
		_say(b, p, "회관 %s에 걸려 있어요. 섬 친구 모두가 봐요." % _which(int(q.slot)), Rect2(700, 506, 600, 30), 21, Book.INK)
		b._press(p, "벽에서 내리기", Rect2(900, 552, 200, 54), func(): A.ask("down", q.id), false, able).name = "Down"
	elif A._open(q) and not q.ask.yes:
		_say(b, p, "이 사진을 우리 섬 회관 %s에 걸어도 될까요?" % _which(int(q.ask.slot)), Rect2(700, 486, 600, 34), 24, Book.INK)
		_say(b, p, "모두 좋다고 해야 걸려요. 누구든 나중에 내릴 수 있어요.", Rect2(720, 522, 560, 30), 17)
		b._press(p, "걸어도 좋아", Rect2(712, 566, 180, 54), func(): A.ask("yes", q.id, {no = q.ask.no}), true, able).name = "Yes"
		b._press(p, "우리끼리만", Rect2(908, 566, 180, 54), func(): A.ask("us", q.id, {no = q.ask.no}), false, able).name = "Us"
		b._press(p, "나중에", Rect2(1104, 566, 180, 54), func(): b.turn("frames")).name = "Later"
	elif A._open(q) and not q.ask.all:
		_say(b, p, "친구들 대답을 기다리고 있어요. 모두 좋다고 하면 %s에 걸려요." % _which(int(q.ask.slot)), Rect2(700, 506, 600, 30), 20, Book.INK)
		if q.ask.by == main.me.who:
			b._press(p, "그만 물어보기", Rect2(900, 552, 200, 54), func(): A.ask("unask", q.id), false, able).name = "Unask"
	elif q.has("shut") and float(q.shut) > A._now():
		_say(b, p, "이 사진은 우리끼리 보기로 했어요.", Rect2(700, 506, 600, 34), 23, Book.INK)
	elif A._open(q) and q.ask.by != main.me.who:
		_say(b, p, "모두 좋다고 했는데 그 자리가 찼어요. %s 다른 자리를 고르면 걸려요." % Talk.subject(main.NAMES[q.ask.by]), Rect2(700, 506, 600, 30), 19, Book.INK)
	else:
		if solo and slot == 1 or A.hanging(slot):
			for i in [2, 3, 4, 5] if solo else [1, 2, 3, 4, 5]:
				if not A.hanging(i):
					slot = i
					break
		for i in 5:
			var n := i + 1
			b._press(p, "큰 액자" if i == 0 else "작은 %d" % i, Rect2(700 + i * 121, 488, 114, 44), func(): slot = n; b.draw_all(), slot == n, not A.hanging(n) and not (solo and n == 1)).name = "Slot%d" % n
		var j := 0
		for e in EDGE:
			b._press(p, EDGE[e], Rect2(700 + j * 150, 544, 142, 44), func(): edge = e; b.draw_all(), edge == e).name = "Edge_" + e
			j += 1
		b._press(p, "회관에 걸기" if solo or A._open(q) else "회관에 걸자고 하기", Rect2(1040, 541, 260, 50), func(): A.ask("hang", q.id, {slot = slot, frame = edge}), true, able and not A.hanging(slot)).name = "Hang"
		_say(b, p, "섬 친구 모두가 봐요. 언제든 내릴 수 있어요." if solo else "모두 좋다고 해야 걸려요. 하루 안에 대답이 없으면 없던 일로 해요.", Rect2(700, 600, 600, 28), 17)
	var again: bool = sure == q.id
	b._press(p, "정말 뺄래요" if again else "이 사진 빼기", Rect2(1100, 682, 200, 46), func():
		if again:
			sure = ""
			A.ask("gone", q.id)
		else:
			sure = q.id
			b.draw_all(), false, able).name = "Gone"
	if again:
		b._words(p, "내가 나온 사진이라 없앨 수 있어요. 벽과 친구 사진첩에서도 사라지고 되돌릴 수 없어요." if not solo else "벽에서도 사라지고 되돌릴 수 없어요.", Rect2(700, 676, 390, 56), 18, Book.PERS)
# ---- with the neighbours: mine alone, on this computer
static func _snaps(b: Book) -> void:
	var main: Node3D = b.main
	var N: Snap = main.snap
	var p := _sheet(b)
	FolkPages.fold(p)
	b._words(p, "내가 찍은 사진", Rect2(48, 34, 420, 60), 42, Book.INK, false, true)
	b._press(p, "이웃", Rect2(510, 42, 110, 48), func(): b.turn("folk")).name = "Folk"
	var l := N.of(whose) if whose else N.mine().duplicate()
	l.reverse()
	if l.is_empty():
		whose = ""
		_say(b, p, "아직 한 장도 없어요", Rect2(48, 300, 572, 44), 32, Book.INK)
		_say(b, p, "P를 누르면 어디서나 찍어요. 편해진 이웃에게 말을 걸면 같이 찍어요." if main.frames.mine().cam else Frames.SELLER + ".", Rect2(48, 352, 572, 32))
		return
	var q: Dictionary = l[0]
	for x in l:
		if x.id == pick:
			q = x
	pick = q.id
	var pages := ceili(l.size() / 8.)
	page = clampi(page, 0, pages - 1)
	for i in mini(8, l.size() - page * 8):
		var x: Dictionary = l[page * 8 + i]
		var c := b._cell(p, Rect2(48 + (i % 2) * 292, 108 + (i / 2) * 140, 280, 130), x.id == q.id, func(): pick = x.id; sure = ""; b.draw_all())
		c.name = "Shot_" + x.id
		_print(b, c, x, Rect2(8, 8, 171, 114), true)
		var d := Kst.date(x.d)
		b._words(c, "%d월 %d일" % [d.month, d.day], Rect2(188, 14, 88, 24), 16, Book.SOFT)
		b._words(c, title(main, x), Rect2(188, 40, 88, 26), 18)
	if pages > 1:
		b._press(p, "‹", Rect2(240, 682, 56, 46), func(): page -= 1; b.draw_all(), false, page > 0).name = "Before"
		b._words(p, "%d / %d" % [page + 1, pages], Rect2(300, 690, 70, 30), 20, Book.SOFT, true)
		b._press(p, "›", Rect2(374, 682, 56, 46), func(): page += 1; b.draw_all(), false, page < pages - 1).name = "After"
	if whose:
		b._press(p, "모두 보기", Rect2(48, 682, 150, 46), func(): whose = ""; b.draw_all()).name = "All"
	_print(b, p, q, Rect2(700, 96, 600, 404), true)
	if main.stamps.gift(40) and sure != q.id:
		b._press(p, "노을빛 벗기기" if main.stamps.glows(q.id) else "노을빛 두르기", Rect2(880, 682, 200, 46), func(): main.stamps.glow(q.id); b.draw_all()).name = "Glow"
	var d := Kst.date(q.d)
	_say(b, p, "%s · %d년 %d월 %d일%s" % [Talk.with(main.bond.name_of(q.w)) if q.w else title(main, q), d.year, d.month, d.day, " · " + q.l if q.l else ""], Rect2(700, 512, 600, 34), 23, Book.INK)
	_say(b, p, Snap.words(q.w).after if q.w else "", Rect2(720, 552, 560, 34), 20, Book.PERS)
	_say(b, p, "나만 보는 사진이에요. 이 컴퓨터에 들어 있어요." if FileAccess.file_exists(N.file(q)) else "찍은 컴퓨터에서만 그대로 볼 수 있어요." if q.get("o", false) else "찍은 사진은 다른 컴퓨터에 있어요. 그날 모습으로 다시 그렸어요.", Rect2(720, 600, 560, 30), 17)
	var again: bool = sure == q.id
	b._press(p, "정말 뺄래요" if again else "이 사진 빼기", Rect2(1100, 682, 200, 46), func():
		if again:
			sure = ""
			N.drop(q.id)
		else:
			sure = q.id
		b.draw_all()).name = "Gone"
	if again:
		b._words(p, "없애면 되돌릴 수 없어요.", Rect2(700, 692, 390, 30), 18, Book.SOFT)
static func title(main: Node3D, q: Dictionary) -> String:
	return "풍경" if q.get("o", false) else main.bond.name_of(q.w) if q.w else "나"
## warm: with the evening around it, where it has been given one; only in your own pages.
static func _print(b: Book, p: Control, q: Dictionary, r: Rect2, warm := false) -> void:
	FolkPages.plate(b, p, r, Album.EDGE.paper, 8)
	var t: Texture2D = b.main.snap.picture(q)
	if t:
		var i := b._pic(p, "", r.grow(-maxf(4., r.size.x * .015)))
		i.texture = t
		i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	elif r.size.x > 200.:
		_say(b, p, "인화하는 중이에요", Rect2(r.position.x, r.get_center().y - 18, r.size.x, 36), 22)
	if warm and b.main.stamps.glows(q.id):
		evening(p, r)
static func evening(p: Control, r: Rect2) -> void:
	var g := GiftPage.Glow.new()
	g.name = "Glow"
	g.position = r.position
	g.size = r.size
	p.add_child(g)
static func _which(n: int) -> String:
	return "큰 액자" if n == 1 else "작은 액자 %d" % (n - 1)

# ---- before the camera
static func _camera(b: Book) -> void:
	var main: Node3D = b.main
	var A: Album = main.album
	var p := _sheet(b)
	var able: bool = A.up() and not A.busy
	if A.taken: # just made
		for x in A.mine:
			if x.id == A.taken:
				b._words(p, "찍었어요", Rect2(48, 34, 380, 60), 46, Book.INK, false, true)
				_photo(b, p, x, Rect2(245, 104, 850, 490), "paper")
				_say(b, p, "함께 찍은 친구의 사진첩에만 있어요. 회관에 걸지는 다 같이 한 번 더 정해요." if x["with"].size() > 1 else "내 사진첩에만 있어요.", Rect2(100, 606, 1140, 30), 20)
				b._press(p, "회관에 걸기", Rect2(330, 654, 210, 60), func(): pick = x.id; A.taken = ""; b.turn("album"), true).name = "ToAlbum"
				b._press(p, "한 장 더", Rect2(560, 654, 210, 60), func(): with_ = x["with"].filter(func(w): return w in A.near()); A.taken = ""; b.draw_all()).name = "Again"
				b._press(p, "사진첩에 두기", Rect2(790, 654, 210, 60), func(): A.taken = ""; b.turn("frames")).name = "Done"
				return
		A.taken = ""
	if A.sit and not A.sit.in and A.waits() > 0.:
		b._words(p, "같이 찍을래요?", Rect2(100, 220, 1140, 70), 52, Book.INK, true, true)
		_say(b, p, "%s 무대 앞에서 한 장 찍재요. 찍은 사진은 같이 찍은 친구들의 사진첩에 남아요." % Talk.subject(main.NAMES[A.sit.host]), Rect2(100, 306, 1140, 34), 24)
		_say(b, p, "게임 밖에서 찍어 둔 화면까지 거둘 수는 없어요.", Rect2(100, 346, 1140, 30), 18)
		b._press(p, "나중에", Rect2(440, 420, 220, 64), func(): A.ask("no", A.sit.id, {}, func(_w): b.turn("frames")), false, able).name = "No"
		b._press(p, "같이 찍기", Rect2(680, 420, 220, 64), func(): A.ask("in", A.sit.id), true, able).name = "In"
		return
	if not A.sit or not A.sit.in: # nobody asks, or it has run out
		_who(b, p)
		return
	# ---- everybody stands there
	var me := A.me()
	var host: bool = A.sit.host == main.me.who
	var l: Array = A.sit.seats
	b._words(p, "무대 앞에서", Rect2(48, 30, 420, 60), 42, Book.INK, false, true)
	b._words(p, "방에 있는 나는 그대로 있어요. 사진 속 자리만 여기서 맞춰요.", Rect2(470, 50, 760, 30), 19, Book.SOFT)
	var r := Rect2(48, 100, 832, 468)
	FolkPages.plate(b, p, r.grow(7), Album.EDGE.paper, 12)
	var i := b._pic(p, "", r)
	i.texture = A.shoot.get_texture()
	i.stretch_mode = TextureRect.STRETCH_SCALE
	A.shoot.look(l)
	var n := b._words(p, "", Rect2(60, 96, 150, 130), 100, Color.WHITE, true, true)
	n.name = "Count"
	n.add_theme_color_override("font_outline_color", Color(.25, .18, .1, .7))
	n.add_theme_constant_override("outline_size", 18)
	n = b._words(p, "", Rect2(48, 584, 832, 28), 19, Book.BLUE, true)
	n.name = "Wait"
	var x := 48.
	var w := minf(160., (832. - (l.size() - 1) * 8.) / maxi(1, l.size()))
	for q in l:
		var c := FolkPages.plate(b, p, Rect2(x, 618, w, 60), Book.CELL, 14)
		b._words(c, main.NAMES[q.who], Rect2(0, 6, w, 26), 19, Book.INK, true)
		b._words(c, "준비됐어요" if q.ready else "고르는 중", Rect2(0, 33, w, 22), 14, Book.BLUE if q.ready else Book.SOFT, true)
		x += w + 8.
	b._words(p, "얼굴", Rect2(916, 98, 200, 36), 26, Book.INK, false, true)
	var k := 0
	for f in FACE:
		b._press(p, FACE[f], Rect2(916 + (k % 2) * 194, 140 + (k / 2) * 66, 184, 56), func(): A.ask("look", A.sit.id, {pose = me.get("pose", "still"), face = f}), me.get("face") == f, able and A.count() < 0.).name = "Face_" + f
		k += 1
	b._words(p, "몸짓", Rect2(916, 284, 200, 36), 26, Book.INK, false, true)
	var low := l.size() > 3 and l.find(me) >= 0 and Shoot.sits(l.size(), l.find(me))
	if low:
		b._words(p, "앞줄에 앉아요", Rect2(916, 332, 380, 34), 21, Book.SOFT)
	else:
		k = 0
		for f in POSE:
			b._press(p, POSE[f], Rect2(916 + k * 194, 326, 184, 56), func(): A.ask("look", A.sit.id, {pose = f, face = me.get("face", "plain")}), me.get("pose") == f, able and A.count() < 0.).name = "Pose_" + f
			k += 1
	var others: bool = l.all(func(q): return q.ready or q.who == main.me.who)
	if A.count() > -1.5 and float(A.sit.snap) > 0.:
		b._press(p, "잠깐만요", Rect2(916, 440, 378, 64), func(): A.ask("ready", A.sit.id, {on = false}), false, able).name = "Hold"
	elif host:
		b._press(p, "찍기", Rect2(916, 440, 378, 64), func(): A.ask("snap", A.sit.id, {rev = A.sit.rev, wear = A.worn()}), true, able and others).name = "Snap"
		if A.waits() > 0.:
			b._press(p, "온 친구끼리 찍을래요", Rect2(916, 514, 378, 50), func(): A.ask("wait", A.sit.id), false, able).name = "Enough"
		elif not others:
			_say(b, p, "모두 준비되면 찍을 수 있어요", Rect2(916, 520, 378, 30), 19)
	elif me.get("ready"):
		b._press(p, "다시 고를래요", Rect2(916, 440, 378, 64), func(): A.ask("ready", A.sit.id, {on = false}), false, able).name = "Hold"
		_say(b, p, "%s 찍기를 누르면 셋을 세요" % Talk.subject(main.NAMES[A.sit.host]), Rect2(916, 520, 378, 30), 19)
	else:
		b._press(p, "준비됐어요", Rect2(916, 440, 378, 64), func(): A.ask("ready", A.sit.id, {on = true, rev = A.sit.rev, wear = A.worn()}), true, able).name = "Ready"
	b._press(p, "그만두기", Rect2(1010, 626, 190, 50), func(): A.ask("out", A.sit.id, {}, func(_w): b.turn("frames")), false, not A.busy).name = "Out"
static func _who(b: Book, p: Control) -> void:
	var main: Node3D = b.main
	var A: Album = main.album
	var l := A.near()
	with_ = with_.filter(func(w): return w in l)
	b._words(p, "누구와 찍을까요", Rect2(100, 90, 1140, 64), 48, Book.INK, true, true)
	_say(b, p, "지금 회관에 함께 있는 친구를 골라요. 혼자 찍어도 돼요." if l else "지금 회관에는 나 혼자예요. 혼자서도 한 장 찍을 수 있어요.", Rect2(100, 164, 1140, 32), 22)
	var x := 670. - mini(4, l.size()) * 83.
	for i in l.size():
		var w: String = l[i]
		var c := b._cell(p, Rect2(x + (i % 4) * 166, 226 + (i / 4) * 142, 154, 130), w in with_, func():
			if w in with_:
				with_.erase(w)
			else:
				with_.append(w)
			b.draw_all())
		c.name = "With_" + w
		FolkPages.portrait(c, w, Rect2(32, 8, 90, 84))
		b._words(c, main.NAMES[w], Rect2(0, 96, 154, 28), 20, Book.INK, true)
	var able: bool = A.up() and not A.busy
	b._press(p, "%d명에게 물어보기" % with_.size() if with_ else "혼자 찍기", Rect2(530, 526, 280, 64), func(): A.call_(with_), true, able).name = "Call"
	_say(b, p, "찍은 사진은 함께 찍은 친구의 사진첩에만 남아요. 회관에 거는 건 다 같이 한 번 더 정해요.", Rect2(100, 610, 1140, 30), 19)
	b._press(p, "회관 벽", Rect2(595, 664, 150, 48), func(): b.turn("frames")).name = "Wall"

# ---- a note
static func _write(b: Book, k: String, photo := "", id := "", s := "") -> void:
	kind = k
	beneath = photo
	writing = id
	words = s
	b.turn("pin")
static func _pin(b: Book) -> void:
	var main: Node3D = b.main
	var A: Album = main.album
	var p := _sheet(b)
	b._words(p, "쪽지 고쳐 쓰기" if writing else "쪽지 쓰기", Rect2(100, 50, 1140, 64), 48, Book.INK, true, true)
	if kind != "photo" and not writing:
		var i := 0
		for k in ["day", "together", "thanks"]:
			b._press(p, KIND[k], Rect2(409 + i * 176, 134, 166, 50), func(): kind = k; b.draw_all(), k == kind).name = "Kind_" + k
			i += 1
	else:
		_say(b, p, KIND[kind], Rect2(100, 140, 1140, 34), 23)
	FolkPages.plate(b, p, Rect2(300, 210, 740, 130), Album.NOTE[kind].lightened(.4), 16)
	var f := LineEdit.new()
	f.name = "Field"
	f.max_length = 60
	f.text = words
	f.placeholder_text = "한 줄 적어요"
	f.position = Vector2(324, 240)
	f.size = Vector2(692, 66)
	f.context_menu_enabled = false
	f.add_theme_font_override("font", main.hud.ui)
	f.add_theme_font_size_override("font_size", 23)
	f.add_theme_color_override("font_color", Book.INK)
	f.add_theme_color_override("caret_color", Book.BLUE)
	f.add_theme_color_override("font_placeholder_color", Color("#9a8d7a"))
	for k in ["normal", "focus"]:
		var st := b._style(Color("#fffdf6"), 14, Book.BLUE if k == "focus" else Color("#d9c9a3"), 2)
		st.content_margin_left = 20
		st.content_margin_right = 20
		f.add_theme_stylebox_override(k, st)
	var left := b._words(p, "%d / 60" % words.length(), Rect2(900, 310, 116, 26), 16, Book.SOFT)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	f.text_changed.connect(func(v): words = v; left.text = "%d / 60" % v.length())
	f.text_submitted.connect(func(_v): f.release_focus())
	f.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			f.accept_event()
			f.release_focus())
	p.add_child(f)
	main.hud.field = f
	for i in 3:
		var s: String = LINES[kind][i]
		b._press(p, s, Rect2(360, 366 + i * 58, 620, 50), func(): words = s; b.draw_all()).name = "Line%d" % i
	_say(b, p, {day = "이레 동안 벽에 있어요.", together = "하루 동안 벽에 있어요. 적기만 하는 거라 약속이 잡히지는 않아요.", thanks = "이레 동안 벽에 있어요.", photo = "이 사진이 걸려 있는 동안만 밑에 있어요."}[kind] + " 섬 친구 모두가 읽어요.", Rect2(100, 556, 1140, 30), 19)
	b._press(p, "그만두기", Rect2(470, 606, 190, 62), func(): b.turn("frames")).name = "Back"
	b._press(p, "고쳐 붙이기" if writing else "벽에 붙이기", Rect2(680, 606, 190, 62), func():
		if words.strip_edges() == "":
			main.toast("한 글자라도 적어 줘요")
			return
		A.ask("note", writing if writing else Parcel.tag("note"), {kind = kind, photo = beneath, words = words.strip_edges()}, func(why):
			if why == "":
				words = ""
				if b.visible and b.mode == "pin":
					b.turn("frames")), true, A.up() and not A.busy).name = "Pin"
