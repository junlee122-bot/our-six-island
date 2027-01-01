class_name Stove extends RefCounted
## The board and the pot of the kitchen you are at, in the bakery or in somebody's home, as somebody stands at them: what is cut comes off slice by slice, what is in the pot is raw, and then it is done.
## Only the picture. What goes in and what comes out is counted elsewhere (play.gd make_, meal.gd), whether anybody looks or not.
const BOARD := Vector3(-.36, .681, .08)
const POT := Vector3(.36, .598, 0.)
const NEAR := .29 # a step in to the counter, of the body alone: where you stand stays where it was
const CUT := {soup = "carrot", braised = "radish", stew = "radish", compote = "apple"} # what lies under the knife
const SLICES := {carrot = 8, radish = 6, apple = 5}
const LEFT := 45. # so long a pot stays as it is, before it is any pot again
var main: Node3D
var at: Node3D # the kitchen
var dish := ""
var side := "" # what lies on the plate behind the board
var parts: Array[Node3D] = []
var stump: Node3D
var raw: Node3D
var done: Node3D
var cuts := 0
var rest := 0.
var steam := 0.
var swirl := 0.

func _init(m: Node3D, n: Node3D) -> void:
	main = m
	at = n
## Whichever kitchen is in this room. What was in the last one is not carried over.
func _here() -> void:
	var it: Dictionary = main.homes.pot()
	var n: Node3D = it.n if it else main.play.spots.kitchen.n
	if not is_same(n, at):
		clear()
		at = n
## Of what goes in, the one that is not cut: it waits on the plate.
static func beside(need: Dictionary) -> String:
	for q in need:
		if Goods.is_fish(q) or q == "honey":
			return q
	return ""
func _put(k: String, p: Vector3, turn := 0., s := 1.) -> Node3D:
	var n := Goods.make(k)
	at.add_child(n)
	n.position = p
	n.rotation.y = turn
	n.scale = Vector3.ONE * s
	parts.append(n)
	return n
func clear() -> void:
	for n in parts:
		if is_instance_valid(n):
			n.queue_free()
	parts = []
	stump = null
	raw = null
	done = null
	dish = ""
	side = ""
	rest = 0.
## Everything on the board; `with` lies by it, whole.
func board(k: String, with := "") -> void:
	_here()
	clear()
	dish = k
	side = with
	cuts = 0
	rest = LEFT
	var c: String = CUT.get(k, "carrot")
	stump = _put("board" + c, BOARD + Vector3(-.115 if c != "apple" else .0, 0, 0), PI if c != "apple" else 0.)
	if with:
		_put("boardplate", Vector3(-.3, .656, -.155), 0., .92)
		_put(with, Vector3(-.3, .668, -.155), .08, .62 if Goods.is_fish(with) else .8)
func slice(n: int) -> void:
	var c: String = CUT.get(dish, "carrot")
	while cuts < mini(n, SLICES[c]) and stump:
		var x := .045 + .021 * cuts
		var p := _put("piece" + c, BOARD + Vector3(x if c != "apple" else -.12 + .055 * cuts, 0, .035 * sin(cuts * 2.3) + (.075 if c == "apple" else 0.)), .5 * sin(cuts * 1.7))
		p.rotation.z = -.9 + .5 * sin(cuts * 3.1) if c != "apple" else 0.
		p.position.y += .02 if c != "apple" else 0.
		cuts += 1
		stump.scale = Vector3(1. - .55 * cuts / SLICES[c], 1, 1) if c != "apple" else Vector3.ONE * (1. - .16 * cuts)
## From the board into the pot.
func pot(k: String, ready := false) -> void:
	_here()
	clear()
	dish = k
	swirl = 0.
	if ResourceLoader.exists("res://goods/pot%s0.scn" % k) and not ready:
		raw = _put("pot%s0" % k, POT)
	done = _put("pot%s1" % k, POT - Vector3(0, 0. if ready else .05, 0))
	rest = LEFT
## `u`: how far it has cooked, 0 to 1.
func cook(u: float, dt: float) -> void:
	if done == null:
		return
	var w := smoothstep(.34, .6, u)
	if raw:
		raw.position.y = POT.y - .05 * w
		raw.visible = w < .98
	done.position.y = POT.y - .05 * (1. - w)
	var stirs := smoothstep(.05, .1, u) * (1. - smoothstep(.56, .68, u))
	swirl += dt * stirs * (2.6 if dish == "soup" else .0)
	for n in [raw, done]:
		if n:
			n.rotation.y = swirl if dish == "soup" else .16 * sin(u * 26.) * stirs # what is braised only rocks where it lies
	rest = LEFT
## Who stands at it steps in a little, on every screen.
func step(dt: float) -> void:
	_here()
	var mine: Figure = main.P.fig
	var here: Array = [[mine, main.P.p]]
	for w in main.net.mates:
		here.append([main.net.mates[w].fig, main.net.mates[w].p])
	var k := Vector2(at.position.x, at.position.z)
	var hot := false
	var busy := false
	for w in main.net.mates: # what a friend cuts and stirs is to be seen from here too
		var m = main.net.mates[w]
		if m.fig.clip in ["chop", "stir"] and Goods.MORE.has(m.is_.get("pot")) and m.p.distance_to(k) < 1.6 and not mine.clip in ["chop", "stir"]:
			var cuts_: bool = m.fig.clip == "chop"
			if dish != m.is_.pot or cuts_ != (stump != null):
				if cuts_:
					board(m.is_.pot, Meal.beside(m.is_.pot))
				else:
					pot(m.is_.pot)
			if cuts_:
				slice(int((m.fig.clip_t - .13) / .2))
			else:
				cook(m.fig.clip_t / Figure.clips().stir.t, dt)
			break
	for q in here:
		var f: Figure = q[0]
		var on: bool = f.clip in ["chop", "stir"] and k.distance_to(q[1]) < 1.6
		hot = hot or on and f.clip == "stir"
		busy = busy or on
		f.step_in = lerpf(f.step_in, NEAR if on else 0., 1. - exp(-dt * 8.))
	if rest > 0. and dish:
		if not busy:
			rest -= dt
			if rest <= 0.:
				clear()
				return
		steam += dt
		if done and steam > (.09 if hot else .3) and main.P.p.distance_to(k) < 14.:
			steam = 0.
			var b := Feel.ball(randf_range(.009, .018), "#ffffff", true)
			main.play.add_child(b)
			b.global_position = at.global_transform * (POT + Vector3(randf_range(-.11, .11), .03, randf_range(-.11, .11)))
			main.play.bits.append({n = b, v = Vector3(randf_range(-.03, .03), .34, randf_range(-.03, .03)), t = .9, g = -.1, spin = 0.})
