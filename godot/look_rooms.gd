extends SceneTree
## godot --path godot --script look_rooms.gd -- <out folder> [room ...] : one picture of each shop from the inside
const EYE := [0., 6.3, 11.4, 0., 1.0, -.75]
const SHOTS := { # who stands where; who sits on which seat
	lamps = {who = {keeper = "thresh", two = "minseo"}, sit = [["seungjun", 0]]},
	clothes = {who = {keeper = "makima", gwen = "gwen", one = "dowon"}, sit = [["minseo", 0]]},
	bakery = {who = {himmel = "himmel", one = "minjae"}, sit = [["hohyeon", 0], ["seungjun", 1], ["frieren", 3]], floor = [["gangjae", -2.9, 1.7, .5, "out"]]},
	post = {who = {keeper = "jjajang"}, sit = [["dowon", 0]]},
	antique = {who = {keeper = "muzan"}, sit = [["minseo", 0]]},
	tavern = {who = {keeper = "shanks"}, sit = [["seungjun", 0], ["gangjae", 1]]},
	harbor = {who = {keeper = "lux"}, sit = [["hohyeon", 0]]},
	seed = {who = {keeper = "nasera"}, sit = [["hohyeon", 0]]},
	wood = {who = {keeper = "valkyrie"}, sit = []},
	tea = {who = {keeper = "charong"}, sit = [["minseo", 0], ["jaemin", 1]]},
	museum = {who = {keeper = "beatrice"}, sit = []},
	realty = {who = {keeper = "hyungman", second = "bongmison"}, sit = [["jaemin", 0]]},
}
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	_go.call_deferred(a[0], Array(a).slice(1))

func _go(out: String, only: Array) -> void:
	var isle := Island.new()
	for k in {g_snow = 0., g_wet = 0., g_rain = 0., g_glow = .25, g_lit = 1., g_cut = 0.}:
		RenderingServer.global_shader_parameter_set(k, {g_snow = 0., g_wet = 0., g_rain = 0., g_glow = .25, g_lit = 1., g_cut = 0.}[k])
	Goods.isle = isle
	var cam := Camera3D.new()
	cam.fov = 34.
	root.add_child(cam)
	for id in SHOTS:
		if only and not id in only:
			continue
		var figs := []
		var props0 := (load("res://people/me.scn") as PackedScene).instantiate()
		isle.dress(props0, true)
		Figure.friend("seungjun", props0) # opens the wardrobe
		var room := Room.new(id, isle)
		root.add_child(room)
		cam.environment = room.env
		var seats: Array = room.info.seats
		for p in SHOTS[id].who:
			var q: Array = room.info.places[p]
			figs.append([_person(isle, room, SHOTS[id].who[p], Vector3(q[0], q[3] if q.size() > 3 else (.21 if id == "clothes" and p == "one" else .02), q[1]), q[2]), "idle"])
		for p in SHOTS[id].sit:
			var q: Array = seats[p[1]]
			var f := _person(isle, room, p[0], Vector3(q[0], q[4] + .02, q[1]), q[2])
			f.pose = "chair"
			f.seat = q[3]
			figs.append([f, "sit"])
		for p in SHOTS[id].get("floor", []):
			var f := _person(isle, room, p[0], Vector3(p[1], .04, p[2]), p[3])
			f.pose = p[4]
			figs.append([f, "sit"])
		var c := EYE
		cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]))
		room.watch(cam)
		room.near(Vector2(0, -2.), true, 9.)
		for i in 24:
			room.stir(.05)
			for f in figs:
				f[0].update(.05, 0., f[1], 0., .02, 0.)
			if i > 20: # time passes, only the last few are drawn
				await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/room-%s.png" % [out, id])
		print("room ", id, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		room.queue_free()
		await process_frame
	quit()

func _person(isle: Island, room: Room, who: String, at: Vector3, a: float) -> Figure:
	var props := (load("res://people/me.scn") as PackedScene).instantiate()
	isle.dress(props, true)
	var f := Figure.friend(who, props)
	f.root.position = at
	f.root.rotation.y = a
	for n in f.parts:
		f.parts[n].visible = false
	room.add_child(f.root)
	return f
