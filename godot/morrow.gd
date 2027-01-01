class_name Morrow extends RefCounted
## The day after (design papers 39, 40): what is left standing where something was celebrated, for everybody alike, and one neighbour besides the host who remembers that you were there.
## The leavings go by the calendar alone, so whoever missed it can see that there was something. A neighbour speaks only of what is written down in your own book: nobody who was not there is told that they were.
const PAIL := Vector2(23.6, 13.9)
var main: Node3D
var left := {} # which -> what stands there: [the thing, where]
var beat := 1.

func _init(m: Node3D) -> void:
	main = m
static func cake() -> Array: # whose day it was
	return Year.born(Kst.day() - 1) if Year.born(Kst.day()).is_empty() else []
func pail() -> bool: # the last evening over the bay was yesterday's (moshi-server/src/shared.ts: until the sixteenth of August; its plan speaks of next year by now)
	return main.shared.plan.has("lights") and Kst.day() == Kst.number(Kst.date().year, 8, 17)
func step(dt: float) -> void:
	beat += dt
	if beat < 1.:
		return
	beat = fmod(beat, 1.)
	_stand("cake", not cake().is_empty() and main.feast.n == null, Feast.AT, 26.)
	_stand("pail", pail() and main.lights.n == null, PAIL, 22.)
## Set out or cleared away only while you are not near; and what is laid while the game starts is simply there.
func _stand(k: String, yes: bool, at: Vector2, far: float) -> void:
	if left.has(k) == yes or main.started and not main.shop.inside() and main.P.p.distance_to(at) < far:
		return
	if not yes:
		left[k].queue_free()
		left.erase(k)
		Place.drop_solid("morrow" + k)
		return
	var n := Node3D.new()
	main.add_child(n)
	n.position = Vector3(at.x, Place.walk_y(at.x, at.y), at.y)
	left[k] = n
	if k == "pail":
		n.add_child(Goods.make("lightpail"))
		Place.put_solid("morrowpail", [at.x, at.y, .24, 0., 0.])
		return
	n.rotation.y = Feast.FACE
	n.add_child(Goods.make("feasttable"))
	var top := Goods.make("feastover")
	top.position.y = Feast.TOP
	n.add_child(top)
	var l := cake()
	for i in l.size(): # their candles, laid side by side
		var c := Goods.make("feastcandle")
		c.position = Vector3(.02 + i * .035, Feast.TOP + .011, .2 + i * .01)
		c.rotation = Vector3(PI / 2, .5 + i * .3, 0)
		n.add_child(c)
	Place.put_solid("morrowcake", [at.x, at.y, .68, 0., 0.])
func at() -> String:
	if main.shop.inside():
		return ""
	return "cake" if left.has("cake") and main.P.p.distance_to(Feast.AT) < 1.75 else "pail" if left.has("pail") and main.P.p.distance_to(PAIL) < 1.3 else ""
func offer() -> Array:
	return {"cake": ["morrow", "치우다 만 탁자 보기"], "pail": ["morrow", "물통 들여다보기"]}.get(at(), [])
func pressed() -> void:
	var k := at()
	if k == "":
		return
	main.stop()
	main.face(main.P, Feast.AT if k == "cake" else PAIL)
	main.play._work("peep", func(): main.toast(_seen(k)), .6)
func _seen(k: String) -> String:
	if k == "pail":
		return "타고 남은 통이 세 개. 하나는 아직 귤빛이에요" if not _lights() else "어젯밤 하늘에 올라갔던 통이에요. 이제 바닷물에 식었어요"
	var l: Array = cake()
	var mine: Array = l.filter(func(w): return _lit(w))
	return "내가 불을 켠 초가 눕혀져 있어요" if mine else "내 초가 눕혀져 있어요. 그을음이 조금 묻었어요" if main.me.who in l else "부스러기를 보니 딸기 케이크였나 봐요"

# ---- who remembers
func _deeds() -> Dictionary:
	return main.purse.mine().get("deeds", {})
func _lit(w: String) -> bool: # you, their candle, that day
	return main.purse.mine().get("feast", {}).get(str(Kst.date(Kst.day() - 1).year), {}).has(w)
func _lights() -> bool:
	return _deeds().keys().any(func(id): return str(id).begins_with("lights-%d-" % (Kst.day() - 1)))
## The host has a word of their own for it (hearth, spring, lights, harvest, letters); this is somebody else who saw you.
func _was(who: String) -> Array: # the lines, if you were there yesterday
	var y := Kst.day() - 1
	match who:
		"frieren":
			var l: Array = Year.born(y)
			if main.me.who in l and _lit("said"):
				return ["어제 생일이었지. 딸기는 내가 골랐어.", "제일 빨간 건 {me} 쪽으로 돌려 놨는데. 봤으면 됐고."]
			for w in l:
				if _lit(w):
					return ["어제 %s 초에 불 켜 줬지. 고마워." % main.NAMES[w], "빵집에서도 그 불빛은 보였거든."]
		"himmel": # the kitchen is in his bakery
			var l: Array = _deeds().keys().filter(func(id): return (id.begins_with("meal-") or id.begins_with("plate-")) and int(_deeds()[id].get("day", -1)) == y)
			if l:
				var with: Array = l.reduce(func(a, id): return a + _deeds()[id].with.filter(func(w): return not w in a), [])
				if with:
					return ["어제 우리 빵집 상에 그릇이 나란히 놓여 있던데. %s 먹었지?" % Talk.with(", ".join(with.slice(0, 2).map(func(w): return main.NAMES.get(w, w)))), "냄새가 오븐을 이겼어. 용사로서 인정할 수밖에!"]
				return ["어제 우리 빵집 상에 빈 그릇이 하나 있던데. {me}였지?", "바닥까지 깨끗하더라. 그런 그릇은 씻기도 즐거워!"]
		"hyungman":
			var q: Dictionary = main.shared.was.get(Hearth.KIND, {})
			if q and q.day == y and Shared.part(q, main.me.who) in ["warm", "kept"]:
				return ["어젯밤 수프, 저도 옆에서 두 그릇 먹었습니다!", "우리 집사람이 {me} 씨 그릇은 닦을 것도 없더라던데요."]
		"danchu":
			var r: Dictionary = _deeds().get(FoldPage.id(), {})
			if int(r.get("day", -1)) == y:
				return ["빨랫줄 손수건, 어제 새로 걸린 거 봤어요!", "바늘구멍이 하나도 없던데요? 세 번 봤어요, 세 번!"]
		"dami":
			if main.purse.mine().get("snaps", []).any(func(s): return s is Dictionary and int(s.get("d", -1)) == y):
				return ["어제 찍었죠? 손가락에 셔터 자국이 있어요.", "그게 지워지기 전에 또 찍으면 그때부터 사진사예요."]
		"gabung":
			if _lights():
				return ["어젯밤 바다를 봤나? 등대보다 밝은 게 떴네!", "자네가 올려다보는 것도 여기서 다 보였지! 경례까지 할 뻔했네!"]
		"bongmison":
			var r: Dictionary = _deeds().get(Harvest.id(main.me.who, Kst.date(y).year), {})
			if int(r.get("day", -1)) == y:
				return ["어제 걸린 채소 그림 봤어요! {me} 씨 거죠?", "그 이름 부르면서 장을 보니까 숨이 다 차던데요!"]
		"jjajang":
			if main.letters.posted(y):
				return ["어제 맡기신 편지, 제가 날랐습니다!", "모서리가 열려 있어서 품에 안고 뛰었습니다! 안은 안 봤습니다!"]
	return []
func opening(who: String) -> Array:
	var id := "morrow%d" % (Kst.day() - 1)
	if main.bond.of(who).said.has(id):
		return []
	var l := _was(who)
	return [id, l.map(func(s): return s.replace("{me}", main.bond.me()))] if l else []
