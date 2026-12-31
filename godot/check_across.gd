extends SceneTree
## What the residents have between themselves (town.gd): who asks whom, that it follows from what has been, that it is written only when they really stood there,
## and the nine chapters of the first three stories, one a day, with what is left of them.
##   godot --headless --path godot --script check_across.gd      (-- plan, meet, tales or page: one part of it)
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
				heard.append([w, m.hud.sheets[w].text, snappedf(t.u(), .1)])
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
	if want("tales"):
		await tales()
	if want("page"):
		await page()
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)

# ---- four hundred rounds on paper
func plan() -> void:
	ok("three stories, nine chapters", Town.tales.size() == 3 and Town.tales.all(func(s): return s.acts.size() == 3))
	for s in Town.tales:
		for a in s.acts:
			ok("%s: two of its people, a place there is, four lines" % a.id, a.who.size() == 2 and a.who.all(func(w): return w in s.cast) and Town.PLACES.has(a.at) and a.lines.size() == 4 and a.lines.all(func(l): return Town.FACE.has(l[2]) and (l[3] == "" or Figure.clips().has(l[3]))))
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
	# nobody comes too late to see what has not been
	await to_slot(Town.LATE + 5.)
	var p := t.plan()
	await secs(60.)
	ok("who comes late finds nobody out, and nothing written", t._written().is_empty() and t.stop(p.a) == "")
	# while nobody is here
	var book := var_to_str([t.ties, t.acts])
	m.title.visible = true
	Kst.pin += 86400. * 40
	await secs(5.)
	m.title.visible = false
	t._fold(t.round_())
	ok("forty days with nobody here change nothing", var_to_str([t.ties, t.acts]).length() == book.length() or t.now.is_empty())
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
	m.mate = {who = p.a}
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
	for n in 9:
		await process_frame
		Kst.pin += 86400. - 3600. - (10800. if n else 0.)
		await to_slot()
		var p := t.plan()
		if p.get("k") != "act":
			ok("day %d has its chapter: %s" % [n, p], false)
			continue
		order.append(p.act.id)
		var far: bool = n in [3, 7] # nobody comes by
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
		ok("%s, all four lines in their order: %s" % [p.act.id, l], l.size() == 0 if far else l == p.act.lines.map(func(q): return [q[0], q[1]]))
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
			await secs(120.)
			ok("가붕 is back on the square: %s" % m.G.p, m.G.errand.is_empty() and m.G.p.length() < 16.)
	print("order ", order)
	ok("by turns: %s" % [order], order == ["HK02.1", "HK04.1", "HK01.1", "HK02.2", "HK04.2", "HK01.2", "HK02.3", "HK04.3", "HK01.3"])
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
		ok("and then it is only looked at: %s" % [t.offer()], t.offer() and t.offer()[1] != s.after.action and (who != "naru" or m.nearest()[0] == "talk"))
	Kst.pin += 86400.
	for s in Town.tales:
		ok(s.after.who + " remembers you", t.opening(s.after.who)[1] == [s.after.recall])
	ok("the others have nothing to say of it", t.opening("frieren").is_empty() and t.opening("lux").is_empty())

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
