extends SceneTree
## The neighbours' clothes, from the first bread to the next hello: in either order, put off, walked away from, tried on only, worn, twice, for two friends (design paper 46).
##   godot --headless --path godot --script check_presents.gd
var bad := 0
var m: Node3D
func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("  ok   " if yes else "PROBLEM ", what)
func go(s: float) -> void:
	var t := 0.
	while t < s:
		m.tick(.033)
		t += .033
func day(n := 1) -> void:
	Kst.pin += n * 86400.
func talk(w: String) -> String: # up to the choices; what was said
	if m.talking:
		m.end_talk()
	var q: Dictionary = m.crowd.filter(func(c): return c.who == w)[0]
	m.talk_to(q)
	var l := ""
	for i in 12:
		if m.hud.picks.visible:
			break
		l += m.full + " "
		m.next_line()
	return l
func buttons() -> Array:
	return m.shown.map(func(a): return a[1])
func press(k: String) -> void:
	m.pick(m.shown.map(func(a): return a[1]).find(k))
func calm(w: String, n: int) -> void: # they know you so well, and nothing else is waiting to be said
	var r: Dictionary = m.bond.of(w)
	r.n = n
	r.met = Purse.day() - 30
	r.hi = Purse.day()
	r.last = Purse.day()
	for k in ["hello", "known", "14", "30", "60", "100", "invited", "heart"]:
		r.said[k] = Purse.day() - 1
	if m.story.titles(w): # their chapters come first; here they have all been told
		r[m.story.route(w)] = {done = m.story.steps(m.story.route(w)).size(), day = Purse.day() - 9, coda = true, picks = {}, marks = [], seen = []}
	m.moments.later[w] = Purse.day()
func _init() -> void:
	Kst.pin = Kst.dawn(Kst.number(2027, 4, 12)) + 3600. * 7
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.become("gangjae")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.moments.later = {}
	var p: Purse = m.purse
	p.mine().arrive = 3
	var g := Figure.rail()
	print("the table")
	ok("each has one of their own, and it is on the rail as theirs", Presents.words().keys().all(func(w): return Cast.has(w) and (not g.has(Presents.words()[w].id) or Racks.from(Presents.words()[w].id) == w)))
	ok("nobody's present is left without words", g.keys().all(func(k): return Racks.sold(k) != "gift" or Presents.words().get(Racks.from(k), {}).get("id") == k))
	print("first the bread, then the friendship")
	calm("himmel", 8)
	talk("himmel")
	ok("too early: nothing", not m.presents.on() and not "gift_yes" in buttons())
	m.presents.did("bread")
	m.presents.did("bread")
	ok("the bread is remembered", p.mine().gifts.did == {"bread": Purse.day()})
	calm("himmel", 15)
	var l := talk("himmel")
	ok("offered: " + l, buttons() == ["gift_yes", "gift_no"] and "버터" not in l)
	ok("not in the wardrobe yet", not p.has("top", "t_vb01a"))
	press("gift_no")
	ok("put off: the usual talk goes on", m.shown.size() > 3 and not m.presents.on())
	talk("himmel")
	ok("not again today", not "gift_yes" in buttons())
	day()
	calm("himmel", 15)
	talk("himmel")
	ok("tomorrow it is still there", "gift_yes" in buttons())
	m.end_talk()
	ok("walked away in the middle: nothing got, nothing lost", not p.has("top", "t_vb01a") and not m.presents.on())
	talk("himmel")
	var was: int = m.bond.of("himmel").n
	var bag: int = p.mine().bag.size()
	press("gift_yes")
	ok("yes: in the wardrobe at once, before the parcel is over", p.has("top", "t_vb01a") and m.carry.busy())
	go(6.)
	ok("then whether to wear it", buttons() == ["gift_wear", "gift_fold"])
	press("gift_fold")
	ok("folded away: nothing worn, nothing in the bag, no 정", m.me.top == "gangjae" and p.mine().bag.size() == bag and m.bond.of("himmel").n == was)
	talk("himmel")
	ok("they do not see what you do not wear", not m.presents.on() and p.mine().gifts.seen.is_empty())
	m.end_talk()
	m.open_book("wardrobe")
	ok("it hangs in the wardrobe", m.book.rack().any(func(r): return r[1] == "t_vb01a"))
	m.put_on(m.me.merged({top = "t_vb01a"}, true))
	m.book.close()
	day()
	calm("himmel", 15)
	talk("himmel")
	ok("only tried on is not worn", p.mine().gifts.seen.is_empty())
	m.end_talk()
	m.me.top = "t_vb01a"
	m.put_on(m.me)
	l = talk("himmel")
	ok("worn: " + l, "버터 색" in l and p.mine().gifts.seen.has("himmel"))
	talk("himmel")
	ok("said once", not m.presents.on())
	day(3)
	calm("himmel", 15)
	l = talk("himmel")
	ok("and never offered again", not "gift_yes" in buttons() and not "버터 색" in l)
	m.end_talk()
	print("first the friendship, then what was done")
	calm("charong", 31)
	m.bond.of("charong").reached = {"14": Purse.day() - 9, "30": Purse.day() - 3}
	m.bond.of("charong").story = Story.clean({})
	m.presents.did("cups")
	var back: Vector2 = m.P.p
	m.go(m.shop.mats.tea)
	go(1.)
	talk("charong")
	ok("a chapter that waits to be told comes before it: %s" % [buttons()], "story" in buttons() and not "gift_yes" in buttons())
	p.mine().gifts.did.erase("cups")
	m.end_talk()
	m.go(back)
	go(1.)
	calm("charong", 31)
	for i in 3:
		talk("charong")
		ok("day %d without the cup: nothing" % (i + 1), not "gift_yes" in buttons())
		talk("charong")
		m.end_talk()
		day()
		calm("charong", 31)
	l = talk("charong")
	ok("after three such days they find another way: " + l, "gift_yes" in buttons() and not "지난번" in l)
	press("gift_yes")
	go(6.)
	press("gift_wear")
	go(1.)
	ok("put on at once", m.me.top == "t_vb13a" and m.P.fig.wears.top == "t_vb13a")
	ok("and not thanked for in the same breath", not p.mine().gifts.seen.has("charong"))
	m.end_talk()
	l = talk("charong")
	ok("at the next hello: " + l, "닮은 잔" in l and p.mine().gifts.seen.has("charong"))
	m.end_talk()
	calm("nasera", 31)
	p.mine().crops = [["carrot", 1., 1., Purse.day(), false]]
	talk("nasera")
	ok("one piece of clothing a day is enough", not "gift_yes" in buttons())
	m.end_talk()
	day()
	calm("nasera", 31)
	p.mine().crops = []
	talk("nasera")
	ok("nothing sown, nothing yet", not "gift_yes" in buttons())
	p.mine().crops = [["carrot", 1., 1., Purse.day(), false]]
	l = talk("nasera")
	ok("what the page tells counts as well: " + l, "gift_yes" in buttons() and "두 잎" in l)
	ok("no word of another life, no pet name", not "여보" in l and not "전생" in l)
	m.end_talk()
	day()
	calm("fortune", 31)
	l = talk("fortune")
	ok("the landing was long ago: " + l, "gift_yes" in buttons())
	press("gift_yes")
	m.end_talk() # goodbye while it is being handed over
	go(6.)
	ok("goodbye in between: still got, hands empty", p.has("top", "t_vb12a") and not m.talking and not m.carry.busy())
	print("all of them: what each one remembers, and the next hello")
	m.become("minseo")
	m.end_talk()
	m.damp.caught = true
	p.mine().arrive = 3
	p.mine().own = p.mine().own.filter(func(q): return not str(q).begins_with("top:t_vb"))
	for w in Presents.words():
		var q: Dictionary = Presents.words()[w]
		p.mine().gifts = Presents.blank()
		p.mine().crops = []
		if not g.has(q.id):
			ok("%s: %s is not on the rail" % [w, q.id], false)
			continue
		var k: String = q.deed
		if k == "anvil":
			calm(w, int(q.need))
			m.bond.of(w).erase(m.story.route(w))
		ok("%s: nothing remembered before" % w, k == "ashore" or not m.presents.done(k))
		if q.has("by"):
			ok("%s: each way is a real one (%s)" % [w, ", ".join(q.by)], q.by.all(func(b): return b == "decorate" or Shop.ROOMS.values().any(func(r): return r.touch.any(func(t): return t[0] == b)) or b in ["case", "cards", "yut", "stage", "craft", "model"]))
			m.presents.did(q.by[-1])
		elif k.begins_with("twice:"):
			m.presents.met(w)
			m.presents.met(w)
			ok("%s: one day is not two" % w, not m.presents.done(k))
			day()
			m.presents.met(w)
		elif k == "brolly":
			m.presents.met(w)
			ok("%s: no umbrella, nothing" % w, not m.presents.done(k))
			m.P.fig.parts.umbrella.visible = true
			m.presents.met(w)
			m.P.fig.parts.umbrella.visible = false
		elif k == "storm":
			m.presents.met(w)
			ok("%s: a clear day is nothing" % w, not m.presents.done(k))
			m.choose("day", "snow", true)
			m.presents.met(w)
			m.choose("day", "clear", true)
		elif k == "lamplight":
			m.presents.met(w)
			ok("%s: by day it is nothing" % w, not m.presents.done(k))
			m.choose("night", "clear", true)
			m.presents.met(w)
			m.choose("day", "clear", true)
		else:
			m.presents.did(k)
		ok("%s: remembered" % w, m.presents.done(k))
		calm(w, int(q.need) - 1)
		ok("%s: not before you know each other" % w, not m.presents.due(w))
		calm(w, int(q.need))
		var o: Array = m.presents.opening(w)
		ok("%s: offered" % w, m.presents.step == "offer" and "".join(o[1]).length() > 30 and not "{me}" in "".join(o[1]))
		ok("%s: taken" % w, m.presents.take(w) and p.has("top", q.id) and not m.presents.due(w) and not m.presents.take(w))
		m.me.top = q.id
		o = m.presents.opening(w)
		ok("%s: seen on you" % w, m.presents.step == "worn" and o[1].size() == 1)
		m.presents.finish()
		ok("%s: once" % w, p.mine().gifts.seen.keys() == [w] and m.presents.opening(w).is_empty())
	ok("and nobody else has any of it", not p.all.get("dowon", {}).get("own", []).any(func(q): return q != "top:t_vb01a" and str(q).begins_with("top:t_vb")))
	print("the page")
	var j: Dictionary = JSON.parse_string(JSON.stringify(p.mine()))
	ok("as it was, read back", JSON.stringify(Presents.clean(j.gifts)) == JSON.stringify(p.mine().gifts))
	ok("nonsense does no harm", Presents.clean({did = 7, seen = {a = "b"}, days = {x = [1]}, no = {himmel = 3.}}) == {did = {}, no = {himmel = 3}, days = {}, seen = {}})
	m.become("dowon")
	p.mine().arrive = 3
	m.presents.did("bread")
	calm("himmel", 15)
	talk("himmel")
	ok("another friend has their own", "gift_yes" in buttons() and not p.has("top", "t_vb01a") and p.mine().gifts.seen.is_empty())
	p.mine().own.append("top:t_vb01a")
	m.end_talk()
	talk("himmel")
	ok("who has it already is not offered it", not "gift_yes" in buttons())
	m.end_talk()
	print("problems ", bad)
	quit(1 if bad else 0)
