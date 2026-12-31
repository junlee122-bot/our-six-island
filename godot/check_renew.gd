extends SceneTree
## What is new, inside the game (news.gd, renew.gd): the base has nothing in it; a parcel's words and things; nonsense in them; a notice and an hour from the
## island; and that nobody is asked to begin anew in the middle of anything, and nothing begins before all is written down.
## The fetching itself, the shelf and the signatures: godot-forge/release/check_patch.mjs. The whole way with finished games: rehearse.mjs.
##   godot --headless --path godot --script check_renew.gd
class Pretend extends RefCounted: # stands for boot/patch.gd
	var asked := 0
	var n := 42
	var why := ""
	var laid := []
	func able() -> bool:
		return true
	func ask(_by, _t: float) -> Dictionary:
		asked += 1
		return {ok = why == "", why = why, id = "b" if n == 42 else "b%d" % n, envelope = "e", list = {seq = n, show = "0.4.2", news = "우체국 앞에 엽서 꽂이가 생겼어요" if n == 42 else "소식 %d" % n, packs = []}}
	func new_to_us(o: Dictionary, id: String) -> bool:
		return o.id != id
	func fetch(_by, _l) -> String:
		return ""
	func ready_(o: Dictionary) -> bool:
		laid.append(o.id)
		return true
	func arrived(_o) -> void:
		pass
	func excuse() -> void:
		pass
var bad := 0
var asked := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func secs(t: float) -> void:
	for i in int(t / .05):
		m.tick(.05)
func at(p: Vector2) -> void:
	m.go(p)
	m.P.p = p
	m.P.act = "idle"
	m.shop.going = {}
func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.G.wait = 1e6
	m.begin()
	m.story.stop()
	var N: News = m.news
	var R: Renew = m.renew
	# ---- words and things
	ok("the base has nothing of its own in it", N.things.is_empty() and N.words.is_empty() and N.tells("stamps", ["a"]) == ["a"])
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../godot-forge/parcels/42/content/now.json"))
	ok("the first parcel can be read, and is about one thing", o.things.size() == 1 and o.words.keys() == ["stamps"])
	var box: Dictionary = o.things[0].duplicate()
	var before := Place.solid(Vector2(box.at[0], box.at[1]), .02)
	N.lay(o)
	ok("a thing this game has never heard of is simply not there", N.things.is_empty() or ResourceLoader.exists("res://goods/cardrack.scn"))
	o.things[0].goods = "teapot" if ResourceLoader.exists("res://goods/teapot.scn") else "bell"
	ok("(a thing it does know)", ResourceLoader.exists("res://goods/%s.scn" % o.things[0].goods))
	N.lay(o)
	ok("one small thing by the post office", N.things.size() == 1 and N.things[0].name == "엽서 꽂이")
	ok("which stands in nobody's way", Place.solid(Vector2(box.at[0], box.at[1]), .02) == before)
	var by := 0
	for i in 24:
		var q: Vector2 = N.things[0].p + Vector2.from_angle(i / 24. * TAU) * 1.05
		if Place.stand(q, .28):
			at(q)
			by += int(m.nearest() == ["news", "엽서 구경하기"])
	ok("it can be looked at from some sides: %d, the rest is the door" % by, by >= 5)
	var from := Vector2.ZERO
	for i in 24:
		var q: Vector2 = N.things[0].p + Vector2.from_angle(i / 24. * TAU) * 1.05
		if Place.stand(q, .28) and from == Vector2.ZERO:
			at(q)
			if m.nearest() == ["news", "엽서 구경하기"]:
				from = q
	var door: Dictionary = m.shop.doors.filter(func(d): return d.id == "post")[0] if "doors" in m.shop else {}
	ok("the post office has a door", not door.is_empty())
	at(door.p)
	ok("and one can still go in: %s" % [m.nearest()], m.nearest().size() == 2 and m.nearest()[0] == "enter")
	var heard := {}
	for i in 2:
		at(from)
		m.doing("news")
		secs(1.5)
		heard[N.turn] = true
	ok("it says one thing, and then the other", heard.size() == 2 and N.turn == 2)
	at(from + Vector2(6., 0.))
	ok("from afar it says nothing", N.offer().is_empty())
	ok("the new words on the stamps", N.tells("stamps", ["a"])[0].begins_with("새 우표") and N.tells("drawer", ["a"]) == ["a"])
	for junk in [{}, {words = 5, things = 5}, {words = {stamps = "x"}, things = [5, {}, {goods = "../main", at = [0., 0., 0.], say = ["a"]}, {goods = "teapot", at = [0., "b", 0.], say = ["a"]}, {goods = "teapot", at = [0., 0., 0.], say = []}]}, {words = {nowhere = ["a"], stamps = ["x".repeat(500)]}}]:
		N.lay(junk)
		ok("nonsense is nothing: %s" % str(junk).left(60), N.things.is_empty() and N.words.is_empty())
	# ---- the hour
	at(Vector2(1., 6.5))
	var now: float = m.net.now() * 1000.
	var say := func() -> String:
		m.toast("")
		N.beat = 2.
		N.step(.05)
		return m.hud.toast.text
	N.hear({notice = {id = "n1", text = "오늘 밤 별이 많대요", until = now + 60000.}, events = [{id = "e1", kind = "gather", title = "별 보러 모여요", place = "plaza", at = now + 300000., until = now + 900000.}, {id = "e2", kind = "raid", title = "x", place = "plaza", at = now, until = now + 9000.}, {id = "e3", kind = "gather", title = "x", place = "moon", at = now, until = now + 9000.}, 5]})
	ok("only what it knows is taken", N.live.events.size() == 1)
	ok("the notice, once", say.call() == "오늘 밤 별이 많대요")
	ok("and then that something is about to begin", say.call().begins_with("잠시 뒤 광장에서"))
	ok("and then nothing more", say.call() == "")
	ok("the hall's calendar has it", "광장에서 별 보러 모여요" in N.calendar())
	m.net.ahead += 300000.
	ok("the hour itself", say.call().begins_with("댕, 댕. 광장에서"))
	ok("once", say.call() == "")
	N.told = {}
	N.live.notice = null
	ok("whoever comes late still hears of it", say.call().begins_with("댕"))
	m.net.ahead += 900000.
	N.told = {}
	ok("and afterwards nobody does", say.call() == "" and N.calendar() == "")
	m.net.ahead -= 1200000.
	for junk in [null, 5, [], {notice = 5, events = 5}, {notice = {id = 1}, events = [{}]}]:
		N.hear(junk)
		ok("nonsense from the island is nothing", N.live.notice == null and N.live.events.is_empty())
	# ---- being asked
	var P := Pretend.new()
	R.p = P
	R.rehearsal = true
	var calm := func() -> bool:
		secs(4.)
		return R.card.visible
	at(Vector2(1., 6.5))
	ok("nothing new, no card", not calm.call())
	m.sea.on = true
	R.t = Renew.EVERY + 1.
	R.step(.05)
	ok("it is fetched while you fish, and laid up", P.asked == 1 and P.laid == ["b"] and R.ready_.get("id", "") == "b")
	for i in 100:
		R.step(.05)
	ok("without a word", not R.card.visible)
	m.sea.on = false
	for i in 30:
		R.step(.05)
	ok("nor in the very moment after", not R.card.visible)
	for i in 40:
		R.step(.05)
	ok("your hands are free: the card", R.card.visible)
	var held := {}
	var busy := func(what: String, on: Callable, off: Callable) -> void:
		on.call()
		R.step(.05)
		held[what] = not R.card.visible
		off.call()
		for i in 60:
			R.step(.05)
		held[what + ", after"] = R.card.visible
	busy.call("fishing", func(): m.sea.on = true, func(): m.sea.on = false)
	if not m.hud.line_in.is_inside_tree():
		m.hud.alone(false)
	busy.call("writing to the others", func(): m.hud.write(), func(): m.hud.shut_line())
	busy.call("choosing a feeling", func(): m.hud.moods.visible = true, func(): m.hud.moods.visible = false)
	busy.call("the whole island before you", func(): m.c.wide = true, func(): m.c.wide = false)
	busy.call("speaking", func(): m.talking = true, func(): m.talking = false)
	busy.call("walking", func(): m.P.act = "walk", func(): m.P.act = "idle")
	busy.call("furnishing", func(): m.homes.deco = true, func(): m.homes.deco = false)
	busy.call("a book open", func(): m.open_book("bag"), func(): m.book.close())
	busy.call("cards", func(): m.cards.on = true, func(): m.cards.on = false)
	busy.call("yut", func(): m.yut.on = true, func(): m.yut.on = false)
	busy.call("in the water", func(): m.play.wet = true, func(): m.play.wet = false)
	busy.call("in bed", func(): m.nap.step = "asleep", func(): m.nap.step = "")
	busy.call("the menu", func(): m.hud.menu.visible = true, func(): m.hud.menu.visible = false)
	busy.call("the first page", func(): m.title.visible = true, func(): m.title.visible = false)
	busy.call("asking the island", func(): m.story.stay.asking = true, func(): m.story.stay.asking = false)
	for k in held:
		ok("the card: %s" % k, held[k])
	P.n = 43 # a newer one still, while the card is up
	R.t = Renew.EVERY + 1.
	R.step(.05)
	await process_frame
	ok("the card tells of the one that lies ready: %s" % R.card.get_child(0).get_child(1).text, R.card.visible and R.ready_.list.seq == 43 and R.card.get_child(0).get_child(1).text == "소식 43")
	P.n = 42
	R.ready_ = {id = "b", list = {seq = 42, news = "우체국 앞에 엽서 꽂이가 생겼어요"}}
	P.laid = ["b"]
	R.put_off()
	for i in 200:
		R.step(.05)
	ok("later is later", not R.card.visible)
	R.t = Renew.EVERY + 1.
	R.step(.05)
	await process_frame
	ok("the same is not fetched twice", P.laid == ["b"])
	P.why = "host"
	R.t = Renew.EVERY + 1.
	R.step(.05)
	await process_frame
	ok("one for which a whole new game is needed is not asked for again and again", R.whole)
	# ---- anew
	var wait := func() -> void:
		for i in 400:
			m.tick(.05)
			await process_frame
			if R.begun or R.why:
				break
	R.later = 0.
	R.begin()
	ok("to bed first", m.nap.step != "" and not R.begun)
	await wait.call()
	ok("and only then anew", R.begun and R.why == "" and m.going)
	R.begun = false
	R.going = false
	m.going = false
	m.nap.give_up()
	secs(8.)
	ok("nothing of the bed is left over", m.nap.step in ["", "up"] and not m.nap.held and not m.nap.off.is_valid() and m.nap.dark.modulate.a < .05)
	# ---- you change your mind
	var key := func(k: int, down: bool) -> void:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	var free := func(what: String) -> void:
		ok("%s: not begun, and not still going" % what, not R.begun and not R.going and not m.going)
		if m.book.visible:
			m.book.close()
		at(Vector2(1., 6.5))
		secs(50.)
		ok("%s: not asked again at once" % what, not R.card.visible)
		secs(20.)
		ok("%s: but in a minute" % what, R.card.visible)
	for at_ in [.3, 1.2, 2.5, 4.]: # in the dark on the way home, climbing in, asleep, almost gone
		R.later = 0.
		at(Vector2(1., 6.5))
		R.begin()
		secs(at_)
		if m.nap.step == "home":
			secs(.5)
		key.call(KEY_W, true)
		secs(.3)
		key.call(KEY_W, false)
		secs(1.)
		await free.call("a step after %s s" % at_)
	var tap := func(k: int) -> void:
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = k
			e.physical_keycode = k
			e.pressed = down
			m._unhandled_input(e)
	for how in ["E", "Space", "a word to the others", "the map"]: # asleep, but nothing has been sent on its way yet
		R.later = 0.
		at(Vector2(1., 6.5))
		R.begin()
		secs(3.)
		ok("%s: asleep, and not yet waited for" % how, m.nap.step == "asleep" and not m.nap.held and m.nap.after.is_valid())
		match how:
			"E": tap.call(KEY_E)
			"Space": tap.call(KEY_SPACE)
			"a word to the others": m.hud.write()
			"the map": m.c.wide = true
		secs(6.)
		ok("%s: nothing more is to come of it" % how, not m.nap.after.is_valid() and not m.nap.off.is_valid() and m.nap.step != "asleep" and m.hud.bars[0].visible)
		if how == "a word to the others":
			ok("what you were writing is still there", m.hud.typing())
			m.hud.shut_line()
		m.c.wide = false
		await free.call(how)
	R.later = 0.
	at(Vector2(1., 6.5))
	R.begin()
	secs(3.)
	tap.call(KEY_E)
	secs(75.)
	ok("sitting up in bed is free enough to be asked: %s" % m.nap.step, m.nap.step == "up" and R.card.visible)
	at(Vector2(1., 6.5))
	secs(4.)
	var quits := [0]
	m.nap.night(func(): quits[0] += 1)
	secs(2.6)
	tap.call(KEY_E)
	secs(20.)
	ok("and so it is when the game was to be shut: %s" % m.nap.step, quits[0] == 0 and not m.nap.after.is_valid() and m.hud.bars[0].visible)
	at(Vector2(1., 6.5))
	# the island takes its time (a page that is still on its way)
	m.net.who = m.me.who
	m.net.key = "x".repeat(43)
	var slow := func() -> void:
		m.net.page = Pages.new(m.net)
		m.net.page.busy = true
		m.net.page.mark = Pages.fingerprint(m.net.page.now())
	var asleep := func() -> void:
		slow.call()
		R.later = 0.
		at(Vector2(1., 6.5))
		R.begin()
		for i in 300:
			m.tick(.05)
			if m.nap.held:
				break
		ok("you sleep on while it is on its way", m.nap.held and m.nap.step == "asleep" and R.going and not R.begun)
		secs(2.)
		await create_timer(.3).timeout
		ok("and go on sleeping", m.nap.held and not R.begun)
	var landed := func() -> void:
		m.net.page.mark = Pages.fingerprint(m.net.page.now())
		m.net.page.owed = false
		m.net.page.busy = false
		await create_timer(.6).timeout
	await asleep.call()
	await landed.call()
	ok("it has arrived: anew", R.begun and m.going)
	R.begun = false
	R.going = false
	m.going = false
	m.nap.give_up()
	secs(8.)
	for how in ["a step", "the bag", "the menu", "a short tap", "E", "Space", "a word to the others"]:
		await asleep.call()
		match how:
			"a step":
				key.call(KEY_W, true)
				secs(.4)
				key.call(KEY_W, false)
			"the bag":
				m.open_book("bag")
				m.tick(.05)
			"the menu":
				m.hud.menu.visible = true
				m.tick(.05)
				m.hud.menu.visible = false
			"E":
				tap.call(KEY_E)
				m.tick(.05)
			"Space":
				tap.call(KEY_SPACE)
				m.tick(.05)
			"a word to the others":
				m.hud.write()
				secs(.5)
			"a short tap":
				key.call(KEY_W, true)
				m.tick(.05)
				key.call(KEY_W, false)
				m.tick(.05)
		ok("%s: awake at once, and the light with you" % how, not m.nap.held and m.nap.step != "asleep")
		ok("%s: what was on its way is left alone" % how, m.net.page.busy)
		await landed.call()
		ok("%s: the answer comes, and nothing begins anew" % how, not R.begun)
		m.hud.shut_line()
		await free.call(how + " while it waited")
	await asleep.call()
	var gone := [0]
	m.nap.night(func(): gone[0] += 1)
	secs(4.)
	ok("to shut it instead goes before: it shuts, and does not begin anew", gone[0] == 1 and not R.begun and not R.going)
	m.net.key = ""

	m.net.page = null
	print("asked %d problems %d" % [asked, bad])
	quit(int(bad > 0))
