class_name ParcelPage extends RefCounted
## Envelopes: on the left what came and what is on its way, on the right a new one. While something is laid out to be changed hands for hands, the bag is on the left and the table on the right.
static var k := "" # what goes into the new one
static var n := 1
static var to := ""
static func open(b: Book, kind := "", who := "") -> void:
	k = kind
	n = 1
	to = who if who else near(b.main)
	b.to("parcel")
static func near(main: Node3D) -> String: # the friend who stands closest by
	var best := 3.
	var w := ""
	for q in main.net.mates.values():
		if q.here and not q.off and q.p.distance_to(main.P.p) < best:
			best = q.p.distance_to(main.P.p)
			w = q.who
	return w
static func heard(b: Book) -> void:
	if b.visible and b.mode == "parcel":
		b.draw_all()
static func _pic(kind: String) -> String:
	return ("fish:" if Goods.is_fish(kind) else "good:") + kind
static func _row(b: Book, p: Control, q: Dictionary, y: float, who: String) -> Panel:
	var c := Panel.new()
	c.add_theme_stylebox_override("panel", b._style(Book.CELL, 16))
	c.position = Vector2(48, y)
	c.size = Vector2(572, 72)
	p.add_child(c)
	if not Goods.about(q.i[0]).is_empty():
		b._pic(c, _pic(q.i[0]), Rect2(8, 5, 62, 62))
	b._words(c, who, Rect2(80, 8, 220, 28), 20, Book.SOFT)
	b._words(c, Parcel.label(q.i), Rect2(80, 34, 230, 32), 23)
	return c

static func draw(b: Book) -> void:
	var main: Node3D = b.main
	var P: Parcel = main.parcel
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	var fold := ColorRect.new()
	fold.color = Color(.55, .43, .22, .16)
	fold.position = Vector2(668, 0)
	fold.size = Vector2(4, 760)
	fold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(fold)
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	if P.now.swap:
		_table(b, p)
		return
	b._words(p, "봉투", Rect2(48, 34, 380, 60), 46, Book.INK, false, true)
	var l := []
	for q in P.now["in"]:
		l.append(["in", q])
	for q in P.now.out:
		l.append(["out", q])
	var o := P.out()
	if o.get("t") == "gift":
		l.append(["way", {id = o.id, to = o.to, i = o.i}])
	for q in P.wait():
		l.append(["wait", {id = "", i = q}])
	var y := 112.
	if l.size() > 6: # the rest when these are done with
		b._words(p, "%d통 더 있어요" % (l.size() - 6), Rect2(300, 52, 320, 32), 20, Book.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for e in l.slice(0, 6):
		var q: Dictionary = e[1]
		var able: bool = P.up() and not P.busy
		if e[0] == "in":
			var c := _row(b, p, q, y, "%s 보냈어요" % Talk.subject(main.NAMES.get(q.who, "친구")))
			b._press(c, "받을게요", Rect2(322, 13, 118, 46), func(): P.take(q.id), true, able).name = "Take_" + q.id
			b._press(c, "마음만", Rect2(448, 13, 112, 46), func(): P.refuse(q.id), false, able).name = "Refuse_" + q.id
		elif e[0] == "out":
			var c := _row(b, p, q, y, ("%s 마음만 받았어요" % Talk.subject(main.NAMES.get(q.to, "친구"))) if q.get("back") else "%s에게 · 아직 안 열었어요" % main.NAMES.get(q.to, "친구"))
			b._press(c, "가방에 넣기" if q.get("back") else "도로 가져오기", Rect2(398, 13, 162, 46), func(): P.home(q.id), q.get("back") == true, able).name = "Home_" + q.id
		elif e[0] == "way":
			b._words(_row(b, p, q, y, "%s에게" % main.NAMES.get(q.to, "친구")), "맡기는 중", Rect2(398, 22, 162, 30), 20, Book.SOFT, true)
		else:
			b._words(_row(b, p, q, y, "내 것"), "자리가 나면 들어와요", Rect2(340, 22, 220, 30), 20, Book.SOFT, true)
		y += 84.
	if l.is_empty():
		b._words(p, "오가는 봉투가 없어요", Rect2(48, 250, 572, 44), 30, Book.INK, true, true)
		b._words(p, "맡긴 것은 친구가 열 때까지 그대로 있어요. 친구가 섬에 없어도, 내가 게임을 꺼도 없어지지 않아요.", Rect2(98, 304, 472, 70), 21, Book.SOFT, true)
	b._words(p, "Tab을 누르면 접어요", Rect2(48, 690, 400, 32), 19, Book.SOFT)
	_new(b, p)

static func _new(b: Book, p: Control) -> void:
	var main: Node3D = b.main
	var P: Parcel = main.parcel
	var have: int = main.play.have(k) if k else 0
	b._words(p, "누구에게", Rect2(700, 40, 300, 44), 30, Book.INK, false, true)
	var i := 0
	for w in main.FRIENDS:
		if w == main.me.who:
			continue
		var c := b._cell(p, Rect2(700 + (i % 4) * 138, 92 + (i / 4) * 62, 130, 54), to == w, func(): to = w; b.draw_all())
		c.name = "To_" + w
		b._words(c, main.NAMES[w], Rect2(0, 6, 130, 26), 21, Book.INK, true)
		b._words(c, "섬에 있어요" if P.here(w) else "지금은 없어요", Rect2(0, 31, 130, 18), 13, Book.BLUE if P.here(w) else Book.SOFT, true)
		i += 1
	if have == 0:
		k = ""
		b._words(p, "무엇을 건넬까요", Rect2(700, 300, 610, 50), 34, Book.INK, true, true)
		b._words(p, "가방에서 하나 고르고 ‘친구에게’를 눌러요.", Rect2(700, 352, 610, 32), 22, Book.SOFT, true)
		b._press(p, "가방 열기", Rect2(905, 400, 200, 56), func(): b.turn("bag")).name = "Bag"
	else:
		n = clampi(n, 1, mini(have, Purse.PILE))
		b._pic(p, _pic(k), Rect2(900, 232, 210, 190))
		b._words(p, Goods.about(k).name, Rect2(700, 424, 610, 52), 38, Book.INK, true, true)
		b._press(p, "−", Rect2(880, 486, 58, 50), func(): n -= 1; b.draw_all(), false, n > 1).name = "Less"
		b._words(p, str(n), Rect2(945, 492, 120, 40), 30, Book.INK, true)
		b._press(p, "+", Rect2(1072, 486, 58, 50), func(): n += 1; b.draw_all(), false, n < mini(have, Purse.PILE)).name = "More"
		b._words(p, "%s · %s · 내 가방에 %s" % [main.NAMES[to] + "에게" if to else "받을 친구를 골라요", Parcel.label([k, n]), "%d%s 남아요" % [have - n, "마리" if Goods.is_fish(k) else "개"] if have > n else "남지 않아요"], Rect2(700, 552, 610, 34), 22, Book.BLUE, true)
		b._press(p, "봉투에 넣어 맡기기", Rect2(870, 598, 270, 60), func():
			if P.send(to, k, n):
				if P.here(to) and main.net.mates[to].p.distance_to(main.P.p) < 3.:
					main.face(main.P, main.net.mates[to].p)
				b.draw_all(), true, to != "" and P.shut() == "").name = "Send"
	if to:
		b._press(p, "%s 맞바꾸기 펼치기" % Talk.with(main.NAMES[to]), Rect2(810, 674, 390, 50), func(): P.begin(to), false, P.here(to) and P.shut() == "" and not P.busy).name = "Swap"
	elif P.shut():
		b._words(p, P.shut(), Rect2(700, 684, 610, 30), 20, Book.SOFT, true)

## Mine above, theirs below; nothing is bound by lying here.
static func _table(b: Book, p: Control) -> void:
	var main: Node3D = b.main
	var P: Parcel = main.parcel
	var s: Dictionary = P.now.swap
	var me_: bool = main.me.who in s.yes or P.out().get("id") == Parcel._name(s)
	var able: bool = P.up() and not P.busy and not me_
	var with_: String = main.NAMES[s.with]
	b._words(p, "내 가방", Rect2(48, 34, 300, 60), 46, Book.INK, false, true)
	b._money(p, Rect2(380, 52, 244, 40))
	var kinds := []
	for q in main.purse.mine().bag:
		if not q.k in kinds:
			kinds.append(q.k)
	for i in kinds.size():
		var q: String = kinds[i]
		var on: bool = s.mine.i.any(func(x): return x[0] == q)
		var c := b._cell(p, Rect2(48 + (i % 6) * 97.5, 112 + (i / 6) * 97.5, 86, 86), on, func(): _put(P, q, 1))
		c.name = "Put_" + q
		c.disabled = not able or not on and s.mine.i.size() >= 3
		b._pic(c, _pic(q), Rect2(5, 5, 76, 72))
		b._words(c, str(main.play.have(q)), Rect2(0, 56, 80, 28), 21).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b._words(p, "눌러서 하나씩 올려요. 세 가지, 스무 개씩까지예요.", Rect2(48, 520, 572, 30), 20, Book.SOFT)
	if s.theirs.b == 0:
		b._words(p, "범 올리기", Rect2(48, 572, 130, 30), 23)
		var j := 0
		for q in [10, 100, 1000]:
			b._press(p, "+" + Purse.num(q), Rect2(180 + j * 104, 562, 96, 48), func(): P.lay(s.mine.i, s.mine.b + q), false, able and s.mine.b + q <= main.purse.mine().beom).name = "Beom%d" % q
			j += 1
		b._press(p, "지우기", Rect2(492, 562, 110, 48), func(): P.lay(s.mine.i, 0), false, able and s.mine.b > 0)
	else:
		b._words(p, "범은 한쪽만 낼 수 있어요. 지금은 %s 내요." % Talk.subject(with_), Rect2(48, 572, 572, 30), 21, Book.SOFT)
	b._words(p, "%s 맞바꾸기" % Talk.with(with_), Rect2(700, 34, 540, 56), 40, Book.INK, false, true)
	_side(b, p, 104., "내가 줄 것", s.mine, me_, able)
	_side(b, p, 342., "받게 될 것", s.theirs, s.with in s.yes, false)
	var no_ := P.cannot()
	var line := "섬 장부에 적고 있어요" if me_ and not main.me.who in s.yes else "%s 좋다고 하면 바로 바뀌어요" % Talk.subject(with_) if me_ else no_ if no_ else "범 %s → %s" % [Purse.num(main.purse.mine().beom), Purse.num(main.purse.mine().beom - s.mine.b + s.theirs.b)] if s.mine.b or s.theirs.b else "둘 다 좋다고 해야 바뀌어요"
	b._words(p, line, Rect2(700, 592, 610, 32), 22, Book.PERS if no_ and not me_ else Book.BLUE, true)
	if me_:
		b._press(p, "다시 생각할래요", Rect2(790, 640, 240, 60), func(): P.no(false), false, P.up() and not P.busy).name = "No"
	else:
		b._press(p, "이대로 좋아요", Rect2(790, 640, 240, 60), P.agree, true, able and no_ == "").name = "Yes"
	b._press(p, "접기", Rect2(1050, 640, 150, 60), func(): P.no(true), false, P.up() and not P.busy).name = "Fold"
static func _put(P: Parcel, kind: String, d: int) -> void:
	var s: Dictionary = P.now.swap
	var l: Array = s.mine.i.duplicate(true)
	var i := l.find_custom(func(q): return q[0] == kind)
	if i < 0:
		l.append([kind, 1])
	else:
		l[i][1] = mini(l[i][1] + d, mini(Purse.PILE, P.main.play.have(kind)))
		if l[i][1] < 1:
			l.remove_at(i)
	if JSON.stringify(l) != JSON.stringify(s.mine.i):
		P.lay(l, s.mine.b)
static func _side(b: Book, p: Control, y: float, title: String, s: Dictionary, ok: bool, able: bool) -> void:
	b._words(p, title, Rect2(700, y, 300, 36), 26, Book.INK, false, true)
	b._words(p, "✓ 좋대요" if ok and not title.begins_with("내") else "✓ 좋아요" if ok else "", Rect2(1010, y + 4, 300, 30), 21, Book.BLUE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var x := 700.
	for q in s.i:
		var c := Panel.new()
		c.add_theme_stylebox_override("panel", b._style(Book.CELL, 16))
		c.position = Vector2(x, y + 44)
		c.size = Vector2(146, 168)
		p.add_child(c)
		if not Goods.about(q[0]).is_empty():
			b._pic(c, _pic(q[0]), Rect2(28, 4, 90, 84))
		b._words(c, Parcel.called(q[0]), Rect2(2, 90, 142, 26), 18, Book.INK, true)
		b._words(c, str(q[1]), Rect2(48, 124, 50, 30), 23, Book.INK, true)
		if able:
			b._press(c, "−", Rect2(6, 120, 42, 40), func(): _put(b.main.parcel, q[0], -1)).name = "Off_" + q[0]
			b._press(c, "+", Rect2(98, 120, 42, 40), func(): _put(b.main.parcel, q[0], 1), false, b.main.play.have(q[0]) > q[1])
		x += 154.
	if s.b:
		b._words(p, "%s범" % Purse.num(s.b), Rect2(1162, y + 104, 148, 44), 30, Book.BLUE, true, true)
	elif s.i.is_empty():
		b._words(p, "아직 비어 있어요", Rect2(700, y + 104, 610, 32), 22, Book.SOFT, true)
