extends Control
## The very first screen: small, and never changed by what it fetches. It asks what is new, fetches it, looks it through, lays it over the game,
## and only then is anything of the game itself read. Without an answer the game that is here is played. Never touches a save.
const Patch := preload("res://boot/patch.gd")
const Alone := preload("res://boot/alone.gd")
const MAIN := "res://main.tscn"
const CREAM := Color("#fbf4e4")
const INK := Color("#4a3a2c")
const TEAL := Color("#1f5c57")
var p := Patch.new()
var using := {} # the list this game will be played with
var head := "모시모시 섬"
var line := ""
var part := -1. # how much of it has come
var t := 0.
var keys := VBoxContainer.new()
var sign_: Font = load("res://fonts/YeonSung.ttf")
var body: Font = load("res://fonts/GothicA1-Bold.ttf")
signal picked(k: String)

func _ready() -> void:
	get_window().title = "범타듀밸리2" # on the Mac the files inside are called otherwise (godot-forge/release/build.mjs)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT) # not the anchors alone: those keep the size it had, and that is nothing
	keys.set_anchors_and_offsets_preset(PRESET_CENTER)
	keys.grow_horizontal = GROW_DIRECTION_BOTH
	keys.offset_top = 190
	keys.add_theme_constant_override("separation", 12)
	add_child(keys)
	get_tree().auto_accept_quit = true
	if DisplayServer.get_name() != "headless" or OS.get_environment("MOSHI_BOOT") == "ask":
		var one := Alone.new()
		get_tree().root.add_child.call_deferred(one)
		await get_tree().process_frame
		if await one.hold() == "busy":
			head = "게임이 이미 켜져 있어요"
			line = "두 번 켜면 기록이 서로 덮일 수 있어요. 켜져 있는 창에서 이어서 놀아 주세요."
			_offer([["끝내기", "bye"]])
			await picked
			get_tree().quit()
			return
	if p.able() and (DisplayServer.get_name() != "headless" or OS.get_environment("MOSHI_BOOT") == "ask"):
		await _news()
	var how := p.lay(using)
	if how == "unwritten": # nothing of it lies there yet: this computer writes nothing down just now, so what is known to be good is played, once and quietly
		using = p.proven()
		how = p.lay(using)
	if how != "":
		_again()
		return
	_play()

func _news() -> void:
	using = p.pick()
	line = "섬의 새 소식을 확인하고 있어요"
	var o: Dictionary = await p.ask(self, 5.)
	if not o.ok or not p.new_to_us(o, using.get("id", "")):
		return
	head = "섬에 새 소식이 왔어요"
	line = o.list.news if o.list.news else "새로 바뀐 것을 받고 있어요"
	part = 0.
	p.went.connect(_went)
	_offer([["지금 판으로 먼저 들어가기", "later"]])
	var later := func(_k): p.stopped = true
	picked.connect(later, CONNECT_ONE_SHOT)
	var why: String = await p.fetch(self, o.list)
	if picked.is_connected(later):
		picked.disconnect(later)
	_offer([])
	part = -1.
	if why == "" and p.ready_(o):
		using = o
	else:
		p.said = why
		if why == "": # all here, but nothing could be written down about it
			why = "file"
		if why in ["content", "size", "room", "file"]: # said aloud; the game that is here is whole
			head = "새 소식을 다 받지 못했어요"
			line = {room = "저장 공간이 모자라요. 자리를 비우면 다음에 다시 받아요.", file = "받은 파일을 마무리하지 못했어요. 지금 판으로 들어가고, 다음에 켤 때 이어서 할게요."}.get(why, "받은 것이 온전하지 않아서 쓰지 않았어요. 다음에 다시 받아요.")
			_offer([["지금 판으로 들어가기", "go"]])
			get_tree().create_timer(6.).timeout.connect(func(): picked.emit("go"), CONNECT_ONE_SHOT) # read or not, nobody is kept waiting at the door
			await picked
			_offer([])
func _went(done: int, of: int) -> void:
	part = float(done) / maxf(1., of)
	size_ = "%.1f / %.1f MB" % [done / 1048576., of / 1048576.]
	queue_redraw()
var size_ := ""
func _play() -> void:
	head = "모시모시 섬"
	line = "섬을 펼치고 있어요"
	queue_redraw()
	Engine.set_meta("patch", {p = p, now = using})
	for i in 3 if DisplayServer.get_name() != "headless" else 1:
		await get_tree().process_frame
	var g: Script = load("res://main.gd") if ResourceLoader.exists("res://main.gd") else null
	var s: PackedScene = load(MAIN) if g and g.can_instantiate() else null
	if s == null: # what was laid over it does not hold: the count goes on, and the next start knows
		_again()
		return
	get_tree().change_scene_to_packed(s)
## This process is of no use any more. A new one begins by itself; it is told nothing, for it finds everything written down.
func _again() -> void:
	if not p.fell(using): # it has been tried, or it could not even be written down: no more doors that open and shut by themselves
		head = "섬을 펼치지 못했어요"
		line = "기록은 그대로 있어요. 게임을 끄고 한 번만 다시 켜 주세요. 또 이러면 보내 준 친구에게 알려 주세요."
		part = -1.
		_offer([["끝내기", "bye"]])
		if DisplayServer.get_name() != "headless":
			await picked
		get_tree().quit()
		return
	OS.set_restart_on_exit(true, PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://")]) if OS.has_feature("editor") else PackedStringArray()) # the checks have to find their way back
	get_tree().quit()
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		p.excuse()

func _offer(l: Array) -> void:
	for c in keys.get_children():
		keys.remove_child(c)
		c.queue_free()
	for q in l:
		var b := Button.new()
		b.text = q[0]
		b.custom_minimum_size = Vector2(380, 56)
		b.add_theme_font_override("font", body)
		b.add_theme_font_size_override("font_size", 21)
		for k in ["normal", "hover", "pressed", "focus"]:
			var st := StyleBoxFlat.new()
			st.bg_color = TEAL if k == "normal" else TEAL.lightened(.12)
			st.set_corner_radius_all(28)
			b.add_theme_stylebox_override(k, st)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, Color.WHITE)
		b.pressed.connect(func(): picked.emit(q[1]))
		keys.add_child(b)
	queue_redraw()
func _process(dt: float) -> void:
	t += dt
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), CREAM)
	var c := size * .5
	var bob := sin(t * 1.6) * 6.
	# a letter on a small boat, coming over
	var at := c + Vector2(0, -120 + bob)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-92, 34), at + Vector2(92, 34), at + Vector2(66, 66), at + Vector2(-66, 66)]), Color("#c0713e"))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-98, 28), at + Vector2(98, 28), at + Vector2(92, 38), at + Vector2(-92, 38)]), Color("#fff7da"))
	draw_set_transform(at + Vector2(0, -18), -.09 + sin(t * 1.1) * .03)
	draw_rect(Rect2(-56, -36, 112, 74), Color("#fffdf2"))
	draw_rect(Rect2(-56, -36, 112, 74), Color("#c99a62"), false, 3.)
	draw_polyline(PackedVector2Array([Vector2(-55, -34), Vector2(0, 8), Vector2(55, -34)]), Color("#c99a62"), 3., true)
	draw_circle(Vector2(0, 8), 12., Color("#d97752"))
	draw_set_transform(Vector2.ZERO)
	for i in 5:
		var x := c.x - 220. + i * 110. + fposmod(t * 14. + i * 37., 60.) - 30.
		draw_arc(Vector2(x, c.y - 40. + (i % 2) * 12.), 26., .35, PI - .35, 12, Color("#7fb5c0"), 4., true)
	_words(sign_, head, c.y + 40., 44, INK)
	_words(body, line, c.y + 92., 21, INK.lightened(.25))
	if part >= 0.:
		var w := 460.
		var r := Rect2(c.x - w * .5, c.y + 122., w, 16.)
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(8)
		s.bg_color = Color("#e6d8b8")
		draw_style_box(s, r)
		s = s.duplicate()
		s.bg_color = Color("#2b8c84")
		draw_style_box(s, Rect2(r.position, Vector2(maxf(16., w * part), 16.)))
		_words(body, "%s   %d%%" % [size_, int(part * 100.)], c.y + 164., 17, INK.lightened(.35))
func _words(f: Font, s: String, y: float, px: int, col: Color) -> void:
	draw_string(f, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, col)
