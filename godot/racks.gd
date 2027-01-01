class_name Racks extends RefCounted
## What hangs where on which day (design paper 46). The same for everybody: it goes by the island's day alone (kst.gd), never by what somebody has.
## In the clothes shop: eight things that are always there, two pairs of shoes that come round all the year, four of the season. At the lantern shop four of those.
## What a neighbour gives is sold nowhere. What is yours you may wear in any season.
const TERMS := ["winter", "spring", "summer", "autumn"]
const TERM := {spring = "봄", summer = "여름", autumn = "가을", winter = "겨울"}
## The season of the calendar for the rack and the soil: March to May is spring. Purse.season() is the coarser one and stays as it was.
static func term(d := Kst.day()) -> String:
	return TERMS[Kst.date(d).month % 12 / 3]
## The first day of the next time it is that season, or today.
static func till(t: String, d := Kst.day()) -> int:
	while term(d) != t:
		var o := Kst.date(d)
		d = Kst.number(o.year + o.month / 12, o.month % 12 + 1, 1)
	return d
## Where a piece comes from: first (everybody's from the start), always, shoes, a season, gift, or "" when it is not one of these.
static func sold(id: String) -> String:
	var g: Dictionary = Figure.rail().get(id, {})
	return "" if g.is_empty() else "first" if g.get("set") else str(g.get("sold", g.season))
static func from(id: String) -> String: # the neighbour whose present it is
	return str(Figure.rail().get(id, {}).get("from", ""))
static func of(kind: String) -> Array:
	var l := Figure.rail().keys().filter(func(k): return sold(k) == kind)
	l.sort()
	return l
static func _round(l: Array, at: int, n: int) -> Array: # n of them from there on, and past the end again from the front
	return range(mini(n, l.size())).map(func(i): return l[posmod(at + i, l.size())])
static func shoes(d: int) -> Array:
	return _round(of("shoes"), 2 * d, 2)
static func seasonal(d: int) -> Array:
	return _round(of(term(d)), 3 * d, 4)
static func clothes(d := Kst.day()) -> Array:
	return of("always") + shoes(d) + seasonal(d)
## One of yesterday's stays.
static func lamps(d := Kst.day()) -> Array:
	return _round(of("always"), d - 1, 2) + shoes(d).slice(0, 1) + seasonal(d).slice(0, 1)
## Whether this may be paid for at that counter on that day. A friend's own first clothes are sewn in the clothes shop whenever you ask.
static func may(id: String, shop: String, d := Kst.day()) -> bool:
	if id in Purse.PALS:
		return shop == "clothes"
	return id in (clothes(d) if shop == "clothes" else lamps(d) if shop == "goods" else [])
## When or where it can be had, in a few words; nothing when it hangs in the clothes shop today.
static func when(id: String, d := Kst.day()) -> String:
	var k := sold(id)
	if k == "gift":
		return "%s의 선물" % Cast.named(from(id))
	if k == "" or k == "first" or may(id, "clothes", d):
		return ""
	if k == "shoes" or k == term(d):
		for i in range(1, 60):
			if term(d + i) == k and id in seasonal(d + i) or k == "shoes" and id in shoes(d + i):
				return "내일 걸려요" if i == 1 else "%d일 뒤에 걸려요" % i
	return TERM.get(k, "곧") + "에 돌아와요"

# ---- what goes well together: suggestions, nothing that is bought or owned of itself
static var looks_: Array = []
static func looks() -> Array: # only those of which every piece is made
	if looks_.is_empty():
		looks_ = (JSON.parse_string(FileAccess.get_file_as_string("res://words/looks.json")) as Array).filter(func(q): return ["top", "bottom", "shoes"].all(func(s): return Figure.rail().has(q[s])))
	return looks_
