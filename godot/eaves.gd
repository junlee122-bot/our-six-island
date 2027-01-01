class_name Eaves extends RefCounted
## The hall through the year: a knot on two of its posts, a tie on either side of the little stage, and something small beside the kettle that stirs when a cup is lifted.
## All of it follows the island's date, so everybody sees the same; nothing is kept, sent, won or asked for. Nobody is called in: it happens where tea is being taken anyway.
## One cup, one stir. A friend's cup beside yours makes the other half of it. While there is a story, music or the soup, it rests, and nothing is made up for later.
const NAMES := ["winter", "spring", "summer", "autumn"] # as Year.season counts them
const POSTS := [Vector3(-2.55, 2.45, 2.29), Vector3(2.55, 2.45, 2.29)] # on the coral rings of the second and the fifth oar, by the hall's own measure
const TIES := [Vector3(-1.84, 1.24, -3.36), Vector3(1.84, 1.24, -3.36)]
const SHELF := Vector2(4.25, -2.3) # where one stands for a cup
const KETTLE := Vector3(4.426, .99, -3.092)
const LAY := Vector3(3.22, .44, -3.02) # on a small round table under the cups, where it can be seen from the hearth
const BIG := 2. # so that it is
const TURN := -PI / 4.
const LEAN := .12
const LONG := 3.4
var main: Node3D
var on := -1 # the season outside
var knots: Array[Node3D] = []
var room: Node3D
var in_ := -1
var laid: Array[Node3D] = []
var bits := {} # what moves
var cups := {} # who holds one
var runs: Array = [] # [who, since]: the first has the one half, the second the other
var t := 0.

func _init(m: Node3D) -> void:
	main = m
static func now() -> int:
	return Year.season(Kst.date(Kst.day()).month)
func _clear(l: Array) -> void:
	for n in l:
		if is_instance_valid(n):
			n.queue_free()
	l.clear()
func _far() -> bool: # nothing is changed over your head
	return main.shop.inside() or main.P.p.distance_to(Vector2(0., -16.6)) > 26. or main.title.visible
func step(dt: float) -> void:
	t += dt
	var k := now()
	if on != k and (on < 0 or _far()):
		_dress(k)
	for i in knots.size(): # a little wind
		knots[i].rotation = Vector3(.03 * sin(t * 1.1 + i), 0., .045 * sin(t * .83 + i * 1.9))
	if main.shop.id == "hall" and main.shop.room:
		if room != main.shop.room or in_ != k:
			_lay(k)
		_cups()
		_move(dt)
	elif room:
		room = null
		in_ = -1
		_clear(laid)
		Place.drop_solid("eaves")
		bits = {}
		cups = {}
		runs = []
func _dress(k: int) -> void:
	_clear(knots)
	on = k
	var hall: Node3D = main.isle.root.find_child("hall", true, false)
	if hall == null:
		return
	for p in POSTS:
		var n := Goods.make("knot" + NAMES[k])
		hall.add_child(n)
		n.position = p
		n.scale = Vector3.ONE * 1.7
		knots.append(n)
func _put(k: String, p: Vector3, turn := 0.) -> Node3D:
	var n := Goods.make(k)
	room.add_child(n)
	n.position = p
	n.rotation.y = turn
	laid.append(n)
	return n
## Beside the saucer: x along the board, y up, z toward you.
func _by(x: float, y: float, z: float) -> Vector3:
	return LAY + Vector3(x, y, z).rotated(Vector3.UP, LEAN) * BIG
func _small(k: String, x := 0., y := 0., z := 0.) -> Node3D:
	var n := _put(k, _by(x, y, z), LEAN)
	n.scale = Vector3.ONE * BIG
	return n
func _lay(k: int) -> void:
	_clear(laid)
	bits = {}
	runs = []
	room = main.shop.room
	in_ = k
	var s: String = NAMES[k]
	_put("hallteatable", Vector3(LAY.x, 0, LAY.z))
	var b := Shop.base("hall")
	Place.put_solid("eaves", [b.x + LAY.x, b.y + LAY.z, .27, 0., 0.])
	for i in 2:
		_put("tie" + s, TIES[i]).scale = Vector3.ONE * (1.5 if s != "autumn" else 1.7)
	match s:
		"spring":
			_small("sipspring")
			for i in 2:
				bits[i] = _small("sipwing", 0., .01, 0.)
		"summer":
			_small("sipsummer")
			for i in 2:
				bits[i] = _small("sipring", -.022 + .04 * i, .0135, .004)
			bits.star = _small("sipstar")
		"autumn":
			_small("sipautumn", -.1, 0., -.01)
			bits[0] = _small("sipgourd", -.035)
			bits[1] = _small("sipgourdlet", .055, 0., .035)
		"winter":
			_put("sipcozy", KETTLE, TURN)
			_small("sipwinter", -.09, 0., 0.)
			for i in 2:
				bits[i] = _small("sipcurl")
	_move(0.)
## Is something else the heart of the room just now?
func rests() -> bool:
	var q: Dictionary = main.hearth.tonight()
	return main.talking or main.story.running() or main.play.tune != "" or main.hearth.hand != "" or not q.is_empty() and absf(main.hearth.since(q)) < 300.
func _cups() -> void:
	var l := {}
	var spot: Vector2 = Shop.base("hall") + SHELF
	if main.P.fig.cup:
		l["me"] = main.P.p
	for w in main.net.mates:
		var o: Mate = main.net.mates[w]
		if o.fig.cup and o.here and not o.off:
			l[w] = o.p
	for w in l:
		if not cups.has(w) and l[w].distance_to(spot) < 2.2 and not rests() and runs.size() < 2:
			runs.append([w, t])
	cups = l
## 0 at rest, up to 1 and back, for the first and the second of those who lifted a cup.
func _way(i: int) -> float:
	var u: float = (t - runs[i][1]) / LONG if i < runs.size() else 1.
	return smoothstep(0., .2, u) * (1. - smoothstep(.72, 1., u))
func _both() -> float:
	return minf(_way(0), _way(1))
func _move(_dt: float) -> void:
	if runs and runs.all(func(q): return t - q[1] > LONG):
		runs = []
	var calm: bool = Prefs.now.calm
	match NAMES[in_]:
		"spring": # folded up like a hand; one wing opens, and the other for your friend
			for i in 2:
				var w := _way(i)
				var beat := 0. if calm else .16 * w * sin(t * 9. + i)
				bits[i].rotation = Vector3(0, LEAN + (1. if i == 0 else -1.) * lerpf(-1.42, -.32, w) + beat + (PI if i == 1 else 0.), 0)
		"summer":
			for i in 2:
				var u: float = clampf((t - runs[i][1]) / LONG, 0., 1.) if i < runs.size() else 1.
				bits[i].visible = u < .8
				bits[i].scale = Vector3(1, 1, 1) * BIG * lerpf(.25, 1.9, ease(u / .8, .55))
			var b := _both()
			bits.star.visible = b > .03
			bits.star.position = _by(0., .03 + .075 * b, 0.)
			bits.star.scale = Vector3.ONE * BIG * maxf(.01, b)
		"autumn":
			for i in 2:
				bits[i].rotation = Vector3(0, LEAN, (-.38 if i == 0 else .42) * _way(i) * (1. if calm else .82 + .18 * sin(t * 7.)))
		"winter":
			for i in 2:
				var w := _way(i)
				bits[i].visible = w > .02
				bits[i].scale = Vector3.ONE * maxf(.01, w) * BIG * .8
				var apart := lerpf(.05, .021, _both()) if runs.size() > 1 else 0. # one cup, one ring over it; two hang in each other for a moment
				bits[i].position = _by(.02 + apart * (-1. if i == 0 else 1.), .075 + .03 * w + (0. if calm else .004 * sin(t * 2. + i)), .02)
				bits[i].rotation = Vector3(0, LEAN + (.5 if i == 0 else -.5) * _both(), t * .35 * (1. if i == 0 else -1.) * (0. if calm else 1.))
