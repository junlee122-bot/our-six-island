class_name Story extends RefCounted
## The five chapters each resident has with each friend (design paper 18). 몽글's are played out here: "한 마리 더". The others' are in tales.gd.
## A chapter opens at 14, 30, 45, 60 and 100, at least two days after the last one, with a short note in the mailbox. It can wait for ever.
## In every chapter there is something to do with your own hands, one answer to give, and one small thing that stays on the island.
## Leaving half way loses nothing: walk off and the scene waits; go to bed and it begins again another day.
static var TITLES := Tales.TITLES.merged(Beam.TITLES).merged(Crumb.TITLES).merged({nasera = Seeds.TITLES, mongeul = {14: "발밑 조심", 30: "부르는 이름", 45: "스물한 번째", 60: "안개 낀 날", 100: "저녁 문"}})
const GAP := 2
static var NOTES := Tales.NOTES.merged(Beam.NOTES).merged(Crumb.NOTES).merged({nasera = Seeds.NOTES, mongeul = {14: "오늘은 풀밭에 있어. 올 거면 발밑 조심. 나 말고 양 조심. …나도 조금.", 30: "이름 부르는 날이야. 매일이지만. 같이 부를래?", 45: "풀밭에서 뭐가 반짝여. 누우면 안 보이고, 서면 까먹어. 눈 좀 빌려줘.",
	60: "안개 온다. 목장은 잘 안 보일 거야. 그래도 올 거면 내 목소리 듣고 와.", 100: "저녁에 문 앞에 있을게. 급한 건 아니야. 근데 오면 좋겠다."}})
## What they say of your answer, once, the next day or whenever you come.
static var AFTER := Tales.AFTER.merged(Beam.AFTER).merged(Crumb.AFTER).merged({nasera = Seeds.AFTER, mongeul = {14: ["모자 좀 봐 줄래? 오늘은 붙은 게 많은 것 같아서.", "그때 네가 누웠던 데, 풀이 아직 내 쪽으로 누워 있어."], 30: ["쇠 차가웠지? 이제 잡아도 돼. 천 감아 놨어.", "여기 풀이 빨리 자라. 앉을 데만 다시 눌러 놨어."],
	45: ["닦으니까 내 얼굴이 동그랗게 비치더라. 걔도 저렇게 봤을까.", "그대로 두길 잘했나 봐. 여기, 풀씨가 하나 끼어 있었어."], 60: ["네가 부른 소리에 나도 고개 들었어. 우린 둘 다 이쪽 귀야.", "내가 부르면 네가 저쪽을 봐 줬잖아. 눈이 네 개니까 좋더라."],
	100: ["네가 대답했을 때 있잖아. 나, 문 닫는 소리까지 다 들었어.", "멀리 있어도 알겠더라. 네 손은 귀보다 훨씬 높이 올라오니까."]}})
const CODA := {mongeul = "이번엔 내가 부를게"} # a morning some day after the last of those lines. Nothing hangs on it
const HOME := Vector2(-70.9, 28.2)
const HIDE := Vector2(-80.7, 27.6) # curled up among them
const BY := Vector2(.72, -.39) # and the place beside, when you both lie looking the same way
const AJAR := .14 # a hand's breadth
const POINTS := [Vector2(-81.6, 22.4), Vector2(-82.9, 28.6), Vector2(-79.6, 32.)]
const OUT := Vector2(.644, .765) # the way the barn looks
const LOST := [Vector2(-81.6, 18.6), Vector2(-87.2, 20.4), Vector2(-88.6, 26.4)] # where the lamb's voice leads
## What a running chapter waits on. A chapter that is broken off is left with its old page, which nobody turns any more.
class Page extends RefCounted:
	signal go(v)
var page := Page.new()
var main: Node3D
var flock: Flock
var who := "": # whose chapter is running
	set(v):
		if v != who: # where the one before was going is nothing to the next: they may be in another house altogether
			halt()
		who = v
var step_ := 0
var mode := "" # what it waits for: talk, ask, press, time, until
var run := 0
var t := 0.
var test: Callable
var prompt := ""
var press_at: Callable # where the press counts: true when you are there
var walk = null # where they are going
var pace := 1.5
var way: Array = [] # round what stands between
var heel := false # they keep close behind you
var stroll: Array = [] # her way round the sheep, one morning, when nobody else has a chapter
var kept: Array[Node3D] = [] # what the chapters have left
var glints: Array = []
var echo := Vector3.ZERO
var looked := {}
var mist := 0.
var said_gone := false
var lamb_with := false
var lamb := {} # where 꼬마 was before it was lost, while it is
var visit: Visit # an outing of its own: visit.gd
var arrival: Arrival # the first day: arrival.gd
var nests: Nests # where residents live: nests.gd
var stay: Stay # 나루, who came as a guest: stay.gd
var errand: Errand # the small things they ask: errand.gd
var supper: Supper # carrot soup with 몽글: supper.gd
var settle: Settle # and 뚜깡 and 차롱, who came only to work: settle.gd
var days: Days # how everybody gets from one place to the next, and what is on today: days.gd
var tales: Tales # what the others have to tell: tales.gd
var crumb: Crumb # 프리렌's: crumb.gd
var beam: Beam # 가붕's and 럭스's: beam.gd
var seeds: Seeds # 나세라's, for everybody and for one: seeds.gd
var hung: Node3D # her hat on the fence, one morning
var evening := -1 # the day whose gate has been shut before your eyes
var calls_t := -1.
var gate_was := 0.

func _init(m: Node3D, f: Flock) -> void:
	main = m
	flock = f
	visit = Visit.new(self)
	arrival = Arrival.new(self)
	nests = Nests.new(self)
	tales = Tales.new(self)
	seeds = Seeds.new(self)
	beam = Beam.new(self)
	crumb = Crumb.new(self)
	stay = Stay.new(self)
	settle = Settle.new(self)
	supper = Supper.new(self)
	errand = Errand.new(self)
	days = Days.new(self)
	marks()

# ---- the record: r.story = {done, day, picks: {"14": 0 or 1}, note, seat}
## 나세라 has five chapters for every friend, and five others with 호현, who has those instead (design paper 11). They open at other steps and are
## written down under a name of their own, r.duet: neither is ever read as the other. Which chapter comes next is its place in the row, never the number.
const DUET := [40, 48, 56, 72, 100]
const DUET_GAP := 4
static var DUET_TITLES := Seeds.DUET
static var DUET_AFTER := Seeds.DUET_AFTER
func route(w: String) -> String:
	return "duet" if main.bond.pair(w) else "story"
static func steps(way: String) -> Array:
	return DUET if way == "duet" else Bond.STEPS
func titles(w: String) -> Dictionary:
	return DUET_TITLES if route(w) == "duet" else TITLES.get(w, {})
func rec(w: String) -> Dictionary:
	var r: Dictionary = main.bond.of(w)
	var k := route(w)
	if not r.has(k):
		r[k] = {done = 0, day = -1, picks = {}, note = 0}
	return r[k]
func has(w: String) -> bool:
	return main.bond.all().has(w) and main.bond.all()[w].has(route(w))
## The chapter that is open now, or 0.
func ready(w: String) -> int:
	var l := titles(w)
	if l.is_empty() or not main.bond.met(w):
		return 0
	var r: Dictionary = main.bond.of(w)
	var way := route(w)
	var s: Dictionary = r.get(way, {done = 0, day = -1})
	if int(s.done) >= steps(way).size():
		return 0
	var k: int = steps(way)[int(s.done)]
	if not l.has(k): # not written yet
		return 0
	var today := Purse.day()
	if not main.ledger.lives(w) and Nests.HOST.has(Beam.ROOM[w].get(k, "") if w in Beam.WHO else Tales.room_for(w, k) if Tales.ROOM.has(w) else ""): # it is played in a room of their own, and they have none yet
		return 0
	if int(r.n) < k or int(r.reached.get(str(k), -1)) >= today or int(s.day) >= 0 and today - int(s.day) < (DUET_GAP if way == "duet" else GAP):
		return 0
	if way == "duet" and int(s.done) == 0 and today - int(r.met) < DUET_GAP: # nor on the heels of the pier
		return 0
	return k
## The hours in which their next chapter can be begun, for the notebook: where they are then is asked of the same places that put them there.
func when(w: String) -> Array:
	var k := ready(w)
	if k == 0:
		return []
	var room: String = Beam.ROOM[w].get(k, "") if w in Beam.WHO else seeds.room_for(k) if w == Seeds.WHO else Tales.room_for(w, k) if Tales.ROOM.has(w) else ""
	var now: String = main.sky.time
	var o := []
	for t in ["day", "dusk", "night"]:
		main.sky.time = t
		var at = {day = "", dusk = "light", night = "lens"}[t] if w == "gabung" else Nests.where(main, w)
		if at == room if room else at == "" and (t != "night" or w == "mongeul"):
			o.append(t)
	main.sky.time = now
	return o
## With the morning's post: a note for a chapter that has opened, one in a morning. Returns how many.
func morning() -> int:
	for w in TITLES:
		var k := ready(w)
		if k and int(rec(w).note) < k:
			rec(w).note = k
			main.bond.post().box.append({w = w, k = "note%d" % k, d = Purse.day(), read = false, re = -9, out = false})
			return 1
	return 0
## What they say of your answer, once, from the next day on: [key, line]. Should another chapter have come between, the older one is
## told first, and never two on one day.
func after(w: String) -> Array:
	if not has(w):
		return []
	var s := rec(w)
	var said: Dictionary = main.bond.of(w).said
	for i in int(s.done):
		var k: int = steps(route(w))[i]
		var key := route(w) + str(k)
		if said.has(key):
			if int(said[key]) == Purse.day():
				return []
		elif s.picks.has(str(k)) and _after(w).has(k) and (i < int(s.done) - 1 or Purse.day() > int(s.day)):
			return [key, tales.after_line(w, k, int(s.picks[str(k)]), _after(w)[k][int(s.picks[str(k)])])]
	return []
func _after(w: String) -> Dictionary:
	return DUET_AFTER if route(w) == "duet" else AFTER.get(w, {})
func pick_of(w: String, k: int) -> int:
	return int(rec(w).picks.get(str(k), -1)) if has(w) else -1
static func clean(o, way := "story") -> Dictionary:
	var s := {done = 0, day = -1, picks = {}, note = 0}
	if o is Dictionary:
		for k in ["done", "day", "note"]:
			if o.get(k) is float or o.get(k) is int:
				s[k] = int(o[k])
		s.done = clampi(s.done, 0, steps(way).size())
		if (o.get("tree") is float or o.get("tree") is int) and way == "duet":
			s.tree = clampi(int(o.tree), 0, Seeds.TREE.size() - 1)
		for k in ["seat", "coda", "thread", "came"]:
			if is_same(o.get(k), true):
				s[k] = true
		if o.get("picks") is Dictionary:
			for k in o.picks:
				if str(k).is_valid_int() and int(str(k)) in steps(way) and (o.picks[k] is float or o.picks[k] is int):
					s.picks[str(k)] = clampi(int(o.picks[k]), 0, 1)
	return s

# ---- the page turns
func her() -> Dictionary:
	return beam.him() if who == "gabung" else main.crowd.filter(func(q): return q.who == who)[0] if who else {}
func mongeul() -> Dictionary:
	return main.crowd.filter(func(q): return q.who == "mongeul")[0]
func running() -> bool:
	return who != ""
## What is seen by one friend alone (design paper 39): while a resident stands somewhere, or a sky hangs there, for your eyes only, the others would see you
## talk to nobody. So they do not see you either, nor you them; the resident goes about the usual day for them. Walk away from a scene that waits, and you are back.
## Every scene comes under this by itself: whoever takes part in one is marked `secret`.
const NEAR := [12., 16.]
var apart := false
func _apart() -> bool:
	if not main.started or main.title.visible:
		return false
	if arrival.stage: # nobody else sees that boat; on the pier they may come and say hello
		return arrival.stage in ["boat", "land"]
	if not running() or mode == "home":
		return false
	var q := her()
	return q.get("secret", false) and q.p.distance_to(main.P.p) < NEAR[int(apart)]
## The morning after everything: they have heard and said it all, and one more thing can happen. It waits for ever, too.
func coda(w: String) -> bool:
	if not CODA.has(w) or not has(w):
		return false
	var r: Dictionary = main.bond.of(w)
	return int(r.story.done) >= Bond.STEPS.size() and not r.story.get("coda", false) and r.said.has("story100") and Purse.day() > int(r.said.story100)
## An extra thing to say when a chapter is open.
func asks(w: String) -> Array:
	if w == Stay.WHO and stay.asks(w) and not running():
		return stay.asks(w)
	var own: Array = [[open_with(w), "story"]] if w != "mongeul" and not running() and ready(w) and tales.here(w) else [] # some of hers are for her own room
	if w in Settle.WHO and not running():
		own += settle.asks(w)
	if supper.asks(w):
		return supper.asks(w)
	if nests.asks(w):
		return own + nests.asks(w)
	if own:
		return own
	if w == nests.HOST.get(main.shop.id, ""): # her chapters are for the field
		return []
	if w == "mongeul" and visit.shown:
		return visit.asks()
	return [[open_with(w), "story"]] if not running() and (ready(w) > 14 if w == "mongeul" else ready(w) and tales.here(w)) else []
## What you say to begin: of the note only when you have read it.
static var COLD := Tales.COLD.merged(Beam.COLD).merged(Crumb.COLD).merged({mongeul = {30: "오늘은 같이 이름 불러 볼까?", 45: "뭐 보고 있어?", 60: "무슨 일 있어?", 100: "오늘도 이름 부를 거야?"}})
func open_with(w: String) -> String:
	var k := ready(w)
	return "쪽지 보고 왔어" if main.bond.post().box.any(func(q): return q.w == w and q.k == "note%d" % k and q.read) else seeds.cold(k) if w == Seeds.WHO else COLD[w][k]
## The note that said a chapter had opened, as it was written to this friend.
func note(w: String, k: int) -> String:
	return seeds.note(k) if w == Seeds.WHO else str(NOTES.get(w, {}).get(k, ""))
func begin(w: String) -> void:
	if running() or not ready(w):
		return
	step_ = ready(w)
	who = w
	run += 1
	mode = ""
	her().secret = true
	main.end_talk()
	if w != "mongeul":
		tales.begin(w, step_, run)
		return
	match step_:
		14: _one(run)
		30: _two(run)
		45: _three(run)
		60: _four(run)
		100: _five(run)
## On their own feet to nowhere any more.
func halt() -> void:
	if who:
		her().erase("lost")
		her().erase("stuck")
		her().erase("rest")
	walk = null
	way = []
	heel = false
## You have gone, or there was no way on. It can be begun again any day, from its first word; nothing of this time is kept, and nothing of the chapters before is lost.
func leave_off() -> void:
	var w := who
	var k := step_
	stop()
	if k > 0 and w and not main.title.visible:
		main.toast("몽글이랑 꼬마 찾기는 목장에서 다시 시작할 수 있어요" if w == "mongeul" and k == 60 else "%s의 이야기는 다음에 처음부터 다시 들을 수 있어요" % main.bond.name_of(w))
## Hers are all out in the field or a step from it. Another roof, the title page, bed, or the far side of the village: then you have gone. Those of the others look to it themselves.
func _gone() -> bool:
	return who == "mongeul" and step_ > 0 and mode != "home" and visit.stage != "in" and nests.room == "" and not supper.on and not errand.on and main.shop.going.is_empty() \
		and (main.title.visible or main.nap.step != "" or main.shop.inside() or main.P.p.distance_to(HOME) > 60.)
## Broken off for good: another friend, bed, the title page. Nothing of it is written down.
func stop() -> void:
	var homing := mode == "home"
	run += 1
	mode = ""
	page = Page.new()
	evening = -1
	calls_t = -1.
	if who and main.talking and main.mate == her():
		main.end_talk()
	visit.stop()
	nests.stop()
	arrival.stop()
	tales.stop()
	beam.stop()
	crumb.stop()
	seeds.stop()
	stay.stop()
	if ((step_ > 0 or settle.on or homing) and TITLES.has(who) or errand.placed() or homing and errand.moved) and who and not who in ["mongeul", "gabung"]: # back to where the hour has them
		_settle(her())
	var q := mongeul()
	if q.get("secret", false): # curled up in the field, or out without her hat: only for the one who was here
		_stand(q, HOME, .7)
		q.erase("secret")
	settle.stop()
	supper.stop()
	errand.stop()
	who = ""
	halt()
	lamb_with = false
	_lamb_home()
	mist = 0.
	_clear_glints()
	looked = {}
	main.sky.scene = ""
	_hat(true)
## It was lost in a chapter you walked out of: so it is in the field as before, and not waiting in the mist for ever.
func _lamb_home() -> void:
	if lamb.is_empty():
		return
	var l := flock.named("꼬마")
	for k in lamb:
		l[k] = lamb[k]
	flock._place(l)
	lamb = {}
func _finish(r: int, pick: int) -> void:
	if r != run:
		return
	lamb = {}
	var s := rec(who)
	s.done = steps(route(who)).find(step_) + 1
	s.day = Purse.day()
	s.picks[str(step_)] = pick
	main.end_talk()
	main.keep()
	marks()
	main.toast("%s의 이야기 · %s" % [main.bond.name_of(who), titles(who)[step_]])
	main.hud.heart(her().fig)
	mist = 0.
	main.sky.scene = ""
	heel = false
	go_home()
func go_home() -> void: # on their feet when it is a step away
	if who == "gabung": # he has not left his post
		her().erase("secret")
		who = ""
		mode = ""
		return
	mode = "home"
	var to_: Vector2 = HOME if who == "mongeul" else tales.home(who)[0][0]
	if her().p.distance_to(to_) < 1.:
		_home()
	elif her().p.distance_to(to_) > 30.: # while you talked it grew late, or it was a long way out: by the road, like on any other day, and never gone from before your eyes
		var q := her()
		q.erase("secret")
		q.v = 0.
		if q.act != "sit":
			q.act = "idle"
			q.home = q.fig.root.rotation.y
			Place.put_solid(q.who, [q.p.x, q.p.y, .3, 0., 0.])
		if who == "mongeul":
			_hat(true)
			for s in flock.all:
				if s.act == "stay":
					s.act = "graze"
		who = ""
		mode = ""
		if main.P.p.distance_to(q.p) > 40. and main.P.p.distance_to(to_) > 40.:
			main.shop.hours()
		else:
			var h: Array = tales.home(q.who)
			days.send(q, h[0], h[1]) # no road from there: then it is settled when you have gone (shop.gd, hours)
	else:
		her().act = "idle"
		walk = to_
		pace = 1.2
func _settle(q: Dictionary) -> void:
	var h: Array = tales.home(q.who)
	q.erase("secret")
	q.v = 0.
	q.act = "idle"
	main.shop.settle(q, h[0], h[1])
func _home() -> void:
	var q := her()
	if who != "mongeul":
		who = ""
		mode = ""
		_settle(q)
		return
	_stand(q, HOME, .7)
	q.erase("secret")
	who = ""
	mode = ""
	_hat(true)
	for s in flock.all:
		if s.act == "stay":
			s.act = "graze"

# ---- small steps the chapters are written in
func _done(v) -> void:
	mode = ""
	page.go.emit(v)
func say(l: Array) -> void:
	while true:
		_box()
		mode = "talk"
		var mine := run
		main.show_lines(l.map(func(s): return str(s).replace("{me}", main.NAMES[main.me.who])), func():
			if mode == "talk" and mine == run:
				_done(true))
		if await page.go:
			return
		await press("이어서 듣기")
var offered := 2
var eyes := false # turned to something that is not you
var beside := false # side by side with you: the head turns to you when they speak, the feet do not
func ask(a: String, b: String, c := "") -> int:
	while true:
		_box()
		offered = 3 if c else 2
		main.hud.speaker(who, her().name, [[a], [b], [c]].slice(0, offered))
		main.hud.more.visible = false
		main.hud.picks.visible = true
		mode = "ask"
		var v = await page.go
		if v is int:
			main.hud.picks.visible = false
			return v
		await press("이어서 듣기")
	return 0
func _box() -> void:
	eyes = false
	var q := her()
	var h: Hud = main.hud
	main.mate = q
	main.talking = true
	main.P.goal = null
	h.moods.visible = false
	h.speaker(who, q.name, [])
	h.picks.visible = false
	h.box.visible = true
	h.hush(who)
	for b in h.bars:
		b.visible = false
func shut() -> void:
	main.end_talk()
## Looking at what is in their hands, and not at you: only while nothing is being said, and only if they were turned to it.
func busy_with(w: String) -> bool:
	return running() and who == w and (beside or eyes and not main.hud.box.visible)
## Only looking, nothing to press.
func quiet() -> void:
	main.mate = her()
	main.talking = true
	main.hud.box.visible = false
	for b in main.hud.bars:
		b.visible = false
func wait(s: float) -> void:
	mode = "time"
	t = s
	await page.go
func until(f: Callable) -> void:
	mode = "until"
	test = f
	await page.go
func press(s: String, where := Callable()) -> void:
	mode = "press"
	prompt = s
	press_at = where if where.is_valid() else func(): return main.P.p.distance_to(her().p) < 2.6
	await page.go
func to(p: Vector2, v := 1.5) -> void: # and when they are there
	var q := her()
	if q.act == "sit":
		_stand(q, q.p, q.home)
	walk = p
	pace = v
	await until(func(): return walk == null)
func hands(clip: String) -> void: # your own
	main.P.goal = null
	main.play._work(clip, Callable())
	await until(func(): return main.play.job.is_empty())
func theirs(clip: String) -> void:
	var f: Figure = her().fig
	f.clip = clip
	await wait(Figure.clips()[clip].t)
	if f.clip == clip:
		f.clip = ""
func with_you() -> void:
	await until(func(): return main.P.p.distance_to(her().p) < 3.4 and main.P.act != "work")
func turn_to(p: Vector2) -> void:
	eyes = p.distance_to(main.P.p) > .05
	her().home = atan2(p.x - her().p.x, p.y - her().p.y)
func call_out(s: String) -> void:
	main.hud.bubble(who, s)
func voice(s: String, at: Vector3) -> void:
	echo = at
	main.hud.bubble("echo", s)
## Her hat, on her head or off it.
func _hat(on: bool) -> void:
	for n in mongeul().fig.sk.get_children():
		if n is MeshInstance3D and n.mesh and n.mesh.resource_path.ends_with("-hat.res"):
			n.visible = on
	if on and hung:
		hung.queue_free()
		hung = null
func _stand(q: Dictionary, p: Vector2, a: float) -> void:
	Place.drop_solid(q.who)
	q.p = p
	q.home = a
	q.act = "idle"
	q.v = 0.
	q.fig.pose = "chair"
	q.fig.root.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
	q.fig.root.rotation.y = a
	Place.put_solid(q.who, [p.x, p.y, .3, 0., 0.])
func _sit(q: Dictionary, p: Vector2, a: float, pose := "hug") -> void:
	_stand(q, p, a)
	q.fig.pose = pose
	q.act = "sit"
func you_sit(p: Vector2, a: float, pose := "") -> void:
	main.glide(p)
	main.P.want = a
	main.P.fig.pose = pose if pose else Figure.FLOOR[main.me.who]
	main.P.act = "sit"

# ---- 14
func hiding() -> bool:
	return not running() and ready("mongeul") == 14
func _hide() -> void:
	var q := mongeul()
	_sit(q, HIDE, .5)
	q.secret = true
	for s in flock.all:
		if s.p.distance_to(HIDE) < .85 or s.i in [1, 2, 5, 8]:
			for i in 60:
				var e: Vector2 = HIDE + Vector2.from_angle(s.i * 1.7 + i * .8) * (1.05 + i * .03)
				if Flock.inside(e, .2) and Place.stand(e, .28) and not flock.all.any(func(o): return o != s and o.p.distance_to(e) < .85):
					s.p = e
					break
			flock.lie(s)
			s.low = 1.
			s.t = 900.
func _one(r: int) -> void:
	main.hud.hush("sheep")
	await wait(.3)
	await say(["…음. 방금 나 세었지. 몇 번째였어?", "나도 풀을 먹어야 하나… 양으로 세었잖아.", "괜찮아. 걔네도 가끔 나를 세거든.", "모자에 풀 붙었어? 안 보여. 내 머리 위라서."])
	var a: int = await ask("모자를 털어 줄게.", "옆에 나도 누울래.")
	if a == 0:
		quiet()
		await hands("dust")
		await say(["…간지러워.", "아, 하나는 남겨 줘. 오늘 여기 있었다는 표시야."])
	else:
		quiet()
		_sit(her(), HIDE, .5, "lie")
		you_sit(HIDE + BY, .5, "lie")
		await wait(2.2)
		await say(["응. 거기 비었어.", "구름 하나 간다. 둘. …셋은 양이네."])
	await say(["또 와. 발밑만 보고."])
	_finish(r, a)

# ---- 30
const CALLS := [["구름, 보리, 콩떡, 뭉치.", "솜, 밤톨, 두부."], ["누룽지, 이불, 새벽, 하품.", "조약돌, 미역, 방울."], ["도토리, 감자, 고구마.", "안개, 호빵, 꼬마—."]]
const BESIDE := ["대답은 안 해. 근데 와.", "두부는 늘 두 번 불러야 해. 봐, 이제 오잖아.", "꼬마는 자기 이름이 제일 긴 줄 알아."]
func _come(i: int) -> void:
	for k in flock.all.size():
		if k / 7 == i:
			var at_ := Vector2(-78.2, 30.6) + Vector2.from_angle(k * 2.4) * (.5 + .42 * sqrt(float(k)))
			for j in 40:
				if Flock.inside(at_, .25) and Place.stand(at_, .28):
					break
				at_ = at_.lerp(Vector2(-80.2, 28.6), .12)
			flock.call_(flock.all[k], at_)
func _side(p: float, out := .55) -> Vector2: # beside the gate, on the pasture's side
	return Flock.GATE + Flock.ALONG * p + Vector2(-Flock.ALONG.y, Flock.ALONG.x) * out
func _two(r: int) -> void:
	main.sky.scene = "dusk"
	await say(["응. 세는 거 아니고 부르는 거야. 세면 졸리잖아.", "울타리 따라 돌자. 세 군데만 가면 다 와."])
	shut()
	for i in 3:
		main.toast("몽글을 따라가요")
		await to(Vector2(-77.1, 31.7) if i == 0 else POINTS[i - 1].lerp(POINTS[i], .5), 1.9)
		await to(POINTS[i], 1.9)
		await with_you()
		turn_to(Vector2(-79.5, 27.5))
		await press("같이 부르기")
		call_out(CALLS[i][0])
		her().fig.clip = "holler"
		await hands("holler")
		her().fig.clip = ""
		main.hud.bubble(main.me.who, CALLS[i][1])
		_come(i)
		await wait(2.6)
		call_out(BESIDE[i])
		await wait(2.4)
	await to(_side(2.1, .9), 1.7)
	turn_to(Flock.GATE + Flock.ALONG * .7)
	await with_you()
	await say(["…안개, 호빵, 꼬마. 스물. 손가락 다 접었다."])
	# the empty beat after the twentieth
	quiet()
	turn_to(Flock.GATE + Flock.ALONG * 1.3)
	flock.want_open = AJAR
	await wait(.36) # her eyes first, then the hand,
	her().fig.clip = "door"
	await wait(.52) # and a mouth that shuts on something
	call_out("…")
	await wait(.52)
	her().fig.clip = ""
	var a: int = await ask("문을 잡을게.", "여기 같이 있을게.")
	quiet()
	await wait(.5)
	turn_to(main.P.p)
	await wait(.7)
	if a == 0:
		main.glide(_side(1.35, .75))
		main.face(main.P, Flock.GATE + Flock.ALONG * 1.3)
		await hands("door")
		await say(["고마워. 오늘도 조금 열어 둘래. 바람 들어오게.", "아까 그 이름은… 나중에 들려줄게."])
	else:
		_sit(her(), _side(2.55, .72), -1.2)
		you_sit(_side(1.75, .78), -1.2)
		await wait(1.6)
		await say(["응. 그냥 있어 줘.", "아까 그 이름은… 나중에 들려줄게."])
	_finish(r, a)

# ---- 45
const FINDS := [[Vector2(-79.1, 24.2), "멜빵 단추예요.", "아, 그거 찾고 있었어. …작년에."], [Vector2(-82.6, 25.7), "도토리예요. 누가 숨겨 둔 것 같아요.", "덮어 줘. 걔도 찾을 거야."], [Vector2(-81.2, 31.), "흙투성이 방울이에요. 흔들어도 소리가 안 나요.", ""]]
func _three(r: int) -> void:
	await say(["왔다. 어제부터 뭐가 반짝여. 저기 풀밭에.", "난 저쪽부터 볼게. 넌 반짝이는 데로 가 봐."])
	shut()
	for i in FINDS.size():
		var g := Goods.make("glint")
		main.add_child(g)
		var p: Vector2 = FINDS[i][0]
		g.position = Vector3(p.x, Place.walk_y(p.x, p.y) + .2, p.y)
		glints.append({n = g, p = p})
	await to(Vector2(-77.1, 31.7), 1.8)
	await to(Vector2(-79.8, 29.2), 1.6)
	main.toast("풀밭에서 반짝이는 곳을 살펴봐요")
	for i in 3: # whichever comes third is the bell
		var near := func() -> int:
			for k in glints.size():
				if main.P.p.distance_to(glints[k].p) < 1.15:
					return k
			return -1
		await press("살펴보기", func(): return near.call() >= 0)
		var k: int = maxi(0, near.call())
		glints[k].n.queue_free()
		glints.remove_at(k)
		await hands("plant")
		main.toast(FINDS[i][1])
		await wait(1.6)
		if FINDS[i][2]:
			call_out(FINDS[i][2])
	walk = main.P.p + (her().p - main.P.p).normalized() * 1.3
	await until(func(): return walk == null)
	await with_you()
	turn_to(main.P.p)
	quiet()
	call_out("…")
	await wait(1.8)
	await say(["그거, 달래 거야.", "스무 마리가 되기 전에 스물한 마리였어.", "달래는 문 닫는 걸 싫어했어. 그래서 늘 조금 열어 뒀지.", "걔가 오면 방울보다 문이 먼저 소리 났어. 머리로 밀고 들어왔거든.", "비가 많이 온 다음 날 불렀는데, 한 번이 비는 거야.",
		"오래전 일이야. 많이 찾으러 다녔어. 이제 안 다녀.", "대신 이름은 불러. 부르는 건 안 힘들거든.", "문을 닫으면, 왔다가 그냥 갈까 봐."])
	var a: int = await ask("방울을 닦아 둘까?", "이대로 둘까?")
	quiet()
	if a == 0:
		main.P.fig.give_prop(Goods.make("bell"))
		await hands("polish")
		main.P.fig.give_prop(null)
		voice("딸랑", main.P.fig.root.position + Vector3(0, 1.5, 0))
		await wait(1.4)
		await say(["…소리 난다.", "이런 소리였구나. 잊고 있었어."])
	else:
		await wait(1.)
		await say(["응. 이 흙도 그날 거니까.", "안 털래."])
	await say(["헛간 앞에 둘게. 볕 드는 데.", "고마워. 이름 물어봐 줘서."])
	_finish(r, a)

# ---- 60
func _four(r: int) -> void:
	mist = 1.
	await say(["{me}! 꼬마가 없어.", "아까부터 열아홉이야. 다시 불러도 열아홉이야.", "안개가… 내 목소리가 자꾸 돌아와."])
	var a: int = await ask("내가 먼저 불러 볼게.", "네가 부르면 내가 들을게.")
	await say(["응. 뛰자. 나도 뛸게."] if a == 0 else ["응. 넌 귀가 밝으니까. 크게 부를게."])
	shut()
	var l := flock.named("꼬마")
	lamb = {p = l.p, act = "graze", t = 4., low = 0., goal = null}
	l.p = LOST[2]
	l.act = "stay"
	l.goal = null
	l.t = 9999.
	l.low = 0.
	heel = true
	for i in 3:
		main.toast(["안개 속에서 꼬마를 찾아요", "소리가 가까워졌어요", "바로 앞이에요"][i])
		await press("꼬마 부르기" if a == 0 else "귀 기울이기", func(): return main.P.p.distance_to(LOST[i - 1] if i else her().p) < (4. if i else 9.))
		if a == 0:
			main.hud.bubble(main.me.who, "꼬마야—!")
			await hands("holler")
		else:
			call_out("꼬마야—!")
			await theirs("holler")
		var way: Vector2 = LOST[i] - main.P.p
		var e: Vector2 = main.P.p + way.normalized() * minf(way.length(), 5.)
		voice("매—" if i < 2 else "매!", Vector3(e.x, Place.walk_y(e.x, e.y) + 1.3, e.y))
		flock.look_up(l, 6.)
		if i < 2:
			var at_: Vector2 = LOST[i]
			await until(func(): return main.P.p.distance_to(at_) < 3.2)
	await until(func(): return main.P.p.distance_to(l.p) < 2.4)
	heel = false
	walk = l.p + (her().p - l.p).normalized() * .95
	pace = 3.2
	await until(func(): return walk == null)
	turn_to(l.p)
	flock.look_up(l, 60.)
	await with_you()
	quiet()
	her().fig.clip = "pat"
	await hands("pat")
	her().fig.clip = ""
	await say(["꼬마야. …응. 여기 있었네.", "달래랑 얘는 달라. 얘는 우리 목소리 들으면 꼭 한쪽 귀부터 들어.", "나 뛰는 거 처음 봤지. 나도 처음이야.", "가자. 다들 기다려."])
	shut()
	lamb_with = true
	main.toast("꼬마와 함께 울타리 문으로 돌아가요")
	heel = true
	await until(func(): return main.P.p.distance_to(Vector2(-79.3, 30.6)) < 2.6)
	heel = false
	mist = 0.
	flock.call_(l, Vector2(-80.4, 29.6))
	lamb_with = false
	await to(_side(1.7, 1.6), 2.)
	await with_you()
	turn_to(main.P.p)
	await say(["스물.", "아니, 스물하나인가. 너까지."])
	_finish(r, a)

# ---- 100
func _five(r: int) -> void:
	var held := pick_of(who, 30) == 0
	main.sky.scene = "dusk"
	flock.want_open = AJAR
	await say(["왔네. 오늘은 내가 다 부를게.", "너는 문 잡아 줘. 그때처럼." if held else "너는 우리 자리에 있어 줘. 그때처럼."])
	shut()
	await to(Vector2(-77.1, 31.7), 1.6)
	await to(_side(2.55, .85), 1.4)
	turn_to(Vector2(-80., 28.))
	main.toast("울타리 문으로 가요")
	var place := _side(1.35, .75) if held else _side(1.75, .78)
	await press("문 잡기" if held else "옆에 앉기", func(): return main.P.p.distance_to(place) < 2.6)
	quiet()
	if held:
		main.glide(place)
		main.face(main.P, Vector2(-80., 28.))
		await hands("door")
	else:
		you_sit(place, -1.2)
		await wait(1.2)
	for i in 3:
		call_out(CALLS[i][0])
		her().fig.clip = "holler"
		_come(i)
		await wait(2.1)
		her().fig.clip = ""
		call_out(CALLS[i][1])
		await wait(2.)
	turn_to(Flock.GATE + Flock.ALONG * 1.3)
	await wait(.88)
	call_out("…")
	await wait(1.6)
	turn_to(main.P.p)
	await say(["…{me}."])
	var a: int = await ask("응, 여기 있어.", "손을 높이 들어 보이기")
	quiet()
	if a == 1:
		main.stop()
		main.P.act = "wave"
		await wait(1.1)
		her().hi = 1.6 # an empty hand, held up like yours
		await wait(1.7)
		main.P.act = "idle"
	else:
		main.hud.bubble(main.me.who, "응, 여기 있어.")
		await wait(1.6)
	await say(["다 왔네.", "오늘은 닫아도 되겠다."])
	quiet()
	main.stop()
	main.glide(_side(1., 1.2))
	turn_to(Flock.GATE + Flock.ALONG * .9)
	her().fig.clip = "door"
	flock.want_open = 0.
	await until(func(): return flock.open_ <= 0.)
	her().fig.clip = ""
	var g := Flock.GATE + Flock.ALONG * 1.3
	voice("딸깍", Vector3(g.x, Place.walk_y(g.x, g.y) + 1.1, g.y))
	await wait(1.9)
	turn_to(main.P.p)
	if rec(who).get("seat", false):
		await say(["방석, 깔고 앉아 봤어? 양들이 조금씩 냈어."])
	else:
		seat()
		await say(["방석 보냈어. 너희 집 창고에. 양들이 조금씩 냈어."])
	await say(["내일도 부를게.", "대답은, 하고 싶을 때만."])
	_finish(r, a)
# ---- and one morning after
const RAIL := Flock.GATE + Flock.ALONG * 1.52 # on the gate post
const FROM := Vector2(-78.2, 30.4)
const ON := Vector2(-81.2, 28.)
## She has gone in among them and left her hat behind.
func _strolls() -> void:
	var q := mongeul()
	_stand(q, FROM, atan2(ON.x - FROM.x, ON.y - FROM.y))
	q.secret = true
	_hat(false)
	hung = Node3D.new()
	main.add_child(hung)
	var m := MeshInstance3D.new()
	m.mesh = load("res://people/%s-hat.res" % ("mongeul_w" if q.fig.wears.get("coat", "") == "mongeul_w" else "mongeul"))
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://shaders/doll.gdshader")
	mt.set_shader_parameter("tex", m.mesh.get_meta("tex")[0])
	m.material_override = mt
	hung.add_child(m)
	m.position = -m.mesh.get_aabb().get_center()
	hung.position = Vector3(RAIL.x, Place.walk_y(RAIL.x, RAIL.y) + 1.19, RAIL.y)
	hung.rotation = Vector3(.1, 2.2, .08)
func _six(r: int) -> void:
	var q := her()
	quiet()
	main.face(main.P, q.p)
	main.hud.bubble(main.me.who, "몽글아.")
	walk = null
	await wait(.8)
	turn_to(main.P.p)
	await wait(.7)
	await say(["…응. 여기 있어."])
	shut()
	main.toast("울타리에 모자가 걸려 있어요")
	await press("모자 챙기기", func(): return main.P.p.distance_to(RAIL) < 1.7)
	await hands("door")
	if hung:
		hung.visible = false
	await press("모자 내밀기", func(): return main.P.p.distance_to(q.p) < 1.9)
	quiet()
	var near: Vector2 = q.p + (main.P.p - q.p).normalized() * .72
	if Place.stand(near, .22):
		main.glide(near)
	turn_to(main.P.p)
	main.P.fig.clip = "door"
	await wait(.8)
	q.fig.clip = "door" # not the hat; the sleeve
	await wait(.9)
	await say(["모자는 이따 줘도 돼.", "…한 번만 더 불러 줄래?"])
	q.fig.clip = ""
	shut()
	await press("한 번 더 부르기")
	quiet()
	main.hud.bubble(main.me.who, "몽글아.")
	await wait(.22) # at the first sound of it
	q.hi = 1.9
	call_out("응.")
	await wait(2.4)
	if r != run:
		return
	rec(who).coda = true
	shut()
	main.keep()
	main.toast("%s의 이야기 · %s" % [main.bond.name_of(who), CODA[who]])
	main.hud.heart(q.fig)
	_hat(true)
	mode = "home"
	walk = HOME
	pace = 1.2
## The gate by day and in the evening. She used to leave it open a hand's breadth; since the last chapter she shuts it, once, and looks round for you.
func _evenings(dt: float) -> void:
	var late: bool = main.sky.time != "day"
	var shuts: bool = has("mongeul") and int(rec("mongeul").done) >= Bond.STEPS.size()
	if not late or not shuts:
		flock.want_open = AJAR if late else 1.
		calls_t = -1.
		return
	var q := mongeul()
	var d: float = main.P.p.distance_to(q.p)
	var see: bool = d < 13. and not main.shop.inside() and not main.title.visible
	if evening == Purse.day() or not see and flock.open_ <= 0.:
		flock.want_open = 0.
		return
	if not see:
		if d > 24.: # what nobody sees is simply done
			flock.want_open = 0.
		return
	if main.talking or q.get("secret", false):
		return
	if calls_t < 0.:
		calls_t = 0.
		call_out("…안개, 호빵, 꼬마, %s." % main.NAMES[main.me.who])
	var was := calls_t
	calls_t += dt
	if calls_t >= 1.5 and flock.want_open > 0.:
		flock.want_open = 0.
	if gate_was > 0. and flock.open_ <= 0.:
		voice("딸깍", Vector3(Flock.GATE.x, Place.walk_y(Flock.GATE.x, Flock.GATE.y) + 1.1, Flock.GATE.y))
	gate_was = flock.open_
	if was < 3. and calls_t >= 3.: # and a hand goes up to you
		q.hi = 1.8
	if calls_t >= 5.:
		evening = Purse.day()
## The cushion comes once, with the letter or with the last chapter, whichever is first.
func seat() -> bool:
	var s := rec("mongeul")
	if s.get("seat", false):
		return false
	s.seat = true
	var h: Dictionary = main.homes.of(main.me.who)
	h.box["cloudseat"] = int(h.box.get("cloudseat", 0)) + 1
	main.keep()
	return true

# ---- what stays
func _clear_glints() -> void:
	for g in glints:
		g.n.queue_free()
	glints = []
func _leave(k: String, p: Vector2, up := 0., a := 0., size := 1.) -> Node3D:
	var n := Goods.make(k)
	main.add_child(n)
	n.position = Vector3(p.x, Place.walk_y(p.x, p.y) + up, p.y)
	n.rotation.y = a
	n.scale = Vector3.ONE * size
	kept.append(n)
	return n
## Only for the one who was there; nobody trips over them.
func marks() -> void:
	for n in kept:
		if is_instance_valid(n):
			n.queue_free()
	kept = []
	if tales:
		tales.marks()
	if beam:
		beam.marks()
	if crumb:
		crumb.marks()
	if seeds:
		seeds.marks()
	if errand:
		errand.marks()
	if not main.bond.all().has("mongeul") or not has("mongeul"):
		return
	match pick_of("mongeul", 14):
		0:
			var on := BoneAttachment3D.new()
			mongeul().fig.sk.add_child(on)
			on.bone_name = "head"
			var g := Goods.make("sprout")
			g.scale = Vector3.ONE * 1.25
			g.position = Vector3(.2, .62, .2)
			g.rotation = Vector3(.5, .4, -.5)
			on.add_child(g)
			kept.append(on)
		1:
			_leave("nest", HIDE)
			_leave("nest", HIDE + BY, 0., 1.)
	match pick_of("mongeul", 30):
		0:
			var w := Goods.make("wrap")
			w.position = Vector3(1.28, .7, .09)
			flock.gate.add_child(w)
			kept.append(w)
		1:
			_leave("nest", _side(2.55, .72))
			_leave("nest", _side(1.75, .78), 0., 1.)
	if pick_of("mongeul", 45) >= 0:
		var a := atan2(OUT.x, OUT.y)
		_leave("bell" if pick_of("mongeul", 45) == 0 else "bell_mud", Flock.HAY[0], .985, a + .3, 1.5)
		if pick_of("mongeul", 45) == 1 and (int(rec("mongeul").done) > 3 or Purse.day() > int(rec("mongeul").day)):
			_leave("daisy", Flock.HAY[0] + Vector2(.09, -.13), .97, a, .5)
	if pick_of("mongeul", 60) >= 0:
		_leave("prints", Vector2(-82.6, 27.2), .004, 2.25)
		var on := Vector2(sin(2.25), cos(2.25))
		if pick_of("mongeul", 60) == 0: # you went first, calling
			for i in 4:
				_leave("soles", Vector2(-82.6, 27.2) + on * (.5 + .55 * i) + Vector2(on.y, -on.x) * .42, .004, 2.25)
		else: # you stood listening, turned to where it came from
			for q in [[.9, 1.2], [1.75, 3.5]]:
				_leave("soles", Vector2(-82.6, 27.2) + on * float(q[0]) + Vector2(on.y, -on.x) * .42, .004, float(q[1]))

# ---- in the main loop
func offer() -> Array:
	if running():
		return ["story", prompt] if mode == "press" and press_at.call() else []
	if visit.offer():
		return visit.offer()
	if tales.offer():
		return tales.offer()
	if hung and main.P.p.distance_to(mongeul().p) < 9.:
		return ["story", "“몽글아.”"]
	if hiding():
		var q := mongeul()
		if q.get("secret", false) and main.P.p.distance_to(q.p) < 1.25:
			return ["story", "살펴보기"]
		var s := flock.near(main.P.p, 1.1)
		if s and s.p.distance_to(HIDE) < 3.:
			return ["story", "살펴보기"]
	return []
func pressed() -> void:
	if running():
		if mode == "press" and press_at.call():
			_done(true)
		return
	if visit.pressed() or tales.pressed():
		return
	if hung:
		main.stop()
		who = "mongeul"
		step_ = 0
		run += 1
		_six(run)
		return
	if hiding():
		var q := mongeul()
		if main.P.p.distance_to(q.p) < 1.25:
			main.stop()
			main.face(main.P, q.p)
			begin("mongeul")
			return
		var s := flock.near(main.P.p, 1.1)
		if s:
			looked[s.name] = true
			flock.look_up(s, 3.)
			main.face(main.P, s.p)
			voice(["…매.", "음매.", "…"][s.i % 3], flock.at(s))
			main.toast("%s. 양이 맞아요" % Talk.is_(s.name))
## Holding still while something is said or shown.
func picked(i: int) -> bool:
	if mode != "ask":
		return false
	if i < offered:
		_done(i)
	return true
func step(dt: float) -> void:
	apart = _apart()
	visit.step(dt)
	nests.step(dt)
	arrival.step(dt)
	seeds.step(dt)
	tales.step(dt)
	beam.step(dt)
	stay.step(dt)
	settle.step(dt)
	supper.step(dt)
	errand.step(dt)
	days.step(dt)
	main.sky.mist = move_toward(main.sky.mist, mist, dt * .45)
	for g in glints:
		g.n.rotation.z += dt * 1.6
		g.n.scale = Vector3.ONE * (1.1 + .5 * sin(Time.get_ticks_msec() * .006 + g.p.x * 3.))
	if not running():
		_evenings(dt)
		var away: bool = main.shop.inside() or main.title.visible or main.P.p.distance_to(HOME) > 24. and main.P.p.distance_to(HIDE) > 24.
		if hung:
			var q := mongeul()
			if main.sky.time != "day" and away:
				_stand(q, HOME, .7)
				q.erase("secret")
				_hat(true)
			elif main.P.p.distance_to(q.p) < 12. and q.p.distance_to(ON) > .1: # going on, slowly, with her back to you
				walk = ON
				pace = .55
				way = stroll
				_walk(dt, q)
				stroll = way
				halt()
		elif away and main.sky.time == "day" and coda("mongeul") and not mongeul().get("secret", false):
			_strolls()
		if hiding():
			var q := mongeul()
			if not q.get("secret", false) and (main.shop.inside() or main.title.visible or main.P.p.distance_to(q.p) > 24. and main.P.p.distance_to(HIDE) > 24.):
				_hide()
			if q.get("secret", false) and not said_gone and not main.talking and main.P.p.distance_to(HOME) < 5.:
				said_gone = true
				main.toast("몽글이 안 보여요. 풀밭 어딘가에 있나 봐요")
		return
	if _gone():
		leave_off()
		return
	_walk(dt)
	if lamb_with and together(main.P.p, flock.named("꼬마").p):
		var l := flock.named("꼬마")
		var d: Vector2 = main.P.p - l.p
		if d.length() > 1.2:
			flock.call_(l, main.P.p - d.normalized() * .9)
	match mode:
		"talk", "ask":
			if not main.talking: # Esc: they wait for you to come back
				_done(null if mode == "ask" else false)
		"time":
			t -= dt
			if t <= 0.:
				_done(true)
		"until":
			if test.call():
				_done(true)
		"home":
			if walk == null:
				_home()
const FAR := 60. # nobody walks further than this in one go within a chapter
## Two places one can walk between: under the same roof or both under the sky, and not at the two ends of the world.
static func together(a: Vector2, b: Vector2) -> bool:
	return a.is_finite() and b.is_finite() and Shop.inside_at(a) == Shop.inside_at(b) and a.distance_to(b) < FAR
func _walk(dt: float, q := her()) -> void:
	if heel and (not together(q.p, main.P.p) or q.get("rest", 0.) > main.sky.clock): # you are in another house, or where nobody can follow: they wait where they are
		walk = null
	elif heel and walk == null and q.p.distance_to(main.P.p) > 2.5:
		walk = main.P.p + (q.p - main.P.p).normalized() * 1.7
	if walk == null:
		q.v = move_toward(q.get("v", 0.), 0., dt * 9.)
		way = []
		return
	if heel:
		walk = main.P.p + (q.p - main.P.p).normalized() * 1.7
		pace = maxf(1.8, main.P.v + .3)
	if walk.distance_to(q.p) < .1:
		walk = null
		way = []
		q.erase("stuck")
		q.v = 0.
		Place.put_solid(q.who, [q.p.x, q.p.y, .3, 0., 0.])
		return
	Place.drop_solid(q.who)
	if way and (way[-1].distance_to(walk) > (1.5 if heel else .05) or way.size() == 1 and heel):
		way = []
	if not way and not _clear(q.p, walk):
		way = _round(q.p, walk)
		if way.is_empty(): # there is none
			_no_way(q)
			return
	while way.size() > 1 and (q.p.distance_to(way[0]) < .08 or q.p.distance_to(way[0]) < .4 and _clear(q.p, way[1])):
		way.pop_front()
	var e: Vector2 = (way[0] if way else walk) - q.p
	q.v = move_toward(q.get("v", 0.), minf(pace, walk.distance_to(q.p) * 3. + .3), dt * 6.)
	var to_: Vector2 = q.p + e.normalized() * minf(q.v * dt, e.length())
	var got := Place.slide(q.p, to_, Place.walk_y(q.p.x, q.p.y), .22)
	q.lost = q.get("lost", 0.) + dt if got.distance_to(q.p) < q.v * dt * .3 else 0.
	if q.lost > 1.2 and (not heel and way.size() < 2 and walk.distance_to(q.p) < 1. or not Place.stand(q.p, .22) and not _aboard(q.p)): # the place itself: close in beside a table, on the edge of a mat. Or up from such a place
		got = to_
	elif q.lost > 1.2: # somebody has stepped into the way: another one, a few times. Never through a wall
		q.lost = 0.
		way = []
		q.stuck = q.get("stuck", 0) + 1
		if q.stuck > 4:
			_no_way(q)
			return
	for s in flock.all: # they make way for her too
		var d: Vector2 = s.p - got
		if d.length() < .55 and s.act != "lie":
			var o: Vector2 = s.p + d.normalized() * dt * 1.6
			if Place.stand(o, .2):
				s.p = o
	q.home = lerp_angle(q.home, atan2(e.x, e.y), minf(1., dt * 9.))
	q.p = got
	q.fig.root.position = Vector3(got.x, Place.walk_y(got.x, got.y), got.y)
## No chapter may hang on it, and nobody goes through a wall for it: who follows you waits, who was on the way home is home, and a scene is broken off, to be begun again.
func _no_way(q: Dictionary) -> void:
	push_warning("no way for %s from %s to %s" % [q.who, q.p, walk])
	q.v = 0.
	q.erase("lost")
	q.erase("stuck")
	Place.put_solid(q.who, [q.p.x, q.p.y, .3, 0., 0.])
	var follows := heel
	if follows:
		q.rest = main.sky.clock + 3.
	walk = null
	way = []
	if follows or not running() or q != her():
		return
	if mode == "home":
		_home()
	elif arrival.stage == "" and step_ > 0: # what is no chapter goes on from where they stand
		leave_off()
func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / .25)
	var y := Place.walk_y(a.x, a.y)
	for i in range(1, n):
		var c := a.lerp(b, float(i) / n)
		var h := Place.walk_y(c.x, c.y)
		if absf(h - y) > .36 or not Place.stand(c, .24) and not _aboard(c):
			return false
		y = h
	return true
const CELL := .35
## On the planks of a pier or a bridge, with room for the feet.
func _aboard(c: Vector2) -> bool:
	return Place.span(c.x, c.y).size() > 0 and Place._ok(c, c, Place.walk_y(c.x, c.y), .22)
const MOST := 5000 # cells looked at before one says there is no way
static var widest := 0 # the largest search so far: for the checks
func _round(a: Vector2, b: Vector2) -> Array: # [] when there is no such way
	if not together(a, b):
		return []
	# only the cells on the way are ever looked at: a whole field of them would be seen as a stop
	var high := {} # how high one stands there; INF where nobody does
	var h := func(k: Vector2i) -> float:
		if not high.has(k):
			var c := a + Vector2(k) * CELL
			high[k] = Place.walk_y(c.x, c.y) if Place.stand(c, .25) or _aboard(c) else INF
		return high[k]
	var near := func(p: Vector2, more: float) -> Array: # free cells about it: the nearest, and those hardly further. Among rocks and tables it may lead nowhere
		var c := Vector2i(((p - a) / CELL).round())
		var o_ := []
		for x in range(-4, 5):
			for y in range(-4, 5):
				if h.call(c + Vector2i(x, y)) < INF:
					o_.append([p.distance_to(a + Vector2(c + Vector2i(x, y)) * CELL), c + Vector2i(x, y)])
		o_.sort()
		return o_.filter(func(q): return q[0] <= o_[0][0] + more)
	var ends := {}
	for q in near.call(b, .1 if Place.stand(b, .25) or _aboard(b) else .5):
		ends[q[1]] = true
	var cost := {}
	var from := {}
	var todo := {} # by how long the whole would be
	var low := 1 << 30
	var add := func(k: Vector2i, u: float) -> int:
		var at := int((u + (a + Vector2(k) * CELL).distance_to(b) * 1.05) / .2)
		if not todo.has(at):
			todo[at] = []
		todo[at].append(k)
		return at
	for q in near.call(a, .1 if Place.stand(a, .25) or _aboard(a) else .7):
		cost[q[1]] = q[0]
		low = mini(low, add.call(q[1], q[0]))
	var done := {}
	var got = null
	var most := low + 400
	while low < most and ends and done.size() < MOST:
		if not todo.get(low):
			low += 1
			continue
		var k: Vector2i = todo[low].pop_back()
		if done.has(k):
			continue
		done[k] = true
		if ends.has(k):
			got = k
			break
		var y: float = h.call(k)
		for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var n := k + v
			if done.has(n) or absf(h.call(n) - y) > .36 or v.x and v.y and (absf(h.call(k + Vector2i(v.x, 0)) - y) > .36 or absf(h.call(k + Vector2i(0, v.y)) - y) > .36):
				continue
			var u: float = cost[k] + Vector2(v).length() * CELL
			if u < cost.get(n, INF):
				cost[n] = u
				from[n] = k
				low = mini(low, add.call(n, u))
	widest = maxi(widest, high.size())
	if got == null:
		return []
	var l := [a + Vector2(got) * CELL]
	while from.has(got):
		got = from[got]
		l.push_front(a + Vector2(got) * CELL)
	var o := []
	var at_ := a
	for i in range(1, l.size()): # only the corners
		if not _clear(at_, l[i]):
			o.append(l[i - 1])
			at_ = l[i - 1]
	o.append(b)
	return o
