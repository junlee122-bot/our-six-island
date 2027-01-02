extends SceneTree
## What the residents have between themselves (town.gd): who asks whom, that it follows from what has been, that it is written only when they really stood there,
## and the nine chapters of the first three stories, one a day, with what is left of them.
##   godot --headless --path godot --script check_across.gd      (-- plan, meet, nobody, tales, hand, page, late or same: one part of it)
var bad := 0
var asked := 0
var m: Node3D
var d: Days
var t: Town
var heard := [] # everything said aloud
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func seoul(month: int, day: int, hour := 12) -> float:
	return Time.get_unix_time_from_datetime_dict({year = 2027, month = month, day = day, hour = hour, minute = 0, second = 0}) - 9. * 3600.
func start(who := "dowon") -> void:
	if m:
		m.queue_free()
		await process_frame
		await process_frame
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.set_process(false)
	m.become(who)
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	d = m.story.days
	t = d.town
	m._process(.05)
func at(p: Vector2) -> void:
	m.go(p)
	m.P.p = p
	m.P.act = "idle"
	m.shop.going = {}
func body(w: String) -> Dictionary:
	return m.crowd.filter(func(q): return q.who == w)[0]
var last := {}
func secs(s: float, dt := .1) -> void:
	for i in int(s / dt):
		if i % 200 == 199: # what is written over their heads has to be drawn some time
			await process_frame
		Kst.pin += dt
		m.tick(dt)
		for w in m.hud.sheets:
			if is_instance_valid(m.hud.sheets[w]) and last.get(w) != m.hud.sheets[w]:
				last[w] = m.hud.sheets[w]
				heard.append([w, m.hud.sheets[w].text.replace("\n", " "), snappedf(t.u(), .1)])
func to_slot(sec := 0.) -> void: # the next round's third thing, without walking through the first two
	Kst.pin += 3600.
	d.beat = Days.LAST + .01 if d.since() > 5. else 0.
	await secs(.3)
	d.beat = Days.START[2] + sec
	d.going = {}
	await secs(.1)
func parts() -> PackedStringArray:
	return OS.get_cmdline_user_args()
func want(p: String) -> bool:
	return parts().is_empty() or p in parts()
func _go() -> void:
	seed(7)
	Kst.pin = seoul(4, 6)
	await start()
	if want("plan"):
		plan()
	if want("meet"):
		await meet()
	if want("nobody"):
		await nobody()
	if want("tales"):
		await tales()
	if want("hand"):
		await hand()
	if want("page"):
		await page()
	if want("late"):
		await late()
	if want("same"):
		await same()
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)

# ---- four hundred rounds on paper
func plan() -> void:
	ok("five stories, thirteen chapters", Town.tales.size() == 5 and Town.tales.map(func(s): return s.acts.size()) == [3, 3, 3, 2, 2])
	for s in Town.tales:
		for a in s.acts:
			ok("%s: two of its people, a place there is, four lines" % a.id, a.who.size() == 2 and a.who.all(func(w): return w in s.cast) and Town.PLACES.has(a.at) and a.lines.size() == (2 if a.id.begins_with("CF") and a.id.ends_with("2") else 4) and (a.lines + a.get("help", {}).get("lines", [])).all(func(l): return Town.FACE.has(l[2]) and (l[3] == "" or Figure.clips().has(l[3]))))
	for w in t.folk():
		var x := Cast.temper(w)
		ok(w + " has words for it", ["offer", "no", "back", "often", "with", "then"].all(func(k): return str(x.get(k, "")) != ""))
		for k in Town.PLACES:
			for i in 2:
				for from in [Days.node(w, Nests.WORK.get(w, ""))] :
					ok("a road for %s from %s to %s.%d" % [w, from, k, i], not Days.path(from, "out:@%s.%d" % [k, i]).is_empty())
	for a in Town.PLACES:
		for b in Town.PLACES:
			if a != b:
				ok("a road %s %s" % [a, b], not Days.path("out:@%s.0" % a, "out:@%s.0" % b).is_empty() and not Days.path("out:@%s.1" % a, "out:@%s.1" % b).is_empty())
	for s in Town.tales: # as if they had all been
		for a in s.acts:
			t.acts[a.id] = 0
	var no := 0
	var backs := 0
	var goes := {}
	var pairs := {}
	var shy := {}
	var n0 := t.round_()
	var us := 0
	for n in 400:
		t.turn = n0 + n
		Kst.pin += 3600.
		var p := t.plan()
		if not (p.k == "ask" and p.a != p.b and Town.PLACES.has(p.at) and p.on != p.at and not Cast.row(p.a).get("counter", false) and not Cast.row(p.b).get("counter", false)):
			ok("round %d: %s" % [n, p], false)
		if p.back:
			backs += 1
			var k := Town.pair(p.a, p.b)
			ok("who said no comes themselves: " + p.a, t.ties[k][4] == "no" and t.ties[k][3] == p.b)
			ok("and is not sent away in turn", p.yes)
			shy.erase(k)
		var same := t.plan().duplicate()
		t._for = []
		var x := Time.get_ticks_usec()
		ok("twice the same", t.plan() == same)
		us = maxi(us, Time.get_ticks_usec() - x)
		no += int(not p.yes)
		if not p.yes:
			shy[Town.pair(p.a, p.b)] = n
		for w in [p.a, p.b]:
			goes[w] = goes.get(w, 0) + 1
		pairs[Town.pair(p.a, p.b)] = pairs.get(Town.pair(p.a, p.b), 0) + 1
		t.now = [[2, p.a, p.b, "ask", "yes" if p.yes else "no"]]
	print("of 400: no %d, made up for %d, pairs %d, each %s, slowest plan %d us" % [no, backs, pairs.size(), goes, us])
	ok("some say no, but few: %d" % no, no > 40 and no < 130)
	ok("nearly all of it is made up for: %d of %d" % [backs, no], backs >= no - 4)
	ok("everybody goes out now and then: %s" % goes, goes.size() == t.folk().size() and goes.values().min() >= 8)
	ok("not always the same two: %d" % pairs.size(), pairs.size() > 45 and pairs.values().max() < 60)
	# nobody, or one, or two
	var rows: Array = Cast.rows.duplicate()
	for keep in [0, 1, 2, 3]:
		var names: Array = t.folk().slice(0, keep)
		Cast.read(rows.map(func(r): var o: Dictionary = r.duplicate(); if not r.id in names: o.counter = true; return o))
		t.turn += 1
		t._for = []
		var p := t.plan()
		ok("%d of them: %s" % [keep, p], p.is_empty() if keep < 2 else p.is_empty() or p.a in names and p.b in names)
	Cast.read(rows)
	t.ties = {}
	t.now = []
	t.acts = {}
	t._for = []

# ---- before your eyes
func none() -> void: # as if the chapters had all been long ago
	for s in Town.tales:
		for a in s.acts:
			t.acts[a.id] = 0
	t._for = []
func meet() -> void:
	await start("minseo")
	none()
	m.bond.all().clear()
	var saw := {}
	var most := 0.
	for n in 14:
		if n > 5 and saw.size() == 3: # every kind of answer has been
			break
		await process_frame
		await to_slot()
		var p := t.plan().duplicate(true)
		var before := t.tie(p.a, p.b).duplicate()
		var spot: Vector2 = Town.spot("@%s.0" % p.at)[0]
		at(Place.free_near(spot + Vector2(1.6, 1.8)))
		heard = []
		await secs(Town.LATE + 14.)
		var w := t._written()
		if w.is_empty():
			ok("round %d: %s and %s come together at %s (%s %s)" % [n, p.a, p.b, p.at, d._here(body(p.a)), d._here(body(p.b))], false)
			continue
		ok("it is written as it was: %s" % [w], w.slice(1) == [p.a, p.b, "ask", "yes" if p.yes else "no"])
		var l: Array = heard.filter(func(q): return q[0] in [p.a, p.b])
		ok("heard: %s" % [l], l.size() == (2 if p.yes else 3) and l[0][0] == p.a and l[1][0] == p.b)
		saw["back" if p.back else "yes" if p.yes else "no"] = l
		ok("the memory is as it was until this round is over", t.tie(p.a, p.b) == before)
		var on: Vector2 = Town.spot("@%s.0" % p.on)[0]
		at(Place.free_near(on + Vector2(1.6, 1.8)))
		heard = []
		await process_frame
		await secs(Town.ALONE - Town.LATE - 14.)
		ok("then %s goes on: %s" % [p.a, t.stop(p.a)], t.stop(p.a) == "@%s.0" % p.on and t.stop(p.b) == ("@%s.1" % p.on if p.yes else ""))
		if p.yes:
			ok("side by side over there: %s" % [heard], t._there(p.a, "@%s.0" % p.on) and t._there(p.b, "@%s.1" % p.on) and heard.any(func(q): return q[1] == Cast.temper(p.a)["with"]) or body(p.a).p.distance_to(on) > 0.4)
		for q in [p.a, p.b]:
			Place.drop_solid(q)
			ok("%s stands on the ground %s" % [q, body(q).p], not Place.solid(body(q).p, -.05))
		await secs(100.)
		ok("after that they go home", t.stop(p.a) == "" and t.stop(p.b) == "")
	print("seen ", saw.keys())
func nobody() -> void:
	await start("minseo")
	none()
	m.bond.all().clear()
	# nobody comes too late to see what has not been
	await to_slot(Town.LATE + 5.)
	var p := t.plan()
	await secs(60.)
	ok("who comes late finds nobody out, and nothing written", t._written().is_empty() and t.stop(p.a) == "")
	# while nobody is here
	t._fold(t.round_() + 1) # what has been is laid together, as it will be anyway
	var book := var_to_str([t.ties, t.acts, t.now])
	m.title.visible = true
	for i in 40: # the hours of forty days, and the time of day at which they would meet
		Kst.pin += 86400.
		t.turn += 24
		d.beat = Days.START[2] + 60. + i
		await secs(1.)
		t._fold(t.round_())
	m.title.visible = false
	ok("forty days with nobody here change nothing at all", var_to_str([t.ties, t.acts, t.now]) == book)
	t.now.append([2, "lux", "naru", "ask", "no"]) # and this would see it if they did
	t._fold(t.round_() + 1)
	ok("one meeting more would show", var_to_str([t.ties, t.acts, t.now]) != book)
	# called away in the middle of a road, metres from any that leads to the new place (they used to stand there until nobody looked)
	var l_ := body("lux")
	var was_: Vector2 = l_.p
	l_.p = Vector2(32.68, 10.88)
	l_.erase("node")
	d.going.clear()
	Place.drop_solid("lux")
	var go: Array = d._join(l_.p, "out:@race.1")
	ok("from beside the road they still find their way: %s" % [go], go.size() > 2 and go[0] == l_.p and range(1, 4).all(func(i): return m.story._clear(go[i - 1], go[i]) or go[i - 1].distance_to(go[i]) < .8))
	ok("nobody finds one out of the sea", d._join(Vector2(0, 190), "out:@race.1").is_empty())
	l_.p = was_
	# somebody speaks to one of them just then
	none()
	await to_slot()
	p = t.plan()
	at(Place.free_near(Town.spot("@%s.0" % p.at)[0] + Vector2(1.6, 1.8)))
	for i in 2600:
		await secs(.1)
		if t.play:
			break
	ok("they begin", not t.play.is_empty())
	m.talking = true
	m.mate = body(p.a)
	await secs(1.)
	ok("and leave off while you talk to one", t.play.is_empty() and t._written().is_empty())
	m.talking = false
	m.mate = {}
	await secs(40.)
	ok("and then it happens after all", not t._written().is_empty())

# ---- the chapters
func tales() -> void:
	Kst.pin = seoul(4, 20)
	await start("yuchan")
	m.purse.mine().erase("town")
	t.mine = ""
	var order := []
	for n in 13:
		await process_frame
		Kst.pin += 86400. - 3600. - (10800. if n else 0.)
		await to_slot()
		var p := t.plan()
		if p.get("k") != "act":
			ok("day %d has its chapter: %s" % [n, p], false)
			continue
		order.append(p.act.id)
		var far: bool = n in [5, 11] # nobody comes by
		var spot: Vector2 = Town.spot("@%s.0" % p.at)[0]
		at(Vector2(0, 12) if far else Place.free_near(spot + Vector2(1.7, 2.)))
		heard = []
		for i in 400:
			await secs(1.)
			if t._written():
				break
		var w := t._written()
		ok("%s has been, %.0f s in: %s (%s %s; 가붕 %s)" % [p.act.id, t.u(), w, d._here(body(p.b if p.a == "gabung" else p.a)), t.stop(p.a), m.G.p], w and w[4] == p.act.id)
		var l: Array = heard.filter(func(q): return q[0] in [p.a, p.b]).map(func(q): return [q[0], q[1]])
		ok("%s, all its lines in their order: %s" % [p.act.id, l], l.size() == 0 if far else l == p.act.lines.map(func(q): return [q[0], q[1]]))
		ok("it is on your page only if you were there", t.page().get("saw", {}).has(p.act.id) == not far)
		at(Vector2(0, 12))
		await secs(3.)
		var story: String = p.act.id.left(4)
		var left := ""
		for k in Town.LEFT[story]:
			if t.done(k):
				left = k
		ok("%s leaves %s" % [p.act.id, left], t.props.get(story, {}).get("id", "") == left)
		Kst.pin += 7200.
		await to_slot()
		ok("one a day", t.plan().get("k", "") != "act")
		if "gabung" in p.values():
			var by := 99. # how near he came to where his round begins, on his way back
			var back := -1.
			for i in 1200:
				await secs(.1)
				if not m.G.errand.is_empty():
					by = minf(by, m.G.p.distance_to(Days.LAP))
				elif back < 0.:
					by = minf(by, m.G.p.distance_to(Days.LAP))
					back = i * .1
			ok("가붕 comes back to his round (%.1f s, %.3f m from its beginning) and walks on" % [back, by], back >= 0. and by < 1. and m.G.errand.is_empty())
	print("order ", order)
	ok("by turns: %s" % [order], order == ["HK02.1", "HK04.1", "HK01.1", "CF12.1", "CF15.1", "HK02.2", "HK04.2", "HK01.2", "CF12.2", "CF15.2", "HK02.3", "HK04.3", "HK01.3"])
	# afterwards
	Kst.pin += 86400.
	await to_slot()
	at(Vector2(0, 12))
	await secs(3.)
	d.beat = 5.
	d.clear()
	m.shop.hours(true)
	await secs(2.)
	for s in Town.tales:
		var who: String = s.after.who
		if not s.after.has("action"): # those have had your hand already, or not
			ok(s.id + " has nothing more to ask of you", not t.helps(s.id) and t.props[s.id].id == s.id + ".1")
			ok(who + " speaks of it", t.opening(who)[1] == [s.after.ordinary])
			continue
		ok(who + " speaks of it", t.opening(who).size() == 2 and t.opening(who)[1] == [s.after.ordinary])
		var q: Dictionary = t.props[s.id]
		at(Place.free_near(q.p + Vector2(.2, 1.)))
		await secs(.2)
		var o: Array = m.nearest()
		ok("%s: %s, %s at %s" % [s.id, o, who, body(who).p], o == ["across", s.after.action])
		heard = []
		t.pressed()
		await secs(4.)
		ok("the answer: %s" % [heard], heard.any(func(h): return h[0] == who and h[1] == s.after.reply) or who == "charong" and s.after.reply in m.hud.toast.text)
		ok("once", not t.helps(s.id) and t.page().helped.has(s.id))
		await secs(2.)
		ok("and then it is only looked at: %s" % [t.offer()], t.offer() and t.offer()[1] != s.after.action)
	Kst.pin += 86400.
	for s in Town.tales.filter(func(q): return q.after.has("action")):
		ok(s.after.who + " remembers you", t.opening(s.after.who)[1] == [s.after.recall])
	ok("the others have nothing to say of it", t.opening("gwen").is_empty() and t.opening("lux").is_empty())

# ---- two who have misunderstood each other: with your hand, without it, and with you gone in the middle
func hand() -> void:
	for way in ["hand", "looks on", "leaves", "talks", "hand and goes", "hand too short"]:
		for s in Town.tales.filter(func(q): return q.id.begins_with("CF")):
			Kst.pin = seoul(4, 20)
			await start("yuchan")
			m.purse.mine().erase("town")
			t.mine = ""
			await secs(.2)
			t.acts = {}
			for k in Town.tales:
				if k.id != s.id:
					for a in k.acts:
						t.acts[a.id] = 0
			t._for = []
			Kst.pin += 86400.
			await to_slot()
			var p := t.plan()
			ok("%s is due: %s" % [s.id, p.get("act", {}).get("id")], p.get("k") == "act" and p.act.id == s.id + ".1")
			at(Vector2(0, 12))
			await secs(20., .2)
			ok("%s: how it stands before: %s" % [s.id, t.props.get(s.id, {}).get("id")], t.props.get(s.id, {}).get("id", "") == s.id + ".0")
			var it: Dictionary = t.props[s.id]
			for i in 2:
				ok("%s: room for both beside it (%.2f)" % [s.id, it.p.distance_to(Town.spot("@%s.%d" % [p.at, i])[0])], it.p.distance_to(Town.spot("@%s.%d" % [p.at, i])[0]) > .6)
			var me := Place.free_near(it.p + Vector2(.0, 1.1 if s.id == "CF15" else -1.1))
			heard = []
			at(me)
			for i in 400:
				await secs(.5)
				if t.play:
					break
			ok("they begin", not t.play.is_empty() and not t.live())
			var n := 0
			while not t.live() and n < 200:
				await secs(.1)
				n += 1
			ok("%s: they look at it and at you after two lines: %s" % [s.id, m.nearest()], t.live() and heard.size() == 2 and m.nearest() == ["across", s.acts[0].help.word])
			ok("and nothing is changed yet", t.props[s.id].id == s.id + ".0")
			var want_: Array = s.acts[0].lines
			if way.begins_with("hand"):
				t.pressed()
				ok("only once", not t.live())
				if way == "hand too short": # called away before the hand was there
					await secs(.3, .05)
					m.stop()
					m.play.job = {}
				else:
					want_ = want_.slice(0, 2) + s.acts[0].help.lines
				if way == "hand and goes": # as one walks: out of hearing before the last line
					while not m.play.job.is_empty():
						await secs(.05, .05)
					var from: Vector2 = m.P.p
					var off: Vector2 = (from - (t._where(p.a) + t._where(p.b)) * .5).normalized()
					for j in 110:
						at(from + off * float(j + 1) * .16)
						await secs(.05, .05)
			elif way == "leaves":
				at(Vector2(0, 12))
			elif way == "talks":
				m.talking = true
				m.mate = body(p.b)
				await secs(1.)
				ok("they leave off, and it is as it was", t.play.is_empty() and t._written().is_empty() and t.props[s.id].id == s.id + ".0")
				m.talking = false
				m.mate = {}
				heard = []
				for i in 120:
					await secs(.5)
					if t._written():
						break
			for i in 80:
				await secs(.5)
				if t._written():
					break
			var l: Array = heard.filter(func(q): return q[0] in [p.a, p.b]).map(func(q): return [q[0], q[1]])
			if not way in ["leaves", "hand and goes"]:
				ok("%s %s: %s" % [s.id, way, l], l == want_.map(func(q): return [q[0], q[1]]))
			ok("%s %s: for the island it is the same: %s" % [s.id, way, t._written()], t._written() and t._written()[4] == s.id + ".1" and t.acts.has(s.id + ".1"))
			ok("%s %s: your own page has your hand, or not" % [s.id, way], t.page().get("helped", {}).has(s.id) == (way in ["hand", "hand and goes"]))
			ok("%s %s: and that you saw the end of it, or not" % [s.id, way], t.page().get("saw", {}).has(s.id + ".1") == (not way in ["leaves", "hand and goes"]))
			if way == "leaves":
				await secs(1.)
			ok("and the thing stands right: %s" % t.props[s.id].id, t.props[s.id].id == s.id + ".1")
			t.acts[s.id + ".2"] = t.r
			Kst.pin += 2. * 86400.
			t.turn += 48
			await secs(.3)
			ok("remembered as it was", t.opening(s.after.who)[1] == [s.after.recall if way in ["hand", "hand and goes"] else s.after.ordinary])
# ---- on your own page
func page() -> void:
	Kst.pin = seoul(5, 3)
	await start("gangjae")
	m.purse.mine().erase("town")
	t.mine = ""
	await to_slot()
	var p := t.plan()
	at(Place.free_near(Town.spot("@%s.0" % p.at)[0] + Vector2(1.7, 2.)))
	await secs(Town.LATE)
	ok("written on it", m.purse.mine().get("town", {}).get("acts", {}).has(p.act.id) if p.k == "act" else false)
	var was := var_to_str(Town.clean(t.page()))
	var text := JSON.stringify(m.purse.mine().town)
	ok("read again it is the same", var_to_str(Purse._town(JSON.parse_string(text))) == var_to_str(Purse._town(t.page())))
	ok("rubbish is left out", Purse._town({r = "x", ties = {"a:b": [1]}, now = [3], acts = {"HK02.1": "no"}, saw = 4}) == {r = -1, ties = {}, now = [], acts = {}} and Purse._town([]) == {} and Purse._town({}) == {})
	t.mine = ""
	await secs(.2)
	ok("the same after coming back", var_to_str(Town.clean(t.page())) == was and t.acts.has(p.act.id))
	m.become("doyun" if m.FRIENDS.has("doyun") else "hohyeon")
	await secs(.2)
	ok("another friend's page is another", not t.acts.has(p.act.id))
	# an island's server
	var url: String = m.net.url
	m.net.url = "http://127.0.0.1:9"
	t.hear(null)
	t.r = -1
	ok("a server that keeps no such book has no chapters", t.plan().get("k", "") != "act")
	var n := t.round_()
	t.hear({r = n, ties = {"charong:frieren": [3, 1, n - 5, "charong", "no"]}, now = [], acts = {"HK02.1": n - 30}})
	ok("one that does is believed", t.here and t.tie("frieren", "charong") == [3, 1, n - 5, "charong", "no"] and t.acts.has("HK02.1"))
	t.hear({r = n, ties = 4, now = {}, acts = []})
	ok("nonsense does no harm", t.ties == {} and t.plan().has("k"))
	t.hear({r = n - 1, ties = {}, now = [[2, "naru", "lux", "ask", "no"]], acts = {}})
	t.plan()
	ok("what was this round is laid to the rest: %s" % t.ties, t.ties.get("lux:naru") == [0, 1, n - 1, "naru", "no"] and t.now == [])
	m.net.url = url
	await process_frame

# ---- one book for all, and answers that come late, never, or say no (GPT's review of c0e2411: T1 to T6)
var calls := [] # what was told to the island, and who waits for the answer
func answer(st: int, o := {}) -> void:
	calls.pop_front()[3].call(st, o)
func told() -> Dictionary: # as the server would have it when it has heard
	return {r = t.r, ties = {}, acts = {"HK02.1": t.r}, now = [[2, "charong", "frieren", "act", "HK02.1"]]}
func until_act(where: Callable) -> Dictionary: # a new round of the first chapter, with a server; `where` they stand when it is about to begin
	Kst.pin = seoul(4, 20)
	await start("yuchan")
	m.purse.mine().erase("town")
	var sc := GDScript.new()
	sc.source_code = "extends Net\nvar calls\nfunc ask(path: String, method: int, body: String, then: Callable) -> void:\n\tif path == \"/town\": calls.append([path, method, body, then])\nfunc step(_dt: float) -> void: pass\nfunc walk() -> void: pass\n"
	sc.reload()
	calls = []
	m.net.set_script(sc)
	m.net.main = m
	m.net.calls = calls
	m.net.set_process(false)
	m.net.url = "http://127.0.0.1:9"
	heard = []
	Kst.pin = floorf(Kst.pin / 3600.) * 3600. + Days.START[2]
	d.going = {}
	t.hear({r = t.round_(), ties = {}, now = [], acts = {}})
	at(Vector2(0, 12))
	var p := t.plan()
	for i in 200:
		await secs(1.)
		if t.u() >= Town.OPEN and t._there(p.a, "@terrace.0") and t._there(p.b, "@terrace.1"):
			break
	ok("the first chapter: %s" % p.get("k"), p.get("k") == "act" and p.act.id == "HK02.1" and t.play.is_empty())
	at(where.call(t._where(p.a), t._where(p.b)))
	return p
func lines(p: Dictionary) -> int:
	return heard.filter(func(q): return q[0] in [p.a, p.b]).size()
func late() -> void:
	var beside := func(a: Vector2, _b: Vector2) -> Vector2: return Place.free_near(a + Vector2(1.7, 2.))
	var behind := func(a: Vector2, b: Vector2) -> Vector2: # in hearing of the second one only
		for i in 72:
			var q := Place.free_near(b + (b - a).normalized().rotated((i - 36) * .04) * 8.75)
			if q.distance_to(a) > Town.NEAR + .05 and q.distance_to(b) < Town.NEAR - .04:
				return q
		ok("there is such a place", false)
		return b
	# from the side of the second; the answer takes its time
	var p := await until_act(behind)
	await secs(16.8)
	ok("heard from the second one's side: %d lines, and it waits for the island's word: %s" % [lines(p), t.page()], lines(p) == 4 and not t.page().has("saw") and t.page().get("wait", {}).get("saw", false))
	var left: Dictionary = Purse._town(JSON.parse_string(JSON.stringify(t.page())))
	ok("also in what is saved, if you go to bed just now: %s" % left, left.get("wait", {}).get("id", "") == p.act.id and left.wait.r == t.r)
	ok("told once, and what it leaves not before the island says so", calls.size() == 1 and not t.done(p.act.id))
	await secs(30.)
	ok("half a minute without a word: they do not begin again", lines(p) == 4 and t.play.is_empty() and calls.size() == 1)
	answer(200, {town = told()})
	await secs(8.)
	ok("then it is on your page", t.page().get("saw", {}).has(p.act.id) and not t.page().has("wait"))
	ok("then it stands", lines(p) == 4 and t.done(p.act.id) and calls.is_empty() and t.owed.is_empty())
	var other := Town.new(d)
	other.hear(told())
	ok("for who came only now as well, and they have not seen it", other.done(p.act.id))
	# the line is cut: it is told again, and only told
	p = await until_act(beside)
	await secs(16.8)
	for i in 3:
		answer(0)
		await secs(7.)
	ok("nobody answered three times: said again each time (%d), never played again (%d lines)" % [calls.size(), lines(p)], calls.size() == 1 and lines(p) == 4 and t.play.is_empty())
	answer(503)
	await secs(1.)
	t.hear(told()) # somebody else's word came first
	await secs(9.)
	ok("another was first: nothing more to say", calls.is_empty() and t.owed.is_empty() and lines(p) == 4)
	# it says no
	p = await until_act(beside)
	await secs(16.8)
	answer(409, {error = "one a day"})
	await secs(30.)
	ok("refused: and not on your page either", not t.page().has("saw"))
	ok("refused: neither told nor played again", calls.is_empty() and lines(p) == 4 and t.play.is_empty() and not t.done(p.act.id))
	# the island has written something else for this hour
	p = await until_act(beside)
	await secs(16.8)
	answer(409, {error = "something else is written", town = {r = t.r, ties = {}, acts = {"HK04.1": t.r}, now = [[2, "danchu", "ttukkang", "act", "HK04.1"]]}})
	await secs(5.)
	ok("then that is what has been, and yours is not on your page: %s" % t.page(), t.done("HK04.1") and not t.done(p.act.id) and not t.page().has("saw") and not t.page().has("wait") and calls.is_empty())
	# the lines: out of hearing, behind the notebook, behind the map
	for way in ["edge", "book", "map", "moment"]:
		p = await until_act(beside)
		await secs(.45, .05)
		var a := t._where(p.a)
		var b := t._where(p.b)
		if way == "edge": # fourteen metres and a half from both: within what used to count
			for j in 360:
				var v := Place.free_near((a + b) * .5 + Vector2(14.4, 0).rotated(j * TAU / 360.))
				if minf(v.distance_to(a), v.distance_to(b)) > 14.06 and maxf(v.distance_to(a), v.distance_to(b)) < 14.94:
					at(v)
					break
			ok("there is such a place", minf(m.P.p.distance_to(a), m.P.p.distance_to(b)) > 14.)
		elif way == "map":
			m.c.wide = true
		else:
			m.open_book("folk")
		if way == "moment": # a glance at it while they speak is no harm
			await secs(1.)
			m.book.shut() if m.book.has_method("shut") else m.open_book("folk")
			ok("shut again", not m.book.visible)
		await secs(19.)
		if calls:
			answer(200, {town = told()})
		await secs(1.)
		ok("%s: it has been, and you %s seen it: %s" % [way, "have" if way == "moment" else "have not", t.page()], t.done(p.act.id) and t.page().get("saw", {}).has(p.act.id) == (way == "moment"))
		m.c.wide = false
		m.book.visible = false
	# the round is over before anybody answered
	p = await until_act(beside)
	await secs(16.8)
	answer(0)
	Kst.pin += 3600.
	t.tried = 0.
	await secs(1.)
	ok("nothing is told of an hour that is over", calls.is_empty() and t.owed.is_empty())
	# somebody else is done with it while you still listen
	p = await until_act(beside)
	await secs(5.)
	t.hear(told())
	ok("you go on listening", not t.play.is_empty() and not t.done(p.act.id))
	await secs(16.)
	ok("to the last line, once: %d, and then it lies there: %s" % [lines(p), t.done(p.act.id)], lines(p) == 4 and t.done(p.act.id) and calls.is_empty() and t.page().get("saw", {}).has(p.act.id))
	# a table of the season
	p = await until_act(beside)
	m.shared.plan[Letters.KIND] = [Kst.day(), Kst.day()]
	ok("she sits at the table of the letters, and nobody stands waiting on the terrace: %s, %s" % [d.stop(p.a), d.stop(p.b)], d.stop(p.a) == "f1.0" and d.stop(p.b) != "@terrace.1")
	t._for = []
	ok("another story goes on meanwhile: %s" % t.plan().get("act", {}).get("id", ""), t.plan().get("k") == "act" and t.plan().act.id == "HK04.1")
	m.shared.plan.erase(Letters.KIND)
	# whoever stands first in the list
	m.net.url = ""
	t.here = false
	for s in Town.tales:
		for a in s.acts:
			t.acts[a.id] = 0
	var differ := 0
	var was: Array = Cast.rows.duplicate()
	var turned := was.duplicate()
	turned.reverse()
	for n in 200:
		t.turn += 1
		t._for = []
		var x := t.plan().duplicate()
		Cast.read(turned)
		t._for = []
		var y := t.plan().duplicate()
		Cast.read(was)
		differ += int([x.a, x.b, x.at, x.yes] != [y.a, y.b, y.at, y.yes])
	ok("the list turned round, the same two: %d of 200 differ" % differ, differ == 0)

# ---- one hour, one scene, whatever day your game is from (GPT's review of 12edc41): what is to be is settled by the island before it begins
func same() -> void:
	var all: Array = Town.tales
	var old: Array = all.filter(func(s): return s.id.begins_with("HK"))
	var seen := []
	for who_first in ["new", "old"]:
		var island := {} # what the server would have
		for turn_ in [who_first, "old" if who_first == "new" else "new"]:
			Town.tales = all
			await until_act(func(_a, _b): return Vector2(0, 12))
			calls.clear()
			Town.tales = all if turn_ == "new" else old
			Kst.pin = floorf(Kst.pin / 3600.) * 3600. + Days.START[2] - 200.
			var n := t.round_()
			if island.is_empty():
				island = {r = n, ties = {}, now = [], acts = {"HK02.1": n - 96, "HK04.1": n - 72, "HK01.1": n - 48}, call = []}
			t.hear(island)
			t.tried = 0.
			if island.call.is_empty():
				ok("%s: long before, nothing is settled, and nothing asked" % turn_, t.plan().is_empty() and calls.is_empty())
			await secs(80.)
			if island.call.is_empty():
				ok("the first one asks, once: %d" % calls.size(), calls.size() == 1)
				var q: Dictionary = JSON.parse_string(calls[0][2])
				ok("%s calls %s" % [turn_, q.v], q.call == 1 and q.v == ("CF12.1" if turn_ == "new" else "HK02.2"))
				ok("and till it is answered nobody sets out", t.plan().is_empty())
				island.call = [[2, q.a, q.b, q.k, q.v]]
				answer(200, {town = island})
			else:
				ok("the second one has heard it already, and does not ask", calls.is_empty())
			var p := t.plan()
			print("first %s, now %s: %s" % [who_first, turn_, p.get("act", {}).get("id", "nothing")])
			if turn_ == "old" and who_first == "new":
				ok("an older game that has no such story sees nothing in its place: %s" % p, p.is_empty())
				await secs(200.)
				ok("neither later", t.play.is_empty() and t.plan().is_empty() and calls.is_empty() and d.stop("frieren") == "" and heard.is_empty())
			else:
				ok("they see the same: %s" % p, p.k == "act" and p.act.id == island.call[0][4])
				seen.append(p.act.id)
	Town.tales = all
	ok("whoever was first: %s" % [seen], seen == ["CF12.1", "HK02.2", "HK02.2"])
	# going out together: also where, and whether they come along
	await until_act(func(_a, _b): return Vector2(0, 12))
	var n := t.round_()
	t.hear({r = n, ties = {}, now = [], acts = {}, call = [[2, "lumi", "gwen", "ask", "race:terrace:no:0"]]})
	var p := t.plan()
	ok("as it was settled: %s" % p, p == {k = "ask", a = "lumi", b = "gwen", at = "race", on = "terrace", good = Town.PLACES.race.good, back = false, yes = false})
	for c in [["lumi", "nobody", "ask", "race:terrace:no:0"], ["lumi", "gwen", "ask", "moon:terrace:no:0"], ["lumi", "gwen", "act", "HK02.1"], ["lumi", "gwen", "act", "ZZ99.1"], ["lumi", "gwen", "ask", "x"]]:
		t.hear({r = n, ties = {}, now = [], acts = {}, call = [[2] + c]})
		ok("what this game does not know is nothing: %s" % [c], t.plan().is_empty())
	t.hear({r = n, ties = {}, now = [], acts = {}, call = [3, [2, "lumi"]]})
	ok("nonsense is left out", t.keeps and t.call.is_empty())
	t.hear({r = n, ties = {}, now = [], acts = {}})
	ok("a server of before: each by its own book, as ever", t.plan().get("k") == "act" and t.plan().act.id == "HK02.1")
	m.net.url = ""
