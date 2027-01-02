class_name Play extends Node3D
## Things to do with your hands: the net, the sea, the soil, the bench and the pot, and games in the square.
## days until it is ripe, how many, in how many days again, what the seeds cost; `when` it is sown (racks.gd), or all the year round. What has been sown is always brought home once.
const CROPS := {strawberry = {days = 3, n = 4, again = 2, price = 40}, carrot = {days = 3, n = 3, again = 0, price = 30}, radish = {days = 3, n = 2, again = 0, price = 50}, pumpkin = {days = 5, n = 1, again = 0, price = 150},
	pea = {days = 3, n = 3, again = 0, price = 45, when = ["spring"]}, tomato = {days = 4, n = 2, again = 3, price = 70, when = ["summer"]},
	sweetpotato = {days = 4, n = 3, again = 0, price = 55, when = ["autumn"]}, cabbage = {days = 5, n = 2, again = 0, price = 90, when = ["autumn", "winter"]},
	lettuce = {days = 2, n = 3, again = 0, price = 25, when = ["spring"]}, potato = {days = 3, n = 4, again = 0, price = 40, when = ["spring"]}, wheat = {days = 4, n = 4, again = 0, price = 60, when = ["spring"]},
	pepper = {days = 3, n = 3, again = 3, price = 50, when = ["summer"]}, cucumber = {days = 3, n = 3, again = 3, price = 40, when = ["summer"]}, eggplant = {days = 4, n = 2, again = 0, price = 75, when = ["summer"]},
	corn = {days = 4, n = 3, again = 0, price = 80, when = ["summer"]}, watermelon = {days = 7, n = 1, again = 0, price = 240, when = ["summer"]},
	sorghum = {days = 4, n = 4, again = 0, price = 55, when = ["autumn"]}, grape = {days = 5, n = 3, again = 3, price = 125, when = ["autumn"]},
	spinach = {days = 3, n = 3, again = 0, price = 35, when = ["autumn", "winter"]}, scallion = {days = 2, n = 2, again = 0, price = 30, when = ["autumn", "winter"]},
	tulip = {days = 3, n = 2, again = 0, price = 50, when = ["spring"], flower = true}, sunflower = {days = 4, n = 2, again = 0, price = 70, when = ["summer"], flower = true},
	cosmos = {days = 3, n = 3, again = 0, price = 35, when = ["autumn"], flower = true}, pansy = {days = 3, n = 2, again = 0, price = 45, when = ["winter"], flower = true}}
const PLOTS := 16
const CRAFT := {chime = {shell = 3}, duck = {wood = 2}, wreath = {cone = 2, daisy = 1}}
const COOK := {stew = {fish = 1}, compote = {apple = 1, honey = 1}, soup = {carrot = 2}, braised = {radish = 1, mackerel = 1}}
const TUNES := {guitar = "기타", janggu = "장구", flute = "피리"}
const SEA := {conch = 50, urchin = 30, abalone = 20}
## What stands where: kind, x, z, which way it faces, half sizes.
const PLACES := [["seedstand", -40.4, -6.9, 0., .54, .24], ["workbench", -47.2, -6.85, .05, .66, .32], ["rack", -5.2, -10.2, .25, .68, .24], ["mat", 7.4, 8.6, -.5, 0., 0.]]
## The kitchen that is for everybody stands in the bakery, along the wall of the window side: where several cook together (meal.gd). One's own is at home (homes.gd).
const KITCHEN := [Vector2(-5.06, 1.98), PI / 2.]
const WORK := {valkyrie = "hammer", nasera = "water", lumi = "guitar", ttukkang = "hammer"}
var main: Node3D
var stove: Stove
var bugs := Bug.new()
var field := Field.new()
var spots := {} # kind -> {p, a, n}
var bits: Array = [] # what flies about for a moment: {n, v, t, spin}
var sneaking := false
var still := 0.
var pick_n := 0 # which one of several, turned over with R
var job := {} # work in hand: {clip, t, at, then}
var beds: Array = [] # nodes of what grows, beside mine().crops
var cracks: Array = [] # {i, p, n, dug}
var crack_of := ""
var balls: Array = [] # snowballs in the air: {n, v, by}; yours and theirs may cross
var armed := false
var yut: Array = []
var yut_t := -1.
var tune := ""
var notes := 0
var last_note := 0.
var wet := false
var y := 0.
var under := 0. # seconds below
var deep := false
var dip := {} # on the way in or out: {t, from, to, y0, y1, out}
var sea: Array = [] # {k, p, n, t}
var sea_wait := 0.

func setup(m: Node3D) -> void:
	main = m
	add_child(bugs)
	bugs.setup(m)
	add_child(field)
	field.setup(m)
	for q in PLACES:
		var at := Vector2(q[1], q[2])
		for i in 200: # the first free ground about where it was meant to stand
			var p := Vector2(q[1], q[2]) + Vector2.from_angle(i * 2.4) * .16 * sqrt(float(i))
			if not Haul.clash(p, maxf(q[4], .5), maxf(q[5], .4), q[3]) and Place.stand(p, .3):
				at = p
				break
		var n := Goods.make(q[0])
		n.position = Vector3(at.x, Place.walk_y(at.x, at.y) + (.075 if q[0] == "mat" else 0.), at.y) # paving stands a little proud
		n.rotation.y = q[3]
		add_child(n)
		if q[4] > 0.:
			Place.put_solid(n, [at.x, at.y, q[4], q[5], q[3]])
		spots[q[0]] = {p = at, a = q[3], n = n}
	var oven: Vector2 = Shop.base("bakery") + KITCHEN[0]
	spots.kitchen = {p = oven, a = KITCHEN[1], n = Goods.make("kitchen")}
	spots.kitchen.n.position = Vector3(oven.x, Place.walk_y(oven.x, oven.y), oven.y)
	spots.kitchen.n.rotation.y = KITCHEN[1]
	add_child(spots.kitchen.n)
	Place.put_solid(spots.kitchen.n, [oven.x, oven.y, .74, .34, KITCHEN[1]])
	stove = Stove.new(main, spots.kitchen.n)
	var i := 0
	for k in TUNES:
		var n := Goods.make(k)
		spots.rack.n.add_child(n)
		n.position = [Vector3(-.36, .72, .1), Vector3(.05, .47, 0), Vector3(.36, .9, .08)][i]
		n.rotation = [Vector3(-.1, 0, PI / 2), Vector3.ZERO, Vector3(0, 0, PI / 2 + .1)][i]
		spots[k] = n
		i += 1
	for j in 4:
		var n := Goods.make("yut")
		add_child(n)
		n.position = spots.mat.n.position + (spots.mat.n.basis * Vector3(.35 + j * .09, .035, .1 * (j % 2)))
		n.rotation.y = .4 * j
		yut.append(n)
	lay()

# ---- the button
## What can be done here, or nothing. Asked after people and before water.
func offer() -> Array:
	var P = main.P
	if not job.is_empty() or not dip.is_empty():
		return []
	if wet:
		return ["up", "올라가기"] if deep else ["dive", "잠수하기   Z 뛰어든 자리로"] if deep_here() else ["shallow", "더 깊은 곳에서 잠수해요   Z 뛰어든 자리로"]
	if tune:
		return ["drop_tune", ("그만 치기" if tune == "piano" else "내려놓기") + "   1~8 치기"]
	if armed:
		return ["throw", "눈 던지기"]
	if P.fig.tool_k == "net":
		return ["swing", "휘두르기   N 넣기"]
	return field.offer()
func deep_here() -> bool:
	return Place.water(main.P.p.x, main.P.p.y) - Place.ground(main.P.p.x, main.P.p.y) > 1.15
func offer_near() -> Array:
	var P = main.P
	var c := target()
	if c >= 0:
		var q: Array = main.purse.mine().crops[c]
		var name_: String = Goods.about(q[0]).name
		if ripe(q):
			return ["harvest", name_ + " 거두기" + (" · 철이 지나 포기도 정리해요" if CROPS[q[0]].again and not Field.season(q[0]) else "")]
		if not q[4]:
			return ["water", name_ + "에 물 주기"]
		if have("compost") and not field.fed(q) and Field.ODD.has(q[0]):
			return ["feed", "거름 주기 · 이번엔 %s 열려요 (수와 값은 그대로)" % Talk.subject(Field.ODD[q[0]][0])]
	for q in cracks:
		if P.p.distance_to(q.p) < 1.1:
			return ["dig", "파 보기" if not q.dug else "한 번 더 파기"]
	if at_("seedstand"):
		var l := on_sale()
		var k: String = l[pick_n % l.size()]
		return ["buy_seed", "%s 사기 · %d범   R 다른 것" % [Goods.about(packet(k)).name, cost(k)]]
	if at_("workbench"):
		return ["craft", _recipe(CRAFT, "만들기")]
	if at_("kitchen"):
		var q: Dictionary = main.meal.choice()
		return ["cook", main.meal.line(q) if q else _recipe(COOK, "끓이기")]
	if at_("rack"):
		return ["take_tune", TUNES.values()[pick_n % 3] + " 들기   R 다른 악기"]
	if at_("mat"):
		return ["yut", "윷 던지기"]
	if field.stand != Vector2.INF and P.p.distance_to(field.stand) < .95:
		return ["f_hoe", "괭이 들기"]
	var s := sowable()
	var at := bare()
	if at == Vector2.INF:
		return []
	if s:
		return ["sow", "%s 심기%s" % [Goods.about(s[pick_n % s.size()]).name, "   R 다른 씨앗" if s.size() > 1 else ""]]
	if seeds() and field.at(at) >= 0: # only where you have come to sow: when it will be time
		var k: String = seeds()[0].trim_prefix("seed_")
		return ["wait_seed", "%s %s부터 심어요" % [Talk.topic(Goods.about("seed_" + k).name), Field.date(Field.next(k))]]
	return []
## What lies on the stand and in the drawers today: what is sown now, and compost.
static func on_sale(d := Purse.day()) -> Array:
	return CROPS.keys().filter(func(k): return Field.season(k, d)) + ["compost"]
static func packet(k: String) -> String:
	return k if k == "compost" else "seed_" + k
static func cost(k: String) -> int:
	return Field.DUNG if k == "compost" else CROPS[k].price
## Paid for and into the bag, if it is still to be had: by a button drawn before five in the morning nothing of yesterday's is sold.
func buy(k: String) -> bool:
	if not k in on_sale():
		main.toast("%s 심는 철이 지났어요. 범은 그대로예요" % Talk.topic(Goods.about(packet(k)).name))
	elif main.purse.mine().beom < cost(k):
		main.toast("범이 모자라요")
	elif not main.purse.fits(packet(k)):
		main.toast("가방이 꽉 찼어요")
	else:
		main.purse.mine().beom -= cost(k)
		gain(packet(k))
		if CROPS.get(k, {}).has("when"):
			main.stamps.did("S23")
		return true
	return false
func at_work() -> bool: # right at the bench or the pot: work comes before talk
	return at_("workbench") or at_("kitchen")
func offer_last() -> Array:
	return ["snow", "눈 뭉치기"] if main.sky.lie > .4 and Place.region(main.P.p) != "" else []
func at_(k: String) -> bool:
	return main.P.p.distance_to(spots[k].p) < {mat = 1.5, workbench = 1.12, kitchen = 1.12}.get(k, 1.45)
func _ahead(d: float) -> Vector2:
	return main.P.p + Vector2(sin(main.P.a), cos(main.P.a)) * d
func have(k: String) -> int:
	return main.purse.mine().bag.reduce(func(n, q): return n + (q.n if q.k == k or k == "fish" and Fish.cooks(q.k) else 0), 0)
## What can be made here, one after the other: [what, what goes in]. Where any fish will do, each kind that you have is a choice of its own:
## none is ever taken without having been named.
func dishes(of: Dictionary) -> Array:
	var l := []
	for k in of:
		var kinds := []
		if of[k].has("fish"):
			for q in main.purse.mine().bag:
				if Fish.cooks(q.k) and not q.k in kinds:
					kinds.append(q.k)
			kinds.sort_custom(func(a, b): return Purse.worth(a) < Purse.worth(b))
		for f in kinds:
			var need: Dictionary = of[k].duplicate()
			need.erase("fish")
			need[f] = of[k].fish
			l.append([k, need])
		if kinds.is_empty():
			l.append([k, of[k]])
	return l
func dish(of: Dictionary) -> Array:
	var l := dishes(of)
	return l[main.meal.index() if of == COOK and main.homes.pot().is_empty() else pick_n % l.size()]
## The only one of its kind that you have, and the museum has none yet.
func dear(k: String) -> bool:
	return Fish.KINDS.has(k) and main.hall.wants(k) and have(k) == 1 and not main.hall.has(k)
var sure := {} # a fish you were asked about, and when
func _recipe(of: Dictionary, verb: String) -> String:
	var d := dish(of)
	var k: String = d[0]
	var need: Dictionary = d[1]
	var l := []
	for q in need:
		l.append("%s %d/%d%s" % ["물고기" if q == "fish" else Goods.about(q).name, mini(have(q), need[q]), need[q], "(한 마리뿐, 박물관에 아직 없어요)" if dear(q) else ""])
	return "%s %s · %s   R 다른 것" % [Goods.about(k).name, verb, ", ".join(l)]
## R turns to the next of whatever is offered.
func other() -> bool:
	if main.shop.inside() and main.nearest() and (main.nearest()[0] == "craft" or main.nearest()[0] == "cook" and main.homes.pot()):
		pick_n += 1
		return true
	if main.meal.offer() and main.meal.choices().size() > 1 and (main.nearest() + [""])[0] == "meal":
		pick_n += 1
		return true
	var o := offer_near()
	if field.on and field.offer():
		return field.other()
	if o and o[0] in ["buy_seed", "craft", "cook", "take_tune"] or o and o[0] == "sow" and sowable().size() > 1:
		pick_n += 1
		return true
	return false

func doing(k: String) -> bool:
	var P = main.P
	match k:
		"net":
			P.fig.take("net")
			learned()
			main.toast("Ctrl을 누르면 살금살금 다가가요")
		"swing":
			_work("net_hit", _swung.bind(false), .31)
		"sow": sow()
		"water": water(target(1.1))
		"feed": field.feed(target(1.1))
		"harvest": harvest(target(1.1))
		"dig": dig()
		"buy_seed":
			var l := on_sale()
			buy(l[pick_n % l.size()])
		"craft": make_(CRAFT, "workbench", ["hammer", "hammer"])
		"cook":
			if main.homes.pot().is_empty() and main.meal.choice():
				main.meal.act()
			else:
				make_(COOK, "kitchen", ["chop", "stir"])
		"take_tune":
			main.stop_quiet()
			tune = TUNES.keys()[pick_n % 3]
			spots[tune].visible = false
			P.act = "tune"
			P.fig.clip = tune
			P.want = main.c.yaw
			notes = 0
			main.toast("숫자 1부터 8까지 여덟 음이에요")
		"drop_tune": put_away()
		"yut":
			var m: Dictionary = spots.mat
			var side: Vector2 = (P.p - m.p).normalized() if P.p != m.p else Vector2(0, 1)
			main.glide(m.p + side * 1.15)
			main.face(P, m.p)
			_work("yut", Callable())
			yut_t = 0.
		"snow":
			_work("snow_make", func(): arm(true), 2.1)
		"throw": # broken off before it flies, it is still in your hand
			_work("snow_throw", func():
				_throw(P.fig, _ahead(6.), "me")
				arm(false), .43)
		"dive":
			deep = true
			under = 0.
		"shallow": main.toast("여기는 발이 닿을 만큼 얕아요")
		"up": deep = false
		_:
			if k == "wait_seed":
				return true
			if not k.begins_with("f_"):
				return false
			field.doing(k)
	return true
func arm(yes: bool) -> void:
	armed = yes
	main.P.fig.take("snowball" if yes else "")
	main.P.fig.tool_at = "R"

## A piece of work: nothing else until it is done, unless you walk off. `then` happens at the moment `at`.
func _work(clip: String, then: Callable, at := -1.) -> void:
	var P = main.P
	P.goal = null
	P.act = "work"
	P.fig.clip = clip
	job = {clip = clip, t = 0., then = then, at = at, len = Figure.clips()[clip].t, done = false, after = Callable()}
## Broken off. What is already done stays done.
func leave() -> void:
	job = {}
	yut_t = -1. if yut_t < .9 else yut_t
	if tune:
		put_away()
	var f: Figure = main.P.fig
	if f.clip == "hide" or Figure.clips().has(f.clip):
		f.clip = ""
		if f.tool_k not in ["net", "snowball", "hoe"]:
			f.take("")
	f.give_prop(null)
## At the keys of the piano at home. It is not picked up: you stand at it.
func sit_at(k: String, it: Dictionary) -> void:
	main.stop_quiet()
	tune = k
	main.P.act = "tune"
	main.P.fig.clip = k
	main.glide(it.p + Vector2(clampf((main.P.p - it.p as Vector2).rotated(it.a).x, -.3, .3), Haul.KINDS[it.k].d + .24).rotated(-it.a))
	main.P.want = it.a + PI
	notes = 0
	main.toast("숫자 1부터 8까지 여덟 음이에요")
func put_away() -> void:
	if tune and spots.has(tune):
		spots[tune].visible = true
	tune = ""
	main.P.fig.clip = ""
	main.P.fig.take("")
	if main.P.act == "tune":
		main.P.act = "idle"
## The net comes out with N, or out of the bag, and goes in again with N or X. E never offers it: an insect behind you is no reason to lose the water in front of you.
func net() -> void:
	if main.P.fig.tool_k == "net":
		if job.is_empty():
			empty()
	elif can_net():
		main.doing("net")
func can_net() -> bool:
	return main.renew.at_ease() and not main.shop.inside() and main.P.act != "ride" and main.ride.step in ["", "by"]
## Once in a life, to somebody who has never had it out: standing still for a moment with an insect close before them, and nothing else to do there.
const NET_HINT := "N으로 잠자리채를 꺼낼 수 있어요"
var gaze := 0.
func _notice(dt: float) -> void:
	var on: bool = main.hud.toast.visible and main.hud.toast.text == NET_HINT
	if Prefs.now.net and not on:
		return
	var P = main.P
	var there: bool = P.act == "idle" and P.v < .1 and bugs.all.any(func(b):
		var d: Vector2 = Vector2(b.at.x, b.at.z) - P.p
		return b.st != "flee" and d.length() < 2.3 and absf(angle_difference(P.a, atan2(d.x, d.y))) < deg_to_rad(35.)) and can_net() and main.nearest().is_empty()
	if on and not there:
		main.toast_t = 0.
		main.hud.toast.visible = false
	gaze = gaze + dt if there else 0.
	if gaze >= .6 and not main.hud.toast.visible and not Prefs.now.net:
		learned()
		if not main.purse.mine().known.any(func(k): return Bug.KINDS.has(k)) and not main.purse.mine().bag.any(func(q): return Bug.KINDS.has(q.k)):
			main.toast(NET_HINT)
			main.toast_t = 2.
func learned() -> void:
	if not Prefs.now.net:
		Prefs.put("net", true, main.kept())
## Whatever is over the shoulder or in the fist.
func empty() -> bool:
	var f: Figure = main.P.fig
	if field.on:
		field.away()
		return true
	if f.tool_k == "net":
		f.take("")
		return true
	if armed:
		arm(false)
		return true
	return false
func gain(k: String) -> void:
	main.purse.add(k, 0.)
	main.purse.meet(k)
	main.hud.gain("+ " + Goods.about(k).name)
	main.keep()
## Held up between the hands and into the bag.
func show_(k: String, size := 1.) -> void:
	var n := Goods.make(k)
	n.scale = Vector3.ONE * size
	main.P.fig.give_prop(n)

# ---- the net
func _swung(_x := false) -> void:
	var P = main.P
	var at := _ahead(.98)
	var b := bugs.under(at)
	if b and not main.purse.fits(b.k):
		bugs.scare(b)
		main.toast("가방이 꽉 차서 놓아주었어요")
		job.after = func(): _work("net_miss", Callable())
	elif b:
		var k: String = b.k
		bugs.take(b)
		gain(k) # yours from this moment, whatever you do next
		job.after = func():
			main.toast(Bug.KINDS[k].name + "! " + Bug.KINDS[k].say)
			P.fig.take("")
			_work("peep", func(): P.fig.give_prop(null), 2.55)
			show_(k, 1.15)
	else:
		for q in bugs.all:
			if P.p.distance_to(Vector2(q.at.x, q.at.z)) < 2.6 and q.st != "flee":
				bugs.scare(q)
		job.after = func():
			_work("net_miss", Callable())
			if randf() < .05 and bugs.all: # it is sitting on your head
				var n := Bug.body(bugs.all.pick_random().k)
				P.fig.sk.add_child(n)
				n.position = P.fig.sk.get_bone_global_pose(P.fig.bone.head) * Vector3(.05, .56, 0)
				get_tree().create_timer(1.8).timeout.connect(n.queue_free)

# ---- the soil
func seeds() -> Array:
	return main.purse.mine().bag.filter(func(q): return str(q.k).begins_with("seed_")).map(func(q): return q.k)
func sowable() -> Array:
	return seeds().filter(func(k): return CROPS.has(k.trim_prefix("seed_")) and Field.season(k.trim_prefix("seed_")))
## The plant your hands would be at: in the field the one in the square before you and no other, elsewhere the nearest.
func target(r := .85) -> int:
	var i: int = field.ahead()
	return field.plant(i) if i >= 0 else crop_at(main.P.p, r)
## Where a seed would go now: the middle of the square before you, or the ground at your feet; Vector2.INF when nowhere.
func bare() -> Vector2:
	var i: int = field.ahead()
	if i >= 0:
		return Field.spot(field.page(), i) if field.soil(i) and main.purse.mine().crops.size() < PLOTS else Vector2.INF
	var p := _ahead(.5)
	return p if plot(p) else Vector2.INF
func crop_at(p: Vector2, r: float) -> int:
	var o := -1
	var l: Array = main.purse.mine().crops
	for i in l.size():
		var d := p.distance_to(Vector2(l[i][1], l[i][2]))
		if d < r:
			r = d
			o = i
	return o
func age(q: Array) -> int:
	return Purse.day() - int(q[3])
func ripe(q: Array) -> bool:
	return age(q) >= CROPS[q[0]].days
func plot(p: Vector2) -> bool:
	return main.haul.in_yard(main.me.who, p) and Place.stand(p, .22) and crop_at(p, .55) < 0 and not Haul.clash(p, .16, .16, 0.) and not Haul.on_road(p, .1) and main.purse.mine().crops.size() < PLOTS and field.at(p) < 0
func sow(k := "") -> void:
	var s := sowable()
	var at := bare()
	if s.is_empty() or at == Vector2.INF:
		return
	k = k if k else s[pick_n % s.size()]
	var c := k.trim_prefix("seed_")
	_work("plant", func(): # looked at again with the seed in your fingers: a new day, or another page, may have come in between
		if not Field.season(c):
			main.toast("밤사이 철이 바뀌었어요. 씨앗은 그대로 있어요")
		elif crop_at(at, .5) < 0 and main.purse.mine().crops.size() < PLOTS and main.purse.use(k, 1):
			main.presents.did("sown")
			main.purse.mine().crops.append([c, snappedf(at.x, .01), snappedf(at.y, .01), Purse.day(), false])
			if CROPS[c].has("when"):
				main.stamps.did("S23")
			main.keep()
			lay(), .95)
	job.clods = at
	_row(at, func(i): return field.soil(i) and k in sowable() and main.purse.mine().crops.size() < PLOTS, func(_i): sow(k))
func water(c: int) -> void:
	if c < 0:
		return
	var q: Array = main.purse.mine().crops[c]
	main.face(main.P, Vector2(q[1], q[2]))
	_work("water", func():
		var now := _still(q)
		if now:
			now[4] = true
			main.stamps.did("S22")
			main.keep()
			lay(), 1.7)
	job.pour = Vector2(q[1], q[2])
	_row(job.pour, func(i): return field.plant(i) >= 0 and not main.purse.mine().crops[field.plant(i)][4] and not ripe(main.purse.mine().crops[field.plant(i)]), func(i): water(field.plant(i)))
## In the field, while the key is kept down, the same goes on along the row: one square after the other, each of them done for good before the next is begun.
func _row(p: Vector2, yes: Callable, go: Callable) -> void:
	var i: int = field.at(p)
	if i < 0:
		return
	job.onward = func() -> bool:
		if not field.down():
			return false
		var n: int = field.beside(i, yes) if field.at(p) == i else -1
		if n < 0:
			return false
		if main.P.fig.prop:
			main.P.fig.give_prop(null)
		field.step_to(i, n)
		main.face(main.P, Field.spot(field.page(), n))
		main.P.a = main.P.want
		go.call(n)
		return true
## The same plant on the page as it is now: another page may have come from the island while your hands were at work.
func _still(q: Array) -> Array:
	for o in main.purse.mine().crops:
		if o[0] == q[0] and o[1] == q[1] and o[2] == q[2] and o[3] == q[3]:
			return o
	return []
func harvest(i: int) -> void:
	if i < 0:
		return
	var P = main.P
	var q: Array = main.purse.mine().crops[i]
	var k: String = q[0]
	var n: int = CROPS[k].n + int(q[4])
	var at := Vector2(q[1], q[2])
	if not main.purse.fits(k, n):
		main.toast("가방에 %d개가 들어갈 자리가 없어요. 그대로 두고 갈게요" % n)
		return
	main.face(P, at)
	var gap: float = P.p.distance_to(at)
	var near: float = NEAR.get(k, .42)
	if gap > .05 and not Place.stand(at + (P.p - at) / gap * near):
		near = .42
	if gap > .05 and Place.stand(at + (P.p - at) / gap * near):
		main.glide(at + (P.p - at) / gap * near)
	_work(way(k), func():
		q = _still(q)
		if q.is_empty() or not ripe(q):
			job.erase("onward")
			return
		n = CROPS[k].n + int(q[4]) # watered meanwhile, on another page
		if not main.purse.fits(k, n):
			job.erase("onward")
			main.toast("가방에 %d개가 들어갈 자리가 없어요. 그대로 두고 갈게요" % n)
			return
		for j in n:
			main.purse.add(k, 0.)
		var odd: Array = field.took(q)
		if CROPS[k].again and Field.season(k): # it bears again in a few days
			q[3] = Purse.day() - CROPS[k].days + CROPS[k].again
			q[4] = false
		else:
			main.purse.mine().crops.erase(q)
		main.hud.gain("+ %s %d개" % [Goods.about(k).name, n])
		if odd[1]:
			main.toast("%s 처음 만났어요! 모양을 그웬에게 보여 줘도 좋겠어요" % Talk.object(Field.ODD[k][0]))
		field.reaped()
		main.stamps.did("S25")
		main.keep()
		if SOIL.get(k, 0):
			clods(at, SOIL[k])
		else:
			burst(Vector3(at.x, Place.walk_y(at.x, at.y) + .2, at.y), 3, "#86a860", .7, .014)
		show_(held_(k, odd[0]), {pumpkin = 1.7, watermelon = 1.5}.get(k, 1.25))
		P.fig.lift_from(Vector3(at.x, Place.walk_y(at.x, at.y) + .1, at.y))
		lay(), 1.18)
	_row(at, func(j): return field.plant(j) >= 0 and ripe(main.purse.mine().crops[field.plant(j)]), func(j): harvest(field.plant(j)))
## Every plant has its own way of being taken, as long as any other: a root is pulled, a berry is caught, a melon is hugged. One without its own is pulled.
static func way(k: String) -> String:
	return "harvest_" + k if Figure.clips().has("harvest_" + k) else "pull"
const NEAR := {carrot = .3, strawberry = .3, radish = .32, sweetpotato = .29, potato = .32, lettuce = .32, spinach = .3, scallion = .3, pansy = .3, cabbage = .38, pea = .34, tomato = .34, pepper = .34, cucumber = .34, eggplant = .34, grape = .34, tulip = .3, cosmos = .32, sunflower = .32, corn = .38, wheat = .36, sorghum = .38} # how close you come to it, so that the hands are there: what is small needs you over it
const SOIL := {carrot = 5, radish = 4, sweetpotato = 6, potato = 3, spinach = 2, scallion = 3} # crumbs of earth that come up with it; from the others only a bit of leaf
## How it looks in your hands: the odd one as itself.
static func held_(k: String, odd: bool) -> String:
	return k if not odd else ("o_" if ResourceLoader.exists("res://goods/o_%s.scn" % k) else "v_") + k
## Puts out what grows in your yard and today's cracked ground.
func lay() -> void:
	for n in beds:
		n.queue_free()
	beds = []
	for q in main.purse.mine().crops:
		beds.append(_bed(q, field.fed(q)))
	field.lay()
	var tag := "%s %d" % [main.me.who, Purse.day()]
	if tag == crack_of:
		return
	crack_of = tag
	for w in main.FRIENDS: # a day older too
		lay_for(w)
	_cracks(tag)
## What a friend grows: to look at.
var others := {} # friend -> nodes
func lay_for(w: String) -> void:
	for n in others.get(w, []):
		n.queue_free()
	var l: Array = main.homes.seen[w].get("crops", []) if w != main.me.who and main.homes.seen.has(w) else []
	others[w] = range(l.size()).map(func(i): return _bed(l[i], i in main.homes.seen[w].get("odd", [])))
	field.lay_for(w)
func _bed(q: Array, odd := false) -> Node3D:
	var hold := Node3D.new()
	var bed := Goods.make("bed")
	if q[4]:
		bed.scale = Vector3(1.12, 1.05, 1.12)
		for m in bed.find_children("*", "MeshInstance3D", true, false): # wet soil is dark soil
			var o := StandardMaterial3D.new()
			o.albedo_color = Color("#543a28")
			o.roughness = .5
			m.material_override = o
	hold.add_child(bed)
	var a := age(q)
	if a >= CROPS[q[0]].days or a > 0 and CROPS[q[0]].again and a >= CROPS[q[0]].days - 1:
		var fruit: Array = Field.FRUIT[q[0]]
		var b: String = fruit[int(odd)] if ripe(q) else ""
		if not (b and fruit[0] == "" and fruit.size() > 4): # the whole of it is the odd one
			var g := Goods.make("p_" + q[0])
			g.position.y = .03
			g.scale = Vector3.ONE * 1.25
			hold.add_child(g)
		if b:
			var f := Goods.make(b)
			f.scale = Vector3.ONE * float(fruit[2])
			f.position = fruit[3]
			hold.add_child(f)
	elif a > 0:
		var g := Goods.make("sprout")
		g.position.y = .03
		g.scale = Vector3.ONE * (.8 + .5 * a / CROPS[q[0]].days)
		hold.add_child(g)
	if odd:
		var t := Goods.make("tag")
		t.position = Vector3(.0, .0, .29)
		t.scale = Vector3.ONE * 1.2
		t.rotation.y = -float(q[1]) * 7. + .2 # it is read from the same side wherever it stands
		t.position = t.position.rotated(Vector3.UP, t.rotation.y)
		hold.add_child(t)
	hold.position = Vector3(q[1], Place.walk_y(q[1], q[2]), q[2])
	hold.rotation.y = float(q[1]) * 7.
	add_child(hold)
	return hold
func _cracks(tag: String) -> void:
	for q in cracks:
		q.n.queue_free()
	cracks = []
	var r := RandomNumberGenerator.new()
	r.seed = hash("crack " + tag)
	var i := 0
	var tries := 0
	var gone := []
	while i < 6 and tries < 600:
		tries += 1
		var road: Dictionary = Place.d.roads[r.randi() % Place.d.roads.size()]
		var c_: Array = road.c[r.randi_range(1, road.c.size() - 2)]
		var p := Vector2(c_[0], c_[1]) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(road.w + .9, 6.)
		if not Place.stand(p, .5) or Haul.on_road(p, .3) or main.FRIENDS.any(func(w): return main.haul.in_yard(w, p)) or (cracks + gone).any(func(q): return p.distance_to(q.p) < 12.):
			continue
		i += 1
		var turn := r.randf() * TAU
		if i in main.purse.dug(): # its place is still taken, or the others would move when you come back
			gone.append({p = p})
			continue
		var n := Goods.make("crack")
		n.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
		n.rotation.y = turn
		n.scale = Vector3.ONE * 1.4
		add_child(n)
		cracks.append({i = i, p = p, n = n, dug = false})
func dig() -> void:
	var P = main.P
	var l := cracks.filter(func(q): return P.p.distance_to(q.p) < 1.3)
	if l.is_empty():
		return
	var q: Dictionary = l[0]
	main.face(P, q.p)
	var gap: float = P.p.distance_to(q.p)
	if gap > .05 and Place.stand(q.p + (P.p - q.p) / gap * .55):
		main.glide(q.p + (P.p - q.p) / gap * .55)
	_work("dig", func(): clods(q.p, 12), .85)
	job.after = func():
		if not q.dug:
			q.dug = true
			q.n.scale = Vector3(1.9, 1.6, 1.9)
			main.toast("뭔가 단단한 게 닿았어요")
			return
		var k: String = ["fossil", "fossil", "stone", "glass"][hash(crack_of + str(q.i)) % 4]
		if not main.purse.fits(k):
			main.toast("가방이 꽉 찼어요")
			return
		if crack_of == "%s %d" % [main.me.who, Purse.day()]: # begun before five in the morning it was still yesterday's
			main.purse.dug().append(q.i)
		q.n.queue_free()
		cracks.erase(q)
		gain(k)
		main.toast(Goods.about(k).name + "! " + Goods.about(k).say)
		_work("peep", func(): P.fig.give_prop(null), 2.55)
		show_(k, 1.1)

# ---- the bench and the pot
## The same work at another bench: the one inside the workshop.
func craft_at(p: Vector2, a: float) -> void:
	bench = [p, a]
	make_(CRAFT, "workbench", ["hammer", "hammer"])
	bench = []
var bench: Array = []
func make_(of: Dictionary, where: String, clips_: Array) -> void:
	var P = main.P
	var d := dish(of)
	var k: String = d[0]
	var need: Dictionary = d[1]
	for q in need:
		if have(q) < need[q]:
			main.toast("%s %d개가 있어야 해요" % ["물고기" if q == "fish" else Goods.about(q).name, need[q]])
			return
	if not main.purse.fits(k, 1, need): # what goes in makes room for what comes out
		main.toast("가방이 꽉 찼어요")
		return
	var s: Dictionary = main.homes.pot() if where == "kitchen" and main.homes.pot() else spots[where]
	if where == "kitchen" and Homes.WORK.any(func(x): return not Place.stand(s.p + Vector2(x, .84).rotated(-s.a), .15)):
		main.toast("부엌 앞을 조금 비워 주세요")
		return
	for q in need: # the museum would have liked to see it: asked once, and the same button again is the answer
		if dear(q) and main.sky.clock - sure.get(q, -99.) > 8.:
			sure[q] = main.sky.clock
			main.toast("%s 이 한 마리뿐이고 박물관에도 아직 없어요. 그래도 끓이려면 한 번 더 눌러요" % Talk.topic(Goods.about(q).name))
			return
	var at := func(x: float) -> Vector2: return s.p + Vector2(x, .86 if where == "workbench" else .84).rotated(-s.a)
	main.glide(bench[0] if bench else at.call(-.36 if where == "kitchen" else 0.))
	P.want = bench[1] if bench else s.a + PI
	_work(clips_[0], Callable())
	if where == "kitchen":
		stove.board(k, Stove.beside(need))
	job.after = func():
		if where == "kitchen": # from the board to the pot
			stove.pot(k)
			main.glide(at.call(.36))
			P.want = s.a + PI
		_work(clips_[1], Callable())
		job.after = func():
			for q in need:
				if have(q) < need[q]:
					return
			if not main.purse.fits(k, 1, need):
				return
			for q in need:
				main.purse.use(q, need[q])
			if where == "kitchen":
				main.knack.cooked(k)
			gain(k)
			if where == "kitchen":
				main.stamps.did("S27")
				main.stamps.did("S28")
			main.toast(Goods.about(k).name + "! " + Goods.about(k).say)
			_work("peep", func(): P.fig.give_prop(null), 2.75)
			show_(k, 1.05)

# ---- games
const THROWS := ["모", "도", "개", "걸", "윷"]
func _yut(dt: float) -> void:
	if yut_t < 0.:
		return
	var was := yut_t
	yut_t += dt
	var f: Figure = main.P.fig
	var m: Dictionary = spots.mat
	var lp := f.palm("L")
	var rp := f.palm("R")
	for i in 4:
		var n: Node3D = yut[i]
		if yut_t < .92:
			n.global_position = (lp if i < 2 else rp) + Vector3(0, .02 + .014 * (i % 2), .02 * (i % 2))
			n.rotation = Vector3(yut_t * 14. * float(yut_t < .7) + i, f.root.rotation.y + PI / 2, i)
		else:
			if was < .92:
				n.set_meta("from", n.position)
				n.set_meta("flat", randf() < .55)
				var o := Vector2.from_angle(i * 1.57 + randf()) * randf_range(.12, .38)
				n.set_meta("to", m.n.position + Vector3(o.x, .036, o.y))
				n.set_meta("turn", randf() * TAU)
			var u := clampf((yut_t - .92 - i * .02) / .72, 0., 1.)
			var a: Vector3 = n.get_meta("from")
			var b: Vector3 = n.get_meta("to")
			n.position = a.lerp(b, u) + Vector3(0, 1.5 * 4. * u * (1. - u) * .62, 0)
			var last := PI if n.get_meta("flat") else 0.
			n.rotation = Vector3((1. - u) * (15. + i * 3.), n.get_meta("turn"), last + (1. - u) * (9. - i * 4.))
	if was < 1.75 and yut_t >= 1.75:
		var flat := yut.filter(func(n): return n.get_meta("flat")).size()
		main.toast(THROWS[flat] + ("!" if flat % 4 else "! 한 번 더!"))
		var big := flat % 4 == 0
		if not job.is_empty(): # you may have walked off while they were in the air
			job.after = func(): if big: main.feel("hooray")
		for q in main.crowd:
			if q.p.distance_to(m.p) < 6.:
				main.care[q.who] = 3.
	if yut_t > 2.6:
		yut_t = -1.

func hit_note(i: int) -> void:
	if tune == "":
		return
	var f: Figure = main.P.fig
	f.hits[int(i > 3) if tune == "piano" else (i if tune == "janggu" else notes) % 2] = 1. # low notes for the left hand
	notes = notes + 1 if main.sky.clock - last_note < 1.6 else 1
	last_note = main.sky.clock
	var n := Feel.ball(.03, ["#d9645a", "#e2914a", "#f2c14e", "#9cc46a", "#5fae9a", "#6f9fd0", "#9a86c8", "#e29ab8"][i])
	add_child(n)
	n.global_position = f.palm("L" if tune == "piano" and i < 4 else "R") + Vector3(0, .12, 0)
	bits.append({n = n, v = Vector3(randf_range(-.25, .25), .85 + i * .07, randf_range(-.25, .25)), t = 1.3, g = -.1, spin = 0.})
	if notes % 12 == 0: # they clap along
		main.caught = {}
		main.spread("clap", main.P.p)

func _throw(by: Figure, to: Vector2, who: String) -> void:
	var n := Goods.make("snowball")
	add_child(n)
	n.global_position = by.palm("R") + Vector3(0, .05, 0)
	var at := Vector2(n.global_position.x, n.global_position.z)
	var way := (to - at).normalized()
	balls.append({n = n, v = Vector3(way.x * 8.5, 2.4, way.y * 8.5), by = who, t = 0.})
func _flying(dt: float) -> void:
	for b in balls.duplicate():
		_fly(b, dt)
func _fly(ball: Dictionary, dt: float) -> void:
	var n: Node3D = ball.n
	ball.t += dt
	ball.v.y -= 9.5 * dt
	n.position += ball.v * dt
	var at := Vector2(n.position.x, n.position.z)
	var hit := ""
	if ball.by == "me":
		for q in [{who = "gabung", p = main.G.p, fig = main.G.fig}] + main.crowd:
			if at.distance_to(q.p) < .5 and n.position.y < q.fig.root.position.y + 1.5:
				hit = q.who
	elif at.distance_to(main.P.p) < .5:
		hit = "me"
	if hit == "" and n.position.y > Place.walk_y(at.x, at.y) + .03 and ball.t < 4.:
		return
	burst(n.position, 12, "#f7fbff")
	n.queue_free()
	var by: String = ball.by
	balls.erase(ball)
	if hit == "me":
		main.P.fig.show_feel("gasp" if randf() < .5 else "laugh")
	elif hit:
		main.catches.append({who = hit, k = "gasp", t = .05, on = false, sad = false})
		main.care[hit] = 5.
		if randf() < .6: # and one comes back
			get_tree().create_timer(2.).timeout.connect(func():
				var f: Figure = main.body_of(hit)
				if f == null or main.talking or f.clip != "":
					return
				f.feel_on = false
				f.clip = "snow_throw"
				get_tree().create_timer(.43).timeout.connect(func(): _throw(f, main.P.p, hit)))
	elif by == "me" and randf() < .3:
		main.toast("아깝다!")

# ---- flecks
func burst(at: Vector3, n: int, c_: String, up := 1.6, r := .022) -> void:
	for i in n:
		var b := Feel.ball(r * randf_range(.6, 1.3), c_)
		add_child(b)
		b.global_position = at
		var a := randf() * TAU
		bits.append({n = b, v = Vector3(cos(a) * randf_range(.3, 1.1), randf_range(.6, 1.) * up, sin(a) * randf_range(.3, 1.1)), t = .75, g = 5.5, spin = 0.})
func clods(p: Vector2, n: int) -> void:
	burst(Vector3(p.x, Place.walk_y(p.x, p.y) + .05, p.y), n, "#7a5a40", 1.7, .026)
func _bits(dt: float) -> void:
	for b in bits.duplicate():
		b.t -= dt
		b.v.y -= b.g * dt
		b.n.position += b.v * dt
		b.n.scale = Vector3.ONE * clampf(b.t * 3., .01, 1.)
		if b.t <= 0.:
			b.n.queue_free()
			bits.erase(b)

# ---- the water
const SWIM := .55 # as deep as this and your feet leave the bottom
static func swims(q: Vector2, r := .3) -> bool:
	if Place.water(q.x, q.y) - Place.ground(q.x, q.y) < SWIM or Place.ground(q.x, q.y) < -3.4 or absf(q.x) > Place.d.hx - 8. or absf(q.y) > Place.d.hz - 8.:
		return false
	return not Haul.clash(q, r, r, 0.)
func edge() -> Variant: # deep water before you to jump into, or null
	var P = main.P
	var a = Place.shore(P.p, P.a)
	if a == null:
		return null
	for i in 7:
		var q: Vector2 = P.p + Vector2(sin(a), cos(a)) * (1.5 + i * .35)
		if swims(q) and swims(q + Vector2(sin(a), cos(a)) * .5) and ashore(q, -Vector2(sin(a), cos(a))) != null: # only where you can climb out again
			return q
	return null
## Ground to climb onto from the water at p, going that way, or null.
func ashore(p: Vector2, d: Vector2) -> Variant:
	var w := Place.water(p.x, p.y)
	for r in [.5, .8, 1.1, 1.5, 1.9]:
		var q: Vector2 = p + d * r
		var top := Place.walk_y(q.x, q.y)
		if top - w < 1.0 and top > w - .3 and Place.stand(q, .3):
			return q
	for a in [0., .35, -.35, .7, -.7, 1.1, -1.1]: # a little to one side, where a post or a stone is in the way
		var q = atop(p, d.rotated(a))
		if q != null:
			return q
	return null
## A bank has nowhere to stand on the way: up the grass of it in one go, to where it is level again. Not up a cliff, and not through a rock.
func atop(p: Vector2, d: Vector2) -> Variant:
	var w := Place.water(p.x, p.y)
	var was := w - SWIM
	for i in range(1, 19):
		var q: Vector2 = p + d * i * .25
		var y_ := Place.walk_y(q.x, q.y)
		if not Place.span(q.x, q.y).is_empty() or y_ - was > 1.35 or y_ - w > 2.9:
			return null
		was = maxf(y_, w - SWIM)
		if y_ > w - .3 and Place.solid(q, .25):
			return null
		if y_ > w + .5 and Place.stand(q, .3):
			return q
	return null
var came := Vector2.ZERO # where you jumped in
func go_back() -> void: # no swimmer is ever lost
	main.go(came)
	main.toast("뛰어든 자리로 돌아왔어요")
func jump_in() -> void:
	var P = main.P
	var to = edge()
	if to == null or wet or not dip.is_empty():
		return
	main.stop()
	empty()
	P.goal = null
	main.face(P, to)
	P.act = "work"
	P.fig.clip = "hold_nose"
	came = P.p
	dip = {t = 0., from = P.p, to = to, y0 = P.fig.root.position.y, y1 = Place.water(to.x, to.y) - .88, out = false}
func _dipping(dt: float) -> void:
	if dip.is_empty():
		return
	var P = main.P
	var was: float = dip.t
	dip.t += dt
	var u := clampf((dip.t - (.0 if dip.out else .32)) / .5, 0., 1.)
	if dip.out: # the three steps of it: a push of the water, the front foot down, the back foot out
		if not dip.has("pit"):
			dip.pit = P.fig.pit
		P.fig.pit = dip.pit * (1. - smoothstep(0., .5, u)) # upright by the time there is weight on a foot
		for b in LANDFALL:
			if was < b[0] and dip.t >= b[0]:
				_footing(b[1])
	var climbing: bool = dip.has("top") and was >= .5
	if not climbing:
		P.p = (dip.from as Vector2).lerp(dip.to, u)
	if climbing:
		pass
	elif dip.out and dip.wade: # the feet are on the bottom by the time the front one is put down, and it is the sand that lifts you
		y = lerpf(dip.y0, Place.walk_y(P.p.x, P.p.y), smoothstep(0., .5, u))
	else:
		y = lerpf(dip.y0, dip.y1, u) + (1.9 if not dip.out else 1.5) * u * (1. - u)
	if not dip.out:
		if u >= 1. and not wet:
			wet = true
			P.act = "swim"
			P.fig.clip = ""
			burst(Vector3(P.p.x, dip.y1 + .9, P.p.y), 26, "#dff3f6", 2.8, .034)
			y = dip.y1 - .55 # under for a moment, and only the head comes out
			P.fig.pit = .2
			dip = {}
			sea_wait = 0.
	elif climbing: # out of the water, and on up the bank without stopping
		wet = false
		P.act = "idle"
		P.fig.clip = ""
		var way: Vector2 = dip.top - P.p
		P.v = 2.6
		P.want = atan2(way.x, way.y)
		P.p += way.normalized() * minf(way.length(), P.v * dt)
		y = lerpf(y, Place.walk_y(P.p.x, P.p.y), 1. - exp(-dt * 14.))
		if way.length() < .05:
			y = Place.walk_y(P.p.x, P.p.y)
			if not dip.get("on", false):
				P.v = 0.
				P.fig.clip = "shake"
				job = {clip = "shake", t = 0., then = Callable(), at = -1., len = 1.1, done = false, after = Callable()}
			dip = {}
	elif u >= 1. and not dip.has("top"):
		wet = false
		P.act = "idle"
		P.fig.phase = 0. # the back foot is the one that swings next
		if not dip.get("on", false): # still standing there: the water is shaken off. Walking on, the step just runs out by itself
			P.fig.clip = "shake"
			job = {clip = "shake", t = 0., then = Callable(), at = -1., len = 1.1, done = false, after = Callable()}
		dip = {}
		for q in sea:
			q.n.queue_free()
		sea = []
	if was < .32 and dip and dip.t >= .32 and not dip.out:
		P.fig.phase = 0.
## Whether one can walk up out of the water here; where the bank stands like a wall one still gets up onto it in one go.
static func _slopes(p: Vector2, q: Vector2) -> bool:
	var was := Place.walk_y(p.x, p.y)
	for i in 12:
		var r := p.lerp(q, (i + 1) / 12.)
		var h := Place.walk_y(r.x, r.y)
		if absf(h - was) > p.distance_to(q) / 12. * 1.1 + .02:
			return false
		was = h
	return true
## Walking off in the middle of a shake ends the whole of it, not only what is seen of it.
func shaken() -> void:
	if job.get("clip", "") == "shake":
		job = {}
const LANDFALL := [[.06, "push"], [.27, "front"], [.42, "back"]]
func _footing(k: String) -> void:
	var f: Figure = main.P.fig
	var a: float = f.root.rotation.y
	var ahead := Vector2(sin(a), cos(a))
	var side := Vector2(cos(a), -sin(a))
	var w := Place.water(dip.from.x, dip.from.y)
	if k == "push":
		for s in [-1., 1.]:
			var q: Vector2 = main.P.p + side * .24 * s + ahead * .1
			burst(Vector3(q.x, w + .02, q.y), 2, "#dff3f6", .9, .016)
	elif k == "front":
		var q: Vector2 = main.P.p + ahead * .24 + side * .09
		burst(Vector3(q.x, maxf(w, Place.walk_y(q.x, q.y)) + .03, q.y), 4, "#dff3f6", 1.1, .016)
	else:
		for s in [[.2, .09], [-.06, -.09]]: # two wet soles that dry as you look
			var q: Vector2 = main.P.p + ahead * s[0] + side * s[1]
			if Place.walk_y(q.x, q.y) > Place.water(q.x, q.y) + .02:
				_sole(q, a)
func _sole(q: Vector2, a: float) -> void:
	var n := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = .5
	s.height = 1.
	s.radial_segments = 14
	s.rings = 5
	n.mesh = s
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(.2, .2, .2, .26)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.roughness = .25
	n.material_override = mt
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(.085, .012, .17)), Vector3(q.x, Place.walk_y(q.x, q.y) + .005, q.y))
	soles.append({n = n, t = .9})
var soles: Array[Dictionary] = []
func _drying(dt: float) -> void:
	for q in soles.duplicate():
		q.t -= dt
		q.n.material_override.albedo_color.a = .26 * clampf(q.t / .6, 0., 1.)
		if q.t <= 0.:
			q.n.queue_free()
			soles.erase(q)
static func _uphill(p: Vector2) -> Vector2:
	var g := Vector2.ZERO
	for v in Place.SIDE:
		g += v * Place.ground(p.x + v.x * 3., p.y + v.y * 3.)
	return g.normalized()
var round_ := [] # [where, which way]: swimming round a stone to where one gets up
func paddle(d: Vector2, run: bool, dt: float) -> void:
	var P = main.P
	if not dip.is_empty():
		dip.on = d != Vector2.ZERO
		return
	P.v = lerpf(P.v, (2.3 if run else 1.5) * (.7 if deep else 1.) if d != Vector2.ZERO else 0., 1. - exp(-dt * 5.))
	if d == Vector2.ZERO:
		return
	P.want = atan2(d.x, d.y)
	var push := .55 + .75 * float(fposmod(P.fig.stroke, 1.) < .42) # faster while the arms pull
	var to: Vector2 = P.p + d * P.v * push * dt
	var q = null
	if round_:
		var left: Vector2 = round_[0] - P.p
		if deep or d.dot(round_[1]) < .7 or left.length() > 2.3: # another way, then
			round_ = []
		elif left.length() > .03:
			P.p += left.limit_length(P.v * push * dt)
			return
		else:
			q = ashore(P.p, round_[1])
			round_ = []
	if q == null and not swims(to) and not deep and d.dot(_uphill(P.p)) > .6: # straight at the land: out, and not along it
		q = ashore(P.p, d)
	if q == null:
		for a in [0., .6, -.6, 1.15, -1.15]:
			var n: Vector2 = P.p + (to - P.p).rotated(a) * cos(a)
			if swims(n):
				P.p = n
				return
		if deep:
			return
		q = ashore(P.p, d)
		if q == null: # a stone on the bank right before you: round it, to where one gets up
			for o in [.5, -.5, 1., -1., 1.5, -1.5, 2., -2.]:
				for b in [0., .35, .7]:
					var to_: Vector2 = P.p + d.orthogonal() * o - d * b
					if swims(to_) and swims(P.p.lerp(to_, .6)) and ashore(to_, d) != null:
						round_ = [to_, d]
						return
	if q != null: # out you climb
		var top = null
		if P.p.distance_to(q) > 2. or Place.walk_y(q.x, q.y) - Place.water(P.p.x, P.p.y) >= 1.:
			top = q
			var up: Vector2 = (q - P.p).normalized()
			for i in range(1, 12): # the first step is onto the grass just above the water
				q = P.p + up * i * .25
				if Place.ground(q.x, q.y) > Place.water(q.x, q.y) + .05:
					break
		dip = {t = 0., from = P.p, to = q, y0 = y, y1 = Place.walk_y(q.x, q.y), out = true, wade = top != null or _slopes(P.p, q)}
		if top != null:
			dip.top = top
		P.act = "work"
		P.fig.clip = "shore_step"
func _swimming(dt: float) -> void:
	if not wet or not dip.is_empty():
		return
	var P = main.P
	var f: Figure = P.fig
	var top := Place.water(P.p.x, P.p.y) - .88
	var floor_ := minf(Place.ground(P.p.x, P.p.y) - .42, top - .5)
	if deep:
		under += dt
		f.pit_to = 2.5 if y > floor_ + .35 else 1.5
		y = lerpf(y, floor_, 1. - exp(-dt * 2.6))
		if under > .5 and int(under * 3.) != int((under - dt) * 3.):
			var b := Feel.ball(randf_range(.02, .04), "#ffffff", true)
			add_child(b)
			b.global_position = f.root.global_position + Vector3(0, .95, 0)
			bits.append({n = b, v = Vector3(0, .9, 0), t = 1.2, g = -.4, spin = 0.})
		for q in sea.duplicate():
			if P.p.distance_to(q.p) < .75 and y < floor_ + .45:
				if main.purse.fits(q.k):
					gain(q.k)
					show_(q.k, 1.1)
					q.n.queue_free()
					sea.erase(q)
					main.toast(Goods.about(q.k).name + "! " + Goods.about(q.k).say)
				else:
					main.toast("가방이 꽉 찼어요")
				deep = false
				break
		if under > 7.: # no harm ever comes of it
			deep = false
		if not deep:
			under = -.01
	else:
		var was := y
		f.pit_to = .3 + .55 * clampf(P.v / 1.2, 0., 1.)
		y = lerpf(y, top, 1. - exp(-dt * 3.4))
		if was < top - .3 and y >= top - .3:
			burst(Vector3(P.p.x, top + .9, P.p.y), 12, "#dff3f6", 1.8, .028)
			f.clip = "shake"
		if f.prop and f.clip == "" and y > top - .08:
			f.give_prop(null)
	# what lies on the bottom sends up a bubble now and then
	sea_wait -= dt
	if sea_wait <= 0.:
		sea_wait = 1.
		if sea.size() < 4 and absf(Place.water(P.p.x, P.p.y)) < .3:
			var q: Vector2 = P.p + Vector2.from_angle(randf() * TAU) * randf_range(2.5, 9.)
			if swims(q, .4) and Place.ground(q.x, q.y) < -1.1 and sea.all(func(e): return q.distance_to(e.p) > 2.):
				var r := randi() % 100
				var k := "conch" if r < SEA.conch else "urchin" if r < SEA.conch + SEA.urchin else "abalone"
				var n := Goods.make(k)
				n.position = Vector3(q.x, Place.ground(q.x, q.y) + .02, q.y)
				n.rotation.y = randf() * TAU
				n.scale = Vector3.ONE * 1.7
				add_child(n)
				sea.append({k = k, p = q, n = n})
		for q in sea.duplicate():
			if P.p.distance_to(q.p) > 16.:
				q.n.queue_free()
				sea.erase(q)
			elif randf() < .7:
				var b := Feel.ball(.035, "#ffffff", true)
				add_child(b)
				b.global_position = Vector3(q.p.x, -.02, q.p.y)
				bits.append({n = b, v = Vector3(0, .03, 0), t = 1.1, g = 0., spin = 0.})

# ---- every moment
func step(dt: float) -> void:
	var P = main.P
	bugs.step(dt)
	_notice(dt)
	_bits(dt)
	_yut(dt)
	_flying(dt)
	_dipping(dt)
	_swimming(dt)
	_drying(dt)
	stove.step(dt)
	field.step(dt)
	if not job.is_empty():
		var q := job
		q.t += dt
		if q.clip == "chop":
			stove.slice(int((q.t - .13) / .2))
		elif q.clip == "stir":
			stove.cook(q.t / q.len, dt)
		if q.has("pour") and q.t > .62 and q.t < 1.75 and int(q.t * 30.) != int((q.t - dt) * 30.):
			var b := Feel.ball(.014, "#a9dbe6", true)
			add_child(b)
			b.global_position = P.fig.tool.global_transform * Vector3(randf_range(-.03, .03), -.09, .31) if P.fig.tool else P.fig.palm()
			var to := Vector2(q.pour.x - b.global_position.x, q.pour.y - b.global_position.z)
			bits.append({n = b, v = Vector3(to.x * 2.2, .1, to.y * 2.2), t = .42, g = 6., spin = 0.})
		if not q.done and q.at >= 0. and q.t >= q.at:
			q.done = true
			if q.has("clods"):
				clods(q.clods, 6)
			if q.then.is_valid():
				q.then.call()
		if job == q and q.done and q.has("onward") and not q.has("asked") and q.t >= q.at + .32: # the same again in the next square, if the key is still down
			q.asked = true
			if q.onward.call():
				return
		if q.has("crumbs") and q.t > .5 and q.t < 1.25 and int(q.t * 22.) != int((q.t - dt) * 22.):
			var b := Feel.ball(.011, "#6b4a33")
			add_child(b)
			b.global_position = P.fig.palm("R")
			var to := Vector2(q.crumbs.x - b.global_position.x, q.crumbs.y - b.global_position.z)
			bits.append({n = b, v = Vector3(to.x * 2. + randf_range(-.15, .15), .1, to.y * 2. + randf_range(-.15, .15)), t = .45, g = 6., spin = 0.})
		if job == q and q.t >= q.len:
			job = {}
			if P.act == "work":
				P.act = "idle"
			if P.fig.prop:
				P.fig.give_prop(null)
			if q.after.is_valid():
				q.after.call()
	# Ctrl: on your toes. Keep still by a bush, a trunk or a wall and only your eyes show.
	sneaking = not wet and main.sneak_key() and P.act == "idle" and job.is_empty() and not main.talking
	P.fig.sneak = sneaking
	still = still + dt if sneaking and P.v < .1 else 0.
	var hid: bool = P.fig.clip == "hide"
	if still > .9 and not hid and P.fig.clip == "" and P.fig.tool_k == "" and cover():
		P.fig.clip = "hide"
	elif hid and still <= 0.:
		P.fig.clip = ""
func cover() -> bool:
	var p: Vector2 = main.P.p
	if not Place.lean_at(p, 1.).is_empty():
		return true
	return bugs.places.bushes.any(func(q): return absf(q[0] - p.x) < 1.5 and absf(q[1] - p.y) < 1.5)
