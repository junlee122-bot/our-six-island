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

## A copy under another name, the last five of each kind. False: there is no copy.
static func lay_by(path: String, why: String) -> bool:
	if FileAccess.file_exists(path):
		var to := "%s.%s-%s" % [path, why, Time.get_datetime_string_from_system().replace(":", "").replace("-", "")]
		if DirAccess.copy_absolute(_abs(path), _abs(to)) != OK or FileAccess.get_file_as_string(to) != FileAccess.get_file_as_string(path):
			return false
		_few(path.get_base_dir(), path.get_file() + "." + why + "-", 5)
	return true
static func _few(dir: String, begins: String, most: int) -> void:
	var l := Array(DirAccess.get_files_at(dir)).filter(func(f): return f.begins_with(begins))
	l.sort()
	for f in l.slice(0, maxi(0, l.size() - most)):
		DirAccess.remove_absolute(_abs(dir.path_join(f)))
## One copy a day, the first time it is opened: the last fourteen days it was played.
static func daily(path: String) -> void:
	var dir := path.get_base_dir().path_join("days")
	var to := dir.path_join(Time.get_date_string_from_system() + ".json")
	if not FileAccess.file_exists(to):
		DirAccess.make_dir_recursive_absolute(_abs(dir))
		DirAccess.copy_absolute(_abs(path), _abs(to))
		_few(dir, "", 14)
## [{day, path, page}] that can be read, the newest first.
static func days(path: String, sound: Callable) -> Array:
	var dir := path.get_base_dir().path_join("days")
	var l := []
	for f in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(_abs(dir)) else PackedStringArray():
		if f.ends_with(".json"):
			var o := _read(dir.path_join(f), sound)
			if o.state == "ok":
				l.push_front({day = f.get_basename(), path = dir.path_join(f), page = o.page})
	return l
## That day's page becomes the newest; what was there is laid by.
static func from_day(path: String, day: String) -> bool:
	if not lay_by(path, "before-day"):
		return false
	return DirAccess.copy_absolute(_abs(day), _abs(path)) == OK
