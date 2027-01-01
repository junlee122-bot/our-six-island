class_name SeedPage extends RefCounted
## 이달의 씨앗: everything that is sown now, with the day it will be ripe; below it what comes later in the year, and from when. A handful of compost, and the hoe for whoever put it off.
const SEASON := {spring = "봄", summer = "여름", autumn = "가을", winter = "겨울"}
static func when(k: String) -> String:
	if not Play.CROPS[k].has("when"):
		return "일 년 내내"
	return "·".join(Play.CROPS[k].when.map(func(t): return SEASON[t]))
## The last day on which it can be sown this time.
static func until(k: String, d := Purse.day()) -> int:
	while Field.season(k, d + 1):
		var o := Kst.date(d + 1)
		d = Kst.number(o.year + o.month / 12, o.month % 12 + 1, 1) - 1
	return d
static func rows(k: String) -> Array: # what there is to know before paying
	var c: Dictionary = Play.CROPS[k]
	var d := Purse.day()
	return ["심는 철  %s" % when(k) + (" · %s까지" % Field.date(until(k)) if c.has("when") else ""),
		"오늘 심으면 %s 새벽에 %d개" % [Field.date(d + c.days), c.n] + ", 물을 주면 하나 더",
		"한 번 심으면 %d일마다 또 열려요" % c.again if c.again else "먹지 않고 보거나 선물하는 꽃이에요" if c.has("flower") else "거두면 빈 흙으로 돌아가요",
		"철이 지나도 심어 둔 것은 한 번 꼭 거둘 수 있어요" if c.has("when") else "하나를 팔면 %d범" % Goods.about(k).sell]

static func draw(b: Book) -> void:
	var m: Node3D = b.main
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	FolkPages.fold(p)
	b._words(p, "이달의 씨앗", Rect2(48, 34, 380, 60), 46, Book.INK, false, true)
	b._money(p, Rect2(380, 52, 244, 40))
	var l := Play.on_sale()
	b.sel = clampi(b.sel, 0, l.size() - 1)
	for i in l.size():
		var k: String = l[i]
		var c := b._cell(p, Rect2(44 + (i % 6) * 98, 106 + (i / 6) * 138, 92, 130), i == b.sel, func(): b.sel = i; b.draw_all())
		b._pic(c, "good:" + k, Rect2(7, 2, 78, 78))
		b._words(c, Goods.about(k).name if k != "compost" else "거름", Rect2(0, 78, 92, 24), 16, Book.INK, true)
		b._words(c, "%d범" % Play.cost(k), Rect2(0, 101, 92, 24), 16, Book.BLUE, true)
	var y := 106 + ceili(l.size() / 6.) * 138 + 12
	var next: Array = Play.CROPS.keys().filter(func(k): return not k in l)
	next.sort_custom(func(a, c): return Field.next(a) < Field.next(c))
	if next:
		b._words(p, "철이 오면 들어와요", Rect2(48, y, 400, 30), 21, Book.SOFT)
		for i in mini(next.size(), 6):
			var c := b._cell(p, Rect2(44 + i * 98, y + 34, 92, 112), false)
			var t := b._pic(c, "good:" + next[i], Rect2(15, 2, 62, 62))
			t.modulate = Color(1, 1, 1, .55)
			b._words(c, Goods.about(next[i]).name, Rect2(0, 64, 92, 22), 15, Book.SOFT, true)
			b._words(c, Field.date(Field.next(next[i])) + "부터", Rect2(0, 86, 92, 22), 13, Book.SOFT, true)
	if not m.play.field.page().hoe:
		b._words(p, "줄 맞춰 심는 작은 밭은 어떠세요?", Rect2(48, 690, 340, 30), 19, Book.SOFT)
		b._press(p, "괭이 받기", Rect2(470, 678, 154, 50), func(): m.play.field.get_hoe(); b.draw_all())
	var k: String = l[b.sel]
	var g: Dictionary = Goods.about(k)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", b._style(Book.CELL, 130))
	disc.position = Vector2(875, 40)
	disc.size = Vector2(260, 260)
	p.add_child(disc)
	b._pic(p, "good:" + k, Rect2(880, 45, 250, 250))
	b._words(p, g.name, Rect2(700, 310, 610, 62), 46, Book.INK, true, true)
	var say: Array = rows(k) if k != "compost" else ["다 자라기 전에 한 포기에 한 번", "그 포기에는 조금 특이한 것이 꼭 열려요", "개수와 값은 그대로예요", "찾은 모양은 그웬이 무늬로 옮겨 줘요"]
	for i in say.size():
		b._words(p, say[i], Rect2(720, 384 + i * 36, 570, 34), 22, Book.INK if i < 3 else Book.SOFT, true)
	b._words(p, "가방에 %d봉" % m.play.have(Play.packet(k)) if k != "compost" else "가방에 %d줌" % m.play.have(k), Rect2(700, 540, 610, 30), 20, Book.SOFT, true)
	b._press(p, "%d범에 사기" % Play.cost(k), Rect2(880, 584, 250, 62), func():
		m.play.buy(k)
		b.draw_all(), true, m.purse.mine().beom >= Play.cost(k) and m.purse.fits(Play.packet(k)))
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
