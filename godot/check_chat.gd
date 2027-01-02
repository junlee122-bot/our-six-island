extends SceneTree
## godot --headless --path godot --script res://check_chat.gd
const Chat := preload("res://island_chat.gd")
class Ear extends Logger: # what the engine itself complains of
	var heard := 0
	func _log_error(_f, _file, _line, _code, _why, _e, _t, _b) -> void:
		heard += 1
class Wire extends Net:
	var out := []
	func _say(o: Dictionary) -> void:
		out.append(o.duplicate(true))
var m
var n: Wire
var bad := 0
var asked := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		print("PROBLEM ", what)
		bad += 1
func _said(c) -> String: # as it was written, however it is broken into lines
	return c.echo.text.replace("\n", " ")
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	if DisplayServer.get_name() != "headless":
		quit(2)
		return
	for pair in [["ㅋㅋㅋㅋ", "laugh"], ["ㅠㅠ", "sad"], ["헐!", "wow"], ["고마워!", "thanks"], ["안녕~","wave"], ["???", "question"], ["졸려","sleep"], ["사랑해","heart"], ["안녕이라고 했어",""], ["ㅋㅋ 어제 봤어?", ""], ["안녕?", ""], ["사랑해라는 말은 안 했어",""], ["헐값",""], ["", ""]]:
		ok("tone " + pair[0], Chat.tone(pair[0]) == pair[1])
	m = load("res://main.tscn").instantiate()
	m.net.free()
	n = Wire.new()
	m.net = n
	root.add_child(m)
	m.set_process(false)
	await process_frame
	await process_frame
	m.begin()
	m.title.visible = false
	m.story.stop()
	m.shop.going = {}
	m.c.o = 0.
	m.c.wide = false
	m.go(Vector2(1., 5.4))
	m.P.fig.root.visible = true
	m.P.fig.parts.umbrella.visible = false
	var h: Hud = m.hud
	h.alone(false)
	var c = n.chat
	c.mount(n)
	for p in JSON.parse_string(FileAccess.get_file_as_string("res://words/cast.json")):
		var entry: Dictionary = c.replies.get(p.id,{})
		ok(p.id, entry.get("name") == p.name and ["laugh","wave","crowd"].all(func(e): return entry.has(e) and entry[e].lines.size() == 2 and Feel.ALL.has(entry[e].feel)))
	n.state = "on"
	c.hello(0)
	c.switch("whisper","minjae")
	ok("legacy clearly island only", c.scope == "island" and not c.ready)
	n.say("구판")
	ok("legacy say", n.out.back().t == "say")
	c.hello(2)
	ok("capability opt in", n.out.back() == {t = "chat_ready"} and c.scope == "near")
	n._tell(.11)
	ok("room", c.sent_room == "world")
	var old := n.out.size()
	m.shop.id = "testroom"
	n._tell(.11)
	ok("change rooms without moving", n.out.size() > old and c.sent_room == "room:testroom")
	m.shop.id = ""
	n._tell(.11)
	h.write()
	ok("composer", h.typing() and c.bar.visible and h.line_in.max_length == 80)
	h.line_in.text = "아직 비밀"
	h.line_in.text_changed.emit(h.line_in.text)
	c.update(.02)
	ok("no text to bystanders while typing", n.out.back() == {t="typing",on=true})
	c.switch("island","")
	ok("a draft cannot change audiences", c.scope == "near")
	h.shut_line()
	ok("esc / focus clears", not h.typing() and not c.bar.visible and h.line_in.text == "" and n.out.back() == {t="typing",on=false})
	Prefs.now.chat_motion = true
	n.say("ㅋㅋㅋ")
	var q: Dictionary = n.out.back().duplicate()
	ok("no premature message", q.get("feel") == "laugh" and c.log_lines.is_empty())
	q.who = m.me.who
	c.received(q)
	ok("ack", h.sheets.has(q.who) and c.log_lines.size() == 1 and c.preview_caption() == "ㅋㅋㅋ")
	ok("nearby motion not repeated in global pose", m.P.fig.chat_pose and not n.seen().has("feel"))
	c.received(q)
	ok("do not echo twice", c.log_lines.size() == 1)
	Prefs.now.chat_motion = false
	n.say("안녕!")
	ok("motion off", not n.out.back().has("feel"))
	c.received({t="chat_error", id=n.out.back().id, why="slow"})
	ok("error is not a message", c.log_lines.size() == 1 and c.waiting.is_empty())
	Prefs.now.chat_motion = true
	c.switch("whisper", "minjae")
	old = n.out.size()
	n.say("사랑해")
	ok("no fallback when absent", n.out.size() == old)
	c.switch("island","")
	n.say("사랑해")
	q = n.out.back().duplicate()
	q.who = m.me.who
	c.received(q)
	ok("island has no motion and does not change photo", not q.has("feel") and c.preview_caption() == "ㅋㅋㅋ")
	m.P.fig.feel_on = false
	m.P.act = "fish"
	c._act(m.me.who, "laugh")
	ok("fishing continues", not m.P.fig.feel_on and m.P.act == "fish")
	m.P.act = "idle"
	var who: String = m.me.who
	h.hush(who)
	h.bubble(who, "이야기 중")
	c._bubble(who, "덮지 마", "line")
	ok("story first", h.sheets[who].text == "이야기 중")
	h.hush(who)
	h.write()
	c._expand()
	ok("history opens", c.expanded and c.scroll.visible and c.page.get_child_count() == 2)
	h.shut_line()
	ok("history hides", not c.expanded and not c.scroll.visible and c.page.get_child_count() == 0)
	for i in 68:
		c._remember(who, str(i), "near")
	ok("history bounded", c.log_lines.size() == 60 and h.talk_log.get_child_count() == 6)
	# The picture has its own overlay. The log and the whisper do not become part of it.
	var snap: Snap = m.snap
	snap.own = true
	snap.stage = "pose"
	snap.chat_caption = c.preview_caption()
	snap.draw()
	ok("photo off by default", not is_instance_valid(snap.card))
	snap.with_caption = true
	snap.draw()
	ok("own caption preview", is_instance_valid(snap.card) and snap.card.text == "ㅋㅋㅋ")
	snap.bare = true
	snap.draw()
	ok("landscape clean", not is_instance_valid(snap.card))
	snap._back()
	snap.stage = ""
	ok("no persistent caption", snap.chat_caption == "" and not snap.with_caption)
	var p = m.crowd.filter(func(x): return x.who == "makima")[0]
	var base := Vector3(1., 1., 5.4)
	m.cam.position = Vector3(1., 3., 11.)
	m.cam.look_at(base + Vector3.UP)
	m.P.fig.root.position = base
	for v in m.crowd:
		v.fig.root.visible = v == p
	m.G.fig.root.visible = false
	p.fig.root.position = base + Vector3.RIGHT
	p.act = "idle"
	p.fig.feel_on = false
	p.fig.v = 0.
	p.secret = false
	c.next_reply = 0
	c.turns.clear()
	c.talk = 1.
	c._observe(who, "laugh", base)
	ok("heard a gesture", c.witness == "makima" and is_instance_valid(c.echo) and _said(c) == c.replies.makima.laugh.lines[0])
	ok("no false story witness", not h.sheets.has("makima"))
	c._clear_echo()
	c.next_reply = 0
	c.turns.makima.after = 0
	c.talk = 0.
	p.fig.feel_on = false
	c._observe(who, "laugh", base)
	ok("more often than not only a look", not is_instance_valid(c.echo) and p.fig.feel_on and c.turns.makima.laugh == 1)
	c.talk = 1.
	c.next_reply = 0
	c.turns.makima.after = 0
	p.fig.feel_on = false
	c._observe(who, "wave", base)
	ok("a greeting has a turn of its own", is_instance_valid(c.echo) and _said(c) == c.replies.makima.wave.lines[0])
	c._clear_echo()
	c.next_reply = 0
	c.turns.makima.after = 0
	p.fig.feel_on = false
	c._observe(who, "laugh", base)
	ok("and the second laugh is answered in other words", is_instance_valid(c.echo) and _said(c) == c.replies.makima.laugh.lines[1])
	c._clear_echo()
	c._observe(who, "wave", base)
	ok("cooldown", not is_instance_valid(c.echo))
	c.next_reply = 0
	c.turns.clear()
	p.fig.feel_on = false
	for u in ["dowon", "minjae"]:
		var other := n._mate(u)
		other.here = true
		other.fig.root.visible = true
		other.fig.root.position = base + Vector3(.3, 0., .5)
	c._observe(who, "wave", base)
	c._observe("minjae", "laugh", base)
	c._observe("dowon", "wave", base)
	ok("wait for other gestures", not c.group_wait.is_empty() and c.echo == null)
	c.group_wait.until = 0
	c.update(.05)
	ok("three real witnesses", is_instance_valid(c.echo) and _said(c) == c.replies.makima.crowd.lines[0])
	c._clear_echo()
	c.next_reply = 0
	c.turns.clear()
	p.fig.feel_on = false
	c._observe(who, "wave", base)
	n.mates.minjae.here = false
	c.group_wait.until = 0
	c.update(.05)
	ok("somebody left the group", is_instance_valid(c.echo) and _said(c) == c.replies.makima.wave.lines[0])
	var count: int = c.log_lines.size()
	c.received({t="chat", id=90, scope="whisper", who="minjae", to="dowon", text="사랑해"})
	ok("discard whispers addressed elsewhere", c.log_lines.size() == count and not c.log_lines.back().contains("사랑해"))
	h.write()
	c.switch("whisper", "dowon")
	h.line_in.text = "둘만의 얘기"
	h.line_in.text_changed.emit(h.line_in.text)
	old = n.out.size()
	c.update(.1)
	ok("no typing on private", n.out.size() == old)
	c.switch("island", "")
	ok("whisper drafts stay private", c.scope == "whisper" and c.to == "dowon")
	h.line_in.text_submitted.emit("둘만의 얘기")
	ok("whisper has one destination", n.out.back().to == "dowon" and not n.out.back().has("feel"))
	# A friend is there, and what they wear is heard only afterward; nothing has been drawn in between (53-talking-together.md).
	var ear := Ear.new()
	OS.add_logger(ear)
	for u in ["chaerin", "seungjun"]:
		var late_ := n._mate(u)
		await process_frame
		late_.see({wear = {hair = "minjae", top = "minjae"}})
		await process_frame
		await process_frame
	ok("dressed again without a complaint: %d" % ear.heard, ear.heard == 0)
	OS.remove_logger(ear)
	n.leave()
	ok("no history after leaving", c.log_lines.is_empty() and h.talk_log.get_child_count() == 0 and c.preview_caption() == "")
	await process_frame
	print("Chat checks ", asked, " failures ", bad)
	quit(int(bad != 0))
