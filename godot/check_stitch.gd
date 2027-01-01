extends SceneTree
## What 그웬 sews: on every top there is, at the breast and at the cuff, found before it is sewn, one on each, off again, seen by the others (design paper 46).
##   godot --headless --path godot --script check_stitch.gd
var bad := 0
var m
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("  ok   " if yes else "PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func run(t: float) -> void:
	for i in ceili(t / .05):
		m.tick(.05)
func patches(f: Figure) -> Array:
	return f.sk.get_children().filter(func(c): return c is MeshInstance3D and not c.is_queued_for_deletion() and c.material_override is ShaderMaterial and c.material_override.shader.resource_path.ends_with("stitch.gdshader"))
func press(k: String) -> void:
	m.pick(m.shown.map(func(a): return a[1]).find(k))
func talk() -> void:
	if m.talking:
		m.end_talk()
	m.talk_to(m.crowd.filter(func(c): return c.who == "gwen")[0])
	for i in 12:
		if m.hud.picks.visible:
			break
		m.next_line()

func _go() -> void:
	Kst.pin = Kst.dawn(Kst.number(2027, 10, 5)) + 3600. * 7
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.alone = 9999.
	print("on every top")
	var f: Figure = m.P.fig
	var bare := []
	var wrong := []
	var least := 999
	for top in m.FRIENDS + Figure.rail().keys().filter(func(k): return Figure.rail()[k].slot == "top"):
		for under in ["b_denim", "b_gore"]: # a skirt draws the top in
			for place in Stitch.PLACE:
				f.dress({top = top, bottom = under, sew = "carrot:" + place})
				var l := patches(f)
				if l.size() != int(Stitch.room(f, place)) or l.size() > 1:
					wrong.append([top, place, "count"])
				if l.is_empty():
					if not [top, place] in bare:
						bare.append([top, place])
					continue
				var seen := {}
				for s in l[0].mesh.get_surface_count():
					var a: Array = l[0].mesh.surface_get_arrays(s)
					for i in a[Mesh.ARRAY_INDEX]:
						var uv: Vector2 = a[Mesh.ARRAY_TEX_UV][i]
						if uv.x > -.5 and uv.x < 1.5 and uv.y > -.5 and uv.y < 1.5:
							seen[Vector2i(clampi(int(uv.x * 4.), 0, 3), clampi(int(uv.y * 4.), 0, 3))] = true
					var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
					if place == "chest" and Array(v).any(func(p): return p.z < -.02 or absf(p.x - .072) > .14):
						wrong.append([top, place, "not in front"])
				least = mini(least, seen.size())
				if seen.size() < 7:
					wrong.append([top, place, "only %d of 16" % seen.size()])
	print("      no cloth there: ", bare)
	var short := []
	for top in m.FRIENDS + Figure.rail().keys().filter(func(k): return Figure.rail()[k].slot == "top"):
		for q in [["b_gore", .535], ["b_cord", .54]]:
			if top != q[0] and Figure.rail().has(q[0]):
				f.dress({top = top, bottom = q[0], sew = ""})
				var lo := []
				lo.resize(16)
				lo.fill(9.)
				for s in f.cloth.get_surface_count():
					for p in f.cloth.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
						if absf(p.x) < .2 and Vector2(p.x, p.z).length() > .06:
							var k := int((atan2(p.x, p.z) + PI) / TAU * 16.) % 16
							lo[k] = minf(lo[k], p.y)
				if lo.max() > q[1]:
					short.append([top, q[0], snappedf(lo.max(), .001)])
	ok("no top ends above the waist of what is worn under it %s" % [short], short.is_empty())
	ok("cloth under the whole of it, at least %d of 16: %s" % [least, wrong], wrong.is_empty())
	ok("every top has a breast", bare.all(func(q): return q[1] == "hem"))
	ok("each pattern is drawn", Stitch.THREAD.keys().all(func(k): var i := Stitch.picture(k).get_image(); return i != null and i.get_width() == 256 and i.get_used_rect().size.x > 90) and Field.ODD.size() == Stitch.THREAD.size() and Field.ODD.keys().all(func(k): return Stitch.THREAD.has(k)))
	print("at 그웬's")
	m.put_on(m.me)
	m.purse.mine().own = ["top:t_pin"]
	for w in ["gwen"]:
		var r: Dictionary = m.bond.of(w)
		r.n = 20
		r.met = Purse.day() - 30
		r.hi = Purse.day()
		r.last = Purse.day()
		for k in ["hello", "known", "14", "30", "60", "100", "invited", "heart"]:
			r.said[k] = Purse.day() - 1
	talk()
	ok("nothing found, nothing offered", not "stitch" in m.shown.map(func(a): return a[1]) and not m.purse.mine().has("farm"))
	m.end_talk()
	m.play.field.own().odd = ["carrot"]
	talk()
	ok("she would sew what you have found", "stitch" in m.shown.map(func(a): return a[1]))
	press("stitch")
	run(.5)
	ok("her page opens", m.book.visible and m.book.mode == "stitch" and m.book.mirror())
	var beom: int = m.purse.mine().beom
	Stitch.put(m.book, "carrot", "chest")
	run(1.5)
	ok("on the top you wear, for nothing", m.purse.mine().trim == {m.me.who: "carrot:chest"} and m.purse.mine().beom == beom and patches(f).size() == 1)
	Stitch.put(m.book, "carrot", "hem")
	run(1.5)
	ok("moved, not doubled", m.purse.mine().trim == {m.me.who: "carrot:hem"} and patches(f).size() == 1)
	m.book.close()
	run(.5)
	ok("back to the talk", m.hud.box.visible)
	m.end_talk()
	m.me.top = "t_pin"
	m.put_on({top = "t_pin"})
	ok("another top has none", patches(f).is_empty() and m.worn().sew == "")
	m.me.top = m.me.who
	m.put_on({top = m.me.top})
	ok("it is there again with its own", patches(f).size() == 1 and m.worn().sew == "carrot:hem")
	ok("a friend's game puts it on too, and nothing that is not thread", Mate.known(m, m.worn(), "dowon").sew == "carrot:hem" and Mate.known(m, {sew = "x:hem"}).sew == "" and not Mate.known(m, {top = "t_pin"}).has("sew"))
	m.purse.save("user://check_stitch.json")
	var p := Purse.new()
	p.open("user://check_stitch.json")
	ok("kept on paper", p.all.dowon.trim == {"dowon": "carrot:hem"})
	ok("nonsense is not", Stitch.clean({a = 3, b = "carrot", c = "carrot:knee", d = "moon:hem", e = "pea:hem"}) == {"e": "pea:hem"} and Stitch.clean("x") == {})
	Stitch.put(m.book, "", "hem")
	run(1.5)
	ok("taken off; the pattern stays yours", m.purse.mine().trim == {} and patches(f).is_empty() and m.play.field.page().odd == ["carrot"])
	m.become("hohyeon")
	m.put_on(m.me)
	ok("nobody else has it", m.worn().sew == "" and m.play.field.page().odd.is_empty())
	print("problems ", bad)
	quit(1 if bad else 0)
