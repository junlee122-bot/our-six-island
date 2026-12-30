extends SceneTree
## godot --headless --path godot --script check.gd
## Walks every road from end to end and into every front yard.
func walk(p: Vector2, to: Vector2) -> Vector2:
	var y := Place.walk_y(p.x, p.y)
	for i in 400:
		if p.distance_to(to) < .5:
			break
		var q := Place.slide(p, p + (to - p).normalized() * .1, y)
		if q == p:
			break
		p = q
		y = lerpf(y, Place.walk_y(p.x, p.y), .6)
	return p

## Can you get there at all, going round fences and trees?
func reach(from: Vector2, to: Vector2) -> bool:
	var o := from.snapped(Vector2(.4, .4))
	var seen := {o: Place.walk_y(o.x, o.y)}
	var todo: Array[Vector2] = [o]
	while todo:
		var p: Vector2 = todo.pop_front()
		if p.distance_to(to) < .8:
			return true
		for v in [Vector2(.4, 0), Vector2(-.4, 0), Vector2(0, .4), Vector2(0, -.4)]:
			var q: Vector2 = (p + v).snapped(Vector2(.4, .4))
			if seen.has(q) or q.distance_to(to) > from.distance_to(to) + 8.:
				continue
			if Place._ok(p, q, seen[p], .3):
				seen[q] = Place.walk_y(q.x, q.y)
				todo.append(q)
	return false

func _init() -> void:
	Place.setup(JSON.parse_string(FileAccess.get_file_as_string("res://baked/land.json")))
	var bad := 0
	for r in Place.d.roads:
		for way in 2:
			var c: Array = r.c.duplicate()
			if way:
				c.reverse()
			var p := Vector2(c[0][0], c[0][1])
			for i in range(1, c.size()):
				var to := Vector2(c[i][0], c[i][1])
				p = walk(p, to)
				if p.distance_to(to) > 1.6:
					print("STUCK ", r.id, " way ", way, " at ", p.snapped(Vector2(.1, .1)), " going to ", to, " ground ", Place.ground(p.x, p.y), " -> ", Place.ground(to.x, to.y))
					bad += 1
					break
	for b in Place.d.places:
		var near := 1e9
		var at := Vector2.ZERO
		for r in Place.d.roads:
			for q in r.c:
				var d := Vector2(q[0], q[1]).distance_to(Vector2(b.door[0], b.door[1]))
				if d < near:
					near = d
					at = Vector2(q[0], q[1])
		if not reach(at, Vector2(b.door[0], b.door[1])):
			print("DOOR ", b.id, " cannot be reached from ", at, " door ", b.door)
			bad += 1
	print("roads ", Place.d.roads.size(), " places ", Place.d.places.size(), " problems ", bad)
	quit(int(bad > 0))
