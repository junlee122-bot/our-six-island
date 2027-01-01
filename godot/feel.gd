class_name Feel extends RefCounted
## What people say without words: ten feelings, the small signs that float about them, and who catches them from whom.
const ORDER := ["joy", "laugh", "gasp", "shy", "angry", "sad", "sleepy", "think", "hooray", "clap"]
## name, seconds, who near by does the same and how soon: [what they do, how many of ten do it]
const ALL := {
	joy = {name = "기쁨", t = 2.1, back = ["joy", 4]},
	laugh = {name = "웃음", t = 2.7, back = ["laugh", 7]},
	gasp = {name = "놀람", t = 1.8, back = ["gasp", 4]},
	shy = {name = "부끄러움", t = 2.8, back = ["joy", 3]},
	angry = {name = "화남", t = 2.9, back = ["gasp", 3]},
	sad = {name = "슬픔", t = 3.4, back = ["", 10]},
	sleepy = {name = "졸림", t = 4.5, back = ["sleepy", 4]},
	think = {name = "생각", t = 3.4, back = ["think", 4]},
	hooray = {name = "만세", t = 1.9, back = ["hooray", 10]},
	clap = {name = "박수", t = 3.1, back = ["clap", 10]}}
const BEAT := .42 # one clap; everybody claps to the same clock
static var clock := 0.

## Where the left hand goes: arm x, y, z and the bend of the forearm. The right hand mirrors it.
const HAND := {
	clasp = Vector4(-1.46, -.84, -.59, -.38), belly = Vector4(-.74, -.64, -.42, -.49), heart = Vector4(-1.06, -.79, -.41, -.94), cheek = Vector4(-1.71, -.02, -.25, -.30),
	over = Vector4(-1.24, -.52, -.9, -.47), under = Vector4(-1.17, -.18, -.9, -.05), wipe = Vector4(-1.94, -.27, -.42, -.05), chin = Vector4(-1.84, -.74, -.58, -.24),
	elbow = Vector4(-1.11, -.23, -.9, -.12), shut = Vector4(-1.68, -.62, -.73, -.05), open = Vector4(-1.1, -.06, -.26, -.68),
	hold = Vector4(-.42, -.02, -.04, -.77), cup = Vector4(-1.05, -.61, -.39, -.65), sip = Vector4(-1.99, -.52, -.59, -.05), push = Vector4(-1.39, -.01, -.12, -.05), low = Vector4(-.98, -.03, -.09, -.05),
	fling = Vector4(-.95, 0., .62, -.35), limp = Vector4(-.16, 0., -.04, -.12), up = Vector4(-2.2, 0., .1, -.08), point = Vector4(-2.15, 0., .02, -.45)}

## Everybody feels in their own way: how large, how quick, what they show in place of what, and what comes over them on its own.
const TEMPER := {
	gabung = [1.25, 1.05, {}, ["laugh", "clap"]], lux = [1.35, 1.12, {}, ["joy", "hooray"]], lumi = [1.3, 1.1, {}, ["joy", "clap", "hooray"]],
	nasera = [.7, .88, {laugh = "joy", hooray = "clap"}, ["think", "joy"]], frieren = [.45, .74, {hooray = "clap", gasp = "think", laugh = "joy"}, ["sleepy", "think"]],
	beatrice = [.75, 1., {joy = "shy", hooray = "clap", laugh = "shy"}, ["angry", "think"]], muzan = [.45, .84, {hooray = "clap", joy = "think", laugh = "think"}, ["think", "angry"]],
	makima = [.45, .82, {hooray = "clap", laugh = "joy", gasp = "think"}, ["think", "joy"]], thresh = [.8, .9, {joy = "laugh"}, ["laugh", "think"]],
	gwen = [1.05, 1.05, {}, ["joy", "think"]], shanks = [1., .95, {joy = "laugh"}, ["laugh", "sleepy"]], fortune = [1., 1., {joy = "laugh"}, ["laugh", "think"]],
	hyungman = [1.15, 1., {joy = "laugh"}, ["laugh", "sleepy"]], bongmison = [1.15, 1.12, {joy = "laugh"}, ["laugh", "angry"]], jjajang = [.7, .92, {joy = "clap", laugh = "clap"}, ["think", "angry"]],
	jeong = [.8, .92, {laugh = "joy", hooray = "clap"}, ["joy", "think"]], valkyrie = [1.35, 1.1, {shy = "laugh"}, ["hooray", "laugh"]],
	volibas = [.85, .88, {hooray = "clap"}, ["think", "laugh"]], himmel = [1., 1., {angry = "think"}, ["joy", "clap"]],
	charong = [.75, .9, {laugh = "joy", hooray = "clap"}, ["joy", "think"]], ttukkang = [.9, .95, {shy = "think"}, ["think", "joy"]], mongeul = [.8, .72, {hooray = "joy", gasp = "think"}, ["sleepy", "joy"]],
	naru = [1.2, 1.12, {shy = "laugh"}, ["hooray", "think"]], danchu = [.85, .95, {hooray = "clap"}, ["joy", "think"]], dami = [1.1, 1.08, {shy = "laugh"}, ["laugh", "think"]]}
## Who has a cup of tea now and then where they stand.
const DRINK := ["shanks", "frieren", "beatrice", "jeong", "thresh", "makima", "himmel", "volibas", "muzan", "nasera", "fortune", "hyungman", "dowon", "hohyeon", "minseo", "charong"]
static func own(who: String) -> Array:
	return TEMPER.get(who, [1., 1., {}, ["laugh", "think", "joy", "sleepy"]])
static func as_they(who: String, k: String) -> String:
	return own(who)[2].get(k, k)
## Puts a feeling on somebody the way they have it.
static func on(who: String, f: Figure, k: String, plain := false) -> void:
	var o := own(who)
	f.zest = o[0]
	f.pace = o[1] if k != "clap" else 1.
	f.show_feel(k if plain else as_they(who, k))

## Words that carry a feeling of their own, for whoever is speaking.
static func hear(s: String) -> String:
	for q in [["laugh", ["하하", "호호", "후후", "크하", "푸하", "흐흐", "헤헤"]], ["gasp", ["깜짝", "어머", "세상에", "?!", "앗"]], ["think", ["글쎄", "흠", "음…", "음,"]], ["sleepy", ["하암", "졸려", "졸리"]], ["sad", ["슬프", "그리워", "그립"]]]:
		for w in q[1]:
			if begins(s, w):
				return q[0]
	return ""
## A word that carries something, at the head of a word: there is none in 씨앗, 마음 or 어머니.
static func begins(s: String, w: String) -> bool:
	var i := s.find(w)
	while i >= 0:
		var c := s.unicode_at(i - 1) if i else 0
		if (c < 0xAC00 or c > 0xD7A3) and not (w == "어머" and s.substr(i + 2, 1) in ["니", "님"]):
			return true
		i = s.find(w, i + 1)
	return false

# ---- signs: small things of clay and glass, never letters
static var mats := {}
static func mat(c: String, clear := false) -> StandardMaterial3D:
	if not mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c)
		m.roughness = .35
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = .28
		if clear:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = .62
			m.rim_enabled = true
		mats[c] = m
	return mats[c]
static func bit(mesh: Mesh, c: String, clear := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat(c, clear)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return m
static func ball(r: float, c: String, clear := false) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.
	s.radial_segments = 20
	s.rings = 12
	return bit(s, c, clear)
static func puff(r: float, c: String) -> MeshInstance3D: # a little cloud
	var n := ball(r, c)
	for q in [Vector3(-.95, -.22, 0), Vector3(.9, -.3, .1)]:
		var b := ball(r * .68, c)
		b.position = q * r
		n.add_child(b)
	return n
static func star(r: float, c: String) -> MeshInstance3D:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1., -1.]:
		for i in 8:
			var a := Vector3.UP.rotated(Vector3.BACK, i * TAU / 8.) * r * (1. if i % 2 == 0 else .36)
			var b := Vector3.UP.rotated(Vector3.BACK, (i + 1) * TAU / 8.) * r * (.36 if i % 2 == 0 else 1.)
			var m := Vector3(0, 0, r * .3 * side)
			for v in ([m, b, a] if side > 0. else [m, a, b]):
				t.set_normal((b - m).cross(a - m).normalized() * -side)
				t.add_vertex(v)
	return bit(t.commit(), c)
static func drop(r: float) -> Node3D:
	var n := ball(r, "#8fcfe6")
	var c := CylinderMesh.new()
	c.top_radius = 0.
	c.bottom_radius = r * .93
	c.height = r * 1.9
	var k := bit(c, "#8fcfe6")
	k.position.y = r * 1.27
	n.add_child(k)
	return n
static func mark() -> Node3D: # an exclamation: a tapered stroke over a dot
	var n := Node3D.new()
	var c := CylinderMesh.new()
	c.top_radius = .034
	c.bottom_radius = .018
	c.height = .13
	var a := bit(c, "#d8582c")
	a.position.y = .1
	n.add_child(a)
	var cap := ball(.034, "#d8582c")
	cap.position.y = .165
	n.add_child(cap)
	n.add_child(ball(.026, "#d8582c"))
	return n

static func signs(k: String) -> Array:
	match k:
		"joy": return [star(.095, "#f2c14e"), star(.066, "#f4b8b0"), star(.075, "#f7e6b0")]
		"laugh": return [drop(.02), drop(.02), star(.045, "#f2c14e")]
		"gasp": return [mark()]
		"shy": return [puff(.042, "#fbdcd6"), puff(.032, "#fbdcd6"), puff(.037, "#fbdcd6")]
		"angry": return [puff(.046, "#f4eee6"), puff(.046, "#f4eee6"), puff(.03, "#f4eee6"), puff(.03, "#f4eee6")]
		"sad": return [drop(.024), drop(.024)]
		"sleepy": return [ball(.09, "#bfe3ec", true)]
		"think": return [ball(.028, "#fbf6e8"), ball(.036, "#fbf6e8"), ball(.045, "#fbf6e8"), star(.075, "#f2c14e")]
		"hooray":
			var l := []
			for i in 16:
				var b := BoxMesh.new()
				b.size = Vector3(.045, .028, .006)
				l.append(bit(b, ["#d8582c", "#f2c14e", "#1f5c57", "#f4b8b0", "#8fb7d9"][i % 5]))
			return l
		"clap": return [star(.04, "#f2c14e"), star(.032, "#f7e6b0"), star(.032, "#f4b8b0")]
	return []

static func pop(x: float, a: float, b: float) -> float: # grows a little too far, settles, shrinks away
	if x < a or x > b:
		return 0.
	var u := clampf((x - a) / .22, 0., 1.)
	return (1. + 1.7 * pow(u - 1., 3.) + 1.7 * .6 * pow(u - 1., 2.)) * (1. - smoothstep(b - .22, b, x))

## Places the signs for the moment u. `on` turns a place on the face into a place beside the body; `about` faces the camera.
static func place(k: String, l: Array, u: float, on: Callable, hands: Vector3, turn: Basis) -> void:
	var about := func(x: float, y: float, z := .1) -> Vector3: return turn * Vector3(x, 0, z) + Vector3(0, y, 0)
	for i in l.size():
		var n: Node3D = l[i]
		var s := 0.
		var at := Vector3.ZERO
		n.basis = turn
		match k:
			"joy":
				s = pop(u, .3 + i * .16, 1.75 + i * .1)
				at = about.call([.47, -.5, .46][i], [1.36, 1.24, 1.06][i] + .05 * u)
				n.basis = turn * Basis(Vector3.BACK, sin(u * 5. + i * 2.) * .25)
			"laugh":
				if i < 2:
					var o := fmod(u * 1.7 + i * .5, 1.)
					s = sin(o * PI) * float(u > .5 and u < 2.3)
					at = on.call(Vector3((.26 + .1 * o) * (1 - i * 2), 1.03 + .1 * o - .2 * o * o, .22))
				else:
					s = pop(u, .35, 1.5)
					at = about.call(.42, 1.36)
			"gasp":
				s = pop(u, .06, 1.35)
				at = about.call(.34, 1.4 + .05 * sin(clampf(u / .25, 0., 1.) * PI))
				n.basis = turn * Basis(Vector3.BACK, -.18)
			"shy", "angry":
				var o := fmod(u * (.75 if k == "shy" else 1.15) + i * (.33 if k == "shy" else .0), 1.)
				s = sin(o * PI) * smoothstep(.25, .5, u) * (1. - smoothstep(2.2, 2.5, u)) * (.7 + .5 * o)
				if k == "shy":
					at = about.call([-.2, .22, .02][i], 1.42 + .24 * o)
				else:
					at = about.call((.34 + .16 * o + .06 * (i / 2)) * (1 - (i % 2) * 2), 1.2 + .1 * o + .09 * (i / 2))
			"sad":
				var o := fmod(u * .8 + i * .5, 1.)
				s = smoothstep(0., .2, o) * (1. - smoothstep(.75, 1., o)) * float(u > .5 and u < 3.)
				at = on.call(Vector3(.17 * (1 - i * 2), .985 - .16 * o * o, .275 - .05 * o))
			"sleepy":
				var o := fposmod(u - .25, 1.)
				s = (.35 + .65 * smoothstep(0., .8, o)) * float(u > .5 and u < 3.3)
				at = on.call(Vector3(.028, .975, .285 + .075 * s))
			"think":
				if i < 3:
					s = pop(u, .5 + i * .3, 2.3)
					at = about.call(.24 + i * .1, 1.34 + i * .1)
				else:
					s = pop(u, 2.4, 3.4)
					at = about.call(-.36, 1.38)
			"hooray":
				var o := u - .5 - (i % 4) * .03
				var a := i * 2.4
				s = float(o > 0.) * (1. - smoothstep(1.0, 1.35, o))
				at = Vector3(cos(a), 0, sin(a)) * (.2 + .09 * (i % 3)) * (1. - exp(-o * 4.)) * 1.7 + Vector3(0, 1.5 + (1.5 + .2 * (i % 3)) * o - 1.75 * o * o, 0)
				n.basis = Basis.from_euler(Vector3(o * 7. + i, o * 5., i))
			"clap":
				var o := fposmod(clock / BEAT, 1.)
				s = sin(clampf(o / .55, 0., 1.) * PI) * smoothstep(.2, .4, u) * (1. - smoothstep(2.6, 2.8, u))
				at = hands + turn * Vector3([0., .16, -.16][i], [.17, .1, .1][i], .05) * (.7 + .8 * o)
		n.visible = s > .02
		if n.visible:
			n.scale = Vector3.ONE * s
			n.position = at
