extends SceneTree
## 윷놀이: the ways round the board, taking, riding together, throwing again, going out; four hundred whole games; then a game at the mat.
##   godot --headless --path godot --script check_yut.gd
var bad := 0
var asked := 0
func ok(what: String, yes: bool, show := false) -> void:
	asked += 1
	bad += int(not yes)
	if show or not yes:
		print("  ok   " if yes else "PROBLEM ", what)
func man(w: String, mark: int) -> Dictionary:
	return {w = w, i = mark if mark in [Yut.HOME, Yut.DONE] else Yut.WAYS[w].find(mark)}
func board(mine: Array, theirs: Array, has: Array) -> Dictionary:
	var g := Yut.fresh(mine.size())
	g.men = [mine, theirs]
	g.has = has
	g.due = 0
	return g
func lands(m: Dictionary, n: int) -> int:
	return Yut.at(Yut.go(m, n))
func _init() -> void:
	rules()
	games()
	_mat.call_deferred()
func rules() -> void:
	var home := man("o", Yut.HOME)
	ok("out of the house", lands(home, 1) == 1 and lands(home, 5) == 5 and Yut.go(home, -1).is_empty())
	ok("past a corner the long way, from it the short way", lands(man("o", 4), 3) == 7 and lands(man("o", 5), 1) == 20 and lands(man("o", 9), 2) == 11 and lands(man("o", 10), 2) == 25)
	ok("across the middle straight on, from it homeward", lands(man("a", 21), 2) == 22 and lands(man("a", 28), 1) == 26 and lands(man("b", 25), 2) == 26 and lands(man("b", 28), 3) == 0)
	ok("the short way comes out at the near left corner", lands(man("a", 23), 1) == 15 and lands(man("a", 23), 3) == 17)
	ok("on the last mark one is not out yet, one more step and one is", lands(man("o", 19), 1) == 0 and Yut.go(man("o", 19), 2).i == Yut.DONE and Yut.go(man("o", 0), 1).i == Yut.DONE)
	ok("a step back", lands(man("o", 1), -1) == 0 and lands(man("o", 6), -1) == 5 and lands(man("a", 20), -1) == 5 and lands(man("b", 24), -1) == 10 and lands(man("c", 26), -1) == 28)
	ok("what the sticks say", Yut.worth([true, false, false, false]) == -1 and Yut.worth([false, true, false, false]) == 1 and Yut.worth([true, true, false, false]) == 2 and Yut.worth([true, true, true, true]) == 4 and Yut.worth([false, false, false, false]) == 5)
	var g := board([man("o", 3), man("o", 3), home.duplicate()], [man("o", 5), man("o", 5), home.duplicate()], [2])
	var o: Dictionary = Yut.options(g).filter(func(q): return q.from == 3)[0]
	ok("two of theirs stand there", o.took == 2)
	Yut.move(g, o)
	ok("taken: both go home, ours went together, and one more throw", g.men[1].all(func(q): return q.i == Yut.HOME) and g.men[0].filter(func(q): return Yut.at(q) == 5).size() == 2 and g.turn == 0 and g.due == 1)
	g = board([man("a", 23), man("o", 14), home.duplicate()], [home.duplicate(), home.duplicate(), home.duplicate()], [1])
	o = Yut.options(g).filter(func(q): return q.from == 14)[0]
	Yut.move(g, o)
	g.turn = 0
	g.due = 0
	g.has = [1]
	o = Yut.options(g).filter(func(q): return q.from == 23)[0]
	ok("one rides on the other wherever they came from", o.on == 1)
	Yut.move(g, o)
	ok("and from now on they are one", g.men[0].filter(func(q): return Yut.at(q) == 15 and q.w == "a").size() == 2)
	g = Yut.fresh(2)
	Yut.throw(g, [true, true, true, true])
	ok("윷 throws again", g.turn == 0 and g.due == 1 and g.has == [4] and Yut.options(g).is_empty())
	Yut.throw(g, [true, true, false, false])
	ok("then both may be used, in either order", Yut.options(g).size() == 2 and g.due == 0)
	g = Yut.fresh(2)
	Yut.throw(g, [true, false, false, false])
	ok("빽도 with nobody out: the other side", g.turn == 1 and g.due == 1 and g.has.is_empty())
	g = board([man("o", 0), man("o", Yut.DONE)], [home.duplicate(), home.duplicate()], [1])
	Yut.move(g, Yut.options(g)[0])
	ok("the last one out wins", g.won == 0 and Yut.options(g).is_empty())
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var n := {}
	for i in 40000:
		var w := Yut.worth(Yut.sticks(r))
		n[w] = n.get(w, 0) + 1
	ok("how often: %s" % [n], Yut.ODDS.keys().all(func(k): return absf(n[k] / 40000. - Yut.ODDS[k]) < .008), true)
func games() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var won := [0, 0]
	var throws := 0
	var most := 0
	for i in 400:
		var g := Yut.fresh(2 if i % 2 else 4)
		g.turn = i / 2 % 2
		var n := 0
		while g.won < 0 and n < 2000:
			n += 1
			if g.due > 0:
				Yut.throw(g, Yut.sticks(r))
				throws += 1
				continue
			var l := Yut.options(g)
			var men: int = g.men[g.turn].size()
			var side: int = g.turn
			Yut.move(g, Yut.best(g) if side == 0 else l[r.randi() % l.size()])
			if g.men[side].size() != men or g.men.any(func(q): return q.any(func(m): return not Yut.at(m) in range(29) + [Yut.HOME, Yut.DONE])):
				ok("a man was lost", false)
			for a in g.men[0]: # nobody ever shares a mark with the other side
				if Yut.at(a) in range(29) and g.men[1].any(func(b): return Yut.at(b) == Yut.at(a)):
					ok("both on one mark", false)
		most = maxi(most, n)
		if g.won < 0:
			ok("a game that never ends", false)
		else:
			won[g.won] += 1
	ok("four hundred games end; who thinks wins %d of them, %.0f throws a game, the longest %d turns" % [won[0], throws / 400., most], won[0] + won[1] == 400 and won[0] > 250, true)
func _mat() -> void:
	if not ResourceLoader.exists("res://yut_table.gd"):
		quit(int(bad > 0))
		return
	await (load("res://check_yut_mat.gd").new() as RefCounted).run(self)
	print("asked ", asked, " problems ", bad)
	quit(int(bad > 0))
