class_name Spare extends RefCounted
## What a resident does with a free moment, whoever they are (design paper 56): those who are here and those who will come. Work, meals, going home and promises stay as regular as ever
## (nests.gd, days.gd, town.gd, trade.gd); this is only the time between them. Of a person one comes to know what they are fond of and when they stop, never what they are at today.
## The island's day is cut into moments of three minutes, and in each of them everybody has one thing or nothing. Which it is is drawn from what anybody could do there and then:
##   their own small things and their likings (words/spare.json), something a neighbour has taught them, whatever movement is open to all (`free` in people/clips.json), whatever there is to
##   look at in the room, a chair, a few steps outside, the thing that is theirs alone (life.gd), something for two who are together anyway, and doing nothing at all.
## A new movement, a new thing in a room, a new line, a new resident is in it by being there. Nobody is named in here.
## It is drawn by the island's clock and by nothing that is yours, so all friends see the same, a door opened six times opens on the same moment, and nothing is written down for it.
## What is yours is only what you have had of it, in bond.said, each a day or a number (design paper 57): i: how often you heard of it; a: you said you would join in; y: your own hands did it; f: the two of you were at it until it was done;
## w: you saw what came of it; t: they spoke of that; d: they told you they had given it up. j: is from before all this and says no more than a:.
const SLOT := 180. # seconds
const DAY := 20 # so many of them in a day of the island
const ALL_PATH := "res://words/spare.json"
const NEAR := 9. # so far a word of theirs is heard
const WALK := 5. # seconds for the few steps to where it is done: whoever comes in later finds them as far with it as those who saw them go
const SITS := ["read", "listen", "span", "count", "puzzle", "shadow", "mutter", "peel", "fold", "rubstone", "nibble", "trim", "taplegs", "whistle"] # what one can do on a chair as well
const WET := ["rain", "snow"]
static var ALL := {}
var main: Node3D
var days: Days
var now := {} # who -> what they are at, where you can see it: {c: the choice, n: which moment, k: the room, stage: go, do, back; goal, face, seat, way, i: how many movements are done, b: which beat of it (-1: none in hand), lag: how long they have been kept from it, done, left: they had enough, stop: seconds into the moment when it ends}
var on := true # the checks of other things let everybody stand still
var book := {} # who -> {key, days: {d: [the twenty of that day]}}
var spoke := {} # who -> the last moment they have said something about to you
var lately := {} # who -> the last three things you heard of from them
var over := {} # who -> the moment they are through with
var mine := {} # what you do along with them
var room := ""
var near := {} # who was within your sight a moment ago
var turned := {} # who has just been spoken to, and for how long yet they stay with you
var scene := {} # what you walked in on when you spoke to them, taken down before a hand moves: see look()
var times := {} # who -> [what they were at, how often you have spoken to them over it]
var texts := {} # who -> the last words of theirs you heard, so that they are not said again at once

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
	return Kst.ahead + Kst.at(d * Net.DAYS)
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
	var key := "%s %s" % [main.net.url == "" and main.sky.weather, main.ledger != null and main.ledger.few() and main.ledger.live.keys()]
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
	return {id = "", g = "", it = "", clips = [], d = {}, src = "", at = "", s = s, off = 0., secs = 0., stop = false, beats = [], long = 0.}
func choose(who: String, c: Dictionary, d: int, s: int, h: Array) -> Dictionary:
	var r := "%s|%d|%d|" % [who, d, s]
	var p := _pair(who, d, s, c)
	if p:
		p.merge({s = s, stop = false})
		p.beats = _beats(p.clips, c.k, r, true)
		p.long = _long(p.beats)
		return p
	var quiet: float = .16 + {tired = .22, alone = .12, bright = -.08, even = 0.}[c.mood] # (a deed is over in a quarter of a minute now, so there may be a few more of them)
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
		best.stop = false
		_course(who, c.k, r, best)
		if best.src == "sig":
			best.off = 0.
			best.secs = SLOT
	return best

# ---- a beginning, a middle and an end
## What is chosen is done like this: a look at it first, then one movement after the other, each of them once; something to close it with; and after that there is rest, and nothing begins anew until the next
## moment has something else. The order comes from words/spare.json (`act` of a thing of their own) or from the movement itself (`act` in people/clips.json, godot-forge/moves/clips.mjs); a movement that says
## nothing of it, a new one perhaps, is done once. All of it lies on the clock of the moment, so that whoever comes to the door sees them where they have got to, and nobody's door sets them back.
func _course(who: String, k: String, r: String, o: Dictionary) -> void:
	o.beats = []
	o.long = 0.
	if o.clips.is_empty():
		o.secs = 34. + 40. * rnd(r + "long")
		o.gaze = .5 * o.secs # only looked at: after so long they have seen it
		return
	o.beats = _beats(str(o.d.act).split(" ") if o.d.has("act") else o.clips, k, r, not o.d.has("act"))
	var core: Array = range(o.beats.size()).filter(func(i): return o.beats[i].core)
	if o.src in ["own", "taught", "free"] and core.size() > 1 and rnd(r + "enough") < .2: # now and then one has had enough of it before the end
		o.stop = true
		o.all = [o.beats, _long(o.beats)]
		var l: Array = o.beats.slice(0, core[0] + 1)
		o.beats = l + _beats(["act_aside" if Figure.clips()[l[-1].clip].tool else "act_rest"], k, r, false, _end(l[-1]))
	o.long = _long(o.beats)
	o.secs = (WALK if o.at else 0.) + o.long + (14. + 16. * rnd(r + "long") if o.at == "seat" or Figure.clips()[o.clips[-1]].get("stay", 0) else 6. + 8. * rnd(r + "long"))
## tokens: see clips.mjs. recipe: these are bare movements, and how the last of them ends is written with it.
func _beats(tokens: Array, k: String, r: String, recipe: bool, from := -1.) -> Array:
	var C: Dictionary = Figure.clips()
	var l: Array = tokens.duplicate()
	if recipe:
		var last: String = l.pop_back()
		l.append_array(str(C[last].get("act", last)).split(" "))
	var out := []
	var t := 1.4 + 1.2 * rnd(r + "first") if from < 0. else from
	var more: Array = things(k)
	var turn := 0
	for i in l.size():
		var s: String = l[i]
		var c := s.trim_suffix("?").get_slice("~", 0).trim_suffix("+").trim_suffix("*")
		if not C.has(c) or s.ends_with("?") and rnd(r + "beat%d" % i) < .5 or "*" in s and more.size() <= turn:
			continue
		var b := {clip = c, t = C[c].t, core = not c.begins_with("act_"), turn = 0, to = null, tool = s.trim_suffix("?").get_slice("~", 1) if "~" in s else ""}
		if out:
			var p: Dictionary = out[-1]
			if C[p.clip].loop and b.core: # the hands come down before they begin again
				p = {clip = "act_rest", t = C.act_rest.t, core = false, turn = p.turn, to = p.to, tool = "", at = t}
				out.append(p)
				t += p.t
			if not b.core and not C[p.clip].loop: # out of the one into the other
				t -= .18
				p.t -= .18
			elif b.core:
				t += .5 + .9 * rnd(r + "breath%d" % i)
			b.turn = p.turn
			b.to = p.to
		if "+" in s or "*" in s:
			turn += 1
			b.turn = turn * (1 if rnd(r + "side") < .5 else -1)
			b.to = more[turn - 1] if "*" in s else null
		b.at = t
		t += b.t
		out.append(b)
	if out and C[out[-1].clip].loop:
		out.append({clip = "act_rest", t = C.act_rest.t, core = false, turn = out[-1].turn, to = out[-1].to, tool = "", at = t})
	return out
static func _end(b: Dictionary) -> float:
	return b.at + b.t
static func _long(l: Array) -> float:
	return _end(l[-1]) if l else 0.
## What there really is to look at in a room, one after the other.
static func things(k: String) -> Array:
	return Shop.ROOMS[k].touch.filter(func(t): return t[4] and Shop.TELL.has(t[0])).map(func(t): return Vector2(Shop.TELL[t[0]][3][0], Shop.TELL[t[0]][3][1])) if Shop.ROOMS.has(k) else []
## How far they are with it, in seconds. Below nought it has not begun.
func _far(o: Dictionary) -> float:
	var at := clock()
	return at[2] + (SLOT if moment(at) > o.n else 0.) - o.c.off - o.lag - (WALK if o.c.at else 0.)
## How much of the thing itself is still to come.
func _left(o: Dictionary) -> float:
	var l: Array = o.beats.filter(func(b): return b.core)
	return _end(l[-1]) - _far(o) if l else 0.
## For whoever wonders why somebody does nothing (the checks, and the operator's own eyes): nothing of it is kept.
var missed := {} # who -> why they did not begin with what the moment has
func reason(who: String) -> String:
	if now.has(who):
		var o: Dictionary = now[who]
		return o.stage if o.stage != "do" else "held" if o.held > 0. else "done" if o.done else "do"
	var at := clock()
	var c := choice(who, at)
	return "quiet" if c.src == "" else "own thing" if c.src == "sig" else "soon" if at[2] < c.off else missed.get(who, "over") if over.get(who, -1) == moment(at) else "not free"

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
	_easing(dt)
	for w in turned.keys():
		turned[w] -= dt
		if turned[w] <= 0.:
			turned.erase(w)
	if main.talking and main.mate.get("who"):
		turned[main.mate.who] = 3.5
	var here_: String = main.shop.id
	if not on or not main.started or main.title.visible or not main.shop.going.is_empty() and not main.shop.going.went: # once it is dark you are in there, and everybody takes their place before it is light again
		room = ""
		near = {}
		for w in now.keys():
			_out_of_sight(w)
		return
	var at := clock()
	var asked := false # one search a frame
	for q in main.crowd:
		if easy.has(q.who) and not _easy_goes_on(q):
			easy.erase(q.who)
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
		if c.src in ["", "sig"] or at[2] < c.off or at[2] > c.off + (c.secs - 4. if c.at or c.beats.is_empty() else c.long - 1.):
			near[q.who] = true
			_breathe(q, at)
			continue
		_begin(q.who, q, c, at, not near.has(q.who) or room != here_)
		near[q.who] = true
	_gab(at, dt)
	room = here_
## Whoever does nothing is not a statue: now and then the weight goes to the other leg, or the eyes to somewhere else. That is no deed, and nobody has a word about it.
var easy := {} # who -> the movement
func _breathe(q: Dictionary, at: Array) -> void:
	var n := int(at[2] / 23.)
	var r := "%s|%d|%d" % [q.who, moment(at), n]
	if easy.has(q.who) or q.fig.clip or absf(at[2] - n * 23. - 3. - 12. * rnd(r)) > .4 or rnd(r + "easy") < .25:
		return
	var l := ["act_look", "act_shift", "act_rest"]
	easy[q.who] = l[posmod(moment(at) * 8 + n + q.who.length(), 3)] # one after the other, so never the same twice
	q.fig.clip = easy[q.who]
func _easy_goes_on(q: Dictionary) -> bool:
	if q.fig.clip != easy[q.who]:
		return false
	if q.act in ["idle", "sit"] and not q.fig.feel_on and not days.going.has(q.who) and not (main.talking and main.mate.get("who") == q.who) and (not now.has(q.who) or now[q.who].stage == "do" and now[q.who].done):
		return true
	q.fig.clip = ""
	return false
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
	var o := _new(c, at)
	o.merge({k = k, goal = q.p, face = q.home, from = q.p}, true)
	over[who] = o.n
	missed[who] = "something else comes"
	if _until(who) < minf(c.secs, 20.) or c.at and days.s.ready(who): # somebody who has a chapter for you waits for you where it begins
		return
	if c.src == "two":
		var b: Dictionary = days.s.nests.body(c.pair.who[1 - c.me])
		if b.is_empty() or not now.has(b.who) and not may(b.who, b):
			missed[who] = "the other is not free"
			return
		o.face = atan2(b.p.x - q.p.x, b.p.y - q.p.y)
		if q.act == "sit":
			o.face = q.home
	if c.at:
		var g := _goal(who, q, c, k)
		missed[who] = "no room there"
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
	missed.erase(who)
	o.home = o.face
	if there and c.at:
		_arrive(q, o)
	if there:
		o.said = at[2] > c.off + 9. # they have been at it for a while already
		o.done = c.beats and _far(o) >= c.long
func _new(c: Dictionary, at: Array) -> Dictionary:
	return {c = c, beats = c.beats, long = c.long, n = moment(at), k = "", stage = "do", goal = Vector2.ZERO, face = 0., home = 0., seat = -1, way = [], i = 0, b = -1, lag = 0., held = 0., t = 0., stop = c.off + c.secs, said = false, told = 0., with = false, done = false, there = false, from = Vector2.ZERO}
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
## Down on a seat and up from it is half a step, and not a leap: before your eyes the body comes after within less than half a second.
var eased := {} # who -> [their figure, from, to, seconds, where it was put last]
func _ease(q: Dictionary, was: Vector3) -> void:
	if near.has(q.who) and main.shop.going.is_empty() and was.distance_to(q.fig.root.position) < 1.2:
		eased[q.who] = [q.fig, was, q.fig.root.position, 0., was]
		q.fig.root.position = was
func _easing(dt: float) -> void:
	for w in eased.keys():
		var e: Array = eased[w]
		if e[0].root.position.distance_to(e[4]) > .01: # something else moves them by now
			eased.erase(w)
			continue
		e[3] += dt
		e[4] = e[1].lerp(e[2], smoothstep(0., .42, e[3]))
		e[0].root.position = e[4]
		if e[3] >= .42:
			eased.erase(w)
func _arrive(q: Dictionary, o: Dictionary) -> void:
	o.stage = "do"
	o.t = 0.
	if not o.there:
		o.lag = maxf(0., _far(o))
		o.stop += o.lag
	o.there = true
	if o.seat >= 0:
		var s: Array = main.shop.floors[o.k].seats[o.seat]
		q.p = Shop.base(o.k) + Vector2(s[0], s[1])
		q.home = s[2]
		q.v = 0.
		q.act = "sit"
		q.fig.pose = "chair"
		q.fig.seat = s[3]
		var was: Vector3 = q.fig.root.position
		q.fig.root.position = Vector3(q.p.x, s[4], q.p.y)
		Place.drop_solid(q.who)
		_ease(q, was)
		return
	days.life._stand(q, o.goal, o.face if o.there and near.is_empty() else q.home)
func _up(q: Dictionary, o: Dictionary) -> void:
	if o.seat >= 0 and q.act == "sit" and o.there:
		q.act = "idle"
		q.fig.hold_cup(false)
		var was: Vector3 = q.fig.root.position
		days.life._stand(q, o.goal, q.home)
		_ease(q, was)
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
		_held(o, dt)
		if q.fig.feel_on or main.care.has(who): # this takes both hands
			hands(q, o)
		elif _ours(q, o) and not q.fig.still: # the hands stay where they are
			q.fig.halt()
		return
	o.held = maxf(0., o.held - dt)
	if o.held > 0.: # a breath, and then on from where they were
		_wait(o, dt)
	elif q.fig.still and not _waits(o):
		q.fig.go_on()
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
				o.over = o.get("over", 0.) + dt
				if moment(at) < o.n or o.over > 3.5 or not _ours(q, o) or q.fig.clip_t >= Figure.clips()[q.fig.clip].t - .05: # to the end of the movement, and no further
					_back(who, q, o)
				return
			_do(who, q, o, dt)
		"back":
			if days.life._walk(q, _w(o), dt) or o.t > 6.:
				release(who)
## life.gd walks them: it only has to know who of two goes first.
func _w(o: Dictionary) -> Dictionary:
	o.n_ = o.n
	return o
func _do(who: String, q: Dictionary, o: Dictionary, dt: float) -> void:
	o.t += dt
	var far := _far(o)
	if o.c.src == "two":
		_two(far, o)
	elif not o.said and o.t > 2. and not o.done and o.c.d.has("say") and rnd("%s%d say" % [who, o.n]) < .6:
		o.said = true
		if _hears(q):
			o.told = far
			main.hud.bubble(who, _one(o.c.d.say, o.n))
	if o.beats.is_empty():
		if o.c.src == "own" and o.c.d.has("after") and far > o.c.gaze and not o.done:
			o.done = true
			if far < o.c.gaze + 1.5 and not main.talking:
				_bubble(who, o.c.d.after)
		return
	if o.with and o.c.stop and o.beats != o.c.all[0]: # with you beside them they see it through
		o.beats = o.c.all[0]
		o.stop += o.c.all[1] - o.long
		o.long = o.c.all[1]
	var i: int = o.beats.size() - 1
	while i >= 0 and o.beats[i].at > far:
		i -= 1
	o.i = o.beats.filter(func(b): return b.core and _end(b) <= far).size()
	if far >= o.long and not o.done:
		_finish(who, q, o, far)
	if o.done and q.fig.clip == "" and who != "gabung":
		_breathe(q, clock())
		return
	if i < 0 or o.held > 0. or easy.has(who) or q.fig.still:
		return
	var b: Dictionary = o.beats[i]
	var x: float = far - b.at
	if o.b == i and q.fig.clip == "" and x < b.t - .4: # it was taken out of their hands for something else
		o.b = -1
	if o.seat < 0 and o.c.src != "two" and q.act != "sit": # a little further on, or over to the next thing
		o.face = o.home + b.turn * .38
		if b.to != null and o.k:
			var to: Vector2 = Shop.base(o.k) + b.to - q.p
			if to.length() > .4:
				o.face = atan2(to.x, to.y)
	if o.b == i or x > b.t - .3:
		if o.b == i and _ours(q, o) and x >= b.t and (i + 1 >= o.beats.size() or Figure.clips()[b.clip].loop):
			hands(q, o)
			o.b = i
		return
	o.b = i
	q.fig.grip = false
	q.fig.tool_for = b.tool
	q.fig.clip = b.clip
	if x > .25: # in the middle of it, for whoever comes now
		q.fig.clip_t = x
## It is done. A word about it, perhaps; and if you did it with them, now it is something the two of you did.
func _finish(who: String, q: Dictionary, o: Dictionary, far: float) -> void:
	o.done = true
	var both: bool = o.with and o.get("tried", false) and q.p.distance_to(main.P.p) < 6. # you said so, you did it, and you are still there
	if both:
		var said := _said(who)
		said["f:" + o.c.id] = Purse.day()
		said.erase("a:" + o.c.id)
		said.erase("y:" + o.c.id)
	if far > o.long + 1.5 or not _hears(q):
		if both:
			main.keep()
		return
	if both and o.c.src == "own" and o.c.d.has("won"): # and this is what came of it, before your eyes
		_said(who)["w:" + o.c.id] = Purse.day()
		main.keep()
		_bubble(who, o.c.d.won)
		q.fig.smile = maxf(q.fig.smile, 1.6)
		return
	if both:
		main.keep()
	if o.c.stop and not o.with:
		main.hud.bubble(who, _one(words(who).get("stop", ["…"]), o.n))
	elif o.c.src == "own" and o.c.d.has("fin") and far - o.told > 5. and (o.with or rnd("%s%d fin" % [who, o.n]) < .7):
		_bubble(who, o.c.d.fin)
	if not o.c.stop and o.c.g in ["play", "sound", "hands", "snack"]:
		q.fig.smile = maxf(q.fig.smile, 1.6)
func _bubble(who: String, s: String) -> void: # and they do not tell you the same thing once more when you come up to them
	if who != "gabung" and not _hears(days.s.nests.body(who)):
		return
	main.hud.bubble(who, s)
	_told(who, s)
func _told(who: String, s: String) -> void:
	texts[who] = ([s] + texts.get(who, [])).slice(0, 3)
## Kept from it by you: it waits. Of two who are at something together the other waits as well.
func _wait(o: Dictionary, dt: float) -> void:
	o.lag += dt
	o.stop = minf(o.stop + dt, SLOT + 25.)
	if o.c.src == "two":
		var other: Dictionary = now.get(o.c.pair.who[1 - o.c.me], {})
		if other and other.c.src == "two" and other.n == o.n and other.held <= 0.:
			other.lag += dt
			other.stop += dt
			var b: Dictionary = days.s.nests.body(o.c.pair.who[1 - o.c.me])
			if b and _ours(b, other) and not b.fig.still:
				b.fig.halt()
## Is it the other one who is being spoken to?
func _waits(o: Dictionary) -> bool:
	return o.c.src == "two" and now.get(o.c.pair.who[1 - o.c.me], {}).get("held", 0.) > 0.
func _held(o: Dictionary, dt: float) -> void:
	o.held = .8
	if o.stage == "do":
		_wait(o, dt)
## The first one says something, the other answers, and so on. An answer is waited for; if the other has gone nobody speaks for them.
func _two(far: float, o: Dictionary) -> void:
	if o.c.me != 0:
		return
	var i: int = int((far - 2.) / 4.8)
	if i == o.get("line", -1) or far < 2. or i >= o.c.pair.say.size():
		return
	o.line = i
	var w: String = o.c.pair.who[i % 2]
	var b: Dictionary = days.s.nests.body(w)
	if o.c.pair.who.all(func(x): return now.has(x) and now[x].c.src == "two") and _hears(b):
		main.hud.bubble(w, o.c.pair.say[i])
func _hears(q: Dictionary) -> bool:
	return not main.talking and not main.book.visible and q and q.p.distance_to(main.P.p) < NEAR and not main.hud.sheets.has(q.who)
static func _one(l: Array, n: int) -> String:
	return l[posmod(n, l.size())]
## Only what is from here is taken from their hands.
func hands(q, o: Dictionary) -> void:
	if _ours(q, o):
		q.fig.clip = ""
		q.fig.take("")
	q.fig.tool_for = ""
	o.b = -1
static func _ours(q, o: Dictionary) -> bool:
	return q.fig.clip != "" and o.beats.any(func(b): return b.clip == q.fig.clip)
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
func _gab(at: Array, dt: float) -> void:
	var G = main.G
	var ok: bool = G.post == "" and main.shop.id == "" and G.errand.is_empty() and G.act == "idle" and not days.s.running() and not main.snap.has("gabung") and G.p.distance_to(main.P.p) < 42. and G.reply <= 0. and not G.fig.feel_on
	if now.has("gabung"):
		var o: Dictionary = now.gabung
		if not ok or moment(at) < o.n or moment(at) > o.n + 1 or at[2] + (SLOT if moment(at) > o.n else 0.) > o.stop or main.care.has("gabung"):
			release("gabung")
		elif main.talking and main.mate.get("who") == "gabung":
			_held(o, dt)
			if _ours(G, o) and not G.fig.still:
				G.fig.halt()
		else:
			G.wait = maxf(G.wait, 1.)
			o.held = maxf(0., o.held - dt)
			if o.held > 0.:
				_wait(o, dt)
			elif G.fig.still:
				G.fig.go_on()
			_do("gabung", {who = "gabung", fig = G.fig, p = G.p, act = "sit", home = G.a}, o, dt)
		return
	if not ok or main.talking or G.goal != null or over.get("gabung", -1) == moment(at) or turned.has("gabung"):
		return
	var c := choice("gabung", at)
	if c.src in ["", "sig", "two"] or c.at or at[2] < c.off or at[2] > c.off + (c.long - 1. if c.beats else c.secs - 10.) or _sky(at[0], at[1]) != [main.sky.time, main.sky.weather]:
		return
	over.gabung = moment(at)
	now.gabung = _new(c, at)
	now.gabung.goal = G.p

## Is this where they have gone a few steps from? A guest has one spot by day and another in the evening, both under the open sky.
func at_home(who: String, k) -> bool:
	return now.has(who) and k is String and k == now[who].k and Nests.spot(main, who, k)[0].distance_to(now[who].from) < 1.

# ---- a word with them
func doing(who: String) -> Dictionary:
	return now[who] if now.has(who) and now[who].stage == "do" else {}
func _said(who: String) -> Dictionary:
	return main.bond.of(who).said
func _put(s: String, c: Dictionary) -> String: # "기지개 켜기" -> "기지개 켜던"
	return s.replace("{to}", _to(c.it)).replace("{do}", c.it.trim_suffix("기") + "던").replace("{it}", c.it).replace("{name}", main.bond.name_of(c.get("from", "charong")) if c.has("from") else "")
## "별 보기" -> "별 보러", "책 읽기" -> "책 읽으러"
static func _to(it: String) -> String:
	var s := it.trim_suffix("기")
	for p in [["걷", "걸으러"], ["듣", "들으러"], ["짓", "지으러"], ["살피", "살피러"]]:
		if s.ends_with(p[0]):
			return s.trim_suffix(p[0]) + p[1]
	var end := (s.unicode_at(s.length() - 1) - 0xAC00) % 28 if s else 0
	return s + ("러" if end in [0, 8] else "으러")
## Somebody who has no words of their own for this yet speaks plainly.
static func line(who: String, k: String) -> Array:
	var l = words(who).get(k, PLAIN.get(k, []))
	return l if l is Array else [l]
const PLAIN := {go = ["{to} 가던 길이에요.", "잠깐 {to} 가는 중이에요."], repeat = ["네, 듣고 있어요."], later = ["지난번에 같이 하자고 하셨죠. 다음에 마저 해요."], gone = ["방금 건 다 했어요. 다음에 같이 할까요?"], stop = ["오늘은 여기까지만 할래요."], done = ["{it}, 방금 끝냈어요.", "방금 다 했어요. 이제 잠깐 쉬려고요."], wonder = "어제부터 이게 좀 궁금했어요. {it}요.", do = ["{do} 중이었어요.", "아, {do} 참이었어요."], rest = ["잠깐 쉬고 있었어요.", "그냥 있었어요. 가끔은 그래요."], learn = ["{name} 씨한테 배웠어요. {it}요."], drop = ["{it}는 그만뒀어요. 저랑은 안 맞더라고요."], join = "좋아요, 같이 해요.", again = "지난번에 같이 {do} 거, 재미있었어요."}
## What is going on with them this very moment, read and not touched. main.gd asks for it before they put anything down, and what they say afterwards is said of this and of nothing else, whatever the clock does meanwhile.
## stage: go (on the way there), begin (nothing in hand yet), mid, done (a moment ago, and they are still there), stop (they let it be), late (it is a while ago), or "" if they are at nothing that could be spoken of.
func look(who: String) -> Dictionary:
	var v := {who = who, n = -1, stage = "", c = _none(0), i = 0, clip = "", tool = "", with = false, other = "", idle = false, road = ""}
	if on and days.going.has(who) and days.going[who].stage != "wait":
		v.road = days.toward(who)
		v.n = -2 - posmod(hash("%s%d" % [v.road, clock()[0]]), 99999) # once for each way
		v.stage = "go"
	elif now.has(who):
		var o: Dictionary = now[who]
		var b := days.s.nests.body(who) if who != "gabung" else {}
		var f: Figure = main.G.fig if who == "gabung" else b.fig if b else null
		v.merge({n = o.n, c = o.c, i = o.i, with = o.with, clip = f.clip if f else "", tool = f.tool_k if f else ""}, true)
		if o.c.src == "two":
			v.other = o.c.pair.who[1 - o.c.me]
		var far := _far(o)
		var core: Array = o.beats.filter(func(x): return x.core)
		var gone: bool = o.c.stop and not o.with
		if o.stage == "go":
			v.stage = "go"
		elif core and far >= _end(core[-1]):
			v.stage = "late" if far > o.long + 20. else "stop" if gone else "done"
		elif o.stage == "back":
			v.stage = ""
		elif core and far < core[0].at + .3:
			v.stage = "begin"
		elif core.is_empty() and o.done:
			v.stage = "late" if far > o.c.get("gaze", 0.) + 20. else "done"
		else:
			v.stage = "mid"
	elif free_now(who) and choice(who).src == "":
		v.idle = true
		v.n = moment()
	return v
## You speak to them.
func meet(who: String) -> void:
	scene = look(who)
	var t: Array = times.get(who, [-2, 0])
	times[who] = [scene.n, t[1] + 1 if t[0] == scene.n and scene.n != -1 else 1]
## They keep hold of it while they talk.
func keeps(who: String) -> bool:
	var q = main.G if who == "gabung" else days.s.nests.body(who)
	return q and now.has(who) and _ours(q, now[who]) and not q.fig.feel_on
func _scene(who: String) -> Dictionary: # as it was when you spoke to them; somebody who only wants to know now gets now
	return scene if scene.get("who", "") == who and main.talking and main.mate.get("who") == who else look(who)
## The level they speak on, for the few words that are written once for everybody (`speech` in words/cast.json). Whoever speaks in a way of their own has none of these put into their mouth.
static func speech(who: String) -> String:
	return Cast.row(who).get("speech", "")
## What is written for anybody who does this, whoever they are.
static func common(who: String, c: Dictionary) -> String:
	return ALL.common.get(c.id, {}).get(speech(who), "")
## Everything they could say of it at that point of it: of the place where their hands are, if they are; never of an end before there is one, nor of a beginning when it is over.
func lines(who: String, v: Dictionary) -> Array:
	var c: Dictionary = v.c
	var own: bool = c.src == "own"
	if c.src == "two":
		var p: Dictionary = c.pair
		return [p.mid[c.me]] if v.stage in ["begin", "mid"] else [p.end[c.me]] if v.stage == "done" and now.get(p.who[0], {}).get("line", -1) >= p.say.size() - 1 else []
	match v.stage:
		"go":
			return line(who, "go")
		"stop":
			return line(who, "stop")
		"done":
			if v.with and own and c.d.has("won"): # what came of it has been said, and it is yours as well
				return [c.d.won] + line(who, "done")
			if c.g == "body" or c.beats and Figure.clips()[c.clips[-1]].get("stay", 0):
				return []
			var l: Array = ([c.d.after] if own and c.d.has("after") else []) + ([c.d.fin] if own and c.d.has("fin") else [])
			return l if l else line(who, "done")
		"begin", "mid":
			if c.src == "sit":
				return words(who).tired if mood(who, clock()[0], clock()[1]) == "tired" and words(who).has("tired") else line(who, "rest")
			var l: Array = []
			if v.stage == "mid":
				if own and c.d.has("mid"):
					l.append(c.d.mid)
				if c.id == "any.drops" and words(who).has("rain"): # one rain, and everybody hears something else in it
					l.append(words(who).rain)
			if own:
				l.append_array(c.d.talk)
			elif common(who, c) and (v.stage == "mid" or c.beats.is_empty()):
				l.append(common(who, c))
			return l + line(who, "do")
	return []
## For Bond.opening: [key, lines]. What they are at, each time put differently; and on another day what the two of you did. Who was not there hears nothing of it.
func opening(who: String) -> Array:
	var said := _said(who)
	var v := _scene(who)
	var c: Dictionary = v.c
	if v.road: # on the way somewhere: where to, and nothing of what they will do there
		return ["i:road", [line(who, "boat" if v.road == "부두로" and words(who).has("boat") else "go")[0].replace("{to}", v.road)]] if spoke.get(who, -1) != v.n else []
	if v.stage and v.stage != "late" and spoke.get(who, -1) != v.n:
		if c.src != "two" and v.stage in ["begin", "mid"]:
			if _due(said, c.id): # the same again, and the two of you did it the last time
				return ["t:" + c.id, [_again(who, c)]]
		var n: int = int(said.get("i:" + c.id, 0))
		var l := lines(who, v)
		if c.src == "taught" and n == 0 and v.stage in ["begin", "mid"]: # a neighbour is named only if you have met that neighbour at it yourself
			l = line(who, "learn" if ["i:", "j:", "f:"].any(func(x): return _said(c.from).has(x + c.id)) else "wonder")
		if l and (n < l.size() or not c.id in lately.get(who, [])): # not a fourth time within the same few words
			for i in l.size():
				var s := _put(l[(n + i) % l.size()], c)
				if not s in texts.get(who, []):
					return ["i:" + c.id, [s]]
	if spoke.get(who, -1) == v.n and v.stage in ["go", "begin", "mid"]: # you have had your word about it: see once_more()
		return []
	for k in said: # on another day, whatever they are at
		if str(k).substr(0, 2) in ["f:", "a:", "y:", "j:"] and (_due(said, str(k).substr(2)) or _promised(said, str(k).substr(2))):
			var f := find(who, str(k).substr(2))
			if f and _due(said, f.id):
				return ["t:" + f.id, [_again(who, f)]]
			if f and v.c.id != f.id: # you wanted to, and it came to nothing. It is said once. While they are at it again, they need only be asked
				return ["t:" + f.id, line(who, "later").slice(0, 1)]
	var up := pursuit(who, _date(clock()[0]))
	if up.off and ["i:", "j:", "f:"].any(func(x): return said.has(x + up.id)) and Purse.day() - int(said.get("d:" + up.id, -99)) > 6:
		var f := find(who, up.id)
		if f:
			return ["d:" + up.id, [_put(line(who, "drop")[0], f)]]
	if on and v.idle and spoke.get(who, -1) != v.n and rnd("%s%d idle" % [who, v.n]) < .3 and not "rest" in lately.get(who, []):
		var l: Array = line(who, "rest") if mood(who, clock()[0], clock()[1]) != "tired" or not words(who).has("tired") else words(who).tired
		return ["i:rest", [l[int(said.get("i:rest", 0)) % l.size()]]]
	return []
## For Bond.opening, when nothing else is to be said: spoken to again while they are at the same thing, they answer shortly, and after that they only raise their head. null if it is not that.
func once_more(who: String):
	var v := _scene(who)
	if not v.stage in ["go", "begin", "mid", "done", "stop"] or spoke.get(who, -1) != v.n:
		return null
	return line(who, "repeat").slice(0, 1) if times.get(who, [v.n, 1])[1] <= 2 else []
## And what one sees of that.
func nods(who: String) -> String:
	var v := _scene(who)
	return "(손은 그대로 두고 눈만 들어 보인다.)" if v.stage == "mid" and v.clip and Figure.clips().get(v.clip, {}).get("halt", 0.) > .5 else "(고개를 들어 눈을 맞춘다.)"
func free_now(who: String) -> bool:
	var k = _place(who) if who != "gabung" else null
	return k is String and k == _usual(who, clock()[0], clock()[1]) and not days.life.taken_by(who)
func _due(said: Dictionary, id_: String) -> bool:
	var d: int = int(said.get("f:" + id_, -1))
	return d >= 0 and d < Purse.day() and int(said.get("t:" + id_, -1)) < d
func _promised(said: Dictionary, id_: String) -> bool:
	var d := maxi(maxi(int(said.get("a:" + id_, -1)), int(said.get("j:" + id_, -1))), int(said.get("y:" + id_, -1)))
	return d >= 0 and d < Purse.day() and d > int(said.get("f:" + id_, -1)) and int(said.get("t:" + id_, -1)) < d
## Of what came of it they speak only if you saw it with them; otherwise of the thing itself, and of no more than that.
func _again(who: String, c: Dictionary) -> String:
	if c.src == "own" and c.d.has("again"):
		var w: int = int(_said(who).get("w:" + c.id, -1))
		return c.d.again[-1 if w >= 0 and w >= int(_said(who).get("f:" + c.id, 0)) else 0]
	return _put(line(who, "again")[0], c)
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
	var v := _scene(who)
	spoke[who] = v.n if v.n != -1 else moment()
	if main.bond.told.get("who", "") == who and main.bond.told.get("text", "") is String and main.bond.told.get("text", ""):
		_told(who, main.bond.told.text)
	var l: Array = lately.get(who, [])
	l.append(key.substr(2))
	lately[who] = l.slice(-3)
	_said(who)[key] = int(_said(who).get(key, 0)) + 1 if key[0] == "i" else Purse.day()
	return true
func asks(who: String) -> Array:
	var o := doing(who)
	if o.is_empty() or o.with or not o.c.src in ["own", "taught", "free"] or not main.P.act in ["idle", ""] or main.P.fig.tool_k or main.haul.busy() or o.done or _left(o) < 1.:
		return []
	return [[o.c.d.ask if o.c.src == "own" and o.c.d.has("ask") else "옆에서 같이 할래", "spare_with"]]
func answer(who: String) -> void:
	var o := doing(who)
	if o.is_empty() or o.with or scene.get("who", who) == who and scene.get("n", -1) >= 0 and (scene.n != o.n or scene.c.id != o.c.id): # it is over, or this is another one: nothing is counted
		main.show_lines(line(who, "gone"), main.choices)
		return
	o.with = true
	main.stamps.did("S43") # for the answer, whatever becomes of it
	_said(who)["a:" + o.c.id] = Purse.day()
	main.keep()
	main.show_lines(o.c.d.so if o.c.src == "own" and o.c.d.has("so") else line(who, "join"), func():
		main.end_talk()
		var l: Array = (o.c.all[0] if o.c.stop else o.beats).filter(func(b): return b.core and _end(b) > _far(o) + .6)
		o.tried = l.is_empty() # there is only the end left to see
		if l and main.P.act == "idle":
			mine = {clip = l[0].clip, t = 0., p = main.P.p, who = who, of = o}
			main.P.fig.tool_for = l[0].tool
			main.P.fig.clip = mine.clip)
func _along(dt: float) -> void:
	if mine.is_empty():
		return
	mine.t += dt
	if main.P.fig.clip != mine.clip or main.P.act != "idle" or main.P.p.distance_to(mine.p) > .05 or main.P.fig.done():
		if mine.clip != "act_rest" and mine.t >= Figure.clips()[mine.clip].t - .1:
			_tried()
		_stop_along()
	elif Figure.clips()[mine.clip].loop and mine.t >= Figure.clips()[mine.clip].t: # once, and the hands come down
		_tried()
		main.P.fig.take("")
		mine.clip = "act_rest"
		main.P.fig.clip = "act_rest"
## Your own hands have been through it once.
func _tried() -> void:
	if mine.has("of") and not mine.of.get("tried", false):
		mine.of.tried = true
		_said(mine.who)["y:" + mine.of.c.id] = Purse.day()
func _stop_along() -> void:
	if mine and main.P.fig.clip == mine.clip:
		main.P.fig.clip = ""
		main.P.fig.take("")
	main.P.fig.tool_for = ""
	mine = {}
