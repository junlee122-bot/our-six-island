extends SceneTree
## Plays through a little of everything and shuts the game: nothing may be left lying about, or a release build crashes on its way out.
##   godot --headless --path godot --script check_exit.gd      the release build itself is tried by godot-forge/release/exit.mjs
var bad := 0
func ok(what: String, yes: bool) -> void:
	bad += int(not yes)
	print("  ok   " if yes else "PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var m := Node3D.new()
	var sc := GDScript.new() # in a folder of its own: the real book is not touched
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://check_exit"))
	sc.source_code = "extends \"res://main.gd\"\nfunc book_at() -> String: return \"user://check_exit/island.json\"\n"
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	await process_frame
	await Everything.play(m)
	var l := {}
	for id in Node.get_orphan_node_ids():
		var n = instance_from_id(id)
		while n.get_parent():
			n = n.get_parent()
		l["%s %s" % [n.get_class(), n.name]] = l.get("%s %s" % [n.get_class(), n.name], 0) + 1
	print("not shown before the end: ", l)
	m.queue_free()
	for i in 4:
		await process_frame
	var left := Node.get_orphan_node_ids().map(func(id): return "%s %s" % [instance_from_id(id).get_class(), instance_from_id(id).name])
	ok("nothing is left lying about: %d %s" % [left.size(), left.slice(0, 12)], left.is_empty())
	print("problems ", bad)
	quit(1 if bad else 0)
