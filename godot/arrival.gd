class_name Arrival extends RefCounted
## The first time somebody comes to the island: by boat, met on the pier by 신짜장 with a sign held the wrong way round, and at the
## fountain by 신형만. About a minute and a half if you go along with it; you may walk off, go fishing first, or have none of it.
## 호현 is met by 나세라 instead, whenever he comes: they have never seen each other (design paper 11). 민재's boat looks like his 요동이.
## Nothing hangs on it: no gift, no task, and nobody is chosen for anybody. The record is one number, purse.mine().arrive:
## 0 not yet, 1 on the pier, 2 they wait for you by the fountain, 3 done, 4 you went straight in. From 3 on you wake in bed as ever.
const DOCK := Vector2(13.5, 34.1)
const GUIDE := Vector2(13.95, 31.7)
const WAY := [Vector2(13.5, 21.), Vector2(13.5, 11.2), Vector2(13.3, 9.2), Vector2(8., 8.1), Vector2(2.2, 6.1)]
const SQUARE := Vector2(.8, 5.8)
const CHIEF := Vector2(-.9, 5.1)
const FROM := Vector2(-6.2, 6.6) # where he comes from, papers under his arm
const FAR_ := Vector3(13.7, 0., 70.)
const NEAR := Vector3(12.6, 0., 39.9)
var main: Node3D
var s: Story
var hers := false # 나세라 is the one on the pier
var stage := "" # boat, land, pier, wait, square; "" when it is over or has not begun
var t := 0.
const BERTH := 41.05 # how near 민재's comes: with the face clear of the planks
const DECK := Vector3(.66, .72, .5) # beside the sail, on the side that is seen
## Ashore one walks: over the deck, up a board laid out from the pier, and along the planks. How fast, whatever the length of it:
const PACE := 2.97
const SPEED_UP := .24
const SLOW_DOWN := .32
const BOARD := [Vector2(.9, -.6), Vector2(13.8, 37.1)] # where it lies: on the step at the boat's side (from the boat), and on the pier
const BOARD_ := [Vector2(1.14, -.52), Vector2(14.15, 37.1)] # 민재's: past the cheeks of it
var landed := 0. # seconds on the way ashore; t goes on counting for the boat and for its camera
var road: Curve2D # that way
var ramp: Node3D # the board
var out := 0. # 0 drawn in on the pier, 1 laid to the boat
var eye := 0. # how much the camera is the boat's
var boat: Node3D
var carved: MeshInstance3D # the head on the bow of 민재's
var card: Node3D # the sign: a board on a stick, written on one side only
var up := 0.
var flip := 0.
var flip_to := 0.
var old := {} # who -> [where they belong, which way they look]
var with_you := false # he brought you here himself
var off := {} # who -> true: on their way back there

func _init(story: Story) -> void:
	s = story
	main = s.main
func at() -> int:
	return int(main.purse.mine().get("arrive", 3))
func _note(n: int) -> void:
	main.purse.mine().arrive = maxi(at(), n)
	main.keep()
func due() -> bool:
	return at() < 2 and not main.get_meta("no_boat", false) # some checks have other things to do
func one(w: String) -> Dictionary:
	return main.crowd.filter(func(q): return q.who == w)[0]
func late() -> bool:
	return main.sky.time == "night"
func rain() -> bool:
	return main.sky.weather == "rain"

# ---- by boat
func begin() -> void:
	main.stop()
	stop()
	hers = main.me.who == "hohyeon"
	if hers:
		_lend("nasera", GUIDE - Vector2(.9, 0.), .0) # a little to the west of him, so that the picture is taken past nobody's hat
		main.guests.put(main.guests.body("naru"), Guests.AWAY, 0.) # he comes ashore a little later; nobody stands in the way of these two
	else:
		for q in [["jjajang", GUIDE, .0], ["hyungman", FROM, 1.7]]:
			_lend(q[0], q[1], q[2])
		_board()
	var her := Nests.spot(main, "fortune", "") # she brings you, whatever the hour
	s._stand(one("fortune"), her[0], her[1])
	_sail()
	_lay_board()
	main.P.act = "idle"
	main.P.stride = 0.
	main.go(DOCK)
	main.P.a = PI
	main.P.want = PI
	main.c.yaw = 0.
	main.c.pitch = .36
	for b in main.hud.bars:
		b.visible = false
	main.hud.note("", "")
	s.run += 1
	s.step_ = 0
	s.who = "fortune"
	stage = "boat"
	t = 0.
	eye = 1.
	_go(s.run)
func _lend(w: String, p: Vector2, a: float) -> void:
	var q := one(w)
	if not old.has(w):
		old[w] = true
	off.erase(w)
	s._stand(q, p, a)
	q.secret = true # out of their usual round for a while
func _sail() -> void:
	boat = Node3D.new()
	main.add_child(boat)
	boat.position = FAR_
	if main.me.who == "minjae":
		carved = ferry(boat)
		return
	hull(boat)
## The little one with the sail that lies at the pier: once more, for whoever goes out in it.
func hull(into: Node3D) -> void:
	var seen := []
	for n in main.isle.root.get_children():
		if n is MultiMeshInstance3D and n.get_meta("n", "") == "sail" and not n.get_meta("k") in seen:
			seen.append(n.get_meta("k"))
			var m := MeshInstance3D.new()
			m.mesh = n.multimesh.mesh
			m.set_meta("k", n.get_meta("k"))
			main.isle.dress(m)
			m.scale = Vector3.ONE * 1.45
			m.rotation.y = PI
			into.add_child(m)
## 민재's: with the face of his 요동이 on the bow. It is a carving; the real one comes when he calls, and nobody has met him by this.
func ferry(into: Node3D) -> MeshInstance3D:
	var n := Goods.make("ferry")
	into.add_child(n)
	n.rotation.y = PI
	var like: ArrayMesh = load("res://beasts/yodongi.res")
	var head := MeshInstance3D.new()
	head.mesh = load("res://beasts/figurehead.res")
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://shaders/beast.gdshader")
	mt.set_shader_parameter("tex", like.get_meta("tex"))
	head.material_override = mt
	n.add_child(head)
	head.scale = Vector3.ONE * 1.95
	head.position = Vector3(0, -.09, .49)
	return head
func _board() -> void:
	card = Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#a9713f")
	wood.roughness = .8
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("#fbf6ea")
	white.roughness = .85
	for q in [[Vector3(.028, .92, .028), Vector3(0, -.36, 0), wood], [Vector3(.80, .46, .028), Vector3(0, .28, 0), wood], [Vector3(.75, .41, .034), Vector3(0, .28, 0), white]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[0]
		m.mesh = b
		m.position = q[1]
		m.material_override = q[2]
		card.add_child(m)
	var l := Label3D.new()
	l.text = "환영합니다\n모시모시 섬"
	l.font = main.hud.ui
	l.font_size = 64
	l.pixel_size = .00195
	l.modulate = Color("#27696f")
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.position = Vector3(0, .28, .021)
	card.add_child(l)
	flip = PI # the written side to himself
	flip_to = PI
	up = 1.
	main.add_child(card)
## Any key brings the boat in at once; Esc and you wake at home, as if you had always lived here.
func pressed(e: InputEvent) -> bool:
	if not stage in ["boat", "land"]:
		return false
	if main.talking:
		return false
	if stage == "boat" and (e is InputEventKey or e is InputEventMouseButton) and e.is_pressed() and not e.is_echo():
		if e is InputEventKey and e.physical_keycode == KEY_ESCAPE:
			_note(4)
			_end()
			main.title.home()
		elif t > .6:
			t = maxf(t, 7.2)
	return true
func look(cam: Camera3D) -> void:
	if eye < .001 or boat == null:
		return
	var u := smoothstep(0., 1., eye)
	var b := boat.position
	var k := smoothstep(0., 8., t)
	var from := b + Vector3(lerpf(4.6, 2.9, k), lerpf(3.3, 2.7, k), lerpf(8.2, 6.4, k))
	var to := b + Vector3(lerpf(-.4, .5, k), lerpf(1.7, 1.5, k), lerpf(-9., -5.4, k))
	if carved and stage == "boat": # first the face of it, then over 민재's shoulder like everybody
		var f := 1. - smoothstep(1.5, 4., t)
		from = from.lerp(b + Vector3(5.6, 2.3, -7.4), f)
		to = to.lerp(b + Vector3(.1, 1.75, -.9), f)
	var mine := Transform3D(Basis.looking_at(to - from), from)
	cam.transform = cam.transform.interpolate_with(mine, u)
	cam.fov = lerpf(cam.fov, 42., u)
	main.sky.cam_attr.dof_blur_amount *= 1. - .9 * u # the whole island is what you look at
func berth() -> Vector3:
	return Vector3(NEAR.x, 0., BERTH) if carved else NEAR
## Where the board lies when it is out: its end on the boat, its end on the pier, both as they are this moment.
func _ends() -> Array:
	var q: Array = BOARD_ if carved else BOARD
	return [boat.transform * Vector3(q[0].x, .8, q[0].y), Vector3(q[1].x, Place.walk_y(q[1].x, q[1].y) + .05, q[1].y)]
func _lay_board() -> void:
	out = 0.
	var q: Array = BOARD_ if carved else BOARD
	var at := berth()
	var from := Vector2(at.x + q[0].x, at.z + q[0].y)
	var long := Vector3(from.x, .76, from.y).distance_to(Vector3(q[1].x, 1.25, q[1].y))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#b98350")
	wood.roughness = .85
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#6d4630")
	dark.roughness = .85
	var box := func(into: Node3D, size: Vector3, p: Vector3, mt: Material) -> void:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		m.mesh = b
		m.material_override = mt
		m.position = p
		into.add_child(m)
	ramp = Node3D.new() # along its own z, from the boat (0) to the pier
	main.add_child(ramp)
	for i in 3:
		box.call(ramp, Vector3(.21, .045, long + .12), Vector3((i - 1) * .222, -.024, long * .5), wood)
	for s in [-1., 1.]:
		box.call(ramp, Vector3(.045, .1, long), Vector3(.352 * s, .0, long * .5), dark)
	for i in int(long / .36):
		box.call(ramp, Vector3(.6, .02, .05), Vector3(0, .006, .22 + i * .36), dark)
	# the step at the boat's side that it is hooked on
	var step_ := Vector2(q[0].x - .22, q[0].y + .1)
	box.call(boat, Vector3(1.02, .05, .5), Vector3(step_.x, .745, step_.y), wood)
	box.call(boat, Vector3(1.02, .04, .05), Vector3(step_.x, .72, step_.y + .25), dark)
	road = Curve2D.new()
	var start := Vector2(at.x + DECK.x, at.z + DECK.z)
	var to: Vector2 = q[1]
	var up_ := (to - from).normalized() * .35
	road.add_point(start, Vector2.ZERO, (from - start) * .3)
	road.add_point(from, -up_, up_)
	road.add_point(to + up_, -up_, up_ * 1.4)
	road.add_point(DOCK, Vector2(0, .7), Vector2.ZERO)
	road.bake_interval = .05
func _board_step(dt: float) -> void:
	if ramp == null or boat == null:
		return
	var there := boat.position.distance_to(Vector3(berth().x, boat.position.y, berth().z)) < .5
	out = move_toward(out, 1. if there and (stage in ["boat", "land"] or main.P.p.distance_to(DOCK) < 14.) else 0., dt / 1.1)
	var e := _ends()
	var dir := Vector3(e[1].x - e[0].x, 0, e[1].z - e[0].z)
	var back := dir * (1. - smoothstep(0., .8, out)) # first along the planks, over the edge, and then down on the boat
	var a: Vector3 = e[0] + back
	a.y = lerpf(e[1].y, e[0].y, smoothstep(.78, 1., out))
	var b: Vector3 = e[1] + back
	ramp.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP, true), a)
func _ashore() -> void:
	stage = "land"
	landed = 0.
func _long() -> float: # seconds the walk takes
	return road.get_baked_length() / PACE + (SPEED_UP + SLOW_DOWN) * .5
## How far along after so many seconds, and how fast: setting off and coming to a stand, and one even pace between.
func _gone(s: float) -> Array:
	var all := _long()
	var d := road.get_baked_length()
	s = clampf(s, 0., all)
	if s < SPEED_UP:
		return [PACE * s * s * .5 / SPEED_UP, PACE * s / SPEED_UP]
	if s < all - SLOW_DOWN:
		return [PACE * (s - SPEED_UP * .5), PACE]
	return [d - PACE * (all - s) * (all - s) * .5 / SLOW_DOWN, PACE * (all - s) / SLOW_DOWN]
## After everybody has been placed for this picture: you are on the deck, or on the way ashore, and he holds his sign up.
func settle() -> void:
	if stage == "boat" and boat:
		main.P.fig.root.position = boat.position + DECK
		main.P.fig.root.rotation.y = PI
	elif stage == "land" and boat:
		var d := road.get_baked_length()
		var g: float = _gone(landed)[0]
		var p := road.sample_baked(g, true)
		var e := _ends()
		var on := clampf((e[0].z - p.y) / (e[0].z - e[1].z), 0., 1.)
		var y := lerpf(boat.position.y + DECK.y, e[0].y, smoothstep(.45, .1, p.y - e[0].z)) if p.y > e[0].z else lerpf(e[0].y, e[1].y, on)
		if p.y < e[1].z: # off the end of it, onto the planks
			y = maxf(Place.walk_y(p.x, p.y), e[1].y - (e[1].z - p.y) * .4)
		main.P.fig.root.position = Vector3(p.x, y, p.y)
		var q := road.sample_baked(minf(g + .25, d), true) - road.sample_baked(maxf(g - .25, 0.), true)
		main.P.fig.root.rotation.y = lerp_angle(PI, atan2(q.x, q.y), smoothstep(0., .5, g) * (1. - smoothstep(d - .9, d - .1, g)))
	if card:
		var q := one("jjajang")
		var f: Figure = q.fig
		var a: float = f.root.rotation.y
		var fwd := Vector3(sin(a), 0, cos(a))
		var side := Vector3(-cos(a), 0, sin(a)) # his right hand
		var hand: Vector3 = f.root.position + side * .42 + fwd * .2 + Vector3(0, lerpf(.42, .74, up) + .012 * sin(main.sky.clock * 2.6), 0)
		f.brace = {handR = [hand, 1.]}
		card.position = hand + side * .12 + Vector3(0, lerpf(.34, .42, up), 0) # clear of his hair
		card.basis = Basis(fwd, .16 + .04 * sin(main.sky.clock * 1.7)) * Basis(Vector3.UP, a + flip)

func step(dt: float) -> void:
	t += dt
	flip = move_toward(flip, flip_to, dt * 7.)
	match stage:
		"boat":
			var u := clampf(t / 8., 0., 1.)
			boat.position = FAR_.lerp(berth(), 1. - pow(1. - u, 2.2))
			main.P.stride = 0.
		"land":
			landed += dt
			main.P.stride = _gone(landed)[1]
			if landed >= _long():
				main.P.stride = 0.
				stage = "pier"
				main.net.walk()
				for b in main.hud.bars:
					b.visible = true
	if carved: # when it comes alongside the cheeks light up, once, as his do
		carved.set_instance_shader_parameter("mood", Vector3(0., 0., .2 + (.8 * smoothstep(5.9, 6.3, t) * (1. - smoothstep(6.8, 7.8, t)) if stage == "boat" else 0.)))
	if not stage in ["boat", "land"]:
		eye = move_toward(eye, 0., dt / 1.3)
	if boat:
		boat.position.y = .05 * sin(main.sky.clock * 1.3) - .04
		boat.rotation = Vector3(.02 * sin(main.sky.clock * 1.1), 0, .03 * sin(main.sky.clock * .9))
		_board_step(dt)
		if not stage in ["boat", "land"] and out <= 0. and (boat.position.z > berth().z + .1 or main.P.p.distance_to(DOCK) > 14.): # it has other people to fetch
			boat.position.z += dt * 2.2
			if boat.position.z > 82. or main.shop.inside():
				_gone_out()
	if stage == "" and at() == 2 and not s.running() and not main.title.visible and not main.talking: # another day, or after a while by the sea
		var d: float = main.P.p.distance_to(SQUARE)
		hers = main.me.who == "hohyeon"
		if hers:
			if not old.has("nasera") and (d > 24. or main.shop.inside()):
				_lend("nasera", WAY[-1], .9)
			elif old.has("nasera") and not off.has("nasera") and d < 5.5 and not main.shop.inside() and main.P.act == "idle":
				s.run += 1
				s.step_ = 0
				_hers_square(s.run)
		elif not old.has("hyungman") and (d > 24. or main.shop.inside()):
			_lend("jjajang", WAY[-1], .9)
			_lend("hyungman", FROM, 1.7)
		elif old.has("hyungman") and not off.has("hyungman") and d < 5.5 and not main.shop.inside() and main.P.act == "idle":
			s.run += 1
			s.step_ = 0
			_square(s.run)
	for w in off.keys():
		var q := one(w)
		if main.shop.inside() or main.title.visible or main.P.p.distance_to(q.p) > 26. or q.p.distance_to(_door(w)) < .3:
			_back(w)
		else:
			_lead(q, dt)
## One of them walks on by themselves, whatever else goes on.
func _door(w: String) -> Vector2: # on the island, whatever the hour: a room behind a shop is reached by the shop's own door
	var k: String = Nests.where(main, w)
	k = Nests.INNER[k][0] if Nests.INNER.has(k) else k
	for d in main.shop.doors:
		if d.id == k:
			return d.out
	return Nests.spot(main, w, "")[0]
func _lead(q: Dictionary, dt: float) -> void:
	var was := [s.who, s.walk, s.way, s.pace, s.heel]
	s.who = q.who
	s.walk = _door(q.who)
	s.way = q.get("way", [])
	s.pace = 1.7
	s.heel = false
	s._walk(dt)
	q.way = s.way
	s.who = was[0]
	s.walk = was[1]
	s.way = was[2]
	s.pace = was[3]
	s.heel = was[4]
func _back(w: String) -> void:
	var q := one(w)
	var k: String = Nests.where(main, w) # it may have grown dark, or light, since they were called away
	q.v = 0.
	q.act = "idle"
	main.shop.settle(q, Nests.spot(main, w, k), k)
	if w == "jjajang":
		_drop_card()
	q.erase("secret")
	q.erase("way")
	old.erase(w)
	off.erase(w)
func _gone_out() -> void:
	for n in [boat, ramp]:
		if n:
			n.queue_free()
	boat = null
	ramp = null
	carved = null
	road = null
	out = 0.
## Broken off: bed, the first page, another friend. Whoever was lent goes back.
func stop() -> void:
	if stage in ["boat", "land"]:
		main.P.stride = 0.
		for b in main.hud.bars:
			b.visible = true
	landed = 0.
	stage = ""
	eye = 0.
	with_you = false
	_gone_out()
	if card:
		card.queue_free()
	card = null
	for w in old.keys():
		_back(w)
func _end() -> void:
	s.stop()

# ---- on the pier
func _go(r: int) -> void:
	await s.until(func(): return t > 8.2 and out >= 1.)
	_note(1)
	if hers:
		_hers(r)
		return
	s.who = "fortune"
	await s.say(["저기 팻말 든 사람 보여?", "네 배가 들어올 때까지 저 자리에서 세 척을 그냥 보냈어."])
	s.shut()
	for b in main.hud.bars:
		b.visible = false
	_ashore()
	await s.until(func(): return stage == "pier")
	s.who = "jjajang"
	await s.wait(.35)
	await s.say(["{me} 님! 환영합… 아.", "다들 주무시니까 이만큼만 환영하겠습니다. 섬 안내 임무를 맡았습니다."] if late() else ["{me} 님! 환영합니다!", "섬 안내 임무를 맡았습니다!"])
	if carved:
		await s.say(["뱃머리가 저보다 먼저 인사했습니다."] if late() else ["보고합니다! 뱃머리가 저보다 먼저 인사했습니다!"])
	var a: int = await s.ask("팻말이 하얀데요?", "나도 손을 흔든다", "바로 시작할게요")
	if a == 2:
		await s.say(["알겠습니다! 짐은 이미 댁에 있습니다! 길은 지도에 다 적혀 있습니다!"])
		return _straight()
	if a == 1:
		s.shut()
		main.P.fig.smile = 2.
		s.quiet()
		main.P.fig.clip = "hi"
		up = .3
		await s.wait(1.1)
		flip_to = 0.
		await s.wait(.7)
		up = 1.
		await s.say(["방금 건 제 인사였습니다! 이쪽은 마을 인사입니다!"])
	else:
		s.quiet()
		one("jjajang").fig.show_feel("gasp")
		await s.wait(1.2)
		flip_to = 0.
		await s.wait(.6)
		await s.say(["빗물 때문에 안 보이는 줄 알았습니다! 제가 돌려 들고 있었습니다!" if rain() else "아! 제가 계속 환영받고 있었습니다!"])
	await s.say(["분수까지는 제가 모시겠습니다! 걸음은… 제가 맞추겠습니다."])
	a = await s.ask("같이 가요", "잠깐 바다부터 볼게요", "바로 시작할게요")
	if a == 2:
		await s.say(["알겠습니다! 우체국은 늘 열려 있습니다!"])
		return _straight()
	_note(2)
	if a == 1:
		await s.say(["알겠습니다! 천천히 오십시오. 저는 분수 옆에 있겠습니다!"])
		s.shut()
		_let_go()
		await _lead_to(false)
		s.turn_to(DOCK)
		stage = ""
		s.who = "" # the island is yours meanwhile
		return
	s.shut()
	_let_go()
	await _lead_to(true)
	with_you = true
	_square(r)
func _let_go() -> void: # from here on you walk by yourself; the sign rests on his shoulder
	stage = "pier"
	up = 0.
func _straight() -> void:
	s.shut()
	_note(4)
	if not hers:
		_met()
	for w in old.keys():
		off[w] = true
	_drop_card()
	stage = ""
	s.who = ""
	s.mode = ""
	main.toast("%s, 어서 와요. 우리 집은 지도(M)에서 찾을 수 있어요" % main.NAMES[main.me.who])
func _drop_card() -> void:
	one("jjajang").fig.brace = {}
	if card:
		card.queue_free()
	card = null
## He goes two steps ahead and looks round; if you stay behind he waits, and if you run past he does not call you back.
func _lead_to(together: bool) -> void:
	for i in WAY.size():
		var p: Vector2 = WAY[i]
		if together:
			var since: float = main.sky.clock
			s.turn_to(main.P.p)
			await s.until(func(): return main.P.p.distance_to(s.her().p) < 4.6 or main.P.p.distance_to(p) < s.her().p.distance_to(p) or main.sky.clock - since > 25.)
			if i == 3 and not late() and main.P.p.distance_to(p) < 9.:
				s.call_out("여기서부터 광장입니다." if hers else "여기부터 광장입니다!")
		await s.to(p, 3.1)
	s.turn_to(main.P.p)
	if together:
		await s.until(func(): return main.P.p.distance_to(SQUARE) < 5.2 and not main.shop.inside() and not main.talking and main.P.act == "idle")

# ---- by the fountain
func _square(r: int) -> void:
	if r != s.run:
		return
	stage = "square"
	s.who = "hyungman"
	main.P.goal = null
	await s.to(CHIEF, 2.4)
	s.turn_to(main.P.p)
	main.face(main.P, CHIEF)
	if not late():
		s.her().fig.clip = "hi"
	var had := with_you and card != null
	with_you = false
	await s.say(["아, {me} 씨! 늦게 오신다고 해서 안 자고 있었어요." if late() else "아, {me} 씨! 배에서 내리는 거 봤어요." if had else "아, {me} 씨! 바다 먼저 보고 오셨구나. 잘하셨어요.", "비 오는 날 온 사람은 오래 산대요. 제가 지금 지어낸 말이에요." if rain() else "비탈로 뛰어오면 꼭 여기서 숨이 차더라고요."])
	if had and not late() and not rain():
		s.who = "jjajang"
		await s.say(["무사히 모셔 왔습니다! 그럼 저는 밀린 편지를…"])
		off.jjajang = true
		s.who = "hyungman"
		await s.say(["잠깐만요. 저 팻말은 또 왜 들고 가요?"])
		s.who = "jjajang"
		s.call_out("돌아오는 길에도 읽으시라고요!")
		await s.wait(1.8)
	else:
		off.jjajang = true
	s.who = "hyungman"
	await s.say(["저 배 놓칠까 봐 안 뛰셔도 돼요. 이제 집이 이쪽이잖아요."])
	var friend: bool = not main.net.mates.is_empty()
	var a: int = await s.ask("집이 어디예요?", "동네부터 보고 싶어요", "친구한테 갈래요" if friend else "")
	if a == 0:
		await s.say(["열쇠 찾느라 주머니 뒤지실 필요 없어요. 문은 늘 열려 있고, 불도 켜 뒀어요.", "지도에서 이름을 누르시면 바로 앞이에요."])
	elif a == 1:
		await s.say(["여기서 빵 냄새 따라가면 가게들이고요. 물소리가 다시 들리면 제자리예요."])
	else:
		await s.say(["먼저 온 분들 이름도 지도에 다 떠요. 반갑게 맞아 줄 거예요."])
	s.shut()
	_note(3)
	_met()
	off.hyungman = true
	stage = ""
	s.who = ""
	s.mode = ""
	if a != 1:
		main.c.wide = true
	if a == 0:
		main.toast("%s네 집이 우리 집이에요" % main.NAMES[main.me.who])
# ---- 호현 and 나세라. Two who have never met make way for each other, twice, both times to the same side; and then she has to ask.
func _hers(r: int) -> void:
	_ashore()
	s.who = "nasera"
	await s.until(func(): return stage == "pier")
	await s.wait(.35)
	var a := 0
	if not main.bond.met("nasera"):
		await s.say(["안녕하세요. 씨앗 가게를 맡고 있는 나세라입니다.", "마중 명단에… {me} 씨, 맞으시죠?"])
		await _aside(.42)
		await s.say(["아, 죄송합니다. 제가 이쪽으로…"])
		await _aside(-.30)
		await s.wait(.7)
		await s.say(["실례지만… 저희, 어디서 만났던가요?"])
		a = await s.ask("오늘 처음 뵙는 것 같아요.", "저도 그 생각을 했어요.", "바로 시작할게요")
		main.bond.of("nasera").pier = a
		main.bond.greet("nasera")
		main.keep()
		if a == 2:
			await s.say(["실례했습니다. 짐은 댁에 있습니다. 길은 지도에 적어 두었습니다."])
			return _straight()
		await s.say(["그렇죠. 실례했습니다. 제가 잠깐 착각했나 봅니다."] if a == 0 else ["…그러셨습니까. 어디서 뵈었는지 여쭤보려고 했는데, 저도 통 생각이 나지 않습니다."])
	await s.say(["밤길이 어둡습니다. 분수까지는 제가 앞에 서겠습니다."] if late() else ["비가 제법 옵니다. 판자가 미끄러우니 분수까지는 천천히 걷겠습니다."] if rain() else ["분수까지 안내해 드리겠습니다."])
	a = await s.ask("같이 가요", "잠깐 바다부터 볼게요", "바로 시작할게요")
	if a == 2:
		await s.say(["알겠습니다. 길은 지도에 적어 두었습니다."])
		return _straight()
	_note(2)
	if a == 1:
		await s.say(["천천히 오십시오. 분수 옆에 있겠습니다."])
	s.shut()
	_let_go()
	await _lead_to(a == 0)
	if a == 1:
		s.turn_to(DOCK)
		stage = ""
		s.who = ""
		return
	with_you = true
	_hers_square(r)
## Both of them to the same side at once, and there they stand again.
func _aside(x: float) -> void:
	s.quiet()
	s.eyes = false
	main.glide(main.P.p + Vector2(x, 0.))
	await s.to(s.her().p + Vector2(x, 0.), 1.5)
	s.quiet()
	s.turn_to(main.P.p)
	await s.wait(.35)
func _hers_square(r: int) -> void:
	if r != s.run:
		return
	stage = "square"
	s.who = "nasera"
	main.P.goal = null
	s.turn_to(main.P.p)
	main.face(main.P, s.her().p)
	await s.say(["여기서부터는 혼자 가셔도 됩니다." if with_you else "…오셨습니까. 바람이 찼을 텐데요.", "서쪽 길 끝에 새싹 간판이 있습니다. 제 가게입니다."])
	with_you = false
	var a: int = await s.ask("집이 어디예요?", "동네부터 보고 싶어요", "친구한테 갈래요" if not main.net.mates.is_empty() else "")
	await s.say([["지도를 펴 드리겠습니다. 이름이 적힌 곳이 {me} 씨 댁입니다."], ["그럼 저는 이만. …가게에서 뵙겠습니다."], ["지도에 먼저 오신 분들이 보입니다. 이름을 누르시면 됩니다."]][a])
	s.shut()
	_note(3)
	off.nasera = true
	stage = ""
	s.who = ""
	s.mode = ""
	if a != 1:
		main.c.wide = true
	if a == 0:
		main.toast("%s네 집이 우리 집이에요" % main.NAMES[main.me.who])

## They have told you their names already.
func _met() -> void:
	for w in ["fortune", "jjajang", "hyungman"]:
		var q: Dictionary = main.bond.of(w)
		if int(q.met) < 0:
			q.met = Purse.day()
	main.keep()
