class_name Mate extends RefCounted
## A friend who is here from another computer: the same body as yours, moved by what their game says.
const LATE := [120., 420.] # ms behind, so that there is always a next step to walk toward: little on a good line, more on a rough one
const FAR := 7. # further than this at once is not walking: they are simply there
var main: Node3D
var who := ""
var fig: Figure
var tag: Label
var p := Vector2.ZERO
var y := 0.
var a := 0.
var v := 0.
var steps: Array = [] # [their clock, position, which way, how fast]
var gap := INF # their clock to ours
var rough := 0. # how much later than the quickest words the late ones come
var late := 170.
var is_ := {act = "idle"}
var hop := -1.
var talks := 0.
var arms: Node3D # what they carry
var here := false # we know where they are, and they are to be seen
var off := false # in a story of their own (story.gd, `apart`)
var hold := 0. # and just back from it: where they are comes a moment later
var veil := 0. # 1: not to be seen
var rod: MeshInstance3D # and its line, while they fish
var line: MeshInstance3D
var beast: Yodongi # 민재 comes riding
var on := 0.

func _init(m: Node3D, w: String) -> void:
	main = m
	who = w
	var props := (load("res://people/me.scn") as PackedScene).instantiate()
	main.isle.dress(props, true)
	fig = Figure.friend(w, props)
	main.add_child(fig.root)
	fig.root.visible = false
	for q in fig.parts:
		fig.parts[q].visible = false
	tag = main.hud.add_tag(main.NAMES[w])
	tag.visible = false
## In the saddle: what they send is where they sit; what carries them stands on the ground below.
func _ride(dt: float, yes: bool) -> void:
	if beast == null:
		beast = Yodongi.new()
		beast.under = func(x: float, z: float) -> float: return Place.walk_y(x, z)
		main.add_child(beast)
	on = move_toward(on, 1. if yes else 0., dt / .35)
	beast.fade(1. - on)
	beast.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y) if yes else beast.position
	beast.rotation.y = a if yes else beast.rotation.y
	if yes:
		beast.tilt = beast.tilt.lerp(Ride.slope(p, a), 1. - exp(-dt * 9.))
	beast.step(dt, v if yes else 0.)
	if yes:
		fig.pose = "ride"
		var s := beast.seat()
		fig.root.position = s.origin
		Ride.hold(fig, beast, on, on)
	else:
		fig.brace = {}
## A rod in the right hand, bent to where the float lies.
func _rod(on: bool) -> void:
	if on and rod == null:
		rod = _stick(.006, .017, Fishing.LONG, "#8a5a34")
		line = _stick(.0035, .0035, 1., "#f6f8f4")
	for n in [rod, line]:
		if n:
			n.visible = on
	if not on:
		return
	var fwd := Vector3(sin(a), 0, cos(a))
	var el: float = fig.cast.get("el", .6)
	var hand := fig.palm("R")
	var dir := (fwd * cos(el) + Vector3.UP * sin(el) + Vector3(-fwd.z, 0, fwd.x) * .12).normalized()
	_lay(rod, hand - dir * .24, hand + dir * (Fishing.LONG - .24))
	var out := Vector2(p.x, p.y) + Vector2(fwd.x, fwd.z) * 3.4
	line.visible = not is_.get("pose", "") in ["show", "stow", "miss", "land"]
	_lay(line, hand + dir * (Fishing.LONG - .25), Vector3(out.x, Place.water(out.x, out.y), out.y))
func _stick(r0: float, r1: float, long: float, c: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = r0
	m.bottom_radius = r1
	m.height = long
	m.radial_segments = 8
	n.mesh = m
	var t := StandardMaterial3D.new()
	t.albedo_color = Color(c)
	n.material_override = t
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(n)
	return n
static func _lay(n: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var d := to - from
	n.position = (from + to) * .5
	n.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length() / (n.mesh as CylinderMesh).height, 1))
func free_() -> void:
	for n in [rod, line, arms, beast]:
		if n:
			n.queue_free()
	main.hud.hush(who)
	fig.root.queue_free()
	tag.queue_free()

## Of what they wear, what this game has; clothes it does not know yet stay on their hanger.
static func known(m: Node3D, wear: Dictionary, who := "") -> Dictionary:
	var o := {}
	for k in m.WORN:
		var id = wear.get(k)
		if id is String and ((id == "" or Brolly.KINDS.has(id)) if k == "brolly" else Trinket.ok(k, id) if k in Trinket.NAMES else id in m.FRIENDS or id == "none" if k == "glasses" else id in m.FRIENDS or id == "" or Salon.known(k, id) if Salon.PRICE.has(k) else id in m.FRIENDS or Figure.rail().has(id)):
			if not k in ["dye", "tips"] or who == "" or Salon.allowed(who, id):
				o[k] = id
	if wear.has("sew"):
		o.sew = wear.sew if Stitch.ok(wear.sew) else ""
	return o
func see(m: Dictionary) -> void:
	if m.get("wear") is Dictionary:
		fig.dress(known(main, m.wear, who))
		fig.sooty(is_.get("soot", false))
	if m.get("as") is Dictionary:
		_do(m["as"])
	if m.get("at") is Dictionary and m.at.get("p") is Array and m.at.p.size() == 5:
		var q: Array = m.at.p
		var s := float(m.at.s)
		if steps and s < steps[-1][0] - 2000.: # they started their game again
			steps = []
			gap = INF
		gap = minf(gap, Time.get_ticks_msec() - s) if here else Time.get_ticks_msec() - s
		rough = maxf(rough * .985, Time.get_ticks_msec() - s - gap)
		steps.append([s, Vector3(q[0], q[1], q[2]), float(q[3]), float(q[4])])
		if off or hold > 0.:
			steps = [steps[-1]]
			return
		if steps.size() > 40:
			steps.pop_front()
		here = true

## What their hands do. Someone who pulls something up also says what it is.
static func way(o: Dictionary) -> String:
	var c := str(o.get("clip", ""))
	return "harvest_" + str(o.pot) if c == "pull" and Figure.clips().has("harvest_" + str(o.get("pot", ""))) else c
func _do(o: Dictionary) -> void:
	var was := is_
	is_ = o
	if (o.get("off") == true) != off:
		off = not off
		if off and not here: # already away when we first hear of them: there is no goodbye to show, and no place to show it at
			veil = 1.
		here = here and not off
		steps = []
		hold = 0. if off else .3
		if off:
			main.hud.hush(who)
	is_.act = str(o.get("act", "idle"))
	fig.pose = str(o.get("pose", "chair")) if is_.act == "sit" and Figure.SITS.has(o.get("pose", "chair")) else fig.pose
	fig.seat = float(o.get("seat", .48))
	fig.bed = float(o.get("bed", 0.)) if is_.act == "sit" else 0.
	fig.low = o.get("low", false)
	fig.sneak = o.get("sneak", false)
	if o.get("n", 0) != was.get("n", 0) or o.get("clip", "") != was.get("clip", "") or o.get("feel", "") != was.get("feel", ""):
		var c := way(o)
		if c != was.get("clip", "") or c != "":
			fig.clip = c if c == "" or Figure.clips().has(c) or c in ["pick", "give", "take", "sip", "lift", "set", "door", "shake", "hide", "tuck", "sleep"] else ""
		if o.has("feel") and Feel.ALL.has(o.feel):
			fig.show_feel(o.feel)
	if not o.has("feel") and not fig.chat_pose:
		fig.feel_on = false
	if is_.act == "eat" and str(o.get("food", "bun")) != fig.food and o.get("food", "bun") in ["bun", "loaf", "broth", "cakeslice"]:
		fig.serve(o.get("food", "bun"))
	var tool := str(o.get("tool", ""))
	fig.grip = tool == "camera" # it does not blink away between one movement and the next
	if tool != fig.tool_k and (tool == "" or ResourceLoader.exists("res://goods/%s.scn" % tool)):
		fig.take(tool)
	if o.get("cup", false) != (fig.cup != null):
		fig.hold_cup(o.get("cup", false))
	if o.get("soot", false) != was.get("soot", false):
		fig.sooty(o.get("soot", false))
	if o.get("hop", false) and not was.get("hop", false):
		hop = 0.
	if o.get("carry", "") != was.get("carry", ""):
		if arms:
			arms.queue_free()
		arms = null
		if Haul.KINDS.has(o.get("carry", "")):
			arms = Goods.make(o.carry)
			main.add_child(arms)
	fig.load_on = arms != null

func step(dt: float) -> void:
	if hold > 0.:
		hold -= dt
		if hold <= 0. and steps: # they step out where they are now, not from where they were
			p = Vector2(steps[-1][1].x, steps[-1][1].z)
			y = steps[-1][1].y
			a = steps[-1][2]
			here = true
	if here:
		_where(dt)
	_fade(dt)
	var r := fig.root
	var inside: bool = main.shop.inside()
	r.visible = (here or off) and veil < 1. and p.distance_to(main.P.p) < (30. if inside else 200.) and (p.x > Place.ROOMS_AT) == (main.P.p.x > Place.ROOMS_AT)
	if arms:
		arms.visible = r.visible
	if beast:
		beast.visible = r.visible and on > .01
	if not r.visible:
		_rod(false)
		return
	r.position = Vector3(p.x, y, p.y)
	r.rotation.y = a
	var act: String = "wave" if off else is_.act # a small goodbye
	var pt := fig.parts
	pt.scarf.visible = main.sky.snow > .35 and not inside
	pt.umbrella.visible = main.sky.rain > .3 and not inside and act in ["idle", "wave"] and not fig.cup and fig.tool_k == "" and not arms
	pt.rod.visible = false
	pt.bun.visible = act == "eat" and fig.food == "bun"
	if act == "fish":
		fig.cast = Fishing.STANCE.get({cast = "throw", bite = "watch", strike = "strike", fight = "fight", land = "haul", show = "offer", stow = "stow", free = "bow"}.get(is_.get("pose", ""), "hold"), Fishing.STANCE.hold)
	if act == "swim":
		fig.pit_to = 1.8 if is_.get("wet", 0) == 2 else .3 + .55 * clampf(v / 1.2, 0., 1.)
	if hop >= 0.:
		hop += dt
		if hop > .65:
			hop = -1.
	fig.hop = hop
	var flight := Place.stair(p.x, p.y) if hop < 0. and act == "idle" else {}
	fig.climb = flight.up.dot(Vector2(sin(a), cos(a))) if flight else 0.
	fig.rung = flight.u if flight else 0.
	talks = maxf(0., talks - dt)
	fig.say = 1 if talks > 0. else 0
	var to: Vector2 = main.P.p - p
	if act == "ride" or on > .01:
		_ride(dt, act == "ride")
	fig.update(dt, 0. if act == "ride" else v, act, 1. if pt.umbrella.visible else 0., angle_difference(a, atan2(to.x, to.y)) if to.length() < 3.4 and act == "idle" and v < .3 else 0., 0. if inside else main.sky.glow)
	_rod(act == "fish")
	if arms:
		arms.global_transform = main.haul.in_arms(fig, Haul.KINDS[is_.carry], 0.)
func _fade(dt: float) -> void:
	var was := veil
	veil = move_toward(veil, 1. if off or not here or main.story.apart else 0., dt / .8)
	if veil != was:
		for n: GeometryInstance3D in fig.root.find_children("*", "GeometryInstance3D", true, false):
			n.transparency = smoothstep(.35, 1., veil)
## Between the two steps that lie on either side of a moment ago.
func _where(dt: float) -> void:
	if steps.is_empty():
		return
	gap += dt * .3 # clocks drift; the quickest word of late is the measure
	late = move_toward(late, clampf(rough + 100., LATE[0], LATE[1]), dt * 60.) # so slowly that nobody sees them hurry
	var s := Time.get_ticks_msec() - gap - late
	while steps.size() > 1 and steps[1][0] <= s:
		steps.pop_front()
	var q: Array = steps[0]
	var at: Vector3 = q[1]
	var way: float = q[2]
	v = q[3]
	if steps.size() > 1 and s > q[0]:
		var n: Array = steps[1]
		if at.distance_to(n[1]) < FAR:
			var u := clampf((s - maxf(q[0], n[0] - 160.)) / (n[0] - maxf(q[0], n[0] - 160.)), 0., 1.) # they stood still until just before
			at = at.lerp(n[1], u)
			way = lerp_angle(way, n[2], u)
			v = lerpf(v, n[3], u)
	elif s > q[0] and v > .1: # the next word is late: a little further the same way
		at += Vector3(sin(way), 0, cos(way)) * v * minf(s - q[0], 180.) * .001
		if s - q[0] > 400.:
			v = 0.
	var flat := Vector2(at.x, at.z)
	if p.distance_to(flat) > FAR:
		p = flat
		y = at.y
		a = way
	# After a word that came too late they hurry a little; they do not dart.
	var on_ := (flat - p) * (1. - exp(-dt * 22.))
	p += on_.limit_length(dt * (maxf(v, 1.) * 1.35 + .4 + 3. * maxf(0., p.distance_to(flat) - 1.2)))
	y = lerpf(y, at.y, 1. - exp(-dt * 22.))
	a = lerp_angle(a, way, 1. - exp(-dt * 16.))
