extends SceneTree
## Hats and bags: all of them on everybody, over every cut and coat there is; whose they are and what they cost; what a newer game put on.
##   godot --headless --path godot --script check_trinket.gd
var n := 0
var bad := 0
func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("  아님  ", what)
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var m: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	var f: Figure = m.P.fig
	var hats := ["", "cap_shore"]
	var bags := ["", "bag_pocket", "bag_blue", "bag_blue:side"]
	# everybody, in what they came in
	var long := 0.
	for who in m.FRIENDS:
		var g := Figure.friend(who, (load("res://people/me.scn") as PackedScene).instantiate())
		root.add_child(g.root)
		for c in hats:
			for b in bags:
				var t0 := Time.get_ticks_usec()
				g.dress({who = who, hair = who, head = who, glasses = who, top = who, bottom = who, shoes = who, dye = "", tips = "", cap = c, bag = b})
				long = maxf(long, Time.get_ticks_usec() - t0)
				_worn(g, "%s %s %s" % [who, c, b], c, b)
		# and off again: everything is the mesh it was
		g.dress({cap = "", bag = ""})
		ok(who + " bare-headed again", g.trinkets.is_empty() and g.skins().all(func(k): return k.get_meta("part", "") != "strap"))
		for k: MeshInstance3D in g.skins():
			if k.get_meta("part", "") == "hair":
				ok(who + "'s own hair, untouched", k.mesh == load("res://people/%s-hair.res" % who))
		g.root.queue_free()
		await process_frame
	print("  가장 오래 걸린 옷 갈아입기 %.1f ms" % (long / 1000.))
	# every cut under the cap
	for id in Salon.cuts():
		f.dress({hair = id, cap = "cap_shore", bag = ""})
		for k: MeshInstance3D in f.skins():
			if k.get_meta("part", "") in ["hair", "tie"]:
				ok("hair %s stays under the cap (%.3f)" % [id, _out(k.mesh)], _out(k.mesh) < 1.02)
	f.dress({hair = "seungjun"})
	# every coat and every skirt under the bags
	var rail := Figure.rail()
	for id in rail:
		if rail[id].slot in ["top", "bottom"]:
			for b in bags.slice(1):
				f.dress({top = "seungjun", bottom = "seungjun", cap = "", bag = b})
				f.dress({rail[id].slot: id})
				_worn(f, id + " " + b, "", b)
		if n % 40 == 0:
			await process_frame
	f.dress(m.own("seungjun"))
	# put aside where it belongs, and back again
	f.dress({cap = "cap_shore", bag = "bag_blue"})
	var seen := func(): return f.trinkets.map(func(q): return q.visible)
	Trinket.see(f, "")
	ok("worn while walking", seen.call().all(func(q): return q))
	Trinket.see(f, "swim")
	ok("not in the water", not true in seen.call())
	f.pose = "chair"
	Trinket.see(f, "sit")
	ok("on a chair the bag is off, the cap is not", seen.call().count(true) == 1)
	f.pose = "cross"
	Trinket.see(f, "sit")
	ok("on the ground both stay", seen.call().all(func(q): return q))
	f.pose = "snug"
	Trinket.see(f, "sit")
	ok("nothing of it in bed", not true in seen.call())
	f.pose = "chair"
	Trinket.see(f, "")
	ok("and worn again", seen.call().all(func(q): return q))
	f.dress({cap = "", bag = ""})
	# whose they are
	var p: Purse = m.purse
	p.who = "seungjun"
	var me: Dictionary = p.mine()
	me.beom = 1000
	ok("two are everybody's", p.has("cap", "cap_shore") and p.has("bag", "bag_pocket") and not p.has("bag", "bag_blue") and not p.has("bag", "bag_blue:side"))
	ok("no hat is a bag", not p.has("bag", "cap_shore") and not Trinket.ok("cap", "bag_blue") and not Trinket.ok("bag", "bag_pocket:side") and not Trinket.ok("bag", "bag_blue:side:side"))
	ok("nobody starts with one on", m.own("minseo").cap == "" and m.own("minseo").bag == "")
	ok("it costs 680", p.buy({bag = "bag_blue"}) == 680 and me.beom == 320)
	ok("worn either way for that", p.has("bag", "bag_blue:side") and p.buy({bag = "bag_blue:side"}) == 0 and me.own.count("bag:bag_blue") == 1)
	me.beom = 100
	me.own.erase("bag:bag_blue")
	ok("not without the money", p.buy({bag = "bag_blue"}) == -1 and me.beom == 100 and not p.has("bag", "bag_blue"))
	# the shop and the wardrobe
	me.beom = 700
	m.open_book("clothes")
	m.book.rail = "little"
	m.book.draw_all()
	ok("three in the shop", m.book.rack().size() == 3)
	m.book._try("bag", "bag_blue")
	ok("tried on, not yet mine", m.book.trial == {bag = "bag_blue"} and m.me.bag == "" and me.beom == 700)
	m.book.close()
	ok("and off again at the door", m.me.bag == "" and f.wears.bag == "" and me.beom == 700)
	m.open_book("clothes")
	m.book.rail = "little"
	m.book._try("bag", "bag_blue")
	m.book._pay()
	ok("bought and worn", m.me.bag == "bag_blue" and me.beom == 20 and p.has("bag", "bag_blue"))
	m.book.close()
	m.open_book("wardrobe")
	m.book.slot = "bag"
	m.book.draw_all()
	ok("the wardrobe has both ways", m.book.rack().map(func(q): return q[1]) == ["", "bag_pocket", "bag_blue", "bag_blue:side"])
	m.book._try("bag", "bag_blue:side")
	m.book.slot = "cap"
	m.book.draw_all()
	m.book._try("cap", "cap_shore")
	ok("one of each", m.me.bag == "bag_blue:side" and m.me.cap == "cap_shore")
	m.book._first()
	ok("first clothes leave them on", m.me.cap == "cap_shore")
	m.book.close()
	for i in 20:
		m._spin(.1)
	# over the line, and from a newer game
	var w: Dictionary = m.worn()
	ok("the others are told", w.cap == "cap_shore" and w.bag == "bag_blue:side")
	ok("what is not known is not shown", not load("res://mates.gd").known(m, {cap = "cap_moon", bag = "bag_blue"}).has("cap") and load("res://mates.gd").known(m, {cap = "cap_moon", bag = "bag_blue"}).bag == "bag_blue")
	m.me.cap = ""
	m._hung({cap = "cap_moon", bag = "bag_blue"})
	ok("a cap from a newer game is kept in mind", m.me.get("hung", {}).get("cap", []) == ["cap_moon", ""])
	me.own.append("cap:cap_moon")
	p.me = m.me
	p.been = true
	var at := OS.get_cache_dir().path_join("trinket-%d.json" % Time.get_ticks_usec())
	p.save(at)
	var q := Purse.new()
	ok("the book opens", q.open(at) == "ok")
	q.who = "seungjun"
	ok("the bag is still mine", q.has("bag", "bag_blue") and q.me.bag == "bag_blue:side")
	q.save(at)
	ok("and the cap nobody knows is still written there", "cap:cap_moon" in FileAccess.get_file_as_string(at))
	DirAccess.remove_absolute(at)
	print("%d 가지, 아님 %d" % [n, bad])
	m.queue_free()
	await process_frame
	quit(1 if bad else 0)

## How far the hair reaches out of the cap, above its rim: 1 is the cap itself.
func _out(mesh: Mesh) -> float:
	var far := 0.
	var turn := Basis(Vector3.RIGHT, Trinket.TILT)
	for s in mesh.get_surface_count():
		for p in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var q: Vector3 = (p - Trinket.AT.cap_shore) * turn
			if q.y > .01:
				far = maxf(far, (q / Trinket.R).length())
	return far
func _worn(g: Figure, what: String, cap: String, bag: String) -> void:
	var bands := g.skins().filter(func(k): return k.get_meta("part", "") == "strap")
	ok(what + ": bands", bands.size() == {"": 0, "bag_pocket": 1, "bag_blue": 2, "bag_blue:side": 1}[bag])
	ok(what + ": things", g.trinkets.size() == bands.size() + int(cap != "") + int(bag != ""))
	for b: MeshInstance3D in bands:
		var a: Array = b.mesh.surface_get_arrays(0) if b.mesh.get_surface_count() else []
		ok(what + ": a band at all", a.size() > 0)
		if a.is_empty():
			continue
		var box := b.mesh.get_aabb()
		ok("%s: where a body is %s" % [what, box], box.position.y > .37 and box.end.y < .88 and absf(box.position.x) < .36 and box.end.x < .36 and box.position.z > -.36 and box.end.z < .36)
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var fair := true
		for i in range(0, w.size(), 4):
			fair = fair and absf(w[i] + w[i + 1] + w[i + 2] + w[i + 3] - 1.) < .01
		ok(what + ": held by bones all along", fair)
		ok(what + ": numbers", not a[Mesh.ARRAY_VERTEX].has(Vector3(NAN, NAN, NAN)) and a[Mesh.ARRAY_VERTEX].size() > 200)
	for q in g.trinkets:
		if q is BoneAttachment3D and q.get_meta("trinket") == "bag":
			var t: Vector3 = q.get_child(0).position + Trinket._joint(q.bone_name)
			ok("%s: the bag is near %s" % [what, t], t.y > .4 and t.y < .7 and t.length() < .8 and Vector2(t.x, t.z).length() > .08 and Vector2(t.x, t.z).length() < .36)
