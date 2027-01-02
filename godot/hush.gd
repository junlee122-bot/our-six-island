class_name Hush extends RefCounted
## A quiet cup for the tea house (design paper 54): 차롱 wants to know where a cup may be put down so that the rain is not broken off, 뚜깡 wants to know what it is that says 톡.
## On two of three rainy days 뚜깡 comes over from her forge and stands by 차롱's little stand for a while. By the island's own clock, so that all see them in the same places;
## what the two say there is played for whoever is in the room, and waits while you speak to one of them.
## Nothing of it is asked of you. If 뚜깡 cannot come, 차롱 finds a way of her own; whichever is there first is what stays, and the other is no failure.
## What has truly come of it is the island's (`facts`, kept by the server: moshi-server/src/life.ts); that you were there is yours alone (bond.said). Somebody who was in another room has seen nothing.
## With a server that keeps no such book she comes and listens, and nothing more comes of it.
const VISIT := [200., 1060.] # seconds into the day of the sky; the same as in life.ts
const STAND := Vector2(1.95, -1.935) # beside the counter: 차롱 only has to turn to it
const SEAT := {ttukkang = {tea = [2.36, -2.12, -1.15]}} # where a neighbour stands who comes to see another
const TOP := .578 # of the stand
const BARE := Vector3(-.055, 0., .025)
const LINE := 1.5 # seconds for a line, and .085 for each letter of it
## who, which movement, what they say, what it does: take (the cup comes off the stand), put (it stands there again), pad (what they hold lies there now), off (what they hold goes away)
const LIFT := [["charong", "own_reach", "", ""], ["charong", "own_lift", "", "take"], ["charong", "own_cup", "", "put"]]
static var SCENES := {
	"hush.heard": LIFT + [["charong", "own_let", "빗소리가 딱 한 방울 없어졌어요.", ""], ["ttukkang", "listen", "그 톡, 한 번만 더 내 봐.", ""]] + LIFT + [["ttukkang", "", "그 소린 기억할게. 오늘은 못 깎아.", ""], ["charong", "", "네. 급한 소리는 아니니까요.", ""]],
	"hush.made": [["ttukkang", "own_rock", "…여기만 뜨네. 이만큼.", ""], ["ttukkang", "own_rock", "들었어? 하나.", "off"]],
	"hush.try": [["charong", "own_spread", "", "pad"]] + LIFT + [["charong", "own_let", "이쪽이 덜 울리네요. 상 끝에서 두 마디쯤.", ""]],
	"hush.cloth": [["charong", "own_spread", "", "pad"]] + LIFT + [["charong", "own_let", "반 접으니까 잔이 안 흔들려요. 이걸로 할래요.", ""]],
	"hush.set": [["ttukkang", "own_palm", "저번에 그 톡. 이거 깔아 봐.", ""], ["charong", "", "어머. 벌써요?", ""], ["ttukkang", "own_lay", "", "pad"]] + LIFT + [["charong", "own_let", "이거 참 조용하네요. 그런데 잔이 닿았다는 건 조금 알았으면 좋겠어요.", ""],
		["ttukkang", "", "그래서 한쪽은 비워 뒀어. 다시 놔 봐.", ""]] + LIFT + [["ttukkang", "listen", "들었어? 하나.", ""], ["charong", "", "…하나네요. 딱 하나.", ""]],
	"hush.back": [["ttukkang", "own_palm", "저번에 그 톡. 깎아 왔는데.", ""], ["charong", "", "고마워요. 그런데 얇은 천이면 잔이 안 흔들리더라고요. 두 번 해 봤어요.", ""], ["ttukkang", "", "…잘 됐네. 이건 나사 그릇 밑에 쓸게.", "off"], ["charong", "", "들고 와 주신 게 더 반가워요.", ""]],
	"quiet": [["charong", "listen", "오늘은 한 방울도 안 빠지네요.", ""], ["ttukkang", "listen", "응. 그래도 좀 더 들을래.", ""]]}
## What they say of it on another day to somebody who was there.
const AFTER := {
	charong = {"hush.heard": "그날 들으신 그 ‘톡’이요. 뚜깡 씨도 아직 기억하고 있을까요?", "hush.try": "잔 밑에 천 깔아 보던 날 계셨죠? 그 뒤로 상 끝만 보면 손가락을 대 봐요. 두 마디.",
		"hush.cloth": "천을 반 접던 날 보셨죠? 그때 그대로예요. 더 접으면 잔이 기우뚱해요.", "hush.set": "받침 놓던 날 계셨지요. 요즘은 잔보다 받침부터 놓아요.", "hush.back": "받침을 돌려드렸는데도 뚜깡 씨는 잘 됐다고 했어요. 그날 같이 들으셨죠?"},
	ttukkang = {"hush.heard": "그때 찻집에서 들었지? 그 톡. 난 아직 귀에 있어.", "hush.made": "저번에 받침 흔들어 보는 거 봤지. 이제 안 떠.", "hush.set": "받침 놓을 때 있었지. 소리 하나만 났잖아. 하나.", "hush.back": "돌려받은 받침? 나사 그릇 밑에 딱 맞아. 그날 봤으니까 알지."}}
const HERE := {charong = "오늘은 뚜깡 씨도 와 있어요. 차는 아직 한 모금도 안 드셨고요.", ttukkang = "어. 비 와서. 여긴 처마 소리가 다 들려."}
const ASK := "잔 밑에 깐 건 뭐야?"
const TELL := {hush = ["뚜깡 씨가 만들어 준 받침이에요. 잔이 닿는 소리가 딱 하나만 나요.", "그날 들으셨잖아요. 그 하나 나는 받침이에요."], hushcloth = ["얇은 천이에요. 반 접어서 깔면 잔이 안 흔들리더라고요.", "그때 보신 그 천이요. 아직 안 바꿨어요."]}
var main: Node3D
var days: Days
var facts := {} # id -> the round of it
var here := false # there is a server that keeps them
var play := {} # {id, r, i: which beat, t, safe: where to begin again if the cup was in the air, told: lines already said, cup: it is in her hands, on: the beat has begun, hold}
var rest := {} # a scene you went out of: the same hour it goes on from there
var seen := "" # what you have just seen the end of, this hour: id and round
var owed := [] # what the island has not answered yet: [id, round]
var asking := false
var tried := 0.
var still := 0.
var props := {}
var laid := "" # what you have seen laid down since you came in

func _init(d: Days) -> void:
	days = d
	main = d.main

# ---- the book
static func clean(o) -> Dictionary:
	var q := {}
	for k in o if o is Dictionary else {}:
		if SCENES.has(k) and k != "quiet" and (o[k] is float or o[k] is int) and o[k] >= 0:
			q[k] = int(o[k])
	return q
func hear(o) -> void: # from the server; null from one that keeps no such book
	here = o is Dictionary
	facts = clean(o.get("facts")) if here else {}
	if not here: # what you saw laid down was the other island's
		laid = ""
		seen = ""
func _mine() -> void: # played alone it is on your own page
	if main.net.url == "":
		facts = clean(main.purse.mine().get("life"))
func round_() -> int:
	return days.town.round_()
static func _day(r: int) -> int:
	return Kst.at(r * Net.DAYS)
## It was so before this hour began. What comes of this very hour is for its end: a friend who comes in later sees it from its beginning.
func past(id: String) -> bool:
	return facts.has(id) and facts[id] < round_()
func _may() -> bool: # one step a day
	return (main.net.url == "" or here) and not facts.keys().any(func(k): return past(k) and _day(facts[k]) >= _day(round_()))
func _saw(id: String) -> int:
	return int(main.bond.of("charong" if id != "hush.made" else "ttukkang").said.get(id + "_saw", -1))

# ---- what is on
func _rain() -> bool:
	return main.sky.time == "day" and main.sky.weather == "rain" and (main.net.url == "" or Net.sky(main.net.now())[1] == "rain")
## Is 뚜깡 at the tea house at this moment? The same for everybody: the sky, the clock and the island's book say so, and nobody's own page.
func visits(u := days.since()) -> bool:
	if not _rain() or u < VISIT[0] or u > VISIT[1] or posmod(round_(), 3) == 0 or main.ledger and not (main.ledger.lives("ttukkang") and main.ledger.lives("charong")):
		return false
	var out: Array = days.out_today()
	if ["ttukkang", "charong"].any(func(w): return w in out or not days.fair(w).is_empty()):
		return false
	return main.net.url != "" and not here or _next() != ""
## Which scene that is.
func _next() -> String:
	if main.net.url != "" and not here:
		var d := int(main.bond.of("charong").said.get("hush_old", -1))
		return "hush.heard" if d < 0 or d == Purse.day() and not _done("hush.heard") else "quiet"
	if past("hush.set") or past("hush.back"):
		return "quiet"
	if not past("hush.heard"):
		return "hush.heard" if _may() else ""
	if not past("hush.made") or not _may():
		return ""
	return "hush.back" if past("hush.cloth") else "hush.set"
func _done(id: String) -> bool:
	return seen == "%s %d" % [id, round_()]
## What is there to be played before you now, and by whom; "" for nothing.
func _due() -> String:
	_mine()
	if main.shop.id == "tea" and days.s.nests.body("charong") and _at("charong", "tea"):
		if visits():
			return _next() if _at("ttukkang", "tea") else ""
		if _rain() and _may() and not past("hush.set") and not past("hush.cloth") and not (days.since() < VISIT[0] and visits(VISIT[0] + 1.)) and not days.life.now.has("charong") and days.life.done.get("charong", -1) == days.day(): # she has listened by herself: now her own cup
			return "hush.cloth" if past("hush.try") else "hush.try"
	elif past("hush.heard") and not past("hush.made") and _may() and not visits() and main.sky.time != "night" and main.shop.id in ["", "mend"]:
		var q: Dictionary = days.s.nests.body("ttukkang")
		if q and Shop.inside_at(q.p) == main.shop.id and q.p.distance_to(main.P.p) < 7. and _at("ttukkang", main.shop.id):
			return "hush.made"
	return ""
## They stand where they belong, in this very room, and nobody else has them. Without both of them there is nothing to hear, to end or to have seen.
func _at(who: String, room: String) -> bool:
	var q: Dictionary = days.s.nests.body(who)
	if q.is_empty() or q.get("secret", false) or days.going.has(who) or q.has("deck") or q.act != "idle" or Shop.inside_at(q.p) != room or days.s.running() and days.s.who == who or is_same(main.shop.coming.get("q"), q):
		return false
	var k = Nests.where(main, who)
	return k is String and not k.begins_with("out:") and k != Nests.BOAT and q.p.distance_to(Nests.spot(main, who, k)[0]) < .4
func has(who: String) -> bool:
	return not play.is_empty() and who in play.who
static func cast_(id: String) -> Array:
	return ["ttukkang"] if id == "hush.made" else ["charong"] if id in ["hush.try", "hush.cloth"] else ["charong", "ttukkang"]

# ---- from moment to moment
func step(dt: float) -> void:
	tried -= dt
	if owed and not asking and tried <= 0. and here:
		_say()
	if main.shop.id != "tea" and laid:
		laid = ""
	_props()
	if play:
		var back: bool = play.r == round_() and main.shop.id == play.room
		if not back or not play.who.all(func(w): return _at(w, play.room)) or play.id != "hush.made" and play.who.size() == 2 and not visits():
			_drop(back or play.r == round_())
			return
		_on(dt)
		return
	var id := _due() if main.started and main.shop.going.is_empty() and not main.title.visible and not main.talking and not main.book.visible and not days.s.running() else ""
	if id == "" or _done(id) or cast_(id).any(_taken):
		still = 0.
		return
	still += dt
	if still > 1.5:
		still = 0.
		play = {id = id, r = round_(), room = main.shop.id, who = cast_(id), i = 0, t = 0., safe = 0, told = [], cup = false, on = false, hold = false, wait = 0.}
		if rest and rest.id == id and rest.r == play.r:
			play.i = rest.safe
			play.safe = rest.safe
			play.told = rest.told
			play.laid = rest.laid
			laid = rest.laid
		rest = {}
func _taken(who: String) -> bool:
	var q: Dictionary = days.s.nests.body(who)
	return q.fig.clip != "" or q.fig.feel_on or q.has("busy") or q.has("tea") or main.care.has(who)
## Hands free and the cup on its stand, whatever it was.
func _free(all := false) -> void:
	for w in play.who:
		var q: Dictionary = days.s.nests.body(w)
		if q and (q.fig.clip.begins_with("own_") or q.fig.clip == "listen"):
			q.fig.clip = ""
			q.fig.take("")
		if q:
			q.fig.grip = false
			if all and _at(w, play.room):
				q.home = Nests.spot(main, w, Nests.where(main, w))[1]
	play.cup = false
	play.on = false
func _drop_it() -> void: # both hands for something else: from the last place where nothing was in them
	_free()
	play.i = play.safe
	play.erase("hands")
	play.hold = true
	play.wait = 0.
func _drop(keep: bool) -> void:
	_free()
	rest = {id = play.id, r = play.r, safe = play.safe, told = play.told, laid = play.get("laid", "")} if keep else {}
	play = {}
func _on(dt: float) -> void:
	if main.talking or main.book.visible or days.s.running() or not main.shop.going.is_empty():
		if not play.hold and main.talking and main.mate.get("who") in play.who and not days.s.running(): # the cup stays where it is, and so does the other one
			play.hold = true
			play.wait = 0.
			play.hands = play.who.map(func(w): return days.s.nests.body(w).fig.clip)
			for w in play.who:
				days.s.nests.body(w).fig.halt()
		if days.s.running():
			_drop_it()
		return
	if play.hold:
		play.wait += dt
		if play.wait < 1.2 or play.who.any(func(w): return main.care.has(w)):
			return
		if play.has("hands") and play.hands != play.who.map(func(w): return days.s.nests.body(w).fig.clip): # something else was put into them
			_drop_it()
		for w in play.who:
			days.s.nests.body(w).fig.go_on()
		play.hold = false
	for w in play.who:
		var q: Dictionary = days.s.nests.body(w)
		var to: Vector2 = Shop.base("tea") + STAND - q.p if play.room == "tea" else Vector2(sin(q.home), cos(q.home))
		q.home = lerp_angle(q.home, atan2(to.x, to.y), 1. - exp(-dt * 5.))
	var l: Array = SCENES[play.id]
	if play.i >= l.size():
		play.t += dt
		if play.t > 1.6:
			_end()
		return
	var b: Array = l[play.i]
	var f: Figure = days.s.nests.body(b[0]).fig
	if not play.on:
		if f.feel_on:
			return
		play.on = true
		play.t = 0.
		if not play.cup and (b[1] == "own_reach" or b[3] != "put"):
			play.safe = play.i
		f.grip = b[1].begins_with("own_")
		if f.clip != b[1] or b[1]:
			f.clip = ""
			f.clip = b[1]
			f.clip_t = 0.
		if b[1] == "" or b[1] == "listen":
			f.take("")
		if b[3] == "take":
			play.cup = true
		if b[2] and not play.i in play.told:
			play.told.append(play.i)
			main.hud.bubble(b[0], b[2])
		return
	play.t += dt
	var long: float = Figure.clips()[b[1]].t if b[1] else 0.
	if b[2]:
		long = maxf(long, LINE + b[2].length() * .085)
	if play.t < long:
		return
	match b[3]:
		"put":
			play.cup = false
			f.take("")
		"pad":
			laid = f.tool_k
			play.laid = laid
			f.take("")
			f.clip = ""
		"off":
			f.take("")
			f.clip = ""
	play.i += 1
	play.on = false
	if play.i < l.size() and l[play.i][0] == b[0] and l[play.i][1] == "" or play.i >= l.size():
		f.clip = ""
		f.grip = false
	play.t = 0.
func _end() -> void:
	var id: String = play.id
	_free(true)
	seen = "%s %d" % [id, play.r]
	var r: int = play.r
	play = {}
	if id == "quiet":
		return
	if main.net.url == "":
		if not facts.has(id):
			facts[id] = r
			main.purse.mine().life = facts.duplicate()
		_witness(id)
	elif here:
		owed.append([id, r])
		_say()
	else: # a server of an earlier day: she has heard it, and that is all that comes of it
		for w in cast_(id):
			main.bond.of(w).said.hush_old = Purse.day()
		main.keep()
## You were there, and the island says that it was so.
func _witness(id: String) -> void:
	for w in cast_(id):
		main.bond.of(w).said[id + "_saw"] = Purse.day()
	main.keep()
func _say() -> void:
	if owed[0][1] != round_() and not facts.has(owed[0][0]): # too late to be believed
		owed.pop_front()
		return
	asking = true
	tried = 6.
	var o: Array = owed[0]
	main.net.ask("/life", HTTPClient.METHOD_POST, JSON.stringify({r = o[1], id = o[0]}), func(st, a):
		asking = false
		if a is Dictionary and a.has("life") and main.net.newer(a, "life"):
			hear(a.life)
		if st >= 200 and st < 500 and o in owed:
			owed.erase(o)
			if st < 300:
				_witness(o[0]))
func clear() -> void:
	if play:
		_drop(false)
	rest = {}
	still = 0.

# ---- what stands there
func furnish(id: String, into: Node3D) -> void:
	if id != "tea":
		return
	var g := Node3D.new()
	g.position = Vector3(STAND.x, 0., STAND.y)
	g.add_child(Goods.make("cupstand"))
	props = {at = g}
	for k in ["cup", "hush", "hushcloth"]:
		props[k] = Goods.make(k)
		props[k].position.y = TOP
		g.add_child(props[k])
	into.add_child(g)
	Place.put_solid(g, [Shop.base(id).x + STAND.x, Shop.base(id).y + STAND.y, .19, 0., 0.])
	_props()
## What lies under her cup: what the island has of it, or what you have just seen laid there.
func pad() -> String:
	return laid if laid else "hush" if past("hush.set") or _done("hush.set") else "hushcloth" if past("hush.cloth") or _done("hush.cloth") else ""
func _props() -> void:
	if not is_instance_valid(props.get("at")):
		return
	_mine()
	var k := pad()
	props.hush.visible = k == "hush"
	props.hushcloth.visible = k == "hushcloth"
	props.cup.visible = play.is_empty() or not play.cup
	props.cup.position = Vector3(0., TOP, 0.) + BARE * (0. if k else 1.) + Vector3(0., {hush = .025, hushcloth = .016}.get(k, 0.), 0.)

# ---- a word with them
func opening(who: String) -> Array:
	if not AFTER.has(who):
		return []
	var said: Dictionary = main.bond.of(who).said
	if main.shop.id == "tea" and visits() and _at("ttukkang", "tea") and int(said.get("hush_here", -1)) != Purse.day():
		return ["hush_here", [HERE[who]]]
	var last := "" # the latest of what you saw
	for id in AFTER[who]:
		if said.has(id + "_saw") and (last == "" or said[id + "_saw"] > said[last + "_saw"]):
			last = id
	if last and said[last + "_saw"] < Purse.day() and int(said.get("hush_told", -1)) < said[last + "_saw"]:
		return ["hush_told", [AFTER[who][last]]]
	return []
func asks(who: String) -> Array:
	return [[ASK, "hush_what"]] if who == "charong" and main.shop.id == "tea" and pad() and play.is_empty() else []
func answer() -> void:
	var k := pad()
	main.show_lines([TELL[k][int(_saw("hush.set" if k == "hush" else "hush.cloth") >= 0 or laid == k)]], main.end_talk) if k else main.end_talk()
