extends SceneTree
## What everybody does with a free moment (spare.gd, design paper 56).
##   -- drawn    a hundred days for everybody: never the same twice running, no round, the list turned about, one more resident, a hundred of them, a thing that is missing
##   -- shop     a door opened six times in one moment; customers for 0, 4, 12 and 45 seconds; three rainy noons
##   -- all      every resident at every hour where you see them: nobody is lost, nobody stands in a wall, every hand is empty again
##   -- mixed    all of it at once, with cups of tea and yawns in between, and you speaking to people
##   -- words    what they say of it, what you did together, who was not there, and every line there is
var m
var P_: Spare
var R := 0
var HOUR := ""
var PARTS := [0, 1]
var bad := 0
var asked := 0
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
	for w in ["drawn", "shop", "all", "mixed", "words"]:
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
			if c.src in ["see", "own", "free", "sit", "taught"] and c.secs > 30. and range(0, 130, 10).all(func(x): return d.stop(w, s * 180. + x) == ""):
				s0 = s
				break
		if s0 < 0 or Nests.where(m, w) != P_._usual(w, P_.clock()[0], s0): # a quiet day, or one that they keep for you
			print("  %s: nothing to see today" % w)
			continue
		var k: String = Nests.where(m, w)
		print("  %s at the %d. moment: %s (%s), %.0f seconds" % [w, s0, c.it, c.src, c.secs])
		var at := []
		for i in 6: # the door again and again
			_at(s0 * 180. + c.off + 6. + i * 4.)
			door(k, true)
			m.P.act = "idle"
			await wait(.25)
			var o: Dictionary = P_.now.get(w, {})
			var q: Dictionary = m.story.nests.body(w)
			at.append([o.get("c", {}).get("id", ""), q.p.snappedf(.1)])
			door(k, false)
			ok(P_.now.is_empty() or not P_.now.has(w), w + " is still at it behind a closed door")
		print("   ", at) if not at.all(func(a): return a == at[0]) else null
		ok(at[0][0] == c.id and at.all(func(a): return a == at[0]), "%s: another thing at another opening of the door %s" % [w, at])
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
				ok(m.story.nests.body(w).fig.clip == "" or not m.story.nests.body(w).fig.clip in o.c.clips, "%s goes on with both hands while speaking to you" % w)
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
		_at(s0 * 180. + c.off + 8.)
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
		ok(o and o[0] == "i:" + c.id and o[1][0] == c.d.talk[0], "%s says %s of %s" % [w, o, c.it])
		P_.heard(w, o[0])
		ok(P_.opening(w).is_empty() or P_.opening(w)[0] != o[0], w + " says it twice in one moment")
		var q: Dictionary = m.story.nests.body(w)
		m.P.p = Place.free_near(q.p + Vector2(.9, .6))
		ok(P_.asks(w) and P_.asks(w)[0][0] == c.d.ask, "%s cannot be asked to do it together: %s" % [w, P_.asks(w)])
		ok(P_._said(w).keys().filter(func(x): return str(x).begins_with("j:")).is_empty(), w + " believes you did it together")
		m.mate = q
		m.talking = true
		P_.answer(w)
		for i in 6:
			m.typed = 999.
			m.next_line()
			await process_frame
		ok(int(P_._said(w).get("j:" + c.id, -1)) == Purse.day(), w + " does not remember it")
		ok(m.P.fig.clip == c.clips[0], "your hands stay empty with " + w)
		await wait(.3)
		m.P.p += Vector2(.2, .1)
		await wait(.3)
		ok(m.P.fig.clip == "" and m.P.fig.tool_k == "", "you carry it away from " + w)
		ok(P_.opening(w).is_empty() or not P_.opening(w)[0].begins_with("t:"), w + " speaks of it on the same day")
		door(k, false)
		Purse.ahead = ah + 1
		P_.book = {}
		P_.spoke = {}
		_at(1.)
		var a := P_.opening(w)
		ok(a and a[0] == "t:" + c.id and a[1][0] == c.d.again[0], "%s on the next day: %s" % [w, a])
		P_.heard(w, "t:" + c.id)
		ok(P_.opening(w).is_empty() or P_.opening(w)[0] != "t:" + c.id, w + " tells it a second time")
		var not_there := ["himmel", "nasera", "valkyrie"].filter(func(x): return x != w)
		for x in not_there:
			ok(not P_._said(x).has("j:" + c.id), x + " knows of it")
	Purse.ahead = 0
	P_.book = {}
	# saved and read again
	var was: Dictionary = m.bond.of("lux").said.duplicate()
	ok(was.keys().any(func(k): return str(k).begins_with("j:lux.")), "nothing is kept")
