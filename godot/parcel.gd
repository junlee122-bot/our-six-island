class_name Parcel extends RefCounted
## From friend to friend: a thing in an envelope, and things and 범 changed hands for hands (moshi-server/src/parcel.ts).
## What you give away is out of the bag before anybody is asked: it lies as `out` on your own page, one at a time, and the island is asked once that page is there.
## What the island then settles comes as numbered lines, so much out and so much in. `tab` on your page is the last of them that was done; each is done once, in its order, and
## written down together with what it changed. So an older page of yours, from another computer, is brought up to date by the lines it has not seen.
const AGAIN := 4.
const IDLE := 120. # as the island counts it
signal changed
var main: Node3D
var now := {"no": 0, "in": [], "out": [], "swap": {}} # as the island sees it
var heard := false
var busy := false
var t := 99.
var still := 0. # since anybody last moved anything at the table
var warned := false
var yes := "" # what the island has my yes to
var told := {} # envelopes that were spoken of already
var mine_back := {} # those fetched back with my own hand
var news: Array[String] = [] # to be said when there is a moment for it

func _init(m: Node3D) -> void:
	main = m
func up() -> bool: # whether anything can be asked now
	return heard and main.net.on()
func m() -> Dictionary:
	return main.purse.mine()
func tab() -> int:
	return int(m().get("tab", 0))
func out() -> Dictionary: # {id, t = "gift", to, i = [k, n, [cm]]} or {id = "<swap>.<rev>", t = "swap", i = [[k, n, [cm]]], b}
	return m().get("out", {})
func calls() -> bool: # something wants looking at
	return now["in"].size() > 0 or not now.swap.is_empty() or now.out.any(func(q): return q.get("back"))
func wait() -> Array: # yours, and the bag was full
	return m().get("wait", [])
func here(w: String) -> bool:
	return main.net.mates.has(w)
static func tag(what: String) -> String:
	return "%s-%x-%x" % [what, int(Time.get_unix_time_from_system() * 1000.), randi()]
static func thing(q) -> Array: # of any kind, also of one this game does not know yet
	if not q is Array or q.size() < 2 or not q[0] is String or not Shared._whole(q[1]) or absi(int(q[1])) < 1 or absi(int(q[1])) > Purse.PILE:
		return []
	var l: Array = q[2] if q.size() > 2 and q[2] is Array and q[2].all(func(v): return v is float or v is int) else []
	return [q[0], int(q[1]), l.map(func(v): return float(v)) if l.size() == absi(int(q[1])) else []]
static func things(l) -> Array:
	return l.map(thing).filter(func(q): return q) if l is Array else []
static func clean(o) -> Dictionary:
	if not o is Dictionary or not o.get("id") is String:
		return {}
	if o.get("t") == "gift" and o.get("to") is String and thing(o.get("i")):
		return {id = o.id, t = "gift", to = o.to, i = thing(o.i)}
	if o.get("t") == "swap" and Shared._whole(o.get("b")) and o.b >= 0:
		return {id = o.id, t = "swap", i = things(o.get("i")), b = int(o.b)}
	return {}
static func names(l: Array, b := 0) -> String:
	var s := l.map(func(q): return label(q))
	if b:
		s.append("%s범" % Purse.num(b))
	return ", ".join(s)
static func called(k: String) -> String:
	return Goods.about(k).get("name", "새로 나온 것")
static func label(q: Array) -> String:
	var n := absi(int(q[1]))
	return called(q[0]) + (" %d%s" % [n, "마리" if Goods.is_fish(q[0]) else "개"] if n > 1 or not Goods.is_fish(q[0]) else " 한 마리")

# ---- in and out of the bag
## So many of a kind, out of however many pockets, the small ones first. [] when there are not so many.
func _out(k: String, n: int) -> Array:
	var bag: Array = m().bag
	if bag.reduce(func(s, q): return s + (q.n if q.k == k else 0), 0) < n:
		return []
	var l := []
	for i in range(bag.size() - 1, -1, -1):
		if l.size() < n and i < bag.size() and bag[i].k == k:
			l.append_array(Purse.pull(bag, bag[i], mini(n - l.size(), int(bag[i].n))))
	return [k, n, l if l.any(func(v): return v > 0.) else []]
func _in(q: Array) -> void:
	var lies := 0
	for i in int(q[1]):
		var cm: float = q[2][i] if q[2] else 0.
		if Goods.about(q[0]).is_empty() or not main.purse.fits(q[0]):
			lies += 1
			var l := wait()
			if l and l[-1][0] == q[0] and l[-1][1] < Purse.PILE and (l[-1][2].is_empty() == q[2].is_empty()):
				l[-1][1] += 1
				if q[2]:
					l[-1][2].append(cm)
			else:
				l.append([q[0], 1, [cm] if q[2] else []])
			m().wait = l
		else:
			main.purse.lay(q[0], cm)
	if lies:
		news.append("가방이 꽉 찼어요. %s 자리가 나면 들어와요" % Talk.topic(called(q[0])))
## It is gone by a line of the island, whatever this page thought.
func _lose(k: String, n: int) -> void:
	var bag: Array = m().bag
	for l: Array in [bag, wait()]:
		for i in range(l.size() - 1, -1, -1):
			if n <= 0:
				return
			if l is Array and i < l.size():
				if l == bag and l[i].k == k:
					var c_ := mini(n, int(l[i].n))
					n -= c_
					Purse.pull(bag, l[i], c_)
				elif l != bag and l[i][0] == k:
					var c_ := mini(n, int(l[i][1]))
					n -= c_
					l[i][1] -= c_
					l[i][2] = l[i][2].slice(c_)
					if l[i][1] <= 0:
						l.remove_at(i)
	if n > 0 and main.purse.held().get("k") == k:
		m().erase("held")
func _unpack() -> void:
	var l := wait()
	if l.is_empty() or not l.any(func(q): return not Goods.about(q[0]).is_empty() and main.purse.fits(q[0])):
		return
	m().erase("wait")
	var was := news.size()
	var came := []
	for q in l:
		var had: int = main.play.have(q[0])
		_in(q)
		var n: int = main.play.have(q[0]) - had
		if n:
			came.append([q[0], n])
	news.resize(was)
	main.hud.gain("+ " + names(came))
	main.keep()
	changed.emit()
func _back() -> void: # nobody has it: it is in the bag again
	var o := out()
	if o.is_empty():
		return
	m().erase("out")
	for q in [o.i] if o.t == "gift" else o.i:
		_in(q)
	m().beom += int(o.get("b", 0))
	main.keep()
	changed.emit()

# ---- what the island says
## Its lines, each once and in their order.
func lines(l) -> void:
	if not l is Array:
		return
	var did := false
	l = l.filter(func(r): return r is Dictionary and Shared._whole(r.get("no")) and r.get("id") is String and r.get("i") is Array and Shared._whole(r.get("b")))
	l.sort_custom(func(a, b): return a.no < b.no)
	for r in l:
		if int(r.no) <= tab():
			continue
		did = true
		var o := out()
		var laid: bool = o.get("id") == r.id # what goes has gone into it long ago
		var gift: Dictionary = main.hall.gift()
		for q in things(r.i):
			if q[1] > 0:
				_in(q)
			elif laid:
				pass
			elif gift.get("id") == r.id: # for the museum, and it stands there
				gift.l = gift.l.filter(func(g): return g[0] != q[0])
			else:
				_lose(q[0], -q[1])
		if r.b > 0 or not laid:
			m().beom = maxi(0, int(m().beom) + int(r.b))
		if laid:
			if o.t == "swap":
				news.append("잘 바꿨어요. 받은 것: " + names(things(r.i).filter(func(q): return q[1] > 0), maxi(0, int(r.b))))
				main.hud.gain("맞바꾸기 완료")
			m().erase("out")
			yes = ""
		m().tab = int(r.no)
	if did:
		main.keep()
		changed.emit()
func hear(o) -> void:
	heard = o is Dictionary and Shared._whole(o.get("no"))
	if not heard:
		now = {"no": 0, "in": [], "out": [], "swap": {}}
		changed.emit()
		return
	var was := now
	var box := func(l) -> Array: return l.filter(func(q): return q is Dictionary and q.get("id") is String and thing(q.get("i"))).map(func(q): q.i = thing(q.i); return q) if l is Array else []
	now = {"no": int(o.no), "in": box.call(o.get("in")), "out": box.call(o.get("out")), "swap": _table(o.get("swap"))}
	for q in now["in"]:
		if not told.has(q.id):
			told[q.id] = true
			news.append("%s 봉투를 하나 맡겨 뒀어요. 가방의 '봉투'에서 열어 봐요" % Talk.subject(main.NAMES.get(q.who, "친구")))
	for q in now.out:
		if q.get("back") and not told.has(q.id + "/back"):
			told[q.id + "/back"] = true
			news.append("%s 마음만 받았어요. 봉투가 돌아와 있어요" % Talk.subject(main.NAMES.get(q.to, "친구")))
	for q in was.out:
		if not q.get("back") and not now.out.any(func(x): return x.id == q.id) and not mine_back.has(q.id):
			news.append("%s 봉투를 열었어요" % Talk.subject(main.NAMES.get(q.to, "친구")))
	var a: Dictionary = was.swap
	var b: Dictionary = now.swap
	if a.get("rev") != b.get("rev") or a.get("yes") != b.get("yes") or a.get("id") != b.get("id"):
		still = 0.
		warned = false
	if b and a.get("id") != b.id and not b.first and not told.has(b.id):
		told[b.id] = true
		news.append("%s 맞바꾸자고 해요. 곁에서 E를 누르면 펼쳐져요" % Talk.subject(main.NAMES.get(b.with, "친구")))
	if a and a.get("id") == b.get("id") and a.rev != b.rev and a.yes:
		news.append("올려 둔 것이 바뀌었어요. 둘 다 다시 봐 줘요")
	if a and b.is_empty() and out().get("id", "") != "%s.%d" % [a.id, a.rev] and tab() >= now.no:
		news.append("맞바꾸기를 접었어요. 내 것은 그대로예요")
	t = AGAIN
	changed.emit()
func _table(o) -> Dictionary:
	if not o is Dictionary or not o.get("id") is String or not Shared._whole(o.get("rev")) or not o.get("with") in main.FRIENDS or not o.get("yes") is Array or not ["mine", "theirs"].all(func(k): return o.get(k) is Dictionary and Shared._whole(o[k].get("b"))):
		return {}
	var s := {id = o.id, rev = int(o.rev), with = o.with, yes = o.yes, first = o.get("mineFirst") == true}
	for k in ["mine", "theirs"]:
		s[k] = {i = things(o[k].get("i")), b = int(o[k].b)}
	return s
func ask(q: Dictionary, then := Callable()) -> void: # then(why): "" it is so; "far" nobody answered
	q.tab = tab()
	busy = true
	main.net.ask("/parcel", HTTPClient.METHOD_POST, JSON.stringify(q), func(st, o):
		busy = false
		if st in [200, 409]:
			lines(o.get("lines"))
			if o.get("parcel") is Dictionary and main.net.newer(o, "parcel"):
				hear(o.parcel)
		if then:
			then.call("" if st == 200 else str(o.get("error", "far")) if st == 409 else "far")
		changed.emit())
const WHY := {"not here yet": "그 친구는 아직 섬에 온 적이 없어요", "too many": "맡겨 둔 봉투가 열 통이에요. 친구들이 열어 보면 또 보낼 수 있어요", "enough for them": "그 친구에게 맡긴 봉투가 벌써 세 통이에요",
	"gone back": "이 봉투는 돌아갔어요", "taken": "벌써 열어 봤어요", "not here": "지금은 섬에 없어요", "you are at one": "지금 펼쳐 둔 맞바꾸기가 있어요", "they are at one": "다른 친구와 바꾸는 중이에요", "shut": "맞바꾸기를 접었어요",
	"changed": "그새 올려 둔 것이 바뀌었어요. 다시 봐 줘요", "only one of you pays": "범은 한쪽만 낼 수 있어요", "nothing for nothing": "서로 하나씩은 올려야 바꿀 수 있어요", "far": "섬 장부에 닿지 않아요. 이어지면 다시 해 봐요"}
func why(s: String) -> void:
	if s:
		main.toast(WHY.get(s, "지금은 안 돼요. 내 것은 그대로예요"))

# ---- what you do
## Why nothing can be sent now, or "".
func shut() -> String:
	return "섬에 이어져 있을 때 보낼 수 있어요" if not up() else "먼저 맡긴 것을 적고 있어요. 잠깐만요" if out() else ""
func send(to: String, k: String, n: int) -> bool:
	if shut() or to == main.me.who or not to in main.FRIENDS or n < 1 or n > Purse.PILE:
		why("" if shut() == "" else "far")
		return false
	var i := _out(k, n)
	if i.is_empty():
		return false
	m().out = {id = tag("gift"), t = "gift", to = to, i = i}
	main.purse.last = [] # what was sold before cannot be asked back over this
	main.keep()
	t = AGAIN
	changed.emit()
	return true
func take(id: String) -> void:
	var q = now["in"].filter(func(x): return x.id == id)
	if q.is_empty() or busy:
		return
	if Goods.about(q[0].i[0]).is_empty():
		main.toast("새 판을 받으면 열어 볼 수 있어요. 봉투는 그대로 둘게요")
	elif not main.purse.fits(q[0].i[0], q[0].i[1]):
		main.toast("가방에 자리가 모자라요. 봉투는 그대로 둘게요")
	else:
		var i: Array = q[0].i
		ask({op = "take", id = id}, func(w):
			why(w)
			if w == "":
				main.hud.gain("+ " + label(i))
				main.P.fig.smile = 2.)
func refuse(id: String) -> void:
	if not busy:
		ask({op = "refuse", id = id}, why)
func home(id: String) -> void:
	if not busy:
		mine_back[id] = true
		ask({op = "home", id = id}, why)
func begin(to: String) -> void:
	if not busy and not shut():
		ask({op = "begin", id = tag("swap"), to = to}, why)
func lay(i: Array, b: int) -> void: # what you would give
	var s: Dictionary = now.swap
	if s and not busy and out().is_empty():
		ask({op = "lay", id = s.id, rev = s.rev, give = {i = i.map(func(q): return [q[0], q[1], []]), b = b}}, why)
## Why you cannot say yes, or "".
func cannot() -> String:
	var s: Dictionary = now.swap
	if s.is_empty() or not up():
		return "섬 장부에 닿지 않아요"
	if (s.mine.i.is_empty() and s.mine.b == 0) or (s.theirs.i.is_empty() and s.theirs.b == 0):
		return "서로 하나씩은 올려야 해요"
	if out():
		return "" if out().id == _name(s) else "먼저 맡긴 것을 적고 있어요"
	if s.mine.b > m().beom:
		return "범이 모자라요"
	for q in s.mine.i:
		if main.play.have(q[0]) < q[1]:
			return "%s 모자라요" % Talk.subject(called(q[0]))
	if s.theirs.i.any(func(q): return Goods.about(q[0]).is_empty()):
		return "새 판을 받아야 알 수 있는 물건이 있어요"
	var bag: Array = m().bag.duplicate(true) # as it will be
	for q in s.mine.i:
		Purse._use(bag, q[0], q[1])
	var left := (Purse.POCKETS - bag.size()) * Purse.PILE
	for q in s.theirs.i:
		var n: int = q[1]
		for p in bag:
			if p.k == q[0]:
				n -= Purse.PILE - int(p.n)
		left -= ceili(maxi(0, n) / float(Purse.PILE)) * Purse.PILE
	return "가방에 자리가 모자라요" if left < 0 else ""
static func _name(s: Dictionary) -> String:
	return "%s.%d" % [s.id, s.rev]
func agree() -> void:
	var s: Dictionary = now.swap
	if cannot() or out() or busy:
		if cannot():
			main.toast(cannot())
		return
	var l: Array = s.mine.i.map(func(q): return _out(q[0], q[1]))
	m().beom -= s.mine.b
	m().out = {id = _name(s), t = "swap", i = l, b = s.mine.b}
	main.purse.last = []
	yes = ""
	main.keep()
	t = AGAIN
	changed.emit()
## Takes the yes back, or folds the whole of it up.
func no(leave: bool) -> void:
	var s: Dictionary = now.swap
	if busy or s.is_empty():
		return
	ask({op = "leave" if leave else "no", id = s.id, rev = s.rev}, func(w):
		if w == "" and out().get("id") == _name(s):
			_back()
		why(w if w != "done" else ""))

# ---- from moment to moment
func step(dt: float) -> void:
	t += dt
	still += dt
	if news and not main.talking and not main.sea.on and not main.title.visible and main.toast_t <= 0.:
		main.toast(news.pop_front())
	if t < AGAIN or busy or main.title.visible:
		return
	t = 0.
	_unpack()
	if not up():
		return
	var s: Dictionary = now.swap
	if s and still > IDLE - 20. and not warned:
		warned = true
		main.toast("20초쯤 뒤면 맞바꾸기를 접어요")
	var o := out()
	if now.no > tab():
		ask({op = "look"})
	elif o.get("t") == "gift":
		_page(o, func(): ask({op = "send", id = o.id}, func(w):
			if w == "":
				main.toast("%s 맡겨 뒀어요. 열어 보면 알려 줄게요" % Talk.object(label(o.i)))
			elif not w in ["far", "wait"] and out().get("id") == o.id:
				_back()
				why(w)))
	elif o.get("t") == "swap":
		var id: String = o.id.get_slice(".", 0)
		var rev := int(o.id.get_slice(".", 1))
		if s and s.id == id and s.rev == rev:
			if yes != o.id:
				_page(o, func(): ask({op = "yes", id = id, rev = rev}, func(w):
					if w == "":
						yes = o.id
					else:
						t = AGAIN))
		else: # it was changed or folded up: whether mine still counts for anything, only the island knows
			ask({op = "no", id = id, rev = rev}, func(w):
				if w == "" and out().get("id") == o.id:
					_back())
## The island reads it on my page, so the page goes first.
func _page(o: Dictionary, then: Callable) -> void:
	busy = true
	main.net.page.flush(func():
		busy = false
		if up() and out().get("id") == o.id:
			then.call())
