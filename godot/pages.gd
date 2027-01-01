class_name Pages extends RefCounted
## Your page on the island. The book on this computer is always written first; the island's copy follows a little later, and never
## the other way round without somebody saying so. Each side knows which page the two last agreed on:
## only one of them has changed since -> that one is right; both have -> you are asked.
const SOON := 3. # after something changed
const REST := 12. # between two writings
var net: Net
var main: Node3D
var rev := 0 # the page both had last
var mark := "" # and what it said
var owed := false # something here is not there yet
var under := {} # the writing on its way: {id, base, mark, body}. Asked again word for word until it is answered
var busy := false
var t := 0.
var clash := false # another page got there first: nothing more is written until the first page has asked
var theirs := {} # the island's page, while you choose
var elsewhere := false # another computer of yours is walking there: it is that one's turn to write (423)
var old := false # the island takes no page from a game this old (426). What was on its way stays written down here, for the new one to ask after

func _init(n: Net) -> void:
	net = n
	main = n.main
	var o: Dictionary = Shelf.read(_leaf(), _sound).page
	if o.get("url", "") == net.url and o.get("who", "") == net.who:
		_know(o)
func _know(o: Dictionary) -> void:
	rev = int(o.get("rev", 0))
	mark = str(o.get("mark", ""))
	sent = o.get("sent", {}) if o.get("sent") is Dictionary else {}
	over = o.get("over") == true
var sent := {} # {id, mark, was}: written, but no answer heard yet when the game was closed; and what was written before it and not answered either
## Is this page of the island's one that was written here, and only the answer went astray? Then both have it in common, whatever has come here since.
func _ours(m: String) -> bool:
	return sent.size() > 0 and (m == str(sent.get("mark", "")) or sent.get("was") is Array and m in sent.was)
var visit := 0 # which coming in this is: an answer to a question of the time before says nothing any more
func _leaf() -> String:
	return main.book_at().get_base_dir().path_join("page.json")
static func _sound(d) -> String:
	return "ok" if d is Dictionary and d.get("who") is String and d.get("url") is String and (d.get("rev") is float or d.get("rev") is int) and d.get("mark") is String else "broken"
func _agreed(r: int, m: String) -> void:
	rev = r
	mark = m
	sent = {}
	_leave_word()
func _leave_word() -> void: # if it cannot be written down, the older word stays: next time the two pages are compared again from there, and nothing is taken for agreed
	if not Shelf.write(_leaf(), {url = net.url, who = net.who, rev = rev, mark = mark, sent = sent, over = over}, _sound):
		push_warning("what the island and this computer have in common could not be written down")

# ---- what is written
func now() -> Dictionary:
	var p := {who = main.me.who, v = Purse.V, me = main.me, mine = main.purse.mine(), museum = main.purse.museum, cards = main.purse.cards}
	if main.purse.later: # of a newer game
		p.later = main.purse.later
	return p
## The same words for the same page, whoever wrote the numbers down. Which day somebody last looked at the letter box or the shore is no change by itself;
## nor is when you were last here, and what stood in the museum then.
static func fingerprint(p: Dictionary) -> String:
	var j := JSON.new()
	j.parse(JSON.stringify(p, "", true))
	var o: Dictionary = j.data
	if o.get("mine") is Dictionary:
		o.mine.erase("away")
		for k in Purse.empty(o.mine):
			o.mine.erase(k)
		if o.mine.get("post") is Dictionary:
			o.mine.post.erase("day")
		for k in ["found", "dug"]:
			if o.mine.get(k) is Array and o.mine[k].size() == 2:
				o.mine[k] = o.mine[k][1]
	return JSON.stringify(_plain(o), "", true).md5_text()
static func _plain(v): # 3 and 3.0 are one number
	if v is float or v is int:
		return snappedf(float(v), .0001)
	if v is Array:
		return v.map(func(q): return _plain(q))
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _plain(v[k])
		return o
	return v

## At the door, before you go in. then("ok" | "two" | "stuck" | "newer" | "old" | "code" | "far"). Without the island's page nobody goes in: they
## would play on over something they have not seen, and be asked to choose afterwards. Walking alone is still open to them.
func meet(then: Callable) -> void:
	visit += 1
	if busy: # what was on its way when you left: its answer first (it comes, or it is given up after twelve seconds), and then the question
		var mine := visit
		net.get_tree().create_timer(.2).timeout.connect(func():
			if mine == visit:
				meet(then))
		return
	if net.who != main.me.who:
		main.become(net.who)
	var o: Dictionary = Shelf.read(_leaf(), _sound).page
	rev = 0
	mark = ""
	sent = {}
	under = {} # never again word for word: it was written over the page of that time. `sent` still knows it by name
	over = false
	if o.get("url", "") == net.url and o.get("who", "") == net.who:
		_know(o)
	clash = false
	elsewhere = false
	old = false
	theirs = {}
	var asked := visit
	net.ask("/book" + ("?id=" + str(sent.get("id", "")) if sent else ""), HTTPClient.METHOD_GET, "", func(st, got):
		if asked != visit:
			return
		if st != 200:
			owed = true
			old = st == 426
			then.call("old" if old else "code" if st == 401 else "far")
			return
		var there := int(got.get("rev", 0))
		var p = got.get("page")
		if there == 0 or not p is Dictionary:
			rev = 0
			owed = true
			then.call("ok")
			return
		if p.get("who") != main.me.who or not p.get("v") is float:
			then.call("ok") # not a page of yours: leave both alone
			return
		if p.v > Purse.V: # written by a newer game on another computer
			then.call("newer")
			return
		var here := fingerprint(now())
		var said := fingerprint(p)
		over = over and there == rev
		if _ours(said) and not got.get("turned", false): # it had arrived after all, and nobody has written since: that is what both have now
			_agreed(there, said)
		elif got.get("had", false): # it had arrived, and then somebody wrote another
			mark = str(sent.get("mark", ""))
		if said == here:
			var a := Welcome.clean(p.mine.get("away")) if p.get("mine") is Dictionary else {}
			if a and float(a.at) > float(main.purse.mine().get("away", {}).get("at", 0.)): # you were here with the other computer meanwhile
				main.purse.mine().away = a
			_agreed(there, here)
			owed = false
			then.call("ok")
		elif there == rev: # only this one has changed since
			owed = true
			then.call("ok")
		elif here == mark or not main.purse.touched(main.me.who) or got.get("turned", false): # only that one has; or nothing ever happened here
			then.call("ok" if take(p, there) else "stuck")
		else:
			theirs = {rev = there, page = p, at = float(got.get("at", 0.))}
			then.call("two"))
## The island's page becomes the one here. What was here is laid by first.
func take(p: Dictionary, r: int) -> bool:
	var path: String = main.book_at()
	if not Shelf.lay_by(path, "before-island"): # nothing is put in its place before it is safe
		return false
	var book: Dictionary = {v = Purse.V, been = true, me = p.get("me", {}), all = main.purse.all.duplicate(true), museum = p.get("museum", {}), cards = p.get("cards", {})}
	book.all[main.me.who] = p.mine
	for k in p: # and what a newer game added to it, "later" too
		if not k in ["who", "mine"] and not book.has(k):
			book[k] = p[k]
	if Purse.sound(JSON.parse_string(JSON.stringify(book))) != "ok" or not Shelf.write(path, book, Purse.sound):
		return false
	main.reread()
	_agreed(r, fingerprint(now()))
	owed = fingerprint(p) != mark # things that are no longer made were left out
	return true
## False: this computer could not write it down. Both pages are still there, and so is the question.
func choose(island: bool) -> bool:
	if island:
		if not take(theirs.page, theirs.rev):
			return false
	else:
		over = true
		_agreed(theirs.rev, "")
		owed = true
	theirs = {}
	return true
var over := false # you chose this page over the island's: that one must be laid by there

# ---- while you walk
func changed() -> void:
	if not owed:
		owed = true
		t = maxf(t, REST - SOON)
func step(dt: float) -> void:
	t += dt
	if owed and t > REST and not busy and not clash:
		write()
## Everything as it is now, on the island before anything else is asked of it. Two or three goes at most; then it is asked all the same.
func flush(then: Callable, goes := 3) -> void:
	if busy:
		net.get_tree().create_timer(.3).timeout.connect(flush.bind(then, goes))
		return
	write(func():
		if (owed or under) and goes > 1 and not clash:
			flush(then, goes - 1)
		else:
			then.call())
func write(then := Callable()) -> void:
	t = 0.
	if busy or clash or old or not net.key or net.who != main.me.who:
		if then:
			then.call()
		return
	if under.is_empty():
		var p := now()
		var m := fingerprint(p)
		if m == mark:
			owed = false
			if then:
				then.call()
			return
		under = {mark = m, id = "%x-%x-%x" % [int(Time.get_unix_time_from_system() * 1000.), randi(), randi()], base = rev}
		var before: Array = (sent.was if sent.get("was") is Array else []) + [sent.mark] if sent else []
		sent = {id = under.id, mark = m, was = before.slice(-6)}
		_leave_word()
		under.body = JSON.stringify({base = rev, id = under.id, page = p, over = over})
	busy = true
	owed = false # what changes from now on is owed anew
	var mine: String = under.id
	net.ask("/book", HTTPClient.METHOD_PUT, under.body, func(st, o):
		if under.get("id") != mine: # an answer from before you came in again: the island has been asked since
			return
		busy = false
		elsewhere = st == 423
		if st == 200:
			over = false
			_agreed(int(o.rev), under.mark)
			under = {}
			if fingerprint(now()) != mark: # asked again word for word, it was the page of a while ago: what came since is still owed
				owed = true
			if owed and net.state == "": # you left while this one was on its way
				write.call_deferred()
		elif st == 409:
			under = {}
			_look_again(then)
			return
		elif st in [400, 413]:
			under = {} # it will not be taken, however often it is asked
			push_warning("the island did not take the page: %d" % st)
		elif st == 426: # it will not be taken, however often it is asked: the new game asks after it, by the same name
			owed = true
			old = true
		else: # nobody answered, or somebody else's turn: word for word again
			owed = true
		if then:
			then.call())
## The island has another page than the one this was written over. Once it is read, and nothing is written over it: if it is one of this computer's own, whose
## answer never came, the two go on from there. Otherwise you are asked when you next come in.
func _look_again(then: Callable) -> void:
	var asked := visit
	busy = true
	net.ask("/book?id=" + str(sent.get("id", "")), HTTPClient.METHOD_GET, "", func(st, got):
		busy = false
		if asked == visit:
			var p = got.get("page")
			owed = true
			if st == 200 and p is Dictionary and p.get("who") == main.me.who and p.get("v") is float and p.v <= Purse.V and not got.get("turned", false) and _ours(fingerprint(p)) and not over:
				_agreed(int(got.rev), fingerprint(p))
			else:
				clash = true
				if net.on():
					main.toast("섬에 다른 기록이 있어요. 다음에 들어올 때 고를 수 있어요")
		if then:
			then.call())
## What keeps this computer and the island from having the same page; "" when nothing does. A game too old to write is settled when it is written down here.
func unsettled() -> String:
	if clash:
		return "clash"
	if old:
		return ""
	if elsewhere:
		return "elsewhere"
	if busy:
		return "busy"
	return "owed" if owed or under or sent or net.who != main.me.who or fingerprint(now()) != mark else ""
