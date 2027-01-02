class_name Letters extends RefCounted
## A week in December by the post office: a shelf with two bays, and a string of folded stars, mittens and boats over it.
## A letter is wrapped in a square of paper and one corner of it opens last (fold_paper.gd). To somebody who lives here: they answer the next morning. To yourself in a year. To a friend, if both take letters:
## each writes without seeing the other's, both say yes to the very two that lie there, and both are sent in one stroke by the server (moshi-server/src/post.ts).
## What you wrote and what you got is on your own page and stays there: r.fold = {to: {year: {who: letter}}, next: {year: letter}, got: {id: letter}, draft: {who: letter}}.
const KIND := "fold"
const SHELF := Vector2(21.3, -9.0)
const HOST := "charong"
const LINE := [Vector3(20.05, 2.5, -8.55), Vector3(22.75, 2.42, -8.55)]
const WORDS := 60
var main: Node3D
var n: Node3D
var hung := {} # who -> {node, v}
var lay := "" # what of it stands there: "", "week", "after"
var beat := 1.
var t := 0.
var stage := 0 # what you talk of with 차롱
# ---- what the island's server says
var known := false
var open := false
var ready := []
var pairs := {} # friend -> {mine: {v, s, may, n} or {}, n, yes, theirs}
var got := [] # [{id, from, v, s, may, day, watch, aloud}]
var sent := [] # [{id, to, may}]
var shown := [] # [{id, by, v, from, s}]
var asking := false
signal changed

func _init(m: Node3D) -> void:
	main = m
static func id(y := 0) -> String:
	return "fold-%d" % (y if y else Kst.date().year)
func up() -> bool:
	var p: Array = main.shared.plan.get(KIND, [])
	return p.size() == 2 and Kst.day() >= p[0] and Kst.day() <= p[1]
func after() -> bool: # the day after, and only if you had a part in it
	return Kst.day() == Kst.number(Kst.date().year, 12, 26) and (book().to.has(str(Kst.date().year)) or book().next.has(str(Kst.date().year)) or book().got.values().any(func(q): return Kst.date(int(q.day)).year == Kst.date().year))

# ---- your own page
static func _letter(q, more := []) -> Dictionary:
	if not q is Dictionary or not q.get("s") is String or FoldPaper.parse(q.get("v")).is_empty():
		return {}
	var o := {v = q.v, s = q.s.left(WORDS), day = int(q.day) if q.get("day") is float or q.get("day") is int else -1}
	for k in more:
		if k == "from":
			if q.get("from") is String:
				o.from = q.from
		elif q.get(k) is bool:
			o[k] = q[k]
	return o
static func clean(o) -> Dictionary:
	var l := {}
	if not o is Dictionary:
		return l
	for k in ["to", "next", "got", "draft"]:
		if not o.get(k) is Dictionary:
			continue
		for a in o[k]:
			if k == "to":
				var y := {}
				for w in o.to[a] if o.to[a] is Dictionary else {}:
					var q := _letter(o.to[a][w], ["back"])
					if q:
						y[str(w)] = q
				if y:
					l.get_or_add(k, {})[str(a)] = y
			else:
				var q := _letter(o[k][a], {next = ["out", "read"], got = ["from", "read", "may"], draft = ["may"]}[k])
				if q and (k != "got" or q.has("from")):
					l.get_or_add(k, {})[str(a)] = q
	return l
func book() -> Dictionary: # to be looked into; write only through put()
	var r: Dictionary = main.purse.mine().get("fold", {})
	return {to = r.get("to", {}), next = r.get("next", {}), got = r.get("got", {}), draft = r.get("draft", {})}
func _put(path: Array, q) -> void:
	var r: Dictionary = main.purse.mine().get_or_add("fold", {})
	for k in path.slice(0, -1):
		r = r.get_or_add(k, {})
	if q == null:
		r.erase(path[-1])
	else:
		r[path[-1]] = q
	main.keep()

# ---- to somebody who lives here, and to yourself in a year
func folk() -> Array:
	return Cast.ids().filter(func(w): return main.bond.met(w))
func wrote(w: String, y := 0) -> Dictionary:
	return book().to.get(str(y if y else Kst.date().year), {}).get(w, {})
func to_folk(w: String, v: String, s: String) -> bool:
	if not up() or not w in folk() or wrote(w) or s.strip_edges() == "" or FoldPaper.parse(v).is_empty():
		return false
	_put(["to", str(Kst.date().year), w], {v = v, s = s.strip_edges().left(WORDS), day = Kst.day(), back = false})
	return true
func to_next(v: String, s: String) -> bool: # until the week is over it may be written anew
	var y := str(Kst.date().year)
	if not up() or s.strip_edges() == "" or FoldPaper.parse(v).is_empty() or book().next.get(y, {}).get("out", false):
		return false
	_put(["next", y], {v = v, s = s.strip_edges().left(WORDS), day = Kst.day(), out = false, read = false})
	return true
## Has it come? Of last year's, from the nineteenth on, and ever after.
func arrived(y) -> bool:
	return Kst.day() >= Kst.number(int(y) + 1, 12, 19)
func take_out(y: String) -> void: # sooner than it was meant to be: then it has been read, and does not come again
	var q: Dictionary = book().next.get(y, {})
	if q and not q.get("out", false):
		q.out = true
		q.read = true
		main.keep()
## With the morning's post: whoever got one answers. How many.
func morning() -> int:
	var c := 0
	for y in book().to:
		for w in book().to[y]:
			var q: Dictionary = book().to[y][w]
			if not q.get("back", false) and int(q.day) < Kst.day() and REPLY.has(w):
				q.back = true
				main.bond.post().box.append({w = w, k = "fold-" + y, d = Kst.day(), read = false, re = -1, v = -1})
				c += 1
	return c
## Every letter that was meant for you and has come: [{id, from: friend or "", v, s, day, read, may}], the newest first.
func box() -> Array:
	var l := []
	for i in book().got:
		var q: Dictionary = book().got[i]
		var g := got.filter(func(e): return e.id == i)
		l.append({id = i, from = q.from, v = q.v, s = q.s, day = int(q.day), read = q.get("read", false), may = g[0].may if g else false})
	for y in book().next:
		var q: Dictionary = book().next[y]
		if q.get("out", false) or arrived(y):
			l.append({id = "next-" + y, from = "", v = q.v, s = q.s, day = mini(Kst.day(), Kst.number(int(y) + 1, 12, 19)), read = q.get("read", false), may = false, year = int(y)})
	l.sort_custom(func(a, b): return a.day > b.day or a.day == b.day and a.id < b.id)
	return l
func unread() -> int:
	return box().filter(func(q): return not q.read).size()
func read(i: String) -> void:
	var q: Dictionary = book().next.get(i.trim_prefix("next-"), {}) if i.begins_with("next-") else book().got.get(i, {})
	if q and not q.get("read", false):
		q.read = true
		main.stamps.did("S42")
		main.keep()

# ---- to a friend
func on() -> bool:
	return known and main.net.on()
static func _sheet(q) -> Dictionary:
	if not q is Dictionary or FoldPaper.parse(q.get("paper")).is_empty() or not q.get("words") is String:
		return {}
	return {v = q.paper, s = q.words, may = is_same(q.get("may"), true), n = float(q.n) if q.get("n") is float or q.get("n") is int else 0.}
func hear(o, fresh := false) -> void:
	var was := pairs
	var had := shown
	known = o is Dictionary
	open = known and is_same(o.get("open"), true)
	ready = []
	pairs = {}
	got = []
	sent = []
	shown = []
	if known:
		if o.get("ready") is Array:
			ready = o.ready.filter(func(w): return w in main.FRIENDS)
		if o.get("pairs") is Dictionary:
			for w in o.pairs:
				if w in main.FRIENDS and o.pairs[w] is Dictionary:
					var q: Dictionary = o.pairs[w]
					pairs[w] = {mine = _sheet(q.get("mine")), n = float(q.n) if q.get("n") is float or q.get("n") is int else 0., yes = is_same(q.get("yes"), true), theirs = is_same(q.get("theirs"), true)}
		for q in o.got if o.get("got") is Array else []:
			var s := _sheet(q)
			if s and q.get("id") is String and q.get("from") in main.FRIENDS and (q.get("at") is float or q.get("at") is int):
				got.append({id = q.id, from = q.from, v = s.v, s = s.s, may = s.may, day = Kst.at(float(q.at) / 1000.), watch = str(q.get("watch", "")), aloud = is_same(q.get("aloud"), true)})
		for q in o.sent if o.get("sent") is Array else []:
			if q is Dictionary and q.get("id") is String and q.get("to") in main.FRIENDS:
				sent.append({id = q.id, to = q.to, may = is_same(q.get("may"), true)})
		for q in o.shown if o.get("shown") is Array else []:
			if q is Dictionary and q.get("id") is String and q.get("by") in main.FRIENDS and FoldPaper.parse(q.get("paper")):
				shown.append({id = q.id, by = q.by, v = q.paper, from = q.from if q.get("from") in main.FRIENDS else "", s = q.words if q.get("words") is String else ""})
	for q in got: # yours for good, whatever becomes of the server
		if not book().got.has(q.id):
			_put(["got", q.id], {from = q.from, v = q.v, s = q.s, day = q.day, read = false, may = q.may})
			_put(["draft", q.from], null)
			if main.started:
				main.toast("%s의 편지가 왔어요. 우체통에서 열어 봐요" % main.NAMES[q.from])
	if not fresh:
		for w in pairs:
			if pairs[w].n > 0. and was.get(w, {}).get("n", 0.) == 0. and pairs[w].mine.is_empty():
				main.toast("%s 나에게 줄 편지를 접어 두었어요" % Talk.subject(main.NAMES[w]))
			elif pairs[w].theirs and not was.get(w, {}).get("theirs", false) and not pairs[w].yes:
				main.toast("%s 이대로 바꾸자고 해요. 우체국 선반에서 답해 줘요" % Talk.subject(main.NAMES[w]))
	for q in shown:
		if not had.any(func(e): return e.id == q.id and e.by == q.by):
			main.toast("%s 편지를 같이 열어 보자고 해요" % Talk.subject(main.NAMES[q.by]))
	changed.emit()
func exchanged(w: String) -> bool: # this year
	return sent.any(func(q): return q.to == w and q.id.begins_with(id() + "-"))
## One wish. then("" | why).
func ask(o: Dictionary, then := Callable()) -> void:
	if asking:
		return
	asking = true
	main.net.ask("/post", HTTPClient.METHOD_POST, JSON.stringify(o), func(st, a):
		asking = false
		if a is Dictionary and a.has("post") and main.net.newer(a, "post"):
			hear(a.post)
		if then.is_valid():
			then.call("" if st == 200 else str(a.get("error", "far")) if st == 409 and a is Dictionary else "far"))
## Your own copy of what you are writing, so that nobody's going away takes it from you.
func hold(w: String, v: String, s: String, may: bool) -> void:
	_put(["draft", w], {v = v, s = s.left(WORDS), may = may, day = Kst.day()} if s.strip_edges() else null)

# ---- what stands there
func step(dt: float) -> void:
	t += dt
	beat += dt
	for w in hung:
		hung[w].node.rotation.y = .5 * sin(t * .55 + hung[w].node.position.x * 2.3)
	if beat < 1.:
		return
	beat = fmod(beat, 1.)
	var want := "week" if up() else "after" if main.started and after() else ""
	if want != lay and (main.shop.inside() or main.P.p.distance_to(SHELF) > (26. if lay else 8.) or not main.started):
		_lay(want)
	if lay == "week" and n:
		_hang()
	if main.started and not (main.title.visible or main.talking or main.nap.step != "" or main.story.running() or main.shop.inside() or main.book.visible):
		if up() and not note().has("fold_"):
			note().fold_ = 1
			main.keep()
			main.toast("우체국 옆에 편지 접는 선반이 생겼어요")
		else:
			for y in book().next:
				if arrived(y) and not book().next[y].get("read", false) and not note().has("fold_next"):
					note().fold_next = 1
					main.keep()
					main.toast("작년의 내가 부친 편지가 왔어요. 우체통을 열어 봐요")
					break
func note() -> Dictionary:
	return main.harvest.note()
func _put_down(k: String, p: Vector2, y := 0., turn := 0.) -> Node3D:
	var o := Goods.make(k)
	n.add_child(o)
	o.position = Vector3(p.x, Place.walk_y(p.x, p.y) + y, p.y)
	o.rotation.y = turn
	return o
func _on(u: float) -> Vector3:
	var a: Vector3 = LINE[0]
	var b: Vector3 = LINE[1]
	return a.lerp(b, u) + Vector3(0, Place.walk_y(SHELF.x, SHELF.y + 1.) - 1.2 * u * (1. - u) * .55, 0)
func _lay(want: String) -> void:
	lay = want
	hung = {}
	if n:
		n.queue_free()
		n = null
		Place.drop_solid("foldshelf")
	if want == "":
		return
	n = Node3D.new()
	main.add_child(n)
	if want == "after": # the shelf is gone; the string is wound up again for whoever is next
		_put_down("foldspool", SHELF + Vector2(0, .1))
		return
	_put_down("foldshelf", SHELF)
	Place.put_solid("foldshelf", [SHELF.x, SHELF.y, .74, .24, 0.])
	Harvest._paints()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 41:
		for q in [-.006, .006]:
			st.set_normal(Vector3(0, .3, 1))
			st.add_vertex(_on(i / 40.) + Vector3(0, q, 0))
	var l := MeshInstance3D.new()
	l.mesh = st.commit()
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#c9543f")
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	l.material_override = mt
	n.add_child(l)
	for i in 10: # between the places of the nine, small plain stars
		_thing("s", "", _on((i + .02) / 9.2 + .01), .07, .07)
	_hang()
static var leaf: StandardMaterial3D
func _thing(shape: String, mark: String, p: Vector3, size: float, drop: float) -> Node3D:
	var o := Node3D.new()
	n.add_child(o)
	o.position = p
	var m := MeshInstance3D.new()
	var l := FoldPaper.shape(shape, 1., Vector2.ZERO, 1.)
	if mark:
		l += FoldPaper.mark(mark, Vector2(.62, -.7) if shape != "b" else Vector2(.75, .55), .3)
	m.mesh = LongName.mesh([[LongName.stroke(Vector2(0, .6), Vector2(0, drop / size + .1), .03), Color("#c9543f")]] + l, size)
	if leaf == null: # paper lets the light through
		leaf = Harvest.paint.duplicate()
		leaf.backlight_enabled = true
		leaf.backlight = Color(.75, .72, .66)
		leaf.emission_enabled = true
		leaf.emission = Color(.16, .13, .1)
	m.material_override = leaf
	m.position.y = -drop
	o.add_child(m)
	return o
func _hang() -> void:
	var l: Dictionary = main.shared.books.get(id(), {})
	for i in main.FRIENDS.size():
		var w: String = main.FRIENDS[i]
		var v: String = l.get(w, "")
		if hung.get(w, {}).get("v", "") == v:
			continue
		if hung.has(w):
			hung[w].node.queue_free()
			hung.erase(w)
		var q := FoldPaper.parse(v)
		if q: # whose it is, it does not say
			hung[w] = {v = v, node = _thing(q.shape, q.mark, _on((i + .6) / 9.2), .14, .24 + .06 * (i % 3))}

# ---- what happens there
func here() -> bool:
	var q: Dictionary = main.story.nests.body(HOST)
	return q.get("node", "") == "out:" + Days.FAIR[KIND].id and not main.story.days.going.has(HOST) and not q.get("secret", false)
func near() -> bool:
	return n != null and lay == "week" and up() and not main.shop.inside() and main.P.p.distance_to(SHELF + Vector2(0, .75)) < 1.25
func offer() -> Array:
	for q in shown:
		if main.net.mates.has(q.by) and main.net.mates[q.by].p.distance_to(main.P.p) < 5.:
			return ["letter_see", "%s 편지 열어 보기" % Talk.with(main.NAMES[q.by])]
	return ["letter", "편지 접기"] if near() else []
func pressed(k: String) -> void:
	main.stop()
	if k == "letter_see" and shown:
		LetterPage.see(main, shown[0])
	elif near():
		main.face(main.P, SHELF)
		LetterPage.open(main)

# ---- 차롱
func asks(who: String) -> Array:
	if who != HOST or not here():
		stage = 0
		return []
	if stage == 1:
		return [["한쪽만 따뜻하게", "fold_warm"], ["말린 잎 하나 그리기", "fold_leaf"]]
	return [["왜 한쪽은 안 붙여요?", "fold_why"]] if not note().has("foldpick") else [["한쪽만 남긴 봉투, 또 접었어요?", ["네. 오늘은 바람이 차서 풀이 빨리 말라요.", "그래도 한쪽은 남겼어요. 버릇이 됐나 봐요."]]]
func answer(k: String) -> void:
	if k == "fold_why":
		stage = 1
		main.show_lines(["여긴 꼭 붙이지 않았어요. 장갑 끼고도 열리게요."], main.choices)
		return
	stage = 0
	note().foldpick = 1 if k == "fold_warm" else 2
	main.keep()
	main.show_lines(["받으면 이쪽부터 잡으시겠죠?"] if k == "fold_warm" else ["이건 물에 우리시면 곤란해요. …그림이라서요."], main.choices)
## Of what really was, and to you alone.
func opening(who: String) -> Array:
	var y: int = Kst.date().year
	var said: Dictionary = main.bond.of(who).said
	var w := wrote(who, y)
	if who != HOST:
		return []
	if w and int(w.day) == Kst.day() - 1 and not said.has("fold-%d" % y):
		return ["fold-%d" % y, ["물을 올려 놓고 읽었어요.", "다 읽고 보니, 주전자가 두 번이나 울렸네요."]]
	var any: bool = book().to.has(str(y)) and book().to[str(y)].values().any(func(q): return int(q.day) == Kst.day() - 1) or int(book().next.get(str(y), {}).get("day", -1)) == Kst.day() - 1
	if any and up() and not said.has("foldnext-%d" % y):
		return ["foldnext-%d" % y, ["어제 맡기신 거, 모서리 안 눌리게 세워서 보냈어요.", "눕혀 두면 접은 자리가 섭섭해하거든요."]]
	if up() and here() and book().next.has(str(y - 1)) and not said.has("foldyear-%d" % y):
		return ["foldyear-%d" % y, ["그날 접은 데가 아직 남았네요.", "여기 놓고 천천히 읽으세요."]]
	return []

## Whether you gave them something to carry that day. Nobody looks at what.
func posted(d: int) -> bool:
	var y := str(Kst.date(d).year)
	return book().to.has(y) and book().to[y].values().any(func(q): return int(q.day) == d)
## What they write back. None of them knows more of your letter than that it came, and which corner opened last.
const REPLY := {
	gabung = "편지 잘 받았다! 장갑 낀 손으로도 열리더군! 마지막 귀퉁이를 열 때는 숨을 참았다. …나도 모르게 참았다. 갑옷 안쪽, 제일 안 젖는 자리에 넣어 두었다!",
	fortune = "봉투 여는 데 칼을 꺼냈다가 도로 넣었어. 끈만 당기면 되더라. 바다에서 오는 편지는 다 젖어 있는데, 네 건 말라 있어서 좋았어.",
	lumi = "종이 펴지는 소리, 네 박자였어! 마지막 귀퉁이가 넷째 박이야. 그 소리 넣어서 노래 하나 쓰고 있어. 제목은 아직 비밀인데, 너는 알 것 같아!",
	jeong = "끈은 안 버렸다. 방석 귀퉁이 터진 데를 그걸로 꿰맸지. 네 자리 방석이야. 앉을 때마다 편지 한 통 깔고 앉는 셈이다.",
	volibas = "수상한 봉투를 발견했다! 조사 결과, 따뜻했다. 사건 종결이다. 겨울잠 안 자는 까닭이 하나 늘었으니 책임져라!",
	ttukkang = "잘 접었더라. 모서리가 딱 맞아. …글도 읽었어. 접은 거부터 말해서 미안. 난로 옆에 붙여 놨어. 안 타는 쪽에.",
	mongeul = "마지막 귀퉁이는 내일 열려고 했는데, 양이 먼저 열었어. 안 먹었어. 냄새만 맡고 내 옆에 두고 갔어. 좋은 편지인 거 아나 봐.",
	muzan = "감정해 보았습니다. 종이는 새것, 끈도 새것입니다. 그런데 팔 생각이 들지 않으니 귀한 물건이 맞습니다. 진열장이 아니라 안쪽 서랍에 넣었습니다.",
	lux = "펼친 종이를 등대 유리에 대 봤어요! 접은 금이 다 보여요. 빛이 네 번 꺾여서 들어와요! 오늘 밤에는 그쪽으로 한 번 더 반짝일게요!",
	nasera = "접힌 자리를 눌러 펴지 않았습니다. 다시 접으면 보내신 그대로가 됩니다. 씨앗 봉투들 사이에 두었는데, 자꾸 그 서랍만 열게 됩니다.",
	jjajang = "보고합니다! 제 앞으로 온 편지를 제가 배달했습니다! 문도 두드렸습니다! 제가 나왔습니다! 끈은 창끝에 묶었습니다! 펄럭입니다!",
	hyungman = "계약서 말고 편지가 온 게 얼마 만인지요. 아내한테 자랑했더니 자기 것은 왜 없냡니다. 아, 있답니까? 그럼 둘 다 자랑하겠습니다.",
	bongmison = "편지 냉장고에 딱 붙여 놨어요. 장 볼 목록 위에요! 두부 사러 갈 때마다 한 번씩 읽어요. 그래서 두부를 두 번 샀지 뭐예요.",
	beatrice = "종이를 이렇게 접는 건 책에 없는 방법인 거야. 그래서 새 칸을 만든 거야. 이름표는 아직 안 쓴 거야. 네가 와서 보면 그때 쓰는 거야.",
	shanks = "주점에서 열었더니 다들 목을 빼더라. 안 보여 줬다, 하하! 대신 한 잔씩 돌렸지. 네 편지 덕에 다들 따뜻했다고 전해 달라더라.",
	frieren = "봉투를 여는 마법이 있는데, 안 썼어. 손으로 여니까 조금 오래 걸리더라. 그 조금이 좋았어. 백 년 뒤에도 접은 금은 남아 있을 거야.",
	himmel = "편지 들고 찍은 내 사진, 잘 나왔어. 네 편지는 더 잘 나왔고. 이번만 특별히 편지를 가운데에 뒀어. 나는 옆에서 웃고 있어.",
	thresh = "귀한 것은 천천히 열어야지요. 귀퉁이 하나에 하루씩, 나흘 걸릴 뻔했습니다. 참지 못하고 한 번에 다 열었어요. 후후, 비밀입니다.",
	gwen = "끈 매듭이 너무 예뻐서 풀기 전에 그려 뒀어요! 봄에 나올 옷 단추 자리에 넣으려고요. 편지는 자투리 천으로 주머니를 만들어 넣었어요!",
	makima = "마지막 귀퉁이를 열기 전에 차를 한 잔 마셨어요. 바로 열면 금방 끝나니까요. 다 읽고 다시 접어 두었어요. 내일 또 열려고요.",
	valkyrie = "종이 접은 거 보니 손끝이 야무지더라. 끈은 다시 감아 뒀다. 버리는 거 아이다. 글은… 잘 읽었다. 두 번 읽었다. 됐나.",
	charong = "물을 올려 놓고 읽었어요. 다 읽고 보니, 주전자가 두 번이나 울렸네요. 끈은 찻잎 봉지에 매 두었어요. 그걸 풀 때마다 생각날 거예요.",
	naru = "봉투 열기 시합했어. 나 혼자. 그래서 이겼어! 끈은 배 밧줄 끝에 묶었어. 이제 내 배가 제일 빨라. 아마.",
	danchu = "종이가 우산이랑 닮았어요. 접혔다가, 펴졌다가요. 비 오는 날에는 못 꺼내지만 그런 날에 제일 생각나요. 그래서 우산 안쪽에 넣었어요.",
	dami = "펼치는 순간을 찍으려고 했는데, 펼치느라 손이 모자랐어요. 그래서 한 번 더 접었다 폈어요. 사진에는 제 엄지만 크게 나왔고요."}
