class_name Shelf extends RefCounted
## A page of JSON on this computer. A page that cannot be read is never written over; the one before the last is always kept beside it.
## `sound` says of what was read: "ok", "broken" or "newer".

## {state = "none", "ok", "broken", "newer"; page = what it says when it is ok}
static func read(path: String, sound: Callable) -> Dictionary:
	if FileAccess.file_exists(path):
		return _read(path, sound)
	if FileAccess.file_exists(path + ".new"): # the lights went out between two renames: the new one was already whole
		var o := _read(path + ".new", sound)
		if o.state == "ok":
			return o
	return {state = "broken" if FileAccess.file_exists(path + ".bak") else "none", page = {}}
static func before(path: String, sound: Callable) -> Dictionary:
	return _read(path + ".bak", sound) if FileAccess.file_exists(path + ".bak") else {state = "none", page = {}}
static func _read(path: String, sound: Callable) -> Dictionary:
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return {state = "broken", page = {}}
	var s: String = sound.call(j.data)
	return {state = s, page = j.data if s == "ok" else {}}

## Written beside it, read back, and only then put in its place. False: nothing has changed.
static func write(path: String, page: Dictionary, sound: Callable) -> bool:
	var s := JSON.stringify(page, "", false)
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if not f:
		return false
	f.store_string(s)
	f.close()
	if FileAccess.get_file_as_string(path + ".new") != s:
		return false
	if FileAccess.file_exists(path):
		var was: String = _read(path, sound).state
		if was == "newer":
			return false
		if was == "broken": # harmed while we played
			aside(path)
		elif not _move(path, path + ".bak"):
			return false
	return _move(path + ".new", path)
## Out of the way, under a name of its own, for whoever may still mend it.
static func aside(path: String) -> void:
	if FileAccess.file_exists(path):
		var when := Time.get_datetime_string_from_system().replace(":", "").replace("-", "")
		var to := "%s.broken-%s" % [path, when]
		var i := 1
		while FileAccess.file_exists(to):
			i += 1
			to = "%s.broken-%s-%d" % [path, when, i]
		_move(path, to)
## The one before the last becomes the last. The other is laid aside, not lost.
static func turn_back(path: String) -> bool:
	aside(path)
	return DirAccess.copy_absolute(_abs(path + ".bak"), _abs(path)) == OK
static func _move(a: String, b: String) -> bool:
	return DirAccess.rename_absolute(_abs(a), _abs(b)) == OK
static func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)
