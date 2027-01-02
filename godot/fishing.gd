class_name Fishing extends Node3D
## One cast from the swing to the catch: cast → wait → bite → strike → fight → land → show → stow or free, or miss.
## It poses the angler, bends the rod, lays the line and moves the fish. main.gd asks it what the button means.
const LONG := 1.75 # the rod
## One stance: arms (forward, twist, outward), forearms, body, legs; `el` is how high the rod points, from straight ahead.
const STANCE := {
	hold = {aL = Vector3(-.95, 0, -.2), aR = Vector3(-1.05, 0, .14), fL = -.6, fR = -.5, lean = .05, tw = 0., hx = .1, hy = 0., hz = 0., bz = .03, L = Vector2(.1, -.12), K = Vector2(.05, .12), el = .62},
	perch = {aL = Vector3(-.8, 0, -.18), aR = Vector3(-.95, 0, .12), fL = -.8, fR = -.6, lean = .16, tw = .1, hx = .04, hy = -.015, hz = .06, bz = -.05, L = Vector2(-.12, .1), K = Vector2(.2, .02), el = .56},
	windup = {aL = Vector3(-1.75, 0, -.42), aR = Vector3(-2.1, 0, -.02), fL = -1.25, fR = -1.05, lean = -.2, tw = .42, hx = .02, hy = .015, hz = -.06, bz = .05, L = Vector2(-.3, .22), K = Vector2(.12, .1), el = 2.3},
	throw = {aL = Vector3(-1.2, 0, -.26), aR = Vector3(-1.4, 0, .1), fL = -.1, fR = -.05, lean = .3, tw = -.2, hx = -.12, hy = -.02, hz = .03, bz = -.03, L = Vector2(-.42, .34), K = Vector2(.4, .05), el = .28},
	watch = {aL = Vector3(-.98, 0, -.22), aR = Vector3(-1.08, 0, .14), fL = -.75, fR = -.65, lean = .27, tw = 0., hx = -.05, hy = -.05, hz = 0., bz = 0., L = Vector2(-.38, -.3), K = Vector2(.62, .56), el = .5},
	strike = {aL = Vector3(-1.75, 0, -.2), aR = Vector3(-1.9, 0, .1), fL = -1.15, fR = -1., lean = -.36, tw = .1, hx = .14, hy = .01, hz = 0., bz = 0., L = Vector2(-.5, .28), K = Vector2(.18, .3), el = 1.6},
	fight = {aL = Vector3(-1.2, 0, -.24), aR = Vector3(-1.3, 0, .14), fL = -1., fR = -.9, lean = -.27, tw = 0., hx = .16, hy = -.055, hz = 0., bz = 0., L = Vector2(-.62, -.2), K = Vector2(.42, .5), el = 1.12},
	haul = {aL = Vector3(-2.05, 0, -.16), aR = Vector3(-2.15, 0, .1), fL = -.9, fR = -.8, lean = -.42, tw = 0., hx = -.1, hy = .02, hz = 0., bz = 0., L = Vector2(-.55, .3), K = Vector2(.1, .4), el = 1.75},
	reach = {aL = Vector3(-1.9, 0, .02), aR = Vector3(-1.9, 0, -.02), fL = -.35, fR = -.35, lean = -.12, tw = 0., hx = -.22, hy = -.03, hz = 0., bz = 0., L = Vector2(-.2, .16), K = Vector2(.3, .3), el = 1.45},
	lift = {aL = Vector3(.32, 0, .5), aR = Vector3(-1.98, 0, -.3), fL = -1.5, fR = -.55, lean = -.05, tw = -.1, hx = -.06, hy = 0., hz = -.12, bz = .05, L = Vector2(.05, -.1), K = Vector2(.02, .16), el = 1.45},
	offer = {aL = Vector3(-.98, 0, .04), aR = Vector3(-.98, 0, -.04), fL = -.62, fR = -.62, lean = -.07, tw = 0., hx = -.03, hy = 0., hz = .07, bz = 0., L = Vector2(.06, -.06), K = Vector2(.05, .05), el = 1.45},
	hug = {aL = Vector3(-.82, 0, .1), aR = Vector3(-.82, 0, -.1), fL = -.85, fR = -.85, lean = -.26, tw = 0., hx = .06, hy = -.05, hz = .1, bz = 0., L = Vector2(-.3, -.22), K = Vector2(.5, .46), el = 1.45},
	stow = {aL = Vector3(-.5, 0, .1), aR = Vector3(.55, 0, -.32), fL = -.9, fR = -.95, lean = .1, tw = -.34, hx = .16, hy = -.02, hz = -.1, bz = .03, L = Vector2(.06, -.06), K = Vector2(.1, .12), el = 1.45},
	bow = {aL = Vector3(-.78, 0, .06), aR = Vector3(-.78, 0, -.06), fL = -.3, fR = -.3, lean = .62, tw = 0., hx = .12, hy = -.24, hz = 0., bz = 0., L = Vector2(-1.3, -.5), K = Vector2(1.3, 1.5), el = 1.45},
	reel_back = {aL = Vector3(-2., 0, .5), aR = Vector3(-1.9, 0, -.5), fL = -.3, fR = -.3, lean = -.5, tw = .2, hx = .2, hy = 0., hz = .1, bz = .1, L = Vector2(-.95, .2), K = Vector2(.1, .5), el = 1.9},
	sat = {aL = Vector3(.5, 0, .5), aR = Vector3(.45, 0, -.5), fL = -.25, fR = -.25, lean = -.16, tw = 0., hx = .2, hy = -.27, hz = -.12, bz = 0., L = Vector2(-1.5, -1.3), K = Vector2(.15, .35), el = 1.2}}
var main: Node3D
var on := false
var phase := ""
var t := 0. # in this phase
var clock := 0.
var kind := ""
var cm := 0.
var best := false # the longest of its kind yet
var fish: Fish
var fight: Fight
var reel := Reel.new()
var pose: Dictionary = STANCE.hold.duplicate()
var out_ := Vector3.ZERO # where the float was thrown
var hook := Vector3.ZERO # where the line enters the water now
var way := Vector2.DOWN
var nibbles: Array = []
var bite_at := 3.
var dip := 0.
var step_t := 0.
var bot := false
var off := false # holding up something from the bag
var told := false # how the net works, said once
var sure := false # asked whether it is to go back into the water
var again := false # it was caught some time ago, and you have not said yet
var full_told := false
var held_told := ""
var brink := Vector3.ZERO # where it is given back to the water
var saw := {} # who spoke of it, and on which day
var pull := 0.
var bend := Vector3.ZERO
var bend_v := Vector3.ZERO
var tip := Vector3.ZERO
var rod_from := Vector3.ZERO
var rod := ImmediateMesh.new()
var line := ImmediateMesh.new()
var rod_i := MeshInstance3D.new()
var line_i := MeshInstance3D.new()
var shade := MeshInstance3D.new()
var spray := CPUParticles3D.new()
var spark := CPUParticles3D.new()
var rings: Array[MeshInstance3D] = []
var ring_n := 0
var ring_t := 0.
var stake := Transform3D() # where the rod is stood while both hands hold the fish

func setup(m: Node3D) -> void:
	main = m
	var cane := StandardMaterial3D.new()
	cane.vertex_color_use_as_albedo = true
	cane.vertex_color_is_srgb = true
	cane.roughness = .45
	rod_i.mesh = rod
	rod_i.material_override = cane
	add_child(rod_i)
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(.97, .98, .98, .8)
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_i.mesh = line
	line_i.material_override = lm
	line_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line_i)
	# The shape under the water.
	var sm := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		for q in [Vector2.ZERO, _blob((i + 1) / 24.), _blob(i / 24.)]:
			st.set_color(Color(1, 1, 1, .9 if q == Vector2.ZERO else .35))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x, 0, q.y))
	st.commit(sm)
	shade.mesh = sm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.vertex_color_use_as_albedo = true
	dm.albedo_color = Color(.03, .16, .24, .62)
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.material_override = dm
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	for q in [[spray, Color(.93, .98, 1., .92), 34, .028, -9.], [spark, Color("#ffdf7a"), 12, .018, -.6]]:
		var p: CPUParticles3D = q[0]
		var s := SphereMesh.new()
		s.radius = q[3]
		s.height = q[3] * 2.
		s.radial_segments = 8
		s.rings = 4
		var pm := StandardMaterial3D.new()
		pm.albedo_color = q[1]
		pm.roughness = .1
		if p == spark:
			pm.emission_enabled = true
			pm.emission = q[1]
			pm.emission_energy_multiplier = 1.6
		s.material = pm
		p.mesh = s
		p.amount = q[2]
		p.one_shot = true
		p.explosiveness = .92
		p.lifetime = .75 if p == spray else 1.
		p.gravity = Vector3(0, q[4], 0)
		p.direction = Vector3.UP
		p.spread = 48. if p == spray else 180.
		p.initial_velocity_min = 1.4 if p == spray else .7
		p.initial_velocity_max = 3.4 if p == spray else 1.4
		p.scale_amount_min = .4
		p.emitting = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
	for i in 6:
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = .93
		tm.outer_radius = 1.
		tm.rings = 40
		tm.ring_segments = 6
		r.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.albedo_color = Color(1, 1, 1, 0)
		r.material_override = rm
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.set_meta("t", 9.)
		add_child(r)
		rings.append(r)
	main.hud.root.add_child(reel)
	stop()

static func _blob(u: float) -> Vector2:
	var a := u * TAU
	return Vector2(sin(a) * .2 * (1. - .35 * cos(a + PI)), cos(a) * .5) if absf(cos(a)) < .93 or cos(a) > 0. else Vector2(sin(a) * .55, -.56)

## What somebody says who sees you give one back, once a day.
const SAW := {lux = "어, 꼬리 봤어? 돌아갈 땐 더 빠르네.", mongeul = "저기까지 내가 눈으로 배웅했어.", charong = "손 시리겠어요. 잔 하나 데워 둘게요."}
func start(from: Vector2, facing: float) -> void:
	way = Vector2(sin(facing), cos(facing))
	var far := 2.6
	for d in [4.6, 4., 3.4, 2.9, 2.6, 2.3]:
		var q: Vector2 = from + way * d
		if not Place.span(q.x, q.y) and Place.water(q.x, q.y) - Place.ground(q.x, q.y) > .45 and Place.bare(q, .35):
			far = d
			break
	var w := from + way * far
	out_ = Vector3(w.x, Place.water(w.x, w.y), w.y)
	on = true
	off = false
	var h: Dictionary = main.purse.held()
	if h: # first the one that is still in your hands
		again = true
		kind = h.k
		cm = h.cm
		_clear()
		fish = Fish.make(kind)
		add_child(fish)
		hook = out_
		_go("show")
		return
	again = false
	_again()

## The hour as the fish count it: the last three minutes of the night, when it grows light, are an hour of their own.
func hour() -> String:
	var s: Atmosphere = main.sky
	return "dawn" if s.time == "night" and s.aim and fposmod(Kst.now(), Net.DAYS) >= 3420. else s.time
func _again() -> void:
	kind = Fish.pick(out_.y < .35, Place.pond(Vector2(out_.x, out_.z)), Kst.date().month, hour()) # settled as it is cast: the hour may turn while you wait
	cm = 0.
	hook = out_
	pull = 0.
	bot = false
	_clear()
	_go("cast")

func _clear() -> void:
	if fish:
		fish.queue_free()
	fish = null
	fight = null
	reel.visible = false

func stop() -> void:
	if on and phase in ["land", "show"] and not off and main.purse.held(): # you walked on: it comes along
		if main.purse.pocket():
			phase = "stow"
			main.keep()
		else:
			held_told = main.me.who
			main.toast("가방에 자리가 없어요. %s 한 마리는 아직 손에 있어요" % Fish.KINDS[kind].name)
	if on and phase == "stow" and not off:
		main.hud.gain("%s 한 마리 · 가방에" % Fish.KINDS[kind].name)
	off = false
	on = false
	phase = ""
	_clear()
	for q in [rod_i, line_i, shade]:
		q.visible = false
	if main:
		main.bob.visible = false

func _go(p: String) -> void:
	phase = p
	t = 0.
	match p:
		"wait":
			nibbles = []
			var n := randi_range(0, 3)
			var at := randf_range(1.1, 2.2)
			for i in n:
				nibbles.append(at)
				at += randf_range(.7, 1.5)
			bite_at = at + randf_range(.3, 1.4)
		"bite":
			_splash(hook, .6)
		"strike":
			_splash(hook, 1.2)
			fight = Fight.new(randi(), Fish.KINDS[kind].ways, Fish.KINDS[kind].hard)
			step_t = 0.
			fish = Fish.make(kind)
			add_child(fish)
			fish.visible = false
		"fight":
			reel.fight = fight
			reel.kind = kind
			reel.visible = true
			if not told:
				told = true
				main.toast("누르고 있으면 뜰채가 올라가고, 놓으면 내려가요")
		"land":
			reel.visible = false
			var q: Dictionary = Fish.KINDS[kind]
			cm = snappedf(lerpf(q.cm[0], q.cm[1], pow(randf(), 1.5)), .1)
			var first: bool = not main.purse.mine().best.has(kind)
			best = main.purse.land(kind, cm) # yours from this moment, whatever you do next
			main.knack.caught(first)
			main.keep()
			_splash(hook, 2.)
			main.P.fig.smile = 9.
		"show":
			sure = false
			if not again:
				spark.global_position = _palm()
				spark.restart()
			_card()
		"free":
			main.hud.card.visible = false
			main.P.want = atan2(way.x, way.y)
			brink = out_
			for i in 42: # the nearest water before your feet
				var q := Vector2(main.P.p.x, main.P.p.y) + way * (.6 + i * .1)
				if not Place.span(q.x, q.y) and Place.water(q.x, q.y) - Place.ground(q.x, q.y) > .25:
					brink = Vector3(q.x, Place.water(q.x, q.y), q.y)
					break
		"miss":
			reel.visible = false
			_splash(hook, .8)
			main.toast("놓쳤어요. 물고기는 유유히 돌아갔어요")

func _card() -> void:
	var q: Dictionary = Fish.KINDS[kind]
	if off: # from the bag: nothing new comes in
		main.hud.catch_card(q.name, cm, q.say, false, false)
		return
	var more := "%s범에 팔려요" % Purse.num(Purse.worth(kind))
	if main.hall.wants(kind) and not main.hall.has(kind):
		more += "  ·  박물관에 아직 없어요"
	if not main.purse.fits(kind):
		more += "  ·  가방에 자리가 없어요"
	main.hud.catch_card(q.name, cm, "물로 돌려보낼까요?" if sure else "아까 잡은 한 마리, 어떻게 할까요?" if again else q.say, best and not again, not again, "도감과 길이는 그대로 남아요" if sure else more)
## What the button says now.
func button() -> Array:
	match phase:
		"cast", "strike", "land", "miss", "stow":
			return []
		"bite":
			return ["hook", "당기기!"]
		"fight":
			return []
		"show":
			return [] if t <= .9 else ["hook", "가방에 넣기" if off else "좀 더 볼래요" if sure else "가방에 담기" if main.purse.fits(kind) else "나중에 고르기"]
		"free":
			return []
	return ["stop", "낚시 그만"]

## And the other one beside it: to let it go.
func other() -> String:
	return "" if not on or phase != "show" or off or t <= .9 else "놓아줄게요" if sure else "놓아주기"
func give_back() -> void:
	if other() == "":
		return
	if not sure: # asked once
		sure = true
		_card()
		return
	if main.purse.let_go():
		main.stamps.did("S13")
		main.keep()
		_go("free")

func press() -> void:
	match phase:
		"bite":
			_go("strike")
		"show":
			if t <= .9:
				return
			if sure:
				sure = false
				_card()
			elif off or main.purse.pocket():
				if not off:
					main.keep()
				main.hud.card.visible = false
				_go("stow")
			else:
				main.stop()

func busy() -> bool: # what must not be broken off by a stray tap
	return on and phase in ["bite", "strike", "fight", "land", "stow", "free"] or on and phase == "show" and t < .9

func _held() -> bool:
	return bot and fight.bot() or not bot and (Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))

func step(dt: float) -> void:
	for r in rings:
		var a: float = r.get_meta("t") + dt
		r.set_meta("t", a)
		r.visible = a < 1.1
		if r.visible:
			r.scale = Vector3(1, .25, 1) * lerpf(.12, r.get_meta("s"), 1. - pow(1. - a / 1.1, 2.))
			(r.material_override as StandardMaterial3D).albedo_color.a = .7 * (1. - a / 1.1)
	if not on:
		var h: Dictionary = main.purse.held()
		if h and held_told != main.me.who and main.started and main.P.act == "idle" and main.P.v > .5 and not main.talking: # from the last time
			held_told = main.me.who
			main.toast("아까 잡은 %s 한 마리가 아직 손에 있어요. 가방을 열면 담고, 물가에서는 놓아줄 수 있어요" % Fish.KINDS[h.k].name)
		return
	t += dt
	clock += dt
	dip = lerpf(dip, 0., 1. - exp(-dt * 9.))
	match phase:
		"cast":
			if t > 1.35:
				_go("wait")
		"wait":
			while nibbles and t > nibbles[0]:
				nibbles.pop_front()
				dip = 1.
				_ring(hook, .35)
			if t > bite_at:
				_go("bite")
				main.stamps.did("S11")
		"bite":
			if bot and t > .3:
				press()
			elif t > Fish.KINDS[kind].bite + .1:
				main.toast("조금 늦었어요. 찌가 푹 잠길 때 당겨 보세요")
				main.knack.lost()
				_go("wait")
		"strike":
			if t > .5:
				_go("fight")
		"fight":
			step_t += dt
			while step_t >= Fight.TICK and not fight.done:
				step_t -= Fight.TICK
				fight.step(_held())
			ring_t -= dt
			if ring_t <= 0.:
				ring_t = .28
				_ring(hook, .7)
				if absi(fight.fish_v) > 70 or not fight.inside():
					_splash(hook, .7)
			if fight.done:
				if fight.done != "caught":
					main.knack.lost()
				_go("land" if fight.done == "caught" else "miss")
		"land":
			if t > 1.05:
				_go("show")
		"stow":
			if t > .7:
				main.stop()
				return
		"free":
			if t > .92 and t - dt <= .92:
				_splash(brink, .25 + .5 * Fish.KINDS[kind].size)
			if t > 1.2 and t - dt <= 1.2:
				_ring(brink + Vector3(way.x, 0, way.y) * .5, .5)
				_seen()
			if t > 1.65:
				main.stop()
				return
		"miss":
			if t > 2.1:
				main.stop()
				return
	_pose(dt)

func _seen() -> void:
	for w in SAW:
		if saw.get(w) == Kst.day():
			continue
		var b: Dictionary = main.story.nests.body(w)
		if b and not b.get("secret", false) and b.fig.root.visible and main.P.p.distance_to(b.p) < 9.:
			saw[w] = Kst.day()
			main.hud.bubble(w, SAW[w])
			return

func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var o := {}
	for n in a:
		o[n] = lerp(a[n], b[n], clampf(k, 0., 1.))
	return o

func _pose(dt: float) -> void:
	var S := STANCE
	var q: Dictionary
	pull = 0.
	match phase:
		"cast":
			if t < .52:
				q = _mix(S.hold, S.windup, ease(t / .46, -1.8))
			elif t < .72:
				q = _mix(S.windup, S.throw, ease((t - .52) / .16, .6))
			else:
				q = _mix(S.throw, S.hold, ease((t - .86) / .5, -1.6))
			pull = .5 if t > .5 and t < .72 else 0.
		"wait":
			q = _mix(S.hold, S.perch, smoothstep(2.4, 3.2, t) * (.5 + .5 * sin(clock * .5)))
			q = _mix(q, S.watch, dip * .9)
			q.hz += .03 * sin(clock * .9)
		"bite":
			q = _mix(S.hold, S.watch, ease(t / .16, .5))
			pull = .3 + .1 * sin(clock * 30.)
		"strike":
			q = _mix(S.watch, S.strike, ease(t / .14, .4)) if t < .3 else _mix(S.strike, S.fight, ease((t - .3) / .2, -1.5))
			pull = 1.
		"fight":
			# The harder it swims away, the further it drags you; when the net has it you lean back and wind.
			var side := sin(clock * 1.7) * .6 + sin(clock * 2.9 + 1.) * .4
			var lose := 0. if fight.inside() else 1.
			var tug := clampf(absf(fight.fish_v) / 120., 0., 1.)
			var wind := sin(clock * 13.)
			q = S.fight.duplicate()
			q.lean += .2 * lose + .05 * sin(clock * 7.) * tug - .08 * (fight.got / float(Fight.FULL))
			q.tw = side * .3
			q.hz = -side * .14
			q.bz = side * .06
			q.L += Vector2(sin(clock * 8.), -sin(clock * 8.)) * .12 * lose # heels scraping
			q.K += Vector2(.12, .12) * (lose + .5 * sin(clock * 5.))
			q.aL += Vector3(.13 * wind, .0, .05 * cos(clock * 13.)) * (1. - lose)
			q.fL += .1 * cos(clock * 13.) * (1. - lose)
			q.el += -.3 * lose + .07 * sin(clock * 9.) * tug
			pull = .72 + .22 * lose + .06 * sin(clock * 21.)
			main.P.a = lerp_angle(main.P.a, atan2(way.x, way.y) - side * .12, 1. - exp(-dt * 5.))
			main.P.want = main.P.a
		"land":
			q = _mix(S.fight, S.haul, ease(t / .2, .5)) if t < .42 else _mix(S.haul, S.reach, ease((t - .42) / .28, -1.6))
			pull = .8 * (1. - smoothstep(.2, .5, t))
			if t > .8:
				q = _mix(S.reach, _held_pose(), ease((t - .8) / .25, -1.5))
		"show":
			q = _held_pose().duplicate()
			var hop := maxf(0., sin(minf(t, .5) / .5 * PI))
			q.hy += .11 * hop + .008 * sin(clock * 3.)
			q.L += Vector2(-.3, .1) * hop
			q.K += Vector2(.5, .2) * hop
			var flap := _flap()
			q.hz += .1 * flap
			q.lean -= .05 * flap
			q.tw += .06 * sin(clock * 2.1)
		"stow": # the bag hangs at the back of the right hip
			q = _mix(_held_pose(), S.stow, ease(t / .32, -1.6))
			q.hx += .1 * sin(minf(t / .6, 1.) * PI)
		"free":
			q = _mix(_held_pose(), S.bow, ease(t / .6, -1.7)) if t < .9 else _mix(S.bow, S.hold, ease((t - 1.3) / .35, -1.6))
			if t > 1.3: # a shake of the wet hand
				q.aR.x += .3 * sin(clock * 40.) * smoothstep(1.65, 1.35, t)
		"miss":
			q = _mix(S.fight, S.reel_back, ease(t / .16, .5))
			q.aL.x += .35 * sin(clock * 17.) * smoothstep(.6, .1, t)
			q.aR.x -= .35 * sin(clock * 15.) * smoothstep(.6, .1, t)
			if t > .22:
				q = _mix(q, S.sat, ease((t - .22) / .24, 1.8))
			if t > .46:
				q.hy += .05 * exp(-(t - .46) * 7.) * absf(sin((t - .46) * 15.))
				q.hz = -.12 + .22 * sin((t - .5) * 7.) * smoothstep(.6, .9, t) * smoothstep(1.5, 1.2, t) # shakes his head
			if t > 1.6:
				q = _mix(S.sat, S.hold, ease((t - 1.6) / .5, -1.6))
	var f := 1. - exp(-dt * (26. if phase in ["cast", "strike", "land", "miss"] else 11.))
	for n in q:
		pose[n] = lerp(pose[n], q[n], f)

func _held_pose() -> Dictionary:
	return STANCE.lift if Fish.KINDS[kind].size < .4 else STANCE.hug if Fish.KINDS[kind].size > .8 else STANCE.offer
## It beats its tail now and then: 0..1.
func _flap() -> float:
	var u := fposmod(clock, 1.9)
	return smoothstep(0., .08, u) * smoothstep(.62, .4, u)

func _bone(n: String) -> Vector3:
	var f: Figure = main.P.fig
	return f.sk.global_transform * f.sk.get_bone_global_pose(f.bone[n]).origin
func _palm() -> Vector3:
	if Fish.KINDS[kind].size < .4:
		return _bone("handR") + Vector3(0, .1, 0)
	return (_bone("handL") + _bone("handR")) * .5

## After the angler has moved: rod, line, float and fish follow the hands.
func draw(dt: float) -> void:
	var bob: Node3D = main.bob
	rod_i.visible = on and not off
	line_i.visible = on and not phase in ["show", "miss", "stow", "free"] and not (phase == "cast" and t < .5)
	if not on:
		return
	var b: Basis = Basis(Vector3.UP, main.P.fig.root.rotation.y)
	var fwd := b.z
	var side := -b.x # the angler's right
	var water := out_.y
	# --- the fish on the hook
	if fight and phase in ["strike", "fight"]:
		var g := fight.got / float(Fight.FULL)
		var sway := sin(clock * 1.7) * .6 + sin(clock * 2.9 + 1.) * .4
		var w := Vector3(way.x, 0, way.y)
		var to := out_ + w * lerpf(.7, -1.1, g) + Vector3(w.z, 0, -w.x) * sway * lerpf(1.25, .5, g)
		if Place.water(to.x, to.z) - Place.ground(to.x, to.z) < .3:
			to = out_
		hook = hook.lerp(Vector3(to.x, water, to.z), 1. - exp(-dt * 6.))
	# --- rod
	var hand := _bone("handR")
	var standing := phase in ["show", "stow", "free"] or phase == "land" and t > .5
	if standing:
		if stake == Transform3D() or phase == "land" and t < .56:
			var g2 := main.P.fig.root.position as Vector3
			stake = Transform3D(Basis(), g2 + Vector3(0, .02, 0) - Vector3(way.x, 0, way.y) * .1 + Vector3(-way.y, 0, way.x) * .62)
	else:
		stake = Transform3D()
	var dir := (fwd * cos(pose.el) + Vector3.UP * sin(pose.el) + side * (.12 + sin(pose.tw) * .4)).normalized()
	var o := hand - dir * .24
	if standing:
		var k := smoothstep(.5, .75, t) if phase == "land" else 1.
		dir = dir.lerp((Vector3.UP + Vector3(way.x, 0, way.y) * .12).normalized(), k).normalized()
		o = o.lerp(stake.origin, k)
	var mouth := hook + Vector3(0, .05, 0)
	var aim := (mouth - (o + dir * LONG)).normalized()
	var want := aim * .62 * pull + Vector3(0, -.05, 0)
	if phase == "cast" and t > .5 and t < .72:
		want = -fwd * .5 + Vector3.UP * .2
	for i in 4:
		bend_v += ((want - bend) * 240. - bend_v * 15.) * dt * .25
		bend += bend_v * dt * .25
	if dt > .06:
		bend = want
		bend_v = Vector3.ZERO
	bend = bend.limit_length(.9)
	_rod(o, dir)
	# --- float, line
	var at := hook
	if phase == "cast":
		var k := clampf((t - .56) / .62, 0., 1.)
		at = tip.lerp(out_, k) + Vector3(0, sin(k * PI) * 1.1, 0)
		if k >= 1. and t - dt < 1.18:
			_splash(out_, .8)
		at.y = at.y if k < 1. else water
	var up := .02 + sin(clock * 2.3) * .02 - dip * .07
	if phase == "bite":
		up = -.13 + sin(clock * 24.) * .03
	bob.visible = phase in ["cast", "wait", "bite"] and (phase != "cast" or t > .5)
	bob.position = at + Vector3(0, up if phase != "cast" or t > 1.18 else 0., 0)
	bob.rotation.z = .25 * sin(clock * 1.6) * (0. if phase == "cast" else 1.)
	var end := bob.position + Vector3(0, .07, 0)
	if phase in ["strike", "fight"]:
		end = hook + Vector3(0, .01, 0)
	elif phase == "land" and fish:
		end = fish.global_transform * Vector3(0, 0, .5)
	if line_i.visible:
		line.clear_surfaces()
		line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		var sag := lerpf(.36, .0, clampf(pull * 1.6, 0., 1.)) * (clampf((t - .7) / .8, 0., 1.) if phase == "cast" else 1.)
		for i in 21:
			var k := i / 20.
			line.surface_add_vertex(tip.lerp(end, k) - Vector3(0, sin(k * PI) * sag, 0) + side * sin(k * PI * 5. + clock * 60.) * .006 * pull)
		line.surface_end()
	# --- shape under water
	shade.visible = phase in ["wait", "bite", "strike", "fight"]
	var s: float = Fish.KINDS[kind].size * 1.25
	var home := hook
	var ang := clock * .7
	if phase == "wait":
		var near := smoothstep(0., bite_at, t)
		var r := lerpf(1.35, .3 + .16 * (1. - dip), near)
		home = out_ + Vector3(cos(ang), 0, sin(ang)) * r * Vector3(1, 0, .8)
		shade.rotation.y = -ang - PI * lerpf(0., .5, smoothstep(.75, 1., near))
	elif phase == "fight":
		shade.rotation.y = lerp_angle(shade.rotation.y, atan2(way.x, way.y) + 1.2 * sin(clock * 1.7 + 1.4), 1. - exp(-dt * 7.))
	shade.position = Vector3(home.x, water + .012, home.z)
	shade.scale = Vector3(s, 1, s * (1. + .05 * sin(clock * 11.)))
	# --- the fish out of the water
	if not fish:
		return
	fish.visible = phase in ["land", "show", "stow", "free"]
	if phase == "land":
		var k := smoothstep(.12, .98, t)
		var c0 := hook + Vector3(0, -.15, 0)
		var p := c0.lerp(_palm(), k) + Vector3(0, sin(k * PI) * 1.35, 0)
		fish.global_position = p
		var tilt := lerpf(-1.3, .1, k)
		var turn := main.P.fig.root.rotation.y as float
		fish.global_basis = (Basis(Vector3.UP, turn + PI + k * PI * .5 + sin(clock * 16.) * .25 * (1. - k)) * Basis(Vector3.RIGHT, tilt)).scaled(Vector3.ONE * Fish.KINDS[kind].size)
		fish.swim(dt, .16, 1.9)
		if k > .05 and k < .7:
			spray.global_position = p
			if not spray.emitting:
				spray.restart()
	elif phase == "free":
		var sz: float = Fish.KINDS[kind].size
		var go := way.rotated(.9 * smoothstep(1., 1.4, t)) # one turn, and away
		var nose := Basis(Vector3.UP, atan2(go.x, go.y))
		var p := _palm() + Vector3(0, .06, 0)
		var drop := smoothstep(.62, .92, t)
		if t < .92:
			nose = nose * Basis(Vector3.RIGHT, .5 * sin(drop * PI))
			p = p.lerp(brink, drop) + Vector3(0, .22 * sin(drop * PI), 0)
			if t < .5: # the head comes round to the water
				nose = fish.global_basis.orthonormalized().slerp(nose, smoothstep(0., .5, t) * .3)
		else:
			p = brink + Vector3(go.x, 0, go.y) * 2.6 * pow(t - .92, 1.4) + Vector3(0, -.5 * smoothstep(.92, 1.6, t), 0)
		fish.global_basis = nose.scaled(Vector3.ONE * sz)
		fish.global_position = p
		fish.swim(dt, .05 + .2 * drop, .8 + 2. * drop)
		shade.visible = t > .95
		shade.position = Vector3(p.x, brink.y + .012, p.z)
		shade.rotation.y = atan2(go.x, go.y)
		shade.scale = Vector3.ONE * sz * 1.25 * smoothstep(1.65, 1.3, t)
	elif phase == "stow":
		var k := smoothstep(.12, .52, t)
		var hip: Vector3 = _bone("hips") + side * .2 - fwd * .16 + Vector3(0, .1, 0)
		fish.global_position = fish.global_position.lerp(hip, 1. - exp(-dt * lerpf(4., 22., k)))
		fish.scale = Vector3.ONE * Fish.KINDS[kind].size * maxf(.02, 1. - k)
		fish.swim(dt, .12, 2.)
	elif phase == "show":
		var turn: float = main.P.fig.root.rotation.y
		var sz: float = Fish.KINDS[kind].size
		var fl := _flap()
		var q := Basis(Vector3.UP, turn)
		var p := _palm()
		if sz < .4: # held up by the lip
			fish.global_basis = (q * Basis(Vector3.UP, PI * .5) * Basis(Vector3.RIGHT, -1.25 + .22 * sin(clock * 19.) * fl)).scaled(Vector3.ONE * sz)
			p += fish.global_basis * Vector3(0, 0, -.42)
		else: # along both hands, its side to you
			var big := sz > .8
			fish.global_basis = (q * Basis(Vector3.BACK, .16 + .1 * sin(clock * 19.) * fl) * Basis(Vector3.UP, -PI * .5)).scaled(Vector3.ONE * sz)
			p += Vector3(0, .085, 0) + q.z * (.07 if big else .1 if Fish.KINDS[kind].has("flat") else .05) # a flat one lies before your hands, not in them
			var tall := 0.
			for r in Fish.KINDS[kind].rows:
				tall = maxf(tall, r[1] + r[3])
			p.y = minf(p.y, main.P.fig.root.position.y + .83 - tall * sz + .3 * maxf(0., pose.hy)) # below the chin: you should see who caught it
		fish.global_position = p
		fish.swim(dt, .035 + .15 * fl, .5 + 2.2 * fl)

func _rod(o: Vector3, dir: Vector3) -> void:
	var n := 16
	var pts: Array[Vector3] = []
	for i in n + 1:
		var s := i / float(n)
		pts.append(o + dir * LONG * s * (1. - .1 * bend.length() * s) + bend * pow(s, 2.2))
	tip = pts[-1]
	rod.clear_surfaces()
	rod.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP if absf(dir.y) < .9 else Vector3.RIGHT
	var ring_at := func(i: int) -> Array:
		var s := i / float(n)
		var a: Vector3 = (pts[mini(n, i + 1)] - pts[maxi(0, i - 1)]).normalized()
		var x := a.cross(up).normalized()
		var y := x.cross(a)
		var r := lerpf(.021, .0045, pow(s, .7)) * (1.45 if s < .16 else 1.) * (1.12 if i % 4 == 0 and s > .2 else 1.)
		var col := Color("#8a5a34") if s < .16 else Color("#c9994f").lerp(Color("#7d5528"), .55 if i % 4 == 0 else 0.).lerp(Color("#c8412f"), smoothstep(.93, .97, s))
		var l := []
		for k in 7:
			var g := k / 6. * TAU
			var nrm := x * cos(g) + y * sin(g)
			l.append([pts[i] + nrm * r, nrm, col])
		return l
	var last: Array = ring_at.call(0)
	for i in range(1, n + 1):
		var now: Array = ring_at.call(i)
		for k in 6:
			for v in [last[k], now[k], last[k + 1], last[k + 1], now[k], now[k + 1]]:
				rod.surface_set_normal(v[1])
				rod.surface_set_color(v[2])
				rod.surface_add_vertex(v[0])
		last = now
	rod.surface_end()

func _ring(at: Vector3, s: float) -> void:
	var r := rings[ring_n]
	ring_n = (ring_n + 1) % rings.size()
	r.position = at + Vector3(0, .02, 0)
	r.set_meta("t", 0.)
	r.set_meta("s", s)
func _splash(at: Vector3, s: float) -> void:
	_ring(at, .5 + .45 * s)
	spray.global_position = at + Vector3(0, .03, 0)
	spray.initial_velocity_max = 2.2 + 1.3 * s
	spray.restart()

## Holds up something you caught before.
func show_off(k: String, size_: float) -> void:
	on = true
	off = true
	kind = k
	_clear()
	cm = size_
	fish = Fish.make(k)
	add_child(fish)
	way = Vector2(sin(main.P.a), cos(main.P.a))
	hook = main.P.fig.root.position
	out_ = hook
	main.P.fig.smile = 4.
	_go("show")

## For photographs: begin somewhere in the middle.
func skip(p: String, k := "", q := {}) -> void:
	if k:
		kind = k
	bot = true
	if p in ["fight", "land", "show", "miss"]:
		_go("strike")
	if fight and q.has("steps"):
		for i in int(q.steps):
			fight.step(fight.bot())
			if fight.done:
				break
		fight.done = ""
	_go(p)
	t = q.get("t", 0.)
