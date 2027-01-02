class_name Snap extends RefCounted
## A picture with somebody who lives here, taken where you happen to meet (design paper 50). From "이제 편한 이웃" on they say yes.
## It is a real picture of the place and stays on this computer; the page keeps only who, when, where and in what. On another computer the two of you are drawn anew from that, before the stage of the hall.
## With a camera of your own (frames.gd) you also take one of yourself, or of the view alone, wherever you are.
## Nobody else who plays is in it: they were not asked. Their own game does not change for it.
const FROM := 30
const MOST := 48
const SIZE := Vector2i(720, 480)
const GAP := 1.06 # apart, from nose to nose
const NEAR := .94 # and when you know each other well
const POSE := {still = "가만히", wave = "손 흔들기", chin = "꽃받침", cheer = "만세", hip = "허리에 손"}
const NEARER := 1.5 # from you to the camera, when you hold it yourself
const FARTHER := 7.
var main: Node3D
var own := false # your own camera: nobody was asked
var bare := false # and you are not in it
var turn := 0. # where that camera stands
var tip := .1
var far := 3.4
var chat_caption := "" # just your own most recent near line, never a received or private word
var with_caption := false
var card: Label
var drag := false
var stage := "" # "", pose, count, shot, seen
var t := 0.
var id := ""
var mate := {}
var face := "glad"
var pose := "wave"
var views: Array = [] # [which way the camera stands, where you stand, how far it is]
var n := 0
var from := Vector2.ZERO # where you stood
var gaze := 0.
var lift := 0.
var walls: Array = [] # what stands in this room
var at := [Vector3.ZERO, Vector3.ZERO, 30.] # eye, what it looks at, how wide
var panel: Control
var count: Label
var seen: Panel # the picture, held up for a moment
var made := "" # the last one
var tidy: Array = [] # what the hands still have to do with the camera: a look at what came of it, and into the bag
var had := "" # what was in them before
var textures := {}

func _init(m: Node3D) -> void:
	main = m
func on() -> bool:
	return stage in ["pose", "count", "shot"]
static func words(w: String) -> Dictionary:
	return Cast.row(w).get("snap", {yes = "사진이요? 좋아요. 여기서 찍어요.", after = "잘 나왔네요. 잘 간직해 주세요.", pose = "still", face = "plain"})
## Whether they stand with you before it.
func has(w: String) -> bool:
	return on() and not own and mate.get("who") == w
func mine() -> Array:
	return main.purse.mine().get("snaps", [])
func of(w: String) -> Array:
	return mine().filter(func(q): return q.w == w)
func asks(w: String) -> Array:
	return [["같이 사진 찍기", "snap"]] if main.bond.met(w) and int(main.bond.of(w).n) >= FROM and not main.ride.busy() and not w in main.FRIENDS else []
## What is kept of a picture, read back from a page.
static func clean(l) -> Array:
	var o := []
	for q in (l if l is Array else []):
		if not q is Dictionary or not q.get("id") is String or not q.get("w") is String or not (q.get("d") is float or q.get("d") is int) or not q.id.is_valid_filename() or q.id.length() > 40:
			continue
		var s := {id = q.id, w = q.w, d = int(q.d), l = str(q.get("l", "")).left(24), f = [], p = [], coat = str(q.get("coat", "")), wear = {}}
		for i in 2:
			s.f.append(str(q.f[i]) if q.get("f") is Array and q.f.size() == 2 and Shoot.FACES.has(q.f[i]) else "plain")
			s.p.append(str(q.p[i]) if q.get("p") is Array and q.p.size() == 2 and POSE.has(q.p[i]) else "still")
		if q.get("wear") is Dictionary:
			for k in q.wear:
				if q.wear[k] is String or k == "sew":
					s.wear[k] = q.wear[k]
		if is_same(q.get("o"), true): # only the place
			s.o = true
		if not o.any(func(x): return x.id == s.id):
			o.append(s)
	return o.slice(-MOST)

# ---- before the camera
func begin(w: String) -> void:
	if mine().size() >= MOST:
		main.toast("사진첩이 가득해요. 한 장 빼고 찍어요")
		main.choices()
		return
	put_away()
	main.carry.drop()
	own = false
	bare = false
	stage = "pose"
	t = 0.
	id = ""
	mate = main.mate
	from = main.P.p
	walls = []
	find()
	walls = []
	if views.is_empty():
		views = [[main.c.yaw, main.P.p, 3.6, 0., 9., 0., 0.]]
	n = 0
	_go()
	_out()
	main.hud.box.visible = false
	main.hud.root.visible = false
	draw()
## Your own camera, out of the bag.
func alone() -> void:
	if on():
		stop()
		return
	if not main.frames.mine().cam:
		main.toast("사진기가 있으면 찍을 수 있어요. " + Frames.SELLER)
		return
	if mine().size() >= MOST:
		main.toast("사진첩이 가득해요. 한 장 빼고 찍어요")
		return
	if not spare():
		main.toast("지금은 손이 바빠요")
		return
	put_away()
	main.P.goal = null
	own = true
	bare = false
	with_caption = false
	chat_caption = main.net.chat.preview_caption()
	drag = false
	stage = "pose"
	t = 0.
	id = ""
	mate = {}
	from = main.P.p
	tip = .1
	far = 3.4
	turn = main.P.fig.root.rotation.y if main.P.act == "sit" else main.c.yaw # whoever sits does not turn round for it
	var first := turn
	for i in 12: # from where you stand in the open, as near as can be to how you were looking
		var a: float = first + (i + 1) / 2 * TAU / 12. * (1. if i % 2 else -1.)
		if reach(a, tip, far) >= far - .05:
			turn = a
			break
	_aim()
	_out()
	main.hud.root.visible = false
	draw()
## Out of the bag at your side. With an umbrella up there is no hand for it, and it is simply there.
func _out() -> void:
	var f: Figure = main.P.fig
	had = f.tool_k if f.tool_k in ["net", "hoe"] else had
	tidy = []
	f.grip = not f.parts.umbrella.visible
	if f.grip:
		f.clip = "cam_out"
func _in(what: Array) -> void:
	tidy = what
	_tidy()
## One after the other, until the hands are wanted for something else.
func _tidy() -> void:
	var f: Figure = main.P.fig
	var free: bool = main.P.act in ["idle", "sit"] and not f.parts.umbrella.visible and not f.feel_on
	if free and f.clip.begins_with("cam_") and not f.done():
		return
	if free and (f.clip == "" or f.clip.begins_with("cam_")) and tidy:
		f.clip = tidy.pop_front()
		f.grip = not tidy.is_empty()
		return
	tidy = []
	f.grip = false
	if f.clip.begins_with("cam_"):
		f.clip = ""
	if had and f.clip == "" and f.tool_k in ["", "camera"] and main.P.act == "idle":
		f.take(had)
	had = ""
func spare() -> bool:
	return not main.talking and not main.book.visible and not main.c.wide and main.P.act in ["idle", "sit"] and main.P.hop.is_empty() and main.P.fig.lie_t <= 0. and main.nap.step == "" and not main.haul.busy() and not main.carry.busy() and not main.ride.busy() and not main.play.wet and main.play.job.is_empty() and main.play.dip.is_empty() and main.play.tune == "" and not main.sea.busy() and not main.cards.on and not main.yut.on and main.shop.going.is_empty() and not main.story.running()
## How far off that way it can stand with nothing between.
func reach(a: float, up: float, want: float) -> float:
	if main.shop.inside():
		return want
	var o: Vector3 = main.P.fig.root.position + Vector3(0, .95, 0)
	var out := Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up))
	var d := .3
	var roof: bool = Place.top(o.x, o.z) > o.y # on a porch: out from under it first
	while d < want:
		d += .15
		var f := o + out * d
		var over := Place.top(f.x, f.z) + .2
		if f.y < maxf(Place.ground(f.x, f.z), Place.water(f.x, f.z)) + .2 or f.y < over and not roof:
			return maxf(.8, d - .25)
		roof = roof and f.y < over
	return .8 if roof else want
func _aim() -> void:
	var feet: Vector3 = main.P.fig.root.position
	var a: float = main.shop.yaw_in(turn) if main.shop.inside() else turn
	var up := clampf(tip, .0 if main.shop.inside() else -.25, 1.1)
	var out := Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up))
	if bare: # through your own eyes
		var e := feet + Vector3(0, 1.05 if main.P.act == "sit" else 1.25, 0)
		out = Vector3(sin(a) * cos(tip), sin(tip), cos(a) * cos(tip))
		at = [e, e - out, clampf(remap(far, NEARER, FARTHER, 24., 62.), 24., 62.)]
		return
	var d := reach(a, up, far)
	var to := feet + Vector3(0, lerpf(.9, .66, clampf((d - 1.5) / 2., 0., 1.)) - (.3 if main.P.act == "sit" else 0.), 0)
	at = [to + Vector3(0, .2, 0) + out * d, to, 37.]
	if main.P.act != "sit":
		main.face(main.P, Vector2(at[0].x, at[0].z))
## From where the two of you can be seen side by side: round about outdoors, and in a room from where a room is always looked into.
func find() -> void:
	views = []
	var m: Vector2 = mate.p
	var y: float = Place.walk_y(m.x, m.y)
	var room: bool = m.x > Place.ROOMS_AT
	var apart := NEAR if int(main.bond.of(mate.who).n) >= 60 else GAP
	var l := []
	for i in (5 if room else 16):
		var a: float = main.c.yaw + (i - 2) * .22 if room else i * TAU / 16.
		if mate.get("act") == "sit" and absf(angle_difference(a, float(mate.get("home", a)))) > 1.0:
			continue
		for e in [1., -1., 0.]: # to one side of them or the other, or as you stood when you asked
			var p: Vector2 = main.P.p if e == 0. else m + Vector2(cos(a), -sin(a)) * apart * e
			var side := (p - m).normalized()
			if absf(side.dot(Vector2(sin(a), cos(a)))) > .62 or absf(Place.walk_y(p.x, p.y) - y) > .22 or e != 0. and not room_for(p):
				continue
			if p.distance_to(m) > 1.5:
				continue
			var far := clear(a, p, m, y, room)
			if far < 2.5:
				continue
			var best := [99., 3.6, 0., 0.]
			if room: # from wherever nothing on the counter is before a face
				var tall: float = mate.fig.root.position.y
				var mine_: float = tall if e != 0. and mate.get("act") != "sit" else y
				for up in [0., .35, .7, 1.05]:
					for d in [3.6, 2.9, 2.3]:
						var c := (p + m) * .5
						var eye := Vector3(c.x + sin(a) * d, maxf(y, tall) + 1.02 + up, c.y + cos(a) * d)
						var on_: float = mine_ if mine_ > y and blocked(eye, Vector3(p.x, y + .06, p.y)) else y # nobody floats beside a counter
						var s: float = (hidden(eye, Vector3(p.x, on_, p.y)) + hidden(eye, Vector3(m.x, tall, m.y))) * 1.1 + up * .5 + (3.6 - d) * .2
						if s < best[0]:
							best = [s, d, up, on_ - y]
				far = best[1]
			l.append([a, p, far, e, absf(angle_difference(a, main.c.yaw)) * .5 + (.7 if e == 0. else 0.) + (best[0] if room else 3.9 - far) + (absf(angle_difference(a, float(mate.get("home", a)))) * .7 if mate.get("act") == "sit" else 0.), best[2], best[3]])
	l.sort_custom(func(u, v): return u[4] < v[4])
	for q in l: # a few that are truly different
		if views.size() < 4 and views.all(func(v): return absf(angle_difference(v[0], q[0])) > (.18 if room else .6)):
			views.append(q)
## On a pier and a bridge as well as on the ground.
static func room_for(p: Vector2) -> bool:
	var y := Place.walk_y(p.x, p.y)
	return Place._ok(p, p, y, .24) and (p.x > Place.ROOMS_AT or y > .2 and Place.water(p.x, p.y) - y < .02)
## How many of five places of a face have something before them.
func hidden(eye: Vector3, feet: Vector3) -> int:
	var side := (feet - eye).cross(Vector3.UP).normalized() * .17
	return [Vector3(0, .78, 0), Vector3(0, .93, 0), Vector3(0, 1.1, 0), side + Vector3(0, .95, 0), Vector3(0, .95, 0) - side].filter(func(a): return blocked(eye, feet + a + (eye - feet - a).normalized() * .3)).size()
func blocked(eye: Vector3, to: Vector3) -> bool:
	if walls.is_empty():
		for q in main.shop.room.find_children("*", "MeshInstance3D", true, false):
			if q.is_visible_in_tree() and q.mesh:
				walls.append([q.global_transform.affine_inverse(), q.mesh.get_aabb(), q.mesh.generate_triangle_mesh()])
	for w in walls:
		var a: Vector3 = w[0] * eye
		var b: Vector3 = w[0] * to
		if w[1].intersects_segment(a, b) and w[2] and not w[2].intersect_segment(a, b).is_empty():
			return true
	return false
## How far off the camera can stand and still see both, head and waist.
func clear(a: float, p: Vector2, m: Vector2, y: float, room: bool) -> float:
	if room:
		return 3.6
	var far := 3.9
	while far > 2.4:
		var c := (p + m) * .5
		var eye := Vector3(c.x + sin(a) * far, y + 1.12, c.y + cos(a) * far)
		var free: bool = eye.y > maxf(Place.ground(eye.x, eye.z), Place.water(eye.x, eye.z)) + .3
		for q in [p, m, c]:
			for h in [.35, .95]:
				var to := Vector3(q.x, y + h, q.y)
				for i in range(1, 15):
					var v := to.lerp(eye, i / 14.)
					if Vector2(v.x - q.x, v.z - q.y).length() > .35 and v.y < maxf(Place.top(v.x, v.z), Place.ground(v.x, v.z)) + .05:
						free = false
		for o in main.crowd + [{who = "gabung", p = main.G.p}]: # a neighbour passing before it
			if o.who != mate.who and Geometry2D.get_closest_point_to_segment(o.p, c, Vector2(eye.x, eye.z)).distance_to(o.p) < .7:
				free = false
		if free:
			return far
		far -= .35
	return 0.
func _go() -> void:
	var v: Array = views[n]
	var was: Vector2 = main.P.p
	main.P.p = v[1]
	main.P.slip = was - v[1] if was.distance_to(v[1]) < 2.5 else Vector2.ZERO
	var c: Vector2 = (v[1] + mate.p) * .5
	var y := Place.walk_y(c.x, c.y)
	var feet: float = mate.fig.root.position.y
	lift = v[6]
	y = maxf(y, feet) if mate.p.x > Place.ROOMS_AT else y
	at = [Vector3(c.x + sin(v[0]) * v[2], y + 1.02 + v[5], c.y + cos(v[0]) * v[2]), Vector3(c.x, y + .64, c.y), rad_to_deg(2. * atan(1.27 / v[2]))]
	main.face(main.P, Vector2(at[0].x, at[0].z))
## Which way whoever is in it looks.
func toward(p: Vector2) -> float:
	return atan2(at[0].x - p.x, at[0].z - p.y)
func look(cam: Camera3D) -> void:
	if gaze < .002:
		return
	var u := smoothstep(0., 1., gaze)
	cam.position = cam.position.lerp(at[0], u)
	cam.basis = cam.basis.orthonormalized().slerp(Basis.looking_at(at[1] - at[0]), u)
	cam.fov = lerpf(cam.fov, at[2], u)
	if own and on():
		main.P.fig.root.visible = not bare

func step(dt: float) -> void:
	gaze = move_toward(gaze, 1. if on() else 0., dt / .7) if on() or gaze > 0. else 0.
	if (tidy or had) and not on():
		_tidy()
	if not stage:
		return
	t += dt
	if on():
		if own and (not spare() or main.P.p != from) or not own and (not main.talking or main.mate != mate or main.book.visible): # called away
			stop()
			return
		if own:
			_aim()
		_hold(main.P.fig, "still" if main.P.act == "sit" else pose, face)
		if not own:
			var w := words(mate.who)
			_hold(mate.fig, w.pose, w.face)
		if not own and mate.who == "gabung" and main.G.act != "sit": # round and round in the rain, or dancing
			main.G.act = "idle"
		if lift > 0. and not own: # the board behind the counter is long enough for two
			main.P.fig.root.position.y = Place.walk_y(main.P.p.x, main.P.p.y) + lift
		for q in main.net.mates.values() if main.net.mates is Dictionary else main.net.mates:
			q.fig.root.visible = false
	if stage == "count":
		var s := 3 - int(t / .8)
		count.text = str(s) if s > 0 else ""
		if s <= 0:
			stage = "shot"
			_shot()
	elif stage == "seen" and t > 5.:
		put_away()
func _hold(f: Figure, p: String, k: String) -> void:
	f.posed = Shoot.FACES[k]
	f.idle = 0.
	if f.clip == "cam_out" and not f.parts.umbrella.visible and not f.done():
		return
	if own and bare and f == main.P.fig: # what the others see of you meanwhile
		var l := "" if f.parts.umbrella.visible else "cam_look"
		f.posed = [] if l else f.posed # one eye shut, and the other at the glass
		if f.clip != l:
			f.clip = l
		return
	if f == main.P.fig and f.grip: # it stands over there now, and looks at you
		f.grip = false
		f.take("")
	var c := "" if p == "still" or f.parts.umbrella.visible else "snap_" + p
	if f.clip != c and (c or f.clip.begins_with("snap_") or f.clip.begins_with("cam_")):
		f.clip = c
func _free(f: Figure) -> void:
	f.posed = []
	if f.clip.begins_with("snap_") or f.clip.begins_with("cam_"):
		f.clip = ""
## The picture itself: nothing but whoever is in it and the place.
func _shot() -> void:
	panel.visible = false
	var was := mate
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	if stage != "shot" or mate != was:
		return
	var q := {id = "%d-%x" % [Purse.day(), randi()], w = "", d = Purse.day(), l = Place.region(main.P.p), f = [face, "plain"], p = ["still" if main.P.act == "sit" else pose, "still"], coat = "", wear = main.album.worn()}
	if bare:
		q.o = true
	if not own:
		q.merge({w = mate.who, l = Place.region(mate.p), f = [face, words(mate.who).face], p = [pose, words(mate.who).pose], coat = mate.fig.wears.get("coat", "")}, true)
	var im: Image
	if DisplayServer.get_name() == "headless":
		im = Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
		im.fill(Color("#9db7a5"))
	else:
		im = main.get_viewport().get_texture().get_image()
		var r := crop(Vector2(im.get_size()))
		im = im.get_region(Rect2i(r))
		im.convert(Image.FORMAT_RGB8)
		im.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder()))
	im.save_webp(file(q), true, .88) # cannot be written down: then it is drawn from what the page knows
	im.generate_mipmaps()
	textures[q.id] = ImageTexture.create_from_image(im)
	main.purse.mine().snaps = mine() + [q]
	made = q.id
	main.keep()
	_back()
	_in(["cam_click", "cam_peek", "cam_away"] if bare else ["cam_peek", "cam_away"])
	stage = "seen"
	t = 0.
	hold_up(q)
	if own:
		return
	main.hud.box.visible = true
	main.show_lines([words(was.who).after], main.choices)
## What of the screen is in it.
static func crop(s: Vector2) -> Rect2:
	var h := minf(s.y * .8, s.x * .62)
	return Rect2((s.x - h * 1.5) / 2., (s.y * .84 - h) / 2., h * 1.5, h).abs()
func _back() -> void:
	if is_instance_valid(card):
		card.hide()
		card.queue_free()
	card = null
	chat_caption = ""
	with_caption = false
	_free(main.P.fig)
	if own:
		main.P.fig.root.visible = true
		main.hud.root.visible = true
		if panel:
			panel.queue_free()
			panel = null
		return
	_free(mate.fig)
	var was: Vector2 = main.P.p
	if was != from:
		main.P.p = from
		main.P.slip = was - from if was.distance_to(from) < 2.5 else Vector2.ZERO
	main.face(main.P, mate.p)
	main.hud.root.visible = true
	if panel:
		panel.queue_free()
		panel = null
## No picture after all.
func stop() -> void:
	if not on():
		return
	var still: bool = not own and main.talking and main.mate == mate
	stage = ""
	_back()
	_in(["cam_away"])
	if still:
		main.hud.box.visible = true
		main.choices()
func put_away() -> void:
	stage = ""
	if seen:
		seen.queue_free()
		seen = null
func input(e: InputEvent) -> void:
	if own and stage == "pose":
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
				far = maxf(NEARER, far * .92)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
				far = minf(FARTHER, far * 1.09)
			elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				drag = e.pressed
			return
		if e is InputEventMouseMotion:
			if drag or e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
				var k: float = Prefs.now.look * (.5 if bare else 1.)
				turn = wrapf(turn - e.relative.x * .005 * k, -PI, PI)
				tip = clampf(tip + e.relative.y * .0032 * k * (-1. if Prefs.now.flip else 1.), -1.1, 1.1)
			return
	if not e is InputEventKey or not e.pressed or e.echo or stage != "pose" and e.physical_keycode != KEY_ESCAPE:
		return
	match e.physical_keycode:
		KEY_ESCAPE, KEY_P:
			if stage != "shot":
				stop()
		KEY_E, KEY_SPACE, KEY_ENTER:
			snap()
		KEY_LEFT, KEY_A:
			other(-1)
		KEY_RIGHT, KEY_D:
			other(1)
func other(by: int) -> void:
	if own:
		turn = wrapf(turn + by * .2, -PI, PI)
		return
	if stage == "pose" and views.size() > 1:
		n = posmod(n + by, views.size())
		_go()
func snap() -> void:
	if stage == "pose":
		stage = "count"
		t = 0.
		draw()

# ---- what there is to press
func draw() -> void:
	var h: Hud = main.hud
	if panel:
		panel.queue_free()
	panel = Control.new()
	panel.name = "Snap"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(panel)
	var s: Vector2 = h.root.size
	var k := minf(1., minf(s.x / 1280., s.y / 700.))
	var r := crop(s)
	if is_instance_valid(card):
		card.hide()
		card.queue_free()
	card = null
	if own and not bare and with_caption and chat_caption:
		card = h._label(Label.new(), 22, Hud.INK_, Hud.CREAM)
		card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_theme_stylebox_override("normal", Hud.flat(Hud.CREAM, 20, Vector2(18, 10)))
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.custom_minimum_size.x = clampf(h.ui.get_string_size(chat_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 38., 90., minf(r.size.x * .78, 642.))
		card.text = h.whole_words(chat_caption, 22, minf(r.size.x * .78, 642.) - 38.)
		card.position = Vector2(r.get_center().x - card.custom_minimum_size.x / 2., r.position.y + 26.)
		card.draw.connect(func():
			if is_instance_valid(card):
				var p := Vector2(card.size.x / 2., card.size.y)
				card.draw_colored_polygon(PackedVector2Array([p + Vector2(-10,-1), p + Vector2(10,-1), p + Vector2(0,10)]), Hud.CREAM))
		h.add_child(card)
	var f := Panel.new()
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = Color(1, .98, .93, .85)
	b.set_border_width_all(3)
	b.set_corner_radius_all(6)
	f.add_theme_stylebox_override("panel", b)
	f.position = r.position
	f.size = r.size
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(f)
	count = Label.new()
	count.add_theme_font_override("font", h.ui)
	count.add_theme_font_size_override("font_size", int(s.y * .2))
	count.add_theme_color_override("font_outline_color", Color(.25, .18, .1, .7))
	count.add_theme_constant_override("outline_size", 18)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.size = r.size
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(count)
	if stage != "pose":
		return
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", int(8 * k))
	panel.add_child(rows)
	var btn := func(row: Control, text: String, name: String, on_: bool, go: Callable) -> void:
		var q := h._btn(Button.new(), text, Hud.TEAL if on_ else Hud.PAPER, Hud.PAPER if on_ else Hud.INK)
		q.name = name
		q.add_theme_font_size_override("font_size", int(20 * k))
		q.pressed.connect(go)
		row.add_child(q)
	var sets := [["얼굴", AlbumPage.FACE, "Face_", face], ["몸짓", POSE, "Pose_", pose]]
	if own and main.P.act == "sit":
		sets[1][1] = {}
	if bare:
		sets = [["", {}, "Pose_", ""]]
	for row in sets:
		var l := HBoxContainer.new()
		l.alignment = BoxContainer.ALIGNMENT_CENTER
		l.add_theme_constant_override("separation", int(8 * k))
		rows.add_child(l)
		for o in row[1]:
			btn.call(l, row[1][o], row[2] + o, row[3] == o, func():
				if row[2] == "Face_":
					face = o
				else:
					pose = o
				draw.call_deferred())
		if row[2] == "Face_":
			if own:
				if chat_caption and not bare:
					btn.call(l, "내 말풍선 빼기" if with_caption else "내 말풍선 넣기", "MyCaption", with_caption, func():
						with_caption = not with_caption
						draw.call_deferred())
			elif views.size() > 1:
				btn.call(l, "다른 쪽에서", "Turn", false, func(): other(1))
		else:
			var gap := Control.new()
			gap.custom_minimum_size.x = 18 * k
			l.add_child(gap)
			if own:
				btn.call(l, "나도 나오기" if bare else "풍경만", "Bare", false, func():
					bare = not bare
					with_caption = false
					tip = 0. if bare else .1
					draw.call_deferred())
			btn.call(l, "찰칵 (E)", "Go", true, snap)
			var go := l.get_node("Go") as Button
			for w in ["normal", "hover"]:
				go.add_theme_stylebox_override(w, Hud.flat(Color("#c9573c") if w == "normal" else Color("#b64a31")))
			btn.call(l, "그만 (Esc)", "Stop", false, stop)
	if own:
		var say := Label.new()
		say.text = "끌면 돌아보고, 휠로 가까이 가요"
		say.add_theme_font_override("font", h.ui)
		say.add_theme_font_size_override("font_size", int(18 * k))
		say.add_theme_color_override("font_outline_color", Color(.2, .15, .1, .8))
		say.add_theme_constant_override("outline_size", 8)
		say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		say.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rows.add_child(say)
		rows.move_child(say, 0)
	rows.reset_size()
	var z := rows.get_combined_minimum_size()
	rows.size = z
	rows.position = Vector2((s.x - z.x) / 2., s.y - z.y - 14. * k)
## The one on the wall before you, close up.
func regard() -> void:
	var w: String = main.homes.who_of(main.homes.here)
	var i: int = main.frames.near()
	if on() or i < 0:
		return
	var q: Dictionary = main.frames.of(w)[i][5]
	var tex: Texture2D = main.frames.picture(w, q)
	if q.is_empty():
		return
	if tex == null:
		main.toast("인화하는 중이에요")
		return
	hold_up(q, tex, caption(q, w))
	stage = "seen"
	t = 0.
func caption(q: Dictionary, whose := "") -> String:
	var d := Kst.date(q.d)
	var whom := "" if whose in ["", main.me.who] else str(main.NAMES[whose])
	var who := "풍경" if q.get("o", false) else "%s 함께" % Talk.with(main.bond.name_of(q.w)) if q.w and whom == "" else "%s, %s" % [whom, main.bond.name_of(q.w)] if q.w else whom if whom else "나"
	return "%s · %d월 %d일" % [who, d.month, d.day]
## The picture, held up in the corner while they say a word about it.
func hold_up(q: Dictionary, tex: Texture2D = null, line := "내 사진첩에 넣었어요") -> void:
	if seen:
		seen.queue_free()
	seen = Panel.new()
	seen.name = "Held"
	seen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seen.add_theme_stylebox_override("panel", Hud.flat(Color("#fbf6ea"), 6))
	var s: Vector2 = main.hud.root.size
	var w := minf(560., s.x * .44) if tex else minf(360., s.x * .27)
	seen.size = Vector2(w + 24, w / 1.5 + 54)
	seen.position = Vector2(s.x - seen.size.x - 34, 92)
	seen.pivot_offset = seen.size / 2.
	seen.rotation = .035
	main.hud.root.add_child(seen)
	var i := TextureRect.new()
	i.texture = tex if tex else textures[q.id]
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	i.clip_contents = true
	i.position = Vector2(12, 12)
	i.size = Vector2(w, w / 1.5)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seen.add_child(i)
	var l := Label.new()
	l.text = line
	l.add_theme_font_override("font", main.hud.ui)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Hud.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, w / 1.5 + 20)
	l.size = Vector2(seen.size.x, 26)
	seen.add_child(l)

# ---- afterwards
func folder() -> String:
	return "user://pictures" if main.kept() else "user://pictures-test"
func file(q: Dictionary) -> String:
	return "%s/%s-%s.webp" % [folder(), main.me.who, q.id]
## As it was taken; or, on a computer that does not have it, the same two in the same clothes.
func picture(q: Dictionary, who := "") -> Texture2D:
	var mine_: bool = who in ["", main.me.who]
	if mine_ and textures.has(q.id):
		return textures[q.id]
	if mine_ and FileAccess.file_exists(file(q)):
		var im := Image.new()
		if im.load_webp_from_buffer(FileAccess.get_file_as_bytes(file(q))) == OK:
			im.generate_mipmaps()
			textures[q.id] = ImageTexture.create_from_image(im)
			return textures[q.id]
	if q.get("o", false): # a view cannot be drawn anew: the sea and the sky of it
		return Frames.haze()
	if q.w and (not Figure.known(q.w) or q.w in main.FRIENDS):
		return null
	var l := [{who = main.me.who if mine_ else who, face = q.f[0], pose = q.p[0], wear = q.wear}]
	if q.w:
		l.append({who = q.w, face = q.f[1], pose = q.p[1], coat = q.coat})
	return main.album.shoot.picture("snap-" + ("" if mine_ else who + "-") + q.id, l)
func drop(id_: String) -> void:
	for q in mine():
		if q.id == id_:
			main.purse.mine().snaps = mine().filter(func(x): return x.id != id_)
			textures.erase(id_)
			if main.stamps.glows(id_):
				main.stamps.glow(id_)
			main.album.shoot.forget("snap-" + id_)
			if main.keep() and FileAccess.file_exists(file(q)):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(file(q)))
			return
func forget() -> void: # somebody else plays now
	stop()
	put_away()
	textures = {}
