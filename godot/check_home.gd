extends SceneTree
## godot --headless --path godot --script check_home.gd : every friend's home: in, buy, take out, sit, lie, move, put away, build all of it, upstairs and down, and keep it through a save
var bad := 0
var m
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
		if bad < 40:
			print("BAD ", what)
func _init() -> void:
	_go.call_deferred()
func pass_(s: float) -> void:
	for i in int(s / .05):
		m.tick(.05, false)
func into(k: String) -> void:
	var d: Dictionary = m.shop.doors.filter(func(q): return q.id == k)[0]
	m.go(d.out)
	pass_(.2)
	m.P.a = d.a + PI
	m.doing("enter")
	pass_(1.4)
func walk(to: Vector2) -> bool: # steps toward it, sliding round things
	for i in 260:
		var d: Vector2 = to - m.P.p
		if d.length() < .25:
			return true
		m.P.p = Place.slide(m.P.p, m.P.p + d.normalized() * .06, 0.)
	return false

func kitchen() -> Dictionary:
	return m.homes.pot()
func before(x := 0., far := .9) -> Vector2:
	return kitchen().p + Vector2(x, far).rotated(-kitchen().a)
## Two carrots of one's own, one soup, in one's own room; walked off half way, nothing.
func cooks(who: String) -> void:
	ok("%s has room before the kitchen" % who, kitchen() and Homes.WORK.all(func(x): return Place.stand(before(x, .84), .2)) and walk(before()))
	m.P.a = kitchen().a + PI
	m.purse.mine().bag = [{k = "carrot", n = 2, cm = 0.}]
	for i in Play.COOK.size():
		if m.nearest() and m.nearest()[1].begins_with("당근 수프"):
			break
		m.doing("wave")
	ok("offers the pot: %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "cook" and m.nearest()[1].begins_with("당근 수프"))
	m.doing("act")
	pass_(1.)
	ok("the board of this kitchen", m.P.act == "work" and m.play.stove.at == kitchen().n and m.play.stove.stump != null)
	m.stop()
	pass_(.4)
	ok("walked off: both are still there", m.play.have("carrot") == 2 and m.play.have("soup") == 0)
	m.go(before())
	m.P.a = kitchen().a + PI
	m.doing("cook")
	pass_(9.)
	ok("one soup, once", m.play.have("carrot") == 0 and m.play.have("soup") == 1 and m.P.act == "idle")
## Homes from before there were kitchens, of every size, as full as they can be: nothing that stands there is moved.
func old_homes() -> void:
	m.become("yuchan")
	var i: int = m.FRIENDS.find("yuchan")
	for size in 3:
		for how in ["bare", "taken", "full"]:
			var h: Dictionary = Homes.new_home()
			h.size = size
			h.up = size == 2
			h.put = [["cot", 0, -Homes.HALF[size][0] + .8, -Homes.HALF[size][1] + 1.15, 0.]]
			if how == "taken":
				h.put.append(["drawers", 0, Homes.HALF[size][0] - .5, 1.5, -PI / 2.])
			m.purse.mine().home = h
			if how == "full": # as the game itself would fill it
				into("home%d" % i)
				m.homes._out(kitchen())
				m.homes.deco = true
				for n in 40:
					h.box = {table = 1}
					if not m.homes.take_out("table"):
						break
				m.homes.note()
				h.box = {}
				m.go(m.shop.mats[m.shop.id])
				m.doing("leave")
				pass_(1.4)
			var was: Array = h.put.filter(func(q): return q[0] != "kitchen").duplicate(true)
			into("home%d" % i)
			var k := kitchen()
			ok("size %d %s: a kitchen, or one in the store room" % [size, how], (not k.is_empty()) != (int(h.box.get("kitchen", 0)) == 1))
			ok("size %d %s: nothing else has moved" % [size, how], was.all(func(q): return h.put.any(func(o): return o[0] == q[0] and absf(o[2] - q[2]) < .002 and absf(o[3] - q[3]) < .002)) and h.put.size() == was.size() + int(not k.is_empty()))
			ok("size %d %s: room for it" % [size, how], not k.is_empty() or how == "full")
			if k:
				ok("size %d %s: it stands well" % [size, how], m.haul.fits(k, k.p, k.a) and m.homes.reached(before()))
			m.go(m.shop.mats[m.shop.id])
			m.doing("leave")
			pass_(1.4)
			into("home%d" % i) # and not a second one
			ok("size %d %s: one, and only one" % [size, how], h.put.filter(func(q): return q[0] == "kitchen").size() + int(h.box.get("kitchen", 0)) == 1)
			m.go(m.shop.mats[m.shop.id])
			m.doing("leave")
			pass_(1.4)
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.begin()
	var H = m.homes
	for i in m.FRIENDS.size():
		var who: String = m.FRIENDS[i]
		m.become(who)
		var id := "home%d" % i
		into(id)
		ok("%s goes in" % who, m.shop.id == id and H.here == id and H.mine())
		ok("a bed and a kitchen to begin with", m.haul.all.filter(func(it): return it.has("room")).map(func(it): return it.k) == ["cot", "kitchen"])
		var bed: Dictionary = m.haul.all.filter(func(it): return it.has("room"))[0]
		ok("the bed stands well", m.haul.fits(bed, bed.p, bed.a))
		ok("a way to the bed", walk(bed.p + Vector2(1.0, .3)))
		m.face(m.P, bed.p)
		m.P.a = m.P.want
		ok("offers the bed %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "bed")
		m.doing("act")
		pass_(3.4)
		ok("lies in it, under the quilt", m.P.act == "sit" and m.P.fig.pose == "snug" and m.nap.step == "asleep" and m.nap.top < -.1 and m.P.p.distance_to(bed.p) < .5)
		if i == 0: # woken, it takes a yawn and a stretch
			m.doing("act")
			pass_(3.)
			ok("sits up in bed %s" % m.P.fig.pose, m.P.fig.pose == "bedup" and m.P.act == "sit")
			pass_(5.)
			ok("awake", m.nap.step == "up" and m.P.fig.clip == "")
		m.stop()
		pass_(.8)
		ok("and up again on the floor", Place.stand(m.P.p, .2))
		cooks(who)
		m.go(m.shop.mats[id])
		pass_(.2)
		ok("offers the way out", m.nearest() and m.nearest()[0] == "leave")
		m.doing("act")
		pass_(1.4)
		ok("outside again", m.shop.id == "" and H.here == "" and not m.haul.all.any(func(it): return it.has("room")))
	# one of them buys everything
	m.become("hohyeon")
	var purse: Dictionary = m.purse.mine()
	purse.beom = 100
	ok("too dear", not H.buy("piano") and not H.build("size") and purse.beom == 100)
	purse.beom = 500000
	var sum := 0
	for k in Homes.list():
		ok("buys " + k, H.buy(k))
		sum += Homes.price(k)
	ok("paid for", purse.beom == 500000 - sum)
	ok("몽글's cushion is given, never sold", m.story.seat() and not "cloudseat" in Homes.list() and H.of("hohyeon").box.cloudseat == 1)
	for step_ in 3:
		var id := "home%d" % m.FRIENDS.find("hohyeon")
		into(id)
		ok("size %d" % step_, H.shell(id) == Homes.SIZES[step_])
		for q in m.haul.all:
			if q.has("room"):
				ok("%s still stands well in size %d" % [q.k, step_], m.haul.fits(q, q.p, q.a, .03))
		if step_ == 2:
			m.homes.toggle()
			for k in H.of("hohyeon").box.keys():
				m.go(m.shop.mats[id])
				ok("takes out " + k, H.take_out(k))
			ok("the store room is empty", H.of("hohyeon").box.is_empty())
			for it in m.haul.all.filter(func(q): return q.has("room")):
				ok("a way round %s %s %s" % [it.k, it.p - Shop.base(id), it.a], m.haul.fits(it, it.p, it.a, .02))
				if not Haul.KINDS[it.k].heavy: # carried a step and set down
					var side := Vector2(0, Haul.KINDS[it.k].d + .35)
					if Place.stand(it.p + side, .25):
						m.go(it.p + side)
						m.P.a = PI
						m.P.want = PI
						m.haul.lift(it)
						pass_(1.3)
						ok("carries " + it.k, m.haul.carrying())
						m.haul.hold.back = [it.p, it.a]
						m.doing("put")
						pass_(1.)
						if m.haul.busy():
							m.haul.cancel()
			m.doing("deco")
			ok("done arranging", not H.deco)
			for it in m.haul.all.filter(func(q): return q.has("room") and Haul.KINDS[q.k].has("seat")):
				for a in 8:
					var at: Vector2 = it.p + Vector2.from_angle(a * PI / 4) * (maxf(Haul.KINDS[it.k].w, Haul.KINDS[it.k].d) + .4)
					if Place.stand(at, .25):
						m.go(at)
						var s: Array = m.haul.seat(at)
						if s and s[3] == it:
							m.doing("rest")
							pass_(1.2)
							ok("sits on " + it.k, m.P.act == "sit")
							m.stop()
							pass_(.6)
							ok("gets up from " + it.k, Place.stand(m.P.p, .15))
						break
			var n: int = m.haul.all.filter(func(q): return q.has("room")).size()
			m.go(m.shop.mats[id])
			m.homes.toggle()
			H.put_away(m.haul.all.filter(func(q): return q.get("k") == "piano" and q.has("room"))[0])
			ok("one back in the store room", H.of("hohyeon").box.get("piano", 0) == 1 and m.haul.all.filter(func(q): return q.has("room")).size() == n - 1)
			ok("builds upstairs while inside", H.build("up"))
			pass_(.3)
			var foot: Vector2 = Shop.base(id) + H.stair_at(2) + Vector2(0, 1.35)
			for it in m.haul.all.filter(func(q): return q.has("room") and q.p.distance_to(foot) < 1.6):
				H.put_away(it)
			m.go(foot)
			H.deco = false
			pass_(.2)
			ok("offers the stair %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "climb")
			m.doing("act")
			pass_(1.4)
			ok("upstairs", m.shop.id == id.replace("home", "up") and m.area == "호현네 집 2층")
			m.homes.of("hohyeon").box["chair"] = 1
			ok("a chair upstairs", H.take_out("chair"))
			m.go(m.shop.mats[m.shop.id])
			pass_(.2)
			ok("offers the way down %s" % [m.nearest()], m.nearest() and m.nearest()[0] == "leave")
			m.doing("act")
			pass_(1.4)
			ok("downstairs", m.shop.id == id)
		m.go(m.shop.mats[id])
		pass_(.2)
		m.doing("leave")
		pass_(1.4)
		ok("left size %d" % step_, m.shop.id == "")
		if step_ < 2:
			ok("builds size %d" % (step_ + 1), H.build("size"))
	ok("nothing more to build", not H.build("size") and not H.build("up"))
	# paper, floor and quilt
	purse.beom = 100
	ok("paper too dear", not H.unlock("wall", "night") and not H.dress("wall", "night") and H.of("hohyeon").look.wall == "")
	purse.beom = 100000
	sum = 0
	into("home%d" % m.FRIENDS.find("hohyeon"))
	for what in Homes.LOOKS:
		for k in Homes.LOOKS[what]:
			ok("locked until bought: %s %s" % [what, k], not H.dress(what, k) and H.unlock(what, k) and not H.unlock(what, k))
			ok("puts up %s %s" % [what, k], H.dress(what, k) and H.of("hohyeon").look[what] == k)
			sum += Homes.LOOKS[what][k].price
		ok("the first again for nothing", H.dress(what, "") and H.dress(what, Homes.LOOKS[what].keys()[1]))
	ok("each paid for once", purse.beom == 100000 - sum)
	ok("on the wall and the floor", H.walls.size() > 0 and H.walls[0][0].material_override != H.walls[0][1] and H.laid.visible)
	m.doing("deco")
	ok("your own book at home, nothing for sale", m.book.visible and m.book.mode == "store" and not "furniture" in m.book.pages and not m.book._buying())
	m.book.close()
	# leaving the game: home to bed, then the end
	m.go(Vector2(0, 8))
	pass_(.3)
	var over := [0]
	m.nap.night(func(): over[0] += 10)
	pass_(2.)
	m.stop()
	pass_(5.)
	ok("walking off calls it off", over[0] == 0 and not m.nap.after.is_valid())
	m.go(Vector2(0, 8))
	pass_(.3)
	m.nap.night(func(): over[0] += 1)
	pass_(1.)
	ok("home from the square", m.shop.id == "home%d" % m.FRIENDS.find("hohyeon") and m.P.act == "sit")
	pass_(1.8)
	ok("asleep before the end", m.nap.step == "asleep" and over[0] == 0)
	pass_(4.5)
	ok("then the end, once", over[0] == 1)
	ok("and in the morning", m.nap.morning())
	pass_(.5)
	ok("asleep at first", m.P.fig.pose == "snug" and m.P.fig.clip == "sleep")
	pass_(10.5)
	ok("up after a stretch", m.nap.step == "up")
	m.stop()
	pass_(.5)
	ok("out of bed", m.nap.step == "" and Place.stand(m.P.p, .15))
	# somebody else's home is for looking
	m.become("dowon")
	into("home%d" % m.FRIENDS.find("hohyeon"))
	ok("a visit", H.here != "" and not H.mine() and m.haul.all.any(func(q): return q.has("room")))
	m.doing("deco")
	ok("no moving a friend's things", not H.deco)
	# kept
	var path := "user://check_home.json"
	m.purse.save(path)
	var p := Purse.new()
	p.open(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var was: Dictionary = m.purse.all.hohyeon.home
	ok("comes back from a save", int(p.all.hohyeon.home.size) == 2 and p.all.hohyeon.home.up and p.all.hohyeon.home.put.size() == was.put.size() and p.all.hohyeon.home.put.any(func(q): return q[1] == 1))
	ok("and its paper", p.all.hohyeon.home.look == was.look and p.all.hohyeon.home.own.wall.size() == Homes.LOOKS.wall.size())
	old_homes()
	print("homes ", m.FRIENDS.size(), " furniture ", Homes.list().size(), " problems ", bad)
	quit(int(bad > 0))
