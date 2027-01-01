extends SceneTree
## Twenty-four ways of taking what is ripe, all as long as the one before them: when it is yours, that it is yours once, where the hands are, in which hand it lies, and what a friend sees (design paper 48).
##   godot --headless --path godot --script check_reap.gd
var bad := 0
var n_ := 0
var m
var p: Purse
var f: Field
func ok(what: String, yes: bool) -> void:
	n_ += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func run(t: float, by := 1. / 60.) -> void:
	while t > .0001:
		m.tick(minf(by, t))
		t -= by
func bag(k: String) -> int:
	return p.mine().bag.reduce(func(a, q): return a + (q.n if q.k == k else 0), 0)
func plant(k: String, at: Vector2, wet := false) -> void:
	m.play.leave()
	m.stop()
	m.P.act = "idle"
	p.mine().bag = []
	p.mine().crops = [[k, at.x, at.y, Purse.day() - 30, wet]]
	m.play.lay()
	m.P.p = at + Vector2(0, .8)
	m.P.goal = null
	m.face(m.P, at)
	m.P.a = m.P.want
func box(n: Node3D) -> AABB: # all of it, in the world
	return n.global_transform * Room._size(n)
func far(q: Vector3, b: AABB) -> float: # from a palm to the nearest of it
	return q.distance_to(q.clamp(b.position, b.end))

func _go() -> void:
	Kst.pin = Kst.dawn(Kst.number(2027, 7, 14)) + 3600. * 7
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	m.become("hohyeon")
	m.begin()
	m.choose("day", "clear", true)
	p = m.purse
	f = m.play.field
	var fig: Figure = m.P.fig
	var s := Vector2.INF
	for r in 900:
		var q: Vector2 = Vector2(20, 24) + Vector2.from_angle(r * 2.4) * sqrt(r) * 1.1
		if Place.stand(q, 1.3) and absf(Place.walk_y(q.x + 1, q.y) - Place.walk_y(q.x - 1, q.y)) < .05:
			s = q
			break
	var C := Figure.clips()
	ok("pulling is as it was, for the sail and for what has no way of its own", C.pull.t == 2.1 and C.pull.keys.size() == 9 and Play.way("nothing") == "pull")
	var seen := {}
	var worst := 0.
	for k in Play.CROPS:
		var w := Play.way(k)
		ok("%s has its own" % k, w == "harvest_" + k)
		var c: Dictionary = C[w]
		ok("%s: as long as the others, in order, and it ends low" % w, is_equal_approx(c.t, 2.1) and c.hold in ["L", "R", "B"] and range(1, c.keys.size()).all(func(i): return c.keys[i].at > c.keys[i - 1].at) and c.keys[-1].at == 2.1)
		seen[JSON.stringify(c.keys)] = k
		for wet in [false, true]:
			plant(k, s, wet)
			var gives: int = Play.CROPS[k].n + int(wet)
			m.play.harvest(0)
			ok("%s is under way" % k, m.P.act == "work" and fig.clip == w and fig.prop == null)
			var here := box(m.play.beds[0]) # all that stands there
			var near := INF
			var t := 0.
			while t < 1.15:
				m.tick(1. / 60.)
				t += 1. / 60.
				if t > .4:
					near = minf(near, minf(far(fig.palm("L"), here), far(fig.palm("R"), here)))
			worst = maxf(worst, near)
			ok("%s: a hand is on it (%.3f)" % [k, near], near < .03)
			ok("%s: not yet yours" % k, bag(k) == 0 and p.mine().crops.size() == 1 and fig.prop == null)
			var net: Dictionary = m.net.seen()
			ok("%s: an older game sees a pull" % k, net.clip == "pull" and net.pot == k)
			run(.07)
			ok("%s: %d of them, in hand: %d" % [k, gives, bag(k)], bag(k) == gives and fig.prop != null)
			ok("%s: the plant is %s" % [k, p.mine().crops], p.mine().crops.size() == int(Play.CROPS[k].again > 0 and Field.season(k)))
			run(.3)
			var held: Vector3 = fig.prop.global_position
			var hand: Vector3 = {L = fig.palm("L"), R = fig.palm("R"), B = (fig.palm("L") + fig.palm("R")) * .5}[c.hold]
			ok("%s lies in the hand: %.3f" % [k, held.distance_to(hand)], held.distance_to(hand) < .06)
			var hb := box(fig.prop)
			var head: Vector3 = fig.sk.global_transform * fig.sk.get_bone_global_pose(fig.bone.head).origin
			run(.2)
			hb = box(fig.prop)
			head = fig.sk.global_transform * fig.sk.get_bone_global_pose(fig.bone.head).origin
			ok("%s leaves the face to be seen: %.2f" % [k, hb.end.y - head.y], hb.end.y - head.y < .12)
			run(.5)
			ok("%s: and over" % k, m.P.act == "idle" and fig.prop == null and fig.clip == "" and m.play.job.is_empty() and bag(k) == gives)
	ok("no two the same: %d" % seen.size(), seen.size() == Play.CROPS.size() and Play.CROPS.size() == 24)
	# broken off on either side of the moment
	for q in [[1.1, 0], [1.25, 1]]:
		plant("carrot", s)
		m.play.harvest(0)
		run(q[0])
		m.play.leave()
		m.P.act = "idle"
		run(1.5)
		ok("left at %.2f: %d" % [q[0], bag("carrot")], bag("carrot") == q[1] * 3 and p.mine().crops.size() == 1 - q[1] and fig.prop == null)
	# what it brings is settled at the moment, not before it
	plant("carrot", s)
	m.play.harvest(0)
	run(.6)
	p.mine().crops[0][4] = true
	run(1.)
	ok("watered meanwhile: %d" % bag("carrot"), bag("carrot") == 4)
	plant("carrot", s)
	m.play.harvest(0)
	run(.6)
	p.mine().bag = range(Purse.POCKETS).map(func(i): return {k = "compost", n = Purse.PILE, cm = 0.})
	run(2.)
	ok("full at the last moment: it stays", p.mine().crops.size() == 1 and fig.prop == null and m.P.act == "idle")
	plant("carrot", s)
	m.play.harvest(0)
	run(.6)
	p.mine().crops = []
	run(2.)
	ok("gone from the page meanwhile", bag("carrot") == 0 and p.mine().bag.is_empty() and m.P.act == "idle")
	# once, however slow the picture is
	for by in [1. / 15., 1. / 30., 1. / 60., 2.5]:
		plant("watermelon", s)
		m.play.harvest(0)
		run(3., by)
		ok("at %.3f a frame: %d" % [by, bag("watermelon")], bag("watermelon") == 1 and p.mine().crops.is_empty() and fig.prop == null)
	# along a row, a different way in each square
	f.own().hoe = true
	f.own().at = [s.x, s.y]
	f.own().a = 0.
	f.own().n = 0
	f.own().tilled = [0, 1, 2]
	if f.squares(f.page()).size() >= 3:
		for by in [1. / 15., 1. / 60.]:
			m.play.leave()
			p.mine().bag = []
			var ks := ["strawberry", "radish", "watermelon"]
			p.mine().crops = range(3).map(func(i): return [ks[i], Field.spot(f.page(), i).x, Field.spot(f.page(), i).y, Purse.day() - 30, false])
			m.play.lay()
			var a := Field.spot(f.page(), 0)
			m.P.p = a + Vector2(0, .6)
			m.face(m.P, a)
			f.held = true
			m.play.harvest(0)
			var ways := []
			for i in ceili(6. / by):
				m.tick(by)
				if fig.clip != "" and fig.clip not in ways:
					ways.append(fig.clip)
			f.held = false
			ok("a row at %.3f: %s %s" % [by, ways, p.mine().bag], ways == ["harvest_strawberry", "harvest_radish", "harvest_watermelon"] and bag("strawberry") == Play.CROPS.strawberry.n and bag("radish") == 2 and bag("watermelon") == 1 and fig.prop == null)
	else:
		print("no field laid out here")
	# and as a friend sees it
	for q in [[{act = "work", clip = "pull", pot = "pansy", n = 3}, "harvest_pansy"], [{act = "work", clip = "pull", n = 4}, "pull"], [{act = "work", clip = "pull", pot = "a_new_one", n = 5}, "pull"]]:
		ok("a friend: %s" % [q], load("res://mates.gd").way(q[0]) == q[1])
	print("the farthest first touch %.3f" % worst)
	print("asked %d problems %d" % [n_, bad])
	m.queue_free()
	await process_frame
	quit(mini(bad, 1))
