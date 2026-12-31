class_name Yodongi extends Node3D
## 민재's iguana: its bones, how it walks, waits, looks and greets. Where it is and who sits on it is Ride's business.
## Nothing here is recorded: the feet are put down by the way it really goes, so they never skate.
const REACH := .46 # how far a foot travels while it is down
const FEET := ["pawL", "footR", "pawR", "footL"] # the order they come down in; pairs go together
const ARM := {pawL = ["armL", "foreL"], pawR = ["armR", "foreR"], footL = ["thighL", "shinL"], footR = ["thighR", "shinR"]}
const TAIL := ["tail1", "tail2", "tail3", "tail4", "tail5", "tail6", "tail7"]
const SEAT := Vector3(0, .645, .13) # the middle of the saddle, where somebody sits
const GRIP := Vector3(.105, .8, .392) # a hand on the handle
const REST := Vector3(.33, .475, .31) # a foot against the edge of the saddle
var sk := Skeleton3D.new()
var skin: MeshInstance3D
var bone := {}
var hat: Node3D
var hat_in := 0.
const HAT := Transform3D(Basis(Vector3(2.35, -.42, 0), Vector3(.42, 2.35, .3), Vector3(-.05, -.3, 2.35)), Vector3(.07, .285, .17)) # a little to one side, before the crest
var up := {}
var home := {} # where every joint is when it stands still
var turns := {} # how each joint is turned now, in the creature's own space
var at := {} # and where it is
var t := 0.
var beat := 0. # in whole strides
var v := 0.
var crouch := 0. # 1: down on its elbows, so that one can get on
var crouch_to := 0.
var run := 0.
var bend := 0. # into a turn
var was_a := 0.
var look := Vector2.ZERO # which way the head is turned: aside, up
var look_to := Vector2.ZERO
var chin := 0. # held up, to answer
var chin_to := 0.
var wink := 0.
var wink_to := 0.
var doze := 0. # both eyes
var doze_to := 0.
var shine := 0.
var flick := -1. # seconds into the one last beat of the tail
var fast := 0. # how long it has been running
var rested := 9.
var tilt := Vector2.ZERO # the ground under it: nose up, leaning
var blink := 2.
var under := Callable() # height of the ground at a place in the world
var firm := {} # which feet are on the ground
var steps := 0 # feet put down so far
signal stopped_ # the tail has had its last beat
signal foot(at: Vector3)

func _init() -> void:
	var m: ArrayMesh = load("res://beasts/yodongi.res")
	var info: Dictionary = m.get_meta("info")
	add_child(sk)
	var bind := Skin.new()
	for n in info.joints:
		var q: Array = info.joints[n].p
		var i := sk.add_bone(n)
		bone[n] = i
		up[n] = info.joints[n].up
		home[n] = Vector3(q[0], q[1], q[2])
		if up[n]:
			sk.set_bone_parent(i, bone[up[n]])
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, home[n] - (home[up[n]] if up[n] else Vector3.ZERO)))
		bind.add_named_bind(n, Transform3D(Basis.IDENTITY, home[n]).affine_inverse())
	skin = MeshInstance3D.new()
	skin.mesh = m
	skin.skin = bind
	sk.add_child(skin)
	skin.skeleton = NodePath("..")
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://shaders/beast.gdshader")
	mt.set_shader_parameter("tex", m.get_meta("tex"))
	skin.material_override = mt
	skin.custom_aabb = AABB(Vector3(-1.2, -.6, -2.2), Vector3(2.4, 2.4, 4.4))
	skin.set_instance_shader_parameter("mood", Vector3.ZERO)
	skin.set_instance_shader_parameter("gone", 0.)

func fade(k: float) -> void:
	skin.set_instance_shader_parameter("gone", k)
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k < .3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A joint, turned in the creature's own space; its place follows from what carries it.
func put(n: String, b: Basis, off := Vector3.ZERO) -> void:
	var p: String = up[n]
	var pb: Basis = turns[p] if p else Basis.IDENTITY
	var o: Vector3 = home[n] - (home[p] if p else Vector3.ZERO)
	turns[n] = b
	at[n] = (at[p] if p else Vector3.ZERO) + pb * (o + off)
	sk.set_bone_pose_position(bone[n], o + off)
	sk.set_bone_pose_rotation(bone[n], (pb.inverse() * b).get_rotation_quaternion())
static func _to(a: Vector3, b: Vector3) -> Basis:
	return Basis(Quaternion(a.normalized(), b.normalized()))

## Two bones and a foot: the knee goes where it went at rest, only further or less.
func _leg(f: String, to: Vector3, flat: Basis) -> void:
	var a: String = ARM[f][0]
	var b: String = ARM[f][1]
	var l1: float = home[a].distance_to(home[b])
	var l2: float = home[b].distance_to(home[f])
	var from: Vector3 = at[up[a]] + (turns[up[a]] as Basis) * (home[a] - home[up[a]])
	var d := to - from
	var give := d.normalized() * clampf(d.length() - (l1 + l2) * .97, 0., .17) # the shoulder goes along when the arm is not long enough
	from += give
	d = to - from
	var far := clampf(d.length(), absf(l1 - l2) + .02, (l1 + l2) * .995)
	d = d.normalized()
	var knee: Vector3 = home[b] - (home[a] + home[f]) * .5
	knee = ((turns[up[a]] as Basis) * knee)
	knee = (knee - d * knee.dot(d)).normalized()
	var x := (l1 * l1 - l2 * l2 + far * far) / (2. * far)
	var mid := from + d * x + knee * sqrt(maxf(0., l1 * l1 - x * x))
	put(a, _to(home[b] - home[a], mid - from), (turns[up[a]] as Basis).inverse() * give)
	put(b, _to(home[f] - home[b], from + d * far - mid))
	put(f, flat)

func seat() -> Transform3D:
	return sk.global_transform * Transform3D(turns.body, at.body + (turns.body as Basis) * (SEAT - home.body))
func on_body(q: Vector3) -> Vector3:
	return sk.global_transform * (at.body + (turns.body as Basis) * (q - home.body))
func cheek(side := 1.) -> Vector3:
	return sk.global_transform * (at.head + (turns.head as Basis) * (Vector3(.56 * side, .72, 1.12) - home.head))
func tip() -> Vector3:
	return sk.global_transform * (at.tail7 + (turns.tail7 as Basis) * (Vector3(0, .66, -1.36) - home.tail7))

## speed: how fast it really goes over the ground.
func step(dt: float, speed: float) -> void:
	t += dt
	v = lerpf(v, speed, 1. - exp(-dt * 14.))
	run = lerpf(run, smoothstep(5., 9.5, v), 1. - exp(-dt * 6.))
	var a := global_rotation.y if is_inside_tree() else rotation.y
	var turning := angle_difference(was_a, a) / maxf(dt, .001)
	was_a = a
	bend = lerpf(bend, clampf(turning, -3., 3.), 1. - exp(-dt * 7.))
	var go := clampf(maxf(v, absf(bend) * .35) / .9, 0., 1.) # turning on the spot is stepping too
	var pace := maxf(v, absf(bend) * .35)
	var stride := clampf(.55 + pace * .15, .55, 1.75)
	var down := clampf(REACH * (1. - .16 * run) / stride, .2, .64)
	beat += pace * dt / stride
	var s := sin(beat * TAU)
	# after a real run it stops, and the tail comes a beat late
	rested += dt
	if v > 4.5:
		fast += dt
	elif v > .2:
		fast = fast if speed < .5 else maxf(0., fast - dt)
	else:
		if fast >= 1. and rested > 4.:
			flick = -.2
			rested = 0.
		fast = 0.
	var last := 0.
	if flick > -1.:
		var was := flick
		flick += dt
		last = sin(smoothstep(0., .5, flick) * PI) if flick > 0. else 0.
		if was < .22 and flick >= .22:
			stopped_.emit()
		if flick > .6:
			flick = -1.
	crouch = lerpf(crouch, crouch_to, 1. - exp(-dt * 13.))
	look = look.lerp(look_to, 1. - exp(-dt * 5.))
	chin = lerpf(chin, chin_to, 1. - exp(-dt * 11.))
	wink = lerpf(wink, wink_to, 1. - exp(-dt * 18.))
	doze = lerpf(doze, doze_to, 1. - exp(-dt * 7.))
	shine = maxf(0., shine - dt * 2.4)
	var br := sin(t * 1.9)
	var still := 1. - go
	# ---- the trunk
	var low := -.055 * run - .15 * crouch + .008 * br * still + absf(cos(beat * TAU)) * .022 * go * (1. + run) - .02 * go
	var nose := tilt.x + .035 * run + .02 * cos(beat * TAU * 2.) * go * run - .03 * crouch
	var sway := s * (.085 - .035 * run) * go
	var body := Basis.from_euler(Vector3(-nose, sway + bend * .03, tilt.y - bend * .035 * minf(1., v / 5.) + s * .025 * go))
	put("body", body, Vector3(-s * .018 * go, low, 0))
	put("hips", body * Basis.from_euler(Vector3(0, -sway * 1.7 - bend * .05, -s * .03 * go)))
	# ---- the tail: one wave runs out along it; standing, only the tip moves
	var b: Basis = turns.hips
	for i in 7:
		var u := i / 6.
		var wave := sin(beat * TAU - 1.1 - i * .62) * (.07 + .07 * u) * go + sin(t * .9 - i * .5) * .05 * u * still
		var lift := .028 * run * (1. - u) - tilt.x * (.5 if i == 0 else 0.) + last * (.05 + .16 * u) + crouch * .02
		b = b * Basis.from_euler(Vector3(lift, wave - bend * (.03 + .03 * u), 0))
		put(TAIL[i], b)
	# ---- neck and head stay on what they look at, whatever the shoulders do
	var h := Vector2(clampf(look.x, -1.1, 1.1), clampf(look.y, -.5, .6))
	var idle := sin(t * .53) * smoothstep(.35, .9, absf(sin(t * .31))) * still * (1. - minf(1., absf(h.x) * 3.))
	var yaw := -sway * .8 + bend * .11 + h.x + idle * .22
	var pit := -nose * .5 + chin * .34 + h.y - .07 * run
	put("neck", body * Basis.from_euler(Vector3(-pit * .45, yaw * .45, 0)))
	put("head", (turns.neck as Basis) * Basis.from_euler(Vector3(-pit * .55, yaw * .55, idle * .1 + chin * .05)))
	put("fan", (turns.head as Basis) * Basis.from_euler(Vector3(clampf(v * .035, 0., .35) + .05 * cos(beat * TAU * 2. - .7) * go + .03 * br * still, 0, -bend * .03)))
	hat_in -= dt
	if hat_in < 0.:
		hat_in = 1.
		if (hat != null) != ("minjae" in Feast.who): # the one day in the year on which he wears something
			if hat:
				hat.queue_free()
				hat = null
			else:
				hat = Goods.make("feasthat")
				add_child(hat)
	if hat:
		hat.transform = sk.transform * Transform3D(turns.head as Basis, at.head) * HAT
	# ---- the feet
	for i in 4:
		var f: String = FEET[i]
		var front := i % 2 == 0
		var u := fposmod(beat + (0. if i < 2 else .5) + (0. if front else -.07 * (1. - run)), 1.)
		var off := Vector3.ZERO
		var toe := 0.
		firm[f] = u < down
		if u < down: # on the ground: it goes back exactly as fast as the body goes on
			off.z = (.5 - u / down) * stride * down
			toe = smoothstep(.75, 1., u / down) * .5
		else:
			var w := (u - down) / (1. - down)
			off.z = (smoothstep(0., 1., w) - .5) * stride * down
			off.y = sin(w * PI) * (.07 + .07 * run)
			toe = (1. - w) * .5 - .22 * sin(w * PI)
		if v < .4: # stepping round
			off.z *= .35
		off *= go
		toe *= go
		var p: Vector3 = home[f] + off + Vector3(0, .0, (.02 if front else -.05) * run)
		p.y += .02 * toe
		var ground := 0.
		if under.is_valid():
			var q := to_global(p)
			ground = clampf(under.call(q.x, q.z) - global_position.y, -.3, .3)
		p.y += ground
		_leg(f, p, Basis.from_euler(Vector3(toe * (1. if front else .9) - tilt.x * .8, (.1 if f.ends_with("L") else -.1) * run, 0)))
	var now := int(floor(beat * 2.))
	if now != steps:
		steps = now
		if v > .8:
			foot.emit(to_global(home[FEET[(now % 2 + 2) % 2 * 2]]))
	# ---- eyes
	blink -= dt
	if blink < -.17:
		blink = randf_range(1.8, 5.)
	var shut := sin(clampf(-blink / .17, 0., 1.) * PI) if blink < 0. else 0.
	skin.set_instance_shader_parameter("mood", Vector3(maxf(maxf(shut, wink), doze), maxf(shut, doze), shine))
