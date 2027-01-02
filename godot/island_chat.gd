extends RefCounted
## One session only. No chat text in the save, the album data, or the NPC model.
const SCOPE := {near = "가까이", island = "섬 전체", whisper = "귓속말"}
const TINT := {near = Hud.TEAL, island = Color("#b0702a"), whisper = Color("#8a4a63")} # who will hear it is seen while it is being written
const WHY := {invalid = "보낼 수 없는 말이에요.", repeat = "이미 보낸 말이에요.", slow = "한 박자 쉬고 다시 말해 주세요.", away = "자리를 옮기는 중이에요. 도착하면 다시 말해 주세요.", unavailable = "친구가 섬을 떠났어요.", upgrade = "두 사람 모두 새 판이어야 해요.", alone = "근처에 듣는 친구가 없어요."}
const FACES := {laugh = "laugh", sad = "sad", wow = "gasp", thanks = "joy", wave = "joy", question = "think", sleep = "sleepy", heart = "shy"}
const LIMIT := 80
const KEEP := 60
const REPLIES := "res://words/chat_replies.json"

var talk := .3 # how often a neighbour who noticed also says something; otherwise the look on their face is all
var net: Node
var main: Node
var h: CanvasLayer
var ready := false
var scope := "island"
var to := ""
var counter := 0
var waiting := {}
var log_lines: Array[String] = []
var last_public := ""
var last_time := -100000
var announced := false
var pulse := 0.
var last_input := 0
var bar: HBoxContainer
var targets: HBoxContainer
var scroll: ScrollContainer
var page: VBoxContainer
var expanded := false
var replies := {}
var next_reply := 0
var turns := {}
var seen := {}
var group_wait := {}
var echo: Label
var witness := ""
var luck := RandomNumberGenerator.new()
var echo_end := 0
var sent_room := ""

static func tone(raw: String) -> String:
	# Whole phrases only. "안녕 못 했어", "사랑해라고 말했어" and quotations stay neutral.
	var s := raw.strip_edges()
	if s.is_empty():
		return ""
	if s.length() >= 2 and s.replace("?", "") == "":
		return "question"
	s = s.rstrip("~!.！…♡♥ ").strip_edges()
	if s.length() >= 2:
		if s.replace("ㅋ", "").replace("ㅎ", "") == "":
			return "laugh"
		if s.replace("ㅠ", "").replace("ㅜ", "") == "":
			return "sad"
	return {"헐":"wow", "우와":"wow", "고마워":"thanks", "고마워요":"thanks", "감사합니다":"thanks",
		"안녕":"wave", "안녕하세요":"wave", "졸려":"sleep", "졸려요":"sleep", "사랑해":"heart", "사랑해요":"heart"}.get(s, "")

func mount(n: Node) -> void:
	net = n
	main = n.main
	h = main.hud
	if FileAccess.file_exists(REPLIES):
		var data = JSON.parse_string(FileAccess.get_file_as_string(REPLIES))
		if data is Dictionary:
			replies = data
	if not h.line_in.is_inside_tree() or bar != null:
		return
	bar = HBoxContainer.new()
	targets = HBoxContainer.new()
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(656, 214)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	scroll.add_theme_stylebox_override("panel", Hud.flat(Hud.CREAM, 18, Vector2(20, 14)))
	for q: Control in [bar, targets, scroll]:
		q.z_index = 4 # above the names of those who stand behind it
	for pair in [[bar, -216], [targets, -269], [scroll, -322]]:
		h._center(pair[0], pair[1])
	h.line_in.visibility_changed.connect(_panel)
	h.line_in.text_changed.connect(func(_s): last_input = Time.get_ticks_msec())
	_panel()

func _button(row: HBoxContainer, title: String, active: bool, go: Callable, tint := Hud.TEAL) -> void:
	var b: Button = h._btn(Button.new(), title, tint if active else Hud.CREAM, Hud.PAPER if active else Hud.INK_, 18)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(go)
	row.add_child(b)

func _empty(c: Node) -> void:
	for n in c.get_children():
		c.remove_child(n)
		n.queue_free()

func _panel() -> void:
	if bar == null:
		return
	var up: bool = h.line_in.visible
	bar.visible = up
	targets.visible = up and ready and scope == "whisper"
	scroll.visible = up and expanded
	if not up:
		expanded = false
		_empty(page)
		_end_typing()
		return
	_empty(bar)
	_empty(targets)
	for k in SCOPE:
		if ready or k == "island":
			var title: String = SCOPE[k]
			if k == "near":
				title = "가까이"
			elif k == "island" and not ready:
				title = "섬 전체 · 이전 서버"
			elif k == "whisper" and to != "":
				title += " · " + str(main.NAMES.get(to, ""))
			_button(bar, title, k == scope, switch.bind(k, ""), TINT[k])
	_button(bar, "몸짓 켜짐" if Prefs.now.chat_motion else "몸짓 꺼짐", Prefs.now.chat_motion, _toggle)
	_button(bar, "대화 접기" if expanded else "지난 대화", expanded, _expand)
	if targets.visible:
		for w in net.mates:
			_button(targets, main.NAMES[w], to == w, switch.bind("whisper", w), TINT.whisper)
		if net.mates.is_empty():
			_button(targets, "지금은 다른 친구가 없어요", false, func(): h.line_in.grab_focus())
	var dest: String = "받는 친구를 골라 주세요" if scope == "whisper" and not to else SCOPE[scope]
	h.line_in.placeholder_text = dest + "    ·    Enter 보내기    Esc 닫기"
	for k in ["normal", "focus"]:
		var s: StyleBox = h.line_in.get_theme_stylebox(k)
		if s is StyleBoxFlat:
			s.border_color = TINT[scope]
	if expanded:
		_history()

func switch(k: String, target: String) -> void:
	if not SCOPE.has(k) or (not ready and k != "island"):
		return
	# A draft for one friend must never follow a change of audience.
	if h.line_in.visible and h.line_in.text.strip_edges() and (scope != k or (to != "" and to != target)):
		main.toast("쓰던 말을 지운 다음에 받는 사람을 바꿔 주세요.")
		h.line_in.grab_focus()
		return
	_end_typing()
	scope = k
	to = target
	_panel()
	if h.line_in.visible:
		h.line_in.grab_focus()

func _toggle() -> void:
	Prefs.put("chat_motion", not Prefs.now.chat_motion)
	_panel()
	h.line_in.grab_focus()

func _expand() -> void:
	expanded = not expanded
	_panel()
	h.line_in.grab_focus()

func _history() -> void:
	_empty(page)
	for line in log_lines if log_lines else ["아직 나눈 말이 없어요."]:
		var l: Label = h._label(Label.new(), 18, Hud.INK_, Color(0, 0, 0, 0))
		l.custom_minimum_size.x = 606
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = line
		page.add_child(l)
	_bottom.call_deferred()

func _bottom() -> void:
	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

func hello(version: int) -> void:
	reset()
	ready = version == 2
	scope = "near" if ready else "island"
	if ready:
		net._say({t = "chat_ready"})

func reset() -> void:
	ready = false
	announced = false
	sent_room = ""
	counter = 0
	waiting.clear()
	log_lines.clear()
	seen.clear()
	group_wait.clear()
	turns.clear()
	next_reply = 0
	scope = "island"
	to = ""
	last_public = ""
	_clear_echo()
	if not h:
		return
	h.shut_line()
	h.line_in.text = ""
	_empty(h.talk_log)
	for w in h.sheets.keys():
		if h.sheets[w].has_meta("friend_chat"):
			h.hush(w)

func room() -> String:
	return "world" if main.shop.id == "" else "room:" + str(main.shop.id)

func roster() -> void:
	if bar and h.line_in.visible:
		_panel()

func _end_typing() -> void:
	if announced and ready and net.on():
		net._say({t = "typing", on = false})
	announced = false
	pulse = 0.

func update(dt: float) -> void:
	if not net.on() or not h:
		return
	h.talk_log.visible = not _occupied() and not expanded
	if not ready:
		return
	var now := Time.get_ticks_msec()
	if scope == "near" and h.line_in.visible and h.line_in.has_focus() and h.line_in.text.strip_edges() and now - last_input < 5000 and not main.story.apart and main.shop.going.is_empty() and sent_room == room():
		pulse -= dt
		if pulse <= 0.:
			announced = true
			pulse = 2.
			net._say({t = "typing", on = true})
	else:
		_end_typing()
	for id in waiting.keys():
		if now - waiting[id].at > 8000:
			waiting.erase(id)
			main.toast("말이 닿았는지 확인하지 못했어요.")
	if group_wait and now >= group_wait.until:
		var hold := group_wait
		group_wait = {}
		if not _occupied() and hold.room == room() and _present(hold.w, hold.at):
			_consider(hold.gesture, hold.at)
	if is_instance_valid(echo):
		_place_echo(now)

func send(raw: String) -> void:
	var text := raw.strip_edges()
	if text.is_empty() or text.length() > LIMIT:
		return
	if not ready or not net.on():
		main.toast("다시 이어지면 말해 주세요.")
		return
	if scope == "whisper" and (not to or not net.mates.has(to)):
		main.toast("받을 친구를 먼저 골라 주세요.")
		return
	if scope == "near" and (main.story.apart or not main.shop.going.is_empty() or sent_room != room()):
		main.toast(WHY.away)
		return
	counter += 1
	var msg := {t = "chat", id = counter, scope = scope, text = text}
	if scope == "whisper":
		msg.to = to
	elif scope == "near" and Prefs.now.chat_motion:
		var k := tone(text)
		if k:
			msg.feel = k
	waiting[counter] = {at = Time.get_ticks_msec(), scope = scope, to = to}
	net._say(msg)


func _remember(w: String, s: String, kind: String, dest := "") -> void:
	var mine: bool = w == main.me.who
	var tag: String = SCOPE[kind] + " · " + str(main.NAMES[w])
	if kind == "whisper":
		tag = "귓속말 · " + str(main.NAMES[dest]) + "에게" if mine else "귓속말 · " + str(main.NAMES[w]) + "에게서"
	log_lines.append(tag + "    " + s)
	if log_lines.size() > KEEP:
		log_lines.pop_front()
	if expanded:
		_history()
	# Don't leave private text on the always-visible HUD.
	h.said(main.NAMES[w] if kind == "near" else tag, ("보냈어요" if mine else "Enter → 지난 대화") if kind == "whisper" else s, mine)

func legacy(w: String, text: String) -> void:
	_remember(w, text, "island")
	if not ready and not _occupied():
		_bubble(w, text, "line")

func received(m: Dictionary) -> void:
	if not ready:
		return
	var w: String = str(m.get("who", ""))
	var mine: bool = w == main.me.who
	var id := int(m.get("id", -1))
	if m.t == "chat_error":
		if waiting.erase(id):
			main.toast(WHY.get(m.get("why"), "말을 보내지 못했어요."))
		return
	if not mine and not net.mates.has(w):
		return
	if m.t == "typing":
		if mine:
			return
		if h.sheets.has(w) and h.sheets[w].get_meta("friend_chat", "") != "typing":
			return
		if m.get("on") == true and not _occupied():
			_bubble(w, "···", "typing")
			if h.sheets.has(w) and h.sheets[w].get_meta("friend_chat", "") == "typing":
				h.sheets[w].set_meta("t", 3.)
		elif h.sheets.has(w):
			h.hush(w)
		return
	var kind: String = str(m.get("scope", ""))
	var dest: String = str(m.get("to", ""))
	if not SCOPE.has(kind) or not m.get("text") is String or m.text.length() > LIMIT:
		return
	if kind == "whisper" and (not main.NAMES.has(dest) or (not mine and dest != main.me.who)):
		return
	if mine:
		if not waiting.has(id) or waiting[id].scope != kind or (kind == "whisper" and waiting[id].to != dest):
			return
		waiting.erase(id)
	_remember(w, m.text, kind, dest)
	if mine and m.get("alone", false):
		main.toast("근처에 듣는 친구가 없어요." if kind == "near" else "지금은 혼자예요.")
	if kind != "near" or _occupied() or sent_room != room():
		return
	if mine:
		last_public = m.text
		last_time = Time.get_ticks_msec()
	elif not net.mates[w].here or net.mates[w].off:
		return
	_bubble(w, m.text, "line")
	if not mine:
		net.mates[w].talks = 1.2 + .07 * m.text.length()
	var k: String = str(m.get("feel", ""))
	if FACES.has(k):
		_act(w, k)

func _bubble(w: String, s: String, kind: String) -> void:
	if h.sheets.has(w) and not h.sheets[w].has_meta("friend_chat"):
		return
	h.bubble(w, s)
	h.sheets[w].set_meta("friend_chat", kind)
	h.sheets[w].set_meta("of", str(main.NAMES.get(w, "")))
	h.sheets[w].set_meta("room", room())

func _occupied() -> bool:
	return main.talking or main.story.apart or main.story.running() or main.title.visible or main.snap.on() or main.cards.on or main.yut.on or main.book.visible or main.hud.menu.visible or main.c.o > .25 or not main.shop.going.is_empty()

func _act(w: String, k: String) -> void:
	var mine: bool = w == main.me.who
	var f: Figure = main.P.fig if mine else net.mates[w].fig
	var act: String = main.P.act if mine else net.mates[w].is_.get("act", "idle")
	if not act in ["idle", "sit", "lean"] or f.v > .25 or f.clip or f.feel_on or f.load_on or f.tool_k or f.cup or f.bed > 0. or f.parts.umbrella.visible:
		return
	if mine and (main.ride.busy() or main.haul.busy() or main.carry.busy() or not main.play.job.is_empty() or main.nap.step != "" or not main.P.hop.is_empty()):
		return
	if k == "wave":
		f.chat_wave = 1.25
	else:
		f.show_feel(FACES[k])
		f.chat_pose = true
		if k == "thanks":
			f.nod = 1.
	if k in ["laugh", "wave"]:
		_observe(w, k, f.root.position)

# Local surface detail. No message, sender names, friendship points or story flags enter a resident record.
func _observe(w: String, gesture: String, at: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if not _present(w, at) or main.P.fig.root.position.distance_to(at) > 12. or not main.cam.is_position_in_frustum(at + Vector3.UP):
		return
	for id in seen.keys():
		if seen[id].until < now or seen[id].room != room():
			seen.erase(id)
	seen[w] = {until = now + 12000, room = room(), at = at}
	if now < next_reply or not main.story.days.town.play.is_empty() or group_wait:
		return
	var nearby := 0
	for u in [main.me.who] + net.mates.keys():
		if _present(u, at):
			nearby += 1
	if nearby >= 3:
		group_wait = {w = w, gesture = gesture, at = at, room = room(), until = now + 3200}
	else:
		_consider(gesture, at)

func _present(w: String, at: Vector3) -> bool:
	var f: Figure
	if w == main.me.who:
		f = main.P.fig
	elif net.mates.has(w) and net.mates[w].here and not net.mates[w].off:
		f = net.mates[w].fig
	return f != null and f.root.visible and f.root.position.distance_to(at) <= 4. and main.cam.is_position_in_frustum(f.root.position + Vector3.UP)

func _consider(gesture: String, at: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now < next_reply or not main.story.days.town.play.is_empty():
		return
	var count := 0
	for u in seen:
		var s: Dictionary = seen[u]
		if s.until >= now and s.room == room() and s.at.distance_to(at) <= 4. and _present(u, at):
			count += 1
	var event := "crowd" if count >= 3 else gesture
	var best := 4.01
	var id := ""
	var fig: Figure
	for p in [{who = "gabung", fig = main.G.fig, act = main.G.act}] + main.crowd:
		var q: Figure = p.fig
		var key: String = p.who
		if key in main.FRIENDS or not q or not q.root.visible or p.get("secret", false) or not p.act in ["idle", "sit"] or q.v > .1 or q.clip or q.feel_on or q.load_on or q.cup or q.tool_k or h.sheets.has(key):
			continue
		var pos := q.root.position
		var d := pos.distance_to(at)
		if d > 4. or d >= best or turns.get(key, {}).get("after", 0) > now or not main.cam.is_position_in_frustum(pos + Vector3.UP):
			continue
		if Shop.inside_at(Vector2(pos.x, pos.z)) != main.shop.id:
			continue
		best = d
		id = key
		fig = q
	if not fig:
		return
	var info: Dictionary = replies.get(id, {}).get(event, {})
	var turn: Dictionary = turns.get_or_add(id, {})
	turn.after = now + 300000
	next_reply = now + 90000
	var lines: Array = info.get("lines", [])
	if lines.is_empty():
		fig.nod = 1.
		return
	var mood: String = str(info.get("feel", "joy"))
	if Feel.ALL.has(mood):
		Feel.on(id, fig, mood)
	_clear_echo()
	if luck.randf() >= talk:
		return
	var seq := int(turn.get(event, 0)) # a laugh in between does not bring the same greeting back
	turn[event] = seq + 1
	witness = id
	echo_end = now + 4400
	echo = h.balloon(lines[seq % lines.size()])
	h.root.add_child(echo)

func _clear_echo() -> void:
	if is_instance_valid(echo):
		echo.queue_free()
	echo = null
	witness = ""

func _place_echo(now: int) -> void:
	var f: Figure = main.body_of(witness)
	if not f or not f.root.visible or _occupied() or now >= echo_end or h.sheets.has(witness) or not main.story.days.town.play.is_empty():
		_clear_echo()
		return
	var pos := f.root.position + Vector3.UP * 2.1
	echo.visible = main.cam.is_position_in_frustum(pos)
	if echo.visible:
		echo.position = main.cam.unproject_position(pos) - Vector2(echo.size.x / 2., echo.size.y + 12.)
		for label in h.sheets.values():
			if label.visible and label.get_rect().intersects(echo.get_rect()):
				echo.position.y = minf(echo.position.y, label.position.y - echo.size.y - 14.)
		echo.visible = echo.position.y > 60.
		echo.modulate.a = clampf((echo_end - now) / 300., 0., 1.)

func preview_caption() -> String:
	return last_public if Time.get_ticks_msec() - last_time < 60000 else ""
