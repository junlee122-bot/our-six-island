class_name Shop extends Node3D
## Going into the shops. A room stands far out beyond the island in the same world, so walking, talking and sitting work there as anywhere;
## which room you are in follows from where you stand.
const FAR := 1000. # the first room; the others stand further along
const GAP := 60.
## Whose room it is, the door it lies behind, where you come in, who is there and what can be touched: [what, x, z, how near, what the button says].
const ROOMS := {
	lamps = {door = "general", name = "등불 잡화점", mat = [-2.6, 2.95], folk = {thresh = [-1.9, -2.35, .15]}, touch = [
		["drawer", .35, -3.15, 1.25, "서랍 열어 보기"], ["sell", -.95, -1.15, 1.0, "저울에 팔 것 올리기"], ["today", 1.35, 1.35, .9, "오늘의 가구 보기"]]},
	clothes = {door = "tailor", name = "보송 옷집", mat = [.1, 2.95], folk = {makima = [2.9, .95, -.75], gwen = [-3.15, 1.75, .75]}, touch = [
		["clothes", 4.35, -.15, 1.3, "걸린 옷 입어 보기"], ["wardrobe", .1, -3.3, 1.15, "거울 앞에서 갈아입기"]]},
	bakery = {door = "bakery", name = "느긋한 빵집", mat = [-.4, 2.95], folk = {himmel = [-.2, -2.15, .05], frieren = [3.35, -4., .1, 3]}, touch = [
		["bread", -1.3, -.5, 1.25, "갓 구운 빵 하나 집기"], ["warm", -3.6, -.95, 1.0, "화덕 앞에서 손 녹이기"], ["read", 4.75, -3.15, 1.0, "쌓인 책 펼쳐 보기"]]}}
## What somebody left in the drawers. One a day tells itself first; the rest come in turn.
const DRAWERS := ["단추 하나. 쪽지에 '꼭 찾으러 올게요'라고 적혀 있어요.", "짝이 없는 장갑이에요. 손끝에 별이 수놓여 있어요.", "멈춘 회중시계예요. 바늘은 해 질 무렵을 가리켜요.", "말린 네잎클로버가 세 장. 한 장은 살짝 접혀 있어요.",
	"섬 지도인데, 없는 길이 하나 그려져 있어요.", "빈 병이에요. 이름표에는 '여름 냄새'라고 적혀 있어요.", "배표 두 장이에요. 한 장만 쓰였어요.", "작은 방울이에요. 흔들어도 소리가 안 나는데, 고양이는 돌아본대요.",
	"노랫말이 반만 적힌 종이예요. 뒷장은 비어 있어요.", "열쇠예요. 맞는 문은 아직 못 찾았대요.", "조개껍데기로 만든 단추예요. 바다에서 자란 옷에 달려 있었대요.", "편지 봉투예요. 받는 사람 칸에 '나에게'라고 적혀 있어요.",
	"몽당연필이 여섯 자루. 키 순서대로 누워 있어요.", "아무것도 없어요. 그런데 방금 닫힌 것처럼 따뜻해요.", "은색 낚싯바늘이에요. 끝이 둥글게 갈려 있어요. 아무도 안 다치게요.", "누군가의 안경이에요. 써 보면 세상이 조금 노을빛이에요."]
const BOOKS := ["'빵이 부푸는 동안 할 수 있는 일 백 가지'. 첫 번째는 낮잠이에요.", "'구름 이름 짓기'. 빈칸이 더 많은 책이에요.", "'아주 느린 여행'. 사십 쪽째인데 아직 대문 앞이에요.", "'꽃을 피우는 마법'. 가장 많이 펼친 자국이 있어요.",
	"'단팥과 용기'. 책갈피 자리에 빵 부스러기가 있어요.", "'잠든 화덕을 깨우는 법'. 살살 부르면 된대요.", "'오래된 상자 여는 순서'. 마지막 장이 접혀 있어요."]
const LOAVES := ["단팥빵", "크루아상", "딸기 크림빵", "소금빵", "밤식빵"]
const LIFT := {thresh = .26, himmel = .2} # a board behind the counter, so that they can look over it
static var CREAM := Color("#f6ecd9")
var main: Node3D
var id := "" # the room you stand in, or nothing
var room: Room
var made := {}
var mats := {} # room -> where you come in and go out
var doors: Array = [] # {id, p, out, a}
var veil := ColorRect.new()
var shut := 0. # how much of the picture the veil covers
var going := {} # {t, to, a, went}
var lines := {} # how many of a kind have been read
var in_folk := {} # villager -> room
var night := 0.

static func base(k: String) -> Vector2:
	return Vector2(FAR + ROOMS.keys().find(k) * GAP, 0.)
static func home_of(who: String) -> Array: # [x, z, which way, seat or nothing]
	for k in ROOMS:
		if ROOMS[k].folk.has(who):
			var q: Array = ROOMS[k].folk[who].duplicate()
			q[0] += base(k).x
			q[1] += base(k).y
			return q
	return []

func setup(m: Node3D) -> void:
	main = m
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://baked/rooms.json"))
	for k in ROOMS:
		Place.add_room(base(k), info[k].floor, ROOMS[k].name)
		mats[k] = base(k) + Vector2(ROOMS[k].mat[0], ROOMS[k].mat[1])
		for b in main.isle.info.places:
			if b.id == ROOMS[k].door:
				var way := Vector2(sin(b.r), cos(b.r))
				var out := Vector2(b.door[0], b.door[1])
				for i in 12: # the first free ground before the door
					if Place.stand(out, .3):
						break
					out += way * .2
				doors.append({id = k, p = Vector2(b.door[0], b.door[1]), out = out, a = b.r})
	veil.color = Color(CREAM, 0.)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.z_index = 20
	main.hud.root.add_child(veil)

func inside() -> bool:
	return id != ""

# ---- the button
func door_near(p: Vector2, reach := 1.7) -> Dictionary:
	for d in doors:
		if p.distance_to(d.p) < reach:
			return d
	return {}
## Everything that can be done about the spot you stand on, the nearest thing first: people, then things, seats, the way out.
func offer() -> Array:
	var P = main.P
	if not going.is_empty():
		return []
	var best := []
	var least := 9.
	for q in ROOMS[id].touch:
		var d: float = P.p.distance_to(base(id) + Vector2(q[1], q[2])) / float(q[3])
		if d < 1. and d < least:
			least = d
			best = [q[0], q[4]]
	var s := seat_near(P.p)
	if not s.is_empty() and s.d < least * 1.2:
		best = ["seat", "앉기"]
		least = s.d
	var n: Dictionary = main.neighbour()
	if not n.is_empty() and (best.is_empty() or n.p.distance_to(P.p) / 2.1 < least + .12):
		return ["talk", Talk.with(n.name) + " 말하기"]
	if best:
		return best
	if P.p.distance_to(mats[id]) < 1.05:
		return ["leave", "밖으로 나가기"]
	return []

func seat_near(p: Vector2, reach := 1.15) -> Dictionary:
	var o := {}
	if not inside() or room == null:
		return o
	for i in room.info.seats.size():
		var s: Array = room.info.seats[i]
		var at := base(id) + Vector2(s[0], s[1])
		if taken(at):
			continue
		var front := at + Vector2(sin(s[2]), cos(s[2])) * .3
		var d := p.distance_to(front)
		if d < reach:
			reach = d
			o = {i = i, p = at, a = s[2], h = s[3] + s[4] - Place.walk_y(at.x, at.y), y = s[4], d = d}
	return o
func taken(at: Vector2) -> bool:
	return main.crowd.any(func(q): return q.p.distance_to(at) < .35)

func doing(k: String) -> bool:
	var P = main.P
	match k:
		"enter":
			var d := door_near(P.p, 2.2)
			if not d.is_empty():
				through(d.id, true)
		"leave":
			through(id, false)
		"seat":
			var s := seat_near(P.p, 1.3)
			if not s.is_empty():
				main.stop()
				P.goal = null
				P.act = "sit"
				P.fig.pose = "chair"
				P.fig.seat = s.h
				P.want = s.a
				main.glide(s.p)
		"sell", "clothes", "wardrobe":
			for q in main.crowd: # through whoever keeps the shop
				if q.who == {sell = "thresh", clothes = "makima"}.get(k, ""):
					main.talk_to(q)
					main.show_lines([{sell = "어디 볼까요. 저울은 거짓말을 못 해요, 후후.", clothes = "입어 봐요. 거울 앞까지는 세 걸음이에요."}[k]], main.open_book.bind(k))
					return true
			main.open_book(k)
		"today":
			look(Vector2(1.8, .7))
			main.toast("오늘의 가구예요. 가구 가게가 열리면 살 수 있어요")
		"drawer":
			look(Vector2(P.p.x - base(id).x, -3.9))
			main.play._work("drawer", func(): say("서랍", next("drawer", DRAWERS)), .95)
		"read":
			look(Vector2(5.1, -3.2))
			main.play._work("read", func(): say("책", next("read", BOOKS)), .7)
			P.fig.take("book")
			P.fig.tool_at = "B"
			main.play.job.after = func(): P.fig.take("")
		"warm":
			look(Vector2(-3.7, -1.9))
			main.play._work("warm", func(): P.fig.smile = 3., 1.6)
		"bread":
			look(Vector2(P.p.x - base(id).x, -1.2))
			main.play._work("door", Callable())
			main.play.job.after = func():
				P.act = "eat"
				P.want = main.c.yaw + .5
				P.lock = 4.
				main.toast("%s, 아직 따뜻해요" % next("bread", LOAVES))
		_: return false
	return true
func look(at: Vector2) -> void:
	main.P.goal = null
	main.face(main.P, base(id) + at)
func say(what: String, t: String) -> void:
	main.hud.note(what, t)
func next(k: String, l: Array) -> String:
	if not lines.has(k):
		lines[k] = absi(hash("%s %s %d" % [k, main.me.who, Purse.day()])) % l.size()
	else:
		lines[k] += 1
	return l[lines[k] % l.size()]

# ---- the door
## A hand to the door, the picture fills with cream, and you are on the other side.
func through(k: String, inward: bool) -> void:
	if not going.is_empty():
		return
	if main.haul.busy():
		main.toast("두 손이 차 있어요")
		return
	var P = main.P
	main.play.empty()
	main.stop()
	P.goal = null
	var d: Dictionary = doors.filter(func(q): return q.id == k)[0]
	if inward:
		main.face(P, d.p - Vector2(sin(d.a), cos(d.a)) * 1.6)
		P.fig.clip = "door"
		ResourceLoader.load_threaded_request("res://baked/room-%s.scn" % k)
	else:
		P.want = 0.
	going = {t = 0., to = mats[k] if inward else d.out, a = PI if inward else d.a, went = false}
	main.hud.note("", "")

const DARK := .42 # when the veil is shut
func step(dt: float) -> void:
	if not going.is_empty():
		going.t += dt
		shut = clampf(going.t / DARK, 0., 1.) if not going.went else clampf(1. - (going.t - DARK - .12) / .4, 0., 1.)
		if not going.went and going.t >= DARK:
			going.went = true
			var P = main.P
			P.fig.clip = ""
			P.act = "idle"
			P.slip = Vector2.ZERO
			main.go(going.to)
			P.a = going.a
			P.want = going.a
			main.c.yaw = 0. if inside_at(going.to) else going.a * .5
		elif going.went and shut <= 0.:
			going = {}
	else:
		shut = 0.
	veil.color.a = smoothstep(0., 1., shut)
	var now := inside_at(main.P.p)
	if now != id:
		_move(now)
	if inside():
		_light(dt)
		room.watch(main.cam)
		room.near(main.P.p - base(id), main.book.visible and main.book.mirror(), dt)
static func inside_at(p: Vector2) -> String:
	if p.x < FAR - GAP * .5:
		return ""
	return ROOMS.keys()[clampi(roundi((p.x - FAR) / GAP), 0, ROOMS.size() - 1)]

func _move(to: String) -> void:
	if room:
		room.sleep(true)
	id = to
	room = null
	var out := id == ""
	main.isle.root.visible = out
	main.sky.visible = out
	main.hud.wide.visible = out
	if out:
		main.cam.environment = null
		main.cam.attributes = main.sky.cam_attr
		return
	if not made.has(id):
		made[id] = Room.new(id, main.isle)
		made[id].position = Vector3(base(id).x, 0., base(id).y)
		add_child(made[id])
		var rug := Goods.make("doormat")
		rug.position = Vector3(ROOMS[id].mat[0], .012, ROOMS[id].mat[1])
		made[id].add_child(rug)
	room = made[id]
	room.sleep(false)
	room.fine(main.sky.quality)
	main.cam.environment = room.env
	main.cam.attributes = null
	night = main.sky.glow

## The hour comes in where the roof is cut away; rain and snow stay outside.
func _light(dt: float) -> void:
	night = lerpf(night, main.sky.glow, 1. - exp(-dt * 2.))
	room.hour(night, main.sky.rain)
	for k in {g_snow = 0., g_wet = 0., g_rain = 0.}:
		RenderingServer.global_shader_parameter_set(k, 0.)
	RenderingServer.global_shader_parameter_set("g_glow", maxf(.25, night))
	RenderingServer.global_shader_parameter_set("g_lit", lerpf(1., .5, night))

## Over your shoulder at whoever you talk to: their face, not their back.
func yaw_talk(by: Vector2) -> float:
	var a := atan2(main.P.p.x - by.x, main.P.p.y - by.y)
	var l := [yaw_in(a + .6), yaw_in(a - .6)]
	return l[0] if absf(l[0]) < absf(l[1]) else l[1]
## How far round you may look before a side wall stands between.
func yaw_in(yaw: float) -> float:
	var p: Vector2 = main.P.p - base(id)
	var z := maxf(1.2, 3.7 - p.y)
	return clampf(wrapf(yaw, -PI, PI), -minf(.62, atan((p.x + 5.4) / z)), minf(.62, atan((5.4 - p.x) / z)))
