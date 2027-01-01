class_name Beam extends RefCounted
## The chapters of the brother and the sister: 가붕 at his light, 럭스 at her counter (design paper 18). The words are here; the steps they are made of are in story.gd.
const WHO := ["gabung", "lux"]
const TITLES := {gabung = {14: "세 번 깜빡", 30: "큰 목소리", 45: "혼자 지키는 밤", 60: "꺼진 불", 100: "번갈아 보기"}, lux = {14: "첫 손님 값", 30: "저울의 비밀", 45: "진짜 무게", 60: "오빠 몰래", 100: "럭스의 기록"}}
const ROOM := {gabung = {14: "lens", 30: "", 45: "lens", 60: "light", 100: "lens"}, lux = {14: "harbor", 30: "harbor", 45: "harbor", 60: "glint", 100: "harbor"}}
const NOTES := {gabung = {14: "밤에 등대 꼭대기로 와라! 계단은 백서른두 칸이다! 네 신호를 하나 정해야겠다!", 30: "내일이나 모레, 방파제에서 목소리를 재겠다! 해 있을 때 광장에서 나를 잡아라! 목은 쉬게 해 둬라!",
	45: "밤을 새 보겠나! 재미는 없다! 국은 있다! 밤에 꼭대기로 와라!", 60: "해 질 녘에 등대 1층으로 와라. 보여 줄 쪽이 하나 있다.", 100: "오늘 밤에 올 수 있나. 부탁이 있다. 크게 말할 일은 아니다."}, lux = {14: "오늘 첫 손님 하러 오실래요? 벌써 네 분 다녀가셨지만요! 낮에 기록소에 있을게요!", 30: "저울 한번 봐 주실래요? 고장은 아니에요! 고장보다 조금 부끄러운 거예요! 낮에 기록소로요!",
	45: "고백할 거 있어요! 무게 얘기예요! 제 무게 말고요! 낮에 기록소로 와요!", 60: "밤에 안쪽 구슬방으로 와 줄래요? 파는 거 없어요. 보여 드릴 게 있어서요.", 100: "내일 해 뜨기 전에요. 멀리 가요. 낮에 기록소에서 만나서, 같이 기다려요."}}
const COLD := {gabung = {14: "왜 꼭 세 번이야?", 30: "왜 그렇게 크게 말해?", 45: "밤새 혼자 있는 거야?", 60: "오늘은 목소리가 작네?", 100: "요즘 잠은 자?"}, lux = {14: "오늘도 첫 손님 값이야?", 30: "저울 바늘이 왜 저기 있어?", 45: "오늘은 왜 조용해?", 60: "저기 말아 둔 종이는 뭐야?", 100: "우리 어디까지 가?"}}
const AFTER := {gabung = {14: ["어젯밤 네 신호를 보냈다! 짧게, 길게! 갈매기가 먼저 대답했다! 너는 대답 안 해도 된다!", "어젯밤 두 번 깜빡였다! 봤으면 됐다! 못 봤으면 잘 잔 것이니 더 됐다!"],
		30: ["네 목소리, 어제 부표까지 갔다! 오늘은 쉬어라! 목도 쉬는 날이 있어야 한다!", "…들리나. 시험해 본 거다. 스무 걸음 안에서는 이걸로 된다."],
		45: ["담요를 말리는 김에 네 것도 널었다! 나란히 걸려 있으니 깃발 같더군!", "어제는 네 시에 깼다. 아무도 안 깨웠는데. 버릇이 든 모양이다."],
		60: ["그 쪽을 다시 폈다. 한 줄이 있더군. 내 글씨가 아니라서 좋았다.", "그 쪽은 아직 비어 있다. 이제는 그냥 넘어간다. 손이 안 멈춘다."],
		100: ["낮에 럭스가 묻더군. 얼굴이 왜 그러냐고. 잤다고 했다. 안 믿더군.", "네 시에 또 깼다. 국은 없었다. 그래도 배가 안 고팠다."]},
	lux = {14: ["두 번째 손님 값, 벌써 세 분이 물어보셨어요! 웃음이 두 배로 들어와요. 저 부자예요!", "어제 첫 손님이었던 사람이에요! …저요! 아직도 좀 신나요."],
		30: ["공범님! 오늘도 세 분이 기뻐하셨어요. 저울한테는 제가 잘 말해 둘게요!", "조약돌이요, 밖에 꺼내 놨더니 다들 물어봐요. 대답은 아직 못 했어요. 언젠가 할게요!"],
		45: ["셋째 줄, 지나갈 때마다 봐요. 줄었는데 안 부끄러워요. 이상하죠?", "기뻤던 무게 쪽은요, 제가 밑줄도 그었어요. 연하게요!"],
		60: ["어제 같이 가 준다고 했을 때요, 발소리가 둘이라고 생각하니까 안 떨렸어요. 말은 아직 반이에요.", "구슬이요, 어제도 안 굴러갔어요. 제가 눌러 놨거든요. 내일은 손 떼 볼래요."],
		100: ["멀리 간 줄이요, 삐뚤잖아요. 손님들이 고쳐 달래요. 안 고쳐요. 파도가 그런 거예요.", "돌아와서 적으니까 글씨가 똑발라요. 다음 줄은요? …그건 다음에 가서 정해요."]}}
const LEVER := Vector2(1.75, -1.55) # in the glass room: what makes it blink
const PLATE := Vector3(1.702, .985, -1.482)
const COUNTER := Vector2(2.75, -2.15)
const FRONT := Vector2(2.35, -1.25) # before it, where you stand
const BOOK := Vector3(2.42, .98, -2.2)
const CARD := Vector3(3.596, .946, -1.586)
const JETTY := Vector2(9.3, 35.9) # the end of the long arm of the pier, where he measures a voice
const SEAWARD := -.45
const POST := Vector2(7.6, 36.75)
const STOVE := Vector2(-1.0, -2.45)
const BENCH := Vector2(-2.8, .55) # in the glass room, its long side to the sea
const BENCH_A := 1.471
const DRUM := Vector2(0, -.55) # the great lens on it
const STOOLS := Vector3(-1.75, .02, -2.45)
const TOP := Vector3(0., 3.13, -4.14) # above every other line of the board
const OUT := [Vector2(38, 104), Vector2(-4, 116)] # the way she sails: past five buoys, the light behind her
const DECK := [Vector3(-.34, .62, -.5), Vector3(.3, .62, -.72)] # you, and her: both before the mast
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
var boat: Node3D # while the two of you are out in it
var sail := 0. # how far, 0 to 1
var sail_to := 0.
var aft := 0. # the camera looks back past you, to the light
var view := [] # [from, to] while it is told from somewhere nearer
var eye := 0.
var near := []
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
		"gabung45": _four(r)
		"gabung60": _blank(r)
		"gabung100": _turns(r)
		"lux14": _first(r)
		"lux30": _kind(r)
		"lux45": _true(r)
		"lux60": _far(r)
		"lux100": _record(r)
func _gone() -> bool:
	if place is Vector2:
		return main.shop.inside() or main.P.p.distance_to(place) > 16.
	return main.shop.id != (place if place is String else ROOM[s.who].get(s.step_, ""))
func stop() -> void:
	place = null
	_ashore()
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
	g = s.pick_of("gabung", 45)
	if g >= 0:
		_lay(["blankets", "blanketclock"][g], "lens", Vector3(BENCH.x + .02, .53, BENCH.y - .3), BENCH_A)
	g = s.pick_of("gabung", 60)
	if g >= 0:
		_lay(["logline", "loggrass"][g], "light", LOG, -1.42)
	g = s.pick_of("gabung", 100)
	if g >= 0:
		var n := _lay(["watchtwo", "watchsoup"][g], "lens", STOOLS, .62)
		_write(n, "당직", Vector3(0, .925, -.198), 34, "#c2513f", -.12)
		_write(n, "가붕\n" + main.NAMES[main.me.who], Vector3(0, .77, -.1795), 40, "#2c4157", -.12)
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
	a = s.pick_of("lux", 100)
	if a >= 0:
		_name(a)
func _name(a: int) -> void:
	var n := _lay(["farline", "farhome"][a], "harbor", TOP, 0., 1.3)
	n.rotation.z = [.055, 0.][a]
	_write(n, "가장 멀리 간 줄", Vector3(-.17, 0, .021), 34, "#6b7a83")
	_write(n, "럭스", Vector3(.17, 0, .021), 54, "#2c4157")
func _write(on: Node3D, t: String, p: Vector3, size: int, c: String, tilt := 0.) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = main.hud.ui
	l.font_size = size
	l.pixel_size = .0017
	l.modulate = Color(c)
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.position = p
	l.rotation.x = tilt
	on.add_child(l)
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
	view = []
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
	view = []
	if not moved:
		return
	moved = false
	_up()
	main.G.wait = 3.
	main.G.post = "?"
	main.end_talk()
	main.shop.watchman(true)
## On the bench of the glass room, side by side; `lie` for him along the whole of it.
func _bench(who_: int, lie := false) -> void: # 0: you, 1: him
	var a := BENCH_A
	var along := Vector2(cos(a), -sin(a))
	var at := Shop.base("lens") + BENCH
	if who_ == 0:
		main.stop()
		var p := at - along * .36
		main.glide(p)
		main.P.want = a
		main.P.a = a
		main.P.fig.pose = "chair"
		main.P.fig.seat = .53
		main.P.act = "sit"
		return
	var q := at + along * (.05 if lie else .36)
	_put(q, a)
	var f: Figure = main.G.fig
	f.pose = "hug" if lie else "chair"
	f.seat = .53
	f.bed = 0.
	f.brace = {}
	f.give_prop(null)
	main.G.act = "sit"
	if not lie: # from by the great lens: both faces, and the sea
		view = [s.tales._in("lens", Vector3(.75, 1.75, 2.)), s.tales._in("lens", Vector3(-2.7, .82, 1.05))]
func _up() -> void:
	var f: Figure = main.G.fig
	f.pose = "chair"
	f.clip = ""
	f.mood = ""
	main.G.act = "idle"
func _nap(on: bool) -> void:
	main.G.fig.mood = "doze" if on else ""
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
	view = []
	eye = 0.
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

# ---- 가붕, 45: the hour that belongs to nobody
func _four(r: int) -> void:
	await s.say(["혼자 아니다! 불이 있다! 갈매기도 있다! …갈매기는 잔다!", "오늘은 너도 있군! 밤을 새려면 국부터다! 내려간다!"])
	await s.seeds.veil("등대 아래, 난로 앞", func():
		_go("light", Shop.base("light") + STOVE + Vector2(.35, .75), PI, Shop.base("light") + STOVE + Vector2(1.15, .55), -2.4))
	s.shut()
	await s.press("국 저어 주기", _at("light", STOVE, 1.7))
	main.face(main.P, Shop.base("light") + Vector2(-1.35, -3.35))
	await s.hands("stir")
	await s.say(["됐다! 들고 올라간다! 백서른두 칸이다! 세면 덜 길다!"])
	s.quiet()
	s.seeds.words.text = "쉰하나, 쉰둘, 쉰셋…"
	s.seeds.dim_to = 1.
	await s.until(func(): return s.seeds.dim >= 1.)
	await s.wait(1.6)
	s.seeds.words.text = "일흔, 일흔하나, 일흔셋…"
	await s.wait(1.9)
	s.seeds.words.text = "“…일흔둘은 어디 갔나!”"
	await s.wait(1.7)
	s.seeds.words.text = "백서른하나, 백서른둘. 다 왔어요"
	_go("lens", Shop.base("lens") + Vector2(-.9, 1.25), -1.9, Shop.base("lens") + Vector2(-1.7, .2), -1.2)
	await s.wait(1.4)
	s.seeds.dim_to = 0.
	await s.until(func(): return s.seeds.dim <= .02)
	await s.say(["한 칸 빠뜨렸다! 괜찮다! 계단은 안 도망간다! 앉자!"])
	s.shut()
	await s.press("나란히 앉기", _at("lens", BENCH + Vector2(.6, .1), 1.7))
	_bench(0)
	_bench(1)
	main.P.fig.hold_cup(true)
	main.G.fig.hold_cup(true)
	s.quiet()
	await s.wait(2.6)
	await s.seeds.veil("새벽 두 시", func(): pass)
	main.P.fig.hold_cup(false)
	main.G.fig.hold_cup(false)
	await s.say(["…아직 두 시다. 네 시가 제일 길다.", "세 시까지는 어제고, 다섯 시부터는 오늘이다. 네 시는 누구 것도 아니다.", "그래서 내가 본다. 누구 것도 아니면, 아무도 안 볼까 봐서."])
	var a: int = await s.ask("말없이 담요를 반 덮어 주기", "네 시 되면 깨워 줄게.")
	if a == 0:
		s.quiet()
		_lay("lapblanket", "lens", Vector3(BENCH.x + .02, .53, BENCH.y), BENCH_A)
		main.toast("담요 한 장을 반씩 덮었어요")
		await s.wait(2.4)
		await s.say(["…따뜻하군. 이건 일지에 안 적겠다."])
		await s.seeds.veil("네 시", func(): pass)
		s.quiet()
		await s.wait(1.8)
		await s.say(["네 시로군. …오늘 네 시는, 두 사람 거다."])
	else:
		await s.say(["나는 안 잔다. 여덟 해를 안 잤다."])
		s.quiet()
		_nap(true)
		await s.wait(2.6)
		main.hud.bubble("gabung", "…음.")
		await s.wait(1.4)
		await s.seeds.veil("네 시", func(): pass)
		s.shut()
		await s.press("가붕 깨우기", _at("lens", BENCH, 2.6))
		main.hud.bubble(main.me.who, "네 시야.")
		s.quiet()
		await s.wait(1.5)
		_nap(false)
		await s.say(["…몇 시냐. 네 시냐.", "벌써 네 시로군. …처음이다, 벌써는."])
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

# ---- 가붕, 100: one night of it is yours
func _turns(r: int) -> void:
	var lens := Shop.base("lens")
	await s.say(["눕기는 한다. 자는 건 다른 일이다.", "부탁이 있다. 오늘은 네가 봐라. 나는 저기 앉아 있겠다. 자는 게 아니다. 눈만 감는 거다."])
	s.quiet()
	s.seeds.words.text = ""
	s.seeds.dim_to = 1.
	await s.until(func(): return s.seeds.dim >= 1.)
	_go("lens", lens + Vector2(.6, 1.2), 2.8, lens + Vector2(-1.7, .3), -1.2)
	_bench(1, true)
	_nap(true)
	s.seeds.dim_to = 0.
	await s.until(func(): return s.seeds.dim <= .02)
	await s.wait(1.4)
	s.shut()
	main.toast("눈만 감는다던 가붕이 금방 잠들었어요")
	await s.press("등 유리 닦기", _at("lens", DRUM, 1.75))
	main.face(main.P, lens + DRUM)
	await s.hands("polish")
	await s.press("잘 있는지, 한 번 깜빡이기", _at("lens", LEVER, 1.5))
	_by_lever()
	main.shop.flash([0., .55])
	await s.hands("drawer")
	s.quiet()
	var lamp := _boatlight()
	main.toast("먼바다로 배 하나가 지나가요. 불빛을 보고 길을 잡았어요")
	await s.wait(4.4)
	s.voice("…댕.", Vector3(29.1, 3., 12.9))
	main.toast("멀리 항구에서 종이 한 번 울렸어요")
	await s.wait(1.8)
	s.shut()
	await s.press("세 번 깜빡여 대답하기", _at("lens", LEVER, 1.5))
	_by_lever()
	main.shop.wink = 2.98
	await s.hands("drawer")
	s.quiet()
	await s.wait(3.)
	_take(lamp)
	await s.say(["…음. 일흔둘. 여기 있었군."])
	var a: int = await s.ask("깨우지 않는다", "네 시에 국을 데워 깨운다")
	if a == 0:
		await s.seeds.veil("아침", func():
			main.sky.scene = "day"
			_bench(1))
		s.quiet()
		_nap(false)
		await s.wait(1.6)
		await s.say(["해가 떴는데. 내가."])
		s.quiet()
		await s.wait(1.6)
		await s.say(["…여덟 해 만이다."])
	else:
		await s.seeds.veil("네 시, 국 한 그릇", func(): _bench(1))
		s.shut()
		await s.press("국 건네주기", _at("lens", BENCH, 2.4))
		main.face(main.P, lens + BENCH)
		await s.hands("drawer")
		_nap(false)
		main.G.fig.hold_cup(true)
		s.quiet()
		await s.wait(1.8)
		await s.say(["…네 시로군. 국이 따뜻하고.", "이런 네 시도 있었나."])
		main.G.fig.hold_cup(false)
	await s.say(["내일도 와라. 아니다. 모레 와라. 번갈아다.", "당직표에 이름을 하나 더 적어 두겠다. 칸은 처음부터 둘이었다."])
	await _end(r, a)
## A ship's lantern far out, going by from left to right.
func _boatlight() -> Node3D:
	var n := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = .16
	m.height = .32
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color("#ffd48a")
	m.material = mt
	n.mesh = m
	main.add_child(n)
	things.append(n)
	n.position = s.tales._in("lens", Vector3(-14., -4.5, -22.))
	n.create_tween().tween_property(n, "position:x", n.position.x + 26., 16.)
	return n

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

# ---- 럭스, 100: as far as anybody has been
func _record(r: int) -> void:
	await s.say([["오빠한테 말은 반만 했어요. 나머지 반은 갔다 와서 할게요.", "구슬이요. 누르고 있던 손을 뗐어요. 굴러가더라고요. 끝까지."][maxi(0, s.pick_of("lux", 60))], "해 뜨기 전에 나가면, 다섯 번째 부표에서 해가 떠요. 같이 가 주실래요?"])
	s.shut()
	await s.press("따라나서기", _at("harbor", FRONT, 2.6))
	await s.seeds.veil("해 뜨기 전, 바다", func():
		_go(JETTY, JETTY, SEAWARD, JETTY + Vector2(1.1, .15), SEAWARD)
		main.sky.scene = "night"
		main.sky.scene_sky = "clear"
		_embark())
	s.shut()
	await s.press("돛 줄 당기기", func(): return boat != null)
	sail_to = .82
	await s.hands("pull")
	await s.say(["바람 좋다. 이런 건 값을 못 매기겠어요."])
	s.quiet()
	main.toast("부표 하나, 둘…")
	await s.until(func(): return sail > .4)
	main.sky.scene = "dawn"
	main.toast("셋, 넷…")
	await s.until(func(): return sail > .8)
	await s.say(["다섯 개째예요. 여기부터는 아무도 안 재 본 데예요."])
	s.quiet()
	aft = 1.
	await s.wait(1.6)
	main.shop.wink = 2.98
	main.toast("뒤에서 등대가 세 번 깜빡였어요")
	await s.wait(3.4)
	await s.say(["…어. 오빠, 알고 있었네.", "답해야 되는데, 종을 두고 왔어요."])
	s.shut()
	await s.press("등대에 크게 손 흔들기", func(): return boat != null)
	s.quiet()
	main.P.act = "wave"
	s.her().act = "wave"
	await s.wait(2.6)
	main.P.act = "idle"
	s.her().act = "idle"
	main.shop.flash([0., .7])
	main.toast("등대가 한 번 더, 길게 깜빡였어요")
	await s.wait(2.)
	aft = 0.
	await s.say(["기록판 위에 따로 걸 줄, 가져왔어요. ‘가장 멀리 간 줄’이요. 이름 칸이 비어 있는데…"])
	var a: int = await s.ask("이름 적어.", "이름은 돌아와서 적자.")
	if a == 0:
		s.quiet()
		await s.wait(1.6)
		await s.say(["흔들려서 삐뚤어졌어요. …그대로 걸래요. 바다에서 쓴 글씨니까."])
	else:
		await s.say(["…맞다. 돌아가야 끝나는 거네요. 멀리 간 건.", "그럼 돌아가요. 갈 때보다 빨리요. 아침 먹어야 되니까."])
	await s.seeds.veil("아침, 기록소", func():
		_ashore()
		main.sky.scene = ""
		main.sky.scene_sky = ""
		_go("harbor", Shop.base("harbor") + Vector2(-1.5, -2.75), PI, Shop.base("harbor") + Vector2(-.55, -2.75), PI)
		place = "harbor")
	s.shut()
	await s.press("기록판 위에 걸어 주기", _at("harbor", Vector2(-.6, -2.9), 2.))
	main.face(main.P, Shop.base("harbor") + Vector2(TOP.x, TOP.z))
	await s.hands("door")
	_name(a)
	s.quiet()
	s.turn_to(Shop.base("harbor") + Vector2(TOP.x, TOP.z))
	await s.wait(1.8)
	s.turn_to(main.P.p)
	await s.say(["가장 멀리 간 줄. 값은 안 매길래요. 이건 진짜 제 거예요."])
	await _end(r, a)
func _embark() -> void:
	_ashore()
	boat = Node3D.new()
	main.add_child(boat)
	s.arrival.hull(boat)
	for m in boat.get_children():
		m.mesh = _furled(m.mesh)
	var way: Vector2 = OUT[1] - OUT[0]
	boat.rotation.y = atan2(-way.x, -way.y)
	for i in 5:
		var n := Goods.make("buoy")
		main.add_child(n)
		things.append(n)
		var q: Vector2 = OUT[0] + way * (.16 + .155 * i) + way.normalized().orthogonal() * (2.6 if i % 2 else -2.4)
		n.position = Vector3(q.x, 0., q.y)
		n.rotation = Vector3(.05, i * 1.3, .06)
	sail = 0.
	sail_to = .02
	aft = 0.
	_float(0.)
## The same boat with its small sail taken in, so that nobody stands behind it: what is above the deck and before the mast is left out.
func _furled(old: Mesh) -> Mesh:
	var new := ArrayMesh.new()
	for i in old.get_surface_count():
		var l := old.surface_get_arrays(i)
		var v: PackedVector3Array = l[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = l[Mesh.ARRAY_INDEX] if l[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		var keep := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var c := (v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.
			if c.y < .62 or c.z < .1:
				keep.append_array(ix.slice(t, t + 3))
		if keep.is_empty():
			continue
		l[Mesh.ARRAY_INDEX] = keep
		new.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
		new.surface_set_material(new.get_surface_count() - 1, old.surface_get_material(i))
	return new
func _ashore() -> void:
	if boat == null:
		return
	boat.queue_free()
	boat = null
	aft = 0.
	main.P.act = "idle"
	main.P.fig.root.position.y = 0.
	if s.who == "lux":
		s.her().act = "idle"
func _float(dt: float) -> void:
	sail = move_toward(sail, sail_to, dt * .058)
	var q: Vector2 = OUT[0].lerp(OUT[1], sail)
	boat.position = Vector3(q.x, .05 * sin(main.sky.clock * 1.3) - .04, q.y)
	boat.rotation.x = .02 * sin(main.sky.clock * 1.1)
	boat.rotation.z = .03 * sin(main.sky.clock * .9)
## Where the two of them are seen: on the deck. (On the island you are still at the end of the pier.)
func settle() -> void:
	if place is Vector2: # whoever happens to be about there is not in it
		for q in main.crowd:
			if q.who != s.who and q.p.distance_to(place) < 9.:
				q.fig.root.visible = false
				q.tag.visible = false
	if boat == null or s.who != "lux":
		return
	var both := [main.P.fig.root, s.her().fig.root]
	for i in 2:
		both[i].position = boat.transform * DECK[i]
		both[i].rotation.y = boat.rotation.y + PI + (PI * aft if s.mode != "ask" else 0.) + [.5, -.55][i] * (1. - aft)
func look(cam: Camera3D) -> void:
	if boat == null:
		eye = move_toward(eye, 1. if view else 0., main.get_process_delta_time() * 1.4)
		if view:
			near = view
		if eye > 0.:
			var u := smoothstep(0., 1., eye)
			cam.transform = cam.transform.interpolate_with(Transform3D(Basis.looking_at(near[1] - near[0]), near[0]), u)
			cam.fov = lerpf(cam.fov, 40., u)
			main.sky.cam_attr.dof_blur_amount *= 1. - .8 * u
		return
	var b: Vector3 = boat.position
	var fore := (OUT[1] - OUT[0] as Vector2).normalized()
	var f := Vector3(fore.x, 0, fore.y)
	var side := Vector3(-fore.y, 0, fore.x)
	var from := b + f * 6.3 - side * 1.7 + Vector3(0, 2.3, 0) # ahead of them, looking back: their faces, and the light
	var at := b + Vector3(0, 1.75, 0) - f * 2. + side * 1.9
	cam.transform = Transform3D(Basis.looking_at(at - from), from)
	cam.fov = 40.
	main.sky.cam_attr.dof_blur_amount *= .1

## Every night, once, when you are out under the sky: it blinks the way you have agreed on.
func step(dt: float) -> void:
	if boat:
		_float(dt)
	if s.running() and s.who in WHO and s.step_ > 0 and main.shop.going.is_empty() and s.seeds.dim_to < .5 and s.seeds.dim < .5 and _gone():
		s.leave_off() # you have gone; it can be begun again any day
	if greeted == Purse.day() or main.sky.time != "night" or main.sky.scene != "" or main.shop.inside() or not main.started or main.title.visible or main.talking or s.running() or main.c.wide or s.pick_of("gabung", 14) < 0 or int(s.rec("gabung").day) == Purse.day():
		out_t = 0.
		return
	out_t += dt
	if out_t > 7.:
		greeted = Purse.day()
		var a := s.pick_of("gabung", 14)
		main.shop.flash(MINE[a])
		main.toast(["등대가 짧게 한 번, 길게 한 번 깜빡였어요. 내 신호예요", "등대가 두 번 깜빡였어요. 잘 자라는 말이래요"][a])
