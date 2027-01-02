extends SceneTree
## Called by moshi-server/chat_walk.mjs with a loopback Worker, three real headless clients, no saved pages.
var m: Node3D
var dir := ""
var who := ""
var deadline := 0
var failures := 0
var active := false
const PEOPLE := ["minjae", "dowon", "chaerin"]
func ok(test: bool, what: String) -> void:
	if not test:
		failures += 1
		print("CHAT failed ", what)
func _init() -> void:
	_go.call_deferred()
func _process(_dt: float) -> bool:
	if active:
		m.net.step(minf(.05, _dt))
		m.hud.talk_step(_dt)
	if deadline and Time.get_ticks_msec() > deadline:
		print("CHAT failed at timeout")
		quit(1)
	return false
func mark(k: String) -> void:
	var f := FileAccess.open(dir.path_join(who + "." + k), FileAccess.WRITE)
	f.store_string("ok")
	f.close()
func wait_for(file: String) -> void:
	while not FileAccess.file_exists(dir.path_join(file)):
		await process_frame
func barrier(k: String) -> void:
	mark(k)
	for id in PEOPLE:
		await wait_for(id + "." + k)
func _go() -> void:
	var url := OS.get_environment("MOSHI_URL")
	who = OS.get_environment("MOSHI_AS")
	dir = OS.get_environment("MOSHI_BARRIER")
	if DisplayServer.get_name() != "headless" or not url.begins_with("http://127.0.0.1:") or not url.get_slice(":", 2).is_valid_int() or not who in PEOPLE or dir.is_empty() or not dir.get_file().begins_with("moshi-chat-check-"):
		quit(2)
		return
	deadline = Time.get_ticks_msec() + 90000
	seed(130)
	Engine.max_fps = 30
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false) # actors stand still at fixed positions while the actual net and HUD tick
	await process_frame
	await process_frame
	m.begin()
	m.title.visible = false
	m.become(who)
	m.story.stop()
	m.c.o = 0.
	m.c.wide = false
	m.G.wait = 1e6
	m.go({"minjae":Vector2(1.,5.4), "dowon":Vector2(3.,6.), "chaerin":Vector2(13.4,36.8)}[who])
	var n: Net = m.net
	n.key = OS.get_environment("MOSHI_KEY")
	n.url = url
	m.hud.alone(false)
	var c = n.chat
	c.mount(n)
	# Finish the change of clothes before making any other players.
	await process_frame
	await process_frame
	# Also exercise a late join with the other two friends already present.
	if OS.get_environment("MOSHI_CHAT_STAGGER") == "1":
		await create_timer(1.5 * PEOPLE.find(who) + .1).timeout
	n.walk()
	active = true
	while not n.on() or not c.ready or n.mates.size() != 2 or c.sent_room != "world" or n.mates.values().any(func(q): return not q.here):
		await process_frame
	print("CHAT ready")
	await wait_for("ready")
	await create_timer(.55).timeout
	if who == "minjae":
		m.hud.write()
		m.hud.line_in.text = "안녕~"
		m.hud.line_in.text_changed.emit("안녕~")
		while not c.announced:
			await process_frame
		mark("typing")
	await wait_for("minjae.typing")
	await create_timer(.55).timeout
	if who != "minjae":
		ok(m.hud.sheets.has("minjae") == (who == "dowon"), "typing range")
	await barrier("typed")
	if who == "minjae":
		m.hud.line_in.text_submitted.emit("안녕~")
	if who != "chaerin":
		while c.log_lines.size() < 1:
			await process_frame
		ok(m.hud.sheets.has("minjae") and m.hud.sheets.minjae.text == "안녕~", "near bubble")
		ok(m.hud.talk_log.get_child(0).text == "민재  안녕~", "legacy fixture")
		ok(m.hud.typing() == false, "close composer")
	else:
		await create_timer(.8).timeout
		ok(c.log_lines.is_empty() and not m.hud.sheets.has("minjae"), "distant friend")
	await barrier("near")
	if who == "chaerin":
		c.switch("whisper", "dowon")
		n.say("우리 둘만")
	if who != "minjae":
		while not "\n".join(c.log_lines).contains("우리 둘만"):
			await process_frame
		ok(not m.hud.sheets.has("chaerin"), "no whisper bubble")
		ok(not m.hud.talk_log.get_children().any(func(l): return l.text.contains("우리 둘만")), "private HUD")
		ok(c.preview_caption() == "", "no private caption")
	else:
		await create_timer(.8).timeout
		ok(not "\n".join(c.log_lines).contains("우리 둘만"), "third client excluded")
	await barrier("private")
	if who == "dowon":
		c.switch("island", "")
		n.say("다같이 회관으로")
	while not "\n".join(c.log_lines).contains("다같이 회관으로"):
		await process_frame
	ok(c.log_lines.size() == (3 if who == "dowon" else 2), "exact deliveries")
	ok(not m.hud.sheets.has("dowon"), "island log only")
	await barrier("island")
	active = false
	n.leave()
	await process_frame
	await process_frame
	ok(c.log_lines.is_empty() and c.preview_caption().is_empty() and not c.ready, "session cleared")
	if failures == 0:
		print("CHAT passed")
	quit(1 if failures else 0)
