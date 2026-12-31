extends SceneTree
## The hour, sixty minutes long: what turns at once (the name of the hour) and what takes its time (its look), the light before the morning, somebody who comes in
## the middle of it, a borrowed evening of a story, a game for one alone, and that the turning of the sky turns no day.
##   godot --headless --path godot --script check_sky.gd
var bad := 0
var asked := 0
var m
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
static func seoul(h: int, mi := 0, s := 0.) -> float:
	return Time.get_unix_time_from_datetime_dict({year = 2027, month = 8, day = 12, hour = h, minute = mi, second = 0}) - 9. * 3600. + s
func run(s: float) -> void:
	for i in ceili(s / .05):
		m._process(.05)
func near(a: Dictionary, b: Dictionary, by := .02) -> bool:
	return b.keys().all(func(k): return absf(float(a[k]) - float(b[k])) < by)
func _go() -> void:
	# ---- the clock
	for q in [[0, 0, "day"], [32, 59, "day"], [33, 0, "dusk"], [43, 11, "dusk"], [43, 12, "night"], [57, 0, "night"], [59, 59, "night"]]:
		ok("%02d:%02d is %s" % q, Net.sky(seoul(20, q[0], q[1]))[0] == q[2])
	ok("an hour is an hour", Net.DAYS == 3600.)
	var was := Net.light(seoul(20))
	var most := 0.
	for i in range(1, 7201):
		var w := Net.light(seoul(20) + i * .5)
		var sum: float = w.values().reduce(func(a, b): return a + b, 0.)
		if absf(sum - 1.) > .0001 or w.values().any(func(v): return v < -.0001 or v > 1.0001):
			ok("together they are one, at %.1f" % (i * .5), false)
			break
		for k in w:
			most = maxf(most, absf(w[k] - was[k]))
		was = w
	ok("half a second changes nothing you could see: %.4f" % most, most < .0084)
	for q in [[0, 0, "day"], [31, 30, "day"], [33, 0, "dusk"], [41, 42, "dusk"], [43, 12, "night"], [57, 0, "night"], [58, 30, "dawn"], [60, 0, "day"]]:
		ok("%02d:%02d is all %s" % q, absf(Net.light(seoul(20, 0, q[0] * 60. + q[1]))[q[2]] - 1.) < .0001)
	ok("and it is the same in every hour and every zone", near(Net.light(seoul(3, 58)), Net.light(seoul(15, 58)), .0001))
	# ---- in the game
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.G.wait = 1e6
	m.become("seungjun")
	m.begin()
	m.title.visible = false
	m.choose("night", "clear", true)
	run(1.)
	ok("alone the hour is what you chose, and stays", m.sky.aim.is_empty() and m.sky.w.night == 1. and m.sky.time == "night")
	Kst.pin = seoul(20, 58, 30.)
	run(2.)
	ok("and no clock pushes it", m.sky.w.night == 1.)
	m.net.url = "ws://nowhere.invalid"
	m.title.visible = true
	Kst.pin = seoul(20, 42, 30.)
	m.net.t = 0.
	m.net.step(0.)
	ok("who comes in the middle finds it half done", near(m.sky.w, Net.light(Kst.pin)) and m.sky.time == "dusk")
	m.title.visible = false
	var sky := func(s: float) -> void: # only the sky and what sets it: there is no server at the other end
		for i in ceili(s / .05):
			Kst.pin += .05
			var x := Net.sky(Kst.pin)
			m.sky.aim = Net.light(Kst.pin)
			if x[0] != m.sky.time:
				m.choose(x[0], "clear")
			m.sky.step(.05, Vector3.ZERO)
	sky.call(41.)
	ok("just before 43:12 it is night to the eye and evening by name", m.sky.time == "dusk" and m.sky.w.night > .99)
	sky.call(2.)
	ok("then by name too, and nothing jumps", m.sky.time == "night" and m.sky.w.night > .99)
	Kst.pin = seoul(20, 56, 58.)
	m.sky.aim = Net.light(Kst.pin)
	m.choose("night", "clear", true)
	var day := Kst.day()
	var last: Dictionary = m.sky.w.duplicate()
	var jump := 0.
	var lamps: float = m.sky.glow
	var orb := 1.
	for i in 3700:
		sky.call(.05)
		for k in last:
			jump = maxf(jump, absf(m.sky.w[k] - last[k]))
		last = m.sky.w.duplicate()
		orb = minf(orb, m.sky.orb_k)
		if i == 1800:
			ok("at 58:28 the morning is there, and it is still called night", m.sky.w.dawn > .95 and m.sky.time == "night")
			ok("the lamps burn lower: %.2f from %.2f" % [m.sky.glow, lamps], m.sky.glow < .6 and lamps > .95)
	ok("a new day of light, without a jump: %.4f" % jump, m.sky.time == "day" and m.sky.w.day > .99 and jump < .002)
	ok("moon and sun are never both, nor one on the way to the other", orb < .02)
	ok("it was not a day of the island", Kst.day() == day)
	# ---- a borrowed hour
	m.sky.scene = "dusk"
	sky.call(3.)
	ok("a story's evening comes within two seconds", m.sky.w.dusk == 1. and m.sky.time == "day")
	m.sky.scene = ""
	sky.call(3.)
	ok("and gives the hour back", near(m.sky.w, Net.light(Kst.pin)))
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = 0.
	m.net.url = ""
	m.free()
	quit(1 if bad else 0)
