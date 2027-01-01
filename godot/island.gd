class_name Island extends RefCounted
## Dresses the baked island: one material per kind of stuff.
const CLAY := preload("res://shaders/clay.gdshader")
const CLAY2 := preload("res://shaders/clay2.gdshader")
const SPEC := {
	clay = {k_puff = .02}, stone = {k_puff = .03, k_ground = 1., k_grain = 1.3, rough = .8}, gloss = {rough = .22, k_grain = .5}, metal = {rough = .34, metal = .55, k_grain = .5}, bell = {rough = .3, metal = .55, k_grain = .3},
	ware = {k_puff = .02, k_snow = 0., k_wet = 0., k_grain = .6, rough = .7}, # behind a shop window, or under its roof: it stays dry
	step = {k_puff = .03, k_ground = 1., k_grain = 1.2, rough = .8, k_thin = 1.}, # steps are ground: never seen through
	flowers = {two = 1, k_sway = .3, k_bury = .6, leaf = .3, k_thin = 1., k_gone = 1.}, fruit = {rough = .22, k_grain = .5, k_gone = 2.},
	paper = {k_glow = 1.35, k_snow = .3}, lamp = {k_glow = 4., k_snow = .4}, sign = {k_snow = .15, k_wet = .2, k_grain = .3, rough = .7},
	tree = {two = 1, k_sway = .012, rough = .75, leaf = .3}, grass = {two = 1, k_sway = .3, k_bury = .6, leaf = .3, k_thin = 1., k_dry = 1.}, tuft = {two = 1, k_sway = .3, k_bury = .6, leaf = .3, k_thin = 1.},
	c_wool = {rough = .95, k_puff = .0, k_grain = .5, k_snow = .5, sss = .3, k_thin = 1.}, gem = {rough = .1, k_grain = .3}, c_gloss = {rough = .3, k_grain = .3, k_thin = 1.}, c_gem = {rough = .08, k_grain = .2, sss = .5, k_thin = 1.}, # c_: what people wear and carry
	c_clay = {rough = .55, k_snow = .12, k_wet = .35, k_grain = .3, sss = .18, k_thin = 1.}, c_metal = {rough = .26, metal = .7, k_snow = .1, k_wet = .2, k_grain = .2, k_thin = 1.},
}
var info: Dictionary
var root: Node3D
var mats := {}
static var FEET := PackedVector4Array([Vector4(-14., -71.4, 2.2, 10.1), Vector4(-18.6, -53., 2.2, 5.8), Vector4(-20.3, -26.8, 2.4, 1.6)]) # where the falls come down
var tufts: Array[MultiMeshInstance3D] = []
var season: Season
var copies: Array[Material] = [] # the same stuffs in another light (garden.gd)

func _init() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://baked/land.json"))
	root = (load("res://baked/island.scn") as PackedScene).instantiate()
	dress(root)

func mat(key: String, t: Texture2D = null) -> Material:
	if t == null and mats.has(key):
		return mats[key]
	var m := ShaderMaterial.new()
	match key:
		"river", "lake", "sea", "basin":
			m.shader = preload("res://shaders/water.gdshader")
			m.set_shader_parameter("waves", preload("res://shaders/water.res"))
			var p: Dictionary = {
				river = {river = 1., along = 1., flow = .55, size = .8, chop = .2, clear = .95, deep = Color("#2c8d95"), shallow = Color("#86d3c4"), feet = FEET},
				lake = {river = 1., flow = .02, size = 1.1, chop = .11, clear = .8, deep = Color("#2a8593"), shallow = Color("#83cdbd"), feet = FEET},
				sea = {sea = 1., flow = .05, size = 1.6, chop = .17, clear = .58, deep = Color("#176a92"), shallow = Color("#46d2c6")},
				basin = {fall = 1., flow = .02, size = .5, chop = .12, clear = 1.3, deep = Color("#3d9ea3"), shallow = Color("#9adfd2")},
			}[key]
			for k in p:
				m.set_shader_parameter(k, p[k])
		"fall":
			m.shader = preload("res://shaders/fall.gdshader")
		"cascade":
			m.shader = preload("res://shaders/cascade.gdshader")
			m.set_shader_parameter("waves", preload("res://shaders/water.res"))
		"glass":
			m.shader = preload("res://shaders/glass.gdshader")
		"land":
			m.shader = preload("res://shaders/land.gdshader")
			m.set_shader_parameter("splat", load("res://baked/splat.res"))
			m.set_shader_parameter("half_size", Vector2(info.hx, info.hz))
			m.set_shader_parameter("fallen", load("res://season/litter.res"))
		_:
			var s: Dictionary = SPEC.get(key.get_slice(" ", 0), SPEC.clay)
			m.shader = CLAY2 if s.has("two") else CLAY
			for k in s:
				if k != "two":
					m.set_shader_parameter(k, s[k])
			if s.has("k_ground"):
				m.set_shader_parameter("fallen", load("res://season/litter.res"))
			if t:
				m.set_shader_parameter("use_tex", true)
				m.set_shader_parameter("tex", t)
			if key.begins_with("tree "):
				Season.coat(key.get_slice(" ", 1), m)
	if t == null:
		mats[key] = m
		if season:
			season.tell(m, key)
	return m

func dress(n: Node, person := false) -> void:
	if n is GeometryInstance3D and n.has_meta("k"):
		var g := n as GeometryInstance3D
		var k: String = g.get_meta("k")
		if person:
			if not k in ["face", "cape", "glass"]:
				g.material_override = mat("c_" + k)
			g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		else:
			var kind: String = g.get_meta("n") if g.has_meta("n") else ""
			var own := Season.mesh(kind) if k == "tree" else null
			if own: # a tree that knows the year
				if g is MultiMeshInstance3D:
					g.multimesh.mesh = own
				elif g is MeshInstance3D:
					g.mesh = own
			g.material_override = mat(k, g.get_meta("t")) if k == "sign" else mat("tree " + kind if own else Season.stuff(kind, k))
			var still := k in ["land", "clay", "stone", "step", "paper", "lamp", "gloss", "metal", "ware"]
			g.gi_mode = GeometryInstance3D.GI_MODE_STATIC if still or k == "tree" else GeometryInstance3D.GI_MODE_DISABLED
			if k in ["river", "lake", "sea", "basin", "fall", "cascade", "sign", "glass", "tuft"]:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if k == "tree" or k == "tuft":
				g.layers = 2
			if k == "tuft":
				g.visibility_range_end = 420. if kind.begins_with("bed") or kind in ["lavender", "canola"] else 46.
				g.visibility_range_end_margin = 6.
				g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
				if kind == "grass":
					tufts.append(g)
			elif kind in ["pebble", "lily", "reed", "bench", "crates", "barrel", "mailbox", "fence"]:
				g.visibility_range_end = 95.
	for c in n.get_children():
		dress(c, person)
