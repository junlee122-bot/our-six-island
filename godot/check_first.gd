extends "res://check_spare.gd"
## What you walk in on, and what becomes of it in the talk, afterwards and on the next day (spare.gd, design paper 57).
##   -- scenes   a paper bird, two tins, a crossword, the last boat, two people at one thing: the hands, the first word, the second, the third, and the rest of the work
##   -- all 1/3  every deed of everybody in the same way, and a common movement
##   -- first    who you meet for the first time, a story, a gift, a shop: that comes before anything they are at, and nothing of it is used up
##   -- memory   said, tried, done, seen; another friend; an old record; the turn of the moment and of the day in the middle of a talk
##   -- next     a new movement, a resident nobody has written for; and with -- list what there is for whom and what somebody still has to write
var HALF := Vector2i(0, 1)
func _parts() -> Array:
	for a in OS.get_cmdline_user_args():
		if "/" in a: # a share of everybody: -- all 1/3
			HALF = Vector2i(int(a.get_slice("/", 0)) - 1, int(a.get_slice("/", 1)))
	return ["scenes", "all", "first", "memory", "next"]
func say_() -> String: # the line that stands there now
	return m.full
func past() -> void: # to the end of what they say
	for i in 12:
		if m.say.is_empty() and m.typed >= m.full.length():
			return
		m.typed = 999.
		m.next_line()
func meet(w: String) -> String:
	if w == "gabung":
		m.talk_to({who = "gabung", name = "가붕", p = m.G.p, fig = m.G.fig})
	else:
		m.talk_to(m.story.nests.body(w))
	var s := say_()
	past()
	return s
func fresh(w: String) -> void: # nothing stands before what they are at
	var r: Dictionary = m.bond.of(w)
	r.n = 12
	r.hi = Purse.day()
	r.met = 1
	for k in ["known", "hello", "first", "rain", "snow", "glint", "button", "drops", "out", "long", "nest", "day"]:
		r.said[k] = Purse.day()
	for k in r.said.keys():
		if str(k).substr(1, 1) == ":":
			r.said.erase(k)
	P_.spoke.erase(w)
	P_.times.erase(w)
	P_.texts.erase(w)
	P_.lately.erase(w)
func set_any(w: String, c: Dictionary, s: int) -> Dictionary:
	c.merge({d = {}, src = "free", at = "", w = 1., s = s, off = 8., stop = false}, false)
	P_._course(w, Nests.where(m, w) if Nests.where(m, w) else "", "%s|x" % w, c)
	if c.stop:
		c.stop = false
		c.beats = c.all[0]
		c.long = c.all[1]
		c.secs = c.long + 10.
	P_.day(w, P_.clock()[0])[s] = c
	P_.over = {}
	P_.spoke = {}
	return c
func body(w: String) -> Dictionary:
	return {who = w, fig = m.G.fig, p = m.G.p, act = "sit"} if w == "gabung" else m.story.nests.body(w)
## One deed: spoken to in the middle of it, three times, and then left to end it.
func through(w: String, c: Dictionary, want: Array, tell := false) -> void:
	var core: Array = c.beats.filter(func(b): return b.core)
	var q := body(w)
	var name_ := "%s (%s)" % [c.id, w]
	var into: float = minf(1.5, Figure.clips()[core[0].clip].t * .5)
	await watch(w, c.off + core[0].at + into - P_.clock()[2])
	var at_: float = q.fig.clip_t
	var tool: String = q.fig.tool_k
	if not P_.now.has(w) or q.fig.clip != core[0].clip:
		ok(false, "%s: is at %s: %s" % [name_, q.fig.clip, P_.now.get(w)])
		return
	m.P.p = Place.free_near(q.p + Vector2(.9, .6))
	var s := meet(w)
	ok(s in want, "%s: the first word is “%s” and not one of %s" % [name_, s, want])
	if tell:
		print("   %s %.1f: “%s”" % [q.fig.clip, at_, s])
	var far: float = P_._far(P_.now[w])
	await watch(w, 9.)
	ok(q.fig.clip == core[0].clip and q.fig.still and absf(q.fig.clip_t - at_) < .2 and q.fig.tool_k == tool, "%s: the hands stay on it: %s %.1f %s" % [name_, q.fig.clip, q.fig.clip_t, q.fig.tool_k])
	ok(q.fig.still_w > .99 and absf(q.fig.still_h - Figure.clips()[core[0].clip].halt) < .01, "%s: the head is up" % name_)
	ok(not P_.now.has(w) or absf(P_._far(P_.now[w]) - far) < .3, "%s: and nothing of it passes meanwhile" % name_)
	var ask: bool = m.asks_of(m.mate.who).any(func(a): return a[1] is String and a[1] == "spare_with")
	ok(ask != P_.asks(w).is_empty(), "%s: one can join in" % name_)
	m.end_talk()
	await watch(w, .3)
	ok(q.fig.clip == core[0].clip and absf(q.fig.clip_t - at_) < .35, "%s: a breath before it goes on" % name_)
	# once more, and once more
	var s2 := meet(w)
	ok(s2 == Spare.line(w, "repeat")[0], "%s: the second time “%s”" % [name_, s2])
	m.end_talk()
	await watch(w, .5)
	var s3 := meet(w)
	ok(s3.begins_with("("), "%s: the third time only the head: “%s”" % [name_, s3])
	ok(m.hud.box.visible and m.asks_of(m.mate.who), "%s: and the questions are there" % name_)
	if tell:
		print("   “%s” / “%s”" % [s2, s3])
	m.end_talk()
	var r := await watch(w, 1.4)
	ok(q.fig.clip_t > at_ + .2 or q.fig.clip != core[0].clip, "%s: and it goes on from there: %.1f after %.1f" % [name_, q.fig.clip_t, at_])
	var l: Array = r.l
	r = await watch(w, c.long + 3.)
	r.l = l + r.l
	ok(r.l.map(func(x): return x[0]) == c.beats.slice(c.beats.find(core[0]) + 1).map(func(b): return b.clip), "%s: only what was left of it: %s" % [name_, r.l])
	ok(q.fig.tool_k == "" and not q.fig.still and q.fig.still_h == 1., "%s: and then the hands are empty" % name_)
	ok(not m.bond.of(w).said.keys().any(func(k): return str(k).substr(0, 2) in ["a:", "y:", "f:", "w:"]), "%s: nobody has joined in" % name_)
## ---- the five
func scenes() -> void:
	Purse.ahead = 0
	m.choose("day", "clear", true)
	m.shop.hours(true)
	for x in [["makima", "clothes", "bird"], ["charong", "tea", "tins"], ["nasera", "", "words"]]:
		_at(4 * 180. + 1.)
		m.shop.hours(true)
		fresh(x[0])
		if Nests.where(m, x[0]) != x[1] and x[1]:
			print("  (%s is not in there)" % x[0])
			continue
		var c := set_(x[0], x[2], 4)
		print("  ", x[0], " ", c.it)
		if x[1]:
			door(x[1], true)
		else:
			m.P.p = Place.free_near(body(x[0]).p + Vector2(1.6, 1.))
		await through(x[0], c, [c.d.mid], true)
		if x[1]:
			door(x[1], false)
	await pair_()
	await boat_()
## Two at one thing: only the one you speak to answers, the other waits with them.
func pair_() -> void:
	m.choose("day", "clear", true)
	m.shop.hours(true)
	_at(6 * 180. + 1.)
	for p in Spare.ALL.pairs:
		for me in 2:
			_at(6 * 180. + 1.)
			P_.clear()
			P_.over = {}
			P_.spoke = {}
			var a := Shop.base("clothes") if false else Vector2.ZERO
			var q0: Dictionary = m.story.nests.body(p.who[0])
			var q1: Dictionary = m.story.nests.body(p.who[1])
			if q0.is_empty() or q1.is_empty():
				continue
			m.shop.hours(true)
			for i in 2:
				var c := {id = p.id, g = p.g, it = p.it, clips = p.clips[i], d = {}, src = "two", at = "", w = 1., s = 6, off = 8., stop = false, pair = p, me = i}
				P_._course(p.who[i], "", "%s|two" % p.id, c)
				var o := P_._new(c, P_.clock())
				o.k = m.shop.id
				P_.now[p.who[i]] = o
				fresh(p.who[i])
			# on paper: what each of them would say, in the middle and at the end
			var v := P_.look(p.who[me])
			v.stage = "mid"
			ok(P_.lines(p.who[me], v) == [p.mid[me]], "%s: %s speaks for themselves" % [p.id, p.who[me]])
			v.stage = "done"
			ok(P_.lines(p.who[me], v).is_empty(), "%s: no end before it has been said" % p.id)
			P_.now[p.who[0]].line = p.say.size() - 1
			ok(P_.lines(p.who[me], v) == [p.end[me]], "%s: and then this" % p.id)
			# the other one waits
			var o0: Dictionary = P_.now[p.who[me]]
			var o1: Dictionary = P_.now[p.who[1 - me]]
			P_._held(o0, .1)
			ok(o1.lag > .09 and P_._waits(o1) and not P_._waits(o0), "%s: the other one waits" % p.id)
			P_.clear()
## The last boat: where to, and no more than that.
func boat_() -> void:
	m.choose("dusk", "clear", true)
	m.shop.hours(true)
	for w in ["dami", "naru", "danchu", "makima"]:
		fresh(w)
		var D: Days = m.story.days
		D.going[w] = {k = Nests.BOAT, to = [Days.PIER, 0.], b = null, way = [], leg = [], stage = "road", u = 0., t = 0., from = "", near = Vector2.ZERO}
		var l := P_.opening(w)
		ok(l and l[1][0] == Spare.words(w).get("boat", [Spare.words(w).go[0].replace("{to}", "부두로")])[0], "%s on the way to the boat: %s" % [w, l])
		print("   ", w, ": ", l[1][0] if l else "")
		D.going[w].stage = "wait"
		l = P_.opening(w)
		ok(l.is_empty() or l[0] != "i:road", "not before they have set out")
		D.going.erase(w)
## ---- everybody
func all() -> void:
	m.choose("day", "clear", true)
	m.shop.hours(true)
	var who := Cast.ids()
	var n := 0
	for j in who.size():
		if HALF.y > 1 and j % HALF.y != HALF.x:
			continue
		var w: String = who[j]
		for d in Spare.words(w).deeds + [null]:
			if d and d.clips.is_empty():
				continue
			var k = null
			for t in ["day", "dusk", "night"]: # the first hour that leaves them to themselves
				if m.sky.time != t:
					m.choose(t, "clear", true)
				_at(4 * 180. + 1.)
				m.shop.hours(true)
				k = P_._place(w) if w != "gabung" else "" if t == "day" else null
				if k is String and (k == "" or Shop.ROOMS.has(k)) and P_._usual(w, P_.clock()[0], P_.clock()[1]) is String and P_._usual(w, P_.clock()[0], P_.clock()[1]) == k:
					break
			fresh(w)
			if not k is String or not (k == "" or Shop.ROOMS.has(k)):
				ok(d != null, "%s is nowhere all day: %s" % [w, k])
				continue
			if k:
				door(k, true)
			else:
				m.P.p = Place.free_near(body(w).p + Vector2(1.6, 1.))
			for i in 120: # until they come into sight, or have done with what they were at
				m.tick(.1, false)
				if w == "gabung" or P_.may(w, body(w)):
					break
			P_.release(w)
			if w == "gabung": # not about to cross the square
				m.G.goal = null
				m.G.wait = 200.
			_at(4 * 180. + 1.)
			fresh(w)
			var slot: int = P_.clock()[1]
			var c := set_(w, d.id, slot) if d else set_any(w, {id = "free.count", g = "think", it = "손가락으로 세어 보기", clips = ["count"]}, slot)
			if w == "gabung" or P_.may(w, body(w)) or P_.now.has(w):
				await through(w, c, [c.d.mid] if d else [P_._put(Spare.common(w, c), c)] if Spare.common(w, c) else Spare.line(w, "do").map(func(x): return P_._put(x, c)))
				n += 1
			else:
				ok(false, "%s has no moment for it: %s, %s" % [w, d.id if d else "count", [body(w).act, body(w).fig.clip, body(w).keys()]])
			if k:
				door(k, false)
			P_.release(w)
	print("  %d of them" % n)
	ok(n > 0, "nobody could be seen")
## ---- what comes first
func first() -> void:
	m.choose("day", "clear", true)
	for w in ["nasera", "makima"]:
		_at(4 * 180. + 1.)
		m.shop.hours(true)
		P_.clear()
		fresh(w)
		var c := set_(w, {nasera = "words", makima = "bird"}[w], 4)
		var k: String = Nests.where(m, w)
		if k:
			door(k, true)
		else:
			m.P.p = Place.free_near(body(w).p + Vector2(1.6, 1.))
		await watch(w, c.off + c.beats[0].at + 1.5 - P_.clock()[2])
		var me: String = m.me.who
		if w == "nasera":
			m.me.who = "hohyeon"
			m.bond.of(w).n = 40
		for x in ["known", "hello", "first"]:
			m.bond.of(w).said.erase(x)
		m.bond.of(w).met = -1
		m.bond.of(w).hi = -1
		var s := meet(w)
		ok(s and s != c.d.mid and not s in c.d.talk, "%s: the first time we meet comes first: “%s”" % [w, s])
		print("   %s: “%s”" % [w, s])
		ok(not m.bond.of(w).said.has("i:" + c.id) and not P_.spoke.has(w), "%s: and what they are at is not used up" % w)
		ok(body(w).fig.still and body(w).fig.clip == c.beats[0].clip, "%s: the hands are where they were" % w)
		# something is given: that takes both hands
		var q: Dictionary = body(w)
		m.care[w] = 1.5
		q.fig.show_feel("joy")
		await watch(w, .3)
		ok(q.fig.clip == "" and q.fig.tool_k == "", "%s: a present takes both hands: %s %s" % [w, q.fig.clip, q.fig.tool_k])
		m.end_talk()
		m.care.erase(w)
		q.fig.feel_on = false
		var r := await watch(w, 4.)
		ok(r.l and r.l[0][0] == c.beats[0].clip, "%s: and then it is taken up again: %s" % [w, r.l])
		m.me.who = me
		if k:
			door(k, false)
	# the shop takes their hands too
	_at(4 * 180. + 1.)
	m.shop.hours(true)
	P_.clear()
	fresh("makima")
	var c := set_("makima", "bird", 4)
	door("clothes", true)
	await watch("makima", c.off + c.beats[0].at + 1.5 - P_.clock()[2])
	meet("makima")
	var i: int = -1
	for j in m.asks_of(m.mate.who).size():
		if m.asks_of(m.mate.who)[j][1] is String and m.asks_of(m.mate.who)[j][1] in ["sell", "clothes", "goods", "shop"]:
			i = j
	if i >= 0:
		m.pick(i)
		ok(body("makima").fig.tool_k == "", "for a customer both hands are free")
	m.end_talk() if m.talking else null
	door("clothes", false)
## ---- what is yours of it
func memory() -> void:
	m.choose("day", "clear", true)
	m.shop.hours(true)
	# the moment turns in the middle of the talk
	for turn in ["moment", "day"]:
		_at(4 * 180. + 1.)
		m.shop.hours(true)
		P_.clear()
		fresh("makima")
		var c := set_("makima", "bird", 4)
		door("clothes", true)
		await watch("makima", c.off + c.beats[0].at + 1.5 - P_.clock()[2])
		var ah := Purse.ahead
		meet("makima")
		var n0: int = P_.scene.n
		if turn == "moment":
			_at(5 * 180. + 3.)
		else:
			Purse.ahead = ah + 1
		ok(P_._scene("makima").n == n0 and P_._scene("makima").c.id == c.id, "%s: it is still about the bird: %s, %s %s" % [turn, P_._scene("makima"), n0, m.talking])
		P_.release("makima") # it has come to its end meanwhile
		var i := -1
		for j in m.asks_of(m.mate.who).size():
			if m.asks_of(m.mate.who)[j][1] is String and m.asks_of(m.mate.who)[j][1] == "spare_with":
				i = j
		P_.answer("makima")
		ok(say_() == Spare.words("makima").gone[0], "%s: too late: “%s”" % [turn, say_()])
		ok(not m.bond.of("makima").said.has("a:" + c.id), "%s: and nothing is counted" % turn)
		m.end_talk()
		Purse.ahead = ah
		door("clothes", false)
	# an old record: it is said that you wanted to, and never that you did it
	_at(4 * 180. + 1.)
	m.shop.hours(true)
	P_.clear()
	for w in Cast.ids():
		fresh(w)
		var said: Dictionary = m.bond.of(w).said
		var ds: Array = Spare.words(w).deeds.filter(func(d): return d.has("ask"))
		if ds.is_empty():
			continue
		var id_: String = w + "." + ds[0].id
		said["j:" + id_] = Purse.day() - 3
		var l := P_.opening(w)
		ok(l and l[0] == "t:" + id_ and l[1][0] == Spare.line(w, "later")[0], "%s and the old record: %s, %s" % [w, l, P_.look(w)])
		ok(int(said["j:" + id_]) == Purse.day() - 3, "it stays as it is")
		said["t:" + id_] = Purse.day()
		l = P_.opening(w)
		ok(l.is_empty() or l[0] != "t:" + id_, "said once")
		# done together, and seen: no more than what was seen
		for x in [["f:", 0], ["w:", -1]]:
			said[x[0] + id_] = Purse.day() - 1
			said.erase("t:" + id_)
			l = P_.opening(w)
			ok(l == ["t:" + id_, [ds[0].again[x[1]]]], "%s %s: %s" % [w, x[0], l])
		fresh(w)
## ---- what nobody has written for
func next() -> void:
	var lists := {}
	var who := Cast.ids()
	var C: Dictionary = Figure.clips()
	# somebody new: on the list, and with a way of speaking
	var l: Array = Cast.rows.duplicate(true)
	var new := {id = "guest26", name = "새 손님", kind = "neighbour", work = "종이 수선", speech = "해요", at = [0., 0., 0.], temper = {first = 3, yes = 3, crowd = 3, likes = ["손일"]}}
	l.append(new)
	var why := Cast.read(l)
	ok(why == "", "a 26th is let in: " + why)
	for c in [["free.fold", "fold"], ["free.read", "read"], ["any.drops", ""]]:
		var d: Dictionary = {id = c[0], src = "free", d = {}, g = "hands", it = C[c[1]].free.it if c[1] else "빗소리 듣기", clips = [c[1]] if c[1] else [], beats = [{clip = c[1]}] if c[1] else []}
		var t := P_.lines("guest26", {stage = "mid", c = d, with = false})
		ok(t and t[0] == Spare.ALL.common[c[0]]["해요"], "the 26th at %s: %s" % [c[0], t])
	for s in ["repeat", "later", "gone", "go", "stop", "done", "do", "rest"]:
		ok(Spare.line("guest26", s) and Spare.line("guest26", s)[0], "the 26th has a word for " + s)
	# a movement of tomorrow, without a word and without a mark
	C["tomorrow"] = C.fold.duplicate(true)
	C.tomorrow.erase("halt")
	C.tomorrow.free = {g = "hands", it = "매듭 묶기", w = 1.}
	var t := P_.lines("guest26", {stage = "mid", c = {id = "free.tomorrow", src = "free", d = {}, g = "hands", it = "매듭 묶기", clips = ["tomorrow"], beats = [{clip = "tomorrow"}]}, with = false})
	t = t.map(func(x): return P_._put(x, {it = "매듭 묶기"}))
	ok(t and "매듭 묶" in t[0], "a movement of tomorrow is spoken of: %s" % [t])
	var q: Dictionary = m.story.nests.body("makima")
	q.fig.clip = "tomorrow"
	for i in 10:
		m.tick(.05, false)
	q.fig.take("paperbird")
	q.fig.halt()
	ok(q.fig.still_to == 1., "and with something in hand it keeps its place")
	q.fig.clip = ""
	ok(q.fig.tool_k == "" and not q.fig.still, "and puts it down")
	C.erase("tomorrow")
	why = Cast.read(Cast.rows.filter(func(r): return r.id != "guest26"))
	ok(Cast.ids() == who, "and is gone again")
	# who has what
	var has := {"개별 원고 있음" = [], "공용으로 가능" = [], "눈인사만" = [], "조건 부족으로 닫힘" = [], "작가 검토 필요" = []}
	for w in who:
		for k in ["repeat", "later", "gone", "go", "rain", "stop", "do"]:
			if not Spare.words(w).has(k):
				has["작가 검토 필요"].append("%s: %s" % [w, k])
		for d in Spare.words(w).get("deeds", []):
			has["개별 원고 있음" if d.has("mid") else "작가 검토 필요"].append(w + "." + d.id)
			if not d.has("after"):
				has["조건 부족으로 닫힘"].append("%s.%s: 끝난 뒤의 말" % [w, d.id])
			if d.has("ask"):
				ok(d.has("so") and d.has("won") and d.again.size() in [1, 2], "%s.%s: a yes, what comes of it, and what is left of it" % [w, d.id])
				ok(not d.won in d.so and not d.won in d.again, "%s.%s: each of them says something else" % [w, d.id])
		var all_: Array = Spare.ALL.any.map(func(d): return "any." + d.id) + Spare.open_clips().map(func(k): return "free." + k)
		for k in all_:
			has["공용으로 가능" if Spare.speech(w) and Spare.ALL.common.has(k) else "눈인사만" if Spare.speech(w) == "" and not Spare.words(w).has("do") else "공용으로 가능"].append(w + " " + k)
			if not Spare.ALL.common.has(k):
				has["작가 검토 필요"].append("공용 말: " + k) if not "공용 말: " + k in has["작가 검토 필요"] else null
	for k in has:
		print("  %s: %d" % [k, has[k].size()])
		if "list" in OS.get_cmdline_user_args() or k in ["작가 검토 필요", "조건 부족으로 닫힘"]:
			for x in has[k]:
				print("     ", x)
	ok(has["개별 원고 있음"].size() == 100 and has["작가 검토 필요"].is_empty(), "something has still to be written")
	# every line fits the page and says nothing of school or children
	var n := 0
	for w in who:
		for d in Spare.words(w).deeds:
			for s in [d.mid, d.get("after", ""), d.get("won", "")] + d.get("so", []) + d.get("again", []):
				n += 1
				ok(s.length() <= 62 and not "{" in s and not s.contains("아이들") and not s.contains("학교"), "%s.%s: %s" % [w, d.id, s])
	print("  %d lines read" % n)
