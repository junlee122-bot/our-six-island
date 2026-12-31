class_name Ledger extends RefCounted
## Who lives on this island, as the island's own book says (moshi-server/src/ledger.ts). The game only reads it, and may ask.
## An island that has no such book, an older server, and a game played alone: there everyone lives, as it always was, and only the guests go home at night.
## What was told last is kept beside the key, so that the evening is right before the line is laid.
const HOUSE := {naru = "dock"} # who may move in, and the room that is then theirs
var main: Node3D
var way := "all"
var day := 0 # the island's day when we were told
var live := {} # who -> [house, since which day]
var coming := {} # {folk, nest, day}: asked, and not here yet

func _init(m: Node3D) -> void:
	main = m
func few() -> bool:
	return way == "few"
func lives(who: String) -> bool:
	return live.has(who) if few() else not Guests.is_guest(who)
func since(who: String) -> int:
	return int(live[who][1]) if few() and live.has(who) else -1
func room_open(k: String) -> bool: # a house that stands empty has no door to knock at
	return not HOUSE.values().has(k) or lives(HOUSE.find_key(k))
func _leaf() -> String:
	return main.book_at().get_base_dir().path_join("isle.json")
static func sound(d) -> bool:
	if not d is Dictionary or not d.get("way") in ["all", "few"]:
		return false
	if d.way == "all":
		return true
	return (d.get("day") is float or d.get("day") is int) and d.get("live") is Dictionary and d.live.values().all(func(h): return h is Array and h.size() == 2 and h[0] is String and (h[1] is float or h[1] is int)) \
		and (d.get("coming") == null or d.coming is Dictionary and d.coming.get("folk") is String and d.coming.get("nest") is String)
## At the start: what this island said last.
func recall() -> void:
	var o: Dictionary = Shelf.read(_leaf(), _word).page
	if o.get("url", "") == main.net.url and sound(o.get("isle")):
		_take(o.isle)
static func _word(d) -> String:
	return "ok" if d is Dictionary and d.get("url") is String and sound(d.get("isle")) else "broken"
## The island speaks. `null` from a server that knows nothing of it.
func hear(o) -> void:
	var was := [way, live.keys()]
	_take(o if sound(o) else {way = "all"})
	if main.net and main.net.url:
		Shelf.write(_leaf(), {url = main.net.url, isle = {way = way} if not few() else {way = way, day = day, live = live, coming = coming if coming else null}}, _word)
	if was != [way, live.keys()]:
		main.shop.hours() # whoever is in sight stays until you have gone
		main.guests.step(0., false)
func _take(o: Dictionary) -> void:
	way = o.way
	day = int(o.get("day", 0))
	live = o.live if way == "few" else {}
	coming = o.coming if way == "few" and o.get("coming") is Dictionary else {}
	if main.shop:
		main.shop.houses()
	if main.story:
		main.story.stay.marks()
		main.story.settle.marks()
## Asks the island whether somebody may stay. Your page goes first, for the island looks into it. then("" | why)
func ask(who: String, then: Callable) -> void:
	if not main.net.on():
		then.call("far")
		return
	var id := "stay-%s-%d-%d" % [who, int(Time.get_unix_time_from_system()), randi() % 100000]
	main.net.page.flush(func():
		main.net.ask("/isle", HTTPClient.METHOD_POST, JSON.stringify({id = id, folk = who}), func(st, o):
			if sound(o.get("isle")) and main.net.newer(o, "isle"):
				hear(o.isle)
			then.call("" if st == 200 else str(o.get("error", "far")) if st == 409 else "far")))
