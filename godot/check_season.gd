extends SceneTree
## godot --headless --path godot --script check_season.gd : the year on the trees, the snow that lies, and that everyone sees the same of both.
var bad := 0
var n := 0
func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func seoul(mo: int, d: int, h: int, mi := 0, s := 0, y := 2027) -> float:
	return Time.get_unix_time_from_datetime_dict({year = y, month = mo, day = d, hour = h, minute = mi, second = s}) - 9. * 3600.
func at(mo: int, d: int) -> Dictionary:
	return Season.stage(Season.part({month = mo, day = d}))

func _go() -> void:
	# ---- the trees
	var a := at(4, 8)
	ok("April: blossom on full boughs %s" % [a], a.green == 0. and a.turn == 0. and a.bare == 0. and a.litter == 0. and a.dry < .02)
	a = at(7, 15)
	ok("July: green %s" % [a], a.green == 1. and a.turn == 0. and a.bare == 0. and a.litter == 0.)
	a = at(10, 28)
	ok("late October: red, and hardly a leaf down %s" % [a], a.turn > .6 and a.bare < .15 and a.litter > .1)
	a = at(11, 20)
	ok("late November: coming down %s" % [a], a.bare > .5 and a.bare < .9 and a.litter > .7)
	a = at(1, 15)
	ok("January: bare %s" % [a], a.bare == 1. and a.litter > 0. and a.litter < .5)
	# no day is a jump from the one before, over four years and a leap day, except that the colour is shed while nothing hangs on the boughs
	var d := Kst.number(2027, 1, 1)
	var was := {}
	var most := 0.
	for i in 1500:
		var s := Season.stage(Season.part(Kst.date(d + i)))
		for k in s:
			ok("%s stays within bounds" % k, s[k] >= 0. and s[k] <= 1.)
			if was and not (k in ["green", "turn"] and s.bare > .97):
				most = maxf(most, absf(s[k] - was[k]))
				ok("%s turns slowly on %s: %.3f -> %.3f" % [k, Kst.date(d + i), was[k], s[k]], absf(s[k] - was[k]) < .06)
		was = s
	print("the quickest day changes ", most)
	# ---- the snow
	var t0 := seoul(12, 1, 0)
	var hours := 90 * 24
	var falls := 0
	var lies := 0
	var last := 0.
	for i in hours * 6:
		var t := t0 + i * 600.
		var s := Season.snow(t)
		lies += int(s > .4)
		falls += int(Net.sky(t)[1] == "snow")
		if i:
			ok("snow comes and goes little by little: %.2f -> %.2f" % [last, s], s - last <= 600. / Season.LAY + .001 and last - s <= 600. / Season.MELT + .001)
		last = s
	print("of a winter it snows %d%% and lies %d%%" % [falls * 100 / hours / 6, lies * 100 / hours / 6])
	ok("it snows, and the snow stays after it", falls > 0 and lies > falls)
	for mo in range(4, 12):
		for h in 24 * 28:
			ok("no snow lies in %d" % mo, Season.snow(seoul(mo, 2, 0) + h * 3600. + 1800.) == 0.)
	# whoever looks back further finds the same
	for i in 400:
		var t := t0 + i * 5000.
		var lay := 1. if i % 2 else 0.
		var h0 := floori(t / 3600.)
		for h in range(h0 - 30, h0 + 1):
			var long := 3600. if h < h0 else t - h0 * 3600.
			lay = minf(1., lay + long / Season.LAY) if Net.sky(h * 3600. + 1.)[1] == "snow" else maxf(0., lay - long / Season.MELT)
		ok("the hours before the eighth do not matter", absf(lay - Season.snow(t)) < .0001)
	# ---- in the game
	var deep := t0
	while not (Net.sky(deep)[1] == "clear" and Net.sky(deep - 3600.)[1] == "snow"):
		deep += 3600.
	deep += 600. # ten minutes after a snowy hour
	Kst.pin = deep
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.net.set_process(false)
	await process_frame
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.net.url = "ws://nobody"
	m.tick(.033)
	var of := func(k: String, p: String) -> Variant:
		return m.isle.mats[k].get_shader_parameter(p)
	ok("snow still lies under a clear sky %.2f" % m.sky.lie, m.sky.lie > .9 and m.sky.snow == 0. and absf(of.call("land", "lie") - Season.cover(m.sky.lie)) < .01)
	ok("the trees are bare", of.call("tree cherry", "bare") > .9 and of.call("tree cherry", "k_tree") == 1. and of.call("land", "litter") > 0.)
	ok("nobody wears it", not m.P.fig.parts.scarf.visible and m.isle.mats.keys().filter(func(k): return k.begins_with("c_") and of.call(k, "lie") != null and of.call(k, "lie") > .21).is_empty())
	ok("one can make a snowball of what lies there", m.play.offer_last()[0] == "snow")
	# a story's own weather leaves everyone's ground alone
	m.sky.scene_sky = "rain"
	m.tick(.033)
	ok("rain in a story does not wash it away", m.sky.lie > .9)
	m.sky.scene_sky = ""
	# indoors: none on the floor, some beyond the window
	m.go(m.shop.mats.hall)
	m.tick(.033)
	ok("none in the hall, some in the garden behind it", of.call("clay", "lie") == 0. and m.isle.copies.size() > 3 and m.isle.copies.all(func(c): return not c is ShaderMaterial or c.get_shader_parameter("lie") > .8))
	m.go(m.shop.mats.lens)
	m.tick(.033)
	ok("the island below the lighthouse is white", of.call("land", "lie") > .8)
	m.go(Vector2(-7, -5))
	m.tick(.033)
	ok("and outside it lies as before", of.call("land", "lie") > .8)
	# somebody who comes a minute later, or was here all along
	var mine: float = m.sky.lie
	for i in 20:
		Kst.pin += 3.
		m.tick(3.)
	ok("the same for who stayed and who comes now: %.4f" % [m.sky.lie - Season.snow(m.net.now())], absf(m.sky.lie - Season.snow(m.net.now())) < .0001 and m.sky.lie < mine)
	# the day turns at five in the morning while one is standing there
	Kst.pin = seoul(11, 20, 4, 59, 58)
	m.tick(.033)
	var b: float = of.call("tree birch", "bare")
	Kst.pin = seoul(11, 20, 5, 0, 1)
	m.tick(.033)
	ok("at five the leaves are a day further %.3f %.3f" % [b, of.call("tree birch", "bare")], of.call("tree birch", "bare") > b)
	ok("no snow in November", m.sky.lie == 0. and of.call("land", "lie") == 0. and m.play.offer_last().is_empty())
	# alone, without an island server, the weather is the one chosen
	m.net.url = ""
	m.choose("day", "snow", true)
	m.tick(.033)
	ok("alone it lies as it falls", m.sky.lie == m.sky.snow and m.sky.lie == 1.)
	# every tree of a kind that sheds has its own coat; evergreens have none
	var coats := {}
	for g in m.isle.root.get_children():
		if g is MultiMeshInstance3D and g.get_meta("k", "") == "tree":
			var kind: String = g.get_meta("n")
			coats[kind] = true
			ok("%s wears the right coat" % kind, g.material_override == m.isle.mats["tree " + kind if Season.KINDS.has(kind) else "tree"] and (not Season.KINDS.has(kind) or g.multimesh.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0))
	ok("all of them stand on the island %s" % [Season.KINDS.keys().filter(func(k): return not coats.has(k))], Season.KINDS.keys().all(func(k): return coats.has(k)))
	m.queue_free()
	await process_frame
	print("season: ", n, " looked at, problems: ", bad)
	quit(1 if bad else 0)
