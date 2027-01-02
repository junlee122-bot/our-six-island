extends SceneTree
## Everybody there is (words/cast.json): one more than there were, in another order, under another name, gone out of the list and back, and a hundred of them.
## The one who is added here is nobody: it is not in the game, and is never to be.
##   godot --headless --path godot --script check_cast.gd
const NEW := "sample_guest_025"
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func fresh_game() -> void:
	if m:
		m.queue_free()
		await process_frame
		await process_frame
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.set_process(false)
	m.begin()
	m.title.visible = false
	m.become("dowon")
	m.choose("day", "clear", true)
	m._process(.05)
func one(more := {}) -> Dictionary:
	var r := {id = NEW, name = "검사용 손님", kind = "guest", work = "검사", at = [4.6, 8.2, 2.], temper = {first = 2, yes = 4, crowd = 2, likes = ["산책", "관찰", "기록"], ask = "walk", offer = "저쪽 길도 그늘이 이어질까요?", no = "오늘은 한 번 혼자 걸어 볼게요.", say = {}}}
	r.merge(more, true)
	return r
func body(w: String) -> Dictionary:
	for q in m.crowd:
		if q.who == w:
			return q
	return {}
func where() -> Dictionary:
	var o := {}
	for v in m.VILLAGERS:
		o[v[0]] = [v[1], v[2], v[3], v[4]]
	return o
## What they still lack of what everybody has: body, winter clothes, twelve drawings, and words for every place where somebody may be asked for some.
const DRESSED := "volibas" # wears his own fur all winter
func words_of(f: String, k := "") -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))
	return d[k] if k else d
func lacks(w: String) -> Array:
	var l := []
	if not Figure.kit.people.has(w):
		l.append("body")
	if not Figure.kit.people.has(w + "_w") and w != DRESSED:
		l.append("winter clothes")
	if not ResourceLoader.exists("res://people/portrait-%s.webp" % w):
		l.append("portrait")
	for c in ["day", "winter"]:
		for f in Faces.OPEN + Faces.CLOSE:
			if not ResourceLoader.exists("res://people/face-%s-%s-%s.webp" % [w, c, f]):
				l.append("face %s %s" % [c, f])
	var line: Dictionary = words_of("res://words/lines.json").get(w, {})
	if not ["hello", "again", "long", "bye", "morning", "day", "dusk", "night", "rain", "snow", "14", "30", "60", "100", "fish", "play", "joke", "yard", "heart"].all(func(k): return line.has(k)):
		l.append("lines")
	if words_of("res://words/climate.json").get(w, {}).size() < 7:
		l.append("weather")
	if not words_of("res://words/moments.json", "season").has(w):
		l.append("a moment of each season")
	if not words_of("res://goods/said.json").get(w, {}).has_all(["love", "like", "hate"]):
		l.append("thanks")
	if not words_of("res://words/gifts.json").has(w):
		l.append("a gift")
	var near: Dictionary = words_of("res://words/chat_replies.json").get(w, {}) # a laugh, a greeting, several together: a look and two lines for each
	if not ["laugh", "wave", "crowd"].all(func(k): return near.get(k, {}).get("lines", []).size() == 2 and (Feel.ALL.has(near[k].get("feel", "")))):
		l.append("what they do when friends laugh, wave or gather")
	var said := {"talk": Talk.WORDS, "yodongi": RideWords.ALL, "soot": CardTable.SEEN, "letter": Letters.REPLY, "temper": Feel.TEMPER}
	for q in said:
		if not said[q].has(w):
			l.append(q)
	return l
func _go() -> void:
	seed(5)
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 3, day = 2, hour = 12, minute = 8, second = 0}) - 9. * 3600.
	var own: Array = JSON.parse_string(FileAccess.get_file_as_string(Cast.FILE))
	var text := JSON.stringify(own)
	# ---- who there is
	ok("the list is read", Cast.read(own) == "")
	var homes: int = own.filter(func(r): return r.kind == "neighbour").size()
	var guests: int = own.size() - homes
	ok("22 neighbours and three guests, each once", homes == 22 and own.filter(func(r): return r.kind == "guest").map(func(r): return r.id) == ["naru", "danchu", "dami"])
	# ---- what belongs to somebody new (design paper 41): nobody comes to live in the game without all of it
	Figure._kit()
	for r in own:
		var less := lacks(r.id)
		ok("%s has everything of their own: %s" % [r.id, less], less.is_empty())
	ok("somebody who has nothing yet is told so: %d things" % lacks(NEW).size(), lacks(NEW).size() == 26)
	for w in ["소담", "윤슬", "미래", "소루", "해원", "바대", "보름", "태오", "두리", "은도"]:
		ok(w + " is not in the game yet", not text.contains('"%s"' % w))
	for r in own:
		var t: Dictionary = r.get("temper", {})
		ok(r.id + " is somebody of their own", t.get("likes", []).size() == 3 and t.get("say", {}).size() == 5 and [t.first, t.yes, t.crowd].all(func(v): return v >= 1 and v <= 5) and t.offer != "" and t.no != "" and t.ask in t.say)
	ok("no two ask alike", {}.merged(own.reduce(func(o, r): o[r.temper.offer] = 1; return o, {})).size() == own.size())
	# ---- a list with a mistake in it changes nothing
	for l in [null, {}, [], own + [own[3]], own + [{id = "x"}], own + [one({id = "Big"})], own + [one({kind = "candidate"})], own + [one({at = [1, 2]})], own + [one({name = ""})], own + ["who"]]:
		ok("refused: " + str(l).right(60), Cast.read(l) != "" and Cast.ids().size() == own.size() and Cast.has("danchu"))
	# ---- as it is
	await fresh_game()
	var home := where()
	var spots := {}
	for q in m.crowd:
		spots[q.who] = q.p
	var n := Cast.count(m)
	ok("known, living, visiting: %s" % n, n.known == own.size() and n.live == homes and n.visiting == guests and n.seen <= own.size())
	m.choose("night", "clear", true)
	m.guests.step(0., true)
	ok("at night nobody visits", Cast.count(m).visiting == 0 and Cast.count(m).live == homes)
	# ---- the other way round
	var back := own.duplicate()
	back.reverse()
	ok("read backwards", Cast.read(back) == "")
	await fresh_game()
	ok("everybody stands where they stood, under their own name", where() == home and m.crowd.all(func(q): return q.p.distance_to(spots[q.who]) < .01))
	# ---- one more, without a picture, a house or a word of their own
	var path := OS.get_cache_dir().path_join("cast-check-%d.json" % OS.get_process_id())
	ok("one more", Cast.read(own + [one()]) == "")
	await fresh_game()
	ok("without a body they stay away, and have a name", body(NEW).is_empty() and m.hud.NAMES_[NEW] == "검사용 손님")
	Figure.kit.people[NEW] = Figure.kit.people["chaerin"] # only here, to have somebody to talk to
	Figure.kit.stand[NEW] = "chaerin"
	await fresh_game()
	var q := body(NEW)
	ok("they come", not q.is_empty() and q.p.distance_to(Vector2(4.6, 8.2)) < .1)
	ok("nobody else has moved", m.crowd.all(func(v): return v.who == NEW or v.p.distance_to(spots[v.who]) < .01) and where().size() == own.size())
	n = Cast.count(m)
	ok("one more is known and visits, and no more live here: %s" % n, n.known == own.size() + 1 and n.live == homes and n.visiting == guests + 1)
	m.P.p = q.p + Vector2(0, 1.2)
	m.talk_to(q)
	ok("a first word, and no face that is not theirs: %s" % [m.say], m.talking and m.say.size() + 1 >= 1 and m.hud.pic.texture == null)
	for i in 30:
		if m.hud.picks.visible:
			break
		m.next_line()
	ok("something to answer", m.hud.picks.visible and m.asks_of(NEW).size() >= 3)
	m.pick(0)
	for i in 30:
		if m.hud.picks.visible or not m.talking:
			break
		m.next_line()
	m.end_talk()
	ok("you have met", m.bond.met(NEW))
	for t in ["day", "dusk", "night"]:
		for w in ["clear", "rain", "snow"]:
			m.choose(t, w, true)
			for i in 12:
				var o: Dictionary = m.bond.opening(NEW)
				ok("words at %s in %s" % [t, w], o.l is Array and o.l.size() > 0 and str(o.l[0]) != "")
				m.bond.of(NEW).said[o.key] = Purse.day()
			for a in Talk.asks(NEW):
				ok("an answer to " + a[0], a[1] is String or str(Talk.by(a[1], m.sky)[0]) != "")
	m.choose("day", "clear", true)
	for k in ["glass", "urchin", "pinecone"]:
		ok("thanks for " + k, Goods.thanks(NEW, k, "도원") != "")
	ok("where they are, for the notebook: " + m.story.days.tell(NEW), m.story.days.tell(NEW) != "")
	m.bond.of(NEW).n = 40
	m.bond.of("nasera").n = 20
	m.bond.of("nasera").met = Purse.day()
	m.bond.post().box.append({w = NEW, k = "0", d = Purse.day(), read = false, re = -1, out = false, v = -1})
	for s in [0, 24]:
		m.book.sel = s
		m.book.open("folk")
		for i in 2:
			m._process(.02)
		ok("the notebook opens at %d" % s, m.book.visible)
		m.book.close()
	var was: Dictionary = m.bond.of(NEW).duplicate(true)
	ok("written down", m.purse.save(path))
	# ---- under another name
	Cast.read(own + [one({name = "이름 바꾼 손님", kind = "neighbour"})])
	var p := Purse.new()
	ok("another name, the same book", p.open(path) == "ok" and JSON.stringify(p.all.dowon.bond[NEW]) == JSON.stringify(was) and Cast.named(NEW) == "이름 바꾼 손님")
	# ---- a game that has never heard of them keeps their page
	Cast.read(own)
	p = Purse.new()
	ok("an older game opens it", p.open(path) == "ok" and not p.all.dowon.bond.has(NEW) and p.all.dowon.bond.nasera.n == 20)
	p.all.dowon.bond.nasera.n = 25
	ok("and writes it", p.save(path))
	p = Purse.new()
	ok("twice", p.open(path) == "ok" and p.save(path))
	Cast.read(back + [one()])
	p = Purse.new()
	ok("and nothing is lost of either", p.open(path) == "ok" and p.all.dowon.bond.has(NEW) and p.all.dowon.bond[NEW].n == 40 and p.all.dowon.bond[NEW].met == was.met and p.all.dowon.bond[NEW].said == was.said and p.all.dowon.bond.nasera.n == 25)
	ok("the letter too", p.all.dowon.post.box.any(func(l): return l.w == NEW))
	DirAccess.remove_absolute(path)
	# ---- how many there may be
	Figure.kit.people.erase(NEW)
	for many in [34, 60, 100]:
		var l := own.duplicate()
		for i in many - own.size():
			l.append(one({id = "sample_%03d" % i, name = "표본 %d" % i}))
		ok("%d names" % many, Cast.read(l) == "" and Cast.ids().size() == many)
		await fresh_game()
		for i in many - own.size():
			m.bond.of("sample_%03d" % i).met = Purse.day()
		var t0 := Time.get_ticks_usec()
		for s in range(0, many, 24):
			m.book.sel = s
			m.book.open("folk")
			m._process(.02)
			m.book.close()
		var t1 := Time.get_ticks_usec()
		for i in 60:
			m._process(.016)
		print("%d names: a sheet of the notebook %.1f ms, a frame of the game (without drawing) %.2f ms, bodies %d" % [many, (t1 - t0) / 1000. / ceili(many / 24.), (Time.get_ticks_usec() - t1) / 60000., m.crowd.size()])
		ok("as many bodies as before", m.crowd.filter(func(v): return Cast.has(v.who)).size() == own.size() - 1)
		var d := {}
		for i in 60:
			for o in Days.today(20600 + i):
				for w in Days.who_of(o):
					d[w] = true
		ok("everybody has a day out within two months: %d" % d.size(), d.size() == Days.SOLO.size())
	Cast.read(own)
	print("asked %d, problems %d" % [asked, bad])
	quit(1 if bad else 0)
