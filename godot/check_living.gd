extends SceneTree
## Lives of their own, one after the other (life.gd, design paper 54): 마키마 and the last button. By herself from beginning to end, and how it ends by the day; a customer, who is shown on
## her own collar and never touched; the rest of it and not all of it again; three friends who do not hear the same the next time; two who want the same place.
## godot --headless --path godot --script check_living.gd
var bad := 0
var asked := 0
var m
var L: Life
var W := "makima"
var said := []
var jumps := true
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func want() -> Dictionary:
	return Life.WANTS[W]
func body(w := W) -> Dictionary:
	return m.crowd.filter(func(q): return q.who == w)[0]
func home_() -> bool:
	return body().p.distance_to(Nests.spot(m, W, want().room)[0]) < .05
func at_it(i := 0) -> bool:
	return body().p.distance_to(Shop.base(want().room) + want().at[i]) < .05
func stage(w := W) -> String:
	return L.now[w].stage if L.now.has(w) else ""
func plain(s: String) -> String:
	return s.replace("\n", "").replace(" ", "")
func heard(l: String) -> bool:
	return said.any(func(s): return plain(s) == plain(l))
var was := {}
func run(s: float) -> void:
	for i in roundi(s * 30.):
		for w in Life.WANTS:
			was[w] = body(w).p
		m.tick(1. / 30., false)
		for w in m.hud.sheets:
			if is_instance_valid(m.hud.sheets[w]) and not m.hud.sheets[w].text in said:
				said.append(m.hud.sheets[w].text)
		for w in Life.WANTS:
			ok("%s walks and does not jump (%.2f)" % [w, was[w].distance_to(body(w).p)], jumps or was[w].distance_to(body(w).p) < .12)
func until(what: Callable, s: float) -> bool:
	var t := 0.
	while t < s and not what.call():
		run(.1)
		t += .1
	return what.call()
func go_out() -> void:
	m.shop._move("")
	m.P.p = m.shop.doors.filter(func(d): return d.id == {clothes = "clothes", tea = "tea"}[want().room])[0].out
func fresh(weather := "clear") -> void:
	jumps = true
	if m.talking:
		m.end_talk()
	m.book.close()
	for w in m.hud.sheets.keys():
		m.hud.hush(w)
	L.clear()
	L.done = {}
	if m.shop.id:
		go_out()
	m.choose("day", weather, true)
	m.story.days.was = "day"
	m.story.days.beat = 200.
	m.shop.hours(true)
	m.shop._move(want().room)
	m.P.p = Shop.base(want().room) + Vector2(-.8, 2.2)
	m.P.act = "idle"
	L.room = want().room
	said = []
	for w in Life.WANTS:
		body(w).erase("tea")
		body(w).fig.hold_cup(false)
		body(w).fig.clip = ""
	m.care = {}
	run(.1)
	jumps = false
func free_day(end := -1) -> void: # a day on which nothing else has them
	Purse.ahead += 1
	while m.story.days.out_today().has(W) or end >= 0 and L.end(want(), Purse.day()) != end:
		Purse.ahead += 1
func talk() -> void:
	m.talk_to(body())
	m.typed = m.full.length()
## Everything they say until it is your turn.
func all_of_it() -> Array:
	var l := [m.full]
	for i in 9:
		m.typed = m.full.length()
		if m.say.is_empty() or not m.talking:
			break
		m.next_line()
		if m.full and not m.full in l:
			l.append(m.full)
	return l
func pick(what: String) -> bool:
	m.say = []
	m.choices()
	var l: Array = m.shown.filter(func(a): return a[1] is String and a[1] == what)
	if l.is_empty():
		return false
	m.pick(m.shown.find(l[0]))
	return true
func begin() -> bool:
	var o := until(func(): return at_it() and stage() == "hear", 60.)
	if not o:
		print("day ", Purse.day(), " ", stage(), " ", body().p, " idle ", L.idle.get(W), " act ", body().act, " clip ", body().fig.clip, " mode ", m.shop.id, " due ", L.due(W, 50.), " done ", L.done, " hers ", L._hers(W, body()), " you ", L._you(), " care ", m.care.keys(), " now ", L.now)
	return o
func _go() -> void:
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 4, day = 12, hour = 5, minute = 0, second = 0})
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.story.days.life.any = true
	m.story.days.spare.on = false # (check_spare.gd)
	m.alone = 1e6 # no cup of tea and no yawn by chance: those come in between in check_spare.gd -- mixed
	m.story.stop()
	for w in Life.WANTS:
		m.bond.of(w).met = 0
	L = m.story.days.life
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "alone" in parts:
		alone()
	if parts.is_empty() or "customer" in parts:
		customer()
	if parts.is_empty() or "friends" in parts:
		friends()
	if parts.is_empty() or "places" in parts:
		places()
	print("asked %d problems %d" % [asked, bad])
	m.free()
	quit(1 if bad else 0)

func alone() -> void:
	print("by herself")
	var w := want()
	for e in 2:
		free_day(e)
		fresh()
		ok("at her counter first", home_())
		ok("the coat front lies on the stool, without a knot", L.lie[W].visible and L.lie[W].get_child(0).visible and not L.lie[W].get_child(1).visible)
		ok("she goes", begin())
		ok("it is in her hand and not on the stool as well", until(func(): return body().fig.tool_k == "seam", 6.) and not L.lie[W].visible)
		var seen := []
		var knot := false
		for i in 900:
			run(.1)
			if body().fig.clip and (seen.is_empty() or seen[-1] != body().fig.clip) and body().fig.clip.begins_with("own_"):
				seen.append(body().fig.clip)
			knot = knot or body().fig.tool_k == "seamknot"
			if stage() == "":
				break
		var l: Array = L.steps(w).map(func(s): return s[0]).filter(func(c): return true)
		var once := []
		for c in l:
			if once.is_empty() or once[-1] != c:
				once.append(c)
		ok("every step, in this order: %s" % [seen], seen == once)
		ok("a knot was tied", knot)
		ok("she says what it is about, and how it ends: %s" % [said], heard(w.steps[0][1]) and heard(w.ends[e][-1][1]) and not heard(w.ends[1 - e][-1][1]))
		ok("the neighbour who is there asks, and is answered", heard(w.steps[2][1].ask) and heard(w.steps[2][1].say))
		ok("back at her counter with empty hands", home_() and body().fig.clip == "" and body().fig.tool_k == "" and not body().fig.grip)
		ok("what is left on the stool: %s" % ("the knot" if e == 0 else "none"), L.lie[W].visible and L.lie[W].get_child(1).visible == (e == 0))
		run(20.)
		ok("once a day", home_() and stage() == "")
	free_day()
	fresh("rain")
	ok("whatever the weather", begin())
	free_day()
	fresh()
	var g := body("gwen")
	g.secret = true # somebody else has her
	until(func(): return L.now.get(W, {}).get("i", 0) == 3, 60.)
	ok("nobody there to ask: nothing is asked and nothing answered", not heard(w.steps[2][1].ask) and not heard(w.steps[2][1].say) and L.now[W].i == 3)
	g.erase("secret")

func customer() -> void:
	print("a customer")
	var w := want()
	free_day(0)
	fresh()
	begin()
	run(7.)
	var i: int = L.now[W].i
	ok("well into it (%d)" % i, i >= 1)
	jumps = true
	m.P.p = body().p + Vector2(-1.2, .6)
	jumps = false
	ok("somebody comes up: it is put down", until(func(): return stage() == "show", 1.5) and body().fig.tool_k == "" and L.lie[W].visible)
	ok("shown on her own collar: %s" % [said], body().fig.clip == "own_collar" and heard(w.show[1]))
	run(.9)
	var to: Vector2 = m.P.p - body().p
	ok("she looks at you", absf(angle_difference(body().home, atan2(to.x, to.y))) < .3)
	run(3.5)
	jumps = true
	m.P.p = Shop.base("clothes") + Vector2(-.8, 2.2)
	jumps = false
	ok("you go away again: on with it, not from the beginning", until(func(): return stage() == "hear", 3.) and L.now[W].i >= i)
	m.hud.hush(W)
	said = []
	m.P.p = body().p + Vector2(-1.2, .6)
	run(4.)
	ok("not shown twice", not heard(w.show[1]) and stage() == "hear")
	talk()
	run(.05)
	ok("spoken to: there at once, and the needle waits", stage() == "held" and body().fig.still and body().fig.clip.begins_with("own_"))
	var l := all_of_it()
	ok("she says what she was at: %s" % [l], l[0] in w.talk)
	ok("and sells clothes all the same", m.shown.any(func(a): return a[1] is String and a[1] == "clothes"))
	ok("the clothes", pick("clothes"))
	run(1.)
	ok("the page is open and she waits", m.book.visible and stage() == "held")
	i = L.now[W].i
	m.book.close()
	if m.talking:
		m.end_talk()
	ok("then the rest of it", until(func(): return stage() == "hear" and body().fig.tool_k in w.lie, 5.) and L.now[W].i == i)
	jumps = true
	var saw = m.bond.of(W).said.get("button_saw", "never") # a day when you did see it through stays as it was
	go_out()
	run(.3)
	ok("you leave before the end: she is at her counter, and you have seen nothing of it today", home_() and stage() == "" and str(saw) != str(Purse.day()) and str(m.bond.of(W).said.get("button_saw", "never")) == str(saw))
	m.shop._move("clothes")
	m.P.p = Shop.base("clothes") + Vector2(-.8, 2.2)
	L.room = "clothes"
	run(.1)
	jumps = false
	ok("you come back: from where she had left off (%d)" % i, begin() and L.now[W].i >= i and L.now[W].i > 0)
	ok("to its end", until(func(): return stage() == "", 60.) and home_())
	# on the way there
	free_day()
	fresh()
	until(func(): return stage() == "go" and not home_(), 20.)
	talk()
	ok("on the way: she was only going", m.full in w.going)
	m.end_talk()
	ok("and goes on", begin())
	# the day calls
	jumps = true
	m.sky.choose("night", "clear", true)
	run(.3)
	ok("night: %s" % ("open late: on with it" if m.trade.stays(W) else "let go, with empty hands"), m.trade.stays(W) or stage() == "" and body().fig.tool_k == "" and body().fig.clip == "")
	fresh()
	begin()
	run(1.)
	body().secret = true
	run(.1)
	ok("a story needs her: let go and not moved", stage() == "" and at_it() and body().fig.tool_k == "")
	body().erase("secret")

func friends() -> void:
	print("three friends, three next times")
	var w := want()
	var r: Dictionary = m.bond.of(W)
	var nexts := {}
	for who in ["saw", "with", "first", "late", "nobody"]:
		for k in ["button", "button_saw", "button_first", "button_told"]:
			r.said.erase(k)
		r.met = 0
		free_day(1)
		fresh()
		if who == "first":
			r.met = -1
		if who != "nobody":
			begin()
			run(1.)
		if who in ["with", "first"]:
			until(func(): return L.now.get(W, {}).get("i", 0) >= (3 if who == "with" else 1), 60.)
			talk()
			var l := all_of_it()
			if who == "first":
				ok("a first meeting of its own: %s" % [l], l.size() == 2 and l[0] == w.hello and l[1] == m.bond._line(W, "hello"))
				m.next_line()
				m.end_talk()
				ok("and now you have met", int(r.met) >= 0)
			else:
				ok("you can try it", pick("life_with"))
				run(.5)
				ok("it is in your hands", m.P.fig.clip == "own_tryknot" and m.P.fig.tool_k == "seamknot" and body().fig.tool_k == "" and not L.lie[W].visible)
				ok("not yours before you have done it", not r.said.has("button"))
				run(4.5)
				l = all_of_it()
				m.typed = m.full.length()
				m.next_line()
				ok("found, and she has not helped: %s" % [l], l == w.so[1] and r.said.has("button") and not m.talking)
				ok("nothing stays in your hand", m.P.fig.tool_k == "" and m.P.fig.clip == "")
		if who == "late": # comes in when it is over
			jumps = true
			go_out()
			run(.2)
			L.done[W] = Purse.day()
			m.shop._move("clothes")
			run(.2)
			jumps = false
			run(8.)
		elif who != "nobody":
			ok("%s: she ends it" % who, until(func(): return stage() == "", 70.))
			run(1.)
		talk()
		ok("%s: nothing of it the same day" % who, not m.full in w.again + w.first + w.saw[0] + w.saw[1])
		m.end_talk()
		free_day()
		fresh()
		var o: Array = L.opening(W)
		nexts[who] = o[1][0] if o else ""
		if o:
			r.said[o[0]] = Purse.day()
			ok("%s: and once" % who, L.opening(W).is_empty())
	ok("who tried it: %s" % nexts.with, nexts.with in w.again)
	ok("who met her over it: %s" % nexts.first, nexts.first in w.first)
	ok("who looked on, as it ended that day: %s" % nexts.saw, nexts.saw in w.saw[1])
	ok("who was not there hears nothing", nexts.late == "" and nexts.nobody == "")
	# her neighbour in the same shop
	fresh()
	begin()
	run(.5)
	m.bond.of("gwen").said.erase("button_by")
	var g: Array = L.opening("gwen")
	ok("gwen sees it and has a word about it: %s" % [g], g.size() == 2 and g[1][0] == w.beside.gwen)
	L.clear()
	ok("and none when there is nothing to see", L.opening("gwen").is_empty())
	# a friend in the room
	free_day()
	fresh()
	var f = m.net._mate("dowon")
	f.here = true
	f.p = Shop.base("clothes") + Vector2(-2., 2.)
	until(func(): return stage() == "hear", 30.)
	run(.5)
	ok("a friend in the shop: she stays at her counter, and the coat front on its stool is the same for both", home_())
	ok("for a moment", until(func(): return stage() == "", 9.) and home_() and L.done.get(W, -1) != Purse.day())
	for wait in [0., 4., 12., 45.]: # however long they stay, what was begun at the window is as it was
		f.here = false
		L.clear()
		L.idle = {}
		begin()
		until(func(): return L.now.get(W, {}).get("i", 0) == 3, 40.)
		var told: Array = L.now[W].told.duplicate()
		f.here = true
		until(func(): return stage() == "" and home_(), 15.)
		run(wait)
		ok("a customer of %d seconds: %s" % [wait, L.rest.get(W)], L.rest.get(W, {}).get("i", 0) == 3 and L.rest[W].told == told and L.lie[W].get_child(1).visible)
		f.here = false
		L.idle[W] = 0.
		ok("on from there", begin() and L.now[W].i == 3 and L.now[W].told == told)
	L.clear()
	L.idle = {}
	begin()
	run(3.)
	f.here = true
	ok("a friend comes in: back at the counter", until(func(): return stage() == "", 10.) and home_())
	ok("what they came into the middle of is nobody's memory", not r.said.has("button_saw") or r.said.button_saw != Purse.day())
	f.here = false
	ok("and goes: the rest of it", begin() and L.now[W].told.size() > 0)
	m.net._gone("dowon")

func places() -> void:
	print("two who want the same place")
	var w := want()
	var two: Dictionary = w.duplicate(true)
	two.key = "test"
	two.erase("lie")
	two.erase("beside")
	two.steps = [["own_feel"]]
	two.ends = [[["own_sew"]]]
	Life.WANTS.gwen = two
	free_day()
	var both := func(): # in the same moment
		fresh()
		for who in [W, "gwen"]:
			body(who).act = "idle"
			body(who).fig.feel_on = false
			L._begin(who, Life.WANTS[who], body(who))
	for turn in 3:
		both.call()
		ok("both set out", stage() == "go" and stage("gwen") == "go")
		ok("not for the same place", L.now[W].goal != L.now.gwen.goal)
		var near := 9.
		for i in 150:
			run(.1)
			near = minf(near, body().p.distance_to(body("gwen").p))
		ok("they never stand in one another (%.2f)" % near, near > .48)
	w.at = [Vector2(3.05, -1.75)]
	two.at = w.at
	both.call()
	ok("one place: one of them goes, the other does a little of it from where they are", L.now[W].there and not L.now.gwen.there)
	ok("and that one is done soon, and the other is not hurried", until(func(): return not L.now.has("gwen"), 12.) and L.now.has(W))
	w.at = [Vector2(3.05, -1.75), Vector2(2.1, -1.75)]
	two.at = w.at
	both.call()
	for who in [W, "gwen"]: # a place is free again as soon as its owner is gone
		L.release(who)
		ok("%s let go" % who, not L.now.has(who))
	ok("nothing is kept", not L.taken("thresh", Shop.base("clothes") + w.at[0]) and not L.taken("thresh", Shop.base("clothes") + w.at[1]))
	L.clear()
	Life.WANTS.erase("gwen")
	fresh()
	until(func(): return stage() == "go" and not home_(), 30.)
	m.P.p = Shop.base("clothes") + w.at[0]
	run(7.)
	ok("you stand there first: the next place", at_it(1))
	ok("and she does not push", body().p.distance_to(m.P.p) > .7)
	fresh()
	m.P.p = Shop.base("clothes") + w.at[0]
	var f = m.net._mate("dowon")
	f.here = true
	f.p = Shop.base("clothes") + w.at[1]
	L.idle = {}
	run(6.)
	ok("nowhere to go: from her counter", home_())
	m.net._gone("dowon")
