class_name Spare extends RefCounted
## What a resident does with a free moment, whoever they are (design paper 56): those who are here and those who will come. Work, meals, going home and promises stay as regular as ever
## (nests.gd, days.gd, town.gd, trade.gd); this is only the time between them. Of a person one comes to know what they are fond of and when they stop, never what they are at today.
## The island's day is cut into moments of three minutes, and in each of them everybody has one thing or nothing. Which it is is drawn from what anybody could do there and then:
##   their own small things and their likings (words/spare.json), something a neighbour has taught them, whatever movement is open to all (`free` in people/clips.json), whatever there is to
##   look at in the room, a chair, a few steps outside, the thing that is theirs alone (life.gd), something for two who are together anyway, and doing nothing at all.
## A new movement, a new thing in a room, a new line, a new resident is in it by being there. Nobody is named in here.
## It is drawn by the island's clock and by nothing that is yours, so all friends see the same, a door opened six times opens on the same moment, and nothing is written down for it.
## What is yours is only what you have had of it: bond.said, i: how often heard, j: the day you did it with them, t: the day they spoke of that, d: the day they told you they had given it up.
const SLOT := 180. # seconds
const DAY := 20 # so many of them in a day of the island
const ALL_PATH := "res://words/spare.json"
const NEAR := 9. # so far a word of theirs is heard
const SITS := ["read", "listen", "span", "count", "puzzle", "shadow", "mutter", "peel", "fold", "rubstone", "nibble", "trim", "taplegs", "whistle"] # what one can do on a chair as well
const WET := ["rain", "snow"]
static var ALL := {}
var main: Node3D
var days: Days
var now := {} # who -> what they are at, where you can see it: {c: the choice, n: which moment, k: the room, stage: go, do, back; goal, face, seat, way, i: which movement, t, rest: a breath between two, stop: seconds into the moment when it ends}
var on := true # the checks of other things let everybody stand still
var book := {} # who -> {key, days: {d: [the twenty of that day]}}
var spoke := {} # who -> the last moment they have said something about to you
var lately := {} # who -> the last three things you heard of from them
var over := {} # who -> the moment they are through with
var mine := {} # what you do along with them
var room := ""
var near := {} # who was within your sight a moment ago
var turned := {} # who has just been spoken to, and for how long yet they stay with you

func _init(d: Days) -> void:
	days = d
	main = d.main
	if ALL.is_empty():
		ALL = JSON.parse_string(FileAccess.get_file_as_string(ALL_PATH))
static func words(who: String) -> Dictionary:
	return ALL.people.get(who, {})
## A number from 0 to 1 that is the same on every computer, and has nothing to do with the order of any list.
static func rnd(s: String) -> float:
	var h := s.hash()
	for i in 2:
		h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xffffffff
	return float(h ^ (h >> 16)) / 4294967296.

# ---- when
## [which day of the island, which moment of it, seconds into it]. Played alone the hours are turned by hand, and a day has no number of its own.
func clock() -> Array:
	if main.net.url:
		var t: float = main.net.now()
		var in_day := fposmod(t, Net.DAYS)
		return [floori(t / Net.DAYS), int(in_day / SLOT), fposmod(in_day, SLOT)]
	var u: float = 0. if main.sky.time != days.was else days.beat
	var s: int = {day = posmod(int(u / SLOT), 11), dusk = 11 + posmod(int(u / SLOT), 3), night = 15 + posmod(int(u / SLOT), 5)}[main.sky.time]
	return [Purse.day() * 1000 + posmod(days.town.turn, 1000), s, fposmod(u, SLOT)]
func _sky(d: int, s: int) -> Array:
	return Net.sky(d * Net.DAYS + s * SLOT + 5.) if main.net.url else ["day" if s < 11 else "dusk" if s < 15 else "night", main.sky.weather]
## The day on the calendar that a day of the island lies in.
func _date(d: int) -> int:
	if main.net.url == "":
		return floori(d / 1000.)
	return Purse.day() - floori((main.net.now() + 14400.) / 86400.) + floori((d * Net.DAYS + 14400.) / 86400.)
func moment(at := clock()) -> int:
	return at[0] * DAY + at[1]

# ---- who somebody is today
func _late(d: int) -> Array:
	return Trade.ROTA[posmod(d + _date(d) if main.net.url else _date(d), Trade.ROTA.size())]
## tired, alone, bright or even. Who has kept a shop open in the night before is often tired in the morning.
func mood(who: String, d: int, s := 0) -> String:
	if s < 8 and who in _late(d - 1 if main.net.url else d - 1000) and Trade.KEEPERS.get(who, {}).get("late", false) and rnd("%s|late|%d" % [who, d]) < .7:
		return "tired"
	var r := rnd("%s|mood|%d" % [who, _date(d)])
	return "tired" if r < .12 else "alone" if r < .28 else "bright" if r < .5 else "even"
func _likes(who: String) -> Array:
	return Cast.temper(who).get("likes", [])
static func id(who: String, o: Dictionary) -> String:
	return who + "." + o.id
## Which of their likings they are taken up with for these six days; and, now and then, that they let it be before the six are over. `o.off` says so.
func pursuit(who: String, date: int) -> Dictionary:
	var l: Array = words(who).get("deeds", []).filter(func(o): return o.get("hob", 0)).map(func(o): return id(who, o))
	l.sort()
	var f: Array = open_clips().filter(func(k): return Figure.clips()[k].free.get("like", []).any(func(w): return w in _likes(who)))
	f.sort_custom(func(a, b): return rnd(who + a) < rnd(who + b))
	l.append_array(f.slice(0, 4 - l.size()).map(func(k): return "free." + k))
	if l.is_empty():
		return {id = "", off = false}
	var q := date + int(rnd(who) * 6.)
	var of_ := func(p: int): return int(rnd("%s|taken up|%d" % [who, p]) * l.size()) % l.size()
	var p := floori(q / 6.)
	var i: int = of_.call(p)
	if i == of_.call(p - 1):
		i = (i + 1) % l.size()
	return {id = l[i], off = posmod(q, 6) >= 4 and rnd("%s|let be|%d" % [who, p]) < .4}
## Those they have to do with: who chats with them in days.gd and here. Somebody who has nobody yet has whoever it may be.
func friends(who: String) -> Array:
	var l := []
	for p in Days.PAIRS + ALL.pairs:
		if who in p.who:
			for o in p.who:
				if o != who and not o in l:
					l.append(o)
	if l.is_empty():
		l = Cast.ids().filter(func(o): return o != who and words(o).has("deeds"))
	l.sort()
	return l
## What a neighbour has shown them, for some of these five days: [whose, the thing], or [].
func learned(who: String, date: int) -> Array:
	var p := floori((date + int(rnd(who + "learns") * 5.)) / 5.)
	if rnd("%s|learns|%d" % [who, p]) > .6:
		return []
	var l := friends(who)
	if l.is_empty():
		return []
	var of_: String = l[int(rnd("%s|from|%d" % [who, p]) * l.size()) % l.size()]
	var h: Array = words(of_).get("deeds", []).filter(func(o): return o.get("hob", 0) and o.clips)
	h.sort_custom(func(a, b): return a.id < b.id)
	return [of_, h[int(rnd("%s|what|%d" % [who, p]) * h.size()) % h.size()]] if h else []

# ---- what there is to do
static func open_clips() -> Array:
	return Figure.clips().keys().filter(func(k): return Figure.clips()[k].has("free"))
static func _can(c: Array) -> bool: # the movement is there, and the thing for it
	return c.all(func(k): return Figure.clips().has(k) and (Figure.clips()[k].tool == "" or ResourceLoader.exists("res://goods/%s.scn" % Figure.clips()[k].tool) or ResourceLoader.exists("res://tools/%s.scn" % Figure.clips()[k].tool)))
static func _sits(c: Array) -> bool:
	return c.all(func(k): return k in SITS or Figure.clips()[k].get("free", {}).get("sit", 0))
## Everything they could do in such a moment: [{id, g, it, clips, w, src …}]. c: {k: where, sit, time, wet, sky, mood, n}
func could(who: String, c: Dictionary) -> Array:
	var o := []
	var out: bool = c.k == ""
	var fits := func(d: Dictionary, clips: Array) -> bool:
		return (not d.has("sky") or c.sky in d.sky) and (not d.has("hour") or c.time in d.hour) and (not d.has("in") or c.k in d["in"]) and (not d.get("out", 0) or out) and (not d.get("wet", 0) or out) \
			and (not out or not c.wet or clips.is_empty()) and (not c.sit or _sits(clips)) and _can(clips) and (d.get("at", "") != "seat" or not c.sit and _seats(who, c.k).size() > 0)
	for d in words(who).get("deeds", []):
		if fits.call(d, d.clips):
			o.append({id = id(who, d), g = d.g, it = d.it, clips = d.clips, d = d, src = "own", at = d.get("at", ""), w = (3. if d.get("hob", 0) else 1.8) * (1.5 if d.has("sky") or d.has("in") else 1.)})
	for d in ALL.any: # what anybody does, with nothing in hand
		if fits.call(d, []):
			o.append({id = "any." + d.id, g = d.g, it = d.it, clips = [], d = {}, src = "free", at = "", w = d.get("w", 1.)})
	if c.taught:
		var d: Dictionary = c.taught[1]
		if fits.call(d, d.clips):
			o.append({id = id(c.taught[0], d), g = d.g, it = d.it, clips = d.clips, d = d, src = "taught", from = c.taught[0], at = d.get("at", ""), w = 1.7})
	for k in open_clips():
		var f: Dictionary = Figure.clips()[k].free
		if fits.call(f, [k]) and not (f.get("sit", 0) == 2 and not c.sit and _seats(who, c.k).is_empty()):
			o.append({id = "free." + k, g = f.g, it = f.it, clips = [k], d = {}, src = "free", at = "seat" if f.get("sit", 0) == 2 and not c.sit else "", w = .32 * f.get("w", 1.) * (2.2 if f.get("like", []).any(func(w): return w in _likes(who)) else 1.)})
	if not c.sit and not out:
		var l: Array = Shop.ROOMS[c.k].touch.filter(func(t): return t[4] and Shop.TELL.has(t[0]) and t[4].ends_with("기"))
		for t in l:
			o.append({id = "see." + t[0], g = "see", it = t[4], clips = [Shop.TELL[t[0]][1]] if Figure.clips().has(Shop.TELL[t[0]][1]) else ["peep"], d = {}, src = "see", at = "see", thing = t, w = 1.1 / l.size()})
		if _seats(who, c.k):
			o.append({id = "sit", g = "rest", it = "앉아 쉬기", clips = [], d = {}, src = "sit", at = "seat", w = .9})
	if not c.sit and out and not c.wet:
		o.append({id = "stroll", g = "walk", it = "조금 걷기", clips = [], d = {}, src = "stroll", at = "stroll", w = 1.2 * (1.6 if "산책" in _likes(who) else 1.)})
	if Life.WANTS.has(who) and Life.WANTS[who].room == c.k and c.time == "day" and (Life.WANTS[who].sky.is_empty() or c.sky in Life.WANTS[who].sky):
		o.append({id = "sig", g = "sig", it = "", clips = [], d = {}, src = "sig", at = "", w = 4.})
	return o
## The chairs of a room that are nobody's, by number.
func _seats(who: String, k: String) -> Array:
	if k == "" or not Shop.ROOMS.has(k):
		return []
	var l: Array = main.shop.floors.get(k, {}).get("seats", [])
	var kept: Array = Shop.ROOMS[k].folk.values().filter(func(f): return f.size() > 3).map(func(f): return int(f[3])) + Hush.SEAT.values().filter(func(h): return h.has(k) and h[k].size() > 3).map(func(h): return int(h[k][3]))
	return range(l.size()).filter(func(i): return l[i].size() < 6 and not i in kept)
## Two who stand together anyway. Once in twelve moments there is something between them, and never in two that follow each other.
func _pair(who: String, d: int, s: int, c: Dictionary) -> Dictionary:
	var n := d * DAY + s
	var on := func(p: Dictionary) -> bool:
		return int(rnd("%s|%d" % [p.id, floori(n / 12.)]) * 7.) == posmod(n, 12)
	var l: Array = ALL.pairs.filter(func(p): return on.call(p))
	for p in l:
		if not who in p.who or l.any(func(o): return o.id < p.id and o.who.any(func(w): return w in p.who)):
			continue
		var i: int = p.who.find(who)
		var b = _usual(p.who[1 - i], d, s)
		if b != c.k or c.k == "" and (c.wet or _spot(who, c).distance_to(_spot(p.who[1 - i], c)) > 7.):
			continue
		var seat := func(w: String): return _sitting(w, c.k)
		if range(2).any(func(j): return seat.call(p.who[j]) and not _sits(p.clips[j])) or not _can(p.clips[0] + p.clips[1]):
			continue
		return {id = "two." + p.id, g = p.g, it = p.it, clips = p.clips[i], d = {}, src = "two", at = "", pair = p, me = i, w = 1., secs = 26., off = 6. + 40. * rnd("%s|%d" % [p.id, n])}
	return {}
func _spot(who: String, c: Dictionary) -> Vector2:
	if Guests.is_guest(who):
		var g: Array = Guests.due(who, "dusk" if c.time != "day" else "day")
		return Vector2(g[0], g[1])
	for v in main.VILLAGERS:
		if v[0] == who:
			return Vector2(v[2], v[3])
	return Vector2(3.6, 4.6)
static func _sitting(who: String, k: String) -> bool:
	return k != "" and Shop.ROOMS[k].folk.get(who, []).size() > 3
## Where the hour has them, as far as everybody is concerned.
func _usual(who: String, d: int, s: int):
	var sky := _sky(d, s)
	if who == "gabung":
		return "" if sky[0] == "day" else null
	if Guests.is_guest(who) and not (main.ledger == null or main.ledger.lives(who)):
		return "" if Guests.due(who, sky[0]) else null
	return Nests.usual(who, sky[0], posmod(_date(d), 2) == 1, sky[1] in WET, main.ledger == null or main.ledger.lives(who), sky[0] == "night" and who in _late(d) and Trade.KEEPERS.get(who, {}).get("late", false))

## And where they belong as you know it: that may be for your sake alone.
func _place(who: String):
	var k_ = Nests.where(main, who)
	return "" if k_ == null and Guests.is_guest(who) and Guests.due(who, main.sky.time) else k_

# ---- which of it
## All the moments of a day, one after the other: what came before has a say in what comes next. A day goes on from the one before it, back to the last fourth one.
func day(who: String, d: int) -> Array:
	var key := "%s %s" % [main.net.url == "" and main.sky.weather, main.ledger == null or main.ledger.lives(who)]
	if book.get(who, {}).get("key", "") != key:
		book[who] = {key = key, days = {}}
	var b: Dictionary = book[who].days
	if not b.has(d):
		var first := posmod(d, 4) == 0
		if first:
			b[d - 1] = _draw(who, d - 1, _draw(who, d - 2, []).slice(-14))
		b[d] = _draw(who, d, b[d - 1].slice(-14) if first else day(who, d - 1).slice(-14))
		for o in b.keys():
			if o < d - 4 or o > d + 1:
				b.erase(o)
	return b[d]
func _draw(who: String, d: int, before: Array) -> Array:
	var h := before.duplicate()
	var date := _date(d)
	var up := pursuit(who, date)
	var taught := learned(who, date)
	pool = {}
	for s in DAY:
		var k = _usual(who, d, s)
		var sky := _sky(d, s)
		if k == null or not (k == "" or Shop.ROOMS.has(k)) or s == 14: # the night falls in the middle of this one
			h.append(_none(s))
			continue
		h.append(choose(who, {k = k, sit = _sitting(who, k), time = sky[0], sky = sky[1], wet = sky[1] in WET, mood = mood(who, d, s), taught = taught, up = up, fresh = s < 6 and _sky(d - 1, 19)[1] in WET and not sky[1] in WET and main.net.url != ""}, d, s, h))
	return h.slice(before.size())
var pool := {} # what there is to do in a place under a sky: the same for many moments
static func _none(s: int) -> Dictionary:
	return {id = "", g = "", it = "", clips = [], d = {}, src = "", at = "", s = s, off = 0., secs = 0., stop = false}
func choose(who: String, c: Dictionary, d: int, s: int, h: Array) -> Dictionary:
	var r := "%s|%d|%d|" % [who, d, s]
	var p := _pair(who, d, s, c)
	if p:
		p.merge({s = s, stop = false})
		return p
	var quiet: float = .24 + {tired = .22, alone = .12, bright = -.1, even = 0.}[c.mood]
	if h.size() > 1 and h[-1].id == "" and h[-2].id == "":
		quiet = .1
	if rnd(r + "quiet") < quiet:
		return _none(s)
	var best := _none(s)
	var top := -1.
	var at := [c.k, c.time, c.sky]
	if not pool.has(at):
		pool[at] = could(who, c)
	var l: Array = h.filter(func(b): return b.id != "")
	for o in pool[at]:
		if barred(o, h, l) or c.up.off and o.id == c.up.id:
			continue
		var w: float = o.w * (2.2 if o.id == c.up.id else 1.)
		if c.mood == "tired":
			w *= 3. if o.g in ["rest", "body"] else .5 if o.src in ["own", "taught"] and o.d.get("hob", 0) else 1.
		if c.mood == "bright" and o.g in ["play", "sound", "walk"]:
			w *= 1.6
		if c.fresh and c.k == "" and o.g == "look":
			w *= 2.5
		if not h.any(func(b): return b.id == o.id): # not for a while
			w *= 1.5
		var u := pow(maxf(rnd(r + o.id), 1e-9), 1. / w)
		if u > top:
			top = u
			best = o
	if best.id:
		best = best.duplicate()
		best.s = s
		best.off = 6. + 44. * rnd(r + "when")
		best.secs = 34. + 40. * rnd(r + "long")
		best.stop = best.src in ["own", "taught", "free"] and best.clips and rnd(r + "enough") < .17 # now and then one has had enough of it
		if best.stop:
			best.secs *= .55
		if best.src == "sig":
			best.off = 0.
			best.secs = SLOT
	return best
## Not the same again so soon, nor the same kind twice running, nor round and round in one order.
static func barred(o: Dictionary, h: Array, l: Array) -> bool:
	if l.is_empty():
		return false
	if l[-1].g == o.g or l.slice(-2).any(func(b): return b.id == o.id) or l.slice(-6).filter(func(b): return b.id == o.id).size() > 1:
		return true
	if o.src == "sig":
		return h.slice(-14).any(func(b): return b.src == "sig")
	for i in range(maxi(1, l.size() - 9), l.size() - 1): # after these two came this one the last time as well
		if l[i].id == l[-1].id and l[i - 1].id == l[-2].id and l[i + 1].id == o.id:
			return true
	return false
func choice(who: String, at := clock()) -> Dictionary:
	return day(who, at[0])[at[1]]
## Is it the moment for the thing that is theirs alone (life.gd)?
func sig(who: String) -> bool:
	return choice(who).src == "sig"

# ---- from moment to moment
func step(dt: float) -> void:
	_along(dt)
	for w in turned.keys():
		turned[w] -= dt
		if turned[w] <= 0.:
			turned.erase(w)
	if main.talking and main.mate.get("who"):
		turned[main.mate.who] = 3.5
	var here_: String = main.shop.id
	if not on or not main.started or main.title.visible or not main.shop.going.is_empty():
		room = ""
		near = {}
		for w in now.keys():
			_out_of_sight(w)
		return
	var at := clock()
	var asked := false # one search a frame
	for q in main.crowd:
		if now.has(q.who):
			_on(q.who, q, now[q.who], at, dt)
			continue
		var seen: bool = Shop.inside_at(q.p) == here_ and (here_ != "" or q.p.distance_to(main.P.p) < 42.)
		if not seen:
			near.erase(q.who)
			continue
		if asked and not book.get(q.who, {}).get("days", {}).has(at[0]):
			continue
		if over.get(q.who, -1) == moment(at) or turned.has(q.who) or not may(q.who, q):
			continue
		asked = not book.get(q.who, {}).get("days", {}).has(at[0])
		var c := choice(q.who, at)
		if c.src in ["", "sig"] or at[2] < c.off or at[2] > c.off + c.secs - 10.:
			near[q.who] = true
			continue
		_begin(q.who, q, c, at, not near.has(q.who) or room != here_)
		near[q.who] = true
	_gab(at)
	room = here_
## Nobody else has them, and they are where the hour has them for everybody.
func may(who: String, q: Dictionary) -> bool:
	var s: Story = days.s
	if q.is_empty() or q.get("secret", false) or days.going.has(who) or q.has("deck") or q.has("tea") or q.has("busy") or is_same(main.shop.coming.get("q"), q) or s.running() and s.who == who or main.talking and main.mate.get("who") == who or main.care.has(who) \
		or days.life.taken_by(who) or days.town.play and who in [days.town.play.p.get("a"), days.town.play.p.get("b")] or main.snap.has(who) or main.bite.at(q) or main.carry.busy() and main.mate.get("who") == who or main.yut.on and who == YutTable.HOST \
		or q.fig.feel_on or not q.act in ["idle", "sit"] or q.fig.clip or not q.fig.root.visible or who == "mongeul" and (s.coda(who) or s.hung or s.visit.stage or s.visit.wants()):
		return false
	var k = _place(who)
	var at := clock()
	return k is String and k == _usual(who, at[0], at[1]) and Shop.inside_at(q.p) == k and q.p.distance_to(Nests.spot(main, who, k)[0]) < 1.
## Seconds until something else of theirs begins: the hour turns, or the day has a place for them.
func _until(who: String) -> float:
	var u := days.life.spare()
	if main.sky.time == "day":
		for i in 6:
			if days.stop(who, days.since() + i * 5.):
				return minf(u, i * 5.)
	return u
func _begin(who: String, q: Dictionary, c: Dictionary, at: Array, there: bool) -> void:
	var k := Shop.inside_at(q.p)
	var o := {c = c, n = moment(at), k = k, stage = "do", goal = q.p, face = q.home, seat = -1, way = [], i = 0, t = 0., rest = 0., stop = c.off + c.secs, said = false, with = false, there = false, from = q.p, again_in = 0.}
	over[who] = o.n
	if _until(who) < minf(c.secs, 20.) or c.at and days.s.ready(who): # somebody who has a chapter for you waits for you where it begins
		return
	if c.src == "two":
		var b: Dictionary = days.s.nests.body(c.pair.who[1 - c.me])
		if b.is_empty() or not now.has(b.who) and not may(b.who, b):
			return
		o.face = atan2(b.p.x - q.p.x, b.p.y - q.p.y)
		if q.act == "sit":
			o.face = q.home
	if c.at:
		var g := _goal(who, q, c, k)
		if g.is_empty():
			return
		o.merge(g, true)
		if not there:
			Place.drop_solid(who)
			o.way = days.s._round(q.p, o.goal)
			if o.way.is_empty() and q.p.distance_to(o.goal) > .1:
				days.life._here(q)
				return
			o.stage = "go"
			o.n_ = o.n
	elif c.clips.is_empty() and k == "": # only to look
		o.face = q.home + (rnd("%s%d" % [who, o.n]) - .5) * 1.6
	now[who] = o
	if there and c.at:
		_arrive(q, o)
	if there:
		o.said = at[2] > c.off + 9. # they have been at it for a while already
## Where it is done: a thing in the room, a chair, a few steps away. Nowhere, if somebody is there, or if a neighbour with an earlier name has the same in mind.
func _goal(who: String, q: Dictionary, c: Dictionary, k: String) -> Dictionary:
	var b := Shop.base(k) if k else Vector2.ZERO
	var r := "%s|%d" % [who, moment()]
	if c.at == "see":
		var t: Array = c.thing
		var to: Vector2 = b + Vector2(Shop.TELL[t[0]][3][0], Shop.TELL[t[0]][3][1])
		for i in 17:
			var p: Vector2 = b + Vector2(t[1], t[2]) + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 8.) * (.3 + .25 * int((i - 1) / 8)))
			if Place.stand(p, .3):
				return {} if _taken(who, p) else {goal = p, face = atan2(to.x - p.x, to.y - p.y)}
		return {}
	if c.at == "seat":
		var l := _seats(who, k)
		var all: Array = main.shop.floors.get(k, {}).seats
		l.sort_custom(func(x, y): return rnd(r + str(x)) < rnd(r + str(y)))
		for i in l:
			var s: Array = all[i]
			var p := b + Vector2(s[0], s[1])
			var front := p + Vector2(sin(s[2]), cos(s[2])) * .5
			if _taken(who, p, .5) or not Place.stand(front, .25):
				continue
			return {goal = front, face = s[2], seat = i}
		return {}
	for i in 8: # a few steps
		var a := rnd(r + "way%d" % i) * TAU
		var p: Vector2 = q.p + Vector2(sin(a), cos(a)) * (1.5 + 1.5 * rnd(r + "far%d" % i))
		if Place.stand(p, .4) and not _taken(who, p) and absf(Place.walk_y(p.x, p.y) - Place.walk_y(q.p.x, q.p.y)) < .35:
			return {goal = p, face = a + (rnd(r + "look") - .5) * 1.4}
	return {}
func _taken(who: String, p: Vector2, r := .75) -> bool:
	return main.P.p.distance_to(p) < r or main.net.mates.values().any(func(f): return f.here and f.p.distance_to(p) < r) or main.crowd.any(func(o): return o.who != who and o.p.distance_to(p) < r) \
		or now.keys().any(func(o): return o != who and now[o].stage == "go" and now[o].goal.distance_to(p) < r)
func _arrive(q: Dictionary, o: Dictionary) -> void:
	o.stage = "do"
	o.t = 0.
	o.there = true
	if o.seat >= 0:
		var s: Array = main.shop.floors[o.k].seats[o.seat]
		q.p = Shop.base(o.k) + Vector2(s[0], s[1])
		q.home = s[2]
		q.v = 0.
		q.act = "sit"
		q.fig.pose = "chair"
		q.fig.seat = s[3]
		q.fig.root.position = Vector3(q.p.x, s[4], q.p.y)
		Place.drop_solid(q.who)
		return
	days.life._stand(q, o.goal, o.face if o.there and near.is_empty() else q.home)
func _up(q: Dictionary, o: Dictionary) -> void:
	if o.seat >= 0 and q.act == "sit" and o.there:
		q.act = "idle"
		q.fig.hold_cup(false)
		days.life._stand(q, o.goal, q.home)
func _on(who: String, q: Dictionary, o: Dictionary, at: Array, dt: float) -> void:
	if q.is_empty() or q.get("secret", false) or days.going.has(who) or days.s.running() and days.s.who == who or days.life.taken_by(who) or is_same(main.shop.coming.get("q"), q) or main.snap.has(who) or main.bite.at(q):
		release(who)
		return
	if o.k != main.shop.id or o.k == "" and q.p.distance_to(main.P.p) > 50. or not at_home(who, _place(who)): # you are elsewhere, or they are wanted elsewhere
		_out_of_sight(who)
		return
	if main.talking and main.mate.get("who") == who or q.fig.feel_on or main.care.has(who) and o.stage != "back":
		if o.stage == "go":
			days.life._stand(q, q.p, q.home)
		hands(q, o)
		o.rest = .8
		return
	if main.talking or main.carry.busy(): # with somebody else: they go on with what they are at, and say nothing
		o.said = true
	var u: float = at[2] + (SLOT if moment(at) > o.n else 0.)
	match o.stage:
		"go":
			if u > o.stop - 6. or _until(who) < 8.:
				_back(who, q, o)
			elif q.p.distance_to(o.goal) < 1.5 and q.p.distance_to(o.goal) > .4 and _taken(who, o.goal) or o.t > 4.: # somebody was there first
				_back(who, q, o)
			elif days.life._walk(q, _w(o), dt):
				_arrive(q, o)
		"do":
			if o.seat < 0 and q.act != "sit":
				q.home = lerp_angle(q.home, o.face, 1. - exp(-dt * 4.))
			if u > o.stop or moment(at) > o.n + 1 or moment(at) < o.n or _until(who) < 8.: # (played alone, the day begins anew)
				if q.fig.clip and not Figure.clips()[q.fig.clip].loop and o.t < 6. and u < o.stop + 5.: # to the end of the movement
					o.t += dt
					return
				if o.c.stop and not o.get("left", false) and _hears(q):
					main.hud.bubble(who, _one(words(who).get("stop", ["…"]), o.n))
				_back(who, q, o)
				return
			_do(who, q, o, u, dt)
		"back":
			if days.life._walk(q, _w(o), dt) or o.t > 6.:
				release(who)
## life.gd walks them: it only has to know who of two goes first.
func _w(o: Dictionary) -> Dictionary:
	o.n_ = o.n
	return o
func _do(who: String, q: Dictionary, o: Dictionary, u: float, dt: float) -> void:
	o.t += dt
	if o.c.src == "two":
		_two(who, q, o, u)
	elif not o.said and o.t > 2. and o.c.d.has("say") and rnd("%s%d say" % [who, o.n]) < .6:
		o.said = true
		if _hears(q):
			main.hud.bubble(who, _one(o.c.d.say, o.n))
	if o.c.clips.is_empty():
		return
	var C: Dictionary = Figure.clips()
	if o.rest > 0.:
		o.rest -= dt
		return
	if q.fig.clip == "":
		var k: String = o.c.clips[o.i % o.c.clips.size()]
		q.fig.grip = false
		q.fig.clip = k
		o.t2 = 0.
		return
	o.t2 = o.get("t2", 0.) + dt
	if q.fig.done() or C[q.fig.clip].loop and o.t2 >= C[q.fig.clip].t * ceilf(7. / C[q.fig.clip].t):
		hands(q, o)
		o.i += 1
		o.rest = 1.2 + 2.6 * rnd("%s%d%d" % [who, o.n, o.i]) # a look about, a breath
		if o.c.src == "two" and o.i >= o.c.clips.size():
			o.rest = 99.
## The first one says something, the other answers, and so on.
func _two(_who: String, _q: Dictionary, o: Dictionary, u: float) -> void:
	if o.c.me != 0:
		return
	var i: int = int((u - o.c.off - 2.) / 4.8)
	if i == o.get("line", -1) or u < o.c.off + 2. or i >= o.c.pair.say.size():
		return
	o.line = i
	var w: String = o.c.pair.who[i % 2]
	var b: Dictionary = days.s.nests.body(w)
	if now.has(w) and now[w].c.src == "two" and _hears(b):
		main.hud.bubble(w, o.c.pair.say[i])
func _hears(q: Dictionary) -> bool:
	return not main.talking and not main.book.visible and q and q.p.distance_to(main.P.p) < NEAR and not main.hud.sheets.has(q.who)
static func _one(l: Array, n: int) -> String:
	return l[posmod(n, l.size())]
## Only what is from here is taken from their hands.
func hands(q, o: Dictionary) -> void:
	if q.fig.clip in o.c.clips and q.fig.clip:
		q.fig.clip = ""
		q.fig.take("")
func _back(who: String, q: Dictionary, o: Dictionary) -> void:
	hands(q, o)
	if o.c.at == "":
		release(who)
		return
	_up(q, o)
	var to: Array = Nests.spot(main, who, o.k)
	o.stage = "back"
	o.t = 0.
	Place.drop_solid(who)
	o.way = days.s._round(q.p, to[0])
	if o.way.is_empty():
		release(who)
## They are nobody's again. Out of sight they are at their place; before your eyes they stay where they stand.
## The door closes behind you. They go on with it, as whoever stayed can see; so if you come back to them in the same moment, they are still at it.
func _out_of_sight(who: String) -> void:
	if now.get(who, {}).get("stage", "back") != "back":
		over.erase(who)
	release(who)
func release(who: String) -> void:
	if not now.has(who):
		return
	var o: Dictionary = now[who]
	now.erase(who)
	if who == "gabung":
		hands(main.G, o)
		return
	var q: Dictionary = days.s.nests.body(who)
	if q.is_empty():
		return
	hands(q, o)
	_up(q, o)
	if q.get("secret", false) or days.going.has(who) or days.s.running() and days.s.who == who:
		return
	var k = _place(who)
	if k is String and k == o.k and Shop.inside_at(q.p) == k:
		var to: Array = Nests.spot(main, who, k)
		if to[0].distance_to(o.from) > 1.: # the hour has turned, and they belong elsewhere: on their own feet (days.gd)
			to = [o.from, q.home, o.seat]
		elif o.k != main.shop.id or q.p.distance_to(main.P.p) > 48. or q.p.distance_to(to[0]) < .35:
			if q.p.distance_to(to[0]) > .05 or q.act != "sit":
				main.shop.settle(q, to, k)
			Days.mark(q, Days.node(who, k, main.sky.time))
			return
	if q.act != "sit":
		days.life._stand(q, q.p, q.home)
func clear() -> void:
	for w in now.keys():
		release(w)
	over = {}
	near = {}
	room = ""
	_stop_along()
## 가붕 has no counter: between two laps of the square he stands still, and that is his free moment.
func _gab(at: Array) -> void:
	var G = main.G
	var ok: bool = G.post == "" and main.shop.id == "" and G.errand.is_empty() and G.act == "idle" and not days.s.running() and not main.snap.has("gabung") and G.p.distance_to(main.P.p) < 42. and G.reply <= 0. and not G.fig.feel_on
	if now.has("gabung"):
		var o: Dictionary = now.gabung
		if not ok or moment(at) != o.n or at[2] > o.stop or main.care.has("gabung"):
			if ok and o.c.stop and _hears({who = "gabung", p = G.p}):
				main.hud.bubble("gabung", _one(words("gabung").stop, o.n))
			release("gabung")
		elif main.talking and main.mate.get("who") == "gabung":
			hands(G, o)
			o.rest = .8
		else:
			G.wait = maxf(G.wait, 1.)
			_do("gabung", {who = "gabung", fig = G.fig, p = G.p, act = "idle", home = G.a}, o, at[2], main.get_process_delta_time())
		return
	if not ok or main.talking or G.goal != null or over.get("gabung", -1) == moment(at) or turned.has("gabung"):
		return
	var c := choice("gabung", at)
	if c.src in ["", "sig", "two"] or c.at or at[2] < c.off or at[2] > c.off + c.secs - 10. or _sky(at[0], at[1]) != [main.sky.time, main.sky.weather]:
		return
	over.gabung = moment(at)
	now.gabung = {c = c, n = moment(at), k = "", stage = "do", goal = G.p, seat = -1, i = 0, t = 0., rest = 0., stop = c.off + c.secs, said = false, with = false, there = false}

## Is this where they have gone a few steps from? A guest has one spot by day and another in the evening, both under the open sky.
func at_home(who: String, k) -> bool:
	return now.has(who) and k is String and k == now[who].k and Nests.spot(main, who, k)[0].distance_to(now[who].from) < 1.

# ---- a word with them
func doing(who: String) -> Dictionary:
	return now[who] if now.has(who) and now[who].stage == "do" else {}
func _said(who: String) -> Dictionary:
	return main.bond.of(who).said
func _put(s: String, c: Dictionary) -> String: # "기지개 켜기" -> "기지개 켜던"
	return s.replace("{do}", c.it.trim_suffix("기") + "던").replace("{it}", c.it).replace("{name}", main.bond.name_of(c.get("from", "charong")) if c.has("from") else "")
## Somebody who has no words of their own for this yet speaks plainly.
static func line(who: String, k: String) -> Array:
	var l = words(who).get(k, PLAIN.get(k, []))
	return l if l is Array else [l]
const PLAIN := {do = ["{do} 중이었어요.", "아, {do} 참이었어요."], rest = ["잠깐 쉬고 있었어요.", "그냥 있었어요. 가끔은 그래요."], learn = ["{name} 씨한테 배웠어요. {it}요."], drop = ["{it}는 그만뒀어요. 저랑은 안 맞더라고요."], join = "좋아요, 같이 해요.", again = "지난번에 같이 {do} 거, 재미있었어요."}
## For Bond.opening: [key, lines]. What they are at, each time put differently; and on another day what the two of you did. Who was not there hears nothing of it.
func opening(who: String) -> Array:
	var said := _said(who)
	var o := doing(who)
	if o and spoke.get(who, -1) != o.n and not o.c.src in ["two"]:
		var c: Dictionary = o.c
		if _due(said, c.id): # the same again, and you were with them the last time
			return ["t:" + c.id, [_again(who, c)]]
		var n: int = int(said.get("i:" + c.id, 0))
		var l: Array = []
		if c.src == "taught" and n == 0:
			l = line(who, "learn")
		elif c.src == "sit":
			l = words(who).get("tired", []) if mood(who, clock()[0], clock()[1]) == "tired" and words(who).has("tired") else line(who, "rest")
		else:
			l = (c.d.talk if c.src == "own" else []) + line(who, "do")
		if n < l.size() or not c.id in lately.get(who, []): # not a fourth time within the same few words
			return ["i:" + c.id, [_put(l[n % l.size()], c)]]
	elif on and o.is_empty() and spoke.get(who, -1) != moment() and free_now(who) and choice(who).src == "" and rnd("%s%d idle" % [who, moment()]) < .3 and not "rest" in lately.get(who, []):
		var l: Array = line(who, "rest") if mood(who, clock()[0], clock()[1]) != "tired" or not words(who).has("tired") else words(who).tired
		return ["i:rest", [l[int(said.get("i:rest", 0)) % l.size()]]]
	for k in said: # on another day, whatever they are at
		if str(k).begins_with("j:"):
			var c := find(who, str(k).trim_prefix("j:"))
			if c and _due(said, c.id):
				return ["t:" + c.id, [_again(who, c)]]
	var up := pursuit(who, _date(clock()[0]))
	if up.off and (said.has("i:" + up.id) or said.has("j:" + up.id)) and Purse.day() - int(said.get("d:" + up.id, -99)) > 6:
		var c := find(who, up.id)
		if c:
			return ["d:" + up.id, [_put(line(who, "drop")[0], c)]]
	return []
func free_now(who: String) -> bool:
	var k = _place(who) if who != "gabung" else null
	return k is String and k == _usual(who, clock()[0], clock()[1]) and not days.life.taken_by(who)
func _due(said: Dictionary, id_: String) -> bool:
	var d: int = int(said.get("j:" + id_, -1))
	return d >= 0 and d < Purse.day() and int(said.get("t:" + id_, -1)) < d
func _again(who: String, c: Dictionary) -> String:
	return c.d.again[0] if c.src == "own" and c.d.has("again") else _put(line(who, "again")[0], c)
## A thing by its name, as they would do it; {} if it is no longer among the things there are.
func find(who: String, id_: String) -> Dictionary:
	var w := id_.get_slice(".", 0)
	var k := id_.get_slice(".", 1)
	if w == "any":
		for d in ALL.any:
			if d.id == k:
				return {id = id_, it = d.it, d = {}, src = "free"}
		return {}
	if w == "free":
		return {id = id_, it = Figure.clips()[k].free.it, d = {}, src = "free"} if Figure.clips().get(k, {}).has("free") else {}
	if w == "see":
		for r in Shop.ROOMS:
			for t in Shop.ROOMS[r].touch:
				if t[0] == k:
					return {id = id_, it = t[4], d = {}, src = "see"}
		return {}
	for d in words(w).get("deeds", []):
		if d.id == k:
			return {id = id_, it = d.it, d = d, src = "own" if w == who else "taught", from = w}
	return {}
## Bond has heard it out: what was said of this moment is not said twice, and the next time it is put differently.
func heard(who: String, key: String) -> bool:
	if key.length() < 3 or key[1] != ":" or not key[0] in "ijtd":
		return false
	spoke[who] = moment()
	var l: Array = lately.get(who, [])
	l.append(key.substr(2))
	lately[who] = l.slice(-3)
	_said(who)[key] = int(_said(who).get(key, 0)) + 1 if key[0] == "i" else Purse.day()
	return true
func asks(who: String) -> Array:
	var o := doing(who)
	if o.is_empty() or o.with or not o.c.src in ["own", "taught", "free"] or not main.P.act in ["idle", ""] or main.P.fig.tool_k or main.haul.busy() or o.c.clips.is_empty() and not o.c.d.has("ask"):
		return []
	return [[o.c.d.ask if o.c.src == "own" and o.c.d.has("ask") else "옆에서 같이 할래", "spare_with"]]
func answer(who: String) -> void:
	var o := doing(who)
	if o.is_empty():
		main.end_talk()
		return
	o.with = true
	main.stamps.did("S43")
	o.stop = maxf(o.stop, clock()[2] + 9. + (SLOT if moment() > o.n else 0.)) # a little longer, for the two of you
	main.show_lines(o.c.d.so if o.c.src == "own" and o.c.d.has("so") else line(who, "join"), func():
		_said(who)["j:" + o.c.id] = Purse.day()
		main.keep()
		main.end_talk()
		if o.c.clips and main.P.act == "idle":
			mine = {clip = o.c.clips[0], t = 0., p = main.P.p}
			main.P.fig.clip = mine.clip)
func _along(dt: float) -> void:
	if mine.is_empty():
		return
	mine.t += dt
	if main.P.fig.clip != mine.clip or main.P.act != "idle" or main.P.p.distance_to(mine.p) > .05 or mine.t > 7. or main.P.fig.done():
		_stop_along()
func _stop_along() -> void:
	if mine and main.P.fig.clip == mine.clip:
		main.P.fig.clip = ""
		main.P.fig.take("")
	mine = {}
