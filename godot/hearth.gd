class_name Hearth extends RefCounted
## Four evenings in January the fire in the hall is kept in for longer, and soup is made in it for everybody. From the morning anyone may put a piece into the pot;
## at ten to nine it is stirred, a minute later it is shared out, and a bowl is laid by for whoever comes after that. It costs nothing and nothing is won.
## The server says what is in the pot and who has eaten (shared.gd). One friend alone can do all of it from beginning to end.
const KIND := "soup"
const FIRE := Vector2(0., .05)
const BASKETS := {carrot = Vector2(-1.2, 2.35), radish = Vector2(1.2, 2.35)}
const SLATE := Vector2(-2.35, 2.3)
const NAME := {carrot = "당근", radish = "무"}
const PUTS := {carrot = "%s 당근 한 조각을 넣었어요", radish = "%s 무 한 조각을 넣었어요"}
const STIR := 20. # from ten to nine on
const DONE := 60.
const OVER := 90.
var main: Node3D
var room: Node3D # the room these stand in
var pot: Node3D
var things: Array = []
var bits := {} # who -> what floats
var hand := "" # what you carry to the pot
var slate: Label3D
var beat := 0.
var said := {}
var t := 0.

func _init(m: Node3D) -> void:
	main = m
	main.shared.came.connect(_came)
func at(p: Vector2) -> Vector2:
	return Shop.base("hall") + p
func tonight() -> Dictionary:
	return main.shared.now(KIND)
func since(q: Dictionary) -> float:
	return Kst.now() - q.at
func _names(l: Array) -> String:
	return ", ".join(l.map(func(w): return main.NAMES.get(w, w)))

# ---- what stands there
func step(dt: float) -> void:
	t += dt
	if main.shop.id == "hall" and main.shop.room:
		if room != main.shop.room or (pot != null) != (not tonight().is_empty()):
			_lay()
		for w in bits:
			var n: Node3D = bits[w]
			n.position.y = .752 + .004 * sin(t * 1.6 + n.position.x * 40.) + n.get_meta("drop", 0.)
			n.set_meta("drop", maxf(0., n.get_meta("drop", 0.) - dt * 1.4))
	else:
		room = null
		_drop()
	if hand and main.play.job.is_empty() and main.P.fig.prop == null:
		if main.P.act == "idle":
			var n := Goods.make("soup" + hand)
			n.scale = Vector3.ONE * 1.6
			main.P.fig.give_prop(n)
		else:
			_drop()
	beat += dt
	if beat > 1.:
		beat = 0.
		_tell()
func _drop() -> void:
	if hand:
		hand = ""
		main.P.fig.give_prop(null)
func _put(k: String, p: Vector2, turn := 0.) -> Node3D:
	var n := Goods.make(k)
	room.add_child(n)
	n.position = Vector3(p.x, 0., p.y)
	n.rotation.y = turn
	things.append(n)
	return n
## The old kettle, or the pot in its place with the two baskets; and the slate, if there was soup last night.
func _lay() -> void:
	for n in things:
		if is_instance_valid(n):
			n.queue_free()
	things = []
	bits = {}
	pot = null
	slate = null
	room = main.shop.room
	for k in ["carrotbasket", "radishbasket", "slate"]:
		Place.drop_solid("hearth" + k)
	var q := tonight()
	if q.is_empty():
		_put("hallkettle", FIRE).set_meta("kettle", true)
	else:
		pot = _put("souppot", FIRE)
		for k in BASKETS:
			_put(k + "basket", BASKETS[k])
			Place.put_solid("hearth%sbasket" % k, [at(BASKETS[k]).x, at(BASKETS[k]).y, .24, 0., 0.])
		for w in q.did.get("add", {}):
			_float(w, q.did.add[w], false)
	var l := tells()
	if l:
		var n := _put("hallslate", SLATE, .75)
		Place.put_solid("hearthslate", [at(SLATE).x, at(SLATE).y, .3, 0., 0.])
		slate = Label3D.new()
		slate.text = "어젯밤 냄비\n" + "\n".join(l)
		slate.font = main.hud.ui
		slate.font_size = 40
		slate.pixel_size = .00112
		slate.modulate = Color("#f7f2e4")
		slate.outline_size = 0
		slate.double_sided = false
		slate.position = Vector3(0, .59, .0135)
		slate.rotation.x = -.14
		n.add_child(slate)
func kettle_there() -> bool:
	return things.any(func(n): return n.has_meta("kettle"))
func _float(w: String, k: String, falls: bool) -> void:
	if pot == null or bits.has(w) or not NAME.has(k):
		return
	var i: int = main.FRIENDS.find(w)
	var a := i * 2.4
	var r := .235 * sqrt((i + .6) / 9.)
	var n := Goods.make("soup" + k)
	room.add_child(n)
	things.append(n)
	n.position = Vector3(FIRE.x + cos(a) * r, .752, FIRE.y + sin(a) * r)
	n.rotation = Vector3(.12 * sin(a), a, .1)
	n.scale = Vector3.ONE * 1.25
	n.set_meta("drop", .5 if falls else 0.)
	bits[w] = n
## Last night in a few words, as the slate has it.
func tells() -> Array:
	var q: Dictionary = main.shared.was.get(KIND, {})
	if q.is_empty() or q.day != Kst.day() - 1:
		return []
	var l := []
	var n := {carrot = 0, radish = 0}
	for w in q.did.get("add", {}):
		if n.has(q.did.add[w]):
			n[q.did.add[w]] += 1
	var put := NAME.keys().filter(func(k): return n[k]).map(func(k): return "%s %d조각" % [NAME[k], n[k]])
	if put:
		l.append(", ".join(put))
	var ate: int = q.did.get("eat", {}).size()
	l.append("빈 그릇 %d개" % ate if ate else "그릇은 그대로")
	return l

# ---- what is said of it while you walk about
func _busy() -> bool:
	return not main.started or main.title.visible or main.talking or main.nap.step != "" or main.story.running() or main.story.apart
func _tell() -> void:
	var q := tonight()
	if q.is_empty() or _busy():
		return
	var s := since(q)
	for w in [["soon", -600., -420., "10분 뒤, 저녁 8시 50분에 회관 화덕에서 수프를 나눠요"], ["on", 0., DONE - 10., "회관 화덕에서 수프를 젓고 있어요"], ["done", DONE, OVER + 30., "수프가 다 됐어요. 회관에서 한 그릇 해요"]]:
		if s >= w[1] and s < w[2] and not said.has(q.id + w[0]):
			said[q.id + w[0]] = true
			main.toast(w[3] if main.shop.id != "hall" else {soon = "10분 뒤, 8시 50분에 여기서 수프를 나눠요", on = "이제 국자로 저을 때예요", done = "수프가 다 됐어요. 한 그릇 해요"}[w[0]])
func _came(kind: String, k: String, w: String, v: String) -> void:
	if kind != KIND or main.shop.id != "hall" or pot == null:
		return
	if k == "add":
		_float(w, v, true)
	if w == main.me.who or _busy():
		return
	var name_: String = main.NAMES.get(w, w)
	var who_ := name_ + ("이" if (name_.unicode_at(name_.length() - 1) - 0xAC00) % 28 else "가")
	if k == "add" and PUTS.has(v):
		main.toast(PUTS[v] % who_)
	elif k == "eat" and v == "warm":
		main.toast("%s 한 그릇 받았어요" % who_)

# ---- what you can do
## The word for the button, or []. `sat`: you sit on a cushion, and need not get up to be handed a bowl.
func offer(sat := false) -> Array:
	if main.shop.id != "hall" or room == null:
		return []
	var p: Vector2 = main.P.p - Shop.base("hall")
	if not sat and p.distance_to(SLATE) < .95 and slate:
		return ["hearth_", "어젯밤 냄비 보기"]
	var q := tonight()
	if q.is_empty() or pot == null or not main.net.on(): # what cannot be written down is not begun
		return []
	var s := since(q)
	if hand:
		return ["hearth_", "냄비에 %s 넣기" % NAME[hand]] if not sat and p.distance_to(FIRE) < 1.75 else []
	if not sat and s < DONE and not main.shared.did(q, "add"):
		for k in BASKETS:
			if p.distance_to(BASKETS[k]) < .85:
				return ["hearth_", "%s 한 조각 집기" % NAME[k]]
	if p.distance_to(FIRE) > (2.2 if sat else 1.6):
		return []
	if s >= STIR and s < DONE and not main.shared.did(q, "stir"):
		return ["hearth_", "국자로 저어 보기"]
	if s >= DONE and not main.shared.did(q, "eat"):
		return ["hearth_", "수프 한 그릇 받기" if s < 150. else "남겨 둔 수프 먹기"]
	return []
func pressed() -> void:
	var o := offer(main.P.act == "sit")
	if o.is_empty() or not main.play.job.is_empty():
		return
	var q := tonight()
	var p: Vector2 = main.P.p - Shop.base("hall")
	var P = main.P
	if o[1].begins_with("어젯밤"):
		main.stop()
		main.face(P, at(SLATE))
		main.play._work("peep", func(): main.hud.note("어젯밤 냄비", ". ".join(tells()) + "."), .6)
	elif o[1].ends_with("집기"):
		var k: String = "carrot" if p.distance_to(BASKETS.carrot) < p.distance_to(BASKETS.radish) else "radish"
		main.stop()
		main.face(P, at(BASKETS[k]))
		main.play._work("drawer", func(): hand = k, .9)
	elif hand:
		var k := hand
		main.stop()
		main.face(P, at(FIRE))
		main.play._work("plant", func():
			hand = ""
			P.fig.give_prop(null)
			main.shared.ask(q.id, "add", k, func(why): _heard(why, "")), .8)
	elif o[1].begins_with("국자"):
		main.stop()
		var d := (p - FIRE).normalized() if p.distance_to(FIRE) > .1 else Vector2(0, 1)
		main.glide(at(FIRE + d * 1.22))
		main.face(P, at(FIRE))
		main.shared.ask(q.id, "stir", "", func(why): _heard(why, ""))
		main.play._work("stir", func(): P.fig.smile = 2.5)
	else:
		main.shared.ask(q.id, "eat", "", func(why):
			_heard(why, "")
			if why:
				return
			P.fig.hold_cup(true, "carrotsoup")
			main.tea = 4
			P.fig.smile = 3.
			var r: Dictionary = main.purse.mine().get("deeds", {}).get(q.id, {})
			main.toast("%s 함께 먹는 수프예요" % Talk.with(_names(r.with)) if r.get("v") == "warm" and r.with else "따뜻한 수프예요" if r.get("v") == "warm" else "뚜껑 덮인 그릇이 아직 따뜻해요"))
func _heard(why: String, _said: String) -> void:
	if why == "not the hour" or why == "not today":
		main.toast("조금 늦었어요. 한 그릇은 남겨 둘게요" if why == "not the hour" else "오늘 냄비는 벌써 씻었어요")
	elif why:
		main.toast("섬에 닿지 않았어요. 잠시 뒤에 다시 해 봐요")

# ---- afterwards
## 봉미선 washes the pot in the morning and has read the slate. Only of what is written there, once, the day after.
func opening(who: String) -> Array:
	if who != "bongmison":
		return []
	var q: Dictionary = main.shared.was.get(KIND, {})
	if q.is_empty() or q.day != Kst.day() - 1 or main.bond.of(who).said.has("soup%d" % q.day):
		return []
	var put: String = q.did.get("add", {}).get(main.me.who, "")
	var l := ""
	match Shared.part(q, main.me.who):
		"warm", "kept":
			l = "아침에 회관 냄비 닦다가 칠판을 봤어요. %s 넣은 사람, 여기 있었네요! 바닥까지 싹 비었던데요?" % NAME[put] if NAME.has(put) else "회관 칠판 봤어요. 어젯밤에 한 그릇 했더라고요. 속이 든든했죠?"
		"helped":
			l = "회관 칠판에 이름은 있는데 그릇은 없던데요. 거들기만 하고 갔어요? 오늘은 꼭 먹고 가요!" if tonight() else "회관 칠판에 이름은 있는데 그릇은 없던데요. 다음엔 꼭 먹고 가요!"
	return ["soup%d" % q.day, [l]] if l else []
