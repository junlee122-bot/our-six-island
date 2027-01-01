class_name Tales extends RefCounted
## The chapters of those who are not 몽글 (story.gd has hers, and the small steps all of them are written in). So far the first of 뚜깡's and of 차롱's.
## Everybody plays them with their own answer and is met with their own answer afterwards: what one friend did is never said, shown or closed to another.
const ANVIL := Vector2(37.24, -38.98)
const STAND := Vector2(37.98, -38.86) # across the anvil from 뚜깡
const BARREL := Vector2(35.5, -38.2) # "the best place to watch from"
const CUP := Vector2(4.53, -1.24) # on the cupboard of the tea house, a little apart from the others
const BY := Vector2(3.5, -1.3) # where you stand to look at it, and she beside you
const HERS := Vector2(3.85, .12)
const TIN := Vector2(.06, .23) # beside yours
const GAP := Vector3(2.3, 1.62, -2.15) # and the place on the wall of her own room that was left free
const WALL := Vector2(32.5, -42.55) # the side wall of the smithy, where what was thrown away hangs
const MANTEL := Vector3(1.34, 1.655, -1.96) # the teapot in her room
const BENCH := Vector3(-1.95, .905, -2.33) # and where it is mended
const LOW := Vector3(-3.86, .185, .445) # the bundle in 차롱's room, for seven shops
const BOARD := Vector3(.02, .392, .98) # on her low table
const BAY := Vector3(.3, .5, -2.72) # by the window
const DOOR := Vector2(33.52, -39.89) # of 뚜깡's own mending room, the only one on the island that creaks
const TITLES := {ttukkang = {14: "깡, 깡깡", 30: "멀쩡해진 문", 45: "걸어 둔 벽", 60: "못 고친 하나", 100: "금을 따라"},
	charong = {14: "손님 칸", 30: "한 번에 맞히기", 45: "풀지 않은 보자기", 60: "향이 없던 겨울", 100: "이름 붙이기"}}
## Where each can be begun and is played: a room, or before the smithy by daylight.
static var ROOM := {ttukkang = {60: "mend", 100: "mend"}, charong = {14: "tea", 30: "tea", 45: "pantry", 60: "pantry", 100: "pantry"}}.merged(Crumb.ROOM)
const NOTES := {ttukkang = {14: "해 있을 때 대장간 앞으로 와. 말은 안 해도 돼. 나도 안 할 거야.", 30: "문 얘기면 나 아니야. 안 물어봤어도 나 아니야. 해 있을 때 대장간 앞에 있을 거고.",
		45: "대장간 옆 벽 봤어? 안 봤으면 됐어. 봤으면 와. 해 있을 때.", 60: "밤에 방으로 와. 문 안 잠가. 고칠 거 있는 건 아니고. 못 고친 거 하나 있어.", 100: "놋쇠 녹여 뒀어. 밤에 와. 손이 두 사람 거 필요해."},
	charong = {14: "낮에 찻집으로 한번 와요. 급한 건 아니고요. 물은 늘 올려 두니까요.", 30: "오늘 낮에는 주문하지 말고 앉아 계세요. 제가 한번 맞혀 볼게요. 그다음엔 부탁 하나만요.",
		45: "저녁에 안쪽 방으로 와요. 보여 드릴까 말까 하다가 물을 두 번 태웠어요.", 60: "귤껍질이 사흘 볕에 다 말랐어요. 향은 첫날이 제일 좋아요. 해 지면 안쪽 방으로 와요.", 100: "오늘 저녁에 물을 넉넉히 올려 둘게요. 혼자 할 수 있는 일인데, 혼자 하기 싫어서요."}}
const COLD := {ttukkang = {14: "방금 그거, 나한테 친 거야?", 30: "우리 집 문, 네가 고쳤지?", 45: "옆 벽에 걸린 건 다 뭐야?", 60: "저 주전자는 왜 혼자 있어?", 100: "오늘은 고칠 수 있겠어?"}, charong = {14: "저 잔은 누구 거야?", 30: "오늘은 뭘 마시면 좋을까?", 45: "저 보자기는 뭐야?", 60: "귤껍질 다 말랐어?", 100: "물 올려 뒀어?"}}
const AFTER := {ttukkang = {14: ["기다린 거 아니야. 망치가 마침 들려 있었어. …네가 먼저 치는 거잖아.", "손잡이 드는 거 봤어? 그게 내 까딱이야."],
		30: ["내 문이 너무 조용해. 온 줄도 모르고 하품하다 들켰잖아.", "아침에 저 문 고칠 뻔했어. 손이 먼저 가더라. …안 고쳤어."],
		45: ["네 단추, 먼지 털어 뒀어. 천천히 찾으러 와. 진짜로 천천히.", "돋보기 갖다 뒀어. 문 앞에. 아침에 보니까 없더라. …잘됐지, 뭐."],
		60: ["그 주전자, 아침에 보니까 물이 반은 남아 있더라. 반이나.", "너 앉았던 자리 벽돌이 제일 늦게 식더라. 재 봤어."],
		100: ["그 주전자로 물 끓였어. 안 새. 별 있는 쪽으로 따라야 맛있어.", "그 주전자로 물 끓였어. 안 새. 줄 두 개 만난 데를 자꾸 만지게 돼."]},
	charong = {14: ["오늘은 잎이 작은 걸로 골랐어요. 잔이 기울면 안 되니까.", "창가 쪽 방석, 데워 뒀어요. 어떻게 데웠냐고는 묻지 말고요."],
		30: ["아침에 제 차부터 한 잔 탔어요. 꿀을 반 숟갈 더 넣은 건 우리만 알아요.", "제 차를 뜨거울 때 마셔 봤어요. 쌉쌀한 건 식기 전이 낫네요. 여태 몰랐어요."],
		45: ["어젯밤에 매듭을 한 번 더 만져 봤어요. 이번엔 손이 안 떨리더라고요.", "창가에 리본이 있으니까 자꾸 생일 같아요. 누구 생일인지는 아직 안 정했어요."],
		60: ["밤에 눈을 감고 걸어 봤어요. 찻장, 창가, 이불. 다 냄새로 알겠더라고요.", "말하고 나니까 잘 잤어요. 꿈에 귤이 나왔는데, 까기도 전에 향이 났어요."],
		100: ["아침에 ‘짐 푼 날’을 우렸어요. 창가가 비어서 볕이 끝까지 들어오네요.", "아침에 ‘한 잔 더’를 우렸어요. 한 잔만 마시려고 했는데, 이름이 그러니까요."]}}
## What her strokes mean, one or another as the days go by. The first she has told you herself.
const MEANS := ["‘왔냐’는 말이에요", "‘밥 먹었냐’는 말이에요", "‘손 안 시리냐’는 말이에요", "‘심심했는데 잘 왔다’는 말이에요", "이건 못 알아들었어요. 아마 좋은 말이에요"]
var s: Story
var main: Node3D
var beat := 0. # seconds, for the time between two strokes
var ring: Array = [] # strokes yet to come: [when, whose figure, what is heard], or [when, figure, null]: the hammer is put down
var hailed := {} # friend -> the day they were greeted on
var due := -1. # when 뚜깡 answers
var cup: Node3D
var eye := 0. # how close the picture has come to the cup
var eye_to := 0.
var close: Array[Vector3] = [Vector3.ZERO, Vector3.FORWARD] # from where, and at what
var cup_key := "?" # "?": to be looked at anew

func _init(story: Story) -> void:
	s = story
	main = s.main
	for q in [["anvil", ANVIL, 1.42, .29], ["barrel", BARREL, .2, .22]]:
		var n := Goods.make(q[0])
		main.add_child(n)
		n.position = Vector3(q[1].x, Place.walk_y(q[1].x, q[1].y), q[1].y)
		n.rotation.y = q[2]
		Place.put_solid(n, [q[1].x, q[1].y, q[3], 0., 0.])
	var board := Goods.make("oddwall")
	main.add_child(board)
	board.position = _on_wall(0., 0.)
	board.rotation.y = -.1 - PI / 2.
	if not main.isle.info.marks.has("perch"):
		main.isle.info.marks.perch = []
	if not main.isle.info.marks.perch.any(func(b): return absf(b[0] - BARREL.x) < .01):
		main.isle.info.marks.perch.append([BARREL.x, Place.walk_y(BARREL.x, BARREL.y) + .47, BARREL.y, 1.35, .47])
func body(w: String) -> Dictionary:
	return main.crowd.filter(func(q): return q.who == w)[0]
func tea(x: float, z: float) -> Vector2:
	return Shop.base("tea") + Vector2(x, z)
## Whether it can be begun where the two of you are standing. By night nobody hammers, and the cup is on the cupboard of the tea house.
func here(w: String) -> bool:
	if w == Seeds.WHO:
		return s.seeds.here()
	if w in Beam.WHO:
		return s.beam.here(w)
	var k := room_for(w, s.ready(w))
	return main.shop.id == k and Shop.inside_at(body(w).p) == k if k else main.sky.time != "night" and not main.shop.inside()
static func room_for(w: String, step_: int) -> String:
	return ROOM[w].get(step_, "")
func inn(k: String, x: float, z: float) -> Vector2:
	return Shop.base(k) + Vector2(x, z)
func begin(w: String, step_: int, r: int) -> void:
	if w == "ttukkang":
		ring = [] # what she was still hammering for a greeting does not run into this
		due = -1.
		_down(body("ttukkang").fig)
	if w == Seeds.WHO:
		s.seeds.begin(step_, r)
		return
	if w in Beam.WHO:
		s.beam.begin(w, step_, r)
		return
	if w in Crumb.WHO:
		s.crumb.begin(step_, r)
		return
	match "%s%d" % [w, step_]:
		"ttukkang14": _clang(r)
		"ttukkang30": _hinge(r)
		"ttukkang45": _wall(r)
		"ttukkang60": _pot(r)
		"ttukkang100": _gold(r)
		"charong14": _place(r)
		"charong30": _guess(r)
		"charong45": _bundle(r)
		"charong60": _scent(r)
		"charong100": _name(r)
## Home again when it is over: on their feet when it is a step away, else simply where the hour has them.
func home(w: String) -> Array:
	var k: String = Nests.where(main, w)
	return [Nests.spot(main, w, k), k]
func stop() -> void:
	eye_to = 0.
	ring = []
	due = -1.
	main.P.fig.give_prop(null)
	if body("charong").fig.cup:
		body("charong").fig.hold_cup(false)
	for f in [body("ttukkang").fig, main.P.fig]:
		if f.clip in ["clang", "nod", "ear"] or f.grip:
			_down(f)
	cup_key = "?"
	_things()

# ---- strokes
func _down(f: Figure) -> void:
	f.grip = false
	f.clip = ""
	f.take("")
func _strokes(f: Figure, words: Array, from := .1) -> float: # one, and after a breath two together
	for i in 3:
		ring.append([beat + from + [0., .95, 1.32][i], f, words[i]])
	ring.append([beat + from + 2.0, f, null])
	return from + 2.1
func _hit(f: Figure, heard: String) -> void:
	f.grip = true
	f.take("hammer")
	f.clip = "clang"
	s.voice(heard, _over())
	for i in 4:
		var g := Goods.make("glint")
		main.add_child(g)
		g.scale = Vector3.ONE * .4
		g.position = _over() - Vector3(0, .5, 0)
		var a := i * 1.7 + beat
		var w := g.create_tween().set_parallel()
		w.tween_property(g, "position", g.position + Vector3(cos(a) * .34, .24 + .07 * i, sin(a) * .34), .34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).set_delay(.1)
		w.tween_property(g, "scale", Vector3.ONE * .02, .3).set_delay(.2)
		w.chain().tween_callback(g.queue_free)
func _over() -> Vector3:
	return Vector3(ANVIL.x, Place.walk_y(ANVIL.x, ANVIL.y) + 1.12, ANVIL.y)
const HEARD := ["깡", "깡, 깡", "깡, 깡깡."]

# ---- 뚜깡, 14: a word that is said with a hammer
func _clang(r: int) -> void:
	var f: Figure = s.her().fig
	await s.say(["들렸어? 멀리서도 들리라고 치는 거야.", "말은 자꾸 꼬이는데, 이건 안 꼬이거든.", "잘 들어. 천천히 할게."])
	s.quiet()
	s.turn_to(ANVIL)
	await s.wait(.5)
	await s.wait(_strokes(f, HEARD) + .3)
	s.turn_to(main.P.p)
	var a: int = await s.ask("나도 두드려 볼게.", "고개만 까딱하기")
	if a == 0:
		await s.say(["그쪽에 서. 발등 조심하고. 이거 써. 가벼운 거야."])
		s.shut()
		await s.press("모루 앞에 서기", func(): return main.P.p.distance_to(STAND) < 1.1)
		main.glide(STAND)
		main.face(main.P, ANVIL)
		main.P.fig.take("hammer")
		var right := false
		var slow := false
		main.toast("방금 들은 박자로 쳐 봐요")
		for go in 2:
			var at: Array = []
			for i in 3:
				await s.press(["깡", "깡", "깡"][i], func(): return main.P.p.distance_to(STAND) < 1.3)
				main.face(main.P, ANVIL)
				_hit(main.P.fig, HEARD[i])
				at.append(beat)
			slow = at[2] - at[0] >= 5.
			right = at[1] - at[0] > (at[2] - at[1]) * 1.25 and at[2] - at[0] < 5.
			await s.wait(.7)
			_down(main.P.fig)
			if right or go == 1:
				break
			await s.say(["…나 기다려 준 거야? 이번엔 같이 치자." if slow else "급하네. 그건 ‘불났다’야.", "하나 치고, 숨 쉬고, 둘."])
			s.quiet()
			s.turn_to(ANVIL)
			await s.wait(_strokes(f, HEARD, .4) + .2)
			s.turn_to(main.P.p)
			s.shut()
			main.P.fig.take("hammer")
		if right:
			await s.say(["맞아. 그게 ‘왔냐’야.", "내일은 네가 먼저 해."])
		else:
			await s.say(["한참 만에 왔네. 그래도 ‘왔냐’야." if slow else "됐어. 박자가 뛰어왔네. 그래도 ‘왔냐’야.", "그렇게 치는 사람 너밖에 없어. 바로 알겠다."])
	else:
		s.quiet()
		main.stop()
		main.face(main.P, s.her().p)
		main.P.fig.clip = "nod"
		await s.wait(1.2)
		main.P.fig.clip = ""
		await s.wait(.3)
		f.take("hammer")
		f.clip = "nod"
		await s.wait(1.2)
		_down(f)
		await s.say(["어. 그것도 대답이지.", "귀로 들었으면 된 거야."])
	await s.say(["가. 대장간 앞 지나가면 칠게. 안 지나가도 치고."])
	s._finish(r, a)

# ---- 뚜깡, 30: every door on the island is mended by night, but hers
func _at_door() -> Vector3:
	return Vector3(DOOR.x, Place.walk_y(DOOR.x, DOOR.y) + 1.35, DOOR.y - .35)
func _hinge(r: int) -> void:
	var f: Figure = s.her().fig
	await s.say(["문? 무슨 문. 나 아니야."])
	s.quiet()
	f.clip = "ear"
	await s.wait(1.7)
	f.clip = ""
	await s.say(["섬에 문 고치는 사람이 있나 보지. 부지런하네."])
	var seen := is_same(s.rec("ttukkang").get("thread"), true) # only who has stood before it can speak of it
	var a: int = await s.ask("문 앞에 파란 실이 떨어져 있던데." if seen else "근데 왜 그렇게 빨리 아니래?", "그럼 그 사람한테 고맙다고 전해 줘.")
	await s.say(["…바람이 떨어뜨린 거야. 내 머리띠는 원래 한 올 모자라."] if a == 0 and seen else ["원래 남의 일은 빨리 대답해야 돼.", "…느리게 대답하면 아는 사람 같잖아."] if a == 0 else ["내가 어떻게 전해. 모르는 사람인데.", "…들으면 좋아하겠네. 그 사람."])
	var mine: bool = main.ledger.lives("ttukkang") # until she lives here it is the door of an empty room
	await s.say(["이왕 온 거, 문 하나만 봐 줘. " + ("우리 집 거." if mine else "뒷방 거. 아무도 안 사는 방.")])
	s.shut()
	await s.to(DOOR + Vector2(1.35, .75), 1.7)
	s.turn_to(DOOR)
	await s.press("문 밀어 보기", func(): return main.P.p.distance_to(DOOR) < 1.25)
	main.face(main.P, DOOR - Vector2(0., .6))
	s.voice("끼이이익—", _at_door())
	await s.hands("door")
	s.turn_to(main.P.p)
	await s.say(["섬에서 제일 삐걱대지.", "남의 건 다 고치… 다 고쳐져 있던데. 내 건 고쳐 준다는 사람이 없어서." if mine else "남의 건 다 고치… 다 고쳐져 있던데. 빈방 문은 고쳐 달라는 사람이 없어서."])
	a = await s.ask("내가 고쳐 줄게.", "이 소리는 그냥 두자.")
	if a == 0:
		await s.say(["…네가? 어. 거기 기름 있어. 경첩은 아래 것부터."])
		s.quiet()
		s.turn_to(DOOR)
		main.face(main.P, DOOR - Vector2(0., .6))
		await s.hands("hammer")
		s.voice("스르륵", _at_door())
		await s.hands("door")
		s.turn_to(main.P.p)
		await s.wait(.5)
		await s.say(["…조용하네.", "이런 기분이구나. 아침에 일어났는데 문이 멀쩡한 거."])
	else:
		s.quiet()
		s.turn_to(DOOR)
		main.face(main.P, DOOR - Vector2(0., .6))
		s.voice("끼이익", _at_door())
		await s.hands("door")
		s.turn_to(main.P.p)
		await s.wait(.5)
		await s.say(["…그래. 네가 오면 나겠네, 이 소리.", "그럼 됐어. 문은 삐걱대도 되는 거였네."])
	await s.say(["오늘 일은 비밀이야. 난 문 같은 거 모르는 사람이니까."])
	s._finish(r, a)

# ---- 차롱, 30: she knows what everybody drinks, but one
func _guess(r: int) -> void:
	var sky: String = main.sky.weather
	await s.say(["주문은 아직 하지 말아요. 얼굴 좀 볼게요."])
	s.quiet()
	s.her().fig.clip = "peep"
	await s.wait(2.4)
	s.her().fig.clip = ""
	await s.say(["…소매 끝이 젖었네요. 그럼 생강이요." if sky == "rain" else "…귀 끝이 빨개요. 그럼 생강이요." if sky == "snow" else "…볕을 한참 걸으셨네요. 그럼 보리차요. 한 김 식힌 걸로."])
	s.shut()
	await s.to(tea(HERS.x, HERS.y), 1.4)
	s.quiet()
	s.turn_to(tea(CUP.x, CUP.y))
	await s.wait(.4)
	await s.theirs("drawer")
	s.turn_to(main.P.p)
	main.P.fig.hold_cup(true)
	main.tea = 2
	await s.wait(.4)
	main.P.fig.clip = "sip"
	await s.wait(3.)
	await s.say(["맞죠? 대답은 안 해도 돼요. 눈썹이 먼저 내려왔으니까요."])
	main.P.fig.hold_cup(false)
	main.tea = 0
	await s.say(["찬장 칸 주인들 입맛은 다 알아요. 모르는 건 하나예요. 제 거요.", "남은 걸 마시다 보면 늘 식어 있거든요. …골라 줄래요?"])
	s.shut()
	await s.press("찻통 고르기", func(): return main.P.p.distance_to(tea(BY.x, BY.y)) < 1.1)
	main.face(main.P, tea(CUP.x, CUP.y))
	await s.hands("drawer")
	var a: int = await s.ask("꿀을 넣은 따뜻한 거.", "조금 쌉쌀한 거.")
	s.quiet()
	s.her().fig.hold_cup(true)
	await s.wait(.8)
	s.her().fig.clip = "sip"
	await s.wait(3.2)
	s.her().fig.hold_cup(false)
	await s.say(["…달아요.", "저, 단 거 좋아했네요. 이 나이에 처음 알았어요."] if a == 0 else ["…쌉쌀해요. 그런데 한 모금 더 마시고 싶어요.", "손님들이 저한테 보여 주던 게 이 얼굴이었군요."])
	_tin(a)
	_near(_in("tea", Vector3(CUP.x, .9, CUP.y)), Vector3(-.3, .52, .66))
	await s.say(["칸은 이제 다 찼으니까, {me} 님 잔 옆에 얹어 둘게요."])
	eye_to = 0.
	s._finish(r, a)
func _near(at: Vector3, off: Vector3) -> void: # the picture comes close
	close = [at + off, at + Vector3(-.1, .05, -.05)]
	eye_to = 1.
func _tin(a: int) -> void:
	s._leave("tinhoney" if a == 0 else "tingreen", tea(CUP.x + TIN.x, CUP.y + TIN.y), .888, -.9, .95)

# ---- 뚜깡, 45: what was thrown away, and by whom
const ODD := [["우산 손잡이 보기", "손잡이만 남은 우산. 샹크스 거. 우산이 먼저 취했대."], ["금 간 돋보기 보기", "금 간 돋보기. 베아트리스 거. 버린 게 아니라 둔 거래. 둔 지 오래됐어."], ["장화 한 짝 보기", "장화 한 짝. 가붕 거. 파도가 반만 가져갔대."]]
func _by_wall(along := 0., out := 1.1) -> Vector2:
	return WALL + Vector2(-cos(-.1), sin(-.1)) * out + Vector2(-sin(-.1), cos(-.1)) * -along
func _wall(r: int) -> void:
	await s.say(["옆 벽 말이지. 고친 거 아니야. 고칠 것도 아니고.", "버린 거. 누가 버렸는지 다 알아. 와 봐."])
	s.shut()
	await s.to(_by_wall(-.95, 1.25), 2.1)
	s.turn_to(WALL)
	for i in 3:
		await s.press(ODD[i][0], func(): return main.P.p.distance_to(_by_wall(.35)) < 1.3)
		main.face(main.P, WALL)
		await s.hands("door")
		s.turn_to(main.P.p)
		await s.say([ODD[i][1]])
		s.shut()
	await s.say(["버린 사람은 잊어버려. 그래야 편하니까.", "물건은 안 잊어. 그래서 내가 대신 외워."])
	s.quiet()
	await s.wait(.8)
	main.hud.bubble(main.me.who, "여기 못 하나는 비었네.")
	await s.wait(1.9)
	var a: int = await s.ask("내 것도 하나 걸어 줘.", "돋보기는 돌려주자.")
	if a == 0:
		await s.say(["뭐 걸 건데. 버리게?"])
		s.quiet()
		main.hud.bubble(main.me.who, "아니, 두고 가게.")
		await s.wait(1.7)
		main.face(main.P, WALL)
		await s.hands("door")
		_odd(0)
		await s.wait(.7)
		await s.say(["…단추네.", "꼬리표 써야지. ‘두고 간 거’. 이건 찾으러 와야 되는 칸이야. 꼭."])
	else:
		await s.say(["돌려주면 고장 난 거 들켰다고 미안해하던데."])
		s.quiet()
		main.hud.bubble(main.me.who, "아직 찾고 있을지도 모르잖아.")
		await s.wait(2.)
		s.turn_to(WALL)
		await s.wait(.3)
		await s.theirs("polish")
		_odd(1)
		s.turn_to(main.P.p)
		await s.say(["유리만 닦았어. 금은 그냥 뒀고.", "오늘 밤에 박물관 문 앞에 둘게. 누가 뒀는지는 모르는 거다."])
	await s.say(["가자. 불 꺼지겠다."])
	s._finish(r, a)
## What the choice left on the board, for the one who made it.
func _odd(a: int) -> void:
	if a == 0:
		_hang("oddbutton", .46, -.1)
	elif a == 1:
		_thing("loupe", "")
		_hang("oddthread", .24, .3)
func _on_wall(x: float, y: float) -> Vector3: # a nail on the board, as the board itself has it
	return Vector3(WALL.x, Place.walk_y(_by_wall().x, _by_wall().y) + 1.42, WALL.y) + Basis(Vector3.UP, -.1 - PI / 2.) * Vector3(x, y, 0.)
func _hang(k: String, x: float, y: float) -> void:
	var n := s._leave(k, WALL, 0., -.1 - PI / 2.)
	n.position = _on_wall(x, y)

# ---- 뚜깡, 60: the first thing anybody ever asked her to mend
func _pot(r: int) -> void:
	await s.say(["저 주전자 말이지. 꼬리표가 없어.", "고친 것도 아니고, 고칠 것도 아니라서."])
	s.shut()
	await s.to(inn("mend", .25, -1.2), 1.3)
	s.turn_to(inn("mend", MANTEL.x, MANTEL.z))
	await s.press("찻주전자 들여다보기", func(): return main.P.p.distance_to(inn("mend", 1.05, -1.5)) < 1.)
	main.face(main.P, inn("mend", MANTEL.x, MANTEL.z))
	await s.hands("peep")
	s.turn_to(main.P.p)
	await s.say(["여기 오기 전에, 처음으로 고쳐 달라고 부탁받은 거야. 옆집 사람이.", "‘급한 거 아니니까 천천히 해.’ 그랬어. 그래서 천천히 했어.", "다 되기 전에 이사 갔어. 어디로 갔는지 몰라.", "그다음부터는 밤에 고쳐. 부탁받기 전에."])
	s.quiet()
	await s.wait(1.5)
	var a: int = await s.ask("물 한번 부어 볼까?", "오늘은 그냥 옆에 있을게.")
	if a == 0:
		await s.say(["…세 번 때웠어. 세 번 다 샜고. 그래도 부어 봐."])
		s.quiet()
		s.turn_to(inn("mend", MANTEL.x, MANTEL.z))
		main.face(main.P, inn("mend", MANTEL.x, MANTEL.z))
		await s.hands("drawer")
		for w in [1.2, 1.7, 2.1]: # slower and slower
			s.voice("똑.", _in("mend", MANTEL) - Vector3(0., .1, -.2))
			await s.wait(w)
		s.turn_to(main.P.p)
		await s.say(["…천천히 새네.", "급한 거 아니라더니. 얘도 그 말 들었나 봐."])
	else:
		s.quiet()
		s._sit(s.her(), inn("mend", .75, -1.05), .0, "hug")
		s.you_sit(inn("mend", 1.75, -1.05), .0)
		await s.wait(2.6)
		await s.say(["…이쪽 벽이 제일 오래 따뜻해.", "그냥 있는 거, 나 잘 못하는데. …할 만하네."])
		main.stop()
		s._stand(s.her(), s.her().p, .0)
	await s.say(["언젠가 또 해 볼 거야. 다음엔 혼자 말고."])
	s._finish(r, a)

# ---- 뚜깡, 100: not hidden, but followed
func _gold(r: int) -> void:
	await s.say(["내 문 고쳐 준 날, 기름 자국 남았잖아. 안 닦았어. 그게 좋더라." if s.pick_of("ttukkang", 30) == 0 else "문이 삐걱대도 그냥 두자고 했잖아. 그래도 되더라.", "나, 금을 안 보이게 하려다가 세 번 다 샜어.", "이번엔 보이게 할 거야. 금을 따라서."])
	s.shut()
	s.turn_to(inn("mend", MANTEL.x, MANTEL.z))
	_thing("pot", "potcracked", _in("mend", BENCH), 0.)
	await s.to(inn("mend", -1.35, -1.72) if Place.stand(inn("mend", -1.35, -1.72), .2) else inn("mend", -.55, -1.7), 1.4)
	s.turn_to(inn("mend", BENCH.x, BENCH.z))
	await s.press("찻주전자 붙잡기", func(): return main.P.p.distance_to(inn("mend", -2.1, -1.65)) < 1.)
	main.face(main.P, inn("mend", BENCH.x, BENCH.z))
	_glint(_in("mend", BENCH) + Vector3(0., .2, .15))
	s.voice("치이익—", _in("mend", BENCH) + Vector3(0., .55, 0.))
	await s.hands("drawer")
	s.turn_to(main.P.p)
	await s.say(["놋쇠는 식으면 금방 굳어. 한 번에 가야 돼."])
	var a: int = await s.ask("내가 끝까지 그을게.", "같이 잡고 긋자.")
	s.quiet()
	s.turn_to(inn("mend", BENCH.x, BENCH.z))
	main.face(main.P, inn("mend", BENCH.x, BENCH.z))
	if a == 1:
		s.her().fig.clip = "polish"
	await s.hands("polish")
	if s.her().fig.clip == "polish":
		s.her().fig.clip = ""
	_thing("pot", "potgold" if a == 0 else "potgold2", _in("mend", BENCH), 0.)
	_glint(_in("mend", BENCH) + Vector3(0., .2, .15))
	_near(_in("mend", BENCH) + Vector3(.03, .05, 0.), Vector3(-.16, .5, .5))
	await s.wait(1.6)
	s.turn_to(main.P.p)
	await s.say(["끝에서 조금 튀었다. 별 같네.", "나라면 지웠을 거야. …지우지 마."] if a == 0 else ["두 줄이네. 가운데서 만났어.", "…한 사람이 한 번에 안 해도 되는 거였구나."])
	eye_to = 0.
	s.shut()
	await s.press("물 부어 보기", func(): return main.P.p.distance_to(inn("mend", -2.1, -1.65)) < 1.)
	main.face(main.P, inn("mend", BENCH.x, BENCH.z))
	await s.hands("drawer")
	s.quiet()
	s.turn_to(inn("mend", BENCH.x, BENCH.z))
	await s.wait(2.6) # both of them listen
	s.call_out("…")
	await s.wait(1.5)
	s.turn_to(main.P.p)
	await s.say(["…안 새네.", "옆집 사람한테 보여 주고 싶었는데. 너한테 보여 줬으니까 됐어.", "꼬리표 달자. ‘다 됨’… 아니다. ‘같이 함’."])
	s._finish(r, a)
func _in(k: String, p: Vector3) -> Vector3:
	return Vector3(inn(k, p.x, 0.).x, p.y, inn(k, 0., p.z).y)
func _glint(p: Vector3) -> void:
	for i in 5:
		var g := Goods.make("glint")
		main.add_child(g)
		g.scale = Vector3.ONE * .3
		g.position = p
		var a := i * 1.3 + beat
		var w := g.create_tween().set_parallel()
		w.tween_property(g, "position", p + Vector3(cos(a) * .26, .16 + .05 * i, absf(sin(a)) * .22), .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		w.tween_property(g, "scale", Vector3.ONE * .02, .4).set_delay(.25)
		w.chain().tween_callback(g.queue_free)

# ---- 차롱, 45: seven shops, and never untied
func _bring(from: Vector2, what: String, label: String) -> void: # to the low table, in your own hands
	await s.press(label, func(): return main.P.p.distance_to(from) < 1.05)
	await s.hands("drawer")
	_thing("bundle", "")
	var n := Goods.make(what)
	n.scale = Vector3.ONE * .8
	main.P.fig.give_prop(n)
	await s.press("상에 내려놓기", func(): return main.P.p.distance_to(inn("pantry", 0., 1.75)) < 1.)
	main.face(main.P, inn("pantry", 0., .6))
	await s.hands("door")
	main.P.fig.give_prop(null)
	_thing("bundle", what, _in("pantry", BOARD), 0., .8)
func _bundle(r: int) -> void:
	await s.say(["저 아래 칸 보자기요. 가게를 일곱 번 옮기는 동안 한 번도 안 풀었어요.", "이리 가져와 볼래요? 저는 혼자 들면 자꾸 도로 넣어요."])
	s.shut()
	s.turn_to(inn("pantry", LOW.x, LOW.z))
	await _bring(inn("pantry", -3.1, .5), "bundle", "보자기 꺼내기")
	await s.to(inn("pantry", 1.05, 1.6), 1.4)
	s.turn_to(main.P.p)
	await s.say(["가볍죠? 저도 가벼운 줄 알았어요. 일곱 번째에는 조금 무겁더라고요.", "뭐가 들었는지는 알아요. 왜 못 푸는지를 몰라서요."])
	var a: int = await s.ask("지금 같이 풀어 볼까?", "매듭만 다시 묶어 두자.")
	s.quiet()
	s.turn_to(inn("pantry", 0., .8))
	main.face(main.P, inn("pantry", 0., .6))
	await s.wait(.4)
	if a == 0:
		await s.theirs("drawer")
		_thing("bundle", "bundleloose", _in("pantry", BOARD), 0., .8)
		await s.wait(1.2)
		s.turn_to(main.P.p)
		await s.say(["…아직요.", "그래도 손이 여기까지는 왔어요. 지난번에는 쳐다만 봤거든요."])
	else:
		await s.hands("drawer")
		_thing("bundle", "bundlebow", _in("pantry", BOARD), 0., .8)
		await s.wait(1.2)
		s.turn_to(main.P.p)
		await s.say(["리본이네요. 이러면 짐이 아니라 선물 같아요.", "누구한테 가는 선물인지는… 천천히 정할게요."])
	await s.say(["오늘부터 창가에 둘게요. 얘도 볕을 좀 봐야죠."])
	s._finish(r, a)

# ---- 차롱, 60: a winter without any scent
func _scent(r: int) -> void:
	await s.say(["귤껍질이요, 볕에 사흘 말렸어요. 오늘이 제일이에요.", "맡아 볼래요? 천천히요."])
	s.shut()
	await s.press("귤껍질 냄새 맡기", func(): return main.P.p.distance_to(inn("pantry", 2.75, .4)) < 1.)
	main.face(main.P, inn("pantry", 4., .4))
	await s.hands("peep")
	main.hud.bubble(main.me.who, "…좋다.")
	await s.to(inn("pantry", 1.95, -.6), 1.3)
	s.quiet()
	s.turn_to(main.P.p)
	await s.wait(.9)
	await s.say(["그 말, 저한테는 아주 큰 말이에요.", "향을 못 맡던 겨울이 있었어요. 차를 끓이는데 아무 냄새도 안 나는 거예요.", "감기인 줄 알았는데 봄이 와도 그랬어요. 그래서 가게를 접었어요. 일곱 번째 이사가 그거예요.", "여기 오는 배에서 옆자리 사람이 귤을 깠어요. …났어요. 냄새가."])
	s.quiet()
	await s.wait(1.2)
	var a: int = await s.ask("눈 감아 봐. 이번엔 내가 낼게.", "그 겨울 얘기, 더 해 줘.")
	if a == 0:
		s.quiet()
		s.call_out("감았어요.")
		await s.wait(1.2)
		main.face(main.P, inn("pantry", 4., .4))
		await s.hands("drawer")
		main.face(main.P, s.her().p)
		s.her().fig.clip = "peep"
		await s.wait(1.9)
		s.her().fig.clip = ""
		await s.say(["감잎. 그다음은 뽕잎이고요.", "그리고… 이건 찻잎이 아니네요. 볕에 말린 천 같은 거. 아, {me} 님이다."])
	else:
		await s.say(["겨울 내내 맹물을 끓였어요. 손님이 없을 때만 울었고요. 물은 모르는 척을 잘해 줘요.", "말하면 정말이 될까 봐 아무한테도 안 했는데요. …말하는 지금도, 귤 냄새가 나요."])
	await s.say(["찻잎은 향이 빠지면 끝인데요. 사람은 아니더라고요."])
	s._finish(r, a)

# ---- 차롱, 100: a name for it
func _name(r: int) -> void:
	await s.say(["물 올려 뒀어요. 저 보자기, 오늘 풀어요.", "혼자 풀 수 있는데요. 혼자 풀기 싫어서요."])
	s.shut()
	s.turn_to(inn("pantry", BAY.x, BAY.z))
	await _bring(inn("pantry", .2, -1.7), "bundleloose" if s.pick_of("charong", 45) == 0 else "bundlebow", "창가에서 보자기 가져오기")
	await s.to(inn("pantry", 1.05, 1.6), 1.4)
	s.turn_to(main.P.p)
	await s.say(["매듭은 같이요. 하나, 둘."])
	s.quiet()
	s.turn_to(inn("pantry", 0., .8))
	main.face(main.P, inn("pantry", 0., .6))
	await s.wait(.3)
	s.her().fig.clip = "drawer"
	await s.hands("drawer")
	s.her().fig.clip = ""
	_thing("bundle", "bundleopen", _in("pantry", BOARD), 0., .9)
	await s.wait(1.3)
	s.turn_to(main.P.p)
	await s.say(["첫 가게를 닫던 날 담은 찻잎이에요. 제일 좋은 건 제일 좋은 날에 쓰려고요.", "그런데 그런 날이 오면, 그다음은 떠나는 날일 것 같았어요. 그래서 못 풀었어요."])
	s.shut()
	await s.press("찻잎 섞기", func(): return main.P.p.distance_to(inn("pantry", 0., 1.75)) < 1.)
	main.face(main.P, inn("pantry", 0., .6))
	await s.hands("stir")
	s.quiet()
	s.her().fig.clip = "peep"
	await s.wait(1.9)
	s.her().fig.clip = ""
	await s.say(["…향이 그대로네요. 기다려 줬나 봐요."])
	s.quiet()
	_thing("bundle", "")
	var q := s.her()
	s._sit(q, inn("pantry", 1.12, .65), -PI / 2., "cross")
	q.fig.bed = .2 - Place.walk_y(q.p.x, q.p.y)
	main.glide(inn("pantry", -.84, .65))
	main.shop.doing("seat")
	q.fig.hold_cup(true)
	main.P.fig.hold_cup(true)
	main.tea = 2
	await s.wait(1.4)
	main.P.fig.clip = "sip"
	await s.wait(.7)
	q.fig.clip = "sip"
	await s.wait(4.) # and for a while neither of them says anything
	await s.say(["…이 차, 아직 이름이 없어요.", "이름을 붙이면 정이 들까 봐 한 번도 안 붙였거든요. {me} 님이 붙여 줄래요?"])
	var a: int = await s.ask("‘짐 푼 날’ 어때?", "‘한 잔 더’ 어때?")
	await s.say(["짐 푼 날. …네. 오늘이네요.", "그럼 저 보자기는 이제 짐 싸는 데 못 쓰겠어요. 방석이나 만들까 봐요."] if a == 0 else ["한 잔 더. …그 말이 하고 싶어서 찻집을 했나 봐요.", "그럼 못 떠나겠네요. 늘 한 잔이 남으니까요."])
	await s.say(["식어도 돼요. 내일 또 끓이니까요."])
	main.P.fig.hold_cup(false)
	main.tea = 0
	q.fig.hold_cup(false)
	main.stop()
	s._stand(q, inn("pantry", 1.05, -.75), -.6)
	s._finish(r, a)

## What stands about for everybody and looks as your own story has left it: the loupe on the board, the teapot, the bundle.
var things := {}
func _thing(name: String, k: String, at := Vector3.ZERO, a := 0., size := 1.) -> void:
	if things.has(name) and is_instance_valid(things[name]):
		things[name].queue_free()
	things.erase(name)
	if k:
		var n := Goods.make(k)
		main.add_child(n)
		n.position = at
		n.rotation.y = a
		n.scale = Vector3.ONE * size
		things[name] = n
func _things() -> void:
	_thing("loupe", "" if s.pick_of("ttukkang", 45) == 1 else "oddloupe", _on_wall(.24, .3), -.1 - PI / 2.)
	var a := s.pick_of("ttukkang", 100)
	_thing("pot", "potcracked" if a < 0 else "potgold" if a == 0 else "potgold2", _in("mend", MANTEL), .25)
	var b := s.pick_of("charong", 45)
	if s.pick_of("charong", 100) >= 0:
		_thing("bundle", "")
	elif b < 0:
		_thing("bundle", "bundle", _in("pantry", LOW), PI / 2.)
	else:
		_thing("bundle", "bundleloose" if b == 0 else "bundlebow", _in("pantry", BAY), .2, .9)

# ---- 차롱, 14: a place among the cups
func _place(r: int) -> void:
	await s.say(["왔네요. 마침 보여 드릴 게 있어요.", "우리 집 찬장은 손님마다 칸이 하나씩이에요. 잔은 스물셋, 칸은 스물넷.", "한 칸은 왜 비었게요? 저기, 꺼내 둔 잔 하나 보이죠?"])
	s.shut()
	await s.to(tea(HERS.x, HERS.y), 1.4)
	s.turn_to(tea(CUP.x, CUP.y))
	await s.press("내놓은 잔 보기", func(): return main.P.p.distance_to(tea(BY.x, BY.y)) < 1.1)
	main.face(main.P, tea(CUP.x, CUP.y))
	await s.hands("peep")
	s.turn_to(main.P.p)
	_near(_in("tea", Vector3(CUP.x, .9, CUP.y)), Vector3(-.3, .52, .66))
	await s.say(["주인이 언제 올지 몰라서 비워 뒀어요. 이제 알겠네요.", "{me} 님 칸이에요. 어떻게 놓을까요?"])
	var a: int = await s.ask("받침에 잎사귀를 놓을래.", "손잡이를 창 쪽으로 돌릴래.")
	s.quiet()
	main.face(main.P, tea(CUP.x, CUP.y))
	await s.hands("drawer")
	_lay(a)
	await s.wait(1.3) # time to see how it stands now
	await s.say(["아, 이러면 차를 따르기 전부터 향이 나겠네요."] if a == 0 else ["창 보는 걸 좋아하는군요. 그쪽 방석, 데워 둘게요."])
	eye_to = 0.
	s.quiet()
	s.turn_to(tea(CUP.x, CUP.y))
	await s.wait(.4)
	await s.theirs("drawer")
	s.turn_to(main.P.p)
	main.P.fig.hold_cup(true)
	main.tea = 2
	await s.say(["첫 잔은 제가 따를게요. 오늘 차가 입에 안 맞으면 내일은 다른 걸로 우리죠."])
	s.quiet()
	main.P.fig.clip = "sip"
	await s.wait(3.)
	await s.say(["오래 안 와도 칸은 안 없어져요.", "먼지는 제가 닦으니까요."])
	main.P.fig.hold_cup(false)
	main.tea = 0
	s._finish(r, a)
## Between the two of you, down to the cupboard, while it is settled how the cup shall stand.
func look(cam: Camera3D) -> void:
	if eye < .001:
		return
	var u := smoothstep(0., 1., eye)
	var from := close[0]
	var at := close[1]
	var mine := Transform3D(Basis.looking_at(at - from), from)
	cam.transform = cam.transform.interpolate_with(mine, u)
	cam.fov = lerpf(cam.fov, 38., u)
## Where the cup is just now: out on the cupboard by day, back in its place on the wall when she has gone in. Only yours, and only you see it.
func _lay(a: int, k := "tea") -> void:
	if cup:
		cup.queue_free()
	cup = Goods.make("guestcup_leaf" if a == 0 else "guestcup")
	main.add_child(cup)
	cup.scale = Vector3.ONE * 1.3
	var at := Vector3(GAP.x, GAP.y, GAP.z) if k == "pantry" else Vector3(CUP.x, .905, CUP.y)
	var o := Shop.base(k)
	cup.position = Vector3(o.x + at.x, at.y, o.y + at.z)
	cup.rotation.y = {"tea0": -1.04, "tea1": 2.57, "tea-1": -1.04, "pantry0": -.4, "pantry1": 1.2}.get("%s%d" % [k, a], 0.)
func _cups() -> void:
	var a := s.pick_of("charong", 14)
	var k := "tea" if main.sky.time == "day" or a < 0 else "pantry"
	var key := "" if a < 0 and s.ready("charong") != 14 else "%s %s %d" % [main.me.who, k, a]
	if key == cup_key:
		return
	cup_key = key
	if key:
		_lay(a, k)
	elif cup:
		cup.queue_free()
		cup = null
## What there is to say of the wall of cups, once one of them is yours.
func tells(k: String, l: Array) -> Array:
	if k.begins_with("wa_"):
		return s.seeds.tells(k, l)
	var a := s.pick_of("charong", 14)
	match k:
		"m_pot":
			if s.pick_of("ttukkang", 100) >= 0:
				return ["금이 놋쇠로 메워져 있어요. " + ("끝에 작은 별이 하나 있어요." if s.pick_of("ttukkang", 100) == 0 else "두 줄이 가운데서 만나요."), "꼬리표에 ‘같이 함’이라고 적혀 있어요.", "안이 따뜻해요. 오늘도 물을 끓였나 봐요."]
			return l if s.pick_of("ttukkang", 60) < 0 else ["옆집 사람의 찻주전자예요. 옆구리에 가느다란 금이 하나 있어요."] + l.slice(1, 2)
		"p_bundle":
			if s.pick_of("charong", 100) >= 0:
				return ["보자기가 있던 자리가 비었어요. 볕이 끝까지 들어와요.", "바닥에 둥근 자국이 있어요. 오래 앉아 있던 자리예요."]
			return l if s.pick_of("charong", 45) < 0 else ["맨 아래 칸이 비었어요. 보자기는 창가에서 볕을 쬐고 있어요."]
	if a < 0 or not k in ["p_cups", "p_gap"]:
		return l
	if k == "p_cups":
		return [l[0], "세어 보니 스물넷이에요. 칸도 스물넷이고요."] + l.slice(2)
	return ["빈 칸이 아니에요. 내 잔이 들어 있어요. " + ("받침에 잎사귀가 하나 있어요." if a == 0 else "손잡이가 창 쪽을 보고 있어요."), "먼지가 하나도 없어요. 매일 닦나 봐요."] if main.sky.time != "day" else ["깔개만 있어요. 내 잔은 낮이라 찻집에 나가 있어요."]

# ---- what stays, for the one who was there
func marks() -> void:
	cup_key = "?"
	match s.pick_of("ttukkang", 14):
		0:
			s._leave("smallhammer", ANVIL + Vector2(.02, .22), .37, .6)
		1:
			s._leave("barrelpad", BARREL, .47, .3)
	match s.pick_of("ttukkang", 30):
		0:
			s._leave("oilcan", DOOR + Vector2(.95, .02), 0., .5, 1.2)
		1:
			s._leave("leavebe", DOOR + Vector2(.98, -.02), 0., -.12, 1.25)
	if s.pick_of("charong", 30) >= 0:
		_tin(s.pick_of("charong", 30))
	_things()
	_odd(s.pick_of("ttukkang", 45))
	match s.pick_of("charong", 60):
		0:
			s._leave("peelstring", inn("pantry", 0., -3.6), 0.).position = _in("pantry", Vector3(0., 2.42, -3.62))
		1:
			s._leave("peeldish", inn("pantry", 0., 0.)).position = _in("pantry", Vector3(.42, .4, .72))
	if s.pick_of("charong", 100) >= 0:
		s._leave("jarunpacked" if s.pick_of("charong", 100) == 0 else "jaronemore", inn("pantry", 0., 0.)).position = _in("pantry", Vector3(-.42, .4, .78))
	thread = null

# ---- in the main loop
## Nobody speaks of a visit there never was.
func after_line(w: String, k: int, pick: int, line: String) -> String:
	if w == "ttukkang" and k == 30 and pick == 0 and not main.ledger.lives(w): # and nobody lives behind it yet
		return "뒷문이 너무 조용해. 빈방인 게 이제야 티가 나."
	return "문이 너무 조용해. 이제 네가 오면… 두드려. 한 번만." if w == "ttukkang" and k == 30 and pick == 0 and not s.rec(w).has("came") else line
func offer() -> Array:
	return ["story", "깡, 깡깡"] if due < 0. and ring.is_empty() and _mine() and s.pick_of("ttukkang", 14) == 0 and int(main.bond.of("ttukkang").said.get("anvil_reply", -1)) != Purse.day() and main.P.p.distance_to(STAND) < .7 else []
func pressed() -> bool:
	if offer().is_empty():
		return false
	main.stop()
	main.face(main.P, ANVIL)
	hailed[main.me.who] = Purse.day()
	_down(body("ttukkang").fig)
	due = beat + _strokes(main.P.fig, HEARD) + .3
	return true
func _mine() -> bool: # outside with her, and nothing else going on
	return main.sky.time != "night" and not main.shop.inside() and not main.talking and not s.running() and not main.title.visible and body("ttukkang").p.distance_to(ANVIL) < 1.5
## The end of blue thread on your doorstep, from the morning on which it can be asked about until it has been.
var thread: Node3D
var noted := false
func _dropped() -> void:
	var want: bool = s.ready("ttukkang") == 30
	if thread != null and is_instance_valid(thread) and not noted and not main.shop.inside() and main.started and not main.title.visible and main.P.p.distance_to(Vector2(thread.position.x, thread.position.z)) < 1.6:
		noted = true
		s.rec("ttukkang").thread = true
		main.keep()
		main.toast("문 앞에 파란 실과 구리 못이 떨어져 있어요")
	if want == (thread != null and is_instance_valid(thread)):
		return
	if want:
		for d in main.shop.doors:
			if d.id == main.homes.my_home():
				thread = s._leave("bluethread", d.out + Vector2(sin(d.a), cos(d.a)) * .6, .0, 1., 1.9)
				noted = false
	else:
		s.kept.erase(thread)
		thread.queue_free()
		thread = null
var room := ""
func step(dt: float) -> void:
	beat += dt
	if main.shop.id != room: # the one door on the island that says who is coming
		if main.shop.id == "mend" and s.pick_of("ttukkang", 30) == 0 and not s.rec("ttukkang").has("came"): # through the door you oiled
			s.rec("ttukkang").came = true
			main.keep()
		if "mend" in [room, main.shop.id] and s.pick_of("ttukkang", 30) == 1:
			s.voice("끼이익", main.P.fig.root.position + Vector3(0, 1.7, 0))
		room = main.shop.id
	eye = move_toward(eye, eye_to, dt / .8)
	while ring and beat >= ring[0][0]:
		var q: Array = ring.pop_front()
		if q[2] == null:
			_down(q[1])
		else:
			_hit(q[1], q[2])
	if s.running():
		if s.step_ == 0: # an outing at somebody's home, not a chapter
			return
		var k := room_for(s.who, s.step_) if ROOM.has(s.who) else ""
		if ROOM.has(s.who) and main.shop.going.is_empty() and (main.shop.id != k if k else main.shop.inside() or main.P.p.distance_to(ANVIL) > 40.):
			s.leave_off() # you have gone; it can be begun again any day
		return
	_cups()
	_dropped()
	if not _mine():
		if ring or due >= 0.:
			stop()
		return
	var q := body("ttukkang")
	var d: float = main.P.p.distance_to(q.p)
	if due >= 0.:
		if beat >= due:
			due = -1.
			_strokes(q.fig, HEARD)
			var days: int = Purse.day() - int(s.rec("ttukkang").day)
			main.bond.of("ttukkang").said["anvil_reply"] = Purse.day()
			main.keep()
			main.toast("“깡, 깡깡.” " + MEANS[0 if days < 2 else 1 + days % 4])
		return
	if ring or hailed.get(main.me.who, -1) == Purse.day() or q.act != "idle" or main.haul.busy() or main.ride.busy():
		return
	var a := s.pick_of("ttukkang", 14)
	if s.ready("ttukkang") == 14 and d < 7.5: # that is meant for you
		hailed[main.me.who] = Purse.day()
		_strokes(q.fig, HEARD, .3)
	elif a == 1 and d < 4.2: # the handle goes up, and you know what it means
		hailed[main.me.who] = Purse.day()
		q.fig.take("hammer")
		q.fig.clip = "nod"
		if main.P.act == "idle":
			main.P.fig.clip = "nod"
			ring.append([beat + 1.1, main.P.fig, null])
		ring.append([beat + 1.2, q.fig, null])
	elif a == 0 and d < 6.: # one, and then she waits for yours
		hailed[main.me.who] = Purse.day()
		ring = [[beat + .2, q.fig, "깡."], [beat + 1.2, q.fig, null]]
