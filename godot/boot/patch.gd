extends RefCounted
## What is new on the island: asked for, looked through, laid up, and only then used. This file, the first screen and the keys beside it are never
## changed by a parcel; they change only with a whole new game (HOST goes up by one).
##
## The list comes in one envelope {m, s, k}: m the list itself (base64, exactly as it was signed), s the signature, k which key. Nothing of the list is
## believed before the signature over those very bytes is good for one of the keys that came with this game (keys.json; private ones are never here).
## A parcel is named after what is in it (its SHA-256), so the list holds no addresses, and a name never means two things.
##
## Lies beside the saves, never among them: user://patch/<stage>/{state.json, <sha>.pck, <sha>.part}, and <stage>-trial for the owner's trials, so that
## neither knows of the other's numbers. Losing all of it loses nothing: the game that was installed is always whole by itself.
##
## The place the parcels lie may be open to everybody or not. When it asks who we are (401), the island is asked for a pass: a word good for an hour or
## two and for nothing but fetching. The island gives it for the key of this computer, or for a letter that has not been opened yet (net.gd), and the
## letter stays unopened. The key itself is shown to the island and to nobody else.
const HOST := 1 # the first screen's own number
const GAME := "moshi2"
const MOST := 200 << 20 # one parcel
const CHUNK := 4 << 20 # asked for in pieces, so that what has come already is kept when the line breaks
const PARCELS := 8
## What a parcel may never bring: the first screen itself, the keys, where the island is, and what the engine reads before anything runs.
const NEVER := ["boot/", "server.json", "project.binary", "project.godot", "override.cfg", "fonts/", ".godot/extension_list.cfg", "export_presets.cfg"]
const LOOSE := [".so", ".dll", ".dylib", ".framework", ".gdextension", ".exe", ".pck", ".zip"]

var stage := ""
var url := ""
var channel := "all" # "trial": the owner's own computer, before everybody
var target := ""
var base := "" # the very build this is; a parcel fits one base and no other
var keys: Array = [] # [{id, pem}] for this stage
var state := {}
var said := "" # why the last thing did not go well, for whoever looks after the island
var clock := Callable() # the time, for the checks
var island := "" # where a pass comes from
var pass_ := ""
var where_ := ""
signal went(done: int, of: int)

func _init(where := "user://patch") -> void:
	var s = _json("res://server.json")
	var b = _json("res://boot/base.json")
	var k = _json("res://boot/keys.json")
	if s is Dictionary and b is Dictionary and k is Dictionary:
		stage = str(s.get("stage", ""))
		url = str(s.get("patch", "")).trim_suffix("/")
		island = str(s.get("url", "")).trim_suffix("/")
		target = str(b.get("target", ""))
		base = str(b.get("base", ""))
		keys = k.get(stage, []) if k.get(stage) is Array else []
	if not _ours(url):
		url = ""
	if not _ours(island):
		island = ""
	where_ = where
	if FileAccess.file_exists(where.path_join("trial-" + stage)): # laid there by the owner's own hand
		channel = "trial"
	dir = where.path_join(stage + ("-trial" if channel == "trial" else ""))
	if able():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		state = _state()
var dir := ""
func able() -> bool: # a game made without a place to ask, or without a key, is simply the game it is
	return url != "" and base != "" and target != "" and not keys.is_empty() and stage in ["test", "main"]
static func _ours(u: String) -> bool: # nothing is asked or shown in the open
	return u.begins_with("https://") or u.begins_with("http://127.0.0.1:")
static func _json(p: String):
	var j := JSON.new()
	return j.data if FileAccess.file_exists(p) and j.parse(FileAccess.get_file_as_string(p)) == OK else null
func now() -> float:
	return clock.call() if clock.is_valid() else Time.get_unix_time_from_system()

# ---- what is laid up here
## good: the envelope this computer last played well with; next: one that is ready and waits; trying: being tried just now; bad: which did not start;
## again: how often it has begun anew by itself without arriving
func _state() -> Dictionary:
	var p := dir.path_join("state.json")
	var d = _json(p if FileAccess.file_exists(p) else p + ".new") # the light went out between two names
	var o := {good = "", next = "", trying = "", falls = {}, bad = [], seen = 0, seen_id = "", again = 0}
	if d is Dictionary:
		for k in ["good", "next", "trying", "seen_id"]:
			o[k] = d[k] if d.get(k) is String else ""
		o.bad = d.bad.filter(func(q): return q is String) if d.get("bad") is Array else []
		o.seen = int(d.seen) if d.get("seen") is float else 0
		o.again = clampi(int(d.again), 0, 99) if d.get("again") is float else 0
		if d.get("falls") is Dictionary:
			for k in d.falls:
				if d.falls[k] is float:
					o.falls[k] = int(d.falls[k])
	return o
func keep() -> bool: # beside it, read back, and then in its place
	var p := dir.path_join("state.json")
	var s := JSON.stringify(state)
	var f := FileAccess.open(p + ".new", FileAccess.WRITE)
	if not f:
		return false
	f.store_string(s)
	f.close()
	if FileAccess.get_file_as_string(p + ".new") != s:
		return false
	for i in 6: # something else may have its hand on it for a moment: whoever looks for viruses, say
		if _name(p + ".new", p):
			return true
		OS.delay_msec(20 * (i + 1))
	return false
static func _name(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to)) == OK
## How long it is; -1: it cannot be looked at. The file is closed before anything else happens: Windows gives no other name to one that somebody still
## holds, and `FileAccess.open(p).get_length()` holds it for as long as the function runs.
static func _long(p: String) -> int:
	var f := FileAccess.open(p, FileAccess.READ)
	if not f:
		return -1
	var n := f.get_length()
	f.close()
	return n

# ---- the list
static func digest(b: PackedByteArray) -> PackedByteArray:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(b)
	return c.finish()
## {ok, why, list, id}. `fresh`: it has just come from outside; what is laid up here already may be past its day and older than the newest.
func open(envelope: String, fresh := true) -> Dictionary:
	var no := func(w: String) -> Dictionary: return {ok = false, why = w, list = {}, id = ""}
	var j := JSON.new()
	if envelope.length() > 200000 or j.parse(envelope) != OK or not j.data is Dictionary or not j.data.get("m") is String or not j.data.get("s") is String:
		return no.call("envelope")
	var raw := Marshalls.base64_to_raw(j.data.m)
	var sig := Marshalls.base64_to_raw(j.data.s)
	var good := false
	for k in keys: # the envelope may say which, but it is our own list that is asked
		if k is Dictionary and k.get("pem") is String and (not j.data.has("k") or k.get("id") == j.data.k):
			var pub := CryptoKey.new()
			if pub.load_from_string(k.pem, true) == OK and Crypto.new().verify(HashingContext.HASH_SHA256, digest(raw), sig, pub):
				good = true
				break
	if not good:
		return no.call("signature")
	var text := raw.get_string_from_utf8()
	if j.parse(text) != OK or not j.data is Dictionary or _twice(text):
		return no.call("list")
	var l: Dictionary = j.data
	var id := digest(raw).hex_encode()
	if l.get("game") != GAME or l.get("stage") != stage:
		return no.call("stage")
	if not _whole(l.get("seq")) or l.seq < 1 or not l.get("show") is String or not _whole(l.get("expires")):
		return no.call("list")
	if fresh:
		if float(l.expires) <= now():
			return no.call("expired")
		if int(l.seq) < int(state.get("seen", 0)):
			return no.call("older")
		if int(l.seq) == int(state.get("seen", 0)) and state.get("seen_id", "") and state.seen_id != id:
			return no.call("another with the same number")
	var t = l.get("targets", {}).get(target) if l.get("targets") is Dictionary else null
	if not t is Dictionary or not _whole(t.get("host")) or not t.get("base") is String or not t.get("packs") is Array:
		return no.call("target")
	if int(t.host) > HOST:
		return no.call("host")
	if t.base != base:
		return no.call("base")
	if t.packs.size() > PARCELS or not t.packs.all(func(q): return q is Dictionary and q.get("sha256") is String and _sha(q.sha256) and _whole(q.get("bytes")) and q.bytes > 0 and q.bytes <= MOST):
		return no.call("parcels")
	return {ok = true, why = "", list = {seq = int(l.seq), show = l.show, news = str(l.get("news", "")).left(200), packs = t.packs}, id = id}
static func _whole(v) -> bool:
	return (v is float or v is int) and float(v) == floorf(float(v)) and absf(v) < 1e15
static func _sha(s: String) -> bool:
	return s.length() == 64 and s.is_valid_hex_number() and s == s.to_lower()
## The same name twice in one list: two readers could understand two things by it.
static func _twice(s: String) -> bool:
	var seen := [{}]
	var i := 0
	while i < s.length():
		match s[i]:
			"{":
				seen.append({})
			"}":
				seen.pop_back()
				if seen.is_empty():
					return true
			"\"":
				var from := i + 1
				i += 1
				while i < s.length() and s[i] != "\"":
					i += 2 if s[i] == "\\" else 1
				var word := s.substr(from, i - from)
				var k := i + 1
				while k < s.length() and s[k] in [" ", "\n", "\t", "\r"]:
					k += 1
				if k < s.length() and s[k] == ":":
					if seen.back().has(word):
						return true
					seen.back()[word] = true
		i += 1
	return false

# ---- the parcels
func file(sha: String) -> String:
	return dir.path_join(sha + ".pck")
## "" when it is all it says it is. Asked again every time it is used.
func fits(q: Dictionary) -> String:
	var p := file(q.sha256)
	var n := _long(p)
	if n != int(q.bytes):
		return "missing" if n < 0 else "size"
	if FileAccess.get_sha256(p) != q.sha256:
		return "content"
	return inside(p)
## Looks at the names in a parcel without opening it to the game.
static func inside(p: String) -> String:
	var l := names(p)
	if l.is_empty():
		return "not a parcel"
	for n in l:
		var s: String = n.trim_prefix("res://")
		if ".." in s or s.begins_with("/") or ":" in s or "\\" in s or NEVER.any(func(k): return s == k or k.ends_with("/") and s.begins_with(k)) or LOOSE.any(func(k): return s.to_lower().ends_with(k)):
			return "forbidden: " + s
	return ""
## The table of contents of a .pck, as Godot 4.8 writes it (format 2 to 4). Empty: it is none, or one we do not know.
static func names(p: String) -> PackedStringArray:
	var o := PackedStringArray()
	var f := FileAccess.open(p, FileAccess.READ)
	if not f or f.get_length() < 100 or f.get_32() != 0x43504447:
		return o
	var form := f.get_32()
	f.get_32()
	f.get_32()
	f.get_32()
	if form < 2 or form > 4:
		return o
	var flags := f.get_32()
	f.get_64() # where the files begin
	if flags & 1: # the names themselves are locked: we do not make such
		return o
	if form >= 3:
		var at := f.get_64()
		if at <= 0 or at >= f.get_length():
			return o
		f.seek(at)
	else:
		for i in 16:
			f.get_32()
	var n := f.get_32()
	if n < 1 or n > 20000:
		return o
	for i in n:
		var long := f.get_32()
		if long < 1 or long > 1024 or f.eof_reached():
			return PackedStringArray()
		o.append(f.get_buffer(long).get_string_from_utf8())
		f.get_64()
		f.get_64()
		f.get_buffer(16)
		f.get_32()
	return o

# ---- over the line. `by`: a node of the tree, to hang the asking on
var stopped := false
func _call_(by: Node, path: String, more := PackedStringArray(), wait := 12., most := 1 << 20) -> Array: # [status, headers, body]
	for i in 2:
		var h := more.duplicate()
		if pass_:
			h.append("Authorization: Bearer " + pass_)
		var r := await _send(by, url + path, h, HTTPClient.METHOD_GET, "", wait, most)
		if r[0] != 401 or i > 0 or not await enter(by): # its time was up, or we had none: once more with a new one
			return r
	return [0, PackedStringArray(), PackedByteArray()]
static func _send(by: Node, to: String, h: PackedStringArray, how: int, what: String, wait: float, most: int) -> Array:
	var q := HTTPRequest.new()
	q.timeout = wait
	q.max_redirects = 0
	q.body_size_limit = most
	by.add_child(q)
	if q.request(to, h, how, what) != OK:
		q.queue_free()
		return [0, PackedStringArray(), PackedByteArray()]
	var r: Array = await q.request_completed
	q.queue_free()
	return [r[1] if r[0] == HTTPRequest.RESULT_SUCCESS else 0, r[2], r[3]]
## A pass for the place where the parcels lie. First one that was laid here for a letter not yet opened, then a new one from the island for the key of this
## computer. What is refused here is only the fetching: the game that is here is played as before.
func enter(by: Node) -> bool:
	var was := pass_
	pass_ = ""
	var at := where_.path_join("pass-%s.json" % stage)
	var d = _json(at)
	if d is Dictionary and d.get("pass") is String and d.get("until") is float and d.until > now() and d.pass != was and _word(d.pass):
		pass_ = d.pass
		return true
	_away(at)
	var k = _json("user://key.json")
	if island and k is Dictionary and k.get("url") == island and k.get("key") is String and _word(k.key):
		return _given(await _send(by, island + "/pass", PackedStringArray(["Authorization: Bearer " + k.key, "Content-Type: application/json"]), HTTPClient.METHOD_POST, "{}", 5., 4096))
	return false
func _given(r: Array) -> bool:
	var j := JSON.new()
	if r[0] == 200 and j.parse(r[2].get_string_from_utf8()) == OK and j.data is Dictionary and j.data.get("pass") is String and _word(j.data.pass):
		pass_ = j.data.pass
	return pass_ != ""
## Laid here by the game when a letter was still shut: for the start that follows (title.gd). It opens nothing on the island.
func lay_pass(p: String, until: float) -> bool:
	pass_ = p if _word(p) else ""
	if not able() or not pass_:
		return false
	var f := FileAccess.open(where_.path_join("pass-%s.json" % stage), FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify({"pass": p, "until": until}))
	f.close()
	return true
static func _word(s: String) -> bool: # nothing that could become a second line of a request
	if s.length() < 1 or s.length() > 400:
		return false
	for c in s:
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c in ["-", "_", ".", "~"]):
			return false
	return true
## Asks what is out. {ok, why, list, id, envelope}
func ask(by: Node, wait := 6.) -> Dictionary:
	var r := await _call_(by, "/%s/%s.json" % [stage, channel], PackedStringArray(), wait)
	if r[0] != 200:
		said = "far" if r[0] != 401 else "pass"
		return {ok = false, why = "nothing out" if r[0] == 404 else said, list = {}, id = "", envelope = ""}
	var e: String = r[2].get_string_from_utf8()
	var o := open(e)
	o.envelope = e
	said = o.why
	return o
## Whether this is something other than what is in use, and has not failed here before.
func new_to_us(o: Dictionary, using: String) -> bool:
	return o.ok and o.id != using and not o.id in state.bad
## Fetches what is not here yet. "" or why not. What has come so far stays, and is gone on with next time.
func fetch(by: Node, list: Dictionary) -> String:
	stopped = false
	var of := 0
	var done := 0
	for q in list.packs:
		of += int(q.bytes)
	var room := DirAccess.open(dir)
	if room and room.get_space_left() > 0 and room.get_space_left() < of + (64 << 20):
		return "room"
	for q in list.packs:
		if fits(q) != "":
			var why := await _one(by, q, done, of)
			if why:
				return why
		done += int(q.bytes)
		went.emit(done, of)
	return ""
func _one(by: Node, q: Dictionary, before: int, of: int) -> String:
	var part := dir.path_join(q.sha256 + ".part")
	var tries := 0
	var whole := int(q.bytes)
	while true:
		if stopped:
			return "stopped"
		var have := 0
		if FileAccess.file_exists(part):
			have = _long(part)
			if have < 0: # somebody else has it in hand; another time
				return "file"
			if have > whole:
				_away(part)
				have = 0
		if have == whole:
			break
		var to := mini(whole, have + CHUNK) - 1
		var r := await _call_(by, "/%s/packs/%s.pck" % [stage, q.sha256], PackedStringArray(["Range: bytes=%d-%d" % [have, to], "If-Range: \"%s\"" % q.sha256]), 90., maxi(CHUNK, whole) + 1024)
		var body: PackedByteArray = r[2]
		var fine: bool = r[0] == 206 and body.size() == to - have + 1 and _where(r[1]) == "bytes %d-%d/%d" % [have, to, whole]
		if r[0] == 200 and body.size() == whole: # it gave the whole of it: then from the beginning, and never glued on behind
			_away(part)
			fine = true
		if fine:
			var f := FileAccess.open(part, FileAccess.READ_WRITE) if FileAccess.file_exists(part) else FileAccess.open(part, FileAccess.WRITE)
			if not f:
				return _short(of)
			f.seek_end()
			var at := f.get_position()
			f.store_buffer(body)
			var wrote := f.get_error() == OK
			f.close()
			if not wrote or _long(part) != at + body.size():
				_away(part)
				return _short(of)
			tries = 0
			went.emit(before + at + body.size(), of)
		else:
			tries += 1
			if r[0] == 401:
				return "pass"
			if r[0] == 416: # it is not as long as the list says
				_away(part)
			if tries > 3:
				return "far"
			await by.get_tree().create_timer(.4 * tries).timeout
	if FileAccess.get_sha256(part) != q.sha256:
		_away(part) # nothing of it is kept, for nobody knows which part is wrong
		return "content"
	_away(file(q.sha256)) # an older one of that name was not what it said
	var named := false
	for i in 12: # what looks for viruses on Windows holds a new file for a while: up to five seconds
		named = _name(part, file(q.sha256))
		if named or not FileAccess.file_exists(part):
			break
		await by.get_tree().create_timer(.05 + .06 * i).timeout
	if not named: # it lies here whole under its other name, and the next start goes on from there
		return "file"
	var why := fits(q)
	if why:
		_away(file(q.sha256))
	return why
## It could not be written: is there no room, or is it something else?
func _short(of: int) -> String:
	var d := DirAccess.open(dir)
	return "room" if d and d.get_space_left() > 0 and d.get_space_left() < of + (64 << 20) else "file"
static func _where(h: PackedStringArray) -> String:
	for s in h:
		if s.to_lower().begins_with("content-range:"):
			return s.substr(14).strip_edges()
	return ""
static func _away(p: String) -> void:
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

# ---- in use
## Shut by hand before the game stood: that is not its fault.
func excuse() -> void:
	if able() and state.trying:
		state.trying = ""
		keep()
## It is all here and waits for the next start. False: it could not be written down.
func ready_(o: Dictionary) -> bool:
	state.next = o.envelope
	if int(o.list.seq) >= int(state.seen):
		state.seen = int(o.list.seq)
		state.seen_id = o.id
	return keep()
## At the start of the game: which to lay over it. {} when it is the bare game. One that was being tried and never arrived may have been cut off by the
## light going out: it gets one more try. After the second it is not used again here, and the one before it is.
func pick() -> Dictionary:
	if state.trying:
		_fall(state.trying)
		keep()
	for k in ["next", "good"]:
		if state[k]:
			var o := open(state[k], k == "next") # what has been played well with is good for ever; what was never used yet is not
			if o.ok and not o.id in state.bad and o.list.packs.all(func(q): return fits(q) == ""):
				o.envelope = state[k]
				return o
			if k == "next":
				state.next = ""
				keep()
	return {}
func _fall(id: String) -> void:
	state.falls[id] = int(state.falls.get(id, 0)) + 1
	state.trying = ""
	if state.falls[id] >= 2:
		state.bad = (state.bad + [id]).slice(-20)
		state.falls.erase(id)
		for k in ["next", "good"]:
			if state[k] and open(state[k], false).id == id:
				state[k] = ""
## What was laid over the game did not hold, and we are still here to say so. True: it is written down, so the next start will know better, and it is worth
## beginning anew by ourselves. Never without its being written down, and never more than a few times: a game that opens and shuts for ever is worse than one
## that says it cannot.
func fell(o: Dictionary) -> bool:
	if o:
		_fall(o.id)
	state.again += 1
	return o.size() > 0 and keep() and state.again <= 5
## Which to play when nothing new can be written down here: the one that has been played well with, for which nothing needs to be, or the bare game ({}).
func proven() -> Dictionary:
	var o := open(state.good, false) if state.good else {}
	if o and o.ok and not o.id in state.bad and o.list.packs.all(func(q): return fits(q) == ""):
		o.envelope = state.good
		return o
	return {}
## Lays them over the game, one after the other. "": done. "unwritten": nothing has been laid yet, but that it is being tried could not be written down, so it is
## not tried. "anew": some of it may lie there; this process is of no use any more.
func lay(o: Dictionary) -> String:
	if o.is_empty():
		return ""
	if o.envelope != state.good:
		state.trying = o.id
		if not keep():
			state.trying = ""
			return "unwritten"
	for q in o.list.packs:
		if not ProjectSettings.load_resource_pack(file(q.sha256), true):
			return "anew"
	return ""
## The game stands, with this: it is a good one, and what neither it nor the one before needs is thrown out.
func arrived(o: Dictionary) -> void:
	var was: String = state.good
	state.trying = ""
	state.again = 0
	_away(where_.path_join("pass-%s.json" % stage)) # it has done what it was for
	if o:
		state.falls.erase(o.id)
		state.good = o.envelope
		if state.next == o.envelope:
			state.next = ""
	if not keep():
		return
	var need := {}
	for e in [state.good, state.next, was]:
		if e:
			for q in open(e, false).list.get("packs", []):
				need[q.sha256] = true
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".pck") and not need.has(f.get_basename()):
			_away(dir.path_join(f))
