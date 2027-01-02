extends SceneTree
## godot --headless --path godot --script check_shore.gd [-- say] : the rule of the waterside. On sand one walks in and out. A bank is stood on top of
## or swum beside: nobody stays on its face, whoever jumps off it gets back up in one go, and whoever was left standing on one can always walk up out of it.
var bad := 0
var asked := 0
var say := false
var m
func ok(what: String, yes: bool) -> void:
	asked += 1
	bad += int(not yes)
	if say or not yes and bad < 20:
		print("ok  " if yes else "BAD ", what)
func _init() -> void:
	say = "say" in OS.get_cmdline_user_args()
	_go.call_deferred()
func at(q: Vector2, a := 0.) -> void:
	m.stop()
	m.play.dip = {}
	m.play.job = {}
	m.play.wet = false
	m.play.deep = false
	m.P.p = q
	m.P.a = a
	m.P.want = a
	m.P.act = "idle"
	m.P.fig.clip = ""
	m.tick(.03, true)
## The water beside this spot: {a: which way, face: whether a bank is in between}, or {}.
static func waterside(q: Vector2) -> Dictionary:
	var g := Place.walk_y(q.x, q.y)
	for k in 8:
		var v := Vector2(sin(k * TAU / 8.), cos(k * TAU / 8.)) * .3
		var e := q + v
		if Place._ok(q, e, g, .3) or Place.solid(e, .3):
			continue
		var y := Place.walk_y(e.x, e.y)
		if y < g and Place.steep(e, y) and Place._wet_below(e, y):
			return {a = k * TAU / 8., face = true}
		if Place.water(e.x, e.y) - Place.ground(e.x, e.y) > .22:
			return {a = k * TAU / 8., face = false}
	return {}
## In, and back again: first the way he came, and if something stands there, straight at the nearest land.
func round_trip(q: Vector2) -> bool:
	m.doing("swim")
	for i in 50:
		m.tick(.033)
	for i in 420:
		var back: Vector2 = (q - m.P.p).normalized() if i < 210 else Play._uphill(m.P.p)
		m.play.paddle(back if m.play.dip.is_empty() else Vector2.ZERO, false, .033)
		m.tick(.033)
		if not m.play.wet and m.play.dip.is_empty():
			break
	var there: bool = not m.play.wet and Place.stand(m.P.p)
	if not there:
		print("still in it: from %s, at %s" % [q, m.P.p])
	return there
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	m.c.wide = false
	for i in 3:
		m.tick(.05, true)
	seed(3)
	var n := [0, 0]
	var jumps := [0, 0]
	var out := [0, 0]
	var rod := 0
	for t in 400000:
		if n[0] >= 30 and n[1] >= 70:
			break
		var q := Vector2(randf_range(-190., 190.), randf_range(-165., 118.))
		var h := Place.ground(q.x, q.y) - Place.water(q.x, q.y)
		if h < -.5 or h > 3. or not Place.stand(q):
			continue
		var w := waterside(q)
		if w.is_empty() or n[int(w.face)] >= [30, 70][int(w.face)]:
			continue
		var k := int(w.face)
		n[k] += 1
		at(q, w.a)
		rod += int(w.face and Place.shore(q, w.a) != null)
		if m.play.edge() == null:
			continue
		jumps[k] += 1
		out[k] += int(round_trip(q))
	print("sand: %d places, %d to swim from, %d back out. Banks: %d tops, %d to jump from, %d back up, a line can be cast from %d" % [n[0], jumps[0], out[0], n[1], jumps[1], out[1], rod])
	ok("one gets out again wherever one went in, by the sand", jumps[0] > 20 and out[0] == jumps[0])
	ok("and by a bank", jumps[1] > 40 and out[1] == jumps[1])
	ok("fishing from the top of a bank is as it was", rod > 55)
	var stone := 0 # a stone stands on the crest here, right before whoever swims straight back
	for i in 12:
		at(Vector2(-11.95, 13.95) + Vector2.from_angle(i * TAU / 12.) * .12, 3.927)
		stone += int(m.play.edge() == null or round_trip(m.P.p))
	ok("and past a stone on the bank", stone == 12)
	var faces := 0
	var up := 0
	for i in 200000: # left standing on a face, by a page of an older island: one walks up, and is never stuck
		if faces >= 60:
			break
		var q := Vector2(randf_range(-190., 190.), randf_range(-165., 118.))
		var y := Place.walk_y(q.x, q.y)
		if Place.ground(q.x, q.y) < Place.water(q.x, q.y) or Place.solid(q, .5) or not Place.span(q.x, q.y).is_empty() or not Place.steep(q, y) or not Place._wet_below(q, y) or Place.bank(q, y) > Place.BANK: # steeper than that nobody ever could
			continue
		faces += 1
		var p := q
		for j in 60:
			p = Place.slide(p, p + Play._uphill(p) * .1, Place.walk_y(p.x, p.y))
			if Place.stand(p):
				break
		if not Place.stand(p): # a hedge or a post on the crest: along it, then
			for s in 16:
				p = q
				for j in 60:
					p = Place.slide(p, p + Vector2.from_angle(s * TAU / 16.) * .1, Place.walk_y(p.x, p.y))
					if Place.stand(p):
						break
				if Place.stand(p):
					break
		up += int(Place.stand(p))
		if not Place.stand(p):
			print("stuck at ", q)
	# the small jetty of the eastern bay: from the sand up to its far end and back, in the middle and along both edges, and nothing in between to jump
	for lane in [0., .5, -.5, .8, -.8]:
		for back in [false, true]:
			var way: Array = [Vector2(66., 58.1), Vector2(63.7, 57.74), Vector2(58.4, 57.0), Vector2(45.6, 59.87)]
			var off: Array = []
			for i in way.size():
				var v: Vector2 = way[mini(i + 1, 3)] - way[maxi(i - 1, 0)]
				off.append(way[i] + v.normalized().orthogonal() * lane)
			if back:
				off.reverse()
			var at: Vector2 = off[0]
			for g: Vector2 in off.slice(1):
				for k_ in 800:
					if at.distance_to(g) < .06:
						break
					at = Place.slide(at, at.move_toward(g, .05), Place.walk_y(at.x, at.y))
			ok("the small jetty, %.1f to the side, %s: got to %s" % [lane, "ashore" if back else "out", at], at.distance_to(off[-1]) < .3)
	print("faces %d, walked up out of %d" % [faces, up])
	ok("nobody is stuck on a face", faces >= 60 and up == faces)
	print("asked %d problems %d" % [asked, bad])
	m.free()
	quit(1 if bad else 0)
