extends SceneTree
## What a resident does between customers (life.gd, design paper 54): 차롱 and the missing drop. She goes, listens and comes back by herself; a word with you, an order,
## the end of the rain, a friend at the door, no way to the window, the end of the day: she stops where she is, goes on only if it still makes sense, and nothing is said of
## what was not. godot --headless --path godot --script check_life.gd
var bad := 0
var asked := 0
var m
var L: Life
const W := "charong"
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func body() -> Dictionary:
	return m.crowd.filter(func(q): return q.who == W)[0]
func out() -> bool: # she has something else on today
	return m.story.days.out_today().has(W)
func at_home() -> bool:
	return body().p.distance_to(Nests.spot(m, W, "tea")[0]) < .05
func at_window() -> bool:
	return body().p.distance_to(Shop.base("tea") + Life.WANTS[W].at[0]) < .05
func stage() -> String:
	return L.now[W].stage if L.now.has(W) else ""
func left_() -> float:
	return L.now[W].left if L.now.has(W) else -1.
var said := []
func run(s: float) -> void:
	for i in roundi(s * 30.):
		var was: Vector2 = body().p
		m.tick(1. / 30., false)
		if m.hud.sheets.has(W) and is_instance_valid(m.hud.sheets[W]) and not m.hud.sheets[W].text in said:
			said.append(m.hud.sheets[W].text)
		ok("she walks, she does not jump (%.2f)" % was.distance_to(body().p), was.distance_to(body().p) < .12 or jumps)
var jumps := false
func until(what: Callable, s: float) -> bool:
	var t := 0.
	while t < s and not what.call():
		run(.1)
		t += .1
	return what.call()
func fresh(weather := "rain") -> void: # into the room on a wet day; you sit nowhere near her
	jumps = true
	if m.talking:
		m.end_talk()
	m.hud.hush(W)
	L.clear()
	L.done = {}
	if m.shop.id:
		go_out()
	m.choose("day", weather, true)
	m.story.days.was = "day" # early in it: nobody calls anybody out yet
	m.story.days.beat = 200.
	var town = m.story.days.town # the hour of three in which 뚜깡 stays at her forge: the others are for check_hush.gd
	town.turn += posmod(-town.turn, 3)
	town.r = mini(town.r, town.turn)
	town._u = 0. # the day set back is no new hour
	m.shop.hours(true)
	m.shop._move("tea")
	m.P.p = Shop.base("tea") + Vector2(0, 2.4)
	L.room = "tea" # as if you had been here a while: what she does when you come in is tried by itself
	said = []
	body().erase("tea") # her cup is empty
	body().fig.hold_cup(false)
	body().fig.clip = ""
	m.care = {}
	run(.1)
	jumps = false
func go_out() -> void:
	m.shop._move("")
	m.P.p = m.shop.doors.filter(func(d): return d.id == "tea")[0].out
func talk() -> void:
	m.talk_to(body())
	m.typed = m.full.length()
func done_talk() -> void:
	m.end_talk()
func _go() -> void:
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 4, day = 12, hour = 5, minute = 0, second = 0}) # no fair on, and a day of its own
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.story.days.life.any = true
	m.story.days.spare.on = false # (check_spare.gd)
	m.alone = 1e6 # no cup of tea and no yawn by chance: those come in between in check_spare.gd -- mixed
	m.story.stop()
	m.bond.of(W).met = 0
	m.purse.mine().life = {"hush.heard": 1, "hush.made": 30, "hush.set": 60} # the quiet cup is long since found: of that there is check_hush.gd
	while out():
		Purse.ahead += 1
	L = m.story.days.life

	print("by herself")
	fresh("clear")
	run(12.)
	ok("no rain: she stays at her counter", at_home() and stage() == "")
	fresh("snow")
	run(12.)
	ok("nor in the snow, which makes no sound", at_home() and stage() == "")
	fresh()
	ok("at first she is at her counter", at_home())
	ok("then she goes", until(func(): return stage() == "go", 25.))
	ok("and comes to the window", until(at_window, 8.) and stage() == "hear")
	run(2.)
	ok("her hand is at her ear, she looks out", body().fig.clip == "listen" and absf(angle_difference(body().home, L._look(Life.WANTS[W], body().p))) < .2)
	ok("nobody hands her a cup meanwhile", not body().has("tea"))
	ok("once there nobody walks through her", Place.solid(body().p, .1))
	ok("she comes back", until(func(): return stage() == "", 45.) and at_home())
	ok("one line, and one only: %s" % [said], said.size() == 1 and Life.WANTS[W].hear.any(func(l): return l.replace(" ", "") == said[0].replace("\n", "").replace(" ", "")))
	ok("her hands are free again", body().fig.clip == "" and absf(angle_difference(body().home, Nests.spot(m, W, "tea")[1])) < .3)
	run(30.)
	ok("and that was enough for today", at_home() and stage() == "")

	print("an order in the middle")
	fresh()
	until(func(): return stage() == "go" and body().p.distance_to(Nests.spot(m, W, "tea")[0]) > .5, 70.)
	talk()
	run(.05)
	var stop: Vector2 = body().p
	ok("on the way: she stops, and was only going there: %s" % m.full, stage() == "held" and m.full in Life.WANTS[W].going)
	run(3.)
	ok("and stands", body().p.distance_to(stop) < .05 and body().v == 0.)
	done_talk()
	ok("then goes on", until(at_window, 9.))
	until(func(): return body().fig.clip == "listen", 2.)
	run(2.)
	var left: float = left_()
	for i in 3: # one after the other, in a hurry
		talk()
		run(.05)
		ok("there at once, and her hand stays at her ear", m.talking and m.mate.who == W and body().fig.clip == "listen" and body().fig.still and stage() == "held")
		ok("with the same things to buy and to ask", m.shown.size() >= 3)
		run(.4)
		done_talk()
		run(.3)
	run(1.5)
	ok("the rest of it, not all over again (%.1f of %.1f)" % [left_(), left], stage() == "hear" and left_() <= left and left_() > left - 4.)
	ok("home in the end", until(func(): return stage() == "", 45.) and at_home() and said.size() == 1)
	fresh()
	until(at_window, 70.)
	m.book.open("bag")
	run(1.)
	ok("your bag open: she waits", stage() == "held")
	m.book.close()
	run(1.6)
	ok("and goes on", stage() == "hear")

	print("the rain stops")
	fresh()
	until(at_window, 70.)
	run(1.)
	talk()
	ok("she says what she was at: %s" % m.full, true)
	m.choose("day", "clear", true)
	done_talk()
	said = []
	ok("no rain when you are done: back to the counter", until(func(): return stage() == "", 14.) and at_home())
	ok("and not a word about it: %s" % [said], said.is_empty())
	m.talk_to(body())
	ok("nor when you ask", not m.full in Life.WANTS[W].talk + Life.WANTS[W].going and not m.shown.any(func(a): return a[1] is String and a[1] == "life_with"))
	done_talk()
	m.choose("day", "rain", true)
	ok("it rains again the same day: she had not heard it out, so she goes once more", until(at_window, 60.))
	m.choose("day", "clear", true)
	ok("and it stops while she listens", until(func(): return stage() == "", 20.) and at_home() and said.is_empty())

	print("together")
	fresh()
	until(at_window, 70.)
	run(1.)
	talk()
	var i: int = m.shown.find(m.shown.filter(func(a): return a[1] is String and a[1] == "life_with")[0]) if m.shown.any(func(a): return a[1] is String and a[1] == "life_with") else -1
	ok("you can listen too", i >= 0)
	m.say = []
	m.choices()
	m.pick(i)
	m.typed = m.full.length()
	ok("half a step this way: %s" % m.full, m.full == Life.WANTS[W].so[0])
	m.next_line()
	ok("and that is all", not m.talking)
	m.P.p = Shop.base("tea") + Vector2(1.6, -2.4)
	ok("she goes on, and says so to you", until(func(): return said.size() > 0, 25.) and Life.WANTS[W].shared.any(func(l): return l.replace(" ", "") == said[0].replace("\n", "").replace(" ", "")))
	ok("it is yours to remember", int(m.bond.of(W).said.get("drip", -1)) == Purse.day())
	until(func(): return stage() == "", 70.)
	m.talk_to(body())
	ok("not told back to you the same day", not m.full in Life.WANTS[W].again)
	done_talk()
	Purse.ahead += 1
	while out():
		Purse.ahead += 1
	fresh("clear")
	ok("nor on a dry day", L.opening(W).is_empty())
	fresh()
	ok("but on the next wet one", L.opening(W).size() == 2 and L.opening(W)[1][0] in Life.WANTS[W].again)
	m.bond.of(W).said.drip_told = Purse.day()
	ok("once", L.opening(W).is_empty())
	m.bond.of(W).said.erase("drip")
	m.bond.of(W).said.erase("drip_told")
	until(at_window, 70.)
	talk()
	m.choices()
	m.say = []
	m.pick(m.shown.find(m.shown.filter(func(a): return a[1] is String and a[1] == "life_with")[0]))
	m.typed = m.full.length()
	m.next_line()
	until(func(): return said.size() > 0, 25.)
	ok("who went away before it came did not hear it", not m.bond.of(W).said.has("drip") and not said[0].replace("\n", " ") in Life.WANTS[W].shared)

	print("others")
	fresh()
	var f = m.net._mate("dowon")
	f.here = true
	f.p = Shop.base("tea") + Vector2(-1, 2.)
	until(func(): return stage() == "hear", 70.)
	run(.3)
	ok("a friend in the room: she only listens from where she stands", at_home() and stage() == "hear" and body().fig.clip == "listen")
	ok("for a moment", until(func(): return stage() == "", 12.) and at_home() and said.is_empty())
	fresh()
	f.here = false
	until(at_window, 70.)
	f.here = true
	ok("a friend comes in: she is back at her counter", until(func(): return stage() == "", 10.) and at_home())
	m.net.mates.erase("dowon")
	fresh()
	m.P.p = Shop.base("tea") + Life.WANTS[W].at[0]
	run(9.)
	ok("you stand at the window yourself: she does not push", at_home() and stage() in ["hear", ""])
	fresh()
	until(func(): return stage() == "go" and body().p.distance_to(Nests.spot(m, W, "tea")[0]) > .3, 70.)
	m.P.p = body().p + (Shop.base("tea") + Life.WANTS[W].at[0] - body().p).normalized() * .6
	run(3.)
	ok("somebody in her way: she waits and walks through nobody", body().p.distance_to(m.P.p) > .4)
	run(4.)
	ok("then listens from there", stage() == "hear" and L.now.has(W) and not L.now[W].there)
	m.P.p = Shop.base("tea") + Vector2(0, 2.4)
	ok("and finds her way home", until(func(): return stage() == "", 20.) and at_home())

	print("the day goes on")
	fresh()
	until(at_window, 70.)
	jumps = true
	m.sky.choose("night", "rain", true)
	run(.5)
	ok("night: she is nobody's but the day's", stage() == "")
	ok("and leaves the room by herself", until(func(): return Shop.inside_at(body().p) != "tea", 70.))
	fresh()
	until(at_window, 70.)
	jumps = true
	go_out()
	run(.2)
	ok("you leave: she is at her counter", stage() == "" and at_home())
	fresh()
	until(at_window, 70.)
	body().secret = true
	run(.2)
	ok("a story needs her: she is let go, and not touched", stage() == "" and at_window())
	body().erase("secret")
	fresh()
	until(at_window, 70.)
	jumps = true
	m.story.days.clear()
	ok("everybody to their place", not L.has(W))
	# with the island's clock
	m.net.url = "http://127.0.0.1:9"
	var d := 0
	var wet := 0.
	var april := Kst.pin
	while d < 3000 and wet == 0.: # an hour of rain, by day
		var h := (floorf(april / Net.DAYS) + d) * Net.DAYS
		if Net.sky(h + 60.)[1] == "rain":
			wet = h
		d += 1
	Kst.pin = wet + 10. * 60.
	ok("an hour of rain is found", wet > 0. and m.net.now() == Kst.pin)
	while out() or m.story.days.stop(W):
		Kst.pin += 60.
	fresh()
	ok("the island's own rain: she goes", until(at_window, 70.))
	Kst.pin = wet + Trade.DUSK * 60. - 20.
	fresh()
	run(9.)
	ok("twenty seconds before the hour turns she begins nothing", stage() == "")
	Kst.pin = wet + 10. * 60.
	while Net.sky(Kst.pin)[1] == "rain":
		Kst.pin += Net.DAYS
	fresh()
	run(9.)
	ok("rain in somebody's memory only, and not on the island: she does not go", stage() == "")
	m.net.url = ""
	Kst.pin = Time.get_unix_time_from_datetime_dict({year = 2027, month = 4, day = 12, hour = 5, minute = 0, second = 0})

	print("come in, and she is at it")
	var found := 0
	jumps = true
	for k in 6:
		Purse.ahead += 1
		if out():
			continue
		go_out()
		run(.1)
		L.clear()
		m.choose("day", "rain", true)
		m.shop.hours(true)
		run(.2)
		m.shop._move("tea")
		m.P.p = Shop.base("tea") + Vector2(0, 2.4)
		run(.2)
		found += int(at_window() and stage() == "hear")
	ok("on some days, not on all: %d" % found, found > 0 and found < 6)
	print("asked %d problems %d" % [asked, bad])
	m.free()
	quit(1 if bad else 0)
