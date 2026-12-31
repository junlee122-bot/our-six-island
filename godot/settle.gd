class_name Settle extends RefCounted
## 뚜깡 and 차롱 come to live here (design paper 35): only on an island that began with eight, and only when the island's own book says so (ledger.ts).
## Until then they go home with the last boat, and the room behind their work stands empty. First the two of you do one thing that needs a night: embers
## laid under ash, tea that draws until morning. On another day you may say it; then a flag goes up on the model of the island; and the next day
## on which somebody is here their things come with the first boat. The chapters that are played in those rooms open then, each friend's own as ever.
## The record: r.stay = {did: the day of it, pick: 0 or 1, word: the day they said yes to you, flag: the day you put up the flag}
const FROM := 30 # as near as the second chapter, which must be over; the island looks for itself
const WHO := ["ttukkang", "charong"]
const AT := {ttukkang = Vector2(36.72, -40.16), charong = Vector2(3.85, .06)} # where you stand; 차롱's within the tea house
const POT := Vector2(37.62, -40.52) # the clay hearth, beside the mouth of the forge
const HEARTH := Vector2(36.45, -40.1) # where its light hangs (land.json, lamps)
const JAR := Vector3(4.77, .9, -.04) # on the cupboard of the tea house
const NAME := {ttukkang = "묻어 둔 불씨", charong = "하룻밤 우리는 차"}
const ASK := {ttukkang = "벌써 불 꺼?", charong = "그 빈 유리병은 뭐야?"}
const HOME := {ttukkang = "밤에도 불 옆에 있으면 되잖아.", charong = "그럼 밤에도 여기 있으면 되잖아."}
const YES := {ttukkang = ["여기서 자라고? …배 시간 안 보고?", "뒤에 빈방 하나 있긴 해. 벽 하나가 화덕이랑 붙어서 밤새 따뜻해.", "집 안내소에 섬 모형 있지. 대장간에 깃발 하나 세워 줘. 다음 첫배에 망치 싣고 올게. 다는 아니고. …다."],
	charong = ["밤에 여기요? …물 끓는 소리를 끝까지 들어 본 적이 없긴 해요. 늘 막배가 먼저 불렀거든요.", "찻방 안쪽에 빈방이 하나 있어요. 벽 하나가 다 찬장이에요. 비어 있어서 자꾸 눈이 가요.", "집 안내소 섬 모형에서 찻집에 깃발을 세워 줄래요? 다음 첫배에 잔부터 싸 올게요. 풀지는… 와서 생각할게요."]}
## The day after what you did together.
const NEXT := {ttukkang = ["살아 있었어. 콩알만 하게. 이불 걷으니까 눈부터 뜨더라.", "살아 있었어. 구멍으로 빨간 눈 하나가 나를 보더라. 안 자고 기다렸나 봐."],
	charong = ["밤새 진해졌어요. 제가 없는 동안 할 일을 다 해 놨더라고요.", "꽃잎 둘이 아침에 붙어 있었어요. 밤에 무슨 이야기를 했을까요. 저만 몰라요."]}
## And when they live here: to whoever put up the flag, to whoever did that one thing with them, and to whoever only knows them.
const FLAG := {ttukkang = ["깃발, 너지. …나 이제 배 시간 안 봐.", "밤에 불 안 꺼도 돼. 처음이야, 그런 거."], charong = ["어서 와요. 이제 제가 늘 먼저 와 있을 거예요.", "깃발 고마워요. 잔은 하나도 안 깨졌어요. 여러 번 싸 봐서 잘 싸거든요."]}
const DID := {ttukkang = [["나 이제 여기 살아. 대장간 뒷방.", "그 불씨 있지. 이제 이불 안 덮어도 돼. 내가 옆에 있으니까."], ["나 이제 여기 살아. 대장간 뒷방.", "그 숨구멍 있지. 이제 밤에 내가 들여다볼 수 있어."]],
	charong = [["저 이제 여기 살아요. 찻방 안쪽 작은 문이요.", "그 진한 차, 이제 밤에 같이 마실 수 있어요. 할 이야기 있을 때 와요."], ["저 이제 여기 살아요. 찻방 안쪽 작은 문이요.", "그 꽃잎 둘이 밤에 뭐 하는지, 이제 볼 수 있어요. 보면 알려 줄게요. 안 알려 줄 수도 있고요."]]}
const KNOWN := {ttukkang = ["나 이제 여기 살아. 대장간 뒷방. 짐은 망치뿐이야. …무거웠어."], charong = ["저 이제 여기 살아요. 찻방 안쪽 작은 문이요. 밤에도 물은 올려 둘게요."]}
const SETTLED := {ttukkang = "첫날 밤에 문 고치러 나갈 뻔… 아니. 산책. 산책 나갈 뻔했어.", charong = "첫날 밤에 물 끓는 소리를 끝까지 들었어요. 끝에 ‘툭’ 하더라고요. 여태 몰랐어요."}
## On the model of the island: where the flag goes, and what is said of it.
const MODEL := {ttukkang = Vector2(2.93, .62), charong = Vector2(2.66, .66)}
const PLACE := {ttukkang = "대장간", charong = "찻집"}
var main: Node3D
var s: Story
var on := "" # with whom, just now
var here: Array[Node3D] = [] # what stands about because of all this
var pot: Node3D
var jar: Node3D
var shut: Node3D # the iron leaves before the forge, on nights when nobody is there
var key := "?"
var told := {} # who -> the day the first light was seen

func _init(story: Story) -> void:
	s = story
	main = s.main
func has(who: String) -> bool:
	return main.bond.all().has(who) and main.bond.all()[who].has("stay")
func rec(who: String) -> Dictionary:
	var r: Dictionary = main.bond.of(who)
	if not r.has("stay"):
		r.stay = clean(null)
	return r.stay
static func clean(o) -> Dictionary:
	var n := {did = -1, pick = -1, word = -1, flag = -1}
	if o is Dictionary:
		for k in n:
			if o.get(k) is float or o.get(k) is int:
				n[k] = int(o[k])
		if n.did < 0 or not n.pick in [0, 1]:
			n = {did = -1, pick = -1, word = -1, flag = -1}
	return n
func did(who: String) -> bool:
	return has(who) and int(rec(who).did) >= 0
func lives(who: String) -> bool:
	return main.ledger.few() and main.ledger.lives(who)
func expected(who: String) -> bool:
	return main.ledger.coming.get("folk", "") == who
func open(who: String) -> bool: # there is still something to be done about it
	return who in WHO and main.ledger.few() and not lives(who) and not expected(who) and main.bond.met(who)

# ---- what you may say, and what they say
func with_them(who: String) -> bool:
	var q := s.tales.body(who)
	return main.sky.time != "night" and not main.story.days.going.has(who) and (main.shop.id == "tea" and Shop.inside_at(q.p) == "tea" if who == "charong" else not main.shop.inside() and q.p.distance_to(AT.ttukkang) < 9.)
func may_do(who: String) -> bool:
	return open(who) and not s.running() and not did(who) and int(main.bond.of(who).n) >= FROM and s.has(who) and int(s.rec(who).done) >= 2 and Purse.day() > int(s.rec(who).day) and with_them(who)
func may_ask(who: String) -> bool:
	return open(who) and did(who) and Purse.day() > int(rec(who).did) and int(main.bond.of(who).n) >= FROM and int(rec(who).word) < 0
func asks(who: String) -> Array:
	return [[HOME[who], "settle_home"]] if may_ask(who) else [[ASK[who], "settle_do"]] if may_do(who) else []
## For Bond.opening.
func opening(who: String) -> Array:
	if not who in WHO or not main.ledger.few() or not main.bond.met(who):
		return []
	var said: Dictionary = main.bond.of(who).said
	if lives(who) and not said.has("moved"):
		var r := rec(who) if has(who) else clean(null)
		return ["moved", FLAG[who] if int(r.flag) >= 0 else DID[who][int(r.pick)] if int(r.did) >= 0 else KNOWN[who]]
	if lives(who) and not said.has("settled") and Purse.day() > int(said.moved) and main.ledger.day - main.ledger.since(who) in [1, 2, 3]:
		return ["settled", [SETTLED[who]]]
	if did(who) and not lives(who) and Purse.day() > int(rec(who).did) and not said.has("kept"):
		return ["kept", [NEXT[who][int(rec(who).pick)]]]
	return []
func answer(k: String) -> void:
	var who: String = main.mate.get("who", "")
	if k == "settle_do" and may_do(who):
		_begin(who)
	elif k == "settle_home" and may_ask(who):
		main.show_lines(YES[who], func():
			rec(who).word = Purse.day()
			main.end_talk()
			main.keep()
			main.toast("집 안내소의 섬 모형에서 깃발을 세워요"))

# ---- what needs a night
func _begin(who: String) -> void:
	main.end_talk()
	on = who
	s.who = who
	s.step_ = 0
	s.run += 1
	s.mode = ""
	s.her().secret = true
	if who == "ttukkang":
		s.tales._down(s.her().fig)
		_embers(s.run)
	else:
		_brew(s.run)
func _embers(r: int) -> void:
	await s.say(["막배 시간엔 불을 꺼야 돼. 아무도 없는데 불만 있으면 안 되잖아.", "그래서 아침마다 처음부터야. 불도, 나도."])
	s.shut()
	await s.to(AT.ttukkang + Vector2(-.35, .1), 1.5)
	s.turn_to(POT)
	_put_pot("emberpot")
	await s.press("화로 들여다보기", func(): return main.P.p.distance_to(POT) < 1.5)
	main.face(main.P, POT)
	await s.hands("peep")
	s.turn_to(main.P.p)
	await s.say(["숯 세 개만 남겨 볼까 해. 재로 덮어서. 이불이지, 이불.", "혼자 하면 자꾸 들춰 보게 돼서. …네가 덮어."])
	var a: int = await s.ask("두껍게 덮어 주자.", "숨구멍 하나 남기자.")
	s.quiet()
	s.turn_to(POT)
	main.face(main.P, POT)
	await s.hands("plant")
	_put_pot(["emberash", "emberhole"][a])
	await s.wait(.7)
	s.turn_to(main.P.p)
	await s.say([["두꺼운 거 좋지. 나도 이불은 두 장이야.", "숨구멍. …그래. 자는 것도 숨은 쉬어야지."][a], "내일 아침에 보자. 살아 있으면 손 들어. …불한테 한 말이야."])
	_finish(r, a)
func _brew(r: int) -> void:
	await s.say(["찬물에 밤새 우리는 차가 있대요. 급하지 않은 차요.", "저는 막배를 타니까 한 번도 못 해 봤어요. 병만 사 두고요."])
	s.shut()
	await s.to(Shop.base("tea") + Tales.BY, 1.4)
	s.turn_to(Shop.base("tea") + Vector2(JAR.x, JAR.z))
	await s.press("유리병에 찻잎 넣기", func(): return main.P.p.distance_to(Shop.base("tea") + AT.charong) < 1.1)
	main.face(main.P, Shop.base("tea") + Vector2(JAR.x, JAR.z))
	await s.hands("drawer")
	s.turn_to(main.P.p)
	var a: int = await s.ask("한 줌 더 넣자.", "꽃잎도 하나 띄우자.")
	s.quiet()
	main.face(main.P, Shop.base("tea") + Vector2(JAR.x, JAR.z))
	await s.hands("drawer")
	_put_jar(["coldjar", "coldjar2"][a])
	await s.wait(.6)
	await s.say([["진하게요? 밤에 할 이야기가 있는 차네요.", "하나는 심심하지 않을까요. …둘 띄울게요."][a], "뚜껑 닫고, 불 끄고. 나머지는 밤이 해 줄 거예요. 저는 못 보지만요."])
	_finish(r, a)
func _finish(r: int, pick: int) -> void:
	if r != s.run or on == "":
		return
	var who := on
	var n := rec(who)
	n.did = Purse.day()
	n.pick = pick
	main.end_talk()
	main.keep()
	main.toast("%s 함께 · %s" % [_with(main.bond.name_of(who)), NAME[who]])
	main.hud.heart(s.her().fig)
	on = ""
	key = "?"
	s.go_home()
static func _with(n: String) -> String: # 나루와, 차롱과
	return n + ("와" if (n.unicode_at(n.length() - 1) - 0xAC00) % 28 == 0 else "과")
## Broken off: nothing of it is written down, and nothing is left standing.
func stop() -> void:
	if on:
		on = ""
		key = "?"
func step(_dt: float) -> void:
	if on and main.shop.going.is_empty() and (main.shop.id != "tea" if on == "charong" else main.shop.inside() or main.P.p.distance_to(POT) > 30.) or on and main.title.visible:
		s.stop() # you have gone; it can be begun again any day
	_things()
	_first_light()

# ---- the flag on the model of the island
## Whose flag you could put up now: whoever told you first.
func flags() -> Array:
	return WHO.filter(func(w): return open(w) and has(w) and int(rec(w).word) >= 0)
func label(w: String) -> String:
	return "%s에 깃발 세우기" % PLACE[w]
func up(w: String) -> void: # the island has said yes, and it was you
	rec(w).flag = Purse.day()
	main.keep()
	main.hud.note("섬 모형", "톡. %s 지붕에 빨간 깃발이 섰어요. 다음 첫배에 짐이 와요." % PLACE[w])
func tells(l: Array) -> Array: # of the model
	for w in WHO:
		if expected(w):
			return ["%s 지붕에 빨간 깃발이 서 있어요. 다음 첫배에 짐이 와요." % PLACE[w]]
	return l

# ---- what stands about
func _node(k: String, at: Vector3, r: float, big := 1.) -> Node3D:
	var n := Goods.make(k)
	n.scale = Vector3.ONE * big
	main.add_child(n)
	n.position = at
	n.rotation.y = r
	return n
func _put_pot(k: String) -> void:
	if pot:
		pot.queue_free()
		pot = null
	Place.drop_solid("emberpot")
	if k:
		pot = _node(k, Vector3(POT.x, Place.walk_y(POT.x, POT.y), POT.y), .3, 1.15)
		Place.put_solid("emberpot", [POT.x, POT.y, .28, 0., 0.])
func _put_jar(k: String) -> void:
	if jar:
		jar.queue_free()
		jar = null
	if k:
		var o := Shop.base("tea")
		jar = _node(k, Vector3(o.x + JAR.x, JAR.y, o.y + JAR.z), -1.36, 1.1)
## Yours alone, and only until they live here: after that the fire is not put out, and the tea is drunk.
func _things() -> void:
	if on:
		return
	var a := int(rec("ttukkang").pick) if has("ttukkang") and not lives("ttukkang") and main.ledger.few() else -1
	var b := int(rec("charong").pick) if has("charong") and not lives("charong") and main.ledger.few() else -1
	var cold: bool = main.ledger.few() and not lives("ttukkang") and main.sky.time == "night"
	var k := "%s %d %d %s %s" % [main.me.who, a, b, cold, main.ledger.few()]
	if k == key:
		return
	key = k
	_put_pot("" if a < 0 else ["emberash", "emberhole"][a])
	_put_jar("" if b < 0 else ["coldjar", "coldjar2"][b])
	if shut:
		shut.queue_free()
		shut = null
	if cold:
		var e: Dictionary = main.isle.info.places.filter(func(p): return p.id == "smithy")[0]
		shut = _node("hearthshut", Vector3(e.x, e.y, e.z), e.r)
	_fire(not cold)
## The light that the forge throws on the road goes out with it.
var glow := -1.
func _fire(yes: bool) -> void:
	for q in main.sky.spots:
		if Vector2(q[0], q[2]).distance_to(HEARTH) < .8:
			if glow < 0.:
				glow = float(q[4])
			if float(q[4]) == (glow if yes else 0.):
				return
			q[4] = glow if yes else 0.
			for l in main.sky.lamps:
				if Vector2(l.position.x, l.position.z).distance_to(HEARTH) < .8:
					l.set_meta("i", -1) # handed out anew
## The name beside the door, and on the first day what the boat has brought. The same for everybody.
func marks() -> void:
	for n in here:
		n.queue_free()
	here = []
	key = "?"
	for w in WHO:
		Place.drop_solid("move" + w)
		if expected(w):
			here.append(_node("flagred", Vector3((Shop.base("realty") + MODEL[w]).x, .8, (Shop.base("realty") + MODEL[w]).y), -.3, 2.))
		if not lives(w):
			continue
		var d: Dictionary = main.isle.info.places.filter(func(b): return b.id == {ttukkang = "smithy", charong = "tea"}[w])[0]
		var way := Vector2(sin(d.r), cos(d.r))
		var across := Vector2(way.y, -way.x)
		var door := Vector2(d.door[0], d.door[1])
		var y := Place.walk_y(door.x, door.y)
		var p: Vector2 = door + across * PLATE[w][0] + way * PLATE[w][1]
		var plate := _node("plate" + w, Vector3(p.x, y + PLATE[w][2], p.y), d.r)
		here.append(plate)
		plate.scale = Vector3.ONE * 1.15
		var name := Label3D.new()
		name.text = main.bond.name_of(w)
		name.font = main.hud.sign_font
		name.font_size = 96
		name.outline_size = 0
		name.double_sided = false
		name.shaded = true
		name.pixel_size = .0013
		name.modulate = Color("#5b3f2a")
		name.position = Vector3(0, -.03 if w == "ttukkang" else -.045, .044)
		plate.add_child(name)
		if main.ledger.since(w) == main.ledger.day:
			var at: Vector2 = door + across * CRATES[w][0] + way * CRATES[w][1]
			here.append(_node("move" + w, Vector3(at.x, Place.walk_y(at.x, at.y), at.y), d.r + .1))
			Place.put_solid("move" + w, [at.x + across.x * .3, at.y + across.y * .3, .62, 0., 0.])
const PLATE := {ttukkang = [.88, -1.3, 1.12], charong = [1.3, -1.6, 1.6]} # along the wall, out of it, up
const CRATES := {ttukkang = [-1.5, -.5], charong = [-1.7, -.5]}
## Told once, on the day itself, whoever asked them.
func _first_light() -> void:
	if not main.started or main.title.visible or main.talking or main.shop.inside() or s.running():
		return
	for w in WHO:
		if lives(w) and main.ledger.since(w) == main.ledger.day and told.get(w) != [main.ledger.day, main.sky.time == "day"]:
			told[w] = [main.ledger.day, main.sky.time == "day"]
			if main.sky.time == "day":
				if main.bond.met(w) and not main.bond.of(w).said.has("moved"):
					main.toast("첫배에 짐이 실려 왔어요. %s 문 옆에 이름이 걸렸어요" % PLACE[w])
			else:
				main.toast({ttukkang = "밤마다 닫혀 있던 대장간 화덕에 처음으로 불이 남아 있어요", charong = "찻집 안쪽 작은 방에 처음으로 불이 켜졌어요"}[w])
			return
