extends SceneTree
## Works out the residents' roads once, for everybody: words/ways.json. After the island, a shop, a home or an outing has moved:
##   godot --headless --path godot --script bake_ways.gd      (about a minute; look at what it says is missing)
const CELL := .5
const LOW := Vector2(-140., -100.)
const SIZE := Vector2i(560, 344)
var m: Node3D
var a := AStar2D.new()
func _init() -> void:
	go.call_deferred()
func _id(c: Vector2i) -> int:
	return c.y * SIZE.x + c.x
func _at(c: Vector2i) -> Vector2:
	return LOW + Vector2(c) * CELL
func go() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	for q in m.crowd: # nobody stands in the way of a road
		Place.drop_solid(q.who)
	Place.drop_solid("gabung")
	var road := {}
	for r in Place.d.roads:
		for p in r.c:
			var w := ceili((r.w + .2) / CELL)
			var c := Vector2i(((Vector2(p[0], p[1]) - LOW) / CELL).round())
			for x in range(-w, w + 1):
				for y in range(-w, w + 1):
					if Vector2(x, y).length() * CELL <= r.w + .2:
						road[c + Vector2i(x, y)] = true
	var y_ := {}
	for z in SIZE.y:
		for x in SIZE.x:
			var c := Vector2i(x, z)
			var p := _at(c)
			var y := Place.walk_y(p.x, p.y)
			if Place.span(p.x, p.y) or y > .3 and Place.water(p.x, p.y) - y < .02:
				if Place._ok(p, p, y, .3):
					y_[c] = y
					a.add_point(_id(c), p, 1. if road.has(c) or Place.span(p.x, p.y) else 1.9)
	for c in y_:
		for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
			var n: Vector2i = c + v
			if y_.has(n) and _free(_at(c), _at(n)):
				a.connect_points(_id(c), _id(n))
	print("cells ", y_.size())
	var nodes := {pier = Days.PIER}
	for d in m.shop.doors + m.shop.shut_doors:
		if not Shop.is_home(d.id):
			nodes["door:" + d.id] = d.out
	for v in m.VILLAGERS:
		nodes["at:" + v[0]] = Vector2(v[2], v[3])
	for g in Guests.ALL:
		nodes["at:" + g[0]] = Vector2(g[2].day[0], g[2].day[1])
		nodes["at:" + g[0] + ".dusk"] = Vector2(g[2].dusk[0], g[2].dusk[1])
	var ends := {}
	for w in Days.SOLO:
		for i in 2:
			ends["out:%s.%d" % [w, i]] = Vector2(Days.SOLO[w].stops[i][0], Days.SOLO[w].stops[i][1])
	for f in Days.FAIR.values() + Days.BREAKS + Glint.STOPS:
		ends["out:" + f.id] = Vector2(f.at[0], f.at[1])
	for i in Days.PAIRS.size():
		for j in 2:
			ends["out:p%d.%d" % [i, j]] = Vector2(Days.PAIRS[i].at[j][0], Days.PAIRS[i].at[j][1])
	for k in Town.PLACES:
		for j in 2:
			ends["out:@%s.%d" % [k, j]] = Vector2(Town.PLACES[k].at[j][0], Town.PLACES[k].at[j][1])
	nodes.lap = Days.LAP
	for k in ends:
		if not Place.stand(ends[k], .32):
			var q := Place.free_near(ends[k])
			print("moved ", k, " by %.2f" % q.distance_to(ends[k]))
			ends[k] = q
		nodes[k] = ends[k]
	var want := {} # every way somebody may have to go
	for j in 2: # from one place where two meet to the next
		var o := Town.PLACES.keys().map(func(q): return "out:@%s.%d" % [q, j])
		for x in o.size():
			want["lap>" + o[x]] = true
			for y in range(x + 1, o.size()):
				want[o[x] + ">" + o[y]] = true
	for v in m.VILLAGERS:
		if Cast.temper(v[0]).has("back") and not Cast.row(v[0]).get("counter", false):
			for k in {Days.node(v[0], "", "day"): 1, Days.node(v[0], Nests.WORK.get(v[0], "")): 1}.merged({charong = {"door:tea": 1}, shanks = {"door:tavern": 1}, ttukkang = {"door:mend": 1}, danchu = {"pier": 1}, naru = {"pier": 1}, dami = {"pier": 1}}.get(v[0], {})):
				for q in Town.PLACES:
					for j in 2:
						want[k + ">out:@%s.%d" % [q, j]] = true
	for v in m.VILLAGERS:
		var w: String = v[0]
		var l := {}
		for t in ["day", "dusk", "night"]:
			for r in ([""] + (["mend"] if w == "ttukkang" else [])):
				l[Days.node(w, r, t)] = true
		for k in [Nests.WORK.get(w, ""), Nests.room_of(w)] + {muzan = ["antique", "parlor"], shanks = ["cabin", "tavern"], jeong = ["playhouse"], charong = ["tea"], ttukkang = ["tea"]}.get(w, []):
			if k:
				l[Days.node(w, k)] = true
		if not w in ["nasera", "fortune", "jjajang", "hyungman", "bongmison", "thresh", "jeong"]:
			l.pier = true
		if Nests.WORK.has(w) or w in ["shanks", "charong"]: # never on the step outside
			l.erase("at:" + w)
		var ks := l.keys()
		for i in ks.size():
			for j in range(i + 1, ks.size()):
				want[ks[i] + ">" + ks[j]] = true
		if w == Glint.WHO:
			for i in [0, 2]:
				want["out:%s>out:%s" % [Glint.STOPS[i].id, Glint.STOPS[i + 1].id]] = true
		for f in Days.BREAKS + Glint.STOPS:
			if f.who == w:
				for k in ks:
					want[k + ">out:" + f.id] = true
		if Days.SOLO.has(w):
			var o := ["out:%s.0" % w, "out:%s.1" % w]
			for p in Days.PAIRS.size():
				if w in Days.PAIRS[p].who:
					o.append("out:p%d.%d" % [p, Days.PAIRS[p].who.find(w)])
			want[o[0] + ">" + o[1]] = true
			for f in Days.FAIR.values():
				if f.who == w:
					o.append("out:" + f.id)
			for x in o:
				for k in ks if w != "shanks" else ks + ["door:tavern"]:
					want[k + ">" + x] = true
	var ways := {}
	var far := 0.
	for k in want:
		var q: PackedStringArray = k.split(">")
		if q[0] == q[1]:
			continue
		var l := _way(nodes[q[0]], nodes[q[1]])
		if l.is_empty():
			print("MISSING ", k)
			continue
		var n := 0.
		for i in range(1, l.size()):
			n += l[i - 1].distance_to(l[i])
		far = maxf(far, n)
		ways[k] = l.map(func(p): return [snappedf(p.x, .01), snappedf(p.y, .01)])
	# how far behind the spot where you knock the door itself is, and how high its sill
	var leaf := {}
	for d in m.shop.doors + m.shop.shut_doors:
		if Shop.is_home(d.id):
			continue
		var way := Vector3(sin(d.a), 0., cos(d.a))
		var y: float = Place.walk_y(d.out.x, d.out.y)
		var hits := []
		for up in [.9, 1.2, .25]:
			hits.append(_hit(Vector3(d.p.x, y + up, d.p.y) + way * .3, -way, 4.5))
		var deep := (maxf(hits[0], hits[1]) if maxf(hits[0], hits[1]) < 4. else minf(hits[0], hits[1])) - .3 # a sign or a loaf may hang before it
		var sill := _hit(Vector3(d.p.x, y + 1.1, d.p.y) - way * (deep - .1), Vector3.DOWN, 1.6)
		leaf[d.id] = [snappedf(deep, .01), snappedf(clampf(1.1 - sill, 0., .6), .01)]
		print("door ", d.id, " ", leaf[d.id], " ", hits.map(func(h): return snappedf(h, .01)))
	var f := FileAccess.open("res://words/ways.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({ends = ends.keys().reduce(func(o, k): o[k] = [snappedf(ends[k].x, .01), snappedf(ends[k].y, .01)]; return o, {}), leaf = leaf, ways = ways}))
	f.close()
	print("ways ", ways.size(), " longest %.0f m" % far)
	quit()
var tris := [] # [box in the world, inverse, triangles]
func _hit(from: Vector3, way: Vector3, far: float) -> float:
	if tris.is_empty():
		for n in m.isle.root.find_children("*", "MeshInstance3D", true, false):
			if n.mesh is ArrayMesh:
				tris.append([n.global_transform * n.get_aabb(), n.global_transform.affine_inverse(), n.mesh])
	var best := far
	var ray := AABB(from, Vector3.ZERO).expand(from + way * far).grow(.05)
	for t in tris:
		if not t[0].intersects(ray):
			continue
		if t[2] is ArrayMesh:
			t[2] = t[2].generate_triangle_mesh()
		if t[2] == null:
			continue
		var r: Dictionary = t[2].intersect_ray(t[1] * from, (t[1].basis * way).normalized())
		if r:
			best = minf(best, (t[1].affine_inverse() * r.position - from).length())
	return best
func _free(p: Vector2, q: Vector2) -> bool:
	var n := ceili(p.distance_to(q) / .24)
	var y := Place.walk_y(p.x, p.y)
	var was := p
	for i in range(1, n + 1):
		var o := p.lerp(q, float(i) / n)
		if not Place._ok(was, o, y, .27):
			return false
		y = Place.walk_y(o.x, o.y)
		was = o
	return true
func _clear(p: Vector2, q: Vector2) -> bool:
	return _free(p, q) and _free(q, p)
func _way(p: Vector2, q: Vector2) -> Array:
	var i := a.get_closest_point(p)
	var j := a.get_closest_point(q)
	var l: Array = Array(a.get_point_path(i, j))
	if l.is_empty():
		return []
	l[0] = p
	l[-1] = q
	return _less(l)
## Fewer corners, but never further than a step from the road that was found.
func _less(l: Array) -> Array:
	if l.size() < 3:
		return l
	var a_: Vector2 = l[0]
	var b_: Vector2 = l[-1]
	var most := 0.
	var at := 0
	for i in range(1, l.size() - 1):
		var d: float = Geometry2D.get_closest_point_to_segment(l[i], a_, b_).distance_to(l[i])
		if d > most:
			most = d
			at = i
	if most < .55 and _clear(a_, b_):
		return [a_, b_]
	at = at if at else l.size() / 2
	return _less(l.slice(0, at + 1)).slice(0, -1) + _less(l.slice(at))
