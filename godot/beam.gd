class_name Beam extends RefCounted
## The chapters of the brother and the sister: 가붕 at his light, 럭스 at her counter (design paper 18). So far the first of each; the rest is written
## there, line for line, and waits. The words are here; the steps they are made of are in story.gd.
const WHO := ["gabung", "lux"]
const TITLES := {gabung = {14: "세 번 깜빡"}, lux = {14: "첫 손님 값"}}
const ROOM := {gabung = {14: "lens"}, lux = {14: "harbor"}}
const NOTES := {gabung = {14: "밤에 등대 꼭대기로 와라! 계단은 백서른두 칸이다! 네 신호를 하나 정해야겠다!"}, lux = {14: "오늘 첫 손님 하러 오실래요? 벌써 네 분 다녀가셨지만요! 낮에 기록소에 있을게요!"}}
const COLD := {gabung = {14: "왜 꼭 세 번이야?"}, lux = {14: "오늘도 첫 손님 값이야?"}}
const AFTER := {gabung = {14: ["어젯밤 네 신호를 보냈다! 짧게, 길게! 갈매기가 먼저 대답했다! 너는 대답 안 해도 된다!", "어젯밤 두 번 깜빡였다! 봤으면 됐다! 못 봤으면 잘 잔 것이니 더 됐다!"]},
	lux = {14: ["두 번째 손님 값, 벌써 세 분이 물어보셨어요! 웃음이 두 배로 들어와요. 저 부자예요!", "어제 첫 손님이었던 사람이에요! …저요! 아직도 좀 신나요."]}}
const LEVER := Vector2(1.75, -1.55) # in the glass room: what makes it blink
const PLATE := Vector3(1.702, .985, -1.482)
const COUNTER := Vector2(2.75, -2.15)
const FRONT := Vector2(2.35, -1.25) # before it, where you stand
const BOOK := Vector3(2.42, .98, -2.2)
const CARD := Vector3(3.596, .946, -1.586)
## When the great light goes dark, in seconds: [from, to, …]. Short and long; and twice, which means: how are you.
const MINE := [[0., .32, .8, 1.95], [0., .4, .95, 1.35]]
var s: Story
var main: Node3D
var keeper := {} # 가붕 is not one of the crowd: he walks by himself (main.G). This is how the story sees him
var things: Array[Node3D] = []
var greeted := -1 # the day of the last night on which it blinked for you
var out_t := 0.

func _init(story: Story) -> void:
	s = story
	main = s.main
func him() -> Dictionary:
	if keeper.is_empty():
		keeper = {who = "gabung", name = "가붕", act = "idle", v = 0.}
	keeper.p = main.G.p
	keeper.fig = main.G.fig
	keeper.home = main.G.a
	return keeper
func here(w: String) -> bool:
	var k: String = ROOM[w].get(s.ready(w), "")
	return k != "" and main.shop.id == k and (main.G.post == k if w == "gabung" else Shop.inside_at(s.tales.body(w).p) == k)
func begin(w: String, _step: int, r: int) -> void:
	if w == "gabung":
		_three(r)
	else:
		_first(r)
func stop() -> void:
	him().erase("secret")
	main.P.fig.give_prop(null)
	marks()
func marks() -> void:
	for n in things:
		if is_instance_valid(n):
			n.queue_free()
	things = []
	if s.pick_of("gabung", 14) >= 0:
		_lay(["signalmine", "signaltwo"][s.pick_of("gabung", 14)], "lens", PLATE, -.6)
	if s.pick_of("lux", 14) >= 0:
		_lay(["pricetwice", "pricefirst"][s.pick_of("lux", 14)], "harbor", CARD, -.35, 1.15)
func _lay(k: String, room: String, p: Vector3, a: float, size := 1.) -> Node3D:
	var n := Goods.make(k)
	main.add_child(n)
	n.position = s.tales._in(room, p)
	n.rotation.y = a
	n.scale = Vector3.ONE * size
	things.append(n)
	return n
func _by_lever() -> void: # beside it, and not in his way
	main.glide(Shop.base("lens") + Vector2(1.16, -1.36))
	main.face(main.P, Shop.base("lens") + LEVER)
func _at(room: String, p: Vector2, r: float) -> Callable:
	return func(): return main.P.p.distance_to(Shop.base(room) + p) < r

# ---- 가붕, 14: three times for everybody, and one that is only for you
func _three(r: int) -> void:
	await s.say(["좋은 질문이다! 한 번은 갈매기가 지나가도 깜빡인다! 두 번은 우연이라고 우길 수 있다!", "세 번은 아무도 우연이라고 안 한다! 누가 거기서, 괜찮다고 하는 거다!"])
	s.shut()
	await s.press("신호 손잡이 당기기", _at("lens", LEVER, 1.5))
	_by_lever()
	main.shop.wink = 2.98
	await s.hands("drawer")
	s.quiet()
	await s.wait(3.)
	s.voice("…댕.", Vector3(29.1, 3., 12.9))
	main.toast("멀리 항구에서 종이 한 번 울렸어요")
	await s.wait(1.8)
	await s.say(["들었나! 럭스다! 자기 전에 종을 한 번 친다! 저쪽도 괜찮다는 뜻이다!", "말로 하면 되지 않느냐고들 한다! 말은 여기서 거기까지 가는 동안 식는다! 불은 안 식는다!"])
	await s.say(["너한테도 하나 있어야겠다! 밤에 네 쪽으로 보내는 신호다! 뭐가 좋으냐!"])
	var a: int = await s.ask("짧게 한 번, 길게 한 번.", "네가 정해 줘. 알아볼게.")
	if a == 0:
		s.shut()
		await s.press("내 신호 보내 보기", _at("lens", LEVER, 1.5))
		_by_lever()
		main.shop.flash(MINE[0])
		await s.hands("drawer")
		s.quiet()
		await s.wait(1.8)
		await s.say(["짧게! 길게! …발소리 같군.", "문 앞까지 와서, 한 번 멈췄다가 들어오는 사람 발소리다! 좋다! 외웠다!"])
	else:
		await s.say(["내가? …좋다! 다섯 번이다! 아니다, 너무 길다! 세다가 졸릴 것이다!"])
		s.quiet()
		await s.wait(1.6)
		await s.say(["…두 번이다. 안부라는 뜻이다."])
		s.quiet()
		main.shop.flash(MINE[1])
		await s.wait(2.2)
		await s.say(["잘 자라는 말을 내 목소리로 하면 다 깬다. 그래서 불로 한다."])
	_lay(["signalmine", "signaltwo"][a], "lens", PLATE, -.6)
	await s.say(["적어서 손잡이에 걸어 두겠다! 폭풍이 와도 안 잊는다! 이제 내려가라! 계단은 내려갈 때가 더 길다! 난간 잡아라!"])
	s._finish(r, a)

# ---- 럭스, 14: what she loses on every sale, and what for
func _first(r: int) -> void:
	await s.say(["당연하죠! 오늘 첫 손님이세요! …아까 그분도 첫 손님이셨지만요!", "미끼 열 개에 웃음 한 번이요! 외상도 돼요! 장부 보실래요? 자랑스러운 장부예요!"])
	var book := _lay("tabbook", "harbor", BOOK, -.35, 1.1)
	s.shut()
	await s.press("외상 장부 넘겨 보기", _at("harbor", FRONT, 1.35))
	main.face(main.P, Shop.base("harbor") + Vector2(BOOK.x, BOOK.z))
	main.hud.note("외상 장부", "첫 손님 값. 첫 손님 값. 또 첫 손님 값. 합계 칸에는 해님이 그려져 있어요.")
	await s.hands("read")
	s.quiet()
	main.hud.bubble(main.me.who, "…이거, 팔 때마다 손해잖아.")
	await s.wait(2.4)
	main.hud.note("", "")
	await s.say(["앗. 거기까지 세셨어요? 빨리 넘기면 아무도 안 세던데!"])
	s.quiet()
	await s.wait(.9)
	await s.say(["첫 손님은요, 얼굴이 달라요. ‘제가 처음이에요?’ 하고 한 번 더 웃거든요.", "그거 보려면 매일, 다들 첫 손님이어야 하잖아요. 그러니까 손해 아니에요. 제가 사는 거예요!"])
	var a: int = await s.ask("그럼 나는 두 번째 손님 할래.", "오늘은 네가 첫 손님 해.")
	if a == 0:
		await s.say(["두 번째요?! …그 값은 안 정해 놨는데. 아무도 하겠다고 안 했거든요!"])
		s.quiet()
		s.her().fig.clip = "peep"
		await s.wait(1.8)
		s.her().fig.clip = ""
		await s.say(["정했어요! 두 번째 손님 값은 웃음 두 번! 저 한 번, {me} 님 한 번!"])
		s.shut()
		await s.press("웃어 보이기", _at("harbor", FRONT, 1.6))
		s.quiet()
		main.face(main.P, s.her().p)
		main.P.fig.smile = 3.
		s.her().fig.smile = 3.
		await s.wait(2.2)
		await s.say(["…세상에. 이거 남는 장사네요!"])
	else:
		await s.say(["네? 저요? 저는 파는 사람인데요?"])
		s.shut()
		await s.press("손님 부르기", _at("harbor", FRONT, 1.6))
		s.quiet()
		main.face(main.P, s.her().p)
		main.P.fig.clip = "ear"
		main.hud.bubble(main.me.who, "어서 오세요! 오늘 첫 손님이시네요!")
		await s.wait(2.3)
		main.P.fig.clip = ""
		await s.say(["어, 저기, 그럼… 반짝이는 거 하나요. 얼마예요?"])
		s.quiet()
		main.hud.bubble(main.me.who, "첫 손님 값으로 드릴게요.")
		s.her().fig.smile = 3.4
		await s.wait(2.6)
		await s.say(["…아. 이런 기분이구나.", "저 지금 한 번 더 웃었죠? 봤죠? 그거예요! 제가 사는 게 그거예요!"])
	if is_instance_valid(book):
		things.erase(book)
		book.queue_free()
	_lay(["pricetwice", "pricefirst"][a], "harbor", CARD, -.35, 1.15)
	await s.say(["이거 계산대에 세워 둘래요! 오늘은 안 팔아요. 구경만 하세요!"])
	s._finish(r, a)

## Every night, once, when you are out under the sky: it blinks the way you have agreed on.
func step(dt: float) -> void:
	if s.running() and s.who in WHO and s.step_ > 0 and main.shop.going.is_empty() and main.shop.id != ROOM[s.who].get(s.step_, ""):
		s.stop() # you have gone; it can be begun again any day
	if greeted == Purse.day() or main.sky.time != "night" or main.sky.scene != "" or main.shop.inside() or not main.started or main.title.visible or main.talking or s.running() or main.c.wide or s.pick_of("gabung", 14) < 0 or int(s.rec("gabung").day) == Purse.day():
		out_t = 0.
		return
	out_t += dt
	if out_t > 7.:
		greeted = Purse.day()
		var a := s.pick_of("gabung", 14)
		main.shop.flash(MINE[a])
		main.toast(["등대가 짧게 한 번, 길게 한 번 깜빡였어요. 내 신호예요", "등대가 두 번 깜빡였어요. 잘 자라는 말이래요"][a])
