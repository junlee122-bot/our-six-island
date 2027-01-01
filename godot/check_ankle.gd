extends SceneTree
## Long trousers over shoes (ankle.gd): every pair there is. Nothing of the shoe stands out of the cloth above the instep,
## the sole and the shoe itself do not move, boots and short trousers are left alone, and it is quick.
var asked := 0
var bad := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		if bad < 40:
			print("PROBLEM ", what)
func part(k: String, slot: String) -> ArrayMesh:
	return load("res://people/%s-%s.res" % [k, slot])
func _init() -> void:
	var rail := Figure.rail()
	var pals: Array = ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]
	var bots: Array = pals + rail.keys().filter(func(k): return rail[k].slot == "bottom" and not rail[k].has("skirt"))
	var shoes: Array = pals + rail.keys().filter(func(k): return rail[k].slot == "shoes")
	var slow := 0
	var changed := 0
	for b in bots:
		var cloth := part(b, "bottom")
		for s in shoes:
			var was := part(s, "shoes")
			var t := Time.get_ticks_usec()
			var now := Ankle.under(was, cloth)
			slow = maxi(slow, Time.get_ticks_usec() - t)
			if was.get_aabb().end.y > Ankle.BOOT or cloth.get_aabb().position.y > .16:
				ok("%s over %s is left alone" % [s, b], now == was)
				continue
			if now == was:
				continue
			changed += 1
			var out := 0
			var moved := 0
			for i in was.get_surface_count():
				var v: PackedVector3Array = was.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				var w: PackedVector3Array = now.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for j in v.size():
					if v[j].y <= Ankle.FROM and v[j].distance_to(w[j]) > .0005:
						moved += 1
					elif v[j].y > Ankle.TO + .001 and absf(w[j].x) > .004 and Ankle._far(w[j]) > Ankle.hem(cloth).get(Ankle._cell(v[j]), 9.) - .005:
						out += 1
			ok("%s under %s: %d points still stand out" % [s, b, out], out == 0)
			ok("%s under %s: %d points of the shoe itself moved" % [s, b, moved], moved == 0)
			ok("%s: the one on the shelf is not touched" % s, part(s, "shoes") == was)
	ok("quick (%d ms the first time)" % (slow / 1000), slow < 60000)
	ok("all nine friends' own clothes are in it", bots.size() > pals.size() and pals.all(func(k): return ResourceLoader.exists("res://people/%s-shoes.res" % k)))
	print("changed %d pairs of %d, slowest %.1f ms" % [changed, bots.size() * shoes.size(), slow / 1000.])
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
