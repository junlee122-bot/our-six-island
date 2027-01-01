extends SceneTree
## The shape of the island has not moved by itself: every trunk and rock where it was, and the five places for the persimmon still have room for two and a way out.
## A tint drawn in the middle of the island's one row of dice once moved hundreds of trees (handover 127). When something is built on purpose, set the two numbers anew here.
##   godot --headless --path godot --script check_land.gd
const SOLIDS := 4047
const STEPS := 247
var bad := 0
var asked := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func ways(p: Vector2) -> Array: # how far one gets in sixteen directions
	return range(16).map(func(i):
		var q := p
		for k in 60:
			q = Place.slide(q, q + Vector2.from_angle(i * TAU / 16.) * .05, Place.walk_y(q.x, q.y), .22)
		return q.distance_to(p))
func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://baked/land.json"))
	Place.setup(d)
	ok("%d trunks, rocks and walls, as before (%d)" % [d.solids.size(), SOLIDS], d.solids.size() == SOLIDS)
	ok("%d steps, as before (%d)" % [d.steps.size(), STEPS], d.steps.size() == STEPS)
	for at: Vector2 in Seeds.TREE:
		ok("the seed has room at %s" % at, Place.stand(at, .7))
		Place.put_solid("persimmon", [at.x, at.y, .16, 0., 0.])
		var p := at + Vector2(-.1, 1.15)
		for q in [p, p + Vector2(.62, 0.), p + Vector2(1.18, 0.)]:
			ok("%s: somebody stands at %s" % [at, q], Place.stand(q))
		ok("%s: and all sixteen ways are open: %s" % [at, ways(p)], ways(p).min() > .2 and ways(p).max() > 2.)
		Place.drop_solid("persimmon")
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
