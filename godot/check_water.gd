extends SceneTree
## godot --headless --path godot --script check_water.gd [-- say] : how far one swims, where the bottom is out of reach, what a dive brings, and
## where the feet are when one leaves the boat. New poses must not change any of it: what is measured here was measured before them.
const FPS := [20, 30, 60, 120]
const FAR := [[13.09, 12.45, 12.66, 12.71], [19.74, 19.09, 19.41, 19.48]] # metres in ten seconds from a standstill, slow and fast, at each of those
const DEEP := [438, 378]
const SEA := Vector2(0, 46)
var bad := 0
var m
var say := false
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
	if not yes or say:
		print("ok  " if yes else "BAD ", what)
func _init() -> void:
	say = "say" in OS.get_cmdline_user_args()
	_go.call_deferred()
func wet(p: Vector2, a := 0.) -> void:
	m.stop()
	m.play.dip = {}
	m.play.job = {}
	m.P.p = p
	m.P.a = a
	m.P.want = a
	m.P.v = 0.
	m.P.act = "swim"
	m.P.fig.clip = ""
	m.P.fig.stroke = 0.
	m.play.wet = true
	m.play.deep = false
	m.play.y = Place.water(p.x, p.y) - .88
## The very keys a friend holds down, so that nothing between the key and the water is left out.
func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func swim(run: bool, s: float, fps: int) -> void:
	m.c.yaw = 0.
	m.c.tyaw = 0.
	key(KEY_S, true)
	key(KEY_SHIFT, run)
	for i in int(s * fps):
		m.tick(1. / fps, false)
	key(KEY_S, false)
	key(KEY_SHIFT, false)
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.alone = 9999.
	m.play.bugs.wait = 9999.
	for run in 2:
		for i in FPS.size():
			wet(SEA)
			swim(run == 1, 10., FPS[i])
			var far: float = m.P.p.distance_to(SEA)
			ok("ten seconds %s at %d: %.2f" % [["slow", "fast"][run], FPS[i], far], absf(far - FAR[run][i]) < .02)
			await process_frame
	await bottom()
	for at in [[Vector2(-42.52919, 99.00771), Vector2(-.387062, -.922054)], [Vector2(72.61726, 94.89772), Vector2(-.853029, -.521864)]]:
		for on in [false, true]:
			for hz in [20, 60]:
				out(at[0], at[1], on, hz)
				await process_frame
	wet(SEA)
	m.play.wet = false
	m.P.act = "idle"
	print("problems ", bad)
	quit(1 if bad else 0)

## Up the beach, and up a steep bank; on over the sand, or standing there dripping. Nobody holds his nose on the way out.
func out(at: Vector2, d: Vector2, on: bool, hz: int) -> void:
	var name_ := "%s, %s, %d" % ["beach" if at.x < 0. else "bank", "walking on" if on else "standing", hz]
	m.choose("day", "clear", true)
	m.go(at + d * 3.)
	wet(at, atan2(d.x, d.y))
	m.P.v = 1.5
	m.c.yaw = atan2(-d.x, -d.y)
	m.c.tyaw = m.c.yaw
	m.play.paddle(d, false, .05)
	ok("out: " + name_, m.play.dip.get("out", false) and m.play.dip.wade and m.play.dip.has("top") == (at.x > 0.))
	if m.play.dip.is_empty():
		return
	var end: Vector2 = m.play.dip.get("top", m.play.dip.to) # a bank has nowhere to stand on the way: on up to where it is level
	var step := 0.
	var seen := {}
	var over := 0.
	var t := 0.
	key(KEY_W, on)
	while not m.play.dip.is_empty() and t < 3.:
		if m.play.dip.t < .5:
			step += 1. / hz
		seen[m.P.fig.clip] = true
		var u: float = m.play.dip.t / .5
		if u > .52: # from the front foot on there is always sand under one of them
			over = maxf(over, m.play.y - Place.walk_y(m.P.p.x, m.P.p.y))
		m.tick(1. / hz, false)
		t += 1. / hz
	ok("half a second for the step, %.2f: %s" % [step, name_], absf(step - .5) < 1.5 / hz)
	ok("and no dawdling after it, %.2f: %s" % [t, name_], t < (.5 if at.x < 0. else 2.4) + 1.5 / hz)
	ok("one movement, and not the one for going in, %s: %s" % [seen.keys(), name_], not seen.has("hold_nose") and seen.has("shore_step"))
	ok("feet on the sand, %.3f above it: %s" % [over, name_], at.x > 0. or over < .02)
	ok("dry, on the same spot as ever: " + name_, not m.play.wet and m.P.p.distance_to(end) < .2 and Place.stand(m.P.p, .25))
	if on:
		ok("walks straight on: " + name_, m.play.job.is_empty() and m.P.fig.clip != "shake" and m.P.act == "idle")
		m.tick(1. / hz, false)
		ok("and is moving: " + name_, m.P.v > .5)
	else:
		ok("shakes the water off, once: " + name_, m.P.fig.clip == "shake" and m.play.job.get("clip", "") == "shake")
		key(KEY_W, true)
		m.tick(1. / hz, false)
		ok("until a step is taken, and then nothing of it is left: " + name_, m.P.fig.clip != "shake" and m.play.job.is_empty())
	key(KEY_W, false)
	for i in 30:
		m.tick(.05, false)
	ok("the wet soles have dried: " + name_, m.play.soles.is_empty() and m.P.fig.pit < .01)
## Diving, and what it brings: once, and never with a full bag.
func bottom() -> void:
	var deep := 0
	var feet := 0
	for x in range(-170, 171, 5):
		for z in range(-100, 171, 5):
			var p := Vector2(x, z)
			var d := Place.water(x, z) - Place.ground(x, z)
			if Play.swims(p):
				deep += 1
				m.P.p = p
				feet += int(m.play.deep_here())
				if d < Play.SWIM or m.play.deep_here() != (d > 1.15):
					ok("depth at %s" % p, false)
	ok("water to swim in %d, to dive in %d of the same places as before" % [deep, feet], [deep, feet] == DEEP)
	for full in [false, true]:
		m.purse.mine().bag = []
		if full:
			for i in Purse.POCKETS:
				m.purse.mine().bag.append({k = "stone", n = Purse.PILE, cm = 0.})
		wet(SEA)
		m.play.sea_wait = 9999.
		for q in m.play.sea:
			q.n.queue_free()
		m.play.sea = []
		var n := Goods.make("conch")
		m.play.add_child(n)
		m.play.sea.append({k = "conch", p = SEA + Vector2(.2, 0), n = n})
		m.play.doing("dive")
		var t := 0.
		while m.play.deep and t < 9.:
			m.tick(.05, false)
			t += .05
		for i in 60:
			m.tick(.05, false)
		ok("a conch with %s: %d in the bag, %d on the bottom, up after %.1f s" % ["a full bag" if full else "room", m.play.have("conch"), m.play.sea.size(), t], m.play.have("conch") == int(not full) and m.play.sea.size() == int(full) and not m.play.deep and t < 7.2)
	m.purse.mine().bag = []
