class_name Quay extends Node3D
## The landing on the other side of the water, where a friend waits for the first boat (boarding.gd lays its ticket over it): boards, a ticket window,
## a rail with fourteen sets of clothes, gulls; and on the horizon the island itself, the real one, 440 metres away over the same sea.
## Then: along the jetty, a hop, a wave, and out. The last picture of it is the first of the arrival (arrival.gd), so nothing is seen to change.
const AT := Vector3(14., 1.02, 470.) # the boards; the water is at 0
const BOAT := Vector3(-3.95, -1.02, -5.7) # beside the jetty
const WAY := [Vector2(0., 0.), Vector2(-.45, -1.95), Vector2(-1.6, -3.5), Vector2(-1.8, -5.25)]
const PACE := 2.3
const SEA := 13. # when the picture changes to open water; before it, everything happens at the landing
const DIP := .32
const END := 20.2
const RUSH := 8.25 # as fast as the boat comes in when the arrival takes it over
var main: Node3D
var boat := Node3D.new()
var gulls := [] # [node, wing, wing, phase]
var tops := {} # what hangs on the rail
var glows: Array[OmniLight3D] = []
var t := -1. # since setting off; -1 while they are still choosing
var near := 0. # 0 the whole landing, 1 close to the friend
var long := 0. # how far they have to walk
var hopped := 0.
var waves := 0

func _init(m: Node3D) -> void:
	main = m
	position = AT
	var g := Goods.make("quay")
	add_child(g)
	_plain(g)
	var rail := Goods.make("quayrail")
	rail.position = Vector3(-1.95, 0, -1.25)
	rail.rotation.y = .38
	add_child(rail)
	var i := 0
	for s in Boarding.sets():
		var id: String = Boarding.sets()[s][0]
		tops[id] = _top(id)
		tops[id].position = Vector3(-.8125 + i * .125, .47, 0)
		tops[id].rotation.y = -1.15
		rail.add_child(tops[id])
		i += 1
	var glass := Goods.make("quayglass")
	glass.position = Vector3(-2.98, 0, -.62)
	glass.rotation.y = .75
	add_child(glass)
	boat.position = BOAT
	add_child(boat)
	if main.me.who == "minjae":
		main.story.arrival.ferry(boat)
	else:
		main.story.arrival.hull(boat)
	for q in [[Vector3(-3.7, 3.2, -2.1), 1.5], [Vector3(4.3, 1.7, .2), 1.2]]:
		var l := OmniLight3D.new()
		l.position = q[0]
		l.light_color = Color("#ffcf8a")
		l.omni_range = 7.
		l.set_meta("e", q[1])
		add_child(l)
		glows.append(l)
	for k in 5:
		_gull(k)
	for q in [["모시모시 섬 가는 배", Vector3(4.5, 2.5, -.275), 62, "#27696f"]]:
		var l := Label3D.new()
		l.text = q[0]
		l.font = main.hud.sign_font
		l.font_size = q[2]
		l.pixel_size = .0034
		l.modulate = Color(q[3])
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.position = q[1]
		add_child(l)
	for q in range(1, WAY.size()):
		long += WAY[q].distance_to(WAY[q - 1])
func _plain(n: Node) -> void: # out here nothing is worn or carried
	main.isle.dress(n)
	for q in n.get_children():
		_plain(q)
func _top(id: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = load("res://people/%s-top.res" % id)
	var tex: Array = m.mesh.get_meta("tex")
	for i in tex.size():
		var mt := ShaderMaterial.new()
		mt.shader = preload("res://shaders/doll.gdshader")
		mt.set_shader_parameter("tex", tex[i])
		mt.set_shader_parameter("lift", .06)
		m.set_surface_override_material(i, mt)
	return m
func _gull(k: int) -> void:
	var g := Goods.make("gull")
	var w := []
	for s in [1., -1.]:
		var q := Goods.make("gullwing")
		q.scale.x = s
		q.position = Vector3(s * .075, .045, .02)
		g.add_child(q)
		w.append(q)
	if k == 0: # this one sits on its post until somebody comes by
		var f := Goods.make("gullfeet")
		f.position.y = -.17
		g.add_child(f)
		f.name = "Feet"
	add_child(g)
	gulls.append([g, w[0], w[1], k * 1.7])

func leave() -> void:
	t = 0.
func over() -> bool:
	return t >= END
## Any key: on to the next picture.
func hurry() -> void:
	t = maxf(t, SEA if t < SEA else END)
func walk() -> float: # when the walk is over and the hop begins
	return .55 + long / PACE
var last := 0.
func step(dt: float) -> void:
	last = dt
	near = lerpf(near, 1. if main.title.boarding.page == "edit" else 0., 1. - exp(-dt * 3.2))
	var c: float = main.sky.clock
	for l in glows:
		l.light_energy = l.get_meta("e") * main.sky.glow
		l.visible = main.sky.glow > .02
	var worn: String = main.P.fig.wears.get("top", "")
	for id in tops:
		tops[id].visible = id != worn # it is on you
	if t >= 0.:
		t += dt
	var P = main.P
	var off := t - walk()
	P.stride = 0.
	if t >= .55 and off < 0.:
		P.stride = PACE
	elif off > 1.0 + 1.5 * waves and waves < 2 and P.fig.clip == "" and t < SEA: # twice, to whoever stays behind
		waves += 1
		P.fig.clip = "hi"
		P.fig.smile = 3.
	# ---- the boat: at its rope, then out; later far from any shore
	var out := maxf(0., t - walk() - 1.5)
	boat.position = BOAT + Vector3(0, 0, -.42 * out * out - .25 * out)
	if t >= SEA:
		boat.position = Vector3(Arrival.FAR_.x, 0, Arrival.FAR_.z + (END - t) * RUSH) - AT
	boat.position.y = .05 * sin(c * 1.3) - .04 - AT.y
	boat.rotation = Vector3(.02 * sin(c * 1.1), 0, .03 * sin(c * .9))
	_fly(c, dt)
func _fly(c: float, _dt: float) -> void:
	for i in gulls.size():
		var g: Node3D = gulls[i][0]
		var ph: float = gulls[i][3]
		var beat := .5 * sin(c * (6.5 + i * .4) + ph) * (.35 + .65 * smoothstep(-.2, .5, sin(c * .7 + ph))) + .12
		var at: Vector3
		var way: Vector3
		if t >= SEA: # along with the boat for a while
			var u := t - SEA
			var b := boat.position + AT
			at = b + Vector3([-3.1, 2.5, -4.6, 3.9, -1.9][i] + .4 * sin(c * .6 + ph), [2.5, 3.3, 3.9, 2.3, 4.5][i] + .3 * sin(c * .9 + ph) + maxf(0., u - 5.) * .5, [-1.6, -3.2, -4.4, -.4, -5.2][i] + .5 * sin(c * .5 + ph) - maxf(0., u - 4.6) * (1.2 + i * .4)) - AT
			way = Vector3(.12 * cos(c * .6 + ph), .08, -1.)
		elif i == 0 and t < 1.3:
			at = Vector3(-.88, .7, -4.4)
			way = Vector3(sin(.5 + .5 * sin(c * .3)), 0, cos(.5 + .5 * sin(c * .3)))
			beat = 9. # folded
		elif i == 0:
			var u := t - 1.3
			at = Vector3(-.88 + u * 1.5, .7 + u * 1.15, -4.4 - u * 2.6)
			way = Vector3(.5, .3, -.9)
			beat = .75 * sin(u * 17.)
		else:
			var a := c * (.16 + .03 * i) + ph * 2.1
			var r := 5.5 + i * 1.6
			at = Vector3(-4. + i * 1.2 + cos(a) * r, 4.6 + i * .75 + .5 * sin(c * .4 + ph), -13. - i * 2.5 + sin(a) * r * .6)
			way = Vector3(-sin(a), 0, cos(a) * .6)
		g.position = at
		g.rotation = Vector3(-atan2(way.y, Vector2(way.x, way.z).length()), atan2(way.x, way.z), 0)
		if g.has_node("Feet"):
			(g.get_node("Feet") as Node3D).visible = beat > 5.
		for s in 2:
			var w: Node3D = gulls[i][1 + s]
			var k := 1. if s == 0 else -1.
			if beat > 5.: # wings laid along the back
				w.rotation = Vector3(0, k * 1.28, k * -.5)
				w.position = Vector3(k * .085, .055, .09)
			else:
				w.rotation = Vector3(0, 0, k * beat)
				w.position = Vector3(k * .075, .045, .02)
## After everybody has been placed for this picture (main.tick): the friend stands here and not where the island thinks.
func settle() -> void:
	var r: Node3D = main.P.fig.root
	var at := Vector3.ZERO
	var a: float = main.P.a
	if t >= .2:
		var gone := clampf((t - .55) * PACE, 0., long)
		var q := gone
		var p: Vector2 = WAY[0]
		var way: Vector2 = WAY[1] - WAY[0]
		for i in range(1, WAY.size()):
			var l: float = WAY[i].distance_to(WAY[i - 1])
			way = WAY[i] - WAY[i - 1]
			p = WAY[i - 1].move_toward(WAY[i], q)
			q -= l
			if q <= 0.:
				break
		at = Vector3(p.x, 0, p.y)
		var off := t - walk()
		a = atan2(way.x, way.y)
		if off > 0.:
			a = -PI * .5
			var u := smoothstep(0., 1., clampf(off / .8, 0., 1.))
			at = at.lerp(boat.position + Arrival.DECK, u) + Vector3(0, .7 * sin(u * PI), 0)
			if off > .8: # back to whoever stays behind, a wave, and then ahead
				a = lerp_angle(-PI * .5, .25, smoothstep(.8, 1.2, off))
				a = lerp_angle(a, PI, smoothstep(4.4, 5.2, off))
	if t >= SEA:
		at = boat.position + Arrival.DECK
		a = PI
	main.P.a = lerp_angle(main.P.a, a, 1. if t >= SEA else 1. - exp(-last * 13.)) if t >= .2 else a
	main.P.want = main.P.a
	r.position = AT + at
	r.rotation.y = main.P.a + (TAU * smoothstep(0., 1., main.spin) if t < 0. else 0.)
## How dark the picture is between the landing and the open sea.
func veil() -> float:
	return 1. - smoothstep(0., DIP, absf(t - SEA)) if t > 0. else 0.
func look(cam: Camera3D) -> void:
	var c: float = main.sky.clock
	var k: float = minf(1., main.get_viewport().get_visible_rect().size.aspect() / 1.7)
	var from := Vector3(1.75 * k, 1.75 + .03 * sin(c * .4), 6.9).lerp(Vector3(.98 * k, 1.22, 3.75), near)
	var to := Vector3(1.55 * k, 1.5, 0.).lerp(Vector3(.93 * k, 1.03, 0.), near)
	cam.fov = 40.
	if t >= 0. and t < SEA:
		var u := smoothstep(.3, 4.2, t)
		var b := boat.position + Vector3(0, 1.9, 0)
		from = from.lerp(Vector3(.35, 2.0, -1.5), u)
		to = to.lerp(Vector3(-2.7, .85, -5.9).lerp(b, smoothstep(4.4, 7., t)), u)
	elif t >= SEA: # from before the bow round to behind the shoulder; there the island is, and there the arrival goes on
		var u := smoothstep(1.4, END - SEA - .5, t - SEA)
		var his: bool = main.me.who == "minjae" # there it begins with the face on the bow
		var w := lerpf(.9 if his else 2.35, 2.49 if his else .511, u)
		var far := lerpf(6.6, 9.4, u)
		from = boat.position + Vector3(sin(w) * far, lerpf(1.5, 2.3 if his else 3.3, u), cos(w) * far)
		to = boat.position + Vector3(.1, 1.75, 0.).lerp(Vector3(.1, 1.75, -.9) if his else Vector3(-.4, 1.7, -9.), u)
		cam.fov = 42.
	cam.look_at_from_position(AT + from, AT + to)
	main.sky.cam_attr.dof_blur_far_enabled = false
	main.sky.cam_attr.dof_blur_near_enabled = false
