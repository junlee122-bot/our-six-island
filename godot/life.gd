class_name Life extends RefCounted
## What a resident does for its own sake, between one customer and the next (design paper 54). 차롱 likes to hear where one drop is missing in the rain: she goes to the
## round window, listens, and comes back to her counter. Speak to her and she is there for you at once; if it still rains when you are done, she hears the rest of it,
## and if it does not, she lets it be and never mentions it again. Nobody need help her, and nothing is lost by it.
## Her body has one owner at a time: this one only takes her when nobody else has her, and lets go the moment somebody does (days.gd, story.gd, town.gd, a talk).
## Where she belongs is still Nests.where: on the way back it is asked anew, never remembered.
## It is played where you can see it and nowhere else, so nothing happens on an empty island. While a friend is in the same room she only listens from where she
## stands: two games must never show her in two places.
const WANTS := {charong = {key = "drip", room = "tea", sky = ["rain"], at = Vector2(.55, -2.96), to = Vector2(0., -4.14), clip = "listen", long = 20.,
	hear = ["방금 한 방울, 박자를 놓쳤어요.", "처마 끝이 오늘은 셋씩 세네요.", "창 오른쪽이 조금 늦어요. 어제 그 자리인가."],
	talk = ["아, 손님. 빗소리에서 한 방울이 비어서요. 어디 갔나 듣고 있었어요.", "어머, 오셨어요? 물 끓는 소리 말고 빗소리 듣던 중이었어요."],
	going = ["아, 마침 창가로 가던 참이에요. 비가 어디쯤 떨어지나 궁금해서요."],
	ask = "나도 같이 들어 볼게", so = ["그럼 반 발짝만 이쪽으로요. 말은 안 해도 돼요."],
	shared = ["…지금 거요. 들었죠? 저만 들었나.", "방금요. 거기가 비었어요. 둘이 들으니까 더 잘 비네요."],
	again = ["지난번에 같이 들은 그 한 방울이요. 오늘은 제자리에 떨어졌어요.", "비 오니까 생각났어요. 그때 반 발짝 비켜서 들었잖아요."]}}
const PACE := 1.05
const SOON := 3.5 # she does not turn from you the moment you have finished
const NEAR := 2.8 # who stands so close heard it too
const SPARE := 14. # seconds kept free before the next thing in her day
var main: Node3D
var days: Days
var now := {} # who -> {stage: go, hear, held, back; way, left: seconds still to hear, there: at the window, or from where she stood; said, with: you are listening too}
var idle := {} # who -> how long she has had nothing else to do
var done := {} # who -> the day she heard enough of it
var room := "" # where you were a moment ago

func _init(d: Days) -> void:
	days = d
	main = d.main

# ---- may she
## The island's own weather, not that of a story somebody remembers.
func _sky(w: Dictionary) -> bool:
	return main.sky.weather in w.sky and (main.net.url == "" or Net.sky(main.net.now())[1] in w.sky)
## Seconds until the hour turns and she is expected elsewhere.
func spare() -> float:
	if main.net.url == "":
		return INF
	var m: float = main.trade.minute()
	for e in [Trade.DUSK, Trade.NIGHT, Trade.DAWN, Trade.DAY]:
		if m < e:
			return (e - m) * 60.
	return 0.
## Somebody is about to call her out, or the day has something of its own for her (days.gd, town.gd): then she does not begin what she could not end.
func due(who: String, secs: float) -> bool:
	if main.sky.time != "day":
		return false
	var u := days.since()
	var l := Days.today(days.day())
	for i in 2:
		if who in days.who_of(l[i]) and u < Days.START[i] and Days.START[i] - u < secs:
			return true
	var p := days.town.plan()
	return not p.is_empty() and who in [p.a, p.b] and u < Days.START[2] and Days.START[2] - u < secs
func _time(who: String, secs: float) -> bool:
	return spare() > secs + SPARE and not due(who, secs + SPARE)
func _friends(w: Dictionary) -> bool:
	return main.net.mates.values().any(func(f): return f.here and Shop.inside_at(f.p) == w.room)
## Nobody else has her, and she is where she works.
func _hers(who: String, q: Dictionary) -> bool:
	var s: Story = days.s
	return not (q.is_empty() or q.get("secret", false) or days.going.has(who) or q.has("deck") or is_same(main.shop.coming.get("q"), q) or s.running() and s.who == who or days.town.play and who in [days.town.play.p.get("a"), days.town.play.p.get("b")]
		or days.town.stop(who)) and Nests.where(main, who) == WANTS[who].room and Shop.inside_at(q.p) == WANTS[who].room
func _you() -> bool: # nothing of yours asks for her
	return main.started and not main.title.visible and not main.talking and not main.book.visible and not main.carry.busy() and main.nap.step == "" and not days.s.running()
func _seen(w: Dictionary) -> bool:
	return main.shop.id == w.room
func has(who: String) -> bool:
	return now.has(who)

# ---- from moment to moment
func step(dt: float) -> void:
	for who: String in WANTS:
		var w: Dictionary = WANTS[who]
		var q: Dictionary = days.s.nests.body(who)
		if now.has(who):
			if not _seen(w) or not _hers(who, q):
				release(who)
			else:
				_on(who, w, q, now[who], dt)
			continue
		if room != w.room and main.shop.id == w.room and _hers(who, q) and _sky(w) and main.started and not main.title.visible and done.get(who, -1) != Purse.day() and _time(who, w.long) and not _friends(w) and _free(w) \
				and posmod(hash(who) + Purse.day() + int(main.net.now() / Net.DAYS), 2) == 0: # the door has just opened: she has not waited for you to begin
			if q.has("tea"):
				q.fig.hold_cup(false)
				q.erase("tea")
			q.fig.clip = ""
			q.act = "idle"
			_stand(q, Shop.base(w.room) + w.at, _look(w))
			now[who] = {stage = "hear", left = w.long * .6, there = true, said = false, with = false, at = true, t = 0., way = []}
			continue
		if not (_seen(w) and main.shop.going.is_empty() and _hers(who, q) and _sky(w) and _you()) or q.act != "idle" or q.fig.clip or q.fig.feel_on or q.has("tea") or q.has("busy") or main.care.has(who) or done.get(who, -1) == Purse.day() or not _time(who, w.long):
			idle[who] = 0.
			continue
		idle[who] = idle.get(who, 0.) + dt
		if idle[who] > SOON:
			_begin(who, w, q, w.long)
	room = main.shop.id
func _look(w: Dictionary) -> float:
	return atan2(w.to.x - w.at.x, w.to.y - w.at.y)
func _free(w: Dictionary) -> bool: # nobody stands at the window
	var at: Vector2 = Shop.base(w.room) + w.at
	return main.P.p.distance_to(at) > .75 and Place.stand(at, .25) and not main.crowd.any(func(o): return not WANTS.has(o.who) and o.p.distance_to(at) < .75)
func _begin(who: String, w: Dictionary, q: Dictionary, left: float) -> void:
	idle[who] = 0.
	var at: Vector2 = Shop.base(w.room) + w.at
	var way := []
	if not _friends(w) and _free(w):
		Place.drop_solid(who)
		way = [] if q.p.distance_to(at) < .1 else days.s._round(q.p, at)
		Place.put_solid(who, [q.p.x, q.p.y, .3, 0., 0.])
		if way.is_empty() and q.p.distance_to(at) >= .1: # no way to it just now: from here, then, and only for a moment
			now[who] = {stage = "hear", left = minf(left, 7.), there = false, said = true, with = false, at = false, t = 0., way = []}
			return
	else:
		now[who] = {stage = "hear", left = minf(left, 7.), there = false, said = true, with = false, at = false, t = 0., way = []}
		return
	Place.drop_solid(who)
	now[who] = {stage = "go", left = left, there = true, said = false, with = false, at = false, t = 0., way = way}
func _on(who: String, w: Dictionary, q: Dictionary, o: Dictionary, dt: float) -> void:
	if main.talking and main.mate.get("who") == who or o.stage != "back" and not _you():
		if o.stage != "held":
			if o.stage == "go":
				_stand(q, q.p, q.home) # where the last step fell
			o.stage = "held"
			_hands(q)
		o.t = 0.
		return
	match o.stage:
		"held": # asked once, when you are done: does it still rain, is there time, is the place free?
			o.t += dt
			if o.t < 1.2:
				return
			if _sky(w) and _time(who, o.left) and not (o.there and _friends(w)):
				if not o.there or q.p.distance_to(Shop.base(w.room) + w.at) < .1:
					o.stage = "hear"
					o.t = 0.
				else:
					var keep := o
					_begin(who, w, q, o.left)
					now[who].said = keep.said
					now[who].with = keep.with
					now[who].at = keep.at
			else:
				_home(who, q, o)
		"go":
			if not _sky(w) or _friends(w):
				_home(who, q, o)
			elif _walk(q, o, dt):
				_stand(q, Shop.base(w.room) + w.at, q.home)
				o.stage = "hear"
				o.t = 0.
			elif o.t > 4.: # somebody stands in the way and stays there
				_stand(q, q.p, q.home)
				o.there = false
				o.said = true
				o.left = minf(o.left, 7.)
				o.stage = "hear"
				o.t = 0.
		"hear":
			if o.there:
				q.home = lerp_angle(q.home, _look(w), 1. - exp(-dt * 4.))
			if not _sky(w) or o.there and _friends(w): # it has stopped, or somebody came in: the hand comes down by itself, and nothing is said of it
				if q.fig.clip == "" or _friends(w):
					_hands(q)
					_home(who, q, o)
				return
			if q.fig.clip == "" and not q.fig.feel_on and o.left > 3.:
				q.fig.clip = w.clip
			o.at = o.at or o.there
			o.t += dt
			o.left -= dt
			if not o.said and o.left < w.long * .45:
				o.said = true
				o.with = o.with and main.P.p.distance_to(q.p) < NEAR
				main.hud.bubble(who, _one(w.shared if o.with else w.hear))
				if o.with:
					main.bond.of(who).said[w.key] = Purse.day()
					main.keep()
			if o.left <= 0. and q.fig.clip == "":
				if o.there:
					done[who] = Purse.day()
				else:
					done[who] = Purse.day() if not _friends(w) else done.get(who, -1)
					idle[who] = -40.
				_home(who, q, o)
		"back":
			if _walk(q, o, dt) or o.t > 6.:
				release(who)
## Back to where the hour has her now, which need not be where she began.
func _home(who: String, q: Dictionary, o: Dictionary) -> void:
	var to: Array = Nests.spot(main, who, Nests.where(main, who))
	if q.p.distance_to(to[0]) < .1:
		release(who)
		return
	Place.drop_solid(who)
	o.way = days.s._round(q.p, to[0])
	o.stage = "back"
	o.t = 0.
	if o.way.is_empty():
		release(who)
## One step along the way; true at the end of it. Whoever stands in front of her is waited for.
func _walk(q: Dictionary, o: Dictionary, dt: float) -> bool:
	if o.way.is_empty():
		q.v = 0.
		return true
	var d: Vector2 = o.way[0] - q.p
	if d.length() < .06:
		o.way.pop_front()
		return _walk(q, o, dt)
	var fwd := d.normalized()
	var by: Vector2 = main.P.p - q.p
	if by.length() < .75 and by.dot(fwd) > .1:
		q.v = move_toward(q.get("v", 0.), 0., dt * 6.)
		o.t += dt
		return false
	o.t = 0. if o.stage == "go" else o.t + dt * .4
	q.v = move_toward(q.get("v", 0.), PACE, dt * 3.)
	q.p = q.p.move_toward(o.way[0], q.v * dt)
	q.home = lerp_angle(q.home, atan2(fwd.x, fwd.y), 1. - exp(-dt * 7.))
	q.fig.root.position = Vector3(q.p.x, Place.walk_y(q.p.x, q.p.y), q.p.y)
	return false
func _stand(q: Dictionary, at: Vector2, a: float) -> void:
	q.p = at
	q.home = a
	q.v = 0.
	q.fig.root.position = Vector3(at.x, Place.walk_y(at.x, at.y), at.y)
	Place.put_solid(q.who, [at.x, at.y, .3, 0., 0.])
func _hands(q: Dictionary) -> void: # only what this began is ended here
	if q.fig.clip == WANTS[q.who].clip:
		q.fig.clip = ""
		q.fig.take("")
## She is nobody's again. Out of your sight she is simply at her place; before your eyes she stays where she stands, and the day takes her from there (shop.gd, hours).
func release(who: String) -> void:
	if not now.has(who):
		return
	now.erase(who)
	idle[who] = minf(idle.get(who, 0.), 0.)
	var q: Dictionary = days.s.nests.body(who)
	if q.is_empty():
		return
	_hands(q)
	if q.get("secret", false) or days.going.has(who) or days.s.running() and days.s.who == who: # somebody else has her already: nothing of theirs is touched
		return
	var k = Nests.where(main, who)
	if k == WANTS[who].room and Shop.inside_at(q.p) == k:
		var to: Array = Nests.spot(main, who, k)
		if not _seen(WANTS[who]) or q.p.distance_to(to[0]) < .35:
			_stand(q, to[0], to[1])
			Days.mark(q, Days.node(who, k, main.sky.time))
			return
	_stand(q, q.p, q.home)
func clear() -> void:
	for who in now.keys():
		release(who)
	idle = {}

# ---- a word with her
func _one(l: Array) -> String:
	return l[posmod(Purse.day(), l.size())]
## For Bond.opening. What she was at when you spoke to her; or, on another day of rain, what the two of you heard. Who was not there is told nothing of it.
func opening(who: String) -> Array:
	if not WANTS.has(who):
		return []
	var w: Dictionary = WANTS[who]
	if now.has(who) and now[who].there and now[who].stage != "back" and _sky(w):
		return ["", [_one(w.talk if now[who].at else w.going)]]
	var with: int = int(main.bond.of(who).said.get(w.key, -1))
	if _sky(w) and with >= 0 and with < Purse.day() and int(main.bond.of(who).said.get(w.key + "_told", -1)) < with:
		return [w.key + "_told", [_one(w.again)]]
	return []
func asks(who: String) -> Array:
	return [[WANTS[who].ask, "life_with"]] if now.has(who) and now[who].there and not now[who].with and not now[who].said and _sky(WANTS[who]) and _time(who, now[who].left) else []
func answer(who: String) -> void:
	if now.has(who):
		now[who].with = true
	main.show_lines(WANTS[who].so, main.end_talk)
