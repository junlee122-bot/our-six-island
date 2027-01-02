class_name Life extends RefCounted
## What a resident does for its own sake, between one customer and the next (design paper 54). 차롱 likes to hear where one drop is missing in the rain: she goes to the
## round window, listens, and comes back to her counter. 마키마 wants a last button that can be done up without looking, and tries it on a coat front of her own.
## Speak to them and they are there for you at once; when you are done they do the rest of it and not all of it again, and if the reason is gone they let it be and never mention it.
## Nobody need help them, and nothing is lost by it.
## A body has one owner at a time: this one only takes it when nobody else has it, and lets go the moment somebody does (days.gd, story.gd, town.gd, a talk).
## Where they belong is still Nests.where: on the way back it is asked anew, never remembered.
## It is played where you can see it and nowhere else, so nothing happens on an empty island. While a friend is in the same room they only do a little of it from where
## they stand: two games must never show them in two places.
## `at` are the places for it, the best one first; whoever is on the way to one has it (taken). `steps` are done one after the other, `ends` is how it ends, by the day and the same for
## everybody; without them the same `clip` goes on for `long`. What is remembered is each friend's own: `again` who did it with them, `first` who met them over it, `saw` who saw it to its end.
static var WANTS := {charong = {key = "drip", room = "tea", sky = ["rain"], at = [Vector2(.55, -2.96)], to = Vector2(0., -4.14), clip = "listen", long = 20.,
	hear = ["방금 한 방울, 박자를 놓쳤어요.", "처마 끝이 오늘은 셋씩 세네요.", "창 오른쪽이 조금 늦어요. 어제 그 자리인가."],
	talk = ["아, 손님. 빗소리에서 한 방울이 비어서요. 어디 갔나 듣고 있었어요.", "어머, 오셨어요? 물 끓는 소리 말고 빗소리 듣던 중이었어요."],
	going = ["아, 마침 창가로 가던 참이에요. 비가 어디쯤 떨어지나 궁금해서요."],
	hello = "아, 처음 뵙는 분이네요. 빗소리 듣느라 문소리를 늦게 들었어요.",
	ask = "나도 같이 들어 볼게", so = ["그럼 반 발짝만 이쪽으로요. 말은 안 해도 돼요."],
	shared = ["…지금 거요. 들었죠? 저만 들었나.", "방금요. 거기가 비었어요. 둘이 들으니까 더 잘 비네요."],
	again = ["지난번에 같이 들은 그 한 방울이요. 오늘은 제자리에 떨어졌어요.", "비 오니까 생각났어요. 그때 반 발짝 비켜서 들었잖아요."]},
	makima = {key = "button", room = "clothes", sky = [], at = [Vector2(3.05, -1.75), Vector2(2.1, -1.75)], to = Vector2(1.3, .8), lie = ["seam", "seamknot"], knot = 3,
	steps = [["own_feel", "위치가 뻔한데도 막상 입으면 보이지가 않네요."], ["own_feel"], ["own_sew", {who = "gwen", ask = "구멍을 조금만 더 넓히면 금방인데요!", say = "저절로 풀리면 더 자주 잡아야 하잖아요."}], ["own_blind"]],
	ends = [[["own_blind", "안 보고도 찾아지네요. 좋아요."]], [["own_prick"], ["own_undo", "편하자고 한 일인데 따갑게 둘 수는 없지요."]]],
	show = ["own_collar", "이렇게 찾아보실래요? 필요하시면 그때 도울게요."],
	talk = ["어서 오세요. 단추 하나를 안 보고 잠가 보던 중이었어요.", "왔네요. 손님이 먼저예요. 단추는 기다릴 줄 알거든요."],
	going = ["마침 창가로 가던 참이에요. 시험해 볼 단추가 하나 있어서요."],
	hello = "처음 뵙는 얼굴이네요. 단추를 잡고 있어서 손부터 비웠어요.",
	ask = "나도 눈 감고 찾아볼게", tries = ["own_try", "own_tryknot"], so = [["눈은 감고요. 깃 안쪽부터 천천히요.", "…구멍에서 헤매시네요. 저도 거기예요. 그래서 안쪽에 매듭을 하나 대 보려고요."], ["눈은 감고요. 작은 매듭이 먼저 닿을 거예요.", "…찾으셨네요. 저는 손 안 댔어요."]],
	again = ["그때 눈 감고 찾으셨던 단추요. 손이 저보다 덜 급하시던데요.", "단추 찾을 때 눈을 꼭 감으시더라고요. 저는 실눈을 떴거든요. 비밀이에요."],
	first = ["처음 뵌 날엔 제가 단추를 쥐고 있었죠. 오늘은 두 손 다 비워 뒀어요."],
	saw = [["지난번에 보신 매듭, 그대로 뒀어요. 아직은 따갑지 않네요."], ["지난번에 풀던 매듭이요. 더 작게 묶으면 어떨까, 그 생각을 하고 있었어요."]],
	beside = {gwen = "마키마 씨요? 단추랑 눈싸움하는 중이에요! 가위로 한 번만 싹둑하면 금방인데, 그건 안 된대요."}}}
const PROPS := {clothes = [["seamstool", 3.72, -1.38, .22]]} # what stands in the room for it: goods, where, and how far round it nobody walks
const PACE := 1.05
const SOON := 3.5 # she does not turn from you the moment you have finished
const NEAR := 2.8 # who stands so close heard it too
const SPARE := 14. # seconds kept free before the next thing in her day
var main: Node3D
var days: Days
var now := {} # who -> {stage: go, hear, show, held, back; way, goal, left: seconds still to do, i: which step, there: at the place for it, or from where they stood; said, with: you are at it too}
var rest := {} # who -> what they had not finished when you went out; the same day they go on from there
var idle := {} # who -> how long they have had nothing else to do
var done := {} # who -> the day they had enough of it
var lie := {} # who -> what they try it on, where it lies while their hands are free
var turn := 0
var room := "" # where you were a moment ago

func _init(d: Days) -> void:
	days = d
	main = d.main

# ---- may they
## The island's own weather, not that of a story somebody remembers.
func _sky(w: Dictionary) -> bool:
	return w.sky.is_empty() or main.sky.weather in w.sky and (main.net.url == "" or Net.sky(main.net.now())[1] in w.sky)
## Seconds until the hour turns and they are expected elsewhere.
func spare() -> float:
	if main.net.url == "":
		return INF
	var m: float = main.trade.minute()
	for e in [Trade.DUSK, Trade.NIGHT, Trade.DAWN, Trade.DAY]:
		if m < e:
			return (e - m) * 60.
	return 0.
## Somebody is about to call them out, or the day has something of its own for them (days.gd, town.gd): then they do not begin what they could not end.
func due(who: String, secs: float) -> bool:
	if main.sky.time != "day":
		return false
	var u := days.since()
	if who == "charong" and (days.hush.visits() or u < Hush.VISIT[0] and Hush.VISIT[0] - u < secs and days.hush.visits(Hush.VISIT[0] + 1.)): # she has company, or is about to
		return true
	var l := Days.today(days.day())
	for i in 2:
		if who in days.who_of(l[i]) and u < Days.START[i] and Days.START[i] - u < secs:
			return true
	var p := days.town.plan()
	return not p.is_empty() and who in [p.a, p.b] and u < Days.START[2] and Days.START[2] - u < secs
func _time(who: String, secs: float) -> bool:
	return spare() > secs + SPARE and not due(who, secs + SPARE)
func _friends(w: Dictionary) -> bool: # in the moment that is meant for it all of you see the same, and she need not mind who comes in
	return not _ours(w) and _others(w)
func _others(w: Dictionary) -> bool:
	return main.net.mates.values().any(func(f): return f.here and Shop.inside_at(f.p) == w.room)
## Nobody else has them, and they are where they work.
func _hers(who: String, q: Dictionary) -> bool:
	var s: Story = days.s
	return not (q.is_empty() or q.get("secret", false) or days.going.has(who) or q.has("deck") or is_same(main.shop.coming.get("q"), q) or s.running() and s.who == who or days.town.play and who in [days.town.play.p.get("a"), days.town.play.p.get("b")]
		or days.town.stop(who)) and Nests.where(main, who) == WANTS[who].room and Shop.inside_at(q.p) == WANTS[who].room
var any := false # for the checks: whenever there is time for it, and not only when the day has drawn it (spare.gd)
func _ours(w: Dictionary) -> bool:
	return not any and days.spare.sig(WANTS.find_key(w))
## They have had enough of it today, unless a friend beside you sees them at it now.
func _had(who: String) -> bool:
	return done.get(who, -1) == days.day() and not (_ours(WANTS[who]) and _others(WANTS[who]))
func _you() -> bool: # nothing of yours asks for them
	return main.started and not main.title.visible and not main.talking and not main.book.visible and not main.carry.busy() and main.nap.step == "" and not days.s.running()
func _seen(w: Dictionary) -> bool:
	return main.shop.id == w.room
func has(who: String) -> bool:
	return now.has(who) or days.hush.has(who) or days.spare.now.has(who)
func taken_by(who: String) -> bool: # by this or by what the island has of theirs, and not by any free moment
	return now.has(who) or days.hush.has(who)

# ---- what there is to do, and where
## The steps of a day, with its end.
func steps(w: Dictionary, day := days.day()) -> Array:
	return w.steps + w.ends[end(w, day)] if w.has("steps") else []
static func end(w: Dictionary, day: int) -> int:
	return posmod(day, w.ends.size()) if w.has("ends") else 0
func _long(w: Dictionary, i := 0) -> float:
	return steps(w).slice(i).reduce(func(s, k): return s + Figure.clips()[k[0]].t, 0.) if w.has("steps") else w.long
## Is somebody else there, or on the way there? You, a friend, any neighbour but oneself: who stands there, who has set out for it (here or in days.gd), and what is put down there.
func taken(who: String, at: Vector2) -> bool:
	return main.P.p.distance_to(at) < .75 or main.net.mates.values().any(func(f): return f.here and f.p.distance_to(at) < .75) \
		or main.crowd.any(func(o): return o.who != who and o.p.distance_to(at) < .75) \
		or now.keys().any(func(o): return o != who and now[o].there and now[o].stage != "back" and now[o].goal.distance_to(at) < .75) \
		or days.spare.now.keys().any(func(o): return o != who and days.spare.now[o].stage == "go" and days.spare.now[o].goal.distance_to(at) < .75) \
		or days.going.keys().any(func(o): return o != who and days.going[o].to is Array and days.going[o].to[0].distance_to(at) < .75) or not Place.stand(at, .25)
## The first place for it that is free, or INF. Their own body is no hindrance to themselves.
func _pick(who: String, w: Dictionary, q: Dictionary, not_this := Vector2.INF) -> Vector2:
	Place.drop_solid(who)
	for p: Vector2 in w.at:
		var at: Vector2 = Shop.base(w.room) + p
		if at.distance_to(not_this) > .1 and not taken(who, at) and (q.p.distance_to(at) < .1 or days.s._round(q.p, at)):
			_here(q)
			return at
	_here(q)
	return Vector2.INF
func _here(q: Dictionary) -> void:
	Place.put_solid(q.who, [q.p.x, q.p.y, .3, 0., 0.])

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
			_lie(who, w)
			continue
		if rest.has(who) and rest[who].day != days.day():
			rest.erase(who)
		if room != w.room and main.shop.id == w.room and _hers(who, q) and _sky(w) and main.started and not main.title.visible and not _had(who) and not rest.has(who) and _time(who, _long(w)) and not _friends(w) \
				and (any and posmod(hash(who) + days.day() + int(main.net.now() / Net.DAYS), 2) == 0 or _ours(w)): # the door has just opened: they have not waited for you to begin
			var at := _pick(who, w, q)
			if at != Vector2.INF:
				if q.has("tea"):
					q.fig.hold_cup(false)
					q.erase("tea")
				q.fig.clip = ""
				q.act = "idle"
				_stand(q, at, _look(w, at))
				now[who] = _new(at)
				now[who].stage = "hear"
				now[who].at = true
				now[who].i = 1 if w.has("steps") else 0
				now[who].told = [0]
				now[who].left = _long(w) * .6
				_lie(who, w)
				continue
		_lie(who, w)
		if not (any or _ours(w)) or days.spare.now.has(who) or not (_seen(w) and main.shop.going.is_empty() and _hers(who, q) and _sky(w) and _you()) or q.act != "idle" or q.fig.clip or q.fig.feel_on or q.has("tea") or q.has("busy") or main.care.has(who) or _had(who) or not _time(who, _left(who, w)):
			idle[who] = 0.
			continue
		idle[who] = idle.get(who, 0.) + dt
		if idle[who] > SOON:
			_begin(who, w, q)
	room = main.shop.id
func _left(who: String, w: Dictionary) -> float:
	return (_long(w, rest[who].i) if w.has("steps") else rest[who].left) if rest.has(who) else _long(w)
func _look(w: Dictionary, at: Vector2) -> float:
	var to: Vector2 = Shop.base(w.room) + w.to - at
	return atan2(to.x, to.y)
func _new(at: Vector2) -> Dictionary:
	turn += 1
	return {stage = "go", goal = at, there = at != Vector2.INF, left = 0., i = 0, told = [], said = false, with = false, at = false, shown = false, t = 0., way = [], n = turn, again = 0}
func _begin(who: String, w: Dictionary, q: Dictionary, not_this := Vector2.INF) -> void:
	idle[who] = 0.
	var at := Vector2.INF if _friends(w) else _pick(who, w, q, not_this)
	var o := _new(at)
	o.left = _left(who, w)
	if at == Vector2.INF: # no place for it just now: from here, then, and only for a moment. That is a thing of its own: what was begun at the window waits as it is
		o.left = _long(w)
		now[who] = o
		_from_here(q, o)
		return
	if rest.has(who):
		for k in ["i", "told", "said", "with", "shown"]:
			o[k] = rest[who][k]
		rest.erase(who)
	now[who] = o
	Place.drop_solid(who)
	o.way = [] if q.p.distance_to(at) < .1 else days.s._round(q.p, at)
func _from_here(q: Dictionary, o: Dictionary) -> void:
	_stand(q, q.p, q.home)
	o.there = false
	o.goal = Vector2.INF
	o.stage = "hear"
	o.t = 0.
func _on(who: String, w: Dictionary, q: Dictionary, o: Dictionary, dt: float) -> void:
	if main.talking and main.mate.get("who") == who or o.stage != "back" and not _you():
		if o.stage != "held":
			if o.stage == "go":
				_stand(q, q.p, q.home) # where the last step fell
			o.stage = "held"
			if main.talking and main.mate.get("who") == who and o.there and o.at and w.has("show") and not o.shown: # shown on their own collar, never on yours
				_hands(q)
				o.shown = true
				q.fig.clip = w.show[0]
			elif main.talking and not main.care.has(who) and not q.fig.feel_on and q.fig.clip: # the hands stay where they are
				q.fig.halt()
			else:
				_hands(q)
		o.t = 0.
		return
	if q.fig.still and o.stage != "held": # spoken to and left again within a moment
		q.fig.go_on()
	match o.stage:
		"held": # asked once, when you are done: is there still a reason for it, is there time, is the place free?
			o.t += dt
			if o.t < 1.2:
				return
			if q.fig.still:
				if _sky(w) and not (o.there and _friends(w)) and _time(who, _long(w, o.i) if w.has("steps") else o.left):
					o.t = Figure.clips()[q.fig.clip].t # not the line of this step once more
					q.fig.go_on()
					o.stage = "hear"
					return
				_hands(q)
			if q.fig.clip == "" and _sky(w) and _time(who, _long(w, o.i) if w.has("steps") else o.left) and not (o.there and _friends(w)):
				if not o.there or q.p.distance_to(o.goal) < .1:
					o.stage = "hear"
					o.t = 0.
				else:
					var keep := o
					_put_by(who, o)
					_begin(who, w, q)
					now[who].at = keep.at
			elif q.fig.clip == "":
				_let(who, w, q, o)
		"go":
			if not _sky(w) or _friends(w):
				_let(who, w, q, o)
			elif q.p.distance_to(o.goal) > .5 and q.p.distance_to(o.goal) < 1.6 and taken(who, o.goal): # somebody was there first: the next one, if there is one
				_stand(q, q.p, q.home)
				_other(who, w, q, o)
			elif _walk(q, o, dt):
				_stand(q, o.goal, q.home)
				o.stage = "hear"
				o.t = 0.
			elif o.t > 4.: # somebody stands in the way and stays there
				_stand(q, q.p, q.home)
				_other(who, w, q, o)
		"show": # a customer has come up to them: that comes first
			o.t += dt
			var by: Vector2 = main.P.p - q.p
			q.home = lerp_angle(q.home, atan2(by.x, by.y), 1. - exp(-dt * 6.))
			if q.fig.clip == "" and (by.length() > 2.4 or o.t > 8.):
				o.stage = "hear"
				o.t = 0.
		"hear":
			if o.there:
				q.home = lerp_angle(q.home, _look(w, o.goal), 1. - exp(-dt * 4.))
			if not _sky(w) or o.there and _friends(w): # the reason is gone, or somebody came in: the hand comes down by itself, and nothing is said of it
				if q.fig.clip == "" or _friends(w) or w.has("steps"):
					_hands(q)
					_let(who, w, q, o)
				return
			o.at = o.at or o.there
			o.t += dt
			if w.has("steps"):
				_do(who, w, q, o)
			else:
				_listen(who, w, q, o, dt)
		"back":
			if _walk(q, o, dt) or o.t > 6.:
				release(who)
## The same thing for a while, with one line in it.
func _listen(who: String, w: Dictionary, q: Dictionary, o: Dictionary, dt: float) -> void:
	if not o.there and o.t > 7.:
		if q.fig.clip == "":
			_enough(who, w, q, o)
		return
	if q.fig.clip == "" and not q.fig.feel_on and o.left > 3. and (o.there or o.t < 4.):
		q.fig.clip = w.clip
	if not o.there:
		return
	o.left -= dt
	if not o.said and o.left < w.long * .45:
		o.said = true
		o.with = o.with and main.P.p.distance_to(q.p) < NEAR
		main.hud.bubble(who, _one(w.shared if o.with else w.hear))
		if o.with:
			main.bond.of(who).said[w.key] = days.day()
			main.keep()
	if o.left <= 0. and q.fig.clip == "":
		_enough(who, w, q, o)
## One step after the other. A step that was broken off is done again from its beginning, what came before it is not.
func _do(who: String, w: Dictionary, q: Dictionary, o: Dictionary) -> void:
	if o.there and w.has("show") and not o.shown and main.P.p.distance_to(q.p) < 1.7 and main.P.act != "sit":
		o.shown = true
		_hands(q)
		q.fig.clip = w.show[0]
		main.hud.bubble(who, w.show[1])
		o.stage = "show"
		o.t = 0.
		return
	var l := steps(w)
	var s: Array = l[o.i] if o.there else w.steps[0]
	if not o.there and o.get("begun", false) and q.fig.clip == "":
		_enough(who, w, q, o)
		return
	if q.fig.clip != s[0] or o.get("on", -1) != o.i: # the same movement twice is two of them
		if q.fig.feel_on:
			return
		q.fig.grip = o.there
		q.fig.clip = s[0]
		o.begun = true
		o.on = o.i
		o.t = 0.
		if o.there and s.size() > 1 and s[1] is String and not o.i in o.told:
			o.told.append(o.i)
			main.hud.bubble(who, s[1])
		return
	if o.there and s.size() > 1 and s[1] is Dictionary: # only if the other one is really there and has nothing else in hand
		var b: Dictionary = days.s.nests.body(s[1].who)
		if not o.i in o.told and o.t > .8:
			o.told.append(o.i)
			if b and Shop.inside_at(b.p) == w.room and b.act == "idle" and not b.get("secret", false) and not main.care.has(s[1].who) and not days.going.has(s[1].who):
				o.reply = o.i
				main.hud.bubble(s[1].who, s[1].ask)
		elif o.get("reply", -1) == o.i and o.t > 3.6:
			o.reply = -1
			main.hud.bubble(who, s[1].say)
	if not o.there or not q.fig.done():
		return
	o.i += 1
	if o.i >= l.size():
		_hands(q)
		if w.has("saw") and _seen(w): # from beginning to end, before your eyes; a friend elsewhere on the island has seen nothing
			main.bond.of(who).said[w.key + "_saw"] = days.day()
			main.keep()
		_enough(who, w, q, o)
func _enough(who: String, w: Dictionary, q: Dictionary, o: Dictionary) -> void:
	if o.there or not _friends(w) and not w.has("steps") and not rest.has(who):
		done[who] = days.day()
		rest.erase(who)
	if not o.there:
		idle[who] = -40.
	_hands(q)
	_home(who, q, o)
## It is let go before its end. If it was only for somebody's sake the rest is for later the same day; if there is no reason for it any more, that was it.
func _let(who: String, w: Dictionary, q: Dictionary, o: Dictionary) -> void:
	if _sky(w):
		_put_by(who, o)
	else:
		rest.erase(who)
	_home(who, q, o)
func _put_by(who: String, o: Dictionary) -> void:
	if o.at or o.i > 0 or o.said or o.with:
		rest[who] = {day = days.day(), i = o.i, left = o.left, told = o.told, said = o.said, with = o.with, shown = o.shown}
func _other(who: String, w: Dictionary, q: Dictionary, o: Dictionary) -> void:
	_put_by(who, o)
	if o.again > 0 or _pick(who, w, q, o.goal) == Vector2.INF:
		_from_here(q, o)
		return
	_begin(who, w, q, o.goal)
	now[who].again = o.again + 1
## Back to where the hour has them now, which need not be where they began.
func _home(who: String, q: Dictionary, o: Dictionary) -> void:
	var to: Array = Nests.spot(main, who, Nests.where(main, who))
	o.stage = "back"
	if q.p.distance_to(to[0]) < .1:
		release(who)
		return
	Place.drop_solid(who)
	o.way = days.s._round(q.p, to[0])
	o.t = 0.
	if o.way.is_empty():
		release(who)
## One step along the way; true at the end of it. Whoever is in front is waited for.
func _walk(q: Dictionary, o: Dictionary, dt: float) -> bool:
	if o.way.is_empty():
		q.v = 0.
		return true
	var d: Vector2 = o.way[0] - q.p
	if d.length() < .06:
		o.way.pop_front()
		return _walk(q, o, dt)
	var fwd := d.normalized()
	if _ahead(q, o, fwd):
		q.v = move_toward(q.get("v", 0.), 0., dt * 6.)
		if q.v == 0.:
			_here(q) # who waits is something to walk round
		o.t += dt
		return false
	Place.drop_solid(q.who)
	o.again_in = o.get("again_in", 0.) - dt
	if o.again_in < 0. and main.crowd.any(func(b): return b.who != q.who and b.p.distance_to(q.p) < .68 and (b.p - q.p).dot(fwd) > .25): # somebody has come to stand there since: round them, then
		o.again_in = 1.
		var l: Array = days.s._round(q.p, o.way[-1])
		if l:
			o.way = l
			return false
	o.t = 0. if o.stage == "go" else o.t + dt * .4
	q.v = move_toward(q.get("v", 0.), PACE, dt * 3.)
	q.p = q.p.move_toward(o.way[0], q.v * dt)
	q.home = lerp_angle(q.home, atan2(fwd.x, fwd.y), 1. - exp(-dt * 7.))
	q.fig.root.position = Vector3(q.p.x, Place.walk_y(q.p.x, q.p.y), q.p.y)
	return false
## Of two who walk towards each other the one who set out first goes on, and the day's own errands go before both.
func _ahead(q: Dictionary, o: Dictionary, fwd: Vector2) -> bool:
	var near := func(p: Vector2, r: float): return p.distance_to(q.p) < r and (p - q.p).dot(fwd) > .1
	if near.call(main.P.p, .75):
		return true
	for b in main.crowd:
		if b.who != q.who and near.call(b.p, .7) and (days.going.has(b.who) or now.has(b.who) and now[b.who].stage in ["go", "back"] and now[b.who].n < o.n):
			return true
	return false
func _stand(q: Dictionary, at: Vector2, a: float) -> void:
	q.p = at
	q.home = a
	q.v = 0.
	q.fig.root.position = Vector3(at.x, Place.walk_y(at.x, at.y), at.y)
	_here(q)
func _hands(q: Dictionary) -> void: # only what this began is ended here
	if q.fig.clip == WANTS[q.who].get("clip", "") or q.fig.clip.begins_with("own_"):
		q.fig.grip = false
		q.fig.clip = ""
		q.fig.take("")
## They are nobody's again. Out of your sight they are simply at their place; before your eyes they stay where they stand, and the day takes them from there (shop.gd, hours).
func release(who: String) -> void:
	if not now.has(who):
		return
	if now[who].stage != "back" and done.get(who, -1) != days.day() and _sky(WANTS[who]):
		_put_by(who, now[who])
	now.erase(who)
	idle[who] = minf(idle.get(who, 0.), 0.)
	var q: Dictionary = days.s.nests.body(who)
	if q.is_empty():
		return
	_hands(q)
	if q.get("secret", false) or days.going.has(who) or days.s.running() and days.s.who == who: # somebody else has them already: nothing of theirs is touched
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
	days.hush.clear()
	for who in now.keys():
		release(who)
	idle = {}
	rest = {}

# ---- the things for it
## Called when a room is built (shop.gd).
func furnish(id: String, into: Node3D) -> void:
	days.hush.furnish(id, into)
	for p in PROPS.get(id, []):
		var g := Goods.make(p[0])
		g.position = Vector3(p[1], 0., p[2])
		into.add_child(g)
		Place.put_solid(g, [Shop.base(id).x + p[1], Shop.base(id).y + p[2], p[3], 0., 0.])
	for who in WANTS:
		var w: Dictionary = WANTS[who]
		if w.room == id and w.has("lie"):
			var l := Node3D.new()
			l.position = Vector3(PROPS[id][0][1] - .04, .512, PROPS[id][0][2] + .02)
			l.rotation = Vector3(-PI / 2., .5, 0.)
			for k in w.lie:
				l.add_child(Goods.make(k))
			into.add_child(l)
			lie[who] = l
## It lies there as far as they have come with it, and is gone from there while somebody has it in hand.
func _lie(who: String, w: Dictionary) -> void:
	var l = lie.get(who)
	if not is_instance_valid(l):
		return
	var q: Dictionary = days.s.nests.body(who)
	var held := func(f: Figure): return Figure.clips().get(f.clip, {}).get("tool", "") in w.lie or f.tool_k in w.lie
	l.visible = not (q and held.call(q.fig)) and not held.call(main.P.fig)
	for i in 2:
		l.get_child(i).visible = i == int(knotted(who))
## Is the knot in it? Until the day has shown that it pricks.
func knotted(who: String) -> bool:
	var w: Dictionary = WANTS[who]
	if done.get(who, -1) == days.day():
		return end(w, days.day()) == 0
	return (now[who].i if now.has(who) and now[who].there else rest[who].i if rest.has(who) else 0) >= w.knot

# ---- a word with them
func _one(l: Array, day := days.day()) -> String:
	return l[posmod(day, l.size())]
## Are they at it, or on the way to it, as you come up to them?
func _busy(who: String) -> bool:
	return WANTS.has(who) and now.has(who) and now[who].there and now[who].stage != "back" and _sky(WANTS[who])
## The very first word you hear of them, if they have something in hand. That is a beginning of its own, and only yours.
func hello(who: String) -> Array:
	if not _busy(who):
		return []
	if WANTS[who].has("first"):
		main.bond.of(who).said[WANTS[who].key + "_first"] = days.day()
	return [WANTS[who].hello]
## For Bond.opening. What they were at when you spoke to them; or, on another day, what the two of you had of it: who did it with them, who met them over it, who looked on.
## Who was not there is told nothing of it.
## Do their hands stay on what they have in them while you talk?
func keeps(who: String) -> bool:
	var q: Dictionary = days.s.nests.body(who) if who != "gabung" else {}
	return q and q.fig.clip and not q.fig.feel_on and (now.has(who) and not WANTS[who].has("show") or now.has(who) and now[who].shown or who in days.hush.play.get("who", []) or days.glint.has_method("keeps") and days.glint.keeps(who))
func opening(who: String) -> Array:
	var v := days.hush.opening(who) + days.glint.opening(who)
	if v:
		return v
	v = _opening(who)
	return v if v else days.spare.opening(who)
func _opening(who: String) -> Array:
	for k in WANTS: # a neighbour who has it before their eyes
		if WANTS[k].get("beside", {}).has(who) and _busy(k) and now[k].at and _seen(WANTS[k]) and Shop.inside_at(days.s.nests.body(who).get("p", Vector2.ZERO)) == WANTS[k].room and int(main.bond.of(who).said.get(WANTS[k].key + "_by", -1)) != days.day():
			return [WANTS[k].key + "_by", [WANTS[k].beside[who]]]
	if not WANTS.has(who):
		return []
	var w: Dictionary = WANTS[who]
	if _busy(who):
		return ["", [_one(w.talk)] + ([w.show[1]] if w.has("show") else []) if now[who].at else [_one(w.going)]]
	var said: Dictionary = main.bond.of(who).said
	for k in [["", "again"], ["_first", "first"], ["_saw", "saw"]]:
		var d: int = int(said.get(w.key + k[0], -1))
		if _sky(w) and w.has(k[1]) and d >= 0 and d < days.day() and int(said.get(w.key + "_told", -1)) < d:
			var l: Array = w[k[1]]
			return [w.key + "_told", [_one(l[end(w, d)] if l[0] is Array else l)]]
	return []
func asks(who: String) -> Array:
	return days.hush.asks(who) + days.glint.asks(who) + days.spare.asks(who) + ([[WANTS[who].ask, "life_with"]] if _busy(who) and not now[who].with and not now[who].said and (now[who].at or not WANTS[who].has("steps")) and _time(who, _left(who, WANTS[who])) else [])
func answer(who: String) -> void:
	var w: Dictionary = WANTS[who]
	if not now.has(who):
		main.end_talk()
		return
	now[who].with = true
	main.stamps.did("S43")
	if not w.has("tries"):
		main.show_lines(w.so, main.end_talk)
		return
	var i := int(knotted(who)) # you have it in your own hands now, and nobody else's are on it
	main.P.fig.clip = w.tries[i]
	main.show_lines(w.so[i], func():
		main.bond.of(who).said[w.key] = days.day()
		main.keep()
		main.end_talk())
