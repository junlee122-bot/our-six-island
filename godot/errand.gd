class_name Errand extends RefCounted
## Small things the neighbours ask of one friend (design paper 49, words/errands.json): a button under the anvil, a book a day late, five clouds to send off.
## The smallest way in which yesterday reaches today: whoever did it is met with a word about it the next day, and nobody else is.
## Up to three are open at a time, each from somebody else. What you take on waits for ever; what you leave half done begins again where you left it.
## It is written down, paid and remembered in one and the same moment, at the very end, so there is never half of it.
## In your own page, mine().errand: offer {id: the day it was first open}, on {id: {day, part, seen: places already looked at, pick}}, done {id: [first day, last day, times, pick, the instant]},
## took and dealt: [day, how many you took on, and how many came up], skip: the day you wanted none, owe {thing: how many a full bag could not hold}.
const OPEN := 3
const TAKES := 3
const AT_ONCE := 2
const KEEPS := 2 # days an errand you did not take stays open
const AGAIN := 7
const SOON := 1800. # seconds: what has only just happened is not "yesterday" yet, whatever day it is
const RECALLS := 3 # greetings about an errand, in one day, from everybody together
const GREET := "yday"
static var book := {}
var main: Node3D
var s: Story
var on := false
var id := ""
var asking := "" # the one that is being told: you have still to say yes or no
var moved := false # they have left their place for it
var base := Vector2.ZERO
var props := {}
var spots: Array = [] # where a glint still shows
var kept: Array[Node3D] = []
var cloud := {}
var knots := {}
var t := 0.
var hinted := false

func _init(story: Story) -> void:
	s = story
	main = s.main
	words()
static func words() -> Dictionary:
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string("res://words/errands.json"))
	return book

# ---- the record
static func blank() -> Dictionary:
	return {offer = {}, on = {}, done = {}, took = [-1, 0], dealt = [-1, 0], skip = -1, owe = {}}
static func _num(v) -> bool:
	return v is float or v is int
static func clean(o) -> Dictionary: # errands this game has not heard of are left as they are
	var c := blank()
	if not o is Dictionary:
		return c
	if o.get("offer") is Dictionary:
		for k in o.offer:
			if _num(o.offer[k]):
				c.offer[str(k)] = int(o.offer[k])
	if o.get("on") is Dictionary:
		for k in o.on:
			var q = o.on[k]
			if q is Dictionary and _num(q.get("day")):
				c.on[str(k)] = {day = int(q.day), part = maxi(0, int(q.part)) if _num(q.get("part")) else 0, seen = (q.seen.filter(func(v): return _num(v)).map(func(v): return int(v)) if q.get("seen") is Array else []), pick = int(q.pick) if _num(q.get("pick")) else 0}
	if o.get("done") is Dictionary:
		for k in o.done:
			var q = o.done[k]
			if q is Array and q.size() == 5 and q.all(func(v): return _num(v)):
				c.done[str(k)] = [int(q[0]), int(q[1]), maxi(1, int(q[2])), int(q[3]), float(q[4])]
	for k in ["took", "dealt"]:
		if o.get(k) is Array and o[k].size() == 2 and o[k].all(func(v): return _num(v)):
			c[k] = [int(o[k][0]), int(o[k][1])]
	if _num(o.get("skip")):
		c.skip = int(o.skip)
	if o.get("owe") is Dictionary:
		for k in o.owe:
			if _num(o.owe[k]) and int(o.owe[k]) > 0:
				c.owe[str(k)] = int(o.owe[k])
	return c
func mine() -> Dictionary:
	return main.purse.mine().get_or_add("errand", blank())
func has_page() -> bool:
	return main.me.who in main.purse.all
func times(i: String) -> int:
	return int(mine().done[i][2]) if mine().done.has(i) else 0
func mine_of(w: String) -> Array: # what you have taken on, and is with them now
	return mine().on.keys().filter(func(i): return words().has(i) and part(i).who == w)
func part(i: String) -> Dictionary:
	var l: Array = words()[i].parts
	return l[clampi(int(mine().on[i].part) if mine().on.has(i) else 0, 0, l.size() - 1)]

# ---- what is open
## Who would be needed for it is here, and you know them; none of it is out of the world.
func can(i: String) -> bool:
	var e: Dictionary = words()[i]
	var d := Purse.day()
	if mine().on.has(i) or mine().done.has(i) and (e.get("once", false) or d - int(mine().done[i][1]) < AGAIN):
		return false
	return e.parts.all(func(p): return main.bond.met(p.who) and main.ledger.lives(p.who))
## The ones of today. Yesterday's that you did not take are still there; new ones only fill up. Every friend has their own, and the same all day.
func open() -> Array:
	if not has_page() or int(mine().skip) == Purse.day():
		return []
	var m := mine()
	var d := Purse.day()
	for i in m.offer.keys():
		if words().has(i) and (d - int(m.offer[i]) >= KEEPS or d < int(m.offer[i]) or not can(i)):
			m.offer.erase(i)
	var l: Array = m.offer.keys().filter(func(i): return words().has(i))
	if int(m.dealt[0]) != d:
		m.dealt = [d, 0]
	if l.size() < OPEN and int(m.dealt[1]) < OPEN:
		var more: Array = words().keys().filter(func(i): return can(i) and not m.offer.has(i) and not l.any(func(j): return words()[j].who == words()[i].who))
		more.sort_custom(func(a, b):
			var x := [times(a), _lot(a, d)]
			var y := [times(b), _lot(b, d)]
			return x[0] < y[0] if x[0] != y[0] else x[1] < y[1])
		for i in more:
			if l.size() < OPEN and int(m.dealt[1]) < OPEN and not l.any(func(j): return words()[j].who == words()[i].who):
				m.offer[i] = d
				m.dealt[1] += 1
				l.append(i)
	return l
func _lot(i: String, d: int) -> int:
	return rand_from_seed(hash("%s/%s/%d" % [main.me.who, i, d]))[0]
## The one they would bring up now, or "".
func offer(w: String) -> String:
	if not has_page() or s.running() or s.ready(w) or s.coda(w) or mine().on.size() >= AT_ONCE or int(mine().took[0]) == Purse.day() and int(mine().took[1]) >= TAKES:
		return ""
	for i in open():
		if words()[i].who == w and words()[i].get("sky", main.sky.weather) == main.sky.weather and fits(words()[i].parts[0]):
			return i
	return ""
## Whether that part can be played here and now: they are in their place, and so is the light.
func fits(p: Dictionary) -> bool:
	if p.get("time") and not main.sky.time in p.time or p.get("sky", main.sky.weather) != main.sky.weather:
		return false
	if p.place == "*":
		return true
	var q: Dictionary = s.nests.body(p.who)
	if Nests.where(main, p.who) != p.place or s.days.going.has(p.who) or q.get("secret", false):
		return false
	return main.shop.id == p.place and Shop.inside_at(q.p) == p.place if p.place else not main.shop.inside() and q.p.distance_to(Nests.spot(main, p.who, "")[0]) < 1.
func owns(p: Dictionary) -> bool:
	return p.get("need", {}).keys().all(func(k): return main.play.have(k) >= int(p.need[k]))
func asks(w: String) -> Array:
	if not has_page() or s.running() or main.haul.busy():
		return []
	if asking:
		return [["해 볼게", "err_yes"], ["나중에 볼래", "err_later"], ["오늘은 쉬자", "err_no"]] if words()[asking].who == w else []
	var o := []
	for i in mine_of(w):
		if fits(part(i)) and owns(part(i)):
			o.append([part(i).get("open", part(i).get("resume", "부탁 마저 하자")), "err_go:" + i])
	if offer(w):
		o.append(["무슨 일 있어?", "err_ask"])
	return o
func drop() -> void:
	asking = ""
func answer(k: String) -> void:
	var w: String = main.mate.who
	if k.begins_with("err_go:"):
		begin(k.trim_prefix("err_go:"))
		return
	match k:
		"err_ask":
			asking = offer(w)
			if asking:
				main.show_lines([words()[asking].ask], main.choices)
			else:
				main.offer()
		"err_later", "err_no":
			var i := asking
			asking = ""
			if k == "err_no":
				mine().skip = Purse.day()
				main.stamps.did("S43")
				main.keep()
			main.show_lines([words()[i].later], main.choices)
		"err_yes":
			var i := asking
			asking = ""
			take(i)
			if owns(part(i)) and fits(part(i)):
				begin(i)
			else:
				main.toast("부탁 · %s — %s" % [words()[i].title, part(i).where])
				main.show_lines([part(i).go], main.choices)
func take(i: String) -> void:
	var m := mine()
	m.offer.erase(i)
	m.on[i] = {day = Purse.day(), part = 0, seen = [], pick = 0}
	m.took = [Purse.day(), (int(m.took[1]) if int(m.took[0]) == Purse.day() else 0) + 1]
	main.keep()

# ---- and the day after
func _last(i: String) -> int:
	return int(mine().done[i][1])
## [key, lines]: about what you did yesterday, or some days before. Once, and only from those who were there.
func opening(w: String) -> Array:
	if not has_page():
		return []
	var d := Purse.day()
	var told := int(main.bond.of(w).said.get(GREET, -1))
	if Cast.ids().filter(func(q): return q != w and main.bond.all().has(q) and int(main.bond.all()[q].said.get(GREET, -1)) == d).size() >= RECALLS:
		return []
	var l: Array = mine().done.keys().filter(func(i): return words().has(i) and words()[i].yday.has(w) and told <= _last(i) and d > _last(i) and d - _last(i) < AGAIN and Kst.now() - float(mine().done[i][4]) >= SOON)
	l.sort_custom(func(a, b): return _last(a) > _last(b))
	if l.is_empty():
		return []
	var e: Dictionary = words()[l[0]]
	return [GREET, e.yday[w] if d - _last(l[0]) == 1 else [e.far[w]]]
## For the notebook: what you have taken on, and where it goes on.
func line(w: String) -> String:
	for i in mine_of(w):
		return "부탁 · %s — %s" % [words()[i].title, part(i).where]
	for i in mine().on:
		if words().has(i) and words()[i].who == w:
			return "부탁 · %s — %s" % [words()[i].title, part(i).where]
	var o := offer(w)
	return "무슨 일이 있는 것 같아요" if o else ""
func calls(w: String) -> bool:
	return has_page() and not s.running() and (offer(w) != "" or mine_of(w).any(func(i): return owns(part(i)) and fits(part(i))))
func did(w: String) -> Array: # titles, for "함께한 이야기"
	return mine().done.keys().filter(func(i): return words().has(i) and words()[i].yday.has(w)).map(func(i): return words()[i].title) if has_page() else []

# ---- doing it
func begin(i: String) -> void:
	if not mine().on.has(i) or not words().has(i) or s.running() or not fits(part(i)) or not owns(part(i)):
		return
	main.end_talk()
	on = true
	id = i
	moved = false
	s.who = part(i).who
	s.step_ = 0
	s.run += 1
	s.mode = ""
	if part(i).place != "*":
		s.her().secret = true
	base = Shop.base(part(i).place) if part(i).place and part(i).place != "*" else Vector2.ZERO
	_bare(part(i).place) # what the last time left there makes room
	_play(s.run, part(i).scene)
func placed() -> bool: # taken out of their round for it; a word in passing is not
	return on and part(id).place != "*"
func at(p: Array) -> Vector2:
	return base + Vector2(p[0], p[-1])
func _put(n: Node3D, p: Array, a := 0., size := 1.) -> void:
	main.add_child(n)
	var q := at(p)
	n.position = Vector3(q.x, Place.walk_y(q.x, q.y) + float(p[1]), q.y)
	n.rotation.y = a
	n.scale = Vector3.ONE * size
func _pick() -> int:
	return int(mine().on[id].pick)
func _one(v): # of several, the one you chose; but one place is three numbers
	return v[_pick()] if v is Array and v and not _num(v[0]) else v
func _near(p: Vector2, d: float) -> Callable:
	return func(): return main.P.p.distance_to(p) < d and main.P.act != "work"
func _play(r: int, scene: Array) -> void:
	for o in scene:
		var v: Array = o.slice(1) + [null, null, null, null, null]
		match o[0]:
			"say":
				await s.say(v[0])
			"ask": # with a right answer it is asked again, and nothing is counted
				while true:
					var a: int = await s.ask(v[0][0], v[0][1], v[0][2] if v[0].size() > 2 else "")
					mine().on[id].pick = a
					await s.say(v[1][a])
					if v[2] == null or a == int(v[2]):
						break
			"pick": # the same, and not a word about it
				mine().on[id].pick = await s.ask(v[0][0], v[0][1], v[0][2] if v[0].size() > 2 else "")
				s.quiet()
			"press":
				s.shut()
				await s.press(v[0], _near(at(v[1]), v[2]))
				main.face(main.P, at(v[4]))
				if v[3]:
					await s.hands(v[3])
			"clip":
				s.quiet()
				await s.hands(v[0])
			"prop":
				props[v[0]] = Goods.make(_one(v[1]))
				_put(props[v[0]], _one(v[2]), float(v[3]), float(v[4]))
			"gone":
				if props.has(v[0]):
					props[v[0]].queue_free()
					props.erase(v[0])
			"slide":
				var n: Node3D = props[v[0]]
				var to := Vector3(n.position.x, Place.walk_y(n.position.x, n.position.z) + float(v[1][1]), n.position.z)
				var tw := main.create_tween()
				tw.tween_property(n, "position", to, v[2])
				await s.wait(v[2])
			"hold":
				main.P.fig.give_prop(Goods.make(_one(v[0])) if v[0] else null)
			"hand":
				s.quiet()
				main.come_near()
				var you: Figure = main.P.fig
				var them: Figure = s.her().fig
				var got := [false]
				main.face(main.P, s.her().p)
				main.carry.deal(v[0], you if v[1] == "to" else them, them if v[1] == "to" else you, "like", func(): got[0] = true)
				await s.until(func(): return got[0])
			"drink":
				main.carry.drop()
				var f: Figure = s.her().fig
				f.hold_cup(true, v[0])
				await s.wait(.5)
				f.clip = "sip"
				await s.wait(2.2)
				f.smile = 2.5
			"come":
				s.shut()
				await s.press("건네기", _near(s.her().p, 2.3))
			"search":
				await _search(v[0], v[1])
			"voice":
				s.quiet()
				s.voice(v[0], Vector3(at(v[1]).x, Place.walk_y(at(v[1]).x, at(v[1]).y) + float(v[1][1]), at(v[1]).y))
			"voicehead":
				s.quiet()
				s.voice(v[0], s.her().fig.root.position + Vector3(.35, .9, .3))
			"note":
				s.quiet()
				main.hud.note(v[0], v[1])
				await s.wait(2.6)
			"theirs":
				s.quiet()
				var f: Figure = s.her().fig
				f.clip = v[0]
				await s.wait(v[1])
				if f.clip == v[0]:
					f.clip = ""
					f.take("")
			"walk":
				s.shut()
				moved = true
				await s.to(at(v[0]), 1.3)
				s.turn_to(at(v[1]))
			"sit":
				s.quiet()
				moved = true
				s._sit(s.her(), at(v[0]), v[1], v[2])
				s.her().fig.seat = v[3]
			"clouds":
				await _clouds(v[0], v[1])
			"wait":
				s.quiet()
				await s.wait(v[0])
	_part(r)
## Looking here and there: what has been looked at stays so, whenever you come back.
func _search(label: String, l: Array) -> void:
	s.shut()
	var seen: Array = mine().on[id].seen
	for i in l.size():
		if not i in seen or l[i].get("hit", false):
			var g := Goods.make("sparkle")
			_put(g, [l[i].at[0], .6, l[i].at[1]], 0., 1.1)
			spots.append({n = g, i = i, p = at(l[i].at)})
	if not hinted:
		hinted = true
		main.toast("반짝이는 곳을 살펴봐요")
	while true:
		var here := func() -> int:
			var best := -1
			for k in spots.size():
				if main.P.p.distance_to(spots[k].p) < 1.05 and (best < 0 or main.P.p.distance_to(spots[k].p) < main.P.p.distance_to(spots[best].p)):
					best = k
			return best
		await s.press(label, func(): return here.call() >= 0)
		var k: int = maxi(0, here.call())
		var q: Dictionary = spots[k]
		var w: Dictionary = l[q.i]
		main.face(main.P, q.p)
		q.n.queue_free()
		spots.remove_at(k)
		await s.hands("plant")
		main.toast(w.name)
		if w.get("hit", false):
			if w.has("voice"):
				s.voice(w.voice, main.P.fig.root.position + Vector3(0, .9, 0))
			await s.wait(1.5)
			break
		if not q.i in seen:
			seen.append(q.i)
			main.keep()
		await s.wait(1.2)
		s.call_out(w.call)
		await s.wait(1.2)
	_glints()
func _glints() -> void:
	for g in spots:
		g.n.queue_free()
	spots = []
## Side by side in the grass, and one cloud after another. Time is not counted and there is nothing to miss.
const OVER := PI / 2. # your feet to the east, so that you look out over the pasture
const ASIDE := -.3 # the eye turns a little from the barn towards the open sky
const WIDE := .64 # from the middle to either of you: a straw hat lies between
var lawn := Vector2.ZERO # where the two of you lie
var lying := false
var gaze := 0.
## Over both your faces into the sky, where the clouds go by.
func look(cam: Camera3D) -> void:
	if gaze < .002:
		return
	var u := smoothstep(0., 1., gaze)
	var fwd := Vector3(sin(OVER - ASIDE), 0, cos(OVER - ASIDE))
	cam.position = cam.position.lerp(Vector3(lawn.x, Place.walk_y(lawn.x, lawn.y) + .66, lawn.y) + fwd * 3.7, u)
	cam.basis = cam.basis.slerp(Basis.looking_at(-fwd * cos(.25) + Vector3.UP * sin(.25)), u)
	cam.fov = lerpf(cam.fov, 42., u)
func _clouds(p: Array, l: Array) -> void:
	var c := at(p)
	s.shut()
	moved = true
	await s.to(c + Vector2(WIDE, 0).rotated(-OVER), 1.4)
	s._sit(s.her(), c + Vector2(WIDE, 0).rotated(-OVER), OVER, "lie")
	lawn = c
	lying = true
	var lie := func(): s.you_sit(c - Vector2(WIDE, 0).rotated(-OVER), OVER, "lie")
	await s.press("옆에 눕기", _near(c, 1.7))
	lie.call()
	for i in l.size():
		await s.wait(2.9 if i == 0 else .7)
		if main.P.act != "sit":
			await s.press("다시 눕기", _near(c, 2.))
			lie.call()
			await s.wait(2.6)
		var n := Goods.make("cloud%d" % i)
		for w in n.find_children("*", "MeshInstance3D", true, false):
			w.material_override = _fleece()
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(n)
		cloud = {n = n, c = c, u = 0., gone = -1., i = i}
		s.call_out(l[i])
		await s.press("손 흔들어 보내기", func(): return cloud.u > .9 and main.P.act == "sit")
		if i == 2: # this one is in no hurry
			await s.wait(1.6)
		cloud.gone = 0.
		await s.wait(1.5)
		_uncloud()
	s.quiet()
	lying = false
	main.stop()
	s._stand(s.her(), c + Vector2(WIDE, 0).rotated(-OVER), .3)
	s.turn_to(main.P.p)
	await s.wait(.6)
func _fleece() -> StandardMaterial3D: # light comes through them, they are never grey from below
	var l := StandardMaterial3D.new()
	l.albedo_color = Color("#ffffff")
	l.roughness = 1.
	l.emission_enabled = true
	l.emission = Color("#dfe9f6")
	l.emission_energy_multiplier = 1.
	return l
func _uncloud() -> void:
	if cloud:
		cloud.n.queue_free()
	cloud = {}
func _float(dt: float) -> void:
	gaze = lerpf(gaze, 1. if on and lying and main.P.act == "sit" and main.P.fig.lie_t > 1.6 and not main.held else 0., 1. - exp(-1.6 * dt))
	if cloud.is_empty():
		return
	cloud.u = minf(1., cloud.u + dt * .8)
	if cloud.gone >= 0.:
		cloud.gone += dt
	var fwd := Vector3(sin(OVER - ASIDE), 0, cos(OVER - ASIDE))
	var side := Vector3(fwd.z, 0, -fwd.x)
	var me_: Vector3 = Vector3(cloud.c.x, Place.walk_y(cloud.c.x, cloud.c.y), cloud.c.y)
	var g: float = maxf(0., cloud.gone)
	var n: Node3D = cloud.n
	n.global_position = me_ - fwd * 19. + Vector3.UP * (10.5 + .25 * sin(t * .7)) + side * (lerpf(3.2, 0., smoothstep(0., 1., cloud.u)) - g * g * 4.2 + .5 * sin(t * .3))
	n.rotation.y = atan2(fwd.x, fwd.z)
	n.scale = Vector3.ONE * 7.5 * maxf(.01, smoothstep(0., 1., cloud.u)) * maxf(.01, 1. - smoothstep(.7, 1.5, g))
## That you are lying there and only look up; the button stays all the same.
func up() -> bool:
	return on and not cloud.is_empty()
func _part(r: int) -> void:
	if r != s.run or not on:
		return
	var l: Array = words()[id].parts
	if int(mine().on[id].part) < l.size() - 1:
		mine().on[id].part = int(mine().on[id].part) + 1
		mine().on[id].seen = []
		var i := id
		main.keep()
		_over()
		main.toast("부탁 · %s — %s" % [words()[i].title, part(i).where])
		return
	_finish()
## All of it at once: what it costs, what it is worth, and that it was.
func _finish() -> void:
	var e: Dictionary = words()[id]
	var m := mine()
	for k in e.get("use", {}):
		if main.play.have(k) < int(e.use[k]): # it went elsewhere meanwhile
			s.stop()
			return
	for k in e.get("use", {}):
		main.purse.use(k, int(e.use[k]))
	var before: Array = m.done.get(id, [Purse.day(), 0, 0, 0, 0.])
	m.done[id] = [before[0], Purse.day(), int(before[2]) + 1, _pick(), Kst.now()]
	m.on.erase(id)
	for w in e.warm:
		main.bond.add(w, int(e.warm[w]))
	if int(before[2]) == 0 and e.has("first"):
		m.owe[e.first.k] = int(m.owe.get(e.first.k, 0)) + int(e.first.n)
	var got := pay()
	var title: String = e.title
	main.end_talk()
	main.keep()
	main.toast("%s 함께 · %s%s" % [Talk.with(main.bond.name_of(e.who)), title, "  (%s)" % got if got else ""])
	_over()
## What is owed goes into the bag when there is room.
func pay() -> String:
	var m := mine()
	for k in m.owe.keys():
		if  main.purse.fits(k, int(m.owe[k])):
			for i in int(m.owe[k]):
				main.purse.add(k, 0.)
			var s_ := "%s %d" % [Goods.about(k).name, int(m.owe[k])]
			m.owe.erase(k)
			return s_
	return ""
func _over() -> void:
	var q := s.her()
	var w: String = s.who
	var went := moved
	main.end_talk()
	_clear(w)
	on = false
	id = ""
	s.run += 1
	s.mode = ""
	marks()
	if went:
		s.go_home()
		return
	q.erase("secret")
	s.who = ""
func _clear(w: String) -> void:
	for k in props:
		props[k].queue_free()
	props = {}
	_glints()
	_uncloud()
	lying = false
	main.P.fig.give_prop(null)
	main.carry.cancel()
	var q: Dictionary = s.nests.body(w) if w != "gabung" else s.beam.him()
	if q.fig.cup and q.get("tea") == null:
		q.fig.hold_cup(false)
## Broken off. It is still yours to do, and nothing was spent.
func stop() -> void:
	asking = ""
	if on:
		var w: String = s.who
		_clear(w)
		on = false
		id = ""
		if w != "gabung":
			s.her().erase("secret")
		marks()
func step(dt: float) -> void:
	t += dt
	_knots(dt)
	_float(dt)
	for g in spots:
		g.n.rotation = Vector3(0, atan2(main.cam.global_position.x - g.n.global_position.x, main.cam.global_position.z - g.n.global_position.z), .22 * sin(t * 1.9 + g.p.x))
		g.n.scale = Vector3.ONE * (1.85 + .25 * sin(t * 3.4 + g.p.x * 3.))
	if not on:
		return
	var p: Dictionary = part(id)
	var far: bool = s.her().p.distance_to(main.P.p) > 9. if p.place == "*" else main.shop.id != p.place if p.place else main.shop.inside() or main.P.p.distance_to(s.her().p) > 20.
	if main.title.visible or main.nap.step != "" or not main.shop.going.is_empty() or far:
		s.stop()
## What the last one left in that place, for your eyes: in the way while it is done again.
func _bare(room: String) -> void:
	for n in kept:
		if is_instance_valid(n) and n.get_meta("room") == room:
			n.queue_free()
	kept = kept.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion())
func marks() -> void:
	for n in kept:
		if is_instance_valid(n):
			n.queue_free()
	kept = []
	if not has_page():
		return
	for i in mine().done:
		if not words().has(i) or not words()[i].has("stay"):
			continue
		var y: Dictionary = words()[i].stay
		var k := int(mine().done[i][3])
		var n := Goods.make(y.good[clampi(k, 0, y.good.size() - 1)] if y.good is Array else y.good)
		var p: Array = y.at[clampi(k, 0, y.at.size() - 1)] if y.at[0] is Array else y.at
		main.add_child(n)
		var b := Shop.base(y.room) + Vector2(p[0], p[2])
		n.position = Vector3(b.x, Place.walk_y(b.x, b.y) + float(p[1]), b.y)
		n.rotation.y = float(y.yaw)
		n.scale = Vector3.ONE * float(y.get("size", 1.))
		n.set_meta("room", y.room)
		kept.append(n)
## A small bow over the head of somebody who has something to ask, or waits for what you have brought. Only near by, and only for you.
func _knots(dt: float) -> void:
	for q in main.crowd + ([s.beam.him()] if main.G.fig else []):
		var w: String = q.who
		var f: Figure = q.fig
		var show: bool = main.started and not main.title.visible and not main.talking and f.root.visible and not q.get("secret", false) and not s.running() and q.p.distance_to(main.P.p) < 13. and main.bond.met(w) and calls(w)
		if not show and not knots.has(w):
			continue
		if not knots.has(w):
			var n := Goods.make("knot")
			main.add_child(n)
			knots[w] = [n, 0.]
		var k: Array = knots[w]
		k[1] = move_toward(k[1], 1. if show else 0., dt * 4.)
		if k[1] <= 0.:
			k[0].queue_free()
			knots.erase(w)
			continue
		k[0].global_position = f.root.global_position + Vector3(0, (2.06 if q.act == "sit" else 2.38) + .03 * sin(t * 2.2), 0)
		k[0].rotation.y = atan2(main.cam.global_position.x - k[0].global_position.x, main.cam.global_position.z - k[0].global_position.z)
		k[0].scale = Vector3.ONE * maxf(.01, smoothstep(0., 1., k[1])) * 1.9
