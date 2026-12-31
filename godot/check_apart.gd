extends SceneTree
## A story of one's own is seen by nobody else, and leaves nobody standing alone in another's sky (design paper 39, story.gd `apart`).
##   godot --headless --path godot --script check_apart.gd      two games in turn, with what the one would send laid before the other (-- friends, or the names of residents: in parts)
var bad := 0
var asked := 0
var m: Node3D
var st: Story
class Wire extends Net: # what would be sent, kept
	var said: Array = []
	func _say(o: Dictionary) -> void:
		said.append(JSON.parse_string(JSON.stringify(o)))
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func secs(t: float) -> void:
	for i in int(t / .05):
		m.tick(.05)
func at(p: Vector2) -> void:
	m.go(p)
	m.P.p = p
	m.P.act = "idle"
	m.shop.going = {}
func one(w: String) -> Dictionary:
	return st.beam.him() if w == "gabung" else m.crowd.filter(func(q): return q.who == w)[0]
## To where they are, at an hour when it can begin.
func come(w: String, k: int) -> bool:
	for h in ["day", "dusk", "night"]:
		st.stop()
		at(Vector2(0, 12))
		m.choose(h, "clear", true)
		st.days.was = h
		st.days.beat = 0.
		m.shop.hours(true)
		secs(.1)
		var r: String = Beam.ROOM[w].get(k, "") if w in Beam.WHO else st.seeds.room_for(k) if w == "nasera" else st.tales.room_for(w, k) if Tales.ROOM.has(w) else ""
		at(m.shop.mats[r] if m.shop.mats.has(r) else one(w).p + Vector2(.9, .3))
		secs(.1)
		if one(w).p.distance_to(m.P.p) > 9.:
			continue
		told(net)
		st.begin(w)
		secs(.1)
		if st.running():
			return true
	return false
var net: Wire
## As if the first `i` chapters had been lived through.
func before(w: String, i: int) -> void:
	var way := st.route(w)
	var r := Bond.fresh()
	r.n = 100
	r.met = Purse.day() - 60
	r.last = Purse.day() - 1
	for k in Story.steps(way) + Bond.STEPS:
		r.said[str(k)] = 1
		r.reached[str(k)] = 1
	var o := {done = i, day = Purse.day() - 5 if i else -1, picks = {}, note = 0}
	for j in i:
		o.picks[str(Story.steps(way)[j])] = 0
		r.said[way + str(Story.steps(way)[j])] = Purse.day() - 2
	r[way] = o
	m.bond.all()[w] = r
	st.marks()
func wire() -> Wire:
	var n := Wire.new()
	n.main = m
	return n
func told(n: Wire) -> Array: # one turn of what is sent
	n.said = []
	n.how_t = 0.
	n.ping_t = 0.
	n._tell(.11)
	return n.said.filter(func(o): return o.t in ["at", "as"])
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	m.become("hohyeon")
	m.begin()
	st = m.story
	st.stop()
	var n := wire()
	net = n
	at(Vector2(1, 5))
	m.choose("day", "clear", true)
	secs(.2)
	ok("walking about is told", told(n).any(func(o): return o.t == "at"))
	# every chapter of everybody: from the moment it begins nothing of it is sent
	var part := OS.get_cmdline_user_args()
	for w in Story.TITLES:
		if part and not w in part:
			continue
		for i in 5:
			st.stop()
			before(w, i)
			var k := st.ready(w)
			if k == 0:
				ok("%s %d opens" % [w, i], false)
				continue
			ok("%s %d begins" % [w, k], come(w, k))
			var l := told(n)
			ok("%s %d: a story, and only that: %s" % [w, k, l], st.apart and l.size() == 1 and l[0].as == {act = "idle", off = true})
			for j in 14: # let it go on a little
				m.typed = m.full.length()
				if m.talking and not m.hud.picks.visible:
					m.next_line()
				secs(.1)
				if st.running() and st.mode != "home":
					l = told(n).filter(func(o): return o.t == "at" or not o.as.get("off", false))
					if l and st.apart:
						ok("%s %d: nothing slips out: %s" % [w, k, l], false)
						break
			st.stop()
			secs(.1)
			l = told(n)
			ok("%s %d: broken off, and there again: %s" % [w, k, l.map(func(o): return o.t)], not st.apart and l.any(func(o): return o.t == "at") and l.any(func(o): return o.t == "as" and not o.as.get("off", false)))
	if part and not "friends" in part:
		done()
		return
	# a scene that waits while you walk off to a friend
	before("mongeul", 1)
	m.choose("day", "clear", true)
	at(one("mongeul").p + Vector2(.8, 0))
	st.begin("mongeul")
	secs(.2)
	ok("beside her", st.apart)
	m.end_talk()
	for i in 40: # step by step
		m.P.p = m.P.p.move_toward(Vector2(-40, 28), .7)
		m.tick(.02)
	ok("walked away from it: with the others again", st.running() and not st.apart)
	st.stop()
	# the other side
	m.become("minjae")
	st.stop()
	m.choose("day", "clear", true)
	at(Vector2(1, 5))
	secs(.2)
	m.net._hear(JSON.stringify({t = "came", who = "hohyeon"}))
	var f: Mate = m.net.mates.hohyeon
	var word := func(p: Vector2) -> void: m.net._hear(JSON.stringify({t = "ats", l = [{who = "hohyeon", at = {p = [p.x, Place.walk_y(p.x, p.y), p.y, 0., 0.], s = Time.get_ticks_msec()}}]}))
	var does := func(o: Dictionary) -> void: m.net._hear(JSON.stringify({"t": "as", "who": "hohyeon", "as": o}))
	var ear := func() -> void: # the friends' own steps, which run only on the line
		for i in 30:
			m.net.mates.hohyeon.step(.05)
	word.call(Vector2(3, 6))
	does.call({act = "idle"})
	ear.call()
	ok("seen on the plaza", f.here and f.fig.root.visible and f.p.distance_to(Vector2(3, 6)) < .1)
	m.hud.bubble("hohyeon", "잠깐만")
	does.call({act = "idle", off = true})
	f.step(.1)
	ok("first a small goodbye", f.fig.root.visible)
	ear.call()
	ok("then out of sight, off the map, and nothing hangs in the air", not f.fig.root.visible and not f.here and not m.hud.sheets.has("hohyeon"))
	ok("the list says no more than that", m.net.mates.hohyeon.off)
	word.call(Vector2(90.5, 47.75)) # from an older game, or late
	ear.call()
	ok("a place that slips through is not shown", not f.fig.root.visible and not f.here)
	does.call({act = "idle"})
	f.step(.05)
	ok("back: not where they were", not f.fig.root.visible)
	word.call(Vector2(8, 7))
	ear.call()
	ok("but where they are now", f.fig.root.visible and f.here and f.p.distance_to(Vector2(8, 7)) < .1)
	for g: GeometryInstance3D in f.fig.root.find_children("*", "GeometryInstance3D", true, false):
		if g.transparency > 0.:
			ok("and whole", false)
			break
	m.net._hear(JSON.stringify({t = "came", who = "dowon"}))
	m.net.mates.dowon.see({"who": "dowon", "at": {p = [4., 2., 6., 0., 0.], s = 1.}, "as": {act = "idle", off = true}})
	var seen := false
	for i in 30:
		m.net.mates.dowon.step(.05)
		seen = seen or m.net.mates.dowon.fig.root.visible
	ok("somebody already in a story is not seen for a moment at the middle of the island", not seen)
	ok("who comes late does not see a ghost", not m.net.mates.dowon.fig.root.visible and not m.net.mates.dowon.here)
	# two stories at once: 민재 has his own
	before("nasera", 0)
	at(m.shop.mats.seed)
	secs(.3)
	word.call(m.P.p + Vector2(.8, 0))
	ear.call()
	st.begin("nasera")
	secs(.1)
	ear.call()
	ok("and nobody walks through yours", st.apart and not f.fig.root.visible)
	st.stop()
	secs(.1)
	await create_timer(.6).timeout
	ear.call()
	ok("afterwards they are there", f.fig.root.visible)
	done()
func done() -> void:
	if net:
		net.free()
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
