extends SceneTree
## What the hands learn (knack.gd), on trial: steps and their edges, 05:00, once means once, two friends each their own, and that it changes nothing else in
## the game. Then how long it takes.
##   godot --headless --path godot --script check_knack.gd
var bad := 0
var asked := 0
var m
const NOON := 1799982000 # 2027-01-15 12:00 in Korea
func _init() -> void:
	_go.call_deferred()
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func at(day: int, hour := 12.) -> void:
	Kst.pin = NOON + day * 86400 + (hour - 12.) * 3600.
func wipe() -> void:
	m.purse.mine().erase("knack")
func q(s: String) -> Dictionary:
	return m.knack.of(s)
## A whole dish at the kitchen, by the game's own way.
func cook(k: String) -> void:
	m.stop()
	var need: Dictionary = {soup = {carrot = 2}, braised = {radish = 1, mackerel = 1}, compote = {apple = 1, honey = 1}}[k]
	for g in need:
		for i in need[g]:
			m.purse.add(g, 0.)
	m.P.p = m.play.spots.kitchen.p + Vector2(0, .9).rotated(-m.play.spots.kitchen.a)
	for i in 12:
		if m.play.dish(Play.COOK)[0] == k:
			break
		m.play.pick_n += 1
	for i in 2: # the only mackerel, and the museum has none: asked once
		if m.play.job.is_empty():
			m.play.make_(Play.COOK, "kitchen", ["chop", "stir"])
	for i in 400:
		m._process(.05)
		if i % 50 == 0:
			await process_frame
		if m.play.job.is_empty():
			break
func fresh() -> void: # a game as it is just after it has been switched on
	if m:
		m.free()
		await process_frame
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.purse.all.erase("dowon")
	m.become("dowon")
	m.begin()
	m.title.visible = false
	m.stop()
func same(on: bool) -> String: # one long day of it, landing three and letting one go
	Knack.on = on
	await fresh()
	seed(11)
	m.P.p = Vector2(0, 14)
	m.P.a = 0.
	m.P.want = 0.
	m.doing("fish")
	var n := 0
	var last := ""
	var took := 0
	var trail := []
	while n < 4 and took < 12000:
		m.sea.bot = trail.count("bite") != 2 # one bite is let go by
		m.tick(.033)
		took += 1
		if took % 200 == 0:
			await process_frame
			seed(11 + took) # whatever is drawn meanwhile throws dice of its own
		if m.sea.phase != last:
			last = m.sea.phase
			trail.append(last)
			n += int(last in ["show", "miss"])
		if m.sea.phase == "show" and m.sea.t > 1.5:
			m.doing("act")
		if m.P.act == "idle":
			m.doing("fish")
	m.stop()
	for k in ["soup", "braised", "compote"]:
		await cook(k)
	var p: Dictionary = m.purse.mine().duplicate(true)
	p.erase("knack")
	var fish := 0 # which fish it is hangs on the dice, and everything drawn meanwhile throws them too: how many, here; which ones, in `bites`
	var bag := []
	for g in p.bag:
		if Fish.KINDS.has(g.k):
			fish += g.n
		else:
			bag.append([g.k, g.n])
	bag.append(["fish", fish])
	return JSON.stringify([took, trail, bag, p.beom, Goods.about("braised").sell])
func bites(on: bool) -> Array: # with the same dice: who comes, and how long they are
	Knack.on = on
	var l := []
	m.P.p = Vector2(0, 14)
	for i in 60:
		seed(900 + i)
		m.sea.start(m.P.p, float(Place.shore(m.P.p, 0.)))
		l.append([m.sea.kind, m.sea.cm])
		m.sea.stop()
	return l
func rest_of() -> String: # everything of theirs but what the hands have learnt
	var p: Dictionary = m.purse.mine().duplicate(true)
	p.erase("knack")
	return JSON.stringify([p, m.sea.phase, m.sea.t, m.sea.bite_at, m.sea.nibbles, str(m.P.p), m.P.v, m.P.act])
func _go() -> void:
	at(0)
	await fresh()
	ok("off unless asked for", not Knack.on)
	m.knack.caught(true)
	m.knack.cooked("soup")
	ok("and then nothing is written", not m.purse.mine().has("knack"))
	var a: String = await same(false)
	ok("nothing, after a whole day", not m.purse.mine().has("knack"))
	var b: String = await same(true)
	var plain := bites(false)
	ok("and with the same dice the same fish come: %d kinds" % plain.reduce(func(s, q): s[q[0]] = true; return s, {}).size(), plain == bites(true))
	ok("a day with it and a day without: as many fish, as many dishes, the same prices", JSON.parse_string(a).slice(2) == JSON.parse_string(b).slice(2))
	ok("and it was counted", q("fish").xp > 0 and q("cook").xp == (3 * 12) * 10)
	# what decides a bite and a fish are the dice, the clock and the bag: it touches none of them, on any step
	for step in 5:
		m.purse.mine().knack = Knack.clean({fish = {xp = Knack.UP[step] * 10}, cook = {xp = Knack.UP[step] * 10}})
		for f in [func(): m.knack.caught(true), func(): m.knack.lost(), func(): m.knack.cooked("soup"), func(): m.knack.cooked("braised", "pot%d" % step)]:
			seed(5)
			var was := [randi(), rest_of()]
			seed(5)
			f.call()
			ok("step %d: nothing but its own page" % (step + 1), [randi(), rest_of()] == was)
	# the edges
	Knack.on = true
	for i in Knack.UP.size():
		ok("step %d begins at %d" % [i + 1, Knack.UP[i]], Knack.step(Knack.UP[i] * 10) == i + 1 and (i == 0 or Knack.step(Knack.UP[i] * 10 - 1) == i))
	ok("the weight of a day", [0, 60, 61, 120, 121, 200].map(Knack.weigh) == [0, 600, 605, 900, 902, 1060])
	for n in range(1, 200):
		wipe()
		for i in n:
			m.knack.add("fish", 1)
		if q("fish").xp != mini(Knack.weigh(n), 2040):
			ok("bit by bit is as much as at once: %d" % n, false)
	wipe()
	for i in 40:
		m.knack.caught(false)
		m.knack.add("fish", 500)
	ok("no further than the fifth step", q("fish").xp == 2040 and Knack.step(q("fish").xp) == 5)
	# a day
	wipe()
	at(0, 28.98) # 04:58 of the next morning
	for k in ["soup", "soup", "braised", "compote"]:
		m.knack.cooked(k)
	ok("three different ones: 32 and 12", q("cook").raw == 44)
	m.knack.lost()
	m.knack.lost()
	ok("one that got away counts once", q("fish").raw == 2)
	at(0, 29.02) # and 05:01
	m.knack.cooked("soup")
	m.knack.lost()
	ok("a new day at five", q("cook").raw == 12 and q("fish").raw == 2 and q("cook").xp == 560)
	at(0, 20.) # a clock set back
	m.knack.cooked("soup")
	ok("a clock set back begins no day anew", q("cook").raw == 20 and q("cook").once.count("new-soup") == 1)
	# the same pot once, for each who worked at it
	at(3)
	wipe()
	var id := "meal-%d-braised-0" % Kst.day()
	var pot := {id = id, day = Kst.day(), dish = "braised", did = {a0 = {dowon = "1"}, a1 = {minseo = "1"}, cut = {dowon = "yes"}}}
	m.meal.hear([pot], true)
	ok("cut and not yet stirred: not yet a dish", not m.purse.mine().get("knack", {}).has("cook"))
	pot.did.stir = {minseo = "yes"}
	m.meal.hear([pot], false)
	m.meal.hear([pot], true)
	m.meal.hear([pot], false)
	ok("done, and heard three times: once", q("cook").raw == 12)
	at(4)
	m.meal.hear([pot], true)
	ok("and not on the next day either", q("cook").raw == 12 and q("cook").xp == 120)
	at(3)
	m.become("minseo")
	wipe()
	m.meal.hear([pot], true)
	ok("hers is her own", q("cook").raw == 12)
	m.become("hohyeon")
	wipe()
	m.meal.hear([pot], true)
	pot.did.eat = {hohyeon = "warm"}
	m.meal.hear([pot], false)
	ok("who only ate has eaten", not m.purse.mine().get("knack", {}).has("cook"))
	var gave := {id = "meal-%d-braised-1" % Kst.day(), day = Kst.day(), dish = "braised", did = {a0 = {hohyeon = "1"}, a1 = {minseo = "1"}, cut = {dowon = "yes"}, stir = {dowon = "yes"}}}
	m.meal.hear([gave], true)
	ok("who only brought something neither", not m.purse.mine().get("knack", {}).has("cook"))
	# ways
	ok("no way before the fifth", m.knack.choose("cook", "cook_a") != "" and q("cook").job == "")
	for w in ["dowon", "minseo"]:
		m.become(w)
		q("cook").xp = 2040
		ok("the same for two friends", m.knack.choose("cook", "cook_a") == "" and q("cook").job == "cook_a")
	ok("another once at once", m.knack.choose("cook", "cook_b") == "" and q("cook").job == "cook_b")
	ok("then not again today", m.knack.choose("cook", "cook_a") != "" and q("cook").job == "cook_b")
	at(4)
	ok("tomorrow, yes", m.knack.choose("cook", "cook_a") == "")
	ok("two points, and no more", m.knack.pick("cook", "cook_t1") == "" and m.knack.pick("cook", "cook_t3") == "" and m.knack.pick("cook", "cook_t2") != "" and m.knack.pick("cook", "cook_t1") == "" and q("cook").picks.size() == 2)
	ok("the other skill has its own", q("fish").xp == 0 and m.knack.pick("fish", "fish_t1") != "")
	# on the page
	var path := "user://knack_try.json"
	m.purse.save(path)
	var p := Purse.new()
	p.open(path)
	var mine_ := JSON.stringify(q("cook"))
	ok("read again as it was", JSON.stringify(p.all.minseo.knack.cook) == mine_)
	Knack.on = false
	var r := Purse.new()
	r.open(path)
	ok("a game that has it off does not use it", not r.all.minseo.has("knack"))
	r.save(path)
	Knack.on = true
	p = Purse.new()
	p.open(path)
	ok("but hands it on", p.all.minseo.has("knack") and JSON.stringify(p.all.minseo.knack.cook) == mine_)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var c := Knack.clean({cook = {xp = 1e300, day = "x", raw = -5, once = [1, "a"], job = "king", picks = ["cook_t1", "cook_t1", "cook_t9", "cook_t2", "cook_t3"]}, fish = 3, war = {}})
	ok("nonsense on a page: %s" % c, c.size() == 1 and c.has("cook") and c.cook.xp <= 2040 and c.cook.raw == 0 and c.cook.once == ["a"] and c.cook.job == "" and c.cook.picks.size() <= 2)
	# nobody else asks it
	var who := []
	for f in DirAccess.get_files_at("res://"):
		if f.ends_with(".gd") and not f.begins_with("check_") and f != "knack.gd" and "knack" in FileAccess.get_file_as_string("res://" + f).to_lower():
			who.append(f)
	ok("only where something is finished: %s" % [who], who == ["fishing.gd", "main.gd", "meal.gd", "play.gd", "purse.gd"])
	_long()
	print("asked %d problems %d" % [asked, bad])
	quit(int(bad > 0))
## How many days of play until each step, weighed and unweighed.
func _long() -> void:
	m.become("chaerin")
	var ways := {"두 접시, 두 가지": [2, 2, 0], "세 접시, 세 가지": [3, 3, 0], "여섯 접시": [6, 3, 0], "열두 접시": [12, 3, 0], "물고기 넷": [0, 0, 4], "물고기 열": [0, 0, 10], "물고기 스물다섯": [0, 0, 25]}
	for t in [true, false]:
		Knack.taper = t
		for w in ways:
			wipe()
			var s: String = "cook" if ways[w][0] else "fish"
			var days := {}
			for d in 60:
				at(100 + d)
				for i in ways[w][0]:
					m.knack.cooked(["soup", "braised", "compote"][i % ways[w][1]])
				for i in ways[w][2]:
					m.knack.caught(d == 0 and i < 5)
				for n in range(2, 6):
					if Knack.step(q(s).xp) >= n and not days.has(n):
						days[n] = d + 1
			print("하루에 %s: %s%s" % [w, days.keys().map(func(n): return "%d단계 %d일" % [n, days[n]]), "" if t else " (줄이지 않으면)"])
	Knack.taper = true
	Knack.on = false
