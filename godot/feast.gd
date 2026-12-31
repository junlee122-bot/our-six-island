class_name Feast extends RefCounted
## A friend's birthday: one cake on the plaza from five in the morning to five the next, however many have the same day, and for each of them a name and a candle of their own.
## The day decides it and nothing else (Year.FRIENDS), so everybody finds the same cake without anybody having to lay it. What you do for one of them is written
## down for that one alone: r.feast = {"2027": {dowon: 1}}. Nothing is won, and nothing is asked of whoever does not come by.
const AT := Vector2(-4.8, -.9) # on the plaza, clear of every road the neighbours walk
const FACE := -2.0 # the names look to the west side of the square, where you come to read them
const TOP := .705 # of the table
const CAKE := TOP + .335
const SEED := Vector2(-34.75, -8.35) # the board beside the door of the seed shop
static var who: Array = [] # whose day it is
var main: Node3D
var up := [] # for whom the table is laid
var n: Node3D
var flames := {}
var glow: OmniLight3D
var board: Node3D
var beat := 1.
var out := false # your own candle, blown out
var seen := {} # whose book you have opened by the cake: nobody has to write in it before there is cake

func _init(m: Node3D) -> void:
	main = m
	who = Year.born(Kst.day())
	main.shared.came.connect(func(kind, id, w, _v):
		if kind == "born" and id.get_slice("-", 2) == main.me.who and w != main.me.who and main.started and not (main.title.visible or main.talking or main.nap.step != "" or main.story.running()):
			main.toast("내 방명록에 %s의 한 줄이 늘었어요" % main.NAMES.get(w, w)))
## The tenth of July: the seed shop looks after itself.
static func rests() -> bool:
	return "hohyeon" in who
func step(dt: float) -> void:
	beat += dt
	for w in flames:
		var f: Node3D = flames[w]
		f.visible = lit(w)
		f.scale = Vector3(1., 1. + .16 * sin(beat * 11. + f.position.x * 40.), 1.) * 1.25
	if glow:
		glow.light_energy = (.08 + .3 * main.sky.glow) * flames.keys().filter(func(w): return lit(w)).size() / maxf(1., flames.size())
	if beat < 1.:
		return
	beat = fmod(beat, 1.)
	var now := Year.born(Kst.day())
	if now != who:
		who = now
		out = false
		seen = {}
	if (up != who or n != null and paper != _paper()) and (main.shop.inside() or main.P.p.distance_to(AT) > (1.7 if up.is_empty() else 26.) or not main.started): # never before your eyes, and never on your toes
		_lay()
	if (board != null) != rests() and (main.shop.inside() or main.P.p.distance_to(SEED) > 14. or not main.started):
		_board()
	if who and main.started and not (main.title.visible or main.talking or main.nap.step != "" or main.story.running()) and not book().has("said"):
		_note("said")
		main.toast("오늘은 %s 생일이에요. 광장에 케이크가 있어요" % ("내" if who == [main.me.who] else "%s의" % names(who)))
func names(l: Array) -> String:
	return "과 ".join(l.map(func(w): return main.NAMES[w])) if l.size() == 2 else ", ".join(l.map(func(w): return main.NAMES[w]))
## This year's page of it.
func book() -> Dictionary:
	return main.purse.mine().get("feast", {}).get(str(Kst.date().year), {})
static func clean(o) -> Dictionary:
	var l := {}
	if o is Dictionary:
		for y in o:
			if str(y).is_valid_int() and o[y] is Dictionary:
				l[str(y)] = {}
				for w in o[y]:
					if o[y][w] is float or o[y][w] is int:
						l[str(y)][str(w)] = int(o[y][w])
	return l
func _note(k: String) -> void:
	var r: Dictionary = main.purse.mine()
	var y := str(Kst.date().year)
	if not r.has("feast"):
		r.feast = {}
	if not r.feast.has(y):
		r.feast[y] = {}
	r.feast[y][k] = 1
	main.keep()
func lit(w: String) -> bool:
	return not out if w == main.me.who else book().has(w)

func _lay() -> void:
	if n:
		n.queue_free()
		n = null
		glow = null
		flames = {}
		Place.drop_solid("feast")
	up = who
	paper = _paper()
	if up.is_empty():
		return
	n = Node3D.new()
	main.add_child(n)
	n.position = Vector3(AT.x, Place.walk_y(AT.x, AT.y), AT.y)
	n.rotation.y = FACE
	Place.put_solid("feast", [AT.x, AT.y, .68, 0., 0.])
	_put("feasttable", Vector3.ZERO)
	_put("feastcake", Vector3(0, TOP, -.08))
	for i in up.size():
		var x := (i - (up.size() - 1) * .5)
		_put("feastcandle", Vector3(x * .1, CAKE, -.08))
		flames[up[i]] = _put("feastflame", Vector3(x * .1, CAKE + .112, -.08))
		var card := _put("feastname", Vector3(x * .34, TOP, .4))
		card.rotation.y = x * .3
		var l := Label3D.new()
		l.text = main.NAMES[up[i]]
		l.font = main.hud.ui
		l.font_size = 44
		l.pixel_size = .0015
		l.modulate = Color("#5c3f2a")
		l.outline_size = 0
		l.double_sided = false
		l.position = Vector3(0, .052, .0075)
		l.rotation.x = -.16
		card.add_child(l)
		if main.shared.books.has(SignPage.id(up[i], Kst.date().year)):
			_put("feastbook", Vector3(x * .94 if up.size() > 1 else .34, TOP, .24 if up.size() > 1 else .32)).rotation.y = x * .8 + .1
	glow = OmniLight3D.new()
	glow.light_color = Color("#ffca7a")
	glow.omni_range = 2.6
	glow.light_energy = 0.
	glow.position = Vector3(0, CAKE + .3, -.08)
	n.add_child(glow)
var paper := false # books lie on the table: the island's server knows of them
func _paper() -> bool:
	return who.any(func(w): return main.shared.books.has(SignPage.id(w, Kst.date().year)))
func _put(k: String, p: Vector3) -> Node3D:
	var o := Goods.make(k)
	n.add_child(o)
	o.position = p
	return o
func _board() -> void:
	if board:
		board.queue_free()
		board = null
		return
	board = Goods.make("restboard")
	main.add_child(board)
	board.position = Vector3(SEED.x, Place.walk_y(SEED.x, SEED.y), SEED.y)
	board.scale = Vector3.ONE * 2.3
	board.rotation.y = -.25
	var l := Label3D.new()
	l.text = "개인 기록"
	l.font = main.hud.ui
	l.font_size = 60
	l.pixel_size = .001
	l.modulate = Color("#5c3f2a")
	l.outline_size = 0
	l.double_sided = false
	l.position = Vector3(-.01, .14, .0095)
	l.rotation.x = -.12
	board.add_child(l)

# ---- what you can do there
## Whose candle is still dark: each is lit for one friend, and is remembered for that one.
func dark() -> String:
	for w in up if up == who else []: # after five the cake is only waiting to be cleared away
		if w != main.me.who and not lit(w):
			return w
	return ""
func offer() -> Array:
	if main.shop.inside():
		return []
	if board and main.P.p.distance_to(SEED) < 1.3:
		return ["feast", "안내판 읽기"]
	if n == null or main.P.p.distance_to(AT) > 1.75:
		return []
	if main.me.who in up and not out:
		return ["feast", "내 초 불기"]
	return ["feast", "%s의 초 켜기" % main.NAMES[dark()] if dark() else ("내 방명록 보기" if sheet() == main.me.who else "%s의 방명록에 적기" % main.NAMES[sheet()]) if sheet() else "케이크 한 조각 먹기"]
## Whose book is still to be opened: there are none on an island whose server knows of none.
func sheet() -> String:
	for w in up if up == who else []:
		var i := SignPage.id(w, Kst.date().year)
		if main.shared.books.has(i) and main.net.on():
			var l: Dictionary = main.shared.books[i]
			if seen.get(w, -1) != l.size() if w == main.me.who and l else w != main.me.who and not seen.has(w) and not l.has(main.me.who):
				return w
	return ""
func pressed() -> void:
	var o := offer()
	if o.is_empty():
		return
	main.stop()
	if board and main.P.p.distance_to(SEED) < 1.3:
		main.face(main.P, SEED)
		main.play._work("peep", func(): main.hud.note("개인 기록", "오늘은 가게를 쉽니다. 씨앗은 선반에서 고르시고, 값은 상자에 넣어 주십시오."), .6)
		return
	main.face(main.P, AT)
	if main.me.who in up and not out:
		main.play._work("peep", func():
			out = true
			main.toast("후우. 소원은 말하지 않아도 돼요"), .7)
		return
	var w := dark()
	if w:
		main.play._work("peep", func():
			if not w in up or book().has(w): # it has struck five meanwhile
				return
			_note(w)
			main.toast("%s의 초에 불을 켰어요" % main.NAMES[w]), .7)
		return
	var b := sheet()
	if b:
		seen[b] = main.shared.books[SignPage.id(b, Kst.date().year)].size()
		main.play._work("drawer", func(): pass, .5)
		main.play.job.after = func(): SignPage.open(main, b, Kst.date().year)
		return
	main.P.act = "eat"
	main.P.fig.serve("cakeslice")
	main.P.lock = 3.
	main.toast("딸기가 있는 조각이에요")
