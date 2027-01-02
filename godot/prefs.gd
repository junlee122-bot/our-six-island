class_name Prefs extends RefCounted
## What each player likes, kept on their own computer.
const ROWS := [["눈 돌리는 빠르기", "look", [[.6, "느리게"], [1., "보통"], [1.6, "빠르게"]]], ["위아래", "flip", [[false, "그대로"], [true, "뒤집기"]]], ["글자 크기", "text", [[1., "보통"], [1.15, "크게"], [1.3, "더 크게"]]],
	["카드 자리에서", "cards", [["auto", "알아서"], ["first", "내 눈"], ["wide", "넓게"]]], ["놀라는 연출", "calm", [[false, "다"], [true, "잔잔하게"]]]]
static var now := {look = 1., flip = false, text = 1., cards = "auto", calm = false, chat_motion = true, net = false} # net: has been told of it
static func path() -> String:
	return "user://settings.json"
static func open() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path())) if FileAccess.file_exists(path()) else null
	if d is Dictionary:
		for r in ROWS:
			for o in r[2]:
				if d.has(r[1]) and typeof(d[r[1]]) == typeof(o[0]) and d[r[1]] == o[0]:
					now[r[1]] = o[0]
		now.chat_motion = d.get("chat_motion", true) != false
		now.net = d.get("net") is bool and d.net
static func put(k: String, v, save := true) -> void:
	now[k] = v
	var f := FileAccess.open(path(), FileAccess.WRITE) if save else null
	if f:
		f.store_string(JSON.stringify(now))
