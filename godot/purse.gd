class_name Purse extends RefCounted
## What each friend has: 범, a bag of 24 pockets, clothes of their own, the biggest of every fish. Only counting happens here,
## nothing is drawn; when the island has a server, the server keeps the same book.
const POCKETS := 24
const PILE := 20
const START := 1000
const FIRST := {top = 1800, bottom = 1600, shoes = 1200} # a friend's own first clothes, bought by another
const PALS := ["seungjun", "dowon", "gangjae", "minseo", "minjae", "jaemin", "hohyeon", "yuchan", "chaerin"]
var who := "seungjun"
var all := {}
var museum := {} # what stands in the museum: kind -> who brought the first
var cards := {n = 0, season = "", l = {}, f = {}}
var last := [] # the last thing sold, until you leave the shop: [pocket, 범]

static func fresh() -> Dictionary:
	return {beom = START, bag = [], own = [], best = {}, known = [], found = [0, []], yard = [], crops = [], dug = [0, []], bond = {}, post = {day = -1, box = []}, home = Homes.new_home(), arrive = 0, first = ""} # first: how they chose to look before the first boat, "" not yet, "plain" as they were, "done"
func mine() -> Dictionary:
	if not all.has(who):
		all[who] = fresh()
	return all[who]

# ---- bag. A pocket is {k, n, cm}: what, how many, the longest of them; and l, of more than one fish, how long each is, the longest first. 0 is one nobody has
# measured: of piles from before they were told apart only the longest is known. One that leaves is always the smallest, so what is said of the longest stays true.
static func lengths(q: Dictionary) -> Array:
	if q.get("l") is Array and q.l.size() == int(q.n):
		return q.l.duplicate()
	var l := [float(q.cm)]
	l.resize(int(q.n))
	return l.map(func(v): return v if v is float else 0.)
static func _pile(q: Dictionary, l: Array) -> void: # so many, and so long
	l.sort()
	l.reverse()
	q.n = l.size()
	q.cm = l[0] if l else 0.
	if l.size() > 1 and q.cm > 0.:
		q.l = l
	else:
		q.erase("l")
## The n smallest of a pocket; how long they are. The pocket goes when it is empty.
static func pull(bag: Array, q: Dictionary, n: int) -> Array:
	var l := lengths(q)
	var out := l.slice(l.size() - n)
	_pile(q, l.slice(0, l.size() - n))
	if q.n <= 0:
		bag.remove_at(bag.find_custom(func(o): return is_same(o, q)))
	return out
func room() -> bool:
	return mine().bag.size() < POCKETS
func add(k: String, cm: float) -> bool: # true when it is the biggest yet
	var m := mine()
	var more: bool = cm > float(m.best.get(k, 0.))
	if cm > 0.:
		m.best[k] = maxf(cm, m.best.get(k, 0.))
	for q in m.bag:
		if q.k == k and q.n < PILE:
			_pile(q, lengths(q) + [cm])
			return more
	m.bag.append({k = k, n = 1, cm = cm})
	return more
## Out of the water and in your hands: it is yours, and its length is on your page; whether it goes into the bag or back into the water is still to be said. One at most.
func land(k: String, cm: float) -> bool: # true when it is the biggest yet
	var m := mine()
	var more: bool = cm > float(m.best.get(k, 0.))
	m.best[k] = maxf(cm, m.best.get(k, 0.))
	m.held = {k = k, cm = cm}
	return more
## Found by yourself, for the page of things one meets (fish_page.gd): the day of the first. Not what was given, bought or grown.
func meet(k: String) -> void:
	if not k in Hall.TAKES or Fish.KINDS.has(k): # a fish has its length for that
		return
	var m := mine()
	if not m.has("met"):
		m.met = {}
	if not m.met.has(k):
		m.met[k] = day()
func held() -> Dictionary: # {k, cm}, or {}
	return mine().get("held", {})
func pocket() -> bool: # what is in your hands goes into the bag, if there is room
	var q := held()
	if q.is_empty() or not fits(q.k):
		return false
	lay(q.k, q.cm)
	mine().erase("held")
	return true
func let_go() -> bool: # back into the water. Nothing else changes by it
	return mine().erase("held")
## One back into the bag as it was; nothing is learnt by it.
func lay(k: String, cm: float) -> void:
	var best: Dictionary = mine().best.duplicate()
	add(k, cm)
	mine().best = best
static func worth(k: String) -> int:
	return int(Goods.about(k).sell)

## Room for n more of these, on their piles and in pockets of their own: all of them or none. `uses` is what goes in for them first, {kind: how many}.
func fits(k: String, n := 1, uses := {}) -> bool:
	var bag: Array = mine().bag
	if uses:
		bag = bag.duplicate(true)
		for u in uses:
			if not _use(bag, u, uses[u]):
				return false
	var left := maxi(0, POCKETS - bag.size()) * PILE
	for q in bag:
		if q.k == k:
			left += maxi(0, PILE - int(q.n))
	return left >= n
var long := 0. # how long the one was that was taken last
func take(i: int) -> String: # one out of a pocket, to give away
	var m := mine()
	if i < 0 or i >= m.bag.size():
		return ""
	var k: String = m.bag[i].k
	long = pull(m.bag, m.bag[i], 1)[0]
	return k
## Uses up n of a kind; "fish" is any fish, the cheapest first. All or nothing.
func use(k: String, n: int) -> bool:
	return _use(mine().bag, k, n)
static func _use(bag: Array, k: String, n: int) -> bool:
	var l: Array = bag.filter(func(q): return q.k == k or k == "fish" and Fish.cooks(q.k))
	if l.reduce(func(s, q): return s + q.n, 0) < n:
		return false
	l.sort_custom(func(a, b): return worth(a.k) < worth(b.k))
	for q in l:
		var t := mini(n, q.n)
		n -= t
		pull(bag, q, t)
	return true
func dug(d := day()) -> Array:
	var m := mine()
	if int(m.dug[0]) != d:
		m.dug = [d, []]
	return m.dug[1]
## Which of today's things you have already picked up.
func found(d := day()) -> Array:
	var m := mine()
	if int(m.found[0]) != d:
		m.found = [d, []]
	return m.found[1]

## Sells from one pocket; -1 when it is not there.
func sell(i: int, n: int) -> int:
	var m := mine()
	if i < 0 or i >= m.bag.size() or n < 1 or m.bag[i].n < n:
		return -1
	var q: Dictionary = m.bag[i]
	var got := worth(q.k) * n
	last = [{k = q.k, n = n, cm = 0.}, got]
	_pile(last[0], pull(m.bag, q, n))
	m.beom += got
	if not q.k in m.known:
		m.known.append(q.k)
	return got
func undo() -> bool:
	var m := mine()
	if last.is_empty() or m.beom < last[1]:
		return false
	var q: Dictionary = last[0]
	for p in m.bag:
		if p.k == q.k and p.n + q.n <= PILE:
			_pile(p, lengths(p) + lengths(q))
			m.beom -= last[1]
			last = []
			return true
	if not room():
		return false
	m.bag.append(q)
	m.beom -= last[1]
	last = []
	return true

# ---- clothes. "slot:id"; your own first clothes need no line.
func has(slot: String, id: String) -> bool:
	return id == who or id == "" or (slot + ":" + id) in mine().own or slot in Trinket.NAMES and (Trinket.free_(slot, id) or (slot + ":" + Trinket.kind(id)) in mine().own) or slot == "glasses" and id == "none" or slot in ["dye", "tips"] and Salon.ONLY.get(id) == who or slot in FIRST and Racks.sold(id) == "first"
static func price(slot: String, id: String) -> int:
	return Trinket.price(id) if slot in Trinket.NAMES else Brolly.price(id) if slot == "brolly" else Salon.price(slot) if Salon.PRICE.has(slot) else int(Figure.rail()[id].price) if Figure.rail().has(id) else FIRST[slot]
## Of these, what may be paid for at that counter today. Hair, umbrellas and the like are asked about where they are sold.
func sells(l: Dictionary, shop: String, d := day()) -> Dictionary:
	var o := {}
	for s in l:
		if has(s, l[s]) or not s in FIRST or Racks.may(l[s], shop, d) and Figure.rail().get(l[s], {slot = s}).slot == s:
			o[s] = l[s]
	return o
## Pays for everything in {slot: id} that is not yours yet, all or nothing. The 범 it cost, or -1; -2 when one of them is not sold there today.
func buy(l: Dictionary, shop := "clothes", d := day()) -> int:
	var m := mine()
	if sells(l, shop, d).size() < l.size():
		return -2
	var sum := cost(l)
	if sum > m.beom:
		return -1
	for s in l:
		if not has(s, l[s]):
			m.own.append(s + ":" + (Trinket.kind(l[s]) if s in Trinket.NAMES else l[s]))
	if l.keys().any(func(s): return Salon.PRICE.has(s)) and gift():
		m.first = "done"
	m.beom -= sum
	return sum
func cost(l: Dictionary) -> int:
	var sum := 0
	for s in l:
		if not has(s, l[s]):
			sum += 0 if Salon.PRICE.has(s) and gift() else price(s, l[s])
	return sum
## Whoever took the first boat just as they were has one sitting in Gwen's chair for nothing.
func gift() -> bool:
	return mine().get("first", "") == "plain"

## The island's day turns at five in the morning, in Seoul (kst.gd).
static var ahead: int: # days, for the checks alone
	get: return Kst.ahead
	set(v): Kst.ahead = v
static func day() -> int:
	return Kst.day()
static func season(month := 0) -> String:
	var m: int = month if month else Kst.date().month
	return "winter" if m in [11, 12, 1, 2, 3] else "summer" if m in [5, 6, 7, 8, 9] else "always"

# ---- keeping
const V := 1
var me := {} # who this computer belongs to and what they wear
var been := false # they have said who they are and gone in
var later := {} # of the whole book: what a newer game wrote and this one does not know. Each friend's own is in mine().later
var shut := "" # why nothing may be written now: "reading", "broken", "newer"
func clear() -> void:
	all = {}
	museum = {}
	cards = {n = 0, season = "", l = {}, f = {}}
	last = []
	me = {}
	been = false
	later = {}
func save(path: String) -> bool:
	var d := {v = V, been = been, me = me, all = all, museum = museum, cards = cards}
	if later:
		d.later = later
	return Shelf.write(path, d, sound)
## Friends do not all have the newest game on the same day, and a page goes from one computer to another. What this game does not
## know is not used, but it is kept under "later" and handed on, so that an older game never rubs out what a newer one wrote.
static func _beyond(raw: Dictionary, got: Dictionary) -> Dictionary: # of the page as it lay there, what did not come in
	var o := {}
	for k in raw:
		if str(k) == "later":
			continue
		if not got.has(k):
			o[k] = raw[k]
		elif raw[k] is Dictionary and got[k] is Dictionary:
			var more := _beyond(raw[k], got[k])
			if more:
				o[k] = more
	return o
static func _give(to: Dictionary, back: Dictionary) -> void: # it is tried again every time: perhaps this game knows it by now
	for k in back:
		if not to.has(k):
			to[k] = back[k]
		elif to[k] is Dictionary and back[k] is Dictionary:
			_give(to[k], back[k])
		elif to[k] is Array and back[k] is Array:
			to[k] = to[k] + back[k]
static func _lay(to: Dictionary, path: Array, q) -> void: # one thing out of a list
	for k in path.slice(0, -1):
		to = to.get_or_add(k, {})
	to.get_or_add(path[-1], []).append(q)
## Whether a page can be trusted. Only its shape: things and clothes that are no longer made are simply left out below.
static func sound(d) -> String:
	if not d is Dictionary or not (d.get("v", 1) is float or d.get("v", 1) is int):
		return "broken"
	if d.get("v", 1) > V:
		return "newer"
	if not d.get("all") is Dictionary or not d.get("me", {}) is Dictionary or not d.get("museum", {}) is Dictionary or not d.get("cards", {}) is Dictionary:
		return "broken"
	for w in d.all:
		var o = d.all[w]
		if not o is Dictionary or not (o.get("beom", 0) is float or o.get("beom", 0) is int):
			return "broken"
		for k in ["bag", "own", "known", "yard", "crops", "found", "dug"]:
			if not o.get(k, []) is Array:
				return "broken"
		for k in ["best", "home"]:
			if not o.get(k, {}) is Dictionary:
				return "broken"
	return "ok"
func open(path: String) -> String:
	var leaf := Shelf.read(path, sound)
	if leaf.state != "ok":
		return leaf.state
	var d: Dictionary = leaf.page
	if d.get("later") is Dictionary:
		_give(d, d.later)
	me = d.get("me", {})
	been = is_same(d.get("been"), true)
	if d.get("museum") is Dictionary:
		for k in d.museum:
			if not Goods.about(str(k)).is_empty() and d.museum[k] is String:
				museum[k] = d.museum[k]
	if d.get("cards") is Dictionary: # the standings at the card table
		cards.n = int(d.cards.get("n", 0))
		cards.season = str(d.cards.get("season", ""))
		for k in ["l", "f"]: # with residents, among friends
			if d.cards.get(k) is Dictionary:
				for w in d.cards[k]:
					if d.cards[k][w] is Array:
						cards[k][str(w)] = d.cards[k][w].map(func(q): return clampi(int(q), 0, 5)).slice(0, CardTable.BEST)
	for w in d.all:
		if not d.all[w] is Dictionary:
			continue
		var m := fresh()
		var o: Dictionary = d.all[w]
		if o.get("later") is Dictionary:
			_give(o, o.later)
		var aside := {}
		m.beom = maxi(0, int(o.get("beom", START)))
		for q in o.get("bag", []):
			if q is Dictionary and not Goods.about(str(q.get("k"))).is_empty() and m.bag.size() < POCKETS and int(q.get("n", 0)) > 0:
				m.bag.append({k = q.k, n = clampi(int(q.n), 1, PILE), cm = float(q.get("cm", 0.))})
				if q.get("l") is Array and q.l.size() == m.bag[-1].n and q.l.size() > 1 and q.l.all(func(v): return v is float or v is int) and float(q.l.max()) == m.bag[-1].cm:
					_pile(m.bag[-1], q.l.map(func(v): return float(v)))
			elif q is Dictionary and q.get("k") is String and int(q.get("n", 0)) > 0:
				_lay(aside, ["bag"], q)
		for k in o.get("own", []): # clothes that were renamed since then are left out
			var p := str(k).split(":")
			var n_: int = m.own.size()
			if p.size() == 2 and Salon.PRICE.has(p[0]) and Salon.known(p[0], p[1]) and Salon.allowed(w, p[1]):
				m.own.append(k)
			if p.size() == 2 and p[0] in Trinket.NAMES and Trinket.ok(p[0], p[1]):
				m.own.append(k)
			if p.size() == 2 and p[0] == "brolly" and Brolly.KINDS.has(p[1]):
				m.own.append(k)
			if p.size() == 2 and FIRST.has(p[0]) and (Figure.rail().has(p[1]) or p[1] in PALS):
				m.own.append(k)
			if m.own.size() == n_ and k is String:
				_lay(aside, ["own"], k)
		for k in o.get("best", {}):
			if Fish.KINDS.has(k):
				m.best[k] = float(o.best[k])
		var held_ = o.get("held")
		if held_ is Dictionary and Fish.KINDS.has(str(held_.get("k"))) and (held_.get("cm") is float or held_.get("cm") is int): # caught, and then the game was closed
			m.held = {k = str(held_.k), cm = float(held_.cm)}
		if o.get("met") is Dictionary:
			m.met = {}
			for k in o.met: # whatever it is: a kind that is not made here yet is kept as it was
				if k is String and (o.met[k] is float or o.met[k] is int):
					m.met[k] = int(o.met[k])
		for k in o.get("known", []):
			if not Goods.about(str(k)).is_empty():
				m.known.append(k)
			elif k is String:
				_lay(aside, ["known"], k)
		var f = o.get("found")
		if f is Array and f.size() == 2 and f[1] is Array:
			m.found = [int(f[0]), f[1].map(func(v): return int(v))]
		for q in o.get("yard", []): # where their things were left
			if q is Array and q.size() == 4 and Haul.KINDS.has(str(q[0])) and (q[1] is float or q[1] is int) and (q[2] is float or q[2] is int) and (q[3] is float or q[3] is int):
				m.yard.append([str(q[0]), float(q[1]), float(q[2]), float(q[3])])
			elif q is Array and q.size() >= 4 and q[0] is String and not Haul.KINDS.has(q[0]):
				_lay(aside, ["yard"], q)
		for q in o.get("crops", []):
			if q is Array and q.size() == 5 and Play.CROPS.has(str(q[0])) and m.crops.size() < Play.PLOTS and (q[1] is float or q[1] is int) and (q[2] is float or q[2] is int):
				m.crops.append([str(q[0]), float(q[1]), float(q[2]), int(q[3]), bool(q[4])])
			elif q is Array and q.size() >= 5 and q[0] is String:
				_lay(aside, ["crops"], q)
		m.first = str(o.get("first", "")) if o.get("first") in ["plain", "done"] else ""
		m.arrive = clampi(int(o.arrive), 0, 4) if o.get("arrive") is float or o.get("arrive") is int else 3 if been else 0 # who was here before there was a boat has long arrived
		m.bond = Bond.clean(o.get("bond"))
		m.post = Bond.clean_post(o.get("post"))
		if o.get("post") is Dictionary and o.post.get("box") is Array:
			for q in o.post.box: # a letter from somebody who has not come here yet
				if q is Dictionary and q.get("w") is String and not Cast.has(q.w):
					_lay(aside, ["post", "box"], q)
		if o.get("yodongi") is Dictionary: # 민재's: that they have met, and who has said what about it
			var was: Dictionary = o.yodongi
			m.yodongi = {v = 1, met = is_same(was.get("met"), true), talk = {}, doors = int(was.doors) if was.get("doors") is float or was.get("doors") is int else 0}
			if was.get("talk") is Dictionary:
				for k in was.talk:
					if Ride.WORDS.has(str(k)) and was.talk[k] is Dictionary:
						var r := {met = is_same(was.talk[k].get("met"), true)}
						for q in ["line", "signal", "spot", "door"]:
							if was.talk[k].get(q) is float or was.talk[k].get(q) is int:
								r[q] = int(was.talk[k][q])
						m.yodongi.talk[str(k)] = r
		var y = o.get("home")
		if y is Dictionary: # what is no longer made is left out; there is always the first bed
			m.home.size = clampi(int(y.get("size", 0)), 0, 2)
			m.home.up = bool(y.get("up", false))
			if y.get("box") is Dictionary:
				for k in y.box:
					if Haul.KINDS.has(str(k)) and int(y.box[k]) > 0:
						m.home.box[str(k)] = int(y.box[k]) # however many: nothing that was bought is thrown away here
			if y.get("put") is Array:
				m.home.put = []
				for q in y.put:
					if q is Array and q.size() == 5 and Haul.KINDS.has(str(q[0])) and q.slice(1).all(func(v): return v is float or v is int):
						m.home.put.append([str(q[0]), int(q[1]), float(q[2]), float(q[3]), float(q[4])])
					elif q is Array and q.size() >= 5 and q[0] is String and not Haul.KINDS.has(q[0]):
						_lay(aside, ["home", "put"], q)
			for q in Homes.LOOKS:
				var got = y.own.get(q) if y.get("own") is Dictionary else null
				if got is Array:
					m.home.own[q] = Homes.LOOKS[q].keys().filter(func(k): return k in got)
					for k in got:
						if k is String and not Homes.LOOKS[q].has(k):
							_lay(aside, ["home", "own", q], k)
				var on := str(y.look.get(q, "")) if y.get("look") is Dictionary else ""
				m.home.look[q] = on if on in m.home.own[q] else ""
		var e = o.get("dug")
		if e is Array and e.size() == 2 and e[1] is Array:
			m.dug = [int(e[0]), e[1].map(func(v): return int(v))]
		for k in ["feast", "deeds"]: # whose candle was lit in which year; what was done together, and with whom
			var kept := (Feast.clean(o.get(k)) if k == "feast" else Shared.clean(o.get(k)))
			if kept:
				m[k] = kept
		if Knack.on: # on trial; when it is off, what was written is carried along unread (_beyond)
			var knack_ := Knack.clean(o.get("knack"))
			if knack_:
				m.knack = knack_
		var lent_ := Meal.clean(o.get("lent")) # laid by for a dish with others, and not yet settled (meal.gd)
		if lent_:
			m.lent = lent_
		var gift_ := Hall.clean(o.get("gift")) # given to the museum, and the island has not yet said what became of it (hall.gd)
		if gift_:
			m.gift = gift_
		var snaps_ := Snap.clean(o.get("snaps")) # with the neighbours (snap.gd)
		if snaps_:
			m.snaps = snaps_
		if o.get("frames") is Dictionary: # a camera, and what hangs on the walls at home (frames.gd)
			m.frames = Frames.clean(o.frames)
		if o.get("hush") is Array: # notes in the hall that this friend does not want to see (album.gd)
			m.hush = o.hush.filter(func(q): return q is String).slice(-60)
		if o.get("tab") is float or o.get("tab") is int: # to which line of the island this page has come, and what is on its way to a friend (parcel.gd)
			m.tab = int(o.tab)
		var out_ := Parcel.clean(o.get("out"))
		if out_:
			m.out = out_
		if Parcel.things(o.get("wait")):
			m.wait = Parcel.things(o.wait)
		var kept_ := Letters.clean(o.get("fold")) # what was written and what came, in December
		if kept_:
			m.fold = kept_
		if o.get("gifts") is Dictionary: # from the neighbours: what was done, when it was put off, who has seen it on (presents.gd)
			m.gifts = Presents.clean(o.gifts)
		if o.get("errand") is Dictionary: # what the neighbours asked of you (errand.gd)
			m.errand = Errand.clean(o.errand)
		var away_ := Welcome.clean(o.get("away")) # when you last walked about (welcome.gd)
		if away_:
			m.away = away_
		if o.get("farm") is Dictionary: # the small field, its compost and the odd ones (field.gd)
			m.farm = Field.clean(o.farm)
		var rooms_ := RoomLooks.clean(o.get("rooms")) # how your rooms stood (room_looks.gd)
		if rooms_:
			m.rooms = rooms_
		if o.get("paint") is Dictionary: # what your home is painted with (paint.gd)
			m.paint = Paint.clean(o.paint)
		if o.get("trim") is Dictionary: # what 그웬 has sewn on (stitch.gd)
			m.trim = Stitch.clean(o.trim)
		var town_ := _town(o.get("town")) # what you saw between the residents, and, played alone, all that has been
		if town_:
			m.town = town_
		var life_ := Hush.clean(o.get("life")) # played alone: what has come of their own doings (hush.gd)
		if life_:
			m.life = life_
		var stamps_ := Stamps.clean(o.get("stamps")) # what you have done on the island, as the notebook noticed it (stamps.gd)
		if stamps_:
			m.stamps = stamps_
		var more := _beyond(o, m)
		_give(more, aside)
		if more:
			m.later = more
		all[w] = m
	later = _beyond(d, {v = 1, been = 1, me = 1, all = 1, museum = museum, cards = 1})
	return "ok"
static func _town(o) -> Dictionary:
	if not o is Dictionary or o.is_empty():
		return {}
	var q := {}
	if o.has("r"):
		q = Town.clean(o)
	for k in ["saw", "helped"]:
		if o.get(k) is Dictionary:
			q[k] = {}
			for i in o[k]:
				if o[k][i] is float or o[k][i] is int:
					q[k][str(i)] = int(o[k][i])
	var w = o.get("wait")
	if w is Dictionary and w.get("id") is String and ["r", "day"].all(func(k): return w.get(k) is float or w.get(k) is int) and ["saw", "helped"].all(func(k): return w.get(k) is bool):
		q.wait = {id = w.id, r = int(w.r), day = int(w.day), saw = w.saw, helped = w.helped} # seen, and the island has not said yet that it was so
	return q
## The only friend anything has ever happened to, or "".
func only() -> String:
	var l := all.keys().filter(touched)
	return l[0] if l.size() == 1 else ""
## Leaves that were laid in the book and never written on: which of them there are depends only on what the game has looked at. (Of those every page has,
## none: they are always there.)
static func empty(o: Dictionary) -> Array:
	var always := fresh()
	var bare := {errand = Errand.blank(), farm = Field.blank(), gifts = Presents.blank()}
	return o.keys().filter(func(k): return not always.has(k) and o[k] is Dictionary and (o[k].is_empty() or bare.has(k) and _same(o[k], bare[k])))
static func _same(a, b) -> bool: # 3 and 3.0 are one number, as in a page that has been written down
	return JSON.stringify(JSON.parse_string(JSON.stringify(a, "", true)), "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(b, "", true)), "", true)
## Whether anything has ever happened to them.
func touched(w: String) -> bool:
	if not all.has(w):
		return false
	var o: Dictionary = all[w].duplicate()
	var new_ := fresh()
	o.merge({found = [0, o.found[1]], dug = [0, o.dug[1]], post = new_.post}, true) # what day it was looked at is nothing yet
	o.erase("away")
	for k in Purse.empty(o):
		o.erase(k)
	return JSON.stringify(o) != JSON.stringify(new_)

## 12,300
static func num(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "," + s.right(3) + o
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + o
