class_name Trade extends RefCounted
## When the shops sell. Every shopkeeper has hours of their own within the island's hour, goes out for a moment now and then (days.gd), and by turns one of them stays open late.
## The door itself is never locked for it: you may always come in and look round, and what nobody must be made to wait for goes on without anybody there:
## your catch on the scales, seeds from the drawers, bread, tea, letters, the museum. Only what a person does for you waits for the person.
## What has been begun is finished: the hour is asked once, when the page opens. Nothing of it is written down, and it is the same on all computers.
const DAY := 60. # minutes of the island's hour
const DUSK := 33.
const NIGHT := 43.2
const DAWN := 57.
const KEEPERS := { # whose shop, from when to when, and which pages of theirs it is about
	thresh = {shop = "lamps", from = 0., to = 43., modes = ["goods", "brolly"], late = true,
		shut = ["등은 켜 뒀지만 장사는 끝났어요, 후후. 저울은 혼자서도 정직하니 팔 건 올려 두세요.", "오늘 치 등불은 다 재웠어요. 내일… 아니, 다음 해가 뜨면 다시 오세요."],
		out = ["지금은 산책하는 손님이에요, 저도. 물건은 가게에서 만나요.", "주인 없는 가게가 제일 재미있는 법이죠. 곧 돌아갈게요."]},
	makima = {shop = "clothes", from = 3., to = 40., modes = ["clothes"], late = true,
		shut = ["오늘 옷걸이는 쉬러 갔어요. 입어 보는 건 해가 뜨면 해요. 기다릴 수 있죠?", "계산은 끝났어요. 옷은 도망 안 가요. 제가 보고 있으니까요."],
		out = ["지금은 가게 밖이에요. 옷을 고르고 싶으면, 거기서 먼저 기다려 줄래요?", "산책 중이에요. 세 걸음만 더 하고 돌아갈게요."]},
	gwen = {shop = "clothes", from = 5., to = 42., modes = ["salon"], late = true,
		shut = ["싹둑이가 잠들었어요! 머리는 해가 뜨면 제일 먼저 해 드릴게요!", "오늘 가위질은 여기까지예요. 어두우면 앞머리가 비뚤어지거든요!"],
		out = ["지금은 바람 쐬는 중이에요! 가위는 가게에 있어요. 곧 돌아갈게요!", "가게에서 봐요! 거울이 없으면 저 너무 많이 잘라요!"]},
	valkyrie = {shop = "wood", from = 0., to = 37., modes = ["furniture", "paint"], late = true,
		shut = ["오늘 장사 끝이다. 일찍 열고 일찍 닫는다. 나무도 잔다.", "톱밥 다 쓸었다. 또 어지르지 마라. 해 뜨면 온나."],
		out = ["밖에서는 안 판다. 의자를 지고 다니나, 내가. 좀 있다 가게로 온나.", "지금은 걷는 중이다. 목공방 가 있어라. 금방 간다."]},
	hyungman = {shop = "realty", from = 4., to = 40., modes = ["house"],
		shut = ["퇴근했습니다! 집 넓히는 도장은 서랍에서 자고 있어요. 해 뜨면 출근합니다.", "마감했습니다. 아, 정말로 마감이에요. 해가 뜨면 다시 열게요."],
		out = ["잠깐 외근 중입니다! 외근이에요, 외근. 안내소에 아내가 있으니 그쪽으로 가 보세요.", "도장이 안내소에 있거든요. 금방 돌아가겠습니다!"]},
	bongmison = {shop = "realty", from = 4., to = 40., modes = ["house"],
		shut = ["오늘 상담은 끝! 꿈에서 방 하나 넓혀 보고 해 뜨면 오세요.", "장부 덮었어요. 저녁거리 정하는 게 더 급하거든요."],
		out = ["어머, 지금은 장 보는 중이에요. 상담은 안내소에서 해요!", "곧 돌아가요. 세일이 먼저 끝나면요!"]},
	dami = {shop = "", from = 0., to = 43.2, modes = ["photo"],
		shut = ["오늘 필름은 다 썼어요! 다음 첫배로 꽉 채워 올게요.", "하나, 둘… 아, 막배 시간이네요. 장사는 해 뜨면 다시 해요."],
		out = ["지금은 가방을 안 펼쳤어요. 자리에 가서 펼칠게요, 따라와요.", "걸으면서 팔면 꼭 하나씩 흘리거든요. 도착하면 보여 줄게요!"]}}
const SHOPS := {lamps = "thresh", clothes = "makima", wood = "valkyrie", realty = "hyungman", seed = "nasera", post = "jjajang"} # whose board hangs at the door
const ROTA := [["thresh"], ["makima", "gwen"], ["valkyrie"]]
var main: Node3D
var boards := {} # shop -> {n, l, was}
var tick := 0.

func _init(m: Node3D) -> void:
	main = m

## Where the island's hour stands, in minutes. Where the sky is yours to choose it goes by the sky: then it is never the wrong hour for long.
func minute() -> float:
	var t: String = main.sky.time
	if main.net.url:
		var m := fposmod(main.net.now(), Net.DAYS) / Net.DAYS * DAY
		if t == ("night" if m >= NIGHT else "dusk" if m >= DUSK else "day"):
			return m
	return {day = 8., dusk = 36., night = 50.}[t]
## Who stays open tonight.
func late() -> Array:
	var d: int = int(floor(main.net.now() / Net.DAYS)) + Days.isle(main) if main.net.url else Kst.day()
	return ROTA[posmod(d, ROTA.size())]
## They stand at the counter in the night as well, unless they have something to tell you, which waits in their own room.
func stays(who: String) -> bool:
	return main.sky.time == "night" and who in late() and KEEPERS[who].get("late", false) and minute() < DAWN and not (main.story and (main.story.running() and main.story.who == who or main.story.ready(who)))
func hours(who: String) -> bool:
	var k: Dictionary = KEEPERS[who]
	var m := minute()
	return m >= k.from and m < k.to or stays(who) or who in late() and m >= k.to and m < NIGHT
func there(who: String) -> bool:
	var q: Dictionary = main.story.nests.body(who) if main.crowd.any(func(o): return o.who == who) else {}
	if q.is_empty():
		return false
	if KEEPERS[who].shop == "": # a bag open on the ground is his shop
		var due: Array = Guests.due(who, main.sky.time)
		return due and q.p.distance_to(Vector2(due[0], due[1])) < 1.5
	return Shop.inside_at(q.p) == KEEPERS[who].shop
## "" when they sell, else "out" or "shut".
func state(who: String) -> String:
	return "" if not KEEPERS.has(who) else "shut" if not hours(who) else "" if there(who) else "out"
## For the counter: may this page of theirs open now?
func asks(who: String, mode: String) -> String:
	return state(who) if KEEPERS.has(who) and mode in KEEPERS[who].modes else ""
func word(who: String, why: String) -> String: # in their own words; the same the whole day
	var l: Array = KEEPERS[who][why]
	return l[posmod(Days.isle(main) + int(minute() / 20.), l.size())]
## Seconds until they open again; -1 when nobody can say.
func till(who: String) -> float:
	if not main.net.url:
		return -1.
	return fposmod(KEEPERS[who].from - minute(), DAY) * 60.
func again(who: String) -> String:
	if state(who) == "out":
		var s: float = main.story.days.back(who)
		return "%s 돌아와요" % Year.long(s) if s > 60. else "곧 돌아와요"
	var s := till(who)
	return "해가 뜨면 열어요" if s < 0. or main.sky.time != "night" and s > 1500. and not main.net.url else "%s 다시 열어요" % Year.long(s)
## Nobody at the counter for a thing that is taken off the shelf: what you are told.
func note(shop: String) -> String:
	var who: String = SHOPS[shop]
	var name: String = main.hud.NAMES_.get(who, who)
	return "%s 잠깐 나갔어요. %s" % [Talk.topic(name), again(who)] if state(who) == "out" else "오늘 장사는 끝났어요. %s" % again(who)
## On the door and beside its name: "", 외출 중, 장사 끝.
func plate(shop: String) -> String:
	if not SHOPS.has(shop):
		return ""
	var who: String = SHOPS[shop]
	if not KEEPERS.has(who): # seeds and letters need nobody; but you may like to know
		return "잠깐 외출" if main.story.days.place(who).begins_with("out:") else ""
	if shop == "realty" and state(who) == "out" and state("bongmison") == "":
		return ""
	return {out = "잠깐 외출", shut = "장사 끝"}.get(state(who), "")
## For the notebook: their hours, as they stand on the clock every hour.
func brief(who: String) -> String:
	if not KEEPERS.has(who):
		return ""
	return " · 매시 %d~%d분" % [KEEPERS[who].from, KEEPERS[who].to] if main.net.url else " · 낮과 노을"
func line(who: String) -> String: # and how it stands now
	if not KEEPERS.has(who):
		return ""
	if stays(who):
		return "오늘 밤은 늦게까지 가게에 있어요"
	var s := state(who)
	return ("잠깐 나왔어요. " if s == "out" else "장사는 끝났어요. ") + again(who) if s else "지금 장사하고 있어요" + (". 오늘 밤은 늦게까지 열어요" if who in late() else "")
func tonight() -> String:
	return "오늘 밤은 %s 늦게까지 열어요" % Talk.subject(Shop.ROOMS[KEEPERS[late()[0]].shop].name)

# ---- the boards at the doors
func step(dt: float) -> void:
	tick -= dt
	if tick > 0.:
		return
	tick = .7
	if main.shop.inside():
		return
	for d in main.shop.doors:
		if not SHOPS.has(d.id):
			continue
		var far: bool = d.out.distance_to(main.P.p) > 45.
		if not boards.has(d.id):
			if far:
				continue
			boards[d.id] = _board(d)
		var b: Dictionary = boards[d.id]
		b.n.visible = not far
		var s: String = plate(d.id)
		if b.was != s:
			b.was = s
			b.l.text = s if s else "열었어요"
			b.l.modulate = Color("#8a5a32") if s == "잠깐 외출" else Color("#6b6a72") if s else Color("#2f6f68")
func _board(d: Dictionary) -> Dictionary:
	var n := Node3D.new()
	var leaf: Array = Days.WAYS.get("leaf", {}).get(d.id, [1.44, .2])
	var way := Vector2(sin(d.a), cos(d.a))
	var p: Vector2 = d.p - way * (float(leaf[0]) - .035) - Vector2(way.y, -way.x) * .1 # clear of the knob
	n.position = Vector3(p.x, Place.walk_y(d.out.x, d.out.y) + float(leaf[1]) + 1.02, p.y)
	n.rotation.y = d.a
	n.scale = Vector3(1.42, 1.42, 1.)
	var put := func(size: Vector3, at: Vector3, c: Color, turn := 0.) -> void:
		var o := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		o.mesh = b
		o.material_override = Frames._mat(c, .85)
		o.position = at
		o.rotation.z = turn
		n.add_child(o)
	put.call(Vector3(.46, .17, .022), Vector3.ZERO, Color("#f1e6cc"))
	for y in [-.085, .085]:
		put.call(Vector3(.48, .016, .03), Vector3(0, y, 0), Color("#8a6242"))
	for x in [-.232, .232]:
		put.call(Vector3(.016, .17, .03), Vector3(x, 0, 0), Color("#8a6242"))
		put.call(Vector3(.008, .2, .008), Vector3(x * .5, .165, .0), Color("#6d5136"), signf(x) * .62)
	var l := Label3D.new()
	l.font = main.hud.ui
	l.font_size = 56
	l.pixel_size = .0019
	l.outline_size = 0
	l.double_sided = false
	l.position.z = .0125
	n.add_child(l)
	main.add_child(n)
	return {n = n, l = l, was = "?"}
