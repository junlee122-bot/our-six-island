extends SceneTree
## From friend to friend (parcel.gd), on an island made of nothing whose answers come late, twice, in the wrong order, never or as no: what is on the way is in one place only,
## a full bag loses nothing, a page remembers it all, and the two pages of the notebook hold in every state.
##   godot --headless --path godot --script check_parcel.gd
var bad := 0
var asked := 0
var m: Node3D
var P: Parcel
var calls := []
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func secs(s: float) -> void:
	for i in int(s / .1):
		m.tick(.1)
	await process_frame
func here(no := 0, o := {}) -> Dictionary:
	var s := {"no": no, "in": [], "out": []}
	s.merge(o, true)
	return s
func wants(path: String) -> Dictionary:
	var i := calls.find_custom(func(q): return q[0] == path)
	return JSON.parse_string(calls[i][2]) if i >= 0 else {}
func answer(path: String, st: int, o := {}) -> Dictionary: # the first of what waits
	var i := calls.find_custom(func(q): return q[0] == path)
	ok("%s was asked: %s" % [path, calls.map(func(q): return q[0])], i >= 0)
	if i < 0:
		return {}
	var q: Array = calls.pop_at(i)
	q[3].call(st, JSON.parse_string(JSON.stringify(o)))
	return JSON.parse_string(q[2])
func page() -> void:
	var q := answer("/book", 200, {rev = m.net.page.rev + 1})
	last = q.get("page", {})
var last := {}
var turn := 0
func says(no: int, lines: Array, o := {}) -> Dictionary:
	turn += 1
	return {parcel = here(no, o), lines = lines, turn = turn}
func n(k: String) -> int:
	return m.play.have(k)
func has(k: String, c: int, cm := 0.) -> void:
	for i in c:
		m.purse.add(k, cm)
func beom() -> int:
	return m.purse.mine().beom
func again() -> void: # closed and opened: the page as it comes back from the disk
	var path := "user://check_parcel.json"
	ok("written down", m.purse.save(path))
	var p := Purse.new()
	p.who = m.purse.who
	ok("and read", p.open(path) == "ok")
	p.all[p.who].erase("later")
	var a := JSON.stringify(Pages._plain(JSON.parse_string(JSON.stringify(p.mine()))), "", true)
	var b := JSON.stringify(Pages._plain(JSON.parse_string(JSON.stringify(m.purse.mine()))), "", true)
	ok("the same page:\n  %s\n  %s" % [a, b], a == b)
func _line(no: int, id: String, i: Array, b := 0) -> Dictionary:
	return {no = no, id = id, i = i, b = b}
func _go() -> void:
	seed(3)
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	m.set_process(false)
	m.net.set_process(false)
	m.become("minjae")
	m.begin()
	m.title.visible = false
	m.choose("day", "clear", true)
	m.go(Vector2(0, 8))
	P = m.parcel
	m.purse.mine().bag = []
	# ---- walking alone there is nothing of it
	has("apple", 5)
	ok("alone: nothing is sent", not P.send("dowon", "apple", 1) and n("apple") == 5 and P.out().is_empty())
	# ---- an island that answers when it is told to
	var N := Net_.new()
	N.main = m
	N.calls = calls
	m.net.free()
	m.net = N
	m.add_child(N)
	N.set_process(false)
	N.url = "http://127.0.0.1:1"
	N.key = "k"
	N.who = "minjae"
	N.page = Pages.new(N)
	N.state = "on"
	P.hear(here())
	ok("it can be asked", P.up())
	# ---- an envelope
	has("carp", 1, 50.)
	has("carp", 1, 30.)
	has("carp", 1, 41.5)
	ok("not to oneself, not to nobody, not more than there is", not P.send("minjae", "apple", 1) and not P.send("gabung", "apple", 1) and not P.send("dowon", "apple", 6) and not P.send("dowon", "apple", 0) and n("apple") == 5 and P.out().is_empty())
	ok("two carp", P.send("dowon", "carp", 2))
	ok("out of the bag at once, the two small ones", n("carp") == 1 and P.out().i[2].size() == 2 and P.out().i[2].max() == 41.5)
	ok("one at a time", not P.send("dowon", "apple", 1) and n("apple") == 5)
	ok("and nothing can be taken back over it", not m.purse.undo())
	again()
	await secs(.3)
	ok("the page first", calls.size() == 1 and calls[0][0] == "/book")
	page()
	ok("with what is on its way", last.mine.out.to == "dowon" and last.mine.bag.size() == 2)
	var id: String = P.out().id
	ok("then the question", wants("/parcel").op == "send" and wants("/parcel").id == id)
	answer("/parcel", 0)
	ok("nobody answers: it is where it was", P.out().id == id and n("carp") == 1)
	await secs(4.3)
	answer("/parcel", 503, {error = "busy"})
	ok("nor now", P.out().id == id)
	await secs(4.3)
	answer("/parcel", 409, {error = "wait", parcel = here(), turn = 1})
	ok("nor when the page is not there yet", P.out().id == id)
	await secs(4.3)
	var sent := says(100, [_line(100, id, [["carp", -2, [30, 41.5]]])], {out = [{id = id, to = "dowon", i = ["carp", 2, [30, 41.5]], at = 1, back = false}]})
	answer("/parcel", 200, sent)
	ok("sent: gone from the page, and only that", P.out().is_empty() and n("carp") == 1 and n("apple") == 5 and P.tab() == 100)
	P.lines(sent.lines)
	ok("the same line again is nothing", n("carp") == 1 and P.tab() == 100)
	again()
	# ---- refused for good
	P.send("dowon", "apple", 5)
	ok("the last ones", n("apple") == 0)
	await secs(4.3)
	page()
	answer("/parcel", 409, says(100, []).merged({error = "enough for them"}))
	ok("no: they are in the bag again", n("apple") == 5 and P.out().is_empty())
	# ---- what comes
	calls.clear()
	P.hear(here(100, {"in": [{id = "gift-x1", who = "dowon", i = ["shell", 2, []], at = 5}]}))
	P.take("gift-none")
	ok("only what lies there", calls.is_empty())
	P.take("gift-x1")
	P.take("gift-x1")
	ok("asked once, however often it is pressed", calls.size() == 1 and n("shell") == 0)
	answer("/parcel", 200, says(200, [_line(200, "gift-x1", [["shell", 2, []]])]))
	ok("two shells", n("shell") == 2)
	# ---- lines out of their order and some of them twice
	P.lines([_line(203, "c", [["apple", 1, []]]), _line(201, "a", [["glass", 2, []]]), _line(202, "b", [["glass", -1, []]], 30), _line(201, "a", [["glass", 2, []]])])
	ok("each once: %d %d" % [n("glass"), beom()], n("glass") == 1 and n("apple") == 6 and beom() == Purse.START + 30 and P.tab() == 203)
	P.lines([{}, 4, null, {no = "x"}, {no = 300, id = 3, i = [], b = 0}])
	P.lines("no")
	ok("nonsense is nothing", P.tab() == 203)
	# ---- no room, and a thing nobody here knows yet
	m.purse.mine().bag = range(24).map(func(i): return {k = "shell" if i == 0 else "stone", n = 19 if i == 0 else 20, cm = 0.})
	P.hear(here(203, {"in": [{id = "gift-x2", who = "dowon", i = ["shell", 3, []], at = 6}]}))
	P.take("gift-x2")
	ok("no room for all: it stays shut", calls.is_empty())
	P.lines([_line(204, "d", [["shell", 3, []]]), _line(205, "e", [["moonfish", 2, [88.5, 20]]]), _line(206, "f", [["carp", 1, [61]]])])
	ok("settled all the same, and nothing is lost: %s" % [P.wait()], n("shell") == 20 and P.wait() == [["shell", 2, []], ["moonfish", 2, [88.5, 20.]], ["carp", 1, [61.]]] and P.tab() == 206)
	again()
	m.purse.use("shell", 1)
	await secs(4.3)
	ok("one comes in", n("shell") == 20 and P.wait()[0] == ["shell", 1, []])
	P.lines([_line(207, "g", [["shell", -2, []]])])
	ok("and what goes may go out of it", n("shell") + (1 if P.wait()[0][0] == "shell" else 0) == 19)
	m.purse.mine().bag = []
	await secs(4.3)
	ok("room again: only what nobody knows still waits", P.wait() == [["moonfish", 2, [88.5, 20.]]] and n("carp") == 1 and m.purse.mine().bag.any(func(q): return q.k == "carp" and q.cm == 61.))
	# ---- an older page: what was given away since is not there
	has("honey", 3)
	m.purse.mine().beom = 40
	P.lines([_line(300, "h", [["honey", -2, []]], -100)])
	ok("gone by a line, and never below nothing", n("honey") == 1 and beom() == 0)
	P.lines([_line(301, "i", [["honey", -5, []]])])
	ok("nor more than there is", n("honey") == 0 and P.tab() == 301)
	# ---- what was for the museum
	m.purse.mine().gift = {id = "gift-m1", l = [["conch", 0.], ["glass", 0.]], home = false}
	has("conch", 1)
	P.lines([_line(302, "gift-m1", [["conch", -1, []]])])
	ok("out of what was on its way there, not out of the bag", n("conch") == 1 and m.purse.mine().gift.l == [["glass", 0.]])
	m.purse.mine().erase("gift")
	# ---- hands for hands
	m.purse.mine().bag = []
	m.purse.mine().beom = 500
	has("apple", 4)
	calls.clear()
	var S := func(rev: int, mine: Array, b: int, theirs: Array, b2: int, yes: Array) -> Dictionary: return {id = "swap-001", with = "dowon", rev = rev, mine = {i = mine, b = b}, theirs = {i = theirs, b = b2}, yes = yes, mineFirst = true}
	P.hear(here(302, {swap = S.call(1, [], 0, [], 0, [])}))
	ok("nothing for nothing: " + P.cannot(), P.cannot() != "")
	P.agree()
	ok("so there is no yes", P.out().is_empty() and calls.is_empty())
	P.hear(here(302, {swap = S.call(2, [["apple", 5, []]], 0, [["shell", 1, []]], 0, [])}))
	ok("more than I have: " + P.cannot(), P.cannot().contains("사과"))
	P.hear(here(302, {swap = S.call(3, [], 501, [["shell", 1, []]], 0, [])}))
	ok("more than I can pay: " + P.cannot(), P.cannot().contains("범"))
	P.hear(here(302, {swap = S.call(4, [["apple", 3, []]], 100, [["moonfish", 1, []]], 0, [])}))
	ok("what this game does not know: " + P.cannot(), P.cannot().contains("새 판"))
	m.purse.mine().bag = [{k = "apple", n = 3, cm = 0.}] + range(23).map(func(_i): return {k = "stone", n = 20, cm = 0.})
	P.hear(here(302, {swap = S.call(5, [["apple", 3, []]], 0, [["shell", 20, []]], 0, [])}))
	ok("two full bags can change a pocket for a pocket: " + P.cannot(), P.cannot() == "")
	P.hear(here(302, {swap = S.call(6, [["apple", 2, []]], 0, [["shell", 20, []]], 0, [])}))
	ok("but not half a one: " + P.cannot(), P.cannot().contains("자리"))
	m.purse.mine().bag = []
	has("apple", 4)
	P.hear(here(302, {swap = S.call(7, [["apple", 3, []]], 100, [["shell", 2, []]], 0, [])}))
	calls.clear()
	P.agree()
	ok("yes: it is out of bag and purse", n("apple") == 1 and beom() == 400 and P.out().id == "swap-001.7")
	again()
	P.agree()
	ok("and once", n("apple") == 1 and beom() == 400)
	await secs(.3)
	page()
	ok("asked with the page there", wants("/parcel").op == "yes" and int(wants("/parcel").rev) == 7)
	turn += 1
	P.hear(here(302, {swap = S.call(8, [["apple", 3, []]], 100, [["shell", 1, []]], 0, [])})) # the other one changes it before the answer comes
	answer("/parcel", 409, {error = "changed", parcel = here(302, {swap = S.call(8, [["apple", 3, []]], 100, [["shell", 1, []]], 0, [])}), turn = turn, lines = []})
	ok("still laid by until the island says so", n("apple") == 1 and beom() == 400)
	await secs(4.3)
	ok("what of the old yes?", wants("/parcel").op == "no" and int(wants("/parcel").rev) == 7)
	answer("/parcel", 0)
	ok("no answer: still laid by", n("apple") == 1 and P.out().id == "swap-001.7")
	await secs(4.3)
	answer("/parcel", 200, says(302, [], {swap = S.call(8, [["apple", 3, []]], 100, [["shell", 1, []]], 0, [])}))
	ok("it counts for nothing: all of it is back", n("apple") == 4 and beom() == 500 and P.out().is_empty())
	P.agree()
	await secs(4.3)
	page()
	answer("/parcel", 200, says(302, [], {swap = S.call(8, [["apple", 3, []]], 100, [["shell", 1, []]], 0, ["minjae"])}))
	await secs(9.)
	ok("said once is enough", not calls.any(func(q): return q[0] == "/parcel"))
	P.hear(here(400)) # settled, and the word of it was short
	await secs(.3)
	ok("it asks for the lines", wants("/parcel").op == "look" and int(wants("/parcel").tab) == 302)
	answer("/parcel", 200, says(400, [_line(400, "swap-001.8", [["apple", -3, []], ["shell", 1, []]], -100)]))
	ok("done, and each thing once: %d %d %d" % [n("apple"), n("shell"), beom()], n("apple") == 1 and n("shell") == 1 and beom() == 400 and P.out().is_empty())
	# ---- settled the moment it was taken back
	P.hear(here(400, {swap = S.call(3, [["apple", 1, []]], 0, [], 70, [])}))
	P.agree()
	await secs(.3)
	calls.clear()
	P.busy = false
	P.no(false)
	answer("/parcel", 409, says(500, [_line(500, "swap-001.3", [["apple", -1, []]], 70)]).merged({error = "done"}))
	ok("the island was quicker: it is done", n("apple") == 0 and beom() == 470 and P.out().is_empty())
	# ---- a page somebody has spoilt
	for o in [{out = 4}, {out = {id = "x"}}, {out = {id = "x", t = "gift", to = "dowon", i = ["apple", 0]}}, {out = {id = "x", t = "swap", i = [], b = "9"}}, {tab = "7"}, {wait = {}}, {wait = [["apple"], [3, 1], ["apple", 99]]}]:
		var f := FileAccess.open("user://check_parcel.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({v = 1, been = true, me = {}, museum = {}, cards = {}, all = {minjae = Purse.fresh().merged(o)}}))
		f.close()
		var p := Purse.new()
		p.who = "minjae"
		ok("read without it: %s" % [o], p.open("user://check_parcel.json") == "ok" and not p.mine().has("out") and not p.mine().has("tab") and not p.mine().has("wait"))
	# ---- the pages
	m.purse.mine().bag = []
	has("apple", 20)
	has("carp", 3, 44.)
	has("bread_salt" if Goods.about("bread_salt") else "honey", 2)
	var l := []
	for i in 7:
		l.append({id = "gift-l%d" % i, who = "seungjun", i = ["sweetpotato", 20, []], at = i})
	for sz in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(2560, 1080)]:
		root.size = sz
		for st in ["empty", "many", "pick", "swap", "yes", "theirs"]:
			ParcelPage.k = "sweetpotato" if st == "x" else "apple" if st == "pick" else ""
			ParcelPage.to = "chaerin" if st == "pick" else ""
			m.purse.mine().erase("out")
			P.hear(here(500, {"in": l if st == "many" else [], "swap": null if st in ["empty", "many", "pick"] else S.call(3, [["apple", 20, []], ["carp", 3, []]], 0, [["sweetpotato", 20, []], ["pumpkin", 1, []], ["watermelon", 2, []]], 12300 if st != "swap" else 0, ["dowon"] if st == "theirs" else ["minjae"] if st == "yes" else [])}))
			if not m.book.visible:
				m.open_book("parcel")
			m.book.draw_all()
			await process_frame
			await process_frame
			ok("%s is drawn" % st, m.book.visible and m.book.mode == "parcel" and m.book.stage.find_children("*", "Label", true, false).size() > 3)
			for q: Label in m.book.stage.find_children("*", "Label", true, false):
				var wide: float = q.get_theme_font("font").get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, q.get_theme_font_size("font_size")).x
				ok("%s: '%s' fits: %.0f of %.0f" % [st, q.text, wide, q.size.x], wide <= q.get_meta("room", q.size.x) + 1. or q.autowrap_mode != TextServer.AUTOWRAP_OFF and wide <= q.size.x * floorf(q.size.y / (q.get_theme_font_size("font_size") * 1.2)) * .95)
			for q: Button in m.book.stage.find_children("*", "Button", true, false):
				if q.text:
					var wide: float = q.get_theme_font("font").get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, q.get_theme_font_size("font_size")).x
					ok("%s: [%s] fits: %.0f of %.0f" % [st, q.text, wide, q.size.x], wide <= q.size.x - 8.)
	m.book.close()
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
class Net_ extends Net:
	var calls: Array
	func ask(path: String, method: int, body: String, then: Callable) -> void:
		calls.append([path, method, body, then])
	func step(_dt: float) -> void:
		pass
