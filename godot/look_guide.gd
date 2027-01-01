extends SceneTree
## The pictures of the friends' guide (godot-forge/guide), out of the game as it is. It needs a window and a graphics card, or a stand-in for one.
##   godot --path godot --resolution 1600x900 --script look_guide.gd -- <out folder> <door|look|boat|home|near|fish|map>
## Then: node godot-forge/guide/pics.mjs <out folder>. It plays in a folder of its own and never touches the real book.
var dir := ""
var out := ""
var m: Node3D
func _init() -> void:
	_go.call_deferred(OS.get_cmdline_user_args())
func secs(s: float) -> void: # time passes, nothing is drawn
	for i in int(s / .033):
		m.tick(.033)
func shot(n: String) -> void:
	m.hud.hint.visible = false
	m.hud.toast.visible = false
	for i in 4: # a few are drawn first: light and shadow settle
		m.tick(.033)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("taken ", n, " ", m.P.p, " ", m.hud.act.text if m.hud.act.visible else "")
func wipe() -> void:
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/" + f))
## Somebody who has never been here, as far as the press on "go in".
func fresh(who: String) -> void:
	m.title.open()
	m.become(who)
	m.choose("day", "clear", true)
	m.title.enter()
func off() -> void: # just as they are, and away
	m.title.boarding.t = 1.
	var e := InputEventKey.new()
	e.physical_keycode = KEY_ENTER
	e.pressed = true
	m.title.boarding.input(e)
func until_boat() -> void:
	for i in 900:
		if m.story.arrival.stage == "boat":
			return
		m.tick(.033)
func stand(who: String, at: Vector2, a: float, yaw: float, zoom: float) -> void:
	m.begin()
	m.become(who)
	m.choose("day", "clear", true)
	for i in 2: # the second time after a while: the words of the morning are gone, and nobody was pushed aside
		m.go(at)
		m.P.a = a
		m.P.want = a
		m.c.yaw = yaw
		m.c.pitch = .32
		m.c.zoom = zoom
		m.c.dist = zoom
		secs([8., .6][i])
func _go(a: PackedStringArray) -> void:
	out = a[0]
	dir = "user://look_guide_" + a[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	wipe()
	m = Node3D.new()
	var sc := GDScript.new() # outside, it is a game that keeps nothing and starts on the island; otherwise a friend's own
	sc.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return %s\nfunc book_at() -> String: return \"%s/island.json\"\nfunc _process(_d): pass\n" % ["false" if a[1] in ["near", "fish", "map"] else "true", dir]
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	await process_frame
	m.auto = false
	m.quality(0)
	match a[1]:
		"door":
			m.title.open()
			m.net.url = "https://island.invalid" # nobody is asked; only the first page looks as it does for a friend
			m.title.go("code")
			m.net.url = "" # with an address the sky is that of the clock
			m.choose("day", "clear", true)
			secs(3.)
			await shot("code")
		"look":
			fresh("seungjun")
			secs(1.5)
			await shot("look")
			off()
			secs(5.2)
			await shot("quay")
		"boat":
			fresh("seungjun")
			off()
			until_boat()
			m.hud.visible = false
			secs(1.9)
			await shot("sail")
		"home":
			m.title.open()
			m.become("chaerin")
			m.purse.mine().first = "plain" # the boat is long behind
			m.choose("day", "clear", true)
			m.title.enter()
			m.story.arrival._note(4)
			m.story.arrival._end()
			m.title.home()
			secs(.4)
			for i in 6: # the cream lifts once something has been drawn
				m.tick(.033)
				await process_frame
			secs(7.6)
			await shot("wake")
		"near":
			stand("minseo", Vector2(-69.8, 29.5), .7 + PI, 1.3, 6.) # before 몽글 at the ranch
			m.talk()
			secs(3.)
			await shot("talk")
		"fish":
			stand("dowon", Vector2(60., -27.), 0., 2.4, 6.5)
			m.doing("act")
			secs(1.8)
			await shot("fish")
		"map":
			stand("dowon", Vector2(1., 7.), 2.6, .35, 9.)
			await shot("plaza")
			m.look_wide()
			secs(4.)
			await shot("map")
	wipe()
	quit()
