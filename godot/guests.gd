class_name Guests extends RefCounted
## Those who only visit: they come with the morning boat, stand somewhere else at dusk, and go home with the last one.
## Nobody vanishes before your eyes: they wait until you are far off, indoors, or asleep. Who they are: design paper 29.
const ALL := [["naru", "나루", {day = [8.6, 35.55, 1.5], dusk = [-13.1, .1, -1.7]}], ["danchu", "단추", {day = [40.6, -2.9, .1], dusk = [-6.5, 5.6, 1.1]}]]
const AWAY := Vector2(0., -5000.) # on the boat
const FAR := 27. # as far as you would notice
var main: Node3D
var next := 0.
var told := false

func _init(m: Node3D) -> void:
	main = m
static func is_guest(who: String) -> bool:
	return ALL.any(func(g): return g[0] == who)
## Where they mean to be at this hour: [x, z, which way], or nothing at night.
static func due(who: String, time: String) -> Array:
	for g in ALL:
		if g[0] == who:
			return g[2].get("dusk" if time == "dusk" else "day" if time != "night" else "", [])
	return []
func body(who: String) -> Dictionary:
	for q in main.crowd:
		if q.who == who:
			return q
	return {}
func here(who: String) -> bool:
	var q := body(who)
	return not q.is_empty() and q.p.y > AWAY.y * .5
func seen(at: Vector2) -> bool:
	return main.started and not main.title.visible and not main.shop.inside() and main.nap.step == "" and main.P.p.distance_to(at) < FAR
func step(dt: float, now := false) -> void:
	next -= dt
	if next > 0. and not now:
		return
	next = 1.
	for g in ALL:
		var q := body(g[0])
		if q.is_empty() or main.ledger.lives(g[0]) or q.get("secret", false) or main.talking and main.mate.get("who", "") == g[0]:
			continue
		var want := due(g[0], main.sky.time)
		var to := Vector2(want[0], want[1]) if want else AWAY
		if q.p.distance_to(to) < .01 or not now and (seen(q.p) or seen(to)):
			continue
		put(q, to, want[2] if want else 0.)
	if not told and main.started and not main.title.visible and main.kept() and main.sky.time == "day" and not main.shop.inside() and ALL.all(func(g): return not main.bond.met(g[0])):
		told = true
		main.toast("부두에 손님이 왔어요. 옷집 앞에도 한 분 계세요")
func put(q: Dictionary, to: Vector2, a: float) -> void:
	Place.drop_solid(q.who)
	q.p = to
	q.home = a
	q.near = false
	q.hi = 0.
	var away := to == AWAY
	q.fig.root.position = Vector3(to.x, 0. if away else Place.walk_y(to.x, to.y), to.y)
	q.fig.root.rotation.y = a
	q.fig.root.visible = not away
	if not away:
		Place.put_solid(q.who, [to.x, to.y, .3, 0., 0.])
