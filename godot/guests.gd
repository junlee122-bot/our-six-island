class_name Guests extends RefCounted
## Those who only visit: they come with the morning boat, stand somewhere else at dusk, and go home with the last one.
## Nobody vanishes before your eyes: they wait until you are far off, indoors, or asleep. Who they are: design paper 29.
static var ALL: Array:
	get:
		return Cast.guests()
const AWAY := Vector2(0., -5000.) # on the boat
var main: Node3D
var next := 0.
var told := false

func _init(m: Node3D) -> void:
	main = m
static func is_guest(who: String) -> bool:
	return Cast.guest(who)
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
## 담이 with a moment to spare takes a picture of what is before him: the square by day, the sunset from the hill. By the island's clock, so that everybody sees the same.
const ROLL := 34. # seconds from one picture to the next
const TAKE := [["cam_out", 0.], ["cam_look", .85], ["cam_click", 5.2], ["cam_peek", 5.7], ["cam_away", 7.3], ["", 8.3]]
func shoot() -> void:
	var q := body("dami")
	if q.is_empty():
		return
	var f: Figure = q.fig
	var due_: Array = due("dami", main.sky.time)
	var k := ""
	var g: Glint = main.story.days.glint if main.story and main.story.days else null
	var aside := g != null and g.there() # before the tea house in the rain: up, and down again (glint.gd)
	if (due_ or aside) and f.root.visible and not q.near and q.hi <= 0. and q.act == "idle" and q.get("v", 0.) < .05 and (aside or q.p.distance_to(Vector2(due_[0], due_[1])) < .6) and not f.feel_on and not f.parts.umbrella.visible and not (main.talking and main.mate.get("who", "") == "dami"):
		var u := fposmod(main.net.now(), ROLL)
		for s in TAKE:
			if u >= s[1]:
				k = s[0]
		if aside:
			k = g.hands()
		elif g and g.packs() and shot == "": # what is begun is done to its end, and then it goes into the bag
			k = ""
	f.grip = k not in ["", "cam_away"]
	if k == "" and f.clip.begins_with("cam_") and not main.stamps.held or k != "" and f.clip != k and (f.clip == "" or f.clip.begins_with("cam_")):
		if not (k in ["cam_out", "cam_click", "cam_peek", "cam_away"] and shot == k): # once is once
			f.clip = k
	if k:
		f.idle = 0. # he has eyes for nothing else
	shot = k
var shot := ""
func step(dt: float, now := false) -> void:
	shoot()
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
		if q.p.distance_to(to) < .01 or not now: # by day they walk like everybody (days.gd)
			continue
		q.erase("deck")
		q.erase("node")
		if main.story and main.story.days:
			main.story.days.drop(q.who)
		put(q, to, want[2] if want else 0.)
	if not told and main.started and not main.title.visible and main.kept() and main.sky.time == "day" and not main.shop.inside() and ALL.all(func(g): return not main.bond.met(g[0])):
		told = true
		main.toast("부두에 손님이 왔어요. 옷집 앞과 회관 앞에도 한 분씩 계세요")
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
