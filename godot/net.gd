class_name Net extends Node
## The line to the island's server: who you are by your key, where the others walk, what is said, and one sky for everybody.
## Without an address in server.json the game is played alone, as before. Your page is written down here first, always, and on the island as soon as it can be.
const V := 2 # 2: it knows that not everybody lives on every island (ledger.gd)
const EVERY := .1 # how often you say where you are, while it changes
const PING := 8. # a sign of life, and how long it takes
const SILENT := 20000 # ms without an answer: the line is dead, however open it looks
const DAYS := 3600. # a day of the island is an hour
var chat := preload("res://island_chat.gd").new()
var turns := {} # the youngest news heard of the island and of what is done together
var main: Node3D
var url := ""
var build := ""
var stage := "" # which island this game was made for: "test", "main"; "" or "solo" is a game for one alone
var astray := false # made for an island, and its address is missing: it does not quietly turn into a game for one
var key := ""
var who := "" # as the server says, never as this computer thinks
var ws: WebSocketPeer
var state := "" # "" not walking; "ask" the door is being knocked at; "open" the line is being laid; "on"; "wait" before the next try
var t := 0.
var tries := 0
var mates := {} # friend -> Mate
var fresh := true # the island has not yet said what hour it is
var ahead := 0.: # the server's clock less this one, in ms
	set(v):
		ahead = v
		Kst.off = v / 1000.
var heard := 0 # when the server last said anything, by this computer's own ticks: they go on while the game stands still
var pause := 1. # until the next try
var lag := {ms = 0., worst = 0., again = 0, sent = 0} # there and back
var left := {} # friend -> when they went out of sight
var newest := "" # the build the island knows of
var seq := 0 # the number of the release this is (renew.gd)
var too_old := false # the island has said so
var sent_at := []
var sent := {}
var at_t := 0.
var how_t := 0.
var ping_t := 0.
var last := {clip = "", clip_t = 0., feel = "", feel_t = 0., n = 0}

func setup(m: Node3D) -> void:
	main = m
	seq = Renew.seq()
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string("res://server.json")) == OK and j.data is Dictionary:
		url = str(j.data.get("url", ""))
		build = str(j.data.get("build", ""))
		stage = str(j.data.get("stage", ""))
	if OS.has_feature("editor") and OS.get_environment("MOSHI_URL"): # trying it out on this computer
		url = OS.get_environment("MOSHI_URL")
	if not (url.begins_with("https://") or url.begins_with("http://127.0.0.1:")) or not main.kept(): # a key is never sent in the open
		astray = stage in ["test", "main"] and main.kept()
		url = ""
	url = url.trim_suffix("/")
	if url:
		var got: Dictionary = Shelf.read(_leaf(), _sound).page
		if got.get("url", "") == url:
			key = got.key
			who = got.who
		page = Pages.new(self)
		main.homes.recall()
var page: Pages
func _leaf() -> String:
	return main.book_at().get_base_dir().path_join("key.json")
static func _sound(d) -> String:
	return "ok" if d is Dictionary and d.get("key") is String and d.get("who") is String and d.get("url") is String else "broken"
## The letter opens the door only once: if the key could not be written down, it is tried again until it is.
var loose := false
var loose_t := 0.
func _keep_key() -> bool:
	return Shelf.write(_leaf(), {url = url, who = who, key = key}, _sound)
func _hold(dt: float) -> void:
	loose_t += dt
	if loose_t > 10. and key:
		if again():
			main.toast("초대 정보를 이 기기에 잘 적어 두었어요")
		elif not main.title.visible:
			main.toast("초대 정보를 아직 저장하지 못했어요. 저장 공간을 확인해 주세요")
## True: it is written down now, or there is nothing to write.
func again() -> bool:
	loose_t = 0.
	if loose and key:
		loose = not _keep_key()
	return not loose
func _forget() -> void: # the key opens nothing any more
	key = ""
	loose = false
	for p in ["", ".bak", ".new"]:
		if FileAccess.file_exists(_leaf() + p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_leaf() + p))

# ---- the door
## An answer to something you asked may come in after news that is younger than it, when two do something at the same moment. Then the news stands.
func newer(m: Dictionary, what: String, fresh := false) -> bool:
	var n := float(m.turn) if m.get("turn") is float or m.get("turn") is int else 0.
	if not fresh and n < turns.get(what, 0.):
		return false
	turns[what] = n
	return true
func ask(path: String, method: int, body: String, then: Callable) -> void: # then(status, answer); status 0 when nobody answers
	var q := HTTPRequest.new()
	q.timeout = 12.
	q.max_redirects = 0
	add_child(q)
	q.request_completed.connect(func(_r, code, _h, raw):
		q.queue_free()
		var j := JSON.new()
		then.call(code, j.data if j.parse(raw.get_string_from_utf8()) == OK and j.data is Dictionary else {}))
	var h := ["X-Moshi: %d" % V, "X-Moshi-Seq: %d" % seq, "Content-Type: application/json"]
	if key and not path in ["/join", "/pass"]:
		h.append("Authorization: Bearer " + key)
	if q.request(url + path, h, method, body) != OK:
		q.queue_free()
		then.call(0, {})
## With the letter somebody sent you. then("ok" | "no" | "wait" | "old" | "far", minutes). "old": it was not opened, and is still good for the new game.
func join(code: String, then: Callable) -> void:
	ask("/join", HTTPClient.METHOD_POST, JSON.stringify({code = code}), func(st, o):
		if st == 200 and o.get("who") in main.FRIENDS and o.get("key") is String:
			key = o.key
			who = o.who
			loose = not _keep_key()
			again() # at once a second time: often something else only had its hand on the folder
			then.call("ok", 0)
		else:
			if st == 426 and main.renew.p: # the letter is still shut; with it the first screen may at least fetch the new game
				ask("/pass", HTTPClient.METHOD_POST, JSON.stringify({code = code}), func(s2, q):
					if s2 == 200 and q.get("pass") is String and q.get("until") is float:
						main.renew.p.lay_pass(q.pass, q.until)
					then.call("old", 0))
				return
			then.call("no" if st == 404 else "wait" if st == 429 else "old" if st == 426 else "far", ceili(float(o.get("wait", 0)) / 60.)))
## Is the key still good, and whose is it? then("ok" | "code" | "old" | "far")
func knock(then: Callable) -> void:
	ask("/hello", HTTPClient.METHOD_GET, "", func(st, o):
		if st == 200 and o.get("who") in main.FRIENDS:
			who = o.who
			ahead = float(o.get("now", 0.)) - Time.get_unix_time_from_system() * 1000.
			newest = str(o.get("build", ""))
			too_old = false
			main.renew.heard(o.get("release"))
			main.news.hear(o.get("live"))
			then.call("ok")
		elif st == 401:
			_forget()
			then.call("code")
		else:
			too_old = st == 426
			if too_old:
				main.renew.heard({min = o.get("min", 0), seq = o.get("seq", 0)})
			then.call("old" if too_old else "far"))

# ---- walking
func on() -> bool:
	return state == "on"
func walk() -> void: # from now on, until leave()
	if url and key and state == "":
		tries = 0
		_go("ask")
func leave() -> void:
	chat.reset()
	if ws:
		ws.close(1000, "")
		ws.poll()
	ws = null
	state = ""
	if page and page.owed: # what was not yet written there
		page.write()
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
			elif r == "old" and main.started and not main.title.visible: # in the middle of a walk nobody is shown the door: they go on by themselves, and are asked when their hands are free
				leave()
				main.hud.friends(null, "새 판을 열면 섬에 다시 이어져요")
			else:
				_out(r))
	elif s == "open":
		ws = WebSocketPeer.new()
		ws.handshake_headers = PackedStringArray(["Authorization: Bearer " + key, "X-Moshi: %d" % V, "X-Moshi-Seq: %d" % seq])
		if ws.connect_to_url(url.replace("http", "ws") + "/walk") != OK: # http -> ws, https -> wss
			_go("wait")
	elif s == "wait":
		chat.reset()
		if ws:
			ws.close(1000, "") # it may be half dead; the island hears of it if it can
			ws.poll()
		ws = null
		tries += 1
		lag.again += 1
		pause = minf(15., pow(2., tries - 1)) * randf_range(.6, 1.2) # nine games never knock at the same moment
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
	return Kst.now()
func step(dt: float) -> void:
	if loose:
		_hold(dt)
	if url and main.shop.going.is_empty() and (state == "on" or main.title.visible):
		var s := sky(now())
		main.sky.aim = light(now())
		if s[0] != main.sky.time or s[1] != main.sky.weather:
			main.choose(s[0], s[1], main.title.visible)
	elif not url:
		main.sky.aim = {}
	t += dt
	match state:
		"wait":
			if t > pause:
				_go("ask")
			if t > 5. and mates:
				_alone()
		"open", "on":
			if ws == null: # only in a check, where the line is played
				return
			ws.poll()
			while ws and ws.get_available_packet_count() > 0:
				heard = Time.get_ticks_msec()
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
				elif code == 4010:
					_out("turned")
				else:
					_go("wait")
			elif state == "open" and t > 12. or state == "on" and Time.get_ticks_msec() - heard > SILENT:
				_go("wait")
			elif state == "on":
				_tell(dt)
	if page and state == "on":
		page.step(dt)
	for w in mates:
		mates[w].step(dt)
	chat.update(dt)

func _say(o: Dictionary) -> void:
	ws.send_text(JSON.stringify(o))
func say(s: String) -> void:
	if not s.strip_edges():
		return
	if not on():
		main.toast("지금은 섬과 이어져 있지 않아요. 다시 이어지면 말해 주세요")
	elif chat.ready:
		chat.send(s)
	elif chat.scope == "island":
		_say({t = "say", text = s})
		chat.legacy(main.me.who, s)
var called := -99999
func call_() -> void: # the bell of the hall: everybody on the island hears it, once in a while
	if on() and Time.get_ticks_msec() - called > 20000:
		called = Time.get_ticks_msec()
		_say({t = "call"})
func _hear(raw: String) -> void:
	var j := JSON.new()
	if raw == "pong":
		lag.ms = lerpf(lag.ms, Time.get_ticks_msec() - lag.sent, .3) if lag.ms else float(Time.get_ticks_msec() - lag.sent)
		lag.worst = maxf(lag.worst * .9, Time.get_ticks_msec() - lag.sent)
		return
	if j.parse(raw) != OK or not j.data is Dictionary:
		return
	var m: Dictionary = j.data
	var w = m.get("who")
	match m.get("t"):
		"here":
			state = "on"
			tries = 0
			ping_t = PING
			how_t = 0.
			ws.set_no_delay(true) # small words at once, not gathered up by the computer
			sent_at = []
			sent = {}
			chat.hello(int(m.get("chat", 0)))
			newer(m, "isle", true)
			newer(m, "shared", true)
			main.ledger.hear(m.get("isle"))
			main.shared.hear(m.get("shared"), true)
			newer(m, "post", true)
			main.letters.hear(m.get("post"), true)
			newer(m, "town", true)
			main.story.days.town.hear(m.get("town"))
			newer(m, "life", true)
			main.story.days.hush.hear(m.get("life"))
			newer(m, "museum", true)
			main.hall.hear(m.get("museum"))
			newer(m, "parcel", true)
			main.parcel.hear(m.get("parcel"))
			main.album.hear(m.get("photos"), true)
			main.renew.heard(m.get("release"))
			main.news.hear(m.get("live"))
			ahead = float(m.now) - Time.get_unix_time_from_system() * 1000.
			if fresh and main.started and not main.title.visible and main.shop.inside(): # in your bed still, and only now told what hour it is
				main.title.settle()
			fresh = false
			var here := []
			for q in m.friends:
				if q.get("who") in main.FRIENDS:
					here.append(q.who)
					_mate(q.who).see(q)
			for x in mates.keys():
				if not x in here:
					_gone(x)
			_wear()
			main.homes.anew()
			_list()
		"came":
			if w in main.FRIENDS and w != main.me.who:
				var new_: bool = not mates.has(w)
				_mate(w)
				_list()
				if new_ and Time.get_ticks_msec() - int(left.get(w, -1000000)) > 60000: # not every time a line stumbles
					main.toast("%s%s 섬에 왔어요" % [main.NAMES[w], "이" if (main.NAMES[w].unicode_at(main.NAMES[w].length() - 1) - 0xAC00) % 28 else "가"])
		"gone":
			_gone(w)
			_list()
		"ats":
			for q in m.get("l", []):
				if q is Dictionary and mates.has(q.get("who")):
					mates[q.who].see(q)
		"isle":
			if newer(m, "isle"):
				main.ledger.hear(m.get("isle"))
		"shared":
			if newer(m, "shared"):
				main.shared.hear(m.get("shared"))
		"post":
			if newer(m, "post"):
				main.letters.hear(m.get("post"))
		"life":
			if newer(m, "life"):
				main.story.days.hush.hear(m.get("life"))
		"town":
			if newer(m, "town"):
				main.story.days.town.hear(m.get("town"))
		"museum":
			if newer(m, "museum"):
				main.hall.hear(m.get("museum"))
		"parcel":
			if newer(m, "parcel"):
				main.parcel.hear(m.get("parcel"))
		"photos": # each says only what has changed, in the order it changed
			main.album.hear(m.get("photos"))
		"release":
			main.renew.heard(m.get("release"))
		"live":
			main.news.hear(m.get("live"))
		"home":
			if w in main.FRIENDS:
				main.homes.live[w] = main.homes.round_
				main.homes.hear(w, int(m.get("rev", 0)), m.get("home"))
				main.homes.fresh = true
		"at", "as", "wear":
			if mates.has(w):
				var was: bool = mates[w].off
				mates[w].see(m)
				if mates[w].off != was:
					_list()
		"call":
			if mates.has(w):
				main.shop.ring_bell()
				main.toast("댕, 댕. %s%s 회관에서 종을 울렸어요" % [main.NAMES[w], "이" if (main.NAMES[w].unicode_at(main.NAMES[w].length() - 1) - 0xAC00) % 28 else "가"])
		"chat", "chat_error", "typing":
			chat.received(m)
		"say":
			if mates.has(w) and m.get("text") is String:
				chat.legacy(w, m.text)
				mates[w].talks = 1.2 + .07 * m.text.length()
## Who is here, by name.
func _list() -> void:
	chat.roster()
	main.hud.friends(mates.keys().map(func(x): return main.NAMES[x] + (" · 이야기 중" if mates[x].off else "")))
func _mate(w: String) -> Mate:
	if not mates.has(w):
		mates[w] = Mate.new(main, w)
	return mates[w]
func _gone(w) -> void:
	if mates.has(w):
		left[w] = Time.get_ticks_msec()
		mates[w].free_()
		mates.erase(w)

# ---- what the others see of you
func _wear() -> void:
	var o: Dictionary = main.worn()
	_say({t = "wear", wear = o})
	worn = JSON.stringify(o)
var worn := ""
func _tell(dt: float) -> void:
	ping_t += dt
	if ping_t > PING:
		ping_t = 0.
		lag.sent = Time.get_ticks_msec()
		ws.send_text("ping")
	how_t += dt
	if how_t > 60.: # for whoever looks after the island
		how_t = 0.
		_say({t = "how", ms = lag.ms, worst = lag.worst, again = lag.again, fps = Engine.get_frames_per_second()})
	at_t += dt
	if at_t < EVERY:
		return
	at_t = 0.
	if main.story.apart: # only that you are busy: not with whom, nor where
		sent_at = []
		if sent != OFF:
			sent = OFF
			_say({"t": "as", "as": OFF})
		return
	var P = main.P
	var r: Vector3 = P.fig.root.position
	var p := [snappedf(r.x, .01), snappedf(r.y, .01), snappedf(r.z, .01), snappedf(wrapf(P.a, -PI, PI), .01), snappedf(P.stride, .1)]
	var room := chat.room() if chat.ready else ""
	if p != sent_at or room != chat.sent_room:
		sent_at = p
		chat.sent_room = room
		var update := {t = "at", p = p, s = Time.get_ticks_msec()}
		if room:
			update.room = room
		_say(update)
	var o := seen()
	if o.hash() != sent.hash():
		sent = o
		_say({"t": "as", "as": o})
	if JSON.stringify(main.worn()) != worn:
		_wear()
const OFF := {act = "idle", off = true}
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
		if f.clip.begins_with("harvest_"): # an older game knows only how to pull; what it is that is picked goes where it looks for no more than a dish
			o.clip = "pull"
			o.pot = f.clip.trim_prefix("harvest_")
	if f.feel_on and not f.chat_pose:
		o.feel = f.feel
	if o.has("clip") or o.has("feel"):
		o.n = last.n
	if f.tool_k:
		o.tool = f.tool_k
	if P.act == "eat" and f.food != "bun":
		o.food = f.food
	if f.clip in ["chop", "stir"] and main.play.stove.dish:
		o.pot = main.play.stove.dish
	elif f.clip == "dine" and main.meal.eating:
		o.pot = main.meal.eating.k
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
## How the four lights lie over each other at that moment, together always 1. What the hour is called, and everything that asks for it (the shops, the neighbours,
## the bugs), still turns at once at :33, :43:12 and :00; only the look of it takes a minute and a half before each, and from :57 the night grows light.
static func light(at: float) -> Dictionary:
	var u := fposmod(at, DAYS)
	var a := smoothstep(1890., 1980., u)
	var b := smoothstep(2502., 2592., u)
	var c := smoothstep(3420., 3510., u)
	var d := smoothstep(3510., 3600., u)
	return {day = (1. - a) + d, dusk = a - b, night = b - c, dawn = c - d}
static func sky(at: float) -> Array:
	var u := fposmod(at, DAYS) / DAYS
	var hour := int(floor(at / DAYS))
	var kst := Kst.clock(at)
	var dice := posmod((hour * 1103515245 + 12345) >> 8, 100)
	var free: bool = kst.month == 8 and kst.day >= 10 and kst.day <= 16 and kst.hour in [12, 20, 21] # the clouds stand aside for the fireworks (lights.gd)
	return ["day" if u < .55 else "dusk" if u < .72 else "night", "clear" if dice < 78 or free else "snow" if kst.month in [12, 1, 2] else "rain"]
