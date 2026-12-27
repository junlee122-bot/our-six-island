class_name Goods extends RefCounted
## What lies about the island, fresh every day and different for every friend; and who is glad of what.
## roads: near which of them it turns up; an empty list means the beaches.
const KINDS := {
	shell = {name = "조개껍데기", sell = 60, say = "귀에 대 보면 바다가 조금 들려요.", n = 5, roads = []},
	glass = {name = "바다 유리", sell = 260, say = "파도가 오래 쓰다듬어서 모난 데가 없어요.", n = 3, roads = []},
	camellia = {name = "동백꽃", sell = 150, say = "송이째 떨어져 있었어요. 아직 싱싱해요.", n = 3, roads = ["stair", "high", "low", "upwest"]},
	daisy = {name = "들꽃 묶음", sell = 50, say = "세 송이를 풀잎으로 묶었어요.", n = 5, roads = ["flower", "fields", "farm", "west"]},
	wood = {name = "단단한 나무", sell = 80, say = "옹이에서 새잎이 하나 났어요.", n = 4, roads = ["pines", "lake", "grove", "peak"]},
	cone = {name = "솔방울", sell = 40, say = "비가 오려고 하면 꼭 다물어요.", n = 4, roads = ["pines", "peak", "coast"]},
	stone = {name = "흰 띠 조약돌", sell = 30, say = "띠가 한 바퀴 끊기지 않았어요.", n = 4, roads = ["lake", "cove", "east", "peak"]},
	apple = {name = "사과", sell = 90, say = "저절로 떨어졌는데 멍이 하나도 없어요.", n = 3, roads = ["fields", "farm"]},
	honey = {name = "벌집 조각", sell = 220, say = "벌들이 두고 간 거예요. 아직 따뜻해요.", n = 2, roads = ["pines", "grove", "flower"]}}
const LOVE := {lux = ["glass"], thresh = ["glass"], nasera = ["glass"], bongmison = ["glass"], himmel = ["glass", "camellia", "daisy"], gwen = ["camellia"], muzan = ["camellia"],
	lumi = ["camellia", "daisy"], frieren = ["daisy", "camellia"], valkyrie = ["wood"], volibas = ["honey"], makima = ["honey"], fortune = ["seabream", "carp"], shanks = ["seabream"]}
const HATE := {lux = ["stone"], himmel = ["stone"], nasera = ["stone"], valkyrie = ["camellia", "daisy"], jeong = ["minnow", "crucian", "carp", "mackerel", "seabream"]}
static var isle: Island
static var said := {}

## A fish or a thing found: its name, what it is worth, a word about it.
static func about(k: String) -> Dictionary:
	return Fish.KINDS[k] if Fish.KINDS.has(k) else KINDS.get(k, {})
static func is_fish(k: String) -> bool:
	return Fish.KINDS.has(k)

static func taste(who: String, k: String) -> String:
	return "love" if k in LOVE.get(who, []) else "hate" if k in HATE.get(who, []) else "like"
static func thanks(who: String, k: String, you: String) -> String:
	if said.is_empty():
		said = JSON.parse_string(FileAccess.get_file_as_string("res://goods/said.json"))
	return str(said[who][taste(who, k)]).replace("{me}", you)

## A thing to hold, about its own size; a fish is as long as an arm at most.
static func make(k: String) -> Node3D:
	var hold := Node3D.new()
	if is_fish(k):
		var f := Fish.make(k)
		f.scale = Vector3.ONE * lerpf(.24, .52, float(Fish.KINDS[k].size))
		f.rotation = Vector3(0, PI / 2, 0)
		f.position.y = .07
		hold.add_child(f)
	else:
		var n := (load("res://goods/%s.scn" % k) as PackedScene).instantiate()
		isle.dress(n, true)
		hold.add_child(n)
	return hold

## Where today's things lie: [kind, x, z]. The same all day long for one friend, another walk for the next.
static func today(day: int, who: String) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("found %d %s" % [day, who])
	var l := []
	for k in KINDS:
		var o: Dictionary = KINDS[k]
		var n := 0
		var tries := 0
		while n < o.n and tries < 900:
			tries += 1
			var q: Vector2
			if o.roads.is_empty():
				q = Vector2(r.randf_range(-150, 150), r.randf_range(-20, 100))
				var y := Place.ground(q.x, q.y)
				if y < .3 or y > 1.15:
					continue
			else:
				var id: String = o.roads[r.randi() % o.roads.size()]
				var road: Dictionary = Place.d.roads.filter(func(v): return v.id == id)[0]
				var c: Array = road.c[r.randi_range(2, road.c.size() - 3)]
				q = Vector2(c[0], c[1]) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(road.w + .8, 6.5)
			if not Place.stand(q, .55) or Place.stair(q.x, q.y) or absf(Place.walk_y(q.x + .4, q.y) - Place.walk_y(q.x - .4, q.y)) > .3 or absf(Place.walk_y(q.x, q.y + .4) - Place.walk_y(q.x, q.y - .4)) > .3:
				continue
			if l.any(func(e): return q.distance_to(Vector2(e[1], e[2])) < 7.):
				continue
			l.append([k, q.x, q.y])
			n += 1
	return l
