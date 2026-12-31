class_name Salon extends RefCounted
## Gwen's chair: which cuts are on the board this month, the colours in her drawer, what each costs. Any cut fits anybody.
## The board changes with the month and every cut comes back the next year at the latest; one you have had stays yours.
const PRICE := {hair = 900, dye = 600, tips = 400}
const DYES := {
	ink = ["먹색", "#2f2a2e"], cocoa = ["코코아", "#4f3730"], chestnut = ["밤색", "#74452f"], copper = ["구리색", "#b06038"], honey = ["꿀색", "#c79a5a"], cream = ["크림 금발", "#e6d0a4"],
	milktea = ["밀크티", "#b4937a"], ash = ["잿빛 갈색", "#7c7068"], olive = ["올리브", "#6d6a4a"], silver = ["은빛", "#cfced5"], wine = ["포도주", "#76303f"], cherry = ["앵두", "#bd4450"],
	rose = ["마른 장미", "#c98a90"], lavender = ["라벤더", "#9b8eb4"], night = ["밤바다", "#35456b"], sky = ["흐린 하늘", "#88aec6"], teal = ["깊은 물", "#3f7c82"], mint = ["박하", "#a0cdbc"],
	dowon_miku = ["미쿠색", "#39c5bb"]}
const ONLY := {dowon_miku = "dowon"} # everybody sees this colour; one friend alone can choose it, at any time and for nothing
const STARTERS := ["h_crop", "h_tail", "h_curl", "h_mid", "h_long", "h_low"] # before the first boat (boarding.gd)
static var book := {}
static var today := 0 # a month to pretend it is, for photographs and tests

static func list() -> Dictionary:
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string("res://people/salon.json"))
	return book
static func cuts() -> Dictionary:
	return list().cuts
static func month() -> int:
	return today if today else Kst.date().month
static func on_board(id: String, m := month()) -> bool:
	return not cuts().has(id) or m in cuts()[id].months.map(func(k): return int(k)) # the friends' own cuts are always there
static func board(m := month()) -> Array:
	return cuts().keys().filter(func(k): return on_board(k, m))
## The next month it can be had.
static func when(id: String) -> int:
	for i in 12:
		var m := (month() - 1 + i) % 12 + 1
		if on_board(id, m):
			return m
	return 0
static func price(slot: String) -> int:
	return PRICE[slot]
static func known(slot: String, id: String) -> bool:
	return cuts().has(id) or list().friends.has(id) if slot == "hair" else DYES.has(id)

static func allowed(who: String, dye: String) -> bool:
	return ONLY.get(dye, who) == who
static func dyes(who: String) -> Array:
	return [""] + ONLY.keys().filter(func(k): return ONLY[k] == who) + DYES.keys().filter(func(k): return not ONLY.has(k))

# ---- colour. "" is the colour you came with.
static func colour(who: String, dye: String) -> Color:
	if DYES.has(dye):
		return Color(DYES[dye][1])
	var c: Array = list().friends[who].colour
	return Color(c[0] / 255., c[1] / 255., c[2] / 255.)
## How bright the drawing of this hair is by itself; colour is laid over that.
static func ground(id: String) -> float:
	return float((cuts()[id] if cuts().has(id) else list().friends[id]).of) / 255.
static func paint(mt: ShaderMaterial, id: String, who: String, dye: String, tips: String) -> void:
	var c := colour(who, dye)
	var e := colour(who, tips) if tips else c
	var g := ground(id)
	mt.set_shader_parameter("dyed", 1.)
	mt.set_shader_parameter("dye", Vector3(c.r, c.g, c.b))
	mt.set_shader_parameter("tip", Vector3(e.r, e.g, e.b))
	mt.set_shader_parameter("ground", g)
	mt.set_shader_parameter("grain", .3 if g < .24 else .85)
	mt.set_shader_parameter("tint", Vector3(.84, .93, 1.16) if c.get_luminance() < .05 else Vector3.ONE)
static func brow(who: String, dye: String) -> Vector3:
	var c := colour(who, dye)
	c = c * lerpf(.95, .6, clampf(c.v, 0., 1.))
	return Vector3(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2))
