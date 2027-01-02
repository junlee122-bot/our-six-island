extends SceneTree
## godot --headless --path godot --script check_bite.gd : something to eat, given to each of them: eaten after the talk, a word only once it is swallowed.
var bad := 0
var n := 0
var m
func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func run(s: float, dt := .05) -> void:
	for i in roundi(s / dt):
		m.tick(dt)
func _go() -> void:
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 10, day = 12, hour = 12, minute = 5, second = 0}) - 9. * 3600.
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.tick(.05)
	for k in Bite.AS:
		ok("%s is a thing, and can be held" % k, not Goods.about(k).is_empty() and FileAccess.file_exists("res://goods/%s.scn" % Bite.AS[k]) or ResourceLoader.exists("res://goods/%s.scn" % Bite.AS[k]))
	var all: Array = m.crowd + [{who = "gabung", name = "가붕", p = m.G.p, fig = m.G.fig}]
	var who := 0
	for q in all:
		if not Damp.book.has(q.who):
			continue
		who += 1
		var f: Figure = q.fig
		var k: String = Bite.AS.keys()[who % Bite.AS.size()]
		if Goods.taste(q.who, k) == "hate":
			k = "apple"
		q.act = "idle"
		q.p = Vector2(-4., 2.)
		if q.who == "gabung":
			m.G.p = q.p
			m.G.goal = null
			m.G.act = "idle"
		m.P.p = Vector2(-4., 3.)
		f.clip = ""
		f.feel_on = false
		f.take("")
		f.hold_cup(false)
		q.erase("tea")
		m.bite.owe(q, k)
		# only this one moves, so that two dozen of them take a few seconds
		for i in 60:
			m.talking = true
			m.bite.step(.05)
		ok("%s waits until you have finished talking" % q.who, f.prop == null)
		m.talking = false
		for i in 24:
			m.bite.step(.05)
		ok("%s takes the %s" % [q.who, k], f.prop != null and f.clip == ("dine" if k == "braised" else "bite"))
		ok("%s says nothing with a full mouth" % q.who, not m.hud.sheets.has(q.who))
		var c: String = f.clip
		for i in int(Figure.clips()[c].t / .05) + 2:
			m.bite.step(.05)
		ok("%s: %s" % [q.who, Damp.book[q.who].taste[0]], m.hud.sheets.has(q.who) and m.hud.sheets[q.who].text.replace("\n", " ") == Damp.book[q.who].taste[0])
		for i in 60:
			m.bite.step(.05)
		ok("%s has empty hands again" % q.who, f.prop == null and m.bite.owed.is_empty() and not f.clip in ["bite", "offer", "dine"])
		m.hud.hush(q.who)
		f.clip = ""
		f.feel_on = false
		# the same again the same day
		m.bite.owe(q, k)
		for i in 180:
			m.bite.step(.05)
		ok("%s: a second time in silence" % q.who, not m.hud.sheets.has(q.who) and f.prop == null)
		f.clip = ""
	ok("all of them: %d" % who, who >= 20)
	# ---- called away, left behind, and talked to
	var q: Dictionary = m.crowd.filter(func(v): return Damp.book.has(v.who) and not Goods.taste(v.who, "apple") == "hate")[3]
	m.bite.owe(q, "apple")
	m.P.p = q.p + Vector2(0, 20.)
	m.bite.step(.05)
	ok("nobody eats for somebody who has gone", m.bite.owed.is_empty())
	m.P.p = q.p + Vector2(0, 1.)
	q.fig.clip = ""
	m.bite.owe(q, "compote")
	for i in 30:
		m.bite.step(.05)
	ok("eating", q.fig.prop != null)
	q.fig.clip = ""
	m.bite.step(.05)
	ok("put down when called to something else, and no word", q.fig.prop == null and not m.hud.sheets.has(q.who))
	m.bite.owe(q, "stone")
	ok("a stone is not eaten", m.bite.owed.is_empty())
	m.bite.owe({who = "mongeul"}, "stew")
	ok("nor what they do not like", m.bite.owed.is_empty())
	# ---- the whole way, by hand
	m.purse.add("apple", 0.)
	m.go(q.p + Vector2(0., 1.2))
	m.sky.weather = "clear"
	m.talk_to(q)
	run(.5)
	var i: int = m.purse.mine().bag.find_custom(func(v): return v.k == "apple")
	m.give(i)
	run(4.)
	ok("nothing is eaten during the thanks", q.fig.prop == null)
	m.end_talk()
	var ate := false
	for j in 200:
		m.tick(.05)
		ate = ate or q.fig.prop != null
		if m.hud.sheets.has(q.who):
			break
	ok("given in the ordinary way %s it is eaten too" % q.who, ate and m.hud.sheets.has(q.who))
	m.queue_free()
	await process_frame
	print("bite: ", n, " looked at, problems: ", bad)
	quit(1 if bad else 0)
