extends SceneTree
## godot --headless --path godot --script check_damp.gd : wet hair, snow on the collar, umbrella, roof and fire; and a word about it only when it is there to be seen.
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
func at(mo: int, d: int, h := 12) -> void:
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = mo, day = d, hour = h, minute = 5, second = 0}) - 9. * 3600.
func o() -> Array:
	return m.damp.on(m.P.fig)
func dry() -> void:
	m.damp.of.erase(m.P.fig)
	m.damp.last = {}
	m.damp.idle = 0.
	for k in ["bare", "shook", "melted", "ended"]:
		m.damp.set(k, -999.)
	m.damp.raining = false
	m.P.fig.clip = ""
	m.stop()
const OPEN := Vector2(-4., 2.)
func _go() -> void:
	at(1, 12)
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.choose("day", "rain", true)
	m.go(OPEN)
	run(.2)
	ok("nothing has happened yet, and nothing is said of it: %s" % [m.damp.now()], m.damp.now().is_empty())
	# ---- rain
	run(70., .25)
	ok("under an umbrella one stays all but dry %s" % [o()], m.P.fig.parts.umbrella.visible and o()[0] < .2)
	dry()
	m.P.act = "sit"
	run(70., .25)
	ok("sitting in the rain one gets wet %s" % [o()], o()[0] > .9 and m.P.fig.skins().size() > 4 and m.P.fig.skins().all(func(s): return s.get_instance_shader_parameter("damp").x > .9))
	m.P.fig.dress(m.P.fig.wears)
	m.tick(.05)
	ok("other clothes are just as wet", m.P.fig.skins().all(func(s): return s.get_instance_shader_parameter("damp").x > .9))
	m.stop()
	m.tick(.05)
	ok("and one may be told so", "rain_no_umbrella" in m.damp.now())
	# ---- a word about it, once a day from each, and the umbrella waits for it
	var who := ""
	for w in m.crowd.map(func(q): return q.who):
		if m.damp.minded(w, "rain_no_umbrella") and Damp.book.has(w):
			who = w
			break
	m.bond.of(who).met = 1
	var l: Array = m.damp.opening(who)
	ok("%s says it: %s" % [who, l], l.size() == 2 and l[0] == "w-rain_no_umbrella" and m.damp.caught)
	m.mate = {who = who, fig = m.crowd.filter(func(q): return q.who == who)[0].fig, name = who, p = m.P.p}
	m.talking = true
	m.tick(.05)
	ok("no umbrella appears out of nowhere meanwhile", not m.P.fig.parts.umbrella.visible)
	m.talking = false
	m.mate = {}
	run(.1)
	ok("and then it is put up", m.P.fig.parts.umbrella.visible and not m.damp.caught)
	m.bond.told = {who = who, key = l[0]}
	m.bond.heard()
	ok("once a day", m.damp.opening(who).is_empty() and m.bond.of(who).said.w == Kst.day())
	at(1, 14)
	m.damp.bare = m.damp.t
	ok("and the same not for three days", m.damp.opening(who).is_empty())
	# ---- indoors, and by the fire
	at(1, 12)
	m.damp.of[m.P.fig][0] = 1.
	m.go(Shop.base("hall") + Vector2(4., 2.5))
	run(30., .25)
	var slow: float = 1. - o()[0]
	ok("indoors it dries, slowly %.2f" % slow, slow > .25 and slow < .45)
	m.damp.of[m.P.fig][0] = 1.
	m.go(Shop.base("hall") + Vector2(0., 1.35))
	run(12., .25)
	ok("by the fire quickly %s" % [o()], o()[0] < .45)
	# ---- snow
	dry()
	m.choose("day", "snow", true)
	m.go(OPEN)
	m.P.act = "sit"
	run(75., .25)
	ok("snow settles on whoever sits in it %s" % [o()], o()[1] > .8 and "snow_collar" in m.damp.now())
	m.stop()
	run(1.)
	ok("nothing is done by the hands at once", m.P.fig.clip == "")
	var lay: float = o()[1]
	run(1.6)
	ok("then they brush it off", m.P.fig.clip == "brush")
	run(1.3)
	ok("most of it %.2f -> %.2f, and the clip ends" % [lay, o()[1]], o()[1] < lay * .3 and m.P.fig.clip == "")
	m.damp.of[m.P.fig][1] = 1.
	run(10.)
	ok("not again straight away", m.P.fig.clip != "brush" and m.P.fig.clip_t >= 0.)
	# walking off breaks it off
	dry()
	m.damp.of[m.P.fig] = [0., 1., 0., Vector2.ZERO, 0]
	run(2.2)
	ok("brushing again after the rest", m.P.fig.clip == "brush")
	m.P.fig.clip = ""
	m.damp.idle = 0.
	run(.3)
	ok("what was not brushed stays %s" % [o()], o()[1] > .9)
	# ---- the fire takes the snow and somebody may see it
	dry()
	m.damp.of[m.P.fig] = [0., 1., 0., Vector2.ZERO, 0]
	m.go(Shop.base("hall") + Vector2(0., 1.35))
	run(1.)
	ok("melting %s %s" % [o(), m.damp.now()], "hearth_melt" in m.damp.now())
	ok("some of it is water %s" % [o()], o()[0] > 0.)
	run(9.)
	ok("gone %s" % [o()], o()[1] == 0.)
	# ---- out in the cold for long
	dry()
	m.go(OPEN)
	m.damp.of[m.P.fig] = [0., .1, 60., Vector2.ZERO, 0]
	run(2.2)
	ok("a shiver %s" % m.P.fig.clip, m.P.fig.clip == "shiver" and "shiver" in m.damp.now())
	run(11.)
	ok("forgotten ten seconds later", not "shiver" in m.damp.now())
	# ---- a lantern is no stove
	ok("heat is where a fire is", m.damp.hot(Shop.base("hall") + Vector2(0., 1.)) and not m.damp.hot(Shop.base("hall") + Vector2(4., 2.5)) and not m.damp.hot(OPEN))
	var f: Array = m.isle.info.marks.fire[0]
	ok("the camp fire too", m.damp.hot(Vector2(f[0], f[2]) + Vector2(1.5, 0)))
	# ---- after the rain
	dry()
	at(6, 12)
	m.choose("day", "rain", true)
	m.go(OPEN)
	run(.5)
	m.choose("day", "clear", false)
	run(4.)
	ok("just after the rain %s" % [m.damp.now()], "after_rain" in m.damp.now())
	m.go(Shop.base("hall") + Vector2(4., 2.5))
	run(.2)
	ok("not under a roof", not "after_rain" in m.damp.now())
	m.go(OPEN)
	m.damp.ended -= 121.
	run(.3)
	ok("two minutes later it is over", not "after_rain" in m.damp.now())
	# ---- leaves
	dry()
	at(11, 14)
	m.choose("day", "clear", true)
	m.go(Vector2(-9.5, -7.))
	run(.2)
	ok("under a red tree %s" % [m.damp.now()], m.damp.now() == ["autumn_leaf"])
	m.go(Vector2(0., 6.))
	run(.2)
	ok("not in the middle of the square", m.damp.now().is_empty())
	at(7, 14)
	m.go(Vector2(-9.5, -7.))
	run(.2)
	ok("not in July", m.damp.now().is_empty())
	# ---- the words themselves
	for w in Damp.book:
		for k in Damp.book[w]:
			var q: Array = Damp.book[w][k]
			ok("%s %s: one line, a face that exists" % [w, k], q[0].length() > 3 and q[0].length() < 46 and q[1] in ["calm", "laugh", "gasp"])
	ok("everybody on the island's list", Damp.book.size() == Cast.ids().size() and Damp.book.keys().all(func(w): return w in Cast.ids()))
	ok("somebody new has nothing of the sort and talks on as ever", m.damp.opening("nobody").is_empty())
	var yes := 0
	for d in 400:
		Kst.pin += 86400.
		yes += int(Damp.minded("lux", "autumn_leaf"))
	ok("now and then, not always: %d of 400" % yes, yes > 80 and yes < 160)
	# ---- nothing of it is kept or sent
	var page := JSON.stringify(m.purse.all if "all" in m.purse else m.purse.mine())
	ok("nothing in the book but the day it was said", not "damp" in page)
	m.queue_free()
	await process_frame
	print("damp: ", n, " looked at, problems: ", bad)
	quit(1 if bad else 0)
