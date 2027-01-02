extends SceneTree
## godot --headless --path godot --script check_play.gd [-- swim] : the net, the soil, the bench, the pot, the games; with `swim` every shore
var bad := 0
var m
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		if bad < 30:
			print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func run(s: float) -> void:
	for i in int(s / .05):
		m.tick(.05, false)
func to(p: Vector2, look := Vector2.INF) -> void:
	m.P.p = p
	m.P.act = "idle"
	if look != Vector2.INF:
		m.P.a = atan2(look.x - p.x, look.y - p.y)
		m.P.want = m.P.a
	m.P.fig.root.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
func beside(k: String) -> void:
	var s: Dictionary = m.play.spots[k]
	for i in 24:
		var q: Vector2 = s.p + Vector2(0, .98 if k in ["workbench", "kitchen"] else 1.15).rotated(-s.a + i * PI / 12. * (1 if i % 2 else -1))
		if Place.stand(q, .25):
			to(q, s.p)
			return
func whole(f: Figure) -> bool:
	return f.sk.get_bone_global_pose(f.bone.handL).is_finite() and f.sk.get_bone_global_pose(f.bone.head).is_finite()

func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.alone = 9999.
	if "swim" in OS.get_cmdline_user_args():
		swim()
		print("problems ", bad)
		quit(1 if bad else 0)
		return
	var bag := func(k: String) -> int: return m.play.have(k)
	m.play.bugs.wait = 9999.
	# Every written movement on everybody, standing: it ends, stays whole, hides no eyes, leaves no tool behind.
	var longest := 0.
	var figs: Array = [m.P.fig, m.G.fig] + m.crowd.map(func(q): return q.fig)
	for f in figs:
		f.grip = false # 담이 may just have been taking a picture of their own, by the clock
		for k in Figure.clips():
			f.clip = k
			var over := 0.
			for i in 110:
				f.update(.05, 0., "idle", 0., .02, 0.)
				var h: Transform3D = f.sk.get_bone_global_pose(f.bone.head).affine_inverse()
				var hid := false
				for s in ["L", "R"]:
					var q: Vector3 = h * (f.sk.get_bone_global_pose(f.bone["hand" + s]) * Vector3(0, -.05, .02)) + Vector3(0, .84, -.01)
					hid = hid or absf(absf(q.x) - .154) < .09 and q.y > .985 and q.y < 1.12 and q.z > .1
				over = over + .05 if hid and k != "rub" else 0. # to rub them is the point
				longest = maxf(longest, over)
			ok("%s stays whole" % k, whole(f))
			if Figure.clips()[k].loop or Figure.clips()[k].t > 5.: # held until something else happens
				f.clip = ""
			ok("%s ends" % k, f.clip == "")
			f.take("")
			f.update(.05, 0., "idle", 0., .02, 0.)
	print("movements ", Figure.clips().size(), " on ", figs.size(), " people, a hand over an eye at most %.2f s" % longest)
	ok("eyes are seen", longest <= .31)
	# Seeds: bought, sown, watered, grown, taken in.
	m.purse.mine().beom = 5000
	beside("seedstand")
	var sold: Array = Play.on_sale().filter(func(k): return Play.CROPS.has(k)) # what is sown in these weeks
	for i in sold.size():
		m.play.pick_n = i
		ok("the seed stand offers: %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "buy_seed")
		for j in 5:
			m.doing("buy_seed")
	ok("five packets of each", sold.size() >= 4 and sold.all(func(k): return bag.call("seed_" + k) == 5) and m.purse.mine().beom == 5000 - 5 * sold.reduce(func(a, k): return a + Play.CROPS[k].price, 0))
	var h: Dictionary = m.haul.home(m.me.who)
	var sown := 0
	for i in 500:
		var p := Vector2(h.x, h.z) + Vector2.from_angle(i * 2.4) * (2.5 + i * .016)
		if sown >= 16 or not Place.stand(p, .3):
			continue
		to(p, p + Vector2(0, 1))
		m.play.pick_n = i
		var o: Array = m.play.offer_near()
		if o and o[0] == "sow":
			m.doing("sow")
			ok("at work", m.P.act == "work")
			run(3.2)
			sown += 1
			ok("sown: %d" % m.purse.mine().crops.size(), m.purse.mine().crops.size() == sown and m.P.act == "idle")
	ok("sixteen plants: %d" % sown, sown == 16)
	to(Vector2(h.x, h.z) + Vector2(3, 8))
	ok("and no more", not m.play.plot(m.play._ahead(.5)))
	var got := 0
	var l: Array = m.purse.mine().crops.duplicate()
	for q in l:
		var at := Vector2(q[1], q[2])
		for i in 8:
			if Place.stand(at + Vector2.from_angle(i * PI / 4.) * .5, .3):
				to(at + Vector2.from_angle(i * PI / 4.) * .5, at)
				break
		var o: Array = m.play.offer_near()
		if o and o[0] == "water":
			var dry: int = l.filter(func(v): return not v[4]).size()
			m.doing("water")
			run(2.7)
			ok("watered", l.filter(func(v): return not v[4]).size() == dry - 1)
			var more: Array = m.play.offer_near()
			ok("once is enough: %s" % [more], not more or more[0] != "water" or l.filter(func(v): return not v[4]).any(func(v): return Vector2(v[1], v[2]).distance_to(m.P.p) < 1.6))
		q[3] -= Play.CROPS[q[0]].days
	m.play.lay()
	for q in l:
		var at := Vector2(q[1], q[2])
		for i in 8:
			if Place.stand(at + Vector2.from_angle(i * PI / 4.) * .5, .3):
				to(at + Vector2.from_angle(i * PI / 4.) * .5, at)
				break
		var n: int = bag.call(q[0])
		var wet_: bool = q[4]
		m.play.harvest(m.purse.mine().crops.find(q))
		run(2.4)
		got += 1
		ok("%s: %d more" % [q[0], bag.call(q[0]) - n], bag.call(q[0]) - n == Play.CROPS[q[0]].n + int(wet_))
		ok("strawberries stay, the others go", (q in m.purse.mine().crops) == (Play.CROPS[q[0]].again > 0))
	print("sown ", sown, " taken in ", got)
	# Kept on paper.
	m.purse.save("user://check_play.json")
	var p2 := Purse.new()
	p2.open("user://check_play.json")
	p2.who = m.me.who
	ok("the garden is kept", str(p2.mine().crops) == str(m.purse.mine().crops))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://check_play.json"))
	# Cracked ground: two digs, one thing, and tomorrow's is elsewhere.
	ok("six cracks: %d" % m.play.cracks.size(), m.play.cracks.size() == 6)
	for q in m.play.cracks.duplicate():
		for i in 8:
			if Place.stand(q.p + Vector2.from_angle(i * PI / 4.) * .6, .3):
				to(q.p + Vector2.from_angle(i * PI / 4.) * .6, q.p)
				break
		var was: int = m.purse.dug().size()
		ok("dig here: %s" % [m.play.offer_near()], m.play.offer_near()[0] == "dig")
		m.doing("dig")
		run(2.9)
		m.doing("dig")
		run(6.2)
		ok("something came up", m.purse.dug().size() == was + 1 and m.P.act == "idle" and m.P.fig.prop == null)
	ok("all dug", m.play.cracks.is_empty())
	# The bench and the pot; first with nothing in the bag.
	m.purse.mine().bag.clear()
	for q in [["workbench", "craft", Play.CRAFT], ["kitchen", "cook", Play.COOK]]:
		for i in 3:
			beside(q[0])
			m.play.pick_n = i
			var k: String = q[2].keys()[i]
			ok("%s offers %s" % [q[0], m.nearest()], m.nearest() and m.nearest()[0] == q[1])
			m.doing(q[1])
			ok("not out of nothing", m.play.job.is_empty() and bag.call(k) == 0)
			for w in q[2][k]:
				for j in q[2][k][w]:
					m.purse.add("carp" if w == "fish" else w, 40. if w == "fish" else 0.)
			m.doing(q[1])
			if k == "stew": # the only carp, and the museum has none: asked once, and nothing is begun
				ok("the museum's fish is asked about: %s" % m.hud.toast.text, m.play.job.is_empty() and m.hud.toast.text.contains("박물관") and bag.call("carp") == 1)
				m.doing(q[1])
			run(1.)
			m.P.act = "work"
			run(9.)
			ok("made %s" % k, bag.call(k) == 1 and m.purse.mine().bag.size() == i + 1 + (3 if q[0] == "kitchen" else 0))
	# Broken off half way: nothing is lost.
	for w in 3:
		m.purse.add("shell", 0.)
	beside("workbench")
	m.play.pick_n = 0
	m.doing("craft")
	run(1.2)
	m.stop()
	run(.5)
	ok("walking off costs nothing", bag.call("shell") == 3 and m.P.act == "idle" and m.P.fig.tool == null and m.P.fig.clip == "")
	# The net.
	to(Vector2(-14., 9.5), Vector2(-14., 12.))
	for k in Bug.KINDS:
		m.play.bugs.all.map(func(b): b.n.queue_free())
		m.play.bugs.all.clear()
		m.sky.choose("night" if Bug.KINDS[k].night else "day", "clear", true)
		m.tick(.05, false)
		m.play.bugs.come(k, m.play._ahead(1.0))
		var b: Dictionary = m.play.bugs.all[0]
		b.t = 99.
		m.doing("net")
		m.tick(.05, false)
		ok("a net in hand", m.P.fig.tool_k == "net" and m.nearest()[0] == "swing")
		m.doing("act")
		run(1.3)
		ok("caught %s" % k, bag.call(k) == 1 and m.P.fig.clip == "peep")
		run(3.2)
		ok("and into the bag", m.P.act == "idle" and m.P.fig.prop == null and m.P.fig.tool == null)
	m.play.bugs.come("hopper", m.play._ahead(2.4))
	m.doing("net")
	m.doing("act")
	run(3.4)
	ok("a miss keeps the net", m.P.fig.tool_k == "net" and m.P.act == "idle" and bag.call("hopper") == 1)
	m.doing("rest")
	ok("X puts it away", m.P.fig.tool == null and m.P.act == "idle")
	nets()
	for q in [[5., false, 2.8, "flee"], [2., false, 1.8, ""], [2., false, 1.1, "flee"], [1., true, .8, ""]]: # speed, on tiptoe, how near -> gone or not
		m.play.bugs.all.map(func(b): b.n.queue_free())
		m.play.bugs.all.clear()
		m.play.bugs.come("tiger", m.P.p + Vector2(0, q[2]))
		var b: Dictionary = m.play.bugs.all[0]
		b.t = 9.
		m.P.v = q[0]
		m.play.sneaking = q[1]
		m.play.bugs._live(b, .05)
		ok("butterfly at %.1f m, speed %.0f, on tiptoe %s" % [q[2], q[0], q[1]], (b.st == "flee") == (q[3] == "flee"))
	m.P.v = 0.
	# Of themselves they come, by day and by night.
	for w in ["day", "night"]:
		m.play.bugs.all.map(func(b): b.n.queue_free())
		m.play.bugs.all.clear()
		m.sky.choose(w, "clear", true)
		m.tick(.05, false)
		var kinds := {}
		for q in [Vector2(-20, 3), Vector2(-60, 2), Vector2(60, -25), Vector2(-100, 24), Vector2(20, 22)]:
			to(q)
			for i in 60:
				if m.play.bugs.come():
					var b: Dictionary = m.play.bugs.all[-1]
					kinds[b.k] = kinds.get(b.k, 0) + 1
		print(w, " ", kinds)
		ok("all of the " + w, kinds.size() == (4 if w == "day" else 2))
	m.play.bugs.all.map(func(b): b.n.queue_free())
	m.play.bugs.all.clear()
	# Tiptoe and hide.
	m.sky.choose("day", "clear", true)
	var bush: Array = m.play.bugs.places.bushes.filter(func(q): return Place.stand(Vector2(q[0], q[1]) + Vector2(0, 1.1), .3))[0]
	to(Vector2(bush[0], bush[1] + 1.1), Vector2(bush[0], bush[1]))
	m.sneak_ = true
	run(1.6)
	ok("hiding by a bush", m.P.fig.clip == "hide")
	m.sneak_ = false
	run(.4)
	ok("and out again", m.P.fig.clip == "")
	# Sticks, snow, tunes.
	var fell := {}
	for i in 12:
		beside("mat")
		to(m.play.spots.mat.p + Vector2(0, 1.3), m.play.spots.mat.p)
		ok("sticks to throw: %s" % [m.nearest()], m.play.offer_near()[0] == "yut")
		m.doing("yut")
		run(2.8)
		fell[m.play.yut.filter(func(n): return n.get_meta("flat")).size()] = true
		ok("they lie on the mat", m.play.yut.all(func(n): return Vector2(n.position.x, n.position.z).distance_to(m.play.spots.mat.p) < .6 and absf(n.position.y - m.play.spots.mat.n.position.y) < .1))
		for early in [.95, 1.3, 1.7]: # thrown, and walked off before they lie: nothing is left half done
			m.play.leave()
			m.stop()
			m.doing("yut")
			for i_ in int(early * 30.):
				m.tick(1. / 30., false)
			m.stop()
			for i_ in 70:
				m.tick(1. / 30., false)
			ok("walked off after %.2f s: %s" % [early, m.play.job.keys()], m.play.job.is_empty())
		run(2.2)
	ok("not always the same: %d" % fell.size(), fell.size() >= 2) # twelve throws fall in only two ways about once in a hundred
	m.sky.choose("day", "snow", true)
	run(1.)
	var mate: Dictionary = m.crowd.filter(func(q): return q.who == "hohyeon")[0]
	to(mate.p + Vector2(0, 3.2), mate.p)
	m.doing("snow")
	run(2.5)
	ok("a snowball in hand", m.play.armed and m.P.fig.tool_k == "snowball" and m.nearest()[0] == "throw")
	m.P.a = PI
	m.doing("act")
	run(1.)
	ok("it flew, and it hit", m.play.balls.is_empty() and not m.play.armed and m.care.has("hohyeon"))
	run(2.)
	m.sky.choose("day", "clear", true)
	run(.5)
	for i in 3:
		beside("rack")
		m.play.pick_n = i
		m.doing("act")
		ok("playing the %s" % Play.TUNES.keys()[i], m.play.tune == Play.TUNES.keys()[i] and m.P.act == "tune")
		for j in 14:
			m.play.hit_note(j % 8)
			run(.3)
		ok("still playing", m.P.fig.clip == m.play.tune)
		m.doing("act" if i < 2 else "rest")
		run(.4)
		ok("put back", m.play.tune == "" and m.P.fig.tool == null and m.P.act == "idle")
	ok("nothing left in the air", m.play.bits.size() < 40)
	# Residents at their own work.
	for w in Play.WORK:
		var q: Dictionary = m.crowd.filter(func(v): return v.who == w)[0]
		q.fig.clip = Play.WORK[w]
		q.busy = 7.
	var ended := {} # each is asked for by name: one who is done may take it up again of its own accord a moment later, and that is no fault
	for i in 180:
		run(.05)
		for w in Play.WORK:
			var q: Dictionary = m.crowd.filter(func(v): return v.who == w)[0]
			if q.fig.tool == null and not q.has("busy") and not ended.has(w):
				ended[w] = i * .05
	for w in Play.WORK:
		ok("%s finishes after seven seconds: %s" % [w, ended.get(w, "never")], ended.has(w) and absf(ended[w] - 7.) < 1.2)
	print("problems ", bad)
	quit(1 if bad else 0)

## From many places along every shore: in, about, down, up, and out again.
func key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	m._unhandled_input(e)
## Insects never take the button from the water, the soil or a bench; N has the net out and away again; one line says so, once.
func nets() -> void:
	m.sky.choose("day", "clear", true)
	var far := func(d: float, st := "rest") -> void:
		m.play.bugs.all.map(func(b): b.n.queue_free())
		m.play.bugs.all.clear()
		m.play.bugs.come("dragon", m.play._ahead(d))
		m.play.bugs.all[0].merge({t = 99., st = st}, true)
	var e := func() -> String: return (m.nearest() + [""])[0]
	for p in [[Vector2(-19., -29.), Vector2(-19., -28.)], [Vector2(0., 14.), Vector2(0., 15.)]]: # at the edge of the water
		to(p[0], p[1])
		m.tick(.05, false)
		m.play.bugs.all.map(func(b): b.n.queue_free())
		m.play.bugs.all.clear()
		if e.call() != "fish":
			continue
		for d in [-5., -5.49, -2., .98, 2.]:
			far.call(d)
			ok("fishing with one at %s" % d, e.call() == "fish")
		key(KEY_N)
		ok("N has it out", m.P.fig.tool_k == "net" and e.call() == "swing")
		m.play.bugs.all.map(func(b): b.n.queue_free())
		m.play.bugs.all.clear()
		m.tick(.05, false)
		ok("it stays out when there is none left", m.P.fig.tool_k == "net")
		key(KEY_X)
		ok("X has it away, and no more than that", m.P.fig.tool == null and m.P.act == "idle" and e.call() == "fish")
		key(KEY_N)
		key(KEY_N)
		ok("N too", m.P.fig.tool == null and m.P.act == "idle")
	# out of the bag, with a press
	to(Vector2(-14., 9.5), Vector2(-14., 12.))
	m.open_book("bag")
	key(KEY_N)
	ok("not with the bag open", m.P.fig.tool == null)
	var b: Array = m.book.find_children("*", "Button", true, false).filter(func(q): return "잠자리채 꺼내기" in q.text or q.find_children("*", "Label", true, false).any(func(l): return "잠자리채 꺼내기" in l.text))
	ok("a button in the bag", b.size() == 1)
	if b:
		b[0].pressed.emit()
		ok("and it is in the hand", not m.book.visible and m.P.fig.tool_k == "net")
		key(KEY_X)
	m.talking = true
	m.play.net()
	ok("not while somebody speaks", m.P.fig.tool == null)
	m.talking = false
	# told once
	var hint := func() -> bool: return m.hud.toast.visible and m.hud.toast.text == Play.NET_HINT
	m.toast_t = 0.
	m.hud.toast.visible = false
	Prefs.now.net = false
	var had: Array = m.purse.mine().known.duplicate()
	var bag_: Array = m.purse.mine().bag.duplicate()
	m.purse.mine().known = []
	m.purse.mine().bag = []
	var clear := Vector2.INF # nothing to do there
	for i in 400:
		var q := Vector2(-14. + (i % 20), 9.5 + i / 20)
		to(q, q + Vector2(0., 1.))
		if Place.stand(q, .5) and m.nearest().is_empty():
			clear = q
			break
	ok("a place with nothing to do", clear != Vector2.INF)
	far.call(-1.5)
	run(1.2)
	ok("nothing of one behind you", not hint.call())
	far.call(1.6)
	run(.4)
	ok("not at once", not hint.call())
	run(.5)
	ok("told", hint.call())
	ok("and E is left alone", m.nearest().is_empty())
	m.P.a += PI
	m.P.want = m.P.a
	run(.1)
	ok("gone as you turn", not hint.call())
	m.P.a -= PI
	m.P.want = m.P.a
	run(1.5)
	ok("only once", not hint.call())
	m.purse.mine().known = had
	m.purse.mine().bag = bag_
	m.play.bugs.all.map(func(q): q.n.queue_free())
	m.play.bugs.all.clear()
func swim() -> void:
	m.play.bugs.wait = 9999.
	var tried := 0
	var out := 0
	var gone := 0
	var far_ := 0
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 9000:
		if tried >= 70:
			break
		var p := Vector2(r.randf_range(-190, 190), r.randf_range(-90, 160))
		if not Place.stand(p, .3):
			continue
		to(p, p + Vector2.from_angle(r.randf() * TAU))
		if m.play.edge() == null:
			continue
		tried += 1
		m.doing("swim")
		run(1.6)
		ok("in the water at %s" % p, m.play.wet and m.P.act == "swim")
		ok("head above it %.2f" % (m.play.y + .88 - Place.water(m.P.p.x, m.P.p.y)), absf(m.play.y + .88 - Place.water(m.P.p.x, m.P.p.y)) < .3)
		var dir := (m.P.p - p as Vector2).normalized()
		for j in 50:
			m.play.paddle(dir, false, .05)
			m.play.step(.05)
		if not m.play.wet or not m.play.dip.is_empty(): # a narrow stream: across already
			out += 1
			run(1.6)
			continue
		if not m.play.deep_here():
			ok("no diving where feet can stand", m.nearest()[0] == "shallow")
			m.play.deep = true
		else:
			m.doing("act")
		ok("under", m.play.deep)
		for j in 50:
			m.play.step(.05)
			m.P.fig.update(.05, 0., "swim", 0., 0., 0.)
		ok("whole", whole(m.P.fig))
		m.play.deep = false
		for j in 40:
			m.play.step(.05)
		ok("up again", absf(m.play.y + .88 - Place.water(m.P.p.x, m.P.p.y)) < .12)
		gone += 1
		# back the way they came, then any way that leads ashore
		for a in [0., .5, -.5, 1., -1., 1.6, -1.6, 2.4, -2.4, PI]:
			for j in 160:
				if not m.play.wet:
					break
				m.play.paddle((p - m.P.p as Vector2).normalized().rotated(a), true, .05)
				m.play.step(.05)
			if not m.play.wet:
				break
		run(1.6)
		if m.play.wet: # round a quay or a rock: Z takes you back to where you jumped
			far_ += 1
			m.doing("swim")
			ok("Z brings you back", m.P.p.distance_to(p) < .1)
		ok("ashore from %s" % p, not m.play.wet and Place.stand(m.P.p, .2) and m.P.act == "idle")
		out += int(not m.play.wet)
		m.play.wet = false
		m.play.deep = false
		m.play.dip = {}
		m.P.act = "idle"
	print("in ", tried, " out ", out, ", by Z ", far_)
	ok("mostly by themselves", far_ < tried / 5)
	# Each thing on the bottom comes up in your hands.
	to(Vector2(0, 21))
	m.play.wet = true
	m.P.p = Vector2(0, 40)
	m.P.act = "swim"
	run(1.5)
	m.play.sea.map(func(q): q.n.queue_free())
	m.play.sea.clear()
	for k in Play.SEA:
		m.play.sea_wait = 99. # only what is put there: a chance shell nearby is somebody else's
		var had: int = m.play.have(k) # a dive at one of the seventy places may have brought one up already
		var n := Goods.make(k)
		m.play.add_child(n)
		m.play.sea.append({k = k, p = m.P.p + Vector2(.2, 0), n = n})
		m.doing("act")
		run(3.)
		ok("a %s" % k, m.play.have(k) == had + 1 and not m.play.deep)
		run(2.)
	m.play.deep = true
	m.play.under = 0.
	m.play.sea_wait = 99.
	m.play.sea.map(func(q): q.n.queue_free())
	m.play.sea.clear()
	run(8.5)
	ok("breath brings you up", not m.play.deep)
