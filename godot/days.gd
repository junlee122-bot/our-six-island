class_name Days extends RefCounted
## The day of the residents: when the hour turns they come out at one door and walk to the next, by the roads, and whoever does not live here yet comes with the
## first boat and leaves with the last. And every day two or three of those who only work here have something of their own to do: a walk, a chat, an hour on the square.
## Where somebody belongs is still Nests.where and nothing else. Here is only how they get there. Everybody has one body and is never in two places,
## and all computers agree, because the hour, the day and the roads (words/ways.json, made by `bake_ways.gd`) are the same for all.
const PACE := 1.5
const PIER := Vector2(12.7, 36.8) # where you step across to the boat
const BERTH := Vector3(12.6, 0., 39.9)
const SEA := Vector3(13.7, 0., 78.)
const DECK := [Vector2(.35, 1.1), Vector2(-.35, .5), Vector2(.4, -.2), Vector2(-.4, -.9), Vector2(.3, -1.5)] # on the boat, from its middle
const START := [110., 620., 1130.] # seconds into the day: the two things of today, and what the residents have between themselves (town.gd). As in moshi-server/src/town.ts
const LAP := Vector2(5.2, 4.4) # where 가붕 leaves the square
const LAST := 1980. # as long as the day is on the island's clock; played alone the day has no end, and it begins anew
const STAY := 150. # at each stop

## By themselves. at: where, which way they look, what they are at; say: heard as you come by; talk: when you speak to them there, once that day.
const SOLO := {
	lux = {stops = [[5.6, 3.4, -2.2, "peep"], [9.4, 6.6, .6, ""]], say = ["분수에 동전이 셋이요! 둘은 제 거예요!", "줄자야, 저기까지 몇 뼘이게?"], talk = ["오늘은 물고기 말고 발자국을 재는 날이에요!", "줄자요? 산책시키는 중이에요. 자꾸 감겨 있으면 답답하잖아요."]},
	beatrice = {stops = [[-7.3, -5.6, 2.3, "read"], [-5.6, 4.4, 2.2, "read"]], say = ["벽보에 틀린 글자가 하나 있는 거야.", "…알려 주진 않는 거야. 스스로 찾는 거야."], talk = ["산책이 아닌 거야. 벽보를 읽으러 나온 거야. 걸어서 왔을 뿐인 거야.", "햇빛은 책에 안 좋은 거야. 베티한테는… 조금 괜찮은 거야."]},
	shanks = {stops = [[27.2, -6.4, 2.9, ""], [9.6, 6.4, .8, "peep"]], say = ["빵은 딱딱할수록 안주에 좋지!", "감자, 감자… 세 알이면 되나. 네 알인가."], talk = ["장 보러 나왔지. 돈은 안 가져왔고.", "이야기 하나면 감자 세 알은 주더라고. 재미없으면 두 알!"]},
	frieren = {stops = [[-10.6, -1.4, -1.6, "peep"], [-7.6, 5.2, -.6, ""]], say = ["이 꽃, 처음 봐. …어제도 그랬나.", "이름은 다음에 물어볼게. 꽃한테."], talk = ["꽃 하나 보러 나왔어. 오는 길이 꽃보다 길었어.", "나쁘지 않아. 길도 봤으니까."]},
	gwen = {stops = [[6.8, -3.6, -2., ""], [-6.4, -4.4, 2.2, ""]], say = ["햇빛에서 보니까 전혀 다른 색이에요!", "저 구름, 솔기가 하나도 안 보여요. 대단해!"], talk = ["천은 햇빛을 봐야 진짜 색을 알아요!", "그래서 데리고 나왔는데, 제가 더 신났어요. 어쩜!"]},
	muzan = {stops = [[45.4, -5.2, .1, ""], [29.2, -6.8, .1, ""]], say = ["여기까지는 그늘이 이어지는군요.", "다음 차양까지 일곱 걸음입니다."], talk = ["그늘에서 그늘로 걷는 중입니다.", "방금 일곱 걸음이 고비였지요. 뛰지는 않았습니다. 빨리 걸었을 뿐입니다."]},
	valkyrie = {stops = [[-6.1, 5.4, 1.2, "hammer"], [6.1, 5.4, -1.2, "polish"]], say = ["이. 의. 자. 삐걱한다.", "됐다. 이제 노래 안 한다."], talk = ["벤치 다리 하나가 짧더라. 앉는 사람은 모린다. 의자는 안다.", "니 앉을 때 덜 흔들리면 그걸로 됐다. 말 안 해도 된다."]},
	lumi = {stops = [[3.6, 5.8, -2.6, "holler"], [-3.9, -5.4, .6, "holler"]], say = ["아, 아. 물소리에 맞춰서— 하나, 둘!", "방금 갈매기 화음 넣었지? 들었지?"], talk = ["분수는 박자를 안 틀려. 그래서 여기서 연습해.", "네 발소리도 껴 줄게. 둘째 박자. 좋아, 지금!"]},
	volibas = {stops = [[-7.6, -6.4, 2.4, "peep"], [12.9, 30.2, 0., "peep"]], say = ["벽보, 이상 없음!", "바다, 아직 있음! 좋다!"], talk = ["순찰이다! 수상한 건 하나도 없었다.", "하나도 없다니. 그게 제일 수상하다!"]},
	himmel = {stops = [[17.2, -6.6, 3., "door"], [2.4, -9.6, 3.1, "door"]], say = ["용사의 빵, 도착!", "식기 전에 왔다고 해 줘. 뛰었거든."], talk = ["배달이야. 두 집이면 끝나.", "두 번째 집은 벌써 세 번째 가는 중이고. 빵을 자꾸 두고 와서."]},
	makima = {stops = [[7.4, 3.2, -2., ""], [-7.8, 3.6, 2., ""]], say = ["신발 끝이 바다 쪽이네요. 오늘 낚시하겠네요.", "다들 바쁘시네요. 좋아요."], talk = ["오늘은 손님을 안 기다려요. 지나가는 사람들을 보러 나왔어요.", "당신은 세 번째로 지나갔어요. 네, 셌어요."]},
	charong = {stops = [[24.6, -33.4, .2, ""], [7.8, 1.6, -1.8, ""]], say = ["오늘 바람은 물을 많이 안 부어도 되겠어요.", "저 구름은 꼭 보리차 색이네요."], talk = ["찻잎 말고 바람을 맡으러 나왔어요.", "돌아가면 이 바람이랑 비슷한 걸로 한 잔 만들어 볼게요. 이름은 못 붙이지만요."]},
	ttukkang = {stops = [[17.6, -6.3, 3., "ear"], [-26.6, -6.4, 3., "ear"]], say = ["…", "나 아니야. 지나가는 길이야."], talk = ["산책이야. 문 보러 다니는 거 아니야.", "…저 집 문, 오른쪽으로 조금 처졌더라. 내일은 멀쩡할지도 모르지."]},
	mongeul = {stops = [[-6.9, 6.4, .5, ""], [5.4, -5.9, -.4, ""]], say = ["양이 없으니까 걸음이 빠르네. …느린가.", "저 돌, 양 닮았다. 셀 뻔했어."], talk = ["양들이 오늘은 따라오지 말래. 그래서 나만 나왔어.", "심심해서 구름 셌어. 하나. 큰 거 하나."]}}
## Two of them together: where each stands, and what you overhear, by turns. The first word is the first one's.
const PAIRS := [
	{who = ["valkyrie", "ttukkang"], at = [[-9.2, 6.6], [-8., 7.4]], say = ["다리 네 개면 안 흔들린다.", "세 개도 안 흔들려.", "그거는 의자가 아이다.", "앉으면 의자야."]},
	{who = ["charong", "frieren"], at = [[8.4, -5.6], [9.7, -5.]], say = ["식었는데, 데워 드릴까요?", "지금이 제일 좋아. 네 시간 뒤엔 더 좋고.", "그럼 저는 그때 올게요.", "응. 금방이네."]},
	{who = ["makima", "muzan"], at = [[57.6, 4.4], [58.9, 3.8]], say = ["저 시계, 얼마예요?", "얼마면 가져가시겠습니까.", "…둘 다 안 파는 거네요.", "즐거운 거래였습니다."]},
	{who = ["gwen", "lumi"], at = [[10.6, 4.2], [11.5, 5.2]], say = ["머리카락이 박자에 맞춰 흔들려요! 어쩜!", "이거 내 메트로놈이거든.", "끝만 다듬으면 반 박 빨라질까요?", "반 박은 안 돼! 반의반만!"]},
	{who = ["volibas", "mongeul"], at = [[-9.8, 3.4], [-8.7, 2.6]], say = ["양 스무 마리! 이상 없나!", "열아홉.", "뭐! 실종인가!", "하나는 자. 세면 깨."]},
	{who = ["lux", "shanks"], at = [[11.8, 28.4], [13.1, 27.8]], say = ["고래랑 팔씨름한 거요, 길이 쟀어요?", "팔 길이 말이냐, 고래 길이 말이냐!", "허풍 길이요!", "하하! 그건 줄자가 모자라지!"]},
	{who = ["himmel", "beatrice"], at = [[-10.4, -3.4], [-9.2, -4.2]], say = ["이 책 속 용사, 나랑 닮았지?", "삽화가 번진 거야.", "번져도 멋있다는 뜻이네.", "…책 덮는 거야."]}]
const PAIR_TALK := ["둘이서 이야기하던 중이었어요.", "이야기가 막 재미있어지던 참이에요."]
## A moment away from the counter: those who keep a shop all day long. Two of the four every day, one in the morning and one before the sun goes down.
const BREAKS := [
	{who = "thresh", id = "b0.0", at = [20., -5., -.4, "polish"], say = ["이 등은 어젯밤에 혼자 켜져 있었어요, 후후.", "유리를 닦으면 누가 다녀갔는지 보여요."], talk = ["가로등 유리를 닦으러 나왔어요. 밤이 지나가다 비춰 볼 수 있게요.", "가게요? 잠깐은 등불들끼리도 잘 있어요."]},
	{who = "nasera", id = "b1.0", at = [-3.2, 4.6, 2.4, "peep"], say = ["광장 화분, 이상 없음. 잎 열두 장.", "물은 아침에 주었습니다. 그늘만 확인합니다."], talk = ["광장 화분을 보러 나왔습니다. 제가 안 보면 아무도 잎을 세지 않습니다.", "씨앗이 필요하시면 서랍을 여셔도 됩니다. 값은 적혀 있습니다."]},
	{who = "hyungman", id = "b2.0", at = [26., -6., 3., ""], say = ["점심 산책은 외근으로 칩니다.", "단팥빵이냐 크루아상이냐. 이게 오늘의 제일 큰 결재예요."], talk = ["아내 몫까지 사려고 나왔어요. 하나만 사 가면 집이 좁아지거든요.", "안내소는 아내가 지키고 있어요. 솔직히 저보다 잘합니다."]},
	{who = "jjajang", id = "b3.0", at = [2.2, 6.6, -2.8, "holler"], say = ["광장 배달 완료입니다! 다음은 아직 안 정했습니다!", "편지 왔습니다! …제 가방이 왔습니다!"], talk = ["배달 나왔습니다! 광장은 하루에 한 번은 밟아야 합니다!", "우체국 편지 칸은 열려 있습니다! 제가 없어도 편지는 있습니다!"]}]
const AWAY_AT := [380., 1500.]
const AWAY_FOR := 230.
## The one who is out for a moment, u seconds into the day.
func away(u: float) -> Dictionary:
	for i in 2:
		if u >= AWAY_AT[i] and u < AWAY_AT[i] + AWAY_FOR:
			return BREAKS[posmod(day() + i * 2, 4)]
	return {}
## Seconds until they are back at the counter; 0 when nobody can say.
func back(who: String) -> float:
	var u := since()
	for i in range(0, 90):
		if stop(who, u + i * 10.) == "":
			return i * 10. + 40. if i else 40.
	return 0.
static var WAYS := {}
var main: Node3D
var s: Story
var going := {} # who -> {k, to, legs, i, u, wait}: on their way
var town: Town
var life: Life # what they do for their own sake
var hush: Hush # a neighbour who comes to another, and what the island has of it
var glint: Glint # 담이 and a light nobody has prepared
var spare: Spare # and what everybody does with a free moment
var beat := 0. # since the day began, when there is no island's clock
var was := "" # the hour a moment ago
var boat: Node3D
## Who has a place of their own while something is on for everybody: all day long, whatever else the day had in mind for them.
const FAIR := {name = {who = "ttukkang", id = "f0.0", at = [48.7, -22.5, -.6, ""], say = ["받침은 이름 길이만큼만. 미리 대면 재미없지.", "뒤에 뭐 있는지는 나도 몰라. 돌려 봐야 알지."], talk = ["이름이 길어지면 종이가 처져. 그래서 내가 여기 있는 거야.", "당근은 두고 가도 돼. 밤새 어디 안 가. …아마."]},
	fold = {who = "charong", id = "f1.0", at = [23.0, -6.5, -1.1, ""], say = ["끈은 한 번만 감아도 돼요. 풀 사람 생각해서요.", "어머, 눈송이가 봉투에 앉았어요. 그대로 부칠까 봐요."], talk = ["선반이 식으면 종이도 뻣뻣해져서요. 제가 옆에 서 있으려고요.", "어느 쪽을 먼저 여실래요? 천천히 고르세요."]}}
var boat_t := 0.
var heard := {} # what was overheard, and when
var gate := {} # doors that stand open a moment

func _init(story: Story) -> void:
	s = story
	main = s.main
	town = Town.new(self)
	life = Life.new(self)
	hush = Hush.new(self)
	glint = Glint.new(self)
	spare = Spare.new(self)
	if WAYS.is_empty() and FileAccess.file_exists("res://words/ways.json"):
		WAYS = JSON.parse_string(FileAccess.get_file_as_string("res://words/ways.json"))

# ---- what is on today
## The island's day, the same for all: it begins at five in the morning. Kst.day() is yours, and may be one ahead for the sake of what is given once a day;
## with others about, what everybody sees goes by this one alone.
static func isle(m: Node3D) -> int:
	return Kst.ahead + Kst.at(Kst.now()) if m.net.url else Kst.day()
func day() -> int:
	return isle(main)
## Two things a day: two who chat and one alone, or, every third day, two each by themselves. In fourteen days or so it has been everybody's turn.
static func today(d: int) -> Array:
	var names: Array = SOLO.keys()
	if d % 3 == 2:
		return [{solo = names[posmod(d * 5, 14)]}, {solo = names[posmod(d * 5 + 7, 14)]}]
	var p: Dictionary = PAIRS[posmod(d - d / 3, 7)]
	var one: String = names[posmod(d * 5, 14)]
	while one in p.who:
		one = names[(names.find(one) + 1) % 14]
	return [{pair = p}, {solo = one}] if d % 2 else [{solo = one}, {pair = p}]
static func who_of(o: Dictionary) -> Array:
	return o.pair.who if o.has("pair") else [o.solo]
func out_today() -> Array:
	return today(day()).reduce(func(l, o): return l + who_of(o), [])
## Theirs, when it is on today; {} for everybody else.
func fair(who: String) -> Dictionary:
	for k in FAIR:
		if FAIR[k].who == who and {name = main.harvest, fold = main.letters}[k].up():
			return FAIR[k]
	return {}
static func _fair(k: String) -> Dictionary: # by the name of the place
	for f in FAIR.values() + BREAKS + Glint.STOPS:
		if f.id == k.trim_prefix("out:"):
			return f
	return {}
## How long it has been day, in seconds.
func since() -> float:
	return fposmod(main.net.now(), Net.DAYS) if main.net.url else 0. if main.sky.time != was else fposmod(beat, LAST) # the hour has just turned: what beat still says is the night's
## Which stop they are at, or on the way to, now; "" when they are at work like every day.
func stop(who: String, u := since()) -> String:
	if main.sky.time != "day" or main.harvest == null or u > LAST:
		return ""
	if away(u).get("who", "") == who and main.sky.weather == "clear":
		return away(u).id
	if not SOLO.has(who):
		var g := glint.stop(u) if who == Glint.WHO else ""
		return g if g else town.stop(who)
	var f := fair(who)
	if f:
		return f.id
	var l := today(day())
	for i in 2:
		if who in who_of(l[i]):
			if u < START[i] or main.sky.weather != "clear" and who in ["muzan", "mongeul"]:
				return ""
			if l[i].has("pair"):
				if u < START[i] + 420.:
					return "p%d.%d" % [PAIRS.find(l[i].pair), l[i].pair.who.find(who)]
				break
			var n := int((u - START[i]) / (STAY + 60.))
			if n < 2:
				return "%s.%d" % [who, n]
			break
	return town.stop(who)
## For Nests.where: a stop is a place like any other. Somebody who has a chapter for you is where the chapter is.
func place(who: String) -> String:
	var k := stop(who)
	if k == "" and who == "ttukkang" and hush.visits() and not (s.running() and s.who == who): # over at 차롱's (hush.gd), for everybody: a chapter of your own waits for her to come home
		return "tea"
	if k.begins_with("@"):
		return "out:" + k
	return "" if k == "" or s.running() and s.who == who or s.ready(who) or who == "mongeul" and (s.coda(who) or s.hung or s.visit.stage or s.visit.wants()) else "out:" + k
static func spot(k: String) -> Array: # [where, which way]
	if k.begins_with("out:@"):
		return Town.spot(k.trim_prefix("out:"))
	var q := k.trim_prefix("out:").split(".")
	if q[0].begins_with("p") and q[0].substr(1).is_valid_int():
		var p: Dictionary = PAIRS[int(q[0].substr(1))]
		var a: Array = p.at[int(q[1])]
		var o: Array = p.at[1 - int(q[1])]
		return [end_of(k, Vector2(a[0], a[1])), atan2(o[0] - a[0], o[1] - a[1]), ""]
	var t: Array = _fair(k).at if _fair(k) else SOLO[q[0]].stops[int(q[1])]
	return [end_of(k, Vector2(t[0], t[1])), t[2], t[3]]
static func end_of(k: String, p: Vector2) -> Vector2: # where there really is room for them, as the roads have it
	var e = WAYS.get("ends", {}).get(k)
	return Vector2(e[0], e[1]) if e else p

# ---- from door to door
## A name for where somebody is, as the roads know it: a street door, their own spot, a stop, or the pier.
static func node(who: String, k: String, time := "day") -> String:
	if k == Nests.BOAT:
		return "pier"
	if k.begins_with("out:"):
		return k
	if k == "":
		return "at:" + who + (".dusk" if Guests.is_guest(who) and time != "day" else "")
	return "door:" + (Nests.INNER[k][0] if Nests.INNER.has(k) else k)
static func path(a: String, b: String) -> Array:
	var l = WAYS.get("ways", {}).get(a + ">" + b)
	var back := false
	if l == null:
		l = WAYS.get("ways", {}).get(b + ">" + a)
		back = true
	if l == null:
		return []
	var o: Array = l.map(func(q): return Vector2(q[0], q[1]))
	if back:
		o.reverse()
	return o
func _here(q: Dictionary) -> String: # the node they are at now
	var k: String = Shop.inside_at(q.p)
	if k:
		return node(q.who, k)
	if q.p.y < Guests.AWAY.y * .5:
		return "pier"
	if q.has("node") and q.p.distance_to(q.stood) < .6: # still where they were left; a story or a knock may have put them elsewhere
		return q.node
	if Guests.is_guest(q.who): # they have two such places
		for t in ["day", "dusk"]:
			var g: Array = Guests.due(q.who, t)
			if q.p.distance_to(Vector2(g[0], g[1])) < .6:
				return node(q.who, "", t)
		return ""
	var own: Array = Nests.spot(main, q.who, "")
	return "at:" + q.who if own and q.p.distance_to(own[0]) < .6 else ""
static func mark(q: Dictionary, n: String) -> void:
	q.node = n
	q.stood = q.p
## Off they go. False when there is no road for it: then they are simply there, once nobody looks.
func send(q: Dictionary, to: Array, k: String) -> bool:
	if going.has(q.who):
		return true
	spare.release(q.who)
	var a := _here(q)
	var b := node(q.who, k, main.sky.time)
	var way := path(a, b) if a != b else []
	if way.is_empty() and (a != b or a == "") and q.p.x < Place.ROOMS_AT and a != "pier" and Kst.now() > lost.get(q.who, 0.): # somewhere along the way: from here, then
		way = _join(q.p, b)
		if way.is_empty():
			lost[q.who] = Kst.now() + 20.
	if a != b and way.is_empty():
		return false
	going[q.who] = {k = k, to = to, b = b, way = way, leg = [], stage = "wait", u = 0., t = .5 + posmod(hash(q.who + main.sky.time), 160) / 10. if q.p.y > Guests.AWAY.y * .5 else 2. + 1.5 * going.values().filter(func(g): return g.near.y < Guests.AWAY.y * .5).size(), from = Shop.inside_at(q.p), near = q.p}
	return true
var lost := {} # who found no way a moment ago: it is a long search, and not for every second
const ASTRAY := 14. # called away in the middle of a road, one may be this far from the next that leads there
func _join(p: Vector2, b: String) -> Array:
	var best := ASTRAY
	var o := []
	for k: String in WAYS.get("ways", {}):
		if not k.ends_with(">" + b) and not k.begins_with(b + ">"):
			continue
		var l := path(k.get_slice(">", 0), b) if k.ends_with(">" + b) else path(k.get_slice(">", 1), b)
		for i in range(1, l.size()):
			var c: Vector2 = Geometry2D.get_closest_point_to_segment(p, l[i - 1], l[i])
			if c.distance_to(p) < best:
				best = c.distance_to(p)
				o = [p, c] + l.slice(i)
	if best > 2.5 and o: # over the grass to that road, round whatever stands between
		var by: Array = s._round(p, o[1])
		return [p] + by + o.slice(2) if by else []
	return o
func drop(who: String) -> void:
	going.erase(who)
## Which of them is seen in a room, for you stand in it.
func _with_you(k: String) -> bool:
	return k != "" and main.shop.id == k and main.shop.going.is_empty()
func _leg(g: Dictionary, l: Array) -> void:
	g.leg = l
	g.u = 0.
func _next(q: Dictionary, g: Dictionary) -> void:
	match g.stage:
		"wait":
			Place.drop_solid(q.who)
			if q.act == "sit":
				s._stand(q, Shop.base(g.from) + _foot(q) if g.from else q.p, q.home)
				Place.drop_solid(q.who)
			q.fig.clip = "" if q.fig.clip in ["read", "peep", "ear", "hammer", "polish", "holler"] else q.fig.clip
			q.fig.take("") if q.fig.clip == "" else null
			q.fig.hold_cup(false)
			q.erase("tea")
			g.stage = "out"
			if _with_you(g.from): # across the room to its door, before your eyes
				var inner: bool = Nests.INNER.has(g.k) and Nests.INNER[g.k][0] == g.from
				var door: Array = s._round(q.p, Nests.before(g.k) if inner else main.shop.mats[g.from])
				if door.is_empty(): # somebody stands in the only way: a little later, then
					g.stage = "wait"
					g.t = 3.
					Place.put_solid(q.who, [q.p.x, q.p.y, .3, 0., 0.])
					return
				_leg(g, [q.p] + door)
				return
			_next(q, g)
		"out":
			if g.from and g.way:
				_open(g.way[0])
			g.stage = "road"
			if g.way:
				_leg(g, _sill(g.way[0]) + g.way + _sill(g.way[-1]))
				if g.from == "" and q.p.y > Guests.AWAY.y * .5:
					g.leg[0] = q.p
				if g.near.y < Guests.AWAY.y * .5: # with the boat
					g.leg = [Vector2(BERTH.x, BERTH.z - 1.2)] + g.leg
				return
			_next(q, g)
		"road":
			g.stage = "in"
			if g.k == Nests.BOAT:
				_board(q)
				going.erase(q.who)
				return
			if Shop.ROOMS.has(g.k):
				if _with_you(g.k):
					var from: Vector2 = main.shop.mats[g.k]
					for v in Nests.INNER: # from the shop into their own room, or out of it
						if v == g.from and Nests.INNER[v][0] == g.k:
							from = Nests.before(v)
					_leg(g, [from] + s._round(from, Vector2(g.to[0].x, g.to[0].y)))
					return
			_next(q, g)
		"in":
			going.erase(q.who)
			q.v = 0.
			main.shop.settle(q, g.to, g.k if Shop.ROOMS.has(g.k) else "")
			mark(q, g.b)
			if g.k.begins_with("out:"):
				q.fig.clip = spot(g.k)[2]
## The door behind the place where you knock: they come out of it, and not out of the air before it.
func _sill(p: Vector2) -> Array:
	for d in main.shop.doors:
		if d.out.distance_to(p) < .1 and not Shop.is_home(d.id):
			var l: Array = WAYS.get("leaf", {}).get(d.id, [0., 0.])
			var o: Vector2 = d.p - Vector2(sin(d.a), cos(d.a)) * (float(l[0]) - .15)
			sill[o] = Place.walk_y(d.out.x, d.out.y) + float(l[1])
			return [o]
	return []
var sill := {} # doors, and how high one stands on their sills
func _foot(q: Dictionary) -> Vector2:
	return q.p - Shop.base(Shop.inside_at(q.p)) + Vector2(sin(q.home), cos(q.home)) * .55
func _walk(q: Dictionary, g: Dictionary, dt: float) -> void:
	if g.leg.size() < 2:
		_next(q, g)
		return
	var a: Vector2 = g.leg[0]
	var b: Vector2 = g.leg[1]
	var fwd := (b - a).normalized()
	var here_: Vector2 = a + fwd * float(g.u) # on the road itself, not beside it: else they would sway
	# somebody in the way is walked round, whoever comes the other way is passed on the right, and nobody treads on the heels of the one before
	var side := 0.
	var slow := 1.
	if main.shop.inside() == (here_.x > Place.ROOMS_AT):
		side = _round(main.P.p - here_, fwd, false)
		for w in main.net.mates: # and the friends who are here
			side = side if side or not main.net.mates[w].here else _round(main.net.mates[w].p - here_, fwd, false)
	for o in main.crowd:
		if o == q or absf(o.p.x - here_.x) > 1.6 or absf(o.p.y - here_.y) > 1.6:
			continue
		var by: Vector2 = o.p - here_
		if going.has(o.who) and going[o.who].stage != "wait":
			if Vector2(sin(o.home), cos(o.home)).dot(fwd) > .2:
				if g.k == Nests.BOAT and going[o.who].k == Nests.BOAT: # one behind the other, the nearest to the boat first
					if by.length() < .8 and [_rest_of(o.who), o.who] < [_rest_of(q.who), q.who]:
						slow = 0.
				elif by.length() < .8 and by.dot(fwd) > .08:
					slow = minf(slow, .45)
			elif not side:
				side = _round(by, fwd, true)
		elif not side and not o.has("deck"):
			side = _round(by, fwd, false)
	if g.k == Nests.BOAT and g.leg.size() == 2 and here_.distance_to(PIER) < .3 and not _room():
		q.v = 0. # until the boat is there, and has a place
		q.home = lerp_angle(q.home, 0., 1. - exp(-dt * 5.))
		return
	g.side = move_toward(g.get("side", 0.), side, dt * 1.6)
	q.v = move_toward(q.get("v", 0.), PACE * slow, dt * 4.)
	g.u += q.v * dt
	while g.leg.size() > 1 and g.u >= g.leg[0].distance_to(g.leg[1]):
		g.u -= g.leg[0].distance_to(g.leg[1])
		g.leg.pop_front()
	if g.leg.size() == 2 and g.stage == "road" and Shop.ROOMS.has(g.k):
		_open(g.leg[0])
	if g.leg.size() < 2:
		g.u = 0.
	a = g.leg[0]
	b = g.leg[1] if g.leg.size() > 1 else a + fwd
	fwd = (b - a).normalized()
	var p: Vector2 = a + fwd * float(g.u)
	var off: Vector2 = p + fwd.orthogonal() * float(g.side)
	if absf(g.side) > .02:
		for f in [1., .6, .3]:
			var off_: Vector2 = p + (off - p) * f
			if Place._ok(p, off_, Place.walk_y(p.x, p.y), .2):
				p = off_
				break
	p = q.p.move_toward(p, dt * 2.7) if q.p.distance_to(p) < 1.5 else p
	q.p = p
	q.home = lerp_angle(q.home, atan2(fwd.x, fwd.y), 1. - exp(-dt * 7.))
	var y := Place.walk_y(p.x, p.y)
	if sill.has(a) or sill.has(b):
		var on := clampf(p.distance_to(a if sill.has(a) else b) / maxf(.1, a.distance_to(b)), 0., 1.)
		y = lerpf(sill[a if sill.has(a) else b], y, smoothstep(0., 1., on))
	if p.y > PIER.y + .5 and p.x < Place.ROOMS_AT and g.near.y < Guests.AWAY.y * .5: # across the gangway
		y = lerpf(Place.walk_y(PIER.x, PIER.y), .7, clampf((p.y - PIER.y) / 2., 0., 1.))
	q.fig.root.position = Vector3(p.x, lerpf(q.fig.root.position.y, y, 1. - exp(-dt * 14.)) if absf(q.fig.root.position.y - y) < 1.2 and Vector2(q.fig.root.position.x, q.fig.root.position.z).distance_to(p) < 1. else y, p.y)

func _rest_of(who: String) -> float: # of the road
	var g: Dictionary = going[who]
	var n: float = -float(g.u)
	for i in range(1, g.leg.size()):
		n += g.leg[i - 1].distance_to(g.leg[i])
	return snappedf(n, .01) if g.stage == "road" else 9999.
## How far to the side of the road, so as to pass whoever is there, or 0.
static func _round(by: Vector2, fwd: Vector2, right: bool) -> float:
	var on := by.dot(fwd)
	if by.length() > 1.5 or on < -.25:
		return 0.
	var l := by.dot(fwd.orthogonal())
	if absf(l) > .72:
		return 0.
	return -.4 if right else l - .74 * (signf(l) if absf(l) > .02 else 1.)
## Two steps of light on the threshold while somebody goes through.
func _open(at: Vector2) -> void:
	if main.shop.inside() or main.P.p.distance_to(at) > 30.:
		return
	for d in main.shop.doors:
		if d.out.distance_to(at) < 1.6 and not gate.has(d.id):
			var n := Goods.make("doorway")
			main.add_child(n)
			var leaf: Array = WAYS.get("leaf", {}).get(d.id, [0., 0.])
			n.position = Vector3(d.p.x - sin(d.a) * leaf[0], Place.walk_y(d.out.x, d.out.y) + leaf[1], d.p.y - cos(d.a) * leaf[0])
			n.rotation.y = d.a
			gate[d.id] = {n = n, t = 0.}
			return

# ---- the boat
func _sails() -> bool:
	return going.values().any(func(g): return g.k == Nests.BOAT or g.near.y < Guests.AWAY.y * .5 and g.stage in ["wait", "out", "road"] and (g.leg.is_empty() or g.leg[0].y > PIER.y - 3.))
func _aboard() -> Array:
	return main.crowd.filter(func(q): return q.has("deck"))
func _room() -> bool: # the boat is there, and somebody can still step on
	return boat != null and not full and boat.position.distance_to(BERTH) < .5
func _board(q: Dictionary) -> void:
	if boat == null:
		main.guests.put(q, Guests.AWAY, 0.)
		return
	q.deck = _aboard().size()
	q.on = q.p - Vector2(boat.position.x, boat.position.z)
	full = q.deck == DECK.size() - 1
var full := false # five at a time; then it goes out, and comes back for the others
func _boat(dt: float) -> void:
	var want: bool = _sails() and s.arrival.boat == null and not main.title.visible
	if boat == null:
		if want:
			boat = Goods.make("ferry")
			main.add_child(boat)
			boat.position = BERTH if main.shop.inside() or main.P.p.distance_to(PIER) > 60. else SEA
			boat_t = 0.
		return
	boat_t += dt
	if want and not full:
		boat_t = 0.
		boat.position = boat.position.move_toward(BERTH, dt * maxf(.6, boat.position.distance_to(BERTH) * .45))
	elif boat_t > 4.:
		boat.position = boat.position.move_toward(SEA, dt * minf(3.4, (boat_t - 4.) * .9))
	boat.position.y = .05 * sin(main.sky.clock * 1.3) - .04
	boat.rotation = Vector3(.02 * sin(main.sky.clock * 1.1), 0, .03 * sin(main.sky.clock * .9))
	var gone: bool = boat.position.distance_to(SEA) < 1. or full and boat.position.z > 62.
	for q in main.crowd:
		if q.has("deck"):
			var d: Vector2 = DECK[q.deck]
			var l: float = q.on.distance_to(d)
			q.on = q.on.move_toward(d, dt * 1.4)
			q.v = 1.4 if l > .1 else 0.
			q.p = Vector2(boat.position.x, boat.position.z) + q.on
			q.fig.root.position = Vector3(q.p.x, lerpf(boat.position.y + .66, Place.walk_y(PIER.x, PIER.y), clampf((q.on.y + 1.9) / -1.1, 0., 1.)), q.p.y)
			q.home = lerp_angle(q.home, PI if l < .1 else atan2(d.x - q.on.x, d.y - q.on.y), 1. - exp(-dt * 4.)) # and a last look at the island
			if gone or s.arrival.boat != null:
				q.erase("deck")
				main.guests.put(q, Guests.AWAY, 0.)
	if gone and full:
		full = false
	elif gone and not want or s.arrival.boat != null:
		boat.queue_free()
		boat = null

func clear() -> void: # everybody simply is where the hour has them
	spare.clear()
	life.clear()
	going = {}
	full = false
	for q in main.crowd:
		q.erase("deck")
		q.erase("node")
	for k in gate:
		gate[k].n.queue_free()
	gate = {}
	if boat:
		boat.queue_free()
		boat = null
func step(dt: float) -> void:
	if main.sky.time != was:
		was = main.sky.time
		beat = 0.
	beat += dt
	for w in going.keys():
		var g: Dictionary = going[w]
		var q: Dictionary = s.nests.body(w)
		if q.get("secret", false) or is_same(main.shop.coming.get("q"), q):
			going.erase(w)
			continue
		if q.fig.feel_on and not q.fig.root.visible: # nobody moves a face that is out of sight, and it would last for ever
			q.fig.feel_on = false
		if main.talking and main.mate.get("who") == w or q.fig.feel_on:
			q.v = 0.
			continue
		if g.stage == "wait":
			g.t -= dt
			if g.t <= 0. and not (g.near.y < Guests.AWAY.y * .5 and (boat == null or boat.position.distance_to(BERTH) > .6) and s.arrival.boat == null):
				_next(q, g)
		else:
			_walk(q, g, dt)
	_boat(dt)
	for k in gate.keys():
		gate[k].t += dt
		if gate[k].t > 1.5:
			gate[k].n.queue_free()
			gate.erase(k)
	town.step(dt)
	life.step(dt)
	hush.step(dt)
	glint.step()
	spare.step(dt)
	_overhear()
## What you hear when you come by.
func _overhear() -> void:
	if main.talking or main.shop.inside() or main.title.visible or s.running():
		return
	for q in main.crowd:
		var k: String = q.get("node", "")
		if not k.begins_with("out:") or k.begins_with("out:@") or going.has(q.who) or q.p.distance_to(main.P.p) > 7.:
			continue
		var n := k.trim_prefix("out:").split(".")
		var now := Time.get_ticks_msec() * .001
		if n[0].begins_with("p") and n[0].substr(1).is_valid_int():
			var h: Dictionary = heard.get_or_add(n[0], {i = 0, t = 0.})
			var p: Dictionary = PAIRS[int(n[0].substr(1))]
			if now < h.t or p.who.any(func(w): return going.has(w) or s.nests.body(w).get("node", "") != "out:%s.%d" % [n[0], p.who.find(w)]):
				continue
			main.hud.bubble(p.who[h.i % 2], p.say[h.i])
			h.i = (h.i + 1) % 4
			h.t = now + (3.4 if h.i else 26.)
		else:
			var h: Dictionary = heard.get_or_add(k, {i = 0, t = 0.})
			if now >= h.t:
				main.hud.bubble(q.who, (_fair(k) if _fair(k) else SOLO[q.who]).say[(int(n[1]) + h.i) % 2])
				h.i += 1
				h.t = now + 17.
## Somebody is spoken to in the middle of something: does it stay in their hands?
func keeps(q: Dictionary) -> bool:
	return q.fig.clip != "" and (spare.keeps(q.who) or life.keeps(q.who) or q.get("busy", 0.) > 0.)
## For Bond.opening: what they are out for, once.
func opening(who: String) -> Array:
	var k: String = s.nests.body(who).get("node", "") if main.crowd.any(func(q): return q.who == who) else ""
	if not k.begins_with("out:") or k.begins_with("out:@") or Glint.has(k) or going.has(who) or int(main.bond.of(who).said.get("out", -1)) == Purse.day():
		return []
	return ["out", (_fair(k) if _fair(k) else SOLO[who]).talk]
## Where they are, for the notebook.
func tell(who: String) -> String:
	if who == "gabung":
		return {day = "광장 둘레를 돌고 있어요", dusk = "등대에 불을 켜러 갔어요", night = "등대 꼭대기에 있어요"}[main.sky.time]
	var q: Dictionary = s.nests.body(who)
	if q.is_empty():
		return "섬에 없어요"
	if going.has(who) and going[who].stage != "wait":
		var g: Dictionary = going[who]
		return "%s 가는 길이에요" % toward(who).replace("집으로", "집에")
	var k: String = Shop.inside_at(q.p)
	if k:
		return "집에 있어요" if k == Nests.room_of(who) else "%s 안에 있어요" % Shop.ROOMS[k].name
	return "막배로 돌아갔어요. 아침 첫배로 와요" if q.p.y < Guests.AWAY.y * .5 or q.has("deck") else "%s에 있어요" % Place.region(q.p)
## Where somebody who is on the road goes: 부두로, 집으로, 찻집으로, 호수로.
func toward(who: String) -> String:
	var g: Dictionary = going.get(who, {})
	if g.is_empty():
		return ""
	return "부두로" if g.k == Nests.BOAT else "집으로" if g.k == Nests.room_of(who) and g.k else _to(Shop.ROOMS[g.k].name) if Shop.ROOMS.has(g.k) else _to(Place.region(g.to[0]))
static func _to(n: String) -> String: # 찻집으로, 우체국으로, 호수로
	var c := (n.unicode_at(n.length() - 1) - 0xAC00) % 28
	return n + ("로" if c in [0, 8] else "으로")
