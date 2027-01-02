class_name Nests extends RefCounted
## Where residents live. 뚜깡, 차롱 and 예림이 came first and are written out here; the others are in nest_rooms.gd. 가붕 has his bed in the lighthouse.
## You knock. Whoever knows you well enough (design paper 3: "invites you home" at 30) lets you in; anybody else comes out to you. Nobody is ever shut away.
## Everyone has one body: by the hour and the weather it is at work, on the square or at home, and it never moves while you could see it.
## In each room there is one thing to do together, once. It is an outing, not one of the five chapters: nothing is won or lost by it.
## The record: r.nest = {in: the day you were first let in, done: the day of what you did together, pick: 0 or 1}
const FROM := 30
const HOST_ := {mend = "ttukkang", pantry = "charong", plum = "jeong"}
static var HOST: Dictionary = HOST_.merged(NestRooms.by("who", true)) # room -> who answers the door
const ALSO := {couple = "hyungman"} # and who else lives there
## Behind which shop, where the small door is, and which way it looks. The others have a door of their own on the island.
const INNER := {pantry = ["tea", 4.23, -2.64, -.82], nest = ["lamps", 4.2, -2.85, -.806], thread = ["clothes", 4.83, -3.58, 0.], heap = ["bakery", -1.52, -3.38, 0.], quarters = ["post", 1.88, -2.98, 0.], parlor = ["antique", 3.32, -2.95, -.6], cabin = ["tavern", -2.085, -4.18, .36],
	glint = ["harbor", 2.76, -3.8, -.611], ward = ["seed", 4.33, -3.07, -.762], stump = ["wood", 1.3, -3.28, 0.], couple = ["realty", -4.86, -3.08, 0.], stacks = ["museum", -2.05, -1.4, .18]}
const BACK := {tea = "찻방으로", museum = "박물관으로", tavern = "주점으로", post = "우체국으로", harbor = "기록소로", realty = "안내소로"}
const TITLE_ := {ttukkang = "뒤집어 본 장갑", charong = "반 잔씩", jeong = "따라온 윷말"}
const ASK_ := {ttukkang = "그 장갑은 왜 뒤집어 놨어?", charong = "나도 한 잔 마셔도 돼?", jeong = "뭐 찾고 있어?"}
## How they tell you that you may come, once. Then you know where and when.
const INVITE_ := {ttukkang = "밤엔 대장간 옆방에 있어. 비 와도 거기고. 문 두드려. …안 두드려도 되고.", charong = "해가 지면 찻방 안쪽 작은 문 뒤에 있어요. 두드려 봐요. 물은 늘 두 사람 몫으로 끓이거든요.",
	jeong = "하루 걸러 낮엔 집에서 밥해. 북서쪽 길가, 고깔지붕 둥근 집. 두드리면 열어 줄게."}
const WELCOME_ := {ttukkang = "어, 왔어? 벽돌 괸 의자는 살살 앉아.", charong = "어서 와요. 안쪽까지 온 손님은 오랜만이에요.", jeong = "왔어? 신은 댓돌에 벗고, 편하게 있어."}
const COME_IN_ := {ttukkang = ["어. 들어와.", "문고리 괜찮지? 그거 내 거 아니야.", "거기 자루 넘어와. 응, 그렇게."], charong = ["들어와요. 막 식히던 참이에요.", "발소리가 귤껍질 말릴 때처럼 가볍네요.", "문 열린 소리에 물이 먼저 끓네요."],
	jeong = ["열려 있어. 들어와.", "밥 냄새 맡고 왔지? 눈에 다 쓰여 있어.", "앉아. 방석은 네가 골라."]}
## Before the ordinary talk, when they come out to you instead.
const OUTSIDE_ := {ttukkang = "잠깐. 안은 발 디딜 데가 없어. 여기서 하자.", charong = "안쪽은 아직 찻잎 천지라서요. 이쪽에서 이야기해요.", jeong = "문 두드리는 소리 좋네, 너. 집은 다음에. 바람이나 쐬자."}
## On the door, when nobody is in: where they are now.
const AWAY_ := {ttukkang = {"" = "대장간 앞에 있음. 튀니까 한 발 뒤."}, charong = {tea = "찻방에 있어요. 물 끓는 소리를 따라오세요."}, jeong = {playhouse = "놀이집. 등 켜져 있으면 들어와.", "" = "광장에서 볕 쬐는 중. 밥은 불려 놨어."}}
const AFTER_ := {ttukkang = ["그 장갑, 벽에 걸어 놨어. 삐뚤한 땀이 앞으로 오게.", "네가 펴자던 땀 있잖아. 자고 일어나니까 도로 삐뚤해. 고집 있더라, 걔."],
	charong = ["그 둥근 잔 둘이요. 나란히 엎어 뒀더니 아직도 하품하는 것 같아요.", "그 짝짝이 잔 둘이요. 찬장에서도 꼭 붙어 있어요. 제가 안 옮겼어요. 정말로요."],
	jeong = ["소매에 넣어 간 그 윷말, 요즘 제일 먼저 나더라. 집 구경 하고 와서 그런가.", "재워 준 윷말 있지. 아침에 봐도 그릇 옆에 얌전하더라. 예의가 있어, 걔가."]}
## What a thing has to tell once you have been through it.
const SINCE_ := {m_glove = ["ttukkang", ["삐뚤한 땀 하나가 그대로예요. 내가 문을 두드린 자리예요.", "한 땀을 풀었다가 다시 떴어요. 자세히 보면 도로 조금 삐뚤해요."]], p_cups = ["charong", ["둥근 잔 둘이 나란히 엎어져 있어요. 하품하는 것 같아요.", "짝이 다른 잔 둘이 어깨를 맞대고 있어요."]],
	j_bowls = ["jeong", ["밥그릇 둘, 숟가락 둘. 따라온 윷말은 놀이집으로 돌아갔어요.", "밥그릇 둘, 숟가락 둘. 그 옆에 윷말 하나가 손님처럼 앉아 있어요."]]}
static var TITLE: Dictionary = TITLE_.merged(NestRooms.by("title"))
static var ASK: Dictionary = ASK_.merged(NestRooms.by("ask"))
static var INVITE: Dictionary = INVITE_.merged(NestRooms.by("invite")).merged({hyungman = NestRooms.ALL.couple.invite2})
static var WELCOME: Dictionary = WELCOME_.merged(NestRooms.by("welcome"))
static var COME_IN: Dictionary = COME_IN_.merged(NestRooms.by("come"))
static var OUTSIDE: Dictionary = OUTSIDE_.merged(NestRooms.by("outside")).merged({hyungman = NestRooms.ALL.couple.outside2})
static var AWAY: Dictionary = AWAY_.merged(NestRooms.by("away"))
static var AFTER: Dictionary = AFTER_.merged(NestRooms.by("after"))
static var SINCE: Dictionary = SINCE_.merged(_since())
static func _since() -> Dictionary:
	var o := {}
	for k in NestRooms.ALL:
		o[NestRooms.ALL[k].since[0]] = [NestRooms.ALL[k].who, NestRooms.ALL[k].since[1]]
	return o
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
## The room somebody lives in, or "".
static func room_of(who: String) -> String:
	for k in HOST:
		if HOST[k] == who or ALSO.get(k, "") == who:
			return k
	return ""
static func people(k: String) -> Array:
	return [HOST[k]] + ([ALSO[k]] if ALSO.has(k) else [])
func welcome(who: String) -> bool: # whoever of them likes you, likes you for both
	return people(room_of(who)).any(func(w): return main.bond.met(w) and int(main.bond.of(w).n) >= FROM)
func body(who: String) -> Dictionary:
	for q in main.crowd:
		if q.who == who:
			return q
	return {} # known, but not here in the flesh
func host(k: String) -> Dictionary:
	return body(HOST[k])

# ---- the day of each
## Where somebody belongs now: a room, or "" for their own spot outside. Nothing for those who never move.
## Whoever keeps a counter goes in at night, and the shop stays open; those who work under the sky are at home every other night, so that the island never empties.
static func where(m: Node3D, who: String):
	var t: String = m.sky.time
	var odd := Days.isle(m) % 2 == 1
	if who in m.FRIENDS:
		return null
	if who == "nasera" and t != "night" and Feast.rests() and not (m.story and (m.story.running() or m.story.ready(who) or m.story.arrival.stage or m.story.arrival.old)): # her day off, and she says no more about it than the board by the door
		return room_of(who)
	if m.story and m.story.days and m.story.days.place(who): # out on something of their own today
		return m.story.days.place(who)
	var lives: bool = m.ledger == null or m.ledger.lives(who)
	var wet: bool = m.sky.weather in ["rain", "snow"]
	var k = usual(who, t, odd, wet, lives, t == "night" and m.trade != null and m.trade.stays(who))
	match who: # and where something of your own has them stay
		"ttukkang": # in the rain she waits outside all the same, if she has something to tell you; with others on the island she stands where they all see her
			if k == "mend" and t != "night" and m.net.url == "" and m.story and m.story.ready(who) and Tales.room_for(who, m.story.ready(who)) == "":
				return ""
		"fortune":
			if k == "prow" and m.story and (m.story.arrival.stage or m.story.arrival.old):
				return ""
		"mongeul": # her chapters wait for her in the field, and for a chapter of hers she stays with the sheep
			if k in ["loft", BOAT] and (m.story == null or m.story.running() or m.story.hung or m.story.visit.stage or m.story.ready("mongeul") or m.story.coda("mongeul")):
				return ""
	return k
## Who has no house here yet comes to work with the first boat and goes home with the last, whoever they are. What a shop opens for stays open:
## the two who begin when it grows dark stay through the night and take the morning boat instead.
const BOAT := "boat"
## The same for everybody on the island: by the hour, by whether the day is an odd one and wet, by who lives here and who keeps their shop open tonight.
static func usual(who: String, t: String, odd: bool, wet: bool, lives: bool, late: bool):
	if not lives:
		if Guests.is_guest(who):
			return null
		match who:
			"muzan":
				return "antique" if t == "night" else ""
			"shanks":
				return "tavern"
			"charong":
				return "tea" if t != "night" else BOAT
			"mongeul":
				return BOAT if t == "night" else ""
		return BOAT if t == "night" else WORK.get(who, "")
	if Guests.is_guest(who):
		return room_of(who) if t == "night" else ""
	match who:
		"muzan": # behind his shop while it opens, at the counter when it is dark
			return {day = "", dusk = "parlor", night = "antique"}[t]
		"shanks":
			return "cabin" if t == "day" and odd else "tavern"
		"jeong":
			return "playhouse" if t != "day" else "plum" if odd else ""
		"charong":
			return "tea" if t == "day" else "pantry"
		"ttukkang":
			return "mend" if t == "night" or wet else ""
		"fortune":
			return "prow" if t == "night" and odd else ""
		"volibas":
			return "den" if t == "night" and odd else ""
		"lumi":
			return "note" if t == "night" and not odd else ""
		"mongeul":
			return "loft" if t == "night" and not odd else ""
	var k := room_of(who)
	if k == "":
		return null
	return k if t == "night" and not late else WORK.get(who, "")
const WORK := {nasera = "seed", lux = "harbor", jjajang = "post", hyungman = "realty", bongmison = "realty", valkyrie = "wood", gwen = "clothes", makima = "clothes", himmel = "bakery", frieren = "bakery", thresh = "lamps", beatrice = "museum"}
static func spot(m: Node3D, who: String, k: String) -> Array: # [where, which way, which seat or -1]
	if k == BOAT:
		return [Guests.AWAY, 0., -1]
	if k.begins_with("out:"):
		var o: Array = Days.spot(k)
		return [o[0], o[1], -1]
	if k == "" and Guests.is_guest(who): # who came as a guest keeps the places they are fond of
		var g: Array = Guests.due(who, "dusk" if m.sky.time != "day" else "day")
		return [Vector2(g[0], g[1]), g[2], -1]
	if k:
		var q: Array = Shop.ROOMS[k].folk[who] if Shop.ROOMS[k].folk.has(who) else Hush.SEAT[who][k] # at home there, or come to see who is
		return [Shop.base(k) + Vector2(q[0], q[1]), q[2], q[3] if q.size() > 3 else -1]
	for v in m.VILLAGERS:
		if v[0] == who:
			return [Vector2(v[2], v[3]), v[4], -1]
	return []
## They stay where they are as long as you are their guest.
func stays(q: Dictionary) -> bool:
	var k := room_of(q.who)
	return k != "" and Shop.inside_at(q.p) == k and (Shop.inside_at(main.shop.going.to) == k if not main.shop.going.is_empty() else main.shop.id == k)
## A step before the small door of a room behind a shop.
static func before(k: String) -> Vector2:
	var q: Array = INNER[k]
	return Shop.base(q[0]) + Vector2(q[1], q[2]) + Vector2(sin(q[3]), cos(q[3])) * .85

# ---- at the door
func label(k: String) -> String:
	return Shop.ROOMS[k].name + " 문 두드리기"
## The door, and beside it where whoever comes out will stand.
func _door(k: String) -> Array:
	var p: Vector2
	var out_: Vector2
	var a: float
	if INNER.has(k):
		p = Shop.base(INNER[k][0]) + Vector2(INNER[k][1], INNER[k][2])
		a = INNER[k][3]
		out_ = before(k)
	else:
		var d: Dictionary = main.shop.doors.filter(func(o): return o.id == k)[0]
		p = d.p
		a = d.a
		out_ = d.out
	var way := Vector2(sin(a), cos(a))
	var side := Vector2(way.y, -way.x)
	for i in 48:
		var at_: Vector2 = out_ + (side * [1., -1.][i % 2] * (1.05 + .12 * (i / 16))).rotated(.26 * (i / 2 % 8) * [1., -1.][i % 2] * -1.)
		if Place.stand(at_, .3) and at_.distance_to(main.P.p) > .75:
			return [p, at_]
	return [p, Place.free_near(out_ + way)]
func knock(k: String) -> void:
	if s.running() and s.step_ > 0 and s.mode != "home" and s.arrival.stage == "" and room == "" and not s.who in people(k) and not main.talking: # a chapter that waits somewhere behind you: you have gone to see somebody else
		s.leave_off()
	if s.running() or not out.is_empty() or main.haul.busy():
		if main.haul.busy():
			main.toast("두 손이 차 있어요")
		return
	if not people(k).any(func(w): return main.ledger.lives(w)):
		main.hud.note(Shop.about(INNER[k][0]).name if INNER.has(k) else Shop.ROOMS[k].name, "안쪽 방은 아직 비어 있어요. %s 낮에만 섬에 와요." % Talk.topic(main.bond.name_of(HOST[k])))
		return
	var d: Vector2 = _door(k)[0]
	main.play.empty()
	main.stop()
	main.P.goal = null
	main.face(main.P, d)
	s.voice("똑, 똑", Vector3(d.x, Place.walk_y(main.P.p.x, main.P.p.y) + 1.7, d.y))
	main.play._work("door", Callable())
	main.play.job.after = func(): _answer(k)
## Where two live, whoever has not spoken with you today comes to the door; after that they take turns.
var turn := {}
func _comes(k: String) -> Dictionary:
	var l := people(k).map(body).filter(func(q): return Shop.inside_at(q.p) == k)
	if l.size() < 2:
		return l[0] if l else host(k)
	turn[k] = int(turn.get(k, -1)) + 1
	var new_: Array = l.filter(func(q): return not main.bond.today(q.who))
	return new_[0] if new_.size() == 1 else l[turn[k] % l.size()]
func _answer(k: String) -> void:
	var q := _comes(k)
	var who: String = q.who
	var in_ := Shop.inside_at(q.p) == k
	if (in_ or where(main, who) == k) and (welcome(who) or _known(who)): # still at home a little after the hour: come in all the same
		open_ = k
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
	var w: String = HOST[room_of(who)]
	return has(w) and int(rec(w)["in"]) >= 0
func _come_out(dt: float) -> void:
	if out.is_empty():
		blink = 0.
		return
	out.t += dt
	blink = clampf(out.t / .3, 0., 1.) if not out.done else clampf(1. - (out.t - .4) / .35, 0., 1.)
	if not out.done and out.t >= .3:
		out.done = true
		var q := body(out.who)
		var at: Vector2 = _door(out.k)[1]
		put(q, at, atan2(main.P.p.x - at.x, main.P.p.y - at.y))
	elif out.done and out.t > .8:
		var q := body(out.who)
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
	if room_of(who) == "":
		return []
	if done(who) and Purse.day() > int(rec(who).done) and not main.bond.of(who).said.has("nested"):
		return ["nested", [AFTER[who][int(rec(who).pick)]]]
	if who == "mongeul" and (s.ready(who) or s.coda(who)): # that comes first, and out in the field
		return []
	if main.ledger.lives(who) and welcome(who) and not _known(who) and not main.bond.of(who).said.has("invited"):
		return ["invited", [INVITE[who]]]
	return []
func asks(who: String) -> Array:
	return [[ASK[who], "nest"]] if main.shop.inside() and HOST.get(main.shop.id) == who and not done(who) and not s.running() and not (NestRooms.ALL.get(main.shop.id, {}).get("stars", false) and (main.sky.weather != "clear" or main.sky.time != "night")) else []
func tells(k: String, l: Array) -> Array:
	l = s.tales.tells(k, l)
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
	var at_ := spot(main, q.who, k if k in [room_of(q.who), WORK.get(q.who, "")] else "")
	put(q, at_[0], at_[1])
func step(dt: float) -> void:
	_come_out(dt)
	var k: String = main.shop.id
	if room:
		if main.nap.step != "" or main.shop.going.is_empty() and k != room:
			s.stop() # which calls stop() above
		return
	if not HOST.has(k):
		hello = ""
		_dark(k)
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

## A shop whose people have gone in for the night: a word about it, once a day.
var told := {}
func _dark(k: String) -> void:
	if k == "" or not main.shop.going.is_empty() or told.get(k, -1) == Purse.day() or not WORK.values().has(k):
		return
	var l: Array = WORK.keys().filter(func(w): return WORK[w] == k)
	if l.any(func(w): return Shop.inside_at(body(w).p) == k):
		return
	told[k] = Purse.day()
	if not l.any(func(w): return main.ledger.lives(w)):
		main.hud.note(Shop.about(k).name, "모두 막배로 돌아갔어요. 볼일은 그대로 봐도 돼요.")
		return
	var in_: bool = INNER.values().any(func(q): return q[0] == k)
	main.hud.note(Shop.about(k).name, ("안쪽 문에 불이 켜져 있어요. " if in_ else "") + "볼일은 그대로 봐도 돼요.")

# ---- the thing you do together
func begin(who: String) -> void:
	if asks(who).is_empty():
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
		_: _play(s.run, NestRooms.ALL[room])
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
## A scene written down step by step in nest_rooms.gd.
func _play(r: int, d: Dictionary) -> void:
	var pick := 0
	for o in d.scene:
		match o[0]:
			"say":
				await s.say(o[1])
			"ask":
				pick = await s.ask(o[1], o[2])
				await s.say(o[3 + pick])
			"press":
				s.shut()
				await s.press(o[1], near(at(o[2][0], o[2][1]), .85))
				main.face(main.P, at(o[3][0], o[3][1]))
				await s.hands(o[4])
			"walk":
				s.shut()
				await s.to(at(o[1][0], o[1][1]), 1.3)
				s.turn_to(at(o[2][0], o[2][1]))
			"call":
				s.quiet()
				s.call_out(o[1])
				await s.wait(1.4)
			"other":
				s.quiet()
				main.hud.bubble(ALSO[room], o[1])
				await s.wait(.6)
			"note":
				main.hud.note(o[1], o[2])
				await s.wait(1.6)
			"quiet", "wait":
				s.quiet()
				await s.wait(o[1])
			"theirs", "both":
				s.quiet()
				var l: Array = [s.her().fig] + ([main.P.fig] if o[0] == "both" else [])
				for f in l:
					f.clip = o[1]
				await s.wait(o[2])
				for f in l:
					if f.clip == o[1]:
						f.clip = ""
						f.take("")
			"sit":
				await _sit_down(o[1], [o[2], o[3]], o[4])
	_finish(r, pick)
## Both of you take a seat, you the nearer one.
func _sit_down(prompt: String, two: Array, tea: bool) -> void:
	var seats: Array = main.shop.room.info.seats
	var front := func(i: int, d := .3) -> Vector2: return at(seats[i][0] + sin(seats[i][2]) * d, seats[i][1] + cos(seats[i][2]) * d)
	s.shut()
	await s.press(prompt, func(): return two.any(func(i): return main.P.p.distance_to(front.call(i)) < 1.3))
	if main.P.p.distance_to(front.call(two[1])) < main.P.p.distance_to(front.call(two[0])):
		two = [two[1], two[0]]
	var c: Array = seats[two[1]]
	var q := s.her()
	if q.p.distance_to(at(c[0], c[1])) < .5:
		put(q, front.call(two[1], .7), c[2])
	main.stop()
	main.glide(front.call(two[0]))
	main.shop.doing("seat")
	await s.to(front.call(two[1], .5), 1.3)
	var low: bool = c.size() > 5
	s._sit(q, at(c[0], c[1]), c[2], "cross" if low else "chair")
	q.fig.seat = c[3]
	q.fig.bed = c[3] + c[4] - Place.walk_y(q.p.x, q.p.y) if low else 0.
	if not low:
		q.fig.root.position.y = c[4]
	if tea:
		main.P.fig.hold_cup(true)
		main.tea = 2
		q.fig.hold_cup(true)
	await s.wait(.8)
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
