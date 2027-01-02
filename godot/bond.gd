class_name Bond extends RefCounted
## 정: how close one friend and one resident are, 0 to 100, never less than it was. Each friend has their own with everybody.
## What it opens: how they speak (words/lines.json), what they write (words/letters.json). The rules are design papers 3, 13 and 19.
const FULL := 100
const DAILY := 6 # with one resident in one day; a day begins at five in the morning
const HELLO := 2
const LIKE := {love = 5, like = 3, hate = 0}
const REPLY := 3
const STEPS := [14, 30, 45, 60, 100]
const NAMED := {0: "처음 만난 사이", 14: "아는 사이", 30: "친한 사이", 45: "속을 보여 주는 사이", 60: "단짝", 100: "가족 같은 사이"}
const AGAIN := 7 # days until the same line comes back
const A_DAY := 3 # letters in one morning
const PILED := 5 # after some days away
const ANSWERS := ["고마워, 잘 읽었어.", "곧 놀러 갈게.", "요즘 바빠. 그래도 읽고 힘났어."]
## What is really in the envelope. Everything else named in a letter is kept with it as a keepsake until the game has such a thing.
const INSIDE := {"jeong:0": ["seed_radish", 3], "nasera:0": ["seed_carrot", 3], "volibas:0": ["honey", 1], "bongmison:14": ["radish", 1], "frieren:14": ["seed_strawberry", 3]}
static var said: Dictionary
static var wrote: Dictionary
static var before: Dictionary # what they write or say instead while a chapter has not been lived through
var main: Node3D
var told := {} # what is being said now: {who, key}. It counts once it has been read to the end.

func _init(m: Node3D) -> void:
	main = m
	if said.is_empty():
		said = JSON.parse_string(FileAccess.get_file_as_string("res://words/lines.json"))
		wrote = JSON.parse_string(FileAccess.get_file_as_string("res://words/letters.json"))
		before = JSON.parse_string(FileAccess.get_file_as_string("res://words/before.json"))

static func fresh() -> Dictionary:
	return {n = 0, met = -1, last = -1, day = -1, up = 0, hi = -1, gift = -1, said = {}, tastes = {}, reached = {}}
func all() -> Dictionary:
	return main.purse.mine().bond
func of(who: String) -> Dictionary:
	if not all().has(who):
		all()[who] = fresh()
	return all()[who]
func today(who: String) -> bool: # you have spoken already since this morning
	return all().has(who) and int(all()[who].hi) == Purse.day()
func met(who: String) -> bool:
	return all().has(who) and int(all()[who].met) >= 0
static func step(n: int) -> int:
	var o := 0
	for s in STEPS:
		if n >= s:
			o = s
	return o
## Who the two are, 호현 and 나세라: whose words and which chapters. It says nothing of whether they are together now (design papers 11 and 36).
func pair(who: String) -> bool:
	return who == "nasera" and main.me.who == "hohyeon"
func me() -> String:
	return main.NAMES[main.me.who]

## The last island's day that is written down here.
func last_day() -> int:
	return int(all().values().reduce(func(d, r): return maxi(d, maxi(int(r.get("day", -1)), int(r.get("last", -1)))), -1))

# ---- closer
## Adds what there is still room for today. Never less, never more than a hundred, and nothing is carried over to tomorrow.
func add(who: String, want: int, late := 0.) -> int:
	var r := of(who)
	var today := Purse.day()
	if int(r.day) != today:
		r.day = today
		r.up = 0
	var got := clampi(want, 0, mini(DAILY - int(r.up), FULL - int(r.n)))
	if got <= 0:
		return 0
	var was := step(r.n)
	r.n += got
	r.up += got
	var show := func():
		main.hud.heart(main.body_of(who))
	if late > 0.:
		main.get_tree().create_timer(late).timeout.connect(show)
	else:
		show.call()
	if pair(who): # their chapters open at steps of their own
		for k in Story.DUET:
			if int(r.n) >= k and int(r.n) - got < k and not r.reached.has(str(k)):
				r.reached[str(k)] = today
	if step(r.n) != was:
		r.reached[str(step(r.n))] = today
		main.toast("%s %s가 되었어요" % [Talk.with(name_of(who)), NAMED[step(r.n)]])
	return got
func name_of(who: String) -> String:
	return main.hud.NAMES_.get(who, who)
## The first words of the day between the two, read to their end.
func greet(who: String) -> int:
	var r := of(who)
	var today := Purse.day()
	var first: bool = int(r.met) < 0
	if first:
		r.met = today
		if who == "nasera" and main.me.who == "hohyeon": # as if from another life
			r.n = 40
			r.reached = {"14": today, "30": today}
			r.said["14"] = today # those are the words of somebody who took longer
			r.said["30"] = today
			if main.story:
				main.story.marks()
			r.hi = today
	r.last = today
	if int(r.hi) == today:
		return 0
	r.hi = today
	return add(who, HELLO)
## A present in their hands. Only the first of a day brings you closer; all of them are remembered.
func gave(who: String, k: String) -> int:
	var r := of(who)
	var t := Goods.taste(who, k)
	r.tastes[k] = t
	if int(r.gift) == Purse.day():
		return 0
	r.gift = Purse.day()
	return add(who, LIKE[t], 2.6) # the heart when it is in their hands

# ---- what they say first
func _line(who: String, k: String) -> String:
	if main.story and main.story.stay.line(who, k):
		return main.story.stay.line(who, k)
	var i := wording(who, "line" + k)
	return str(before[who]["line" + k][i][2] if i >= 0 else said.get(who, {}).get(k, Cast.plain(who, k))).replace("{me}", me())
func _lately(r: Dictionary, k: String) -> bool:
	return r.said.has(k) and Purse.day() - int(r.said[k]) < AGAIN
## The opening of a talk: {l: lines, key}. In turn: the first time ever; something that has just changed between you; a long time;
## an answer to your letter; the weather; then whatever has not been said this week.
func opening(who: String) -> Dictionary:
	var r := of(who)
	var sky: Atmosphere = main.sky
	var w: Dictionary = Talk.of(who)
	var o := {}
	if main.presents:
		main.presents.count()
		main.presents.met(who)
	if w.has("first") and w.first.has(main.me.who) and not r.said.has("known"):
		o = {key = "known", l = w.first[main.me.who]}
	elif int(r.met) < 0:
		o = {key = "hello", l = ["처음 뵙겠습니다. 씨앗 가게의 나세라입니다.", "실례지만… 저희, 어디서 만났던가요?"] if pair(who) else (main.story.days.life.hello(who) if main.story else []) + [_line(who, "hello")]}
	elif pair(who) and int(r.n) < 48 and not r.said.has("cups") and main.shop.id == "seed": # before anything of theirs has begun
		o = {key = "cups", l = ["{me} 씨, 차 한 잔 드시겠습니까.".replace("{me}", me()), "…아. 잔은 이미 두 개가 나와 있군요."]}
	else:
		var after: Array = main.story.after(who) if main.story else [] # what the two of you did comes before anything else
		if after:
			o = {key = after[0], l = [after[1]]}
		for s in [] if o else [100, 60, 30, 14]: # how they put it, once, when you have come that near
			if int(r.n) >= s:
				if not r.said.has(str(s)):
					o = {key = str(s), l = [_line(who, str(s))]}
				break
		if o.is_empty() and who == "mongeul" and main.story:
			var v: Array = main.story.visit.opening()
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.story:
			var v: Array = main.story.supper.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.hearth:
			var v: Array = main.hearth.opening(who) + main.spring.opening(who) + main.lights.opening(who) + main.harvest.opening(who) + main.letters.opening(who)
			if v.is_empty():
				v = main.morrow.opening(who)
			if v.is_empty():
				v = main.story.days.town.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.story: # what you did for them yesterday
			var v: Array = main.story.errand.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.story:
			var v: Array = main.story.stay.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.story:
			var v: Array = main.story.days.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.story and main.story.nests.opening(who):
			var v: Array = main.story.nests.opening(who)
			o = {key = v[0], l = v[1]}
		if o.is_empty() and int(r.last) >= 0 and Purse.day() - int(r.last) >= AGAIN and int(r.last) < int(post().get("back", -1)): # you were away, not only busy elsewhere on the island
			o = {key = "long", l = [_line(who, "long")]}
		if o.is_empty() and r.get("wrote", false):
			o = {key = "reply", l = [_line(who, "reply")]}
		if o.is_empty() and main.play: # 나세라 has heard of a first harvest
			var v: Array = main.play.field.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.stamps: # 나세라 has been thinking of your leaf
			var v: Array = main.stamps.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.presents: # something they have for you, or that they see you in it
			var v: Array = main.presents.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.moments: # something of the season, once
			var v: Array = main.moments.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.story: # what they were at when you spoke to them
			var v: Array = main.story.days.life.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and main.damp:
			var v: Array = main.damp.opening(who)
			if v:
				o = {key = v[0], l = v[1]}
		if o.is_empty() and sky.weather in ["rain", "snow"] and int(r.said.get(sky.weather, -99)) != Purse.day():
			o = {key = sky.weather, l = [_line(who, sky.weather)]}
		if o.is_empty() and main.story: # once more, while they are at the same thing
			var v = main.story.days.spare.once_more(who)
			if v != null:
				o = {key = "", l = v}
		if o.is_empty():
			var l := pool(who).filter(func(k): return not _lately(r, k) and text(who, k) != "")
			if l:
				var k: String = l[0] if l[0] in ["morning", "day", "dusk", "night"] and int(r.hi) != Purse.day() else l.pick_random()
				o = {key = k, l = [text(who, k)]}
		if o.is_empty(): # everything has been said this week
			var l = [main.story.stay.line(who, sky.time)] if main.story and main.story.stay.line(who, sky.time) else w.open.get(sky.weather, w.open.get(sky.time)) # never `any`: those are the words for somebody new
			o = {key = "", l = l if l and l[0] != _line(who, "hello") else [_line(who, "again")]}
	told = {who = who, key = o.key, text = o.l[0] if o.l else ""}
	return o
func text(who: String, k: String) -> String:
	if k.begins_with("more"):
		return str(said[who].more[int(k.trim_prefix("more"))]).replace("{me}", me())
	return _line(who, k)
## What could be said now. Summer and autumn wait until the island has them.
func pool(who: String) -> Array:
	var r := of(who)
	var t: String = main.sky.time
	var l := ["morning" if t == "day" and Kst.clock().hour in range(5, 11) else t, "other", "joke"]
	if main.sky.weather != "snow":
		l.append("spring")
	if t != "day":
		l.append("play")
	if not main.purse.mine().best.is_empty():
		l.append("fish")
	if main.purse.mine().yard and (who in FROM_AFAR or main.haul.in_yard(main.me.who, _at(who))):
		l.append("yard")
	if int(r.n) >= 30:
		l.append("heart")
	for i in said.get(who, {}).get("more", []).size():
		l.append("more%d" % i)
	return l
## Something else was said instead, about 요동이 or the soot on your face; the day's greeting still counts.
func instead() -> void:
	if told:
		told.key = ""
func heard() -> void:
	if told.is_empty():
		return
	var r := of(told.who)
	if told.key:
		if not (main.story and main.story.days.spare.heard(told.who, told.key)): # how often, and not when
			r.said[told.key] = Purse.day()
		if told.key.begins_with("w-"): # one word about the weather a day
			r.said.w = Purse.day()
	if told.key == "reply":
		r.erase("wrote")
	greet(told.who)
	told = {}
	main.keep()
## Goodbye, in their own words now and then once you know each other.
func bye(who: String) -> Array:
	var r := of(who)
	if int(r.n) >= 14 and not _lately(r, "bye"):
		r.said.bye = Purse.day()
		return [_line(who, "bye")]
	return []

func _at(who: String) -> Vector2:
	var p: Vector3 = main.body_of(who).root.position
	return Vector2(p.x, p.z)
const FROM_AFAR := ["naru", "danchu", "dami"] # they speak of your yard as of a place they came past. All the others say "here", so only there
## Nobody writes or speaks of what you have not been through with them. "5" is their fifth chapter seen, "1B" the second answer in the first, "-" never yet.
func lived(who: String, need: String) -> bool:
	if need == "":
		return true
	if need == "12일":
		return Purse.day() - int(of(who).last) == 12
	if need == "탁자":
		return main.purse.mine().yard.any(func(q): return q[0] == "table")
	var r: Dictionary = all().get(who, {}).get("story", {})
	if need == "-" or r.is_empty() or int(r.done) < int(need):
		return false
	return need.length() < 2 or int(r.picks.get(str(STEPS[int(need) - 1]), -1)) == (0 if need.ends_with("A") else 1)
## Which of the other wordings holds now, or -1 for the real one.
func wording(who: String, k: String) -> int:
	if who == "nasera" and main.me.who == "hohyeon" and not k.begins_with("line"): # their own letters give nothing away
		return -1
	var l: Array = before.get(who, {}).get(k, [])
	if l.is_empty() or lived(who, l[0][0]):
		return -1
	for i in l.size():
		if lived(who, l[i][1]):
			return i
	return -1

# ---- letters
func post() -> Dictionary:
	return main.purse.mine().post
## Which one comes next from them, or nothing. One for each step; the first the day after you met.
func next_letter(who: String) -> String:
	var r := of(who)
	var today := Purse.day()
	if int(r.met) < 0 or today <= int(r.met) or not wrote.has(who) or not main.ledger.lives(who): # whoever goes home at night writes once they have settled
		return ""
	var own: bool = who == "nasera" and main.me.who == "hohyeon"
	var l: Dictionary = wrote["nasera-hohyeon"] if own else wrote[who]
	var had: Array = post().box.filter(func(q): return q.w == who and not str(q.k).begins_with("note") and not Welcome.is_news(str(q.k)))
	if had and today - int(had.back().d) < (4 if own else 2):
		return ""
	for k in l:
		if k == "lover" or int(k) > int(r.n) or had.any(func(q): return q.k == k):
			continue
		if int(r.reached.get(k, -1)) == today: # not on the very day
			continue
		return k
	return ""
## The morning's post: three at most, five when you have been away; whoever waited longest first. Returns how many came.
func morning() -> int:
	var today := Purse.day()
	var b := post()
	if int(b.day) == today:
		return 0
	var most := A_DAY if int(b.day) < 0 or today - int(b.day) < 3 else PILED
	if int(b.day) >= 0 and today - int(b.day) >= AGAIN: # the island has not seen you for a week or more
		b.back = today
	b.day = today
	var answers: int = main.letters.morning() if main.letters else 0 # to what you sent in December; over and above the others
	var notes: int = main.story.morning() if main.story else 0 # a note takes a letter's place in the morning's post
	most -= notes
	var l: Array = all().keys().filter(func(w): return said.has(w) and next_letter(w) != "")
	l.sort_custom(func(x, y): return int(of(x).get("post", of(x).met)) < int(of(y).get("post", of(y).met)))
	for w in l.slice(0, most):
		var k := next_letter(w)
		b.box.append({w = w, k = k, d = today, read = false, re = -1, v = wording(w, k)}) # what it says is settled the day it is written
		of(w).post = today
	return mini(l.size(), most) + notes + answers
func unread() -> int:
	return post().box.filter(func(q): return not q.read).size() + (main.letters.unread() if main.letters else 0)
func letter(q: Dictionary) -> Array: # [what it says, what is with it]
	if str(q.k).begins_with("fold-"):
		return [Letters.REPLY.get(q.w, ""), ""]
	if Welcome.is_news(str(q.k)):
		return ["\n".join(main.welcome.lines(q.k)), ""]
	if str(q.k).begins_with("note"):
		return [main.story.note(q.w, int(str(q.k).trim_prefix("note"))), ""]
	var l: Dictionary = wrote["nasera-hohyeon"] if q.w == "nasera" and main.me.who == "hohyeon" and wrote["nasera-hohyeon"].has(q.k) else wrote[q.w]
	var o: Array = l.get(q.k, ["", ""])
	var other: Array = before.get(q.w, {}).get(q.k, [])
	var v := int(q.get("v", -1))
	return [str(other[v][2] if v >= 0 and v < other.size() else o[0]).replace("{me}", me()), str(o[1])]
func inside(q: Dictionary) -> Array:
	if str(q.k).begins_with("note") or Welcome.is_news(str(q.k)):
		return []
	return INSIDE.get("%s:%s" % [q.w, q.k], []) if not (q.w == "nasera" and main.me.who == "hohyeon") else []
## Takes out what is in the envelope. False when the bag has no room for it.
func take_out(q: Dictionary) -> bool:
	var i := inside(q)
	if i.is_empty() or q.get("out", false):
		return true
	if not main.purse.fits(i[0], int(i[1])):
		return false
	for n in int(i[1]):
		main.purse.add(i[0], 0.)
	q.out = true
	main.keep()
	return true
## An answer: one of three things to say. Once for each letter.
func answer(q: Dictionary, i: int) -> int:
	if int(q.re) >= 0 or i < 0 or i >= ANSWERS.size():
		return 0
	q.re = i
	if not _lately(of(q.w), "reply"): # they thank you for one letter a week, not for each
		of(q.w).wrote = true
	var got := add(q.w, REPLY)
	main.keep()
	return got

# ---- read from the book; what does not make sense is left out
static func clean(o) -> Dictionary:
	var b := {}
	if o is Dictionary:
		for w in o:
			var q = o[w]
			if not Cast.has(str(w)) or not q is Dictionary:
				continue
			var r := fresh()
			for k in ["n", "met", "last", "day", "up", "hi", "gift", "post", "pier"]:
				if q.get(k) is float or q.get(k) is int:
					r[k] = int(q[k])
			r.n = clampi(r.n, 0, FULL)
			r.up = clampi(r.up, 0, DAILY)
			if q.get("story") is Dictionary:
				r.story = Story.clean(q.story)
			if q.get("duet") is Dictionary and str(w) == "nasera":
				r.duet = Story.clean(q.duet, "duet")
			if q.get("visit") is Dictionary:
				r.visit = Visit.clean(q.visit)
			if q.get("supper") is Dictionary:
				r.supper = Supper.clean(q.supper)
			if q.get("nest") is Dictionary:
				r.nest = Nests.clean(q.nest)
			if q.get("stay") is Dictionary:
				r.stay = Settle.clean(q.stay) if str(w) in Settle.WHO else Stay.clean(q.stay)
			if is_same(q.get("wrote"), true):
				r.wrote = true
			for k in ["said", "reached"]:
				if q.get(k) is Dictionary:
					for v in q[k]:
						if q[k][v] is float or q[k][v] is int:
							r[k][str(v)] = int(q[k][v])
			if q.get("tastes") is Dictionary:
				for v in q.tastes:
					if not Goods.about(str(v)).is_empty() and str(q.tastes[v]) in LIKE:
						r.tastes[str(v)] = str(q.tastes[v])
			b[str(w)] = r
	return b
static func clean_post(o) -> Dictionary:
	var p := {day = -1, box = []}
	if o is Dictionary:
		if o.get("day") is float or o.get("day") is int:
			p.day = int(o.day)
		if o.get("back") is float or o.get("back") is int:
			p.back = int(o.back)
		if o.get("box") is Array:
			for q in o.box:
				if q is Dictionary and Cast.has(str(q.get("w"))) and q.get("k") is String and (q.get("d") is float or q.get("d") is int):
					p.box.append({w = q.w, k = q.k, d = int(q.d), read = is_same(q.get("read"), true), re = int(q.re) if q.get("re") is float or q.get("re") is int else -1, out = is_same(q.get("out"), true), v = int(q.v) if q.get("v") is float or q.get("v") is int else -1})
	return p
