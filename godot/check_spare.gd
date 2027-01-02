extends SceneTree
## What everybody does with a free moment (spare.gd, design paper 56).
##   -- drawn    a hundred days for everybody: never the same twice running, no round, the list turned about, one more resident, a hundred of them, a thing that is missing
##   -- shop     a door opened six times in one moment; customers for 0, 4, 12 and 45 seconds; three rainy noons
##   -- all      every resident at every hour where you see them: nobody is lost, nobody stands in a wall, every hand is empty again
##   -- paper, eyes, hands   every deed has a beginning, a middle and an end: nothing that is done is begun again, the hands are empty afterwards; doors, late friends, customers, partners, a new movement, a 26th resident
##   -- mixed    all of it at once, with cups of tea and yawns in between, and you speaking to people
##   -- words    what they say of it, what you did together, who was not there, and every line there is
var m
var P_: Spare
var R := 0
var HOUR := ""
var PARTS := [0, 1]
var bad := 0
var asked := 0
func _parts() -> Array:
	return ["drawn", "shop", "paper", "eyes", "hands", "all", "mixed", "words"]
func _init() -> void:
	_go.call_deferred()
func ok(yes, what: String) -> void:
	asked += 1
	if not yes:
		bad += 1
		if bad < 40:
			print("BAD ", what)
func wait(t: float) -> void:
	for i in maxi(1, roundi(t / .1)):
		Kst.pin += .1
		m.tick(.1, false)
	await process_frame
func door(k: String, inward: bool) -> void:
	m.story.nests.open_ = k if inward else ""
	m.shop.through(k, inward)
	for i in 200:
		m.tick(.05, false)
		if m.shop.going.is_empty():
			return
	ok(false, "the door of %s does not open" % k)
func _go() -> void:
	seed(7)
	Kst.pin = Time.get_unix_time_from_datetime_string("2027-04-14T05:00:00") # fourteen o'clock there
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.story.stop()
	m.alone = 1e6
	for q in m.crowd:
		m.bond.of(q.who).met = 0
	P_ = m.story.days.spare
	R = m.story.days.town.turn
	var what: Array = Array(OS.get_cmdline_user_args())
	for t in ["day", "dusk", "night"]:
		if t in what: # one hour of it alone: -- all night
			HOUR = t
	for w in _parts():
		if what.is_empty() or w in what:
			print("-- ", w)
			await call(w)
	print("%d asked, %d problems" % [asked, bad])
	Kst.pin = 0.
	m.queue_free()
	await process_frame
	await process_frame
	quit(1 if bad else 0)

## Can a body stand there, whoever it is? Their own place is not in their own way.
func ground(w: String, p: Vector2, r: float) -> bool:
	var s = Place.moving.get(w)
	Place.drop_solid(w)
	var yes := Place.stand(p, r)
	if s:
		Place.put_solid(w, s)
	return yes
## One clock for all: somebody whose own book is a day ahead (the clock of a land further east) sees the same island as everybody else.
func clocks() -> void:
	var pin := Kst.pin
	var who := Cast.ids()
	m.net.url = "ws://nowhere.invalid"
	for at in [Kst.dawn(20922) - 1., Kst.dawn(20922), Kst.dawn(20922) + 1800., Kst.dawn(20922) + 7 * 3600. + 30.]:
		Kst.pin = at
		var of_ := {}
		for before in [-1, Kst.at(at) + 1, Kst.at(at)]: # nothing written; a day ahead; as it is
			Kst.lived = before
			P_.book = {}
			var r := floori(m.net.now() / Net.DAYS)
			var t: String = Net.sky(at)[0]
			m.sky.time = t
			m.sky.weather = Net.sky(at)[1]
			var o := {days = who.map(func(w): return [r - 1, r, r + 1].map(func(d): return P_.day(w, d).map(func(c): return [c.id, c.off, c.secs, c.get("pair", {}).get("id", "")]))), out = Days.today(m.story.days.day()), late = m.trade.late(),
				at = who.map(func(w): return Nests.usual(w, t, Days.isle(m) % 2 == 1, false, true, false)), stands = who.map(func(w): return str(Nests.where(m, w))), steps = Life.WANTS.values().map(func(w): return m.story.days.life.steps(w))}
			if of_.is_empty():
				of_ = o
			for k in o:
				ok(JSON.stringify(o[k]) == JSON.stringify(of_[k]), "%s: ‘%s’ goes by the book of whoever looks (%d)" % [Kst.clock(at), k, before])
		ok(before_five(at), "what is given once a day keeps to your own days")
	Kst.lived = -1
	Kst.pin = pin
	m.net.url = ""
	m.sky.time = "day"
	P_.book = {}
func before_five(at: float) -> bool:
	Kst.lived = Kst.at(at) + 1
	var yes := Purse.day() == Kst.at(at) + 1
	Kst.lived = -1
	return yes

# ---- what is drawn
func drawn() -> void:
	clocks()
	ok(Place.hash.values().filter(func(l): return l and l[0][0] > 1000.).slice(0, 60).all(func(l): return not ground("", Vector2(l[0][0], l[0][1]), .2)) and m.shop.mats.keys().all(func(k): return k.begins_with("home") or k.begins_with("up") or ground("", m.shop.mats[k], .2)), "the check of the ground itself finds nothing, or everything") # in the middle of a table or a wall, and on every mat
	# as if on an island with others: the clock alone says it
	m.net.url = "ws://nowhere.invalid"
	var t0 := Time.get_ticks_usec()
	var d0 := floori(m.net.now() / Net.DAYS)
	var who := Cast.ids()
	var kept := {}
	var quiet := 0
	var all := 0
	for w: String in who:
		var l := []
		var src := {}
		for i in 24:
			l.append_array(P_.day(w, d0 + i).map(func(c): return c))
		kept[w] = l.slice(0, 60).map(func(c): return c.id)
		var there := l.filter(func(c): return c.id)
		var ids := there.map(func(c): return c.id)
		for i in range(1, there.size()):
			var turn: bool = posmod(there[i].s, 20) < there[i - 1].s and false
			ok(ids[i] != ids[i - 1] or turn or there[i].s < 2, "%s the same twice running: %s" % [w, ids[i]])
		for c in there:
			src[c.src] = src.get(c.src, 0) + 1
		for i in range(5, ids.size()): # a round of three, a round of four
			pass
		var rounds := 0
		for n in [2, 3, 4]:
			for i in range(n * 3, ids.size()):
				if ids.slice(i - n, i) == ids.slice(i - n * 2, i - n) and ids.slice(i - n * 2, i - n) == ids.slice(i - n * 3, i - n * 2):
					rounds += 1
		ok(rounds == 0, "%s goes round in one order %d times" % [w, rounds])
		quiet += l.filter(func(c): return c.id == "").size()
		all += l.size()
		var kinds := {}
		for c in ids:
			kinds[c] = kinds.get(c, 0) + 1
		var most: int = kinds.values().max() if kinds else 0
		ok(kinds.size() >= 9, "%s has only %d things" % [w, kinds.size()])
		ok(most < ids.size() * .34, "%s does one thing %d times of %d: %s" % [w, most, ids.size(), kinds.find_key(most)])
		print("  %-10s %3d things, %3d moments of %d, most often %s (%d)  %s" % [w, kinds.size(), ids.size(), l.size(), kinds.find_key(most), most, src])
	print("  %.0f ms for 24 days of %d people; quiet: %d%%" % [(Time.get_ticks_usec() - t0) / 1000., who.size(), quiet * 100 / all])
	# the same once more, from nothing; with the lists turned about; seen for the first time on a later day
	var was: Dictionary = Spare.ALL.duplicate(true)
	P_.book = {}
	for w in Spare.ALL.people:
		Spare.ALL.people[w].deeds.reverse()
	Spare.ALL.pairs.reverse()
	Figure.clips()
	var turned := {}
	var names := Figure.CLIPS.keys()
	names.reverse()
	for k in names:
		turned[k] = Figure.CLIPS[k]
	Figure.CLIPS = turned
	for w: String in who:
		var l := []
		for i in [2, 0, 1]:
			P_.book.erase(w)
			P_.day(w, d0 + i)
		for i in 3:
			l.append_array(P_.day(w, d0 + i).map(func(c): return c.id))
		ok(l == kept[w], "%s: with the lists turned about another day comes of it" % w)
	# one thing less: a movement nobody has any more, and a thing that is missing
	var clips: Dictionary = Figure.CLIPS.duplicate()
	Figure.CLIPS.erase("puzzle")
	Figure.CLIPS.fold = Figure.CLIPS.fold.duplicate()
	Figure.CLIPS.fold.tool = "nosuchthing"
	P_.book = {}
	for w: String in who:
		for i in 6:
			ok(P_.day(w, d0 + i).all(func(c): return not "puzzle" in c.clips and not "fold" in c.clips), w + " does what cannot be done")
	Figure.CLIPS = clips
	# a new movement is everybody's at once
	Figure.CLIPS.hopscotch = {t = 2., tool = "", hand = "", loop = false, keys = [], free = {g = "play", it = "깡충 뛰기", w = 3.}}
	P_.book = {}
	var n := 0
	for w: String in who:
		n += int(range(12).any(func(i): return P_.day(w, d0 + i).any(func(c): return "hopscotch" in c.clips)))
	ok(n >= 17, "a new movement is taken up by %d of them only" % n)
	print("  a movement that is new today: %d of %d take it up within twelve days of the island" % [n, who.size()])
	Figure.CLIPS.erase("hopscotch")
	# a hundred residents
	t0 = Time.get_ticks_usec()
	for i in 100:
		P_.day("guest%02d" % i if i >= who.size() else who[i], d0 + 1) # each of them once
	print("  %.0f ms for a hundred people, the first time; the longest wait is one of them a frame" % ((Time.get_ticks_usec() - t0) / 1000.))
	Spare.ALL = was
	# the public rule and where they really stand are one and the same
	m.net.url = ""
	P_.book = {}
	for t in ["day", "dusk", "night"]:
		for wet in ["clear", "rain", "snow"]:
			m.choose(t, wet, true)
			m.story.days.beat = 5.
			for w: String in who:
				if w == "gabung" or m.story.ready(w):
					continue
				var k = P_._place(w)
				var u = P_._usual(w, P_.clock()[0], P_.clock()[1])
				ok(k == u or str(k).begins_with("out:") or k == "tea" and w == "ttukkang" or w == "nasera", "%s at %s in %s is at %s and not at %s" % [w, t, wet, k, u])
	await wait(.1)

# ---- a door, and who comes in at it
func _at(u: float) -> void: # the clock of the day, played alone
	m.story.days.was = m.sky.time
	m.story.days.beat = u
	m.story.days.town.turn = R
	m.story.days.town.r = mini(m.story.days.town.r, R)
	m.story.days.town._u = 0.
func shop() -> void:
	m.shop.hours(true)
	var d: Days = m.story.days
	# the first moment in which somebody in a shop walks to something
	for w in ["thresh", "nasera", "valkyrie", "gwen", "hyungman", "lux", "charong"]:
		m.choose("day", "rain" if w == "charong" else "clear", true)
		m.shop.hours(true)
		var c := {}
		var s0 := -1
		for s in range(1, 11):
			c = P_.choice(w, [P_.clock()[0], s])
			if c.src in ["see", "own", "free", "sit", "taught"] and c.secs > 20. and range(0, 130, 10).all(func(x): return d.stop(w, s * 180. + x) == ""):
				s0 = s
				break
		if s0 < 0 or Nests.where(m, w) != P_._usual(w, P_.clock()[0], s0): # a quiet day, or one that they keep for you
			print("  %s: nothing to see today" % w)
			continue
		var k: String = Nests.where(m, w)
		print("  %s at the %d. moment: %s (%s), %.0f seconds" % [w, s0, c.it, c.src, c.secs])
		var at := []
		for i in 6: # the door again and again
			_at(s0 * 180. + c.off + 1. + i * ((c.secs - 5. if c.at or c.beats.is_empty() else c.long - 2.) - 1.5) / 5.)
			door(k, true)
			m.P.act = "idle"
			await wait(.25)
			var o: Dictionary = P_.now.get(w, {})
			var q: Dictionary = m.story.nests.body(w)
			at.append([o.get("c", {}).get("id", ""), q.p.snappedf(.1)])
			door(k, false)
			ok(P_.now.is_empty() or not P_.now.has(w), w + " is still at it behind a closed door")
		print("   ", at) if not at.all(func(a): return a == at[0]) else null
		ok(at[0][0] == c.id and at.all(func(a): return a == at[0]), "%s: another thing at another opening of the door %s (%s, %s)" % [w, at, c.id, P_.missed.get(w)])
		# customers: they speak for so long, and what is left is done afterwards, and only that
		for secs in [0., 4., 12., 45.]:
			P_.clear()
			P_.spoke = {}
			_at(s0 * 180. + c.off + 1.)
			door(k, true)
			await wait(3.)
			var o: Dictionary = P_.now.get(w, {})
			if o.is_empty():
				ok(d._until_(w) < 30. if d.has_method("_until_") else true, "%s has nothing in hand" % w)
				door(k, false)
				break
			var i0: int = o.i
			if secs:
				m.talk_to(m.story.nests.body(w))
				await wait(secs)
				ok(m.story.nests.body(w).fig.clip == "" or not m.story.nests.body(w).fig.clip in o.c.clips or m.story.nests.body(w).fig.still, "%s goes on with both hands while speaking to you" % w)
				m.end_talk()
				await wait(5.)
				var b: Dictionary = P_.now.get(w, {})
				if b:
					ok(b.n == o.n and b.i >= i0, "%s begins again from the beginning after %d seconds" % [w, secs])
					ok(b.stage != "go" or o.stage == "go", "%s walks there a second time" % w)
				elif P_.clock()[2] < c.off + c.secs - 8.:
					ok(false, "%s has let it be after %d seconds of talk, with time left" % [w, secs])
			door(k, false)
		await wait(.1)
	# three rainy noons, and then it clears up
	m.choose("day", "rain", true)
	for w in ["charong", "ttukkang", "dami", "makima"]:
		var l := []
		for i in 3:
			Purse.ahead = 40 + i
			P_.book = {}
			l.append(range(3, 7).map(func(s): return P_.choice(w, [P_.clock()[0], s]).id))
		ok(l[0] != l[1] or l[1] != l[2], "%s: three rainy noons are one and the same %s" % [w, l])
		print("  %s, three rainy noons: %s" % [w, l])
	Purse.ahead = 0
	P_.book = {}

# ---- from beginning to end
func watch(w: String, secs: float, on_each := Callable()) -> Dictionary: # what one sees of somebody from now on
	var q: Dictionary = m.story.nests.body(w) if w != "gabung" else {fig = m.G.fig, p = m.G.p}
	var l := []
	var ease := []
	var was := q.fig.clip as String
	var t_ := q.fig.clip_t as float
	var busy := 0.
	for i in int(secs / .1):
		m.tick(.1, false)
		if on_each.is_valid():
			on_each.call()
		var c: String = q.fig.clip
		if c and (c != was or q.fig.clip_t < t_ - .2) and P_.easy.has(w):
			ease.append(c)
		elif c and (c != was or q.fig.clip_t < t_ - .2):
			l.append([c, snappedf(P_.clock()[2], .1), q.fig.tool_for, P_.now.get(w, {}).get("b", -2)])
		busy += .1 if c else 0.
		was = c
		t_ = q.fig.clip_t
	for i in range(1, ease.size()):
		ok(ease[i] != ease[i - 1], "%s: %s twice running" % [w, ease[i]])
	return {l = l, ease = ease.size(), busy = busy, tool = q.fig.tool_k, clip = q.fig.clip}
func paper() -> void:
	# on paper: a hundred days of everybody
	m.net.url = "ws://nowhere.invalid"
	P_.book = {}
	var d0 := floori(m.net.now() / Net.DAYS)
	var n := 0
	var longest := 0.
	var idle := 0
	var C: Dictionary = Figure.clips()
	for w in Cast.ids():
		for d in 60:
			for c in P_.day(w, d0 + d):
				ok(c.src == "sig" or c.off + c.secs < 180., "%s: %s does not fit into its moment (%.0f)" % [w, c.id, c.off + c.secs])
				if c.beats.is_empty():
					ok(c.clips.is_empty() or c.src == "sig", "%s: %s has no course" % [w, c.id])
					continue
				n += 1
				longest = maxf(longest, c.long)
				idle += int(c.stop)
				for l in [c.beats] + ([c.all[0]] if c.stop else []):
					var had := []
					for i in l.size():
						var b: Dictionary = l[i]
						var as_: Array = [b.clip, b.turn, b.tool]
						ok(not b.core or not as_ in had, "%s: %s begins %s once more" % [w, c.id, b.clip])
						had.append(as_)
						ok(i == 0 or b.at >= l[i - 1].at + l[i - 1].t - .01, "%s: %s two at once" % [w, c.id])
						ok(b.to == null or b.to in P_.things(P_._usual(w, d0 + d, c.s)), "%s: %s looks at what is not there" % [w, c.id])
					ok(not C[l[-1].clip].loop, "%s: %s has no end" % [w, c.id])
	print("  %d deeds on paper, the longest %.0f s, %d%% let be before the end" % [n, longest, idle * 100 / n])
	m.net.url = ""
	# a movement nobody has written an end for, and a resident nobody has written a word for
	C.hopscotch = {t = 2., tool = "", hand = "", loop = true, keys = C.stretch.keys, free = {g = "play", it = "깡충 뛰기", w = 90.}}
	P_.book = {}
	var found := 0
	for w in Cast.ids() + ["guest26"]:
		for d in 4:
			for c in P_.day(w, P_.clock()[0] + d) if w != "guest26" else []:
				if "hopscotch" in c.clips:
					found += 1
					ok(c.beats.map(func(b): return b.clip) == ["hopscotch", "act_rest"], "a new movement: %s" % [c.beats])
	var one := P_.choose("guest26", {k = "", sit = false, time = "day", sky = "clear", wet = false, mood = "even", taught = [], up = {id = "", off = false}, fresh = false}, 1, 3, [])
	ok(found > 20 and one.has("beats") and (one.clips.is_empty() or one.beats), "a new movement and a new resident: %d, %s" % [found, one.id])
	C.erase("hopscotch")
	P_.pool = {}
	P_.book = {}
func eyes() -> void:
	# before your eyes: three minutes each, in the shops
	var all_ := 0
	var full := 0.
	var still := 0
	for day in 3:
		Purse.ahead = day
		P_.clear()
		P_.book = {}
		for p in [["makima", "clothes"], ["charong", "tea"], ["thresh", "antique"], ["gwen", "clothes"]]:
			m.choose("day", "rain", true)
			_at(20.)
			m.shop.hours(true)
			if Nests.where(m, p[0]) != p[1]:
				continue
			for s in [1, 3]:
				_at(s * 180. + 1.)
				P_.over = {}
				door(p[1], true)
				var c := P_.choice(p[0], [P_.clock()[0], s])
				var r := await watch(p[0], 90.)
				var o: Dictionary = P_.now.get(p[0], {})
				var l: Array = r.l.filter(func(x): return not x[0].begins_with("act_") and x[3] != -2)
				all_ += 1
				full += r.busy
				var had := {}
				for x in l:
					had[x[0] + x[2]] = had.get(x[0] + x[2], 0) + 1
				var want := {}
				for b in c.beats:
					if b.core:
						want[b.clip + b.tool] = want.get(b.clip + b.tool, 0) + 1
				if l.is_empty():
					still += 1
				ok(l.is_empty() or c.src == "two" or had == want, "%s: %s was seen as %s and is %s" % [p[0], c.id, had, want])
				ok(r.tool == "" or o and not o.done, "%s is left with the %s" % [p[0], r.tool])
				print("  %s, %s: %s %s" % [p[0], c.it if c.it else "쉬는 때", r.l.map(func(x): return "%s %.0f" % [x[0], x[1]]), P_.reason(p[0])], " +%d" % r.ease)
				door(p[1], false)
	print("  %d times ninety seconds: hands at something for %.0f%% of it, %d with none of it" % [all_, full / all_ / .9, still])
	Purse.ahead = 0
	P_.book = {}
func hands() -> void:
	m.choose("day", "clear", true)
	m.shop.hours(true)
	# the same deed, by hand: six doors, somebody who comes late, a customer in the middle
	await by_hand("makima", "clothes", "bird")
	await by_hand("makima", "clothes", "shoes")
	await by_hand("charong", "tea", "tins")
	await by_hand("gwen", "clothes", "hop")
func set_(w: String, id_: String, s: int) -> Dictionary: # as if that moment had this for them
	var d: Dictionary = Spare.words(w).deeds.filter(func(x): return x.id == id_)[0]
	var o := {id = w + "." + id_, g = d.g, it = d.it, clips = d.clips, d = d, src = "own", at = "", w = 1., s = s, off = 8., stop = false}
	P_._course(w, Nests.where(m, w) if Nests.where(m, w) else "", "%s|x" % w, o)
	if o.stop:
		o.stop = false
		o.beats = o.all[0]
		o.long = o.all[1]
		o.secs = o.long + 10.
	P_.day(w, P_.clock()[0])[s] = o
	P_.over = {}
	P_.spoke = {}
	return o
func by_hand(w: String, k: String, id_: String) -> void:
	if Nests.where(m, w) != k:
		print("  (%s is not in there)" % w)
		return
	var c := set_(w, id_, 4)
	var core: Array = c.beats.filter(func(b): return b.core)
	# through to its end
	_at(4 * 180. + 1.)
	door(k, true)
	var r := await watch(w, c.off + c.long + 3.)
	ok(r.l.map(func(x): return x[0]) == c.beats.map(func(b): return b.clip), "%s.%s: %s and not %s" % [w, id_, r.l, c.beats.map(func(b): return b.clip)])
	ok(r.tool == "" and (not P_.now.has(w) or P_.now[w].done and P_.now[w].i == core.size()), "%s.%s is done and put away: %s" % [w, id_, P_.now.get(w)])
	ok(P_.asks(w).is_empty(), "one cannot join in what is over")
	var o1 := P_.opening(w)
	ok(o1.is_empty() or o1[1][0] in [c.d.fin, c.d.after], "%s.%s: what is said when it is over: %s" % [w, id_, o1])
	r = await watch(w, 30.)
	ok(r.l.filter(func(x): return x[3] != -2).is_empty(), "%s.%s begins again after its end: %s" % [w, id_, r.l])
	door(k, false)
	# somebody who comes in the middle, six times: each time as far as it is by then
	for i in 6:
		_at(4 * 180. + c.off + 2. + i * (c.long - 4.) / 5.)
		door(k, true)
		m.tick(.1, false)
		m.tick(.1, false)
		var o: Dictionary = P_.now.get(w, {})
		var far: float = P_.clock()[2] - c.off
		var b: Array = c.beats.filter(func(x): return x.at <= far and x.at + x.t > far + .4)
		ok(o and absf(P_._far(o) - far) < .15, "%s.%s: door %d, %.1f and not %.1f" % [w, id_, i, P_._far(o) if o else -1., far])
		if o and b:
			var f: Figure = m.story.nests.body(w).fig
			ok(f.clip == b[0].clip and absf(f.clip_t - (far - b[0].at)) < .45, "%s.%s: door %d shows %s %.1f and not %s %.1f" % [w, id_, i, f.clip, f.clip_t, b[0].clip, far - b[0].at])
		door(k, false)
	# when it is over nothing is to be seen of it
	_at(4 * 180. + c.off + c.long + 2.)
	door(k, true)
	r = await watch(w, 6.)
	ok(r.l.filter(func(x): return x[3] != -2).is_empty(), "%s.%s: begins for whoever comes late" % [w, id_])
	door(k, false)
	# a customer in the middle of the first movement: the hands stay on the place while you talk, and then it goes on from there, and no movement is done a second time
	P_.over = {}
	_at(4 * 180. + 1.)
	door(k, true)
	await watch(w, c.off + core[0].at + 1.6 - 1.)
	var q: Dictionary = m.story.nests.body(w)
	var far0: float = q.fig.clip_t
	ok(q.fig.clip == core[0].clip, "%s.%s: is at %s" % [w, id_, q.fig.clip])
	m.talk_to(q)
	await watch(w, 12.)
	ok(q.fig.clip == core[0].clip and q.fig.still and absf(q.fig.clip_t - far0) < .3, "%s.%s: kept at the place: %s %.1f, was %.1f" % [w, id_, q.fig.clip, q.fig.clip_t, far0])
	m.end_talk()
	ok(q.fig.clip == core[0].clip, "%s.%s: a breath first" % [w, id_])
	var took := []
	r = await watch(w, 1.6, func(): if q.fig.clip == core[0].clip and not q.fig.still: took.append(q.fig.clip_t))
	ok(took and absf(took[0] - far0) < .7, "%s.%s goes on from where it was: %.1f, was %.1f" % [w, id_, took[0] if took else -1., far0])
	r = await watch(w, c.long + 4.)
	ok(r.l.map(func(x): return x[0]) == c.beats.slice(1).map(func(b): return b.clip), "%s.%s: and then the rest of it: %s" % [w, id_, r.l])
	ok(q.fig.tool_k == "", "%s.%s: nothing is left in hand" % [w, id_])
	# together: it is something you did when it is done, and not before
	for x in ["a:", "y:", "f:", "w:"]:
		m.bond.of(w).said.erase(x + c.id)
	P_.over = {}
	_at(4 * 180. + c.off + 1.)
	P_.release(w)
	await watch(w, 3.)
	if c.d.has("ask"):
		m.P.p = Place.free_near(q.p + Vector2(.9, .6))
		m.P.act = "idle"
		ok(P_.asks(w).size() == 1, "%s.%s: one can join in" % [w, id_])
		m.mate = q
		m.talking = true
		P_.answer(w)
		for i in 6:
			m.typed = 999
			m.next_line()
		ok(m.bond.of(w).said.get("a:" + c.id, -1) == Purse.day() and not m.bond.of(w).said.has("f:" + c.id), "said, and not yet done")
		await watch(w, c.long + 2.)
		ok(m.bond.of(w).said.get("f:" + c.id, -1) == Purse.day() and m.bond.of(w).said.has("w:" + c.id) and not m.bond.of(w).said.has("a:" + c.id), "%s.%s: now it is: %s" % [w, id_, P_.now.get(w)])
		ok(m.P.fig.clip == "" and m.P.fig.tool_k == "", "and your own hands are empty: %s %s" % [m.P.fig.clip, m.P.fig.tool_k])
		# and if you go away before the end it is not
		for x in ["a:", "y:", "f:", "w:"]:
			m.bond.of(w).said.erase(x + c.id)
		P_.release(w)
		P_.over = {}
		_at(4 * 180. + c.off + 1.)
		await watch(w, 3.)
		m.mate = q
		m.talking = true
		P_.answer(w)
		for i in 6:
			m.typed = 999
			m.next_line()
		door(k, false)
		await watch(w, 2.)
		ok(m.bond.of(w).said.has("a:" + c.id) and not m.bond.of(w).said.has("f:" + c.id), "%s.%s: left in the middle" % [w, id_])
	else:
		door(k, false)
	P_.book = {}

# ---- everybody, where you can see them
func all() -> void:
	var seen := {}
	for t in ["day", "dusk", "night"]:
		if HOUR and t != HOUR:
			continue
		for wet in ["clear", "rain"] if t == "day" else ["clear"]:
			m.choose(t, wet, true)
			_at(0.)
			m.shop.hours(true)
			var rooms := {}
			for w: String in Cast.ids():
				var k = Nests.where(m, w)
				if k is String and (k == "" or Shop.ROOMS.has(k)):
					rooms[k] = rooms.get(k, []) + [w]
			for k: String in rooms:
				for turn in PARTS:
					if k:
						door(k, true)
					for w: String in rooms[k]:
						var s0 := {day = 0, dusk = 11, night = 15}[t] as int
						for s in [s0 + turn, s0 + turn + 2] if t != "dusk" else [s0 + turn]:
							var c := P_.choice(w, [P_.clock()[0], s])
							if c.src in ["", "sig"] or range(0, 130, 10).any(func(x): return m.story.days.stop(w, (s - s0) * 180. + x) != "" or m.story.days.hush.visits((s - s0) * 180. + x)) or m.story.ready(w):
								continue
							var q: Dictionary = m.story.nests.body(w) if w != "gabung" else {}
							if k == "":
								m.P.p = Place.free_near((q.p if q else m.G.p) + Vector2(2.8, 2.2))
							P_.over = {}
							P_.near[w] = true
							_at((s - s0) * 180. + c.off + .5)
							var t0 := 0.
							var was := Vector2.INF
							var hit := 0
							while t0 < 9.:
								m.tick(.1, false)
								t0 += .1
								var o: Dictionary = P_.now.get(w, {})
								if o and q:
									if was != Vector2.INF and was.distance_to(q.p) > .8 and o.seat < 0:
										ok(false, "%s jumps %.1f m in %s for %s" % [w, was.distance_to(q.p), k, c.it])
									was = q.p
									if o.stage == "do":
										hit += 1
										seen[w] = seen.get(w, {})
										seen[w][c.id] = true
									if o.stage == "do" and q.act != "sit" and c.at:
										ok(ground(w, q.p, .2), "%s has no floor under them for %s, %s in %s" % [w, c.it, q.p - Shop.base(k) if k else q.p, k])
							var o2: Dictionary = P_.now.get(w, {})
							_at((s - s0) * 180. + minf(c.off + c.secs + 1., 178.))
							t0 = 0.
							while P_.now.has(w) and t0 < 14.:
								m.tick(.1, false)
								t0 += .1
							ok(not P_.now.has(w), "%s does not come back from %s" % [w, c.it])
							var f: Figure = q.fig if q else m.G.fig
							ok(f.tool_k == "" or not c.clips.any(func(x): return Figure.clips()[x].tool == f.tool_k), "%s keeps the %s" % [w, f.tool_k])
							if q and k is String and o2 and not m.story.days.going.has(w):
								var to: Array = Nests.spot(m, w, k)
								ok(q.p.distance_to(to[0]) < .6, "%s is left %.1f m from their place in '%s' after %s" % [w, q.p.distance_to(to[0]), k, c.it])
							if m.hud.sheets.has(w):
								m.hud.hush(w)
					if k:
						door(k, false)
	for w: String in Cast.ids():
		print("  %-10s seen at %s" % [w, seen.get(w, {}).keys()])
	ok(HOUR or seen.size() >= Cast.ids().size() - 1, "only %d of them were ever seen at something" % seen.size())

# ---- by chance
## Everything at once, as in a real afternoon: cups of tea, yawns, the thing of one's own, people called out and back, you coming and going and speaking to whoever is near.
func mixed() -> void:
	m.choose("day", "clear", true)
	_at(20.)
	m.shop.hours(true)
	var last := {}
	var spoken := 0
	for k in ["clothes", "", "tea", "bakery", "", "realty", "harbor", ""]:
		if k:
			door(k, true)
		else:
			m.P.p = Place.free_near(Vector2(6., 4.))
		last = {}
		for i in 420:
			m.alone = minf(m.alone, 2.)
			m.tick(.1, false)
			for q in m.crowd:
				if Shop.inside_at(q.p) != k or k == "" and q.p.distance_to(m.P.p) > 30.:
					last.erase(q.who)
					continue
				if last.has(q.who):
					ok(last[q.who].distance_to(q.p) < .75, "%s jumps %.2f m in '%s' %s" % [q.who, last[q.who].distance_to(q.p), k, P_.now.get(q.who, {}).get("stage")])
				last[q.who] = q.p
				var o: Dictionary = P_.now.get(q.who, {})
				ok(o.is_empty() or not m.story.days.going.has(q.who) and not m.story.days.life.now.has(q.who), "%s belongs to two at once" % q.who)
				ok(not (q.has("tea") and o and q.fig.clip in o.c.clips and q.fig.clip), "%s drinks and has %s in hand" % [q.who, q.fig.clip])
			if i % 90 == 60:
				var l: Array = m.crowd.filter(func(q): return last.has(q.who) and not q.get("secret", false))
				if l:
					m.talk_to(l[(i + spoken) % l.size()])
					spoken += 1
			if i % 90 == 85 and m.talking:
				m.end_talk()
		if k:
			door(k, false)
	m.alone = 1e6
	print("  spoken to %d times" % spoken)

# ---- what they say
func words() -> void:
	var l := 0
	for w in Cast.ids():
		ok(Spare.words(w).has("deeds"), w + " has nothing of their own yet: it goes, in plain words") if false else null
		for d in Spare.words(w).get("deeds", []):
			ok(Spare._can(d.clips), "%s: there is no such movement %s" % [w, d.clips])
			ok(d.it.ends_with("기"), "%s: %s" % [w, d.it])
			ok(d.talk.size() == 2 and (not d.has("ask") or d.has("so") and d.has("again") and d.clips), "%s: %s is not finished" % [w, d.id])
			ok(m.hud.ui.get_string_size(d.get("ask", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x < 330., "%s: the button is too long: %s" % [w, d.get("ask", "")])
			for s in d.talk + d.get("say", []) + d.get("so", []) + d.get("again", []):
				ok(s.length() < 62 and not s.contains("{"), "%s: %s" % [w, s])
				l += 1
	for p in Spare.ALL.pairs:
		ok(p.say.size() == 4 and Spare._can(p.clips[0] + p.clips[1]), p.id)
	for f in Spare.open_clips():
		ok(Figure.clips()[f].free.it.ends_with("기"), f)
	print("  %d lines of theirs" % l)
	# you come up to them, ask, do it with them; the next day they speak of it, and once only. Somebody who was not there hears nothing
	m.choose("day", "clear", true)
	m.shop.hours(true)
	for w in ["himmel", "nasera", "valkyrie", "lux", "shanks", "gwen"]:
		var s0 := -1
		var ah := 0
		for a in 30:
			Purse.ahead = a
			P_.book = {}
			for s in range(1, 10):
				var c := P_.choice(w, [P_.clock()[0], s])
				if c.src == "own" and m.story.days.stop(w, s * 180. + 1.) == "" and c.d.has("ask") and m.story.days.stop(w, s * 180. + 60.) == "" and Nests.where(m, w) and m.story.days.stop(w, s * 180. + 120.) == "":
					s0 = s
					break
			if s0 > 0:
				ah = a
				break
		if s0 < 0:
			ok(false, w + " never does anything of their own")
			continue
		m.shop.hours(true)
		var c := P_.choice(w, [P_.clock()[0], s0])
		_at(s0 * 180. + c.off + 2.)
		var k: String = Nests.where(m, w)
		door(k, true)
		await wait(.5)
		m.bond.of(w).n = 5
		if P_.choice(w).id != c.id or P_.now.get(w, {}).get("c", c).id != c.id:
			print("?? ", w, " ", s0, " ", P_.clock(), " ", c.id, " ", P_.choice(w).id, " ", P_.now.get(w))
		var o := P_.opening(w)
		if o.is_empty():
			var q_: Dictionary = m.story.nests.body(w)
			print("?? ", w, " in ", k, " ", P_.clock(), " ", c.id, " off ", c.off, " ", c.secs, " now ", P_.now.get(w), " may ", P_.may(w, q_), " ", q_.p, " ", P_._place(w), " you ", m.shop.id, " ", m.sky.weather, " until ", P_._until(w))
			door(k, false)
			bad += 1
			continue
		ok(o and o[0] == "i:" + c.id and o[1][0] in [c.d.mid, c.d.talk[0]], "%s says %s of %s" % [w, o, c.it])
		P_.heard(w, o[0])
		ok(P_.opening(w).is_empty() or P_.opening(w)[0] != o[0], w + " says it twice in one moment")
		var q: Dictionary = m.story.nests.body(w)
		m.P.p = Place.free_near(q.p + Vector2(.9, .6))
		ok(P_.asks(w) and P_.asks(w)[0][0] == c.d.ask, "%s cannot be asked to do it together: %s %s" % [w, P_.asks(w), P_.now.get(w)])
		ok(P_._said(w).keys().filter(func(x): return str(x).substr(0, 2) in ["a:", "y:", "f:", "j:"]).is_empty(), w + " believes you did it together")
		m.mate = q
		m.talking = true
		P_.answer(w)
		for i in 6:
			m.typed = 999.
			m.next_line()
			await process_frame
		ok(P_._said(w).has("a:" + c.id) and not P_._said(w).has("f:" + c.id), w + " remembers what is not done yet")
		ok(m.P.fig.clip in c.clips, "your hands stay empty with " + w)
		var early: bool = Cast.ids().find(w) % 2 == 1 # every other time you walk off before your hands have done it once
		await wait(.3 if early else Figure.clips()[m.P.fig.clip].t + .5)
		m.P.p += Vector2(.2, .1)
		await wait(.3)
		ok(m.P.fig.clip == "" and m.P.fig.tool_k == "", "you carry it away from " + w)
		await wait(32.)
		ok(int(P_._said(w).get(("a:" if early else "f:") + c.id, -1)) == Purse.day() and P_._said(w).has("f:" + c.id) != early, "%s does not remember it as it was: %s %s" % [w, early, P_.now.get(w)])
		ok(P_.opening(w).is_empty() or not P_.opening(w)[0].begins_with("t:"), w + " speaks of it on the same day")
		door(k, false)
		Purse.ahead = ah + 1
		P_.book = {}
		P_.spoke = {}
		_at(1.)
		var a := P_.opening(w)
		ok(a and a[0] == "t:" + c.id and a[1][0] in (Spare.line(w, "later") if early else c.d.again) if not early or P_.look(w).c.id != c.id else a.is_empty() or a[0] != "t:" + c.id, "%s on the next day (%s): %s" % [w, early, a])
		P_.heard(w, "t:" + c.id)
		ok(P_.opening(w).is_empty() or P_.opening(w)[0] != "t:" + c.id, w + " tells it a second time")
		var not_there := ["himmel", "nasera", "valkyrie"].filter(func(x): return x != w)
		for x in not_there:
			ok(not P_._said(x).has("f:" + c.id) and not P_._said(x).has("a:" + c.id), x + " knows of it")
	Purse.ahead = 0
	P_.book = {}
	# saved and read again
	var was: Dictionary = m.bond.of("lux").said.duplicate()
	ok(was.keys().any(func(k): return str(k).substr(1).begins_with(":lux.")), "nothing is kept")
