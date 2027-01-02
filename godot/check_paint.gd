extends SceneTree
## What the homes are painted with (paint.gd): all nine in every colour and as they were built, what may change and what may not, what it costs, and what is left of it in the book and at a friend's.
##   godot --headless --path godot --script check_paint.gd
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func cols(a: Mesh) -> PackedColorArray:
	return a.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
func press(n: String) -> void:
	var b: Button = m.book.stage.find_child(n, true, false)
	ok("%s can be pressed" % n, b != null and not b.disabled)
	if b and not b.disabled:
		b.pressed.emit()
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.become("minjae")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	var P: Paint = m.paint
	var none := Paint.known({})
	# ---- the tables
	for k in Paint.PARTS:
		ok("nine for the %s" % k, Paint.COLOURS[k].size() == 9)
	for s in Paint.SETS:
		ok("%s is made of what there is" % s[0], Paint.COLOURS.roof.has(s[1]) and Paint.COLOURS.door.has(s[2]) and Paint.COLOURS.wall.has(s[3]))
	# ---- nine homes, 27 colours each, by the bytes the game draws from
	var slow := 0.
	for i in 9:
		var n := P.shell(i)
		ok("home %d is there" % i, n != null)
		var s := RenderingServer.mesh_get_surface(n.mesh.get_rid(), 0)
		var c: int = s.vertex_count
		var step := RenderingServer.mesh_surface_get_format_attribute_stride(s.format, c)
		var at := RenderingServer.mesh_surface_get_format_offset(s.format, c, Mesh.ARRAY_COLOR)
		var was: PackedByteArray = s.attribute_data
		var sum := {51: 0, 102: 0, 153: 0, 255: 0}
		for v in c:
			var a := was[at + v * step + 3]
			if not sum.has(a):
				sum[a] = 0
			sum[a] += 1
		ok("home %d: every corner is one of four: %s" % [i, sum], sum.size() == 4 and sum.values().all(func(q): return q > 60))
		for k in Paint.PARTS: # the colour it is said to have had is the one it has: some corner of it, unjittered or near
			var w := Color(Paint.WAS[i][Paint.PARTS.find(k)])
			var near := 9.
			for v in range(0, c, 7):
				var o := at + v * step
				if Paint.ALPHA.get(was[o + 3], "") == k:
					near = minf(near, Vector3(was[o] / 255. - w.r, was[o + 1] / 255. - w.g, was[o + 2] / 255. - w.b).length())
			ok("home %d: its %s was %s (%.3f)" % [i, k, Paint.WAS[i][Paint.PARTS.find(k)], near], near < .03)
			for id in Paint.COLOURS[k]:
				var b := was.duplicate()
				var t := Time.get_ticks_usec()
				var want := none.duplicate()
				want[k] = id
				Paint.recolour(b, at, step, c, i, want)
				slow = maxf(slow, (Time.get_ticks_usec() - t) / 1000.)
				var to := Color(Paint.COLOURS[k][id][1])
				var wrong := 0
				var close := 9.
				for v in range(0, c, 5):
					var o := at + v * step
					var mine: bool = Paint.ALPHA.get(was[o + 3], "") == k
					if b[o + 3] != was[o + 3] or not mine and b.slice(o, o + 3) != was.slice(o, o + 3):
						wrong += 1
					if mine:
						close = minf(close, Vector3(b[o] / 255. - to.r, b[o + 1] / 255. - to.g, b[o + 2] / 255. - to.b).length())
				ok("home %d, %s %s: nothing else, and that colour (%d, %.3f)" % [i, k, id, wrong, close], wrong == 0 and close < .05)
				ok("and not a byte more or less", b.size() == was.size())
	print("the slowest coat: %.0f ms" % slow)
	# ---- as it was built is the very same mesh
	var first := P.shell(4).mesh
	ok("nothing is mixed for nothing", not P.lay(4, none) and P.mixed(4, none) == first)
	P.lay(4, {roof = "bay", door = "", wall = ""})
	ok("a coat is a mesh of its own", P.shell(4).mesh != first)
	P.lay(4, {roof = "moon", door = 3, wall = ""})
	ok("what nobody knows looks as it was built", P.shell(4).mesh == first)
	# ---- at the counter
	var mine := func() -> Dictionary: return m.purse.mine()
	mine.call().beom = 3000
	ok("looking writes nothing", P.page() == Paint.fresh() and not mine.call().has("paint"))
	m.open_book("paint")
	await process_frame
	ok("the page", m.book.visible and m.book.mode == "paint" and m.book.has_node("Yard"))
	press("Colour_bay")
	press("Part_door")
	press("Colour_honey")
	press("Part_wall")
	press("Colour_mist")
	ok("chosen, not done: %s" % [PaintPage.want], PaintPage.want == {roof = "bay", door = "honey", wall = "mist"} and mine.call().beom == 3000 and not mine.call().has("paint") and P.shell(4).mesh == first)
	var go: Button = m.book.stage.find_child("Paint", true, false)
	ok("4,350 is more than there is", P.cost(PaintPage.want) == 4350 and go.disabled)
	ok("and by no other way", not P.put(PaintPage.want, 4350) and not P.put(PaintPage.want, 0) and mine.call().beom == 3000)
	for h in ["dusk", "night", "day"]:
		press("Hour_" + h)
	press("Colour_was")
	ok("3,050 is too much still", (m.book.stage.find_child("Paint", true, false) as Button).disabled and not P.put(PaintPage.want, 3050) and mine.call().beom == 3000)
	mine.call().beom = 4000
	m.book.draw_all()
	press("Paint")
	ok("painted: %d" % mine.call().beom, mine.call().beom == 950 and P.page().on == {roof = "bay", door = "honey", wall = ""} and P.page().own == {roof = ["bay"], door = ["honey"], wall = []})
	ok("and seen outside", P.shell(4).mesh != first and P.laid[4] == P.page().on)
	ok("pressed twice is once", not P.put({roof = "bay", door = "honey", wall = ""}, 0) and not P.put({roof = "bay", door = "honey", wall = ""}, 3050) and mine.call().beom == 950)
	press("First")
	press("Paint")
	ok("as it was, for nothing", mine.call().beom == 950 and P.shell(4).mesh == first and P.page().own.roof == ["bay"])
	press("Part_roof")
	press("Colour_bay")
	press("Paint")
	ok("and back again for nothing", mine.call().beom == 950 and P.page().on.roof == "bay")
	for i in 3:
		for q in 3:
			press("Set_%d" % q)
			ok("a set is looked at", PaintPage.want.roof == Paint.SETS[i * 3 + q][1])
		press("More")
	press("Undo")
	ok("as before it was opened", PaintPage.want == P.page().on)
	press("Part_wall")
	for sz in [Vector2i(1600, 900), Vector2i(1280, 720)]:
		root.size = sz
		for q: Label in m.book.stage.find_children("*", "Label", true, false):
			var wide: float = q.get_theme_font("font").get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, q.get_theme_font_size("font_size")).x
			ok("'%s' fits: %.0f of %.0f" % [q.text, wide, q.size.x], wide <= q.get_meta("room", q.size.x) + 1. or q.autowrap_mode != TextServer.AUTOWRAP_OFF)
		for q: Button in m.book.stage.find_children("*", "Button", true, false):
			if q.text:
				var wide: float = q.get_theme_font("font").get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, q.get_theme_font_size("font_size")).x
				ok("[%s] fits: %.0f of %.0f" % [q.text, wide, q.size.x], wide <= q.size.x - 6.)
	m.book.turn("furniture")
	ok("the little yard goes with its page", not m.book.has_node("Yard"))
	m.book.turn("paint")
	m.book.close()
	ok("and with the book", not m.book.has_node("Yard") and PaintPage.want.is_empty())
	# ---- written down and read again; an id of a newer game is kept
	mine.call().paint.on.wall = "aurora"
	mine.call().paint.own.wall.append("aurora")
	ok("saved", m.purse.save("user://check_paint.json"))
	var b2 := Purse.new()
	b2.who = "minjae"
	ok("read", b2.open("user://check_paint.json") == "ok" and b2.mine().paint == mine.call().paint)
	P.t = 0.
	P.step(.1)
	ok("unknown looks as built, the rest is there", P.laid[4] == {roof = "bay", door = "", wall = ""})
	m.open_book("paint")
	press("Part_door")
	press("Colour_honey")
	press("Paint")
	ok("and is not lost by painting a door: %s" % [P.page().on], P.page().on == {roof = "bay", door = "honey", wall = "aurora"} and mine.call().beom == 950)
	m.book.close()
	for o in [4, [], {on = 3, own = []}, {on = {roof = 4, door = "a b", wall = "x".repeat(40)}, own = {roof = "bay", door = [3, null, "", "honey", "honey"]}}]:
		var c := Paint.clean(o)
		ok("nonsense: %s" % [o], c.on == none and c.own.roof == [] and c.own.door.size() <= 1)
	# ---- a friend's
	var H: Homes = m.homes
	H.hear("hohyeon", 3, {size = 0, up = false, look = {}, put = [], paint = {roof = "night", door = "maple", own = {roof = ["bay"]}}})
	H.settle()
	var theirs := P.shell(6).mesh
	P.t = 0.
	P.step(.1)
	ok("호현의 지붕", P.laid.get(6) == {roof = "night", door = "maple", wall = ""} and P.shell(6).mesh != theirs)
	H.hear("hohyeon", 4, {size = 0, up = false, look = {}, put = []})
	H.settle()
	P.t = 0.
	P.step(.1)
	ok("and as built again", P.shell(6).mesh == theirs)
	ok("none of it is mine", P.page().own.roof == ["bay"])
	# ---- another friend at this computer
	m.become("dowon")
	for i in 12:
		P.t = 0.
		P.step(.1)
	ok("도원 begins with nothing bought", P.page() == Paint.fresh() and P.shell(1).mesh == P.built.get(1, P.shell(1).mesh))
	ok("민재's stays painted: %s" % [P.laid.get(4)], P.laid[4].roof == "bay")
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
