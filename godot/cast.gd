class_name Cast extends RefCounted
## Everybody there is on the island, neighbours and guests: words/cast.json, one line for each (design paper 41). There is no number they may not pass.
## The id is for good. Names, work, houses and the order of the lines may change; what is written in a book or on the server goes by the id alone.
## Four things are told apart: who is known to the game (here), who lives on this island (ledger.gd), who has come for today (guests.gd, days.gd),
## and who stands before your eyes (the crowd, and what the camera sees).
## Whoever has no line of their own yet for something still talks, plainly; whoever has no picture is a name; whoever has no body stays on the mainland.
const FILE := "res://words/cast.json"
const KINDS := ["neighbour", "guest"]
const PLAIN := {"hello": "안녕하세요. 처음 뵙네요.", "again": "또 만났네요.", "long": "오랜만이에요. 잘 지냈어요?", "bye": "또 봐요.", "morning": "좋은 아침이에요.", "dusk": "해가 길게 눕네요.", "night": "늦었네요. 조심히 들어가요.",
	"rain": "비가 와요. 처마 밑이 좋겠어요.", "snow": "눈이 와요. 발밑 조심해요.", "14": "이제 멀리서도 알아보겠어요.", "30": "여기 오면 {me} 씨부터 찾게 돼요.", "60": "{me} 씨랑 있으면 조용한 것도 좋아요.", "100": "늘 여기 있어 줘서 고마워요.",
	"love": "이거, 정말 좋아하는 거예요. 고마워요.", "like": "고마워요. 잘 쓸게요.", "hate": "음… 마음만 받을게요."}
static var rows := [] # in the order they are written down
static var by := {} # id -> row
static var come := [] # guests(), asked for in every frame

static func read(l) -> String: # the whole of it or nothing: with one mistake in it the last good one stays. "" or what is wrong
	if not l is Array or l.is_empty():
		return "no list"
	var o := {}
	for r in l:
		if not r is Dictionary or not r.get("id") is String or not r.id.is_valid_ascii_identifier() or r.id != r.id.to_lower() or r.id.length() > 24:
			return "no id"
		if o.has(r.id):
			return "twice: " + r.id
		if not r.get("name") is String or r.name == "" or not r.get("kind") in KINDS:
			return "no name or kind: " + r.id
		if r.has("at") and not (r.at is Array and r.at.size() == 3 and r.at.all(func(v): return v is float or v is int)):
			return "nowhere: " + r.id
		o[r.id] = r
	rows = l
	by = o
	come = l.filter(func(r): return r.kind == "guest" and r.has("at")).map(func(r): return [r.id, r.name, {day = r.at, dusk = r.get("dusk", r.at)}])
	return ""
static func _all() -> Array:
	if rows.is_empty():
		var why := read(JSON.parse_string(FileAccess.get_file_as_string(FILE)))
		if why:
			push_error("cast.json: " + why)
	return rows
static func ids() -> Array:
	return _all().map(func(r): return r.id)
static func has(w: String) -> bool:
	_all()
	return by.has(w)
static func row(w: String) -> Dictionary:
	return by[w] if has(w) else {}
static func named(w: String) -> String:
	return row(w).get("name", w)
static func work(w: String) -> String:
	return row(w).get("work", "")
static func guest(w: String) -> bool:
	return row(w).get("kind") == "guest"
## Whoever has a body and a place, for the crowd: [id, name, x, z, which way, "idle"]. 가붕 has a round of their own.
static func spots() -> Array:
	return _all().filter(func(r): return r.has("at")).map(func(r): return [r.id, r.name, r.at[0], r.at[1], r.at[2], "idle"])
static func guests() -> Array:
	_all()
	return come
## How they are: `first` how readily they go up to somebody, `yes` how readily they join in, `crowd` how well they bear noise, one to five each.
static func temper(w: String) -> Dictionary:
	return row(w).get("temper", {})
static func plain(w: String, k: String) -> String:
	return row(w).get("lines", {}).get(k, PLAIN.get(k, ""))
## The numbers that are never to be mistaken for one another.
static func count(main: Node3D) -> Dictionary:
	var here: Array = main.crowd.filter(func(q): return has(q.who) and q.p.y > Guests.AWAY.y * .5).map(func(q): return q.who) + ["gabung"]
	return {known = _all().size(), live = ids().filter(func(w): return main.ledger.lives(w)).size(), visiting = here.filter(func(w): return not main.ledger.lives(w)).size(),
		seen = main.crowd.filter(func(q): return has(q.who) and q.fig.root.is_visible_in_tree() and q.fig.root.global_position.distance_to(main.cam.global_position) < 60. and main.cam.is_position_in_frustum(q.fig.root.global_position + Vector3.UP)).size()}
