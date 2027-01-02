class_name Homes extends Node3D
## The friends' own homes. A home starts as one small room with a bed; furniture, more room and an upstairs are bought with 범.
## Prices stand until the size of a 범 is settled. What stands in a home is only there while somebody is inside.
const SIZES := ["home1", "home2", "home3"]
const BUILD := [{name = "작은 방", say = "침대 하나로 시작하는 방이에요.", price = 0}, {name = "넓은 방", say = "창문이 하나 더 생기고, 두 배 가까이 넓어져요.", price = 12000}, {name = "큰 방", say = "거실과 침실을 나눠도 될 만큼 넓어요. 창문이 넷이에요.", price = 30000}]
const UP := {name = "2층", say = "사다리 계단과 둥근 창이 있는 지붕 밑 방이에요.", price = 45000}
const HALF := [[3.0, 2.35], [4.1, 3.1], [5.3, 3.9]] # half the width, how deep behind the middle
const FIRST := [["cot", 0, -2.2, -1.2, 0.], ["kitchen", 0, 2.44, 1.41, -PI / 2.]]
const OFF_WALL := .56 # from the kitchen's middle to the wall behind it
const HATCH := Vector2(2.9, 1.1)
## A quiet colour for each friend's walls, after the walls and roof outside.
const WALL := ["#dfeaf0", "#f6ddd2", "#dfe0e6", "#f5dfe3", "#e2eddd", "#f8e4cc", "#dfeaf4", "#f6e8c8", "#f7ddd0"]
## Things that do something when you reach for them: the movement, how long, and what comes of it.
const TOUCH := {
	shelf = ["책 꺼내 보기", "read", .7, ["'천천히 사는 법'. 책갈피가 첫 장에 꽂혀 있어요.", "'우리 섬 물고기'. 여백에 내가 그린 그림이 있어요.", "'바람의 이름 백 가지'. 오늘 바람은 서른두 번째쯤이에요.", "빈 공책이에요. 첫 줄은 언제 써도 좋아요."]],
	floorlamp = ["등 켜고 끄기", "drawer", .95, ["딸깍. 방이 조금 포근해졌어요."]],
	phonograph = ["축음기 틀기", "drawer", .95, ["판을 올리니 방이 조금 넓어진 것 같아요.", "지직, 하고 웃는 소리 같은 게 먼저 나요.", "같은 노래인데 저녁에는 다르게 들려요."]],
	fireplace = ["불 쬐기", "warm", 1.6, ["손끝부터 천천히 따뜻해져요.", "장작이 탁, 하고 대답했어요."]],
	fishbowl = ["어항 들여다보기", "peep", .6, ["물이 맑아요. 햇빛이 바닥에 그물을 그려요."]],
	stampbox = ["도장 보관함 들여다보기", "", 0., []],
	wardrobe = ["옷 갈아입기", "", 0., []],
	desk = ["편지지 펼치기", "drawer", .95, ["쓰다 만 편지예요. '잘 지내?'에서 멈춰 있어요.", "잉크가 아직 촉촉해요. 뚜껑을 닫아 두었어요."]],
	bigplant = ["잎 닦아 주기", "peep", .6, ["새잎이 하나 말려 있어요. 내일쯤 펴질 것 같아요."]],
	nightstand = ["등 켜고 끄기", "drawer", .95, ["딸깍. 방이 조금 포근해졌어요."]],
	piano = ["피아노 치기", "", 0., []]}
const GLOW := {floorlamp = [1.36, 3.4, 1.5], nightstand = [.68, 2.2, .9], fireplace = [.35, 3.6, 1.9]}
## What a room can be dressed in: one paper and one floor for the whole house, one quilt for every bed. The first of each is there from the start.
const LOOKS := {
	wall = {
		cream = {name = "크림 벽지", kind = 10, cover = "#f6ead4", second = "#e6d4b4", price = 700},
		mint = {name = "이슬빛 세로줄 벽지", kind = 1, cover = "#dcebdd", second = "#eef5e9", price = 1100},
		linen = {name = "가는 줄 벽지", kind = 8, cover = "#f1e6d6", second = "#c9ab8c", price = 1100},
		sprig = {name = "새잎 벽지", kind = 9, cover = "#f5efdf", second = "#9fb48a", price = 1700},
		rose = {name = "해 질 녘 새잎 벽지", kind = 9, cover = "#efd6c8", second = "#c98f7a", price = 1700},
		check = {name = "부엌 체크 벽지", kind = 2, cover = "#f0d9a4", second = "#fbf3dd", price = 1400},
		dots = {name = "하늘 물방울 벽지", kind = 3, cover = "#c3d8e2", second = "#f3f7f4", price = 1400},
		wave = {name = "잔물결 벽지", kind = 6, cover = "#bcd6d2", second = "#dcebe5", price = 1600},
		night = {name = "별밤 벽지", kind = 5, cover = "#46557f", second = "#f3dca0", price = 2600},
		tomato = {name = "토마토 벽지", kind = 7, cover = "#f8efd9", second = "#fff5e0", price = 2200}},
	floor = {
		walnut = {name = "호두나무 마루", kind = 20, cover = "#8a6042", second = "#a57854", price = 1800},
		birch = {name = "자작나무 마루", kind = 20, cover = "#e6d3b3", second = "#f1e3c8", price = 1800},
		bone = {name = "물고기뼈 마루", kind = 24, cover = "#b98a5c", second = "#d6ab7a", price = 3200},
		ondol = {name = "노란 장판", kind = 22, cover = "#e2bd72", second = "#ecca85", shine = .45, price = 1200},
		tile = {name = "크림과 하늘 타일", kind = 21, cover = "#f2ead9", second = "#a9c3cd", shine = .35, price = 2200},
		clay = {name = "구운 흙 타일", kind = 25, cover = "#c67f5e", second = "#d49273", shine = .6, price = 2000},
		moss = {name = "이끼빛 양탄자", kind = 23, cover = "#8fa37d", second = "#a4b792", price = 1600},
		navy = {name = "밤바다 양탄자", kind = 23, cover = "#4d5f80", second = "#5f7293", price = 1600}},
	quilt = Quilt.LOOKS}
const PLAIN := {wall = "처음 벽지", floor = "떡갈나무 마루", quilt = "침대에 딸린 이불"}
static func look_of(what: String, id: String) -> Dictionary:
	return LOOKS[what].get(id, {})
func has_look(what: String, id: String) -> bool:
	return id == "" or id in of(main.me.who).own[what]
## At the carpenter's: from now on it can be chosen at home.
func unlock(what: String, id: String) -> bool:
	var m: Dictionary = main.purse.mine()
	if has_look(what, id) or m.beom < LOOKS[what][id].price:
		return false
	m.beom -= LOOKS[what][id].price
	of(main.me.who).own[what].append(id)
	main.keep()
	return true
## At home: one of those you have.
func dress(what: String, id: String) -> bool:
	if not mine() or not has_look(what, id):
		return false
	var was: bool = of(main.me.who).look.get(what) == id
	of(main.me.who).look[what] = id
	papered()
	main.keep()
	if what in ["wall", "floor"] and not was:
		main.stamps.did("S36")
	return true
static func cloth_on(mt: ShaderMaterial, o: Dictionary) -> void:
	mt.set_shader_parameter("kind", o.kind)
	mt.set_shader_parameter("cover", Color(o.cover))
	mt.set_shader_parameter("second", Color(o.second))
## Paper on the walls, the floor over the boards, quilts on the beds.
var walls: Array = [] # [mesh, its plaster]
var laid: MeshInstance3D
func papered() -> void:
	var h := of(who_of(here))
	var w := look_of("wall", h.look.wall)
	for q in walls:
		q[0].material_override = q[1]
		if w:
			var mt := ShaderMaterial.new()
			mt.shader = preload("res://shaders/paper.gdshader")
			cloth_on(mt, w)
			q[0].material_override = mt
	var f := look_of("floor", h.look.floor)
	laid.visible = not f.is_empty()
	if f:
		cloth_on(laid.material_override, f)
		laid.material_override.set_shader_parameter("shine", f.get("shine", .9))
	for it in main.haul.all:
		if it.get("room", "") == here:
			var q: Quilt = it.n.find_child("Quilt", true, false)
			if q:
				q.look(it.k, h.look.quilt)
var main: Node3D
var deco := false # moving things about
var here := "" # whose room this is, and which: "home3", "up3"
var lights: Array = []

var looks: RoomLooks # how your rooms stood (room_looks.gd)
func setup(m: Node3D) -> void:
	main = m
	looks = RoomLooks.new(m)

static func new_home() -> Dictionary:
	return {size = 0, up = false, box = {}, put = FIRST.duplicate(true), look = {wall = "", floor = "", quilt = ""}, own = {wall = [], floor = [], quilt = []}}

# ---- the others' homes, as the island tells of them. They are kept here, never in your own book: looking changes nothing of theirs
var seen := {} # friend -> {rev, size, up, look, put, yard, crops, wear}
var told := false # the island has said today who has a home and what is in it
var spare := {} # friend -> a home with the first bed in it, for whoever has none that we know of
var fresh := false # and has said something since
var late := {} # friend -> what is new, until it can be put in its place
var asked := {} # homes you were told about at the door
## What came from the island, taken apart: only what this game has, and only where it can stand.
func clean(who: String, o) -> Dictionary:
	if not o is Dictionary:
		return {}
	var h: Dictionary = main.haul.home(who)
	var n := func(v) -> bool: return (v is float or v is int) and is_finite(v)
	var rows := func(k: String, long: int) -> Array: return (o.get(k) if o.get(k) is Array else []).filter(func(q): return q is Array and q.size() == long and q[0] is String and n.call(q[1]) and n.call(q[2]) and n.call(q[3]))
	var c := {size = clampi(int(o.get("size", 0)) if n.call(o.get("size", 0)) else 0, 0, 2), up = is_same(o.get("up"), true), look = {}, box = {}, own = {}}
	for k in LOOKS:
		var id := str(o.look.get(k, "")) if o.get("look") is Dictionary else ""
		c.look[k] = id if LOOKS[k].has(id) else ""
	c.put = rows.call("put", 5).filter(func(q): return Haul.KINDS.has(q[0]) and n.call(q[4]) and absf(q[2]) < HALF[2][0] + 1. and absf(q[3]) < HALF[2][1] + 1.).map(func(q): return [q[0], int(q[1]), float(q[2]), float(q[3]), float(q[4])])
	c.yard = rows.call("yard", 4).filter(func(q): return Haul.KINDS.has(q[0]) and Vector2(q[1] - h.x, q[2] - h.z).length() < Haul.REACH + 1.).map(func(q): return [q[0], float(q[1]), float(q[2]), float(q[3])])
	c.crops = rows.call("crops", 5).filter(func(q): return Play.CROPS.has(q[0]) and Vector2(q[1] - h.x, q[2] - h.z).length() < Haul.REACH + 1.).map(func(q): return [q[0], float(q[1]), float(q[2]), int(q[3]), is_same(q[4], true)])
	var o_: Array = o.get("crops") if o.get("crops") is Array else []
	c.odd = range(c.crops.size()).filter(func(i): return o.get("odd") is Array and o.odd.any(func(j): return n.call(j) and int(j) >= 0 and int(j) < o_.size() and o_[int(j)] is Array and o_[int(j)].slice(0, 4) == c.crops[i].slice(0, 4)))
	if o.get("farm") is Dictionary and o.farm.get("at") is Array and o.farm.at.size() == 2 and o.farm.at.all(n) and Vector2(o.farm.at[0] - h.x, o.farm.at[1] - h.z).length() < Haul.REACH + 1.:
		var f := Field.clean(o.farm)
		c.farm = {at = f.at, a = f.a, n = f.n, tilled = f.tilled}
	c.paint = Paint.clean({on = o.get("paint")}).on
	c.hang = Frames.heard(o.get("hang"))
	c.wear = Mate.known(main, o.wear, who) if o.get("wear") is Dictionary else {}
	return c
func _leaf() -> String:
	return main.book_at().get_base_dir().path_join("homes.json")
static func _sound(d) -> String:
	return "ok" if d is Dictionary and d.get("url") is String and d.get("homes") is Dictionary else "broken"
## What was last seen of them, for when the island does not answer.
func recall() -> void:
	var got: Dictionary = Shelf.read(_leaf(), _sound).page
	if got.get("url", "") == main.net.url:
		for w in got.homes:
			if w in main.FRIENDS:
				hear(w, 0, got.homes[w])
## All of them at once: asked for each time the line is laid. What is told now is right, whatever number it has.
## The list and the news of one home come by two roads, and either may be first: `live` knows of whom there was news since we asked,
## so that a list written before it neither overwrites a home nor calls it empty. An answer to an earlier question is not listened to.
var round_ := 0
var live := {} # friend -> the question after which there was news of them
var tried := 0
var soon := 0. # until it is asked again
func anew() -> void:
	for l in [seen, late]:
		for w in l:
			if l[w]:
				l[w].rev = 0
	tried = 0
	ask()
func ask() -> void:
	var net = main.net
	soon = 0.
	round_ += 1
	var mine := round_
	net.ask("/homes", HTTPClient.METHOD_GET, "", func(st, got):
		if mine != round_:
			return
		if st == 0 or st >= 500: # it did not get through: a few more times, further and further apart
			if tried < 3:
				tried += 1
				soon = 3. * tried
			return
		if st != 200 or not got.get("homes") is Array: # an older island tells nothing of homes
			return
		all_told = true
		var l := {}
		for q in got.homes:
			if q is Dictionary and q.get("who") in main.FRIENDS:
				l[q.who] = true
				hear(q.who, int(q.get("rev", 0)), q.get("home"))
		for w in main.FRIENDS:
			if not l.has(w) and w != main.me.who and live.get(w, 0) != mine: # never came, or the island was put back to a day before they did
				late[w] = {}
		fresh = true)
var all_told := false
func _keep() -> void:
	Shelf.write(_leaf(), {url = main.net.url, homes = seen}, _sound)
func hear(who: String, rev: int, o) -> void:
	if who == main.me.who:
		return
	var c := clean(who, o)
	var was: Dictionary = late.get(who, seen.get(who, {}))
	if c and (rev == 0 or rev >= int(was.get("rev", 0))):
		c.rev = rev
		late[who] = c
## Puts what is new in its place, as soon as nobody is half way through a door.
func settle() -> void:
	if late.is_empty() or not main.shop.going.is_empty() or main.nap.step == "home":
		return
	var before := {}
	for who in late:
		before[who] = of(who)
	told = told or all_told
	for who in late:
		var c: Dictionary = late[who]
		var was: Dictionary = before[who]
		var yard: Array = [was.get("yard", []), was.get("crops", []), was.get("farm", {}), was.get("odd", [])]
		var shape: Array = [int(was.size), was.up]
		if c:
			seen[who] = c
		else:
			seen.erase(who)
		var now := of(who)
		if who != main.me.who:
			if yard != [now.get("yard", []), now.get("crops", []), now.get("farm", {}), now.get("odd", [])]:
				main.haul.lay_for(who)
				main.play.lay_for(who)
			if shape != [int(now.size), now.up]:
				if who_of(here) == who and (main.P.act == "sit" or not main.play.job.is_empty()):
					main.stop()
				main.shop.rebuilt(who)
			elif who_of(here) == who and here != "":
				sync()
			if who_of(here) == who and here != "" and walled():
				main.stop()
				main.go(main.shop.mats[here])
	late = {}
	if fresh:
		fresh = false
		_keep()
## What stands in this room is made to agree with what is written: what has not moved is not touched, nor whoever sits on it.
func sync() -> void:
	var b := Shop.base(here)
	var floor_ := 1 if here.begins_with("up") else 0
	var left: Array = of(who_of(here)).put.filter(func(q): return int(q[1]) == floor_ and Haul.KINDS.has(q[0]))
	var P = main.P
	for it in main.haul.all.filter(func(q): return q.get("room", "") == here):
		var same := left.find_custom(func(q): return q[0] == it.k and it.p.distance_to(b + Vector2(q[2], q[3])) < .003 and absf(angle_difference(q[4], it.a)) < .003)
		if same >= 0:
			left.remove_at(same)
			continue
		if P.act != "idle" and Haul.gap(it, P.p) < .4:
			main.stop()
		_out(it)
	for q in left:
		_stand(q[0], b + Vector2(q[2], q[3]), q[4])
	papered()
	if not Place.stand(P.p, .15) and not (P.act == "sit" and (P.fig.pose == "chair" or P.fig.bed > 0.)):
		main.go(Place.free_near(P.p))
## A guest cannot move anything: whether what was set down round them has cut them off from the way out.
func walled() -> bool:
	return not reached(main.P.p, 1.3 if main.P.act == "sit" else .45)
## Whether one can walk from the door to there.
func reached(to: Vector2, near := .3) -> bool:
	var from: Vector2 = main.shop.mats[here]
	var seen_ := {}
	var todo: Array[Vector2i] = [Vector2i.ZERO]
	while todo:
		var c: Vector2i = todo.pop_back()
		var p := from + Vector2(c) * .16
		if seen_.has(c) or not Place.stand(p, .2) and c != Vector2i.ZERO:
			continue
		if p.distance_to(to) < near:
			return true
		seen_[c] = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			todo.append(c + d)
	return false
func _out(it: Dictionary) -> void:
	Place.drop_solid(it.n)
	main.haul.all.erase(it)
	lights = lights.filter(func(l): return is_instance_valid(l) and l.get_parent() != it.n)
	it.n.queue_free()
## Whoever is not on the island sleeps in their own bed on the ground floor, and their lamps are out.
var sleeper := {} # {who, fig, bed, quilt, tag}
func _sleep(dt: float) -> void:
	var w := who_of(here)
	var bed := {}
	if here.begins_with("home") and w != main.me.who and seen.has(w) and main.net.on() and told and not main.net.mates.has(w):
		for it in main.haul.all:
			if it.get("room", "") == here and Haul.KINDS[it.k].has("lie"):
				bed = it
				break
	if sleeper and (bed.is_empty() or not is_same(sleeper.bed, bed) or sleeper.who != w):
		wake()
	if bed.is_empty() or main.P.act == "sit" and main.P.fig.bed > 0. and main.P.p.distance_to(bed.p) < 1.: # you got there first
		return
	if sleeper.is_empty():
		var props := (load("res://people/me.scn") as PackedScene).instantiate()
		main.isle.dress(props, true)
		var f := Figure.friend(w, props)
		main.add_child(f.root)
		for q in f.parts:
			f.parts[q].visible = false
		if seen[w].get("wear"):
			f.dress(seen[w].wear)
		f.pose = "snug"
		f.bed = Haul.KINDS[bed.k].seat
		f.sit_u = 1.
		f.clip = "sleep"
		var way := Vector2(sin(bed.a), cos(bed.a))
		var p: Vector2 = bed.p + way * Nap.DOWN
		f.root.position = Vector3(p.x, Place.walk_y(bed.p.x, bed.p.y), p.y)
		f.root.rotation.y = bed.a
		sleeper = {who = w, fig = f, bed = bed, quilt = bed.n.find_child("Quilt", true, false), tag = main.hud.add_tag("%s · 자는 중" % main.NAMES[w]), smile = 0.}
	var g: Figure = sleeper.fig
	g.clip = "sleep"
	g.update(dt, 0., "sit", 0., 0., 0.)
	if sleeper.quilt:
		sleeper.quilt.lay(Nap.UP, 1., 0., sin(g.t * 1.3))
	for l in lights:
		if is_instance_valid(l):
			l.light_energy = 0.
func wake() -> void: # they are up, or you have left them to it
	if sleeper:
		sleeper.fig.root.queue_free()
		sleeper.tag.queue_free()
		if sleeper.quilt and is_instance_valid(sleeper.quilt):
			sleeper.quilt.lay(sleeper.quilt.made, 0., 0., 0.)
		sleeper = {}
## At a friend's door: what you see may be old, or there may be nobody yet.
func greet(id: String) -> void:
	var w := who_of(id)
	if w == main.me.who or not main.net.url or asked.has(id) or id.begins_with("up"):
		return
	if not told:
		main.toast("이 집 소식을 아직 못 들었어요. %s 모습이에요" % ("마지막으로 본" if seen.has(w) else "처음"))
	elif not seen.has(w):
		main.toast("%s%s 아직 섬에 오지 않았어요. 빈 침대가 기다리고 있어요" % [main.NAMES[w], "은" if (main.NAMES[w].unicode_at(main.NAMES[w].length() - 1) - 0xAC00) % 28 else "는"])
	else:
		return
	asked[id] = true
func of(who: String) -> Dictionary:
	if who != main.me.who:
		if seen.has(who):
			return seen[who]
		if told or not main.purse.all.has(who): # nobody's book is begun by looking in at the door
			if not spare.has(who):
				spare[who] = new_home()
				spare[who].merge({yard = [], crops = []})
			return spare[who]
	if not main.purse.all.has(who):
		main.purse.all[who] = Purse.fresh()
	var m: Dictionary = main.purse.all[who]
	if not m.has("home"):
		m.home = new_home()
	m.home.merge(new_home()) # what an older save knew nothing of
	return m.home
static func owner_of(id: String) -> int: # -1 for a shop
	return int(id.right(-4)) if id.begins_with("home") else int(id.right(-2)) if id.begins_with("up") else -1
func who_of(id: String) -> String:
	var i := owner_of(id)
	return main.FRIENDS[i] if i >= 0 and i < main.FRIENDS.size() else ""
func my_home() -> String:
	return "home%d" % main.FRIENDS.find(main.me.who)
func mine() -> bool: # standing in your own home
	return here != "" and who_of(here) == main.me.who
func shell(id: String) -> String:
	return "loft" if id.begins_with("up") else SIZES[clampi(int(of(who_of(id)).size), 0, 2)]
func stair_at(size: int) -> Vector2:
	return Vector2(HALF[size][0] - .72, -HALF[size][1] + 1.04)

# ---- coming and going
func enter(id: String, room: Room) -> void:
	here = id
	deco = false
	var i := owner_of(id)
	walls = []
	for n in room.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("wall"):
			var mt: ShaderMaterial = n.material_override.duplicate()
			var col := Color(WALL[i % WALL.size()])
			mt.set_shader_parameter("k_tint", Vector3(col.r, col.g, col.b))
			n.material_override = mt
			walls.append([n, mt])
	laid = MeshInstance3D.new()
	var half: Array = [4.1, 2.7] if id.begins_with("up") else HALF[int(of(who_of(id)).size)]
	var pl := PlaneMesh.new()
	pl.size = Vector2(half[0] * 2., half[1] + 2.75)
	laid.mesh = pl
	laid.position = Vector3(0, .004, (2.75 - half[1]) * .5)
	laid.material_override = ShaderMaterial.new()
	laid.material_override.shader = preload("res://shaders/paper.gdshader")
	laid.material_override.set_shader_parameter("ground", true)
	room.add_child(laid)
	var up := id.begins_with("up")
	var h := of(who_of(id))
	if up or h.up:
		var s := Goods.make("hatch" if up else "stair")
		var at := HATCH if up else stair_at(int(h.size))
		s.position = Vector3(at.x, 0, at.y)
		room.add_child(s)
		var b := Shop.base(id)
		Place.put_solid("stair" + id, [b.x + at.x, b.y + at.y, .62 if up else .5, .52 if up else 1.0, 0.])
	spawn()
	if mine():
		hearthless()
func leave() -> void:
	if here == "":
		return
	wake()
	Place.drop_solid("stair" + here)
	main.haul.clear_room()
	lights = []
	here = ""
	deco = false
func spawn() -> void:
	main.haul.clear_room()
	lights = []
	if here == "":
		return
	var b := Shop.base(here)
	var floor_ := 1 if here.begins_with("up") else 0
	for q in of(who_of(here)).put:
		if int(q[1]) == floor_ and Haul.KINDS.has(q[0]):
			_stand(q[0], b + Vector2(q[2], q[3]), q[4])
	papered()
## A home begun before there were kitchens gets its own, for nothing: where it stands in a new home, or along whichever wall has room before it.
## What stands there already is not touched; if there is no room at all it waits in the store room.
func hearthless() -> void:
	var h := of(main.me.who)
	if here != my_home() or int(h.box.get("kitchen", 0)) > 0 or h.put.any(func(q): return q[0] == "kitchen"):
		return
	var it := {k = "kitchen", who = main.me.who, room = here, p = Vector2.ZERO, a = 0., n = Node3D.new()}
	add_child(it.n)
	var b := Shop.base(here)
	var at := []
	for q in _walls(int(h.size)):
		if main.haul.fits(it, b + q[0], q[1]) and WORK.all(func(x): return Place.stand(b + q[0] + Vector2(x, .84).rotated(-q[1]), .2)) and reached(b + q[0] + Vector2(0, .84).rotated(-q[1])):
			at = q
			break
	it.n.queue_free()
	if at:
		_stand("kitchen", b + at[0], at[1])
		note()
	else:
		h.box.kitchen = 1
		main.keep()
		main.toast("작은 부엌이 생겼어요. 자리가 없어서 창고에 넣어 뒀어요")
const WORK := [-.36, .36] # where one stands at it: before the board, before the pot
static func _walls(size: int) -> Array: # [where, which way it faces], the best place first
	var x: float = HALF[size][0] - OFF_WALL
	var z: float = HALF[size][1]
	var l := [[Vector2(x, 1.41), -PI / 2.]]
	for s in [1., -1.]:
		for i in 40:
			var v := 1.9 - i * .1
			if v > -z + .9:
				l.append([Vector2(s * x, v), -s * PI / 2.])
	for i in int((x - .3) * 20.):
		l.append([Vector2(x - .3 - i * .1, -z + OFF_WALL), 0.])
	return l
func _stand(k: String, p: Vector2, a: float) -> Dictionary:
	var it := {k = k, who = who_of(here), room = here, p = p, a = a, n = Goods.make(k)}
	main.haul.add_child(it.n)
	main.haul.all.append(it)
	main.haul._at(it, p, a)
	if k == "stampbox" and it.who == main.me.who:
		main.stamps.mark(it.n)
	if GLOW.has(k):
		var l := OmniLight3D.new()
		l.position = Vector3(0, GLOW[k][0], .16 if k == "fireplace" else 0.)
		l.omni_range = GLOW[k][1]
		l.light_color = Color("#ffb468") if k == "fireplace" else Color("#ffd9a0")
		l.set_meta("e", GLOW[k][2])
		it.n.add_child(l)
		lights.append(l)
	return it
## Writes down where everything in this room stands.
func note() -> void:
	if here == "":
		return
	var b := Shop.base(here)
	var floor_ := 1 if here.begins_with("up") else 0
	var h := of(who_of(here))
	var was: int = h.put.hash()
	h.put = h.put.filter(func(q): return int(q[1]) != floor_)
	for it in main.haul.all:
		if it.get("room", "") == here:
			h.put.append([it.k, floor_, snappedf(it.p.x - b.x, .001), snappedf(it.p.y - b.y, .001), snappedf(it.a, .001)])
	if h.put.hash() != was:
		main.presents.did("decorate")
	main.keep()
func step(dt: float) -> void:
	for l in lights:
		if is_instance_valid(l):
			l.light_energy = 0. if l.get_meta("dark", false) else l.get_meta("e") * (.45 + .75 * main.shop.night) * (1. + (.09 * sin(main.sky.clock * 9.) * sin(main.sky.clock * 5.3) if l.omni_range > 3.5 else 0.))
	if soon > 0. and main.net.on():
		soon -= dt
		if soon <= 0.:
			ask()
	settle()
	_sleep(dt)

# ---- buying
static func price(k: String) -> int:
	return int(Haul.KINDS[k].get("price", 0))
static func list() -> Array:
	return Haul.KINDS.keys().filter(func(k): return Haul.KINDS[k].has("price"))
const MOST := 99 # of one kind in the store room; what is put away there goes in all the same
func buy(k: String) -> bool:
	var m: Dictionary = main.purse.mine()
	if m.beom < price(k) or int(of(main.me.who).box.get(k, 0)) >= MOST:
		return false
	m.beom -= price(k)
	var h := of(main.me.who)
	h.box[k] = int(h.box.get(k, 0)) + 1
	main.keep()
	return true
func next_size() -> int: # the next one to be built, or -1
	var s := int(of(main.me.who).size) + 1
	return s if s < SIZES.size() else -1
## What the home will be, drawn before anything is paid: {size, up, put, away: what stands where the stair will be and goes to the store room, bed: a bed is in the way}
func plan(what: String) -> Dictionary:
	var h := of(main.me.who)
	var o := {size = int(h.size), up = h.up or what == "up", put = h.put.duplicate(true), away = [], bed = false}
	if what != "up" and next_size() > 0: # the walls move out; what stood along them goes with them
		o.size = next_size()
		o.put = grown(o.put, o.size - 1, o.size)
	if o.up:
		for q in o.put.filter(func(q): return int(q[1]) == 0 and _under_stair(q, o.size)):
			if Haul.KINDS[q[0]].has("lie"):
				o.bed = true
			if q[0] != "kitchen": # it looks for another wall by itself
				o.away.append(q[0])
			o.put.erase(q)
	return o
## Where things stand once the walls have moved out, from one size of house to another.
static func grown(put: Array, from: int, to: int) -> Array:
	var l := put.duplicate(true)
	for n in range(from, to):
		var was: Array = HALF[n]
		var now: Array = HALF[n + 1]
		for q in l:
			if int(q[1]) == 0:
				q[2] = signf(q[2]) * (now[0] - was[0] + absf(q[2])) if q[0] == "kitchen" and absf(q[2]) > was[0] - .9 else float(q[2]) * now[0] / was[0]
				q[3] = -now[1] + .14 + (float(q[3]) + was[1]) if q[3] < 0. else q[3]
	return l
func _under_stair(q: Array, size: int) -> bool: # or on the floor before it
	var k: Dictionary = Haul.KINDS[q[0]]
	if k.has("flat"):
		return false
	var p := Vector2(q[2], q[3])
	var s := stair_at(size)
	return Haul.meet(p, k.w, k.d, q[4], s, .5, 1.0, 0.) or Haul.gap({k = q[0], p = p, a = q[4]}, s + Vector2(0, 1.35)) < .4
func build(what: String) -> bool:
	var m: Dictionary = main.purse.mine()
	var h := of(main.me.who)
	var s := next_size()
	var cost: int = UP.price if what == "up" else BUILD[s].price if s > 0 else -1
	if cost < 0 or m.beom < cost or what == "up" and h.up:
		return false
	var o := plan(what)
	if o.bed: # nobody's bed is put away for them
		return false
	if not main.play.job.is_empty(): # a pot half cooked: it stays in the bag as it was
		main.stop()
	m.beom -= cost
	main.frames.moved(int(h.size), int(o.size))
	h.size = o.size
	h.up = o.up
	h.put = o.put
	for k in o.away:
		h.box[k] = int(h.box.get(k, 0)) + 1
	main.shop.rebuilt(main.me.who)
	main.keep()
	return true

# ---- setting up a room
## Out of the box and onto the floor: the first free place, near you first.
func take_out(k: String) -> bool:
	var h := of(main.me.who)
	if not mine() or int(h.box.get(k, 0)) < 1:
		return false
	var it := {k = k, who = main.me.who, room = here, p = Vector2.ZERO, a = 0., n = Node3D.new()}
	add_child(it.n)
	var b := Shop.base(here)
	var from: Vector2 = main.P.p + Vector2(0, -.9)
	var spot = null
	for i in 420:
		var p := from + Vector2.from_angle(i * 2.4) * .17 * sqrt(float(i))
		if p.distance_to(b) < 9. and main.haul.fits(it, p, 0.):
			spot = p
			break
	it.n.queue_free()
	if spot == null:
		return false
	h.box[k] = int(h.box[k]) - 1
	if h.box[k] <= 0:
		h.box.erase(k)
	_stand(k, spot, 0.)
	papered()
	note()
	main.stamps.did("S34")
	return true
func put_away(it: Dictionary) -> void:
	if it.get("room", "") != here or it.who != main.me.who:
		return
	var h := of(main.me.who)
	h.box[it.k] = int(h.box.get(it.k, 0)) + 1
	Place.drop_solid(it.n)
	main.haul.all.erase(it)
	it.n.queue_free()
	lights = lights.filter(func(l): return is_instance_valid(l) and l.get_parent() != it.n)
	note()

# ---- the button
func offer() -> Array:
	var P = main.P
	if here == "":
		return []
	if deco:
		var it: Dictionary = main.haul.near(P.p, P.a, 1.1)
		return ["push" if Haul.KINDS[it.k].heavy else "lift", "%s %s   T 창고에 넣기" % [Haul.KINDS[it.k].name, "밀기" if Haul.KINDS[it.k].heavy else "들기"]] if it else main.frames.offer()
	var b := Shop.base(here)
	var up := here.begins_with("up")
	if up and P.p.distance_to(b + HATCH + Vector2(0, .95)) < .8:
		return ["leave", "아래층으로 내려가기"]
	if not up and of(who_of(here)).up and P.p.distance_to(b + stair_at(int(of(who_of(here)).size)) + Vector2(0, 1.35)) < .8:
		return ["climb", "2층으로 올라가기"]
	if not up and P.p.distance_to(main.shop.mats[here]) < .8:
		return ["leave", "밖으로 나가기"]
	if sleeper and P.p.distance_to(sleeper.bed.p) < 1.6 and thing().is_empty():
		return ["hush", "이불 여며 주기"]
	var it := thing()
	if it:
		if it.k == "kitchen":
			return ["cook", main.play._recipe(Play.COOK, "끓이기")]
		if Haul.KINDS[it.k].has("lie"):
			return ["bed", "침대에 눕기   X 앉기"]
		if Haul.KINDS[it.k].has("seat"):
			return ["rest", "앉기"]
		return ["use", TOUCH[it.k][0]]
	return main.frames.offer()
func thing() -> Dictionary:
	var P = main.P
	var o := {}
	var least := .75
	for it in main.haul.all:
		if it.get("room", "") == here and (TOUCH.has(it.k) or Haul.KINDS[it.k].has("seat") or it.k == "kitchen" and (P.p - it.p as Vector2).rotated(it.a).y > Haul.KINDS.kitchen.d):
			var g := Haul.gap(it, P.p)
			var ahead := Vector2(sin(P.a), cos(P.a)).dot((it.p - P.p as Vector2).normalized())
			g += .25 * (1. - ahead)
			if g < least and not (sleeper and is_same(it, sleeper.bed)):
				least = g
				o = it
	return o
## The quilt a little higher, so quietly that they do not wake.
func hush() -> void:
	if sleeper.is_empty():
		return
	var w: String = sleeper.who
	main.stop()
	main.face(main.P, sleeper.bed.p)
	main.play._work("drawer", func():
		if sleeper and sleeper.who == w:
			sleeper.fig.smile = 3.
			main.shop.say(main.NAMES[w], main.shop.next("hush", ["잠결에 조금 웃었어요.", "이불 끝을 꼭 쥐었어요.", "숨소리가 한 번 깊어졌어요."])), .95)
func use() -> void:
	var it := thing()
	if it.is_empty() or not TOUCH.has(it.k):
		return
	main.stop()
	main.face(main.P, it.p)
	if it.k == "wardrobe":
		main.open_book("wardrobe")
	elif it.k == "stampbox" and who_of(here) != main.me.who: # what is in it is theirs to show
		main.play._work("peep", func(): main.shop.say("도장 보관함", "뚜껑에 손때가 반들반들해요. 안은 주인이 보여 줄 때 보기로 해요."), .6)
	elif it.k == "stampbox":
		main.open_book("stamps")
		StampPage.pick = "30"
		main.book.draw_all()
	elif it.k == "piano":
		main.play.sit_at("piano", it)
	elif it.k in ["nightstand", "floorlamp"]:
		main.play._work("drawer", func():
			var l: Array = lights.filter(func(q): return is_instance_valid(q) and q.get_parent() == it.n)
			if l:
				var dark: bool = not l[0].get_meta("dark", false)
				l[0].set_meta("dark", dark)
				main.shop.say(Haul.KINDS[it.k].name, "딸깍. 창밖이 조금 더 잘 보여요." if dark else "딸깍. 방이 조금 포근해졌어요."), .95)
	else:
		var o: Array = TOUCH[it.k]
		main.play._work(o[1], func():
			if it.k == "fireplace":
				main.stamps.did("S07")
			main.shop.say(Haul.KINDS[it.k].name, main.shop.next("own_" + it.k, o[3])), o[2])
## The kitchen of this home, whoever's it is, or {}.
func pot() -> Dictionary:
	for it in main.haul.all if here else []:
		if it.k == "kitchen" and it.get("room", "") == here:
			return it
	return {}
## Into bed: along it, the head on the pillow.
func lie_down(it: Dictionary) -> void:
	var P = main.P
	main.stop()
	P.goal = null
	P.act = "sit"
	P.fig.pose = "lie"
	P.fig.bed = Haul.KINDS[it.k].seat
	var way := Vector2(sin(it.a), cos(it.a))
	P.want = atan2(way.x, way.y)
	var side := Vector2(way.y, -way.x)
	var off := clampf((P.p - it.p).dot(side), -.34, .34) if it.k in ["bigbed", "canopy"] else 0.
	main.glide(it.p + side * off + way * Nap.DOWN)
	main.nap.into(it)
func toggle() -> void:
	if not mine():
		main.toast("내 집에서만 꾸밀 수 있어요" if here else "집 안에서 꾸밀 수 있어요")
		return
	deco = not deco
	main.toast("꾸미는 중이에요. E 옮기기, R 돌리기, T 창고에 넣기" if deco else "다 꾸몄어요")
