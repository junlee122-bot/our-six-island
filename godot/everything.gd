class_name Everything extends Node
## A walk through a little of everything, for the checks that shut the game afterwards. Never part of playing:
## godot-forge/release/exit.mjs hangs it beside a finished build (as an autoload in override.cfg) and sees how that build ends.
func _ready() -> void:
	for i in 5:
		await get_tree().process_frame
	while get_tree().current_scene == null or not get_tree().current_scene.has_method("begin"): # the first screen comes before the game
		await get_tree().process_frame
	for i in 5:
		await get_tree().process_frame
	var m = get_tree().current_scene
	if OS.get_environment("MOSHI_FACTS"):
		await parcel(m)
		return
	await play(m)
	print("played")
	if OS.get_environment("MOSHI_EXIT") == "cross": # the window's own
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	else:
		m.bye()
## For godot-forge/release/rehearse.mjs, which looks at a finished game while it fetches a parcel: it writes down what this game is made of. Asked to
## stay (MOSHI_STAY: the number to become), it plays on, says yes to the card as a friend would, and begins anew by itself; the next one writes too.
func parcel(m: Node3D) -> void:
	var tree := get_tree()
	var stay := int(OS.get_environment("MOSHI_STAY"))
	var card := OS.get_environment("MOSHI_LETTER")
	if m.net.key:
		m.title._knock()
		await _until(func(): return not m.title.visible, 90.)
	elif card:
		m.title.go("code")
		m.title.code.text = card
		m.title._enter_code()
		await _until(func():
			if m.title.step == "look": # how to look comes before the first boat; here it stays as it is
				if m.title.boarding.page == "leave": # and the crossing is not waited for
					m.title.boarding.quay.hurry()
				else:
					m.title.boarding.go({})
			return m.net.key and not m.title.visible, 90.)
	if not m.started or m.title.visible:
		m.begin()
	m.story.stop()
	if m.net.key and m.net.state == "": # the boat was sent away before it had landed
		m.net.walk()
	m.shop.going = {} # nor on the way to bed
	m.go(Vector2(17., -6.6))
	m.face(m.P, Vector2(17.9, -8.35))
	if OS.get_environment("MOSHI_MARK"): # something of one's own, to see that it is still there afterwards
		m.purse.mine().beom += 7
	m.keep()
	for i in 90:
		await tree.process_frame
	var shot := OS.get_environment("MOSHI_SHOT")
	if shot:
		m.hud.root.visible = false
		await tree.process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s-%d.png" % [shot, Renew.seq()])
		m.hud.root.visible = true
	_fact({at = "stands", seq = Renew.seq(), show = Renew.shown(), things = m.news.things.map(func(q): return q.name), stamps = m.news.tells("stamps", ["as it was"])[0], who = m.me.who, key = m.net.key != "", state = m.net.state, beom = m.purse.mine().beom, args = OS.get_cmdline_user_args().size(), kept = m.kept()})
	if OS.get_environment("MOSHI_MEET"): # somebody else is coming
		if await _until(func(): return m.net.mates.size() > 0, float(OS.get_environment("MOSHI_MEET"))):
			_fact({at = "met", seq = Renew.seq(), who = m.me.who, mates = m.net.mates.keys()})
			await tree.create_timer(12.).timeout
	if stay <= Renew.seq():
		m.bye()
		return
	var n := [0]
	if await _until(func():
		n[0] += 1
		if n[0] % 60 == 1:
			m.renew.t = Renew.EVERY + 1.
		return m.renew.card.visible, 600.):
		if shot:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot + "-card.png")
		_fact({at = "card", seq = Renew.seq(), news = m.renew.ready_.list.news})
		m.renew.begin()
		if await _until(func(): return m.renew.why != "", 120.):
			_fact({at = "stayed", why = m.renew.why})
	m.bye()
## By the clock and not by the picture: without a window there are thousands of pictures a second, and without a graphics card there is hardly one.
func _until(f: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		await get_tree().process_frame
	return false
func _fact(d: Dictionary) -> void:
	var at := OS.get_environment("MOSHI_FACTS")
	var f := FileAccess.open(at, FileAccess.READ_WRITE) if FileAccess.file_exists(at) else FileAccess.open(at, FileAccess.WRITE)
	f.seek_end()
	f.store_line(JSON.stringify(d))
	f.close()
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
	for mode in ["bag", "fish", "folk", "mail", "stamps", "diary", "hall", "wardrobe", "store", "furniture", "salon"]:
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
