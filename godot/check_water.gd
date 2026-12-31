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
	print("problems ", bad)
	quit(1 if bad else 0)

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
