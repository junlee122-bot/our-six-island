class_name Seeds extends RefCounted
## 나세라's chapters. Five for every friend: what is sown, and the one square in her book that has stayed empty (design paper 18).
## And five others with 호현 alone, who has those instead (design paper 11): two people who have never met, and whose hands do not seem to know it.
## Nothing in them says why. Nobody is told that there was a life before this one, neither says what they are to each other, and no lantern is spoken of here:
## whether 호현 ever gives one is another matter altogether (design paper 36).
const WHO := "nasera"
const TITLES := {14: "세 봉지", 30: "이름표", 45: "모래바람", 60: "싹이 트지 않는 씨", 100: "빈칸"}
const DUET := {40: "두 번째 찻잔", 48: "이슬 마르기 전", 56: "같은 소용돌이", 72: "봉투 속 한 줄", 100: "말하지 않은 것"}
const NOTES := {14: "몫을 꺼내 두었습니다. 세 봉지입니다. 해가 있을 때 가게로 오십시오.", 30: "밤에 표본을 정리합니다. 읽어 주실 분이 있으면 빠릅니다. 보라색 문입니다.",
	45: "오늘은 바람이 셉니다. 문을 두 번 잠가 두겠습니다. 두드리시면 두 번 열겠습니다.", 60: "화분 하나를 보여 드리려고 합니다. 아무것도 나지 않은 화분입니다. 밤에 표본방으로 오십시오.",
	100: "드릴 말씀이 있습니다. 적으려니 글씨가 흔들려서, 직접 보셔야 하겠습니다. 밤에 표본방으로 오십시오."}
const DUET_NOTES := {40: "가게에 들러 주시겠습니까. 여쭐 것이 있습니다. 급하지 않습니다. 급하지 않은데 두 번 적었습니다.", 48: "이슬이 마르기 전에 이랑을 돕니다. 길이 좁습니다. 두 사람이면 조금 더 좁습니다. 그래도 괜찮으시면 가게로 와 주십시오.",
	56: "밤에 표본방에서 그림을 그립니다. 종이를 두 장 잘랐습니다. 한 장만 자르려고 했습니다.", 72: "부칠 편지가 있습니다. 우체국은 혼자 갈 수 있습니다. 그런데 문 앞에서 늘 돌아옵니다. 가게에 들러 주십시오.",
	100: "감나무가 제 키를 넘었다고 들었습니다. 들은 것이 아니라 보았습니다. 비가 오기 전에 가게로 와 주십시오."}
const COLD := {14: "내 몫이 있다고?", 30: "오늘은 뭘 정리해?", 45: "문은 왜 두 번 잠가?", 60: "저 구석 화분은 뭐야?", 100: "좋은 일 있어?"}
const DUET_COLD := {40: "잔이 두 개네?", 48: "새벽에 어디 가?", 56: "뭘 그리려고?", 72: "그 편지 다발은 뭐야?", 100: "감나무 봤어?"}
const AFTER := {14: ["어제 끈 세 개를 보다가 등을 늦게 껐습니다. 매듭은 그대로입니다.", "맡기신 봉투는 그늘에 있습니다. 오늘 한 번 돌려놓았습니다."],
	30: ["연필을 깎아 두었습니다. 쓸 일은 없었습니다. 깎아만 두었습니다.", "그 봉투를 등불 가까이로 옮겼습니다. 빈칸이 덜 어두워 보입니다."],
	45: ["천 뭉치는 바람 없는 날에도 그 자리에 둡니다. 발로 밀면 문이 열립니다. 편리합니다.", "오늘은 바람개비가 천천히 돕니다. 재 보았습니다. 한 바퀴에 네 숨입니다."],
	60: ["토끼풀이 먼저 잎을 하나 더 냈습니다. 누가 먼저인지는 상관없습니다. …조금 분합니다.", "조개껍데기에 이슬이 고였습니다. 씨앗이 먼저 마시는 것 같습니다. 근거는 없습니다."],
	100: ["잎이 셋이 되었습니다. 칸이 좁아서 옆에 적었습니다. 계속 옆에 적을 것 같습니다.", "그 칸을 하루에 한 번 봅니다. 확인이 아닙니다. 그냥 봅니다."]}
const DUET_AFTER := {40: ["어제저녁에도 잔은 둘이었습니다. 이번에는 치우지 않았습니다.", "차가 식기를 기다리는 동안 문 쪽을 보았습니다. 버릇은 아닙니다. 어제 생겼습니다."],
	48: ["어제 이야기를 이어서 하려다가, ‘이어서’라는 말을 지웠습니다. 처음 하는 이야기입니다.", "오늘 아침에는 장갑을 두고 나갔습니다. 손이 시리지 않았습니다. 날씨 탓입니다."],
	56: ["그 칸은 아직 비어 있습니다. 어제보다 덜 비어 보입니다.", "‘같이 그림’ 밑에 날짜를 적으려다가, 언제부터인지 몰라서 그만두었습니다."],
	72: ["답장을 한 통 더 썼습니다. 이번에는 바로 부쳤습니다. 까닭은 여전히 적지 않았습니다.", "‘또’를 사전에서 찾아보았습니다. 뜻이 여섯 가지였습니다. 어느 것도 아니라고 적어 보냈습니다."],
	100: ["어제는 맑았는데 우산을 들고 나갔습니다. 하나만요.", "말씀을 안 하셨는데, 들은 것 같았습니다. 적지는 않았습니다."]}
## In the last chapter she comes back, once, to what he answered on the pier. Whoever gave no answer there hears of none.
const PIER := {0: "부두에서, 처음 뵙는 것 같다고 하셨지요. 맞는 말씀이라 그대로 적어 두었습니다. …그 줄만 자꾸 다시 읽었습니다.",
	1: "부두에서, 같은 생각을 하셨다고 했지요. 그 대답은 적지 못했습니다. …적으면 제가 먼저 여쭌 까닭도 적어야 해서요."}
## Where each is begun: in her shop while it is open, or by night in the room behind it.
const ROOM := {14: "seed", 30: "ward", 45: "seed", 60: "ward", 100: "ward"}
const DUET_ROOM := {40: "seed", 48: "seed", 56: "ward", 72: "seed", 100: "seed"}
const CUPS := [Vector3(4.05, .885, -.29), Vector3(4.24, .885, -.14)]
const FRONT := Vector2(2.75, -.35) # before her counter
const BENCH := Vector3(3.45, .885, -.95) # on the counter, between you
const HOOK := Vector3(2.28, 2.1, -2.93) # on the wall of her room, beside the long window
const LAMPSIDE := Vector3(3.3, 2.02, -2.93)
const POT := Vector3(-.75, .47, -1.4) # on the green stool
const ROW := Vector2(-67.6, .4) # where the two of you sow
const PATH := [Vector2(-71.4, 2.6), Vector2(-69.2, 2.2), Vector2(-66.4, 2.2), Vector2(-64.6, 1.9)]
const TREE := [Vector2(90.6, 46.6), Vector2(91.4, 44.8), Vector2(90.4, 48.4), Vector2(88.9, 51.6), Vector2(90.6, 42.4)] # east of 호현's house: the first of these that is free
const RIPE := 10 # days until what was sown together stands high
var s: Story
var main: Node3D
var things := {}
var dark := ColorRect.new() # a night goes by, or two
var words := Label.new()
var dim := 0.
var dim_to := 0.
var hand := false # hand in hand
var where = null # where the two of you have gone from the room it began in
var gust := 0. # the wind at the panes
var gust_t := 0.
var sheet: Sheet
var cover := false # under the umbrella of the last of their chapters, not each under their own
var share := 0. # how far it is held over to you
## Set by whoever keeps what people are to each other, once there is such a thing: 호현 is with somebody else, or the two have been and have parted.
## Then the fourth and the fifth end as friends do. What was played before stays as it was.
var apart := false

func _init(story: Story) -> void:
	s = story
	main = s.main
	dark.color = Color("#171b26")
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.z_index = 38
	dark.modulate.a = 0.
	main.hud.root.add_child(dark)
	main.hud._label(words, 30, Color("#fff4dc"), Color(0, 0, 0, 0), main.hud.sign_font)
	words.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	words.grow_horizontal = Control.GROW_DIRECTION_BOTH
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.add_child(words)
func duet() -> bool:
	return s.route(WHO) == "duet"
func room_for(step_: int) -> String:
	return (DUET_ROOM if duet() else ROOM).get(step_, "")
func note(k: int) -> String:
	return (DUET_NOTES if duet() else NOTES).get(k, "")
func cold(k: int) -> String:
	return (DUET_COLD if duet() else COLD).get(k, "")
func body() -> Dictionary:
	return s.tales.body(WHO)
func here() -> bool: # both of you in the room where the next one begins
	var k := room_for(s.ready(WHO))
	return k != "" and main.shop.id == k and Shop.inside_at(body().p) == k
func inn(k: String, p: Vector3) -> Vector3:
	return s.tales._in(k, p)
func flat(k: String, p: Vector3) -> Vector2:
	return Shop.base(k) + Vector2(p.x, p.z)
func begin(step_: int, r: int) -> void:
	where = null
	if duet():
		match step_:
			40: _cup(r)
			48: _dew(r)
			56: _spiral(r)
			72: _letter(r)
			100: _rain(r)
	else:
		match step_:
			14: _three(r)
			30: _blank(r)
			45: _wind(r)
			60: _seed(r)
			100: _alive(r)
func stop() -> void:
	dim_to = 0.
	hand = false
	where = null
	gust = 0.
	main.sky.scene_sky = ""
	_fold()
	if sheet:
		sheet.queue_free()
		sheet = null
	for f in [body().fig, main.P.fig] if not main.crowd.is_empty() else []:
		if f.cup and f != main.P.fig:
			f.hold_cup(false)
	main.P.fig.give_prop(null)
	lay()
func thing(name: String, k := "", at := Vector3.ZERO, a := 0., size := 1.) -> Node3D:
	if things.has(name) and is_instance_valid(things[name]):
		things[name].queue_free()
	things.erase(name)
	if k == "":
		return null
	var n := Goods.make(k)
	main.add_child(n)
	n.position = at
	n.rotation.y = a
	n.scale = Vector3.ONE * size
	things[name] = n
	return n
## Oiled paper, and big enough for two. It goes where the hand goes: held over oneself until you are there, and then over both.
const GRIP := .8 # how high the hand is
func _open() -> void:
	cover = true
	share = 0.
	thing("umbrella", "oilumbrella", Vector3.ZERO, .3, 1.3)
func _fold() -> void:
	for f in [body().fig, main.P.fig] if cover and not main.crowd.is_empty() else []:
		f.brace.erase("handR")
	cover = false
	s.beside = false
	thing("umbrella")
	thing("umbrella2")
func _hold(dt: float) -> void:
	var q := body()
	var over := {umbrella = [q.fig, q.p], umbrella2 = [main.P.fig, main.P.p]}
	share = move_toward(share, 1. if s.beside and not apart and main.P.p.distance_to(q.p) < .9 else 0., dt * .8)
	for k in over:
		if not things.has(k):
			continue
		var f: Figure = over[k][0]
		var a: float = f.root.rotation.y
		var ahead := Vector3(sin(a), 0., cos(a))
		var right := Vector3(-cos(a), 0., sin(a))
		var hand_ := f.root.global_position + right * .35 + ahead * .17 # beside the head, not in front of it: the stick goes up past the hair
		var lean := .13
		if k == "umbrella":
			hand_ = hand_.lerp(Vector3(lerpf(q.p.x, main.P.p.x, .42), hand_.y, lerpf(q.p.y, main.P.p.y, .42)) + ahead * .25, smoothstep(0., 1., share))
			lean *= 1. - smoothstep(0., 1., share)
		hand_.y += GRIP
		things[k].basis = Basis(ahead, lean).scaled(Vector3.ONE * 1.3)
		things[k].position = hand_ - Vector3(0., .02, 0.)
		f.brace.handR = [hand_, 1.]
## Her body turned so far, and no further when she speaks.
func _stance(a: float) -> void:
	s.beside = true
	s.her().home = a

## It grows dark, `f` happens, and it grows light again somewhere or some time else.
func veil(what: String, f: Callable) -> void:
	s.quiet()
	words.text = what
	dim_to = 1.
	await s.until(func(): return dim >= 1.)
	f.call()
	await s.wait(1.5 if what else .5)
	dim_to = 0.
	await s.until(func(): return dim <= .02)
## Both of you outside, side by side: 나세라 always to the left.
func _out(p: Vector2, a: float, scene: String, sky := "") -> void:
	var left := Vector2(cos(a), -sin(a)) * .62 # his left hand, as he looks along a
	main.shop.going = {}
	where = p
	main.go(p)
	main.P.act = "idle"
	main.P.want = a
	main.P.a = a
	s._stand(s.her(), p + left, a)
	main.sky.scene = scene
	main.sky.scene_sky = sky
	main.c.yaw = 0.
	main.c.pitch = .34
	main.c.zoom = 8.
func _go_hand(to_: Vector2, v := 1.35) -> void: # in step, she a little before
	hand = true
	await s.to(to_, v)
func _look(k: String, p: Vector3) -> void:
	s.turn_to(flat(k, p))
	main.face(main.P, flat(k, p))
func _at(k: String, p: Vector3, r := 1.35) -> Callable:
	return func(): return main.P.p.distance_to(flat(k, p)) < r
func _front() -> Callable:
	return func(): return main.P.p.distance_to(Shop.base("seed") + FRONT) < 1.5

# ---- for every friend
## 14: a rule that turns out to be a worry.
func _three(r: int) -> void:
	thing("bags", "threebags", inn("seed", BENCH), -PI / 2., 1.15)
	await s.say(["마침 잘 오셨습니다. {me} 씨 몫을 꺼내 두었습니다.", "씨앗은 한 사람에 세 봉지입니다. 하나씩 들어 보십시오. 무게가 다 다릅니다."])
	s.shut()
	await s.press("씨앗 봉투 들어 보기", _front())
	_look("seed", BENCH)
	await s.hands("drawer")
	s.turn_to(main.P.p)
	await s.say(["무겁지요. 봉지가 아니라, 그다음이 그렇습니다.", "예전 가게에서 서른 봉지를 한 번에 사 가신 분이 계셨습니다. 열흘 뒤에 이름표만 돌아왔습니다.", "그분은 웃으셨습니다. 저는 이름표를 세었습니다. 서른 장이었습니다.", "그날 규칙을 만들었습니다. 많이 사지 말라는 뜻이 아닙니다. 시들지 말라는 뜻입니다."])
	s.quiet()
	await s.wait(1.)
	var a: int = await s.ask("세 봉지, 끝까지 돌볼게.", "네 번째는 여기 맡겨 둘래.")
	s.quiet()
	_look("seed", BENCH)
	if a == 0:
		await s.hands("drawer")
		_ties()
		s.turn_to(main.P.p)
		await s.say(["…규칙을 먼저 말씀하시는 분은 처음입니다.", "끈은 풀어 두고 가십시오. 셋을 한데 묶어 두겠습니다. 어디로 간 세 봉지인지 잊지 않게요."])
	else:
		await s.theirs("drawer")
		_fourth()
		s.turn_to(main.P.p)
		await s.say(["맡겨 둔다. …그런 칸은 장부에 없습니다.", "만들겠습니다. {me} 씨 이름으로요. 찾으러 오실 때까지 그늘에 두겠습니다."])
	thing("bags")
	await s.say(["많이 파는 가게가 아닙니다. 많이 자라는 가게입니다. …방금 말은 적어 두겠습니다."])
	s._finish(r, a)
func _ties() -> void:
	thing("kept", "threeties", inn("seed", Vector3(2.72, 1.02, -.62)), -PI / 2., .9)
func _fourth() -> void:
	thing("kept", "fourthbag", inn("seed", Vector3(3.32, .885, -.28)), -.5, 1.05)

## 30: sown on the left, gathered on the right.
func _blank(r: int) -> void:
	await s.say(["들어오십시오. 오늘은 봉투를 정리하는 날입니다.", "왼쪽이 심은 날, 오른쪽이 거둔 날입니다. 읽어 주시면 제가 맞추겠습니다."])
	s.shut()
	_turn("ward", HOOK)
	await s.press("벽에 걸린 봉투 읽기", _at("ward", HOOK, 1.75))
	_look("ward", HOOK)
	_close(inn("ward", HOOK) + Vector3(0., -.2, .02))
	await s.hands("read")
	main.hud.bubble(main.me.who, "심은 날은 있는데… 오른쪽이 비었어요.")
	await s.wait(2.2)
	s.tales.eye_to = 0.
	s.turn_to(main.P.p)
	await s.say(["…그 봉투까지 가셨습니까.", "고향에서 가져온 것입니다. 심은 날은 있습니다. 거둔 날이 아직 없습니다.", "비면 버리는 것이 규칙입니다. 이것만 규칙을 어기고 있습니다."])
	s.quiet()
	await s.wait(1.)
	var a: int = await s.ask("언제든 적게, 연필을 달아 두자.", "비워 두자. 아직이니까.")
	s.quiet()
	_look("ward", HOOK)
	if a == 0:
		await s.hands("drawer")
		_paper(0)
		await s.wait(.9)
		s.turn_to(main.P.p)
		await s.say(["연필. …지울 수 있게 말입니까.", "아닙니다. 언제든 적을 수 있게, 군요. 그대로 달아 두겠습니다."])
	else:
		await s.theirs("drawer")
		_paper(1)
		await s.wait(.9)
		s.turn_to(main.P.p)
		await s.say(["‘아직’이라고 하셨습니까. 저는 ‘없음’이라고 읽고 있었습니다.", "같은 빈칸인데 글자가 다릅니다. 등불 쪽으로 옮겨 두겠습니다."])
	await s.say(["읽는 목소리가 있으니 빨리 끝났습니다. 혼자 하면 그 봉투에서 늘 한참 섭니다."])
	s._finish(r, a)
func _turn(k: String, p: Vector3) -> void:
	s.turn_to(flat(k, p))
func _close(at: Vector3, off := Vector3(.12, .22, 1.15)) -> void:
	s.tales._near(at, off)
func _paper(a: int, alive := false) -> void:
	thing("paper", "envelopealive" if alive else "envelopepencil" if a == 0 else "envelope", inn("ward", LAMPSIDE if a == 1 else HOOK), 0., 1.2)

## 45: the same sound, and another wind.
func _wind(r: int) -> void:
	gust = 1.
	await s.say(["문을 닫아 주십시오. …한 번 더요.", "두 번 잠급니다. 버릇입니다."])
	s.quiet()
	s.turn_to(Shop.base("seed") + Vector2(0., 2.9))
	await s.wait(2.4)
	s.turn_to(main.P.p)
	await s.say(["이 섬의 바람입니다. 압니다. 소금 냄새가 나니까요.", "그래도 소리가 같습니다. 고향이 모래에 묻히던 밤과.", "처음에는 문틈이었습니다. 그다음이 이랑이었고, 마지막이 이름표였습니다.", "이름표가 묻히니, 무엇이 어디 있었는지 말해 줄 사람이 없었습니다."])
	s.quiet()
	await s.wait(1.6)
	var a: int = await s.ask("문틈부터 같이 막자.", "여기 바람은 뭘 하나 보자.")
	s.shut()
	var door := Vector3(.15, 0., 3.12)
	if a == 0:
		await s.press("문틈에 천 뭉치 대기", _at("seed", Vector3(0., 0., 2.6), 1.2))
		_look("seed", door)
		await s.hands("door")
		_roll()
		gust = .3
		await s.wait(1.6)
		s.turn_to(main.P.p)
		await s.say(["…조용해졌습니다.", "그날은 손이 둘뿐이었습니다. 넷이면 막아지는 틈이었군요."])
	else:
		await s.press("창가에 바람개비 놓기", _at("seed", Vector3(WHEEL.x, 0., WHEEL.z), 1.75))
		_look("seed", WHEEL)
		await s.hands("drawer")
		_wheel()
		await s.wait(2.2)
		s.turn_to(main.P.p)
		await s.say(["…도는군요.", "같은 바람인데 여기서는 종이를 돌립니다. 묻을 것만 찾는 줄 알았습니다."])
	await s.say(["다음에는 한 번만 잠가 보겠습니다. 한 번이면 {me} 씨가 두드리시는 소리도 들립니다."])
	gust = 0.
	s._finish(r, a)
const WHEEL := Vector3(0., .61, -2.8) # on the long bench, between the pots
func _roll() -> void:
	thing("gale", "doorroll", inn("seed", Vector3(.62, .02, 3.05)), .06)
func _wheel() -> void:
	thing("gale", "windstand", inn("seed", WHEEL), 0., 1.1)
	var n := thing("wheel", "windhead", inn("seed", WHEEL) + Vector3(0., .39 * 1.1, .022), 0., 1.1)
	n.set_meta("turn", 0.)

## 60: ten years by the book.
func _seed(r: int) -> void:
	await s.say(["회진이 거의 끝났습니다. 마지막 화분을 보여 드리겠습니다."])
	s.shut()
	_turn("ward", POT)
	await s.press("의자 위 화분 들여다보기", _at("ward", POT, 1.45))
	_look("ward", POT)
	_close(inn("ward", POT) + Vector3(0., .16, 0.), Vector3(.14, .5, .8))
	await s.hands("peep")
	s.tales.eye_to = 0.
	s.turn_to(main.P.p)
	await s.say(["고향에서 가져온 마지막 씨앗입니다. 열 해째입니다.", "물도 볕도 책대로 했습니다. 흙은 고향의 흙과 똑같이 섞었습니다.", "…똑같이 하면, 똑같이 묻히는 걸까요."])
	s.quiet()
	await s.wait(1.4)
	var a: int = await s.ask("우리 집 마당 흙을 섞어 보자.", "부두 모래를 조금 섞어 보자.")
	await s.say(["…책에는 없는 방법입니다.", "기다리겠습니다. 물을 미지근하게 받아 두겠습니다."])
	await veil("한 줌을 담아 왔어요", func(): pass)
	s.shut()
	await s.press("화분 흙 섞기", _at("ward", POT, 1.45))
	_look("ward", POT)
	await s.hands("plant")
	_pot(a)
	_close(inn("ward", POT) + Vector3(0., .16, 0.), Vector3(.14, .5, .8))
	await s.wait(1.8)
	s.tales.eye_to = 0.
	s.turn_to(main.P.p)
	if a == 0:
		await s.say(["토끼풀이 딸려 왔군요. 뽑지 않겠습니다.", "열 해 동안 혼자였습니다. 이웃이 있는 편이 낫겠습니다."])
	else:
		await s.say(["모래를 제 손으로 넣는 날이 올 줄은 몰랐습니다.", "묻는 모래가 아니라, 물이 빠지는 모래라고 적겠습니다. 이름이 다르면 다른 것입니다."])
	await s.say(["열한 해째는 둘이서 기다리는 것으로 하겠습니다. 첫날이니 물은 한 모금입니다."])
	s._finish(r, a)
func _pot(a: int, up := false) -> void:
	thing("pot", ("lastpot" if a < 0 else "lastpotyard" if a == 0 else "lastpotsand") + ("2" if up else ""), inn("ward", POT), .3, 1.25)

## 100: what is written where the day of gathering should stand.
func _alive(r: int) -> void:
	await s.say(["{me} 씨. 소리를 낮춰 주십시오. …아닙니다. 낮추지 않으셔도 됩니다.", "보십시오."])
	s.shut()
	_turn("ward", POT)
	await s.press("의자 위 화분 보기", _at("ward", POT, 1.45))
	_look("ward", POT)
	_close(inn("ward", POT) + Vector3(0., .3, 0.), Vector3(.1, .34, .66))
	await s.hands("peep")
	await s.wait(2.4) # and for a while nobody says anything
	s.tales.eye_to = 0.
	s.turn_to(main.P.p)
	await s.say(["새벽에 흙이 들려 있었습니다. 저는 쥐인 줄 알았습니다.", "회진표에는 ‘이상 있음’이라고 적었습니다. 이상이 있는 것은 제 글씨였습니다."])
	s.shut()
	_turn("ward", HOOK)
	await s.press("봉투의 빈칸 보기", _at("ward", HOOK, 1.75))
	_look("ward", HOOK)
	await s.hands("peep")
	s.turn_to(main.P.p)
	await s.say(["거둔 날을 적는 칸입니다. 그런데 이 아이는 거두지 않을 겁니다.", "그러면… 여기에 무엇을 적어야 합니까."])
	var a: int = await s.ask("‘살아 있음’이라고 같이 적자.", "네가 적어. 옆에서 볼게.")
	s.quiet()
	_look("ward", HOOK)
	if a == 0:
		s.her().fig.clip = "drawer"
		await s.hands("drawer")
		s.her().fig.clip = ""
	else:
		await s.wait(1.2)
		await s.theirs("drawer")
	_paper(maxi(0, s.pick_of(WHO, 30)), true)
	_close(_hung() + Vector3(0., -.2, .02))
	await s.wait(2.)
	s.tales.eye_to = 0.
	s.turn_to(main.P.p)
	await s.say(["‘살아 있음’. …날짜보다 깁니다. 칸을 조금 넘었습니다.", "고치지 않겠습니다. 넘치는 것이 맞습니다."] if a == 0 else ["‘살아 있음’이라고 적었습니다.", "장부에 없는 말을 적은 것은 처음입니다. 보고 계셔서 적었습니다."])
	await s.say(["할 일이 끝난 밤에는 이랑에 누워 별을 봅니다. 별자리는 모릅니다. 이 철에 심을 것과 다음 철에 심을 것을 압니다.", "앞으로는 자리를 넓게 펴 두겠습니다. 단짝의 몫입니다."])
	s._finish(r, a)
func _hung() -> Vector3:
	return inn("ward", LAMPSIDE if s.pick_of(WHO, 30) == 1 else HOOK)

# ---- with 호현
func _cups(n: int) -> void:
	for i in 2:
		if i < n:
			thing("cup%d" % i, "guestcup", inn("seed", CUPS[i]), [.5, -2.2][i])
		else:
			thing("cup%d" % i)
## 40: a hand that counts to two.
func _cup(r: int) -> void:
	main.sky.scene = "dusk"
	await s.say(["가게 문은 닫았습니다. …호현 씨는 들어와 계시는군요.", "잠근 기억은 있습니다. 이상하지는 않습니다. 이상하지 않은 것이 이상합니다."])
	await s.say(["여쭐 것이 있습니다. 저는 혼자 삽니다. 찻잔은 하나면 됩니다.", "그런데 저녁마다 두 개가 나와 있습니다. 오늘은 하나를 치워 보겠습니다. 보고 계십시오."])
	s.quiet()
	_look("seed", CUPS[1])
	await s.theirs("drawer")
	_cups(1)
	await s.wait(.6)
	s.turn_to(main.P.p)
	await s.say(["치웠습니다. 저는 하나라고 셌습니다. 호현 씨도 세어 주시겠습니까."])
	s.shut()
	s.turn_to(flat("seed", CUPS[0]))
	await s.press("찻잔 세어 보기", _front())
	_look("seed", CUPS[0])
	await s.hands("peep")
	main.hud.bubble(main.me.who, "하나.")
	await s.wait(1.4)
	s.turn_to(flat("seed", BENCH))
	await s.say(["오늘 차는 수수차입니다. 볶는 시간이 까다롭습니다. 고향에서는… 아닙니다. 고향 이야기를 하려던 것은 아닙니다."])
	s.quiet()
	s.turn_to(flat("seed", CUPS[1]))
	await s.theirs("drawer") # she goes on as if nothing were in her hands
	_cups(2)
	await s.wait(1.1)
	s.call_out("…")
	await s.wait(1.3)
	s.turn_to(main.P.p)
	await s.say(["…호현 씨.", "제가 언제 꺼냈습니까."])
	var a: int = await s.ask("방금. 이야기하면서.", "(말없이 두 잔에 차를 따른다)")
	if a == 0:
		await s.say(["손이 둘을 셉니다. 저는 분명히 하나라고 세고 있는데요."])
	else:
		s.quiet()
		_look("seed", CUPS[0])
		await s.hands("drawer")
		s.turn_to(main.P.p)
		await s.say(["…제 잔을 나중에 따르시는군요. 뜨거운 것을 못 마시니까, 그게 맞습니다.", "제가 말씀드린 적이 있습니까."])
	s.quiet()
	_cups(0)
	s.her().fig.hold_cup(true)
	main.P.fig.hold_cup(true)
	main.tea = 2
	await s.wait(1.2)
	main.P.fig.clip = "sip"
	s.her().fig.clip = "sip"
	await s.wait(3.6)
	main.P.fig.hold_cup(false)
	s.her().fig.hold_cup(false)
	main.tea = 0
	_cups(2)
	await s.say(["이 잔은 그냥 두겠습니다. 쓰실 분이 정해진 것 같으니."])
	s.quiet()
	main.P.fig.give_prop(Goods.make("persimmon0"))
	main.P.fig.prop.scale = Vector3.ONE * .8
	await s.wait(1.)
	await s.say(["그리고 이 묘목을 가져가십시오. 감나무입니다. 마당 동쪽에 심으시면 볕이 맞을 겁니다.", "…마당이 동쪽에 있는지, 제가 어떻게 압니까."])
	s.quiet()
	await s.wait(1.6)
	main.P.fig.give_prop(null)
	s._finish(r, a)

## 48: a narrow path, and then a wide one.
func _dew(r: int) -> void:
	await s.say(["이슬이 마르기 전에 이랑을 한 바퀴 돕니다. 늘 혼자 돕니다.", "…장화를 두 켤레 꺼내 둔 까닭은 묻지 말아 주십시오. 저도 모릅니다."])
	await veil("다음 날, 해 뜨기 전", func(): _out(PATH[0], PI / 2., "dusk"))
	s.quiet()
	await s.wait(1.2)
	s.call_out("발밑이 좁습니다.")
	s.turn_to(main.P.p)
	await s.wait(1.4)
	s.call_out("…손을.")
	s.shut()
	await s.press("손 잡기")
	await _go_hand(PATH[1])
	main.toast("좁은 이랑을 나란히 걸어요")
	await _go_hand(PATH[2])
	main.toast("넓은 길이에요. 아무도 손을 놓자는 말을 하지 않아요")
	await _go_hand(PATH[3], 1.1)
	await s.wait(.8)
	s.turn_to(main.P.p)
	await s.say(["고향이 모래에 묻힌 이야기를 아무에게도 한 적이 없습니다.", "그런데 호현 씨께는… 이미 한 것 같습니다."])
	var a: int = await s.ask("처음 듣는데, 다음 말을 알 것 같아.", "(잡은 손에 조금 힘을 준다)")
	await s.say(["…그러면 저는 아직 하지 않은 이야기를 두 번째로 하게 되겠군요."] if a == 0 else ["…손으로도 대답을 하시는군요. 들었습니다."])
	await s.say(["그때도… 이렇게 들어 주셨습니까."])
	s.quiet()
	hand = false
	main.toast("대답을 기다리지 않고 앞서 걸어요. 귀 끝이 붉어요")
	await s.to(ROW + Vector2(.6, 1.05), 1.7)
	s.turn_to(ROW)
	s.shut()
	await s.press("수수 심기", func(): return main.P.p.distance_to(ROW + Vector2(0., 1.)) < 1.6)
	main.face(main.P, ROW)
	s.her().fig.clip = "plant"
	await s.hands("plant")
	s.her().fig.clip = ""
	thing("row", "sorghum0", Vector3(ROW.x, Place.walk_y(ROW.x, ROW.y), ROW.y))
	await s.wait(.8)
	s.turn_to(main.P.p)
	await s.say(["수수입니다. 편지에 셋을 넣어 드렸지요. 나머지를 여기 심겠습니다.", "여기서 저기까지입니다. 둘이 돌기에 맞는 폭입니다. …재 본 적은 없습니다."] if _had("40") else ["수수입니다. 여기서 저기까지 심겠습니다.", "둘이 돌기에 맞는 폭입니다. …재 본 적은 없습니다."])
	await _part(r, a)
## Out of doors she is not simply gone: it grows dark for a breath, and when it is light she has said goodbye.
func _part(r: int, a: int) -> void:
	s.quiet()
	words.text = ""
	dim_to = 1.
	await s.until(func(): return dim >= 1.)
	dim_to = 0.
	_fold()
	where = null
	main.sky.scene_sky = ""
	s._finish(r, a)
func _had(k: String) -> bool: # has that letter of hers come
	return main.bond.post().box.any(func(q): return q.w == WHO and str(q.k) == k)

## 56: one line, begun on either side of a table.
func _spiral(r: int) -> void:
	await s.say(["화석을 그리는 날입니다. 이것은 오래 보면 눈이 자꾸 안쪽으로 갑니다.", "맞은편에서 함께 그려 주시겠습니까. 저는 이쪽 반, 호현 씨는 그쪽 반입니다. 서로 보지 않고요."])
	s.shut()
	var desk := Vector3(-3.75, 0., .3)
	_turn("ward", desk)
	await s.press("맞은편에서 그리기", _at("ward", Vector3(-2.7, 0., .4), 1.4))
	_look("ward", desk)
	s.quiet()
	sheet = Sheet.new()
	main.hud.root.add_child(sheet)
	s.her().fig.clip = "read"
	await s.hands("read")
	await s.until(func(): return sheet.drawn >= 1.)
	s.her().fig.clip = ""
	s.shut()
	await s.press("종이 맞대 보기", _at("ward", Vector3(-2.7, 0., .4), 1.6))
	sheet.meet = true
	s.quiet()
	await s.until(func(): return sheet.met >= 1.)
	await s.wait(2.)
	await s.say(["…이어집니다. 제가 멈춘 곳에서 호현 씨가 시작하셨습니다.", "우연이라고 적겠습니다."])
	s.quiet()
	await s.theirs("drawer")
	sheet.blot = true
	await s.wait(1.8)
	await s.say(["…적을 수가 없습니다. 펜이 멈췄습니다.", "거짓을 적어 본 적이 없어서, 어떻게 하는지 모르겠습니다."])
	var a: int = await s.ask("그럼 비워 두자.", "‘같이 그림’이라고 적자.")
	await s.say(["…비워 두어도 됩니까. 호현 씨는 빈칸을 무서워하지 않으시는군요.", "저는 무섭습니다. 자꾸 채우고 싶어져서요."] if a == 0 else ["‘같이 그림’. …사실입니다.", "사실만 적었는데 왜 이렇게 길게 보입니까."])
	sheet.queue_free()
	sheet = null
	_frame()
	_turn("ward", HOOK)
	await s.say(["액자는 하나만 만들겠습니다. 나누면 둘 다 반쪽이 되니까요."])
	s._finish(r, a)
func _frame() -> void:
	thing("frame", "onespiral", inn("ward", HOOK + Vector3(.17, 0., 0.)), 0., 1.25)

## 72: one word too many.
func _letter(r: int) -> void:
	thing("unsent", "unsent", inn("seed", BENCH), -1.3, 1.2)
	await s.say(["동생에게 쓴 답장입니다. 부치지 못한 것이 여섯 통입니다.", "안부까지는 적습니다. 그다음이 문제입니다. 잘 지낸다고 적으면 까닭을 물을 테니까요."])
	s.shut()
	await s.press("한 통 고르기", _front())
	_look("seed", BENCH)
	await s.hands("drawer")
	s.turn_to(main.P.p)
	await s.say(["맨 위의 것입니까. 어제 쓴 것입니다. 제일 짧습니다.", "…부치겠습니다. 같이 가 주시면, 문 앞에서 돌아오지 않을 것 같습니다."])
	await veil("이틀 뒤", func(): thing("unsent"))
	await s.say(["답장이 왔습니다. 이렇게 빨리 온 적은 없습니다."])
	s.quiet()
	s.turn_to(flat("seed", BENCH))
	await s.theirs("read")
	s.call_out("…!")
	await s.theirs("drawer")
	var fell := Vector3(2.35, .02, -.55)
	thing("page", "onepage", inn("seed", fell), .5, 1.2)
	main.toast("황급히 접다가 한 장을 떨어뜨렸어요")
	s.shut()
	await s.press("떨어진 종이 줍기", _at("seed", fell, 1.3))
	main.face(main.P, flat("seed", fell))
	await s.hands("drawer")
	thing("page")
	main.hud.note("동생의 편지", "그 사람 또 만났어? " + ("그럼 이번엔 열매도 좀 보내 줘." if apart else "이번엔 놓치지 마."))
	await s.wait(3.4)
	s.turn_to(main.P.p)
	var a: int = await s.ask("(접힌 대로 돌려준다)", "‘또’가 무슨 뜻일까?")
	await s.say(["…읽으셨습니까. 읽으셨어도 괜찮습니다.", "저는 호현 씨 이야기를 쓴 적이 없습니다. ‘또’라니. 이 아이는 늘 틀린 말을 합니다."] if a == 0 else ["저도 모릅니다. 저는 호현 씨 이야기를 쓴 적이 없습니다.", "이 아이는 늘 틀린 말을 합니다. …글씨는 바르게 썼군요."])
	s.quiet()
	await s.theirs("drawer")
	main.toast("편지를 버리지 않고 가슴 주머니에 넣어요")
	await s.wait(1.8)
	s._finish(r, a)

## 100: what neither of them says.
func _rain(r: int) -> void:
	var at := tree_at()
	await s.say(["비가 올 것 같습니다. 그 전에 감나무를 보러 가도 되겠습니까.", "우산은 제가 들겠습니다. 하나면 됩니다."] if not apart else ["비가 올 것 같습니다. 그 전에 감나무를 보러 가도 되겠습니까.", "우산은 두 개 챙겼습니다."])
	var p := at + Vector2(-.1, 1.15)
	await veil("감나무 아래", func():
		_out(p, 0., "dusk", "rain")
		if apart: # room for one more over each
			s._stand(s.her(), p + Vector2(1.18, 0.), 0.)
		main.P.p = Place.free_near(p + Vector2(-1.5, .9)) # a few steps off still
		main.sky.rain = 1.
		_open())
	s.turn_to(main.P.p)
	s.call_out("이쪽입니다." if not apart else "이것을 쓰십시오.")
	s.shut()
	await s.press("우산 아래로 들어가기" if not apart else "우산 받아 들기")
	s.quiet()
	if apart:
		thing("umbrella2", "oilumbrella", Vector3.ZERO, 1.1, 1.3)
	main.glide(p)
	main.P.want = .16 if not apart else .3
	_stance(-.36 if not apart else -.5)
	await s.wait(3.8)
	var a := 0
	if apart:
		await s.say(["많이 컸습니다. 제가 드릴 때는 무릎까지였습니다."])
		s.quiet()
		await s.wait(1.4)
		main.sky.scene_sky = "clear"
		await s.wait(2.4)
		_fold()
		s.beside = true
		await s.say(["호현 씨, 여기 보십시오. 심은 날은 적혀 있는데, 첫 열매를 본 날이 비어 있습니다."])
		a = await s.ask("그럼 오늘 날짜는 내가 쓸게.", "같이 쓰자.")
		await s.say(["부탁드립니다. 저는 그 밑에 한 줄만 더 적겠습니다."])
		main.hud.note("둘의 장부", "올해는 둘이 나눠 먹고도 남았다.")
		await s.wait(3.4)
		await _part(r, a)
		return
	var pier := int(main.bond.of(WHO).get("pier", -1)) # what you said on the first day, when she had asked where it was that you had met
	if PIER.has(pier):
		await s.say([PIER[pier]])
	await s.say(["까닭을 찾는 일은 그만두었습니다. " + ("그날 여쭌 것도, 다시 여쭙지 않겠습니다." if PIER.has(pier) else "여쭙고 싶은 것이 하나 있었는데, 그것도 그만두었습니다."), "물어보면 대답해 주실 것 같아서입니다. 대답을 들으면… 제가 이 거리를 못 지킬 것 같아서입니다."])
	s.quiet()
	await s.wait(1.4)
	main.sky.scene_sky = "clear"
	await s.wait(3.4)
	main.toast("비가 그친 지 한참 됐어요. 아무도 우산을 접지 않아요")
	await s.wait(2.4)
	a = await s.ask("…비 그쳤어.", "(아무 말도 하지 않는다)")
	if a == 0:
		await s.say(["알고 있습니다. 조금 전에 그쳤습니다. …조금 전부터 알고 있었습니다."])
	else:
		s.quiet()
		await s.wait(3.)
		s.call_out("…")
		await s.wait(1.6)
		await s.say(["…우산이 무겁지는 않습니다."])
	await s.say(["보내 드린 장부 말입니다. 첫 줄만 제가 쓰겠습니다."] if _had("100") else ["빈 장부를 한 권 가져왔습니다. 첫 줄만 제가 쓰겠습니다."])
	s.quiet()
	await s.theirs("read")
	main.hud.note("둘의 장부", "비. 우산 하나. 불편하지 않았음.")
	await s.wait(3.6)
	await s.say(["다음 줄은 비워 두었습니다. 하루에 한 줄입니다. 빠뜨리셔도 됩니다.", "기다리는 일이라면 익숙합니다. …아닙니다. 방금 말은 지우겠습니다."])
	await _part(r, a)
func tree_at() -> Vector2:
	var o: Dictionary = s.rec(WHO) if s.has(WHO) else {}
	if o.has("tree"): # where it was planted. Nothing that is put down beside it afterwards moves it
		return TREE[o.tree]
	var at := 0
	for i in TREE.size():
		if Place.stand(TREE[i], .7) and not main.haul.all.any(func(it): return not it.has("room") and it.p.distance_to(TREE[i]) < 1.3):
			at = i
			break
	if o and int(o.done) >= 1:
		o.tree = at
	return TREE[at]

# ---- what stays, for the one who was there
var trunk = null
func marks() -> void:
	lay()
func lay() -> void:
	for k in things.keys():
		thing(k)
	if trunk:
		Place.drop_solid(trunk)
		trunk = null
	if not main.bond.met(WHO):
		return
	if duet():
		_cups(2)
		var done: int = int(s.rec(WHO).done) if s.has(WHO) else 0
		var since: int = Purse.day() - int(s.rec(WHO).day) if s.has(WHO) else 0
		if done >= 1:
			var p := tree_at()
			thing("tree", "persimmon%d" % (3 if done >= 4 else mini(2, done - 1)), Vector3(p.x, Place.walk_y(p.x, p.y), p.y), .4)
			trunk = "persimmon"
			Place.put_solid(trunk, [p.x, p.y, .16, 0., 0.])
		if done >= 2:
			thing("row", "sorghum1" if done > 2 or since >= RIPE else "sorghum0", Vector3(ROW.x, Place.walk_y(ROW.x, ROW.y), ROW.y))
		if done >= 3:
			_frame()
		if done >= 5:
			thing("ledger", "pairledger", inn("seed", Vector3(3.36, .885, -.32)), -1.2)
		return
	match s.pick_of(WHO, 14):
		0: _ties()
		1: _fourth()
	var full := s.pick_of(WHO, 100) >= 0
	if int(main.bond.of(WHO).n) >= 30: # by then one is let into the room at all
		if s.pick_of(WHO, 30) >= 0:
			_paper(s.pick_of(WHO, 30), full)
		else:
			thing("paper", "envelope", inn("ward", HOOK), 0., 1.2)
	match s.pick_of(WHO, 45):
		0: _roll()
		1: _wheel()
	_pot(s.pick_of(WHO, 60), full or s.ready(WHO) == 100)
## What there is to say of her things, once something has come of them.
func tells(k: String, l: Array) -> Array:
	if k == "wa_beds" and not duet() and s.pick_of(WHO, 100) >= 0:
		return ["화분 여섯이 모두 고개를 들고 있어요. 일곱째는 의자 위에서 볕을 받아요.", "의자 위 화분의 이름표에 ‘조금 지침’ 대신 ‘다시’라고 적혀 있어요."] + l.slice(1)
	return l

# ---- in the main loop
var sprouts := false
func step(dt: float) -> void:
	dim = move_toward(dim, dim_to, dt / .7)
	dark.modulate.a = smoothstep(0., 1., dim)
	if sheet:
		sheet.step(dt, main.talking)
	if gust > 0.:
		gust_t -= dt
		if gust_t < 0.:
			gust_t = 3.6 if gust > .5 else 6.
			s.voice("휘이이—" if gust > .5 else "휘…", inn("seed", Vector3(-3.9, 2.1, -1.)))
	if things.has("wheel") and is_instance_valid(things.wheel):
		var n: Node3D = things.wheel
		n.set_meta("turn", n.get_meta("turn") + dt * (6.5 if gust > 0. else 1.6))
		n.basis = Basis(Vector3.UP, .35) * Basis(Vector3(0, 0, 1), n.get_meta("turn")) * Basis.from_scale(Vector3.ONE * 1.1)
	if cover:
		_hold(dt)
	if hand and s.running():
		var q := s.her()
		var a: float = q.fig.root.rotation.y
		var beside: Vector2 = q.p - Vector2(cos(a), -sin(a)) * .58 # at her right hand; she is on the left
		main.P.goal = null
		main.P.p = main.P.p.lerp(beside, 1. - exp(-dt * 7.))
		main.P.want = a
		main.P.act = "idle"
		main.P.v = q.v
	if s.running() and s.who == WHO:
		if s.step_ > 0 and main.shop.going.is_empty() and dim_to < .5 and dim < .5 and (main.P.p.distance_to(where) > 16. or main.shop.inside() if where != null else main.shop.id != room_for(s.step_)):
			s.leave_off() # you have gone; it can be begun again any day
		return
	var now := not duet() and s.ready(WHO) == 100 # the morning on which it has come up
	if now != sprouts:
		sprouts = now
		lay()

## Two sheets of paper, drawn on from either side of a table and then laid edge to edge: one line.
class Sheet extends Control:
	var drawn := 0.
	var meet := false
	var met := 0.
	var blot := false
	var ink := 0.
	var aside := 0. # while somebody speaks it lies to the right, clear of the face and the words
	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 20
	func step(dt: float, spoken := false) -> void:
		aside = move_toward(aside, 1. if spoken else 0., dt * 2.6)
		drawn = minf(1., drawn + dt / 4.6)
		if meet:
			met = minf(1., met + dt / 1.5)
		if blot:
			ink = minf(1., ink + dt / 1.4)
		queue_redraw()
	func _draw() -> void:
		var k := minf(size.x / 1280., size.y / 720.)
		var o := smoothstep(0., 1., aside)
		var c := Vector2(size.x * lerpf(.5, .76, o), size.y * lerpf(.36, .33, o))
		k *= lerpf(1., .82, o)
		var gap := lerpf(56., 0., smoothstep(0., 1., met)) * k
		var W := 230. * k
		var H := 300. * k
		for side in [-1, 1]:
			var tilt: float = side * lerpf(.05, 0., met)
			draw_set_transform(c + Vector2(side * gap, 0.), tilt)
			draw_rect(Rect2(Vector2(0. if side > 0 else -W, -H * .5) + Vector2(5, 7) * k, Vector2(W, H)), Color(.1, .08, .05, .18))
			draw_rect(Rect2(Vector2(0. if side > 0 else -W, -H * .5), Vector2(W, H)), Color("#fbf3df") if side < 0 else Color("#f3e7cc"))
			var line := PackedVector2Array()
			var n := 260
			for i in n + 1: # each half carries only what crosses it; both begin at the same moment
				var u := float(i) / n
				var a := PI / 2. + u * 3.4 * TAU
				var p := Vector2(cos(a), -sin(a)) * lerpf(5., 118., u) * k
				var mine: bool = p.x * side >= 0.
				if mine and (u <= drawn if side < 0 else 1. - u <= drawn):
					line.append(p)
				elif line.size() > 1:
					draw_polyline(line, Color("#4a4038"), 3. * k, true)
					line = PackedVector2Array()
				else:
					line = PackedVector2Array()
			if line.size() > 1:
				draw_polyline(line, Color("#4a4038"), 3. * k, true)
			if side > 0 and ink > 0.:
				draw_circle(Vector2(W * .74, H * .4), 9. * k * ink, Color("#4a4038"))
				draw_circle(Vector2(W * .81, H * .43), 4. * k * ink, Color("#4a4038"))
		draw_set_transform(Vector2.ZERO)
