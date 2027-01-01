class_name FishPage extends RefCounted
## A page of the notebook: every kind of fish there is, water by water. One you have not met is a shadow with the name of its water;
## what you have caught yourself, how long the longest was, and who gave one to the museum are three different things.
const ORDER := ["fresh", "river", "hill", "lake", "mouth", "sea", "coast"]
const SHEET := 24

static func order() -> Array:
	var l: Array = Fish.KINDS.keys()
	var at := func(k): return ORDER.find(Fish.KINDS[k].get("water", "sea" if Fish.KINDS[k].sea else "fresh")) * 100 + Fish.KINDS.keys().find(k)
	l.sort_custom(func(a, b): return at.call(a) < at.call(b))
	return l
static func where(k: String) -> String:
	var q: Dictionary = Fish.KINDS[k]
	return Fish.WATERS[q.water] if q.has("water") else "바다 어디서나" if q.sea else "민물 어디서나"
## "9~11월", "12~5월", "3~5월, 9~11월", "일 년 내내"
static func months(k: String) -> String:
	var l: Array = Fish.KINDS[k].get("months", [])
	if l.is_empty() or l.size() == 12:
		return "일 년 내내"
	var s := []
	for m in l:
		if not (m + 10) % 12 + 1 in l: # the first of a run
			var n: int = m
			while n % 12 + 1 in l:
				n = n % 12 + 1
			s.append("%d월" % m if m == n else "%d~%d월" % [m, n])
	return ", ".join(s)
static func hours(k: String) -> String:
	match Fish.KINDS[k].get("times", []):
		["day", "dusk"]:
			return "낮과 노을"
		["night", "dawn"]:
			return "밤과 새벽빛"
		["dawn"]:
			return "새벽빛이 드는 잠깐"
	return "언제든"

static func draw(b: Book) -> void:
	var m: Node3D = b.main
	var best: Dictionary = m.purse.mine().best
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	FolkPages.fold(p)
	var l := order()
	var got := l.filter(func(k): return best.has(k)).size()
	b._words(p, "물고기", Rect2(48, 34, 300, 60), 46, Book.INK, false, true)
	b._words(p, "%d가지 가운데 %d가지를 만났어요" % [l.size(), got], Rect2(324, 56, 300, 32), 21, Book.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.sel = clampi(b.sel, 0, l.size() - 1)
	var leaf := b.sel / SHEET
	if l.size() > SHEET:
		var of_ := ceili(l.size() / float(SHEET))
		b._press(p, "‹", Rect2(192, 44, 40, 40), func(): b.sel = maxi(0, leaf - 1) * SHEET; b.draw_all(), false, leaf > 0)
		b._words(p, "%d / %d" % [leaf + 1, of_], Rect2(234, 50, 64, 30), 19, Book.SOFT, true)
		b._press(p, "›", Rect2(300, 44, 40, 40), func(): b.sel = mini(of_ - 1, leaf + 1) * SHEET; b.draw_all(), false, leaf < of_ - 1)
	for n in range(leaf * SHEET, mini(l.size(), (leaf + 1) * SHEET)):
		var i := n % SHEET
		var k: String = l[n]
		var c := b._cell(p, Rect2(44 + (i % 5) * 118, 112 + (i / 5) * 122, 110, 114), n == b.sel, func(): b.sel = n; b.draw_all())
		picture(b, c, k, Rect2(10, 4, 90, 80), best.has(k))
		b._words(c, Fish.KINDS[k].name if best.has(k) else where(k).get_slice(" 어디", 0), Rect2(0, 84, 110, 24), 16, Book.INK if best.has(k) else Book.SOFT, true)
	var k: String = l[b.sel]
	var q: Dictionary = Fish.KINDS[k]
	var mine: bool = best.has(k)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", b._style(Book.CELL, 150))
	disc.position = Vector2(855, 56)
	disc.size = Vector2(300, 300)
	p.add_child(disc)
	picture(b, p, k, Rect2(860, 61, 290, 290), mine)
	var now := Fish.out(k, Kst.date().month, m.sea.hour())
	if mine:
		b._words(p, q.name, Rect2(700, 372, 610, 62), 48, Book.INK, true, true)
		b._words(p, Fish.SEE[k], Rect2(700, 442, 610, 36), 22, Book.INK, true)
		b._words(p, "내가 만난 가장 큰 것 %.1f cm" % best[k], Rect2(700, 490, 610, 34), 23, Book.PERS, true)
		b._words(p, "%s · %s · %s" % [where(k), months(k), hours(k)], Rect2(700, 532, 610, 34), 21, Book.SOFT, true)
		if m.hall.has(k):
			b._words(p, "박물관에는 %s 맡긴 것이 있어요" % Talk.subject(Hall.names(m.hall.who(k), m.NAMES)), Rect2(700, 566, 610, 34), 21, Book.SOFT, true)
	else:
		b._words(p, "아직 만나지 못했어요", Rect2(700, 372, 610, 62), 40, Book.INK, true, true)
		b._words(p, where(k) + "에서 그림자가 지나간 것 같아요." if q.has("water") else where(k) + " 볼 수 있대요.", Rect2(700, 442, 610, 36), 23, Book.SOFT, true)
	b._words(p, "지금 나와 있어요" if now else "지금은 쉬고 있어요. 급할 것 없어요", Rect2(700, 616, 610, 32), 20, Book.BLUE if now else Book.SOFT, true)
	b._words(p, "Tab을 누르면 접어요", Rect2(48, 712, 400, 32), 19, Book.SOFT)
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
static func picture(b: Book, p: Control, k: String, r: Rect2, mine: bool) -> void:
	var t := b._pic(p, "fish:" + k, r)
	if not mine:
		t.self_modulate = Color(.0, .0, .0, .22)
