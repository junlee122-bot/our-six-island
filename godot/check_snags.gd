extends SceneTree
## godot --headless --path godot --script check_snags.gd : small snags: doors, the dock, the stream, the map, the salon, leaps, moods, walls, weather, the picture's quality
var bad := 0
var asked := 0
var turns := 0
var through := 0
var m
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func _process(_dt: float) -> bool:
	turns += 1
	if turns > 30:
		print("BAD it broke off before the end")
		quit(1)
	return false
func pass_(s: float, hz := 30.) -> void:
	for i in int(s * hz):
		m.tick(1. / hz, false)
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(k: int) -> void:
	key(k, true)
	key(k, false)
func at(p: Vector2, a := 0.) -> void:
	m.go(p)
	m.P.a = a
	m.P.want = a
	m.P.v = 0.
	m.c.yaw = 0.
	pass_(.3)

func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.choose("day", "clear", true)
	m.G.wait = 1e6
	m.alone = 1e6
	doors()
	dock()
	stream()
	salon()
	air()
	moods()
	walls()
	weather()
	picture()
	await map_()
	ok("all ten parts came to their end: %d" % through, through == 10)
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))

func doors() -> void:
	for d in m.shop.doors:
		if d.id == "antique":
			m.choose("night", "clear", true)
		var b: Dictionary = m.isle.info.places.filter(func(q): return Vector2(q.door[0], q.door[1]).distance_to(d.p) < .01)[0]
		var side := Vector2(cos(b.r), -sin(b.r))
		var out := Vector2(sin(b.r), cos(b.r))
		# where the door is drawn: the glow above it hangs before it
		for u in [-.5, 0., .5]:
			var p: Vector2 = d.out + side * u
			if not Place.stand(p, .3):
				continue
			m.go(p)
			m.P.a = b.r + PI
			for i in m.carry.lying:
				m.carry.lying[i].queue_free()
			m.carry.lying = {}
			pass_(.1)
			var n: Array = m.nearest()
			ok("%s, %.1f beside the door: %s" % [d.id, u, n], n and (n[0] == "enter" or n[0] == "talk" and Nests.room_of(m.neighbour().who) == d.id) and m.shop.door_near(m.P.p).id == d.id) # whoever lives there and stands beside it is spoken to, not knocked for
		ok("%s: its door is on its front" % d.id, absf((d.p - Vector2(b.x, b.z)).dot(out) - b.d / 2.) < 3.)
		if d.id == "antique":
			m.choose("day", "clear", true)
	for q in [["bakery", 1.74], ["tavern", 2.03], ["home4", 1.2]]: # as they are built
		var d: Dictionary = m.shop.doors.filter(func(o): return o.id == q[0])[0]
		var b: Dictionary = m.isle.info.places.filter(func(o): return Vector2(o.door[0], o.door[1]).distance_to(d.p) < .01)[0]
		var u: float = (d.p - Vector2(b.x, b.z)).dot(Vector2(cos(b.r), -sin(b.r)))
		ok("%s's door is %.2f aside" % [q[0], u], absf(absf(u) - q[1]) < .02)
	through += 1

func dock() -> void:
	# across the head of the pier and along both arms, on every plank that has room for feet
	for z in [35., 35.5, 36., 36.5]:
		for way in [KEY_A, KEY_D]:
			at(Vector2(13.4, z))
			key(way, true)
			pass_(1.6)
			key(way, false)
			ok("dock z %.1f, %s: got %.2f" % [z, "left" if way == KEY_A else "right", absf(m.P.p.x - 13.4)], absf(m.P.p.x - 13.4) > 3.5)
	var seen := {Vector2i.ZERO: 1}
	var todo := [Vector2i.ZERO]
	var lo := 99.
	var hi := -99.
	while todo:
		var c: Vector2i = todo.pop_back()
		var p := Vector2(13.4, 35.4) + Vector2(c) * .1
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
		ok("no falling off the side at %s" % p, p.y > 34.6 and p.y < 37.6 or absf(p.x - 13.4) < 1.65)
		for v in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + v
			var q := Vector2(13.4, 35.4) + Vector2(n) * .1
			if q.y > 33. and not seen.has(n) and Place._ok(p, q, Place.walk_y(p.x, p.y), .3):
				seen[n] = 1
				todo.append(n)
	ok("from end to end: %.1f to %.1f" % [lo, hi], lo < 7.2 and hi > 19.8)
	# what is in the way stands on the planks and leaves a way past it (its height is only known with a window: look at it)
	var things: Array = Place.d.solids.filter(func(q): return absf(q[1] - 36.) < 1.6 and q[0] > 6. and q[0] < 20.6)
	ok("crates and net are on the dock: %d" % things.size(), things.size() == 2)
	through += 1

func stream() -> void: # the water drawn is the water felt, and lies below its banks
	var n := 0
	for g in m.isle.root.find_children("*", "MeshInstance3D", true, false):
		if g.get_meta("k", "") != "river":
			continue
		var v: PackedVector3Array = g.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size() - 7, 7):
			var mid := v[i + 3]
			var a := v[i]
			var b := v[i + 6]
			if mid.y < .3 or Place.span(mid.x, mid.z):
				continue
			var near_fall := false
			for q in [Vector2(-14., -75.4), Vector2(-18.2, -55.2), Vector2(-21., -28.6), Vector2(-14., -67.), Vector2(-14., -71.)]:
				near_fall = near_fall or q.distance_to(Vector2(mid.x, mid.z)) < 3.2
			if near_fall or Vector2(mid.x + 20., mid.z + 111.).length() < 10.6 or Vector2(mid.x - 72., mid.z + 27.).length() < 17.: # and where it leaves a lake
				continue
			n += 1
			ok("stream at %s: felt at %.2f" % [mid, Place.water(mid.x, mid.z)], absf(Place.water(mid.x, mid.z) - mid.y) < .25)
			for e in [a + (a - mid).normalized() * .7, b + (b - mid).normalized() * .7]:
				ok("its bank at %s is %.2f under it" % [e, mid.y - Place.ground(e.x, e.z)], Place.ground(e.x, e.z) > mid.y - .12)
	ok("the streams were looked at: %d" % n, n > 60)
	through += 1

func label(part: String) -> Button:
	for b in m.book.stage.find_children("*", "Button", true, false):
		if part in b.text and b.is_visible_in_tree() and not b.disabled:
			return b
	return null
func salon() -> void:
	Salon.today = 12
	m.purse.mine().beom = 1000
	var gwen: Dictionary = m.crowd.filter(func(q): return q.who == "gwen")[0]
	at(gwen.p + Vector2(sin(gwen.home), cos(gwen.home)) * 1.5)
	m.talk_to(gwen)
	m.open_book("salon")
	var mine: String = m.me.who
	m.book._try("hair", "h_cloud")
	pass_(.6)
	ok("a price before it is bought", label("이대로 하기") != null and label("무료") == null)
	label("이대로 하기").pressed.emit()
	ok("cloud for 900", m.me.hair == "h_cloud" and m.purse.mine().beom == 100)
	ok("nothing to press when nothing is tried", label("무료") == null and label("이대로") == null)
	for id in [mine, "h_cloud", mine]:
		m.book._try("hair", id)
		pass_(.6)
		ok("free to change back to %s" % id, label("무료로 적용") != null)
		label("무료로 적용").pressed.emit()
		pass_(.6)
		ok("and it is worn: %s, %d" % [m.me.hair, m.purse.mine().beom], m.me.hair == id and m.P.fig.wears.hair == id and m.purse.mine().beom == 100)
	Salon.today = 6 # past its month what is yours stays free
	m.book._try("hair", "h_cloud")
	ok("free in any month", label("무료로 적용") != null)
	var dye: String = Salon.DYES.keys().filter(func(k): return k != "")[0]
	m.purse.mine().beom = 5000
	m.book._try("dye", dye)
	ok("only the new colour is paid", label("%s범" % Purse.num(Purse.price("dye", dye))) != null)
	m.book.close()
	pass_(1.)
	ok("not decided: %s stays" % m.P.fig.wears.hair, m.P.fig.wears.hair == mine and m.purse.mine().beom == 5000)
	m.end_talk()
	Salon.today = 0
	through += 1

func leap() -> void:
	at(Vector2(1., 5.4))
	m.P.hop = {t = 0., from = m.P.p, to = m.P.p + Vector2(.9, 0), y0 = 2.4, y1 = 2.4}
func air() -> void:
	m.G.wait = 1e6 # 가붕 leaves footprints of his own
	for late in [.03, .15, .3, .45]:
		leap()
		pass_(late, 60.)
		tap(KEY_X)
		ok("no sitting in the air after %.2f" % late, m.P.act == "idle")
		pass_(1.5)
		ok("but on the ground, after %.2f: %s" % [late, m.P.act], m.P.act == "sit" and m.P.hop.is_empty())
		m.stop()
		leap()
		pass_(late, 60.)
		tap(KEY_C)
		ok("no wardrobe in the air", not m.book.visible)
	m.choose("day", "snow", true)
	pass_(1.)
	leap()
	var prints: int = m.pi_
	m.P.v = 6.
	for i in 38:
		m.G.goal = null # he too leaves footprints
		m.G.wait = 1e6
		m.G.v = 0.
		m.tick(1. / 60., false)
		if not m.P.hop.is_empty() and m.P.hop.t < .48:
			ok("no footprint in the air at %.2f" % m.P.hop.t, m.pi_ == prints)
	m.choose("day", "clear", true)
	# on the way into the water
	var spot = null
	for i in 6000:
		var q := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 1.4
		if Place.stand(q, .3) and Place.shore(q, 0.) != null:
			m.go(q)
			m.P.a = float(Place.shore(q, 0.))
			if m.play.edge() != null:
				spot = q
				break
	ok("somewhere to jump in", spot != null)
	for late in [0., .08, .17, .4, .7, 1.5]:
		m.go(spot)
		m.P.a = float(Place.shore(spot, 0.))
		m.P.want = m.P.a
		m.play.jump_in()
		pass_(late, 60.)
		tap(KEY_C)
		pass_(.5)
		ok("no wardrobe in the water after %.2f" % late, not m.book.visible)
		m.play.go_back()
		pass_(.5)
	tap(KEY_C)
	pass_(.3)
	ok("on land it opens", m.book.visible)
	m.book.close()
	pass_(.3)
	through += 1

func moods() -> void:
	for hz in [30., 60., 120.]:
		for late in [0., .1, .2, .3, .4]:
			for run in [false, true]:
				at(Vector2(1., 5.4))
				if run:
					key(KEY_SHIFT, true)
				key(KEY_D, true)
				pass_(.8, hz)
				key(KEY_D, false)
				key(KEY_SHIFT, false)
				pass_(late, hz)
				m.feel("happy" if Feel.ALL.has("happy") else Feel.ORDER[0])
				pass_(.4, hz)
				ok("a mood %.1f after walking, %d Hz, run %s" % [late, hz, run], m.P.fig.feel_on)
				m.stop()
				pass_(.3)
	# while walking to where was pressed
	at(Vector2(1., 5.4))
	m.P.goal = Vector2(6., 6.5)
	m.P.gt = 0.
	pass_(.5)
	m.feel(Feel.ORDER[0])
	pass_(.4)
	ok("a mood on the way", m.P.fig.feel_on)
	# walked on: nobody answers what was never shown
	m.catches.clear()
	at(m.crowd[0].p + Vector2(1.4, 1.4))
	m.feel(Feel.ORDER[0])
	key(KEY_D, true)
	pass_(.1)
	ok("walked on, and nobody answers", not m.P.fig.feel_on and m.catches.is_empty())
	key(KEY_D, false)
	pass_(.3)
	through += 1

func walls() -> void:
	for hz in [30., 60., 120.]:
		at(Vector2(0., 5.4), PI)
		key(KEY_SHIFT, true)
		key(KEY_W, true)
		pass_(2., hz)
		var was: float = m.P.fig.phase
		var p: Vector2 = m.P.p
		pass_(2., hz)
		ok("stopped by the fountain, %d Hz: %.2f m, %.2f of a stride" % [hz, m.P.p.distance_to(p), m.P.fig.phase - was], m.P.p.distance_to(p) < .05 and absf(m.P.fig.phase - was) < .2)
		key(KEY_W, false)
		at(Vector2(1., 5.4))
		was = m.P.fig.phase
		p = m.P.p
		key(KEY_D, true)
		pass_(1., hz)
		ok("free, the legs go: %.1f m, %.1f" % [m.P.p.distance_to(p), m.P.fig.phase - was], m.P.p.distance_to(p) > 3. and m.P.fig.phase - was > 6.)
		key(KEY_D, false)
		key(KEY_SHIFT, false)
	through += 1

func weather() -> void:
	for q in [["the plaza", Vector2(1., 5.4)], ["the museum", Vector2(-1.4, -60.)], ["the back hill", Vector2(28., -80.)], ["the dock", Vector2(13.4, 34.)]]:
		for w in ["rain", "snow"]:
			m.choose("day", w, true)
			m.go(q[1])
			pass_(2.)
			var feet: float = m.P.fig.root.position.y
			for f in [m.sky.drops, m.sky.flakes]:
				ok("%s begins %.1f over you at %s" % [w, f.position.y - feet, q[0]], f.position.y - feet > 5. and f.position.y - feet < 10.5)
	m.choose("day", "clear", true)
	through += 1

func picture() -> void:
	var look := func() -> Array:
		var r: Room = m.shop.room
		return [r.env.ssao_enabled, r.env.ssil_enabled, r.eyes.map(func(e): return e[3].size), r.lamps.map(func(l): return l[0].shadow_enabled)]
	m.go(m.shop.mats.clothes)
	pass_(.2)
	for q in [0, 2, 1, 0]:
		m.hud.quality_picked.emit(q)
		var now: Array = look.call()
		m.go(Vector2(1., 5.4))
		pass_(.2)
		m.go(m.shop.mats.clothes)
		pass_(.2)
		ok("quality %d is there at once" % q, str(now) == str(look.call()))
	m.go(Vector2(1., 5.4))
	pass_(.2)
	# up in the glass room it is as sharp however near you looked outside
	var got := []
	for z in [3.6, 13.5, 30.]:
		m.go(Vector2(1., 5.4))
		m.c.zoom = z
		pass_(2.)
		m.go(m.shop.mats.lens)
		pass_(2.)
		got.append([snappedf(m.sky.cam_attr.dof_blur_far_distance, .1), snappedf(m.sky.cam_attr.dof_blur_near_distance, .1), snappedf(m.c.d, .1)])
	ok("the glass room's focus: %s" % [got], got[0] == got[1] and got[1] == got[2])
	m.go(Vector2(1., 5.4))
	pass_(.5)
	through += 1

func map_() -> void:
	for z in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1920, 860), Vector2i(720, 1280)]:
		root.size = z
		await process_frame
		await process_frame
		at(Vector2(1., 5.4))
		m.c.wide = true
		pass_(6.)
		var all := Rect2(Vector2.ZERO, m.hud.root.size)
		var keys: Array = [m.hud.wide.get_global_rect()] + m.hud.icons.values().filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.get_global_rect())
		var laid := []
		var out := []
		var over := []
		var far := 0.
		for s in m.hud.spots:
			var r := Rect2(s[0].position, s[0].size)
			if not all.encloses(r):
				out.append(s[0].text)
			for q in laid:
				if q[0].intersects(r):
					over.append(s[0].text + "/" + q[1])
			for q in keys:
				if q.intersects(r):
					over.append(s[0].text + "/key")
			laid.append([r, s[0].text])
			far = maxf(far, r.get_center().distance_to(m.cam.unproject_position(s[1])))
		print("map ", z, " seen as ", m.hud.root.size, " farthest name ", snappedf(far, 1.), " px")
		ok("map %s: outside %s" % [z, out], out.is_empty())
		if z.x > z.y: # a tall window has not the room for forty-three names
			ok("map %s: one on another %s" % [z, over], over.is_empty())
		var mid: Vector2 = m.cam.unproject_position(Vector3(0, 0, -10))
		ok("map %s: the island is there, %.0f off, seen to %.0f" % [z, m.cam.position.length(), m.cam.far], all.has_point(mid) and m.cam.far > m.cam.position.length() + 200.)
		m.c.wide = false
		pass_(4.)
		ok("map %s shut: as it was" % z, m.cam.far == 760.)
	through += 1
