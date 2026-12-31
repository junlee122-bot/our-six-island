class_name Harvest extends RefCounted
## A week in October on the grass behind the shops: a line with a frame for everybody, a picture of a carrot or a pumpkin in it, and under it its name, one strip to a word.
## Turned round, the sheet shows what the thing does when nobody looks (long_name.gd). 뚜깡 stands by in the daytime and puts a board behind every three words; at night it all works without him.
## Who drew what, and whose word came when, is the server's (shared.gd). One friend with one word has all of it; nine have a long name.
const KIND := "name"
const LINE := Vector2(41., -23.5)
const GAP := .82
const HALF := 3.85
const TABLE := Vector2(46.3, -22.7)
const PILE := Vector2(35.6, -22.9)
const HOST := "ttukkang"
const ROW := .108
const NEW_BOARD := ["한 장 더 댄다. 이름이 땅에 닿겠어.", "못은 똑바로 박혔어. …이번엔.", "더 길어져도 돼. 판자는 많아."]
var main: Node3D
var n: Node3D
var pics := {} # who -> {node, turn (what turns), back (what plays behind it), v (as it was hung), boards}
var show := {} # who -> since when it has been turning
var watch := "" # the one you stand before and look at
var near := 0. # how far the eye has come to it
var beat := 1.
var t := 0.
var work := 0. # 뚜깡 is at it with the hammer

func _init(m: Node3D) -> void:
	main = m
	main.shared.came.connect(_came)
static func id(who: String, y := 0) -> String:
	return "name-%d-%s" % [y if y else Kst.date().year, who]
func up() -> bool:
	var p: Array = main.shared.plan.get(KIND, [])
	return p.size() == 2 and Kst.day() >= p[0] and Kst.day() <= p[1]
func pic(who: String) -> Dictionary:
	return LongName.of(who, main.shared.books.get(id(who), {})) if up() else {}
func at(who: String) -> Vector2:
	return LINE + Vector2((main.FRIENDS.find(who) - 4) * GAP, 0)

# ---- what stands there
func step(dt: float) -> void:
	t += dt
	beat += dt
	for w in show.keys():
		show[w] += dt
		if not pics.has(w) or show[w] > LongName.LONG:
			show.erase(w)
			if pics.has(w):
				pics[w].turn.rotation.y = 0.
				pics[w].back.visible = false
			if watch == w:
				watch = ""
			continue
		var p: Dictionary = pics[w]
		p.turn.rotation.y = LongName.turned(show[w]) * PI
		p.back.visible = true
		if not main.shop.inside() and main.P.p.distance_to(LINE) < 22.:
			p.back.mesh = LongName.mesh(LongName.cloth() + LongName.shade(p.o, show[w]), .31)
	if watch and (main.P.v > .3 or main.talking or main.book.visible): # one step, and you have your eyes back
		watch = ""
	near = move_toward(near, 1. if watch else 0., dt * 1.5)
	for w in pics:
		pics[w].node.rotation.x = .025 * sin(t * 1.2 + pics[w].node.position.x * 1.7)
		for b in pics[w].fresh:
			b.scale = b.scale.move_toward(Vector3.ONE, dt * 2.4)
	if work > 0.:
		work -= dt
		if work <= 0. and here():
			var q: Dictionary = main.story.nests.body(HOST)
			q.fig.clip = ""
			q.fig.take("")
	if beat < 1.:
		return
	beat = fmod(beat, 1.)
	if (n != null) != up() and (main.shop.inside() or main.P.p.distance_to(LINE) > (30. if n else 8.) or not main.started):
		_lay()
	if n:
		_hang()
		lamp.albedo_color = Color.WHITE * (1.7 if main.sky.time == "night" else 1.)
	if up() and main.started and not (main.title.visible or main.talking or main.nap.step != "" or main.story.running() or main.shop.inside()):
		if not note().has("name_"):
			note().name_ = 1
			main.keep()
			main.toast("가게 뒤 풀밭에 채소 그림을 거는 줄이 생겼어요")
		elif main.shared.grown:
			var l: Array = main.shared.grown
			main.shared.grown = []
			main.toast("%s 한 단어 이었어요: %s" % [Talk.subject(main.NAMES.get(l[0][0], "")), LongName.WORDS[l[0][1]]] if l.size() == 1 else "친구 %d명이 내 채소 이름을 이었어요" % l.size())
## Small things of this year that are nobody's business but yours.
func note() -> Dictionary:
	var r: Dictionary = main.purse.mine()
	if not r.has("feast"):
		r.feast = {}
	var y := str(Kst.date().year)
	if not r.feast.has(y):
		r.feast[y] = {}
	return r.feast[y]
func _posts() -> Array:
	return [-HALF, -HALF / 3., HALF / 3., HALF]
func _lay() -> void:
	if n:
		n.queue_free()
		n = null
		pics = {}
		show = {}
		watch = ""
		for k in ["namet", "namep"] + range(4).map(func(i): return "name%d" % i) + main.FRIENDS.map(func(w): return "nameof" + w):
			Place.drop_solid(k)
	if not up():
		return
	n = Node3D.new()
	main.add_child(n)
	_put("namestand", TABLE, -.35)
	Place.put_solid("namet", [TABLE.x, TABLE.y, .55, 0., 0.])
	_put("fallpile", PILE, .3)
	Place.put_solid("namep", [PILE.x, PILE.y + .15, .72, 0., 0.])
	for i in 4:
		var x: float = _posts()[i]
		_put("namepole", LINE + Vector2(x, 0))
		Place.put_solid("name%d" % i, [LINE.x + x, LINE.y, .15, 0., 0.])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 97:
		var x := (i / 48. - 1.) * HALF
		for q in [-.008, .008]:
			st.set_normal(Vector3(0, .3, 1))
			st.add_vertex(_on(x) + Vector3(0, q, 0))
	var l := MeshInstance3D.new()
	l.mesh = st.commit()
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#7a5b44")
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	l.material_override = mt
	n.add_child(l)
	_hang()
func _on(x: float) -> Vector3: # level, but for a little between the posts
	var u := fposmod((x + HALF) / (HALF * 2. / 3.), 1.)
	return Vector3(LINE.x + x, Place.walk_y(LINE.x, LINE.y) + 2.06 - .22 * u * (1. - u), LINE.y)
func _put(k: String, p: Vector2, turn := 0.) -> Node3D:
	var o := Goods.make(k)
	n.add_child(o)
	o.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
	o.rotation.y = turn
	return o
static var paint: StandardMaterial3D
static var lamp: StandardMaterial3D
static func _paints() -> void:
	if paint:
		return
	paint = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = .95
	paint.normal_enabled = false
	lamp = StandardMaterial3D.new()
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp.vertex_color_use_as_albedo = true
	lamp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lamp.cull_mode = BaseMaterial3D.CULL_DISABLED
func _label(on: Node3D, s: String, p: Vector3, size: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = main.hud.ui
	l.font_size = 48
	l.pixel_size = size / 48.
	l.modulate = c
	l.outline_size = 0
	l.double_sided = false
	l.position = p
	on.add_child(l)
	return l
func _hang() -> void:
	_paints()
	for w in main.FRIENDS:
		var l: Dictionary = main.shared.books.get(id(w), {})
		var alone: bool = w == main.me.who and l.size() == 1 and int(main.purse.mine().get("deeds", {}).get(id(w), {}).get("day", Kst.day())) < Kst.day()
		var v := JSON.stringify(l) + (" " if alone else "") if l else "{}"
		if pics.get(w, {}).get("v", "{}") == v:
			continue
		var o := pic(w)
		if o.is_empty():
			continue
		var was: Dictionary = pics.get(w, {})
		if was:
			was.node.queue_free()
		var root := Node3D.new()
		n.add_child(root)
		root.position = _on(at(w).x - LINE.x) + Vector3(0, -.03, 0)
		var turn := Node3D.new()
		root.add_child(turn)
		turn.add_child(Goods.make("nameframe"))
		var f := MeshInstance3D.new()
		f.mesh = LongName.mesh(LongName.front(o.veg) + LongName.corner(o.mark), .31)
		f.material_override = paint
		f.position.y = -.33
		turn.add_child(f)
		_label(turn, main.NAMES[w], Vector3(-.2, -.535, .008), .042, Color("#8a6245"))
		var back := MeshInstance3D.new()
		back.material_override = lamp
		back.position.y = -.33
		back.rotation.y = PI
		back.visible = false
		turn.add_child(back)
		if show.has(w):
			turn.rotation.y = LongName.turned(show[w]) * PI
		var y := -.6
		for q in o.words:
			var tag := Goods.make("nametag")
			tag.position.y = y
			root.add_child(tag)
			_label(tag, LongName.WORDS[q[1]], Vector3(0, -.056, .006), .068, Book.INK)
			y -= ROW
		var last := Goods.make("nametag" + o.veg)
		last.position.y = y
		root.add_child(last)
		_label(last, LongName.NOUN[o.veg], Vector3(0, -.056, .006), .074, Book.INK)
		if alone: # since the first night a peg with nothing in it: 뚜깡 put it there for whoever may come
			var peg := Goods.make("namepeg")
			peg.position = Vector3(.3, y - .03, .004)
			root.add_child(peg)
		var boards: int = o.words.size() / 3
		var fresh := []
		for i in boards:
			var b := Goods.make("nameboard")
			b.position.y = -.6 - i * ROW * 3.
			root.add_child(b)
			if was and i >= was.boards:
				b.scale = Vector3(.05, 1., 1.)
				fresh.append(b)
		if fresh:
			_nail(w, boards)
		pics[w] = {node = root, turn = turn, back = back, o = o, v = v, boards = boards, fresh = fresh}
		if main.P.p.distance_to(at(w)) > .6:
			Place.put_solid("nameof" + w, [at(w).x, at(w).y, .3, .05, 0.])

# ---- what happens there
## Somebody hung a picture or added a word: the sheet turns for everybody who is there.
func _came(kind: String, _k: String, who: String, _v: String) -> void:
	if kind != KIND:
		return
	beat = 1.
	if n and not show.has(who) and not main.shop.inside():
		_hang()
		show[who] = 0.
## 뚜깡, by day, when nothing of his own is on.
func here() -> bool:
	var q: Dictionary = main.story.nests.body(HOST)
	return q.get("node", "") == "out:" + Days.FAIR[KIND].id and not main.story.days.going.has(HOST) and not q.get("secret", false)
func _nail(_who: String, boards: int) -> void:
	if not here() or main.talking and main.mate.get("who") == HOST:
		return
	var q: Dictionary = main.story.nests.body(HOST)
	q.fig.clip = "hammer"
	work = 2.6
	main.hud.bubble(HOST, NEW_BOARD[clampi(boards - 1, 0, 2)])
func before() -> String: # whose picture you stand before
	var best := ""
	var far := .95
	for w in pics:
		var d: float = (at(w) + Vector2(0, .75)).distance_to(main.P.p)
		if d < far and main.P.p.y > LINE.y:
			far = d
			best = w
	return best
func offer() -> Array:
	if n == null or main.shop.inside() or not up():
		return []
	if main.P.p.distance_to(TABLE) < 1.5:
		return ["name", "채소 이름 짓기" if pic(main.me.who).is_empty() else "이름 짓는 탁자"]
	var w := before()
	return ["name", "뒤에 뭐가 있어?"] if w and not show.has(w) else []
func pressed() -> void:
	var o := offer()
	if o.is_empty():
		return
	main.stop()
	if main.P.p.distance_to(TABLE) < 1.5:
		main.face(main.P, TABLE)
		NamePage.open(main)
		return
	look_at(before())
func look_at(w: String) -> void:
	main.face(main.P, at(w))
	show[w] = 0.
	watch = w
	if pics[w].o.veg == "c" and here():
		note().namesaw = Kst.day()
		main.keep()
func look(cam: Camera3D) -> void:
	if near < .002 or not pics.has(watch if watch else last_):
		return
	last_ = watch if watch else last_
	var c: Vector3 = _on(at(last_).x - LINE.x) + Vector3(0, -.42, 0)
	var eye := Transform3D(Basis(), c + Vector3(0, .16, 1.75)).looking_at(c + Vector3(0, -.02, 0))
	var k := smoothstep(0., 1., near)
	cam.global_transform = cam.global_transform.interpolate_with(eye, k)
	cam.fov = lerpf(cam.fov, 34., k)
	if k > .4: # through your own eyes: your head is not in the way
		main.P.fig.root.visible = false
	cam.attributes.dof_blur_far_enabled = cam.attributes.dof_blur_far_enabled and k < .5 if cam.attributes else false
var last_ := ""

# ---- 뚜깡
func asks(who: String) -> Array:
	if who != HOST or not here():
		return []
	var o := pic(main.me.who)
	if o.is_empty():
		return [["여기선 뭐 해?", ["채소 그려. 이름은 네가 짓고. 길어지면 내가 판자 댄다.", "혼자 한 단어면 다 된 거야. 누가 이으면 더 긴 거고."]]]
	return [["이대로 좋아", "name_x"]] if o.open else [["한 칸 남겨 줘", "name_o"]]
func answer(k: String) -> void:
	var o := pic(main.me.who)
	if o.is_empty():
		main.choices()
		return
	o.open = k == "name_o"
	o.word = o.came[0][1]
	main.shared.ask(id(main.me.who), "hang", LongName.write(o), func(why):
		if main.talking and main.mate.who == HOST:
			main.show_lines([("응. 밑에 자리 비워 뒀어. 늦게 오는 애도 있으니까." if o.open else "응. 여기서 끝. 끝이 있는 이름도 좋지.") if why == "" else "…못이 안 들어가네. 조금 있다 다시 하자."], main.choices))
## The day after, and only of what really was.
func opening(who: String) -> Array:
	if who != HOST:
		return []
	var y: int = Kst.date().year
	var l: Dictionary = main.purse.mine().get("deeds", {})
	var saw := int(main.purse.mine().get("feast", {}).get(str(y), {}).get("namesaw", -1))
	var said: Dictionary = main.bond.of(who).said
	if saw == Kst.day() - 1 and not said.has("namesaw-%d" % y):
		return ["namesaw-%d" % y, ["어제 당근, 발자국은 둘인데 걸음은 셋이었지?", "하나는 어디 갔나 찾아봤어. …줄 뒤에는 없더라."]]
	var own: Dictionary = l.get(id(main.me.who, y), {})
	if own and int(own.get("day", -1)) == Kst.day() - 1 and not said.has("name-%d" % y):
		var o := LongName.parse(own.v)
		if own.with:
			return ["name-%d" % y, ["네 %s, 이름이 %s이더라." % [LongName.NOUN[o.veg], ["", "두 마디", "세 마디", "네 마디", "다섯 마디", "여섯 마디", "일곱 마디", "여덟 마디", "아홉 마디"][mini(8, own.with.size())]], "판자는 남았으니까 걱정 마."]]
		return ["name-%d" % y, ["어제 그 집게, 쓸 일 있었어.", "네 %s 옆에 물려 놨어. 빈 채로도 괜찮더라." % LongName.NOUN[o.veg]]]
	if up() and here() and l.keys().any(func(k): return k == id(main.me.who, y - 1)) and not said.has("nameyear-%d" % y):
		var o := LongName.parse(l[id(main.me.who, y - 1)].v)
		return ["nameyear-%d" % y, ["작년엔 %s 그렸지. %s." % [Talk.object(LongName.NOUN[o.veg]), LongName.WORDS[o.word]], "올해 건 아직 이름 없어. 연필 저기 있고."]]
	return []
