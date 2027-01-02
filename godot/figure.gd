class_name Figure extends RefCounted
## One skeleton and one set of motions for everyone; the person is what hangs on it.
const LEAN := Vector3(.14, 1., -.36) # which way an umbrella goes up from the hand: laid back, and a little out past the hair
const POSE := .95 # how far out the arm is that holds it
var slant := LEAN # both of them as the hair of today wants them (brolly.gd)
var fits := false
var root: Node3D
var sk: Skeleton3D
var bone := {}
var wears := {}
var trinkets: Array = [] # a hat and a bag, if any (trinket.gd)
var j := {}
var rest := {}
var parts := {}
var faces := {}
var face_mat := ShaderMaterial.new()
var cape_mat: ShaderMaterial
var glass_mat: StandardMaterial3D
var lamp: OmniLight3D
var leg: float
var seat: float
var size: float
var hold_right: bool
var hold_pose: Vector3
var hold_fore: float
var t := 0.
var phase := 0.
var v := 0.
var blink := randf_range(1., 4.5)
var smile := 0.
var look := 0.
var w := {sit = 0., dance = 0., fish = 0., wave = 0., eat = 0., hold = 0., lean = 0., push = 0., load = 0., cup = 0., sneak = 0.}
var sneak := false

func _init(isle: Island, who: String, o: Dictionary) -> void:
	leg = o.leg
	seat = o.seat
	size = o.size
	hold_right = o.right
	hold_pose = o.pose
	hold_fore = o.fore
	if isle == null:
		return
	root = (load("res://people/%s.scn" % who) as PackedScene).instantiate()
	isle.dress(root, true)
	for n in ["hips", "chest", "head", "legL", "legR", "shinL", "shinR", "armL", "armR", "foreL", "foreR", "handL", "handR"]:
		j[n] = root.find_child(n, true, false)
		rest[n] = j[n].position
	for n in ["scarf", "umbrella", "rod", "bun"]:
		var p := root.find_child("part_" + n, true, false)
		if p:
			parts[n] = p
	faces = root.get_meta("faces")
	face_mat.shader = preload("res://shaders/face.gdshader")
	face_mat.set_shader_parameter("tex", faces.open)
	(root.find_child("face", true, false) as MeshInstance3D).material_override = face_mat
	var cape := root.find_child("cape", true, false) as MeshInstance3D
	if cape:
		cape_mat = ShaderMaterial.new()
		cape_mat.shader = preload("res://shaders/cape.gdshader")
		cape_mat.set_shader_parameter("tex", root.get_meta("cape"))
		cape.material_override = cape_mat
		cape.custom_aabb = AABB(Vector3(-.8, -.8, -1.), Vector3(1.6, 1.6, 2.))
		glass_mat = StandardMaterial3D.new()
		glass_mat.albedo_color = Color("#ffe3a0")
		glass_mat.emission_enabled = true
		glass_mat.emission = Color("#ffb347")
		glass_mat.roughness = .3
		var g := root.find_child("glass", true, false) as MeshInstance3D
		g.material_override = glass_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp = OmniLight3D.new()
		lamp.light_color = Color("#ffb35c")
		lamp.omni_range = 9.
		lamp.omni_attenuation = 1.3
		lamp.shadow_enabled = true
		lamp.light_size = .08
		lamp.position = Vector3(0, -.28, 0)
		lamp.shadow_bias = .04
		root.find_child("lantern", true, false).add_child(lamp)

## A friend: head and hair are their own; clothes may come from anyone's shelf.
static var kit: Dictionary
static func _kit() -> void:
	if kit.is_empty():
		kit = JSON.parse_string(FileAccess.get_file_as_string("res://people/friends.json"))
		var real: Array = kit.people.keys()
		kit.stand = {} # friends whose new model is still to come borrow one that is ready
		for q in ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]:
			if not q in real:
				kit.stand[q] = real[kit.stand.size() % real.size()]
				kit.people[q] = kit.people[kit.stand[q]]
static func known(who: String) -> bool:
	_kit()
	return kit.people.has(who)
static func friend(who: String, props: Node3D) -> Figure:
	_kit()
	if not kit.has("legs"): # one pair of legs serves everyone, tinted to the wearer
		kit.legs = "body" if kit.people.has("body") else ""
		for q in kit.people:
			if kit.legs == "" and "legs" in kit.people[q].slots:
				kit.legs = q
	var f := Figure.new(null, who, {leg = kit.joints.hips[1], seat = .48, size = 1.05, right = false, pose = Vector3(-1.1, 0, POSE), fore = -.25}) # out by the shoulder: the stick of an umbrella goes up beside the head, not through it
	f.root = Node3D.new()
	f.sk = Skeleton3D.new()
	f.root.add_child(f.sk)
	var up := {hips = "", chest = "hips", head = "chest", legL = "hips", legR = "hips", shinL = "legL", shinR = "legR", armL = "chest", armR = "chest", foreL = "armL", foreR = "armR", handL = "foreL", handR = "foreR"}
	var next := {armL = "foreL", armR = "foreR", foreL = "handL", foreR = "handR"}
	var world := {}
	var skin := Skin.new()
	for n in kit.joints:
		var i := f.sk.add_bone(n)
		f.bone[n] = i
	for n in kit.joints:
		var q: Array = kit.joints[n]
		var at := Vector3(q[0], q[1], q[2])
		var turn := Basis.IDENTITY
		var from: String = next.get(n, "")
		if n.begins_with("hand"):
			turn = world[up[n]].basis
		elif from:
			var to: Array = kit.joints[from]
			turn = Basis(Quaternion(Vector3.DOWN, (Vector3(to[0], to[1], to[2]) - at).normalized()))
		world[n] = Transform3D(turn, at)
	for n in kit.joints:
		var i: int = f.bone[n]
		var local: Transform3D = world[n]
		if up[n]:
			f.sk.set_bone_parent(i, f.bone[up[n]])
			local = (world[up[n]] as Transform3D).affine_inverse() * local
			local.origin = (world[n] as Transform3D).origin - (world[up[n]] as Transform3D).origin
			if n.begins_with("fore") or n.begins_with("hand"):
				local.origin = Vector3(0, -local.origin.length(), 0)
		f.sk.set_bone_rest(i, local)
		f.sk.set_bone_pose_position(i, local.origin)
		skin.add_named_bind(n, (world[n] as Transform3D).affine_inverse())
	f.root.set_meta("skin", skin)
	for a in {scarf = "chest", umbrella = "handL", rod = "handR", bun = "handR"}.keys():
		var hold := BoneAttachment3D.new()
		f.sk.add_child(hold)
		hold.bone_name = {scarf = "chest", umbrella = "handL", rod = "handR", bun = "handR"}[a]
		var p := props.find_child("part_" + a, true, false) as Node3D
		p.get_parent().remove_child(p)
		p.owner = null
		if a == "umbrella":
			for c in p.get_children():
				c.free()
			p.add_child(Brolly.make(""))
		hold.add_child(p)
		f.parts[a] = p
	f.parts.scarf.position = Vector3(0, -.13, .01)
	f.dress({hair = who, head = who, glasses = who, top = who, bottom = who, shoes = who, coat = Faces.coat(who)})
	props.free() # only the four things in their hands and round their neck were wanted; the rest of the model would lie about for ever
	return f

## Trousers under someone else's top: the waist drawn in and pulled up so no gap or edge shows.
static var ins := {}
static func tucked(who: String, m: ArrayMesh) -> ArrayMesh:
	if ins.has(who):
		return ins[who]
	var o := ArrayMesh.new()
	var high := m.get_aabb().end.y
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var p := v[k]
			var t := smoothstep(.38, .45, p.y)
			var s := 1. - .12 * t
			if p.y > .42:
				p.y = .42 + (p.y - .42) * maxf(1., .14 / (high - .42))
			v[k] = Vector3(p.x * s, p.y, p.z * s)
		a[Mesh.ARRAY_VERTEX] = v
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ins[who] = o
	return o

## A top worn into a skirt: its hem drawn in and up out of the way. Long coats hang over instead.
static func into_skirt(who: String, m: ArrayMesh) -> ArrayMesh:
	if ins.has(who):
		return ins[who]
	var o := ArrayMesh.new()
	var low := m.get_aabb().position.y
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var p := v[k]
			var t := (1. - smoothstep(.5, .58, p.y)) * (1. - smoothstep(.22, .26, absf(p.x)))
			if low >= .42 and t > 0.:
				p.y = lerpf(p.y, .58 - (.58 - p.y) * minf(1., .09 / (.58 - low)) - .018, t)
				v[k] = Vector3(p.x * (1. - .14 * t), p.y, p.z * (1. - .14 * t))
		a[Mesh.ARRAY_VERTEX] = v
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ins[who] = o
	return o

## A top that was cut to its own high waist is too short over anybody else's: let down below the ribs until it meets them.
static func let_down(who: String, m: ArrayMesh) -> ArrayMesh:
	if ins.has(who):
		return ins[who]
	ins[who] = m
	var low := m.get_aabb().position.y
	if low < .53:
		return m
	var o := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var t := clampf((.68 - v[k].y) / (.68 - low), 0., 1.) * (1. - smoothstep(.2, .24, absf(v[k].x)))
			v[k].y -= (low - .485) * t * t
		a[Mesh.ARRAY_VERTEX] = v
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ins[who] = o
	return o

## What hangs in the shop: id -> slot, name, price, a line about it.
static var goods := {}
static func rail() -> Dictionary:
	if goods.is_empty() and FileAccess.file_exists("res://people/clothes.json"):
		goods = JSON.parse_string(FileAccess.get_file_as_string("res://people/clothes.json"))
	return goods

## What a villager carries: a thing in the left hand, and one that hangs plumb from the right.
var held: MeshInstance3D
var plumb: BoneAttachment3D
var weighing := false # the hanging thing comes out only for work, such as weighing seed
## Theirs is a light: it comes out with the dark. What it throws, the glass, its fire.
const LANTERNS := {gabung = ["#ffc46a", "#ffdf9a", "#ffb347"], thresh = ["#6ff0b4", "#b9ffdf", "#2fd896"]}
## What comes out of a pocket to greet somebody: how far it leans away, how far it rocks, how fast.
const GREET := {lux = [.45, .4, 22.], fortune = [.1, .06, 5.], jjajang = [.15, .05, 6.], hyungman = [0., .25, 14.], beatrice = [.12, .04, 4.], shanks = [.12, .1, 6.],
	frieren = [.1, .05, 3.], gwen = [.1, .12, 16.], muzan = [.05, .08, 4.], valkyrie = [.15, .2, 9.],
	lumi = [.35, .12, 8.], jeong = [.08, .05, 3.], bongmison = [0., .1, 7.], volibas = [.1, .45, 12.], himmel = [.2, .08, 4.], makima = [.05, .1, 4.],
	charong = [.12, .05, 3.], ttukkang = [.1, .12, 8.], mongeul = [0., .14, 5.], naru = [.08, .22, 7.], danchu = [.05, .1, 4.], dami = [.09, .18, 6.]}
const FAIR := ["lux", "fortune", "beatrice", "shanks", "frieren", "thresh", "gwen", "valkyrie", "lumi", "volibas", "himmel", "makima", "ttukkang", "mongeul", "danchu", "dami"] # light or bright hair keeps its own colour
var dusk := 0.
var cast := {} # how to stand while fishing: Fishing.STANCE
const RING := Vector3(-.405, .505, .09) # where the hanging thing is held, in its own drawing
var carried := ""
func _carry() -> void:
	var act := carried
	carried = ""
	if held:
		held.visible = not act in ["dance", "wave", "fish", "eat", "swim"] and not feel_on and tool == null and clip == ""
	if plumb:
		var light := plumb.get_node_or_null("Light") as OmniLight3D
		var greet: Array = GREET.get(wears.head, [])
		plumb.visible = w.wave > .35 if greet else (dusk > .25 if light else weighing) and act in ["idle", "sit"] and tool_k != "camera"
		var q := plumb.global_basis.get_rotation_quaternion().inverse() * root.global_basis.get_rotation_quaternion()
		if greet:
			q *= Quaternion(Vector3(0, 0, 1), greet[0] + greet[1] * sin(t * greet[2]))
		var m := plumb.get_child(0) as Node3D
		m.quaternion = q
		m.position = Vector3(0, -.05, 0) - q * RING
		if light:
			light.light_energy = 1.25 * dusk * (1. + .05 * sin(t * 11.) * sin(t * 6.1))
			light.position = m.position + q * (RING + Vector3(0, -.14, .02))

var cloth: ArrayMesh # the top as it is worn, and how it hangs: where 그웬 may sew (stitch.gd)
var cloth_hang: Array = []
## The shape is shared and lives on, its paint does not: whoever takes something off or goes away lets go of the paint first (53-talking-together.md).
static func _bare(n: Node) -> void:
	if n is MeshInstance3D:
		for i in n.get_surface_override_material_count():
			n.set_surface_override_material(i, null)
func leave() -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		_bare(n)
	root.queue_free()
## Puts on clothes: slot -> whose. Arms come with the top, legs with the bottom.
func dress(what: Dictionary) -> void:
	for slot in what:
		if slot != "who":
			if slot == "brolly" and parts.has("umbrella") and wears.get("brolly", "") != what[slot]:
				for c in parts.umbrella.get_children():
					c.queue_free()
				parts.umbrella.add_child(Brolly.make(what[slot]))
			wears[slot] = what[slot]
	fits = false
	for c in sk.get_children():
		if c is MeshInstance3D:
			_bare(c)
			c.queue_free()
	if plumb:
		plumb.queue_free()
	plumb = null
	held = null
	eyewear = null
	skull = null
	cloth = null
	for n in trinkets: # the bands went with the rest just now
		if is_instance_valid(n) and not n is MeshInstance3D:
			n.queue_free()
	trinkets = []
	loose = {hair = [], cloth = []}
	if hang.is_empty() and FileAccess.file_exists("res://people/sway.res"):
		hang = load("res://people/sway.res").get_meta("of")
	var coat: String = wears.get("coat", "")
	var whose := coat.get_slice("_", 0)
	if Feel.TEMPER.has(wears.head):
		Faces.on[wears.head] = coat
	var mine: Array = kit.people[wears.head].tones.get("head", [215, 165, 120])
	var trousers: Mesh
	# Somebody else's cut, or a colour of your own choosing: then your whole face is needed, forehead, brows and all.
	var done_up: bool = Salon.list().friends.has(wears.head) and (wears.hair != wears.head or wears.get("dye", "") != "" or wears.get("tips", "") != "")
	for part in [["hair", "hair"], ["tie", "hair"], ["head", "head"], ["brow", "head"], ["glasses", "glasses"], ["hat", "head"], ["held", "head"], ["hang", "head"], ["top", "top"], ["over", "top"], ["arms", "top"], ["bottom", "bottom"], ["legs", "bottom"], ["shoes", "shoes"]]:
		var from: String = wears.get(part[1], "")
		if done_up and part[1] == "head" and part[0] in ["head", "brow"]:
			from = "bare-" + from
		if coat and from == whose and part[0] in kit.people[coat].slots: # what the season puts in its place
			from = coat
		if from in ["", "none"] or not part[0] in kit.people[from].slots:
			continue
		if part[0] == "legs":
			from = kit.legs
		var m := MeshInstance3D.new()
		m.set_meta("part", part[0])
		m.mesh = load("res://people/%s-%s.res" % [kit.stand.get(from, from), part[0]])
		var tint := Vector3.ONE
		if part[0] in ["arms", "legs"]:
			var t: Array = kit.people[from].tones.get(part[0], mine)
			tint = Vector3(pow(mine[0] / t[0], 2.2), pow(mine[1] / t[1], 2.2), pow(mine[2] / t[2], 2.2))
		var tex: Array = m.mesh.get_meta("tex")
		if part[0] == "bottom" and wears.bottom != wears.top and not rail().get(from, {}).has("skirt"):
			m.mesh = tucked(from, m.mesh)
		if part[0] == "bottom":
			trousers = m.mesh
		if part[0] == "shoes" and trousers and not rail().get(wears.get("bottom", ""), {}).has("skirt"):
			m.mesh = Ankle.under(m.mesh, trousers)
		if part[0] == "top" and wears.bottom != wears.top:
			m.mesh = let_down(from + ":low", m.mesh)
		if part[0] == "top" and rail().get(wears.get("bottom", ""), {}).has("skirt"):
			m.mesh = into_skirt(from + ":in", m.mesh)
		for i in tex.size():
			var mt := ShaderMaterial.new()
			mt.shader = preload("res://shaders/doll.gdshader")
			mt.set_shader_parameter("tex", tex[i])
			mt.set_shader_parameter("tint", tint)
			if part[0] == "hair" and done_up:
				Salon.paint(mt, from, wears.head, wears.get("dye", ""), wears.get("tips", ""))
			elif part[0] == "brow":
				mt.set_shader_parameter("tint", Salon.brow(wears.head, wears.get("dye", "")))
			elif part[0] == "hair" and not from in FAIR: # the evening sun is warm: keep black hair black, not brown
				mt.set_shader_parameter("tint", Vector3(.84, .93, 1.16))
			mt.set_shader_parameter("rough", .5 if part[0] in ["hair", "glasses", "tie"] else .66)
			mt.set_shader_parameter("soft", .0 if part[0] in ["hair", "tie", "brow", "glasses", "hat", "held", "hang", "top", "over", "bottom", "shoes"] else .16)
			mt.set_shader_parameter("slim", .004 if part[0] in ["arms", "legs"] else 0.)
			mt.set_shader_parameter("lift", .3 if part[0] in ["head", "arms", "legs"] else .06)
			var free: Array = hang.get("%s-%s" % [kit.stand.get(from, from), part[0]], [])
			if free:
				mt.set_shader_parameter("hang", free[i])
				mt.set_shader_parameter("hangs", 1.)
			if part[0] == "head" and tex[i].get_width() == 1536: # the face
				mt.set_shader_parameter("face", 1.)
				skull = m
			m.set_surface_override_material(i, mt)
		if hang.has("%s-%s" % [kit.stand.get(from, from), part[0]]):
			loose["hair" if part[0] in ["hair", "tie"] else "cloth"].append(m)
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if part[0] == "glasses":
			eyewear = m
		if part[0] == "hang":
			var at := BoneAttachment3D.new()
			sk.add_child(at)
			at.bone_name = "handR"
			at.add_child(m)
			if LANTERNS.has(from):
				var l := OmniLight3D.new()
				l.name = "Light"
				l.light_color = Color(LANTERNS[from][0])
				l.omni_range = 6.5
				l.shadow_enabled = false
				at.add_child(l)
				var glow := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = .043
				c.bottom_radius = .043
				c.height = .09
				c.radial_segments = 20
				glow.mesh = c
				glow.position = RING + Vector3(0, -.14, 0)
				var g := StandardMaterial3D.new()
				g.albedo_color = Color(LANTERNS[from][1])
				g.emission_enabled = true
				g.emission = Color(LANTERNS[from][2])
				g.emission_energy_multiplier = 2.4
				glow.material_override = g
				m.add_child(glow)
			plumb = at
			continue
		if part[0] == "held":
			held = m
		m.skin = root.get_meta("skin")
		sk.add_child(m)
		m.skeleton = NodePath("..")
		if part[0] == "top":
			cloth = m.mesh
			cloth_hang = hang.get("%s-%s" % [kit.stand.get(from, from), part[0]], [])
			if wears.get("sew", ""):
				var s := Stitch.sew(cloth, wears.sew, cloth_hang)
				if s:
					s.skin = m.skin
					sk.add_child(s)
					s.skeleton = NodePath("..")
					if cloth_hang:
						loose.cloth.append(s)
	Trinket.put_on(self)

func _rot(n: String, x: float, y := 0., z := 0.) -> void:
	if sk:
		if n == "armL" or n == "armR":
			z += .26 if n == "armL" else -.26 # clear of the clothes
		sk.set_bone_pose_rotation(bone[n], Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ).get_rotation_quaternion())
		return
	(j[n] as Node3D).basis = Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ)
func _upright(n: Node3D, h: Vector3) -> void:
	var q := (n.get_parent() as Node3D).global_basis.get_rotation_quaternion().inverse()
	n.quaternion = q
	n.position = q * h

## Ways to sit. Heights are the hips above the ground; `out` opens the knees, `roll` lays the shins flat.
const SITS := {
	chair = {h = 0., leg = -1.5, knee = 1.42, out = .06, roll = 0., aL = Vector3(-.55, 0, .12), f = -.5, lean = 0., nod = 0., lay = 0.},
	cross = {h = .13, leg = -1.42, knee = 2.05, out = .86, roll = 1.25, aL = Vector3(-.5, 0, .2), f = -.35, lean = .04, nod = 0., lay = 0.},
	hug = {h = .12, leg = -2.3, knee = 2.36, out = .03, roll = 0., aL = Vector3(-1.05, 0, -.12), f = -.55, lean = .2, nod = -.12, lay = 0.},
	out = {h = .12, leg = -1.5, knee = .08, out = .2, roll = 0., aL = Vector3(.62, 0, .16), f = -.05, lean = -.2, nod = .12, lay = 0.},
	snug = {h = .1, leg = -.15, knee = .03, out = .05, roll = 0., aL = Vector3(-.05, 0, .16), f = -.12, lean = .03, nod = .1, lay = 1.}, # under a quilt, flat on the back, arms down at the sides
	bedup = {h = .13, leg = -1.5, knee = .06, out = .1, roll = 0., aL = Vector3(-.5, 0, .1), f = -.5, lean = .06, nod = .02, lay = 0.}, # sitting up in it, legs still inside
	ride = {h = .075, leg = -.95, knee = 1.15, out = .85, roll = 0., aL = Vector3(-.95, 0, .02), f = -.5, lean = .1, nod = -.03, lay = 0.}, # on 요동이: hands and feet are put where they belong by _brace
	lie = {h = .17, leg = -.32, knee = .06, out = .07, roll = 0., aL = Vector3(-.74, -.64, -.42), f = -.49, lean = .16, nod = .1, lay = 1.}, # on the back, one arm for a pillow, one knee up
}
## How each friend likes to sit on the ground.
const FLOOR := {seungjun = "hug", dowon = "out", gangjae = "out", minseo = "hug", minjae = "cross", jaemin = "out", hohyeon = "cross", yuchan = "cross", chaerin = "hug"}
## How far the thigh bones run above what you sit on, and how far to the front of it, so that legs lie on a seat and knees bend past its edge.
const PLUMP := .095
const PERCH := .115
const FIDGET: Array[float] = [2.6, 2.2, 3.2, 2.4]
var pose := "chair"
var sit_u := 0.
var p := {} # the way of sitting they are in, or on the way to
var covered := 0.
## Soot in the face after a cork, and off again.
func sooty(yes: bool) -> void:
	if skull:
		for i in skull.mesh.get_surface_count():
			var mt := skull.get_surface_override_material(i) as ShaderMaterial
			if mt:
				mt.set_shader_parameter("soot", 1. if yes else 0.)
var eyewear: MeshInstance3D
var was_a := 0.
var was_v := 0.
var bank := 0.
var tip := 0.
var tip_v := 0.
var idle := 0.
var wait := randf_range(4., 12.)
var fid := 0
var fid_t := 9.
var turn_head := 0.

## Who crosses their arms when they lean; the others put their hands behind them.
const CROSSED := ["gangjae", "hohyeon", "minjae", "dowon"]
var bed := 0. # how high the thing is that they lie or sit upon with their legs up
var low := false # what they push is no higher than the knee
var stuck := false # pushing, and it does not move yet
var load_on := false
var lie_t := 0.
var lean_t := 0.
var cup: Node3D
var steam: Array = []
## A cup of tea in the right hand, or none.
## What they are eating: "bun" the fish-shaped one from the cart, held by the tail in one hand; "loaf" in both; "broth", a bowl that is blown on and tipped.
var food := "bun"
var dish: Node3D
func serve(k: String) -> void:
	if dish:
		dish.queue_free()
	dish = null
	food = k
	if k != "bun":
		dish = Goods.make(k)
		root.add_child(dish)
func _dish(act: String) -> void:
	if dish == null:
		return
	if act != "eat" and w.eat < .05:
		serve("bun")
		return
	var r: Vector3 = sk.get_bone_global_pose(bone.handR) * Vector3(.02, -.05, .03)
	var l: Vector3 = sk.get_bone_global_pose(bone.handL) * Vector3(-.02, -.05, .03)
	dish.visible = w.eat > .3
	dish.scale = Vector3.ONE * smoothstep(.3, .6, w.eat) * (1. if food == "broth" else 1.3)
	dish.transform = Transform3D((sk.transform.basis * Basis(Vector3.RIGHT, -.7 * _sip() if food == "broth" else .25)).scaled(dish.scale), sk.transform * ((l + r) * .5 + (Vector3(0, -.05, .01) if food == "broth" else Vector3(0, .02, .075))))
func _sip() -> float: # out of every three seconds a breath over the bowl, and then a sip
	return _in(fposmod(t, 3.), 1.1, 1.4, 2.1, 2.5)
func hold_cup(yes: bool, what := "cup") -> void:
	if cup:
		cup.queue_free()
	cup = null
	for b in steam:
		b.queue_free()
	steam = []
	if clip == "sip":
		clip = ""
	if yes:
		cup = Goods.make(what)
		for c in cup.get_children():
			c.scale = Vector3.ONE * (1.22 if what == "cup" else 1.)
		root.add_child(cup)
		for i in 3:
			var b := Feel.ball(.02 + i * .005, "#fffffe", true)
			(b.material_override as StandardMaterial3D).albedo_color.a = .26
			root.add_child(b)
			steam.append(b)
func _cup(act: String) -> void:
	var on := cup != null and act in ["idle", "sit", "lean"] and not load_on and clip in ["", "sip"] and not feel_on
	if cup:
		cup.visible = w.cup > .35
		var both := _in(clip_t, .05, .3, 1.95, 2.35) if clip == "sip" else 0.
		var r: Vector3 = sk.get_bone_global_pose(bone.handR) * Vector3(.02, -.05, .03)
		var l: Vector3 = sk.get_bone_global_pose(bone.handL) * Vector3(-.02, -.05, .03)
		var tip0 := _in(clip_t, 1.12, 1.3, 1.62, 1.8) if clip == "sip" else 0.
		var at: Vector3 = r.lerp((l + r) * .5, both) + Vector3(0, .015, .02)
		cup.transform = sk.transform * Transform3D(Basis(Vector3.RIGHT, -.75 * tip0), at)
		for i in steam.size():
			var o := fposmod(t * .5 + i / 3., 1.)
			var n: Node3D = steam[i]
			n.visible = cup.visible and tip0 < .1
			n.scale = Vector3.ONE * maxf(.01, sin(o * PI))
			n.position = sk.transform * at + Vector3(sin(t * 1.4 + i * 2.) * .012 * (1. + o), .06 + .15 * o, 0)
	w.cup = lerpf(w.cup, 1. if on else 0., .16)

## Movements written down in people/clips.json: where the hands are and when. `tool` is what they hold meanwhile.
static var CLIPS: Dictionary
## Everything painted on this body: what rain and snow show on (damp.gd).
func skins() -> Array:
	return sk.get_children().filter(func(m): return m is MeshInstance3D and not m.is_queued_for_deletion())
static func clips() -> Dictionary:
	if CLIPS.is_empty():
		CLIPS = JSON.parse_string(FileAccess.get_file_as_string("res://people/clips.json"))
	return CLIPS
var tool: Node3D
const KEPT := ["hammer", "camera", "seam", "seamknot", "hush", "hushcloth", "cup"]
var grip := false # more than one stroke is coming: it is not put away between them
var tool_k := ""
var tool_for := "" # with this in hand instead of what is written down for the movement: the second tin is not the first
var tool_q := Vector3.ZERO
var tool_at := "R"
var tool2: Array = [] # the sticks of the drum
var prop: Node3D # something between the two palms
var prop_from := Vector3.ZERO
var prop_t := INF # how long since it was lifted from there
var clip_face := ["", ""]
var posed: Array = [] # eyes and mouth for a picture (shoot.gd): nothing else has a say in them
var hits := [0., 0.] # a note just struck, left and right; they die away
var hop_w := 1.
func take(k: String) -> void: # into the hands, or away with it
	if k == tool_k:
		return
	tool_k = k
	if tool:
		tool.queue_free()
	for n in tool2:
		n.queue_free()
	tool = null
	tool2 = []
	if k:
		tool = Goods.make(k)
		root.add_child(tool)
		if k == "janggu":
			for i in 2:
				tool2.append(Goods.make("stick"))
				root.add_child(tool2[i])
func give_prop(n: Node3D) -> void:
	if prop:
		prop.queue_free()
	prop = n
	prop_t = INF
	if n:
		root.add_child(n)
## It comes into the hand from where it grew, and not out of the air.
func lift_from(at: Vector3) -> void:
	prop_from = root.to_local(at)
	prop_t = 0.
func _tools() -> void:
	var lp: Vector3 = sk.transform * (sk.get_bone_global_pose(bone.handL) * Vector3(0, -.05, .02))
	var rp: Vector3 = sk.transform * (sk.get_bone_global_pose(bone.handR) * Vector3(0, -.05, .02))
	if tool:
		var at: Vector3 = {L = lp, R = rp, B = (lp + rp) * .5, M = sk.transform * (sk.get_bone_global_pose(bone.head) * Vector3(0, .085, .285))}[tool_at]
		tool.position = at
		tool.basis = Basis.from_euler(tool_q)
		for i in tool2.size():
			var o := 1. if i == 0 else -1.
			tool2[i].position = lp if i == 0 else rp
			tool2[i].basis = Basis.from_euler(Vector3(.5, 0, o * (.9 - 1.3 * hits[i])))
	if prop:
		var hand: String = clips().get(clip, {}).get("hold", "B") # a thing that is picked lies in the hand that caught it
		prop.position = lp + Vector3(-.05, .0, .03) if clip == "dine" else {L = lp, R = rp, B = (lp + rp) * .5}[hand] + Vector3(0, -.02, .03)
		if prop_t < INF:
			var q: Array = clips().get(clip, {}).get("hq", [0, 0, 0])
			prop.basis = Basis.from_euler(Vector3(q[0], q[1], q[2])).scaled(prop.scale)
		if prop_t < .12:
			prop.position = prop_from.lerp(prop.position, smoothstep(0., .12, prop_t))
## One moment of a written movement.
func _written(c: Dictionary, x: float) -> Dictionary:
	var ks: Array = c.keys
	var i := 0
	while i < ks.size() - 2 and x > ks[i + 1].at:
		i += 1
	var a: Dictionary = ks[i]
	var b: Dictionary = ks[mini(i + 1, ks.size() - 1)]
	var u := smoothstep(0., 1., clampf((x - a.at) / maxf(b.at - a.at, .001), 0., 1.))
	var o := {eye = str((b if u > .5 else a).get("eye", "")), lip = str((b if u > .5 else a).get("lip", ""))}
	for k in ["l", "r"]:
		if a.has(k) or b.has(k):
			var p0: Array = a.get(k, b.get(k))
			var p1: Array = b.get(k, a.get(k))
			o[k] = Vector4(p0[0], p0[1], p0[2], p0[3]).lerp(Vector4(p1[0], p1[1], p1[2], p1[3]), u)
	for k in ["L", "K"]:
		var p0: Array = a.get(k, [0, 0])
		var p1: Array = b.get(k, [0, 0])
		o[k] = Vector2(p0[0], p0[1]).lerp(Vector2(p1[0], p1[1]), u)
	for k in ["hy", "lean", "hx", "hz", "tw", "bz", "turn"]:
		o[k] = lerpf(a.get(k, 0.), b.get(k, 0.), u)
	if a.has("q") or b.has("q"):
		var p0: Array = a.get("q", b.get("q"))
		var p1: Array = b.get("q", a.get("q"))
		o.q = Vector3(p0[0], p0[1], p0[2]).lerp(Vector3(p1[0], p1[1], p1[2]), u)
	return o

## In the water: how far the body is tipped over, about the neck, and where in the stroke it is.
var pit := 0.
var pit_to := 0.
var stroke := 0.
## Somebody has a word with them in the middle of it (design paper 57). The movement stands still where it is: the eyes come up first, then the hands settle on the very place (`halt` of the movement), and afterwards it goes on from there.
## Whatever else they are given to do ends that by itself, and nothing stays in their hands.
var still := false
var still_to := 1. # how much of it the hands keep
var still_w := 0. # the head
var still_h := 1. # the hands
func halt(to := -1.) -> void:
	if clips().has(clip):
		still = true
		still_to = to if to >= 0. else float(CLIPS[clip].get("halt", 1. if tool_k else 0.))
func go_on() -> void:
	still = false
var clip := "": # a thing done once from beginning to end: pick, give, take
	set(v):
		if still and v != clip:
			still = false
			still_h = 1.
			if v == "" or not clips().get(v, {}).get("tool", ""):
				take("")
		clip = v
		clip_t = 0.
		clip_old = 0.
		join = last_ if runs(v) else {}
var clip_t := 0.
var clip_old := 0. # how long since it began or was taken up again in the middle
var last_ := {} # where the hands were a moment ago, if the next movement is to go on from there
var join := {}
## Movements with the camera, for a picture, and what the residents are at by themselves follow one another without the hands going down in between.
static func runs(c: String) -> bool:
	return c.begins_with("cam_") or c.begins_with("snap_") or c.begins_with("own_") or c.begins_with("act_")
## Through to its end, though with `grip` it waits there for what comes next.
func done() -> bool:
	return clip == "" or clips().has(clip) and not CLIPS[clip].loop and clip_t >= CLIPS[clip].t
var mood := "" # how a present is received: love, like, hate
var spin := 0.
var step_in := 0. # the body alone, a step nearer to what the hands are at (stove.gd)
var say := 0 # 1 plainly, 2 excitedly, 3 as a secret
var say_t := 0.
var says := [0., 0., 0.]
var nod := 0.
var tilt := 0.
## Up between a and b, down between c and d.
static func _in(x: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, x) * (1. - smoothstep(c, d, x))
func sk_turn() -> void:
	if sk:
		sk.rotation.y = spin
## Hands and feet that hold on to something: where each belongs in the world, and how firmly it is there.
var brace := {} # handL, handR, footL, footR: [place, 0..1]
var brace_way := Basis.IDENTITY # which way what they hold on to is facing
func _brace() -> void:
	var inv := sk.global_transform.affine_inverse()
	for k in brace:
		var firm: float = brace[k][1]
		if firm < .002:
			continue
		var s: String = k.right(1)
		var side := 1. if s == "L" else -1.
		var hand: bool = k.begins_with("hand")
		var a: int = bone[("arm" if hand else "leg") + s]
		var b: int = bone[("fore" if hand else "shin") + s]
		var l1 := sk.get_bone_pose_position(b).length()
		var l2: float = sk.get_bone_pose_position(bone["hand" + s]).length() + .03 if hand else .2
		var carrier := sk.get_bone_global_pose(sk.get_bone_parent(a))
		var from := carrier * sk.get_bone_pose_position(a)
		var d: Vector3 = inv * (brace[k][0] as Vector3) - from
		var far := clampf(d.length(), absf(l1 - l2) + .01, (l1 + l2) * .998)
		d = d.normalized()
		var out := inv.basis * brace_way * (Vector3(side * .8, -.75, -.25) if hand else Vector3(side * .75, .35, .8)) # elbows down and out, knees up and out
		out = (out - d * out.dot(d)).normalized()
		var x := (l1 * l1 - l2 * l2 + far * far) / (2. * far)
		var mid := d * x + out * sqrt(maxf(0., l1 * l1 - x * x))
		var d1 := mid.normalized()
		var d2 := (d * far - mid).normalized()
		var hinge := (d2.cross(d1) if hand else d1.cross(d2)).normalized()
		var b1 := Basis(hinge, -d1, hinge.cross(-d1))
		var b2 := Basis(hinge, -d2, hinge.cross(-d2))
		sk.set_bone_pose_rotation(a, sk.get_bone_pose_rotation(a).slerp((carrier.basis.orthonormalized().inverse() * b1).get_rotation_quaternion(), firm))
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp((b1.inverse() * b2).get_rotation_quaternion(), firm))
## Where a hand is, or the middle between the two.
func palm(side := "") -> Vector3:
	if side:
		return sk.global_transform * (sk.get_bone_global_pose(bone["hand" + side]) * Vector3(0, -.05, .02))
	return (palm("L") + palm("R")) * .5 + root.global_basis.z.normalized() * .05

## A feeling, shown once from beginning to end. Walking off lets go of it.
var feel := ""
var feel_t := 0.
var zest := 1. # how high and wide they feel things
var pace := 1.
var feel_w := 0.
var feel_on := false
var chat_pose := false # nearby chat only, never re-sent in a public pose packet
var chat_wave := 0.
var signs: Array = []
var skull: MeshInstance3D
var lids := Vector4.ZERO
var lips := Vector4.ZERO
func show_feel(k: String) -> void:
	chat_pose = false
	chat_wave = 0.
	for n in signs:
		n.queue_free()
	signs = Feel.signs(k)
	for n in signs:
		n.visible = false
		root.add_child(n)
	feel = k
	feel_t = 0.
	feel_on = k != ""
	idle = 0.
	fid_t = 9.
func _feel_signs() -> void:
	if signs.is_empty():
		return
	var cam: Camera3D = root.get_viewport().get_camera_3d() if root.is_inside_tree() else null
	var turn := Basis(Vector3.UP, (cam.global_rotation.y if cam else 0.) - root.global_rotation.y) if root.is_inside_tree() else Basis.IDENTITY
	var head: Transform3D = Transform3D(Basis(Vector3.UP, sk.rotation.y), Vector3.ZERO) * sk.get_bone_global_pose(bone.head)
	var on := func(v: Vector3) -> Vector3: return head * (v - Vector3(0, .84, -.01))
	var hands: Vector3 = (sk.get_bone_global_pose(bone.handL) * Vector3(0, -.05, .02) + sk.get_bone_global_pose(bone.handR) * Vector3(0, -.05, .02)) * .5
	Feel.place(feel, signs, feel_t if feel_on else 99., on, hands, turn)
## Eyes and mouth. The painted face stays as it is until something is felt.
func _face(dt: float, act: String) -> void:
	if skull == null:
		return
	var e := Vector4(0, 0, -1, 0) # left shut, right shut, which way it bends, blush
	var m := Vector4.ZERO
	var u := feel_t
	var glad := smile > 0. or act in ["wave", "dance"] and fmod(t, 5.) < 3. or act == "eat" or clip == "take" and mood in ["love", "like"] and clip_t > .5
	if glad:
		e = Vector4(1, 1, 1, 0)
	elif clip == "take" and mood == "hate" and clip_t > .9:
		e = Vector4(.45, .45, -1, 0)
	elif fid_t < FIDGET[fid] and fid == 1 and fid_t > .3 and fid_t < 1.6:
		e = Vector4(1, 1, -1, 0)
	if clip == "sip":
		if clip_t > .3 and clip_t < .88:
			e = Vector4(.35, .35, -1, 0)
			m = Vector4(.009, -.007, .014, .004)
		elif clip_t > 1.05 and clip_t < 1.75:
			e = Vector4(1, 1, -1, 0)
		elif clip_t >= 1.75:
			e = Vector4(1, 1, 1, .15)
	elif act == "push":
		e = Vector4(1, 1, -1, .2) if stuck else Vector4(.3, .3, -1, .2)
		m = Vector4(.02, -.004, 0, 0)
	elif clip == "lift" and clip_t > .4 and clip_t < .85:
		e = Vector4(1, 1, -1, 0)
	elif lie_t > 14.: # and slowly the eyes fall shut
		e = Vector4(1, 1, -1, 0) if lie_t > 18. else Vector4(.55, .55, -1, 0)
	var set_: Array = posed if posed else clip_face
	if posed:
		e = Vector4(0, 0, -1, 0)
		m = Vector4.ZERO
		blink = 9.
	match set_[0]:
		"shut": e = Vector4(1, 1, -1, 0)
		"doze": e = Vector4(1, 1, -1, .38)
		"half": e = Vector4(.42, .42, -1, 0)
		"glad": e = Vector4(1, 1, 1, .12)
		"wink": e = Vector4(1, 0, -1, 0)
	match set_[1]:
		"o": m = Vector4(.011, -.008, .016, .005)
		"open": m = Vector4(.036, .011, .032, .002)
		"doze": m = Vector4(.015, .006, 0, 0) # hardly a smile
		"smile": m = Vector4(.03, .011, .004, 0)
		"yawn": m = Vector4(.017, -.017, .034, .0135)
		"tight": m = Vector4(.022, .001, 0, 0)
	if feel and feel_on:
		match feel:
			"joy":
				e = Vector4(1, 1, 1, .5)
				m = Vector4(.034, .012, .026, 0)
			"laugh":
				e = Vector4(1, 1, 1, .4)
				m = Vector4(.04, .01, .03 + .012 * absf(sin(u * 15.)), .004) if u < 1.7 else Vector4(.032, .012, .012, 0)
			"gasp":
				m = Vector4(.02, -.0185, .037, .0155) if u < 1.2 else Vector4(.011, -.007, .014, .006)
			"shy":
				e = Vector4(.4, .4, -1, 1.) if u < .7 or u > 2.1 else Vector4(1, 1, -1, 1.)
				m = Vector4(.02, .006, 0, 0)
			"angry":
				var peek := u > 1.55 and u < 2.15
				e = Vector4(1, 0. if peek else 1., -1, .45)
				m = Vector4(.02, -.009, 0, .003)
			"sad":
				e = Vector4(.5, .5, -1, .25) if u < .9 or u > 2.5 else Vector4(1, 1, -1, .3)
				m = Vector4(.023, -.009, 0, .002)
			"sleepy":
				var o := fposmod(u - .25, 1.)
				e = Vector4(.55, .55, -1, 0) if u < .6 or u > 3.95 else Vector4(1, 1, -1, 0) if u < 3.3 else Vector4(0, 0, -1, 0)
				m = Vector4(.009 + .004 * o, -.006, .012, .004) if u < 3.3 else Vector4(.013, -.01, .02, .008) if u < 3.8 else Vector4.ZERO
			"think":
				e = Vector4(.3, .3, -1, 0) if u < 2.3 else Vector4(1, 1, 1, 0)
				m = Vector4(.014, -.003, 0, 0) if u < 2.3 else Vector4(.034, .012, .022, 0)
			"hooray":
				e = Vector4(1, 1, 1, .4)
				m = Vector4(.042, .012, .042, .003)
			"clap":
				e = Vector4(1, 1, 1, .2)
				m = Vector4(.034, .012, .02, 0)
	var k := 1. - exp(-dt * 20.)
	var bend := e.z if maxf(lids.x, lids.y) < .35 or maxf(e.x, e.y) > .9 else lids.z
	lids = Vector4(lerpf(lids.x, e.x, k), lerpf(lids.y, e.y, k), lerpf(lids.z, bend, k), lerpf(lids.w, e.w, 1. - exp(-dt * 6.)))
	# the mouth changes shape where it is; it neither appears nor vanishes half way
	if m == Vector4.ZERO:
		lips = Vector4(lips.x, lerpf(lips.y, .006, k), lerpf(lips.z, 0., k), lerpf(lips.w, 0., k))
		if lips.z < .002:
			lips = Vector4.ZERO
	else:
		lips = m if lips == Vector4.ZERO else lips.lerp(m, k)
	var wink := sin(clampf(-blink / .16, 0., 1.) * PI) if blink < 0. else 0.
	skull.set_instance_shader_parameter("lids", Vector4(maxf(lids.x, wink), maxf(lids.y, wink), lids.z, lids.w))
	skull.set_instance_shader_parameter("lips", lips)

var aim := 0. # how far you still have to turn
var seek := 0.
var climb := 0. # 1 straight up a flight of steps, -1 straight down
var rung := 0.
var was_rung := 0.
var on_steps := 0.
var hop := -1. # seconds into a hop
var fast := 0.
var back := -1.
var back_way := 1.

## Hair and hems come after the body: a weight on a spring behind the head, another below the hips.
static var hang: Dictionary # "minseo-hair" -> one picture for each surface: how freely each point swings
var loose := {hair = [], cloth = []}
var bob := {hair = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false], cloth = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false]}
func _follow(dt: float) -> void:
	if sk == null or not root.is_inside_tree() or dt <= 0.:
		return
	for kind in loose:
		if loose[kind].is_empty():
			continue
		var b: Array = bob[kind]
		var hair: bool = kind == "hair"
		var at: Vector3 = sk.global_transform * (sk.get_bone_global_pose(bone.head if hair else bone.hips) * (Vector3(0, -.2, -.3) if hair else Vector3(0, -.26, .06)))
		if not b[3] or at.distance_to(b[2]) > 1.2:
			b[0] = at
			b[1] = Vector3.ZERO
			b[2] = at
			b[3] = true
		var go: Vector3 = (at - b[2]) / dt
		var n := maxi(1, ceili(dt / .012))
		var h := dt / n
		for i in n: # one swing past and back: k 150, damping a little under half
			var on: Vector3 = b[2].lerp(at, float(i + 1) / n)
			b[1] += ((on - b[0]) * (150. if hair else 210.) + (go - b[1]) * (10.5 if hair else 14.)) * h
			b[0] += b[1] * h
		b[2] = at
		var off: Vector3 = root.global_basis.orthonormalized().inverse() * (b[0] - at)
		off += Vector3(sin(t * 1.3) * .006, 0, sin(t * 1.7 + 1.) * .006 - .011 * v) # air
		if off.z > 0.: # forward is into the back or the legs
			off.z *= .4
		off.y = clampf(off.y, -.05, .09) if hair else clampf(off.y, -.015, .025)
		off = off.limit_length(.17 if hair else .085)
		for m in loose[kind]:
			m.set_instance_shader_parameter("swing", off)

## Returns the count of footfalls so far.
func update(dt: float, speed: float, act: String, hold: float, look_y: float, glow: float) -> int:
	dusk = glow
	if carried == "": # once a frame, however often one is moved in it
		_carry.call_deferred()
	carried = act
	if act == "ride":
		act = "sit"
	t += dt
	var f := 1. - exp(-dt * 10.)
	v = lerpf(v, speed, 1. - exp(-dt * 12.))
	on_steps = lerpf(on_steps, climb, 1. - exp(-dt * 9.))
	if absf(climb) > .5 and v > .3: # a foot to every step; at a run, to every other
		var per := PI if v < 3.6 else PI * .5
		phase += absf(rung - was_rung) * per if absf(rung - was_rung) < 1.5 else v * dt * 3.35 / size
		phase += wrapf(rung * per * signf(climb) - phase, -PI * .5, PI * .5) * (1. - exp(-dt * 4.))
	else:
		phase += v * dt * 3.35 / size
	was_rung = rung
	chat_wave = maxf(0., chat_wave - dt) if act in ["idle", "sit", "lean"] and v < .3 and not clip and not cup and not tool_k and not load_on and hold < .1 else 0.
	for k in ["dance", "fish", "wave", "eat", "lean", "push"]:
		w[k] = lerpf(w[k], 1. if act == k or k == "wave" and (clip == "hi" or chat_wave > 0.) else 0., f)
	if clip == "hi" and clip_t > 1.35: # a hand up, once
		clip = ""
	var going := sit_u < 1. and act == "sit"
	sit_u = move_toward(sit_u, 1. if act == "sit" else 0., dt / (.85 if act == "sit" else .22 if v > .6 else .6)) # walking off cuts it short
	w.sit = smoothstep(.14, .74, sit_u)
	w.hold = lerpf(w.hold, hold, f)
	var run := clampf((v - 3.) / 2., 0., 1.)
	var s := sin(phase)
	var c := cos(phase)
	var W: float = clampf(v / 2.2, 0., 1.) * (1. - w.sit)
	var br := sin(t * 2.1)
	var amp: float = (.62 + .35 * run) * W
	var kn: float = (.75 + .6 * run) * W
	var L: Vector2 = Vector2(s * amp, -s * amp)
	var K: Vector2 = Vector2(maxf(0., -c) * kn, maxf(0., c) * kn)
	var aL: Vector3 = Vector3(-s * amp * .9, 0, .13 + .05 * W)
	var aR: Vector3 = Vector3(s * amp * .9, 0, -.13 - .05 * W)
	var fL: float = -(.18 + .3 * W + .8 * run)
	var fR: float = fL
	var hy: float = absf(c) * .035 * W - .012 * W
	var lean: float = .05 * W + .14 * run
	var tw: float = s * .12 * W
	var hx := 0.
	var hz := 0.
	var bz := 0.
	if absf(on_steps) > .02: # the knee comes up to the step, or reaches down for it; you watch your feet going down
		var g := absf(on_steps) * W
		var down := maxf(0., -on_steps) * W
		L -= Vector2(maxf(0., s), maxf(0., -s)) * (.5 if on_steps > 0. else .12) * g
		K += Vector2(maxf(0., s), maxf(0., -s)) * (.78 if on_steps > 0. else .2) * g
		lean += .1 * maxf(0., on_steps) * W - .05 * down
		hx += .2 * down
		aL.z += .16 * down
		aR.z -= .16 * down
	# The eyes and head go first; shoulders after them; the feet last.
	seek = lerpf(seek, clampf(aim, -1.5, 1.5), 1. - exp(-dt * (26. if absf(aim) > absf(seek) else 9.)))
	hz -= .06 * seek * W
	tw += .16 * seek
	# Weight: you lean into a start, tip back past a stop, and into a bend.
	var now_a: float = root.rotation.y if root.is_inside_tree() else 0.
	var turning: float = angle_difference(was_a, now_a) / maxf(dt, .001)
	was_a = now_a
	bank = lerpf(bank, clampf(-turning * v * .012, -.2, .2), 1. - exp(-dt * 9.))
	var pull := clampf((v - was_v) / maxf(dt, .001) * .012, -.3, .22)
	was_v = v
	for i in 2:
		tip_v += ((pull - tip) * 190. - tip_v * 15.) * dt * .5
		tip = clampf(tip + tip_v * dt * .5, -.3, .3)
	lean += tip * (1. - w.sit)
	bz += bank + s * .035 * W
	hz += -s * .05 * W
	# Left alone, they find something to do.
	if act == "idle" and v < .1 and absf(look_y) < .01 and w.hold < .05 and w.sit < .01:
		idle += dt
		if idle > wait:
			idle = 0.
			wait = randf_range(7., 14.)
			fid = randi() % 4
			fid_t = 0.
	else:
		idle = 0.
		fid_t = 9.
	if fid_t < FIDGET[fid]:
		fid_t += dt
		var u: float = fid_t / FIDGET[fid]
		var q := smoothstep(0., .14, u) * (1. - smoothstep(.86, 1., u))
		match fid:
			0: # looks about: eyes and head first, the body after, then the other way
				var to := sin(u * TAU) * q
				hx -= .04 * q
				tw += .22 * sin(maxf(0., u - .07) * TAU) * q
				turn_head = to * .75
			1: # stretches up on tiptoe, then lets everything drop
				var up := smoothstep(.05, .4, u) * (1. - smoothstep(.62, .7, u))
				aL = aL.lerp(Vector3(-2.2, 0, .1), up)
				aR = aR.lerp(Vector3(-2.2, 0, -.1), up)
				fL = lerpf(fL, -.1, up)
				fR = lerpf(fR, -.1, up)
				hy += .035 * up - .03 * sin(clampf((u - .68) / .2, 0., 1.) * PI)
				lean -= .13 * up - .1 * sin(clampf((u - .68) / .25, 0., 1.) * PI)
				hx -= .22 * up
			2: # shifts from one foot to the other
				var side := sin(u * TAU) * q
				bz += .07 * side
				hz -= .1 * side
				K += Vector2(maxf(0., side), maxf(0., -side)) * .35
				L -= Vector2(maxf(0., side), maxf(0., -side)) * .17
			3: # draws on the ground with a toe, watching it
				L.y -= (.2 + .16 * sin(u * TAU * 2.)) * q
				K.y += (.1 + .1 * cos(u * TAU * 2.)) * q
				hx += .24 * q
				aL = aL.lerp(Vector3(.45, 0, -.05), q)
				aR = aR.lerp(Vector3(.45, 0, .05), q)
	else:
		turn_head = 0.
	# After a good run they stop, and look back once at the way they came.
	fast = fast + dt if v > 4.6 else maxf(0., fast - dt * .5) if v > .5 else fast
	if v < .15 and act == "idle":
		if fast > 1.1 and back < 0.:
			back = 0.
		fast = 0.
	elif v > .3:
		back = -1.
	if back >= 0.:
		back += dt / 1.5
		var q := smoothstep(.12, .34, back) * (1. - smoothstep(.72, .95, back))
		turn_head += 1.05 * q * back_way
		tw += .34 * smoothstep(.2, .42, back) * (1. - smoothstep(.74, 1., back)) * back_way
		hx -= .05 * q
		if back > 1.:
			back = -1.
			back_way *= -1.
	if hop >= 0.: # knees gather, arms swing up, the legs tuck, and the landing folds
		var a0 := smoothstep(0., .1, hop) * (1. - smoothstep(.1, .19, hop))
		var air := smoothstep(.1, .2, hop) * (1. - smoothstep(.4, .5, hop))
		var land := smoothstep(.44, .51, hop) * (1. - smoothstep(.52, .65, hop))
		var fold0 := maxf(a0, land)
		W = 0.
		L = Vector2(-.78, -.78) * fold0 + Vector2(-1.25, -.72) * air
		K = Vector2(1.35, 1.35) * fold0 + Vector2(1.55, 1.7) * air
		hy = -.085 * fold0
		lean = .3 * a0 + .12 * air + .26 * land
		aL = Vector3(.75 * a0 - 1.5 * air - .5 * land, 0, .16 + .12 * air)
		aR = Vector3(.75 * a0 - 1.5 * air - .5 * land, 0, -.16 - .12 * air)
		fL = -.35 - .3 * air
		fR = fL
		tw = 0.
		hx = .12 * a0 - .14 * air + .14 * land
	if w.dance > .01:
		var q: float = w.dance
		var u := sin(t * 7.4)
		var u2 := sin(t * 3.7)
		hy += absf(u) * .07 * q
		tw += u2 * .4 * q
		hz += u * .12 * q
		bz += u2 * .07 * q
		aL = aL.lerp(Vector3(-2.35 + u * .35, 0, .55 + u2 * .4), q)
		aR = aR.lerp(Vector3(-2.35 - u * .35, 0, -.55 + u2 * .4), q)
		fL = lerpf(fL, -.6 - u * .4, q)
		fR = lerpf(fR, -.6 + u * .4, q)
		L = L.lerp(Vector2(maxf(0., u), maxf(0., -u)) * -.55, q)
		K = K.lerp(Vector2(maxf(0., u), maxf(0., -u)) * .9, q)
	if w.wave > .01:
		aR = aR.lerp(Vector3(-2.75, 0, -.45 + sin(t * 11.) * .22), w.wave)
		fR = lerpf(fR, -.35, w.wave)
		hz -= .08 * w.wave
	if sk: # sleeves are one with the shirt, so arms go up in front, close in and not all the way
		aL = Vector3(maxf(aL.x, -2.2), aL.y, minf(aL.z, .1))
		var out: float = .42 * w.wave if GREET.has(wears.head) else 0. # what they hold, clear of the face
		aR = Vector3(maxf(aR.x, -2.2) + out, aR.y, maxf(aR.z, -.1) - out * 1.5)
	var fold: Array = [] # legs on the ground turn in ways a step never does
	if act != "sit" and w.sit < .001:
		p = {}
	if act == "sit" or w.sit > .001 and not p.is_empty(): # down and up again within one breath leaves no shape to come back from
		var q: float = w.sit
		if act == "sit":
			var anew := sit_u < .1 or p.is_empty()
			for k in SITS[pose]:
				p[k] = SITS[pose][k] if anew else lerp(p[k], SITS[pose][k], 1. - exp(-dt * (4. if pose in ["snug", "bedup"] else 7.)))
			covered = lerpf(covered, 1. if pose == "snug" else 0., 1. - exp(-dt * 7.)) if sit_u < 1. or not pose in ["snug"] else 1.
		var mid := sin(sit_u * PI) # half way, bent over, hands to the knees
		var hop := sin(clampf((sit_u - .74) / .26, 0., 1.) * PI) if going else 0.
		var h: float = seat + PLUMP if pose == "chair" else p.h + bed
		var th: float = p.leg
		var kn2 := Vector2(p.knee, p.knee)
		if pose == "chair":
			var drop := seat + PLUMP - .05
			var hang := smoothstep(.27, .36, drop)
			kn2 = Vector2.ONE * (th * -1. - acos(clampf(drop / .25, .2, 1.)))
			var sw := sin(t * 3.1) * .3 * hang * smoothstep(.1, .7, sin(t * .43)) # feet that do not reach swing now and then
			kn2 += Vector2(sw, -sw) * smoothstep(.95, 1., sit_u)
		elif pose == "out":
			hz += sin(t * .9) * .05 * q
		elif pose == "hug":
			lean += .02 * br * q
		hy = lerpf(hy, h - leg, q) - .022 * hop
		aL = aL.lerp(p.aL, q).lerp(Vector3(-.95, 0, -.02), mid * .75)
		aR = aR.lerp(p.aL * Vector3(1, -1, -1), q).lerp(Vector3(-.95, 0, .02), mid * .75)
		fL = lerpf(lerpf(fL, p.f, q), -.25, mid * .75)
		fR = lerpf(lerpf(fR, p.f, q), -.25, mid * .75)
		lean = lerpf(lean, p.lean, q) + .42 * mid
		hx += -.25 * mid + p.nod * q + .05 * hop
		tw *= 1. - q
		if p.lay > .01: # the arm that is a pillow, and slow breathing
			var y: float = p.lay * q
			aR = aR.lerp(Vector3(-2.72, 0, -.3), y * (1. - covered))
			fR = lerpf(fR, -1.75, y * (1. - covered))
			turn_head += .22 * sin(t * .23) * y
			lean += .03 * sin(t * 1.3) * y
			lie_t = lie_t + dt if y > .9 else 0.
		else:
			lie_t = 0.
		if going: # one look behind before the seat takes them
			turn_head = -.7 * sin(clampf(sit_u / .42, 0., 1.) * PI)
		for i in 2:
			var o := 1. if i == 0 else -1.
			var thigh := Basis(Vector3.UP, p.out * o) * Basis(Vector3.RIGHT, th) * Basis(Vector3.UP, p.roll * o)
			if i == 1: # one knee stands up
				thigh = Basis(Vector3.UP, p.out * o) * Basis(Vector3.RIGHT, th - .82 * p.lay * (1. - covered)) * Basis(Vector3.UP, p.roll * o)
				kn2.y += 1.5 * p.lay * (1. - covered)
			fold.append([thigh.get_rotation_quaternion(), Quaternion(Vector3.RIGHT, kn2[i])])
	if is_instance_valid(eyewear): # nobody sleeps in their glasses; back on after the stretch
		eyewear.visible = not (act == "sit" and pose in ["snug", "bedup"] and clip != "")
	still_w = move_toward(still_w, 1. if still else 0., dt / .22)
	still_h = move_toward(still_h, still_to if still else 1., dt / .4)
	clip_t += 0. if still else dt
	clip_old += dt
	prop_t += dt
	match clip:
		"pick": # down on the haunches, one hand to it, a look at it, then across to the satchel
			var d := _in(clip_t, 0., .28, .42, .66)
			var e := _in(clip_t, .5, .66, .86, .98)
			var st := _in(clip_t, .86, 1., 1.2, 1.38)
			L = L.lerp(Vector2(-1.38, -1.2), d)
			K = K.lerp(Vector2(2.22, 2.28), d)
			hy = lerpf(hy, -.245, d)
			lean += .5 * d + .05 * st
			hx += .2 * d + .15 * e + .16 * st
			aR = aR.lerp(Vector3(-.85, 0, .04), d).lerp(Vector3(-1.45, 0, .06), e).lerp(Vector3(-.7, 0, .42), st)
			fR = lerpf(lerpf(lerpf(fR, -.1, d), -.95, e), -1.0, st)
			aL = aL.lerp(Vector3(-.55, 0, .16), d).lerp(Vector3(-.28, 0, .3), st)
			fL = lerpf(lerpf(fL, -.5, d), -.75, st)
			tw += .2 * st
			turn_head += .42 * st - .12 * e
			bz += .06 * sin(clampf((clip_t - 1.2) / .16, 0., 1.) * PI) # a bump of the hip shuts it
		"give": # a look down at it, then both hands out and there they stay until it is taken
			var a := smoothstep(0., .2, clip_t)
			var o := smoothstep(.3, .58, clip_t)
			aL = aL.lerp(Vector3(lerpf(-.95, -1.42, o), 0, lerpf(-.16, -.08, o)), a)
			aR = aR.lerp(Vector3(lerpf(-.95, -1.42, o), 0, lerpf(.16, .08, o)), a)
			fL = lerpf(fL, lerpf(-1.05, -.12, o), a)
			fR = fL
			hx += .2 * a * (1. - o)
			hz += .13 * smoothstep(.6, .9, clip_t)
			lean += .13 * o
		"take": # palms up; it is heavier than it looked; and then close to the chest
			var a := smoothstep(0., .22, clip_t)
			var dip := sin(clampf((clip_t - .26) / .3, 0., 1.) * PI)
			var hug := smoothstep(.55, .85, clip_t)
			var re := clip_t - .95
			if mood == "hate": # held well away
				hug = 0.
				lean -= .13 * smoothstep(0., .2, re)
				turn_head += .72 * smoothstep(.05, .3, re) * (1. - smoothstep(1.3, 1.6, re))
				hx -= .06 * smoothstep(0., .2, re)
			aL = aL.lerp(Vector3(lerpf(-1.3, -.92, hug) + .22 * dip, 0, lerpf(-.08, -.16, hug)), a)
			aR = aR.lerp(Vector3(lerpf(-1.3, -.92, hug) + .22 * dip, 0, lerpf(.08, .16, hug)), a)
			fL = lerpf(fL, lerpf(-.2, -1.15, hug), a)
			fR = fL
			lean += .1 * a * (1. - hug) + .09 * dip
			hx += .16 * dip + .12 * hug * (1. - smoothstep(0., .25, re))
			hy -= .02 * dip
			if mood == "love": # once round on the toes
				var u := clampf((re - .1) / .75, 0., 1.)
				spin = TAU * smoothstep(0., 1., u)
				hy += .035 * sin(u * PI)
				hz += .14 * smoothstep(.8, 1., u)
			elif mood == "like":
				lean += .16 * _in(re, 0., .18, .3, .5)
		"lift": # feet apart, down at the knees with a straight back, and the legs do the work
			var d := _in(clip_t, 0., .3, .5, .86)
			var a := smoothstep(.05, .32, clip_t)
			L = L.lerp(Vector2(-1.3, -1.3), d)
			K = K.lerp(Vector2(2.1, 2.1), d)
			hy = lerpf(hy, -.22, d)
			lean += .4 * d - .12 * _in(clip_t, .72, .86, .9, 1.05)
			hx += .12 * d
			aL = aL.lerp(Vector3(-.72, 0, -.03), a)
			aR = aR.lerp(Vector3(-.72, 0, .03), a)
			fL = lerpf(fL, -.35, a)
			fR = fL
		"set": # a look past it at the place, down, slow for the last hand's breadth; then the dust off the hands
			var d := _in(clip_t, .16, .52, .62, .92)
			var a := 1. - smoothstep(.62, .82, clip_t)
			turn_head += .6 * _in(clip_t, 0., .12, .22, .4)
			L = L.lerp(Vector2(-1.3, -1.3), d)
			K = K.lerp(Vector2(2.1, 2.1), d)
			hy = lerpf(hy, -.22, d)
			lean += .4 * d
			hx += .14 * d
			aL = aL.lerp(Vector3(-.72, 0, -.03), a)
			aR = aR.lerp(Vector3(-.72, 0, .03), a)
			fL = lerpf(fL, -.35, a)
			fR = lerpf(fR, -.35, a)
			var rub := _in(clip_t, .92, 1.06, 1.42, 1.6)
			if rub > 0.:
				var o := sin((clip_t - .98) * 15.)
				var c0: Vector4 = Feel.HAND.shut
				aL = aL.lerp(Vector3(c0.x + .16 * o, c0.y, c0.z), rub)
				aR = aR.lerp(Vector3(c0.x - .16 * o, -c0.y, -c0.z), rub)
				fL = lerpf(fL, c0.w, rub)
				fR = lerpf(fR, c0.w, rub)
				hx += .12 * rub
			if clip_t > 1.62:
				clip = ""
	clip_face = ["", ""]
	if clips().has(clip):
		var cl: Dictionary = CLIPS[clip]
		if cl.tool and tool_k != (tool_for if tool_for else cl.tool):
			take(tool_for if tool_for else cl.tool)
		tool_at = cl.hand if cl.tool else tool_at
		var on_: bool = grip and (clip.begins_with("cam_") or clip.begins_with("own_"))
		if not cl.loop and clip_t >= cl.t and not on_:
			clip = ""
			if cl.tool and not cl.tool in ["net", "hoe"] and not (grip and cl.tool == "hammer"): # the net stays in hand
				take("")
		else:
			var o := _written(cl, fposmod(clip_t, cl.t) if cl.loop else clip_t)
			var g := (1. if join else smoothstep(0., .14 if clip_old > clip_t - .05 else .3, clip_old)) * (1. if cl.loop or on_ else 1. - smoothstep(cl.t - .16, cl.t, clip_t)) * smoothstep(0., 1., still_h)
			if runs(clip):
				for k in join:
					if not join[k] is String and o.has(k):
						o[k] = lerp(join[k], o[k], smoothstep(0., .45 if clip.begins_with("act_") else .24, clip_t))
			last_ = o
			var st: float = (1. - w.sit) * g
			L = L.lerp(o.L, st)
			K = K.lerp(o.K, st)
			hy += o.hy * st
			var up := 1. - smoothstep(0., 1., still_w) # the face is yours
			lean += o.lean * g * (.35 + .65 * up)
			hx += o.hx * g * up
			hz += o.hz * g * (.4 + .6 * up)
			tw += o.tw * g
			bz += o.bz * g
			turn_head += o.turn * g * up
			if o.has("l"):
				aL = aL.lerp(Vector3(o.l.x, o.l.y, o.l.z), g)
				fL = lerpf(fL, o.l.w, g)
			if o.has("r"):
				aR = aR.lerp(Vector3(o.r.x, -o.r.y, -o.r.z), g)
				fR = lerpf(fR, o.r.w, g)
			if o.has("q"):
				tool_q = o.q
			clip_face = [o.eye, o.lip] if still_w < .5 else ["", ""]
			if clip == "guitar":
				fR += .55 * (hits[0] - hits[1])
				aL.z += .1 * sin(t * 1.7)
				hx += .08 * maxf(hits[0], hits[1])
			elif clip == "janggu":
				fL -= .75 * hits[0]
				fR -= .75 * hits[1]
				aL.z += .5 * (1. - hits[0]) * .4
				aR.z -= .5 * (1. - hits[1]) * .4
				hy += .02 * maxf(hits[0], hits[1])
				bz += .07 * (hits[0] - hits[1])
			elif clip == "piano": # a hand goes down on the keys
				fL -= .28 * hits[0]
				fR -= .28 * hits[1]
				hy += .012 * maxf(hits[0], hits[1])
				bz += .05 * (hits[0] - hits[1]) + .03 * sin(t * 1.4)
			elif clip == "flute":
				bz += .05 * sin(t * 1.9)
				hy += .02 * maxf(hits[0], hits[1])
	if clip == "":
		last_ = {}
	if tool_k and clip == "" and tool_k != "net" and tool_k != "hoe" and tool_k != "snowball" and not (grip and tool_k in KEPT):
		take("")
	for i in 2:
		hits[i] = maxf(0., hits[i] - dt / .22)
	if tool_k in ["net", "hoe"] and clip == "": # over the shoulder, and it sways with the step
		var cl: Dictionary = CLIPS.net_up
		var r0: Array = cl.keys[0].r
		aR = aR.lerp(Vector3(r0[0], -r0[1], -r0[2]), .9)
		fR = lerpf(fR, r0[3], .9)
		tool_q = Vector3(-.75 + .07 * sin(phase * 2.) * W, 0, .06 * sin(phase) * W)
		tool_at = "R"
	w.sneak = lerpf(w.sneak, 1. if sneak and clip != "hide" else 0., 1. - exp(-dt * 9.))
	if w.sneak > .01: # low, shoulders up, on the toes; the head stays on what it is after
		var g: float = w.sneak
		L += Vector2(-.42, -.42) * g
		K += Vector2(.8, .8) * g + Vector2(maxf(0., -s), maxf(0., s)) * .5 * g * W
		hy = lerpf(hy, -.055, g)
		lean += .2 * g
		hx -= .1 * g
		tw *= 1. - .6 * g
		if tool_k == "net" and clip == "":
			var e: Dictionary = CLIPS.net_up.keys[1]
			aL = aL.lerp(Vector3(e.l[0], e.l[1], e.l[2]), g)
			fL = lerpf(fL, e.l[3], g)
			aR = aR.lerp(Vector3(e.r[0], -e.r[1], -e.r[2]), g)
			fR = lerpf(fR, e.r[3], g)
			tool_q = tool_q.lerp(Vector3(e.q[0], e.q[1], e.q[2]), g)
		elif tool_k == "" and clip == "":
			aL = aL.lerp(Vector3(-.75, -.2, .1), g)
			aR = aR.lerp(Vector3(-.75, .2, -.1), g)
			fL = lerpf(fL, -1.1, g)
			fR = lerpf(fR, -1.1, g)
	if act == "swim":
		stroke += dt * (1. / 1.1 if v > .4 else .55)
		var u_ := fposmod(stroke, 1.)
		var go_ := clampf(v / 1.2, 0., 1.)
		var draw_ := smoothstep(0., .34, u_) # out and back; then in under the chin; then ahead and glide
		var home_ := smoothstep(.34, .56, u_)
		var reach_ := smoothstep(.56, .8, u_)
		var arm_ := Vector4(-2.2, 0, -.2, -.1).lerp(Vector4(-1.35, 0, .75, -.25), draw_).lerp(Vector4(-1.1, -.5, -.3, -1.5), home_).lerp(Vector4(-2.2, 0, -.2, -.1), reach_)
		var scull_ := Vector4(-.95 + .12 * sin(t * 3.), 0, .42 + .28 * sin(t * 3.4), -.35)
		arm_ = scull_.lerp(arm_, go_)
		var kick_ := smoothstep(.4, .6, u_) * (1. - smoothstep(.62, .78, u_))
		L = Vector2(-.35 + .3 * sin(t * 4.), -.35 - .3 * sin(t * 4.)).lerp(Vector2(-1.15, -1.15) * kick_, go_)
		K = Vector2(.6 - .3 * sin(t * 4. + 1.), .6 + .3 * sin(t * 4. + 1.)).lerp(Vector2(1.9, 1.9) * kick_ + Vector2(.1, .1), go_)
		aL = Vector3(arm_.x, arm_.y, arm_.z)
		aR = Vector3(arm_.x, -arm_.y, -arm_.z)
		fL = arm_.w
		fR = arm_.w
		lean = 0.
		tw = 0.
		hy = .012 * sin(t * 2.2) * (1. - go_)
		if clip == "" and pit > 1.2: # going down, or along the bottom: hands ahead
			aL = aL.lerp(Vector3(-2.2, 0, -.25), .8)
			aR = aR.lerp(Vector3(-2.2, 0, .25), .8)
	pit = lerpf(pit, pit_to if act == "swim" else 0., 1. - exp(-dt * 6.))
	if clip != "take":
		spin = 0.
	sk_turn()
	# A box against the chest, chin on the lid. Every few steps they look round it.
	w.load = move_toward(w.load, 1. if load_on else 0., dt / .28)
	if w.load > .01:
		var g: float = w.load * (1. - (_in(clip_t, 0., .1, .5, .8) if clip in ["lift", "set"] else 0.))
		var h: Vector4 = Feel.HAND.hold
		aL = aL.lerp(Vector3(h.x, h.y, h.z), g)
		aR = aR.lerp(Vector3(h.x, -h.y, -h.z), g)
		fL = lerpf(fL, h.w, g)
		fR = lerpf(fR, h.w, g)
		lean = lerpf(lean, -.1, g)
		tw *= 1. - .8 * g
		var n := fposmod(phase / PI, 8.)
		var peek := _in(n, 3., 3.5, 4.6, 5.2) - _in(n, 7., 7.4, 7.8, 8.)
		turn_head += .55 * peek * g * W
		bz += .05 * peek * g * W
		hx -= .06 * g
		hy -= .012 * g
	# A back against a wall or a trunk, one sole flat against it.
	if w.lean > .01:
		var g := smoothstep(0., 1., w.lean)
		lean_t = lean_t + dt if act == "lean" else 0.
		var touch := _in(lean_t, 0., .1, .2, .42) # a hand first, to see that it holds
		L = L.lerp(Vector2(.02, -.66), g)
		K = K.lerp(Vector2(0., 1.34), g)
		var h: Vector4 = Feel.HAND.over
		if wears.head in CROSSED:
			aL = aL.lerp(Vector3(h.x, h.y, h.z), g)
			fL = lerpf(fL, h.w, g)
			h = Feel.HAND.under
			aR = aR.lerp(Vector3(h.x, -h.y, -h.z), g)
			fR = lerpf(fR, h.w, g)
		else:
			aL = aL.lerp(Vector3(.5, 0, -.16), g)
			aR = aR.lerp(Vector3(.5, 0, .16), g)
			fL = lerpf(fL, -.5, g)
			fR = lerpf(fR, -.5, g)
		aR = aR.lerp(Vector3(.75, 0, -.2), touch)
		lean += .04 * g
		turn_head += .6 * sin(t * .37) * smoothstep(.2, .8, absf(sin(t * .37))) * g
		hx += (.05 + .03 * sin(t * .9)) * g
		tw *= 1. - g
	# All of you behind it: arms straight, head down, the feet a long way back.
	if w.push > .01:
		var g: float = w.push
		if stuck:
			phase += dt * 8.5
		var kick := Vector2(sin(phase), -sin(phase)) * (.5 if stuck else .42)
		L = L.lerp(Vector2(.18, .18) + kick - Vector2(.35, .35) * float(low), g)
		K = K.lerp(Vector2(.35 + maxf(0., -cos(phase)) * .6, .35 + maxf(0., cos(phase)) * .6) + Vector2(.5, .5) * float(low), g)
		var h: Vector4 = Feel.HAND.low if low else Feel.HAND.push
		aL = aL.lerp(Vector3(h.x, h.y, h.z), g)
		aR = aR.lerp(Vector3(h.x, -h.y, -h.z), g)
		fL = lerpf(fL, h.w, g)
		fR = lerpf(fR, h.w, g)
		lean = lerpf(lean, .42 if low else .2, g)
		hx += (-.08 + .05 * sin(phase * 2.)) * g
		hy = lerpf(hy, -.1 if low else -.035, g)
		tw = lerpf(tw, .1 * sin(phase), g)
		bz += .04 * sin(phase) * g
	if sk:
		sk.rotation.x = -.1 * w.lean + (.2 if low else .3) * w.push + pit
		sk.position = Vector3(0, .84, 0) - Basis(Vector3.RIGHT, pit) * Vector3(0, .84, 0) if pit > .001 else Vector3(0, 0, step_in) # tipped about the neck
		hx -= minf(pit, 1.15) * .92 * (1. if pit < 1.5 else .35)
	# Feelings.
	if feel:
		feel_t += dt * pace
		idle = 0.
		var hy0 := hy
		var tw0 := tw
		if feel_t > Feel.ALL[feel].t or v > .5 or not act in ["idle", "sit", "lean"] or clip or load_on:
			feel_on = false
		feel_w = move_toward(feel_w, 1. if feel_on else 0., dt / (.14 if feel_on else .22 if v > .3 else .34))
		var g := smoothstep(0., 1., feel_w)
		var st: float = 1. - w.sit # legs stay where they are on a seat
		var u := feel_t
		var l := Vector4(aL.x, aL.y, aL.z, fL)
		var r := Vector4(aR.x, -aR.y, -aR.z, fR)
		var H := Feel.HAND
		var l1 := l
		var r1 := r
		match feel:
			"joy": # hands together, two hops, the second higher
				l1 = H.clasp
				r1 = H.clasp
				var a := sin(clampf((u - .22) / .3, 0., 1.) * PI)
				var b := sin(clampf((u - .66) / .4, 0., 1.) * PI)
				var bend := _in(u, .06, .18, .18, .28) + _in(u, .5, .6, .6, .7) + _in(u, 1.02, 1.1, 1.12, 1.3)
				hy += (.06 * a + .12 * b - .035 * bend) * g * st
				L -= Vector2(.45, .45) * bend * g
				K += Vector2(.85, .85) * bend * g + Vector2(.5, .9) * b * g
				hz += (.17 * smoothstep(1.1, 1.35, u) + .06 * a - .06 * b) * g
				hx -= .1 * b * g
			"laugh": # holding the belly, four shakes of the shoulders, then a tear wiped away
				var sh := absf(sin((u - .3) * 9.4)) * _in(u, .28, .36, 1.5, 1.64)
				var wipe := _in(u, 1.7, 1.92, 2.3, 2.6)
				l1 = H.belly
				r1 = H.belly.lerp(H.wipe + Vector4(0, .12 * sin(u * 16.), 0, 0), wipe)
				lean += (-.12 * _in(u, 0., .22, .3, .5) + .26 * smoothstep(.3, .6, u) * (1. - smoothstep(1.6, 2., u)) - .07 * sh) * g
				hx += (.12 * sh - .1 + .3 * wipe) * g
				hy += (.022 * sh - .02) * g * st
				K += Vector2(.25, .25) * g
				L -= Vector2(.12, .12) * g
			"gasp": # nothing at all for a twentieth of a second; then off the ground, arms wide; then a hand to the heart
				var up := sin(clampf((u - .05) / .26, 0., 1.) * PI)
				var wide := smoothstep(.05, .13, u)
				var calm := smoothstep(.55, .85, u)
				l1 = l.lerp(H.fling, wide).lerp(H.limp, calm)
				r1 = r.lerp(H.fling, wide).lerp(H.heart, calm)
				hy += .1 * up * g * st
				lean -= (.17 * wide * (1. - calm) - .05 * sin(u * 9.) * calm * .3) * g
				hx -= (.12 * wide * (1. - calm) - .1 * calm) * g
				K += Vector2(.5, .3) * up * g
			"shy": # hands to the cheeks, the whole body wrung to one side and back
				l1 = H.cheek
				r1 = H.cheek
				var q := sin(clampf((u - .25) / 2.2, 0., 1.) * TAU)
				tw += .35 * q * g
				turn_head += (.3 * q + .12) * g
				hx += .09 * g
				lean += .08 * g
				bz += .05 * q * g
				hz += .1 * q * g
				L += Vector2(-.12, .1) * g
				K += Vector2(.3, .05) * g
			"angry": # one stamp, arms crossed, head turned off; and a look with one eye
				var lift0 := _in(u, .02, .14, .15, .23)
				var thud := sin(clampf((u - .22) / .25, 0., 1.) * PI)
				l1 = l.lerp(H.over, smoothstep(.25, .5, u))
				r1 = r.lerp(H.under, smoothstep(.25, .5, u))
				L.y -= .7 * lift0 * g
				K.y += .9 * lift0 * g
				hy -= .025 * thud * g * st
				lean += (.12 * thud - .06) * g
				turn_head += (-.6 * smoothstep(.45, .7, u) + .28 * _in(u, 1.5, 1.65, 2.1, 2.25)) * g
				hx -= .1 * smoothstep(.45, .7, u) * g
				tw -= .1 * g
			"sad": # shoulders drop, a sleeve goes across the eyes twice
				var wipe := _in(u, .85, 1.1, 2.2, 2.5)
				l1 = H.limp
				r1 = H.limp.lerp(H.wipe + Vector4(0, .22 * sin((u - .9) * 8.), 0, 0), wipe)
				lean += .2 * smoothstep(0., .5, u) * g
				hx += (.13 + .05 * sin(u * 7.) * wipe) * smoothstep(0., .5, u) * g
				hy -= .012 * g * st
				hz -= .06 * g
			"sleepy": # the head goes down three times, further each time, and then up with a start
				l1 = H.limp
				r1 = H.limp
				var n := clampi(int(u - .25), 0, 2)
				var o := clampf(u - .25 - n, 0., 1.)
				var fall: float = pow(smoothstep(0., .8, o), 2.) * (1. - smoothstep(.84, 1., o)) * [.2, .3, .44][n] * float(u < 3.25)
				var wake := smoothstep(3.25, 3.36, u)
				var jump := sin(clampf((u - 3.25) / .26, 0., 1.) * PI)
				hx += (fall + .03 - .2 * wake * (1. - smoothstep(3.8, 4.2, u))) * g
				lean += (.3 * fall + .05) * g
				bz += .05 * sin(u * 2.1) * (1. - wake) * g
				hy += .05 * jump * g * st
				l1 = l1.lerp(H.fling, jump * .5)
				r1 = r1.lerp(H.fling, jump * .5)
				turn_head += .55 * sin(clampf((u - 3.45) / .9, 0., 1.) * TAU) * g
			"think": # chin in hand, a toe taps twice; and a finger goes up
				var got := smoothstep(2.3, 2.5, u)
				l1 = H.elbow.lerp(H.limp, got)
				r1 = H.chin.lerp(H.point, got)
				turn_head += .28 * (1. - got) * sin(u * 1.5) * g
				hx += (-.1 + .02 * sin(u * 2.)) * g
				hz += .13 * (1. - got) * g
				var tap := absf(sin(clampf((u - 1.0) / .5, 0., 1.) * TAU))
				L.x -= .2 * tap * g
				K.x += .08 * tap * g
				hy += .03 * sin(clampf((u - 2.3) / .25, 0., 1.) * PI) * g * st
			"hooray": # down, up with both arms, and down again softly
				var gather := _in(u, 0., .2, .22, .32)
				var air := clampf((u - .26) / .5, 0., 1.)
				var land := _in(u, .72, .8, .84, 1.05)
				var up := smoothstep(.2, .38, u)
				l1 = Vector4(.6, 0., .1, -.3).lerp(H.up, up)
				r1 = l1
				l1.x += .16 * sin(u * 16.) * up
				r1.x -= .16 * sin(u * 16.) * up
				hy += (.24 * 4. * air * (1. - air) - .08 * gather - .06 * land) * g * st
				L -= Vector2(.75, .75) * (gather + land * .8) * g + Vector2(.1, -.1) * sin(air * PI) * g
				K += Vector2(1.3, 1.3) * (gather + land * .8) * g + Vector2(.9, 1.2) * sin(air * PI) * g
				lean += (.25 * gather - .08 * up + .1 * land) * g
				hx -= .16 * up * g
			"clap": # in front of the chest; the clock is everybody's, so it falls into one beat
				var o := .5 + .5 * cos(Feel.clock / Feel.BEAT * TAU)
				l1 = H.open.lerp(H.shut, pow(o, 1.6))
				r1 = l1
				if w.hold > .3 and not hold_right: # under an umbrella: the free hand pats their own chest, and the head nods along
					r1 = l1.lerp(H.heart.lerp(H.belly, .3 * (1. - o)), w.hold)
					hx += .1 * o * g * w.hold
				hy += .014 * o * g * st
				hz += .07 * sin(Feel.clock / Feel.BEAT * PI) * g
				hx += .05 * o * g
		hy = hy0 + (hy - hy0) * (zest if hy > hy0 else 1.)
		tw = tw0 + (tw - tw0) * zest
		l = l.lerp(l1, g)
		r = r.lerp(r1, g)
		aL = Vector3(l.x, l.y, l.z)
		aR = Vector3(r.x, -r.y, -r.z)
		fL = l.w
		fR = r.w
		if not feel_on and feel_w <= 0.:
			show_feel("")
	# Talking hands: open palms now and then; both of them when it is exciting; one beside the mouth for a secret.
	for i in 3:
		says[i] = lerpf(says[i], 1. if say == i + 1 and (clip == "" or still and still_h < .1) and not feel_on else 0., 1. - exp(-dt * 9.))
	if says[0] > .01:
		var g: float = pow(maxf(0., sin(t * 2.7)), .7) * says[0]
		var left := fmod(t * 2.7, TAU * 2.) > TAU
		if left:
			aL = aL.lerp(Vector3(-.72, 0, .2), g)
			fL = lerpf(fL, -1.15, g)
		else:
			aR = aR.lerp(Vector3(-.72, 0, -.2), g)
			fR = lerpf(fR, -1.15, g)
		hx += (.05 * sin(t * 5.4) + .02) * says[0]
		tw += (.08 if left else -.08) * g
	if says[1] > .01:
		var g: float = says[1]
		var u := sin(t * 9.4)
		hy += absf(u) * .03 * g
		aL = aL.lerp(Vector3(-1.05 + .3 * u, 0, .14), g)
		aR = aR.lerp(Vector3(-1.05 - .3 * u, 0, -.14), g)
		fL = lerpf(fL, -1. - .3 * u, g)
		fR = lerpf(fR, -1. + .3 * u, g)
		hz += .05 * sin(t * 4.7) * g
		K += Vector2(maxf(0., -absf(u) + .4), maxf(0., -absf(u) + .4)) * .3 * g
	if says[2] > .01:
		var g: float = says[2]
		lean += .17 * g
		aR = aR.lerp(Vector3(-1.78, 0, .16), g)
		fR = lerpf(fR, -1.05, g)
		hz += .1 * g
		hx += .02 * sin(t * 6.) * g
		turn_head += .4 * sin(clampf(say_t / .9, 0., 1.) * TAU) * g # is anybody listening
	say_t = say_t + dt if say == 3 else 0.
	# Listening: a nod where a sentence ends, a tilt where it asks.
	nod = maxf(0., nod - dt / .42)
	tilt = maxf(0., tilt - dt / 1.3)
	hx += .2 * sin(nod * PI)
	hz += .2 * sin(sqrt(tilt) * PI)
	if w.fish > .01:
		var q: Dictionary = cast if cast else Fishing.STANCE.hold
		var jg := sin(t * 1.3) * .03
		aL = aL.lerp(q.aL + Vector3(jg, 0, 0), w.fish)
		aR = aR.lerp(q.aR + Vector3(jg, 0, 0), w.fish)
		fL = lerpf(fL, q.fL, w.fish)
		fR = lerpf(fR, q.fR, w.fish)
		lean = lerpf(lean, q.lean, w.fish)
		tw = lerpf(tw, q.tw, w.fish)
		hx = lerpf(hx, q.hx, w.fish)
		hz = lerpf(hz, q.hz, w.fish)
		bz = lerpf(bz, q.bz, w.fish)
		hy = lerpf(hy, q.hy, w.fish)
		L = L.lerp(q.L, w.fish)
		K = K.lerp(q.K, w.fish)
	if w.eat > .01:
		var o := fposmod(t, 3.)
		if food == "broth": # blown on low before the chest, then both hands lift it
			var h: Vector4 = Feel.HAND.cup.lerp(Feel.HAND.sip, _sip())
			var hw := .012 * sin(t * 9.) * _in(o, .2, .35, .85, 1.)
			aR = aR.lerp(Vector3(h.x + hw, -h.y, -h.z), w.eat)
			fR = lerpf(fR, h.w, w.eat)
			aL = aL.lerp(Vector3(h.x + hw, h.y, h.z), w.eat)
			fL = lerpf(fL, h.w, w.eat)
			hx += (.16 * _in(o, .1, .3, .9, 1.1) - .04 * _sip()) * w.eat
		else:
			var one := food == "bun" # the other hand waits under the chin for crumbs
			var bite := _in(fposmod(t, 1.5), .0, .16, .3, .55) # to the mouth, a tug, and then only chewing
			var m := sin(t * 11.) * .025 * (1. - bite)
			var near := lerpf(-.80, -1.42, bite)
			aR = aR.lerp(Vector3(near, 0, .42), w.eat)
			fR = lerpf(fR, -1.55, w.eat)
			aL = aL.lerp(Vector3(-.62 if one else near, 0, -.42 if not one else -.34), w.eat)
			fL = lerpf(fL, -1.5 if one else -1.55, w.eat)
			hx += (.05 + .1 * bite + m) * w.eat
			hz += .05 * sin(t * 2.1) * w.eat * (1. - bite)
	if sk:
		_cup(act)
		_dish(act)
	if w.cup > .01:
		var g: float = w.cup
		var h: Vector4 = Feel.HAND.cup
		var up := 0.
		if clip == "sip": # both hands round it, a breath over the top, the cup tips and not the head, and the shoulders come down
			var both := _in(clip_t, .05, .3, 1.95, 2.35)
			up = _in(clip_t, .92, 1.12, 1.66, 1.92)
			var warm: Vector4 = h.lerp(Feel.HAND.sip, .34)
			h = h.lerp(warm, both).lerp(Feel.HAND.sip, up)
			aL = aL.lerp(Vector3(h.x, h.y, h.z), both * g)
			fL = lerpf(fL, h.w, both * g)
			hx += .13 * _in(clip_t, .28, .42, .8, .95) - .05 * up
			hy -= .012 * smoothstep(1.8, 2.05, clip_t) * (1. - w.sit)
			lean += .05 * _in(clip_t, 1.8, 2.05, 2.2, 2.5)
			if clip_t > 2.55:
				clip = ""
		aR = aR.lerp(Vector3(h.x, -h.y, -h.z), g)
		fR = lerpf(fR, h.w, g)
	if sk and not fits and parts.umbrella.visible:
		fits = true
		Brolly.fit(self)
	if w.hold > .01:
		if hold_right:
			aR = aR.lerp(hold_pose, w.hold)
			fR = lerpf(fR, hold_fore, w.hold)
		else:
			aL = aL.lerp(hold_pose, w.hold)
			fL = lerpf(fL, hold_fore, w.hold)
	_rot("legL", L.x)
	_rot("legR", L.y)
	_rot("shinL", K.x)
	_rot("shinR", K.y)
	if fold and sk:
		for i in 2:
			for k in 2:
				var n: int = bone[[["legL", "shinL"], ["legR", "shinR"]][i][k]]
				sk.set_bone_pose_rotation(n, sk.get_bone_pose_rotation(n).slerp(fold[i][k], w.sit))
	elif fold:
		_rot("legL", lerpf(L.x, -1.5, w.sit))
		_rot("legR", lerpf(L.y, -1.5, w.sit))
		_rot("shinL", lerpf(K.x, 1.42, w.sit))
		_rot("shinR", lerpf(K.y, 1.42, w.sit))
	_rot("armL", aL.x, aL.y, aL.z)
	_rot("armR", aR.x, aR.y, aR.z)
	_rot("foreL", fL)
	_rot("foreR", fR)
	if sk:
		sk.set_bone_pose_position(bone.hips, Vector3(0, leg + hy, PERCH * w.sit if pose == "chair" else 0.))
	else:
		j.hips.position.y = leg + hy
	_rot("hips", -(1.22 + .19 * covered) * float(p.get("lay", 0.)) * w.sit, tw * .5, bz)
	_rot("chest", lean + br * .008, -tw)
	look = lerpf(look, clampf(look_y, -1., 1.), 1. - exp(-dt * 6.))
	_rot("head", hx - lean * .7 + br * .012, clampf(look + tw * .4 + turn_head + seek * .5, -1.25, 1.25) if hold_right or w.hold < .01 else maxf(clampf(look + tw * .4 + turn_head + seek * .5, -1.25, 1.25) * (1. - .75 * w.hold), lerpf(-1.25, -.12, w.hold)), hz + sin(t * .7) * .02)
	if brace:
		_brace()
	_follow(dt)
	if sk:
		if trinkets:
			Trinket.see(self, act)
		if tool or prop:
			_tools()
		_face(dt, act)
		_feel_signs()
	blink -= dt
	if blink < -.16:
		blink = randf_range(1.8, 4.8)
	smile = maxf(0., smile - dt)
	if not sk:
		face_mat.set_shader_parameter("tex", faces.smile if act in ["dance", "eat"] or smile > 0. else faces.blink if blink < 0. else faces.open)
	if parts.has("umbrella") and parts.umbrella.visible:
		var u: Node3D = parts.umbrella # laid back over the shoulder whatever the arm does, and turning with whoever holds it
		u.quaternion = (u.get_parent() as Node3D).global_basis.get_rotation_quaternion().inverse() * root.global_basis.get_rotation_quaternion() * Quaternion(Vector3.UP, slant.normalized())
		u.position = Vector3(0, -.05, .02)
	if cape_mat:
		var sp := clampf(v / 4., 0., 1.)
		cape_mat.set_shader_parameter("speed", sp)
		cape_mat.set_shader_parameter("phase", phase)
		var lan := lamp.get_parent() as Node3D
		_upright(lan, Vector3.ZERO)
		lan.rotate_object_local(Vector3(0, 0, 1), sin(phase) * .12 * sp + sin(t * 1.4) * .04)
		var fl := 1. + .06 * sin(t * 13.) * sin(t * 7.3)
		glass_mat.emission_energy_multiplier = (.3 + 5. * glow) * fl
		lamp.light_energy = 5. * glow * fl
		lamp.visible = glow > .02
	return int(floor(phase / PI))
