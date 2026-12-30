class_name Everything extends Node
## A walk through a little of everything, for the checks that shut the game afterwards. Never part of playing:
## godot-forge/release/exit.mjs hangs it beside a finished build (as an autoload in override.cfg) and sees how that build ends.
func _ready() -> void:
	for i in 5:
		await get_tree().process_frame
	var m = get_tree().current_scene
	await play(m)
	print("played")
	if OS.get_environment("MOSHI_EXIT") == "cross": # the window's own
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	else:
		m.bye()
static func play(m: Node3D) -> void:
	var tree: SceneTree = m.get_tree()
	m.G.wait = 1e6
	m.begin()
	for id in ["salon", "bakery", "museum", "tavern", "post", m.homes.my_home()]:
		if not m.shop.mats.has(id):
			continue
		if id.begins_with("home"):
			m.shop.lay_floor(id)
		m.go(m.shop.mats[id])
		for i in 8:
			m.tick(.05)
		await tree.process_frame
	m.go(Vector2(1., 6.5))
	for mode in ["bag", "folk", "mail", "wardrobe", "store", "furniture", "salon"]:
		m.open_book(mode)
		m.tick(.05)
		await tree.process_frame
		if m.book.visible:
			m.book.close()
		m.tick(.05)
	for f in ["dowon", "minjae"]: # two friends from other computers come and go
		var q := Mate.new(m, f)
		q.see({"at": {"p": [2., 2.4, 6., 0., 1.], "s": Time.get_ticks_msec()}, "as": {"act": "eat", "food": "broth"}, "wear": {"top": "hohyeon"}})
		m.net.mates[f] = q
		m.tick(.05)
	m.net._gone("dowon")
	for k in ["bun", "loaf", "broth"]:
		m.P.fig.serve(k)
		m.P.act = "eat"
		m.tick(.05)
	m.stop()
	m.P.fig.hold_cup(true)
	m.P.fig.take("hammer")
	m.feel("laugh")
	for w in [["night", "clear"], ["day", "rain"], ["dusk", "snow"], ["day", "clear"]]:
		m.choose(w[0], w[1], true)
		m.tick(.05)
	m.story.arrival.begin()
	for i in 30:
		m.tick(.05)
	m.story.stop()
	m.go(Story.HOME + Vector2(.9, .9))
	m.talk_to(m.story.mongeul())
	m.next_line()
	m.end_talk()
	m.title.open()
	m.tick(.05)
	await tree.process_frame
	m.title.home()
	for i in 6:
		m.tick(.05)
	await tree.process_frame
