class_name Crumb extends RefCounted
## 프리렌's five chapters: the taste of a bread she has lived too long to remember (design paper 18; the second parcel's 34). All by day on the long seat in the window of the
## bakery, side by side, with a small stand drawn up before the two of you. What you liked at fourteen is what she cuts for you at a hundred.
## The bread is the scene's own: nothing of it is out of a bag, off the shelf, or today's free bite. Everybody has their own answers, and only they see what is left of them.
const WHO := ["frieren"]
const TITLES := {frieren = {14: "그저께 빵", 30: "상자 구경", 45: "십 년쯤 전", 60: "이름 적기", 100: "오늘 구운 빵"}}
const ROOM := {frieren = {14: "bakery", 30: "bakery", 45: "bakery", 60: "bakery", 100: "bakery"}}
const NOTES := {frieren = {14: "빵이 조금 단단해. 좀 많이. 낮에 빵집 창가로 와.", 30: "상자가 하나 더 생겼어. 아직 안 열었어. 혼자 열면 금방 끝나서. 낮에 빵집에 있어.",
	45: "십 년쯤 전 얘기, 들어 볼래? 낮에 빵집 창가에 있어. 아마 깨어 있을 거야.", 60: "글씨가 잘 안 말라. 좀 잡아 줘. 낮에 빵집으로 와.", 100: "오늘 거야. 오늘은 확실해. 낮에 와. 식기 전이면 좋고, 식어도 돼."}}
const COLD := {frieren = {14: "그 빵, 언제 구운 거야?", 30: "그 상자는 뭐야?", 45: "밀가루는 왜 펴 놨어?", 60: "포대에 뭐 적는 거야?", 100: "오늘은 갓 구운 냄새가 나네?"}}
const AFTER := {frieren = {14: ["끝 조각은 따로 뒀어. 얇게 자르니까 소리가 더 잘 나.", "가운데부터 잘라 봤어. 처음이야. 빵이 조금 놀란 것 같았어."],
	30: ["상자, 닫아 뒀어. 향 날아갈까 봐. 계피는 생각보다 멀리 가거든.", "그 상자, 오늘도 한 번 열어 봤어. 비었더라. …응. 재밌었어."],
	45: ["손을 그렸더니 소매도 생각났어. 걷어 올린 데에 가루가 묻어 있었어.", "하나 더 구웠어. 맛은 또 달라. 틀린 맛도 적어 두니까 꽤 많네."],
	60: ["벽에 걸었어. 졸다가 눈 뜨면 네 이름부터 읽혀. 크기 때문만은 아니고.", "내 이름, 네 글씨라서 조금 낯설어. 낯설어서 자꾸 봐."],
	100: ["또 그 맛으로 구웠어. 이번엔 수첩 안 보고.", "수첩을 펴면 날짜가 먼저 보여. 그다음에 맛이 떠올라. 순서가 그래."]}}
const SEAT := 4 # of the bakery's seats: yours. Hers is 3
const STAND := Vector3(3.72, .3, -3.2) # before the two of you
const TOP := .5225 # how high its board is above its feet
const EYE := [Vector3(4.05, 2.15, -.5), Vector3(3.72, 1.3, -3.75)] # from over the small table, at the two of you
const DOWN := [Vector3(3.75, 1.95, -2.2), Vector3(3.72, .84, -3.24)] # and down at what lies there
const BOX := Vector3(2.28, .3, -3.3) # when it is over: by the end of the seat,
const TOWARD := PI / 2. + .25 # its clasp to the one who undoes it
const BOARD := Vector3(1.985, 1.72, -4.0) # on the narrow wall beside it,
const CLOTH := Vector3(5.415, 2.15, -1.55) # on the wall over there,
const BOOK := Vector3(5.1, 1.13, -3.2) # and on the tower of books
const NAMES := ["힘멜", "차롱", "가붕", "그웬", "몽글", "샹크스", "나세라", "럭스"]
var s: Story
var main: Node3D
var stand: Node3D
var on: Node3D # what stands or lies on it
var kept: Array[Node3D] = []

func _init(story: Story) -> void:
	s = story
	main = s.main
func begin(step_: int, r: int) -> void:
	s.her().erase("tea") # her cup stands by
	s.her().erase("busy")
	s.her().fig.hold_cup(false)
	s.her().fig.clip = ""
	main.shop.settle(s.her(), s.tales.home("frieren")[0], "bakery")
	match step_:
		14: _old(r)
		30: _box(r)
		45: _flour(r)
		60: _names(r)
		100: _today(r)
func stop() -> void:
	_clear()
	marks()
func _clear() -> void:
	on = null
	if stand:
		Place.drop_solid("breadstand")
		stand.queue_free()
		stand = null
	if main.P.fig.clip in ["drawer", "door", "bite", "peep", "put_card"]:
		main.P.fig.clip = ""
func _end(r: int, a: int) -> void: # the stand goes back; what was on it has its own place from now on
	s.quiet()
	s.tales.eye_to = 0.
	_clear()
	s._finish(r, a)
## What is left of it, for you alone. Of a page that says no answer, nothing is made up.
func marks() -> void:
	for n in kept:
		if is_instance_valid(n):
			n.queue_free()
	kept = []
	var a := s.pick_of("frieren", 14)
	if a >= 0:
		var z := s.pick_of("frieren", 100)
		var n := _keep("taste" + ["crust", "soft"][a] + (["half", "date"][z] if z >= 0 else ""), BOOK, -1.1)
		if z == 1:
			var d := Kst.date(int(s.rec("frieren").day))
			_write(n, "%d/%d" % [d.month, d.day], Vector3(.074, .0262, -.02), 40, "#a8574f", .0006, -PI / 2.)
	a = s.pick_of("frieren", 30)
	if a >= 0:
		_keep(["oldboxcinn", "oldboxtied"][a], BOX, .9)
	a = s.pick_of("frieren", 45)
	if a >= 0:
		_keep(["flourhand", "flourround"][a], BOARD, 0.).basis = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	a = s.pick_of("frieren", 60)
	if a >= 0:
		var n := _keep("namecloth", CLOTH, -PI / 2.)
		_others(n, false)
		_mine(n, false)
		_more(n, a, false)
func _keep(k: String, p: Vector3, a: float) -> Node3D:
	var n := Goods.make(k)
	main.add_child(n)
	n.position = s.tales._in("bakery", p)
	n.rotation.y = a
	kept.append(n)
	return n

# ---- side by side
func seat() -> Array:
	return main.shop.floors.bakery.seats[SEAT]
func seated() -> bool:
	return main.P.act == "sit" and main.P.p.distance_to(Shop.base("bakery") + Vector2(seat()[0], seat()[1])) < .2
func _sit() -> void:
	var q := seat()
	main.stop()
	main.P.goal = null
	main.P.act = "sit"
	main.P.fig.pose = "chair"
	main.P.fig.seat = q[3]
	main.P.want = q[2]
	main.glide(Shop.base("bakery") + Vector2(q[0], q[1]))
## To be pressed on the seat. Whoever has got up meanwhile sits down again first.
func _press(label: String) -> void:
	s.shut()
	while true:
		var was := [false]
		await s.press(label, func():
			was[0] = seated()
			s.prompt = label if was[0] else "옆에 앉기"
			return was[0] or main.P.p.distance_to(Shop.base("bakery") + Vector2(seat()[0], seat()[1])) < 2.1)
		if seated() and was[0]:
			return
		_sit()
		await s.wait(.5)
func _side(k: String) -> void: # down beside her, and the stand is drawn up
	s.shut()
	while not seated():
		await s.press("옆에 앉기", func(): return main.P.p.distance_to(Shop.base("bakery") + Vector2(seat()[0], seat()[1])) < 2.4)
		_sit()
		await s.wait(.6)
	s.quiet()
	stand = Goods.make("breadstand")
	main.add_child(stand)
	var p := s.tales._in("bakery", STAND)
	stand.position = p + Vector3(-.95, 0, .1)
	stand.create_tween().tween_property(stand, "position", p, .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	Place.put_solid("breadstand", [p.x, p.z, .42, .22, 0.])
	_lay(k)
	s.her().fig.clip = "door"
	_see(EYE)
	await s.wait(.75)
	s.her().fig.clip = ""
func _see(v: Array) -> void:
	s.tales.close = [s.tales._in("bakery", v[0]), s.tales._in("bakery", v[1])]
	s.tales.eye_to = 1.
func _lay(k: String, a := 0.) -> Node3D:
	if on:
		on.queue_free()
	on = Goods.make(k)
	stand.add_child(on)
	on.position = Vector3(0, TOP, 0)
	on.rotation.y = a
	return on
func _do(clip: String, t := -1.) -> void: # with your own hands, where you sit
	s.quiet()
	main.P.fig.clip = clip
	await s.wait(t if t > 0. else Figure.clips()[clip].t)
	if main.P.fig.clip == clip:
		main.P.fig.clip = ""
func _eat(mine_: String, hers: String, t := 3.1) -> void:
	s.quiet()
	for q in [[main.P.fig, mine_], [s.her().fig, hers]]:
		q[0].give_prop(Goods.make(q[1]))
		q[0].clip = "bite"
	await s.wait(t)
	for q in [main.P.fig, s.her().fig]:
		q.give_prop(null)
		if q.clip == "bite":
			q.clip = ""

# ---- 14
func _old(r: int) -> void:
	await s.say(["왔네. 빵 있어. 딱딱한 거.", "그저께 구운 거야. 버리기엔 멀쩡하고, 팔기엔… 소리가 나."])
	await _side("oldbread")
	await s.say(["두드려 봐도 돼. 나는 아까 두드렸어. 대답은 안 하더라."])
	await _press("빵 끝 부러뜨리기")
	_see(DOWN)
	await _do("drawer", .7)
	_lay("oldbreadsnap")
	s.voice("딱!", s.tales._in("bakery", STAND + Vector3(0, .95, 0)))
	await s.wait(1.5)
	_see(EYE)
	await _eat("crustbit", "softbit")
	await s.say(["…어. 왜 맛있지?", "그저께의 내가 잘했나 봐."])
	var a: int = await s.ask("바삭한 끝이 좋아.", "안쪽은 보드라워.")
	if a == 0:
		await s.say(["응. 여기는 소리까지 맛있네.", "다음엔 더 얇게 잘라 볼게."])
	else:
		await s.say(["정말이네. 껍데기가 지키고 있었나 봐.", "가운데가 남았어. 먹어."])
	s.quiet()
	_lay(["tastecrust", "tastesoft"][a], .1).scale = Vector3.ONE * 1.5
	_see(DOWN)
	s.her().fig.clip = "put_card"
	await s.wait(1.9)
	s.her().fig.clip = ""
	_see(EYE)
	await s.say(["적어 뒀어. 안 적으면 한 이십 년 뒤에 또 물어볼 거야."])
	_end(r, a)

# ---- 30
func _box(r: int) -> void:
	await s.say(["상자야. 가게 뒤에 있었어. 누가 뒀는지는 몰라. 나일 수도 있고.", "비었을 거야. 근데 열기 전엔 모르잖아."])
	await _side("oldbox")
	on.rotation.y = TOWARD
	await s.say(["걸쇠는 네가 풀어. 나는 기다리는 쪽을 할게. 그게 제일 재밌거든."])
	await _press("걸쇠 풀기")
	_see(DOWN)
	await _do("drawer", 1.)
	s.voice("달칵", s.tales._in("bakery", STAND + Vector3(0, 1., 0)))
	await s.wait(1.)
	_see(EYE)
	await s.say(["…지금이 제일 좋아."])
	await _press("뚜껑 들어 보기")
	_see(DOWN)
	await _do("door")
	_lay("oldboxopen", TOWARD)
	await s.wait(1.9)
	_see(EYE)
	await s.say(["비었네.", "그래도 아까까지는 안 비어 있었어. 내 생각에는."])
	var a: int = await s.ask("냄새는 남았어.", "다시 닫자.")
	s.quiet()
	if a == 0:
		s.her().fig.clip = "peep"
		await s.wait(2.2)
		s.her().fig.clip = ""
		_lay("oldboxcinn", TOWARD)
		await s.say(["아, 계피. 이건 당첨이네.", "쉰 개쯤 열어서 처음이야. 아니, 백 개인가."])
	else:
		await _do("door")
		_lay("oldboxtied", TOWARD)
		await s.wait(.8)
		await s.say(["그럼 한 번 더 기대할 수 있겠네.", "너, 상자 여는 법을 아는구나."])
	await s.say(["의자 옆에 둘게. 발에 걸리면 미안해. 나도 자주 걸려."])
	_end(r, a)

# ---- 45
func _flour(r: int) -> void:
	await s.say(["찾는 빵이 있어. 십 년쯤 전에 누가 구워 줬어. …아니, 더 됐나.", "구워 준 손은 기억나는데. 무슨 맛이었더라."])
	await _side("flourboard")
	await s.say(["가루 위에 그려 보면 머리보다 손이 먼저 알 때가 있어.", "근데 뭐부터 그리면 될까."])
	var a: int = await s.ask("손부터 그려 보자.", "빵부터 그려서, 같이 구워 보자.")
	await _press(["가루 위에 손 그리기", "가루 위에 빵 그리기"][a])
	_see(DOWN)
	await _do("put_card")
	_lay(["flourhand", "flourround"][a])
	await s.wait(1.8)
	_see(EYE)
	if a == 0:
		await s.say(["응. 마디에 가루가 꼈었어. 여기랑, 여기.", "느린 손이었어. 빵보다 손이 먼저 따뜻했고."])
	else:
		await s.say(["둥글었어. 가운데가 조금 꺼졌고. 그래, 이렇게.", "구워 보자. 실패해도 먹을 수는 있겠지."])
	await s.say(["맛은 아직 안 떠올라. 괜찮아.", "안 떠오르는 동안은 계속 구울 수 있으니까."])
	_end(r, a)

# ---- 60
func _names(r: int) -> void:
	await s.say(["밀가루 포대를 빨았어. 사람 이름 써 두려고.", "늦게 기억날 때가 있어서. 이름은 먼저 적어 두는 게 좋아."])
	await _side("nameflat")
	_others(on, true)
	await s.say(["천이 자꾸 도망가. 그쪽 끝 좀 잡아 줘."])
	await _press("천 끝 붙잡기")
	_see(DOWN)
	s.quiet()
	main.P.fig.clip = "put_card"
	s.her().fig.clip = "put_card"
	await s.wait(.5)
	main.P.fig.clip = ""
	var l := _mine(on, true)
	var whole: String = l.text
	for i in whole.length():
		l.text = whole.left(i + 1)
		s.her().fig.clip = "put_card"
		await s.wait(.75)
	s.her().fig.clip = ""
	await s.wait(1.)
	_see(EYE)
	await s.say(["됐다. 안 번졌어."])
	var a: int = await s.ask("내 이름이 제일 커!", "네 이름도 쓰자.")
	if a == 0:
		await s.say(["작게 썼다가 한 번 더 썼어. 그랬더니 그렇게 됐어.", "멀리서도 읽혀. 좋지? 줄도 하나 그을게."])
		_see(DOWN)
		s.quiet()
		s.her().fig.clip = "put_card"
		await s.wait(.7)
		_more(on, 0, true)
		await s.wait(1.4)
		s.her().fig.clip = ""
	else:
		await s.say(["내 이름? 나는 안 잊는데.", "…아. 네가 기억해 주는 거구나. 그럼 네가 써 줘. 네 옆에."])
		await _press("옆에 이름 쓰기")
		_see(DOWN)
		await _do("put_card")
		_more(on, 1, true)
		await s.wait(1.6)
	_see(EYE)
	await s.say(["마르면 벽에 걸게. 졸다가 눈 뜨면 보이는 데로."])
	_end(r, a)
func _others(n: Node3D, flat: bool) -> void:
	for i in NAMES.size():
		_ink(n, NAMES[i], Vector2(-.42 + (i % 4) * .28, .255 if i < 4 else -.215) + Vector2(.02 * sin(i * 2.4), .012 * cos(i * 1.7)), 40, "#8a7664", flat, .05 * sin(i * 3.1))
func _mine(n: Node3D, flat: bool) -> Label3D:
	var two: bool = not flat and s.pick_of("frieren", 60) == 1
	return _ink(n, main.NAMES[main.me.who], Vector2(-.2 if two else 0., .03), 132, "#4b3c33", flat, -.02)
func _more(n: Node3D, a: int, flat: bool) -> void:
	if a == 1:
		if flat: # a little to the side, and there is room
			for l in n.get_children():
				if l is Label3D and l.font_size > 100:
					l.position.x = -.2
		_ink(n, "프리렌", Vector2(.27, .02), 88, "#5f7d8f", flat, .04)
		return
	var b := MeshInstance3D.new()
	b.mesh = BoxMesh.new()
	b.mesh.size = Vector3(.44, .016, .002)
	var c := StandardMaterial3D.new()
	c.albedo_color = Color("#a8574f")
	c.roughness = 1.
	b.material_override = c
	b.position = _on(Vector2(0., -.09), flat)
	b.rotation = Vector3(-PI / 2. if flat else 0., 0., 0.)
	n.add_child(b)
func _on(p: Vector2, flat: bool) -> Vector3:
	return Vector3(p.x, .0125, -p.y) if flat else Vector3(p.x, p.y, .0165)
func _ink(n: Node3D, t: String, p: Vector2, size: int, c: String, flat: bool, tilt: float) -> Label3D:
	var l := _write(n, t, _on(p, flat), size, c, .0011, -PI / 2. if flat else 0.)
	l.rotate_object_local(Vector3.BACK, tilt)
	return l
func _write(n: Node3D, t: String, p: Vector3, size: int, c: String, px: float, lie: float) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = main.hud.sign_font
	l.font_size = size
	l.pixel_size = px
	l.modulate = Color(c)
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.position = p
	l.rotation.x = lie
	n.add_child(l)
	return l

# ---- 100
func _today(r: int) -> void:
	var liked := s.pick_of("frieren", 14)
	await s.say(["오늘 거야. 새벽에 구웠어. 확실해. 내가 깨어 있었으니까.", "찾던 맛은 안 나. 백 번쯤 구웠는데."])
	await _side("todaybread")
	await s.say(["근데 네가 좋아하는 맛은 알아."] if liked >= 0 else ["근데 네가 좋아하는 맛은, 이제부터 알려고."])
	_see(DOWN)
	s.quiet()
	s.her().fig.clip = "drawer"
	await s.wait(1.1)
	s.her().fig.clip = ""
	_lay("todaycrust" if liked == 0 else "todaysoft")
	await s.wait(1.5)
	_see(EYE)
	await s.say([["끝부터 잘랐어. 얇게. 여기가 네 자리잖아."], ["가운데부터 잘랐어. 두껍게. 여기가 네 자리잖아."], ["둘 다 잘라 왔어. 오늘은 어느 쪽이 좋아?"]][liked])
	await _press("한 입 먹기")
	await _eat("crustbit" if liked == 0 else "softbit", "crustbit" if liked == 0 else "softbit")
	await s.say(["…응. 이거야.", "찾던 빵은 계속 못 찾아도 될 것 같아."])
	var a: int = await s.ask("한 번 더 먹자.", "오늘 날짜를 쓸까?")
	if a == 0:
		await s.say(["응. 한쪽 더 줄게. 이럴 줄 알고 두 개 구웠어."])
		await _eat("softbit", "crustbit", 2.6)
	else:
		await s.say(["응. 나중에 오늘을 찾기 쉽게.", "몇 년인지도 쓸까. 그게 중요하거든. 나한테는."])
	await s.say(["이건 안 잊을 거야. 적어 둬서가 아니라."])
	_end(r, a)
