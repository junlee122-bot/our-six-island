class_name Season extends RefCounted
## The year on the trees and on the ground. Worked out from the island's date alone, so nine computers agree without a word and nobody has to keep anything.
## What a tree is made of is baked beside it: `bake.gd -- season` writes godot/season/<kind>.res and litter.res.
## kind -> summer: two greens; autumn: three. The colours of spring are the tree's own.
const KINDS := {
	cherry = [["#6f9450", "#8fb062"], ["#b8452f", "#d4703a", "#e3a04c"]], # blossom, then leaf, then red
	birch = [["#8aa84a", "#a9c25c"], ["#d9a334", "#edc452", "#c98f2c"]],
	fresh = [["#6f9c44", "#8fb657"], ["#c8502f", "#dd7a3a", "#a93c2c"]],
	green = [["#587f40", "#789a4c"], ["#b06a2e", "#cf8d3e", "#96552a"]],
	lilac = [["#6e9150", "#8aa85e"], ["#c7a04a", "#a98244", "#d8ba62"]],
	giant = [["#6a9644", "#8db255"], ["#cf9338", "#e2b04a", "#b87632"]],
	magnolia = [["#6c9349", "#87a958"], ["#b98a3a", "#d3a84c", "#9c7035"]],
	willow = [["#86a94e", "#a3c062"], ["#d3b04a", "#e4c768", "#b99a3e"]],
	persimmon = [["#5f8340", "#7f9c48"], ["#c8812f", "#dba03a", "#b5602c"]], # its fruit stays on for the magpies
	apple = [["#587f40", "#7c9c4e"], ["#c99a3c", "#b5772f", "#dbb452"]],
}
const FLOWERS := ["flower", "daisy", "tulipA", "tulipB", "tulipC", "bedA", "bedB", "bedC", "lavender", "canola"]
var main: Node3D
var isle: Island
var was := {}
var day := -1
var told := Vector2(-1., -1.) # the snow on the island and in the gardens behind the rooms

## How far on the year is, from 1. on the first of January to just under 13.
static func part(d: Dictionary) -> float:
	return d.month + (d.day - 1.) / [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][d.month - 1]
## green: blossom and young leaf have become summer; turn: and then autumn; bare: how much has come down; litter: and lies there; dry: the grass.
static func stage(y: float) -> Dictionary:
	return {
		green = smoothstep(5.1, 6.1, y),
		turn = smoothstep(9.5, 11.1, y),
		bare = 1. - smoothstep(3., 3.95, y) if y < 5. else smoothstep(10.55, 12.15, y),
		litter = .42 * (1. - smoothstep(1., 2.6, y)) if y < 5. else smoothstep(10.2, 11.7, y) * (1. - .58 * smoothstep(11.95, 12.95, y)),
		dry = 1. - smoothstep(2.7, 4., y) if y < 5. else smoothstep(9.9, 11.8, y),
	}

const LAY := 840. # seconds of falling until it lies thick
const MELT := 10800. # and of none until the last patch is gone
## How much snow lies at an instant: what fell in the hours before, less what has melted since. Nobody has to have been here to see it fall.
## Whatever lay eight hours ago is forgotten by now, so there is no need to look back further.
static func snow(t: float) -> float:
	var n := floori(t / 3600.)
	var lay := 0.
	for h in range(n - 8, n + 1):
		var long := 3600. if h < n else t - n * 3600.
		lay = minf(1., lay + long / LAY) if Net.sky(h * 3600. + 1.)[1] == "snow" else maxf(0., lay - long / MELT)
	return lay

## As the ground shows it: patches for most of the way, and only the last of it a thick white blanket.
static func cover(lay: float) -> float:
	return lay * .4 if lay < .7 else lerpf(.28, 1., (lay - .7) / .3)

static func stuff(kind: String, k: String) -> String:
	return "grass" if kind == "grass" else "flowers" if kind in FLOWERS and k == "tuft" else "fruit" if kind == "apple" and k == "gloss" else k
static func mesh(kind: String) -> Mesh:
	var at := "res://season/%s.res" % kind
	return load(at) if KINDS.has(kind) and ResourceLoader.exists(at) else null
## The coat of one kind of tree, in the same stuff as every other.
static func coat(kind: String, m: ShaderMaterial) -> void:
	m.set_shader_parameter("k_tree", 1.)
	for i in 2:
		m.set_shader_parameter("sum_" + "ab"[i], Color(KINDS[kind][0][i]))
	for i in 3:
		m.set_shader_parameter("aut_" + "abc"[i], Color(KINDS[kind][1][i]))

func _init(m: Node3D) -> void:
	main = m
	isle = m.isle
	isle.season = self
	step(0.)
func step(_dt: float) -> void:
	var s: Atmosphere = main.sky
	s.lie = s.snow
	if main.net and main.net.url: # the same for everyone; a story's own snow falls on top of it
		s.lie = maxf(snow(main.net.now()), s.snow if s.scene_sky == "snow" else 0.)
	var d := Kst.day()
	if d != day:
		day = d
		was = stage(part(Kst.date(d)))
		for k in isle.mats:
			tell(isle.mats[k], k)
		for m in isle.copies:
			tell(m)
		told = Vector2(-1., -1.)
	var on := 0. if main.shop and main.shop.inside() and main.shop.id != "lens" else s.lie # the rooms are made of the same stuff
	if absf(on - told.x) > .002 or absf(s.lie - told.y) > .002 or on == 0. and told.x > 0. or s.lie == 0. and told.y > 0.:
		told = Vector2(on, s.lie)
		for k in isle.mats:
			_snow(isle.mats[k], k, on)
		for m in isle.copies:
			_snow(m, "", s.lie)
func _snow(m: Material, k: String, how: float) -> void:
	if m is ShaderMaterial: # what people wear and carry is moved about and never thick with it
		m.set_shader_parameter("lie", cover(how) * (.2 if k.begins_with("c_") else 1.))
## A material that came later is told where the year stands.
func tell(m: Material, k := "") -> void:
	if m is ShaderMaterial:
		for q in was:
			m.set_shader_parameter(q, was[q])
	_snow(m, k, told.x)
