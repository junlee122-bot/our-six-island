class_name Bite extends RefCounted
## Somebody was given something to eat, and once you have finished talking they do eat some of it. Only after they have swallowed do they say so,
## in one line over their head (words/climate.json, design paper 44); the same thing again on the same day is enjoyed in silence.
const AS := {apple = "apple", strawberry = "strawberry", honey = "honey", stew = "broth", soup = "carrotsoup", compote = "compote", braised = "braised"} # what is in their hands
const WAIT := .9
const LEAVE := 45.
var main: Node3D
var owed := {} # {q, k, t, on}
func _init(m: Node3D) -> void:
	main = m
func at(q: Dictionary) -> bool:
	return not owed.is_empty() and owed.on and owed.q.who == q.who
func owe(q: Dictionary, k: String) -> void:
	drop()
	if AS.has(k) and Goods.taste(q.who, k) != "hate":
		owed = {q = q, k = k, t = 0., on = false, late = 0., p = q.p}
func drop() -> void:
	if owed and owed.on and is_instance_valid(owed.q.fig.root):
		owed.q.fig.give_prop(null)
		if owed.q.fig.clip == owed.clip:
			owed.q.fig.clip = ""
			owed.q.fig.take("")
	owed = {}
func step(dt: float) -> void:
	if owed.is_empty():
		return
	var q: Dictionary = owed.q
	if not is_instance_valid(q.fig) or not is_instance_valid(q.fig.root):
		owed = {}
		return
	var gab: bool = q.who == "gabung" # he has a body of his own, and walks about unless he is asked to wait
	if gab:
		q.p = main.G.p
		if main.G.goal == null and not main.talking:
			main.G.wait = maxf(main.G.wait, .5)
	var act: String = main.G.act if gab else str(q.act)
	var f: Figure = q.fig
	if not owed.on:
		owed.late += dt
		if main.P.p.distance_to(q.p) > 12. or owed.late > LEAVE and not main.talking:
			owed = {}
			return
		var free: bool = not main.talking and not main.carry.busy() and act in ["idle", "sit"] and f.clip == "" and not f.feel_on and f.cup == null and f.prop == null and f.tool_k == "" and not f.parts.umbrella.visible and not main.story.running()
		owed.t = owed.t + dt if free else 0.
		if owed.t > WAIT:
			owed.on = true
			owed.t = 0.
			owed.p = q.p
			owed.clip = "dine" if owed.k == "braised" else "bite"
			f.give_prop(Goods.make(AS[owed.k]))
			f.clip = owed.clip
		return
	owed.t += dt
	if f.clip != owed.clip and owed.t < Figure.clips()[owed.clip].t - .1 or q.p.distance_to(owed.p) > .3: # called away with their mouth full
		drop()
		return
	if owed.t < Figure.clips()[owed.clip].t:
		return
	var k: String = owed.k
	var was: String = owed.clip
	drop()
	if was != "offer":
		_said(q, k)
func _said(q: Dictionary, k: String) -> void:
	var l: Array = Damp.book.get(q.who, {}).get("taste", [])
	var r: Dictionary = main.bond.of(q.who)
	q.fig.smile = 3.
	if l.is_empty() or int(r.said.get("b-" + k, -99)) == Kst.day() or main.talking:
		return
	r.said["b-" + k] = Kst.day()
	main.keep()
	main.hud.bubble(q.who, l[0])
	match l[2]:
		"nod":
			q.fig.nod = 1.
		"bounce":
			Feel.on(q.who, q.fig, "joy", true)
		"offer":
			if q.who == "gabung":
				main.face(main.G, main.P.p)
			else:
				main.care[q.who] = 2.4
			q.fig.clip = "offer"
			q.fig.give_prop(Goods.make(AS[k]))
			owed = {q = q, k = k, t = 0., on = true, late = 0., p = q.p, clip = "offer"}
