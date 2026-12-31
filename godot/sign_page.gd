class_name SignPage extends RefCounted
## The book of a birthday: one for each friend, though two have the same day. It lies by the cake, and for a week after it can be opened from the calendar.
## One line is chosen of six, once. What stands in it the server keeps (shared.gd); your own book goes into your own page, and stays there.
const LINES := ["생일 축하해. 오늘은 네 이름이 제일 먼저 불리는 날이야.", "케이크 한 조각 몰래 더 먹어도 모른 척할게.", "태어나 줘서 고마워. 올해도 같이 놀자.", "좋은 일이 네 집 문을 자꾸 두드리길.", "소원은 비밀로 해. 이루어지면 그때 말해 줘.", "늦게 왔어도 축하는 조금도 안 늦었어."]
static func line(v: String) -> String:
	return LINES[int(v)] if v.is_valid_int() and int(v) >= 0 and int(v) < LINES.size() else ""
static func id(w: String, year: int) -> String:
	return "born-%d-%s" % [year, w]
## Who has written what: by the server as long as the book lies open, by your own page after that. {} if there is nothing to be seen.
static func has(main: Node3D, i: String) -> Dictionary:
	if main.shared.books.has(i):
		return main.shared.books[i]
	var o := {}
	var mine: Dictionary = main.purse.mine().get("deeds", {}).get(i, {})
	if mine.get("v") == "book":
		for q in mine.with:
			o[q.get_slice(":", 0)] = q.get_slice(":", 1)
	return o
static func open(main: Node3D, w: String, year: int, back := "") -> void:
	main.book.whose = [w, year, back]
	if main.book.visible:
		main.book.turn("signs")
	else:
		main.open_book("signs")

static func draw(b: Book) -> void:
	var main: Node3D = b.main
	var w: String = b.whose[0]
	var i := id(w, b.whose[1])
	var l := has(main, i)
	var me: String = main.me.who
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	FolkPages.fold(p)
	b._words(p, "%s의 방명록" % main.NAMES[w], Rect2(60, 40, 560, 66), 48, Book.INK, false, true)
	var born: Array = Year.FRIENDS.get(w, [1, 1])
	b._words(p, "%d년 %d월 %d일" % [b.whose[1], born[0], born[1]], Rect2(62, 108, 400, 30), 20, Book.SOFT)
	var y := 158.
	for q in main.FRIENDS:
		if not l.has(q) or line(l[q]) == "":
			continue
		var c := FolkPages.plate(b, p, Rect2(48, y, 590, 62), Book.CELL.lightened(.25), 16)
		b._words(c, main.NAMES[q], Rect2(20, 17, 76, 30), 21, FolkPages.CORAL)
		b._words(c, line(l[q]), Rect2(96, 18, 484, 30), 18)
		y += 70.
	if l.is_empty():
		b._words(p, "아직 빈 쪽이에요", Rect2(48, 330, 590, 50), 34, Book.INK, true, true)
	if me == w:
		b._words(p, "친구들이 적어 준 말", Rect2(716, 176, 560, 50), 34, Book.INK, true, true)
		b._words(p, "이 방명록은 내 수첩의 생일 쪽에 남아요." if l else "일주일 동안 펼쳐 둘게요. 늦게 오는 친구도 적을 수 있게요.", Rect2(716, 236, 560, 34), 20, Book.SOFT, true)
	elif l.has(me):
		b._words(p, "내가 적은 말", Rect2(716, 176, 560, 50), 34, Book.INK, true, true)
		b._words(p, line(l[me]), Rect2(746, 240, 500, 80), 24, Book.BLUE, true)
	elif not main.shared.books.has(i) or not main.net.on():
		b._words(p, "지금은 적을 수 없어요", Rect2(716, 176, 560, 50), 34, Book.INK, true, true)
		b._words(p, "섬에 이어지면 다시 펼쳐 볼게요.", Rect2(716, 236, 560, 34), 20, Book.SOFT, true)
	else:
		b._words(p, "한 줄 골라 적기", Rect2(716, 44, 480, 56), 38, Book.INK, false, true)
		b._words(p, "한 번 적으면 그대로 남아요.", Rect2(718, 104, 480, 30), 19, Book.SOFT)
		for k in LINES.size():
			var c := b._press(p, LINES[k], Rect2(712, 158 + k * 84, 582, 68), func(): put(b, i, k))
			c.name = "Line%d" % k
	var back: String = b.whose[2]
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close if back == "" else func(): b.turn(back))
static func put(b: Book, i: String, k: int) -> void:
	var main: Node3D = b.main
	main.shared.ask(i, "sign", str(k), func(why):
		if why:
			main.toast("이 방명록은 이제 덮였어요" if why == "not today" else "섬에 닿지 않았어요. 잠시 뒤에 다시 해 봐요")
		if b.visible and b.mode == "signs":
			b.draw_all())
