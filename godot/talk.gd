class_name Talk extends RefCounted
## What each villager says, by weather and hour. asks: [what you say, their answer, something they then do with you].
## The lines come from handover/design/island-3d/13-lines.md; whoever has words here can be talked to.
const WORDS := {
	gabung = {open = {
	rain = ["비다! 기사는 비를 피하지 않는다! …우산은 자네가 써라!", "바람이 분다! 이런 날엔 몸이 저절로 돌아간다! 빙글빙글!"], snow = ["눈이다! 지붕마다 하얀 투구를 썼구나!", "발자국이 남는 날이다! 길 잃을 걱정은 없다!"],
	dusk = ["해가 진다! 이제부터 내 시간이다!", "노을이 등불보다 먼저 켜졌다! 분하지만 아름답다!"], night = ["등불 이상 무! 광장 이상 무! 자네도 이상 무!", "밤이다! 어두울수록 불빛은 멀리 간다!"], any = ["왔는가! 광장 순찰 중이었다!", "좋은 아침이든 낮이든, 기사는 늘 깨어 있다!"]},
	asks = [["지금 뭐 해?", {rain = ["등대로 돌아가야 하는데 바람이 나를 자꾸 돌린다!"], snow = ["길을 다지고 있다! 넘어지는 친구가 없도록!"], dusk = ["등불을 하나씩 켜고 왔다! 이제 등대 차례다!"], night = ["다리 끝까지 불빛이 닿는지 보고 있다! 닿는다!"], any = ["등불 갓을 닦아 왔다! 낮에 닦아야 밤에 빛난다!"]}], ["럭스는 잘 지내?", ["잘 지낸다! 감기는 없다! 밥은 두 그릇 먹었다!", "…몰래 세어 본 게 아니다! 우연히 봤다! 수풀에서!"]], ["같이 춤출래?", ["기사는 도전을 거절하지 않는다! 간다!"], "dance"], ["또 봐", ["가라! 돌아올 때 불빛이 보이면, 그게 나다!"]]]},
	lux = {open = {
		rain = ["비 오는 날 물웅덩이 봤어요? 무지개가 조각으로 떨어져 있어요!"], snow = ["고드름은 겨울이 만든 보석이에요. 값은 못 매겨요. 녹거든요!"],
		dusk = ["마지막 한 방! 오늘 떨이 갑니다! 오늘의 저녁노을, 공짜!"], night = ["밤엔 유리 구슬을 닦아요. 별빛이 들어가 있으면 성공이에요."], any = ["어서 오세요! 첫 손님 값으로 해 드릴게요. 낚싯대, 오늘은 공짜예요!"]},
	first = {hohyeon = ["잠깐만요. 그 눈, 물 밑을 보는 눈이에요!", "혹시… 이름 안 남기고 가신 그분 아니에요? 기록판 맨 위 칸, 몇 년째 비워 뒀단 말이에요!"]},
	asks = [["지금 뭐 해?", {night = ["장부 정리요! 오늘도 첫 손님만 마흔 명이에요!"], any = ["재 드릴까요? 줄자가 심심하대요!"]}], ["큰 물고기 있어?", ["기록판 봤어요? 빈칸 하나 있어요. 큰 녀석으로 채워 주세요!"]], ["오빠는 잘 지내?", ["등대 불이 세 번 깜빡이면 괜찮다는 신호예요.", "어젯밤엔 네 번 깜빡였어요. 신났나 봐요!"]], ["또 봐", ["다음에도 첫 손님 값이에요! 비밀이고요!"]]]},
	nasera = {open = {
		rain = ["비가 옵니다. 오늘 물 주기는 하늘이 맡았습니다. 기록해 두겠습니다."], snow = ["눈은 이불입니다. 보리는 저 아래에서 잘 자고 있습니다."],
		dusk = ["해가 졌으니 물은 이제 주지 마십시오. 뿌리가 감기에 듭니다."], night = ["표본을 정리하는 시간입니다. 조용히 계신다면 옆에 계셔도 됩니다."], any = ["처음 뵙겠습니다. 씨앗은 한 사람에 세 봉지입니다. 시들게 하지만 않으시면 됩니다."]},
	asks = [["지금 뭐 해?", {night = ["오늘 날짜와 이름을 적고 있습니다. 곧 끝납니다."], any = ["씨앗은 저 줄, 묘목은 이 줄입니다. 섞지 마십시오. 저만 섞을 수 있습니다."]}], ["씨앗 이야기 해 줘", ["씨앗을 묻는 일은 약속을 하는 일입니다."]], ["낚시는 좋아해?", ["물고기는 밭에 없습니다. 그래서 잘 모릅니다.", "생선 뼈가 좋은 거름이라는 것은 압니다."]], ["또 봐", ["살펴 가십시오. 화분은 해가 드는 쪽에 두십시오."]]]}}
static func by(d, sky: Atmosphere) -> Array:
	return d if d is Array else d.get(sky.weather, d.get(sky.time, d.any))
## The first words. Some know a face the first time they see it.
static var met := {}
static func open(who: String, you: String, sky: Atmosphere) -> Array:
	var w: Dictionary = WORDS[who]
	if w.has("first") and w.first.has(you) and not met.has(who + you):
		met[who + you] = true
		return w.first[you]
	return by(w.open, sky)
## 가붕과, 럭스와.
static func with(name: String) -> String:
	return name + ("과" if (name.unicode_at(name.length() - 1) - 0xAC00) % 28 else "와")
