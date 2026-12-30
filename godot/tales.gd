class_name Tales extends RefCounted
## The chapters of those who are not 몽글 (story.gd has hers, and the small steps all of them are written in). So far the first of 뚜깡's and of 차롱's.
## Everybody plays them with their own answer and is met with their own answer afterwards: what one friend did is never said, shown or closed to another.
const ANVIL := Vector2(37.24, -38.98)
const STAND := Vector2(37.98, -38.86) # across the anvil from 뚜깡
const BARREL := Vector2(35.5, -38.2) # "the best place to watch from"
const CUP := Vector2(4.53, -1.24) # on the cupboard of the tea house, a little apart from the others
const BY := Vector2(3.5, -1.3) # where you stand to look at it, and she beside you
const HERS := Vector2(3.85, .12)
const GAP := Vector3(2.3, 1.62, -2.15) # and the place on the wall of her own room that was left free
const TITLES := {ttukkang = {14: "깡, 깡깡"}, charong = {14: "손님 칸"}}
const NOTES := {ttukkang = {14: "해 있을 때 대장간 앞으로 와. 말은 안 해도 돼. 나도 안 할 거야."}, charong = {14: "낮에 찻집으로 한번 와요. 급한 건 아니고요. 물은 늘 올려 두니까요."}}
const COLD := {ttukkang = {14: "방금 그거, 나한테 친 거야?"}, charong = {14: "저 잔은 누구 거야?"}}
const AFTER := {ttukkang = {14: ["기다린 거 아니야. 망치가 마침 들려 있었어. …네가 먼저 치는 거잖아.", "손잡이 드는 거 봤어? 그게 내 까딱이야."]},
	charong = {14: ["오늘은 잎이 작은 걸로 골랐어요. 잔이 기울면 안 되니까.", "창가 쪽 방석, 데워 뒀어요. 어떻게 데웠냐고는 묻지 말고요."]}}
## What her strokes mean, one or another as the days go by. The first she has told you herself.
const MEANS := ["‘왔냐’는 말이에요", "‘밥 먹었냐’는 말이에요", "‘손 안 시리냐’는 말이에요", "‘심심했는데 잘 왔다’는 말이에요", "이건 못 알아들었어요. 아마 좋은 말이에요"]
var s: Story
var main: Node3D
var beat := 0. # seconds, for the time between two strokes
var ring: Array = [] # strokes yet to come: [when, whose figure, what is heard], or [when, figure, null]: the hammer is put down
var hailed := {} # friend -> the day they were greeted on
var answered := {}
var due := -1. # when 뚜깡 answers
var cup: Node3D
var eye := 0. # how close the picture has come to the cup
var eye_to := 0.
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
	return main.sky.time != "night" and not main.shop.inside() if w == "ttukkang" else main.shop.id == "tea"
func begin(w: String, _step: int, r: int) -> void:
	if w == "ttukkang":
		_clang(r)
	else:
		_place(r)
## Home again when it is over: on their feet when it is a step away, else simply where the hour has them.
func home(w: String) -> Array:
	var k: String = Nests.where(main, w)
	return [Nests.spot(main, w, k), k]
func stop() -> void:
	eye_to = 0.
	ring = []
	due = -1.
	main.P.fig.give_prop(null)
	for f in [body("ttukkang").fig, main.P.fig]:
		if f.clip in ["clang", "nod"]:
			_down(f)
	cup_key = "?"

# ---- strokes
func _down(f: Figure) -> void:
	f.clip = ""
	f.take("")
func _strokes(f: Figure, words: Array, from := .1) -> float: # one, and after a breath two together
	for i in 3:
		ring.append([beat + from + [0., .95, 1.32][i], f, words[i]])
	ring.append([beat + from + 2.0, f, null])
	return from + 2.1
func _hit(f: Figure, heard: String) -> void:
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
const HEARD := ["깡.", "깡—", "깡깡."]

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
		main.toast("방금 들은 박자로 쳐 봐요")
		for go in 2:
			var at: Array = []
			for i in 3:
				await s.press(["깡", "깡", "깡"][i], func(): return main.P.p.distance_to(STAND) < 1.3)
				main.face(main.P, ANVIL)
				_hit(main.P.fig, HEARD[0])
				at.append(beat)
			right = at[1] - at[0] > (at[2] - at[1]) * 1.25 and at[2] - at[0] < 5.
			await s.wait(.7)
			_down(main.P.fig)
			if right or go == 1:
				break
			await s.say(["급하네. 그건 ‘불났다’야.", "하나 치고, 숨 쉬고, 둘."])
			s.quiet()
			s.turn_to(ANVIL)
			await s.wait(_strokes(f, HEARD, .4) + .2)
			s.turn_to(main.P.p)
			s.shut()
			main.P.fig.take("hammer")
		if right:
			await s.say(["맞아. 그게 ‘왔냐’야.", "내일은 네가 먼저 해."])
		else:
			await s.say(["됐어. 박자가 뛰어왔네. 그래도 ‘왔냐’야.", "그렇게 치는 사람 너밖에 없어. 바로 알겠다."])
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

# ---- 차롱, 14: a place among the cups
func _place(r: int) -> void:
	await s.say(["왔네요. 마침 보여 드릴 게 있어요.", "우리 집 찬장은 손님마다 칸이 하나씩이에요. 잔은 스물셋, 칸은 스물넷.", "하나는 왜 비었게요?"])
	s.shut()
	await s.to(tea(HERS.x, HERS.y), 1.4)
	s.turn_to(tea(CUP.x, CUP.y))
	await s.press("내놓은 잔 보기", func(): return main.P.p.distance_to(tea(BY.x, BY.y)) < 1.1)
	main.face(main.P, tea(CUP.x, CUP.y))
	await s.hands("peep")
	s.turn_to(main.P.p)
	eye_to = 1.
	await s.say(["주인이 언제 올지 몰라서 비워 뒀어요. 이제 알겠네요.", "{me} 님 칸이에요. 어떻게 놓을까요?"])
	var a: int = await s.ask("받침에 잎사귀를 놓을래.", "손잡이를 창 쪽으로 돌릴래.")
	s.quiet()
	main.face(main.P, tea(CUP.x, CUP.y))
	await s.hands("drawer")
	_lay(a)
	await s.wait(.6)
	await s.say(["아, 이러면 차를 따르기 전부터 향이 나겠네요."] if a == 0 else ["창 보는 걸 좋아하는군요. 그쪽 방석, 데워 둘게요."])
	eye_to = 0.
	s.quiet()
	s.turn_to(tea(CUP.x, CUP.y))
	await s.theirs("drawer")
	s.turn_to(main.P.p)
	main.P.fig.hold_cup(true)
	main.tea = 2
	await s.say(["첫 잔은 제가 따를게요. 오늘 게 입에 안 맞으면 내일 거가 있어요."])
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
	var c := tea(CUP.x, CUP.y)
	var from := Vector3(c.x - .3, 1.42, c.y + .66)
	var mine := Transform3D(Basis.looking_at(Vector3(c.x - .1, .95, c.y - .05) - from), from)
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
	var a := s.pick_of("charong", 14)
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

# ---- in the main loop
func offer() -> Array:
	return ["story", "깡, 깡깡"] if due < 0. and ring.is_empty() and _mine() and s.pick_of("ttukkang", 14) == 0 and answered.get(main.me.who, -1) != Purse.day() and main.P.p.distance_to(STAND) < .7 else []
func pressed() -> bool:
	if offer().is_empty():
		return false
	main.stop()
	main.face(main.P, ANVIL)
	answered[main.me.who] = Purse.day()
	hailed[main.me.who] = Purse.day()
	_down(body("ttukkang").fig)
	due = beat + _strokes(main.P.fig, HEARD) + .3
	return true
func _mine() -> bool: # outside with her, and nothing else going on
	return main.sky.time != "night" and not main.shop.inside() and not main.talking and not s.running() and not main.title.visible and body("ttukkang").p.distance_to(ANVIL) < 1.5
func step(dt: float) -> void:
	beat += dt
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
		if s.who == "charong" and main.shop.going.is_empty() and main.shop.id != "tea" or s.who == "ttukkang" and (main.shop.inside() or main.P.p.distance_to(ANVIL) > 40.):
			s.stop() # you have gone; it can be begun again any day
		return
	_cups()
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
