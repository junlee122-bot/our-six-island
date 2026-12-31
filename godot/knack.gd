class_name Knack extends RefCounted
## What the hands have learned: fishing and cooking, the first five steps. A TRIAL (handover/design/island-3d/42-skills-and-kitchen.md): it only runs from
## the editor's own binary with `-- knack`, never in a game that is handed out, and it only counts. Nothing asks it before giving a fish, a price, a
## recipe, a door, a boat or anybody's heart (check_knack.gd reads the sources for that). What it has written stays when it is off: `later` carries it.
static var on := OS.has_feature("editor") and "knack" in OS.get_cmdline_user_args()
static var taper := true # the more on one day, the less it adds. Off: every one counts whole (both are measured)
const NAMES := {fish = "낚시", cook = "요리"}
const UP := [0, 24, 64, 124, 204] # whole points at which a step begins
const JOB_AT := 5
const JOBS := {fish = {fish_a = "어부", fish_b = "미끼꾼"}, cook = {cook_a = "요리사", cook_b = "상차림꾼"}} # any number of friends may be the same
const TALENTS := {fish = {fish_t1 = 2, fish_t2 = 2, fish_t3 = 4, fish_t4 = 4}, cook = {cook_t1 = 2, cook_t2 = 2, cook_t3 = 4, cook_t4 = 4}} # from which step
const CAUGHT := 6
const NEW_FISH := 6
const LOST := 2 # the first that gets away on a day
const DISH := 8
const NEW_DISH := 4 # the first three different ones of a day
var main

func _init(m) -> void:
	main = m
## One skill: `xp` in tenths of a point; `raw`, what this day has brought so far before it is weighed.
static func fresh() -> Dictionary:
	return {xp = 0, day = -1, raw = 0, once = [], job = "", moved = -1, free = true, picks = []}
static func weigh(raw: int) -> int: # tenths
	return raw * 10 if not taper else mini(60, raw) * 10 + clampi(raw - 60, 0, 60) * 5 + maxi(0, raw - 120) * 2
static func step(xp: int) -> int:
	var n := 0
	for u in UP:
		n += int(xp >= u * 10)
	return n
## What lay on a page: whole numbers, known names, never more than there can be.
static func clean(v) -> Dictionary:
	var o := {}
	if not v is Dictionary:
		return o
	for s in NAMES:
		var q = v.get(s)
		if not q is Dictionary:
			continue
		var n := fresh()
		for k in ["xp", "day", "raw", "moved"]:
			if (q.get(k) is float or q.get(k) is int) and is_finite(q[k]):
				n[k] = clampi(int(q[k]), -1, 1 << 30)
		n.xp = clampi(n.xp, 0, UP[-1] * 10)
		n.raw = maxi(0, n.raw)
		n.free = q.get("free") != false
		if q.get("once") is Array:
			n.once = q.once.filter(func(k): return k is String and k.length() < 40).slice(-60)
		if str(q.get("job", "")) in JOBS[s] and step(n.xp) >= JOB_AT:
			n.job = str(q.job)
		if q.get("picks") is Array:
			for t in q.picks:
				if TALENTS[s].has(t) and not t in n.picks and step(n.xp) >= TALENTS[s][t] and n.picks.size() < points(n):
					n.picks.append(t)
		o[s] = n
	return o
static func points(q: Dictionary) -> int: # to spend, all in all
	return step(q.xp) / 2
func of(s: String) -> Dictionary:
	return main.purse.mine().get_or_add("knack", {}).get_or_add(s, fresh())

## So much for something that is finished. `mark`: a name that counts once (this day's first dish, that very pot), and says so by adding nothing again.
func add(s: String, raw: int, mark := "") -> int:
	if not on or raw <= 0:
		return 0
	var q := of(s)
	var d := Kst.day()
	if d > q.day: # and a clock set back begins no day anew
		q.day = d
		q.raw = 0
		q.once = q.once.filter(func(k): return k.begins_with("meal-")).slice(-20)
	if mark:
		if mark in q.once:
			return 0
		q.once.append(mark)
	var was := step(q.xp)
	var more := weigh(q.raw + raw) - weigh(q.raw)
	q.raw += raw
	q.xp = mini(UP[-1] * 10, q.xp + more)
	if step(q.xp) > was:
		main.toast("%s %d단계. 손에 조금 더 익었어요" % [NAMES[s], step(q.xp)])
	return more
func caught(first: bool) -> void:
	add("fish", CAUGHT + (NEW_FISH if first else 0))
func lost() -> void:
	add("fish", LOST, "lost")
## A dish is done: by these hands, or by theirs among others (`pot`: which one; whoever cut or stirred it, each once).
func cooked(k: String, pot := "") -> void:
	if not on or pot and pot in of("cook").once:
		return
	add("cook", DISH, pot)
	var n: int = of("cook").once.filter(func(m): return m.begins_with("new-")).size()
	if n < 3:
		add("cook", NEW_DISH, "new-" + k)

# ---- which way to go. Nothing is closed by it, and it can be changed.
## "" when it is done; otherwise why not.
func choose(s: String, job: String) -> String:
	var q := of(s)
	if not on or not JOBS[s].has(job):
		return "없는 길이에요"
	if step(q.xp) < JOB_AT:
		return "%d단계부터 고를 수 있어요" % JOB_AT
	if q.job == job:
		return ""
	if q.job: # the first change of mind is free at once; after that one a day
		if not q.free and q.moved >= Kst.day():
			return "오늘은 이미 한 번 바꿨어요. 새벽 5시가 지나면 다시 고를 수 있어요"
		q.free = false if q.free else q.free
		q.moved = Kst.day()
	q.job = job
	return ""
func pick(s: String, t: String) -> String:
	var q := of(s)
	if not on or not TALENTS[s].has(t):
		return "없는 재주예요"
	if t in q.picks:
		return ""
	if step(q.xp) < TALENTS[s][t]:
		return "%d단계부터 고를 수 있어요" % TALENTS[s][t]
	if q.picks.size() >= points(q):
		return "남은 점수가 없어요"
	q.picks.append(t)
	return ""
func unpick(s: String) -> void: # all of them back, whenever
	if on:
		of(s).picks = []
