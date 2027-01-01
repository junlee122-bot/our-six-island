class_name Presents extends RefCounted
## One piece of clothing from each neighbour, once to each friend (design paper 46, words/gifts.json). It is for the time you have had together:
## something you did by the way, and that they know you well enough, in whichever order. Nobody is told of it before, nothing runs out, and it changes nothing between you.
## In your own page, mine().gifts: did {what you did: day}, no {who: the day you said later; "*": the day you last got one}, days {who: [the last day you were here, how many]}, seen {who: the day they saw you in it}.
## That you have it is written among your clothes and nowhere else.
const PATIENCE := 3 # days on which you were here without the chance: then they find another way to begin
static var book := {}
var main: Node3D
var who := ""
var step := "" # "offer", "got" (wear it now?), "worn"

func _init(m: Node3D) -> void:
	main = m
	words()
static func words() -> Dictionary:
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string("res://words/gifts.json"))
	return book
static func blank() -> Dictionary:
	return {did = {}, no = {}, days = {}, seen = {}}
static func clean(o) -> Dictionary:
	var c := blank()
	if o is Dictionary:
		for k in c:
			if o.get(k) is Dictionary:
				for q in o[k]:
					var v = o[k][q]
					if k == "days":
						if v is Array and v.size() == 2 and v.all(func(n): return n is float or n is int):
							c[k][str(q)] = [int(v[0]), int(v[1])]
					elif v is float or v is int:
						c[k][str(q)] = int(v)
	return c
func mine() -> Dictionary:
	return main.purse.mine().get_or_add("gifts", blank())
## Something somebody would remember. Written down the first time only.
func did(what: String) -> void:
	for q in words().values():
		if (q.deed == what or what in q.get("by", [])) and not mine().did.has(q.deed):
			mine().did[q.deed] = Purse.day()
## What comes of meeting them: on a second day, in the rain, under an umbrella, by lantern light.
func met(w: String) -> void:
	if not words().has(w) or not main.me.who in main.purse.all:
		return
	var k: String = words()[w].deed
	if k.begins_with("twice:"):
		if not mine().did.has("once:" + w):
			mine().did["once:" + w] = Purse.day()
		elif mine().did["once:" + w] != Purse.day():
			did(k)
	elif k == "brolly" and main.P.fig.parts.umbrella.visible or k == "storm" and main.sky.weather in ["rain", "snow"] or k == "lamplight" and main.sky.time in ["dusk", "night"]:
		did(k)
func done(what: String) -> bool: # also what the page tells from before there was anything to write down
	var m: Dictionary = main.purse.mine()
	return mine().did.has(what) or what == "anvil" and int(main.bond.of("ttukkang").get(main.story.route("ttukkang"), {}).get("done", 0)) > 0 or what == "ashore" and int(m.get("arrive", 3)) >= 3 or what == "sown" and not m.crops.is_empty() or what == "snap" and not m.get("snaps", []).is_empty()
func has(w: String) -> bool:
	return main.purse.has("top", words()[w].id)
func known_well(w: String) -> bool:
	return int(main.bond.of(w).n) >= int(words()[w].need)
## Counts the days on which you were here and it could not be, for everybody who would like to. Asked at every beginning of a talk.
func count() -> void:
	for w in words():
		if Figure.rail().has(words()[w].id) and main.bond.all().has(w) and not has(w) and known_well(w) and not done(words()[w].deed):
			var q: Array = mine().days.get_or_add(w, [-1, 0])
			if q[0] != Purse.day():
				mine().days[w] = [Purse.day(), q[1] + 1]
func due(w: String) -> bool:
	return words().has(w) and Figure.rail().has(words()[w].id) and known_well(w) and not has(w) and int(mine().no.get(w, -1)) != Purse.day() and int(mine().no.get("*", -1)) != Purse.day() and (done(words()[w].deed) or int(mine().days.get(w, [0, 0])[1]) > PATIENCE)
func opening(w: String) -> Array:
	drop()
	if not words().has(w) or not main.me.who in main.purse.all or main.story.running() or main.story.visit.shown or main.harvest.asks(w) + main.letters.asks(w) or main.story.asks(w).any(func(a): return a[1] is String and (a[1] in ["story", "stay_home"] or a[1].begins_with("settle"))): # something larger first
		return []
	var q: Dictionary = words()[w]
	if has(w) and not mine().seen.has(w) and main.me.top == q.id:
		step = "worn"
	elif due(w):
		step = "offer"
	else:
		return []
	who = w
	return ["", (q.worn if step == "worn" else q.say if done(q.deed) else q.plain).map(func(l): return str(l).replace("{me}", main.bond.me()))]
func on() -> bool:
	return who != ""
func drop() -> void:
	who = ""
	step = ""
func asks(w: String) -> Array:
	if not on() or w != who:
		return []
	return {offer = [["받을게", "gift_yes"], ["이따 볼게", "gift_no"]], got = [["지금 입어 보기", "gift_wear"], ["고이 접어 두기", "gift_fold"]]}.get(step, [])
func answer(k: String) -> void:
	var w := who
	match k:
		"gift_no":
			mine().no[w] = Purse.day()
			drop()
			main.keep()
			main.choices()
		"gift_yes":
			if not take(w):
				drop()
				main.choices()
				return
			step = "got"
			main.hud.box.visible = false
			main.come_near()
			main.carry.deal("parcel", main.mate.fig, main.P.fig, "like", main.still(func():
				main.carry.drop()
				main.hud.box.visible = true
				main.choices()))
		_:
			if k == "gift_wear" and has(w):
				main.me.top = words()[w].id
				main.twirl(func(): main.put_on(main.me))
				main.keep()
			drop()
			main.choices()
## It hangs in the wardrobe from the moment you say yes, whatever happens to the parcel.
func take(w: String) -> bool:
	var id: String = words()[w].id
	if has(w) or not Figure.rail().has(id):
		return false
	main.purse.mine().own.append("top:" + id)
	mine().no.erase(w)
	mine().no["*"] = Purse.day() # one a day is enough: whoever knows everybody well already is not handed twenty-four in a row
	mine().days.erase(w)
	main.hud.gain("%s · 옷장에 넣었어요" % Figure.rail()[id].name)
	main.keep()
	return true
## The last line has been read.
func finish() -> void:
	if step == "worn":
		mine().seen[who] = Purse.day()
		drop()
		main.keep()
