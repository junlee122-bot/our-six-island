extends RefCounted
## What is new on the island: asked for, looked through, laid up, and only then used. This file, the first screen and the keys beside it are never
## changed by a parcel; they change only with a whole new game (HOST goes up by one).
##
## The list comes in one envelope {m, s, k}: m the list itself (base64, exactly as it was signed), s the signature, k which key. Nothing of the list is
## believed before the signature over those very bytes is good for one of the keys that came with this game (keys.json; private ones are never here).
## A parcel is named after what is in it (its SHA-256), so the list holds no addresses, and a name never means two things.
##
## Lies beside the saves, never among them: user://patch/<stage>/{state.json, <sha>.pck, <sha>.part}. Losing all of it loses nothing: the game that was
## installed is always whole by itself.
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
signal went(done: int, of: int)

func _init(where := "user://patch") -> void:
	var s = _json("res://server.json")
	var b = _json("res://boot/base.json")
	var k = _json("res://boot/keys.json")
	if s is Dictionary and b is Dictionary and k is Dictionary:
		stage = str(s.get("stage", ""))
		url = str(s.get("patch", "")).trim_suffix("/")
		target = str(b.get("target", ""))
		base = str(b.get("base", ""))
		keys = k.get(stage, []) if k.get(stage) is Array else []
	if not (url.begins_with("https://") or url.begins_with("http://127.0.0.1:")):
		url = ""
	dir = where.path_join(stage)
	if FileAccess.file_exists(where.path_join("trial-" + stage)): # laid there by the owner's own hand
		channel = "trial"
	if able():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		state = _state()
var dir := ""
func able() -> bool: # a game made without a place to ask, or without a key, is simply the game it is
	return url != "" and base != "" and target != "" and not keys.is_empty() and stage in ["test", "main"]
static func _json(p: String):
	var j := JSON.new()
	return j.data if FileAccess.file_exists(p) and j.parse(FileAccess.get_file_as_string(p)) == OK else null
func now() -> float:
	return clock.call() if clock.is_valid() else Time.get_unix_time_from_system()

# ---- what is laid up here
## good: the envelope this computer last played well with; next: one that is ready and waits; trying: being tried just now; bad: which did not start
func _state() -> Dictionary:
	var d = _json(dir.path_join("state.json"))
	var o := {good = "", next = "", trying = "", falls = {}, bad = [], seen = 0, seen_id = ""}
	if d is Dictionary:
		for k in ["good", "next", "trying", "seen_id"]:
			o[k] = d[k] if d.get(k) is String else ""
		o.bad = d.bad.filter(func(q): return q is String) if d.get("bad") is Array else []
		o.seen = int(d.seen) if d.get("seen") is float else 0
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
	return FileAccess.get_file_as_string(p + ".new") == s and DirAccess.rename_absolute(ProjectSettings.globalize_path(p + ".new"), ProjectSettings.globalize_path(p)) == OK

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
	var f := FileAccess.open(p, FileAccess.READ)
	if not f:
		return "missing"
	var n := f.get_length()
	f.close()
	if n != int(q.bytes):
		return "size"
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
	var q := HTTPRequest.new()
	q.timeout = wait
	q.max_redirects = 0
	q.body_size_limit = most
	by.add_child(q)
	if q.request(url + path, more) != OK:
		q.queue_free()
		return [0, PackedStringArray(), PackedByteArray()]
	var r: Array = await q.request_completed
	q.queue_free()
	return [r[1] if r[0] == HTTPRequest.RESULT_SUCCESS else 0, r[2], r[3]]
## Asks what is out. {ok, why, list, id, envelope}
func ask(by: Node, wait := 6.) -> Dictionary:
	var r := await _call_(by, "/%s/%s.json" % [stage, channel], PackedStringArray(), wait)
	if r[0] != 200:
		said = "far"
		return {ok = false, why = "nothing out" if r[0] == 404 else "far", list = {}, id = "", envelope = ""}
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
			var g := FileAccess.open(part, FileAccess.READ)
			have = g.get_length() if g else 0
			g = null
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
				return "room"
			f.seek_end()
			var at := f.get_position()
			f.store_buffer(body)
			var wrote := f.get_error() == OK
			f.close()
			if not wrote or FileAccess.open(part, FileAccess.READ).get_length() != at + body.size():
				_away(part)
				return "room"
			tries = 0
			went.emit(before + at + body.size(), of)
		else:
			tries += 1
			if r[0] == 416: # it is not as long as the list says
				_away(part)
			if tries > 3:
				return "far"
			await by.get_tree().create_timer(.4 * tries).timeout
	var full := ProjectSettings.globalize_path(file(q.sha256))
	if FileAccess.get_sha256(part) != q.sha256:
		_away(part) # nothing of it is kept, for nobody knows which part is wrong
		return "content"
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(part), full) != OK:
		return "room"
	var why := fits(q)
	if why:
		_away(file(q.sha256))
	return why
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
		var id: String = state.trying
		state.falls[id] = int(state.falls.get(id, 0)) + 1
		if state.falls[id] >= 2:
			state.bad = (state.bad + [id]).slice(-20)
			state.falls.erase(id)
			state.next = ""
		state.trying = ""
		keep()
	for k in ["next", "good"]:
		if state[k]:
			var o := open(state[k], false)
			if o.ok and not o.id in state.bad and o.list.packs.all(func(q): return fits(q) == ""):
				o.envelope = state[k]
				return o
			if k == "next":
				state.next = ""
				keep()
	return {}
## Lays them over the game, one after the other. False: from here on this process is of no use, and has to begin anew.
func lay(o: Dictionary) -> bool:
	if o.is_empty():
		return true
	if o.envelope != state.good:
		state.trying = o.id
		if not keep():
			return false
	for q in o.list.packs:
		if not ProjectSettings.load_resource_pack(file(q.sha256), true):
			return false
	return true
## The game stands, with this: it is a good one, and what neither it nor the one before needs is thrown out.
func arrived(o: Dictionary) -> void:
	var was: String = state.good
	state.trying = ""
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
