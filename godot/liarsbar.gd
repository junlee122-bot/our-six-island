class_name LiarsBar extends RefCounted
## 허풍 카드, the rules of 범타듀밸리1 move for move: a port of app/lounge-liarsbar.ts, which stays the judge.
## godot-forge/cards/trace.mjs plays matches there and check_liarsbar.gd plays them again here; every view must be the same.
const DECK := ["K", "K", "K", "K", "K", "K", "Q", "Q", "Q", "Q", "Q", "Q", "A", "A", "A", "A", "A", "A", "J", "J"]
const HAND := 5
const CHAMBERS := 6
const MAX_PLAY := 3
const TABLE := ["K", "Q", "A"]
const FACE := {K = "왕(K)", Q = "여왕(Q)", A = "에이스(A)", J = "조커"}
const LIMIT := {play = 30., reveal = 3.5, trigger = 10., shot = 3.} # seconds
const IDLE_FORFEIT := 2

static func luck(n: int) -> int:
	return randi_range(0, n - 1)
static func commit(id: String, seat: int, chamber: int, salt: String) -> String:
	return ("%s|%d|%d|%s" % [id, seat, chamber, salt]).sha256_text()
static func verify(v: Dictionary, seat: int) -> bool:
	return v.chamber != null and commit(v.id, seat, v.chamber[seat], v.salt[seat]) == v.commit[seat]
static func risk(pulls: int) -> int:
	return maxi(1, CHAMBERS - pulls)
static func honest(face: String, table: String) -> bool:
	return face == table or face == "J"

static func _say(g: Dictionary, seat: int, text: String) -> void:
	g.log.append({seat = seat, text = text})
	if g.log.size() > 16:
		g.log = g.log.slice(-16)
static func _standing(g: Dictionary) -> int:
	return g.alive.count(true)
static func _next(g: Dictionary, from: int) -> int:
	for k in range(1, g.n + 1):
		var s: int = (from + k) % g.n
		if g.alive[s]:
			return s
	return from
static func _shuffle(list: Array, pick: Callable) -> Array:
	var o := list.duplicate()
	for i in range(o.size() - 1, 0, -1):
		var j: int = pick.call(i + 1)
		var t = o[i]
		o[i] = o[j]
		o[j] = t
	return o
static func _zeros(n: int) -> Array:
	var o := []
	o.resize(n)
	o.fill(0)
	return o

static func _deal(g: Dictionary, starter: int, pick: Callable) -> void:
	g.cards = _shuffle(DECK, pick)
	var ids := _shuffle(range(DECK.size()), pick)
	var k := 0
	g.hands = []
	for a in g.alive:
		var h := []
		if a:
			h = ids.slice(k, k + HAND)
			k += HAND
			h.sort()
		g.hands.append(h)
	g.table = TABLE[pick.call(3)]
	g.plays = []
	g.reveal = null
	g.lastShot = null
	g.phase = "play"
	g.turn = starter
	g.shooter = -1
	g.round += 1
	_say(g, -1, "%d판째 · 오늘의 카드는 %s예요." % [g.round, FACE[g.table]])

static func fresh(id: String, n: int, stake := 0, first := 0, totals = null, pick := luck) -> Dictionary:
	assert(n >= 2 and n <= 4, "허풍 카드는 2–4명이 해요.")
	var chamber := []
	for i in n:
		chamber.append(pick.call(CHAMBERS))
	var salt := []
	for i in n:
		var t := ""
		for j in 8:
			t += "%04x" % pick.call(0x10000)
		salt.append(t)
	var start := posmod(first, n)
	var alive := []
	var quit := []
	var com := []
	for i in n:
		alive.append(true)
		quit.append(false)
		com.append(commit(id, i, chamber[i], salt[i]))
	var g := {id = id, revision = 0, n = n, first = start, stake = maxi(0, stake), phase = "play", round = 0, turn = start, table = "K", cards = [], hands = [], plays = [],
		alive = alive, quit = quit, pulls = _zeros(n), chamber = chamber, salt = salt, commit = com, reveal = null, shooter = -1, lastShot = null, idle = _zeros(n), winner = null, result = _zeros(n),
		totals = totals.duplicate(true) if totals is Dictionary and totals.wins.size() == n else {wins = _zeros(n), caught = _zeros(n), survived = _zeros(n)}, log = []}
	_say(g, -1, "탄창을 채웠어요. 사람마다 뻥총 한 자루, 여섯 칸에 코르크 한 발이에요.")
	_deal(g, start, pick)
	return g

static func settlement(winner: int, n: int, stake: int) -> Array:
	var o := []
	for i in n:
		o.append(0 if stake <= 0 else stake * (n - 1) if i == winner else -stake)
	return o
static func _finish(g: Dictionary) -> bool:
	if _standing(g) > 1:
		return false
	var w: int = g.alive.find(true)
	g.phase = "over"
	g.turn = -1
	g.shooter = -1
	g.winner = w
	g.result = settlement(w, g.n, g.stake)
	g.totals.wins[w] += 1
	_say(g, w, "마지막까지 버텼어요! 오늘의 허풍왕이에요.")
	return true
static func legal(g: Dictionary, seat: int) -> Dictionary:
	var o := {play = false, call = false, forced = false, trigger = false, enabled = false, max = 0}
	if seat < 0 or seat >= g.n or not g.alive[seat]:
		return o
	if g.phase == "trigger":
		o.trigger = g.shooter == seat
		o.enabled = o.trigger
		return o
	if g.phase != "play" or g.turn != seat:
		return o
	var pending: bool = g.plays.size() > 0 and g.plays[-1].seat != seat
	var others := true
	for i in g.n:
		if g.alive[i] and i != seat and g.hands[i].size() > 0:
			others = false
	o.forced = pending and others
	var most := mini(MAX_PLAY, g.hands[seat].size())
	o.play = not o.forced and most > 0
	o.call = pending
	o.enabled = o.play or pending
	o.max = 0 if o.forced else most
	return o
static func _pass(g: Dictionary, seat: int) -> void:
	for k in range(1, g.n):
		var s: int = (seat + k) % g.n
		if g.alive[s] and g.hands[s].size() > 0:
			g.turn = s
			return
	g.turn = _next(g, seat)

## One move for a seat: {kind = "play", ids = [..]}, "call", "trigger" or "forfeit". An empty dictionary if it may not.
static func act(was: Dictionary, seat: int, a: Dictionary, auto := false, pick := luck) -> Dictionary:
	if was.phase == "over":
		return {}
	var may := legal(was, seat)
	var g := was.duplicate(true)
	match a.get("kind", ""):
		"forfeit": # it ends the round: the cards go back and new ones are dealt
			if seat < 0 or seat >= g.n or not g.alive[seat]:
				return {}
			g.alive[seat] = false
			g.quit[seat] = true
			g.hands[seat] = []
			_say(g, seat, "자리를 떠나 기권했어요.")
			if not _finish(g):
				_deal(g, g.turn if g.phase == "play" and g.turn >= 0 and g.alive[g.turn] else _next(g, seat), pick)
		"play":
			var ids: Array = a.get("ids", [])
			if not may.play or ids.is_empty() or ids.size() > may.max:
				return {}
			for i in ids.size():
				if ids.find(ids[i]) != i or not g.hands[seat].has(ids[i]):
					return {}
			if g.plays and g.plays[-1].ids.any(func(c): return not honest(g.cards[c], g.table)):
				_say(g, -1, "앞 사람의 주장은 그대로 넘어갔어요.")
			g.hands[seat] = g.hands[seat].filter(func(c): return not ids.has(c))
			g.plays.append({seat = seat, ids = ids.duplicate()})
			_say(g, seat, "%d장을 내며 “전부 %s”라고 했어요." % [ids.size(), FACE[g.table]])
			_pass(g, seat)
		"call":
			if not may.call:
				return {}
			var last: Dictionary = g.plays[-1]
			var faces: Array = last.ids.map(func(c): return g.cards[c])
			var lie := faces.any(func(f): return not honest(f, g.table))
			g.reveal = {caller = seat, target = last.seat, ids = last.ids.duplicate(), faces = faces, lie = lie}
			g.shooter = last.seat if lie else seat
			if lie:
				g.totals.caught[seat] += 1
			_say(g, seat, "“거짓말!”을 외쳤어요.")
			_say(g, -1, "뒤집어 보니 뻥이었어요!" if lie else "뒤집어 보니 전부 진짜였어요!")
			g.phase = "reveal"
			g.turn = -1
		"trigger":
			if not may.trigger:
				return {}
			var pull: int = g.pulls[seat] + 1
			var out: bool = g.pulls[seat] == g.chamber[seat]
			g.pulls[seat] = pull
			g.lastShot = {seat = seat, out = out, pull = pull}
			if out:
				g.alive[seat] = false
				g.hands[seat] = []
				_say(g, seat, "방아쇠를 당겼어요… 뻥! 검댕을 뒤집어쓰고 뻗었어요.")
			else:
				g.totals.survived[seat] += 1
				_say(g, seat, "방아쇠를 당겼어요… 딸깍! 살았어요 (%d/%d)." % [pull, CHAMBERS])
			g.phase = "shot"
		_:
			return {}
	if a.kind != "forfeit":
		g.idle[seat] = g.idle[seat] + 1 if auto else 0
	g.revision += 1
	return g
## What moves by its own clock: the reveal to the pistol, the shot to the next round or the end.
static func advance(was: Dictionary, pick := luck) -> Dictionary:
	if not was.phase in ["reveal", "shot"]:
		return {}
	var g := was.duplicate(true)
	if g.phase == "reveal":
		g.phase = "trigger"
		_say(g, g.shooter, "뻥총을 집었어요.")
	elif not _finish(g):
		var s: int = g.shooter
		_deal(g, s if g.alive[s] else _next(g, s), pick)
	g.revision += 1
	return g
static func actor(g: Dictionary) -> int:
	return g.turn if g.phase == "play" else g.shooter if g.phase == "trigger" else -1
## What is played for whoever let the sand run out: a true card if there is one.
static func fallback(g: Dictionary, seat: int) -> Dictionary:
	var may := legal(g, seat)
	if may.trigger:
		return {kind = "trigger"}
	if may.forced or not may.play and may.call:
		return {kind = "call"}
	if not may.play:
		return {}
	for c in g.hands[seat]:
		if honest(g.cards[c], g.table):
			return {kind = "play", ids = [c]}
	return {kind = "play", ids = [g.hands[seat][0]]}
## All that a seat may see; -1 looks on.
static func view(g: Dictionary, seat: int) -> Dictionary:
	var seated: bool = seat >= 0 and seat < g.n
	var over: bool = g.phase == "over"
	var role := "watcher" if not seated else "player" if g.alive[seat] else "out"
	var hand = null
	if role == "player":
		hand = g.hands[seat].map(func(c): return {id = c, face = g.cards[c]})
	return {id = g.id, revision = g.revision, n = g.n, first = g.first, stake = g.stake, phase = g.phase, round = g.round, turn = g.turn, table = g.table, role = role, seat = seat if seated else -1, hand = hand,
		handCount = g.hands.map(func(h): return h.size()), plays = g.plays.map(func(p): return {seat = p.seat, count = p.ids.size()}), alive = g.alive.duplicate(), quit = g.quit.duplicate(), pulls = g.pulls.duplicate(), commit = g.commit.duplicate(),
		reveal = g.reveal.duplicate(true) if g.reveal else null, shooter = g.shooter, lastShot = g.lastShot.duplicate() if g.lastShot else null, winner = g.winner, result = g.result.duplicate(), totals = g.totals.duplicate(true), log = g.log.duplicate(true),
		chamber = g.chamber.duplicate() if over else null, salt = g.salt.duplicate() if over else null, legal = legal(g, seat if role == "player" else -1)}

# ---- the others at the table: they see their own view and nothing else
static func _choose(a: int, b: int) -> float:
	if b < 0 or b > a:
		return 0.
	var r := 1.
	for i in range(1, b + 1):
		r = r * (a - b + i) / i
	return r
static func at_least(k: int, h: int, good: int, total: int) -> float:
	if k <= 0:
		return 1.
	if k > h or good < k:
		return 0.
	var p := 0.
	for x in range(k, mini(h, good) + 1):
		p += _choose(good, x) * _choose(total - good, h - x)
	return p / _choose(total, h)
static func bot(v: Dictionary, level := "normal", rnd := randf) -> Dictionary:
	var may: Dictionary = v.legal
	if may.trigger:
		return {kind = "trigger"}
	if not may.play and not may.call:
		return {}
	if may.forced:
		return {kind = "call"}
	var hand: Array = v.hand if v.hand else []
	var mine := hand.filter(func(c): return honest(c.face, v.table))
	if may.call:
		var last: Dictionary = v.plays[-1]
		var k: int = last.count
		var unseen_true := 8 - mine.size()
		var call := k > unseen_true
		if not call and level == "normal":
			var held: int = v.handCount[last.seat] + k
			var lie := 1. - at_least(k, maxi(k, held), unseen_true, 20 - hand.size())
			var bar: float = .3 + .05 * v.pulls[v.seat] - .03 * v.pulls[last.seat] + (rnd.call() - .5) * .16
			call = lie > bar or not may.play and hand.is_empty()
		elif not call:
			call = k >= 3
		if call or not may.play:
			return {kind = "call"}
	if not may.play:
		return {}
	var fakes := hand.filter(func(c): return not honest(c.face, v.table))
	if mine:
		var count := mini(may.max, mine.size()) if fakes.is_empty() else mini(mini(may.max, mine.size()), 1 if rnd.call() < .5 else 2)
		var ids := mine.slice(0, count).map(func(c): return c.id)
		if fakes and rnd.call() < (.35 if level == "easy" else .15) and ids.size() < may.max:
			ids.append(fakes[0].id)
		return {kind = "play", ids = ids}
	return {kind = "play", ids = [fakes[int(floor(rnd.call() * fakes.size()))].id]}
