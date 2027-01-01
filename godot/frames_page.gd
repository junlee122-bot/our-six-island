class_name FramesPage extends RefCounted
## Three leaves about pictures: what can be bought, what waits in the store room, and which picture goes into the frame before you.
static var pick := ""
static var page := 0
static var kind := ""

static func _say(b: Book, p: Control, t: String, r: Rect2, px := 21, c := Book.SOFT) -> void:
	b._words(p, t, r, px, c, true)
static func _card(b: Book, p: Control, k: String, r: Rect2, sel: bool, under: String, can: bool, go: Callable) -> void:
	var c := b._cell(p, r, sel, go)
	c.name = "Kind_" + k
	b._pic(c, "camera:" if k == "cam" else "frame:" + k, Rect2(12, 8, r.size.x - 24, r.size.y - 84))
	b._words(c, "접이식 사진기" if k == "cam" else Frames.KINDS[k].name, Rect2(4, r.size.y - 68, r.size.x - 8, 30), 20, Book.INK, true)
	b._words(c, under, Rect2(4, r.size.y - 38, r.size.x - 8, 28), 18, Book.BLUE if can else Book.SOFT, true)

## At the counter.
static func sell(b: Book) -> void:
	var main: Node3D = b.main
	var F: Frames = main.frames
	var m: Dictionary = main.purse.mine()
	var f := F.mine()
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	b._words(p, "사진기와 액자", Rect2(48, 34, 620, 60), 46, Book.INK, false, true)
	b._money(p, Rect2(1030, 52, 220, 40))
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	var l := ["cam"] + Frames.KINDS.keys()
	if not kind in l:
		kind = "cam"
	for i in l.size():
		var k: String = l[i]
		var cost: int = Frames.CAMERA if k == "cam" else Frames.KINDS[k].price
		_card(b, p, k, Rect2(48 + (i % 3) * 262, 128 + (i / 3) * 296, 248, 282), k == kind, "가지고 있어요" if k == "cam" and f.cam else "%s범" % Purse.num(cost), m.beom >= cost or k == "cam" and f.cam, func(): kind = k; b.draw_all())
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", b._style(Book.CELL, 30))
	disc.position = Vector2(866, 124)
	disc.size = Vector2(424, 320)
	p.add_child(disc)
	b._pic(p, "camera:" if kind == "cam" else "frame:" + kind, Rect2(906, 136, 344, 296))
	b._words(p, "접이식 사진기" if kind == "cam" else Frames.KINDS[kind].name, Rect2(866, 456, 424, 56), 40, Book.INK, true, true)
	var got := int(f.have.get(kind, 0))
	var out: int = f.hang.filter(func(q): return q[4] == kind).size()
	b._words(p, "어디서나 P를 누르면 찍을 수 있어요. 편해진 이웃과도요. 한 대면 충분해요." if kind == "cam" else ("벽에 %d개, 창고에 %d개" % [out, got] if out + got else "찍은 사진을 넣어 집 벽에 걸어요."), Rect2(880, 516, 396, 62), 20, Book.SOFT, true)
	var cost: int = Frames.CAMERA if kind == "cam" else Frames.KINDS[kind].price
	if kind == "cam" and f.cam:
		b._words(p, "가방에 들어 있어요", Rect2(866, 612, 424, 40), 24, Book.BLUE, true)
	else:
		b._press(p, "%s범에 사기" % Purse.num(cost), Rect2(938, 596, 280, 62), func():
			if F.buy(kind):
				b.done = true
				main.toast("사진기를 가방에 넣었어요. P를 눌러 찍어요" if kind == "cam" else Frames.KINDS[kind].name + ", 우리 집 창고로 보냈어요")
			b.draw_all(), true, m.beom >= cost and got < Homes.MOST).name = "Buy"
		if m.beom < cost:
			b._words(p, "%s범이 더 있으면 돼요" % Purse.num(cost - m.beom), Rect2(866, 668, 424, 30), 20, Book.SOFT, true)
## At home, among what waits in the store room.
static func store(b: Book, p: Control) -> void:
	var main: Node3D = b.main
	var f: Dictionary = main.frames.mine()
	var l: Array = Frames.KINDS.keys().filter(func(k): return f.have.has(k))
	var up: int = f.hang.size()
	if l.is_empty():
		b._words(p, "걸린 액자 %d개" % up if up else "아직 액자가 없어요", Rect2(48, 300, 1240, 60), 38, Book.INK, true, true)
		_say(b, p, "벽 앞에서 E를 누르거나 아래에서 고르면 사진을 바꿔요." if up else "등불 잡화점에서 사진기와 액자를 팔아요.", Rect2(48, 372, 1240, 40), 23)
	for i in l.size():
		_card(b, p, l[i], Rect2(48 + i * 250, 150, 236, 282), false, "창고에 %d개" % f.have[l[i]], true, func(): pass)
	for i in up: # those on the walls already, also one behind a cupboard
		var q: Dictionary = main.frames.of(main.me.who)[i][5]
		var c := b._cell(p, Rect2(48 + i * 51.8, 452, 48, 38), false, func(): main.frames.which = i; b.turn("frame"))
		c.name = "Hung_%d" % i
		if q:
			AlbumPage._print(b, c, q, Rect2(3, 3, 42, 32))
	_say(b, p, "집에 걸린 사진은 놀러 온 친구에게도 보여요.", Rect2(48, 520, 1240, 34), 21)
	if main.homes.mine():
		b._press(p, "벽에 걸러 가기", Rect2(530, 582, 280, 62), func():
			b.close()
			main.homes.deco = true
			main.toast("벽을 보고 서서 E를 눌러요. 다 되면 B"), true, not l.is_empty() or up > 0).name = "Walls"
	else:
		b._words(p, "내 집 안에서 걸 수 있어요", Rect2(48, 596, 1240, 34), 21, Book.BLUE, true)
## Before the wall: which picture.
static func choose(b: Book) -> void:
	var main: Node3D = b.main
	var F: Frames = main.frames
	var f := F.mine()
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	var now: Array = f.hang[F.which] if F.which >= 0 and F.which < f.hang.size() else []
	b._words(p, "사진 바꾸기" if now else "벽에 걸기", Rect2(48, 34, 620, 60), 46, Book.INK, false, true)
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	var l: Array = main.snap.mine().duplicate()
	l.reverse()
	if l.is_empty():
		b._words(p, "아직 찍은 사진이 없어요", Rect2(48, 300, 1240, 60), 38, Book.INK, true, true)
		_say(b, p, "사진기가 있으면 어디서나 P를 눌러 찍어요." if f.cam else "등불 잡화점에서 사진기를 팔아요.", Rect2(48, 372, 1240, 40), 23)
		if now:
			b._press(p, "벽에서 떼기", Rect2(560, 470, 220, 56), func(): F.take_down(F.which); b.close()).name = "Down"
		return
	if not l.any(func(x): return x.id == pick):
		pick = now[5] if now and l.any(func(x): return x.id == now[5]) else l[0].id
	var ks: Array = Frames.KINDS.keys().filter(func(k): return f.have.has(k))
	if not kind in ks and ks:
		kind = ks[0]
	var pages := ceili(l.size() / 9.)
	page = clampi(page, 0, pages - 1)
	for i in mini(9, l.size() - page * 9):
		var x: Dictionary = l[page * 9 + i]
		var c := b._cell(p, Rect2(48 + (i % 3) * 216, 116 + (i / 3) * 184, 204, 172), x.id == pick, func(): pick = x.id; b.draw_all())
		c.name = "Shot_" + x.id
		AlbumPage._print(b, c, x, Rect2(9, 9, 186, 124))
		b._words(c, AlbumPage.title(main, x), Rect2(6, 138, 192, 26), 17, Book.INK, true)
	if pages > 1:
		b._press(p, "‹", Rect2(240, 682, 56, 46), func(): page -= 1; b.draw_all(), false, page > 0).name = "Before"
		b._words(p, "%d / %d" % [page + 1, pages], Rect2(306, 690, 80, 30), 20, Book.SOFT, true)
		b._press(p, "›", Rect2(396, 682, 56, 46), func(): page += 1; b.draw_all(), false, page < pages - 1).name = "After"
	var q: Dictionary = l.filter(func(x): return x.id == pick)[0]
	var k: String = now[4] if now else kind
	var w := 560.
	FolkPages.plate(b, p, Rect2(728, 116, w, w / 1.5 - 4), Color(Frames.KINDS[k].c if k else "#a9784c"), 6)
	FolkPages.plate(b, p, Rect2(752, 138, w - 48, w / 1.5 - 48), Color("#f7f1e4"), 2)
	AlbumPage._print(b, p, q, Rect2(766, 148, w - 76, (w - 76) / 1.5))
	if now:
		b._press(p, "이 사진으로", Rect2(880, 560, 256, 62), func(): F.change(F.which, pick); b.close(), true).name = "Change"
		b._press(p, "벽에서 떼기", Rect2(880, 636, 256, 52), func(): F.take_down(F.which); b.close()).name = "Down"
		return
	for i in ks.size():
		b._press(p, "%s %d" % [Frames.KINDS[ks[i]].name.trim_suffix(" 액자"), f.have[ks[i]]], Rect2(728 + i * 114, 508, 106, 44), func(): kind = ks[i]; b.draw_all(), kind == ks[i]).name = "Kind_" + ks[i]
	var room: bool = k != "" and not F.place(k).is_empty() and f.hang.size() < Frames.MOST
	b._press(p, "여기에 걸기", Rect2(880, 574, 256, 62), func():
		if F.hang(k, pick):
			main.toast("걸었어요")
		b.close(), true, room).name = "Hang"
	_say(b, p, "놀러 온 친구에게도 보여요." if room else "집 벽에는 스물네 개까지 걸 수 있어요." if f.hang.size() >= Frames.MOST else "이 액자가 걸릴 자리가 좁아요. 조금 옆에서 걸어 봐요.", Rect2(728, 650, 560, 30), 19)
