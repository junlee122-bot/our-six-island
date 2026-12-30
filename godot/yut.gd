class_name Yut extends RefCounted
## The rules of 윷놀이, without a picture of anything. Two sides, some men each; whoever has them all round first.
## Marks: 0 is where one starts and ends, 1-19 the edge against the clock, 20-23 from the far right corner across, 24-27 from the far left, 28 the middle.
const NAMES := {-1: "빽도", 1: "도", 2: "개", 3: "걸", 4: "윷", 5: "모"}
const FLAT := .55 # a stick of wood lies on its back a little more often than on its belly
## The four ways round. A man who STOPS on a corner takes the short way from there.
const WAYS := {
	o = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 0],
	a = [1, 2, 3, 4, 5, 20, 21, 28, 22, 23, 15, 16, 17, 18, 19, 0],
	b = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 24, 25, 28, 26, 27, 0],
	c = [1, 2, 3, 4, 5, 20, 21, 28, 26, 27, 0]}
const HOME := -1
const DONE := 99

static func fresh(n := 4) -> Dictionary:
	return {men = [_men(n), _men(n)], turn = 0, due = 1, has = [], won = -1, last = {}, moves = 0}
static func _men(n: int) -> Array:
	return range(n).map(func(_i): return {w = "o", i = HOME})
## Which sticks lie flat: [true, ...] four, the first one is the marked one.
static func sticks(r: RandomNumberGenerator) -> Array:
	return range(4).map(func(_i): return r.randf() < FLAT)
static func worth(s: Array) -> int:
	var n := s.count(true)
	return 5 if n == 0 else -1 if n == 1 and s[0] else n
static func at(m: Dictionary) -> int: # the mark a man stands on, HOME or DONE
	return m.i if m.i in [HOME, DONE] else WAYS[m.w][m.i]
## How far he still has to go; at home the whole way.
static func left(m: Dictionary) -> int:
	if m.i == DONE:
		return 0
	var q := _turned(m)
	return WAYS[q.w].size() - q.i
static func _turned(m: Dictionary) -> Dictionary: # where he would go on from here
	match at(m):
		5: return {w = "a", i = 4}
		10: return {w = "b", i = 9}
		28: return {w = "c", i = 7}
	return m
## Where he comes to stand, or {} when he cannot go.
static func go(m: Dictionary, n: int) -> Dictionary:
	if m.i == DONE or m.i == HOME and n < 0:
		return {}
	if n < 0:
		return {w = "o", i = WAYS.o.size() - 1} if m.i == 0 else {w = m.w, i = m.i - 1} # one step back from the first mark is the last one
	var q := _turned(m)
	var i: int = q.i + n
	return {w = q.w, i = DONE if i >= WAYS[q.w].size() else i}

## Throws once for whoever's turn it is.
static func throw(g: Dictionary, s: Array) -> int:
	var n := worth(s)
	g.due -= 1
	g.has.append(n)
	if n >= 4:
		g.due += 1
	g.last = {n = n}
	_pass(g)
	return n
## Everything that can be done now: [{k: which throw, m: which man, to, took: how many of theirs, on: how many of ours}]
static func options(g: Dictionary) -> Array:
	var l := []
	if g.won >= 0 or g.due > 0:
		return l
	var mine: Array = g.men[g.turn]
	for k in g.has.size():
		if g.has.find(g.has[k]) < k: # the same throw twice is one choice
			continue
		var seen := []
		for m in mine.size():
			var here := at(mine[m])
			if here in seen:
				continue
			seen.append(here)
			var to := go(mine[m], g.has[k])
			if to.is_empty():
				continue
			var mark := at(to)
			l.append({k = k, n = g.has[k], m = m, from = here, to = to, mark = mark, took = 0 if mark == DONE else g.men[1 - g.turn].filter(func(q): return at(q) == mark).size(), on = 0 if mark == DONE else mine.filter(func(q): return at(q) == mark and mark != here).size()})
	return l
static func move(g: Dictionary, o: Dictionary) -> void:
	var mine: Array = g.men[g.turn]
	for q in mine: # those who stand together go together
		if at(q) == o.from and (o.from != HOME or is_same(q, mine[o.m])):
			q.merge(o.to, true)
	g.has.remove_at(o.k)
	g.moves += 1
	if o.took:
		for q in g.men[1 - g.turn]:
			if at(q) == o.mark:
				q.merge({w = "o", i = HOME}, true)
		g.due += 1
	for q in mine: # and one way from now on
		if o.mark != DONE and at(q) == o.mark:
			q.merge(o.to, true)
	g.last = {n = o.n, took = o.took, on = o.on, out = o.mark == DONE}
	if mine.all(func(q): return q.i == DONE):
		g.won = g.turn
		g.due = 0
		g.has = []
		return
	_pass(g)
## Nothing left to throw and nothing that can be moved: the other side.
static func _pass(g: Dictionary) -> void:
	if g.due <= 0 and g.won < 0 and options(g).is_empty():
		g.has = []
		g.turn = 1 - g.turn
		g.due = 1
		g.passed = true

## How good a move looks to somebody who has played for years: she counts what everybody can see and nothing else.
static func value(g: Dictionary, o: Dictionary) -> float:
	var mine: Array = g.men[g.turn]
	var theirs: Array = g.men[1 - g.turn]
	var with_: int = mine.filter(func(q): return at(q) == o.from).size() if o.from != HOME else 1
	var v := float(left(mine[o.m]) - left(o.to if o.mark != DONE else {w = "o", i = DONE})) * with_
	if o.mark == DONE:
		return v + 6. * with_
	for q in theirs:
		if at(q) == o.mark:
			v += 9. + (20. - left(q)) * .9
	v += 2.6 * o.on
	v -= risk(theirs, o.mark) * (4. + (20. - left(o.to)) * .55) * (with_ + o.on)
	if o.from != HOME:
		v += risk(theirs, o.from) * (3. + (20. - left(mine[o.m])) * .5) * with_
	return v
const ODDS := {1: .15, 2: .368, 3: .299, 4: .092, 5: .041, -1: .05}
static func risk(theirs: Array, mark: int) -> float: # how likely one throw is to land them here
	var p := 0.
	for n in ODDS:
		if theirs.any(func(q): return not go(q, n).is_empty() and at(go(q, n)) == mark):
			p += ODDS[n]
	return p
static func best(g: Dictionary, r: RandomNumberGenerator = null, wobble := 0.) -> Dictionary:
	var top := {}
	var v := -INF
	for o in options(g):
		var q := value(g, o) + (r.randfn(0., wobble) if r and wobble else 0.)
		if q > v:
			v = q
			top = o
	return top
