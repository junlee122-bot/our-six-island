extends SceneTree
## Before the first boat: how would you like to look? Just as you are, or dressed; nothing kept until you set off; one friend's own colour; glasses.
##   godot --headless --path godot --script check_boarding.gd      It plays in a folder of its own and never touches the real book.
const DIR := "user://check_boarding"
var bad := 0
var asked := 0
var m: Node3D
var b: Boarding
var p: Purse
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
## The game is started, as far as the press on "go in".
func start(new_: bool, who := "dowon") -> void:
	if new_:
		wipe()
		p.clear()
	m.story.stop()
	m.reread()
	m.title.open()
	if new_:
		m.become(who)
	m.choose("day", "clear", true)
	m.title.enter()
func wipe() -> void:
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
func written() -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/island.json"))
	return j if j is Dictionary else {}
func words(c: Node) -> String:
	var s := ""
	for q in c.find_children("*", "", true, false):
		if q is Label or q is Button:
			s += q.text + "\n"
	return s
func press(s: String) -> void:
	b.t = 1.
	for q in b.find_children("*", "Button", true, false):
		if (q.text == s or q.get_children().any(func(l): return l is Label and l.text == s)) and q.is_visible_in_tree() and not q.is_queued_for_deletion():
			q.pressed.emit()
			return
	ok("there is a button: " + s, false)
func key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	b.input(e)
## The whole way, picture by picture.
func over(who: String) -> void:
	var q := b.quay
	var r: Node3D = m.P.fig.root
	m.tick(.01)
	var was := r.position
	var far := 0.
	var wet := ""
	var aboard := 0.
	var hand := 0.
	var n := 0
	while b.page == "leave" and n < 800:
		n += 1
		m.tick(1. / 30.)
		if b.page != "leave":
			break
		var at := r.position - Quay.AT
		if q.t < Quay.SEA - .1:
			far = maxf(far, r.position.distance_to(was))
			var on := at.z > -3.1 or absf(at.x + 1.8) < .8 and at.z > -8.5 or at.distance_to(q.boat.position + Arrival.DECK) < 1.6
			if not on and wet == "":
				wet = "%.1f s %s" % [q.t, at]
		hand = maxf(hand, m.P.fig.w.wave)
		if q.t > q.walk() + .9:
			aboard = maxf(aboard, at.distance_to(q.boat.position + Arrival.DECK))
		was = r.position
		if not r.visible:
			wet = "not to be seen at %.1f" % q.t
	ok(who + " walks on boards, and hops: " + wet, wet == "")
	ok(who + " is never somewhere else at once: %.2f" % far, far < .3)
	ok(who + " waves, and has their hands free again", hand > .9 and q.waves == 2 and m.P.fig.clip == "")
	ok(who + " stays on the deck: %.2f" % aboard, aboard < .05)
	ok(who + " is there in about twenty seconds", n > 560 and n < 640)
	ok(who + ": the picture goes on where it was: %.1f" % r.position.distance_to(was), r.position.distance_to(was) < 2.)
func hurry() -> void:
	m.tick(.03)
	key(KEY_SPACE)
	ok("not with the press that set off", b.quay.t < 1.)
	for i in 30:
		m.tick(.03)
	key(KEY_SPACE)
	m.tick(.03)
	ok("one press: out at sea", b.page == "leave" and b.quay.t >= Quay.SEA)
	key(KEY_SPACE)
	m.tick(.03)
	ok("another: there", b.page == "")
func left(who: String) -> void:
	ok(who + ": the landing is put away", b.quay == null and not m.get_children().any(func(n): return n is Quay and not n.is_queued_for_deletion()))
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	m = Node3D.new()
	var sc := GDScript.new()
	sc.source_code = "extends \"res://main.gd\"\nvar full_up := false\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\" if not full_up else \"%s/none/there/island.json\"\nfunc _lay_all() -> void: pass\n" % [DIR, DIR]
	sc.reload()
	m.set_script(sc)
	root.add_child(m)
	await process_frame
	await process_frame
	b = m.title.boarding
	p = m.purse
	# ---- just as you are
	for who in m.FRIENDS:
		start(true, who)
		ok(who + " is asked before the boat", m.title.step == "look" and b.page == "card" and b.visible and not m.story.running())
		ok(who + ": the two ways, and where it can be changed later", ["내 모습을 정해요", "이대로 출발할래요", "직접 꾸밀래요", "미용실", "옷장"].all(func(s): return words(b.card).contains(s)))
		b.t = 1.
		key(KEY_ENTER)
		ok(who + " sets off as they were", b.page == "leave" and written().me.who == who and m.WORN.all(func(k): return m.me[k] in [who, ""]) and p.mine().first == "plain")
		if who in ["dowon", "minjae"]:
			over(who)
		else:
			hurry()
		ok(who + " takes the boat", m.story.arrival.stage == "boat" and m.story.running() and not m.title.visible)
		left(who)
		start(false)
		ok(who + " is not asked twice, though the boat has not landed", m.title.step == "out" and m.me.who == who)
	# ---- dressed
	start(true)
	b.t = 0.
	key(KEY_ENTER)
	ok("the press of the page before does nothing", m.title.step == "look")
	press("직접 꾸밀래요")
	ok("the page to try things on", b.page == "edit" and b.edit.visible and not b.card.visible)
	ok("fourteen sets of three, for nothing", Boarding.sets().size() == 14 and Boarding.sets().values().all(func(l): return l.size() == 3 and l.map(func(i): return Figure.rail()[i].slot) == ["top", "bottom", "shoes"]))
	for t in Boarding.TABS:
		if t != "glasses":
			b.tab = t
			b._edit()
			ok("a page of " + t, b.tab == t and b.edit.find_children("*", "Button", true, false).size() > 9)
	b.tab = "dye"
	b._edit()
	ok("미쿠색 is on 도원's first page", words(b.edit).contains("미쿠색"))
	ok("no glasses to take off", not words(b.edit).contains("안경"))
	press("미쿠색")
	b.draft.merge({hair = "h_mid", top = "t_sail", bottom = "b_deck", shoes = "s_tide"}, true)
	m.put_on(b.worn())
	ok("only tried on", m.me.dye == "" and m.me.hair == "dowon" and p.mine().own.is_empty() and p.mine().first == "" and m.P.fig.wears.dye == "dowon_miku")
	m.title.open() # the window is closed
	start(false)
	ok("closed in the middle: asked again, dressed as before", m.title.step == "look" and m.P.fig.wears.dye == "" and m.P.fig.wears.top == "dowon" and written().get("me", {}).get("top", "dowon") == "dowon" and p.mine().first == "")
	press("직접 꾸밀래요")
	press("한 벌")
	press("낮잠 공원")
	ok("a set goes on together", b.draft == {top = "t_smock", bottom = "b_culotte", shoes = "s_acorn"})
	press("처음 모습 보기")
	for i in 30:
		m.tick(.05)
	ok("and off again", b.draft.is_empty() and m.P.fig.wears.top == "dowon")
	b.draft = {hair = "h_mid", dye = "dowon_miku", top = "t_sail", bottom = "b_deck", shoes = "s_tide"}
	# ---- it cannot be written
	var was: Dictionary = m.me.duplicate()
	m.full_up = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	press("이 모습으로 출발")
	ok("not written: nobody goes anywhere, and nothing is theirs", m.title.step == "look" and b.page == "edit" and m.me == was and p.mine().own.is_empty() and p.mine().first == "" and b.why.text.contains("적어 두지 못했어요"))
	ok("what was tried on is still tried on", b.draft.hair == "h_mid")
	m.full_up = false
	press("이 모습으로 출발")
	ok("and the second time it is", b.page == "leave" and p.mine().first == "done" and p.mine().own == ["hair:h_mid"] and p.mine().beom == Purse.START and written().me.dye == "dowon_miku" and written().me.top == "t_sail")
	m.title.open() # closed before the boat is over
	left("halfway")
	start(false)
	ok("halfway over: dressed as chosen, and not asked again", m.title.step == "out" and m.me.top == "t_sail" and m.me.dye == "dowon_miku")
	m.title.wake()
	ok("on the boat in it", m.story.running() and m.P.fig.wears.hair == "h_mid" and m.P.fig.wears.top == "t_sail")
	start(false)
	ok("and after a night", m.title.step == "out" and m.me.dye == "dowon_miku" and m.me.hair == "h_mid" and m.me.top == "t_sail" and p.mine().own == ["hair:h_mid"])
	ok("dressed: Gwen gives nothing away any more", not p.gift() and p.cost({tips = "wine"}) == 400)
	# ---- the first time in Gwen's chair
	start(true, "seungjun")
	press("직접 꾸밀래요")
	press("나중에 꾸밀래요")
	ok("later: as they were, and one sitting is a gift", p.gift() and p.mine().first == "plain" and m.me.hair == "seungjun" and p.cost({hair = "h_crop", dye = "ink", tips = "wine"}) == 0)
	p.mine().beom = 5000
	ok("clothes are not part of it", p.cost({top = "t_jacket"}) > 0 and p.buy({shoes = "s_loafer"}) > 0 and p.gift())
	var had: int = p.mine().beom
	ok("three things in one sitting for nothing", p.buy({hair = "h_crop", dye = "ink", tips = "wine"}) == 0 and p.mine().beom == had and p.has("dye", "ink") and not p.gift())
	ok("the next one is paid for", p.cost({dye = "rose"}) == 600)
	m.keep()
	start(false)
	ok("and it does not come back overnight", not p.gift() and p.mine().first == "done")
	# ---- one friend's own colour
	ok("nobody else is shown 미쿠색", m.FRIENDS.all(func(w): return Salon.dyes(w).has("dowon_miku") == (w == "dowon")))
	ok("nor has it", not p.has("dye", "dowon_miku"))
	ok("nor is it seen on them", not Mate.known(m, {dye = "dowon_miku", tips = "dowon_miku"}, "seungjun").has("dye") and Mate.known(m, {dye = "dowon_miku"}, "dowon").dye == "dowon_miku")
	m.title.open()
	m.title.boarding.open("card")
	b.go({dye = "dowon_miku"})
	hurry()
	ok("nor can it be put on them", m.me.dye != "dowon_miku")
	# ---- glasses
	for who in m.FRIENDS:
		m.become(who)
		m.book.mode = "wardrobe"
		m.book.slot = "glasses"
		var has: bool = "glasses" in Figure.kit.people[who].slots
		ok(who + ": glasses only where there are glasses", is_instance_valid(m.P.fig.eyewear) == has)
		if has:
			ok(who + " can take them off", m.book.rack() == [["glasses", who], ["glasses", "none"]] and p.has("glasses", "none"))
			m.me.glasses = "none"
			m.put_on(m.me)
			ok(who + " without them", not is_instance_valid(m.P.fig.eyewear))
			m.keep()
			m.reread()
			ok(who + ": still off tomorrow", m.me.glasses == "none" and not is_instance_valid(m.P.fig.eyewear))
			ok(who + " is seen so by the others", Mate.known(m, {glasses = "none"}, who).glasses == "none")
			m.me.glasses = who
			m.put_on(m.me)
			ok(who + " puts them on again", is_instance_valid(m.P.fig.eyewear))
	# ---- what everybody has is not for sale
	for s in ["top", "bottom", "shoes"]:
		m.book.slot = s
		m.book.mode = "wardrobe"
		ok("in every wardrobe from the first day: " + s, m.book.rack().size() >= 5 and m.book.rack().all(func(q): return p.has(s, q[1])))
		m.book.mode = "clothes"
		m.book.rail = "later"
		ok("not on the rail: " + s, not m.book.rack().any(func(q): return Figure.rail().get(q[1], {}).get("set") != null))
	for d in 400:
		if (Racks.lamps(20000 + d) + Racks.clothes(20000 + d)).any(func(k): return Figure.rail()[k].get("set") != null):
			ok("nor among the four of a day", false)
			break
	# ---- whoever has long been here
	wipe()
	FileAccess.open(DIR + "/island.json", FileAccess.WRITE).store_string(JSON.stringify({v = 1, been = true, me = {who = "yuchan"}, all = {yuchan = {beom = 700, arrive = 3}}}))
	m.reread()
	ok("an old page: nobody asks, and nothing is given for not having been asked", m.me.who == "yuchan" and p.mine().beom == 700 and p.mine().first == "" and not b.due() and not p.gift())
	m.title.open()
	m.title.enter()
	ok("straight in", m.title.step == "out")
	print("%d asked, %d problems" % [asked, bad])
	m.story.stop()
	wipe()
	quit(1 if bad else 0)
