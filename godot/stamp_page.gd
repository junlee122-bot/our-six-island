class_name StampPage extends RefCounted
## The notebook's page of what you have done (stamps.gd). Six leaves of ten; beside them what you did last and the one you would like to do next, or the one you touched.
static var group := 0
static var pick := "" # a stamp, or "10" for what ten of them brought
static var just := [] # new on this visit
static var drawn := false

static func fresh(b: Book) -> void: # the notebook is opened, or turned to another page
	group = 0
	pick = ""
	drawn = false
	just = b.main.stamps.mine().get("new", []).duplicate() if b.main.stamps else []
	for id in just:
		if id.begins_with("S"):
			group = Stamps.about(id).get("g", 0)
			break
static func ink(g: int) -> Color:
	return Color(Stamps.words().groups[g][1])
static func art(p: Control, id: String, done: bool, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	var at := "res://stamps/%s%s.png" % [id, "" if done else "-dots"]
	t.texture = load(at) if ResourceLoader.exists(at) else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = r.position
	t.size = r.size
	p.add_child(t)
	t.size = r.size
	if id != "leaf":
		t.modulate = ink(Stamps.about(id).g)
		if not done:
			t.modulate.a = .8
		t.pivot_offset = r.size / 2.
		t.rotation = deg_to_rad((int(id.substr(1)) * 37 % 11 - 5) * 1.1) if done else 0. # no hand sets every stamp down straight
	return t
static func day(b: Book, q: Array) -> String:
	if q[0] < 0:
		return "예전 기록에서 찾았어요"
	var o: Dictionary = Kst.date(q[0])
	return "%d년 %d월 %d일%s" % [o.year, o.month, o.day, " · 예전 기록에서" if q[1] else ""]

static func draw(b: Book) -> void:
	var s: Stamps = b.main.stamps
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	FolkPages.fold(p)
	var got: Dictionary = s.mine().get("got", {})
	b._words(p, "내가 해 본 일", Rect2(48, 28, 330, 60), 42, Book.INK, false, true)
	b._words(p, "도장 %d개" % s.count(), Rect2(430, 46, 194, 36), 25, Book.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var gs: Array = Stamps.words().groups
	var c := ink(group)
	b._press(p, "‹", Rect2(48, 104, 48, 48), func(): group = posmod(group - 1, gs.size()); pick = ""; b.draw_all()).name = "Back"
	b._press(p, "›", Rect2(576, 104, 48, 48), func(): group = posmod(group + 1, gs.size()); pick = ""; b.draw_all()).name = "On"
	b._words(p, gs[group][0], Rect2(104, 104, 464, 36), 27, c, true)
	for i in gs.size():
		FolkPages.plate(b, p, Rect2(336 - gs.size() * 11 + i * 22 + (3 if i != group else 0), 144 + (3 if i != group else 0), 12 if i == group else 6, 12 if i == group else 6), ink(i) if i == group else Color(ink(i), .5), 6)
	var l: Array = Stamps.words().l.filter(func(q): return q.g == group)
	for i in l.size():
		var q: Dictionary = l[i]
		var r := Rect2(44 + (i % 5) * 118, 174 + (i / 5) * 156, 110, 148)
		var done: bool = got.has(q.id)
		var can: bool = q.has("how") and s.ready(q.id)
		var k := b._cell(p, r, pick == q.id, func(): pick = "" if pick == q.id else q.id; b.draw_all())
		k.name = q.id
		if can or done:
			var t := art(k, q.id, done, Rect2(7, 4, 96, 96))
			if done and q.id in just:
				if not drawn and not Prefs.now.calm: # pressed down, once
					t.scale = Vector2.ONE * 1.5
					t.modulate.a = 0.
					var w := t.create_tween().set_parallel()
					w.tween_property(t, "scale", Vector2.ONE, .2).set_delay(.25 + .16 * i).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
					w.tween_property(t, "modulate:a", 1., .14).set_delay(.25 + .16 * i)
				FolkPages.dot(k, Vector2(98, 12), 6.)
		else: # not to be had yet: the corner is folded down
			var ear := Ear.new()
			ear.size = r.size
			k.add_child(ear)
		if s.mine().get("wish", "") == q.id:
			b._words(k, "다음에", Rect2(6, 4, 60, 22), 15, Book.PERS)
		b._words(k, two(q.name), Rect2(2, 102, 106, 42), 16, Book.INK if done else Book.SOFT if can else Color("#a2937a"), true)
	drawn = true
	# what so many of them bring. Nothing is missed by not hurrying: it waits
	var had: bool = s.gift(10)
	var pad := FolkPages.plate(b, p, Rect2(44, 508, 580, 168), Color("#f5ecd6"), 22)
	art(pad, "leaf", true, Rect2(26, 12, 76, 146)).self_modulate = Color.WHITE if had else Color(.0, .0, .0, .16)
	if had:
		b._words(pad, "잎맥 책갈피", Rect2(124, 26, 300, 40), 30, Book.INK, false, true)
		var at: String = s.leaf()
		b._words(pad, "‘%s’ 쪽에 꽂혀 있어요" % name_of(at) if at else "아직 어디에도 꽂지 않았어요", Rect2(124, 72, 300, 30), 20, Book.SOFT)
		b._press(pad, "닫기" if pick == "10" else "열어 보기", Rect2(414, 56, 142, 54), func(): pick = "" if pick == "10" else "10"; b.draw_all(), pick != "10").name = "Gift"
		if "10" in just and pick != "10":
			FolkPages.dot(pad, Vector2(548, 60), 8.)
	else:
		b._words(pad, "열 개가 모이면 하나 드려요", Rect2(124, 34, 430, 34), 24, Book.INK)
		b._words(pad, "어느 쪽 것이든 열 개면 돼요. 서두를 것 없어요.", Rect2(124, 76, 430, 30), 19, Book.SOFT)
		for i in 10:
			FolkPages.plate(b, pad, Rect2(124 + i * 27, 118, 16, 16), c if i < s.count() else Color("#e3d6b6"), 8)
	b._words(p, "Tab을 누르면 접어요", Rect2(48, 712, 400, 32), 19, Book.SOFT)
	if pick == "10" and had:
		_leaf(b, p, s)
	elif pick and pick != "10":
		_one(b, p, s, Stamps.about(pick))
	else:
		_last(b, p, s, got)
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	s.seen()

## A name of two lines is broken between two words, never inside one.
static func two(n: String) -> String:
	if n.length() < 7:
		return n
	var best := n
	var by := 99
	for i in n.length():
		if n[i] == " " and absi(i * 2 + 1 - n.length()) < by:
			by = absi(i * 2 + 1 - n.length())
			best = n.substr(0, i) + "\n" + n.substr(i + 1)
	return best
static func name_of(k: String) -> String:
	for q in FolkPages.TABS:
		if q[0] == k:
			return q[1]
	return ""
## Nothing is touched: the last three, and the one you have a mind to do.
static func _last(b: Book, p: Control, s: Stamps, got: Dictionary) -> void:
	var l := got.keys().filter(func(id): return not Stamps.about(id).is_empty()) # as they came
	l.reverse()
	b._words(p, "얼마 전에 해 본 일", Rect2(716, 104, 500, 40), 28, Book.INK, false, true)
	if l.is_empty():
		b._words(p, "섬을 걷다 보면 여기에 하나씩 찍혀요. 정해진 차례는 없어요.", Rect2(716, 166, 560, 60), 21, Book.SOFT)
	for i in mini(3, l.size()):
		var y := 158. + i * 128
		art(p, l[i], true, Rect2(716, y, 108, 108))
		b._words(p, Stamps.about(l[i]).name, Rect2(846, y + 10, 440, 34), 25, Book.INK)
		b._words(p, Stamps.about(l[i]).get("did", ""), Rect2(846, y + 44, 450, 28), 19, Book.SOFT)
		b._words(p, day(b, got[l[i]]), Rect2(846, y + 72, 440, 26), 17, Book.PERS)
	var w: String = s.mine().get("wish", "")
	FolkPages.plate(b, p, Rect2(712, 556, 584, 3), Book.RULE, 1)
	b._words(p, "다음에 해 보고 싶은 것", Rect2(716, 574, 500, 36), 24, Book.INK, false, true)
	if w and Stamps.about(w).has("how") and s.ready(w):
		art(p, w, false, Rect2(716, 616, 92, 92))
		b._words(p, Stamps.about(w).name, Rect2(830, 624, 440, 32), 23, Book.INK)
		b._words(p, Stamps.about(w).how, Rect2(830, 660, 460, 28), 19, Book.SOFT)
	else:
		b._words(p, "왼쪽에서 하나 골라 두면 여기에 적혀요. 안 골라도 괜찮아요.", Rect2(716, 622, 570, 30), 19, Book.SOFT)
static func _one(b: Book, p: Control, s: Stamps, q: Dictionary) -> void:
	var got: Array = s.mine().get("got", {}).get(q.id, [])
	var folded: bool = not (q.has("how") and s.ready(q.id)) and got.is_empty()
	var disc := FolkPages.plate(b, p, Rect2(898, 90, 210, 260) if folded else Rect2(868, 84, 270, 270), Book.CELL, 22 if folded else 135)
	b._words(p, q.name, Rect2(700, 370, 610, 60), 42, Book.INK, true, true)
	if folded:
		var ear := Ear.new()
		ear.size = disc.size
		disc.add_child(ear)
		b._words(p, "이 칸은 아직 접어 두었어요.", Rect2(700, 446, 610, 34), 23, Book.INK, true)
		b._words(p, "섬 서버에 닿은 날에 펴져요." if q.has("how") else "섬에 그 일이 생기면 펴질 거예요. 지금은 할 수 없어요.", Rect2(700, 486, 610, 34), 20, Book.SOFT, true)
		return
	art(disc, q.id, not got.is_empty(), Rect2(28, 28, 214, 214))
	if got:
		b._words(p, q.get("did", ""), Rect2(700, 442, 610, 34), 23, Book.INK, true)
		b._words(p, day(b, got), Rect2(700, 482, 610, 30), 20, Book.PERS, true)
		return
	b._words(p, q.how, Rect2(700, 446, 610, 34), 23, Book.INK, true)
	b._words(p, q["or"], Rect2(700, 488, 610, 34), 20, Book.SOFT, true)
	var on: bool = s.mine().get("wish", "") == q.id
	b._press(p, "다음에 해 볼 것에서 빼기" if on else "다음에 해 볼래요", Rect2(860, 556, 286, 56), func(): s.wish(q.id); b.draw_all(), not on).name = "Wish"
static func _leaf(b: Book, p: Control, s: Stamps) -> void:
	var t := art(p, "leaf", true, Rect2(716, 110, 210, 420))
	t.pivot_offset = t.size / 2.
	t.rotation = .1
	b._words(p, "잎맥 책갈피", Rect2(956, 130, 340, 60), 42, Book.INK, false, true)
	b._words(p, "꽂아 둔 쪽은 Tab을 누르면 바로 펴져요. 언제든 옮기거나 빼도 돼요.", Rect2(956, 200, 330, 100), 21, Book.SOFT)
	b._words(p, "어느 쪽에 꽂을까요?", Rect2(956, 306, 330, 34), 23, Book.INK)
	var at := s.leaf()
	for i in FolkPages.TABS.size():
		var k: String = FolkPages.TABS[i][0]
		b._press(p, FolkPages.TABS[i][1], Rect2(956 + (i % 3) * 112, 350 + (i / 3) * 62, 104, 52), func(): s.lay(k); b.draw_all(), k == at).name = "Lay_" + k
	b._press(p, "빼 두기", Rect2(1068, 474, 216, 52), func(): s.lay(""); b.draw_all(), false, at != "").name = "Lay_"
	b._words(p, "나세라에게 보여 줄 수도 있어요." if s.asks("nasera") else "", Rect2(716, 596, 580, 30), 20, Book.PERS, true)

## The corner of a leaf folded over what is not there yet.
class Ear extends Control:
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := size.x * .46
		var a := Vector2(size.x - w, -1.)
		var b := Vector2(size.x + 1., w)
		draw_colored_polygon([a - Vector2(2., 1.), Vector2(size.x + 3., -3.), b + Vector2(2., 2.)], Book.PAGE) # what was there before it was folded
		draw_colored_polygon([a + Vector2(-3., 4.), b + Vector2(-2., 5.), Vector2(size.x - w - 1., w + 6.)], Color(.45, .34, .16, .1))
		draw_colored_polygon([a, b, Vector2(size.x - w, w)], Color("#ded0ac"))
		draw_polyline([a, Vector2(size.x - w, w), b], Color("#c9b88d"), 1.5, true)
