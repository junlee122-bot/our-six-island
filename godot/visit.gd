class_name Visit extends RefCounted
## H07, 창틀을 넘는 양: one clear day 몽글 asks whether you would watch the clouds from your window together.
## It is an outing, not one of her five chapters: neither knows anything of the other. She asks first; no is an answer; nothing is won or lost by it.
## The record: r.visit = {next: not before this day, yes: the day you said come, done: the day you counted, n: 2 or 3, missed}
const FROM := 30
const TITLE := "창틀을 넘는 양"
const ASK := ["저기… 네 집 창가에서 양처럼 생긴 구름 같이 봐도 돼?", "두 마리가 그쪽으로 갔어."]
const AGAIN := ["그날은 구름이 먼저 갔어.", "오늘 또 두 마리 왔네. 네 집 창가에서 같이 볼래?"]
const AFTER := {2: "우리 창가에서 둘까지 셌잖아. 저 꼬리, 가다 보니까 다리가 넷이더라.", 3: "우리 창가에서 셋까지 셌잖아. 네가 맡아 준 애, 가다 보니까 다리가 넷이더라."}
## What she says of the thing she stops at, in a room where she may look round.
const SEEN := {cloudseat = "이거 우리 애들이네. 잘 지냈어?", fishbowl = "얘도 이름 있어? 없으면 불러 줘. 대답은 안 해도 돼.", bigplant = "잎이 넓네. 낮잠 지붕으로 딱이야.", fireplace = "양들이 보면 다 여기로 올걸.", shelf = "책등이 꼭 줄 선 양 같아. 한 권은 누웠네.",
	piano = "치면 양이 돌아볼까. 하품할까.", rocker = "이거 앉으면 못 일어나. 그래서 서서 봐.", sofa = "둘이 앉는 거구나. 양은 셋도 앉아.", phonograph = "이거 돌면 졸리지. 도는 건 다 그래.", chair = "튼튼하네. 뒤로 기대도 되는 애다.",
	cot = "폭신하겠다. 안 누울게. 누우면 여기 살아야 해.", bigbed = "양 네 마리는 자겠다. 셌어, 방금.", canopy = "지붕 있는 침대네. 나도 모자 있어.", futon = "바닥이랑 가까워서 좋다. 떨어질 데가 없잖아."}
const PANES := {home1 = [[.9, 1.85, 1.35, 1.3]], home2 = [[1.0, 1.85, 1.35, 1.3], [-1.5, 1.85, 1.35, 1.3]], home3 = [[-.2, 1.9, 1.9, 1.4], [-2.9, 1.85, 1.35, 1.3]]} # the windows in the back wall: where, how high, how wide, how tall (godot-forge/rooms/homes.js)
var main: Node3D
var s: Story
var stage := "" # "", door (she waits outside), in (she is your guest)
var shown := false # she has just asked
var at_home := 0. # how long you have been in
var knock_t := 0.
var pane := Vector2.ZERO # the middle of the window, on the floor
var hole := [.9, 1.85, 1.35, 1.3]
var near := 0. # the eye goes to the window
var view := false
var calm := 0.
var sheep: Array = [] # [node, where along the window]
var drift := 0.
var passed := -1 # the day they went by of themselves

func _init(story: Story) -> void:
	s = story
	main = s.main
func rec() -> Dictionary:
	var r: Dictionary = main.bond.of("mongeul")
	if not r.has("visit"):
		r.visit = {next = -1, yes = -1, done = -1, n = 0, missed = 0}
	return r.visit
func has() -> bool:
	return main.bond.all().has("mongeul") and main.bond.all().mongeul.has("visit")
static func clean(o) -> Dictionary:
	var v := {next = -1, yes = -1, done = -1, n = 0, missed = 0}
	if o is Dictionary:
		for k in v:
			if o.get(k) is float or o.get(k) is int:
				v[k] = int(o[k])
		v.missed = clampi(v.missed, 0, 1)
		if not v.n in [2, 3] or v.done < 0:
			v.n = 0
			v.done = -1
	return v
func fair() -> bool: # a sky with sheep in it
	return main.sky.time == "day" and main.sky.weather == "clear"
## Whether she has it on her mind. Her own chapters come first.
func wants() -> bool:
	if stage or s.running() or s.hung or not main.bond.met("mongeul") or int(main.bond.of("mongeul").n) < FROM or not fair():
		return false
	if s.ready("mongeul") or s.coda("mongeul"):
		return false
	return not has() or int(rec().done) < 0 and int(rec().yes) != Purse.day() and Purse.day() >= int(rec().next)
## For Bond.opening: what she starts with, or nothing.
func opening() -> Array:
	if has() and int(rec().done) >= 0 and Purse.day() > int(rec().done) and not main.bond.of("mongeul").said.has("visited"):
		return ["visited", [AFTER[int(rec().n)]]]
	if wants():
		shown = true
		return ["visit", AGAIN if has() and rec().missed else ASK]
	return []
func asks() -> Array:
	return [["그래, 우리 집으로 와", "visit_yes"], ["오늘은 어려워", "visit_no"]] if shown else []
func answer(yes: bool) -> void:
	shown = false
	if yes:
		rec().yes = Purse.day()
		rec().missed = 0
		main.show_lines(["응. 먼저 가 있어. 양들 그늘만 봐 주고 갈게."], func():
			main.end_talk()
			main.toast("몽글이 우리 집에 올 거예요. 집에서 기다려요"))
	else:
		rec().next = Purse.day() + 3
		main.show_lines(["응. 다음에 양이 이쪽으로 오면 또 물어볼게."], main.end_talk)
	main.keep()

# ---- on her way
func my_door() -> Dictionary:
	return main.shop.doors.filter(func(d): return d.id == main.homes.my_home())[0]
func home() -> bool: # you, in your own room downstairs
	return main.shop.id == main.homes.my_home() and main.shop.going.is_empty()
## She stands beside your door until you come, or until the light goes.
func _waits() -> void:
	var d := my_door()
	var way := Vector2(sin(d.a), cos(d.a))
	var p: Vector2 = d.out + Vector2(way.y, -way.x) * .95
	for i in 24:
		if Place.stand(p, .3) and p.distance_to(d.out) > .7:
			break
		p = d.out + Vector2.from_angle(d.a + i * 2.4) * (.9 + i * .05)
	s._stand(s.mongeul(), p, d.a)
	s.mongeul().secret = true
	stage = "door"
	at_home = 0.
	knock_t = 0.
func _off(day_from := -1) -> void: # she goes back to her sheep
	var q := s.mongeul()
	s._stand(q, Story.HOME, .7)
	q.erase("secret")
	stage = ""
	view = false
	_clear()
	if day_from >= 0:
		rec().yes = -1
		rec().next = day_from
		main.keep()
func stop() -> void:
	if stage:
		_off()
	shown = false
	passed = -1
	near = 0.
	view = false
	_clear()
func offer() -> Array:
	if stage != "door" or s.running() or main.homes.deco:
		return []
	if home():
		return ["story", "문 열어 주기"] if knock_t > 0. and main.P.p.distance_to(main.shop.mats[main.shop.id]) < 1.7 else []
	return ["story", "몽글 맞이하기"] if not main.shop.inside() and main.P.p.distance_to(s.mongeul().p) < 2.2 else []
func pressed() -> bool:
	if offer().is_empty():
		return false
	main.stop()
	s.who = "mongeul"
	s.step_ = 0
	s.run += 1
	stage = "in"
	if home():
		_inside(s.run)
	else:
		_outside(s.run)
	return true
func step(dt: float) -> void:
	near = move_toward(near, 1. if view else 0., dt * 1.1)
	calm = move_toward(calm, 1. if sheep else 0., dt * .8)
	if Room.pane:
		Room.pane.set_shader_parameter("calm", calm)
	_flow(dt)
	if stage == "in": # wherever you go, you are free to: then the visit is simply over
		if main.nap.step != "" or main.shop.inside() and main.shop.going.is_empty() and main.shop.id != main.homes.my_home() or inside_ and not main.shop.inside() or not inside_ and not fair():
			_break()
		return
	if sheep and not main.shop.inside():
		_clear()
	if s.running() or main.title.visible or not has():
		return
	var v := rec()
	if int(v.yes) == Purse.day() and int(v.done) < 0:
		if not fair():
			v.missed = 1
			if stage:
				main.toast("구름이 지나가서 몽글이 돌아갔어요")
			_off(Purse.day() + 1)
		elif stage == "" and not main.talking and (main.shop.inside() or main.P.p.distance_to(Story.HOME) > 24.) and not s.mongeul().get("secret", false):
			if not main.shop.inside() and main.P.p.distance_to(my_door().out) < 16.:
				return # not out of thin air
			_waits()
		elif stage == "door" and home() and not main.homes.deco and not main.talking and not main.book.visible:
			at_home += dt
			if at_home > 2.2:
				knock_t -= dt
				if knock_t <= 0.:
					knock_t = 9.
					var m: Vector2 = main.shop.mats[main.shop.id]
					s.voice("똑, 똑", Vector3(m.x, 1.35, m.y + .4))
					if at_home < 3.:
						main.toast("문 두드리는 소리가 두 번 났어요")
	elif int(v.yes) >= 0 and int(v.yes) != Purse.day() and int(v.done) < 0: # the day went by without you
		v.missed = 1
		_off(Purse.day())
	elif int(v.done) >= 0 and fair() and home() and passed != Purse.day(): # and ever since, on a clear day, they come past once
		at_home += dt
		if at_home > 3. and sheep.is_empty():
			passed = Purse.day()
			_choose()
			_gather()
			_legs(1.)
			drift = .13
	elif not main.shop.inside():
		at_home = 0.

# ---- the visit itself
var inside_ := false
var mine := Vector2.ZERO
var hers := Vector2.ZERO
func _break() -> void:
	inside_ = false
	s.stop()
	_off(Purse.day() + 2)
func _outside(r: int) -> void:
	inside_ = false
	await s.say(["왔네. 양들도 아직 저기 있어. 느려서."])
	var a: int = await s.ask("같이 들어가자.", "여기 마당에서 볼까?", "미안, 다른 날 보자.")
	if a == 0:
		s.shut()
		main.toast("몽글과 함께 집으로 들어가요")
		await s.until(func(): return home())
		_inside(r, false)
	else:
		await _not_in(r, a)
func _not_in(r: int, a: int, at_mat := false) -> void: # she stands on the mat, or outside under the whole sky
	if a == 1:
		await s.say(["아, 여기까지구나. 문틈으로도 하늘이 한 줄 보이네." if at_mat else "아, 여기까지구나. 여기서도 하늘은 다 보이네."])
		s.quiet()
		await s.wait(2.2)
		await s.say(["응. 좋다. 다음엔 창가에서도 보자."])
	else:
		await s.say(["응. 양은 또 와. 나도."])
	_bye(r, Purse.day() + 2)
func _bye(r: int, next: int) -> void:
	if r != s.run:
		return
	main.end_talk()
	inside_ = false
	s.run += 1
	s.who = ""
	s.mode = ""
	s.walk = null
	_off(next)
func _inside(r: int, knocked := true) -> void:
	inside_ = true
	var id: String = main.shop.id
	var b := Shop.base(id)
	var mat: Vector2 = main.shop.mats[id]
	if main.P.p.distance_to(mat) < .9:
		main.glide(mat + Vector2(0, -1.25) if Place.stand(mat + Vector2(0, -1.25), .25) else Place.free_near(mat + Vector2(0, -1.)))
	s._stand(s.her(), mat, PI)
	s.her().secret = true
	s.her().hi = 1.6
	main.face(main.P, mat)
	await s.wait(1.)
	if knocked:
		await s.say(["나야. 구름 보러 왔어. 들어가도 돼?"])
		var a: int = await s.ask("들어와.", "오늘은 문간에서만 볼까?", "미안, 다른 날 보자.")
		if a:
			await _not_in(r, a, true)
			return
	await s.say(["들어갈게. 발밑 볼게. …여긴 양 없지?"])
	if not _choose():
		await s.say(["창가에 발 둘 데가 없네. 괜찮아. 다음에 또 올게."])
		_bye(r, Purse.day() + 1)
		return
	s.shut()
	await s.to(hers, 1.25)
	await s.until(func(): return main.P.p.distance_to(s.her().p) < 2.6 and main.P.act != "work")
	s.turn_to(Vector2(pane.x, b.y - 9.))
	_gather()
	await s.wait(.5)
	s.her().fig.clip = "fence"
	await s.say(["한 마리 왔다.", "울타리가 없어서 어디까지 세야 할지 모르겠네."])
	s.shut()
	s.her().fig.clip = "fence"
	await s.press("손가락 울타리 잇기", func(): return main.P.p.distance_to(mine) < 1.7)
	s.quiet()
	main.glide(mine)
	main.P.want = PI
	view = true
	await s.wait(1.)
	main.P.fig.clip = "fence"
	await s.wait(.7)
	drift = .26
	await s.until(func(): return sheep[0][1] < .06)
	s.call_out("하나…")
	await s.until(func(): return sheep[1][1] < .06)
	s.call_out("둘.")
	await s.until(func(): return sheep[2][1] < .3)
	drift = 0.
	await s.say(["잠깐, 뒤에 붙은 저건 꼬리로 치자."])
	var n: int = await s.ask("응. 둘까지 셌어.", "나도 셋으로 셌는데.")
	await s.say(["그럼 딱 맞네. 네가 한 마리 더 맡아 줬구나."] if n == 1 else ["응. 둘. 꼬리는 덤이야."])
	s.quiet()
	drift = .05
	for i in 24: # and it comes apart into four legs
		_legs((i + 1) / 24.)
		await s.wait(.05)
	await s.wait(.6)
	s.call_out("…어.")
	await s.wait(2.)
	if r != s.run:
		return
	var v := rec()
	v.done = Purse.day()
	v.n = 2 + n
	passed = Purse.day()
	main.keep()
	drift = .26
	view = false
	s.her().fig.clip = ""
	main.P.fig.clip = ""
	await s.wait(1.)
	main.toast("몽글과 함께 · " + TITLE)
	s.turn_to(main.P.p)
	var look: int = await s.ask("편히 둘러봐.", "조심히 가.")
	if look == 0:
		var it := _finds()
		if it:
			s.shut()
			await s.to(it.at, 1.1)
			s.turn_to(it.p)
			await s.wait(1.2)
			s.call_out(SEEN[it.k])
			await s.wait(3.6)
			await s.until(func(): return main.P.act != "work" and not main.book.visible)
			s.turn_to(main.P.p)
		else:
			await s.say(["넓다. 구를 수 있겠어. 안 구를게."])
	await s.say(["나 먼저 갈게. 구름이 어디까지 갔나 봐 줘야지."])
	s.shut()
	await s.to(mat, 1.35)
	s.turn_to(main.P.p)
	s.her().hi = 1.7
	await s.wait(1.6)
	_bye(r, Purse.day() + 1)
## A window with room for two before it. False when furniture stands everywhere.
func _choose() -> bool:
	var b := Shop.base(main.shop.id)
	var size := int(main.homes.of(main.me.who).size)
	Place.drop_solid("mongeul")
	for w in PANES[Homes.SIZES[size]]:
		hole = w
		pane = b + Vector2(w[0], -Homes.HALF[size][1])
		for z in [.95, 1.2, 1.5, 1.85]:
			for turn in [1., -1.]:
				hers = pane + Vector2(-.62 * turn, z)
				mine = pane + Vector2(.62 * turn, z)
				if Place.stand(hers, .24) and Place.stand(mine, .24):
					return true
	hole = PANES[Homes.SIZES[size]][0]
	pane = b + Vector2(hole[0], -Homes.HALF[size][1])
	return false
func _finds() -> Dictionary: # something of yours that she has a word for, and where to stand by it
	for k in SEEN:
		for it in main.haul.all:
			if it.get("room", "") == main.shop.id and it.k == k:
				for i in 16:
					var p: Vector2 = it.p + Vector2.from_angle(PI / 2. + i * PI / 8.) * (maxf(Haul.KINDS[k].w, Haul.KINDS[k].d) + .42)
					if Place.stand(p, .24):
						return {k = k, p = it.p, at = p}
	return {}

# ---- in the window: two clouds, and a tuft behind the second
const SIZE := [.52, .45, .34, .38]
func _clear() -> void:
	for q in sheep:
		q[0].queue_free()
	sheep = []
	drift = 0.
func _gather() -> void:
	_clear()
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://shaders/pane_cloud.gdshader")
	mt.set_shader_parameter("mid", Vector3(pane.x, hole[1], pane.y))
	mt.set_shader_parameter("half_size", Vector2(hole[2], hole[3]) * .5)
	var from: float = hole[2] * .5 + .3
	for q in [["cloudsheep", from], ["cloudsheep", from + .86], ["cloudtuft", from + 1.27], ["cloudlamb", from + 1.27]]:
		var n := Goods.make(q[0])
		main.add_child(n)
		n.rotation.y = -PI / 2.
		for m in n.find_children("*", "MeshInstance3D", true, false):
			m.material_override = mt
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheep.append([n, float(q[1])])
	_legs(0.)
	_flow(0.)
func _big(i: int, k: float) -> void: # as flat as paint
	var g := maxf(.001, SIZE[i] * k)
	sheep[i][0].scale = Vector3(.02 * g, g, g)
func _legs(k: float) -> void:
	if sheep.size() == 4:
		_big(0, 1.)
		_big(1, 1.)
		_big(2, 1. - smoothstep(.3, 1., k))
		_big(3, smoothstep(0., .8, k))
func _flow(dt: float) -> void:
	for i in sheep.size():
		sheep[i][1] -= drift * dt
		sheep[i][0].position = Vector3(pane.x + sheep[i][1], hole[1] + .06 + .015 * sin(main.sky.clock * .9 + i * 1.7) + (.03 if i > 1 else 0.), pane.y + .05)
	if sheep and sheep.back()[1] < -hole[2] * .5 - .3:
		_clear()
var beside := 0. # the window moves over when there is something to read
func look(cam: Camera3D) -> void:
	if near < .002:
		beside = 0.
		return
	beside = move_toward(beside, 1. if main.hud.box.visible else 0., main.get_process_delta_time() * 1.6)
	var k := smoothstep(0., 1., near)
	var o := .62 * smoothstep(0., 1., beside)
	var eye := Transform3D(Basis(), Vector3(pane.x + .1 - o * .8, 1.55, pane.y + 3.9)).looking_at(Vector3(pane.x - o, 1.62 - .14 * smoothstep(0., 1., beside), pane.y))
	cam.global_transform = cam.global_transform.interpolate_with(eye, k)
	cam.fov = lerpf(cam.fov, 40., k)
