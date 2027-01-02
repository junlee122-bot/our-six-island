extends SceneTree
## godot --headless --path godot --script check_odds.gd : small things that got into each other's way: somebody comes to stand where you are, it grew late while you talked,
## the last picture beside a new one, two snowballs at once, clothes half tried on, an invitation nobody answered, and the iguana on a hillside
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		if bad < 40:
			print("BAD ", what)
func run(s: float) -> void:
	for i in int(s * 30.):
		m.tick(1. / 30., false)
func body(w: String) -> Dictionary:
	return m.crowd.filter(func(q): return q.who == w)[0]
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.begin()
	m.story.stop()
	m.choose("day", "clear", true)
	m.shop.hours(true)
	host()
	await process_frame
	late()
	await process_frame
	pictures()
	snow()
	clothes()
	invited()
	hillside()
	print("asked %d problems %d" % [asked, bad])
	m.free()
	quit(1 if bad else 0)

## ---- 예림이 comes to light the lamps, and somebody stands in her place
func host() -> void:
	for two in [false, true]:
		m.choose("day", "clear", true)
		m.shop.hours(true)
		m.shop._move("playhouse")
		run(.5)
		var at: Vector2 = Shop.base("playhouse") + YutTable.STAND
		m.P.p = at
		if two: # and a friend beside
			var f = m.net._mate("dowon")
			f.here = true
			f.off = false
			f.p = at + Vector2(0, .8)
			f.steps = [[float(Time.get_ticks_msec()), Vector3(f.p.x, 0., f.p.y), 0., 0.]]
		m.shop.coming = {}
		body("jeong").p = Vector2(3, 8) # out on the square until now
		m.sky.choose("night", "clear", true)
		for i in 400:
			m.P.p = at
			m.tick(1. / 30., false)
			if two:
				m.net.mates.dowon.p = at + Vector2(0, .8)
			if i > 30 and m.shop.coming.is_empty() and body("jeong").v < .1:
				break
		var q := body("jeong")
		ok("she is in: %s" % m.shop.inside_at(q.p), m.shop.inside_at(q.p) == "playhouse")
		ok("and stands beside, not in you (%.2f)" % q.p.distance_to(at), q.p.distance_to(at) > .6)
		if two:
			ok("nor in your friend", q.p.distance_to(at + Vector2(0, .8)) > .6)
			m.net.mates.dowon.here = false
		var out := 0
		for k in 8: # whichever way one walks, there is a way
			out += int(Place.slide(at, at + Vector2.from_angle(k * TAU / 8.) * .05, Place.walk_y(at.x, at.y)) != at)
		ok("you can walk off: %d ways" % out, out >= 2)
		# and if somebody is put right where you are all the same
		Place.put_solid("jeong", [at.x + .05, at.y, .3, 0., 0.])
		var p := at
		for i in 30:
			p = Place.slide(p, p + Vector2(-.05, 0), Place.walk_y(p.x, p.y))
		ok("out of them, without hopping: %.2f" % p.distance_to(at), p.distance_to(at) > .6)
		p = at + Vector2(-.9, 0)
		for i in 30:
			p = Place.slide(p, p + Vector2(.05, 0), Place.walk_y(p.x, p.y))
		ok("but never into them: %.2f" % p.distance_to(at + Vector2(.05, 0)), p.distance_to(at + Vector2(.05, 0)) > .55)
		Place.put_solid("jeong", [q.p.x, q.p.y, .3, 0., 0.])
	m.net.mates.erase("dowon")
	m.shop._move("")
	m.go(Vector2(3, 8))

## ---- while you talked it grew late
func late() -> void:
	var s = m.story
	var n := 0
	var walked := 0
	for w: String in ["ttukkang", "charong", "lux", "fortune", "gwen", "himmel", "makima", "shanks", "mongeul"]:
		for hour: Array in [["day", "night"], ["dusk", "night"]]:
			m.choose(hour[0], "clear", true)
			m.shop.hours(true)
			var q := body(w)
			var was: Vector2 = q.p
			if was.y < -900.:
				continue
			s.who = w
			m.sky.choose(hour[1], "clear", true)
			var home: Array = s.tales.home(w)
			if home[0][0].distance_to(was) <= 30.:
				s.who = ""
				continue
			n += 1
			if was.x > Place.ROOMS_AT:
				m.shop._move(Shop.inside_at(was))
			else:
				m.go(Place.free_near(was + Vector2(1.6, .6)))
			s.go_home()
			ok("%s: the scene is over" % w, not s.running() and not q.get("secret", false))
			ok("%s is still there" % w, q.p.distance_to(was) < .01)
			var last: Vector2 = q.p
			var leap := 0.
			for i in 900:
				m.tick(1. / 30., false)
				if q.p.distance_to(last) > .4 and (q.fig.root.visible and Vector2(q.fig.root.position.x, q.fig.root.position.z).distance_to(m.P.p) < 12. and leap == 0.):
					var near_door: bool = m.shop.doors.any(func(d): return d.p.distance_to(last) < 2.2 or d.p.distance_to(q.p) < 2.2) or last.x > Place.ROOMS_AT
					if not near_door:
						leap = q.p.distance_to(last)
				last = q.p
			ok("%s %s: never gone from before your eyes (%.1f)" % [w, hour, leap], leap == 0.)
			walked += int(q.p.distance_to(was) > 1.)
			if m.shop.id:
				m.shop._move("")
			m.go(Vector2(3, 8))
	print("grew late %d times, %d walked off within half a minute" % [n, walked])
	ok("there were some", n >= 4 and walked >= n - 2)
	m.choose("day", "clear", true)
	m.shop.hours(true)
	run(.5)

## ---- the last picture, and a new one
func pictures() -> void:
	m.go(Vector2(3, 8))
	run(.3)
	m.purse.mine().beom = 9000
	m.frames.buy("cam")
	var img := Image.create(48, 32, false, Image.FORMAT_RGB8)
	m.snap.hold_up({id = "x"}, ImageTexture.create_from_image(img))
	m.snap.stage = "seen"
	m.snap.t = 1.
	m.snap.alone()
	ok("a new one begins, the last is put away", m.snap.on() and m.snap.seen == null)
	m.snap.stop()
	run(.2)
	ok("given up: nothing stays in the corner", m.snap.seen == null and not m.snap.on())

## ---- thrown at the same moment
func snow() -> void:
	m.go(Vector2(3, 8))
	m.play._throw(m.P.fig, m.P.p + Vector2(0, 6), "me")
	m.play._throw(body("lux").fig if body("lux").fig.root.visible else m.P.fig, m.P.p + Vector2(6, 0), "lux")
	ok("two in the air", m.play.balls.size() == 2)
	var all: Array = m.play.balls.map(func(b): return b.n)
	run(5.)
	ok("and both came down", m.play.balls.is_empty() and all.all(func(n): return not is_instance_valid(n) or n.is_queued_for_deletion()))

## ---- a turn before the mirror, and the shop is left in the middle of it
func clothes() -> void:
	m.purse.mine().beom = 90000
	for wait in [0., .15, .24, .26]:
		m.book.open("clothes")
		var was: String = m.me.top
		var other: Array = Figure.rail().keys().filter(func(k): return str(k).begins_with("t_") and k != was)
		m.book._try("top", other[0])
		m.book._try("top", other[1])
		for i in int(wait * 100.):
			m.tick(.01, false)
		m.book.close()
		run(.8)
		ok("left the shop after %.2f s: in your own clothes" % wait, m.me.top == was and m.P.fig.wears.get("top") == was)
		m.book.open("wardrobe") # at home, where it is yours and what you take is on
		m.book.rail = "top"
		m.book._try("top", other[2])
		m.book._try("top", other[3])
		for i in int(wait * 100.):
			m.tick(.01, false)
		m.book.close()
		run(.8)
		ok("left the wardrobe after %.2f s: in what you took last (%s, %s)" % [wait, m.me.top, m.P.fig.wears.get("top")], m.me.top == other[3] and m.P.fig.wears.get("top") == other[3] and m.worn().top == other[3])
		m.me.top = was
		m.as_is()

## ---- an invitation that ran out
func invited() -> void:
	var A = m.album
	A.sit = {"id": "shot-0001", "host": "dowon", "rev": 1, "in": false, "wait": 1, "snap": 0, "seats": [{who = "dowon", pose = "still", face = "plain", ready = false, wear = {}}]}
	m.book.open("camera")
	ok("run out: you can ask yourself", m.book.find_children("Out", "", true, false).is_empty() and m.book.find_children("In", "", true, false).is_empty())
	m.book.close()
	A.sit = {}

## ---- up a hill that goes up evenly
func hillside() -> void:
	m.me.who = "minjae"
	var R = m.ride
	var n := 0
	for o: Vector2 in [Vector2(-110, 19), Vector2(-112, 19)]:
		for i in range(2, 7):
			var w := Vector2.from_angle(i * TAU / 16.)
			n += 1
			ok("%s, %.0f degrees: it goes up" % [o, i * 22.5], R._open(o, o + w * .1, w))
	# up and down it at a gallop: the body is on the hill
	for speed in [8., 10.4]:
		R.y = null
		R.y = Yodongi.new()
		m.add_child(R.y)
		var worst := 0.
		for back in [false, true]:
			var a := Vector2(-110, 19)
			var b := Vector2(-110, 24)
			if back:
				var c := a
				a = b
				b = c
			var way := a.direction_to(b)
			R._put(a, atan2(way.x, way.y), speed, true)
			var p := a
			while p.distance_to(b) > speed / 30.:
				p += way * speed / 30.
				R._put(p, atan2(way.x, way.y), speed, false, 1. / 30.)
				worst = maxf(worst, absf(R.ground - Place.walk_y(p.x, p.y)))
		ok("at %.1f m/s it is %.2f off the ground" % [speed, worst], worst < .15)
		R.y.queue_free()
		R.y = null
	# a wall is one still
	var walls := 0
	seed(3)
	for i in 4000:
		var q := Vector2(randf_range(-150, 150), randf_range(-120, 80))
		var w := Vector2.from_angle(randf() * TAU)
		var e: Vector2 = q + w * R.NOSE
		if Place.stand(q, .5) and Place.walk_y(e.x, e.y) - Place.walk_y(q.x, q.y) > 1.15:
			walls += 1
			ok("a bank at %s is no road" % q, not R._nose(q, w, Place.walk_y(q.x, q.y)))
	ok("banks tried: %d" % walls, walls > 5)
