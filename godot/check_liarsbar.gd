extends SceneTree
## The same matches as godot-forge/cards/trace.mjs, played by the port: every view after every step has to be the same.
func flat(v) -> String:
	if v == null:
		return "null"
	if v is Array:
		return "[%s]" % ",".join(v.map(flat))
	if v is Dictionary:
		var k: Array = v.keys().map(func(q): return str(q))
		k.sort()
		return "{%s}" % ",".join(k.map(func(q): return "%s:%s" % [q, flat(v[q])]))
	if v is bool:
		return "true" if v else "false"
	return str(v)
var s := 0
func next() -> int:
	s = s * 16807 % 2147483647
	return s
func _initialize() -> void:
	var l: Array = JSON.parse_string(FileAccess.get_file_as_string("res://raw/liarsbar.json"))
	var bad := 0
	var steps := 0
	var pick := func(n: int) -> int: return next() % n
	var rnd := func() -> float: return next() % 1000000 / 1000000.
	for m in l.size():
		var q: Array = l[m]
		var n := int(q[0])
		s = (m * 7919 + 17) % 2147483647
		var g := LiarsBar.fresh("t%d" % m, n, int(q[1]), int(q[2]), null, pick)
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		var k := 0
		while true:
			for i in range(-1, n):
				h.update(flat(LiarsBar.view(g, i)).to_utf8_buffer())
			k += 1
			if g.phase == "over" or g.is_empty():
				break
			var a := LiarsBar.actor(g)
			if a < 0:
				g = LiarsBar.advance(g, pick)
			else:
				var r: float = rnd.call()
				var mv := {kind = "forfeit"} if r < .01 and k > 6 else LiarsBar.fallback(g, a) if r < .08 else LiarsBar.bot(LiarsBar.view(g, a), "easy" if m % 2 else "normal", rnd)
				g = LiarsBar.act(g, a, mv, r < .08 and r >= .01, pick)
		steps += k
		if k != int(q[3]) or g.winner != int(q[4]) or h.finish().hex_encode() != q[5]:
			bad += 1
			print("BAD match ", m, " steps ", k, " of ", q[3], " winner ", g.winner, " of ", q[4])
		for i in n:
			if not LiarsBar.verify(LiarsBar.view(g, i), i):
				bad += 1
				print("BAD promise ", m)
	print("matches ", l.size(), " steps ", steps, " problems ", bad)
	quit(int(bad > 0))
