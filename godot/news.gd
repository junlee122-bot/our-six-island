class_name News extends RefCounted
## What is new on the island and needs no new game: words that hang somewhere, small things that stand about (content/now.json, changed by a parcel),
## and what the island says while you walk: a notice, and the hour of something that every game has already (moshi-server/src/release.ts).
## Only what this game knows is used. A thing it has never heard of simply is not there; nobody's way changes with it, for nothing here stands in the way.
const PLACES := {hall = "모시모시 회관", plaza = "광장", pier = "부두"}
var main: Node3D
var words := {} # what somebody says when it is looked at: [lines]
var things: Array = [] # {n, p, name, look, say: [lines]}
var live := {notice = null, events = []}
var told := {} # what has been said already, by its own name
var beat := 0.
var turn := 0

func _init(m: Node3D) -> void:
	main = m
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string("res://content/now.json")) == OK and j.data is Dictionary:
		lay(j.data)
static func _lines(v) -> Array:
	return v.filter(func(s): return s is String and s.length() in range(1, 121)).slice(0, 6) if v is Array else []
func lay(d: Dictionary) -> void:
	for q in things:
		q.n.queue_free()
	things = []
	words = {}
	if d.get("words") is Dictionary:
		for k in d.words:
			var l := _lines(d.words[k])
			if l and Shop.TELL.has(k):
				words[k] = l
	for o in d.get("things", []) if d.get("things") is Array else []:
		if things.size() > 23 or not o is Dictionary or not o.get("goods") is String or not o.get("at") is Array or o.at.size() != 3 or not o.at.all(func(v): return v is float) or not _lines(o.get("say")):
			continue
		if o.goods != o.goods.validate_filename() or not ResourceLoader.exists("res://goods/%s.scn" % o.goods):
			continue
		var p := Vector2(o.at[0], o.at[1])
		var n := Goods.make(o.goods)
		main.add_child(n)
		n.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
		n.rotation.y = o.at[2]
		things.append({n = n, p = p, name = str(o.get("name", "")).left(20), look = str(o.get("look", "들여다보기")).left(20), say = _lines(o.say)})
## For Shop.doing: what is said of k now.
func tells(k: String, l: Array) -> Array:
	return words.get(k, l)
func near() -> Dictionary:
	if main.shop.inside():
		return {}
	for q in things:
		if q.p.distance_to(main.P.p) < 1.35:
			return q
	return {}
func offer() -> Array:
	var q := near()
	return ["news", q.look] if q else []
func pressed() -> void:
	var q := near()
	if q.is_empty():
		return
	main.stop()
	main.face(main.P, q.p)
	main.play._work("peep", func():
		main.hud.note(q.name, q.say[turn % q.say.size()])
		turn += 1, .6)

# ---- what the island says
static func _when(v) -> bool:
	return v is float and v > 1.6e12 and v < 4e12
func hear(o) -> void:
	live = {notice = null, events = []}
	if not o is Dictionary:
		return
	var n = o.get("notice")
	if n is Dictionary and n.get("id") is String and n.get("text") is String and _when(n.get("until")):
		live.notice = {id = n.id, text = n.text.left(80), until = float(n.until) / 1000.}
	for e in o.get("events", []) if o.get("events") is Array else []:
		if e is Dictionary and e.get("id") is String and e.get("kind") == "gather" and PLACES.has(e.get("place")) and e.get("title") is String and _when(e.get("at")) and _when(e.get("until")):
			live.events.append({id = e.id, title = e.title.left(30), place = e.place, at = float(e.at) / 1000., until = float(e.until) / 1000.})
## What the calendar in the hall has written for today, or "".
func calendar() -> String:
	var now: float = main.net.now()
	for e in live.events:
		if now < e.until:
			var d := Kst.clock(e.at)
			return "%d월 %d일 %d시 %02d분, %s에서 %s." % [d.month, d.day, d.hour, d.minute, PLACES[e.place], e.title]
	return ""
func step(dt: float) -> void:
	beat += dt
	if beat < 1. or not main.started or main.title.visible or main.talking or main.nap.step != "" or main.story.running():
		return
	beat = 0.
	var now: float = main.net.now()
	if live.notice and now < live.notice.until and not told.has(live.notice.id):
		told[live.notice.id] = true
		main.toast(live.notice.text)
		return
	var left := Year.till(main, "day")
	if left > 0. and left < 120. and main.sky.time == "night" and (main.cards.on or main.yut.on or main.shop.id == "antique"): # what is going on goes on
		var k := "dawn%d" % int((now + left) / 60.)
		if not told.has(k) and left > 5.:
			told[k] = true
			main.toast("곧 해가 떠요. 하던 판은 마저 해도 돼요" if main.cards.on or main.yut.on else "곧 해가 떠요. 보던 것은 마저 봐도 돼요")
			return
	for e in live.events:
		if now >= e.at - 600. and now < e.at and not told.has(e.id + "-soon"):
			told[e.id + "-soon"] = true
			main.toast("잠시 뒤 %s에서 %s" % [PLACES[e.place], e.title])
			return
		if now >= e.at and now < e.until and not told.has(e.id): # whoever comes late still hears of it, once
			told[e.id] = true
			main.shop.ring_bell()
			main.toast("댕, 댕. %s에서 %s" % [PLACES[e.place], e.title])
			return
