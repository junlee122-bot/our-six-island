extends SceneTree
## What a fish fetches, asked in two ways that are never mixed up:
##   check_price.gd                the prices as they are (always to be right)
##   check_price.gd -- proposal    the prices as they were proposed (760 for a catfish, 1,500 for a salmon); until the owner says yes the two of them differ, and that is no fault
## With either it writes down what one bite is worth in every water, before and after.
const NOW := {minnow = 90, crucian = 150, carp = 450, mackerel = 220, seabream = 2300, catfish = 700, goldfish = 1200, sculpin = 480, salmon = 1400, olive_flounder = 850}
const ASKED := {catfish = 760, salmon = 1500}
const WATERS := [["민물 기본", false, "", 1, "day"], ["여름밤 강", false, "river", 7, "night"], ["호수", false, "lake", 7, "day"], ["산 위", false, "hill", 7, "day"], ["가을 하구, 민물 쪽", false, "mouth", 10, "day"], ["가을 하구, 바다 쪽", true, "mouth", 10, "day"], ["바다 기본", true, "", 1, "day"], ["해안", true, "coast", 7, "day"]]
var asked := 0
var bad := 0
func ok(what: String, yes: bool) -> void:
	asked += 1
	if not yes:
		bad += 1
		print("PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var as_asked := "proposal" in OS.get_cmdline_user_args()
	var want := NOW.duplicate()
	if as_asked:
		want.merge(ASKED, true)
	ok("every fish has its price here: %s" % [Fish.KINDS.keys().filter(func(k): return not want.has(k))], Fish.KINDS.size() == want.size())
	for k: String in want:
		ok("%s is %d in the book" % [k, want[k]], int(Fish.KINDS[k].sell) == want[k])
		ok("%s fetches what the book says" % k, int(Goods.about(k).sell) == int(Fish.KINDS[k].sell) and Purse.worth(k) == int(Fish.KINDS[k].sell))
		var p := Purse.new()
		var m: Dictionary = p.mine()
		var had := int(m.beom)
		var one := int(Fish.KINDS[k].sell)
		var l: Array = Fish.KINDS[k].cm
		for cm in [l[1], l[0], l[0]]:
			p.add(k, float(cm))
		ok("%s: not more than there are, nor none" % k, p.sell(0, 4) == -1 and p.sell(0, 0) == -1 and int(m.beom) == had)
		ok("%s: two of three, and the longest stays" % k, p.sell(0, 2) == 2 * one and int(m.beom) == had + 2 * one and Purse.lengths(m.bag[0]) == [float(l[1])])
		ok("%s: thought better of, once" % k, p.undo() and int(m.beom) == had and m.bag[0].n == 3 and not p.undo() and int(m.beom) == had)
		ok("%s: a long one fetches no more than a short one, and its length stays written down" % k, p.sell(0, 3) == 3 * one and m.bag.is_empty() and float(m.best[k]) == float(l[1]))
	for w: Array in WATERS:
		var l := Fish.here(w[1], w[2], w[3], w[4])
		var worth := func(of: Dictionary) -> float:
			var n := 0.
			var s := 0.
			for k: String in l:
				n += float(Fish.KINDS[k].w)
				s += float(Fish.KINDS[k].w) * float(of[k])
			return s / n
		var then := NOW.duplicate()
		then.merge(ASKED, true)
		print("%s: 한 번 물 때 %.1f범, 제안대로면 %.1f범 (%s)" % [w[0], worth.call(NOW), worth.call(then), ", ".join(l)])
	print("asked %d problems %d" % [asked, bad])
	quit(1 if bad else 0)
