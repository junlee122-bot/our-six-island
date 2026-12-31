class_name LetterPage extends RefCounted
## At the shelf: on the left the paper as it will be opened, and what you write; on the right for whom it is, what is folded into it, and which corner opens last.
## The fourth tab has what has come, to be opened again and again, by yourself unless you ask one friend to watch.
static var tab := "folk" # folk, friend, next, got
static var who := ""
static var o := {shape = "s", corner = 0, mark = ""}
static var s := ""
static var may := false
static var sure := false # asked once already whether next year's letter should be read now
static var one := {} # the letter that is open: {id, from, v, s, may, by}
static var t := -1.
static var aloud := false
static var late := false # the island said something while you were writing
static func open(main: Node3D) -> void:
	tab = "folk"
	who = ""
	one = {}
	t = -1.
	_load(main)
	main.book.to("letter")
static func to_read(main: Node3D, id: String) -> void:
	tab = "got"
	_one(main, id)
	main.book.to("letter")
static func see(main: Node3D, q: Dictionary) -> void:
	tab = "got"
	one = {id = q.id, by = q.by, from = q.from, v = q.v, s = q.s, may = false}
	t = -1.
	main.book.to("letter")
static func _one(main: Node3D, id: String) -> void:
	one = {}
	aloud = false
	t = -1.
	for q in main.letters.box():
		if q.id == id:
			one = q
static func paper() -> String:
	return FoldPaper.write(o)
## What lies there for whoever is chosen: what you left with them, or began.
static func _load(main: Node3D) -> void:
	var L: Letters = main.letters
	var q := {}
	if tab == "folk" and who:
		q = L.wrote(who)
	elif tab == "friend" and who:
		q = L.pairs.get(who, {}).get("mine", {})
		q = q if q else L.book().draft.get(who, {})
	elif tab == "next":
		q = L.book().next.get(str(Kst.date().year), {})
	if q:
		o = FoldPaper.parse(q.v)
		s = q.s
		may = q.get("may", false)
	else:
		s = ""
		may = false
	t = -1.
	sure = false
static func _hold(main: Node3D) -> void: # what you were writing to a friend is kept as you go
	if tab == "friend" and who and not main.letters.exchanged(who):
		main.letters.hold(who, paper(), s, may)
static func turn_to(b: Book, k: String, w := "") -> void:
	_hold(b.main)
	tab = k
	who = w
	one = {}
	_load(b.main)
	b.draw_all()
static func heard(b: Book) -> void:
	if not b.visible or b.mode != "letter":
		return
	if one.has("by"): # their letter: what it says is seen only as long as both allow it
		var l: Array = b.main.letters.shown.filter(func(q): return q.id == one.id and q.by == one.by)
		if l.is_empty():
			b.close()
			return
		one.s = l[0].s
		one.from = l[0].from
	if b.main.hud.typing():
		late = true
	else:
		b.draw_all()
static func _why(why: String) -> String:
	return {"not today": "선반은 벌써 걷었어요. 쓰던 편지는 내 수첩에 남겨 둘게요", "changed": "그새 편지가 바뀌었어요. 다시 한 번 봐 줘요", "sent already": "올해 편지는 벌써 바꿨어요", "not ready": "지금은 그 친구가 편지를 받지 않아요. 쓰던 편지는 남겨 둘게요", "not here": "그 친구는 지금 섬에 없어요"}.get(why, "섬에 닿지 않았어요. 잠시 뒤에 다시 해 봐요")
static func _ask(b: Book, q: Dictionary, yes := "") -> void:
	b.main.letters.ask(q, func(why):
		if why or yes:
			b.main.toast(_why(why) if why else yes)
		if b.visible and b.mode == "letter":
			b.draw_all())

static func draw(b: Book) -> void:
	late = false
	var main: Node3D = b.main
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	b._words(p, "모서리를 열어 봐", Rect2(44, 22, 520, 60), 42, Book.INK, false, true)
	if one.has("by"):
		_opened(b, p)
		b._words(p, "%s 받은 편지예요." % Talk.subject(main.NAMES[one.by]), Rect2(690, 300, 610, 40), 28, Book.INK, true)
		b._words(p, "적힌 글도 함께 읽어요." if one.s else "모양만 같이 봐요. 적힌 글은 두 사람만 알아요.", Rect2(690, 346, 610, 34), 21, Book.SOFT, true)
		return
	var tabs := [["folk", "이웃에게"], ["friend", "친구에게"], ["next", "내년의 나"], ["got", "받은 편지"]]
	for i in 4:
		var k: String = tabs[i][0]
		var c := b._cell(p, Rect2(690 + i * 141, 26, 135, 46), tab == k, func(): turn_to(b, k))
		c.name = "Tab_" + k
		b._words(c, tabs[i][1], Rect2(0, 9, 135, 30), 20, Book.INK, true)
	if tab == "got":
		_opened(b, p)
		_list(b, p)
		return
	_write(b, p)

# ---- writing
static func _write(b: Book, p: Control) -> void:
	var main: Node3D = b.main
	var L: Letters = main.letters
	var on := L.up()
	var pair: Dictionary = L.pairs.get(who, {}) if tab == "friend" else {}
	var gone: bool = tab == "folk" and who != "" and not L.wrote(who).is_empty() or tab == "friend" and who != "" and L.exchanged(who) or tab == "next" and L.book().next.get(str(Kst.date().year), {}).get("out", false)
	var free: bool = on and not gone and (tab == "next" or who != "")
	_whom(b, p)
	# ---- the paper
	var c := Show.new()
	c.name = "Show"
	c.position = Vector2(40, 84)
	c.size = Vector2(600, 400)
	c.of = func(): return o
	p.add_child(c)
	if free:
		var f := LineEdit.new()
		f.name = "Field"
		f.max_length = Letters.WORDS
		f.text = s
		f.placeholder_text = "한 줄 적어요" if tab != "next" else "내년 이맘때 제일 먼저 보여 주고 싶은 게 뭐야?"
		f.position = Vector2(40, 494)
		f.size = Vector2(600, 54)
		f.context_menu_enabled = false
		f.add_theme_font_override("font", main.hud.ui)
		f.add_theme_font_size_override("font_size", 21)
		f.add_theme_color_override("font_color", Book.INK)
		f.add_theme_color_override("caret_color", Book.BLUE)
		f.add_theme_color_override("font_placeholder_color", Color("#9a8d7a"))
		for k in ["normal", "focus"]:
			var st := b._style(Color("#fffdf6"), 14, Book.BLUE if k == "focus" else Color("#d9c9a3"), 2)
			st.content_margin_left = 20
			st.content_margin_right = 20
			f.add_theme_stylebox_override(k, st)
		f.text_changed.connect(func(v): s = v)
		f.text_submitted.connect(func(_v): f.release_focus())
		f.gui_input.connect(func(e):
			if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
				f.accept_event()
				f.release_focus())
		f.focus_exited.connect(func():
			_hold(main)
			if b.visible and b.mode == "letter" and f.is_inside_tree():
				b.draw_all.call_deferred())
		p.add_child(f)
		main.hud.field = f
		var l: Array = NEXT if tab == "next" else FoldPaper.LINES[o.shape]
		for i in 3:
			var k := b._cell(p, Rect2(40, 558 + i * 44, 600, 39), s == l[i], func(): s = l[i]; b.draw_all())
			k.name = "Line%d" % i
			b._words(k, l[i], Rect2(0, 7, 600, 28), 18, Book.INK, true)
	else:
		b._words(p, s if who or tab == "next" else "", Rect2(40, 500, 600, 90), 25, Book.INK, true)
	b._press(p, "먼저 열어 보기", Rect2(40, 700, 292, 46), func(): c.play()).name = "Try"
	var there: String = main.shared.books.get(Letters.id(), {}).get(main.me.who, "")
	b._press(p, "줄에 걸려 있어요" if there == paper() else "모양만 줄에 걸기", Rect2(348, 700, 292, 46), func():
		main.shared.ask(Letters.id(), "hang", paper(), func(why):
			main.toast("이름 없이 걸었어요. 우체국 옆 줄에 있어요" if why == "" else _why(why))
			if b.visible and b.mode == "letter":
				b.draw_all()), false, on and there != paper()).name = "Hang"
	# ---- what is folded into it
	var y := 262.
	b._words(p, "속에 접을 것", Rect2(692, y + 9, 120, 30), 19, Book.SOFT)
	for i in 3:
		var v: String = "sgb"[i]
		var k := b._cell(p, Rect2(820 + i * 162, y, 154, 44), o.shape == v, (func(): _swap(v); b.draw_all()) if free else Callable())
		k.name = "Shape_" + v
		b._words(k, FoldPaper.SHAPES[v], Rect2(0, 8, 154, 30), 20, Book.INK, true)
	y += 52.
	b._words(p, "맨 나중 귀퉁이", Rect2(692, y + 9, 130, 30), 19, Book.SOFT)
	for i in 4:
		var k := b._cell(p, Rect2(820 + i * 121, y, 113, 44), o.corner == i, (func(): o.corner = i; b.draw_all()) if free else Callable())
		k.name = "Corner%d" % i
		b._words(k, FoldPaper.CORNERS[i], Rect2(0, 8, 113, 30), 20, Book.INK, true)
	y += 52.
	b._words(p, "내 무늬", Rect2(692, y + 9, 100, 30), 19, Book.SOFT)
	var wing := FoldPage.mine(main)
	var marks: Array = [""] + ([wing] if wing else []) + LongName.INKS.keys() + ["c", "p"] + range(FoldPaper.SNOW).map(func(i): return "f%d" % i)
	if not o.mark in marks:
		marks.append(o.mark)
	for i in marks.size():
		var v: String = marks[i]
		var k := b._cell(p, Rect2(820 + (i % 8) * 60, y + (i / 8) * 50, 54, 46), o.mark == v, (func(): o.mark = v; b.draw_all()) if free else Callable())
		k.name = "Mark%d" % i
		var pic := Mark.new()
		pic.v = v
		pic.size = Vector2(54, 46)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.add_child(pic)
	# ---- and off with it
	y = 480.
	if not on:
		b._words(p, "편지 접는 주는 끝났어요.", Rect2(690, 560, 610, 40), 23, Book.SOFT, true)
	elif tab == "folk":
		if who == "":
			b._words(p, "받을 이웃을 골라요. 한 해에 한 통씩 부칠 수 있어요.", Rect2(690, 560, 610, 40), 21, Book.SOFT, true)
		elif gone:
			b._words(p, "%s에게 부쳤어요. 답장은 다음 날 아침 우체통에 와요." % _name(main, who), Rect2(690, 560, 610, 40), 21, Book.SOFT, true)
		else:
			_send(b, p, "%s에게 부치기" % _name(main, who), func():
				if L.to_folk(who, paper(), s):
					main.toast("부쳤어요. 답장은 다음 날 아침에 와요")
					b.draw_all())
	elif tab == "next":
		var had: Dictionary = L.book().next.get(str(Kst.date().year), {})
		if gone:
			b._words(p, "올해 편지는 미리 꺼내 읽었어요.", Rect2(690, 560, 610, 40), 21, Book.SOFT, true)
		else:
			b._words(p, "내년 12월 19일부터 우체통에 있어요. 늦게 와도 그대로 기다려요." + ("\n이번 주에는 몇 번이든 고쳐 써도 돼요." if had else ""), Rect2(690, 520, 610, 70), 20, Book.SOFT, true)
			var same: bool = not had.is_empty() and had.v == paper() and had.s == s.strip_edges()
			_send(b, p, "맡겨 두었어요" if same else "고쳐 맡기기" if had else "내년의 나에게 맡기기", func():
				if L.to_next(paper(), s):
					main.toast("맡겼어요. 내년 이맘때 만나요")
					b.draw_all(), not same)
	else:
		_friend(b, p, pair, gone)
const NEXT := ["아직도 노을 보러 거기 앉아 있어?", "올해 제일 많이 웃은 건 이날이야.", "잘 지냈지? 나도 잘 지냈어."]
static func _swap(v: String) -> void: # a ready line goes with its shape; your own words stay
	var i: int = FoldPaper.LINES[o.shape].find(s)
	o.shape = v
	if i >= 0:
		s = FoldPaper.LINES[v][i]
static func _name(main: Node3D, w: String) -> String:
	return main.hud.NAMES_.get(w, w)
static func _send(b: Book, p: Control, word: String, act: Callable, able := true) -> void:
	var k := b._press(p, word, Rect2(690, 680, 610, 60), func():
		if s.strip_edges() == "":
			b.main.toast("한 줄 적거나, 아래에서 골라요")
		else:
			act.call(), able, able)
	k.name = "Send"
static func _whom(b: Book, p: Control) -> void:
	var main: Node3D = b.main
	var L: Letters = main.letters
	if tab == "folk":
		var l := L.folk()
		if l.is_empty():
			b._words(p, "아직 인사를 나눈 이웃이 없어요.", Rect2(690, 140, 610, 40), 22, Book.SOFT, true)
		for i in l.size():
			var w: String = l[i]
			var k := b._cell(p, Rect2(690 + (i % 6) * 102, 84 + (i / 6) * 42, 98, 38), who == w, func(): turn_to(b, "folk", w))
			k.name = "To_" + w
			var done := not L.wrote(w).is_empty()
			var name_ := b._words(k, _name(main, w), Rect2(4, 7, 90, 26), 16 if _name(main, w).length() < 6 else 14, Book.SOFT if done else Book.INK, true)
			name_.clip_text = true
			if done:
				FolkPages.dot(k, Vector2(88, 9), 5.)
	elif tab == "friend":
		var l: Array = main.FRIENDS.filter(func(w): return w != main.me.who)
		for i in l.size():
			var w: String = l[i]
			var q: Dictionary = L.pairs.get(w, {})
			var k := b._cell(p, Rect2(690 + (i % 4) * 153, 84 + (i / 4) * 62, 147, 56), who == w, func(): turn_to(b, "friend", w))
			k.name = "To_" + w
			b._words(k, main.NAMES[w], Rect2(0, 5, 147, 28), 20, Book.INK, true)
			b._words(k, "바꿨어요" if L.exchanged(w) else "답을 기다려요" if q.get("theirs", false) and not q.yes else "편지가 있어요" if q.get("n", 0.) > 0. else "맡겨 뒀어요" if q.get("mine", {}) else "받아요" if w in L.ready else "안 받아요", Rect2(0, 31, 147, 22), 14, FolkPages.CORAL if q.get("n", 0.) > 0. and not L.exchanged(w) else Book.SOFT, true)
		b._press(p, "친구 편지 받기: " + ("켜져 있어요" if L.open else "꺼져 있어요"), Rect2(690, 210, 610, 42), func():
			_ask(b, {k = "shut" if L.open else "open"}, "이제 친구 편지를 받지 않아요. 쓰던 편지는 내 수첩에 있어요" if L.open else "이제 친구와 편지를 바꿀 수 있어요"), false, L.on()).name = "Takes"
	else:
		b._words(p, "일 년 뒤의 나에게", Rect2(690, 110, 610, 50), 34, Book.INK, true, true)
		b._words(p, "내년 이맘때 제일 먼저 보여 주고 싶은 게 뭐야?", Rect2(690, 166, 610, 34), 21, Book.SOFT, true)
static func _friend(b: Book, p: Control, pair: Dictionary, gone: bool) -> void:
	var main: Node3D = b.main
	var L: Letters = main.letters
	var say := func(v: String, y := 536.): b._words(p, v, Rect2(690, y, 610, 64), 20, Book.SOFT, true).name = "Say"
	if not L.on():
		say.call("친구와 바꾸는 편지는 섬에 이어져 있을 때 할 수 있어요.\n쓴 글은 내 수첩에 남아 있어요.")
		return
	if who == "":
		say.call("편지를 바꿀 친구를 골라요. 한 해에 한 통씩이에요.")
		return
	var w: String = main.NAMES[who]
	if gone:
		say.call("%s 편지를 바꿨어요. 받은 편지에서 열어 봐요." % Talk.with(w))
		return
	if not L.open:
		say.call("먼저 위에서 친구 편지 받기를 켜 주세요. 언제든 끌 수 있어요.")
		return
	if not who in L.ready:
		say.call("%s 아직 편지를 받지 않아요.\n써 둔 글은 내 수첩에 남아요." % Talk.topic(w))
		return
	b._press(p, "읽는 자리에 다른 친구가 있어도: " + ("글까지 괜찮아요" if may else "글은 둘만"), Rect2(690, 480, 610, 44), func(): may = not may; _hold(main); b.draw_all()).name = "May"
	var mine: Dictionary = pair.get("mine", {})
	var same: bool = not mine.is_empty() and mine.v == paper() and mine.s == s.strip_edges() and mine.may == may
	var theirs: bool = pair.get("n", 0.) > 0.
	if mine:
		b._press(p, "내 편지 도로 가져오기", Rect2(690, 624, 610, 44), func(): _hold(main); _ask(b, {k = "back", to = who}, "도로 가져왔어요. 쓰던 글은 그대로 있어요")).name = "Back"
	if not same:
		say.call(("고치면 %s 다시 한 번 좋다고 해야 해요." % Talk.subject(w)) if mine and theirs else "%s 접어 둔 편지가 있어요. 나도 한 통 맡기면 바꿀 수 있어요." % Talk.subject(w) if theirs else "서로 한 통씩 맡기고 둘 다 좋다고 하면, 한꺼번에 도착해요.")
		_send(b, p, "고쳐 맡기기" if mine else "%s에게 줄 편지 맡기기" % w, func():
			_hold(main)
			_ask(b, {k = "put", to = who, paper = paper(), words = s.strip_edges(), may = may}))
	elif not theirs:
		say.call("맡겨 두었어요. %s의 편지를 기다려요." % w)
	elif pair.yes:
		say.call("이대로 좋다고 했어요.\n%s 좋다고 하면 두 통이 함께 도착해요." % Talk.subject(w))
	else:
		say.call(("%s 이대로 좋대요. 내 답만 남았어요." if pair.theirs else "두 통이 다 모였어요. %s 좋다고 하면 바뀌어요.") % (Talk.topic(w) if pair.theirs else "둘 다"))
		var k := b._press(p, "이대로 바꾸기", Rect2(690, 680, 610, 60), func(): _ask(b, {k = "sure", to = who, n = mine.n, m = pair.n}), true)
		k.name = "Sure"

# ---- reading
static func _opened(b: Book, p: Control) -> void:
	var main: Node3D = b.main
	if one.is_empty():
		b._words(p, "열어 볼 편지를 골라 주세요" if main.letters.box() else "아직 온 편지가 없어요", Rect2(40, 330, 600, 50), 28, Book.SOFT, true)
		return
	var c := Show.new()
	c.name = "Show"
	c.position = Vector2(40, 84)
	c.size = Vector2(600, 440)
	c.of = func(): return FoldPaper.parse(one.v)
	c.reading = true
	p.add_child(c)
	var from: String = "%d년의 나" % one.year if one.has("year") else main.NAMES.get(one.from, "") if one.from else ""
	c.text = b._words(p, one.s, Rect2(50, 536, 580, 96), 27 if one.s.length() < 34 else 23, Book.INK, true)
	c.text.name = "Words"
	c.sign_ = b._words(p, from, Rect2(50, 624, 580, 36), 24, Book.BLUE, true, true)
	c.shade()
	var k := b._press(p, "열기" if t < 0. else "다시 접었다 열기", Rect2(200, 690, 280, 52), func():
		c.play()
		if not one.has("by"):
			main.letters.read(one.id)
			main.flag.visible = main.bond.unread() > 0, t < 0.)
	k.name = "Open"
static func _list(b: Book, p: Control) -> void:
	var main: Node3D = b.main
	var L: Letters = main.letters
	var early: Array = L.book().next.keys().filter(func(y): return not L.arrived(y) and not L.book().next[y].get("out", false))
	b.scroll = ScrollContainer.new()
	b.scroll.position = Vector2(690, 88)
	b.scroll.size = Vector2(614, 340 if one and not one.has("by") and one.from else 480)
	b.scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(b.scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	b.scroll.add_child(col)
	for q in L.box():
		var c := b._cell(col, Rect2(0, 0, 598, 60), one.get("id", "") == q.id, func(): _one(main, q.id); b.draw_all())
		c.name = "Got_" + q.id
		b._words(c, "%d년의 나" % q.year if q.has("year") else main.NAMES.get(q.from, ""), Rect2(18, 15, 200, 32), 23)
		var l := b._words(c, q.s if q.read else "아직 열지 않았어요", Rect2(190, 18, 380, 28), 18, Book.SOFT if q.read else FolkPages.CORAL)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size = Vector2(380, 28)
		if not q.read:
			FolkPages.dot(c, Vector2(578, 30), 7.)
	for y in early:
		var c := b._cell(col, Rect2(0, 0, 598, 60), false, func():
			if not sure:
				sure = true
			else:
				sure = false
				L.take_out(y)
				_one(main, "next-" + y)
			b.draw_all())
		c.name = "Early_" + y
		b._words(c, "내년에 같은 편지가 다시 배달되지는 않아요. 그래도 꺼낼까요?" if sure else "%s년의 나 · 내년 12월 19일에 와요 (미리 꺼내 읽기)" % y, Rect2(18, 17, 570, 30), 18, FolkPages.CORAL if sure else Book.SOFT)
	b._scroll_to(b.scroll, b.at)
	# ---- with one friend beside you
	if one and one.from and L.on():
		var now: Array = L.got.filter(func(g): return g.id == one.id)
		if now:
			var g: Dictionary = now[0]
			if g.watch:
				b._words(p, "%s 함께 보고 있어요%s" % [Talk.with(main.NAMES.get(g.watch, "")), " (글까지)" if g.aloud and g.may else ""], Rect2(690, 452, 610, 34), 21, Book.SOFT, true)
				b._press(p, "그만 보여 주기", Rect2(690, 494, 610, 46), func(): _ask(b, {k = "show", id = g.id, to = g.watch, on = false})).name = "Hide"
			else:
				var near: Array = main.net.mates.keys()
				b._words(p, "같이 열어 볼 친구" if near else "같이 열어 볼 친구가 지금은 섬에 없어요", Rect2(690, 440, 610, 30), 20, Book.SOFT, true)
				for i in near.size():
					var w: String = near[i]
					var c := b._cell(p, Rect2(690 + (i % 4) * 153, 474 + (i / 4) * 44, 147, 39), false, func(): _ask(b, {k = "show", id = g.id, to = w, on = true, aloud = aloud and g.may}, "%s에게 같이 열자고 했어요" % main.NAMES[w]))
					c.name = "With_" + w
					b._words(c, main.NAMES[w], Rect2(0, 7, 147, 28), 18, Book.INK, true)
				if near and g.may:
					b._press(p, "적힌 글: " + ("함께 읽어요" if aloud else "나만 읽어요"), Rect2(690, 566, 610, 42), func(): aloud = not aloud; b.draw_all()).name = "Aloud"
	# ---- of what you sent
	var out: Array = L.sent.filter(func(q): return one and q.id == one.id)
	if out:
		var q: Dictionary = out[0]
		b._press(p, "내가 %s에게 쓴 글, 다른 친구가 봐도: %s" % [main.NAMES[q.to], "괜찮아요" if q.may else "안 돼요"], Rect2(690, 690, 610, 48), func(): _ask(b, {k = "may", id = q.id, to = q.to, may = not q.may}), false, L.on()).name = "Mine"

class Mark extends Control:
	var v := ""
	var whole := false # not a mark but the letter itself, wrapped
	func _draw() -> void:
		if whole:
			LongName.draw(self, FoldPaper.at(FoldPaper.parse(v), -1.), size / 2., 78.)
		elif v in ["c", "p"]:
			LongName.draw(self, FoldPaper.mark(v, Vector2.ZERO, 1.), size / 2., 22.)
		elif v:
			LongName.draw(self, FoldPaper.mark(v, Vector2.ZERO, 1.), size / 2., 16.)
		else:
			draw_line(size / 2. - Vector2(8, 0), size / 2. + Vector2(8, 0), Color("#b8ab94"), 3., true)

## The paper; it opens when asked to.
class Show extends Control:
	var of: Callable
	var reading := false
	var text: Label
	var sign_: Label
	func play() -> void:
		LetterPage.t = 0.
	func shade() -> void:
		if text:
			text.modulate.a = clampf((LetterPage.t - FoldPaper.OPEN) / .5, 0., 1.)
			sign_.modulate.a = clampf((LetterPage.t - FoldPaper.OPEN - .3) / .5, 0., 1.)
	func _process(dt: float) -> void:
		if LetterPage.t >= 0. and LetterPage.t < 9.:
			LetterPage.t += dt
			if not reading and LetterPage.t > FoldPaper.LONG + 1.2: # only a try: it is wrapped again
				LetterPage.t = -1.
			shade()
		queue_redraw()
	func _draw() -> void:
		var m := size / 2.
		draw_style_box(Hud.flat(Color("#4d6b74"), 26, Vector2.ZERO), Rect2(Vector2(20, 4), size - Vector2(40, 8)))
		for i in 26: # snow outside, and it is not in a hurry
			var x := fposmod(i * 97.3 + 10. * sin(Time.get_ticks_msec() * .0004 + i), size.x - 70.) + 35.
			var y := fposmod(i * 61.7 + Time.get_ticks_msec() * .012 * (.6 + (i % 4) * .15), size.y - 30.) + 15.
			draw_circle(Vector2(x, y), 1.6 + (i % 3) * .7, Color(1, 1, 1, .34))
		LongName.draw(self, FoldPaper.at(of.call(), LetterPage.t), m, size.y * .565 * lerpf(1.5, 1., smoothstep(FoldPaper.PUSH, FoldPaper.LAST, LetterPage.t)), 1.)
