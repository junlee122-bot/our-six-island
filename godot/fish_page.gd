class_name FishPage extends RefCounted
## A page of the notebook: every kind there is to meet on the island. One you have not met is a shadow with the name of its place;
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

## Three shelves of one page: fish, insects, and what is picked up, dug up or dived for. They are what the museum takes too (Hall.TAKES), each in its own order.
const PARTS := {fish = "물고기", bug = "곤충", pick = "주운 것"}
const AT := {flower = "꽃이 핀 데", shore = "물가의 풀밭", trunk = "나무줄기", grass = "풀숲",
	shell = "바닷가 모래밭", glass = "바닷가 모래밭", stone = "호수와 산길", camellia = "계단길과 높은 길", daisy = "꽃 언덕과 들길", wood = "소나무 숲", cone = "소나무 숲", apple = "들판과 농장 길", honey = "숲과 꽃 언덕",
	fossil = "금이 간 땅속", conch = "바닷속", urchin = "바닷속", abalone = "바닷속"}
const ROW := 5
static var part := "fish"

static func part_of(k: String) -> String:
	return "fish" if Fish.KINDS.has(k) else "bug" if Bug.KINDS.has(k) else "pick"
static func list(s := part) -> Array:
	return order() if s == "fish" else Hall.TAKES.filter(func(k): return part_of(k) == s)
static func place(k: String) -> String:
	return where(k) if Fish.KINDS.has(k) else AT[Bug.KINDS[k].at] if Bug.KINDS.has(k) else AT[k]
## Whether you have met it: caught, found or dug up by yourself. What somebody gave you, or gave to the museum, is not that.
static func met(m: Node3D, k: String) -> bool:
	return m.purse.mine().best.has(k) if Fish.KINDS.has(k) else m.purse.mine().get("met", {}).has(k)
## What is known of it all the same: it lies in the bag, or it was sold or given to the museum before such days were written down.
static func had(m: Node3D, k: String) -> String:
	if met(m, k):
		return "met"
	if m.purse.mine().bag.any(func(q): return q.k == k):
		return "bag"
	return "" if Fish.KINDS.has(k) else "sold" if k in m.purse.mine().known else "gave" if m.hall.known() and m.me.who in m.hall.who(k) else ""
## The museum's side of it.
static func stamp(m: Node3D, k: String) -> String:
	var h: Hall = m.hall
	if h.gift().get("l", []).any(func(q): return q[0] == k):
		return "박물관에 맡기는 중이에요"
	if not h.known():
		return "박물관 소식은 섬에 닿으면 알 수 있어요"
	if h.has(k):
		return "박물관에는 %s 맡긴 것이 있어요" % Talk.subject(Hall.names(h.who(k), m.NAMES)) if h.who(k) else "박물관에 하나 있어요"
	return "박물관에는 아직 없어요" if h.wants(k) else ""

static func draw(b: Book) -> void:
	var m: Node3D = b.main
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	FolkPages.fold(p)
	var l := list()
	var got := l.filter(func(k): return met(m, k)).size()
	var x := 44.
	for s in PARTS:
		b._press(p, PARTS[s], Rect2(x, 36, 112, 50), func(): part = s; b.sel = 0; b.draw_all(), s == part).name = "Part_" + s
		x += 118.
	b._words(p, "%d가지 가운데 %d가지" % [l.size(), got], Rect2(404, 50, 222, 32), 20, Book.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.sel = clampi(b.sel, 0, l.size() - 1)
	var leaf := b.sel / SHEET
	if l.size() > SHEET:
		var of_ := ceili(l.size() / float(SHEET))
		b._press(p, "‹", Rect2(470, 700, 40, 40), func(): b.sel = maxi(0, leaf - 1) * SHEET; b.draw_all(), false, leaf > 0)
		b._words(p, "%d / %d" % [leaf + 1, of_], Rect2(512, 706, 64, 30), 19, Book.SOFT, true)
		b._press(p, "›", Rect2(578, 700, 40, 40), func(): b.sel = mini(of_ - 1, leaf + 1) * SHEET; b.draw_all(), false, leaf < of_ - 1)
	for n in range(leaf * SHEET, mini(l.size(), (leaf + 1) * SHEET)):
		var i := n % SHEET
		var k: String = l[n]
		var c := b._cell(p, Rect2(44 + (i % ROW) * 118, 112 + (i / ROW) * 122, 110, 114), n == b.sel, func(): b.sel = n; b.draw_all())
		var seen := had(m, k) != ""
		picture(b, c, k, Rect2(10, 4, 90, 80), seen)
		b._words(c, Goods.about(k).name if seen else place(k).get_slice(" 어디", 0), Rect2(0, 84, 110, 24), 16 if (Goods.about(k).name if seen else place(k)).length() < 8 else 14, Book.INK if seen else Book.SOFT, true)
	var k: String = l[b.sel]
	var how := had(m, k)
	var fish := Fish.KINDS.has(k)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", b._style(Book.CELL, 150))
	disc.position = Vector2(855, 56)
	disc.size = Vector2(300, 300)
	p.add_child(disc)
	picture(b, p, k, Rect2(860, 61, 290, 290), how != "")
	var when := "%s · %s" % [months(k), hours(k)] if fish else "해가 진 뒤에" if Bug.KINDS.has(k) and Bug.KINDS[k].night else "낮 동안" if Bug.KINDS.has(k) else ""
	if how:
		b._words(p, Goods.about(k).name, Rect2(700, 372, 610, 62), 48, Book.INK, true, true)
		b._words(p, Fish.SEE[k] if fish else Goods.about(k).say, Rect2(700, 442, 610, 36), 22, Book.INK, true)
		var o: Dictionary = Kst.date(int(m.purse.mine().met[k])) if how == "met" and not fish else {}
		b._words(p, "내가 만난 가장 큰 것 %.1f cm" % m.purse.mine().best[k] if how == "met" and fish else "%d월 %d일에 처음 만났어요" % [o.month, o.day] if how == "met"
			else {bag = "가방에 가지고 있어요", sold = "예전에 만난 적이 있어요", gave = "예전에 박물관에 맡겼어요"}[how], Rect2(700, 490, 610, 34), 23, Book.PERS, true)
		b._words(p, place(k) + (" · " + when if when else ""), Rect2(700, 532, 610, 34), 21, Book.SOFT, true)
	else:
		b._words(p, "아직 만나지 못했어요", Rect2(700, 372, 610, 62), 40, Book.INK, true, true)
		b._words(p, (where(k) + "에서 그림자가 지나간 것 같아요." if Fish.KINDS[k].has("water") else where(k) + " 볼 수 있대요.") if fish else place(k) + ("에서 소리가 난 것 같아요." if Bug.KINDS.has(k) else "에 있을 것 같아요."), Rect2(700, 442, 610, 36), 23, Book.SOFT, true)
	b._words(p, stamp(m, k), Rect2(700, 566, 610, 34), 21, Book.SOFT, true)
	if fish:
		var now := Fish.out(k, Kst.date().month, m.sea.hour())
		b._words(p, "지금 나와 있어요" if now else "지금은 쉬고 있어요. 급할 것 없어요", Rect2(700, 616, 610, 32), 20, Book.BLUE if now else Book.SOFT, true)
	b._words(p, "Tab을 누르면 접어요", Rect2(48, 712, 400, 32), 19, Book.SOFT)
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
static func picture(b: Book, p: Control, k: String, r: Rect2, mine: bool) -> void:
	var t := b._pic(p, ("fish:" if Fish.KINDS.has(k) else "find:") + k, r)
	if not mine:
		t.self_modulate = Color(.0, .0, .0, .22)
