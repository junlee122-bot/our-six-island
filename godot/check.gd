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
		var e := walk(at, Vector2(b.door[0], b.door[1]))
		if e.distance_to(Vector2(b.door[0], b.door[1])) > 1.4:
			print("DOOR ", b.id, " stopped ", e.snapped(Vector2(.1, .1)), " door ", b.door)
			bad += 1
	print("roads ", Place.d.roads.size(), " places ", Place.d.places.size(), " problems ", bad)
	quit()
