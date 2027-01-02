class_name FolkPages extends RefCounted
## Two pages of the notebook: the neighbours and how close you are, and the letters that have come.
const TABS := [["bag", "가방"], ["fish", "도감"], ["folk", "이웃"], ["mail", "편지"], ["diary", "수첩"], ["parcel", "봉투"], ["stamps", "도장"]]
const CORAL := Color("#e8705f")
const SHEET := 24 # faces on one sheet
static var full := false # the number itself, only when asked for

## Paper tabs sticking out over the top of the notebook.
static func tabs(b: Book) -> void:
	if b.main.stamps.cover():
		GiftPage.around(b)
	if b.main.stamps.leaf() == b.mode: # the pressed leaf: only its tip looks out from under the page
		var l := StampPage.art(b.stage, "leaf", true, Rect2(742, 660, 116, 232))
		l.flip_v = true
		l.name = "Leaf"
		l.rotation = .05
	for i in TABS.size():
		var k: String = TABS[i][0]
		var on: bool = b.mode == k
		var t := Button.new()
		t.focus_mode = Control.FOCUS_NONE
		t.text = TABS[i][1]
		t.add_theme_font_override("font", b.main.hud.ui)
		t.add_theme_font_size_override("font_size", 24)
		for s in ["normal", "hover", "pressed"]:
			var f: StyleBoxFlat = Hud.flat(Book.PAGE if on else Color("#e6d7b2") if s == "normal" else Color("#efe3c4"), 18, Vector2(8, 4))
			f.corner_radius_bottom_left = 0
			f.corner_radius_bottom_right = 0
			t.add_theme_stylebox_override(s, f)
		for s in ["font_color", "font_hover_color", "font_pressed_color"]:
			t.add_theme_color_override(s, Book.INK if on else Book.SOFT)
		t.position = Vector2(176 + i * 148, 20 if on else 26)
		t.size = Vector2(140, 54 if on else 48)
		t.pressed.connect(func():
			if b.mode != k:
				b.turn(k))
		b.stage.add_child(t)
		if k == "mail" and b.main.bond.unread() or k == "parcel" and b.main.parcel.calls() or k == "stamps" and not on and b.main.stamps.mine().get("new"):
			dot(t, Vector2(122, 12), 9.)
static func dot(p: Control, at: Vector2, r: float) -> void:
	var d := Panel.new()
	d.add_theme_stylebox_override("panel", Hud.flat(CORAL, int(r), Vector2.ZERO))
	d.position = at - Vector2(r, r)
	d.size = Vector2(r, r) * 2.
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(d)
static func fold(p: Control) -> void:
	var f := ColorRect.new()
	f.color = Color(.55, .43, .22, .16)
	f.position = Vector2(668, 0)
	f.size = Vector2(4, 760)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(f)
static func plate(b: Book, p: Control, r: Rect2, c: Color, rad: int) -> Panel:
	var d := Panel.new()
	d.add_theme_stylebox_override("panel", b._style(c, rad))
	d.position = r.position
	d.size = r.size
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(d)
	return d
static func portrait(p: Control, who: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	var at := "res://people/portrait-%s.webp" % who
	t.texture = load(at) if ResourceLoader.exists(at) else null # a name will do
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t)
	return t
## Those you know first, the nearest first; then the ones still to be met.
static func order(b: Book) -> Array:
	var l: Array = Cast.ids()
	var at := {}
	for i in l.size():
		at[l[i]] = i
	var bond: Bond = b.main.bond
	l.sort_custom(func(x, y):
		var kx: int = int(bond.of(x).n) if bond.met(x) else -1
		var ky: int = int(bond.of(y).n) if bond.met(y) else -1
		return kx > ky if kx != ky else at[x] < at[y])
	return l

static func folk(b: Book) -> void:
	var bond: Bond = b.main.bond
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	fold(p)
	var l := order(b)
	var known := l.filter(func(w): return bond.met(w)).size()
	b._words(p, "이웃", Rect2(48, 34, 300, 60), 46, Book.INK, false, true)
	b._words(p, "%d명 가운데 %d명을 만났어요" % [l.size(), known], Rect2(324, 56, 300, 32), 21, Book.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b._words(p, outing(b), Rect2(48, 86, 580, 24), 17, Book.SOFT)
	b.sel = clampi(b.sel, 0, l.size() - 1)
	var leaf := b.sel / SHEET # as many sheets as it takes
	if l.size() > SHEET:
		var of_ := ceili(l.size() / float(SHEET))
		b._press(p, "‹", Rect2(172, 44, 40, 40), func(): b.sel = maxi(0, leaf - 1) * SHEET; b.draw_all(), false, leaf > 0)
		b._words(p, "%d / %d" % [leaf + 1, of_], Rect2(214, 50, 64, 30), 19, Book.SOFT, true)
		b._press(p, "›", Rect2(280, 44, 40, 40), func(): b.sel = mini(of_ - 1, leaf + 1) * SHEET; b.draw_all(), false, leaf < of_ - 1)
	for n in range(leaf * SHEET, mini(l.size(), (leaf + 1) * SHEET)):
		var i := n % SHEET
		var w: String = l[n]
		var met: bool = bond.met(w)
		var c := b._cell(p, Rect2(44 + (i % 6) * 98, 112 + (i / 6) * 150, 90, 140), n == b.sel, func(): b.sel = n; b.draw_all())
		if met:
			portrait(c, w, Rect2(5, 6, 80, 88))
			bar(c, int(bond.of(w).n), Rect2(13, 122, 64, 8))
			if b.main.story.errand.line(w):
				dot(c, Vector2(78, 14), 6.)
		else:
			b._words(c, "?", Rect2(5, 20, 80, 60), 44, Color("#bfae8a"), true, true)
		b._words(c, b.main.hud.NAMES_.get(w, w) if met else "", Rect2(0, 95, 90, 24), 16, Book.INK, true)
	if known == 0:
		b._words(p, "아직 아무도 만나지 않았어요", Rect2(700, 300, 610, 60), 36, Book.INK, true, true)
		b._words(p, "섬 사람에게 다가가 말을 걸면 여기에 얼굴이 남아요.", Rect2(700, 366, 610, 40), 23, Book.SOFT, true)
		b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
		return
	var who: String = l[b.sel]
	if not bond.met(who):
		b._words(p, "아직 만나지 않은 이웃", Rect2(700, 300, 610, 60), 36, Book.INK, true, true)
		b._words(p, "지금 " + b.main.story.days.tell(who), Rect2(700, 366, 610, 40), 23, Book.SOFT, true)
		if not b.main.shop.inside() and b.main.look_at_map(who, true):
			b._press(p, "지도에서 찾기", Rect2(915, 424, 180, 50), func(): b.main.look_at_map(who))
		b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
		return
	var r := bond.of(who)
	var name: String = b.main.hud.NAMES_.get(who, who)
	plate(b, p, Rect2(710, 44, 220, 250), Book.CELL, 28)
	portrait(p, who, Rect2(716, 48, 208, 242))
	var shots: int = b.main.snap.of(who).size()
	if shots:
		b._press(p, "사진 %d장" % shots, Rect2(758, 252, 124, 38), func(): AlbumPage.whose = who; AlbumPage.pick = ""; b.turn("snaps")).name = "Snaps"
	b._words(p, name, Rect2(956, 60, 300, 62), 48, Book.INK, false, true)
	b._words(p, (Cast.work(who).trim_suffix(", 손님") if b.main.ledger.lives(who) else Cast.work(who)) + b.main.trade.brief(who), Rect2(958, 128, 346, 34), 20, Book.SOFT).name = "Work"
	b._words(p, "집: " + home(b, who), Rect2(958, 156, 340, 28), 18, Book.SOFT)
	b._words(p, Bond.NAMED[Bond.step(r.n)], Rect2(958, 184, 340, 40), 29, CORAL)
	bar(p, int(r.n), Rect2(958, 232, 330, 14))
	b._press(p, "간단히 보기" if full else "사이 자세히", Rect2(954, 256, 176, 44), func(): full = not full; b.draw_all())
	if not b.main.shop.inside() and b.main.look_at_map(who, true): # the map is for out of doors
		b._press(p, "지도에서 찾기", Rect2(1140, 256, 164, 44), func(): b.main.look_at_map(who))
	b._words(p, "지금 " + b.main.story.days.tell(who), Rect2(714, 300, 590, 28), 20, CORAL)
	var news := tale(b.main, who)
	b._words(p, news if news else b.main.trade.line(who), Rect2(714, 324, 590, 24), 17, Book.BLUE).name = "Told"
	var y := 342.
	var today := Purse.day()
	if full:
		var next: int = Bond.STEPS.filter(func(s): return s > int(r.n)).front() if int(r.n) < Bond.FULL else -1
		b._words(p, "정 %d" % int(r.n) + (". %d이 되면 %s예요." % [next, Bond.NAMED[next]] if next > 0 else ". 더할 나위 없어요."), Rect2(714, y, 590, 34), 23)
		b._words(p, "오늘 %d만큼 가까워졌어요. 하루에 %d까지예요. 한번 쌓인 정은 줄지 않아요." % [int(r.up) if int(r.day) == today else 0, Bond.DAILY], Rect2(714, y + 36, 590, 32), 20, Book.SOFT)
		y += 86.
	b._words(p, "오늘", Rect2(714, y, 200, 34), 24, Book.BLUE)
	if int(r.met) > 20000: # nothing is guessed for a book that does not know
		b._words(p, since(int(r.met)), Rect2(1010, y + 4, 294, 30), 19, Book.SOFT)
	tick(b, p, Rect2(714, y + 42, 280, 32), int(r.hi) == today, "인사했어요" if int(r.hi) == today else "아직 인사 전이에요")
	tick(b, p, Rect2(1010, y + 42, 280, 32), int(r.gift) == today, "선물했어요" if int(r.gift) == today else "아직 선물 전이에요")
	y += 98.
	b._words(p, "건네 본 것", Rect2(714, y, 300, 34), 24, Book.BLUE)
	var t: Dictionary = r.tastes
	if t.is_empty():
		b._words(p, "무얼 좋아할까요? 하나 건네 보면 알게 돼요.", Rect2(714, y + 42, 590, 34), 21, Book.SOFT)
	else:
		var ks: Array = t.keys()
		ks.sort_custom(func(m, n): return ["love", "like", "hate"].find(t[m]) < ["love", "like", "hate"].find(t[n]))
		var most := 6 if full else 12
		for i in mini(ks.size(), most):
			var k: String = ks[i]
			var c := plate(b, p, Rect2(714 + (i % 6) * 98, y + 42 + (i / 6) * 118, 88, 108), Book.CELL, 14)
			b._pic(c, ("fish:" if Goods.is_fish(k) else "good:") + k, Rect2(9, 2, 70, 70))
			b._words(c, {love = "정말 좋아해요", like = "좋아해요", hate = "별로래요"}[t[k]], Rect2(0, 78, 88, 24), 13, CORAL if t[k] == "love" else Book.INK if t[k] == "like" else Book.SOFT, true)
	var story: Story = b.main.story
	var told: Array = Story.steps(story.route(who)).slice(0, int(story.rec(who).done)).map(func(k): return story.titles(who).get(k, "")) if story.has(who) else []
	if who == "mongeul" and story.visit.has() and int(story.visit.rec().done) >= 0:
		told.append(Visit.TITLE)
	if story.nests.done(who):
		told.append(Nests.TITLE[who])
	told.append_array(story.errand.did(who))
	if who == Supper.WHO and story.supper.times():
		told.append(Supper.TITLE)
	if who in Settle.WHO and story.settle.did(who):
		told.append(Settle.NAME[who])
	var all := told.size()
	while told.size() > 1 and b.main.hud.ui.get_string_size("함께한 이야기   … · " + " · ".join(told), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > 584.: # the line holds no more: the latest of them
		told.pop_front()
	if told.size() < all:
		told.push_front("…")
	if told:
		b._words(p, "함께한 이야기   " + " · ".join(told), Rect2(714, 700, 590, 32), 20, Book.BLUE)
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
static func tick(b: Book, p: Control, r: Rect2, on: bool, s: String) -> void:
	var c := Control.new()
	c.position = r.position
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_circle(Vector2(12, 17), 11., CORAL if on else Color("#d9caa4"), on, -1. if on else 2.5, true)
		if on:
			c.draw_polyline([Vector2(6.5, 17), Vector2(10.5, 21.5), Vector2(17.5, 12.5)], Color.WHITE, 2.8, true))
	p.add_child(c)
	b._words(p, s, Rect2(r.position + Vector2(32, 0), r.size), 21, Book.INK if on else Book.SOFT)
static func since(d: int) -> String:
	var o := Kst.date(d)
	return "오늘 처음 만났어요" if d == Purse.day() else "처음 만난 날  %d년 %d월 %d일" % [o.year, o.month, o.day]
## Where they live, as you would tell somebody the way.
static func home(b: Book, who: String) -> String:
	if who == "gabung":
		return "소라 등대"
	if not b.main.ledger.lives(who):
		return "아직 섬에 집이 없어요"
	var k := Nests.room_of(who)
	return Shop.about(Nests.INNER[k][0]).name + " 안쪽" if Nests.INNER.has(k) else {mend = "대장간 안쪽", den = "곰 온천 안쪽", loft = "목장 다락방", dock = "연꽃못 가는 길", prow = "동쪽 끝 뱃머리 집"}.get(k, "%s 둥근 집" % "서쪽 길가" if k == "plum" else {note = "북서쪽 길가", plate = "동쪽 길 끝", album = "솔숲 길가"}.get(k, "섬 어딘가"))
## Who has something of their own on today. Nobody is named whom you have not met.
static func outing(b: Book) -> String:
	if b.main.sky.time != "day":
		return ""
	var l: Array = b.main.story.days.out_today()
	var met: Array = l.filter(func(w): return b.main.bond.met(w)).map(func(w): return b.main.hud.NAMES_.get(w, w))
	return "오늘은 낯선 얼굴이 나들이를 한대요" if met.is_empty() else "오늘 나들이하는 이웃: " + ", ".join(met) + (" 그리고 아직 모르는 이웃" if met.size() < l.size() else "")
## That a chapter waits, and at what hour they are where it begins.
static func tale(m: Node3D, who: String) -> String:
	var l: Array = m.story.when(who)
	if l.is_empty():
		return m.story.errand.line(who)
	if m.sky.time in l:
		return "들려줄 이야기가 있대요. 지금 만날 수 있어요"
	var s := Year.till(m, l[0])
	return "들려줄 이야기가 있대요. %s에 만나요%s" % [{day = "낮", dusk = "노을 질 때", night = "밤"}[l[0]], "" if s < 0. else ", " + Year.long(s)]
## How far along, with a small mark at each step. No number.
static func bar(p: Control, n: int, r: Rect2) -> void:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var h := r.size.y * .5
		var line := func(to: float, col: Color):
			c.draw_circle(Vector2(h, h), h, col, true, -1., true)
			c.draw_circle(Vector2(to - h, h), h, col, true, -1., true)
			c.draw_rect(Rect2(h, 0, to - h * 2., h * 2.), col)
		line.call(r.size.x, Color("#dccfae"))
		if n > 0:
			line.call(maxf(h * 2., r.size.x * n / 100.), CORAL)
		if h > 5.:
			for s in Bond.STEPS:
				if s < 100:
					c.draw_circle(Vector2(r.size.x * s / 100., h), 2.6, Color("#fffaf0"), true, -1., true))
	p.add_child(c)

static func mail(b: Book) -> void:
	var bond: Bond = b.main.bond
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	fold(p)
	var l: Array = bond.post().box.duplicate()
	l.append_array(b.main.letters.box().map(func(q): return {w = "", k = "", d = q.day, read = q.read, one = q}))
	l.reverse() # the newest on top
	if b.main.letters.box():
		l = _late(l)
	b._words(p, "편지", Rect2(48, 34, 300, 60), 46, Book.INK, false, true)
	b._words(p, "%d통 모았어요" % l.size() if l else "", Rect2(324, 56, 300, 32), 21, Book.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	if l.is_empty():
		b._words(p, "아직 온 편지가 없어요", Rect2(700, 300, 610, 60), 36, Book.INK, true, true)
		b._words(p, "섬 사람과 인사를 나누면 다음 날 아침 우체통에 편지가 와요.", Rect2(700, 366, 610, 40), 23, Book.SOFT, true)
		return
	b.scroll = ScrollContainer.new()
	b.scroll.position = Vector2(44, 116)
	b.scroll.size = Vector2(604, 612)
	b.scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(b.scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	b.scroll.add_child(col)
	for i in l.size():
		var q: Dictionary = l[i]
		var c := b._cell(col, Rect2(0, 0, 588, 92), i == b.sel, func(): read(b, q, i))
		if q.has("one"): # of a friend, or of yourself a year ago
			var m := LetterPage.Mark.new()
			m.v = q.one.v
			m.whole = true
			m.position = Vector2(12, 6)
			m.size = Vector2(72, 80)
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(m)
		else:
			portrait(c, q.w, Rect2(12, 6, 72, 80))
		b._words(c, b.main.hud.NAMES_.get(q.w, q.w) if not q.has("one") else "%d년의 나" % q.one.year if q.one.has("year") else b.main.NAMES[q.one.from], Rect2(100, 12, 300, 32), 23)
		var s: String = q.one.s if q.has("one") else bond.letter(q)[0].get_slice("\n", 0)
		var o := b._words(c, s if q.read else "아직 뜯지 않은 편지", Rect2(100, 48, 440, 28), 19, Book.SOFT if q.read else CORAL)
		o.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		o.size = Vector2(440, 28)
		b._words(c, ago(q.d), Rect2(420, 14, 140, 28), 17, Book.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if not q.read:
			dot(c, Vector2(562, 62), 8.)
	b._scroll_to(b.scroll, b.at)
	if b.sel < 0 or b.sel >= l.size():
		b._words(p, "뜯어 볼 편지를 골라 주세요" if bond.unread() else "다시 읽고 싶은 편지를 골라 주세요", Rect2(700, 330, 610, 60), 32, Book.INK, true, true)
		return
	paper(b, p, l[b.sel])
static func ago(d: int) -> String:
	var n := Purse.day() - d
	return "오늘" if n <= 0 else "어제" if n == 1 else "%d일 전" % n
## The newest day first; within a day as they were.
static func _late(l: Array) -> Array:
	var o := []
	for d in l.reduce(func(a, q): return a if q.d in a else a + [q.d], []):
		o.append(d)
	o.sort()
	o.reverse()
	return o.reduce(func(a, d): return a + l.filter(func(q): return q.d == d), [])
static func read(b: Book, q: Dictionary, i: int) -> void:
	if q.has("one"):
		LetterPage.to_read(b.main, q.one.id)
		return
	b.sel = i
	if not q.read:
		q.read = true
		b.main.stamps.did("S42")
		if cushion(q) and b.main.story.seat():
			b.main.toast("양털 구름 방석을 집 창고에 넣어 두었어요")
		b.main.keep()
	b.draw_all()
static func cushion(q: Dictionary) -> bool: # too big for a bag; it goes straight home
	return q.w == "mongeul" and str(q.k) == "100"
## So that a line ends between words and not inside one: a word joiner between the letters of each.
static func whole(s: String) -> String:
	var o := ""
	for i in s.length():
		o += s[i]
		if i + 1 < s.length() and s[i] != " " and s[i + 1] != " ":
			o += char(0x2060)
	return o
## The sheet itself, a little askew on the page, with what came in the envelope pinned below.
static func paper(b: Book, p: Control, q: Dictionary) -> void:
	var bond: Bond = b.main.bond
	var it := bond.letter(q)
	var s := plate(b, p, Rect2(716, 84, 560, 372), Color("#fffdf6"), 6)
	var f: StyleBoxFlat = s.get_theme_stylebox("panel")
	f.shadow_color = Color(.3, .2, .08, .18)
	f.shadow_size = 9
	f.shadow_offset = Vector2(0, 4)
	s.pivot_offset = s.size * .5
	s.rotation = .008 * (1. if hash(q.w) % 2 else -1.)
	var rule := Control.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func():
		for i in 5:
			rule.draw_line(Vector2(36, 126 + i * 42), Vector2(524, 126 + i * 42), Color("#e9dfc6"), 1.6))
	s.add_child(rule)
	b._words(s, b.main.NAMES[b.main.me.who] + "에게", Rect2(38, 30, 480, 40), 27, Book.BLUE, false, true)
	var t := b._words(s, "\n".join(Array(it[0].split("\n")).map(func(u): return whole(u))), Rect2(38, 88, 488, 216), 25)
	t.add_theme_constant_override("line_spacing", 42 - int(b.main.hud.ui.get_height(25)))
	b._words(s, b.main.hud.NAMES_.get(q.w, q.w), Rect2(38, 314, 400, 40), 27, Book.INK, false, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	portrait(s, q.w, Rect2(446, 292, 76, 76))
	var i := bond.inside(q)
	if it[1]:
		var c := plate(b, p, Rect2(716, 476, 560, 62), Book.CELL, 18)
		if i:
			b._pic(c, ("fish:" if Goods.is_fish(i[0]) else "good:") + i[0], Rect2(10, 5, 54, 52))
			b._words(c, "%s %d개" % [Goods.about(i[0]).name, int(i[1])] + ("를 가방에 넣었어요" if q.out else ""), Rect2(76, 16, 330, 32), 21)
			if not q.out:
				b._press(c, "꺼내기", Rect2(422, 8, 126, 46), func():
					if bond.take_out(q):
						b.main.toast("%s, 가방에 넣었어요" % Goods.about(i[0]).name)
					else:
						b.main.toast("가방이 가득 찼어요. 편지에 그대로 둘게요")
					b.draw_all(), true)
		else:
			b._words(c, "함께 온 것   " + it[1] + ("   (집 창고에 있어요)" if cushion(q) else ""), Rect2(20, 16, 520, 32), 21)
	if Welcome.is_news(str(q.k)):
		var w: Array = b.main.welcome.way(q.k)
		if w:
			b._press(p, w[0], Rect2(716, 486, 270, 54), w[1], true)
		b._press(p, "접어 두기", Rect2(1006 if w else 861, 486, 270, 54), func():
			b.sel = -1
			b.draw_all())
		return
	if str(q.k).begins_with("note") or str(q.k).begins_with("fold-"): # a note asks for nothing, and this is an answer itself
		return
	if int(q.re) >= 0:
		b._words(p, "내 답장   “%s”" % Bond.ANSWERS[int(q.re)], Rect2(716, 568, 560, 40), 23, Book.BLUE, true)
		return
	b._words(p, "답장하기", Rect2(716, 554, 560, 32), 21, Book.SOFT, true)
	for k in 3:
		b._press(p, Bond.ANSWERS[k], Rect2(766, 588 + k * 52, 460, 46), func():
			bond.answer(q, k)
			b.main.toast("답장을 부쳤어요")
			b.draw_all())
