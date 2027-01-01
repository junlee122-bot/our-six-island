extends SceneTree
## godot --headless --path godot --script check_haul.gd [-- leans] : carry and push everything in every yard, drink, lean on every wall and trunk
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		if bad < 30:
			print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
var m
func run(s: float) -> void:
	for i in int(s / .05):
		m.tick(.05, false)
func thing(k: String) -> Dictionary:
	return m.haul.all.filter(func(it): return it.k == k and it.who == m.me.who)[0]
## Beside a thing, looking at it, on the first free side.
func beside(it: Dictionary, side := -1) -> bool:
	var k: Dictionary = Haul.KINDS[it.k]
	for i in 4:
		if side >= 0 and i != side:
			continue
		var n := [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][i] as Vector2
		var q: Vector2 = it.p + (n * ((k.w if n.x else k.d) + .5)).rotated(-it.a)
		if Place.stand(q, .3):
			m.P.p = q
			m.P.act = "idle"
			m.P.a = atan2(it.p.x - q.x, it.p.y - q.y)
			m.P.want = m.P.a
			return true
	return false

func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.alone = 9999.
	if "leans" in OS.get_cmdline_user_args():
		await leans()
		return
	var t0 := Time.get_ticks_msec()
	m.haul.lay()
	print("laying out takes ", Time.get_ticks_msec() - t0, " ms")
	for s in m.haul.stands:
		var got := false
		for i in 12:
			var q: Vector2 = s + Vector2.from_angle(i * PI / 6.) * 1.3
			if Place.stand(q, .3):
				m.P.p = q
				got = got or m.nearest()[0] == "tea"
		ok("tea at %s" % s, got)
	var carried := 0
	var pushed := 0
	var far := 0.
	for who in m.FRIENDS:
		m.become(who)
		var h: Dictionary = m.haul.home(who)
		for k in Haul.KINDS.keys().filter(func(q): return not Haul.KINDS[q].has("price") and not Haul.KINDS[q].has("gift") and q != "kitchen"): # the furniture is for indoors: check_home
			var it := thing(k)
			ok("%s has a place for the %s" % [who, k], it.p != Vector2.ZERO and m.haul.fits(it, it.p, it.a))
			if it.p == Vector2.ZERO:
				continue
			ok("%s can reach the %s" % [who, k], beside(it))
			ok("the button says so: %s" % [m.nearest()], m.nearest() and m.nearest()[0] in ["push", "lift"] or m.neighbour())
			if not Haul.KINDS[k].heavy:
				m.haul.lift(it)
				ok("lifting", m.P.act == "haul")
				run(1.3)
				ok("%s in the arms of %s" % [k, who], m.haul.carrying() and m.P.act == "idle" and it.n.position.y > m.P.fig.root.position.y + .25)
				m.doing("dance")
				ok("no dancing with full arms", m.P.act == "idle")
				m.feel("joy")
				ok("nor cheering", not m.P.fig.feel_on)
				# to a free place, turned a little, and down
				var done := false
				for i in 80:
					m.P.p = Vector2(h.x, h.z) + Vector2.from_angle(i * 2.4) * (3.6 + i * .08)
					if not Place.stand(m.P.p, .3):
						continue
					m.P.a = i * 1.7
					m.P.want = m.P.a
					m.tick(.05, false)
					m.doing("wave")
					if m.haul.put():
						done = true
						break
				ok("%s finds a new place for the %s" % [who, k], done)
				run(.8)
				ok("down", not m.haul.busy() and absf(it.n.position.y - Place.walk_y(it.p.x, it.p.y)) < .01 and m.haul.fits(it, it.p, it.a))
				run(1.2)
				ok("hands free", m.P.act == "idle" and m.P.fig.clip == "" and not m.P.fig.load_on)
				carried += 1
			else:
				for side in 4:
					if not beside(it, side):
						continue
					var was: Vector2 = it.p
					m.haul.push(it)
					ok("pushing", m.P.act == "push")
					var way: Vector2 = m.haul.shove.dir
					for i in 40:
						m.haul.shoving(way, .05)
						ok("stays where it may: %s %s" % [who, k], i % 8 or m.haul.fits(it, it.p, it.a))
						ok("%s does not walk into a wall" % who, absf(Place.walk_y(m.P.p.x, m.P.p.y) - Place.walk_y(it.p.x, it.p.y)) < .3)
					far = maxf(far, was.distance_to(it.p))
					pushed += int(was.distance_to(it.p) > .3)
					m.doing("wave")
					for i in 5:
						m.haul.shoving(-way, .05)
					m.tick(.05, false)
					ok("let go", m.P.act == "idle" and not m.haul.busy())
		ok("written down", m.purse.mine().yard.size() == 6)
		# sitting on the stool, on the platform, and lying there
		var stool := thing("stool")
		if beside(stool):
			m.doing("rest")
			run(1.5)
			ok("%s on a stool" % who, m.P.act == "sit" and m.P.fig.pose == "chair" and m.P.p.distance_to(stool.p) < .1)
			m.doing("act")
			run(.6)
			ok("off the stool", m.P.act == "idle" and Place.stand(m.P.p, .28))
		var deck := thing("deck")
		if beside(deck, 0) or beside(deck):
			m.doing("rest")
			run(1.4)
			ok("%s on the platform" % who, m.P.act == "sit" and absf(m.P.fig.seat - .385) < .01)
			m.doing("rest")
			run(1.5)
			var top: float = m.P.fig.sk.get_bone_global_pose(m.P.fig.bone.hips).origin.y
			ok("%s lies on it, hips %.2f" % [who, top], m.P.fig.pose == "lie" and top > .48 and top < .62)
			m.doing("rest")
			run(.8)
			ok("%s off it again" % who, m.P.act == "idle" and Place.stand(m.P.p, .28) and m.P.fig.bed == 0.)
	print("carried ", carried, ", pushed ", pushed, " times, the furthest %.1f m" % far)
	# Kept: the book of what is where survives being written and read.
	var before: Array = m.purse.mine().yard.duplicate(true)
	m.purse.save("user://check_haul.json")
	var p2 := Purse.new()
	p2.open("user://check_haul.json")
	p2.who = m.me.who
	ok("kept on paper", str(p2.mine().yard) == str(before))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://check_haul.json"))
	m.haul.lay()
	for b in before:
		for it in m.haul.all:
			if it.who == m.me.who and it.k == b[0] and it.p.distance_to(Vector2(b[1], b[2])) > .01:
				print("moved: ", b, " now ", it.p, " ", before)
	ok("and put out again just there", m.haul.all.filter(func(it): return it.who == m.me.who).all(func(it): return before.any(func(b): return b[0] == it.k and it.p.distance_to(Vector2(b[1], b[2])) < .01)))
	# Gone elsewhere with it: it goes back.
	var crate := thing("crate")
	var at: Vector2 = crate.p
	if beside(crate):
		m.haul.lift(crate)
		run(1.2)
		m.go(Vector2(1, 6))
		ok("the crate stayed home", not m.haul.busy() and crate.p.distance_to(at) < .01 and not m.P.fig.load_on)
	ok("not other people's", m.haul.near(m.haul.all.filter(func(it): return it.who != m.me.who)[0].p, 0.).is_empty())
	# Tea.
	m.P.p = m.haul.stands[0] + Vector2(0, 1.4)
	m.doing("tea")
	ok("a cup", m.tea == 4 and m.P.fig.cup != null)
	run(1.)
	for i in 4:
		if i == 1:
			m.P.p = Vector2(3, 8)
			m.doing("rest")
			run(1.2)
		if i == 3:
			m.stop()
			run(.5)
		m.doing("sip" if i == 0 else m.nearest()[0] if m.nearest()[0] == "sip" else "sip")
		ok("a sip", m.P.fig.clip == "sip")
		run(2.8)
		ok("done", m.P.fig.clip == "")
	ok("the cup is gone when it is empty", m.tea == 0 and m.P.fig.cup == null)
	# A resident takes one of their own.
	var q: Dictionary = m.crowd.filter(func(v): return v.who == "lumi")[0]
	q.fig.hold_cup(true)
	q.tea = [3, .2]
	var sips := 0
	var on := false
	for i in 700:
		m.tick(.05, false)
		sips += int(q.fig.clip == "sip" and not on)
		on = q.fig.clip == "sip"
	ok("three sips and it is put away: %d" % sips, sips == 3 and q.fig.cup == null and not q.has("tea"))
	print("problems ", bad)
	quit(1 if bad else 0)

func leans() -> void:
	Place.lean_at(Vector2.ZERO)
	var n := 0
	var l := []
	for v in Place.leans.all.values():
		l.append_array(v)
	for s in l:
		var a: float = s[2] if s[0] else 0.
		var p: Vector2 = s[1] + Vector2(sin(a), cos(a)) * (.45 if s[0] else s[2] + .7)
		if not s[0]:
			for i in 8:
				p = s[1] + Vector2.from_angle(i * PI / 4.) * (s[2] + .7)
				if Place.stand(p, .3):
					break
		if not Place.stand(p, .3) or Place.lean_at(p, 1.).is_empty():
			continue
		m.P.act = "idle"
		m.P.p = p
		m.doing("lean")
		ok("leaning at %s" % p, m.P.act == "lean")
		for i in 8:
			m.P.fig.update(.05, 0., "lean", 0., 0., 0.)
		m.doing("act")
		ok("away from it at %s" % p, m.P.act == "idle" and Place.stand(m.P.p, .28))
		n += 1
	print("leaned ", n, " of ", l.size(), " problems ", bad)
	quit(1 if bad else 0)
