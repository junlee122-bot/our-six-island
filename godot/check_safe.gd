extends SceneTree
## godot --headless --path godot --script check_safe.gd : nothing is lost by a hasty key: bed, catching, tea, the map, building, presents
var bad := 0
var asked := 0
var turns := 0
var through := 0 # parts that came to their end
var m
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func _process(_dt: float) -> bool: # all of it happens within the second frame
	turns += 1
	if turns > 10:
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
func held(k: int, s: float) -> void:
	key(k, true)
	pass_(s)
	key(k, false)
func bag() -> int:
	return m.purse.mine().bag.reduce(func(n, q): return n + q.n, 0) + int(m.purse.mine().has("held")) # one in your hands is yours too
func walks() -> bool: # on their feet, in the light, and able to walk
	var from: Vector2 = m.P.p
	var far := 0.
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		held(k, .5)
		far = maxf(far, m.P.p.distance_to(from))
	return m.P.act == "idle" and far > .5
func plaza() -> void:
	m.go(Vector2(1., 5.4))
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
	bed()
	catch_()
	hands()
	signs()
	builds()
	deals()
	ok("all six parts came to their end: %d" % through, through == 6)
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))

func bed() -> void:
	# going to sleep, and thinking better of it at every moment
	for at in [.1, .6, 1., 2., 3., 4.5]:
		plaza()
		var called := [0]
		m.nap.night(func(): called[0] += 1)
		pass_(at)
		held(KEY_W, .8)
		pass_(3.)
		var n = m.nap
		ok("changed your mind after %.1f: dark %.2f word %.2f step '%s' called %d" % [at, n.dark.modulate.a, n.word.modulate.a, n.step, called[0]], called[0] == 0 and n.dark.modulate.a < .01 and n.word.modulate.a < .01 and n.step == "" and m.hud.bars[0].visible)
		ok("and walks about after %.1f" % at, walks())
	plaza()
	var gone := [0]
	m.nap.night(func(): gone[0] += 1)
	pass_(9.)
	ok("left alone it ends once: %d" % gone[0], gone[0] == 1)
	# morning: one press and you are up, whenever it comes; left alone the whole stretch is there
	for at in [.1, 1., 2.5, 4.5, 6.5, 8.5, 11.]:
		m.title.wake()
		pass_(at)
		pass_(.6)
		tap(KEY_E)
		pass_(.6)
		ok("up at %.1f: %s %s" % [at, m.P.act, m.nap.step], m.P.act == "idle" and m.nap.step == "")
	m.title.wake()
	var seen := {}
	for i in 330:
		m.tick(.04, false)
		seen[m.P.fig.clip] = 1
	ok("the whole morning: %s" % [seen.keys()], seen.has("toss") and seen.has("yawn") and seen.has("rub") and seen.has("stretch") and m.nap.step == "up")
	# tea by the bed
	for left in [0, 1, 3, 4]:
		m.title.wake()
		m.tea = left
		m.P.fig.hold_cup(left > 0)
		pass_(2.)
		tap(KEY_E)
		pass_(.6)
		ok("%d sips left and up at once: %s" % [left, m.P.act], m.P.act == "idle" and m.tea == left)
	m.tea = 0
	m.P.fig.hold_cup(false)
	through += 1

func catch_() -> void:
	var spot = null
	for i in 4000:
		var q := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 1.6
		if Place.stand(q, .3) and Place.shore(q, 0.) != null:
			spot = q
			break
	for k in [0, KEY_Q, KEY_R, KEY_X, KEY_Z, KEY_W, KEY_ESCAPE]:
		for late in [0., .5, 1., 1.3]:
			m.purse.mine().bag = []
			m.go(spot)
			m.doing("fish")
			m.sea._go("strike")
			m.sea._go("land")
			pass_(late)
			if k:
				held(k, .3)
			ok("a fish in the bag, key %d after %.1f: %d" % [k, late, bag()], bag() == 1)
			m.hud.menu.visible = false
			pass_(1.)
			for i in 3:
				tap(KEY_E)
				pass_(.8)
			m.stop()
			ok("and only one, key %d: %d" % [k, bag()], bag() == 1)
	m.sea.show_off("carp", 30.) # taking one out to look at brings nothing
	pass_(.3)
	m.stop()
	ok("shown, not caught again", bag() == 1)
	for k in [0, KEY_W, KEY_Q, KEY_X]:
		for late in [.05, .2, .34, .5, .8]:
			for full in [false, true]:
				plaza()
				m.purse.mine().bag = []
				if full:
					for i in Purse.POCKETS:
						m.purse.mine().bag.append({k = "stone", n = Purse.PILE, cm = 0.})
				var was := bag()
				m.play.doing("net")
				pass_(.2)
				for q in m.play.bugs.all:
					q.n.queue_free()
				m.play.bugs.all.clear()
				m.play.bugs.come("tiger", m.play._ahead(1.))
				m.play.bugs.all[0].t = 99.
				var mine: Dictionary = m.play.bugs.all[0]
				m.play.doing("swing")
				pass_(late, 60.)
				if k:
					held(k, .3)
				pass_(.1)
				var gone := int(mine.st != "flee" and not mine in m.play.bugs.all)
				ok("net, key %d after %.2f, full %s: gone %d, more in the bag %d" % [k, late, full, gone, bag() - was], gone == bag() - was and (not full or gone == 0) and (full or late < .32 or gone == 1))
				pass_(5.)
				ok("and no more came", bag() - was == gone or k == 0 and late < .32)
				m.play.empty()
				m.stop()
	m.purse.mine().bag = []
	through += 1

func hands() -> void:
	# a snowball is thrown or still in the hand
	for late in [.1, .3, .4, .5, .8]:
		plaza()
		m.play.arm(true)
		m.play.doing("throw")
		pass_(late, 60.)
		held(KEY_W, .3)
		ok("snowball after %.2f: in hand %s, ready %s" % [late, m.P.fig.tool_k, m.play.armed], (m.P.fig.tool_k == "snowball") == m.play.armed and m.play.armed == (late < .42))
		if m.play.armed:
			tap(KEY_E)
			pass_(1.)
			ok("and can be thrown again", not m.play.armed and m.P.fig.tool_k == "")
	# a sip is a sip only at the lips
	for late in [.1, .8, 1.6, 3.]:
		plaza()
		m.P.fig.hold_cup(true)
		m.tea = 4
		m.doing("sip")
		pass_(late)
		held(KEY_W, .3)
		pass_(.3)
		ok("tea after %.1f: %d" % [late, m.tea], m.tea == (4 if late < 1.3 else 3))
	plaza()
	m.tea = 4
	m.doing("dance")
	pass_(.5)
	m.doing("sip")
	pass_(4.)
	ok("dancing or drinking, not both: %s '%s'" % [m.P.act, m.P.fig.clip], m.P.act == "idle" and m.P.fig.clip == "" and m.tea == 3)
	m.tea = 1
	m.doing("sip")
	pass_(4.)
	ok("the last sip, and the cup is put down", m.tea == 0 and m.P.fig.cup == null)
	through += 1

func signs() -> void:
	var n := 0
	for q in m.hud.spots:
		plaza()
		q[0].pressed.emit()
		var at: Vector2 = m.P.p
		pass_(.2)
		var sign_ := Vector2(q[1].x, q[1].z)
		ok("%s: stands at %s, %.1f from it" % [q[0].text, at, at.distance_to(sign_)], Place.stand(at, .3) and at.distance_to(sign_) < 12.)
		ok("%s: and walks on" % q[0].text, walks())
		n += 1
	ok("%d signs" % n, n > 30)
	# in the middle of a leap
	for t in [.05, .2, .4]:
		m.go(Vector2(40., 40.))
		m.P.hop = {t = 0., from = Vector2(40., 40.), to = Vector2(41., 40.), y0 = 0., y1 = 0.}
		pass_(t)
		plaza()
		pass_(1.)
		ok("a leap is not finished elsewhere: %s" % m.P.p, m.P.p.distance_to(Vector2(1., 5.4)) < .01 and m.P.fig.hop < 0. and walks())
	through += 1

func builds() -> void:
	var H = m.homes
	var id: String = H.my_home()
	var things := func(h: Dictionary) -> Dictionary:
		var o := {}
		for q in h.put:
			o[q[0]] = o.get(q[0], 0) + 1
		o.erase("kitchen") # it comes by itself wherever there is none (check_home.gd)
		for k in h.box.keys().filter(func(b): return b != "kitchen"):
			o[k] = o.get(k, 0) + int(h.box[k])
		return o
	for size in 3:
		for off in [Vector2.ZERO, Vector2(-.6, .2), Vector2(.1, 1.35), Vector2(0, 1.6), Vector2(-1.6, 0)]:
			for k in ["stool", "cot"]:
				for grow in ([false, true] if size < 2 else [false]):
					var h: Dictionary = H.of(m.me.who)
					h.merge(Homes.new_home(), true)
					h.size = size
					h.box = {}
					var at: Vector2 = H.stair_at(size) + off
					h.put = [[k, 0, at.x, at.y, .3], ["ruground", 0, at.x, at.y, 0.]] + ([["cot", 0, -2.2, -1.2, 0.]] if k == "stool" else [])
					h.up = grow # with the stair already there, the walls move out
					if grow and k == "cot":
						continue
					m.purse.mine().beom = 49400
					var before: Dictionary = things.call(h)
					var plan: Dictionary = H.plan("size" if grow else "up")
					var built: bool = H.build("size" if grow else "up")
					h = H.of(m.me.who)
					var what := "size %d, %s at %s, %s" % [size, k, off, "wider" if grow else "stair"]
					var cost: int = Homes.BUILD[size + 1].price if grow else Homes.UP.price
					ok(what + ": everything still there", things.call(h) == before)
					ok(what + ": paid only when built, %d" % m.purse.mine().beom, m.purse.mine().beom == 49400 - (cost if built else 0))
					ok(what + ": a bed is never put away, anything else is", built == (not plan.bed) and (k == "cot" or built))
					if off == Vector2.ZERO and not grow:
						ok(what + ": in the way", plan.bed if k == "cot" else h.box.get("stool", 0) == 1)
					if off == Vector2(-1.6, 0) and not grow:
						ok(what + ": not in the way", built and h.box.keys().all(func(b): return b == "kitchen"))
					if built:
						m.shop.lay_floor(id)
						m.go(m.shop.mats[id])
						pass_(.1)
						for it in m.haul.all:
							if it.get("room", "") == id and it.k == "stool" and not grow and off != Vector2(-1.6, 0):
								ok(what + ": and what is left stands free", m.haul.fits(it, it.p, it.a, .03))
	H.of(m.me.who).merge(Homes.new_home(), true)
	m.purse.mine().beom = 100
	ok("too dear: nothing moves", not H.build("up") and H.of(m.me.who).put.size() == 2)
	m.shop.lay_floor(id)
	through += 1

func deals() -> void:
	for late in [.1, .35, .9, 1.3, 2.5]:
		for again in [false, true]:
			plaza()
			m.go(m.G.p + Vector2(1.3, 0))
			m.purse.mine().bag = [{k = "apple", n = 2, cm = 0.}]
			m.talk()
			m.open_book("gift")
			m.give(0)
			pass_(late)
			tap(KEY_ESCAPE)
			ok("goodbye after %.2f" % late, not m.talking)
			if again:
				m.talk()
			pass_(.05)
			var line: String = m.full
			pass_(4.)
			ok("one apple given after %.2f: %d" % [late, bag()], bag() == 1)
			if again:
				ok("the new talk is left alone after %.2f" % late, m.talking and m.hud.box.visible and m.full == line)
				m.end_talk()
			ok("no box comes back after %.2f, nothing is left in a hand" % late, not m.talking and not m.hud.box.visible and not m.carry.busy() and (m.carry.kept == null or again))
	# undisturbed it is as it was
	m.talk()
	m.open_book("gift")
	m.give(0)
	pass_(3.)
	ok("thanks are said", m.talking and m.hud.box.visible and m.carry.kept != null)
	m.end_talk()
	# goods over the counter
	for who in ["thresh", "makima"]:
		for late in [.2, 1.2, 1.8, 3.]:
			var q: Dictionary = m.crowd.filter(func(c): return c.who == who)[0]
			plaza()
			m.go(q.p + Vector2(sin(q.home), cos(q.home)) * 1.4)
			pass_(.1)
			m.talk_to(q)
			m.sold = "apple"
			m.book_closed("sell" if who == "thresh" else "clothes", true)
			pass_(late)
			tap(KEY_ESCAPE)
			pass_(5.)
			ok("%s, gone after %.1f: box %s" % [who, late, m.hud.box.visible], not m.talking and not m.hud.box.visible and not m.carry.busy() and m.carry.kept == null)
	through += 1
