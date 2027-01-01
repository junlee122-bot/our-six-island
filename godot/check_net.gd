extends SceneTree
## One friend's game in moshi-server/together.mjs, which starts the server and several of these. Not run by itself.
## MOSHI_URL the server, MOSHI_CODE the invitation, MOSHI_AS a name for the folder; it does what it is told on MOSHI_ORDERS, a file that grows by a line at a time, and answers on its own output.
## What the checks look at and do in a game: what stands in the room and in a yard, one thing moved, one seed sown, one thing put away.
const HANDS := """
func t_since() -> float:
	return Kst.now() - float(shared.now("soup").get("at", 0.))
func t_full() -> void: # one pocket with room for one, and none empty
	purse.mine().bag = range(24).map(func(i): return {k = "shell" if i == 0 else "stone", n = 19 if i == 0 else 20, cm = 0.})
	keep()
func t_row() -> Array: return lights.row.map(func(o): return [snappedf(o[0], .01), o[1], o[6]])
func t_petals(v: String) -> void:
	FoldPage.petals = Wing.parse(v)
	book.draw_all()
func _said(l: Array, b := Vector2.ZERO) -> Array:
	var o: Array = l.map(func(q): return "%s %.2f %.2f %.2f" % [q.k, q.p.x - b.x, q.p.y - b.y, snappedf(fposmod(q.a, TAU), .01)])
	o.sort()
	return o
func t_room() -> Array: return _said(haul.all.filter(func(q): return q.get("room", "") == homes.here), Shop.base(homes.here)) if homes.here else []
func t_yard(w: String) -> Array: return _said(haul.all.filter(func(q): return q.who == w and not q.has("room")))
func t_crops(w: String) -> Array: return (play.beds if w == me.who else play.others.get(w, [])).map(func(n): return "%.2f %.2f" % [n.position.x, n.position.z])
func t_nudge() -> bool:
	var it: Dictionary = haul.all.filter(func(q): return q.who == me.who and q.k == "stool" and not q.has("room"))[0]
	for i in 200:
		var p: Vector2 = it.p + Vector2.from_angle(i * 2.4) * (.8 + .02 * i)
		if haul.fits(it, p, .7):
			haul._at(it, p, .7)
			haul.note()
			return true
	return false
func t_sow(k: String) -> bool:
	var h: Dictionary = haul.home(me.who)
	for i in 400:
		var p := Vector2(h.x, h.z) + Vector2.from_angle(i * 2.4) * .4 * sqrt(float(i))
		if play.plot(p):
			purse.mine().crops.append([k, snappedf(p.x, .01), snappedf(p.y, .01), Purse.day() - 1, false])
			keep()
			play.lay()
			return true
	return false
func t_store(k: String) -> bool:
	for it in haul.all.filter(func(q): return q.get("room", "") == homes.here and q.k == k):
		homes.put_away(it)
		return true
	return false
"""
var m
var orders := ""
var done := 0
var busy := false
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	orders = OS.get_environment("MOSHI_ORDERS")
	var dir := "user://net_" + OS.get_environment("MOSHI_AS")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	m = Node3D.new() # dressed as the game below; a whole one would leave its first set of pages lying about
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\n" % dir + HANDS
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	m.set_meta("no_boat", true)
	print("SAY ready")
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func _process(_dt: float) -> bool:
	if m == null or busy or not FileAccess.file_exists(orders):
		return false
	var l := FileAccess.get_file_as_string(orders).split("\n", false)
	while done < l.size() and not busy:
		var q: Variant = JSON.parse_string(l[done])
		done += 1
		if q is Dictionary:
			_do(q)
	return false
func _do(q: Dictionary) -> void:
	busy = true
	match q.do:
		"gd": # a line of the game's own
			var x := Expression.new()
			var got = x.execute([], m) if x.parse(q.x) == OK else null
			print("SAY ", JSON.stringify({n = q.n, got = got if got is String or got is float or got is int or got is bool or got is Array or got is Dictionary else str(got), bad = x.has_execute_failed()}))
		"key":
			key(int(q.k), bool(q.down))
			print("SAY ", JSON.stringify({n = q.n}))
		"tap":
			key(int(q.k), true)
			key(int(q.k), false)
			print("SAY ", JSON.stringify({n = q.n}))
		"type":
			m.hud.line_in.text = q.x
			m.hud.line_in.text_submitted.emit(q.x)
			print("SAY ", JSON.stringify({n = q.n}))
		"look": # what this game knows
			var o := {who = m.me.who, step = m.title.step, title = m.title.visible, state = m.net.state, p = [m.P.p.x, m.P.p.y], y = m.P.fig.root.position.y, act = m.P.act, sky = [m.sky.time, m.sky.weather], log = m.hud.talk_log.get_children().map(func(c): return c.text), here = m.hud.here.get_children().map(func(c): return c.text), why = m.title.trouble.find_children("*", "Label", true, false).map(func(c): return c.text), mates = {}}
			for w in m.net.mates:
				var e: Mate = m.net.mates[w]
				o.mates[w] = {p = [e.p.x, e.p.y], y = e.y, a = e.a, v = e.v, act = e.is_.act, pose = e.fig.pose, clip = e.fig.clip, feel = e.fig.feel_on, cup = e.fig.cup != null, seen = e.fig.root.visible, here = e.here, wears = e.fig.wears, arms = e.arms != null, rod = e.rod != null and e.rod.visible, beast = e.beast != null and e.beast.visible, high = e.fig.root.position.y - Place.walk_y(e.p.x, e.p.y)}
			print("SAY ", JSON.stringify({n = q.n, got = o}))
		"quit":
			m.net.leave()
			print("SAY ", JSON.stringify({n = q.n}))
			quit()
	busy = false
