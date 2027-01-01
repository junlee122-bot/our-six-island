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
const LOVE := {lux = ["glass"], thresh = ["glass"], nasera = ["glass", "fossil"], beatrice = ["fossil"], bongmison = ["glass"], himmel = ["glass", "camellia", "daisy", "tulip", "sunflower", "cosmos", "pansy"], gwen = ["camellia", "pansy"], muzan = ["camellia", "tulip"],
	lumi = ["camellia", "daisy", "sunflower", "cosmos"], frieren = ["daisy", "camellia", "cosmos", "pansy"], valkyrie = ["wood"], volibas = ["honey", "salmon"], makima = ["honey"], charong = ["honey", "daisy", "cosmos"], ttukkang = ["wood", "stone"], mongeul = ["apple", "daisy", "sunflower"], fortune = ["seabream", "carp"], shanks = ["seabream"], naru = ["wood"], danchu = ["cone"], dami = ["glass"]}
const HATE := {naru = ["urchin"], danchu = ["urchin"], dami = ["honey"], lux = ["stone"], himmel = ["stone"], nasera = ["stone"], valkyrie = ["camellia", "daisy", "tulip", "sunflower", "cosmos", "pansy"], charong = ["urchin"], ttukkang = ["camellia", "daisy", "tulip", "sunflower", "cosmos", "pansy"], mongeul = ["stew"], jeong = ["minnow", "crucian", "carp", "mackerel", "seabream", "catfish", "sculpin", "salmon", "olive_flounder"]}
## What is dug up, dived for, grown, made and cooked. Not lying about, so it has no roads.
const MORE := {
	fossil = {name = "암모나이트 화석", sell = 600, say = "빙글빙글, 아주 오래전에 멈춘 바다예요."},
	conch = {name = "소라", sell = 350, say = "입술이 분홍색이에요."}, urchin = {name = "성게", sell = 480, say = "따가워 보여도 천천히 꼼지락거려요."}, abalone = {name = "전복", sell = 1200, say = "뒤집으면 안쪽이 무지개예요."},
	seed_strawberry = {name = "딸기 씨앗", sell = 20, say = "사흘이면 열리고, 그 뒤로 이틀마다 또 열려요."}, seed_carrot = {name = "당근 씨앗", sell = 15, say = "사흘이면 세 뿌리."}, seed_radish = {name = "무 씨앗", sell = 25, say = "사흘이면 두 개."}, seed_pumpkin = {name = "호박 씨앗", sell = 70, say = "닷새를 기다리면 커다란 하나."},
	strawberry = {name = "딸기", sell = 130, say = "씨가 콕콕 박혀 있어요."}, carrot = {name = "당근", sell = 130, say = "쑥 뽑힐 때 소리가 좋았어요."}, radish = {name = "무", sell = 180, say = "묵직하고 시원해요."}, pumpkin = {name = "호박", sell = 620, say = "품에 꽉 차요."},
	seed_pea = {name = "완두콩 씨앗", sell = 20, say = "봄에 심어요. 사흘이면 꼬투리가 셋."}, seed_tomato = {name = "토마토 씨앗", sell = 35, say = "여름에 심어요. 나흘이면 열리고, 사흘마다 또 열려요."}, seed_sweetpotato = {name = "고구마 순", sell = 25, say = "가을에 심어요. 나흘이면 셋."}, seed_cabbage = {name = "배추 씨앗", sell = 45, say = "가을과 겨울에 심어요. 닷새면 두 통."},
	pea = {name = "완두콩", sell = 100, say = "꼬투리를 누르면 톡, 하고 열려요."}, tomato = {name = "토마토", sell = 150, say = "햇볕이 아직 따뜻하게 남아 있어요."}, sweetpotato = {name = "고구마", sell = 140, say = "흙을 털면 자줏빛이 나와요."}, cabbage = {name = "배추", sell = 260, say = "겉잎까지 아삭해요. 품에 안고 가야 해요."},
	seed_lettuce = {name = "상추 씨앗", sell = 10, say = "봄에 심어요. 이틀이면 셋."}, seed_potato = {name = "씨감자", sell = 20, say = "봄에 심어요. 싹이 난 쪽을 위로. 사흘이면 넷."}, seed_wheat = {name = "밀 씨앗", sell = 30, say = "봄에 심어요. 나흘이면 네 단."},
	seed_pepper = {name = "고추 모종", sell = 25, say = "여름에 심어요. 사흘마다 계속 열려요."}, seed_cucumber = {name = "오이 모종", sell = 20, say = "여름에 심어요. 사흘마다 계속 열려요."}, seed_eggplant = {name = "가지 모종", sell = 35, say = "여름에 심어요. 나흘이면 둘."},
	seed_corn = {name = "옥수수 씨앗", sell = 40, say = "여름에 심어요. 나흘이면 세 자루."}, seed_watermelon = {name = "수박 씨앗", sell = 120, say = "여름에 심어요. 이레를 기다리면 커다란 하나."},
	seed_sorghum = {name = "수수 씨앗", sell = 25, say = "가을에 심어요. 나흘이면 네 단."}, seed_grape = {name = "포도 묘목", sell = 60, say = "가을에 심어요. 닷새면 열리고, 사흘마다 또 열려요."}, seed_spinach = {name = "시금치 씨앗", sell = 15, say = "가을과 겨울에 심어요. 사흘이면 셋."}, seed_scallion = {name = "대파 모종", sell = 15, say = "가을과 겨울에 심어요. 이틀이면 두 대."},
	seed_tulip = {name = "튤립 알뿌리", sell = 25, say = "봄에 심어요. 사흘이면 두 다발."}, seed_sunflower = {name = "해바라기 씨앗", sell = 35, say = "여름에 심어요. 나흘이면 두 다발."}, seed_cosmos = {name = "코스모스 씨앗", sell = 15, say = "가을에 심어요. 사흘이면 세 다발."}, seed_pansy = {name = "팬지 모종", sell = 20, say = "겨울에 심어요. 눈 속에서도 사흘이면 두 다발."},
	lettuce = {name = "상추", sell = 90, say = "잎끝이 꼬불꼬불, 아삭해요."}, potato = {name = "감자", sell = 110, say = "큰 것과 작은 것이 사이좋게 나왔어요."}, wheat = {name = "밀", sell = 140, say = "흔들면 사르르 소리가 나요."},
	pepper = {name = "고추", sell = 120, say = "맵지 않다고 적혀 있는데, 글쎄요."}, cucumber = {name = "오이", sell = 110, say = "까끌까끌해요. 반으로 뚝 부러뜨리고 싶어요."}, eggplant = {name = "가지", sell = 190, say = "문지르면 뽀득뽀득 소리가 나요."},
	corn = {name = "옥수수", sell = 190, say = "수염이 마르면 다 익은 거예요."}, watermelon = {name = "수박", sell = 780, say = "두드리면 통, 하고 대답해요."},
	sorghum = {name = "수수", sell = 150, say = "고개를 숙인 쪽이 더 잘 익었어요."}, grape = {name = "포도", sell = 180, say = "한 알 떼면 그 옆이 더 커 보여요."}, spinach = {name = "시금치", sell = 130, say = "추울수록 달아진대요."}, scallion = {name = "대파", sell = 110, say = "가방 밖으로 끝이 조금 나와요."},
	tulip = {name = "튤립", sell = 130, say = "낮에는 벌어지고 저녁에는 오므려요."}, sunflower = {name = "해바라기", sell = 170, say = "꺾은 뒤에도 해가 있는 쪽을 봐요."}, cosmos = {name = "코스모스", sell = 90, say = "바람보다 먼저 흔들려요."}, pansy = {name = "팬지", sell = 140, say = "얼굴이 저마다 조금씩 달라요."},
	compost = {name = "거름 한 줌", sell = 10, say = "낙엽 냄새가 나요. 한 포기에 한 번, 조금 특이한 것이 열려요."},
	chime = {name = "조개 풍경", sell = 380, say = "바람이 불면 바다 소리가 나요."}, duck = {name = "나무 오리", sell = 420, say = "아직 물에 띄워 본 적은 없어요."}, wreath = {name = "솔방울 리스", sell = 300, say = "문에 걸면 솔숲 냄새가 나요."},
	stew = {name = "생선 맑은탕", sell = 640, say = "무를 넣어 국물이 달아요."}, compote = {name = "사과 꿀조림", sell = 560, say = "뚜껑을 열면 가을 냄새."}, soup = {name = "당근 수프", sell = 520, say = "끝까지 저은 보람이 있어요. 둘이 먹으면 딱 맞겠어요."},
	braised = {name = "고등어 무조림", sell = 560, say = "바닥에 깐 무가 투명해졌어요. 은빛 껍질은 그대로고요."}}
static var isle: Island
static var said := {}

## A fish or a thing found: its name, what it is worth, a word about it.
static func about(k: String) -> Dictionary:
	return Fish.KINDS[k] if Fish.KINDS.has(k) else KINDS[k] if KINDS.has(k) else Bug.KINDS[k] if Bug.KINDS.has(k) else MORE.get(k, {})
static func is_fish(k: String) -> bool:
	return Fish.KINDS.has(k)

static func taste(who: String, k: String) -> String:
	return "love" if k in LOVE.get(who, []) else "hate" if k in HATE.get(who, []) else "like"
static func thanks(who: String, k: String, you: String) -> String:
	if said.is_empty():
		said = JSON.parse_string(FileAccess.get_file_as_string("res://goods/said.json"))
	return str(said.get(who, {}).get(k, said.get(who, {}).get(taste(who, k), Cast.plain(who, taste(who, k))))).replace("{me}", you)

## A thing to hold, about its own size; a fish is as long as an arm at most.
static func make(k: String, bare := false) -> Node3D:
	var hold := Node3D.new()
	if is_fish(k):
		var f := Fish.make(k)
		f.scale = Vector3.ONE * lerpf(.24, .52, float(Fish.KINDS[k].size))
		f.rotation = Vector3(0, PI / 2, 0)
		f.position.y = .07
		hold.add_child(f)
	elif Bug.KINDS.has(k) and not k in ["cicada", "hopper", "rhino"] and not bare:
		var b := Bug.body(k)
		Bug.flap(b, k, .2, false)
		hold.add_child(b)
	elif k == "camera":
		hold.add_child(Frames.camera())
	else:
		var n := (load("res://goods/%s.scn" % ("seeds" if k.begins_with("seed_") else k)) as PackedScene).instantiate()
		isle.dress(n, true)
		hold.add_child(n)
		if Quilt.KINDS.has(k):
			hold.add_child(Quilt.new(k))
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
			if Place.d.places.any(func(b): return b.has("door") and q.distance_to(Vector2(b.door[0], b.door[1]) + Vector2(sin(b.r), cos(b.r)) * .6) < 1.8): # not on a doorstep
				continue
			l.append([k, q.x, q.y])
			n += 1
	return l
