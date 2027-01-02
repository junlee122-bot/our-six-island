class_name Glint extends RefCounted
## 담이 and a light nobody has prepared (design paper 54). On some rainy days there is a while in which the lit window of the tea house lies on the wet ground outside: they come over from the
## square, take the camera up, and take it down again. Nothing is pressed, nothing is kept: no picture, no page of an album, and nobody is asked to step aside. If a cloud is there first, that is the end of it too.
## They never go in, so they know nothing of what is done or said inside. All by the island's clock, as every other errand (days.gd), so that everybody sees the same.
const WHO := "dami"
const FROM := 300. # seconds into the day: long after the first boat, and back before the second thing of the day
const LONG := [115., 95.] # at each of the two places, the way there and all
const SPOT := [[26.75, -40.97, -1.75, ""], [26.95, -41.35, -1.85, ""]] # behind the tea cart, under its awning, and half a step aside
## In one hour the light comes, in the next a cloud is there first. Days._fair knows them as the other errands.
const STOPS := [
	{who = WHO, id = "g0.0", at = SPOT[0], say = ["한 발만 왼… 아, 오늘은 제가 움직일게요.", "창이 땅에도 하나 있네요. 저쪽이 더 노래요."], talk = ["쉿, 아니, 말해도 돼요. 빛은 귀가 없거든요.", "비 오는 날엔 창 불빛이 땅에 한 번 더 켜져요. 그거 보러 왔어요."]},
	{who = WHO, id = "g0.1", at = SPOT[1], say = ["오늘은 제가 먼저 비켰어요. 빛이 지나가게요.", "오늘은 제가 먼저 비켰어요. 빛이 지나가게요."], talk = ["제 그림자가 걸려서요. 반 발짝 비켰더니 빛이 여기까지 왔어요.", "안 눌렀어요. 들었다가 그냥 봤어요."]},
	{who = WHO, id = "g1.0", at = SPOT[0], say = ["한 발만 왼… 아, 오늘은 제가 움직일게요.", "구름이 더 빠를까요, 제가 더 빠를까요."], talk = ["쉿, 아니, 말해도 돼요. 빛은 귀가 없거든요.", "비 오는 날엔 창 불빛이 땅에 한 번 더 켜져요. 그거 보러 왔어요."]},
	{who = WHO, id = "g1.1", at = SPOT[1], say = ["오늘은 몇 시쯤 비가 밝아지는지만 알았어요. 그거면 돼요.", "오늘은 몇 시쯤 비가 밝아지는지만 알았어요. 그거면 돼요."], talk = ["방금 구름이 덮었어요. 그래서 내렸어요.", "괜찮아요. 비가 몇 시쯤 밝아지는지는 알았거든요."]}]
## Out and up, and down again before anything is pressed: [which movement, from when, in seconds before the end of the stop]
const UP := [[["cam_out", 46.], ["cam_look", 45.], ["cam_away", 31.], ["", 30.]], [["cam_out", 58.], ["cam_look", 57.], ["cam_away", 34.], ["", 33.]], [["cam_out", 58.], ["cam_look", 57.], ["cam_away", 49.], ["", 48.]]]
## On another day, to somebody who stood there with them.
const TOLD := ["지난 비에 찻집 앞에서 만났죠? 그 뒤로 비켜 달라는 말을 한 번 덜 했어요.", "지난번에 구름이 먼저 온 날이요. 그 시간쯤 되면 저 혼자 하늘을 봐요. 습관이 하나 늘었어요."]
const ASKS := [["사진 찍었어?", "안 찍었어요. 들었다가 내렸어요. 눈으로 본 건 현상도 필요 없고요."], ["안에 누구 있어?", "글쎄요, 저는 내내 밖에 있었어요. 제가 본 건 땅에 비친 창까지예요."]]
const PACK := 45. # before night, in seconds: no new picture is begun, and the camera goes into its bag
const BOAT := "막배 시간이네요. 빛은 두고, 카메라부터 넣을게요."
var days: Days
var told := -1

func _init(d: Days) -> void:
	days = d
## Which of the stops it is now, "" for none.
func stop(u: float) -> String:
	var main = days.main
	if u < FROM or u >= FROM + LONG[0] + LONG[1] or main.sky.time != "day" or main.sky.weather != "rain" or main.net.url != "" and Net.sky(main.net.now())[1] != "rain" or posmod(days.town.round_(), 2):
		return ""
	return "g%d.%d" % [posmod(days.town.round_() / 2, 2), int(u >= FROM + LONG[0])]
static func has(node) -> bool: # are they at one of them?
	return node is String and node.begins_with("out:g")
## They stand there, with nobody's umbrella in the picture: the awning of the tea cart keeps the rain off.
func there() -> bool:
	return has(days.s.nests.body(WHO).get("node", "")) and not days.going.has(WHO)
## What the hands are at, for guests.gd; "" for nothing.
func hands() -> String:
	var u := days.since()
	var k := stop(u)
	if k == "" or not there():
		return ""
	var b := int(k[3])
	var left: float = FROM + LONG[0] + (LONG[1] if b else 0.) - u
	var now := ""
	for o in UP[0 if b == 0 else 1 + int(k[1])]:
		if left <= o[1]:
			now = o[0]
	return now
## Towards the last boat. Alone there is no clock, and night comes when you say so.
func packs() -> bool:
	return days.main.sky.time == "dusk" and days.life.spare() < PACK
func step() -> void:
	if packs() and told != days.town.round_():
		var q: Dictionary = days.s.nests.body(WHO)
		if q and q.fig.root.visible and not days.going.has(WHO) and not days.main.ledger.lives(WHO) and q.p.distance_to(days.main.P.p) < 9. and not days.main.talking:
			told = days.town.round_()
			days.main.hud.bubble(WHO, BOAT)

func opening(who: String) -> Array:
	if who != WHO:
		return []
	var said: Dictionary = days.main.bond.of(WHO).said
	if there():
		said.glint_at = int(days.s.nests.body(WHO).node[5]) # which of the two they stood in together
		return ["glint", _so_far(Days._fair(days.s.nests.body(WHO).node).talk)] if int(said.get("glint", -1)) != Purse.day() else []
	var d := int(said.get("glint", -1))
	return ["glint_told", [TOLD[clampi(int(said.get("glint_at", 0)), 0, 1)]]] if d >= 0 and d < Purse.day() and int(said.get("glint_told", -1)) < d else []
## How far they are with it: 0 they only stand there, 1 it is held up, 2 it is down again. Nobody says what they have not done yet.
func far() -> int:
	var u := days.since()
	var k := stop(u)
	if k == "" or not there():
		return 0
	var b := int(k[3])
	var left: float = FROM + LONG[0] + (LONG[1] if b else 0.) - u
	var l: Array = UP[0 if b == 0 else 1 + int(k[1])]
	return 0 if left > l[0][1] and b == 0 else 2 if left <= l[2][1] or left > l[0][1] else 1
func _so_far(l: Array) -> Array: # the second of two lines is about having looked; before that there is only the first
	var i := int(str(days.s.nests.body(WHO).node)[-1])
	return l if i == 0 or far() == 2 and FROM + LONG[0] + LONG[1] - days.since() <= UP[1 + int(stop(days.since())[1])][2][1] else [EARLY]
const EARLY := "빛이 조금 옮겨 갔어요. 저도 반 발짝 따라왔고요."
const NOT_YET := ["아직이요. 어쩌면 안 꺼낼지도 몰라요. 눈으로 보는 게 먼저라서요.", "지금 들고만 있어요. 누를지는 저도 아직 몰라요."]
func asks(who: String) -> Array:
	return [0, 1].map(func(i): return [ASKS[i][0], "glint_%d" % i]) if who == WHO and there() else []
func answer(k: String) -> void:
	days.main.show_lines([NOT_YET[far()] if k[-1] == "0" and far() < 2 else ASKS[int(k[-1])][1]], days.main.end_talk)
