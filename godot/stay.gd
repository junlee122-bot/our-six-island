class_name Stay extends RefCounted
## 나루 stays (design paper 35). A guest who has always raced two paper boats alone gets somebody to race with; and one day misses no boat home any more.
## The boats are between the two of you, on every island. That they then live here is the island's own affair: the ledger says so, once, for everybody.
## The record: r.stay = {boat: the day of the first race, pick: 0 or 1, word: the day they told you of the house, last: the day of the latest race,
## flag: the day it was you who turned the flag}. The two who follow, 뚜깡 and 차롱, have their own: settle.gd. The model of the island is here, for all three.
const FROM := 14
const HOME := 15 # how near one friend must be; the island looks for itself (ledger.ts)
const WHO := "naru"
const HOUSE := "nh3"
const START := Vector2(8.2, 38.5) # on the water, south of the pier
const LANE := .95
const LONG := 5.4
const ASK_RACE := "나도 한 척 띄울래"
const ASK_HOME := "그냥 여기서 살면 어때?"
var main: Node3D
var s: Story
var on := false # the race is being run
var boats: Array[Node3D] = []
var run_t := -1.
var ends: Array = [1., 1.] # how far each has got when the line is crossed
var side := 0. # the eye goes to the water
var side_to := 0.
var left: Array[Node3D] = [] # before their door
var asking := false # the island is thinking about the flag
var told := -1

func _init(story: Story) -> void:
	s = story
	main = s.main
func has() -> bool:
	return main.bond.all().has(WHO) and main.bond.all()[WHO].has("stay")
func rec() -> Dictionary:
	var r: Dictionary = main.bond.of(WHO)
	if not r.has("stay"):
		r.stay = clean(null)
	return r.stay
static func clean(o) -> Dictionary:
	var n := {boat = -1, pick = -1, word = -1, last = -1, flag = -1}
	if o is Dictionary:
		for k in n:
			if o.get(k) is float or o.get(k) is int:
				n[k] = int(o[k])
		if n.boat < 0 or not n.pick in [0, 1]:
			n = {boat = -1, pick = -1, word = -1, last = -1, flag = -1}
	return n
func raced() -> bool:
	return has() and int(rec().boat) >= 0
func lives() -> bool:
	return main.ledger.few() and main.ledger.lives(WHO)
func expected() -> bool:
	return main.ledger.coming.get("folk", "") == WHO

# ---- what they say, and what you may ask
func at_pier() -> bool:
	var q: Dictionary = main.guests.body(WHO)
	return not main.shop.inside() and main.sky.time == "day" and q.p.distance_to(Vector2(8.6, 35.55)) < 1.
func may_race() -> bool:
	return not s.running() and (not has() or int(rec().last) != Purse.day()) and main.bond.met(WHO) and int(main.bond.of(WHO).n) >= FROM and at_pier() and not main.sky.weather in ["rain", "snow"]
func may_ask() -> bool:
	return main.ledger.few() and not lives() and not expected() and raced() and Purse.day() > int(rec().boat) and int(main.bond.of(WHO).n) >= HOME and int(rec().word) < 0
func asks(who: String) -> Array:
	return s.settle.asks(who) if who != WHO else ([[ASK_HOME, "stay_home"]] if may_ask() else []) + ([["한 판 더 할래" if raced() else ASK_RACE, "stay_race"]] if may_race() else [])
## For Bond.opening.
func opening(who: String) -> Array:
	if who != WHO:
		return s.settle.opening(who)
	if not main.bond.met(WHO):
		return []
	var said: Dictionary = main.bond.of(WHO).said
	if lives() and not said.has("moved"):
		if has() and int(rec().flag) >= 0:
			return ["moved", ["왔어! 어젯밤엔 막배 소리 듣고도 안 뛰었어. …누워서 다리만 움찔했지.", "깃발 뒤집은 거 너지? 연꽃못까지 다섯 걸음이야. 재 봤어."]]
		if raced() and int(rec().pick) == 0: # they lost, and have not forgotten it
			return ["moved", ["나 이제 여기 살아. 지난번에 진 거, 한 판 더 하자!", "집은 서쪽 길 끝, 연꽃못 옆. 문 옆에 빨간 배 걸린 집."]]
		return ["moved", ["나 이제 여기 살아! 막배? 손만 흔들어 주면 돼.", "서쪽 길 끝, 연꽃못 가는 데. 문 옆에 빨간 배 걸린 집."]]
	if lives() and not said.has("settled") and Purse.day() > int(said.moved) and main.ledger.day - main.ledger.since(WHO) in [1, 2, 3]:
		return ["settled", ["이사 첫날 밤새 배를 접었어. 아침엔 이불도 세모로 개 놨더라."]]
	if raced() and Purse.day() > int(rec().boat) and not said.has("raced"):
		return ["raced", [["네 배 말려 놨어. 앞코가 조금 울었는데, 이긴 배는 원래 그래.", "동시 도착 말이야. 규칙에 적어 놨어. ‘같이 들어오면 둘 다 1등.’ 내가 만든 것 중에 제일 좋은 규칙이야."][int(rec().pick)]]]
	if may_ask() and not said.has("missed"):
		return ["missed", ["어제 막배 놓칠 뻔했어. 뛰면 되는데, 이상하게 안 뛰고 싶더라."]]
	return []
## Living here, they no longer speak as somebody who came with the boat.
const SAYS := {hello = "나루야. 연꽃못 옆에 빨간 배 걸린 집 있지? 그게 우리 집이야. 배는… 집보다 먼저 왔어.", long = "오랜만이다! 네 레인 비워 뒀어. 먼지도 안 앉았어. 물이라서.", night = "이 시간엔 배들도 재워. 말려서 세모로."}
func line(who: String, k: String) -> String:
	return SAYS.get(k, "") if who == WHO and lives() else ""
func answer(k: String) -> void:
	if k.begins_with("settle_"):
		s.settle.answer(k)
	elif k == "stay_race":
		_race()
	elif k == "stay_home":
		main.show_lines(["여기 살면 매일 네 배랑 붙을 수 있지? 접는 법은 내가 가르쳐 줄게.", "서쪽 길 끝에 빈집 하나 있잖아. 문 열면 연꽃못이고. 거기 물, 배 띄우기 딱 좋은데.",
			"집 안내소에 섬 모형 있지? 그 집 깃발 뒤집어 주면, 다음 첫배에 짐 실어 올게. …출발 신호는 네가 하는 거야."], func():
			rec().word = Purse.day()
			main.end_talk()
			main.keep()
			main.toast("집 안내소의 섬 모형에서 깃발을 뒤집어요"))

# ---- the race
func _race() -> void:
	if not may_race():
		return
	main.end_talk()
	on = true
	s.who = WHO
	s.step_ = 0
	s.run += 1
	_run(s.run)
func _run(r: int) -> void:
	s.her().secret = true
	var again := raced()
	if again:
		await s.say([["좋아. 레인은 지난번 그대로!", "한 판 더! 규칙 셋째 줄이야."][Purse.day() % 2]])
	else:
		await s.say(["진짜? 잠깐, 진짜로? 기다려 봐. 규칙 읽어 줄게.", "하나, 손으로 밀기 없기. 둘, 입으로 불기 없기. 셋, 지면 한 판 더 하기.", "빨간 배가 네 거야. 원래 빨간 건 나만 타는 건데."])
	s.shut()
	await s.to(Vector2(9.6, 37.05), 1.6)
	s.turn_to(Vector2(9.6, 40.))
	await s.press("물가에 배 놓기", func(): return main.P.p.distance_to(Vector2(10.6, 36.9)) < 1.1)
	main.face(main.P, Vector2(10.6, 40.))
	main.P.fig.give_prop(_boat("boatred", .9))
	await s.hands("plant")
	main.P.fig.give_prop(null)
	for i in 2:
		var n := _boat(["boatred", "boatpaper"][i], 2.6)
		main.add_child(n)
		boats.append(n)
	_float(0.)
	side_to = 1.
	s.quiet()
	s.eyes = true
	s.call_out("셋, 둘, 하나…")
	await s.wait(1.8)
	s.call_out("출발!")
	ends = [.62, .66]
	run_t = 0.
	await s.wait(3.2)
	s.call_out("선두 나루! 뒤쫓는… {me}!".replace("{me}", main.NAMES[main.me.who]))
	await s.wait(2.6)
	var a: int = await s.ask("빨간 배, 힘내!", "둘 다 힘내!")
	s.quiet()
	s.eyes = true
	var end := a if not again else randi() % 3 # the first one is as you wished it; after that it is a race
	ends = [[1.05, .98], [1.02, 1.02], [.98, 1.05]][end]
	run_t = 0.
	s.call_out(["뒤집었다! 빨간 배 뒤집었다!", "나란하다! 둘이 나란하다!", "선두 나루! 그대로 나루!"][end])
	await s.wait(3.4)
	s.call_out("들어왔다!!")
	s.her().fig.show_feel("hooray")
	await s.wait(1.4)
	side_to = 0.
	s.eyes = false
	s.turn_to(main.P.p)
	if again:
		await s.say([["빨간 배 1등! …연습이었다고 하면 안 되지? 안 되네."], ["또 동시야? 물이 우리 편을 너무 든다."], ["1등 나루! 2등 {me}! …판에 이름이 둘이니까 꽉 차 보인다."]][end])
	else:
		await s.say(["1등, {me}. 2등, 나루!", "…판에 다른 이름 적는 거 처음이야. 글씨 삐뚤어도 봐줘."] if a == 0 else ["동시 도착?! 이런 건 규칙에 없는데.", "…혼자 두 척 띄울 땐 한 번도 안 나오던 거야. 규칙, 새로 만들어야겠다."])
	_finish(r, a)
func _finish(r: int, pick: int) -> void:
	if r != s.run or not on:
		return
	var n := rec()
	n.last = Purse.day()
	if int(n.boat) < 0:
		n.boat = Purse.day()
		n.pick = pick
	main.end_talk()
	main.keep()
	main.toast("나루와 함께 · 종이배 한 판")
	main.hud.heart(s.her().fig)
	s.run += 1
	_put_away()
	s.who = ""
	s.mode = ""
	s.walk = null
	_rest()
func _rest() -> void:
	var q: Dictionary = main.guests.body(WHO)
	q.erase("secret")
	q.v = 0.
	q.act = "idle"
	main.guests.put(q, Vector2(8.6, 35.55), 1.5)
func _put_away() -> void:
	on = false
	run_t = -1.
	side_to = 0.
	for b in boats:
		b.queue_free()
	boats = []
func stop() -> void:
	if on:
		main.P.fig.give_prop(null)
		_put_away()
		side = 0.
		_rest()
func _boat(k: String, big: float) -> Node3D:
	var n := Goods.make(k)
	n.scale = Vector3.ONE * big
	return n
var far: Array = [0., 0.]
func _float(dt: float) -> void:
	for i in boats.size():
		if run_t >= 0.:
			far[i] = lerpf(far[i], ends[i], 1. - exp(-dt * .62)) + dt * .018 * sin(beat * 2.1 + i * 2.4)
		else:
			far[i] = 0.
		var p := START + Vector2(far[i] * LONG, i * LANE)
		var y := Place.water(p.x, p.y) + .03 + .025 * sin(beat * 2.3 + i * 1.9)
		boats[i].position = Vector3(p.x, y, p.y)
		boats[i].rotation = Vector3(.07 * sin(beat * 2.3 + i), PI / 2. + .1 * sin(beat * .9 + i * 2.), .09 * sin(beat * 1.7 + i * 1.3))
var beat := 0.
func step(dt: float) -> void:
	beat += dt
	side = move_toward(side, side_to, dt / .9)
	if on and (main.title.visible or main.shop.inside() or main.P.p.distance_to(START) > 40.): # you have gone: it begins again another time
		s.stop()
	if boats:
		_float(dt)
	_first_light()
## Low over the water, both boats before you, and the two of you up on the pier behind them.
func frame(cam: Camera3D) -> void:
	if side <= 0. or boats.is_empty():
		return
	var mid := (boats[0].position + boats[1].position) * .5
	var from := Vector3(lerpf(9.6, mid.x, .6) + .3, 1.7, 45.6)
	var k := smoothstep(0., 1., side)
	var want := Transform3D(Basis.looking_at(Vector3(lerpf(9.8, mid.x, .6), 1.12, 38.) - from), from)
	cam.global_transform = cam.global_transform.interpolate_with(want, k)

# ---- the flag on the model of the island
## Whose flag it is that you could turn now, or "": of those who have told you, whoever told you first.
func flag() -> String:
	var l: Array = ([WHO] if main.ledger.few() and has() and int(rec().word) >= 0 and not lives() and not expected() else []) + s.settle.flags()
	l.sort_custom(func(a, b): return int(main.bond.of(a).stay.word) < int(main.bond.of(b).stay.word))
	return l[0] if l else ""
func may_flip() -> bool:
	return flag() != ""
func label() -> String:
	return "빈집의 깃발 뒤집기" if flag() == WHO else s.settle.label(flag())
func flip() -> void:
	if asking or not may_flip():
		return
	asking = true
	var who := flag()
	main.ledger.ask(who, func(why): _flipped(who, why))
func _flipped(who: String, why: String) -> void:
	asking = false
	match why:
		"" when who != WHO:
			s.settle.up(who)
		"":
			rec().flag = Purse.day()
			main.keep()
			main.hud.note("섬 모형", "톡. 연꽃못 옆 빈집의 깃발이 빨간 쪽으로 넘어갔어요. 다음 첫배에 짐이 와요.")
		"one at a time", "so soon after the last":
			main.hud.note("섬 모형", "깃발이 뻑뻑해요. 먼저 온 이웃의 짐이 다 풀리면 다시 와 봐요.")
		"not close enough":
			main.hud.note("섬 모형", "깃발이 조금 기울다 돌아왔어요. 잠시 뒤에 한 번 더 해 봐요.")
		_: # nobody answers, or everyone lives here after all
			main.hud.note("섬 모형", "오늘은 바람이 세서 깃발이 안 넘어가요. 다음에 다시 해 봐요.")
func tells(l: Array) -> Array: # of the model
	if expected():
		return ["연꽃못 옆 빈집의 깃발이 빨간 쪽이에요. 다음 첫배에 새 이웃이 와요."]
	if lives():
		l = ["연꽃못 옆 집에 깃발 대신 작은 빨간 배가 붙어 있어요."] + l.slice(1)
	return s.settle.tells(l)

# ---- the house
## What stands at the door: the name beside it, a lamp of their own, and on the first day the crates.
func marks() -> void:
	for n in left:
		n.queue_free()
	left = []
	if main.ledger.few() and not lives(): # it stands dark, so that one evening there can be a first light in it
		var e: Dictionary = main.isle.info.places.filter(func(b): return b.id == HOUSE)[0]
		_put(Goods.make("vacant"), Vector2(e.x, e.z), e.y, e.r)
	if expected(): # over the roof of that house, on the model
		var f := Goods.make("flagred")
		f.scale = Vector3.ONE * 2.
		_put(f, Shop.base("realty") + MODEL, .8, -.3)
	if not lives():
		return
	var d: Dictionary = main.isle.info.places.filter(func(b): return b.id == HOUSE)[0]
	var way := Vector2(sin(d.r), cos(d.r))
	var across := Vector2(way.y, -way.x)
	var door := Vector2(d.door[0], d.door[1])
	var y := Place.walk_y(door.x + way.x * .4, door.y + way.y * .4)
	var plate := Goods.make("nameplate")
	_put(plate, door + across * 1.02 + way * PLATE, y + 1.52, d.r)
	var name := Label3D.new()
	name.text = "나루"
	name.font = main.hud.sign_font
	name.font_size = 96
	name.outline_size = 0
	name.double_sided = false
	name.shaded = true
	name.pixel_size = .0019
	name.modulate = Color("#5b3f2a")
	name.position = Vector3(0, .035, .06)
	plate.add_child(name)
	if main.ledger.since(WHO) == main.ledger.day: # the morning it all came
		var c := Goods.make("movein")
		var at := door + across * -1.6 + way * -.45
		_put(c, at, Place.walk_y(at.x, at.y), d.r)
		Place.put_solid("movein", [at.x + across.x * .3, at.y + across.y * .3, .62, 0., 0.])
	else:
		Place.drop_solid("movein")
const PLATE := -1.66 # against the post, two steps behind where you knock
const MODEL := Vector2(1.62, .86)
func _put(n: Node3D, at: Vector2, y: float, r: float) -> void:
	main.add_child(n)
	n.position = Vector3(at.x, y, at.y)
	n.rotation.y = r
	left.append(n)
## Told once, on the day itself, whoever asked them: that evening there is a light where there was none.
func _first_light() -> void:
	if told == main.ledger.day or not lives() or main.ledger.since(WHO) != main.ledger.day or not main.started or main.title.visible or main.talking or main.shop.inside() or s.running():
		return
	if main.sky.time == "day" and not main.bond.of(WHO).said.has("moved") and main.bond.met(WHO):
		told = main.ledger.day
		main.toast("첫배에 짐이 실려 왔어요. 서쪽 길 끝 빈집에 이름이 걸렸어요")
	elif main.sky.time != "day":
		told = main.ledger.day
		main.toast("서쪽 길 끝, 늘 닫혀 있던 창에 처음으로 불이 켜졌어요")
