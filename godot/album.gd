class_name Album extends RefCounted
## Pictures in the hall: standing together, the great frame and four small ones, and the notes under them. What is so the island says (moshi-server/src/photos.ts), each friend only what
## they may know; here it is shown, and wishes are passed on. Of other people nothing is moved: no camera, no talk, no page that opens by itself.
## On an island whose server knows nothing of it the frames are as they always were.
const FRAMES := [[-.1, 2.12, 1.75, 1.15], [-1.6, 2.5, .6, .4], [-1.6, 1.84, .6, .4], [1.38, 2.52, .6, .4], [1.38, 1.86, .6, .4]] # along the wall on the right: middle and size (godot-forge/rooms/halls.js)
const WALL := Vector2(5.5, .6) # where that wall is, by the hall's own measure
const EDGE := {paper = Color("#fbf5e6"), oak = Color("#a9794d")}
const NOTE := {day = Color("#cfe0b8"), together = Color("#f2d79c"), thanks = Color("#f0c8bd"), photo = Color("#fffaf0")}
const POSES := ["still", "wave"]
const FACES := ["plain", "glad", "wink", "oh"]
signal changed
var main: Node3D
var shoot: Shoot
var heard := false
var sit := {} # where I stand, or am asked to
var mine: Array = []
var wall: Array = []
var notes: Array = []
var busy := false
var taken := "" # the picture that has just been made, to be looked at first
var room: Node3D
var hung: Array = [] # what hangs there on top of what was always there
var shown := "" # as it hangs now
var news: Array[String] = []
var told := {}
var again := 0.

func _init(m: Node3D) -> void:
	main = m
	shoot = Shoot.new(m)
	shoot.made.connect(func(_id): shown = ""; changed.emit())
func up() -> bool:
	return heard and main.net.on()
func here() -> bool:
	return main.shop.id == "hall" and main.shop.room != null
static func _slot(q) -> Dictionary:
	return {who = q.who, pose = q.pose, face = q.face, wear = q.wear if q.get("wear") is Dictionary else {}} if q is Dictionary and q.get("pose") is String and q.get("face") is String and q.get("who") is String else {}
func _slots(l) -> Array: # [] if there is anybody or anything in it that this game does not know
	if not l is Array or l.is_empty() or l.size() > 9:
		return []
	var o: Array = l.map(_slot)
	return [] if o.any(func(q): return q.is_empty() or not q.who in main.FRIENDS) else o
static func _list(l) -> Array:
	return l.filter(func(q): return q is Dictionary and q.get("id") is String) if l is Array else []
## Only what has changed is said; `all`: on coming in, everything.
func hear(o, all := false) -> void:
	if all:
		heard = o is Dictionary and o.has("wall")
		sit = {}
		mine = []
		wall = []
		notes = []
	if not heard or not o is Dictionary:
		changed.emit()
		return
	var was := sit
	if o.has("sit"):
		sit = o.sit if o.sit is Dictionary and o.sit.get("id") is String and o.sit.get("seats") is Array and o.sit.get("host") in main.FRIENDS else {}
		if sit:
			var l: Array = sit.seats
			sit.seats = _slots(l)
			for i in sit.seats.size():
				sit.seats[i].ready = l[i].get("ready") == true
			if sit.seats.is_empty():
				sit = {}
	if o.has("mine"):
		var had := mine.map(func(q): return q.id)
		mine = _list(o.mine)
		for q in mine:
			if q.has("slots"):
				q.slots = _slots(q.slots)
		for id in had:
			if not mine.any(func(q): return q.id == id):
				shoot.forget(id)
		if was and not had.has(was.id) and mine.any(func(q): return q.id == was.id):
			taken = was.id
			main.stamps.did("S50")
			was = {}
		elif mine and main.stamps and main.stamps.look(): # one that was taken before you lost the line, or on your other computer
			main.keep()
	if o.has("wall"):
		var l := _list(o.wall)
		for q in l:
			q.slots = _slots(q.get("slots"))
		l = l.filter(func(q): return int(q.get("slot", 0)) in [1, 2, 3, 4, 5])
		for q in wall:
			if not l.any(func(x): return x.id == q.id) and not mine.any(func(x): return x.id == q.id):
				shoot.forget(q.id)
		wall = l
	if o.has("notes"):
		notes = _list(o.notes).filter(func(q): return q.get("words") is String and q.get("who") in main.FRIENDS and NOTE.has(q.get("kind")))
	for q in mine: # somebody would like it to hang
		if q.get("ask") is Dictionary and q.ask.by != main.me.who and not q.ask.yes and not told.has(q.id + str(q.ask.no)):
			told[q.id + str(q.ask.no)] = true
			news.append("%s 함께 찍은 사진을 회관에 걸고 싶대요. 회관 액자에서 답할 수 있어요" % Talk.subject(main.NAMES[q.ask.by]))
	if sit and not sit.in and was.get("id") != sit.id:
		news.append("%s 무대 앞에서 한 장 찍재요. 회관 액자에서 답해요" % Talk.subject(main.NAMES[sit.host]))
	elif was and was.in and sit.is_empty() and taken != was.id and was.host != main.me.who:
		news.append("이번 사진은 여기까지예요")
	if sit.is_empty():
		shoot.look([])
	changed.emit()

# ---- what may be asked
const WHY := {"far": "섬에 닿지 않았어요. 잠시 뒤에 다시 해 봐요", "not here": "그 친구가 회관에서 나갔어요", "they are at one": "그 친구는 다른 사진을 찍고 있어요", "asked lately": "방금 물어봤어요. 조금 있다가 다시 물어봐요", "the album is full": "섬 사진첩이 꽉 찼어요. 저마다 한 장씩 빼면 또 찍을 수 있어요",
	"yours is full": "내가 찍은 사진이 열두 장이에요. 한 장 빼면 또 찍을 수 있어요", "over": "그새 끝났어요", "changed": "자리가 바뀌었어요. 한 번 더 봐 줘요", "not all ready": "아직 준비하는 친구가 있어요", "that frame is taken": "그 액자에는 벌써 다른 사진이 있어요", "asked already": "벌써 묻고 있어요",
	"not today": "이 사진은 우리끼리 보기로 했어요. 내일 다시 물어볼 수 있어요", "not all of us yet": "함께 찍은 친구들이 모두 다시 펼치면 걸 수 있어요", "three already": "쪽지는 세 장까지예요. 하나를 떼면 또 붙일 수 있어요", "the wall is full": "벽이 꽉 찼어요. 며칠 지나면 자리가 나요", "a little later": "방금 붙였어요. 조금 있다가 또 붙여요",
	"no such picture": "그 사진은 이제 없어요"}
func ask(k: String, id: String, more := {}, then := Callable()) -> void:
	if busy:
		return
	if not up():
		main.toast(WHY.far)
		return
	busy = true
	var o := {k = k, id = id}
	o.merge(more)
	main.net.ask("/photo", HTTPClient.METHOD_POST, JSON.stringify(o), func(st, a):
		busy = false
		var why: String = "" if st == 200 else str(a.get("error", "far")) if st == 409 else "far"
		if why:
			main.toast(WHY.get(why, "지금은 안 돼요"))
		if then:
			then.call(why)
		changed.emit())
## Who is in the hall with you and could come along.
func near() -> Array:
	return main.FRIENDS.filter(func(w): return main.net.mates.has(w) and main.net.mates[w].here and not main.net.mates[w].off and main.net.mates[w].p.distance_to(main.P.p) < 14. and w != main.me.who)
func call_(with_: Array) -> void:
	taken = ""
	ask("call", Parcel.tag("shot"), {with = with_})
func worn() -> Dictionary:
	var o := {}
	var w: Dictionary = main.worn()
	for k in w:
		if w[k]:
			o[k] = w[k]
	return o
func me() -> Dictionary:
	for q in sit.get("seats", []):
		if q.who == main.me.who:
			return q
	return {}
## Seconds until it clicks, or -1.
func count() -> float:
	return (float(sit.snap) - _now()) / 1000. if sit and float(sit.get("snap", 0)) > 0. else -1.
func waits() -> float:
	return maxf(0., (float(sit.get("wait", 0)) - _now()) / 1000.) if sit and float(sit.get("wait", 0)) > 0. else 0.
func _now() -> float:
	return Time.get_unix_time_from_system() * 1000. + main.net.ahead
func asks() -> Array: # pictures of mine about which I am asked something
	return mine.filter(func(q): return _open(q) and not q.ask.yes or not q.get("kept", true))
func _open(q: Dictionary) -> bool:
	return q.get("ask") is Dictionary and float(q.ask.until) > _now()
func hanging(n: int) -> Dictionary:
	for q in wall:
		if int(q.slot) == n:
			return q
	return {}
func notes_now() -> Array:
	var hid: Array = main.purse.mine().get("hush", [])
	return notes.filter(func(q): return float(q.until) > _now() and not q.id in hid)
func hush(id: String) -> void: # for my own eyes only
	var l: Array = main.purse.mine().get("hush", []).filter(func(q): return notes.any(func(n): return n.id == q))
	l.append(id)
	main.purse.mine().hush = l
	main.keep()
	changed.emit()
## The picture, or null while it is being drawn.
func picture(q: Dictionary) -> Texture2D:
	return shoot.picture(q.id, q.slots) if q.get("slots", []) and int(q.get("v", 0)) == Shoot.SCENE else null

# ---- at the wall
func label() -> String:
	return "사진 찍자는 말에 답하기" if sit and not sit.in and waits() > 0. else "사진에 답하기" if asks() else "액자와 쪽지 보기"
func step(dt: float) -> void:
	if shoot.get_parent() == null:
		main.add_child(shoot)
	if news and not main.talking and not main.sea.on and not main.title.visible and main.toast_t <= 0.:
		main.toast(news.pop_front())
	if not here():
		if room:
			room = null
			hung = []
			shown = ""
		if sit and sit.in and main.started and not main.title.visible: # you walked out of it
			again -= dt
			if again <= 0. and not busy:
				again = 3.
				ask("out", sit.id)
	else:
		_hang()
	shoot.step(dt)
func _hang() -> void:
	var n := notes_now()
	var mark := JSON.stringify([wall.map(func(q): return [q.id, q.slot, q.frame, shoot.ready_.has(q.id)]), n.slice(0, 5).map(func(q): return q.kind)]) if heard else "-"
	if room == main.shop.room and shown == mark:
		return
	if room == main.shop.room:
		for q in hung:
			if is_instance_valid(q):
				q.queue_free()
	hung = []
	room = main.shop.room
	shown = mark
	if not heard:
		return
	for q in wall:
		var f: Array = FRAMES[int(q.slot) - 1]
		_sheet(f[0], f[1], f[2], f[3], .135 if f[2] > 1. else .108, EDGE.get(q.frame, EDGE.paper))
		var t := picture(q)
		var w: float = f[2] - .09 if f[2] > 1. else f[2] - .03
		var h := minf(w * 9. / 16., f[3] - .03)
		var s := _sheet(f[0], f[1] + (.03 if f[2] > 1. else 0.), h * 16. / 9., h, .139 if f[2] > 1. else .112, Color.WHITE if t else Color("#e7dcc2"))
		if t:
			(s.material_override as StandardMaterial3D).albedo_texture = t
	for i in mini(5, n.size()): # corners of paper in the groove under the great frame
		var s := _sheet(-.62 + i * .27, 1.33 + .015 * (i % 2), .19, .135, .125 + .002 * i, NOTE[n[i].kind].darkened(.1))
		s.rotation.z = [.05, -.06, .03, -.03, .07][i]
func _sheet(x: float, y: float, w: float, h: float, out: float, c: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = .95
	m.metallic_specular = .15
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(n)
	n.position = Vector3(WALL.x - out, y, WALL.y + x)
	n.rotation.y = -PI / 2.
	hung.append(n)
	return n
