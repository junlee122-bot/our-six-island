extends SceneTree
## The quiet cup of the tea house (hush.gd, design paper 54): 뚜깡 comes over in the rain by the island's clock, what the two say while you are there, what is the island's of it and what is yours alone.
## Parts, each under a minute: -- visit, steps, cloth, server
## godot --headless --path godot --script check_hush.gd -- visit
var bad := 0
var asked := 0
var m
var H: Hush
var said := []
var sent := []
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func body(w: String) -> Dictionary:
	return m.crowd.filter(func(q): return q.who == w)[0]
func plain(s: String) -> String:
	return s.replace("\n", "").replace(" ", "")
func heard(l: String) -> bool:
	return said.any(func(s): return plain(s) == plain(l))
func run(s: float, d := .05) -> void:
	for i in roundi(s / d):
		m.tick(d, false)
		for w in m.hud.sheets:
			if is_instance_valid(m.hud.sheets[w]) and not m.hud.sheets[w].text in said:
				said.append(m.hud.sheets[w].text)
func until(what: Callable, s: float) -> bool:
	var t := 0.
	while t < s and not what.call():
		run(.25)
		t += .25
	return what.call()
var R := 0
## An hour later than the last one with rain and 뚜깡 free (or not), on the next day.
func morrow(third := false) -> void:
	var d := Kst.at(R * Net.DAYS)
	R += 1
	while Kst.at(R * Net.DAYS) <= d or (R % 3 == 0) != third or ["ttukkang", "charong"].any(func(w): return w in Days.today(Kst.at(R * Net.DAYS)).reduce(func(l, o): return l + Days.who_of(o), [])):
		R += 1
	at(300.)
func at(u: float, weather := "rain") -> void:
	Kst.pin = R * Net.DAYS + u
	said = []
	for w in m.hud.sheets.keys():
		m.hud.hush(w)
	m.choose("day", weather, true)
	m.story.days.was = "day"
	m.story.days.beat = u
	m.story.days.town.turn = R
	m.story.days.town.r = mini(m.story.days.town.r, R)
	leave()
	m.shop.hours(true)
func leave() -> void:
	m.shop._move("")
	m.P.p = m.shop.doors.filter(func(d): return d.id == "tea")[0].out
func in_(k: String, p := Vector2(.6, .9)) -> void:
	m.shop._move(k)
	m.P.p = Shop.base(k) + p if k else body("ttukkang").p + Vector2(0., 2.4)
	m.P.act = "idle"
	still()
func still() -> void: # no mood of their own just now
	m.alone = 999.
	m.care = {}
	for w in ["charong", "ttukkang"]:
		var q := body(w)
		for k in ["tea", "busy"]:
			q.erase(k)
		q.fig.hold_cup(false)
		q.fig.feel_on = false
		q.fig.clip = ""
		q.fig.take("")
func lines(id: String) -> Array:
	return Hush.SCENES[id].map(func(b): return b[2]).filter(func(l): return l != "")
func whole(id: String) -> void:
	ok("%s begins" % id, until(func(): return H.play.get("id", "") == id, 12.))
	ok("%s comes to its end" % id, until(func(): return H.play.is_empty(), 75.))
	for l in lines(id):
		ok("%s: heard %s" % [id, l], heard(l))
	ok("empty hands after %s" % id, ["charong", "ttukkang"].all(func(w): return body(w).fig.tool_k == "" and not body(w).fig.clip.begins_with("own_")) and H.props.cup.visible)
func word(w: String) -> Array: # what they say first when you speak to them
	m.P.p = body(w).p + Vector2(sin(body(w).home), cos(body(w).home)) * 1.1
	return H.opening(w)
func _go() -> void:
	var l := OS.get_cmdline_user_args()
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.story.days.life.any = true
	m.story.stop()
	H = m.story.days.hush
	for w in ["charong", "ttukkang"]:
		m.bond.of(w).met = 1
	R = floori(Time.get_unix_time_from_datetime_string("2027-04-12T04:00:00") / Net.DAYS)
	for p in ["visit", "steps", "cloth", "server"]:
		if l.is_empty() or p in l:
			print(p)
			m.purse.mine().erase("life")
			H.seen = ""
			H.laid = ""
			for w in ["charong", "ttukkang"]:
				m.bond.of(w).said = {}
			call(p)
			H.clear()
			await process_frame
	print("asked %d problems %d" % [asked, bad])
	Kst.pin = -1.
	m.free()
	quit(mini(bad, 100))

func visit() -> void:
	var s := Shop.base("tea") + Hush.STAND
	var t := Shop.base("tea") + Vector2(Hush.SEAT.ttukkang.tea[0], Hush.SEAT.ttukkang.tea[1])
	var c := Shop.base("tea") + Vector2(1.55, -1.75)
	# a chapter of your own that is open moves nobody: she is where everybody sees her, and it waits
	var t_rec: Dictionary = m.bond.of("ttukkang").duplicate(true)
	for k in [14, 60]:
		m.purse.mine().erase("life")
		H._mine()
		H.seen = ""
		morrow()
		m.bond.of("ttukkang").merge({n = k, story = {done = 3 if k == 60 else 0, day = -1, picks = {}, note = 0}, reached = {"14": 1, "30": 1, "45": 1, "60": 1}, said = {}}, true)
		at(300.)
		in_("tea")
		ok("정 %d, a chapter open: she is at the tea house (%s %s)" % [k, m.story.ready("ttukkang"), Nests.where(m, "ttukkang")], m.story.ready("ttukkang") == k and Shop.inside_at(body("ttukkang").p) == "tea")
		ok("and is no chapter there", not m.story.asks("ttukkang").any(func(a): return a[1] == "story"))
		whole("hush.heard")
		ok("heard with both of them in the room", H.facts.has("hush.heard") and m.bond.of("ttukkang").said.has("hush.heard_saw"))
		at(1400.)
		ok("afterwards it can begin: %s" % [Nests.where(m, "ttukkang")], m.story.ready("ttukkang") == k and Nests.where(m, "ttukkang") != "tea")
	m.purse.mine().erase("life")
	H._mine()
	H.seen = ""
	morrow()
	at(300.)
	in_("tea")
	until(func(): return not H.play.is_empty(), 12.)
	run(3.)
	body("ttukkang").p = Shop.base("mend") # wherever else she may be, and for whatever reason
	run(.2)
	ok("one of the two is not in the room: no scene, no fact", H.play.is_empty() and not H.facts.has("hush.heard") and H._due() == "")
	ok("and nobody says she is there", not "hush_here" in H.opening("charong"))
	m.bond.all()["ttukkang"] = t_rec
	H.clear()
	m.purse.mine().erase("life")
	H._mine()
	H.seen = ""
	m.bond.of("charong").said = {}
	morrow()
	in_("tea")
	for w in ["charong", "ttukkang"]:
		Place.drop_solid(w)
	ok("there is room for her there", Place.stand(t, .24) and Place.stand(c, .24))
	ok("the stand is in reach of both (%.2f %.2f) and they are not in each other's way (%.2f)" % [s.distance_to(c), s.distance_to(t), c.distance_to(t)], s.distance_to(c) < .5 and s.distance_to(t) < .5 and c.distance_to(t) > .8)
	ok("nobody's way to the counter is shut by it", m.story._round(Shop.base("tea") + Vector2(0., 2.9), c + Vector2(-.1, .9)) != [] and m.story._round(Shop.base("tea") + Vector2(0., 2.9), Shop.base("tea") + Vector2(.55, -2.96)) != [])
	m.shop.hours(true)
	ok("she is there", Nests.where(m, "ttukkang") == "tea" and body("ttukkang").p.distance_to(t) < .05)
	ok("and 차롱 stays at her counter", Nests.where(m, "charong") == "tea" and body("charong").p.distance_to(c) < .05)
	for q in [[100., "rain", false], [199., "rain", false], [201., "rain", true], [700., "rain", true], [1059., "rain", true], [1061., "rain", false], [1700., "rain", false], [500., "clear", false], [500., "snow", false]]:
		at(q[0], q[1])
		ok("at %d in the %s: %s" % q, H.visits() == q[2] and (Nests.where(m, "ttukkang") == "tea") == q[2])
	for t_ in ["dusk", "night"]:
		m.choose(t_, "rain", true)
		ok("not at %s" % t_, not H.visits())
	# there and back on her own feet
	at(190.)
	var q := body("ttukkang")
	ok("at home in her own room before", Shop.inside_at(q.p) == "mend")
	m.P.p = Vector2(22.2, -37.6)
	var most := 0.
	var walked := 0.
	var out := false
	m.story.days.beat = 201.
	Kst.pin += 11.
	for i in 1200:
		var was: Vector2 = q.p
		var outdoors: bool = Shop.inside_at(q.p) == ""
		m.tick(.1, false)
		if outdoors and Shop.inside_at(q.p) == "":
			out = true
			walked += was.distance_to(q.p)
			most = maxf(most, was.distance_to(q.p))
		if q.p.distance_to(t) < .05 and not m.story.days.going.has("ttukkang"):
			break
	ok("she comes along the street (%.1f m, never more than %.2f at a step) and in at the door" % [walked, most], out and walked > 8. and most < .4 and q.p.distance_to(t) < .05)
	in_("tea")
	m.story.days.beat = 1058.
	H.seen = "%s %d" % [H._next(), R]
	var in_room := 0
	for i in 400:
		m.tick(.1, false)
		in_room += int(Shop.inside_at(q.p) == "tea" and m.story.days.going.has("ttukkang"))
		if Shop.inside_at(q.p) != "tea":
			break
	ok("and goes again by herself, across the room to its door (%d)" % in_room, Shop.inside_at(q.p) != "tea" and in_room > 20)
	# who is out for the day, or has a chapter for you, does not come
	var d0 := R
	for i in 40:
		R += 1
		at(300.)
		var out_: Array = m.story.days.out_today()
		ok("round %d" % R, H.visits() == (R % 3 != 0 and not "ttukkang" in out_ and not "charong" in out_ and m.story.days.fair("ttukkang").is_empty() and m.story.days.fair("charong").is_empty()))
	R = d0

func steps() -> void:
	morrow()
	in_("tea")
	ok("nothing under the cup yet", H.pad() == "" and H.asks("charong").is_empty())
	whole("hush.heard")
	ok("the island has it, and you were there", m.purse.mine().life == {"hush.heard": R} and m.bond.of("charong").said.has("hush.heard_saw") and m.bond.of("ttukkang").said.has("hush.heard_saw"))
	run(8.)
	ok("not twice in an hour", H.play.is_empty())
	ok("they say once that there is company", word("charong")[0] == "hush_here" and word("ttukkang")[1][0] == Hush.HERE.ttukkang)
	for w in ["charong", "ttukkang"]:
		m.bond.of(w).said.hush_here = Purse.day()
		ok("nothing of today is told today", word(w).is_empty())
	at(1500.)
	in_("")
	run(10.)
	ok("not made in the same day", H.play.is_empty() and not m.purse.mine().life.has("hush.made"))
	morrow()
	ok("she stays with her work until it is made", not H.visits())
	ok("the next day each of them tells it once", word("charong") == ["hush_told", [Hush.AFTER.charong["hush.heard"]]] and word("ttukkang")[1][0] == Hush.AFTER.ttukkang["hush.heard"])
	for w in ["charong", "ttukkang"]:
		m.bond.of(w).said.hush_told = Purse.day()
		ok("and not again", word(w).is_empty())
	in_("tea")
	run(20.)
	ok("nobody comes, and 차롱 is at peace", body("ttukkang").p.distance_to(Shop.base("tea") + Vector2(2.36, -2.12)) > 3.)
	at(300., "clear")
	m.P.p = body("ttukkang").p + Vector2(0., 12.)
	run(8.)
	ok("not from across the yard", H.play.is_empty())
	in_("")
	whole("hush.made")
	ok("made", m.purse.mine().life.has("hush.made") and m.bond.of("ttukkang").said.has("hush.made_saw") and not m.bond.of("charong").said.has("hush.made_saw"))
	morrow()
	in_("tea")
	# broken off in the middle: by a word with her, and by going out
	ok("begins", until(func(): return H.play.get("id", "") == "hush.set", 12.) and until(func(): return H.play.get("cup", false), 30.))
	ok("the cup is in her hands and not on the stand as well", not H.props.cup.visible and body("charong").fig.tool_k == "cup")
	m.P.p = body("charong").p + Vector2(-.3, 1.1)
	m.talk_to(body("charong"))
	run(.5)
	ok("for you at once: her hands wait where they are, with the one cup in them", m.talking and body("charong").fig.still and body("charong").fig.tool_k == "cup" and not H.props.cup.visible)
	var n: int = said.size()
	run(6.)
	ok("they wait while you speak", H.play.hold and said.size() == n)
	m.end_talk()
	m.care = {}
	ok("and go on", until(func(): return not H.play.is_empty() and not H.play.hold, 12.))
	var told: int = H.play.told.size()
	ok("with what was not said yet (%d)" % told, told > 0)
	leave()
	run(1.)
	ok("out of the room there is nothing of it", H.play.is_empty() and not m.purse.mine().life.has("hush.set"))
	said = []
	in_("tea")
	ok("in again the same hour it goes on", until(func(): return H.play.get("id", "") == "hush.set", 12.) and H.play.i > 0)
	ok("to its end", until(func(): return H.play.is_empty(), 75.) and heard("들었어? 하나.") and not heard(lines("hush.set")[0]))
	ok("it lies there", m.purse.mine().life.get("hush.set") == R and H.pad() == "hush" and H.props.hush.visible and not H.props.hushcloth.visible)
	ok("asked about it by who was there", H.asks("charong").size() == 1)
	m.talk_to(body("charong"))
	H.answer()
	ok("is answered so", plain(m.full if "full" in m else "").contains(plain("그날들으셨잖아요")) or m.shown.any(func(x): return plain(str(x)).contains("그날들으셨잖아요")) if "shown" in m else true)
	m.end_talk()
	morrow()
	ok("the next day", H.pad() == "hush" and word("charong") == ["hush_here", [Hush.HERE.charong]] if m.shop.id == "tea" else H.pad() == "hush")
	in_("tea")
	whole("quiet")
	ok("nothing more comes of it", m.purse.mine().life.size() == 3)
	morrow(true)
	in_("tea")
	m.story.days.life.done.charong = Purse.day()
	run(10.)
	ok("she needs no cloth any more", H.play.is_empty())

func cloth() -> void:
	# nobody ever comes: she finds it by herself
	for id in ["hush.try", "hush.cloth"]:
		morrow(true)
		in_("tea")
		run(5.)
		ok("first she listens", H.play.is_empty())
		m.story.days.life.clear()
		m.shop.hours(true)
		m.story.days.life.done.charong = Purse.day()
		still()
		whole(id)
		ok("the cloth lies there as long as you look", H.pad() == "hushcloth" and H.props.hushcloth.visible)
		leave()
		run(.2)
		ok("%s: kept only when it was the second" % id, (H.pad() == "hushcloth") == (id == "hush.cloth"))
	morrow()
	ok("the next day it is there for good", H.pad() == "hushcloth")
	in_("tea")
	whole("hush.heard")
	morrow()
	at(300., "clear")
	in_("")
	whole("hush.made")
	morrow()
	in_("tea")
	whole("hush.back")
	ok("the cloth stays", H.pad() == "hushcloth" and m.purse.mine().life.size() == 5 and not m.purse.mine().life.has("hush.set"))
	# a friend who was not there
	for w in ["charong", "ttukkang"]:
		m.bond.of(w).said = {}
	morrow()
	m.bond.of("charong").said.hush_here = Purse.day()
	m.bond.of("ttukkang").said.hush_here = Purse.day()
	ok("who saw nothing of it is told nothing", H.opening("charong").is_empty() and H.opening("ttukkang").is_empty() and H._saw("hush.cloth") < 0)
	# the page
	m.purse.mine().life = {"hush.heard": 3, "hush.sold": 4, "quiet": 5, "hush.made": "7", "hush.try": -2}
	ok("what does not belong on the page is left out", Hush.clean(m.purse.mine().life) == {"hush.heard": 3} and Hush.clean(null) == {} and Hush.clean([1]) == {} and Hush.clean("x") == {})

func server() -> void:
	# a server that keeps the book, and one that does not; nothing is sent anywhere here
	m.net.url = "http://127.0.0.1:9"
	H.hear({r = 0, facts = {}})
	while true:
		morrow()
		if Net.sky(R * Net.DAYS + 300.)[1] == "rain":
			break
	ok("the sky of the island says so", H.visits())
	m.choose("day", "rain", true)
	Kst.pin = R * Net.DAYS + 1200.
	ok("not when her time is over", not H.visits(1200.))
	Kst.pin = R * Net.DAYS + 300.
	in_("tea")
	whole("hush.heard")
	ok("not yours before the island has said so", not m.bond.of("charong").said.has("hush.heard_saw") and not m.purse.mine().has("life") and H.owed == [["hush.heard", R]])
	H.hear({r = R, facts = {"hush.heard": R}})
	ok("whoever comes in later the same hour sees it from its beginning", H._next() == "hush.heard" and H.visits())
	H.owed = []
	H.hear({r = R, facts = {"hush.heard": R - 90, "hush.made": R - 60, "hush.set": R - 30}})
	ok("set by others, and I was elsewhere", H.pad() == "hush" and H._saw("hush.set") < 0 and H.opening("charong")[0] == "hush_here")
	H.hear(null)
	H.seen = ""
	ok("an older server: nothing under the cup, and she comes all the same", H.pad() == "" and H.visits() and H._next() == "hush.heard")
	still()
	whole("hush.heard")
	ok("nothing is sent, nothing kept but that you heard it", H.owed.is_empty() and m.bond.of("charong").said.has("hush_old") and not m.bond.of("charong").said.has("hush.heard_saw") and not m.purse.mine().has("life"))
	m.bond.of("charong").said.hush_old = Purse.day() - 1
	ok("after that they only listen", H._next() == "quiet")
	m.net.url = ""
