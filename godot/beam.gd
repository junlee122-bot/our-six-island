class_name Beam extends RefCounted
## The chapters of the brother and the sister: 가붕 at his light, 럭스 at her counter (design paper 18). What is not in TITLES yet is written
## there, line for line, and waits. The words are here; the steps they are made of are in story.gd.
const WHO := ["gabung", "lux"]
const TITLES := {gabung = {14: "세 번 깜빡", 30: "큰 목소리", 60: "꺼진 불"}, lux = {14: "첫 손님 값", 30: "저울의 비밀", 45: "진짜 무게", 60: "오빠 몰래"}}
const ROOM := {gabung = {14: "lens", 30: "", 45: "lens", 60: "light", 100: "lens"}, lux = {14: "harbor", 30: "harbor", 45: "harbor", 60: "glint"}}
const NOTES := {gabung = {14: "밤에 등대 꼭대기로 와라! 계단은 백서른두 칸이다! 네 신호를 하나 정해야겠다!", 30: "내일이나 모레, 방파제에서 목소리를 재겠다! 해 있을 때 광장에서 나를 잡아라! 목은 쉬게 해 둬라!",
	45: "밤을 새 보겠나! 재미는 없다! 국은 있다! 밤에 꼭대기로 와라!", 60: "해 질 녘에 등대 1층으로 와라. 보여 줄 쪽이 하나 있다.", 100: "오늘 밤에 올 수 있나. 부탁이 있다. 크게 말할 일은 아니다."}, lux = {14: "오늘 첫 손님 하러 오실래요? 벌써 네 분 다녀가셨지만요! 낮에 기록소에 있을게요!", 30: "저울 한번 봐 주실래요? 고장은 아니에요! 고장보다 조금 부끄러운 거예요! 낮에 기록소로요!",
	45: "고백할 거 있어요! 무게 얘기예요! 제 무게 말고요! 낮에 기록소로 와요!", 60: "밤에 안쪽 구슬방으로 와 줄래요? 파는 거 없어요. 보여 드릴 게 있어서요."}}
const COLD := {gabung = {14: "왜 꼭 세 번이야?", 30: "왜 그렇게 크게 말해?", 45: "밤새 혼자 있는 거야?", 60: "오늘은 목소리가 작네?", 100: "요즘 잠은 자?"}, lux = {14: "오늘도 첫 손님 값이야?", 30: "저울 바늘이 왜 저기 있어?", 45: "오늘은 왜 조용해?", 60: "저기 말아 둔 종이는 뭐야?"}}
const AFTER := {gabung = {14: ["어젯밤 네 신호를 보냈다! 짧게, 길게! 갈매기가 먼저 대답했다! 너는 대답 안 해도 된다!", "어젯밤 두 번 깜빡였다! 봤으면 됐다! 못 봤으면 잘 잔 것이니 더 됐다!"],
		30: ["네 목소리, 어제 부표까지 갔다! 오늘은 쉬어라! 목도 쉬는 날이 있어야 한다!", "…들리나. 시험해 본 거다. 스무 걸음 안에서는 이걸로 된다."],
		45: ["담요를 말리는 김에 네 것도 널었다! 나란히 걸려 있으니 깃발 같더군!", "어제는 네 시에 깼다. 아무도 안 깨웠는데. 버릇이 든 모양이다."],
		60: ["그 쪽을 다시 폈다. 한 줄이 있더군. 내 글씨가 아니라서 좋았다.", "그 쪽은 아직 비어 있다. 이제는 그냥 넘어간다. 손이 안 멈춘다."],
		100: ["낮에 럭스가 묻더군. 얼굴이 왜 그러냐고. 잤다고 했다. 안 믿더군.", "네 시에 또 깼다. 국은 없었다. 그래도 배가 안 고팠다."]},
	lux = {14: ["두 번째 손님 값, 벌써 세 분이 물어보셨어요! 웃음이 두 배로 들어와요. 저 부자예요!", "어제 첫 손님이었던 사람이에요! …저요! 아직도 좀 신나요."],
		30: ["공범님! 오늘도 세 분이 기뻐하셨어요. 저울한테는 제가 잘 말해 둘게요!", "조약돌이요, 밖에 꺼내 놨더니 다들 물어봐요. 대답은 아직 못 했어요. 언젠가 할게요!"],
		45: ["셋째 줄, 지나갈 때마다 봐요. 줄었는데 안 부끄러워요. 이상하죠?", "기뻤던 무게 쪽은요, 제가 밑줄도 그었어요. 연하게요!"],
		60: ["어제 같이 가 준다고 했을 때요, 발소리가 둘이라고 생각하니까 안 떨렸어요. 말은 아직 반이에요.", "구슬이요, 어제도 안 굴러갔어요. 제가 눌러 놨거든요. 내일은 손 떼 볼래요."]}}
const LEVER := Vector2(1.75, -1.55) # in the glass room: what makes it blink
const PLATE := Vector3(1.702, .985, -1.482)
const COUNTER := Vector2(2.75, -2.15)
const FRONT := Vector2(2.35, -1.25) # before it, where you stand
const BOOK := Vector3(2.42, .98, -2.2)
const CARD := Vector3(3.596, .946, -1.586)
const JETTY := Vector2(9.3, 35.9) # the end of the long arm of the pier, where he measures a voice
const SEAWARD := -.45
const POST := Vector2(7.6, 36.75)
const DESK := Vector2(2.75, -.95) # in his room at the foot of the tower
const LOG := Vector3(3.18, .775, -1.02)
const SCALE := Vector3(1.86, .946, -2.36)
const STONE := [Vector3(1.99, .95, -2.24), Vector3(2.08, .946, -2.12)] # half under it, and out beside it
const BOARD := Vector3(-.4, 1.42, -4.12) # the third line
const READ := Vector2(-.6, -3.05) # before the board
const FLOOR := Vector2(.15, .35) # of her own room, where a big sheet can be unrolled
const RUG := .06 # how high its rug lies
const HUNG := Vector3(-1.62, 1.72, -2.94)
## When the great light goes dark, in seconds: [from, to, …]. Short and long; and twice, which means: how are you.
const MINE := [[0., .32, .8, 1.95], [0., .4, .95, 1.35]]
var s: Story
var main: Node3D
var keeper := {} # 가붕 is not one of the crowd: he walks by himself (main.G). This is how the story sees him
var things: Array[Node3D] = []
var moved := false # he has been taken from his rounds
var place = null # where the two of you have gone from the room it began in: another room, or a spot outside. null: nowhere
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
	if w == "gabung" and k == "": # on his rounds, by day
		return s.ready(w) == 30 and main.G.post == "" and not main.shop.inside() and main.sky.time == "day"
	return k != "" and main.shop.id == k and (main.G.post == k if w == "gabung" else Shop.inside_at(s.tales.body(w).p) == k)
func begin(w: String, step_: int, r: int) -> void:
	match "%s%d" % [w, step_]:
		"gabung14": _three(r)
		"gabung30": _loud(r)
		"gabung60": _blank(r)
		"lux14": _first(r)
		"lux30": _kind(r)
		"lux45": _true(r)
		"lux60": _far(r)
func _gone() -> bool:
	if place is Vector2:
		return main.shop.inside() or main.P.p.distance_to(place) > 16.
	return main.shop.id != (place if place is String else ROOM[s.who].get(s.step_, ""))
func stop() -> void:
	place = null
	main.sky.scene_sky = ""
	_let_go()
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
	var g := s.pick_of("gabung", 30)
	if g >= 0:
		_out(["chalkfar", "chalknear"][g], POST, 2.9)
	g = s.pick_of("gabung", 60)
	if g >= 0:
		_lay(["logline", "loggrass"][g], "light", LOG, -1.42)
	var a := s.pick_of("lux", 30)
	if a >= 0 or s.ready("lux") == 30:
		_lay("scale", "harbor", SCALE, -.35, 1.1)
	if a >= 0:
		_lay("pebble", "harbor", STONE[a], .4)
	a = s.pick_of("lux", 45)
	if a >= 0:
		_lay(["lineone", "linetwo"][a], "harbor", BOARD, 0.)
	a = s.pick_of("lux", 60)
	if a == 0:
		_lay("wallmap", "glint", HUNG, 0.)
	elif a == 1:
		_lay("seamap", "glint", Vector3(FLOOR.x, RUG, FLOOR.y), .12, 1.25)
		_lay("marble", "glint", Vector3(FLOOR.x + .27, RUG + .01, FLOOR.y - .16), 0.)
func _take(n: Node3D) -> void: # away again
	things.erase(n)
	if is_instance_valid(n):
		n.queue_free()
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
func _out(k: String, p: Vector2, a: float) -> Node3D: # under the sky
	var n := Goods.make(k)
	main.add_child(n)
	n.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
	n.rotation.y = a
	things.append(n)
	return n
## 가붕 set down somewhere, and he stays there until he is let go.
func _put(p: Vector2, a: float) -> void:
	var G = main.G
	moved = true
	G.p = p
	G.a = a
	G.want = a
	G.goal = null
	G.v = 0.
	G.act = "idle"
	G.wait = 1e6
	G.fig.root.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
	G.fig.root.rotation.y = a
func _let_go() -> void:
	if not moved:
		return
	moved = false
	main.G.act = "idle"
	main.G.fig.clip = ""
	main.G.wait = 3.
	main.G.post = "?"
	main.end_talk()
	main.shop.watchman(true)
## Both of you somewhere else. `at_`: a room, or where you stand outside.
func _go(at_, p: Vector2, a: float, q: Vector2, b: float) -> void:
	place = at_
	main.shop.going = {}
	main.go(p)
	main.P.act = "idle"
	main.P.goal = null
	main.P.a = a
	main.P.want = a
	if s.who == "gabung":
		_put(q, b)
	else:
		s._stand(s.her(), q, b)
	main.shop.step(0.)
## Dark for a breath, and when it is light again it is over and they have said goodbye.
func _end(r: int, a: int) -> void:
	s.quiet()
	s.seeds.words.text = ""
	s.seeds.dim_to = 1.
	await s.until(func(): return s.seeds.dim >= 1.)
	s.seeds.dim_to = 0.
	main.sky.scene_sky = ""
	place = null
	s._finish(r, a)
	_let_go()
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

# ---- 가붕, 30: a voice that had to be made
func _loud(r: int) -> void:
	await s.say(["크게? 이게 큰 건가! 이건 보통이다! 큰 건 아직 안 들려줬다!", "따라와라! 방파제에서 들려주마!"])
	await s.seeds.veil("비가 오는 날, 방파제", func():
		_go(JETTY, JETTY, SEAWARD, JETTY + Vector2(1.1, .15), SEAWARD)
		main.sky.scene_sky = "rain"
		main.sky.rain = 1.
		main.c.yaw = -2.2
		main.c.pitch = .3
		main.c.zoom = 8.)
	await s.say(["폭풍이 오면 사람 목소리는 스무 걸음도 못 간다! 나는 마흔 걸음 간다! 세 해 연습했다!", "해 봐라! 저 부표까지다! 배에 힘 주고!"])
	s.shut()
	await s.press("바다에 대고 소리 지르기", func(): return main.P.p.distance_to(JETTY) < 2.6)
	main.P.want = SEAWARD
	main.hud.bubble(main.me.who, "어이—!")
	await s.hands("holler")
	main.toast("갈매기 한 마리가 부표에서 날아올랐어요")
	await s.say(["…갈매기를 이겼다! 훌륭하다!", "왜 크게 말하냐고 물었지. 작게 말하면, 걱정하는 게 들릴까 봐서다! 이건 방파제만 안다!"])
	var a: int = await s.ask("나도 연습할래.", "여기선 작게 말해도 들려.")
	if a == 0:
		await s.say(["좋다! 배에서부터다! 아니, 타는 배 말고 네 배다!"])
		s.shut()
		await s.press("같이 소리 지르기", func(): return main.P.p.distance_to(JETTY) < 2.6)
		main.P.want = SEAWARD
		main.G.fig.clip = "holler"
		main.hud.bubble(main.me.who, "어이—!")
		s.call_out("어어어이—!!")
		await s.hands("holler")
		main.G.fig.clip = ""
		await s.say(["마흔한 걸음이다! 한 걸음은 네 몫이다! 여기 적어 두겠다!"])
	else:
		s.quiet()
		await s.wait(2.4)
		await s.say(["…들리나."])
		s.quiet()
		main.hud.bubble(main.me.who, "응. 들려.")
		await s.wait(1.8)
		await s.say(["그렇군. 여기는 스무 걸음이 안 되는군.", "…적어 두겠다. 제일 낮은 데다."])
	_out(["chalkfar", "chalknear"][a], POST, 2.9)
	await _end(r, a)

# ---- 가붕, 60: the one day on which nothing is written
func _blank(r: int) -> void:
	await s.say(["작은 게 아니다. 오늘은 아끼는 거다.", "책상에 일지가 있다. 넘겨 봐라. 빈 쪽이 하나 나온다."])
	s.shut()
	await s.press("등대 일지 넘겨 보기", _at("light", DESK, 1.2))
	main.face(main.P, Shop.base("light") + Vector2(LOG.x, LOG.z))
	main.hud.note("등대 일지", "맑음. 안개. 맑음. 파도 높음. 그리고, 아무것도 안 적힌 하루.")
	await s.hands("read")
	await s.say(["거기다. 잊어버린 게 아니다. 적을 말이 없었다."])
	main.hud.note("", "")
	s.quiet()
	await s.wait(1.4)
	await s.say(["그날 불이 꺼졌다. 기름이 얼었다. 내 탓이 아니라고들 했다. 불은 그런 걸 안 가린다.", "럭스가 배에 있었다. 아침에 와서 ‘늦잠 잤어요?’ 했다. 그 애는 아직도 모른다."])
	s.quiet()
	await s.wait(1.8)
	await s.say(["…아니, 안다. 모르는 척을 잘한다."])
	var a: int = await s.ask("그날도 적자.", "비워 둔 채로 같이 보자.")
	if a == 0:
		await s.say(["뭐라고 적나. 여덟 해를 생각했는데 못 찾았다."])
		s.shut()
		await s.press("한 줄 적어 주기", _at("light", DESK, 1.2))
		main.face(main.P, Shop.base("light") + Vector2(LOG.x, LOG.z))
		await s.hands("drawer")
		_lay("logline", "light", LOG, -1.42)
		s.quiet()
		main.hud.note("등대 일지", "꺼짐. 그래도 왔다.")
		await s.wait(3.4)
		main.hud.note("", "")
		await s.say(["…그래. 왔다. 그 말을 못 찾았다."])
	else:
		s.quiet()
		main.face(main.P, Shop.base("light") + Vector2(LOG.x, LOG.z))
		await s.wait(3.2)
		await s.say(["…둘이 보니까 그냥 빈칸이군. 혼자 볼 때는 구멍이었다."])
		s.shut()
		await s.press("마른 풀 한 줄기 끼워 두기", _at("light", DESK, 1.2))
		main.face(main.P, Shop.base("light") + Vector2(LOG.x, LOG.z))
		await s.hands("drawer")
		_lay("loggrass", "light", LOG, -1.42)
	await s.say(["국 가져가라. 식기 전에. 도시락 말고 큰 냄비 쪽이다."])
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
	_take(book)
	_lay(["pricetwice", "pricefirst"][a], "harbor", CARD, -.35, 1.15)
	await s.say(["이거 계산대에 세워 둘래요! 오늘은 안 팔아요. 구경만 하세요!"])
	s._finish(r, a)

# ---- 럭스, 30: why everybody's fish is a little bigger than they thought
func _kind(r: int) -> void:
	await s.say(["어, 손님! 잠깐만요. 저울 좀 봐 주실래요? 고장은 아니에요!"])
	s.shut()
	await s.press("빈 저울에 손가락 올려 보기", _at("harbor", FRONT, 1.5))
	main.face(main.P, Shop.base("harbor") + Vector2(SCALE.x, SCALE.z))
	await s.hands("door")
	await s.say(["손 떼 보세요. …아무것도 안 올렸는데 바늘이 조금 가 있죠? 봤어요? 봤구나."])
	s.quiet()
	await s.theirs("peep")
	var stone := _lay("pebble", "harbor", STONE[1], .4)
	await s.wait(.7)
	await s.say(["접시 밑에 조약돌이 하나 있어요.", "다들 ‘이렇게 컸나?’ 하고 좋아하시잖아요. 저 그 얼굴 하루에 여섯 번 봐요.", "작은 거 들고 시무룩하게 가시면요, 저까지 저녁밥이 안 넘어가요."])
	var a: int = await s.ask("모른 척해 줄게.", "나는 진짜로 재 줘.")
	if a == 0:
		s.quiet()
		await s.theirs("drawer")
		_take(stone)
		stone = _lay("pebble", "harbor", STONE[0], .4)
		await s.wait(.6)
		await s.say(["공범이에요, 이제! 공범 값은… 없어요. 공범은 처음이라.", "‘내가 이만한 걸 잡았어!’ 할 때 그 이만한이요, 우리가 요만큼 도운 거예요."])
	else:
		await s.say(["…작아져요. 괜찮아요?"])
		s.shut()
		await s.press("오늘 들어온 물고기 올려 보기", _at("harbor", FRONT, 1.5))
		main.face(main.P, Shop.base("harbor") + Vector2(SCALE.x, SCALE.z))
		await s.hands("drawer")
		s.quiet()
		s.her().fig.clip = "peep"
		await s.wait(1.8)
		s.her().fig.clip = ""
		await s.say(["조금 작아졌는데요. 이상하다. {me} 님 얼굴은 똑같네요.", "그럼 이 돌은 오늘 밖에서 자는 걸로 할게요."])
	s._finish(r, a)

# ---- 럭스, 45: what weighs most
func _true(r: int) -> void:
	await s.say(["기록판 셋째 줄이요. 누구 건지 아세요? {me} 님 거예요. 제가 몰래 올려 놨어요. 자랑하고 싶어서요!", "…그런데 그 무게에요, 조약돌이 들어 있어요."])
	s.quiet()
	await s.wait(1.2)
	await s.say(["말 안 하면 아무도 몰라요. 저만 알아요.", "그게 제일 무거워요. 저울에 안 올라가는데."])
	s.shut()
	await s.press("조약돌 빼고 다시 재기", _at("harbor", FRONT, 1.5))
	main.face(main.P, Shop.base("harbor") + Vector2(SCALE.x, SCALE.z))
	await s.hands("drawer")
	s.quiet()
	s.her().fig.clip = "peep"
	await s.wait(2.)
	s.her().fig.clip = ""
	await s.say(["…나왔어요. 조금 작아요. 진짜 조금이요."])
	var a: int = await s.ask("작은 쪽으로 고쳐 적자.", "두 줄 다 적자.")
	if a == 0:
		await s.say(["지울게요. 아니다, {me} 님이 적어 주세요. 저는 손이 자꾸 커져요."])
	else:
		await s.say(["기뻤던 무게랑, 진짜 무게요? …좋다. 둘 다 있었던 일이니까."])
	s.shut()
	await s.press(["셋째 줄 고쳐 적기", "셋째 줄에 두 줄 적기"][a], _at("harbor", READ, 1.2))
	main.face(main.P, Shop.base("harbor") + Vector2(BOARD.x, BOARD.z))
	await s.hands("door")
	_lay(["lineone", "linetwo"][a], "harbor", BOARD, 0.)
	s.quiet()
	await s.wait(1.2)
	if a == 0:
		await s.say(["…어? 다시 봐도 셋째예요. 조약돌 빼도 셋째예요!", "저 왜 겁먹었지?"])
	else:
		await s.say(["나란히 있으니까 사이좋아 보여요. 어느 쪽도 거짓말 같지가 않아요."])
	await s.say(["아, 가볍다. 이건 저울에 안 올려도 알겠어요!"])
	s._finish(r, a)

# ---- 럭스, 60: a sheet that has been kept rolled up
func _far(r: int) -> void:
	var map: Vector2 = Shop.base("glint") + FLOOR
	await s.say(["아, 그거요? …펴 봐도 돼요. {me} 님이면요."])
	s.shut()
	await s.press("말아 둔 종이 펴기", _at("glint", FLOOR, 1.25))
	main.face(main.P, map)
	await s.hands("drawer")
	_lay("seamap", "glint", Vector3(FLOOR.x, RUG, FLOOR.y), .12, 1.25)
	main.glide(map + Vector2(-.72, -.4))
	main.P.want = .9
	await s.to(map + Vector2(.66, -.44), 1.3)
	s.turn_to(map)
	await s.say(["저 바다 나갈 거예요. 항구 말고, 바다요.", "부표 다섯 개 지나서요. 그다음은 아무도 안 재 본 데예요."])
	s.quiet()
	s.turn_to(map)
	main.face(main.P, map)
	var ball := _lay("marble", "glint", Vector3(FLOOR.x - .3, RUG + .01, FLOOR.y + .2), 0.)
	main.toast("구슬 하나가 지도 위를 굴러가요. 부표 하나, 둘, 셋…")
	var roll := ball.create_tween()
	roll.tween_property(ball, "position", s.tales._in("glint", Vector3(FLOOR.x + .27, RUG + .01, FLOOR.y - .16)), 2.4).set_trans(Tween.TRANS_SINE)
	roll.parallel().tween_property(ball, "rotation:z", -9., 2.4).set_trans(Tween.TRANS_SINE)
	await s.wait(2.8)
	s.shut()
	await s.press("구슬 멈춰 주기", _at("glint", FLOOR, 1.25))
	main.face(main.P, map)
	await s.hands("drawer")
	await s.say(["오빠한테는 말 못 했어요. 옛날에 바다에서 밤을 보낸 적이 있는데, 그 얘기만 하면 오빠 목소리가 커지거든요.", "커지는 게 아니라… 커져야 되는 거예요, 그건."])
	var a: int = await s.ask("가붕한테 말하자. 같이 가 줄게.", "말할 날은 네가 골라.")
	if a == 0:
		await s.say(["…문 앞까지만요. 말은 제가 할게요.", "그럼 이거 이제 말아 두면 안 되겠다. 벽에 걸래요. 숨긴 게 아닌 것처럼요!"])
		s.shut()
		await s.press("지도 벽에 걸어 주기", _at("glint", FLOOR, 2.2))
		await s.hands("drawer")
		marks()
		_lay("wallmap", "glint", HUNG, 0.)
		s.quiet()
		s.turn_to(Shop.base("glint") + Vector2(HUNG.x, HUNG.z))
		await s.wait(1.6)
		s.turn_to(main.P.p)
		await s.say(["걸어 놓으니까 진짜 갈 사람 방 같아요. …갈 거지만요!"])
	else:
		await s.say(["그럼 이 구슬이 저절로 굴러가는 날이요. 안 굴러가면 안 가는 거고."])
		s.quiet()
		s.turn_to(map)
		await s.theirs("drawer")
		s.turn_to(main.P.p)
		await s.say(["…안 굴러가게 눌러 놓는 거, 봤죠.", "겁쟁이네, 저. 그래도 말아 두지는 않을게요. 오늘은 여기까지요."])
	s._finish(r, a)

## Every night, once, when you are out under the sky: it blinks the way you have agreed on.
func step(dt: float) -> void:
	if s.running() and s.who in WHO and s.step_ > 0 and main.shop.going.is_empty() and s.seeds.dim_to < .5 and s.seeds.dim < .5 and _gone():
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
