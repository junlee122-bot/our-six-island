extends SceneTree
## The hall through the year (eaves.gd): what hangs there each month, one cup and two, when it rests, the way to everything, and that nothing of it is kept.
##   godot --headless --path godot --script check_eaves.gd
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	go.call_deferred()
func run(t: float) -> void:
	for i in int(t / .05):
		m.tick(.05)
func names(l: Array) -> Array:
	return l.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion()).map(func(n): return n.get_child(0).name if n.get_child_count() else "")
func go() -> void:
	Kst.pin = Kst.dawn(Kst.number(2027, 1, 10)) + 6. * 3600.
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.begin()
	m.title.visible = false
	m.started = true
	m.become("minseo")
	var e: Eaves = m.eaves
	var want := [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 0]
	for mo in 12:
		Kst.pin = Kst.dawn(Kst.number(2027, mo + 1, 1)) + 60.
		ok("month %d" % (mo + 1), Eaves.now() == want[mo])
		Kst.pin -= 120. # before five in the morning it is still the day before
		ok("the minute before, month %d" % (mo + 1), Eaves.now() == want[(mo + 11) % 12])
	for k in Eaves.NAMES:
		for g in ["knot", "tie", "sip"]:
			ok("there is a %s for %s" % [g, k], ResourceLoader.exists("res://goods/%s%s.scn" % [g, k]))
	var was := JSON.stringify(m.purse.mine())
	for mo in [1, 4, 7, 10]:
		Kst.pin = Kst.dawn(Kst.number(2027, mo, 10)) + 6. * 3600.
		m.go(Vector2(0, 30))
		run(.3)
		var k := Eaves.now()
		ok("outside it hangs %d" % mo, e.on == k and e.knots.size() == 2 and e.knots.all(func(n): return is_instance_valid(n) and n.is_inside_tree()))
		m.go(Vector2(0, -8))
		run(.3)
		var held: int = e.on
		Kst.pin += 100. * 86400.
		run(.2)
		ok("nothing is changed over your head %d" % mo, e.on == held)
		Kst.pin -= 100. * 86400.
		m.go(Shop.base("hall") + Vector2(0, 2.4))
		run(.4)
		ok("inside %d" % mo, e.in_ == k and e.room == m.shop.room and e.laid.size() >= 5)
		ok("still %d" % mo, e.runs.is_empty())
		var n: int = m.shop.room.get_child_count()
		# everything in the room can still be reached
		for q in Shop.ROOMS.hall.touch:
			var p: Vector2 = Shop.base("hall") + Vector2(q[1], q[2])
			ok("room to stand at %s" % q[0], not Place.solid(p, .2))
		# one cup
		m.go(Shop.base("hall") + Eaves.SHELF)
		run(.1)
		m.P.fig.hold_cup(true)
		run(.8)
		ok("one cup, one half %d" % mo, e.runs.size() == 1 and e._way(0) > .9 and e._way(1) == 0. and e._both() == 0.)
		run(4.)
		ok("and it comes to rest, and does not begin again %d" % mo, e.runs.is_empty())
		# another beside it
		m.P.fig.hold_cup(false)
		run(.1)
		m.P.fig.hold_cup(true)
		var o: Mate = m.net._mate("dowon")
		o.here = true
		o.p = Shop.base("hall") + Eaves.SHELF + Vector2(-.7, .3)
		o.fig.hold_cup(true)
		e.step(.05)
		for i in 14:
			e.step(.05)
		ok("two cups, both halves %d: %s" % [mo, e.runs], e.runs.size() == 2 and e._both() > .9)
		for i in 90:
			e.step(.05)
		ok("rest again %d" % mo, e.runs.is_empty())
		# far from the shelf nobody is watched
		o.fig.hold_cup(false)
		e.step(.05)
		o.p = Shop.base("hall") + Vector2(-4., 2.)
		o.fig.hold_cup(true)
		e.step(.05)
		ok("a cup by the door stirs nothing %d" % mo, e.runs.is_empty())
		# away in a story of their own they are not here at all
		o.fig.hold_cup(false)
		e.step(.05)
		o.p = Shop.base("hall") + Eaves.SHELF
		o.off = true
		o.fig.hold_cup(true)
		e.step(.05)
		ok("nor the cup of somebody who is not to be seen %d" % mo, e.runs.is_empty())
		m.net.mates.erase("dowon")
		o.free_()
		# and while there is music it rests, and nothing is made up for afterwards
		m.P.fig.hold_cup(false)
		e.step(.05)
		m.play.tune = "harp"
		m.P.fig.hold_cup(true)
		for i in 10:
			e.step(.05)
		ok("rests during music %d" % mo, e.runs.is_empty())
		m.play.tune = ""
		for i in 10:
			e.step(.05)
		ok("and is not made up for %d" % mo, e.runs.is_empty())
		m.P.fig.hold_cup(false)
		ok("nothing was added by it %d" % mo, m.shop.room.get_child_count() == n)
		# the day turns while you are in there
		Kst.pin += 92. * 86400.
		run(.3)
		ok("the season turns inside as well %d" % mo, e.in_ == Eaves.now() and e.in_ != k)
		await process_frame
		var l: Node3D = m.shop.room
		ok("and only one of them lies there %d" % mo, e.laid.all(func(q): return is_instance_valid(q) and q.get_parent() == l))
		Kst.pin -= 92. * 86400.
		m.go(Vector2(0, 30))
		run(.6)
		ok("left behind: nothing %d" % mo, e.laid.is_empty() and e.room == null)
	m.P.fig.hold_cup(false)
	ok("nothing of it is kept", not JSON.stringify(m.purse.mine()).contains("eaves") and JSON.stringify(m.purse.mine()).length() - was.length() < 400)
	print("asked %d, %d problems" % [asked, bad])
	m.free()
	quit(1 if bad else 0)
