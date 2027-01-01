class_name Supper extends RefCounted
## One bowl of carrot soup, for two: from your own bed of carrots to your own pot at home, and with it to 몽글's mat beside the pasture.
## It is the smallest round in which cooking and remembering meet. Nothing is won by it. The soup is gone, and the evening written down, in one and the
## same moment, when both of you have eaten: whoever only said yes, or left half way, still has the soup and has eaten nothing.
## The record: r.supper = {n: how often, day: the last time, pick: 0 or 1, of the first time}
const FROM := 14
const WHO := "mongeul"
const MAT := Vector2(-63., 27.) # beside the pasture, clear of every road the neighbours walk
const FACE := PI / 2. # the mat's own turn: you both look west, over the sheep
const TITLE := "당근 수프 한 그릇"
const ASK := "당근 수프 끓였는데, 같이 먹을래?"
const AFTER := ["꼬마가 당근 꼭지를 베고 자더라. 아까워서 안 먹은 건지, 까먹은 건지.", "그 반 숟갈 말이야. 자려는데 또 생각났어. 반인데 오래가."]
const AGAIN := ["또 끓였어? 꼬마가 먼저 알겠다.", "오늘은 반 숟갈 안 나눠도 되겠다. …아니, 나누자."]
const MORE := [["양들은 왜 수프를 안 끓일까. 풀이 이미 다 돼 있어서 그런가.", "잘 먹었어. 하품 나온다. 맛있었다는 뜻이야."], ["구름도 국물 같아. 저기 건더기 하나.", "잘 먹었어. 배가 부르면 모자가 무거워."], ["오늘 건 조금 더 달다. 땅이 기분 좋았나 봐.", "잘 먹었어. 그릇이 비니까 하늘이 비치네."]]
var main: Node3D
var s: Story
var on := false
var bowls: Array[Node3D] = []
var mat: Node3D
var tray: Node3D

func _init(story: Story) -> void:
	s = story
	main = s.main
	mat = _node("picnic", MAT, .0)
	tray = _node("lowtray", at(0., -.42), .02)
	Place.put_solid(tray, [at(0., -.42).x, at(0., -.42).y, .34, 0., 0.])
func at(x: float, z: float) -> Vector2: # on the mat, by its own measure
	return MAT + Vector2(x, z).rotated(-FACE)
func _node(k: String, p: Vector2, up: float) -> Node3D:
	var n := Goods.make(k)
	main.add_child(n)
	n.position = Vector3(p.x, Place.walk_y(p.x, p.y) + up, p.y)
	n.rotation.y = FACE
	return n
func has() -> bool:
	return main.bond.all().has(WHO) and main.bond.all()[WHO].has("supper")
static func clean(o) -> Dictionary:
	var n := {n = 0, day = -1, pick = -1}
	if o is Dictionary:
		for k in n:
			if o.get(k) is float or o.get(k) is int:
				n[k] = int(o[k])
	if n.n < 1 or n.day < 0 or not n.pick in [0, 1]:
		return {n = 0, day = -1, pick = -1}
	return n
func times() -> int:
	return int(main.bond.all()[WHO].supper.n) if has() else 0
func soup() -> bool:
	return main.play.have("soup") > 0
## Out by her sheep, in the light, with no rain in the bowl; and nothing of her own that comes first.
func may(who: String) -> bool:
	return who == WHO and not s.running() and soup() and main.bond.met(WHO) and int(main.bond.of(WHO).n) >= FROM and not main.shop.inside() and main.sky.time != "night" and main.sky.weather == "clear" \
		and s.mongeul().p.distance_to(Story.HOME) < 1. and s.visit.stage == "" and not s.visit.shown and not s.hung and s.ready(WHO) == 0 and not s.coda(WHO) and not main.haul.busy() and (not has() or int(main.bond.of(WHO).supper.day) != Purse.day())
func asks(who: String) -> Array:
	return [[ASK, "supper"]] if may(who) else []
func opening(who: String) -> Array:
	if who != WHO or not has() or main.bond.of(WHO).said.has("supper") or Purse.day() <= int(main.bond.of(WHO).supper.day) or int(main.bond.of(WHO).supper.n) != 1:
		return []
	return ["supper", [AFTER[int(main.bond.of(WHO).supper.pick)]]]
func begin(who: String) -> void:
	if not may(who):
		return
	main.end_talk()
	on = true
	s.who = WHO
	s.step_ = 0
	s.run += 1
	s.mode = ""
	s.her().secret = true
	_eat(s.run)
func _eat(r: int) -> void:
	var first := times() == 0
	var f: Figure = s.her().fig
	if first:
		await s.say(["…당근 냄새. 양들이 먼저 알았어.", "저기 돗자리 있지. 거기서 먹자. 안 흘리면 돼. 흘려도 돼."])
	else:
		await s.say([AGAIN[int(main.bond.of(WHO).supper.pick)], "돗자리 털어 뒀어. 가자."])
	s.shut()
	var n := Goods.make("carrotsoup")
	main.P.fig.give_prop(n)
	await s.to(at(-.62, .78), 1.7)
	s.turn_to(at(0., -.42))
	await s.press("수프 내려놓기", func(): return main.P.p.distance_to(at(0., -.42)) < 1.5 and soup())
	main.face(main.P, at(0., -.42))
	await s.hands("plant")
	main.P.fig.give_prop(null)
	for x in [-.17, .2]:
		bowls.append(_node("carrotsoup", at(x, -.36), .235))
	s.quiet()
	s._sit(s.her(), at(-.62, .28), FACE + PI, "hug")
	s.you_sit(at(.62, .28), FACE + PI)
	await s.wait(1.4)
	await s.say(["잘 먹겠습니다. 너한테 한 말이야. 당근한테도."])
	s.quiet()
	for b in bowls:
		b.visible = false
	f.hold_cup(true, "carrotsoup")
	main.P.fig.hold_cup(true, "carrotsoup")
	main.tea = 2 # both hands are taken (main.gd)
	await s.wait(1.)
	f.clip = "sip"
	await s.wait(1.2)
	main.P.fig.clip = "sip"
	await s.wait(.9) # she has swallowed hers, and then you yours: it is in the eyes
	f.smile = 3.
	await s.wait(1.2)
	main.P.fig.smile = 2.5
	await s.wait(.7)
	var a := int(main.bond.of(WHO).supper.pick) if not first else 0
	if first:
		await s.say(["…달다. 땅속에서 사흘 동안 달아졌나 봐.", "양들은 풀만 먹는데도 푹신하잖아. 나는 이거 먹고 푹신해질래."])
		a = await s.ask("꼬마 몫도 남겨 두자.", "마지막 한 숟갈은 네가 먹어.")
		s.quiet()
		f.clip = "sip"
		await s.wait(2.1)
		f.smile = 2.5
		await s.wait(.9)
		await s.say(["응. 당근 꼭지. 울타리에 걸어 둘게. 냄새로 알 거야."] if a == 0 else ["…둘로 나누자. 반 숟갈씩.", "숟갈은 반으로 안 나눠지는데, 수프는 나눠지네."])
		await s.say(["배부르면 하품이 커져. 봐.", "그릇은 내가 씻을게. 너는 하늘이나 봐."])
	else:
		await s.say(MORE[times() % MORE.size()])
	_finish(r, a)
func _finish(r: int, pick: int) -> void:
	if r != s.run or not on:
		return
	if not soup(): # it went elsewhere meanwhile: then this was no supper
		s.stop()
		return
	main.purse.use("soup", 1)
	main.bond.of(WHO).supper = {n = times() + 1, day = Purse.day(), pick = pick if times() == 0 else int(main.bond.of(WHO).supper.pick)}
	main.end_talk()
	main.keep()
	main.toast("몽글과 함께 · " + TITLE)
	main.hud.heart(s.her().fig)
	_clear()
	on = false
	if main.P.act == "sit": # stay as long as you like
		main.P.goal = null
	s._stand(s.her(), at(-.62, .78), FACE)
	s.go_home()
func _clear() -> void:
	for b in bowls:
		b.queue_free()
	bowls = []
	main.P.fig.give_prop(null)
	main.P.fig.hold_cup(false)
	main.tea = 0
	s.mongeul().fig.hold_cup(false)
func stop() -> void:
	if on:
		on = false
		_clear()
func step(_dt: float) -> void:
	if on and (main.title.visible or main.shop.inside() or main.P.p.distance_to(MAT) > 26.): # you have gone, and the soup with you
		s.stop()
