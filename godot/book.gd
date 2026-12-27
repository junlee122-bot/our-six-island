class_name Book extends Control
## The paper notebook. It opens on your bag, on a shopkeeper's counter, or beside you as a page of clothes while you stand
## before the mirror and try them on. The island never stops behind it.
const PAGE := Color("#fbf4e4")
const CELL := Color("#f0e6cb")
const INK := Color("#3a322b")
const SOFT := Color("#7d7164")
const BLUE := Color("#27696f") # "do this"
const PERS := Color("#e2703a") # "look here"
const RULE := Color("#dccfae")
const SLOTS := {top = "윗옷", bottom = "아래옷", shoes = "신발"}
const RAILS := {all = "전부", winter = "겨울옷", summer = "여름옷", always = "사계절", friends = "친구 옷"}
const SAID := {
	sold = ["어머, 물이 좋네요. 값은 여기요. 손은 차지 않으세요?", "고맙습니다. 손님이 주신 건 허투루 두지 않아요. 절대로요, 후후.", "이 아이는 오늘 저녁 등불 아래 둘게요."],
	bought = {makima = ["잘 골랐어요. 오래 입어 주는 거예요. 이건 약속이에요.", "네, 그 옷이요. 처음부터 그걸 고를 줄 알았어요."], thresh = ["잘 고르셨어요. 물건도 손님을 고른 것 같네요, 후후."]},
	left = {makima = ["안 사도 괜찮아요. 대신 또 와서 입어 봐요. 약속."], thresh = ["구경만 하셔도 좋아요. 얼굴은 외워 두었으니까요, 후후."]}}
var main: Node3D
var mode := "" # bag, sell, clothes, goods, wardrobe
var studio := Studio.new()
var stage := Control.new() # laid out for 1600 × 900, then scaled
var sel := 0
var slot := "top"
var rail := "all"
var trial := {} # slot -> id, worn but not paid for
var done := false # something was bought or sold on this visit
var scroll: ScrollContainer
var at := 0

func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	stage.size = Vector2(1600, 900)
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(stage)
	add_child(studio)
	visible = false

func mirror() -> bool: # you turn to face yourself
	return visible and mode in ["clothes", "goods", "wardrobe"]
func shop() -> bool:
	return visible and mode in ["sell", "clothes", "goods"]
func _process(_dt: float) -> void:
	if visible:
		var k := minf(size.x / 1600., size.y / 900.)
		stage.scale = Vector2(k, k)
		stage.position = Vector2(0. if mirror() else (size.x - 1600. * k) / 2., (size.y - 900. * k) / 2.)

func open(m: String) -> void:
	mode = m
	sel = 0
	at = 0
	trial = {}
	done = false
	rail = "all"
	visible = true
	draw_all()
	stage.modulate.a = 0.
	var t := create_tween()
	t.tween_property(stage, "modulate:a", 1., .16)

func close() -> void:
	if not visible:
		return
	visible = false
	if trial:
		main.put_on(main.me)
	trial = {}
	main.purse.last = []
	main.keep()
	main.book_closed(mode, done)

# ---- small pieces
func _words(p: Control, t: String, r: Rect2, px: int, c := INK, center := false, title := false) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", main.hud.sign_font if title else main.hud.ui)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.text = t
	l.position = r.position
	l.size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if r.size.y > px * 1.9 else TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(l)
	return l
func _style(c: Color, rad: int, edge := Color.TRANSPARENT, w := 0) -> StyleBoxFlat:
	var s: StyleBoxFlat = Hud.flat(c, rad, Vector2(8, 4))
	if w:
		s.border_color = edge
		s.set_border_width_all(w)
	return s
func _press(p: Control, t: String, r: Rect2, act: Callable, strong := false, able := true) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.text = t
	b.disabled = not able
	b.add_theme_font_override("font", main.hud.ui)
	b.add_theme_font_size_override("font_size", 23)
	var c := BLUE if strong else CELL
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, _style(c if k == "normal" else c.lightened(.1) if k == "hover" and strong else Color("#efe6d2") if k == "disabled" else c.darkened(.06), 26))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Color.WHITE if strong else INK)
	b.add_theme_color_override("font_disabled_color", Color("#a99c86"))
	b.position = r.position
	b.size = r.size
	b.pressed.connect(act)
	p.add_child(b)
	return b
func _sheet(r: Rect2) -> Panel:
	var p := Panel.new()
	var s := _style(PAGE, 26)
	s.shadow_color = Color(.1, .07, .03, .3)
	s.shadow_size = 18
	s.shadow_offset = Vector2(0, 7)
	p.add_theme_stylebox_override("panel", s)
	p.position = r.position
	p.size = r.size
	stage.add_child(p)
	return p
func _pic(p: Control, key: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = studio.icon(key)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.position = r.position
	t.size = r.size
	t.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(t)
	return t
func _cell(p: Control, r: Rect2, on: bool, act := Callable()) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.position = r.position
	b.custom_minimum_size = r.size
	b.size = r.size
	b.disabled = not act.is_valid()
	b.mouse_filter = MOUSE_FILTER_PASS
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, _style(Color("#fffaf0") if on else CELL.lightened(.25) if k == "hover" else CELL, 16, PERS, 4) if on else _style(CELL.lightened(.25) if k == "hover" else CELL, 16))
	if act.is_valid():
		b.pressed.connect(act)
	p.add_child(b)
	return b
func _money(p: Control, r: Rect2) -> void:
	_words(p, "%s범" % Purse.num(main.purse.mine().beom), r, 26, BLUE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

# ---- pages
func draw_all() -> void:
	if scroll:
		at = scroll.scroll_vertical
	scroll = null
	for q in stage.get_children():
		stage.remove_child(q)
		q.queue_free()
	if mode in ["bag", "sell"]:
		_bag()
	else:
		_clothes()

func _bag() -> void:
	var m: Dictionary = main.purse.mine()
	var p := _sheet(Rect2(130, 70, 1340, 760))
	var fold := ColorRect.new()
	fold.color = Color(.55, .43, .22, .16)
	fold.position = Vector2(668, 0)
	fold.size = Vector2(4, 760)
	fold.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(fold)
	_words(p, "가방" if mode == "bag" else "등불 잡화점", Rect2(48, 34, 380, 60), 46, INK, false, true)
	_money(p, Rect2(380, 52, 244, 40))
	sel = clampi(sel, 0, maxi(0, m.bag.size() - 1))
	for i in Purse.POCKETS:
		var r := Rect2(48 + (i % 6) * 97.5, 132 + (i / 6) * 97.5, 86, 86)
		if i < m.bag.size():
			var q: Dictionary = m.bag[i]
			var b := _cell(p, r, i == sel, func(): sel = i; draw_all())
			_pic(b, "fish:" + q.k, Rect2(5, 5, 76, 72))
			if q.n > 1:
				var n := _words(b, str(q.n), Rect2(0, 56, 80, 28), 21)
				n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				n.add_theme_color_override("font_outline_color", PAGE)
				n.add_theme_constant_override("outline_size", 7)
		else:
			_cell(p, r, false)
	_words(p, "%d칸 가운데 %d칸" % [Purse.POCKETS, m.bag.size()], Rect2(48, 540, 400, 32), 22, SOFT)
	if mode == "bag":
		_words(p, "Tab을 누르면 접어요", Rect2(48, 690, 400, 32), 19, SOFT)
	else:
		var fish := 0
		var sum := 0
		for q in m.bag:
			fish += q.n
			sum += Purse.worth(q.k) * q.n
		_press(p, "모두 팔기 · %d마리 %s범" % [fish, Purse.num(sum)], Rect2(48, 600, 400, 54), _sell_all, false, fish > 0)
		_press(p, "방금 판 것 돌려받기", Rect2(48, 668, 300, 54), _undo, false, not main.purse.last.is_empty())
	if m.bag.is_empty():
		_words(p, "아직 비어 있어요" if not done else "다 팔았어요", Rect2(700, 300, 610, 60), 38, INK, true, true)
		_words(p, "물가에서 낚시를 하면 여기에 담겨요." if not done else "빈 가방은 발걸음이 가벼워요.", Rect2(700, 366, 610, 40), 23, SOFT, true)
	else:
		var q: Dictionary = m.bag[sel]
		var k: Dictionary = Fish.KINDS[q.k]
		var disc := Panel.new()
		disc.add_theme_stylebox_override("panel", _style(CELL, 150))
		disc.position = Vector2(855, 56)
		disc.size = Vector2(300, 300)
		p.add_child(disc)
		_pic(p, "fish:" + q.k, Rect2(860, 61, 290, 290))
		_words(p, k.name, Rect2(700, 372, 610, 62), 48, INK, true, true)
		_words(p, k.say, Rect2(720, 444, 570, 36), 23, INK, true)
		var knows: bool = q.k in m.known or mode == "sell"
		_words(p, "가장 큰 것 %.1f cm%s" % [q.cm, " · 잡화점에 팔면 %s범" % Purse.num(k.sell) if knows else ""], Rect2(700, 488, 610, 34), 21, SOFT, true)
		if mode == "bag":
			_press(p, "꺼내 들기", Rect2(905, 560, 200, 60), func(): main.hold_up(q.k, q.cm), true)
		else:
			if q.n > 1:
				_press(p, "하나 팔기", Rect2(795, 560, 190, 60), func(): _sell(1), true)
				_press(p, "%d마리 다 팔기" % q.n, Rect2(1000, 560, 220, 60), func(): _sell(q.n))
			else:
				_press(p, "팔기", Rect2(905, 560, 200, 60), func(): _sell(1), true)
	_press(p, "×", Rect2(1262, 24, 52, 52), close)

func _sell(n: int) -> void:
	var got: int = main.purse.sell(sel, n)
	if got > 0:
		done = true
		main.hud.gain("+%s범" % Purse.num(got))
		main.keep()
	draw_all()
func _sell_all() -> void:
	var sum := 0
	while main.purse.mine().bag:
		sum += main.purse.sell(0, main.purse.mine().bag[0].n)
	if sum:
		done = true
		main.purse.last = [] # many things at once cannot be taken back one by one
		main.hud.gain("+%s범" % Purse.num(sum))
		main.keep()
	draw_all()
func _undo() -> void:
	if main.purse.undo():
		main.hud.gain("돌려받았어요")
		main.keep()
	draw_all()

## What is on the rack for this slot.
func rack() -> Array:
	var g := Figure.rail()
	var now := Purse.season()
	var order := [now] + ["winter", "summer", "always"].filter(func(k): return k != now)
	var l := []
	match mode:
		"goods":
			return Purse.today(Purse.day()).map(func(k): return [g[k].slot, k])
		"wardrobe":
			l = [main.me.who]
			for k in main.purse.mine().own:
				if str(k).begins_with(slot + ":"):
					l.append(str(k).get_slice(":", 1))
		_:
			for s in order:
				if rail in ["all", s]:
					l += g.keys().filter(func(k): return g[k].slot == slot and g[k].season == s)
			if rail in ["all", "friends"]:
				l += main.FRIENDS.filter(func(k): return k != main.me.who)
	return l.map(func(k): return [slot, k])

func called(s: String, id: String) -> String:
	if Figure.rail().has(id):
		return Figure.rail()[id].name
	return "%s 입고 온 %s" % ["내가" if id == main.me.who else main.NAMES[id] + ("이" if (main.NAMES[id].unicode_at(main.NAMES[id].length() - 1) - 0xAC00) % 28 else "가"), SLOTS[s]]

func _clothes() -> void:
	var p := _sheet(Rect2(48, 44, 724, 812))
	_words(p, {clothes = "보송 옷집", goods = "오늘 들어온 옷", wardrobe = "내 옷장"}[mode], Rect2(40, 26, 380, 60), 44, INK, false, true)
	_money(p, Rect2(380, 42, 230, 40))
	_press(p, "×", Rect2(646, 24, 52, 52), close)
	var y := 100
	if mode != "goods":
		var x := 40
		for k in SLOTS:
			_press(p, SLOTS[k], Rect2(x, y, 118, 46), func(): slot = k; at = 0; scroll = null; draw_all(), k == slot)
			x += 128
		y += 58
	else:
		_words(p, "하루에 네 벌, 새벽 다섯 시에 바뀌어요. 여기 없는 옷도 옷집에는 늘 있어요.", Rect2(40, y - 6, 640, 30), 18, SOFT)
		y += 36
	if mode == "clothes":
		var x := 40
		for k in RAILS:
			var b := _press(p, RAILS[k], Rect2(x, y, 118, 38), func(): rail = k; at = 0; scroll = null; draw_all())
			b.add_theme_font_size_override("font_size", 18)
			if k == rail:
				for q in ["normal", "hover"]:
					b.add_theme_stylebox_override(q, _style(PAGE, 19, PERS, 3))
			x += 126
		y += 52
	var foot := 96 if mode == "wardrobe" else 24
	scroll = ScrollContainer.new()
	scroll.position = Vector2(32, y)
	scroll.size = Vector2(672, 812 - y - foot)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 10
	bar.add_theme_stylebox_override("scroll", _style(CELL, 5))
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(k, _style(RULE.darkened(.12), 5))
	var l := rack()
	var grid := Control.new()
	var cols := 4 if mode != "goods" else 2
	var w := 152. if cols == 4 else 310.
	var h := 204. if cols == 4 else 290.
	grid.custom_minimum_size = Vector2(652, ceilf(l.size() / float(cols)) * (h + 12) + 8)
	scroll.add_child(grid)
	for i in l.size():
		var s: String = l[i][0]
		var id: String = l[i][1]
		var on: bool = trial.get(s, main.me[s]) == id
		var b := _cell(grid, Rect2(8 + (i % cols) * (w + 10), 4 + (i / cols) * (h + 12), w, h), on, func(): _try(s, id))
		_pic(b, s + ":" + id, Rect2(10, 8, w - 20, h - 84))
		_words(b, called(s, id), Rect2(3, h - 78, w - 6, 46), 16, INK, true)
		var got: bool = main.purse.has(s, id)
		if mode != "wardrobe":
			_words(b, "옷장에 있음" if got else "%s범" % Purse.num(Purse.price(s, id)), Rect2(6, h - 32, w - 12, 26), 17, SOFT if got else BLUE, true)
	_scroll_to.call_deferred(scroll, at)
	if mode == "wardrobe":
		_words(p, "시험판이라 다른 친구로도 놀아 볼 수 있어요", Rect2(40, 728, 460, 28), 17, SOFT)
		_press(p, "이전", Rect2(40, 756, 84, 42), func(): _swap(-1))
		_words(p, "지금은 " + main.NAMES[main.me.who], Rect2(130, 762, 150, 34), 21, INK, true)
		_press(p, "다음", Rect2(286, 756, 84, 42), func(): _swap(1))
		_press(p, "처음 옷으로", Rect2(520, 756, 164, 42), _first)
		return
	_receipt()

func _scroll_to(s: ScrollContainer, v: int) -> void:
	if is_instance_valid(s):
		s.scroll_vertical = v

## At the lower right, beside the mirror: what you have on that is not yours yet.
func _receipt() -> void:
	var want := {}
	for s in trial:
		if not main.purse.has(s, trial[s]):
			want[s] = trial[s]
	var h := 128 + 50 * want.size() if want else 118
	var p := _sheet(Rect2(1130, 856 - h, 430, h))
	if want.is_empty():
		_words(p, "옷을 누르면 바로 입어 볼 수 있어요.\n값은 살 때만 내요.", Rect2(26, 26, 380, 70), 21, SOFT, true)
		return
	var y := 20
	for s in want:
		_words(p, called(s, want[s]), Rect2(26, y + 6, 240, 32), 20)
		_words(p, Purse.num(Purse.price(s, want[s])), Rect2(250, y + 6, 100, 32), 20, SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var b := _press(p, "벗기", Rect2(360, y + 2, 52, 36), func(): _try(s, main.me[s]))
		b.add_theme_font_size_override("font_size", 15)
		y += 50
	var sum: int = main.purse.cost(want)
	var short: int = sum - main.purse.mine().beom
	_press(p, "%s범에 사기" % Purse.num(sum) if short <= 0 else "%s범 모자라요" % Purse.num(short), Rect2(26, y + 14, 380, 62), _pay, true, short <= 0)

func _try(s: String, id: String) -> void:
	if mode == "wardrobe":
		main.me[s] = id
		main.twirl(func(): main.put_on({s: id}))
		main.keep()
	else:
		if id == main.me[s]:
			trial.erase(s)
		else:
			trial[s] = id
		main.twirl(func(): main.put_on({s: id}))
	draw_all()

func _pay() -> void:
	var sum: int = main.purse.buy(trial)
	if sum < 0:
		return
	for s in trial: # you walk out in what you bought
		main.me[s] = trial[s]
	trial = {}
	done = true
	main.hud.gain("-%s범" % Purse.num(sum))
	main.P.fig.smile = 2.
	main.twirl(Callable())
	main.keep()
	draw_all()

func _swap(step: int) -> void:
	var l: Array = main.FRIENDS
	main.become(l[posmod(l.find(main.me.who) + step, l.size())])
	draw_all()
func _first() -> void:
	for s in SLOTS:
		main.me[s] = main.me.who
	main.twirl(func(): main.put_on(main.me))
	main.keep()
	draw_all()
