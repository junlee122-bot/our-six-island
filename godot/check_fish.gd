extends SceneTree
## Fishes from beginning to end, many times, with nobody at the keys: lake, then sea.
##   godot --headless --path godot --script check_fish.gd
var bad := 0
func _init() -> void:
	seed(7)
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	var out := {}
	for place in [Vector2(60, -27), Vector2(0, 14)]:
		m.P.p = place
		m.P.a = 0.
		m.P.want = 0.
		m.doing("fish")
		var n := 0
		var took := 0.
		var last := ""
		var seen := []
		while n < 12 and took < 900.:
			m.sea.bot = true
			m.tick(.033)
			took += .033
			if m.sea.phase != last:
				last = m.sea.phase
				if not last in seen:
					seen.append(last)
				if last == "show" or last == "miss":
					n += 1
					var k: String = m.sea.kind + (" " + str(m.sea.cm) + "cm" if last == "show" else " got away")
					out[k] = out.get(k, 0) + 1
			if m.sea.phase == "show" and m.sea.t > 1.5:
				var b: Array = m.nearest()
				if b != ["hook", "가방에 담기"] or m.sea.other() != "놓아주기":
					bad += 1
					print("PROBLEM button ", b)
				m.doing("act")
			if m.P.act == "idle":
				m.doing("fish")
		bad += int(n < 12) # it got stuck somewhere
		print(Place.region(place), ": ", n, " casts in ", int(took), "s, phases ", seen, ", moved ", m.P.p.distance_to(place))
		m.stop()
		if m.sea.on or m.sea.fish or m.hud.card.visible or m.sea.reel.visible:
			bad += 1
			print("PROBLEM left over after stopping")
	# Nobody holds the button: it gets away, and you are free to walk again.
	m.doing("fish")
	var w := 0.
	while m.P.act == "fish" and w < 60.:
		m.sea.bot = not m.sea.phase in ["fight", "miss"]
		m.tick(.033)
		w += .033
	bad += int(m.P.act != "idle" or m.sea.on)
	print("let go: ", "back on your feet" if m.P.act == "idle" and not m.sea.on else "PROBLEM still fishing", " after ", int(w), "s")
	print(out)
	print("in the bag: ", m.purse.mine().bag)
	print("problems ", bad)
	quit(int(bad > 0))
