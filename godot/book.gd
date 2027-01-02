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
const RAILS := {today = "오늘 걸린 옷", friends = "친구 옷", later = "다음에 올 옷", looks = "코디북", little = "모자와 가방"}
const CLOSET := {own = "내 옷", looks = "코디북"}
const SAID := {
	sold = ["어머, 물이 좋네요. 값은 여기요. 손은 차지 않으세요?", "고맙습니다. 손님이 주신 건 허투루 두지 않아요. 절대로요, 후후.", "이 아이는 오늘 저녁 등불 아래 둘게요."],
	bought = {gwen = ["싹둑이도 기뻐해요! 정말, 정말 잘 어울려요!", "거울 보셨어요? 거울이 먼저 웃었어요!"], makima = ["잘 골랐어요. 오래 입어 주는 거예요. 이건 약속이에요.", "네, 그 옷이요. 처음부터 그걸 고를 줄 알았어요."], thresh = ["잘 고르셨어요. 물건도 손님을 고른 것 같네요, 후후."], valkyrie = ["잘 골랐네. 다리 흔들리면 가져온나. 안 흔들리겠지만.", "니 집까지 내가 지고 갔다. 무겁더라. 튼튼하단 소리다."], hyungman = ["자, 도장 쾅! 벽은 벌써 비켜섰습니다.", "넓어진 집에서는 첫날 한 바퀴 돌아보시는 겁니다. 한 바퀴가 길어졌거든요."], bongmison = ["어머, 넓어졌네요! 이제 소파를 어디 둘지 고민하셔야 해요. 좋은 고민이에요."]},
	left = {gwen = ["머리는 또 자라요. 마음도 천천히 정해요!"], makima = ["안 사도 괜찮아요. 대신 또 와서 입어 봐요. 약속."], thresh = ["구경만 하셔도 좋아요. 얼굴은 외워 두었으니까요, 후후."], valkyrie = ["안 사도 된다. 앉아 보고 가라. 앉는 건 공짜다."], hyungman = ["급할 것 없습니다. 집은 도망 안 가거든요. 바퀴가 없어서요."], bongmison = ["천천히 정하세요. 저는 커튼 색 정하는 데 석 달 걸렸어요."]}}
var main: Node3D
var mode := "" # bag, sell, gift, clothes, goods, wardrobe, salon
var studio := Studio.new()
var stage := Control.new() # laid out for 1600 × 900, then scaled
var sel := 0
var slot := "top"
var rail := "all"
var trial := {} # slot -> id, worn but not paid for
var hung := 0 # the day whose rack is drawn
var done := false # something was bought or sold on this visit
var scroll: ScrollContainer
var at := 0
var leaf := 0 # the first day of the month that lies open
var day := 0 # and the day that is looked at
var whose := ["", 0, ""] # a friend's birthday book: whose, of which year, and the page it was opened from

func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	stage.size = Vector2(1600, 900)
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(stage)
	add_child(studio)
	visible = false

func mirror() -> bool: # you turn to face yourself
	return visible and mode in ["clothes", "goods", "brolly", "wardrobe", "salon", "stitch"]
func under() -> bool: # choosing an umbrella you stand under it, indoors or not
	return visible and (mode == "brolly" or mode == "wardrobe" and slot == "brolly")
func shop() -> bool:
	return visible and mode in ["sell", "clothes", "goods", "brolly", "salon"]
func _process(_dt: float) -> void:
	if visible:
		var k := minf(size.x / 1600., size.y / 900.)
		stage.scale = Vector2(k, k)
		stage.position = Vector2(0. if mirror() else (size.x - 1600. * k) / 2., (size.y - 900. * k) / 2.)

func open(m: String) -> void:
	mode = m
	pages = PAGES.get(m, [])
	sel = -1 if m == "mail" else 0
	at = 0
	YearPage.today(self)
	StampPage.fresh(self)
	trial = {}
	done = false
	rail = {salon = "month", clothes = "today", wardrobe = "own"}.get(m, "all")
	hung = Purse.day()
	slot = "hair" if m == "salon" else "brolly" if m == "brolly" else "top"
	visible = true
	draw_all()
	stage.modulate.a = 0.
	var t := create_tween()
	t.tween_property(stage, "modulate:a", 1., .16)

## Another page of the same notebook.
## From one page to another, or open at it.
func to(m: String) -> void:
	if visible:
		turn(m)
	else:
		main.open_book(m)
func turn(m: String) -> void:
	mode = m
	sel = -1 if m == "mail" else 0
	at = 0
	YearPage.today(self)
	StampPage.fresh(self)
	scroll = null
	draw_all()

func close() -> void:
	if not visible:
		return
	visible = false
	if FolkPages.TABS.any(func(q): return q[0] == mode) and main.stamps.cover() and not Prefs.now.calm:
		GiftPage.shuts(main)
	PaintPage.leave(self)
	PondPage.leave(self)
	if trial or main.change.is_valid(): # closed in the middle of the turn: what you chose is on, what you only tried is off
		main.as_is()
	trial = {}
	GiftPage.trial = false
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
	l.size = r.size # again: before it knew to wrap it had grown
	l.set_meta("high", r.size.y)
	l.set_meta("room", r.size.x) # a line too long for it makes the label wider, so what it was given has to be kept for whoever checks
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
	if key: # without one the caller has a picture of its own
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
func _dot(p: Control, c: Color, r: Rect2) -> void: # a round of paint
	var d := Panel.new()
	var s := _style(c, int(r.size.x / 2.))
	s.set_border_width_all(2)
	s.border_color = Color(c.darkened(.22), .8)
	d.add_theme_stylebox_override("panel", s)
	d.position = r.position
	d.size = r.size
	d.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(d)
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
	if mode in Stamps.LEAVES:
		FolkPages.tabs(self)
	if mode == "folk":
		FolkPages.folk(self)
	elif mode == "stamps":
		StampPage.draw(self)
	elif mode == "parcel":
		ParcelPage.draw(self)
	elif mode == "fish":
		FishPage.draw(self)
	elif mode == "pond":
		PondPage.draw(self)
	elif mode == "stitch":
		Stitch.draw(self)
	elif mode == "seeds":
		SeedPage.draw(self)
	elif mode == "mail":
		FolkPages.mail(self)
	elif mode in ["diary", "hall"]:
		YearPage.draw(self)
	elif mode == "name":
		NamePage.draw(self)
	elif mode == "letter":
		LetterPage.draw(self)
	elif mode == "lights":
		LightsPage.draw(self)
	elif mode == "paper":
		LightsPage.paper(self)
	elif mode == "fold":
		FoldPage.draw(self)
	elif mode == "signs":
		SignPage.draw(self)
	elif mode == "photo":
		FramesPage.sell(self)
	elif mode == "frame":
		FramesPage.choose(self)
	elif mode in AlbumPage.MODES:
		AlbumPage.draw(self)
	elif mode in Pavilions.PAGES:
		Pavilions.draw(self)
	elif mode in ["bag", "sell", "gift"]:
		_bag()
	elif mode == "salon":
		_salon()
	elif mode == "rooms":
		RoomPage.draw(self)
	elif ROOMS_.has(mode):
		_home()
	else:
		_clothes()

## Everything about your own home on one spread: what waits in the store room, what can be bought, how the house grows.
## Which pages there are: at home what is yours, at the carpenter's what can be had, at the office the plans. Nothing is bought at home.
const PAGES := {store = ["store", "framed", "quilt", "wall", "floor"], furniture = ["furniture", "quilt", "wall", "floor", "paint"], house = ["house", "paint"], paint = ["paint", "furniture", "quilt", "wall", "floor"]}
var pages: Array = []
func _buying() -> bool:
	return not "store" in pages
const ROOMS_ := {store = "창고", furniture = "가구", quilt = "이불", wall = "벽지", floor = "바닥", house = "넓히기", paint = "집 바깥", framed = "액자"}
func _home() -> void:
	if mode == "framed" and not pages:
		pages = PAGES.store
	var m: Dictionary = main.purse.mine()
	var h: Dictionary = main.homes.of(main.me.who)
	var p := _sheet(Rect2(130, 70, 1340, 760))
	_words(p, "집 넓히기" if "house" in pages else "목공방" if _buying() else main.NAMES[main.me.who] + "네 집", Rect2(48, 34, 320, 60), 46, INK, false, true)
	var x := 336.
	for k in pages if pages.size() > 1 else []:
		_press(p, ROOMS_[k], Rect2(x, 40, 136, 52), func(): mode = k; sel = 0; at = 0; scroll = null; draw_all(), k == mode)
		x += 146.
	_money(p, Rect2(1030, 52, 220, 40))
	_press(p, "×", Rect2(1262, 24, 52, 52), close)
	if mode == "paint":
		PaintPage.draw(self, p)
		return
	PaintPage.leave(self)
	if mode == "house":
		_house(p, m, h)
		return
	if not _buying():
		var here: bool = main.homes.mine()
		_press(p, "가구 옮기기", Rect2(1084 if here else 958, 676, 206 if here else 240, 50), func(): close(); main.homes.toggle(), true)
		if here: # how this room stands, kept (room_page.gd)
			_press(p, "방 모습", Rect2(866, 676, 206, 50), func(): RoomPage.fresh(); turn("rooms")).name = "Rooms"
	if mode == "framed":
		FramesPage.store(self, p)
		return
	if Homes.LOOKS.has(mode):
		_looks(p, m, h)
		return
	var l: Array = h.box.keys() if mode == "store" else Homes.list()
	if l.is_empty():
		_words(p, "창고가 비어 있어요", Rect2(48, 320, 1240, 60), 38, INK, true, true)
		_words(p, "목공방에서 산 가구와, 방에서 넣어 둔 것이 여기에 모여요.", Rect2(48, 386, 1240, 40), 23, SOFT, true)
		return
	sel = clampi(sel, 0, l.size() - 1)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(44, 124)
	scroll.size = Vector2(784, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	for i in l.size():
		var k: String = l[i]
		var b := _cell(grid, Rect2(0, 0, 142, 172), i == sel, func(): sel = i; draw_all())
		_pic(b, "home:" + k, Rect2(10, 6, 122, 108))
		_words(b, Haul.KINDS[k].name, Rect2(4, 114, 134, 26), 18, INK, true)
		_words(b, "%d개" % h.box[k] if mode == "store" else "%s범" % Purse.num(Homes.price(k)), Rect2(4, 140, 134, 26), 18, BLUE if mode == "store" or m.beom >= Homes.price(k) else SOFT, true)
	_scroll_to(scroll, at)
	var k: String = l[sel]
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", _style(CELL, 30))
	disc.position = Vector2(866, 124)
	disc.size = Vector2(424, 340)
	p.add_child(disc)
	_pic(p, "home:" + k, Rect2(898, 134, 360, 320))
	_words(p, Haul.KINDS[k].name, Rect2(866, 478, 424, 56), 40, INK, true, true)
	var have := int(h.box.get(k, 0))
	var out: int = h.put.filter(func(q): return q[0] == k).size()
	_words(p, "집에 %d개, 창고에 %d개" % [out, have] if out + have else "아직 없어요", Rect2(866, 538, 424, 32), 21, SOFT, true)
	if mode == "store":
		if main.homes.mine():
			_press(p, "방에 꺼내기", Rect2(958, 600, 240, 62), func():
				if main.homes.take_out(k):
					if not main.homes.deco:
						main.homes.deco = true
					close()
					main.toast("꺼냈어요. E로 옮기고 R로 돌려요. 다 되면 B")
				else:
					main.toast("놓을 자리가 없어요"), true)
		else:
			_words(p, "내 집 안에서 꺼낼 수 있어요", Rect2(866, 612, 424, 34), 21, BLUE, true)
	else:
		_press(p, "%s범에 사기" % Purse.num(Homes.price(k)), Rect2(938, 600, 280, 62), func():
			if main.homes.buy(k):
				done = true
				main.toast(Haul.KINDS[k].name + ", 우리 집 창고로 보냈어요")
			draw_all(), true, m.beom >= Homes.price(k) and have < Homes.MOST)
		if have >= Homes.MOST:
			_words(p, "창고에 %d개나 있어요. 방에 꺼낸 다음에 더 들일게요" % have, Rect2(866, 670, 424, 30), 20, SOFT, true)
		elif m.beom < Homes.price(k):
			_words(p, "%s범이 더 있으면 돼요" % Purse.num(Homes.price(k) - m.beom), Rect2(866, 670, 424, 30), 20, SOFT, true)
## Quilts, papers and floors: bought once, changed whenever you like.
func _looks(p: Control, m: Dictionary, h: Dictionary) -> void:
	var what := mode
	var l: Array = [""] + Homes.LOOKS[what].keys()
	sel = clampi(sel, 0, l.size() - 1)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(44, 124)
	scroll.size = Vector2(784, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	for i in l.size():
		var k: String = l[i]
		var b := _cell(grid, Rect2(0, 0, 180, 196), i == sel, func(): sel = i; draw_all())
		if what == "quilt":
			_pic(b, "quilt:" + k, Rect2(14, 6, 152, 124))
		else:
			_swatch(b, what, k, Rect2(16, 16, 148, 112), .9 if what == "wall" else 1.5)
		_words(b, Homes.look_of(what, k).get("name", Homes.PLAIN[what]), Rect2(4, 134, 172, 26), 18, INK, true)
		var got: bool = main.homes.has_look(what, k)
		if not got and not _buying(): # not yours yet: a veil over it
			var veil := ColorRect.new()
			veil.color = Color(.94, .9, .82, .74)
			veil.position = Vector2(14, 6)
			veil.size = Vector2(152, 126)
			veil.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(veil)
		_words(b, "쓰는 중" if h.look[what] == k else "가지고 있어요" if got else "잠겨 있어요" if not _buying() else "%s범" % Purse.num(Homes.LOOKS[what][k].price), Rect2(4, 162, 172, 26), 18, BLUE if got or _buying() and m.beom >= Homes.LOOKS[what][k].price else SOFT, true)
	_scroll_to(scroll, at)
	var k: String = l[sel]
	var o := Homes.look_of(what, k)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", _style(CELL, 30))
	disc.position = Vector2(866, 124)
	disc.size = Vector2(424, 340)
	p.add_child(disc)
	if what == "quilt":
		_pic(p, "quilt:" + k, Rect2(888, 134, 380, 320))
	else: # a corner of your room with it
		_swatch(p, "wall", k if what == "wall" else h.look.wall, Rect2(890, 148, 376, 168), 2.0)
		_swatch(p, "floor", k if what == "floor" else h.look.floor, Rect2(890, 328, 376, 112), 2.6)
		var rail := ColorRect.new()
		rail.color = Color("#fffaf0")
		rail.position = Vector2(890, 312)
		rail.size = Vector2(376, 18)
		p.add_child(rail)
	_words(p, o.get("name", Homes.PLAIN[what]), Rect2(866, 478, 424, 56), 36, INK, true, true)
	_words(p, {quilt = "우리 집 침대에 모두 깔려요", wall = "1층과 2층에 함께 발라요", floor = "1층과 2층에 함께 깔아요"}[what], Rect2(866, 538, 424, 32), 21, SOFT, true)
	var mine: bool = main.homes.has_look(what, k)
	if h.look[what] == k:
		_words(p, "지금 쓰고 있어요", Rect2(866, 612, 424, 34), 23, BLUE, true)
	elif not _buying():
		if mine:
			_press(p, "이걸로 바꾸기", Rect2(958, 600, 240, 62), func():
				if main.homes.dress(what, k):
					main.toast(Homes.look_of(what, k).get("name", Homes.PLAIN[what]) + ", 바꿨어요")
				draw_all(), true)
		else:
			_words(p, "목공방에서 사면 열려요", Rect2(866, 612, 424, 34), 23, SOFT, true)
	elif mine:
		_words(p, "이미 가지고 있어요. 집에서 바꿀 수 있어요", Rect2(866, 612, 424, 34), 21, BLUE, true)
	else:
		_press(p, "%s범에 사기" % Purse.num(o.price), Rect2(938, 600, 280, 62), func():
			if main.homes.unlock(what, k):
				done = true
				main.toast(o.name + ", 이제 집에서 고를 수 있어요")
			draw_all(), true, m.beom >= o.price)
		if m.beom < o.price:
			_words(p, "%s범이 더 있으면 돼요" % Purse.num(o.price - m.beom), Rect2(866, 670, 424, 30), 20, SOFT, true)
func _swatch(p: Control, what: String, k: String, r: Rect2, metres: float) -> void:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var o := Homes.look_of(what, k)
	if o.is_empty():
		o = {kind = 0, cover = Homes.WALL[main.FRIENDS.find(main.me.who)], second = "#ffffff"} if what == "wall" else {kind = 20, cover = "#cda678", second = "#e2c094"}
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://shaders/swatch.gdshader")
	Homes.cloth_on(mt, o)
	mt.set_shader_parameter("metres", Vector2(metres, metres * r.size.y / r.size.x))
	c.material = mt
	p.add_child(c)
func _house(p: Control, m: Dictionary, h: Dictionary) -> void:
	var cards: Array = []
	var notes := []
	for i in 3:
		cards.append([Homes.BUILD[i].name, Homes.BUILD[i].say, Homes.BUILD[i].price, "" if i == int(h.size) + 1 else "지금 집" if i == int(h.size) else "지나온 집" if i < int(h.size) else "앞 단계부터 지어요", "size", ["home1", "home2", "home3"][i]])
	cards.append([Homes.UP.name, Homes.UP.say, Homes.UP.price, "지었어요" if h.up else "", "up", "loft"])
	for i in cards.size():
		var q: Array = cards[i]
		var b := _cell(p, Rect2(44 + i * 314, 128, 300, 560), q[3] in ["지금 집", "지었어요"])
		_plan(b, i, Rect2(20, 20, 260, 220))
		_words(b, q[0], Rect2(10, 256, 280, 52), 38, INK, true, true)
		_words(b, q[1], Rect2(24, 316, 252, 110), 21, INK, true)
		if q[3]:
			_words(b, q[3], Rect2(10, 474, 280, 34), 23, BLUE if q[3] in ["지금 집", "지었어요"] else SOFT, true)
		else:
			_words(b, "%s범" % Purse.num(q[2]), Rect2(10, 430, 280, 34), 25, BLUE if m.beom >= q[2] else SOFT, true)
			var o: Dictionary = main.homes.plan(q[4]) # looked at before anything is paid
			if o.bed:
				notes.append("계단 자리에 침대가 있어요. 먼저 옮겨 주면 %s 지을 수 있어요." % Talk.object(q[0]))
			elif o.away:
				var first: String = Haul.KINDS[o.away[0]].name
				notes.append("%s 지으면 계단 자리의 %s 창고에 넣어 둘게요." % [Talk.object(q[0]), "%s 외 %d개는" % [first, o.away.size() - 1] if o.away.size() > 1 else Talk.topic(first)])
			_press(b, "짓기", Rect2(50, 474, 200, 58), func():
				if main.homes.build(q[4]):
					done = true
					main.toast(q[0] + ", 다 지었어요!" + (" 계단 자리에 있던 건 창고에 있어요" if o.away else ""))
				draw_all(), true, m.beom >= q[2] and not o.bed)
	_words(p, "   ".join(notes) if notes else "값은 아직 임시예요. 넓혀도 놓아 둔 가구는 그대로 따라와요.", Rect2(48, 704, 1200, 32), 20, BLUE if notes else SOFT)
## The room seen from above, drawn to one scale, a bed in its corner.
func _plan(b: Control, i: int, r: Rect2) -> void:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(c)
	var half: Array = Homes.HALF[mini(i, 2)] if i < 3 else [4.1, 2.7]
	c.draw.connect(func():
		var k := 22.5
		var w: float = half[0] * 2. * k
		var d: float = (half[1] + 2.75) * k
		var o := Vector2((r.size.x - w) / 2., (r.size.y - d) / 2.)
		c.draw_rect(Rect2(o - Vector2(6, 6), Vector2(w + 12, d + 12)), Color("#c39a6b"))
		c.draw_rect(Rect2(o, Vector2(w, d)), Color("#e6cba0"))
		for n in int(d / 9.):
			c.draw_line(o + Vector2(0, n * 9.), o + Vector2(w, n * 9.), Color("#d9ba8b"), 1.)
		if i < 3:
			c.draw_rect(Rect2(o + Vector2(8, 8), Vector2(24, 42)), Color("#9db39a"))
			c.draw_rect(Rect2(o + Vector2(8, 8), Vector2(24, 11)), Color("#fffaf0"))
			c.draw_rect(Rect2(o + Vector2(w / 2. - 13, d - 5), Vector2(26, 11)), Color("#a9824f"))
		else:
			c.draw_rect(Rect2(o + Vector2(w - 44, d / 2.), Vector2(26, 24)), Color("#5b4334"))
			c.draw_circle(o + Vector2(w / 2., 4), 11., Color("#cfe3ea")))

func _bag() -> void:
	var m: Dictionary = main.purse.mine()
	var p := _sheet(Rect2(130, 70, 1340, 760))
	var fold := ColorRect.new()
	fold.color = Color(.55, .43, .22, .16)
	fold.position = Vector2(668, 0)
	fold.size = Vector2(4, 760)
	fold.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(fold)
	_words(p, "가방" if mode == "bag" else "%s에게 건네기" % main.mate.name if mode == "gift" else "등불 잡화점", Rect2(48, 34, 380, 60), 46, INK, false, true)
	_money(p, Rect2(380, 52, 244, 40))
	sel = clampi(sel, 0, maxi(0, m.bag.size() - 1))
	for i in Purse.POCKETS:
		var r := Rect2(48 + (i % 6) * 97.5, 132 + (i / 6) * 97.5, 86, 86)
		if i < m.bag.size():
			var q: Dictionary = m.bag[i]
			var b := _cell(p, r, i == sel, func(): sel = i; draw_all())
			_pic(b, ("fish:" if Goods.is_fish(q.k) else "good:") + q.k, Rect2(5, 5, 76, 72))
			if q.n > 1:
				var n := _words(b, str(q.n), Rect2(0, 56, 80, 28), 21)
				n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				n.add_theme_color_override("font_outline_color", PAGE)
				n.add_theme_constant_override("outline_size", 7)
		else:
			_cell(p, r, false)
	_words(p, "%d칸 가운데 %d칸" % [Purse.POCKETS, m.bag.size()], Rect2(48, 540, 400, 32), 22, SOFT)
	if mode == "bag":
		var out: bool = main.P.fig.tool_k == "net"
		_press(p, "잠자리채 넣기" if out else "잠자리채 꺼내기", Rect2(48, 600, 260, 54), func():
			close()
			main.play.net(), false, out or not main.shop.inside() and not main.play.wet and main.P.act in ["idle", "sit", "lean"])
	if mode != "sell":
		_words(p, "Tab을 누르면 접어요", Rect2(48, 690, 400, 32), 19, SOFT)
	else:
		var fish := 0
		var sum := 0
		for q in m.bag:
			fish += q.n
			sum += Purse.worth(q.k) * q.n
		_press(p, "모두 팔기 · %d개 %s범" % [fish, Purse.num(sum)], Rect2(48, 600, 400, 54), _sell_all, false, fish > 0)
		_press(p, "방금 판 것 돌려받기", Rect2(48, 668, 300, 54), _undo, false, not main.purse.last.is_empty())
	if m.bag.is_empty():
		_words(p, "아직 비어 있어요" if not done else "다 팔았어요", Rect2(700, 300, 610, 60), 38, INK, true, true)
		_words(p, "물가에서 낚시하거나 길가에 떨어진 것을 주우면 여기에 담겨요." if not done else "빈 가방은 발걸음이 가벼워요.", Rect2(700, 366, 610, 40), 23, SOFT, true)
	else:
		var q: Dictionary = m.bag[sel]
		var k: Dictionary = Goods.about(q.k)
		var disc := Panel.new()
		disc.add_theme_stylebox_override("panel", _style(CELL, 150))
		disc.position = Vector2(855, 56)
		disc.size = Vector2(300, 300)
		p.add_child(disc)
		_pic(p, ("fish:" if Goods.is_fish(q.k) else "good:") + q.k, Rect2(860, 61, 290, 290))
		_words(p, k.name, Rect2(700, 372, 610, 62), 48, INK, true, true)
		_words(p, k.say, Rect2(720, 444, 570, 36), 23, INK, true)
		var knows: bool = q.k in m.known or mode == "sell"
		_words(p, (("%.1f cm" if q.n == 1 else "%d마리 · 가장 큰 것 %%.1f cm" % q.n) % q.cm if Goods.is_fish(q.k) and q.cm > 0. else "%d마리 있어요" % q.n if Goods.is_fish(q.k) else "%d개 있어요" % q.n) + (" · 잡화점에 팔면 %s범" % Purse.num(k.sell) if knows else ""), Rect2(700, 488, 610, 34), 21, SOFT, true)
		if mode == "gift":
			var r: Dictionary = main.bond.of(main.mate.who)
			if r.tastes.has(q.k):
				_words(p, {love = "전에 정말 좋아했어요", like = "전에 좋아했어요", hate = "썩 좋아하지 않았어요"}[r.tastes[q.k]], Rect2(700, 524, 610, 32), 21, BLUE if r.tastes[q.k] != "hate" else PERS, true)
			_press(p, "건네기", Rect2(905, 566, 200, 60), func(): main.give(sel), true)
			if int(r.gift) == Purse.day():
				_words(p, "오늘은 이미 마음을 전했어요. 그래도 건넬 수 있어요", Rect2(700, 640, 610, 32), 20, SOFT, true)
		elif mode == "bag":
			if Goods.is_fish(q.k):
				_press(p, "꺼내 들기", Rect2(905, 560, 200, 60), func(): main.hold_up(q.k, q.cm), true)
			else:
				_words(p, "반길 만한 사람에게 건네 보세요", Rect2(700, 570, 610, 34), 21, BLUE, true)
			if main.parcel.heard:
				_press(p, "친구에게", Rect2(905, 636, 200, 54), func(): ParcelPage.open(self, q.k)).name = "Friend"
		else:
			if q.n > 1:
				_press(p, "하나 팔기", Rect2(795, 560, 190, 60), func(): _sell(1), true)
				_press(p, "%d개 다 팔기" % q.n, Rect2(1000, 560, 220, 60), func(): _sell(q.n))
			else:
				_press(p, "팔기", Rect2(905, 560, 200, 60), func(): _sell(1), true)
	_press(p, "×", Rect2(1262, 24, 52, 52), close)

func _sell(n: int) -> void:
	var b: Array = main.purse.mine().bag
	if sel < b.size():
		main.sold = b[sel].k
	var got: int = main.purse.sell(sel, n)
	if got > 0:
		done = true
		main.hud.gain("+%s범" % Purse.num(got))
		main.keep()
	draw_all()
func _sell_all() -> void:
	var sum := 0
	if main.purse.mine().bag:
		main.sold = main.purse.mine().bag[0].k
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
	var l := []
	match mode:
		"goods":
			return Racks.lamps(hung).map(func(k): return [g[k].slot, k])
		"brolly":
			l = [""] + Brolly.KINDS.keys()
		"wardrobe":
			l = ["" if slot == "brolly" else main.me.who] + (["none"] if slot == "glasses" else []) + g.keys().filter(func(k): return g[k].get("set") and g[k].slot == slot)
			if slot in Trinket.NAMES: # none first, then what is everybody's
				l = [""] + Trinket.all(slot).filter(func(k): return main.purse.has(slot, k))
				if "bag_blue" in l:
					l.append("bag_blue:side")
				return l.map(func(k): return [slot, k])
			for k in main.purse.mine().own:
				if str(k).begins_with(slot + ":"):
					l.append(str(k).get_slice(":", 1))
		_:
			match rail:
				"today": return (Racks.seasonal(hung) + Racks.shoes(hung) + Racks.of("always")).map(func(k): return [g[k].slot, k]) # what will not stay first
				"little": return Trinket.all("").map(func(k): return [Trinket.KINDS[k][0], k])
				"friends": l = main.FRIENDS.filter(func(k): return k != main.me.who)
				"later": # to try on, and to know when it comes
					var now := Racks.clothes(hung)
					l = g.keys().filter(func(k): return g[k].slot == slot and not g[k].get("set") and not k in now and not main.purse.has(slot, k))
					l.sort_custom(func(a, b): return int(Racks.sold(a) == "gift") < int(Racks.sold(b) == "gift"))
	return l.map(func(k): return [slot, k])

# ---- the salon
const CHAIR := {hair = "머리 모양", dye = "머리색", tips = "끝 색"}
const SHELF := {month = "이달의 머리", friends = "친구 머리", had = "해 본 머리", all = "모두 보기"}
func shelf() -> Array:
	var all := Salon.cuts().keys()
	var pals: Array = main.FRIENDS
	match rail:
		"month": return [main.me.who] + Salon.board()
		"friends": return pals
		"had": return (pals + all).filter(func(k): return main.purse.has("hair", k))
	return pals + Salon.board() + all.filter(func(k): return not Salon.on_board(k))
func _salon() -> void:
	var p := _sheet(Rect2(48, 44, 724, 812))
	_words(p, "그웬 미용실", Rect2(40, 26, 380, 60), 44, INK, false, true)
	_money(p, Rect2(380, 42, 230, 40))
	_press(p, "×", Rect2(646, 24, 52, 52), close)
	var x := 40
	for k in CHAIR:
		_press(p, CHAIR[k], Rect2(x, 100, 138, 46), func(): slot = k; at = 0; scroll = null; draw_all(), k == slot)
		x += 148
	var y := 158
	if slot == "hair":
		x = 40
		for k in SHELF:
			var b := _press(p, ("%d월의 머리" % Salon.month()) if k == "month" else SHELF[k], Rect2(x, y, 146, 38), func(): rail = k; at = 0; scroll = null; draw_all())
			b.add_theme_font_size_override("font_size", 18)
			if k == rail:
				for q in ["normal", "hover"]:
					b.add_theme_stylebox_override(q, _style(PAGE, 19, PERS, 3))
			x += 154
		y += 52
	scroll = ScrollContainer.new()
	scroll.position = Vector2(32, y)
	scroll.size = Vector2(672, 812 - y - 92)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 10
	bar.add_theme_stylebox_override("scroll", _style(CELL, 5))
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(k, _style(RULE.darkened(.12), 5))
	var l: Array = shelf() if slot == "hair" else Salon.dyes(main.me.who)
	var grid := Control.new()
	var h := 204. if slot == "hair" else 150.
	grid.custom_minimum_size = Vector2(652, ceilf(l.size() / 4.) * (h + 12) + 8)
	scroll.add_child(grid)
	for i in l.size():
		var s := slot
		var id: String = l[i]
		var on: bool = trial.get(s, main.me[s]) == id
		var b := _cell(grid, Rect2(8 + (i % 4) * 162, 4 + (i / 4) * (h + 12), 152, h), on, func(): _try(s, id))
		var got: bool = main.purse.has(s, id)
		if s == "hair":
			_pic(b, "cut:%s:%s" % [id, main.me.who], Rect2(6, 6, 140, 122))
		else:
			var disc := Panel.new()
			disc.add_theme_stylebox_override("panel", _style(Salon.colour(main.me.who, id if id else main.me.dye if s == "tips" else ""), 40, PAGE, 5))
			disc.position = Vector2(41, 14)
			disc.size = Vector2(70, 70)
			disc.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(disc)
		_words(b, called(s, id), Rect2(3, h - (74 if s == "hair" else 60), 146, 42 if s == "hair" else 28), 16, INK, true)
		var off: bool = s == "hair" and not got and not Salon.on_board(id)
		_words(b, "언제든 다시" if got else "%d월에 걸려요" % Salon.when(id) if off else "이번엔 선물" if main.purse.gift() else "%s범" % Purse.num(Purse.price(s, id)), Rect2(6, h - 32, 140, 26), 17, SOFT if got or off else BLUE, true)
	_scroll_to.call_deferred(scroll, at)
	var cut: String = trial.get("hair", main.me.hair)
	_words(p, Salon.cuts()[cut].note if slot == "hair" and trial.has("hair") and Salon.cuts().has(cut) else "처음 한 번은 그웬의 선물이에요. 머리, 머리색, 끝 색을 한꺼번에 골라 보세요!" if main.purse.gift() else "써 보는 건 언제나 공짜예요. 한 번 한 머리는 언제든 다시 할 수 있어요!", Rect2(40, 736, 644, 56), 19, SOFT, true)
	_receipt()

func called(s: String, id: String) -> String:
	if s == "hair":
		return Salon.cuts()[id].name if Salon.cuts().has(id) else ("내 처음 머리" if id == main.me.who else "%s의 머리" % main.NAMES[id])
	if s in ["dye", "tips"]:
		return Salon.DYES[id][0] if id else ("처음 색" if s == "dye" else "물들이지 않기")
	if s == "brolly":
		return Brolly.called(id)
	if s in Trinket.NAMES:
		return Trinket.called(s, id)
	if s == "glasses":
		return "안경 벗기" if id == "none" else "내 안경"
	if Figure.rail().has(id):
		return Figure.rail()[id].name
	return "%s 입고 온 %s" % ["내가" if id == main.me.who else main.NAMES[id] + ("이" if (main.NAMES[id].unicode_at(main.NAMES[id].length() - 1) - 0xAC00) % 28 else "가"), SLOTS[s]]

func _clothes() -> void:
	var p := _sheet(Rect2(48, 44, 724, 812))
	_words(p, {clothes = "보송 옷집", goods = "오늘 들어온 옷", brolly = "문 옆 우산꽂이", wardrobe = "내 옷장"}[mode], Rect2(40, 26, 380, 60), 44, INK, false, true)
	_money(p, Rect2(380, 42, 230, 40))
	_press(p, "×", Rect2(646, 24, 52, 52), close)
	var y := 100
	if mode == "brolly":
		_words(p, "비가 오면 저절로 펴요. 산 우산은 옷장에서 언제든 바꿔 들 수 있어요.", Rect2(40, y - 6, 640, 30), 18, SOFT)
		y += 36
	elif mode != "goods":
		var x := 40
		var rows: Dictionary = RAILS if mode == "clothes" else CLOSET
		var wide := minf(164., 654. / rows.size())
		for k in rows:
			var b := _press(p, rows[k], Rect2(x, y, wide - 10, 42), func(): rail = k; at = 0; scroll = null; draw_all())
			b.add_theme_font_size_override("font_size", 20 if rows.size() < 5 else 17)
			if k == rail:
				for q in ["normal", "hover"]:
					b.add_theme_stylebox_override(q, _style(PAGE, 21, PERS, 3))
			x += wide
		y += 54
		if rail == "looks":
			_codi(p, y)
			_receipt()
			return
		if rail == "little":
			_words(p, "늘 걸려 있어요. 모자와 가방은 모습만 바꾸고, 옷장에서 언제든 벗을 수 있어요.", Rect2(40, y, 640, 30), 18, SOFT)
			y += 38
		if rail == "today":
			_words(p, "%s 진열이에요. 새벽 다섯 시마다 몇 점이 바뀌고, 지나간 옷도 다시 돌아와요." % Racks.TERM[Racks.term(hung)], Rect2(40, y, 640, 30), 18, SOFT)
			y += 38
	if mode not in ["brolly", "goods"] and not rail in ["today", "little"]:
		var x := 40
		var tabs := SLOTS
		if mode == "wardrobe":
			tabs = SLOTS.merged({glasses = "안경"} if "glasses" in Figure.kit.people[main.me.who].slots else {}).merged({brolly = "우산"}).merged(Trinket.NAMES)
		for k in tabs:
			var w_ := minf(118., (654. - tabs.size() * 10.) / tabs.size())
			_press(p, tabs[k], Rect2(x, y, w_, 46), func(): slot = k; at = 0; scroll = null; draw_all(), k == slot)
			x += w_ + 10
		y += 58
	if mode == "goods":
		_words(p, "하루에 네 점, 새벽 다섯 시에 바뀌어요. 보송 옷집에 가면 오늘 걸린 옷이 더 있어요.", Rect2(40, y - 6, 640, 30), 18, SOFT)
		y += 36
	var foot := 96 if mode == "wardrobe" else 24
	_roll(p, y, foot)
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
		_pic(b, "cut:%s:%s%s" % [main.me.who, main.me.who, "" if id == "none" else ":on"] if s == "glasses" else s + ":" + id, Rect2(10, 8, w - 20, h - 84))
		_words(b, called(s, id), Rect2(3, h - 78, w - 6, 46), 16, INK, true)
		var got: bool = main.purse.has(s, id)
		if mode != "wardrobe":
			var wait := Racks.when(id, hung) if mode == "clothes" and rail == "later" else ""
			_words(b, "누구나 옷장에" if Trinket.free_(s, id) else "옷장에 있음" if got else wait if wait else "%s범" % Purse.num(Purse.price(s, id)), Rect2(4, h - 32, w - 8, 26), 16 if wait else 17, SOFT if got or wait else BLUE, true)
	_scroll_to.call_deferred(scroll, at)
	if mode == "wardrobe":
		_press(p, "처음 옷으로", Rect2(520, 756, 164, 42), _first)
		return
	_receipt()

func _roll(p: Control, y: float, foot: float) -> void:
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

## The book of what goes well together: three things each, whether you have them or not.
func wearable(q: Dictionary) -> bool:
	return SLOTS.keys().all(func(s): return main.purse.has(s, q[s]))
func _codi(p: Control, y: float) -> void:
	var l := Racks.looks()
	var more := Figure.rail().keys().filter(func(k): return Racks.sold(k) != "first")
	_words(p, "모은 옷 %d / %d   ·   지금 입을 수 있는 코디 %d / %d" % [more.filter(func(k): return main.purse.has(Figure.rail()[k].slot, k)).size(), more.size(), l.filter(wearable).size(), l.size()], Rect2(40, y - 4, 640, 30), 19, BLUE)
	_roll(p, y + 32, 24)
	var grid := Control.new()
	grid.custom_minimum_size = Vector2(652, ceilf(l.size() / 3.) * 280 + 8)
	scroll.add_child(grid)
	for i in l.size():
		var q: Dictionary = l[i]
		var on: bool = SLOTS.keys().all(func(s): return trial.get(s, main.me[s]) == q[s])
		var b := _cell(grid, Rect2(8 + (i % 3) * 216, 4 + (i / 3) * 280, 206, 268), on, func(): _look(q))
		_pic(b, "look:%s:%s:%s:%s" % [main.me.who, q.top, q.bottom, q.shoes], Rect2(8, 6, 190, 180))
		_words(b, q.name, Rect2(4, 184, 198, 28), 19, INK, true)
		var gone := SLOTS.keys().filter(func(s): return not main.purse.has(s, q[s])).map(func(s): return q[s])
		var first := Racks.when(gone[0], hung) if gone else ""
		_words(b, q.style, Rect2(4, 210, 198, 24), 15, SOFT, true)
		_words(b, "지금 입을 수 있어요" if gone.is_empty() else (first if first else "오늘 옷집에 있어요") + (" · %d점 더" % (gone.size() - 1) if gone.size() > 1 else ""), Rect2(4, 234, 198, 26), 16, SOFT if gone else BLUE, true)
	_scroll_to.call_deferred(scroll, at)
func _look(q: Dictionary) -> void:
	trial = {}
	for s in SLOTS:
		if main.me[s] != q[s]:
			trial[s] = q[s]
	main.twirl(func(): main.put_on({top = q.top, bottom = q.bottom, shoes = q.shoes}))
	draw_all()

func _scroll_to(s: ScrollContainer, v: int) -> void:
	if is_instance_valid(s):
		s.scroll_vertical = v

## At the lower right, beside the mirror: what you have on that is not yours yet.
func _receipt() -> void:
	var want := {}
	for s in trial:
		if not main.purse.has(s, trial[s]):
			want[s] = trial[s]
	var now: Dictionary = main.purse.sells(want, mode, hung) # of these, what can be paid for here and today
	var h := 128 + 50 * want.size() if want else 118
	var turn := _press(stage, "돌아보기", Rect2(1420, 856 - h - 66, 140, 50), func(): main.turned = (main.turned + 1) % 4)
	turn.add_theme_stylebox_override("normal", _style(PAGE, 25))
	var wait := 0 # a cut that is not on the board this month can be tried, not kept
	if want.has("hair") and not Salon.on_board(want.hair):
		wait = Salon.when(want.hair)
	var p := _sheet(Rect2(1130, 856 - h, 430, h))
	if want.is_empty() and trial: # all of it yours already
		_words(p, "모두 이미 가진 거예요.", Rect2(26, 12, 380, 30), 20, SOFT, true)
		_press(p, "무료로 적용" if mode == "salon" else "이대로 들기" if mode == "brolly" else "이대로 입기", Rect2(26, 46, 380, 58), _pay, true)
		return
	if want.is_empty():
		_words(p, "누르면 바로 해 볼 수 있어요.\n값은 정할 때만 내요." if mode == "salon" else "우산을 누르면 바로 써 볼 수 있어요.\n값은 살 때만 내요." if mode == "brolly" else "옷을 누르면 바로 입어 볼 수 있어요.\n값은 살 때만 내요.", Rect2(26, 26, 380, 70), 21, SOFT, true)
		return
	var y := 20
	for s in want:
		_words(p, ("끝 " if s == "tips" else "") + called(s, want[s]), Rect2(26, y + 6, 240, 32), 20)
		var late := Racks.when(want[s], hung) if not now.has(s) else ""
		_words(p, "선물" if mode == "salon" and main.purse.gift() else Purse.num(Purse.price(s, want[s])) if now.has(s) else late if late else "옷집에 있어요", Rect2(196, y + 6, 154, 32), 20 if now.has(s) else 17, SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var b := _press(p, "빼기" if mode in ["salon", "brolly"] else "벗기", Rect2(360, y + 2, 52, 36), func(): _try(s, main.me[s]))
		b.add_theme_font_size_override("font_size", 15)
		y += 50
	var sum: int = main.purse.cost(now)
	var short: int = sum - main.purse.mine().beom
	if now.is_empty():
		_press(p, "가진 것만 입기" if trial.size() > want.size() else "오늘은 구경만 해요", Rect2(26, y + 14, 380, 62), _pay, true, trial.size() > want.size())
		return
	if now.size() < want.size():
		_press(p, "오늘 있는 %d점만 사기 · %s범" % [now.size(), Purse.num(sum)] if short <= 0 else "%s범 모자라요" % Purse.num(short), Rect2(26, y + 14, 380, 62), _pay, true, short <= 0)
		return
	_press(p, "%d월에 할 수 있어요" % wait if wait else "선물로 하기" if mode == "salon" and sum == 0 else "%s범에 이대로 하기" % Purse.num(sum) if mode == "salon" and short <= 0 else "%s범에 사기" % Purse.num(sum) if short <= 0 else "%s범 모자라요" % Purse.num(short), Rect2(26, y + 14, 380, 62), _pay, true, short <= 0 and not wait)

func _try(s: String, id: String) -> void:
	if mode == "wardrobe" and rail != "looks":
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
	if trial.has("hair") and not main.purse.has("hair", trial.hair) and not Salon.on_board(trial.hair):
		return
	if mode in ["clothes", "goods"] and hung != Purse.day(): # five o'clock has come while you stood before the mirror: look again first, nothing is paid
		hung = Purse.day()
		main.toast("새벽 다섯 시예요. 진열이 바뀌었으니 한 번 더 봐 주세요")
		draw_all()
		return
	var got: Dictionary = main.purse.sells(trial, mode, hung)
	var sum: int = main.purse.buy(got, mode, hung)
	if sum < 0 or got.is_empty():
		draw_all()
		return
	for s in got: # you walk out in what you bought
		main.me[s] = got[s]
	if got.size() < trial.size():
		main.as_is()
	trial = {}
	done = done or sum > 0 or mode == "salon" # what was yours needs no parcel
	main.hud.gain("-%s범" % Purse.num(sum) if sum else "바꿨어요")
	main.P.fig.smile = 2.
	main.twirl(Callable())
	main.keep()
	draw_all()

func _first() -> void:
	for s in SLOTS:
		main.me[s] = main.me.who
	main.twirl(func(): main.put_on(main.me))
	main.keep()
	draw_all()
