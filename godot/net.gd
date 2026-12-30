class_name Net extends Node
## The line to the island's server: who you are by your key, where the others walk, what is said, and one sky for everybody.
## Without an address in server.json the game is played alone, as before.
const V := 1
const EVERY := .1 # how often you say where you are, while it changes
const DAYS := 3600. # a day of the island is an hour
var main: Node3D
var url := ""
var key := ""
var who := "" # as the server says, never as this computer thinks
var ws: WebSocketPeer
var state := "" # "" not walking; "ask" the door is being knocked at; "open" the line is being laid; "on"; "wait" before the next try
var t := 0.
var tries := 0
var mates := {} # friend -> Mate
var ahead := 0. # the server's clock less this one, in ms
var heard := 0. # since the last word from the server
var sent_at := []
var sent := {}
var at_t := 0.
var ping_t := 0.
var last := {clip = "", clip_t = 0., feel = "", feel_t = 0., n = 0}

func setup(m: Node3D) -> void:
	main = m
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string("res://server.json")) == OK and j.data is Dictionary:
		url = str(j.data.get("url", ""))
	if OS.has_feature("editor") and OS.get_environment("MOSHI_URL"): # trying it out on this computer
		url = OS.get_environment("MOSHI_URL")
	if not (url.begins_with("https://") or url.begins_with("http://127.0.0.1:")) or not main.kept(): # a key is never sent in the open
		url = ""
	url = url.trim_suffix("/")
	if url:
		var got: Dictionary = Shelf.read(_leaf(), _sound).page
		if got.get("url", "") == url:
			key = got.key
			who = got.who
func _leaf() -> String:
	return main.book_at().get_base_dir().path_join("key.json")
static func _sound(d) -> String:
	return "ok" if d is Dictionary and d.get("key") is String and d.get("who") is String and d.get("url") is String else "broken"
func _forget() -> void: # the key opens nothing any more
	key = ""
	for p in ["", ".bak", ".new"]:
		if FileAccess.file_exists(_leaf() + p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_leaf() + p))

# ---- the door
func _ask(path: String, method: int, body: String, then: Callable) -> void: # then(status, answer); status 0 when nobody answers
	var q := HTTPRequest.new()
	q.timeout = 12.
	q.max_redirects = 0
	add_child(q)
	q.request_completed.connect(func(_r, code, _h, raw):
		q.queue_free()
		var j := JSON.new()
		then.call(code, j.data if j.parse(raw.get_string_from_utf8()) == OK and j.data is Dictionary else {}))
	var h := ["X-Moshi: %d" % V, "Content-Type: application/json"]
	if key and path != "/join":
		h.append("Authorization: Bearer " + key)
	if q.request(url + path, h, method, body) != OK:
		q.queue_free()
		then.call(0, {})
## With the letter somebody sent you. then("ok" | "no" | "wait" | "far", minutes)
func join(code: String, then: Callable) -> void:
	_ask("/join", HTTPClient.METHOD_POST, JSON.stringify({code = code}), func(st, o):
		if st == 200 and o.get("who") in main.FRIENDS and o.get("key") is String:
			key = o.key
			who = o.who
			Shelf.write(_leaf(), {url = url, who = who, key = key}, _sound)
			then.call("ok", 0)
		else:
			then.call("no" if st == 404 else "wait" if st == 429 else "far", ceili(float(o.get("wait", 0)) / 60.)))
## Is the key still good, and whose is it? then("ok" | "code" | "old" | "far")
func knock(then: Callable) -> void:
	_ask("/hello", HTTPClient.METHOD_GET, "", func(st, o):
		if st == 200 and o.get("who") in main.FRIENDS:
			who = o.who
			ahead = float(o.get("now", 0.)) - Time.get_unix_time_from_system() * 1000.
			then.call("ok")
		elif st == 401:
			_forget()
			then.call("code")
		else:
			then.call("old" if st == 426 else "far"))

# ---- walking
func on() -> bool:
	return state == "on"
func walk() -> void: # from now on, until leave()
	if url and key and state == "":
		tries = 0
		_go("ask")
func leave() -> void:
	if ws:
		ws.close(1000, "")
		ws.poll()
	ws = null
	state = ""
	_alone()
	main.hud.friends(null)
func _alone() -> void:
	for w in mates:
		mates[w].free_()
	mates = {}
func _go(s: String) -> void:
	state = s
	t = 0.
	if s == "ask":
		knock(func(r):
			if state != "ask":
				return
			if r == "ok":
				_go("open")
			elif r == "far":
				_go("wait")
			else:
				_out(r))
	elif s == "open":
		ws = WebSocketPeer.new()
		ws.handshake_headers = PackedStringArray(["Authorization: Bearer " + key, "X-Moshi: %d" % V])
		if ws.connect_to_url(url.replace("http", "ws") + "/walk") != OK: # http -> ws, https -> wss
			_go("wait")
	elif s == "wait":
		ws = null
		tries += 1
		main.hud.friends(null, "섬과 다시 잇는 중이에요")
## Shown the door: back to the first page, which says why.
func _out(r: String) -> void:
	leave()
	main.title.sent_back(r)
func _exit_tree() -> void:
	if ws:
		ws.close(1000, "")
		ws.poll()

func now() -> float: # the island's time, in seconds
	return Time.get_unix_time_from_system() + ahead / 1000.
func step(dt: float) -> void:
	if url and main.shop.going.is_empty() and (state == "on" or main.title.visible):
		var s := sky(now())
		if s[0] != main.sky.time or s[1] != main.sky.weather:
			main.choose(s[0], s[1], main.title.visible)
	t += dt
	match state:
		"wait":
			if t > minf(15., pow(2., tries - 1)) * (.8 + .4 * randf()):
				_go("ask")
			if t > 5. and mates:
				_alone()
		"open", "on":
			ws.poll()
			heard += dt
			while ws and ws.get_available_packet_count() > 0:
				heard = 0.
				_hear(ws.get_packet().get_string_from_utf8())
			if ws == null:
				return
			if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
				var code := ws.get_close_code()
				if code == 4001:
					_out("elsewhere")
				elif code == 4003:
					_forget()
					_out("code")
				else:
					_go("wait")
			elif state == "open" and t > 12. or state == "on" and heard > 50.:
				_go("wait")
			elif state == "on":
				_tell(dt)
	for w in mates:
		mates[w].step(dt)

func _say(o: Dictionary) -> void:
	ws.send_text(JSON.stringify(o))
func say(s: String) -> void:
	if on() and s.strip_edges():
		_say({t = "say", text = s})
		main.hud.said(main.NAMES[main.me.who], s, true)
		main.hud.bubble(main.me.who, s)
func _hear(raw: String) -> void:
	var j := JSON.new()
	if raw == "pong" or j.parse(raw) != OK or not j.data is Dictionary:
		return
	var m: Dictionary = j.data
	var w = m.get("who")
	match m.get("t"):
		"here":
			state = "on"
			tries = 0
			ping_t = 0.
			sent_at = []
			sent = {}
			ahead = float(m.now) - Time.get_unix_time_from_system() * 1000.
			var here := []
			for q in m.friends:
				if q.get("who") in main.FRIENDS:
					here.append(q.who)
					_mate(q.who).see(q)
			for x in mates.keys():
				if not x in here:
					_gone(x)
			_wear()
			main.hud.friends(mates.keys().map(func(x): return main.NAMES[x]))
		"came":
			if w in main.FRIENDS and w != main.me.who:
				var new_: bool = not mates.has(w)
				_mate(w)
				main.hud.friends(mates.keys().map(func(x): return main.NAMES[x]))
				if new_:
					main.toast("%s%s 섬에 왔어요" % [main.NAMES[w], "이" if (main.NAMES[w].unicode_at(main.NAMES[w].length() - 1) - 0xAC00) % 28 else "가"])
		"gone":
			_gone(w)
			main.hud.friends(mates.keys().map(func(x): return main.NAMES[x]))
		"at", "as", "wear":
			if mates.has(w):
				mates[w].see(m)
		"say":
			if mates.has(w) and m.get("text") is String:
				main.hud.said(main.NAMES[w], m.text, false)
				main.hud.bubble(w, m.text)
				mates[w].talks = 1.2 + .07 * m.text.length()
func _mate(w: String) -> Mate:
	if not mates.has(w):
		mates[w] = Mate.new(main, w)
	return mates[w]
func _gone(w) -> void:
	if mates.has(w):
		mates[w].free_()
		mates.erase(w)

# ---- what the others see of you
func _wear() -> void:
	var o := {}
	for k in main.WORN:
		o[k] = main.me[k]
	_say({t = "wear", wear = o})
	worn = JSON.stringify(o)
var worn := ""
func _tell(dt: float) -> void:
	ping_t += dt
	if ping_t > 20.:
		ping_t = 0.
		ws.send_text("ping")
	at_t += dt
	if at_t < EVERY:
		return
	at_t = 0.
	var P = main.P
	var r: Vector3 = P.fig.root.position
	var p := [snappedf(r.x, .01), snappedf(r.y, .01), snappedf(r.z, .01), snappedf(wrapf(P.a, -PI, PI), .01), snappedf(P.stride, .1)]
	if p != sent_at:
		sent_at = p
		_say({t = "at", p = p, s = Time.get_ticks_msec()})
	var o := seen()
	if o.hash() != sent.hash():
		sent = o
		_say({"t": "as", "as": o})
	var w := {}
	for k in main.WORN:
		w[k] = main.me[k]
	if JSON.stringify(w) != worn:
		_wear()
## Only what can be seen. `n` goes up whenever a movement or a feeling begins anew.
func seen() -> Dictionary:
	var P = main.P
	var f: Figure = P.fig
	if f.clip != last.clip or f.clip_t < last.clip_t or f.feel != last.feel or f.feel_t < last.feel_t:
		last.n += 1
	last = {clip = f.clip, clip_t = f.clip_t, feel = f.feel, feel_t = f.feel_t, n = last.n}
	var o := {act = P.act}
	if P.act == "sit":
		o.pose = f.pose
		o.seat = snappedf(f.seat, .001)
		o.bed = snappedf(f.bed, .001)
	elif P.act == "fish":
		o.pose = main.sea.phase
	if f.clip:
		o.clip = f.clip
	if f.feel_on:
		o.feel = f.feel
	if o.has("clip") or o.has("feel"):
		o.n = last.n
	if f.tool_k:
		o.tool = f.tool_k
	if main.haul.carrying():
		o.carry = main.haul.hold.it.k
	if main.play.wet:
		o.wet = 2 if main.play.deep else 1
	for q in [["cup", f.cup != null], ["soot", main.cards.soot > 0.], ["hop", not P.hop.is_empty()], ["low", P.act == "push" and f.low], ["sneak", main.play.sneaking]]:
		if q[1]:
			o[q[0]] = true
	return o

# ---- one sky for everybody
## The hour and the weather at this moment, worked out from the clock alone, so that all computers agree without a word.
static func sky(at: float) -> Array:
	var u := fposmod(at, DAYS) / DAYS
	var hour := int(floor(at / DAYS))
	var kst := Time.get_datetime_dict_from_unix_time(int(at) + 9 * 3600)
	var dice := posmod((hour * 1103515245 + 12345) >> 8, 100)
	return ["day" if u < .55 else "dusk" if u < .72 else "night", "clear" if dice < 78 else "snow" if kst.month in [12, 1, 2] else "rain"]
