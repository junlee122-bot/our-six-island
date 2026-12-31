class_name NamePage extends RefCounted
## At 뚜깡's table: on the left the sheet, which can be turned round as often as you like; on the right whose it is, which of the two, a word, and what stands in its corner.
## One's own is drawn anew as long as nobody has joined; to a friend's one word is added, if there is room for it. Nothing is used up.
static var who := "" # whose picture lies open
static var o := {} # one's own as it is being made: {veg, word, open, mark}
static var word := -1 # what would be added to a friend's
static func open(main: Node3D) -> void:
	who = main.me.who
	word = -1
	var p := LongName.parse(main.shared.books.get(Harvest.id(who), {}).get(who))
	o = p if p else {veg = "c", word = 16, open = true, mark = ""}
	main.book.to("name")
static func hung(main: Node3D, w: String) -> Dictionary:
	return main.harvest.pic(w)
## As it lies there: a friend's as it hangs, with the word you have in mind; or yours.
static func now(main: Node3D) -> Dictionary:
	var l: Dictionary = main.shared.books.get(Harvest.id(who), {}).duplicate()
	if who == main.me.who:
		l[who] = LongName.write(o)
	elif word >= 0:
		l[main.me.who] = "%02d" % word
	return LongName.of(who, l)
static func draw(b: Book) -> void:
	var main: Node3D = b.main
	var mine: bool = who == main.me.who
	var there := hung(main, who)
	if there.is_empty() and not mine:
		who = main.me.who
		mine = true
		there = hung(main, who)
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	var q := now(main)
	var c := Sheet.new()
	c.name = "Sheet"
	c.o = q
	c.position = Vector2(40, 40)
	c.size = Vector2(600, 480)
	p.add_child(c)
	var s := LongName.said(q)
	b._words(p, s, Rect2(40, 530, 600, 110), 40 if s.length() < 26 else 32 if s.length() < 44 else 27, Book.INK, true, true).name = "Said"
	b._words(p, " · ".join(q.came.map(func(e): return "%s ‘%s’" % [main.NAMES[e[0]], LongName.WORDS[e[1]]])), Rect2(40, 642, 600, 54), 17, Book.SOFT, true)
	b._press(p, "뒤에 뭐가 있어?", Rect2(220, 696, 240, 48), func(): c.t = 0.).name = "Turn"
	# ---- whose
	b._words(p, "이름이 긴 채소", Rect2(690, 24, 480, 60), 42, Book.INK, false, true)
	var order: Array = [main.me.who] + main.FRIENDS.filter(func(w): return w != main.me.who)
	for i in order.size():
		var w: String = order[i]
		var have := not hung(main, w).is_empty()
		var r := Rect2(690 + (i % 5) * 122, 90 + (i / 5) * 50, 114, 42)
		var k := b._cell(p, r, w == who, (func(): who = w; word = -1; b.draw_all()) if have or w == main.me.who else Callable())
		k.name = "Of_" + w
		b._words(k, "내 그림" if w == main.me.who else main.NAMES[w], Rect2(0, 7, 114, 30), 19, Book.INK if have or w == main.me.who else Color("#b8ab94"), true)
	var others: int = there.came.size() - 1 if there else 0
	var y := 200.
	if mine:
		if others:
			b._words(p, "친구가 이어서 채소와 첫 단어는 그대로 둬요.", Rect2(692, y + 8, 590, 30), 19, Book.SOFT)
		else:
			for i in 2:
				var v: String = "cp"[i]
				var k := b._cell(p, Rect2(690 + i * 126, y, 118, 44), o.veg == v, func(): o.veg = v; b.draw_all())
				k.name = "Veg_" + v
				b._words(k, LongName.NOUN[v], Rect2(0, 8, 118, 30), 21, Book.INK, true)
			b._words(p, "한 단어면 다 된 이름이에요.", Rect2(956, y + 9, 340, 30), 19, Book.SOFT)
	else:
		b._words(p, "%s의 그림이에요. 한 단어를 보탤 수 있어요." % main.NAMES[who] if there.open else "%s의 이름은 여기까지예요. 구경만 해요." % main.NAMES[who], Rect2(692, y + 8, 590, 30), 19, Book.SOFT)
	y = 256.
	var gave: Array = there.came.filter(func(e): return e[0] == main.me.who) if there else []
	var pick: int = o.word if mine else word if word >= 0 else gave[0][1] if gave else -1
	for i in LongName.WORDS.size():
		var free: bool = not others if mine else there.open
		var k := b._cell(p, Rect2(690 + (i % 4) * 152, y + (i / 4) * 44 + (i / 8) * 6, 146, 39), i == pick, (func(): _take(i, mine); b.draw_all()) if free else Callable())
		k.name = "Word%d" % i
		b._words(k, LongName.WORDS[i], Rect2(0, 7, 146, 28), 17, Book.INK if free or i == pick else Color("#b8ab94"), true)
	y = 544.
	if mine:
		b._words(p, "귀퉁이", Rect2(692, y + 9, 70, 30), 19, Book.SOFT)
		var wing := FoldPage.mine(main)
		var marks: Array = [""] + LongName.INKS.keys() + ([wing] if wing else [])
		for i in marks.size():
			var v: String = marks[i]
			var k := b._cell(p, Rect2(766 + i * 58, y, 50, 46), o.mark == v, func(): o.mark = v; b.draw_all())
			k.name = "Mark%d" % i
			var pic := Corner.new()
			pic.v = v
			pic.size = Vector2(50, 46)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			k.add_child(pic)
		b._press(p, "나비 새로 접기" if wing else "나비 접어 넣기", Rect2(1122, y - 1, 178, 48), func(): FoldPage.open(main); FoldPage.back = "name").name = "Fold"
		y += 60.
		b._press(p, "친구가 이을 자리: " + ("비워 뒀어요" if o.open else "없어요"), Rect2(690, y, 610, 46), func(): o.open = not o.open; b.draw_all()).name = "Room"
		var same: bool = there and main.shared.books[Harvest.id(who)][who] == LongName.write(o)
		b._press(p, "줄에 걸려 있어요" if same else "고쳐 걸기" if there else "줄에 걸기", Rect2(690, 670, 610, 66), func(): hang(b), not same, not same).name = "Hang"
	elif there.open:
		var able: bool = word >= 0 and not (gave and gave[0][1] == word)
		b._press(p, "이 단어 잇기" if able else "‘%s’ 이었어요" % LongName.WORDS[gave[0][1]] if gave else "단어를 하나 골라요", Rect2(690, 670, 610, 66), func(): add(b), able, able).name = "Add"
static func _take(i: int, mine: bool) -> void:
	if mine:
		o.word = i
	else:
		word = i
static func _told(b: Book, why: String, yes: String) -> void:
	var main: Node3D = b.main
	main.toast(yes if why == "" else "줄은 벌써 걷었어요" if why == "not today" else "그새 친구가 한 단어 이었어요. 채소와 첫 단어는 그대로 둘게요" if why == "others have joined" else "그새 이름이 다 지어졌어요" if why == "no room" else "섬에 닿지 않았어요. 잠시 뒤에 다시 해 봐요")
	if why == "others have joined" and hung(main, main.me.who):
		var p := hung(main, main.me.who)
		o.veg = p.veg
		o.word = p.came[0][1]
	if b.visible and b.mode == "name":
		b.draw_all()
static func hang(b: Book) -> void:
	b.main.shared.ask(Harvest.id(who), "hang", LongName.write(o), func(why): _told(b, why, "줄에 걸었어요"))
static func add(b: Book) -> void:
	var w := who
	b.main.shared.ask(Harvest.id(w), "word", "%02d" % word, func(why):
		word = -1
		_told(b, why, "%s의 채소 이름에 한 단어 이었어요" % b.main.NAMES[w]))

class Corner extends Control:
	var v := ""
	func _draw() -> void:
		if v:
			LongName.draw(self, LongName.corner(v, Vector2.ZERO, 1.), size / 2., 16.)
		else:
			draw_line(Vector2(17, 23), Vector2(33, 23), Color("#b8ab94"), 3., true)

## The sheet itself; t runs while it is turned.
class Sheet extends Control:
	var o := {}
	var t := 99.
	func _process(dt: float) -> void:
		if t < LongName.LONG + .1:
			t += dt
			queue_redraw()
	func _draw() -> void:
		var m := size / 2. + Vector2(0, 14)
		var u := 262.
		var a := LongName.turned(t) * PI if t < LongName.LONG else 0.
		var wide := cos(a)
		var back := wide < 0.
		wide = maxf(absf(wide), .02)
		draw_line(m + Vector2(-60, -u * .8), Vector2(m.x, 6), Color("#8a6245"), 3., true)
		draw_line(m + Vector2(60, -u * .8), Vector2(m.x, 6), Color("#8a6245"), 3., true)
		for y in [-u * .81, u * .81]:
			draw_line(m + Vector2(-u * 1.07 * wide, y), m + Vector2(u * 1.07 * wide, y), Color("#c39a6b"), 12.)
		var paper := [[PackedVector2Array([Vector2(-1, -.8), Vector2(1, -.8), Vector2(1, .8), Vector2(-1, .8)]), Color("#fffaf0")]]
		LongName.draw(self, LongName.cloth() + LongName.shade(o, t) if back else paper + LongName.front(o.veg) + LongName.corner(o.mark), m, u, wide)
