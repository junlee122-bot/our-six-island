extends SceneTree
## Gwen's chair: the board of every month, paying, going back, keeping; then every cut on every friend, looking for missing pieces.
##   godot --headless --path godot --script check_salon.gd
var bad := 0
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
	if not yes or not what.begins_with("."):
		print("  ok   " if yes else "  BAD  ", what)
func _init() -> void:
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	var p: Purse = m.purse
	var go := func(s: float) -> void:
		var t := 0.
		while t < s:
			m.tick(.033)
			t += .033
	print("the board")
	var cuts := Salon.cuts()
	var n := range(1, 13).map(func(k): return Salon.board(k).size())
	ok("%d cuts, this many each month: %s" % [cuts.size(), n], n.min() >= 5 and n.max() <= 10)
	ok("every cut comes round", cuts.keys().all(func(k): return range(1, 13).any(func(q): return Salon.on_board(k, q))))
	Salon.today = 12
	ok("a spring cut waits for March", not Salon.on_board("h_bubble") and Salon.when("h_bubble") in [3, 4])
	print("in the chair")
	for q in m.crowd:
		if q.who == "gwen":
			m.P.p = q.p + Vector2(sin(q.home), cos(q.home)) * 1.6
	go.call(.2)
	m.doing("act")
	ok("gwen talks", m.talking and m.mate.who == "gwen")
	m.next_line(); m.next_line(); m.next_line()
	var wide: float = m.hud.picks.get_combined_minimum_size().x
	ok("the choices fit in the box: %d of 904" % int(wide), wide > 300. and wide <= 904.)
	m.pick(0)
	ok("the salon opens on this month", m.book.visible and m.book.mode == "salon" and m.book.shelf().size() == Salon.board().size() + 1)
	p.mine().beom = 5000
	var was: Dictionary = m.me.duplicate()
	m.book._try("hair", "h_bubble"); m.book._try("dye", "milktea")
	go.call(1.)
	ok("tried on, not paid", m.P.fig.wears.hair == "h_bubble" and p.mine().beom == 5000 and m.me == was)
	m.book._pay()
	ok("a cut from another month cannot be kept", p.mine().beom == 5000 and m.me == was)
	m.book.close()
	go.call(.6)
	ok("back to your own hair", m.P.fig.wears.hair == "seungjun" and m.P.fig.wears.dye == "")
	m.next_line(); m.next_line()
	m.pick(0)
	m.book._try("hair", "h_cloud"); m.book._try("tips", "rose")
	m.book._pay()
	go.call(1.)
	ok("paid 900 and 400", p.mine().beom == 3700 and m.me.hair == "h_cloud" and m.me.tips == "rose")
	Salon.today = 5
	ok("once yours, any month", p.has("hair", "h_cloud") and p.cost({hair = "h_cloud", tips = "rose"}) == 0)
	m.book._try("hair", "seungjun"); m.book._try("tips", "")
	m.book._pay()
	go.call(1.)
	ok("your first hair again, for nothing", p.mine().beom == 3700 and m.me.hair == "seungjun" and m.me.tips == "")
	p.save("user://test_salon.json")
	var o := Purse.new()
	o.open("user://test_salon.json")
	ok("the same after closing the game", o.mine().own == p.mine().own and "hair:h_cloud" in o.mine().own)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_salon.json"))
	m.book.close()
	print("every cut on every friend")
	var seen := 0
	for who in m.FRIENDS:
		var f: Figure = m.P.fig if who == m.me.who else null
		for q in m.crowd:
			if q.who == who:
				f = q.fig
		var body := func() -> Array:
			var l := []
			for c in f.sk.get_children():
				if c is MeshInstance3D and not c.is_queued_for_deletion():
					l.append((c as MeshInstance3D).mesh.resource_path.get_file())
			return l
		var before: Array = body.call()
		var worn := before.filter(func(k): return not "-hair" in k and not "-head" in k)
		for id in cuts.keys() + m.FRIENDS:
			if id == who:
				continue
			f.dress({hair = id, dye = "", tips = ""})
			var now: Array = body.call()
			seen += 1
			var want: Array = [id + "-hair.res", "bare-%s-head.res" % who, "bare-%s-brow.res" % who] + ([id + "-tie.res"] if "tie" in Figure.kit.people[id].slots else [])
			ok(". %s on %s: hair, face, brows and the same clothes %s" % [id, who, now], want.all(func(k): return now.count(k) == 1) and now.size() == worn.size() + want.size() and worn.all(func(k): return k in now or k == ""))
		f.dress({hair = who, dye = "", tips = ""})
		ok("%s: exactly as before afterwards" % who, body.call() == before)
	print("tried ", seen, "  problems ", bad)
	quit(bad)
