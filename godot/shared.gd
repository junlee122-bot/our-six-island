class_name Shared extends RefCounted
## What is done together (moshi-server/src/shared.ts): what went into the pot, who ate with whom, who signed whose birthday book.
## The island's server writes it, by its own clock, each thing once. Here it is only read and asked for: nothing is shown as done before the server has said so.
## An island played alone, or a server from before there was such a thing, says nothing of it, and then nothing of it is there to be seen or written on the calendar.
## What you had a part in is copied to your own page: r.deeds = {"soup-20467-0": {v: "warm", with: ["dowon"]}}.
var main: Node3D
var plan := {} # kind -> [first day, last day]
var rounds := {} # kind -> [{id, day, at (seconds), did: {what: {who: how}}}], only on a day that has some
var was := {} # kind -> the last round of yesterday
var books := {} # "born-2027-dowon" -> {who: which line}
var grown := [] # words that have been added to your picture since you last looked: [[who, word]]
var asking := {}
signal came(kind: String, k: String, who: String, v: String) # somebody did something, just now

func _init(m: Node3D) -> void:
	main = m
static func _whole(v) -> bool:
	return v is float or v is int
static func _round(q) -> Dictionary:
	if not q is Dictionary or not q.get("id") is String or not _whole(q.get("day")) or not _whole(q.get("at")) or not q.get("did") is Dictionary:
		return {}
	var o := {id = q.id, day = int(q.day), at = float(q.at) / 1000., did = {}}
	for k in q.did:
		if q.did[k] is Dictionary:
			o.did[k] = _names(q.did[k])
	return o
static func _names(d: Dictionary) -> Dictionary:
	var o := {}
	for w in d:
		if d[w] is String:
			o[str(w)] = d[w]
	return o
## `fresh`: you have only just come, and what you are told is how things stand, not what is happening.
func hear(o, fresh := false) -> void:
	var before := rounds
	var books_ := books
	plan = {}
	rounds = {}
	was = {}
	books = {}
	if not o is Dictionary:
		main.meal.hear(null, fresh)
		return
	if o.get("plan") is Dictionary:
		for k in o.plan:
			var p = o.plan[k]
			if p is Array and p.size() == 2 and p.all(_whole):
				plan[k] = [int(p[0]), int(p[1])]
	if o.get("rounds") is Dictionary:
		for k in o.rounds:
			if o.rounds[k] is Array:
				rounds[k] = o.rounds[k].map(_round).filter(func(q): return not q.is_empty())
	if o.get("was") is Dictionary:
		for k in o.was:
			var r := _round(o.was[k])
			if r:
				was[k] = r
	if o.get("books") is Dictionary:
		for k in o.books:
			if o.books[k] is Dictionary:
				books[k] = _names(o.books[k])
	main.meal.hear(o.get("meals"), fresh)
	_mine()
	if fresh:
		return
	for id in books:
		for w in books[id] if id.begins_with("born-") else {}:
			if books_.has(id) and not books_[id].has(w):
				came.emit("born", id, w, books[id][w])
	for id in books: # a picture hung, or a word more on it: `who` is whose picture it is
		if id.begins_with("name-") and books[id].size() > books_.get(id, {}).size():
			came.emit("name", "word", id.get_slice("-", 2), "")
	for kind in rounds:
		for r in rounds[kind]:
			var b: Array = before.get(kind, []).filter(func(q): return q.id == r.id)
			for k in r.did:
				for w in r.did[k]:
					if b.is_empty() or not b[0].did.get(k, {}).has(w):
						came.emit(kind, k, w, r.did[k][w])
static func clean(o) -> Dictionary:
	var l := {}
	if o is Dictionary:
		for id in o:
			if o[id] is Dictionary and o[id].get("v") is String and o[id].get("with") is Array:
				l[str(id)] = {v = o[id].v, with = o[id].with.filter(func(w): return w is String)}
				if Shared._whole(o[id].get("day")):
					l[str(id)].day = int(o[id].day)
	return l
## Into your own page goes what you had a part in, and with whom; those who join you later are added while the evening lasts.
func _mine() -> void:
	var r: Dictionary = main.purse.mine()
	var changed := false
	for q in rounds.get("soup", []) + ([was.soup] if was.has("soup") else []):
		var v := Shared.part(q, main.me.who)
		if v == "":
			continue
		var o := {v = v, with = q.did.eat.keys().filter(func(w): return w != main.me.who and q.did.eat[w] == "warm" and w in main.FRIENDS) if v == "warm" else []}
		if not r.has("deeds"):
			r.deeds = {}
		if r.deeds.get(q.id) != o:
			r.deeds[q.id] = o
			changed = true
	for q in rounds.get("lights", []) + ([was.lights] if was.has("lights") else []): # only an evening that you saw yourself, and those who saw it with you
		if q.did.get("see", {}).has(main.me.who):
			var o := {v = "%s/%s" % [q.did.get("send", {}).get(main.me.who, ""), q.did.get("wave", {}).get(main.me.who, "")], with = q.did.see.keys().filter(func(w): return w != main.me.who and w in main.FRIENDS), day = q.day}
			if not r.has("deeds"):
				r.deeds = {}
			if r.deeds.get(q.id) != o:
				r.deeds[q.id] = o
				changed = true
	for id in books.keys().filter(func(i): return i.begins_with("born-")): # your own book as it stands, and that you wrote in another's
		var l: Dictionary = books[id]
		var o := {}
		if id.get_slice("-", 2) == main.me.who:
			o = {v = "book", with = l.keys().map(func(w): return "%s:%s" % [w, l[w]])} if l else {}
		elif l.has(main.me.who):
			o = {v = "sign" + l[main.me.who], with = []}
		if o and r.get("deeds", {}).get(id) != o:
			if not r.has("deeds"):
				r.deeds = {}
			r.deeds[id] = o
			changed = true
	for id in books.keys().filter(func(i): return i.begins_with("name-")): # your own picture as it stands; and the word that you gave another
		var l: Dictionary = books[id]
		var whose: String = id.get_slice("-", 2)
		var had: Dictionary = r.get("deeds", {}).get(id, {})
		var o := {}
		if whose == main.me.who and LongName.parse(l.get(whose)):
			var p := LongName.of(whose, l)
			o = {v = l[whose], with = p.came.slice(1).map(func(q): return "%s:%02d" % q), day = int(had.get("day", Kst.day()))}
			grown.append_array(p.came.slice(1).filter(func(q): return not had.get("with", []).any(func(s): return s.begins_with(q[0] + ":"))))
		elif whose != main.me.who and LongName.number(l.get(main.me.who)):
			o = {v = l[main.me.who], with = [whose], day = int(had.get("day", Kst.day()))}
		if o and had != o:
			if not r.has("deeds"):
				r.deeds = {}
			r.deeds[id] = o
			changed = true
	if changed:
		main.keep()
## warm: at the fire with the others; kept: the bowl that was laid by; helped: had a hand in it and did not eat; or nothing.
static func part(q: Dictionary, who: String) -> String:
	if q.did.get("eat", {}).has(who):
		return q.did.eat[who]
	return "helped" if q.did.get("add", {}).has(who) or q.did.get("stir", {}).has(who) else ""

## The one that is on or comes next today, or {}.
func now(kind: String) -> Dictionary:
	var l: Array = rounds.get(kind, []).filter(func(q): return q.day == Kst.day())
	for q in l:
		if Kst.now() < q.at + 600.:
			return q
	return l[-1] if l else {}
func did(q: Dictionary, k: String) -> bool:
	return q.get("did", {}).get(k, {}).has(main.me.who)
## Asks for it to be written. then("" | why). The same thing is not asked twice at once; asked again later it is still the same thing.
func ask(id: String, k: String, v: String, then := Callable()) -> void:
	var key := id + k
	if asking.has(key):
		return
	asking[key] = true
	main.net.ask("/did", HTTPClient.METHOD_POST, JSON.stringify({id = id, k = k, v = v}), func(st, o):
		asking.erase(key)
		if o is Dictionary and o.has("shared") and main.net.newer(o, "shared"):
			hear(o.shared)
		if then.is_valid():
			then.call("" if st == 200 else str(o.get("error", "far")) if st == 409 and o is Dictionary else "far"))
