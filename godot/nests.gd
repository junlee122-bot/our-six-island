class_name Nests extends RefCounted
## Where residents live. So far three: 뚜깡's mending room beside the forge, 차롱's cupboard room behind the tea room, 예림이's house on the hill.
## You knock. Whoever knows you well enough (design paper 3: "invites you home" at 30) lets you in; anybody else comes out to you. Nobody is ever shut away.
## Everyone has one body: by the hour and the weather it is at work, on the square or at home, and it never moves while you could see it.
## In each room there is one thing to do together, once. It is an outing, not one of the five chapters: nothing is won or lost by it.
## The record: r.nest = {in: the day you were first let in, done: the day of what you did together, pick: 0 or 1}
const FROM := 30
const HOST := {mend = "ttukkang", pantry = "charong", plum = "jeong"}
const TITLE := {ttukkang = "뒤집어 본 장갑", charong = "반 잔씩", jeong = "따라온 윷말"}
const ASK := {ttukkang = "그 장갑은 왜 뒤집어 놨어?", charong = "나도 한 잔 마셔도 돼?", jeong = "뭐 찾고 있어?"}
## How they tell you that you may come, once. Then you know where and when.
const INVITE := {ttukkang = "밤엔 대장간 옆방에 있어. 비 와도 거기고. 문 두드려. …안 두드려도 되고.", charong = "해가 지면 찻방 안쪽 작은 문 뒤에 있어요. 두드려 봐요. 물은 늘 두 사람 몫으로 끓이거든요.",
	jeong = "하루 걸러 낮엔 집에서 밥해. 북서쪽 길가, 고깔지붕 둥근 집. 두드리면 열어 줄게."}
const WELCOME := {ttukkang = "어, 왔어? 벽돌 괸 의자는 살살 앉아.", charong = "어서 와요. 안쪽까지 온 손님은 오랜만이에요.", jeong = "왔어? 신은 댓돌에 벗고, 편하게 있어."}
const COME_IN := {ttukkang = ["어. 들어와.", "문고리 괜찮지? 그거 내 거 아니야.", "거기 자루 넘어와. 응, 그렇게."], charong = ["들어와요. 막 식히던 참이에요.", "발소리가 귤껍질 말릴 때처럼 가볍네요.", "문 열린 소리에 물이 먼저 끓네요."],
	jeong = ["열려 있어. 들어와.", "밥 냄새 맡고 왔지? 눈에 다 쓰여 있어.", "앉아. 방석은 네가 골라."]}
## Before the ordinary talk, when they come out to you instead.
const OUTSIDE := {ttukkang = "잠깐. 안은 발 디딜 데가 없어. 여기서 하자.", charong = "안쪽은 아직 찻잎 천지라서요. 이쪽에서 이야기해요.", jeong = "문 두드리는 소리 좋네, 너. 집은 다음에. 바람이나 쐬자."}
## On the door, when nobody is in: where they are now.
const AWAY := {ttukkang = {"" = "대장간 앞에 있음. 튀니까 한 발 뒤."}, charong = {tea = "찻방에 있어요. 물 끓는 소리를 따라오세요."}, jeong = {playhouse = "놀이집. 등 켜져 있으면 들어와.", "" = "광장에서 볕 쬐는 중. 밥은 불려 놨어."}}
const AFTER := {ttukkang = ["그 장갑, 벽에 걸어 놨어. 삐뚤한 땀이 앞으로 오게.", "네가 펴자던 땀 있잖아. 자고 일어나니까 도로 삐뚤해. 고집 있더라, 걔."],
	charong = ["그 둥근 잔 둘이요. 나란히 엎어 뒀더니 아직도 하품하는 것 같아요.", "그 짝짝이 잔 둘이요. 찬장에서도 꼭 붙어 있어요. 제가 안 옮겼어요. 정말로요."],
	jeong = ["소매에 넣어 간 그 윷말, 요즘 제일 먼저 나더라. 집 구경 하고 와서 그런가.", "재워 준 윷말 있지. 아침에 봐도 그릇 옆에 얌전하더라. 예의가 있어, 걔가."]}
## What a thing has to tell once you have been through it.
const SINCE := {m_glove = ["ttukkang", ["삐뚤한 땀 하나가 그대로예요. 내가 문을 두드린 자리예요.", "한 땀을 풀었다가 다시 떴어요. 자세히 보면 도로 조금 삐뚤해요."]], p_cups = ["charong", ["둥근 잔 둘이 나란히 엎어져 있어요. 하품하는 것 같아요.", "짝이 다른 잔 둘이 어깨를 맞대고 있어요."]],
	j_bowls = ["jeong", ["밥그릇 둘, 숟가락 둘. 따라온 윷말은 놀이집으로 돌아갔어요.", "밥그릇 둘, 숟가락 둘. 그 옆에 윷말 하나가 손님처럼 앉아 있어요."]]}
var main: Node3D
var s: Story
var room := "" # where a scene is being played
var blink := 0. # how far the picture is covered while somebody comes to the door
var out := {} # {who, k, t, done}
var hello := "" # the room whose host has greeted you
var open_ := "" # the door that has just been opened to you
var word := {} # who came out: a word before the talk

func _init(story: Story) -> void:
	s = story
	main = s.main
func has(who: String) -> bool:
	return main.bond.all().has(who) and main.bond.all()[who].has("nest")
func rec(who: String) -> Dictionary:
	var r: Dictionary = main.bond.of(who)
	if not r.has("nest"):
		r.nest = clean(null)
	return r.nest
static func clean(o) -> Dictionary:
	var n := {"in" = -1, done = -1, pick = -1}
	if o is Dictionary:
		for k in n:
			if o.get(k) is float or o.get(k) is int:
				n[k] = int(o[k])
		if n.done < 0 or not n.pick in [0, 1]:
			n.done = -1
			n.pick = -1
	return n
func done(who: String) -> bool:
	return has(who) and int(rec(who).done) >= 0
func welcome(who: String) -> bool:
	return main.bond.met(who) and int(main.bond.of(who).n) >= FROM
func host(k: String) -> Dictionary:
	return main.crowd.filter(func(q): return q.who == HOST[k])[0]

# ---- the day of each
## Where somebody belongs now: a room, or "" for their own spot outside. Nothing for those who never move.
static func where(m: Node3D, who: String):
	var t: String = m.sky.time
	match who:
		"muzan":
			return "" if t == "day" else "antique"
		"jeong":
			return "playhouse" if t != "day" else "plum" if Purse.day() % 2 else ""
		"charong":
			return "tea" if t == "day" else "pantry"
		"ttukkang":
			return "mend" if t == "night" or m.sky.weather in ["rain", "snow"] else ""
	return null
static func spot(m: Node3D, who: String, k: String) -> Array: # [where, which way]
	if k:
		var q: Array = Shop.ROOMS[k].folk[who]
		return [Shop.base(k) + Vector2(q[0], q[1]), q[2]]
	for v in m.VILLAGERS:
		if v[0] == who:
			return [Vector2(v[2], v[3]), v[4]]
	return []
## They stay where they are as long as you are their guest.
func stays(q: Dictionary) -> bool:
	var k: String = HOST.keys().filter(func(o): return HOST[o] == q.who)[0] if q.who in HOST.values() else ""
	return k != "" and Shop.inside_at(q.p) == k and (Shop.inside_at(main.shop.going.to) == k if not main.shop.going.is_empty() else main.shop.id == k)

# ---- at the door
func label(k: String) -> String:
	return Shop.ROOMS[k].name + " 문 두드리기"
## Where you stand before the door, and where whoever comes out will: [the door, beside it].
func _door(k: String) -> Array:
	if k == "pantry":
		return [Shop.base("tea") + Vector2(4.23, -2.64), Shop.base("tea") + Vector2(2.95, -2.75)]
	var d: Dictionary = main.shop.doors.filter(func(o): return o.id == k)[0]
	var way := Vector2(sin(d.a), cos(d.a))
	var side := Vector2(way.y, -way.x)
	for i in 24:
		var p: Vector2 = d.out + (side * [1., -1.][i % 2] * (1.05 + .1 * (i / 8))).rotated(.22 * (i / 2 % 4))
		if Place.stand(p, .3) and p.distance_to(main.P.p) > .75:
			return [d.p, p]
	return [d.p, Place.free_near(d.out + way)]
func knock(k: String) -> void:
	if s.running() or not out.is_empty() or main.haul.busy():
		if main.haul.busy():
			main.toast("두 손이 차 있어요")
		return
	var d: Vector2 = _door(k)[0]
	main.play.empty()
	main.stop()
	main.P.goal = null
	main.face(main.P, d)
	s.voice("똑, 똑", Vector3(d.x, Place.walk_y(main.P.p.x, main.P.p.y) + 1.7, d.y))
	main.play._work("door", Callable())
	main.play.job.after = func(): _answer(k)
func _answer(k: String) -> void:
	var q := host(k)
	var who: String = q.who
	var in_ := Shop.inside_at(q.p) == k
	if where(main, who) == k and (welcome(who) or _known(who)):
		open_ = k
		if k == "pantry":
			main.shop.climb(true)
		else:
			main.shop.through(k, true)
	elif in_:
		out = {who = who, k = k, t = 0., done = false}
	elif q.p.distance_to(main.P.p) < 7. and not q.get("secret", false): # just outside, in plain sight
		main.talk_to(q)
	elif where(main, who) == k: # on the way home; they were seen elsewhere a moment ago
		main.hud.note(Shop.ROOMS[k].name, "문 앞이 조용해요. 금방 돌아올 거예요.")
	else:
		main.hud.note(Shop.ROOMS[k].name, AWAY[who].get(where(main, who), "잠깐 나가 있어요."))
## Once let in, always let in.
func _known(who: String) -> bool:
	return has(who) and int(rec(who)["in"]) >= 0
func _come_out(dt: float) -> void:
	if out.is_empty():
		blink = 0.
		return
	out.t += dt
	blink = clampf(out.t / .3, 0., 1.) if not out.done else clampf(1. - (out.t - .4) / .35, 0., 1.)
	if not out.done and out.t >= .3:
		out.done = true
		var q := host(out.k)
		var at: Vector2 = _door(out.k)[1]
		put(q, at, atan2(main.P.p.x - at.x, main.P.p.y - at.y))
	elif out.done and out.t > .8:
		var q := host(out.k)
		out = {}
		if main.P.p.distance_to(q.p) < 4. and not main.talking:
			if main.bond.met(q.who):
				word = {who = q.who, l = OUTSIDE[q.who]}
			main.talk_to(q)
			word = {}
			main.toast("조금 더 친해지면 집에 불러 줄 거예요")
func put(q: Dictionary, at: Vector2, a: float) -> void:
	q.erase("secret")
	q.fig.bed = 0.
	q.fig.clip = ""
	q.walk = null
	s._stand(q, at, a)
## What they begin with, for Bond.opening.
func opening(who: String) -> Array:
	if not who in HOST.values():
		return []
	if done(who) and Purse.day() > int(rec(who).done) and not main.bond.of(who).said.has("nested"):
		return ["nested", [AFTER[who][int(rec(who).pick)]]]
	if welcome(who) and not _known(who) and not main.bond.of(who).said.has("invited"):
		return ["invited", [INVITE[who]]]
	return []
func asks(who: String) -> Array:
	return [[ASK[who], "nest"]] if main.shop.inside() and HOST.get(main.shop.id) == who and not done(who) and not s.running() else []
func tells(k: String, l: Array) -> Array:
	return [SINCE[k][1][int(rec(SINCE[k][0]).pick)]] + l.slice(1) if SINCE.has(k) and done(SINCE[k][0]) else l

# ---- while you are there
func stop() -> void: # another friend, bed, the title page
	out = {}
	blink = 0.
	hello = ""
	open_ = ""
	if room:
		_rest(host(room))
	room = ""
func _rest(q: Dictionary) -> void: # back to what they were at
	var k := Shop.inside_at(q.p)
	q.fig.hold_cup(false)
	q.erase("tea")
	var at := spot(main, q.who, k)
	put(q, at[0], at[1])
func step(dt: float) -> void:
	_come_out(dt)
	var k: String = main.shop.id
	if room:
		if main.nap.step != "" or main.shop.going.is_empty() and k != room:
			s.stop() # which calls stop() above
		return
	if not HOST.has(k):
		hello = ""
	elif hello != k and main.shop.going.is_empty() and not main.talking:
		hello = k
		var q := host(k)
		if Shop.inside_at(q.p) == k:
			var n := rec(q.who)
			var first := int(n["in"]) < 0
			main.hud.bubble(q.who, WELCOME[q.who] if first else main.shop.next("in_" + k, COME_IN[q.who]))
			if first:
				n["in"] = Purse.day()
				main.keep()

# ---- the thing you do together
func begin(who: String) -> void:
	if s.running() or done(who) or HOST.get(main.shop.id) != who:
		return
	main.end_talk()
	room = main.shop.id
	s.who = who
	s.step_ = 0
	s.run += 1
	host(room).secret = true
	match who:
		"ttukkang": _glove(s.run)
		"charong": _cups(s.run)
		"jeong": _pawn(s.run)
func _finish(r: int, pick: int) -> void:
	if r != s.run or room == "":
		return
	var who: String = s.who
	var n := rec(who)
	n.done = Purse.day()
	n.pick = pick
	main.end_talk()
	main.keep()
	main.toast("%s · %s" % [Talk.with(main.bond.name_of(who)) + " 함께", TITLE[who]])
	main.hud.heart(host(room).fig)
	s.run += 1
	s.who = ""
	s.mode = ""
	s.walk = null
	var q := host(room)
	room = ""
	q.erase("secret")
	if q.act == "sit": # the two of you may stay as you are; they get up when you have gone
		return
	_rest(q)
func at(x: float, z: float) -> Vector2:
	return Shop.base(room) + Vector2(x, z)
func near(p: Vector2, d := 1.) -> Callable:
	return func(): return main.P.p.distance_to(p) < d and main.P.act != "work"

## 뚜깡: a glove shows on the inside who mended it.
func _glove(r: int) -> void:
	await s.say(["겉은 멀쩡하지. 티는 안쪽에 나.", "누구 건지는 몰라. 한 짝만 왔어. 그래도 고치지, 뭐.", "봐. 뒤집어서 줄게."])
	s.shut()
	await s.press("장갑 안쪽 들여다보기", near(at(-2.1, -1.75), 1.1))
	main.face(main.P, at(-2.1, -2.6))
	await s.hands("peep")
	await s.say(["한 땀 삐뚤지? 거기서 네가 문 두드렸어."])
	var a: int = await s.ask("그럼 그대로 두자.", "한 땀만 다시 뜰까?")
	if a == 0:
		await s.say(["그래. 그 땀은 네 거다.", "주인 오면 말해 줘야겠네. 손님 온 날 고친 거라고."])
	else:
		await s.say(["줘 봐. 한 땀쯤이야."])
		s.quiet()
		s.turn_to(at(-1.35, -2.9))
		await s.theirs("drawer")
		s.turn_to(main.P.p)
		await s.say(["…됐다. 근데 좀 아깝네. 반만 폈어."])
	_finish(r, a)

## 차롱: a cup and a half is left. You choose what to drink it from.
func _cups(r: int) -> void:
	await s.say(["그럼요. 마침 한 잔 반이 남았어요. 셋으로 나누면 반 잔이 셋이죠.", "잔은 찬장에서 둘 골라 줘요. 어느 걸 집나 보는 게 제 낙이에요."])
	s.shut()
	await s.press("찬장에서 잔 둘 고르기", near(at(-3.0, -1.55), 1.15))
	main.face(main.P, at(-3.1, -2.6))
	await s.hands("drawer")
	var a: int = await s.ask("둥근 잔 둘이 좋겠어.", "짝이 안 맞는 이 둘로 하자.")
	await s.say(["나란히 두면 하품하는 것 같죠? 차도 느긋하게 식어요."] if a == 0 else ["그 둘은 여기 와서 처음 만난 사이예요. 어울리네요."])
	s.shut()
	await s.press("방석에 앉기", func(): return main.P.p.distance_to(at(-1.12, .65)) < 1.3 or main.P.p.distance_to(at(1.12, .65)) < 1.3)
	var mine: float = -1. if main.P.p.x < at(0., 0.).x else 1.
	main.stop()
	main.glide(at(mine * .84, .65))
	main.shop.doing("seat")
	main.P.fig.hold_cup(true)
	main.tea = 2
	await s.to(at(-mine * 1.5, .65), 1.2)
	var q := s.her()
	s._sit(q, at(-mine * 1.12, .65), PI / 2. * mine, "cross")
	q.fig.bed = .2 - Place.walk_y(q.p.x, q.p.y)
	q.fig.hold_cup(true)
	await s.say(["뜨거울 때 한 모금요. 반 잔은 빨리 식거든요."])
	s.quiet()
	main.P.fig.clip = "sip"
	await s.wait(.7)
	q.fig.clip = "sip"
	await s.wait(3.2)
	await s.say(["어때요?", "말 안 해도 돼요. 잔을 두 손으로 쥐었으니까요."])
	s.quiet()
	await s.wait(1.)
	await s.say(["나머지 반 잔은 주전자에 남겨 둘게요. 누가 또 올지 모르니까요."])
	_finish(r, a)

## 예림이: a man from the yut board has come home with her.
const LOOK := [[Vector2(-.35, -1.8), "쌓인 방석 들춰 보기", Vector2(-.4, -2.6), "방석 네 장. 아직 없어요."], [Vector2(3.05, .4), "병풍 아래 보기", Vector2(4.2, .5), "병풍 아래에는 먼지 한 톨 없어요."], [Vector2(3.4, -1.85), "이불장 밑 보기", Vector2(3.6, -2.7), "이불장 밑에서 실밥 하나가 나왔어요."]]
func _pawn(r: int) -> void:
	await s.say(["윷말. 놀이집에서 하나 따라왔어.", "걸을 때마다 소매에서 또르르 하더니, 마루에 올라오니까 뚝 그치더라.", "나는 부엌, 너는 마루. 빨리 찾을 건 없고."])
	s.shut()
	var left := LOOK.duplicate()
	var turn := [0]
	await s.to(at(-2.6, -1.35), 1.2)
	s.turn_to(at(-2.6, -2.6))
	s.her().fig.clip = "drawer"
	while left:
		var here := {q = null}
		await s.press("", func():
			here.q = null
			for q in left:
				if main.P.p.distance_to(at(q[0].x, q[0].y)) < .95 and main.P.act != "work" and (here.q == null or main.P.p.distance_to(at(q[0].x, q[0].y)) < main.P.p.distance_to(at(here.q[0].x, here.q[0].y))):
					here.q = q
					s.prompt = q[1]
			return here.q != null)
		if here.q == null:
			continue
		main.face(main.P, at(here.q[2].x, here.q[2].y))
		await s.hands("drawer")
		left.erase(here.q)
		turn[0] += 1
		if turn[0] == 1:
			main.hud.note("윷말 찾기", here.q[3])
			s.call_out("솥 뒤엔 없네.")
		else: # the second place is always the one
			main.hud.note("윷말 찾기", "찾았어요. 끝에 매화가 한 송이 그려져 있어요.")
			break
	s.her().fig.clip = ""
	await s.wait(.8)
	s.call_out("찾았어?")
	await s.to(at(1.2, .3), 1.4)
	s.turn_to(main.P.p)
	await s.with_you()
	await s.say(["찾았네. 이리 줘 봐.", "이 녀석, 판에서는 늘 꼴찌거든. 바람 쐬고 싶었나 보다."])
	var a: int = await s.ask("놀이집에 데려다주자.", "오늘은 여기서 재우자.")
	await s.say(["그래. 갈 때 내가 소매에 넣어 갈게. 이번엔 안 떨어뜨려."] if a == 0 else ["재우자고? 후, 그래. 밥그릇 옆에 둘게. 손님이니까."])
	_finish(r, a)
