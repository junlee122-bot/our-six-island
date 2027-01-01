class_name Pavilions extends RefCounted
## Three places nobody keeps yet: the tent of slips, the tower of the weather, the shed by the orchard. They are always open.
## Nothing here costs or pays anything, nothing is written down, and not one of them asks to be done today (design paper 45).
const ROOMS := {
	"clue_room": {door = "fortune", name = "운세 천막", mat = [0., 2.95], folk = {}, touch = [
		["clue_draw", -3.45, -.55, .92, "쪽지 뽑기"], ["clue_light", 0., -1.8, .92, "빛에 비춰 보기"], ["clue_book", 2.04, .3, .92, "다녀온 곳 수첩 보기"]]},
	"wind_room": {door = "weather", name = "바람 관측소", mat = [0., 2.95], folk = {}, touch = [
		["wind_meter", -2.03, .45, .92, "지금 날씨 보기"], ["wind_board", 0., -1.7, .92, "다음 하늘 보기"], ["wind_scope", 1.7, -.95, .92, "하늘 살피기"]]},
	"fruit_room": {door = "orchard", name = "강물 과수원", mat = [.85, 2.95], folk = {}, touch = [
		["fruit_sort", -2., .55, .92, "사과 굴려 보기"], ["fruit_card", -1.15, -1.55, .92, "꿀조림 재료 보기"], ["fruit_fold", 1.92, -.45, .92, "종이새 접기"]]}}
const TOUCH := ["clue_draw", "clue_light", "clue_book", "wind_meter", "wind_board", "wind_scope", "fruit_sort", "fruit_card", "fruit_fold"]
const PAGES := ["slip", "sky", "scope"]

# ---- the tent
## A house of the island told by its roof: the line on the slip, three small words, what the pricked lamp shows, and what you think when you stand before it.
const SLIPS := [
	["post", "우체국", "빵 냄새가 그치는 곳에, 부치지 않은 마음이 쌓여요.", ["빵집 옆", "붉은 지붕", "접힌 모서리"], "봉투", "여기였구나. 접힌 데를 따라오니 문이 있었네."],
	["general", "등불 잡화점", "저울 옆에서 저녁을 먼저 밝히는 집.", ["여덟 모", "청록 지붕", "저울"], "등불", "여기였구나. 지붕 위에 저녁이 먼저 와 있었네."],
	["seed", "씨앗 가게", "유리 지붕 아래 먼저 봄이 오는 곳.", ["서쪽 들길", "화분", "유리"], "새싹", "여기였구나. 지붕을 뚫고 나올 만큼 급했네."],
	["bakery", "느긋한 빵집", "지붕까지 잘 부푼 집. 아침을 세 줄로 구워요.", ["동쪽 가게길", "벽돌 창", "김"], "빵", "여기였구나. 코가 먼저 알고 있었네."],
	["tailor", "보송 옷집", "봉우리 둘 사이에 물결이 걸린 집.", ["가게길 끝", "두 지붕", "실"], "단추", "여기였구나. 네 구멍이 다 보이네."],
	["wood", "목공방", "지붕이 한쪽으로 미끄러지는 집. 앉을 이는 아직 안 왔어요.", ["서쪽 들길", "통나무", "긴 지붕"], "의자", "여기였구나. 저 의자엔 누가 앉을까."],
	["tavern", "허풍 주점", "땅에 올라온 배. 밤마다 물고기가 조금씩 자라요.", ["광장 남쪽", "밧줄", "둥근 창"], "물고기", "여기였구나. 지난번보다 커진 것 같은데."],
	["harbor", "낚시 기록소", "자랑이 제 키를 넘지 않게 재 주는 집.", ["부두 길", "파란 지붕", "바람 자루"], "눈금", "여기였구나. 나도 모르게 등을 펴게 되네."],
	["onsen", "곰 온천", "김이 오르는 언덕에서 늘 웃고 있는 얼굴.", ["북쪽 언덕", "보라 천", "따뜻한 물"], "곰", "여기였구나. 먼저 웃고 있었네."]]
var main: Node3D
var drawn := {} # {who, day, lit, found}: only for as long as the game runs; drawn again on the same day it is the same slip
func setup(m: Node3D) -> void:
	main = m
## Nine friends, nine houses: on one day nobody has the same, and nobody has one again before all nine have been.
static func slip_of(who: int, day: int) -> Array:
	return SLIPS[posmod(who + day * 4, SLIPS.size())]
func slip() -> Array:
	if drawn.get("who") != main.me.who or drawn.get("day") != Purse.day():
		drawn = {}
		return []
	return slip_of(main.FRIENDS.find(main.me.who), drawn.day)
## Out on the island: you stand before the house it meant.
func step() -> void:
	if drawn.is_empty() or drawn.found or main.shop.inside() or main.talking:
		return
	var s := slip()
	if s.is_empty():
		return
	if front(s[0]).distance_to(main.P.p) < 2.4:
		drawn.found = true
		main.toast(s[5])
## A step before the door of it.
func front(house: String) -> Vector2:
	for b in main.isle.info.places:
		if b.id == house:
			return Vector2(b.door[0], b.door[1]) + Vector2(sin(b.r), cos(b.r)) * .5
	return Vector2.INF

# ---- the tower
## Whether the sky goes by the island's clock. Alone you turn it yourself, and nobody can know what you will choose next.
func clocked() -> bool:
	return main.net.url != "" and main.net.state == "on"
## [now, the next one or nothing, minutes until then]
func skies() -> Array:
	var is_ := [main.sky.time, main.sky.weather]
	if not clocked():
		return [is_, [], 0]
	var t: float = main.net.now()
	var next: float = (floorf(t / Net.DAYS) + 1.) * Net.DAYS
	return [is_, Net.sky(next + .01), maxi(1, ceili((next - t) / 60.))]
const SKY := {clear = "맑음", rain = "비", snow = "눈"}
const HOUR := {day = "낮", dusk = "노을", night = "밤"}
const METER := {
	rain = ["지금은 비가 와요. 처마마다 소리가 조금씩 다르네요.", "비가 와요. 유리병에 벌써 손가락 한 마디가 찼어요.", "비예요. 바람 컵이 빗방울을 튕기며 돌아요."],
	snow = ["눈이 와요. 받침 위에 벌써 흰 선이 하나 생겼어요.", "눈이에요. 바늘이 추운지 아래쪽에 붙어 있어요.", "눈이 와요. 컵 세 개에 똑같이 한 숟갈씩 쌓였어요."],
	day = ["맑아요. 유리 닦아 둔 보람이 있네요.", "맑음. 바늘이 꼼짝도 안 해요. 낮잠 자나 봐요.", "맑아요. 종이 띠에 낮은 언덕 하나만 그려졌어요."],
	dusk = ["맑은 노을이에요. 눈금까지 주황색으로 물들었어요.", "맑아요. 바람 컵 그림자가 벽까지 길어졌어요."],
	night = ["맑은 밤이에요. 바늘 끝에 별이 하나 비쳤어요.", "맑아요. 컵 도는 소리까지 들려요."]}
func measured() -> Array:
	var s: Dictionary = {t = main.sky.time, w = main.sky.weather}
	return METER[s.w if s.w != "clear" else s.t]
## What the round of the glass looks like now.
const GLASS := {
	day = [Color("#3f93cf"), Color("#a9dcf0"), Color("#ffffff"), 0.], dusk = [Color("#5a5f9e"), Color("#f5a468"), Color("#ffd6b8"), .12], night = [Color("#101a3c"), Color("#2c406e"), Color("#3c4a73"), 1.]}
const SEEN := {
	day = ["구름이 양을 닮았다가, 금세 배가 됐어요.", "아주 높은 데 얇은 구름이 한 줄. 누가 빗질해 놓았어요."], dusk = ["구름 아랫배만 분홍이에요.", "해가 진 자리가 아직 따뜻해 보여요."],
	night = ["별 하나가 유난히 또렷해요. 눈을 떼면 어느 것이었는지 몰라요.", "별과 별 사이에도 별이 있어요."], rain = ["구름은 안 보이고, 유리에 매달린 물방울 속에 섬이 거꾸로 들어 있어요.", "물방울 둘이 만나서 얼른 미끄러졌어요."], snow = ["초점을 맞추는 동안 눈송이가 서른 개쯤 지나갔어요.", "가까운 눈은 크고 느리고, 먼 눈은 먼지 같아요."]}
func seen() -> Array:
	return SEEN[main.sky.weather if main.sky.weather != "clear" else main.sky.time]

# ---- the orchard
const ROLLED := ["여긴 해가 들던 쪽이네. 반쪽만 빨개.", "꼭지가 조금 누웠어요. 가지에 기대고 있었나 봐요.", "그늘진 쪽에 잎 모양이 연하게 남아 있어요.", "데굴. 꼭 같은 자리에서 멈춰요. 제 집인가 봐요."]
const FOLDED := ["날개가 조금 짝짝이예요. 그래서 바람이 불면 도는 새래요.", "창가에 앉았어요. 바깥을 보게 놓아두었어요.", "이번 새는 목이 길어요. 아까 그 새는 접힌 자리로 돌아갔어요.", "꼬리를 살짝 당기면 날개가 움직여요."]
func have(k: String) -> int:
	return main.purse.mine().bag.filter(func(q): return q.k == k).size()
func recipe() -> String:
	var a := have("apple")
	var h := have("honey")
	var s := "사과꿀조림: 사과 하나, 꿀 하나. 내 가방에는 사과 %d, 꿀 %d.\n" % [a, h]
	if a and h:
		return s + "그릇 하나 더 꺼내 둘까요? 부엌은 집에도, 빵집 안에도 있어요."
	return s + ("꿀 한 숟갈이면 될 텐데." if a else "꿀은 있으니, 이제 사과만 하나." if h else "급할 것 없어요. 사과는 나무 밑에, 꿀은 벌들 곁에 있어요.")
var bird: MeshInstance3D
var birds := 0
var fruit: Node3D
## One square of paper: a body folded in two, a neck, a tail, and two wings.
static func fold_bird(c: Color) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, d: Vector3, k: float):
		var n := (b - a).cross(d - a).normalized()
		for v in [a, b, d]:
			s.set_normal(n if n.y > 0. else -n)
			s.set_color(c * k)
			s.add_vertex(v)
	for q in [-1., 1.]:
		var keel := Vector3(0, 0, 0)
		var back := Vector3(0, .085, -.01)
		tri.call(Vector3(0, .05, .1), keel, Vector3(q * .035, .06, 0), .94)
		tri.call(Vector3(0, .05, -.1), keel, Vector3(q * .035, .06, 0), .9)
		tri.call(Vector3(0, .05, .1), back, Vector3(q * .035, .06, 0), 1.)
		tri.call(Vector3(0, .05, -.1), back, Vector3(q * .035, .06, 0), .97)
		tri.call(Vector3(0, .05, .1), Vector3(q * .014, .05, .075), Vector3(0, .17, .15), 1.) # the neck
		tri.call(Vector3(0, .17, .15), Vector3(q * .012, .158, .14), Vector3(0, .135, .2), .9) # bent down at the end
		tri.call(Vector3(0, .05, -.1), Vector3(q * .014, .05, -.075), Vector3(0, .17, -.18), .96)
		tri.call(Vector3(q * .03, .062, .07), Vector3(q * .03, .062, -.07), Vector3(q * .2, .15, -.02), 1.)
		tri.call(Vector3(q * .03, .062, -.07), Vector3(q * .13, .11, -.075), Vector3(q * .2, .15, -.02), .93)
	var o := MeshInstance3D.new()
	o.mesh = s.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = .95
	o.material_override = m
	return o
const SQUARES := [Color("#fff8ea"), Color("#f4cdbf"), Color("#bfe0cd"), Color("#f2dfa6")]
const SILL := Vector3(4.66, 1.54, .425)
func _bird() -> void:
	if main.shop.id != "fruit_room":
		return
	if is_instance_valid(bird):
		bird.queue_free() # one at a time: the square is smoothed out and used again
	bird = fold_bird(SQUARES[birds % SQUARES.size()])
	birds += 1
	bird.scale = Vector3.ONE * 1.35
	main.shop.room.add_child(bird)
	bird.position = Vector3(3.12, .86, -.45)
	bird.rotation.y = PI / 2
	var t := bird.create_tween()
	t.tween_interval(.5)
	t.tween_property(bird, "position", Vector3(3.95, 1.75, -.15), .55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(bird, "position", SILL, .45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(bird, "rotation:y", .55, .45)
func _roll() -> void:
	if not is_instance_valid(fruit):
		fruit = Goods.make("apple")
		main.shop.room.add_child(fruit)
	fruit.position = Vector3(-3.72, .785, .55)
	fruit.rotation = Vector3.ZERO
	var t := fruit.create_tween()
	t.tween_property(fruit, "position", Vector3(-3.24, .72, .55), .5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(fruit, "rotation:z", -TAU, .5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(fruit, "rotation:z", -TAU + .25, .16)
	t.tween_property(fruit, "rotation:z", -TAU, .2)

# ---- a hand to it
func doing(k: String) -> bool:
	var shop: Shop = main.shop
	var play = main.play
	match k:
		"clue_draw":
			shop.look(Vector2(-3.45, -1.85))
			play._work("drawer", func(): if slip().is_empty(): drawn = {who = main.me.who, day = Purse.day(), lit = false, found = false}, .6)
			play.job.after = func(): main.open_book("slip")
		"clue_light":
			shop.look(Vector2(0., -2.95))
			if slip().is_empty():
				play._work("peep", func(): shop.say("구멍 난 등", "벽에 점만 가득해요. 쪽지를 대면 그림이 될 것 같아요."), .6)
				return true
			play._work("read", func(): if drawn: drawn.lit = true, .7)
			play.job.len = 1.1
			play.job.after = func(): main.open_book("slip")
		"clue_book":
			shop.look(Vector2(3.6, .3))
			var s := slip()
			play._work("read", func():
				if s.is_empty():
					shop.say("다녀온 곳 수첩", "오늘 쪽은 아직 비어 있어요. 비어 있어도 괜찮은 쪽이래요.")
				elif drawn.found:
					shop.say("다녀온 곳 수첩", "%s. %s" % [s[1], s[5]])
				else:
					shop.say("다녀온 곳 수첩", "“%s”\n아직 못 찾았어요. 내일이면 다른 데가 먼저 보일지도 몰라요." % s[2]), .7)
			play.job.len = 2.2
		"wind_meter":
			shop.look(Vector2(-3.6, .45))
			play._work("peep", func(): shop.say("%s · %s" % [HOUR[main.sky.time], SKY[main.sky.weather]], shop.next(k, measured())), .35)
		"wind_board":
			shop.look(Vector2(0., -2.9))
			play._work("peep", func(): pass, .5)
			play.job.len = .9
			play.job.after = func(): main.open_book("sky")
		"wind_scope":
			shop.look(Vector2(3.25, -1.5))
			play._work("peep", func(): pass, .5)
			play.job.len = .9
			play.job.after = func(): main.open_book("scope")
		"fruit_sort":
			shop.look(Vector2(-3.65, .55))
			play._work("drawer", func():
				_roll()
				shop.say("견본 사과", shop.next(k, ROLLED)), .3)
		"fruit_card":
			shop.look(Vector2(-1.15, -2.75))
			play._work("read", func(): shop.say("조리 수첩", recipe()), .7)
			play.job.len = 2.2
		"fruit_fold":
			shop.look(Vector2(3.55, -.45))
			play._work("pat", func():
				_bird()
				shop.say("종이새", shop.next(k, FOLDED)), 1.1)
			play.job.len = 1.7
		_: return false
	return true

# ---- what opens over the picture
static func draw(b: Book) -> void:
	var v: Pavilions = b.main.shop.pav
	match b.mode:
		"slip": v._slip(b)
		"sky": v._sky(b)
		"scope": v._scope(b)
func _slip(b: Book) -> void:
	var s := slip()
	if s.is_empty(): # five in the morning came in between
		b.close.call_deferred()
		return
	var wide: bool = drawn.lit
	var p := b._sheet(Rect2(330 if wide else 500, 190, 940 if wide else 600, 500))
	var d := Kst.date(drawn.day)
	b._words(p, "%d월 %d일의 쪽지" % [d.month, d.day], Rect2(44, 40, 420, 30), 20, Book.SOFT)
	b._words(p, s[2], Rect2(44, 84, 512, 190), 38, Book.INK, false, true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for i in 3:
		var c := b._cell(p, Rect2(44 + i * 172, 290, 160, 64), false)
		b._words(c, s[3][i], Rect2(0, 17, 160, 32), 22, Book.INK, true)
	b._words(p, s[5] if drawn.found else "가 보고 싶을 때 가면 돼요. 오늘이 아니어도 괜찮아요." if wide else "안쪽 등에 비춰 보면 그림이 하나 더 보여요.", Rect2(44, 396, 512, 64), 21, Book.BLUE if drawn.found else Book.SOFT)
	if wide:
		var c := Pricks.new()
		c.k = s[4]
		c.position = Vector2(584, 64)
		c.size = Vector2(316, 316)
		p.add_child(c)
		b._words(p, "%s 모양이에요" % s[4], Rect2(584, 396, 316, 40), 24, Book.INK, true)
	b._press(p, "×", Rect2(p.size.x - 64, 16, 48, 48), b.close)
func _sky(b: Book) -> void:
	var l := skies()
	var p := b._sheet(Rect2(380, 180, 840, 520))
	b._words(p, "구름판", Rect2(44, 34, 300, 60), 42, Book.INK, false, true)
	b._press(p, "×", Rect2(776, 16, 48, 48), b.close)
	for i in 2:
		var c := Panel.new()
		c.add_theme_stylebox_override("panel", b._style(Book.CELL, 22))
		c.position = Vector2(44 + i * 388, 116)
		c.size = Vector2(364, 260)
		p.add_child(c)
		b._words(c, "지금" if i == 0 else "다음 하늘까지 %d분" % l[2] if l[1] else "다음 하늘", Rect2(0, 20, 364, 30), 21, Book.SOFT, true)
		if l[i]:
			var g := Hud.Badge.new()
			g.k = l[i][1] if l[i][1] != "clear" else l[i][0]
			g.custom_minimum_size = Vector2(36, 32)
			g.size = Vector2(36, 32)
			g.scale = Vector2(3.4, 3.4)
			g.position = Vector2(182 - 18 * 3.4, 66)
			c.add_child(g)
			b._words(c, "%s, %s" % [HOUR[l[i][0]], SKY[l[i][1]]], Rect2(0, 196, 364, 44), 32, Book.INK, true)
		else:
			b._words(c, "혼자 있을 때는 하늘을\n내가 바꾸니까 비워 둬요", Rect2(0, 104, 364, 70), 22, Book.SOFT, true)
	var wet: bool = l[0][1] != "clear" or l[1] and l[1][1] != "clear"
	b._words(p, "우산 챙겨 갈까요?" if wet else "우산은 두고 가도 되겠어요." if l[1] else "지금은 우산 없이 나가도 돼요.", Rect2(44, 424, 420, 40), 25, Book.INK)
	if wet:
		b._press(p, "내 우산 보기", Rect2(576, 412, 220, 58), func():
			b.to("wardrobe")
			b.slot = "brolly"
			b.draw_all(), true)
	if l[1]: # both sides turn over together, on the hour
		var e := Hour.new()
		e.v = self
		e.b = b
		e.was = l
		p.add_child(e)
func _scope(b: Book) -> void:
	var dim := ColorRect.new()
	dim.color = Color(.05, .05, .09, .62)
	dim.position = Vector2(-1600, -900)
	dim.size = Vector2(4800, 2700)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: b.close.call_deferred())
	b.stage.add_child(dim)
	var r := ColorRect.new()
	r.position = Vector2(490, 90)
	r.size = Vector2(620, 620)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = glass()
	b.stage.add_child(r)
	var t := b._words(b.stage, main.shop.next("wind_scope", seen()), Rect2(300, 740, 1000, 44), 27, Color("#fff6e4"), true)
	t.name = "Seen"
	b._press(b.stage, "눈 떼기", Rect2(720, 800, 160, 52), b.close)
func glass() -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = preload("res://shaders/scope.gdshader")
	var g: Array = GLASS[main.sky.time]
	var wet: bool = main.sky.weather != "clear"
	for i in 3:
		var c: Color = g[i]
		q.set_shader_parameter(["up", "low", "puff"][i], c.lerp(Color("#8795a3") * (.35 if main.sky.time == "night" else 1.), .6) if wet else c)
	q.set_shader_parameter("stars", 0. if wet else g[3])
	q.set_shader_parameter("full", .62 if wet else .5 if main.sky.time != "night" else .36)
	q.set_shader_parameter("wet", 1. if main.sky.weather == "rain" else 0.)
	q.set_shader_parameter("snow", 1. if main.sky.weather == "snow" else 0.)
	q.set_shader_parameter("drift", 0. if Prefs.now.calm else 1.)
	return q
class Hour extends Control:
	var v: Pavilions
	var b: Book
	var was: Array
	func _process(_dt: float) -> void:
		if b.mode == "sky" and b.visible and v.skies() != was:
			was = v.skies()
			b.draw_all.call_deferred()
## The lamp on a slip: pricks of light along the edge of one thing.
class Pricks extends Control:
	var k := ""
	const ARC := 24
	static func arc(x: float, y: float, r: float, from := 0., to := TAU, sy := 1.) -> Array:
		return range(ARC + 1).map(func(i): return Vector2(x + cos(lerpf(from, to, i / float(ARC))) * r, y + sin(lerpf(from, to, i / float(ARC))) * r * sy))
	static func lines(what: String) -> Array: # in a field from -1 to 1, y down
		var v := func(l: Array) -> Array: return range(0, l.size(), 2).map(func(i): return Vector2(l[i], l[i + 1]))
		match what:
			"봉투": return [v.call([-.7, -.45, .7, -.45, .7, .45, -.7, .45, -.7, -.45]), v.call([-.7, -.45, 0., .1, .7, -.45])]
			"등불": return [v.call([-.3, -.45, .3, -.45, .45, 0., .3, .45, -.3, .45, -.45, 0., -.3, -.45]), v.call([-.5, -.45, 0., -.75, .5, -.45]), v.call([0., -.45, 0., .45]), v.call([-.35, .58, .35, .58])]
			"새싹": return [v.call([0., .7, .03, .3, 0., -.05]), arc(-.36, -.25, .36, 0., TAU, .5), arc(.36, -.25, .36, 0., TAU, .5)]
			"빵": return [arc(0., 0., .75, 0., TAU, .5), v.call([-.35, -.2, -.2, .1]), v.call([-.05, -.25, .1, .08]), v.call([.25, -.22, .4, .08])]
			"단추": return [arc(0., 0., .68), arc(0., 0., .5), arc(-.16, -.16, .07), arc(.16, -.16, .07), arc(-.16, .16, .07), arc(.16, .16, .07)]
			"의자": return [v.call([-.4, .75, -.4, -.75, .1, -.75, .1, .05]), v.call([-.4, .05, .5, .05, .5, .75]), v.call([-.4, -.4, .1, -.4]), v.call([.1, .05, .1, .5])]
			"물고기": return [arc(-.1, 0., .55, 0., TAU, .6), v.call([.42, 0., .8, -.32, .8, .32, .42, 0.]), arc(-.38, -.07, .05), v.call([-.2, -.33, .1, -.52, .25, -.25])]
			"눈금": return [v.call([-.2, -.8, .2, -.8, .2, .8, -.2, .8, -.2, -.8])] + range(7).map(func(i): return v.call([-.2, -.6 + i * .2, .08 if i % 3 == 0 else -.04, -.6 + i * .2]))
			"곰": return [arc(0., .1, .6, 0., TAU, .9), arc(-.45, -.45, .2, PI * .6, PI * 2.1), arc(.45, -.45, .2, -PI * 1.1, PI * .4), arc(0., .28, .2, 0., TAU, .75), arc(-.25, 0., .09, PI, TAU), arc(.25, 0., .09, PI, TAU)]
		return []
	func _draw() -> void:
		var c := size / 2.
		draw_circle(c, c.x, Color("#3a3560"), true, -1., true)
		for i in 26: # the other holes, out of focus
			var a := i * 2.4
			draw_circle(c + Vector2.from_angle(a) * sqrt(i / 26.) * c.x * .93, 2.2, Color(1., .85, .6, .16), true, -1., true)
		for l in lines(k):
			var left := 0.
			for i in l.size() - 1:
				var a: Vector2 = l[i]
				var d: Vector2 = l[i + 1] - a
				var long := d.length()
				while left <= long:
					var q := c + (a + d * (left / maxf(long, .001))) * c.x * .86
					draw_circle(q, 6.5, Color(1., .8, .45, .22), true, -1., true)
					draw_circle(q, 3.1, Color("#ffe6ae"), true, -1., true)
					left += .085
				left -= long
