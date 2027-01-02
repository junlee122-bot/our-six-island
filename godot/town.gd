class_name Town extends RefCounted
## What the residents have between themselves (moshi-server/src/town.ts, design paper 41): once in every day of the sky somebody goes up to somebody and asks them along.
## The other comes with them, or would rather not today; both remember it, and it shows the next time: who said no comes and asks, and two who have been out together often speak differently.
## Now and then it is a chapter of a story of theirs instead (words/across.json).
## Who, where and what the answer is follow from the number of the day and from what has been before, so all computers have the same without a word between them.
## It is written down only when they really stand before one another in a game that is on: while nobody is here nothing happens to anybody.
## With no island's server, or one from before this, the same is kept on your own page.
const I := 2 # the third thing of a day; the other two are in days.gd
const LONG := 480.
const OPEN := 45. # not before: they are still on their way
const LATE := 240. # whoever comes to the island after this finds them gone
const ON := 262. # and then on to somewhere else, together or alone
const ALONE := 390. # how long the other one stays where they are
const NEAR := 9.
const WAITS := 330. # a chapter waits so long for one of the friends to come by; then it is said without
const LINE := 3.4
const READ := 1. # seconds of a line before your eyes that make it a line you have seen
const ACT := 1.9 # a breath after the last line of a chapter
const HAND := 8. # how long they look at the thing, and a friend who stands by may lend a hand; then they put it right themselves
const FACE := {calm = "", laugh = "laugh", gasp = "gasp", shy = "shy", sad = "sad"}
## Places anybody may go to: two spots to stand at, which way there is something to see, what it is good for, how loud it is, what is heard there when they are at it.
const PLACES := {
	basin = {at = [[4.9, -2.6], [5.5, -3.7]], see = -1.05, good = "look", loud = 4},
	market = {at = [[46.6, -2.9], [47.9, -2.6]], see = 2.9, good = "look", loud = 5},
	race = {at = [[9.7, 35.6], [10.9, 36.1]], see = .1, good = "play", loud = 3},
	bench = {at = [[-49.3, -5.7], [-48., -5.4]], see = 2.8, good = "play", loud = 3},
	wharf = {at = [[15.7, 35.6], [16.9, 36.1]], see = .3, good = "listen", loud = 2},
	rack = {at = [[35.2, -37.3], [36.5, -37.1]], see = 3.1, good = "listen", loud = 3},
	shade = {at = [[6.5, -11.4], [7.7, -11.7]], see = .5, good = "rest", loud = 2},
	terrace = {at = [[25.1, -37.1], [26.4, -37.4]], see = .2, good = "rest", loud = 1},
	pier = {at = [[11.9, 31.0], [13.1, 31.7]], see = -1.5, good = "walk", loud = 1},
	lane = {at = [[-38.2, -5.2], [-36.9, -5.]], see = .1, good = "walk", loud = 2}}
static var tales: Array = []
var main: Node3D
var days: Days
var ties := {} # "a:b" -> [yes, no, round, who asked, yes or no], as it was before `r`
var now := [] # this round so far: [i, a, b, kind, v]
var acts := {} # chapter -> the round it was
var r := -1
var here := false # there is a server that keeps it
var turn := 0 # rounds without a server
var mine := "" # whose page they were read from
var _u := -1.
var _plan := {}
var _for := []
var play := {} # what is being said now: {id, i, t, near}
var turned := "" # the chapter that has just put its thing right before your eyes
var over := "" # the round whose meeting you have seen the end of
var said := {} # line by line, this round
var props := {}
var beat := 1.
var asking := false
var tried := 0.
var keeps := false # the server settles beforehand what an hour is to see (an older one does not)
var call := [] # what it said so far: [i, a, b, kind, v]
const EARLY := 140. # seconds before the time of it that it is asked
var owed := [] # what you have seen the end of and the island has not yet answered: [round, a, b, kind, v]

func _init(d: Days) -> void:
	days = d
	main = d.main
	if tales.is_empty():
		var l = JSON.parse_string(FileAccess.get_file_as_string("res://words/across.json"))
		tales = l if l is Array else []

# ---- the book
static func _whole(v) -> bool:
	return (v is float or v is int) and v >= 0
static func clean(o) -> Dictionary: # the same from a server and from your own page; what does not fit is left out
	var q := {r = -1, ties = {}, now = [], acts = {}}
	if not o is Dictionary:
		return q
	if o.get("call") is Array:
		q.call = o.call.filter(func(c): return c is Array and c.size() == 5 and _whole(c[0]) and c.slice(1).all(func(v): return v is String))
	if _whole(o.get("r")):
		q.r = int(o.r)
	for k in o.ties if o.get("ties") is Dictionary else {}:
		var t = o.ties[k]
		if t is Array and t.size() == 5 and _whole(t[0]) and _whole(t[1]) and _whole(t[2]) and t[3] is String and t[4] is String and str(k).count(":") == 1:
			q.ties[str(k)] = [int(t[0]), int(t[1]), int(t[2]), t[3], t[4]]
	for m in o.now if o.get("now") is Array else []:
		if m is Array and m.size() == 5 and _whole(m[0]) and m.slice(1).all(func(v): return v is String):
			q.now.append([int(m[0])] + m.slice(1))
	for k in o.acts if o.get("acts") is Dictionary else {}:
		if _whole(o.acts[k]):
			q.acts[str(k)] = int(o.acts[k])
	return q
func hear(o) -> void: # from the server; null from one that keeps no such book
	here = o is Dictionary
	if here:
		_take(clean(o))
func _take(q: Dictionary) -> void:
	r = q.r
	ties = q.ties
	now = q.now
	acts = q.acts
	keeps = q.has("call")
	call = q.get("call", [])
	_for = []
	_settle()
func page() -> Dictionary:
	return main.purse.mine().get("town", {})
## Your own page: with a server only what you have seen; without one all of it.
func _keep() -> void:
	var p: Dictionary = main.purse.mine().get_or_add("town", {})
	if not here:
		p.merge({r = r, ties = ties, now = now, acts = acts}, true)
	main.keep()
static func pair(a: String, b: String) -> String:
	return a + ":" + b if a < b else b + ":" + a
## A new day of the sky: what was "this round" is laid to the rest, as the server does it.
func _fold(n: int) -> void:
	if r >= n:
		return
	if main.net.url and not here: # nobody keeps it for all, and two computers must not remember differently
		ties = {}
		acts = {}
		now = []
	for m in now:
		var k := pair(m[1], m[2])
		var t: Array = ties.get(k, [0, 0, 0, "", ""])
		var no: bool = m[3] == "ask" and m[4] == "no"
		ties[k] = [t[0] + int(not no), t[1] + int(no), r, m[1], "no" if no else "yes"]
	now = []
	call = []
	r = n
	_for = []
	turned = ""
func round_() -> int:
	return floori(main.net.now() / Net.DAYS) if main.net.url else turn
func u() -> float: # how far into it
	return days.since() - Days.START[I]
func _written(i := I) -> Array:
	for m in now:
		if m[0] == i:
			return m
	return []

# ---- what is on
## Who may be asked at all: they have a nature of their own, are on the island by day, and no shop stands empty for it.
func folk() -> Array:
	return Cast.ids().filter(func(w): return Cast.temper(w).has("back") and not Cast.row(w).get("counter", false) and Cast.row(w).has("at"))
static func _noise(n: int, k: String) -> int: # the same everywhere, 0 to 99
	return posmod(hash("%d %s" % [n, k]), 1000) / 10
func tie(a: String, b: String) -> Array:
	return ties.get(pair(a, b), [0, 0, -99, "", ""])
func _ago(w: String) -> int: # how many rounds since they were last out with anybody
	return ties.keys().reduce(func(n, k): return mini(n, r - ties[k][2]) if w in k.split(":") else n, 99)
## Out of a hundred; from fifty-eight on they come along.
func fancy(a: String, b: String, at: String) -> int:
	var t := Cast.temper(b)
	var both: int = t.likes.filter(func(v): return v in Cast.temper(a).likes).size()
	return 26 + int(t.yes) * 5 + both * 5 + mini(12, tie(a, b)[0] * 4) - maxi(0, PLACES[at].loud - int(t.crowd)) * 4 - (18 if _ago(b) < 3 else 0) + _noise(r, "mood" + b) / 5
func due() -> Dictionary: # the chapter whose turn it is, or {}
	if main.net.url and not here:
		return {}
	var today := Kst.at(_at(r))
	if acts.values().any(func(n): return n < r and Kst.at(_at(n)) >= today):
		return {}
	var best := {}
	var least := 99
	for s in tales:
		var n: int = s.acts.filter(func(a): return acts.get(a.id, r) < r).size()
		if n < s.acts.size() and n < least and s.acts[n].who.all(func(w): return w == "gabung" or Cast.has(w) and days.fair(w).is_empty()): # whoever sits at the table of a season is not to be had: the other stories go on meanwhile
			least = n
			best = s.acts[n]
	return best
static func _at(n: int) -> float: # the instant a round begins
	return n * Net.DAYS
func plan() -> Dictionary: # {k: "act" | "ask", a, b, at, yes, on, act}
	var n := round_()
	_fold(n)
	var out: Array = days.out_today()
	var key := [n, days.day(), out]
	if key == _for:
		return _plan
	_for = key
	_plan = _called() if main.net.url and here and keeps else _guess()
	return _plan
## As it was settled for everybody. {} while nobody has yet, and if this game does not know it: then nothing is seen here, and never something else than at a friend's.
func _called() -> Dictionary:
	for c in call:
		if int(c[0]) != I or not Cast.has(c[1]) or not Cast.has(c[2]):
			continue
		if c[3] == "act":
			for s in tales:
				for q in s.acts:
					if q.id == c[4] and q.who == [c[1], c[2]] and PLACES.has(q.at):
						return {k = "act", a = c[1], b = c[2], at = q.at, act = q}
		elif c[3] == "ask":
			var v: PackedStringArray = str(c[4]).split(":")
			if v.size() == 4 and PLACES.has(v[0]) and PLACES.has(v[1]) and [c[1], c[2]].all(func(w): return Cast.temper(w).has("back")):
				return {k = "ask", a = c[1], b = c[2], at = v[0], on = v[1], good = PLACES[v[0]].good, back = v[3] == "1", yes = v[2] == "yes"}
	return {}
## A while before it is time: what it would be by your own book. Whoever is the first to say so has said it for all.
func _ask_ahead() -> void:
	var t := u()
	if not (main.net.url and here and keeps) or asking or tried > 0. or t < -EARLY or t > LATE or _written():
		return
	_fold(round_())
	if call.any(func(c): return int(c[0]) == I):
		return
	var p := _guess()
	if p.is_empty():
		tried = 20.
		return
	asking = true
	tried = 6.
	main.net.ask("/town", HTTPClient.METHOD_POST, JSON.stringify({r = r, i = I, a = p.a, b = p.b, k = p.k, v = p.act.id if p.k == "act" else "%s:%s:%s:%d" % [p.at, p.on, "yes" if p.yes else "no", int(p.back)], call = 1}), func(st, o):
		asking = false
		if st >= 400 and st < 500:
			tried = 60.
		if o is Dictionary and o.has("town") and main.net.newer(o, "town"):
			hear(o.town))
func _guess() -> Dictionary:
	var n := round_()
	var out: Array = days.out_today()
	var act := due()
	if act:
		return {k = "act", a = act.who[0], b = act.who[1], at = act.at, act = act}
	var l := folk().filter(func(w): return not w in out and days.fair(w).is_empty())
	if l.size() < 2:
		return {}
	var a := ""
	var b := ""
	var back := ""
	for k in ties: # who said no the last time makes up for it, on another day
		var t: Array = ties[k]
		var w: PackedStringArray = k.split(":")
		if t[4] == "no" and t[2] < n - 1 and w[0] in l and w[1] in l and (back == "" or [t[2], k] < [ties[back][2], back]):
			back = k
	if back:
		var w := back.split(":")
		b = ties[back][3]
		a = w[1] if w[0] == b else w[0]
	else:
		var top := -999
		for w in l: # who likes to go up to others does so more often, and nobody all the time
			var v: int = Cast.temper(w).first * 4 + _noise(n, "goes" + w) - (60 if _ago(w) < 4 else 0)
			if v > top or v == top and w < a: # never by who stands first in the list: that may be another one on another computer
				top = v
				a = w
		top = -999
		for w in l:
			var v := 0
			if w != a:
				v = _noise(n, "to" + a + w) + mini(4, tie(a, w)[0]) * 5 - (30 if _ago(w) < 4 else 0) + 14 * Cast.temper(w).likes.filter(func(q): return q in Cast.temper(a).likes).size()
			if w != a and (v > top or v == top and w < b):
				top = v
				b = w
	var good: String = Cast.temper(a).ask
	var at: Array = PLACES.keys().filter(func(q): return PLACES[q].good == good)
	at = [at[_noise(n, "at") % at.size()]]
	var on: Array = PLACES.keys().filter(func(q): return q != at[0] and Vector2(PLACES[q].at[0][0] - PLACES[at[0]].at[0][0], PLACES[q].at[0][1] - PLACES[at[0]].at[0][1]).length() < 75.)
	on.sort_custom(func(p, q): return _noise(n, "on" + p) + PLACES[p].loud < _noise(n, "on" + q) + PLACES[q].loud)
	return {k = "ask", a = a, b = b, at = at[0], on = on[0] if on else at[0], good = good, back = back != "", yes = back != "" or fancy(a, b, at[0]) >= 58}
static func ready_for(m: Node3D, w: String) -> bool: # for your eyes they may have something else to do
	var s: Story = m.story
	return not (s.running() and s.who == w) and not (w == "mongeul" and (s.hung or s.visit.stage != "" or s.visit.wants()))
func _both(p: Dictionary) -> bool:
	for w in [p.a, p.b]:
		if not days.fair(w).is_empty(): # one is at the table of a season: then the other does not go and wait for them
			return false
		if not ready_for(main, w) or p.k == "ask" and w in ["muzan", "mongeul"] and main.sky.weather != "clear" or p.k == "ask" and (main.story.ready(w) or main.story.coda(w) if w == "mongeul" else main.story.ready(w)):
			return false
		if w == "gabung":
			if main.G.post != "":
				return false
		elif main.story.nests.body(w).is_empty() or main.story.nests.body(w).get("secret", false):
			return false
	return true
## For Days.place: "@race.0", or "" for whoever has nothing to do with it now.
func stop(who: String) -> String:
	if main.sky.time != "day" or main.harvest == null:
		return ""
	var t := u()
	if t < 0. or t > LONG:
		return ""
	var p := plan()
	if p.is_empty() or not who in [p.a, p.b] or not _both(p):
		return ""
	var i := 0 if who == p.a else 1
	var w := _written()
	if p.k == "act":
		return "@%s.%d" % [p.at, i] if play or w.is_empty() and t < WAITS + 60. or w and over == "act%d" % r and t < LONG - 60. else "" # they stay a little while after it
	if t < LATE or play:
		return "@%s.%d" % [p.at, i]
	if w.is_empty(): # nobody has seen them meet, so they have not
		return ""
	if t < ON:
		return "@%s.%d" % [p.at, i]
	if p.yes or i == 0:
		return "@%s.%d" % [p.on, i]
	return "@%s.%d" % [p.at, i] if t < ALONE else ""
static func spot(k: String) -> Array: # "@race.0" -> [where, which way]: at each other
	var q := k.trim_prefix("@").split(".")
	var l: Array = PLACES[q[0]].at
	var a := Days.end_of("out:" + k, Vector2(l[int(q[1])][0], l[int(q[1])][1]))
	var b := Days.end_of("out:@%s.%d" % [q[0], 1 - int(q[1])], Vector2(l[1 - int(q[1])][0], l[1 - int(q[1])][1]))
	return [a, atan2(b.x - a.x, b.y - a.y), ""]

# ---- before your eyes
func _there(w: String, k: String) -> bool:
	if w == "gabung":
		return main.G.p.distance_to(spot(k)[0]) < .35
	return main.story.nests.body(w).get("node", "") == "out:" + k and not days.going.has(w)
func _where(w: String) -> Vector2:
	return main.G.p if w == "gabung" else main.story.nests.body(w).p
func _fig(w: String) -> Figure:
	return main.G.fig if w == "gabung" else main.story.nests.body(w).fig
func _free() -> bool: # you, to look on
	return not main.talking and not main.shop.inside() and not main.title.visible and not main.story.running()
func _close(w: String, far := NEAR) -> bool:
	return _free() and main.P.p.distance_to(_where(w)) < far
const HEARD := 14. # from so far their words can be read
func _say(w: String, s: String, mood := "", clip := "") -> void:
	var f := _fig(w)
	if _close(w, HEARD):
		main.hud.bubble(w, s)
	if clip and f.clip == "":
		f.clip = clip
	elif FACE.get(mood, "") and f.root.is_visible_in_tree():
		f.show_feel(FACE[mood])
func _still() -> void: # nobody goes on standing with a hand at their ear
	var p := plan()
	for w in [p.a, p.b] if p else []:
		if w == "gabung" or main.story.nests.body(w):
			if _fig(w).clip in ["ear", "peep", "read", "holler", "polish", "nod", "pat"]:
				_fig(w).clip = ""
func step(dt: float) -> void:
	var before := _u
	_u = days.since()
	_ask_ahead()
	if not main.net.url: # rounds of your own
		var hour := floori(Kst.now() / Net.DAYS)
		if mine != main.me.who:
			mine = main.me.who
			_take(clean(page()))
			turn = maxi(hour, r)
		elif _u < before:
			turn = maxi(hour, r + 1)
	tried -= dt
	beat += dt
	if beat > 1.:
		beat = fmod(beat, 1.)
		_settle()
		_props()
	_errand(dt)
	if main.sky.time != "day" or main.title.visible or not main.started:
		play = {}
		return
	if play:
		_on(dt)
		return
	if owed and not asking and tried <= 0.: # nobody answered: it is said again, and only said
		if owed[0] == r and not _written(I):
			_report(I, owed[1], owed[2], owed[3], owed[4])
		else:
			owed = []
	var t := u()
	if t < 0. or t > LONG:
		_pairs()
		return
	var p := plan()
	if p.is_empty() or not _both(p):
		return
	var at := ["@%s.0" % p.at, "@%s.1" % p.at]
	var w := _written()
	if w.is_empty() and over == "%s%d" % [p.k, r]: # you have seen it to its end, only the word of it is still on its way: they do not begin again
		return
	if p.k == "act":
		if w.is_empty() and t >= OPEN and _there(p.a, at[0]) and _there(p.b, at[1]) and (t >= WAITS or _close(p.a) or _close(p.b)):
			play = {id = "act", i = -1, t = 0., near = _close(p.a) or _close(p.b), l = p.act.lines, p = p, pace = p.act.get("pace", LINE), hold = 0., hand = false}
		return
	if w.is_empty():
		if t >= OPEN and t < LATE and _there(p.a, at[0]) and _there(p.b, at[1]) and tried <= 0.:
			var x := Cast.temper(p.a)
			var y := Cast.temper(p.b)
			var often: bool = tie(p.a, p.b)[0] >= 3
			play = {id = "ask", i = -1, t = 0., near = _close(p.a), p = p, l = [[p.a, x.back if p.back else x.often if often and _noise(r, "often") < 60 else x.offer, "calm", ""], [p.b, y.say[p.good] if p.yes else y.no, "laugh" if p.yes and int(y.yes) > 3 else "calm", ""]] + ([] if p.yes else [[p.a, x.then, "calm", ""]])}
	elif t > ON and p.yes and _there(p.a, "@%s.0" % p.on) and _there(p.b, "@%s.1" % p.on):
		var a: float = PLACES[p.on].see
		for q in [p.a, p.b]: # side by side, looking at the same
			var b: Dictionary = main.story.nests.body(q)
			b.home = lerp_angle(b.home, a, 1. - exp(-dt * 3.))
		if said.get("with") != r and _close(p.a):
			said.with = r
			_say(p.a, Cast.temper(p.a)["with"], "laugh")
		elif said.get("with") == r and said.get("too") != r and t > ON + 100. and _close(p.b):
			said.too = r
			_say(p.b, Cast.temper(p.b)["with"])
func _on(dt: float) -> void: # line after line
	var p: Dictionary = play.p
	if not _both(p) or [p.a, p.b].any(func(w): return main.talking and main.mate.get("who") == w): # you go in between; they begin again another time
		_still()
		play = {}
		turned = ""
		tried = 20.
		return
	var pace: float = play.get("pace", LINE)
	if play.id == "act" and p.act.has("help") and play.t < pace * 2. and play.t + dt >= pace * 2. and (play.hold < HAND + 4. and not main.play.job.is_empty() if play.hand else play.near and play.hold < HAND): # the two look at it, and at you
		play.hold += dt
	else:
		play.t += dt
	if play.get("hand", false) and not play.get("gave", false) and main.play.job.is_empty() and play.l != p.act.lines: # called away before it was done: they see to it themselves
		play.l = p.act.lines
	var i := floori(play.t / pace)
	if i == play.i and i >= 0 and i < play.l.size() and _close(play.l[i][0], HEARD) and main.hud.sheets.has(play.l[i][0]) and main.c.o <= .25 and not main.book.visible:
		play.read = play.get("read", 0.) + dt # it hangs there, and neither the map nor your notebook is over it
	if i > play.i:
		play.near = play.near and (play.i < 0 or play.get("read", 0.) >= READ)
		play.read = 0.
		play.i = i
		_still()
		if i < play.l.size():
			var l: Array = play.l[i]
			_say(l[0], l[1], l[2], l[3])
		if i == 3 and p.k == "act" and p.act.has("help"):
			turned = p.act.id
			_props()
	if play.t < pace * play.l.size() + (ACT if play.id == "act" else 0.):
		return
	_still()
	if play.id == "act" and (play.near or play.get("gave", false)):
		main.purse.mine().get_or_add("town", {}).wait = {id = p.act.id, r = r, day = Kst.day(), saw = play.near, helped = play.get("gave", false)}
	over = "%s%d" % [play.id, r]
	var q := play
	play = {}
	_report(I, p.a, p.b, "act" if q.id == "act" else "ask", p.act.id if q.id == "act" else "yes" if p.yes else "no")
	_settle()
## What you saw and what you did stand apart: whoever lent a hand and went on has lent it all the same, and whoever heard only the first line does not know how it ended.
## And it is on your page only when the island has the very chapter in its book for that hour. Till then it waits, also over a night.
func _settle() -> void:
	var o: Dictionary = page()
	if not o.get("wait") is Dictionary or main.net.url and not here:
		return
	var w: Dictionary = o.wait
	if acts.get(w.id, -1) == int(w.r):
		if w.saw:
			o.get_or_add("saw", {})[w.id] = int(w.day)
		if w.helped:
			o.get_or_add("helped", {})[str(w.id).get_slice(".", 0)] = int(w.day)
	elif r <= int(w.r) and not (r == int(w.r) and _written()):
		return
	o.erase("wait")
	main.keep()
## The two who chat by themselves get to know each other as well, once a day.
func _pairs() -> void:
	var l: Array = Days.today(days.day())
	var s := days.since()
	for i in 2:
		if not l[i].has("pair") or s < Days.START[i] + OPEN or s > Days.START[i] + LONG or tried > 0.:
			continue
		_fold(round_())
		var w: Array = l[i].pair.who
		if _written(i) or Kst.at(_at(tie(w[0], w[1])[2])) >= Kst.at(_at(r)):
			continue
		if range(2).all(func(j): return main.crowd.any(func(q): return q.who == w[j] and q.get("node", "") == "out:p%d.%d" % [Days.PAIRS.find(l[i].pair), j]) and not days.going.has(w[j])):
			_report(i, w[0], w[1], "pair", "yes")
func _report(i: int, a: String, b: String, k: String, v: String) -> void:
	if _written(i):
		return
	if not here or not main.net.url:
		now.append([i, a, b, k, v])
		if k == "act":
			acts[v] = r
		if not main.net.url:
			_keep()
		return
	if asking:
		return
	asking = true
	tried = 6.
	if i == I:
		owed = [r, a, b, k, v]
	main.net.ask("/town", HTTPClient.METHOD_POST, JSON.stringify({r = r, i = i, a = a, b = b, k = k, v = v}), func(st, o):
		asking = false
		if i == I and st >= 200 and st < 500: # it is written, or it will not be: either way there is nothing more to say
			owed = []
		if o is Dictionary and o.has("town") and main.net.newer(o, "town"):
			hear(o.town))

# ---- 가붕 is nobody's crowd: he goes there and back by himself
func _errand(dt: float) -> void:
	var k := stop("gabung")
	var g: Dictionary = main.G.errand
	if k:
		if g.get("to") != k:
			main.G.errand = {to = k, way = days._join(main.G.p, "out:" + k)}
			if main.G.errand.way.is_empty():
				main.G.errand.way = [main.G.p, Days.LAP] + Days.path("lap", "out:" + k)
	elif g.get("to", ""):
		var back: Array = Days.path("out:" + g.to, "lap")
		main.G.errand = {to = "", way = [main.G.p] + back if back else []}
	g = main.G.errand
	if g.is_empty():
		return
	if main.story.running() and main.story.who == "gabung" or main.talking and main.mate.get("who") == "gabung":
		return
	main.G.goal = null
	if g.way.size() < 2:
		if g.to == "":
			main.G.errand = {}
		else:
			main.G.want = spot(g.to)[1]
		return
	main.G.act = "idle"
	var e: Vector2 = g.way[1] - main.G.p
	if e.length() < .12:
		g.way.pop_front()
		return
	main.G.want = atan2(e.x, e.y)
	main.G.p = main.G.p.move_toward(g.way[1], main.G.v * dt)

# ---- what is left of it
## For everybody, from the day the chapter has been. [the thing, where, which way, by day only]
const LEFT := {HK02 = {"HK02.1": ["acrosscup", [27.2, -38.2], .3], "HK02.3": ["acrosscups", [27.2, -38.2], .3]}, HK04 = {"HK04.3": ["acrossclack", [41.9, -2.4], -.4]}, HK01 = {"HK01.1": ["acrossbook", [10.2, 36.7], .2], "HK01.3": ["acrossboats", [10.2, 36.7], .2]},
	CF12 = {"CF12.0": ["swatchshut", [-48.35, -6.45], 2.8], "CF12.1": ["swatchopen", [-48.35, -6.45], 2.8]}, CF15 = {"CF15.0": ["cupover", [25.95, -36.2], .2], "CF15.1": ["cupturn", [25.95, -36.2], .2]}} # a number 0: as it stands there while the two have not had it out yet
func done(id: String) -> bool:
	return acts.has(id) and acts[id] <= r and not (play.get("id") == "act" and play.p.act.id == id) # the island's book says so, for all alike; only whoever is still listening to this very one has it a moment later
func _props() -> void:
	for s in tales:
		var want := ""
		for id in LEFT.get(s.id, {}):
			if done(id) or turned == id:
				want = id
		if want == "" and LEFT[s.id].has(s.id + ".0") and main.started and main.sky.time == "day":
			var p_ := plan()
			if p_.get("k") == "act" and p_.act.id == s.id + ".1" and stop(p_.a) != "":
				want = s.id + ".0"
		if s.id == "HK04" and (main.sky.time != "day" or main.story.nests.body("danchu").is_empty()): # it goes home with its owner
			want = ""
		var had: Dictionary = props.get(s.id, {})
		if had.get("id", "") == want:
			continue
		var q: Array = LEFT[s.id][want if want else had.id]
		var p := Vector2(q[1][0], q[1][1])
		if main.started and not main.title.visible and not main.shop.inside() and main.P.p.distance_to(p) < 3. and not (turned == want and want):
			continue # not under your hands, but for what these two do themselves
		if had:
			had.n.queue_free()
			Place.drop_solid("across" + s.id)
			props.erase(s.id)
		if want:
			var n := Goods.make(q[0])
			main.add_child(n)
			n.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
			n.rotation.y = q[2]
			Place.put_solid("across" + s.id, [p.x, p.y, .26, 0., 0.])
			props[s.id] = {id = want, n = n, p = p}
func live() -> bool: # they are looking at it right now, and you are near enough to lend a hand
	return play.get("hold", 0.) > 0. and play.hold < HAND and not play.hand and play.i == 1 and _free() and main.play.job.is_empty() and [_where(play.p.a), _where(play.p.b)].any(func(q): return main.P.p.distance_to(q) < 3.2)
func at() -> String:
	if main.shop.inside():
		return ""
	if live():
		return play.p.act.id.get_slice(".", 0)
	for k in props:
		if main.P.p.distance_to(props[k].p) < 1.35:
			return k
	return ""
func _tale(k: String) -> Dictionary:
	return tales.filter(func(s): return s.id == k)[0]
func helps(k: String) -> bool: # the last chapter has been, its owner is by, and you have not yet
	var s := _tale(k)
	return s.after.has("action") and done(s.acts[-1].id) and not page().get("helped", {}).has(k) and _by(s.after.who)
func _by(w: String) -> bool: # near you, or behind the window of the tea house, which is as good
	var q: Dictionary = main.story.nests.body(w)
	return not q.is_empty() and not days.going.has(w) and (main.P.p.distance_to(q.p) < 9. or w == "charong" and Shop.inside_at(q.p) == "tea")
func offer() -> Array:
	var k := at()
	return [] if k == "" else ["across", play.p.act.help.word] if live() else ["across", _tale(k).after.action if helps(k) else {HK02 = "평상 들여다보기", HK04 = "덜컥이 들여다보기", HK01 = "부두 끝 들여다보기", CF12 = "작업대 들여다보기", CF15 = "펼친 책 들여다보기"}[k]]
func pressed() -> void:
	var k := at()
	if k == "":
		return
	if live():
		play.hand = true # from now on they wait for you
		play.l = play.l.slice(0, 2) + play.p.act.help.lines
		main.stop()
		main.face(main.P, props[k].p if props.has(k) else _where(play.p.b))
		var mine_ := play
		main.play._work("pat", func(): # the hand is lent when it has touched the thing, not when it was offered; from there on you may go
			if is_same(play, mine_):
				play.gave = true, .9)
		return
	main.stop()
	main.face(main.P, props[k].p)
	if helps(k):
		var s := _tale(k)
		main.play._work("pat", func():
			main.purse.mine().get_or_add("town", {}).get_or_add("helped", {})[k] = Kst.day()
			main.keep()
			if _close(s.after.who):
				_say(s.after.who, s.after.reply, "laugh")
			else:
				main.toast("찻집 창 너머에서 %s이 말해요. “%s”" % [Cast.named(s.after.who), s.after.reply])
				main.toast_t = 6., .9)
	else:
		var id: String = props[k].id
		main.play._work("peep", func(): main.toast({"HK02.1": "두툼한 받침이에요. 잔을 들었다 내려도 달그락거리지 않아요", "HK02.3": "큰 잔은 보리차, 작은 잔은 차롱 거예요. 받침이 두 장이에요", "HK04.3": "나무로 깎은 덜컥이에요. 손잡이 안쪽에 웃는 얼굴이 있어요",
			"HK01.1": "덮지 않은 책이에요. 아래쪽 여백에 조그만 배가 한 척 있어요", "HK01.3": "마지막 배까지 모두 들어왔어요. 먼저 온 배는 마중 배래요",
			"CF12.0": "접힌 천 너머에 색 견본이 하나 더 있어요", "CF12.1": "천 끝에 집게가 꽂혀 있어요. 아직 쓰는 중이래요", "CF15.0": "책은 펼쳐져 있는데 잔은 엎어져 있어요", "CF15.1": "잔 두 개가 손잡이를 책 쪽으로 돌리고 있어요"}[id]), .6)
## For Bond.opening: not on the day itself.
func opening(who: String) -> Array:
	for s in tales:
		if s.after.who != who or not acts.has(s.acts[-1].id) or Kst.at(_at(acts[s.acts[-1].id])) >= Kst.at(_at(r)):
			continue
		var h: bool = page().get("helped", {}).has(s.id) and page().helped[s.id] < Kst.day()
		var key: String = "across" + s.id + ("h" if h else "")
		if not main.bond.of(who).said.has(key):
			return [key, [s.after.recall if h else s.after.ordinary]]
	return []
func clear() -> void:
	play = {}
	owed = []
	turned = ""
	for k in props:
		props[k].n.queue_free()
		Place.drop_solid("across" + k)
	props = {}
