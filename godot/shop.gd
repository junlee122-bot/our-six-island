class_name Shop extends Node3D
## Going into the shops. A room stands far out beyond the island in the same world, so walking, talking and sitting work there as anywhere;
## which room you are in follows from where you stand.
const FAR := 1000. # the first room; the others stand further along
const GAP := 60.
## Whose room it is, the door it lies behind, where you come in, who is there and what can be touched: [what, x, z, how near, what the button says].
const SHOPS := {
	lamps = {door = "general", name = "등불 잡화점", mat = [-2.6, 2.95], folk = {thresh = [-1.9, -2.35, .15]}, touch = [
		["drawer", .35, -3.15, 1.25, "서랍 열어 보기"], ["sell", -.95, -1.15, 1.0, "저울에 팔 것 올리기"], ["today", 1.35, 1.35, .9, "오늘의 가구 보기"], ["brolly", -4.55, 2.55, 1.05, "우산꽂이에서 골라 보기"]]},
	clothes = {door = "tailor", name = "보송 옷집", mat = [.1, 2.95], folk = {makima = [2.9, .95, -.75], gwen = [-3.15, 1.75, .75]}, touch = [
		["clothes", 4.35, -.15, 1.3, "걸린 옷 입어 보기"], ["wardrobe", .1, -3.3, 1.15, "거울 앞에서 갈아입기"]]},
	bakery = {door = "bakery", name = "느긋한 빵집", mat = [-.4, 2.95], folk = {himmel = [-.2, -2.15, .05], frieren = [3.35, -4., .1, 3]}, touch = [
		["bread", -1.3, -.5, 1.25, "갓 구운 빵 하나 집기"], ["warm", -3.6, -.95, 1.0, "화덕 앞에서 손 녹이기"], ["read", 4.75, -3.15, 1.0, "쌓인 책 펼쳐 보기"]]},
	post = {door = "post", name = "우체국", mat = [-.9, 2.95], folk = {jjajang = [3.7, -1.95, 0.]}, touch = [
		["box", -1.9, -2.05, 1.1, "내 편지 칸 보기"], ["stamps", 2.95, -.35, 1.0, "우표 구경하기"], ["rug", -.9, 1., .8, "깔개 우표 들여다보기"]]},
	antique = {door = "antique", name = "밤 골동품", mat = [0., 1.75], folk = {muzan = [2.6, -2.05, -.3]}, touch = [
		["clocks", -1.9, -2.35, 1.0, "멈춘 시계 들여다보기"], ["globe", -4.3, .75, .9, "지구본 돌려 보기"], ["horn", 4.1, -.1, .9, "축음기 들여다보기"]]},
	tavern = {door = "tavern", name = "허풍 주점", mat = [.4, 2.95], folk = {shanks = [-3.2, -2.45, .55]}, touch = [
		["soup", -1.7, -1.35, 1.0, "국물 한 그릇 먹기"], ["stage", 2.0, -1.45, 1.0, "무대에서 연주하기"], ["wheel", 0., -3.75, 1.0, "배 키 돌려 보기"], ["cards", .7, 2.1, .75, "허풍 카드 앉기"]]},
	harbor = {door = "harbor", name = "낚시 기록소", mat = [.0, 2.95], folk = {lux = [2.95, -2.95, -.3]}, touch = [
		["record", -.3, -3.3, 1.2, "기록판 보기"], ["pool", -.4, .55, 1.5, "유리 바닥 들여다보기"], ["rods", -3.7, .6, .9, "낚싯대 구경하기"]]},
	seed = {door = "seed", name = "씨앗 가게", mat = [0., 2.95], folk = {nasera = [4.35, -1.35, -.75]}, touch = [
		["seed_strawberry", -1.74, -2.15, .7, ""], ["seed_carrot", -.58, -2.15, .7, ""], ["seed_radish", .58, -2.15, .7, ""], ["seed_pumpkin", 1.74, -2.15, .7, ""], ["lemon", -3.4, -.85, .9, "레몬나무 향기 맡기"], ["seedbook", 3.25, 1.5, .85, "이달의 씨앗 보기"]]},
	wood = {door = "wood", name = "목공방", mat = [.2, 2.95], folk = {valkyrie = [-3.0, -3.0, .05]}, touch = [
		["craft", -2.6, -1.35, 1.0, ""], ["bigchair", -4.7, -1.45, .8, "커다란 의자 올려다보기"], ["colors", 3.5, -1.0, 1.0, "색 견본 보기"]]},
	tea = {door = "tea", name = "날개 찻집", mat = [0., 2.95], folk = {charong = [1.55, -1.75, -.35]}, touch = [
		["pour", 0., .35, 1.0, "차 한 잔 따르기"], ["leaves", -3.55, -.75, .9, "찻잎 향기 맡기"]]},
	museum = {door = "museum", name = "모시 박물관", mat = [0., 2.95], folk = {beatrice = [0., -2.3, 0.]}, touch = [["donate", 0., -.95, .8, ""], ["pail", 1.72, 2.42, .85, "물속 들여다보기"]]},
	realty = {door = "realty", name = "집 안내소", mat = [-.6, 2.95], folk = {hyungman = [-3.7, -2.15, .16], bongmison = [3.85, -2.35, -.16]}, touch = [
		["model", 2.35, 2.2, 1.0, "섬 모형 들여다보기"], ["doll", 0., -2.85, 1.0, "인형 집 들여다보기"]]},
	light = {door = "lighthouse", name = "소라 등대", mat = [.6, 2.75], folk = {}, touch = [
		["climb", 1.25, -1.1, .85, "꼭대기로 올라가기"], ["log", 2.75, -.95, .9, "등대 일지 읽기"], ["stove", -1.15, -2.5, .9, "국 냄새 맡으며 손 녹이기"], ["chart", .95, -3.1, .8, "바다 지도 보기"], ["lanterns", -2.05, -2.55, .8, "등불 구경하기"]]},
	lens = {door = "", name = "등대 꼭대기", mat = [1.55, 2.75], folk = {}, touch = [
		["scope", -1.95, -1.0, .9, "망원경 들여다보기"], ["signal", 1.55, -1.05, .85, "세 번 깜빡이기"], ["shine", 2.45, .9, .75, "유리 닦기"], ["bulb", 0., .75, .8, "큰 등 올려다보기"]]},
	hall = {door = "hall", name = "모시모시 회관", mat = [0., 2.95], folk = {}, touch = [
		["hearth", 0., 1.35, .75, "화덕에 손 녹이기"], ["bell", -2.75, -2.45, .85, "종 줄 당기기"], ["days", -4.3, -2.35, .85, "달력 보기"], ["sacks", -4.55, .5, 1.2, "보따리 들여다보기"], ["photos", 4.35, -1.05, .95, "액자 구경하기"],
		["mugs", 4.25, -2.3, .8, "찻잔 하나 고르기"], ["song", -.75, -3.05, .8, "악보 들여다보기"], ["stage", .55, -3.2, .75, "무대에서 연주하기"]]},
	playhouse = {door = "playhouse", name = "놀이집", mat = [0., 2.95], folk = {jeong = [2.35, .4, -.7]}, touch = [
		["yut", -.85, 1.65, 1.05, "윷놀이 앉기"], ["drum", 3.7, 1.95, .85, "북 두드려 보기"], ["boxes", -4.2, 2.2, .9, "놀이 상자 구경하기"]]},
	# where residents live: nests.gd
	mend = {door = "smithy", name = "뚜깡의 수선방", mat = [.75, 2.75], folk = {ttukkang = [-.35, -1.45, -2.9]}, touch = [
		["m_warm", 2.3, -1.4, .7, "벽돌에 손 녹이기"], ["m_pot", 1.0, -1.6, .65, "금 간 찻주전자 보기"], ["m_glove", -2.2, -1.85, .75, "작업대 위 장갑 보기"], ["m_mended", 2.6, .1, 1.1, "고친 것 구경하기"], ["m_bed", -2.45, .5, .8, "문짝 침대 보기"]]},
	pantry = {door = "", name = "차롱의 찬장방", mat = [0., 2.75], folk = {charong = [.75, -.95, -.35]}, touch = [
		["p_cups", -3.1, -1.55, .85, "찻잔 구경하기"], ["p_gap", 2.5, -1.55, .8, "빈 찻잔 칸 보기"], ["p_bundle", -3.15, .55, .85, "묶인 보자기 보기"], ["p_rack", 2.75, .4, .85, "말리는 찻잎 냄새 맡기"], ["p_bay", 0., -1.6, .7, "창가 내다보기"]]},
	plum = {door = "nh1", name = "예림이네 집", mat = [-.4, 2.75], folk = {jeong = [-1.95, -1.3, -2.8]}, touch = [
		["j_bowls", 1.75, -.1, .7, "밥상 보기"], ["j_screen", 3.0, .45, .8, "돌려 세운 병풍 보기"], ["j_pot", -2.9, -1.5, .7, "솥 들여다보기"], ["j_jars", -3.0, .35, .85, "항아리 들여다보기"], ["j_moon", 1.75, -2.2, .7, "달창 내다보기"], ["j_plum", .3, -1.95, .55, "매화 가지 보기"]]}}
## Built after there were homes: they stand behind them all, so that a friend whose game is a little older is still seen in the right room.
static var LATER: Array = ["hall", "playhouse", "mend", "pantry", "plum"] + NestRooms.ALL.keys() + Pavilions.ROOMS.keys() # a new one goes to the very end
static var ROOMS: Dictionary = SHOPS.merged(NestRooms.rooms()).merged(Pavilions.ROOMS)
var pav := Pavilions.new()
const LENS := Vector3(60.6, 9.95, 90.) # where the glass room stands on the island, over the foot of the tower
## Things that have something to tell: what it is called, the movement, when the words come, where to look, and the lines. They come in turn, another first one every day.
static var TELL: Dictionary = TELLS.merged(NestRooms.tells())
const TELLS := {
	m_warm = ["따뜻한 벽돌", "warm", 1.6, [2.3, -2.5], ["벽 너머가 대장간 화덕이래요. 불은 하나인데 두 방이 따뜻해요.", "양말이 세 짝 마르고 있어요. 네 번째는 어디 있는지 본인도 모른대요.", "벽돌 하나가 헐거워요. 뚜깡이 자기 것은 늘 '내일' 고친대요."]],
	m_pot = ["금 간 찻주전자", "peep", .6, [1.3, -2.6], ["선반에 혼자 놓여 있어요. 옆구리에 가느다란 금이 하나 있어요.", "먼지가 하나도 없어요. 매일 닦나 봐요.", "꼬리표가 없어요. 고친 것에도, 고칠 것에도 안 섞여 있어요."]],
	m_glove = ["뒤집힌 장갑", "peep", .6, [-2.1, -3.], ["한 짝이 반쯤 뒤집혀 있어요. 안쪽에 고른 바늘땀이 한 줄이에요.", "연장마다 벽에 제 그림자가 그려져 있어요. 빈 그림자는 없어요.", "바이스에 문고리가 물려 있어요. 누구네 것인지는 모른대요."]],
	m_mended = ["고친 것과 고칠 것", "drawer", .95, [4.2, .1], ["선반에는 고친 것이 리본을 달고 있어요. 이름 대신 '다 됨'이라고만 적혀 있어요.", "아래 상자 꼬리표는 전부 '내일'이에요. 어제도 그랬을 것 같아요.", "시계, 냄비, 물뿌리개. 저마다 주인을 기다려요.", "상자 하나는 비었어요. 오늘 밤에 다 고친 거예요."]],
	m_bed = ["문짝 침대", "peep", .6, [-3.6, .4], ["머리맡이 헌 대문이에요. 손잡이도 달려 있어요.", "다리 하나는 책 세 권이에요. 맨 위 책 제목이 '가구 고치기'예요.", "이불은 천 조각을 이어 붙였어요. 같은 조각이 하나도 없어요."]],
	p_cups = ["찻잔들", "peep", .6, [-3.1, -2.6], ["잔마다 색도 손잡이도 달라요. 누구 것인지 적혀 있지는 않아요.", "세어 보니 스물셋이에요. 칸은 스물넷이고요.", "이가 나간 잔 하나는 나간 쪽이 벽을 보고 있어요. 부끄럽지 않게요."]],
	p_gap = ["빈 칸", "peep", .6, [2.4, -2.6], ["칸 하나가 비어 있어요. 작은 깔개는 벌써 깔려 있어요.", "여기만 나뭇결이 덜 바랬어요. 비워 둔 지 얼마 안 됐나 봐요.", "누구 자리냐고 물으면 차롱은 웃고 물을 끓여요."]],
	p_bundle = ["묶인 보자기", "peep", .6, [-4.3, .55], ["맨 아래 칸에 보자기가 하나 있어요. 매듭이 단단해요.", "귀퉁이가 여러 번 이사한 것처럼 닳았어요.", "풀어 보지는 않았어요. 매듭이 그러지 말래요."]],
	p_rack = ["말리는 찻잎", "peep", .6, [4., .4], ["뽕잎, 감잎, 귤껍질. 위에서부터 마른 순서예요.", "볕 냄새가 나요. 저녁인데도요.", "귤껍질이 꽃처럼 말려 있어요. 하나는 하트 모양인데 우연이래요."]],
	p_bay = ["창가 자리", "peep", .6, [0., -3.4], ["창이 셋이라 해가 천천히 돌아 나가요.", "이불이 동그랗게 개어져 있어요. 여기서 자나 봐요.", "읽던 책이 엎어져 있어요. '물 끓이는 법, 다시 처음부터'."]],
	j_bowls = ["밥상", "peep", .6, [1.75, -1.], ["밥그릇 둘, 숟가락 둘. 혼자 사는데 늘 두 벌이래요.", "반찬 접시가 셋이에요. 나물, 나물, 그리고 또 나물.", "한쪽 방석이 조금 더 폭신해요. 손님 쪽이래요."]],
	j_screen = ["병풍", "peep", .6, [4.3, .5], ["벽을 보고 서 있어요. 이쪽은 뒷면이에요.", "살짝 나온 귀퉁이에 금빛이 조금 보여요.", "돌려 보지는 않았어요. 예림이가 돌려 놓은 데는 까닭이 있겠죠."]],
	j_pot = ["솥", "warm", 1.6, [-2.1, -2.6], ["밥 익는 냄새예요. 뚜껑은 아직 열면 안 된대요.", "누룽지 냄새가 살짝 나요. 바로 지금이 제일 좋을 때래요.", "장작 두 개비. 불이 낮게 졸고 있어요."]],
	j_jars = ["항아리", "peep", .6, [-4., .2], ["제일 큰 독은 간장, 가운데는 된장, 작은 건 비밀이래요.", "뚜껑에 귀를 대면 뽀글, 하고 한 번 대답해요.", "마른 고추가 다섯 개. 하나는 벌써 국에 들어갔어요."]],
	j_moon = ["달창", "peep", .6, [1.75, -3.4], ["창이 달처럼 둥글어요. 종이 너머로 나뭇가지가 흔들려요.", "낮에는 해가, 밤에는 달이 이 안에 들어앉는대요.", "창호지에 작은 구멍이 하나. 매화 모양으로 막아 놓았어요."]],
	j_plum = ["매화 가지", "peep", .6, [.45, -2.7], ["머리에 꽂은 것과 같은 매화예요.", "꽃잎 하나가 항아리 옆에 떨어져 있어요. 치우지 않았어요.", "아직 안 핀 봉오리가 셋이에요."]],
	sacks = ["다 함께 채울 보따리", "drawer", .95, [-5.4, .6], ["보따리 셋이 나란히 걸려 있어요. 아직 셋 다 비어 있어요.", "풀빛 보따리예요. 첫 공사가 정해지면 여기에 하나씩 담는대요.", "꼬리표에 이름 적는 칸이 아홉 개예요. 얼마나 넣었는지 적는 칸은 없어요."]],
	photos = ["액자", "peep", .6, [5.4, .6], ["가운데 큰 액자는 비어 있어요. 첫 사진이 오기를 기다린대요.", "작은 액자에는 바다와 달과 들판이 있어요. 다 창밖에서 본 그대로예요.", "빈 액자 모서리에 종이 삼각이 벌써 붙어 있어요. 사진만 오면 돼요."]],
	song = ["악보", "read", .7, [-.55, -3.75], ["'섬 노래'라고 적혀 있어요. 음표가 일곱 개뿐이에요.", "여덟째 음 자리에 물음표가 있어요. 다 같이 정하재요.", "위쪽 벽에 같은 노래가 놋쇠 줄로 걸려 있어요. 바람이 불면 떨릴 것 같아요."]],
	boxes = ["놀이 상자", "drawer", .95, [-4.9, 2.2], ["제기, 주사위, 나무 말이 가지런해요. 쓰고 나면 제자리래요.", "맨 아래 상자는 텅 비었어요. '다음 놀이'라고 적혀 있어요.", "상자마다 닳은 모서리가 달라요. 분홍 상자를 제일 많이 열었나 봐요."]],
	drum = ["북", "hammer", 1.1, [4.35, 2.25], ["둥. 멍석 위 윷가락이 조금 떨렸어요.", "두둥. 지고 있는 쪽이 던질 때 치는 북이래요.", "둥, 둥. 가죽이 따뜻해요. 방금까지 누가 기대고 있었나 봐요."]],
	log = ["등대 일지", "read", .7, [3.6, -1.3], ["'맑음. 배 네 척. 전부 무사하다!' 글씨가 종이를 뚫을 것 같아요.", "'안개. 등을 두 배로 밝혔다. 두 배는 안 되는 등이었다. 그래도 밝혔다!'", "'럭스가 도시락을 남겼다. 콩만 남겼다. 콩을 더 넣겠다!'", "'오늘은 아무 일도 없었다. 등대지기에게 가장 좋은 날이다!'", "'계단을 다시 세었다. 백서른두 칸이다. 줄지 않았다!'"]],
	stove = ["난로", "warm", 1.6, [-1.35, -3.35], ["감자와 조개 냄새예요. 큰 국자가 하나 더 걸려 있어요. 손님 것이래요.", "솥뚜껑이 달그락. 다 끓었다는 뜻이래요.", "난로 옆에 장갑이 두 켤레 말라 가요. 하나는 아주 작아요."]],
	chart = ["바다 지도", "drawer", .95, [1.6, -4.1], ["우리 섬이 초승달처럼 누워 있어요. 빨간 핀은 여기, 등대예요.", "물이 깊은 곳마다 '조심!' 하고 적혀 있어요. 느낌표가 세 개씩이에요.", "섬 바깥쪽은 빈 종이예요. '언젠가!'라고 적혀 있어요."]],
	lanterns = ["등불", "drawer", .95, [-2.5, -3.6], ["셋 가운데 하나만 켜져 있어요. '밤에 오는 이를 위해'라고 적혀 있어요.", "유리가 티 하나 없어요. 매일 닦나 봐요.", "손잡이에 이름이 새겨져 있어요. 럭스, 가붕, 그리고 빈칸 하나."]],
	scope = ["망원경", "peep", .6, [-2.9, -2.4], ["광장 분수가 반짝여요. 누가 손을 흔드는 것도 같아요.", "꽃 언덕의 의자가 비어 있어요. 노을이 지기 전에 가면 앉을 수 있겠어요.", "먼 바다에 돛이 하나. 천천히 지나가요.", "우리 집 지붕이 보여요. 여기서도 한눈에 알겠어요.", "하늘과 바다 사이에 줄이 하나 있어요. 손으로 그은 것처럼 곧아요."]],
	shine = ["유리", "drawer", .95, [3.4, .6], ["뽀득뽀득. 바다가 한 겹 더 파래졌어요.", "손자국이 하나 있었어요. 가붕 것이래요. 매일 같은 자리예요.", "입김을 호 불고 별을 하나 그렸다가 닦았어요."]],
	bulb = ["큰 등", "peep", .6, [0., -.55], ["유리가 꽃봉오리처럼 겹겹이에요. 가운데 작은 불이 섬 끝까지 가요.", "가까이서 보니 불은 주먹만 해요. 나머지는 모두 유리가 하는 일이에요.", "렌즈 속에 내가 거꾸로 서 있어요. 아홉 명쯤 돼요."]],
	drawer = ["서랍", "drawer", .95, [0., -3.9], ["단추 하나. 쪽지에 '꼭 찾으러 올게요'라고 적혀 있어요.", "짝이 없는 장갑이에요. 손끝에 별이 수놓여 있어요.", "멈춘 회중시계예요. 바늘은 해 질 무렵을 가리켜요.", "말린 네잎클로버가 세 장. 한 장은 살짝 접혀 있어요.",
	"섬 지도인데, 없는 길이 하나 그려져 있어요.", "빈 병이에요. 이름표에는 '여름 냄새'라고 적혀 있어요.", "배표 두 장이에요. 한 장만 쓰였어요.", "작은 방울이에요. 흔들어도 소리가 안 나는데, 고양이는 돌아본대요.",
	"노랫말이 반만 적힌 종이예요. 뒷장은 비어 있어요.", "열쇠예요. 맞는 문은 아직 못 찾았대요.", "조개껍데기로 만든 단추예요. 바다에서 자란 옷에 달려 있었대요.", "편지 봉투예요. 받는 사람 칸에 '나에게'라고 적혀 있어요.",
	"몽당연필이 여섯 자루. 키 순서대로 누워 있어요.", "아무것도 없어요. 그런데 방금 닫힌 것처럼 따뜻해요.", "은색 낚싯바늘이에요. 끝이 둥글게 갈려 있어요. 아무도 안 다치게요.", "누군가의 안경이에요. 써 보면 세상이 조금 노을빛이에요."]],
	read = ["책", "read", .7, [5.1, -3.2], ["'빵이 부푸는 동안 할 수 있는 일 백 가지'. 첫 번째는 낮잠이에요.", "'구름 이름 짓기'. 빈칸이 더 많은 책이에요.", "'아주 느린 여행'. 사십 쪽째인데 아직 대문 앞이에요.", "'꽃을 피우는 마법'. 가장 많이 펼친 자국이 있어요.",
	"'단팥과 용기'. 책갈피 자리에 빵 부스러기가 있어요.", "'잠든 화덕을 깨우는 법'. 살살 부르면 된대요.", "'오래된 상자 여는 순서'. 마지막 장이 접혀 있어요."]],
	stamps = ["우표", "drawer", .95, [3.0, -1.1], ["등대 우표예요. 불빛 자리에 금가루가 조금 남아 있어요.", "파도 우표예요. 네 장을 이으면 파도가 하나로 이어져요.", "붕어빵 우표예요. 혀를 대면 팥 맛이 난대요. 신짜장은 권하지 않아요.", "아주 오래된 우표예요. 그림이 바래서 구름인지 양인지 몰라요.", "빈 우표예요. 보내는 사람이 직접 그려도 된대요."]],
	rug = ["깔개", "drawer", .95, [-.9, .2], ["우표 모양이에요. 여기에 서면 어디로든 부쳐질 것 같아요.", "등대 창문이 하나 비어 있어요. 누가 자꾸 거기만 밟았나 봐요."]],
	clocks = ["멈춘 시계", "drawer", .95, [-2.6, -3.6], ["네 시 십 분에 멈췄어요. 이름표에는 '낮잠'이라고 적혀 있어요.", "바늘이 거꾸로 달려 있어요. 어제로 가는 시계래요.", "이 시계만 가고 있어요. 그런데 숫자가 하나도 없어요.", "뒤판에 작은 글씨가 있어요. '맞추지 마시오.'", "추가 셋이에요. 하나는 솔방울이고요.", "열두 시 정각이에요. 하루에 두 번은 맞아요."]],
	globe = ["지구본", "drawer", .95, [-4.95, .75], ["빙글. 손가락이 멈춘 곳은 바다예요. 또 바다예요.", "섬이 하나 덧그려져 있어요. 초승달 모양이에요.", "아무 이름도 적혀 있지 않아요. 부르는 사람 마음이래요."]],
	horn = ["축음기", "drawer", .95, [4.75, -.35], ["판이 올려져 있는데 바늘이 없어요. 대신 귀를 대면 조금 들린대요.", "나팔 안에 단추가 하나 들어 있어요. 누가 소리 대신 넣었나 봐요.", "무잔 씨가 밤에만 튼대요. 무슨 노래인지는 안 가르쳐 줘요."]],
	wheel = ["배 키", "hammer", 1.1, [0., -4.6], ["왼쪽으로 돌렸더니 샹크스가 말해요. \"섬이 방금 조금 돌았다!\"", "손잡이 하나가 유난히 반들반들해요. 다들 여기를 잡나 봐요.", "끼익. 어디선가 갈매기가 대답했어요."]],
	pool = ["유리 바닥", "drawer", .95, [-.4, .55], ["잉어가 올려다봐요. 눈이 마주쳤어요.", "참돔이 천천히 한 바퀴 돌아요. 비늘이 분홍으로 반짝여요.", "피라미 셋이 줄을 맞춰 가요. 맨 뒤가 자꾸 딴 데를 봐요.", "고등어가 휙 지나갔어요. 물풀이 뒤늦게 흔들려요."]],
	rods = ["낚싯대", "drawer", .95, [-4.4, .75], ["손잡이에 이빨 자국이 있어요. 물고기 것인지 사람 것인지는 몰라요.", "제일 긴 낚싯대예요. 가게 밖에서 써야 해요.", "하나는 자리가 비어 있어요. '빌려 감. 이름 없음.'이라고 적혀 있어요."]],
	lemon = ["레몬나무", "peep", .6, [-3.5, .55], ["새콤한 냄새가 나요. 침이 고여요.", "잎을 비비면 냄새가 더 진해요. 나세라가 보고 있으니 한 장만요.", "꽃 하나가 아직 피어 있어요. 벌 대신 내가 다녀갔어요."]],
	bigchair = ["커다란 의자", "peep", .6, [-4.4, -3.2], ["누가 앉을지는 정하지 않았대요. 앉을 사람이 클 때까지 만든대요.", "다리 하나가 아직 짧아요. 발키리는 바닥이 틀렸대요.", "앉는 자리 밑에 이름을 적는 칸이 있어요. 비어 있어요."]],
	colors = ["색 견본", "drawer", .95, [3.55, -1.8], ["살구색, 볕색, 풀빛, 물빛. 다섯째 칸은 '아직 못 만든 색'이에요.", "나무에 한 번 바르면 소리도 조금 달라진대요.", "의자 색을 바꾸는 일은 곧 시작한대요."]],
	leaves = ["찻잎", "peep", .6, [-4.4, -1.4], ["장미 향이에요. 뚜껑을 닫아도 손에 남아요.", "국화예요. 햇볕 냄새가 나요.", "말린 귤껍질이에요. 겨울 저녁 냄새가 나요."]],
	model = ["섬 모형", "drawer", .95, [2.35, 1.], ["작은 깃발이 셋 꽂혀 있어요. 새 이웃을 기다리는 빈터래요.", "우리 집 지붕도 있어요. 손톱만 해요.", "등대에 불이 들어와요. 콩알만큼요.", "광장 한가운데에 점이 하나 있어요. 자세히 보니 가붕이에요."]],
	doll = ["인형 집", "drawer", .95, [0., -3.8], ["이층 침대에 이불이 개어져 있어요. 누가 매일 개나 봐요.", "부엌 식탁에 쌀알만 한 빵이 놓여 있어요.", "책장에 책이 열두 권이에요. 정말로 글씨가 적혀 있어요.", "봉미선이 말해요. \"거기 소파, 저 주세요. 크게요.\""]]}
const RUNG := {jjajang = .22, shanks = .24, lux = .2, beatrice = .24, muzan = .1, hyungman = .12, bongmison = .12, nasera = .3, thresh = .26, himmel = .2} # a board behind the counter, so that they can look over it
const LOAVES := ["단팥빵", "크루아상", "딸기 크림빵", "소금빵", "밤식빵"]
## The friends' homes stand behind the shops, each with its upstairs.
static var HOUSES := {}
static var order: Array = []
static func about(k: String) -> Dictionary:
	return ROOMS[k] if ROOMS.has(k) else HOUSES.get(k, {})
static func is_home(k: String) -> bool:
	return HOUSES.has(k)
static var CREAM := Color("#f6ecd9")
var main: Node3D
var id := "" # the room you stand in, or nothing
var room: Room
var garden: Garden
var made := {}
var mats := {} # room -> where you come in and go out
var doors: Array = [] # {id, p, out, a}
var veil := ColorRect.new()
var shut := 0. # how much of the picture the veil covers
var going := {} # {t, to, a, went}
var lines := {} # how many of a kind have been read
var in_folk := {} # villager -> room
var night := 0.
var still := 0.
var wink := 0. # the light says: all is well
var signs: Array = [] # or something else, between two people: when it goes dark and is light again, in seconds
func flash(l: Array) -> void:
	signs = l
	wink = l[-1] + .5
func _dark() -> bool:
	if wink <= 0.:
		return false
	if signs.is_empty():
		return fmod(wink, 1.) <= .45
	var t: float = signs[-1] + .5 - wink
	return range(0, signs.size(), 2).any(func(i): return t >= signs[i] and t < signs[i + 1])

static func order_() -> Array:
	if order.is_empty():
		order = ROOMS.keys().filter(func(k): return not k in LATER)
		for up in ["home", "up"]:
			for i in 9:
				order.append("%s%d" % [up, i])
		order += LATER
	return order
static func base(k: String) -> Vector2:
	return Vector2(FAR + order_().find(k) * GAP, 0.)
static func home_of(who: String) -> Array: # [x, z, which way, seat or nothing]
	for k in ROOMS:
		if ROOMS[k].folk.has(who) and not Nests.HOST.has(k): # where they work, not where they sleep
			var q: Array = ROOMS[k].folk[who].duplicate()
			q[0] += base(k).x
			q[1] += base(k).y
			return q
	return []

func setup(m: Node3D) -> void:
	main = m
	pav.setup(m)
	Room.over = main.sky.env.sky
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://baked/rooms.json"))
	for k in ROOMS:
		Place.add_room(base(k), info[k].floor, ROOMS[k].name)
		mats[k] = base(k) + Vector2(ROOMS[k].mat[0], ROOMS[k].mat[1])
		for b in main.isle.info.places:
			if b.id == ROOMS[k].door:
				var way := Vector2(sin(b.r), cos(b.r))
				var out := Vector2(b.door[0], b.door[1])
				for i in 12: # the first free ground before the door
					if Place.stand(out, .3):
						break
					out += way * .2
				doors.append({id = k, p = Vector2(b.door[0], b.door[1]), out = out, a = b.r})
	for i in main.FRIENDS.size():
		var name: String = main.NAMES[main.FRIENDS[i]] + "네 집"
		HOUSES["home%d" % i] = {door = "home%d" % i, name = name, mat = [0., 2.1], folk = {}, touch = []}
		HOUSES["up%d" % i] = {door = "", name = name + " 2층", mat = [Homes.HATCH.x, Homes.HATCH.y + .95], folk = {}, touch = []}
		for k in ["home%d" % i, "up%d" % i]:
			mats[k] = base(k) + Vector2(HOUSES[k].mat[0], HOUSES[k].mat[1])
		for b in main.isle.info.places:
			if b.id == "home%d" % i:
				var out := Vector2(b.door[0], b.door[1])
				for n in 12:
					if Place.stand(out, .3):
						break
					out += Vector2(sin(b.r), cos(b.r)) * .2
				doors.append({id = b.id, p = Vector2(b.door[0], b.door[1]), out = out, a = b.r})
	floors = info
	houses()
	veil.color = Color(CREAM, 0.)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.z_index = 20
	main.hud.root.add_child(veil)

var floors := {}
## A house that stands empty has no door to knock at: it comes when somebody has moved in (ledger.gd).
var shut_doors: Array = []
func houses() -> void:
	var open: Callable = func(d): return main.ledger == null and not Ledger.HOUSE.values().has(d.id) or main.ledger != null and main.ledger.room_open(d.id)
	var l := doors + shut_doors
	doors = l.filter(open)
	shut_doors = l.filter(func(d): return not open.call(d))
## The floor plan a home has now; after building, the room is made anew.
func lay_floor(k: String) -> void:
	Place.set_room(base(k), floors[main.homes.shell(k)].floor, HOUSES[k].name)
func rebuilt(who: String) -> void:
	var i: int = main.FRIENDS.find(who)
	for k in ["home%d" % i, "up%d" % i]:
		lay_floor(k)
		if id == k: # you stand in it: everything round you is new
			_move("")
			_move(k)
			if not Place.stand(main.P.p, .2):
				main.go(mats[k])
## Where somebody is on the map of the island: in a room, over its roof.
func on_map(p: Vector2) -> Vector3:
	if p.x > Place.ROOMS_AT:
		var k := inside_at(p)
		for d in doors:
			if d.id == k or d.id == "home" + k.trim_prefix("up") or d.id == ("light" if k == "lens" else Nests.INNER.get(k, [""])[0]):
				return Vector3(d.p.x, 8., d.p.y)
		return Vector3(0, 8., 0)
	return Vector3(p.x, Place.walk_y(p.x, p.y) + 3., p.y)
func inside() -> bool:
	return id != ""

# ---- the button
func door_near(p: Vector2, reach := 1.7) -> Dictionary:
	for d in doors:
		if p.distance_to(d.p) < reach:
			return d
	return {}
## Everything that can be done about the spot you stand on, the nearest thing first: people, then things, seats, the way out.
func offer() -> Array:
	var P = main.P
	if not going.is_empty():
		return []
	if is_home(id):
		return main.homes.offer()
	if main.hearth.offer():
		return main.hearth.offer()
	var best := []
	var least := 9.
	for q in ROOMS[id].touch:
		var d: float = P.p.distance_to(base(id) + Vector2(q[1], q[2])) / float(q[3])
		if d < 1. and d < least:
			least = d
			best = [q[0], main.story.stay.label() if q[0] == "model" and main.story.stay.may_flip() else q[4]]
	for k in Nests.INNER: # the small door at the back
		if Nests.INNER[k][0] == id and P.p.distance_to(Nests.before(k)) < .8 and P.p.distance_to(Nests.before(k)) / .8 < least:
			least = P.p.distance_to(Nests.before(k)) / .8
			best = ["knock", main.story.nests.label(k)]
	if best and best[0] == "seedbook":
		best[1] = "이달의 씨앗 보기"
	elif best and Play.CROPS.has(best[0].trim_prefix("seed_")):
		var c: String = best[0].trim_prefix("seed_")
		best[1] = "%s 씨앗 사기 · %d범" % [Goods.about(c).name, Play.CROPS[c].price]
	elif best and best[0] == "craft":
		best[1] = main.play._recipe(Play.CRAFT, "만들기")
	elif best and best[0] == "photos" and main.album.up():
		best[1] = main.album.label()
	elif best and best[0] == "donate":
		var l := fresh_ones()
		best[1] = "%s%s 기증하기" % [Goods.about(l[0]).name, " 말고도 %d가지" % (l.size() - 1) if l.size() > 1 else ""] if l else "기증한 것 세어 보기"
	var near_case := case_near(P.p)
	if near_case and (best.is_empty() or best[0] != "donate"):
		best = ["case", Goods.about(near_case).name + " 보기" if main.hall.has(near_case) else "빈 받침 보기"]
		least = .5
	var s := seat_near(P.p)
	if not s.is_empty() and s.d < least * 1.2:
		best = ["seat", "앉기"]
		least = s.d
	var n: Dictionary = main.neighbour()
	if not n.is_empty() and (best.is_empty() or n.p.distance_to(P.p) / 2.1 < least + .12):
		return ["talk", Talk.with(n.name) + " 말하기"]
	if best:
		return best
	if P.p.distance_to(mats[id]) < 1.05:
		return ["leave", "아래로 내려가기" if id == "lens" else Nests.BACK.get(Nests.INNER[id][0], "가게로") + " 나가기" if Nests.INNER.has(id) else "밖으로 나가기"]
	return []

func seat_near(p: Vector2, reach := 1.15) -> Dictionary:
	var o := {}
	if not inside() or room == null:
		return o
	for i in room.info.seats.size():
		var s: Array = room.info.seats[i]
		var at := base(id) + Vector2(s[0], s[1])
		if taken(at):
			continue
		var front := at + Vector2(sin(s[2]), cos(s[2])) * .3
		var d := p.distance_to(front)
		if d < reach:
			reach = d
			o = {i = i, p = at, a = s[2], h = s[3] + s[4] - Place.walk_y(at.x, at.y), y = s[4], d = d, how = s[5] if s.size() > 5 else "chair"}
	return o
func taken(at: Vector2) -> bool:
	return main.crowd.any(func(q): return q.p.distance_to(at) < .35)

## The museum: what is in the bag and not yet on a stand, and the stand beside you.
func fresh_ones() -> Array:
	var l := []
	for q in main.purse.mine().bag:
		if main.hall.wants(q.k) and not main.hall.has(q.k) and not q.k in l:
			l.append(q.k)
	return l
func case_near(p: Vector2) -> String:
	var o := ""
	var reach := .8
	if room:
		for k in room.cases:
			var at: Vector3 = room.cases[k][0]
			var d := (p - base(id)).distance_to(Vector2(at.x, at.z))
			if d < reach:
				reach = d
				o = k
	return o
## 가붕 lights the lamps at dusk and keeps the great one through the night; by day he walks the square.
func watchman(now := false) -> void:
	var G = main.G
	var to: String = {dusk = "light", night = "lens"}.get(main.sky.time, "")
	if G.post == to or main.talking and main.mate.get("who") == "gabung":
		return
	var at := Vector2(3.6, 4.6) if to == "" else base(to) + (Vector2(1.0, -1.1) if to == "light" else Vector2(1.45, .2))
	if now or main.P.p.distance_to(G.p) > 32. and main.P.p.distance_to(at) > 32.:
		G.post = to
		G.errand = {}
		G.home = -.25 if to == "light" else -.5
		G.p = at
		G.goal = null
		G.v = 0.
		G.act = "idle"
		G.wait = 3.
		G.a = G.home
		G.want = G.home
		G.fig.root.position = Vector3(at.x, Place.walk_y(at.x, at.y), at.y)
## Everybody where they belong at this hour (nests.gd). Never while you are looking.
func hours(now := false) -> void:
	watchman(now)
	var days: Days = main.story.days if main.story else null
	if now:
		coming = {}
		if days:
			days.clear()
	for q in main.crowd:
		var k = Nests.where(main, q.who)
		if k == null and Guests.is_guest(q.who): # those who only visit keep their hours as well
			var due: Array = Guests.due(q.who, main.sky.time)
			k = "" if due else Nests.BOAT
		if k == null or q.has("deck") or q.get("secret", false) or is_same(coming.get("q"), q) or main.yut.on and q.who == YutTable.HOST or main.talking and main.mate.get("who") == q.who or main.story and (main.story.nests.stays(q) or main.story.running() and main.story.who == q.who):
			continue
		if not now and days and days.spare.at_home(q.who, k): # the same, for whatever it may be (spare.gd)
			continue
		if not now and days and days.life.now.has(q.who) and k == Life.WANTS[q.who].room: # a few steps from the counter, for her own sake (life.gd)
			continue
		var to: Array = Nests.spot(main, q.who, k)
		if q.p.distance_to(to[0]) < (.2 if Glint.has(k) else 1.) and (q.act != "sit" or to[2] >= 0) or not now and days and days.going.has(q.who):
			if now and k != Nests.BOAT: # they stand there already: say so, or nobody would know what they are out for
				Days.mark(q, Days.node(q.who, k, main.sky.time))
			continue
		if not now and days and days.send(q, to, k): # on their own feet
			continue
		if not now and (main.P.p.distance_to(q.p) < 40. or main.P.p.distance_to(to[0]) < 40.):
			continue
		if k == Nests.BOAT:
			main.guests.put(q, Guests.AWAY, 0.)
		else:
			settle(q, to, k if ROOMS.has(k) else "")
			Days.mark(q, Days.node(q.who, k, main.sky.time))
func keeper_in(who: String) -> bool:
	return main.crowd.any(func(q): return q.who == who and inside_at(q.p) == id)
## Somebody takes their place: behind a counter, on a seat of their own, outside.
func settle(q: Dictionary, to: Array, k: String) -> void:
	q.p = to[0]
	q.home = to[1]
	q.fig.pose = "chair"
	q.fig.bed = 0.
	if q.act == "sit":
		q.act = "idle"
		q.fig.hold_cup(false)
	q.fig.root.rotation.y = q.home
	if to[2] >= 0:
		var s: Array = floors[k].seats[to[2]]
		q.act = "sit"
		q.fig.seat = s[3]
		q.fig.root.position = Vector3(q.p.x, s[4], q.p.y)
		Place.drop_solid(q.who)
		return
	q.fig.root.position = Vector3(q.p.x, Place.walk_y(q.p.x, q.p.y) + (RUNG.get(q.who, 0.) if k and not Nests.HOST.has(k) else 0.), q.p.y)
	Place.put_solid(q.who, [q.p.x, q.p.y, .3, 0., 0.])
## You were in the 놀이집 already when it grew dark: 예림이 comes in at the door and walks to her place.
var coming := {}
func _come(dt: float) -> void:
	if coming.is_empty():
		if id != "playhouse" or main.sky.time == "day" or main.yut.on or not going.is_empty():
			return
		for q in main.crowd:
			if q.who == YutTable.HOST and inside_at(q.p) != id:
				coming = {q = q, way = [Vector2(1.95, 2.75), Vector2(2.3, 1.3), YutTable.STAND]}
				Place.drop_solid(q.who)
				q.p = mats[id] + Vector2(.35, .1)
				main.toast("예림이가 등을 켜러 왔어요")
		return
	var q: Dictionary = coming.q
	if coming.way.size() == 1: # somebody stands there already: then beside them, nobody is asked to make room
		coming.way[0] = _spare()
	var to: Vector2 = base("playhouse") + coming.way[0]
	var d: Vector2 = to - q.p
	q.v = 1.35
	q.p += d.limit_length(q.v * dt)
	q.home = lerp_angle(q.home, atan2(d.x, d.y), 1. - exp(-dt * 8.)) if d.length() > .05 else q.home
	if d.length() < .06:
		coming.way.pop_front()
		if coming.way.is_empty():
			q.v = 0.
			q.home = ROOMS.playhouse.folk.jeong[2]
			Place.put_solid(q.who, [q.p.x, q.p.y, .3, 0., 0.])
			coming = {}
	q.fig.root.position = Vector3(q.p.x, Place.walk_y(q.p.x, q.p.y), q.p.y)
static func _taken(m: Node3D, at: Vector2) -> bool:
	return m.P.p.distance_to(at) < .75 or m.net.mates.values().any(func(f): return f.here and not f.off and f.p.distance_to(at) < .75)
func _spare() -> Vector2:
	var b := base("playhouse")
	for o: Vector2 in [Vector2.ZERO, Vector2(0, .8), Vector2(0, -.8), Vector2(-.8, .3), Vector2(0, 1.5), Vector2(-.8, 1.1)]:
		if not _taken(main, b + YutTable.STAND + o) and Place.stand(b + YutTable.STAND + o, .3):
			return YutTable.STAND + o
	return YutTable.STAND + Vector2(0, .8)
func open_now(k: String) -> bool:
	return k != "antique" or main.sky.time != "day"

func doing(k: String) -> bool:
	var P = main.P
	if k in Pavilions.TOUCH:
		return pav.doing(k)
	if k == "photos" and main.album.up():
		look(Vector2(5.4, .6))
		main.play._work("peep", func(): (func(): main.stop(); AlbumPage.open(main)).call_deferred(), .6) # one look up close is enough
		return true
	if TELL.has(k):
		var o: Array = TELL[k]
		look(Vector2(P.p.x - base(id).x if k in ["drawer", "stamps"] else o[3][0], o[3][1]))
		main.presents.did({p_cups = "cups"}.get(k, k))
		main.play._work(o[1], func():
			if k in ["j_pot", "stove"]:
				main.stamps.did("S27")
			if k == "model" and main.story.stay.may_flip():
				main.story.stay.flip()
			else:
				say(o[0], next(k, main.story.stay.tells(o[4]) if k == "model" else main.news.tells(k, main.story.nests.tells(k, o[4])))), o[2])
		return true
	if k.begins_with("seed_"):
		var c := k.trim_prefix("seed_")
		if main.purse.mine().beom < Play.cost(c):
			main.toast("범이 모자라요")
		elif not main.purse.fits(k):
			main.toast("가방이 꽉 찼어요")
		else:
			look(Vector2(P.p.x - base(id).x, -2.95))
			main.play._work("drawer", func(): # looked at once more: a page from the island may have come in between
				main.play.buy(c), .95)
		return true
	if k != "bread": # that one is done when it is in your hand
		main.presents.did(k)
	match k:
		"seedbook":
			look(Vector2(3.95, 1.5))
			main.open_book("seeds")
		"enter":
			var d := door_near(P.p, 2.2)
			if not d.is_empty():
				through(d.id, true)
		"leave":
			if id.begins_with("up") or id == "lens":
				climb(false)
			else:
				through(id, false)
		"climb":
			climb(true)
		"knock":
			for k_ in Nests.INNER:
				if Nests.INNER[k_][0] == id:
					main.story.nests.knock(k_)
					return true
		"signal": # it means: all is well
			look(Vector2(1.75, -1.7))
			main.play._work("drawer", func():
				wink = 2.98 # three times, neither more nor less
				say("깜빡, 깜빡, 깜빡", next(k, ["괜찮다는 신호예요. 어디선가 럭스가 손을 흔들 거예요.", "광장에서 누가 올려다봤을지도 몰라요.", "바다가 세 번 밝아졌다가 다시 어두워졌어요."])), .95)
		"seat":
			var s := seat_near(P.p, 1.3)
			if not s.is_empty():
				main.stop()
				P.goal = null
				P.act = "sit"
				P.fig.pose = {chair = "chair", floor = "cross", lie = "lie"}[s.how]
				P.fig.seat = s.h
				P.fig.bed = 0. if s.how == "chair" else s.h
				P.want = s.a
				main.glide(s.p)
		"sell", "clothes", "wardrobe":
			if k == "clothes" and main.trade.state("makima"):
				main.toast(main.trade.note("clothes"))
				return true
			for q in main.crowd: # through whoever keeps the shop
				if q.who == {sell = "thresh", clothes = "makima"}.get(k, "") and inside_at(q.p) == id: # at night you serve yourself
					main.talk_to(q)
					main.show_lines([{sell = "어디 볼까요. 저울은 거짓말을 못 해요, 후후.", clothes = "입어 봐요. 거울 앞까지는 세 걸음이에요."}[k]], main.open_book.bind(k))
					return true
			main.open_book(k)
		"brolly", "today" when main.trade.state("thresh"):
			main.toast(main.trade.note("lamps"))
		"brolly":
			look(Vector2(-4.75, 2.75))
			main.play._work("drawer", func(): pass, .7)
			main.play.job.after = func(): main.open_book("brolly")
		"today":
			look(Vector2(1.8, .7))
			main.open_book("furniture")
		"box":
			look(Vector2(-1.9, -3.))
			main.play._work("drawer", func(): if main.bond.post().box.is_empty(): say("내 편지 칸", "아직 비어 있어요. 섬 사람과 인사를 나누면 다음 날 편지가 와요."), .95)
			main.play.job.after = func(): if main.bond.post().box: main.open_book("mail")
		"cards":
			main.cards.sit()
		"soup":
			look(Vector2(-2.3, -2.1))
			main.play._work("stir", Callable())
			main.play.job.after = func():
				main.stamps.did("S27")
				P.act = "eat"
				P.fig.serve("broth")
				P.want = main.c.yaw + .5
				P.lock = 4.
				P.fig.smile = 3.
				main.toast("뜨끈한 감자 국물이에요. 샹크스가 \"고래도 반한 맛\"이래요")
		"yut":
			main.yut.sit()
		"bell":
			look(Vector2(-2.72, -3.2))
			main.play._work("drawer", func():
				ring_bell()
				main.net.call_()
				say("댕, 댕", next(k, ["지붕 위 종이 울렸어요. 광장까지 들릴 거예요.", "줄이 손안에서 살짝 끌려 올라갔어요.", "멀리서 가붕이 '이상 무!' 하고 대답한 것 같아요."])), .95)
		"days":
			look(Vector2(-4.85, -2.95))
			main.play._work("drawer", func(): pass, .95)
			main.play.job.after = func(): main.open_book("hall")
		"mugs":
			look(Vector2(4.85, -3.1))
			main.play._work("drawer", func():
				P.fig.hold_cup(true)
				main.tea = 4
				main.toast("보리차예요. 아홉 잔이 저마다 색이 달라요"), .9)
		"hearth":
			look(Vector2(0., .05))
			main.play._work("warm", func():
				P.fig.smile = 3.
				main.stamps.did("S07"), 1.6)
		"stage":
			main.glide(base(id) + (Vector2(.35, -3.55) if id == "hall" else Vector2(2.3, -1.75)))
			main.play.pick_n = 0
			main.play.doing("take_tune")
		"record":
			look(Vector2(0., -4.3))
			main.play._work("peep", func(): pass, .6) # the board tells it water by water: your own page of it
			main.play.job.after = func(): main.open_book("fish")
		"pour":
			look(Vector2(0., -.75))
			main.play._work("drawer", func():
				P.fig.hold_cup(true)
				main.tea = 4
				main.presents.did("cups")
				main.toast("박하차예요. 방석에 앉아서 마셔도 돼요" if keeper_in("charong") else "차롱이 데워 두고 간 박하차예요. 저녁엔 마음껏 따라 마셔도 된대요"), .9)
		"craft":
			main.play.craft_at(base(id) + Vector2(-2.7, -1.35), PI)
		"donate":
			var l := fresh_ones()
			look(Vector2(0., -2.2))
			if l.is_empty() or main.hall.shut():
				main.play._work("peep", func():
					var why: String = main.hall.shut()
					say("모시 박물관", why if why and (l or not main.hall.known()) else "%d가지 가운데 %d가지가 모였어요." % [main.hall.kinds().size(), main.hall.kinds().filter(main.hall.has).size()]), .6)
				return true
			main.play._work("drawer", func(): main.hall.give(l), .95)
		"pail":
			look(Vector2(1.72, 2.42))
			main.open_book("pond")
		"case":
			var f := case_near(P.p)
			if f:
				look(Vector2(room.cases[f][0].x, room.cases[f][0].z))
				var who: Array = main.hall.who(f)
				if who and main.hall.kinds().all(main.hall.has): # nothing is left to bring
					main.stamps.did("S20")
				say(Goods.about(f).name if who else "빈 받침", "%s %s, %s." % [Goods.about(f).say, "처음 가져온 이웃" if who.size() == 1 else "처음 무렵에 함께 맡긴 이웃", Hall.names(who, main.NAMES)] if who else "전시 기록을 확인하고 있어요." if not main.hall.known() else "무엇이 올까요? 새로운 것을 찾으면 베아트리스에게 맡겨 보세요.")
		"warm":
			look(Vector2(-3.7, -1.9))
			main.play._work("warm", func():
				P.fig.smile = 3.
				main.stamps.did("S07"), 1.6)
		"bread":
			look(Vector2(P.p.x - base(id).x, -1.2))
			main.play._work("door", Callable())
			main.play.job.after = func():
				P.act = "eat"
				P.fig.serve("loaf")
				main.presents.did("bread")
				P.want = main.c.yaw + .5
				P.lock = 4.
				main.toast("%s, 아직 따뜻해요" % next("bread", LOAVES))
		_: return false
	return true
func look(at: Vector2) -> void:
	main.P.goal = null
	main.face(main.P, base(id) + at)
func say(what: String, t: String) -> void:
	main.hud.note(what, t)
func next(k: String, l: Array) -> String:
	if not lines.has(k):
		lines[k] = absi(hash("%s %s %d" % [k, main.me.who, Purse.day()])) % l.size()
	else:
		lines[k] += 1
	return l[lines[k] % l.size()]

## The bell on the roof of the hall, and the lantern of what is played tonight. Both hang outside.
var bell: Node3D
var bell_t := 9.
var tonight: Node3D
func ring_bell() -> void:
	bell_t = 0.
func _outside(dt: float) -> void:
	var marks: Dictionary = main.isle.info.marks
	if tonight == null and marks.get("lanterns"):
		var at: Array = marks.lanterns[4]
		tonight = Node3D.new()
		tonight.position = Vector3(at[0], at[1], at[2])
		main.isle.root.add_child(tonight)
		var l := OmniLight3D.new()
		l.light_color = Color("#ffc878")
		l.omni_range = 5.5
		l.light_energy = 2.4
		tonight.add_child(l)
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = .37
		s.height = .74
		m.mesh = s
		var q := ShaderMaterial.new()
		q.shader = Shader.new()
		q.shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled; void fragment() { float f = pow(clamp(dot(NORMAL, VIEW), 0., 1.), 1.6); ALBEDO = vec3(1., .72, .34) * f * .55; }"
		m.material_override = q
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tonight.add_child(m)
		bell = main.isle.root.find_child("hall", true, false)
		bell = bell.get_children().filter(func(n): return n.get_meta("k", "") == "bell")[0] if bell else null
	if tonight:
		tonight.visible = main.sky.time != "day"
	if bell and bell_t < 7.:
		bell_t += dt
		var up: Vector3 = Vector3(marks.bell[0], marks.bell[1], marks.bell[2]) - bell.get_parent().position
		var b := Basis(Vector3.RIGHT, .55 * exp(-bell_t * .6) * sin(bell_t * 5.2))
		bell.transform = Transform3D(b, up - b * up) if bell_t < 7. else Transform3D.IDENTITY

# ---- the door
## A hand to the door, the picture fills with cream, and you are on the other side.
func through(k: String, inward: bool) -> void:
	if not going.is_empty():
		return
	if main.haul.busy():
		main.toast("두 손이 차 있어요")
		return
	if inward and not open_now(k):
		main.toast(Year.opens(main))
		return
	if inward and Nests.HOST.has(k) and main.story.nests.open_ != k:
		main.story.nests.knock(k)
		return
	main.story.nests.open_ = ""
	var P = main.P
	main.play.empty()
	main.stop()
	P.goal = null
	if Nests.INNER.has(k):
		if inward:
			ResourceLoader.load_threaded_request("res://baked/room-%s.scn" % k)
		going = {t = 0., to = mats[k] if inward else Nests.before(k), a = PI if inward else Nests.INNER[k][3], went = false}
		main.hud.note("", "")
		return
	var d: Dictionary = (doors + shut_doors).filter(func(q): return q.id == k)[0]
	if inward:
		if is_home(k):
			lay_floor(k)
		main.face(P, d.p - Vector2(sin(d.a), cos(d.a)) * 1.6)
		P.fig.clip = "door"
		ResourceLoader.load_threaded_request("res://baked/room-%s.scn" % (main.homes.shell(k) if is_home(k) else k))
	else:
		P.want = 0.
	going = {t = 0., to = mats[k] if inward else d.out, a = PI if inward else d.a, went = false}
	main.hud.note("", "")

## Between the floors of a home.
func climb(up: bool) -> void:
	if not going.is_empty() or main.haul.busy():
		return
	if id in ["light", "lens"]:
		main.stop()
		main.P.goal = null
		going = {t = 0., to = mats.lens if up else base("light") + Vector2(1.1, -.75), a = 2.6 if up else 0., went = false}
		return
	var i: int = Homes.owner_of(id)
	var to := ("up%d" if up else "home%d") % i
	main.stop()
	main.P.goal = null
	lay_floor(to)
	var at: Vector2 = mats[to] if up else base(to) + main.homes.stair_at(int(main.homes.of(main.homes.who_of(to)).size)) + Vector2(0, 1.4)
	going = {t = 0., to = at, a = 0., went = false}

const DARK := .42 # when the veil is shut
func step(dt: float) -> void:
	if not going.is_empty():
		going.t += dt
		shut = clampf(going.t / DARK, 0., 1.) if not going.went else clampf(1. - (going.t - DARK - .12) / .4, 0., 1.)
		if not going.went and going.t >= DARK:
			going.went = true
			var P = main.P
			P.fig.clip = ""
			P.act = "idle"
			P.slip = Vector2.ZERO
			hours(true)
			main.go(going.to)
			P.a = going.a
			P.want = going.a
			main.c.yaw = 0. if inside_at(going.to) else going.a * .5
		elif going.went and shut <= 0.:
			going = {}
	else:
		shut = main.story.nests.blink if main.story else 0.
	veil.color.a = smoothstep(0., 1., shut)
	hours()
	_outside(dt)
	pav.step()
	_come(dt)
	var now := inside_at(main.P.p)
	if now != id:
		_move(now)
	wink = maxf(0., wink - dt)
	if wink <= 0.:
		signs = []
	main.sky.flick = .04 if _dark() else 1. # seen from everywhere
	if inside():
		_light(dt)
		room.watch(main.cam)
		room.stir(dt)
		room.near(main.P.p - base(id), main.book.visible and main.book.mirror(), dt)
static func inside_at(p: Vector2) -> String:
	if p.x < FAR - GAP * .5:
		return ""
	var i := maxi(0, roundi((p.x - FAR) / GAP))
	return order_()[i] if i < order_().size() else "" # a room only a newer game has

var beam_off := Vector3.ZERO
var tower: Node3D
func _move(to: String) -> void:
	if tower == null:
		tower = main.isle.root.find_child("lighthouse", true, false)
	if room:
		room.sleep(true)
	if is_home(id): # a home is put away when you leave; the shops, a megabyte or two each, stay as they are
		main.homes.leave()
		made[id].queue_free()
		made.erase(id)
	id = to
	room = null
	var out := id == ""
	var high := id == "lens" # the glass room: the island itself is moved to lie beneath it
	main.isle.root.position = Vector3(base(id).x, 0., base(id).y) - LENS - Vector3(0, tower.position.y, 0) if high else Vector3.ZERO
	main.sky.beam.position += main.isle.root.position - beam_off
	beam_off = main.isle.root.position
	tower.visible = not high
	main.isle.root.visible = out or high
	main.sky.visible = out or high
	if out:
		if garden:
			garden.visible = false
		main.cam.environment = null
		main.cam.attributes = main.sky.cam_attr
		return
	if not made.has(id):
		if is_home(id):
			lay_floor(id)
		made[id] = Room.new(main.homes.shell(id) if is_home(id) else id, main.isle)
		made[id].position = Vector3(base(id).x, 0., base(id).y)
		add_child(made[id])
		if not id.begins_with("up"):
			var rug := Goods.make("doormat")
			rug.position = Vector3(about(id).mat[0], .014, about(id).mat[1])
			made[id].add_child(rug)
		if id == "seed": # this month's seeds lie open on a low stand by the window
			var desk := Goods.make("seedbook")
			desk.position = Vector3(3.95, 0., 1.5)
			desk.rotation.y = -PI / 2.
			made[id].add_child(desk)
			Place.put_solid(desk, [base(id).x + 3.95, base(id).y + 1.5, .36, .21, -PI / 2.])
		if main.story:
			main.story.days.life.furnish(id, made[id])
		if is_home(id):
			main.homes.enter(id, made[id])
			main.homes.greet(id)
	room = made[id]
	if garden == null:
		garden = Garden.new(main.isle)
		add_child(garden)
	garden.visible = not high
	garden.position = Vector3(base(id).x, -2.6 if id.begins_with("up") else 0., base(id).y) # upstairs you look down on it
	room.sleep(false)
	room.fine(main.sky.quality)
	room.sun.visible = not high
	main.cam.environment = null if high else room.env
	main.cam.attributes = main.sky.cam_attr if high else null
	room.fill(main.hall.all())
	night = main.sky.glow

## The hour comes in where the roof is cut away; rain and snow stay outside.
func _light(dt: float) -> void:
	night = lerpf(night, main.sky.glow, 1. - exp(-dt * 2.))
	room.hour(night, main.sky.rain)
	still = move_toward(still, 1. if main.homes.sleeper else 0., dt * 1.5) # whoever sleeps here has put the light out
	for l in room.lamps:
		l[0].light_energy *= 1. - .88 * still
	if id in ["light", "lens"] and wink > 0.:
		for l in room.lamps:
			l[0].light_energy *= .25 + 2. * float(not _dark())
	if id == "lens":
		return # out there it rains and snows as it does
	garden.hour(night, main.sky.rain)
	if Room.pane: # the window shows the weather there is
		Room.pane.set_shader_parameter("wet", main.sky.rain)
		Room.pane.set_shader_parameter("white", main.sky.snowing)
	for k in {g_snow = 0., g_wet = 0., g_rain = 0.}:
		RenderingServer.global_shader_parameter_set(k, 0.)
	RenderingServer.global_shader_parameter_set("g_glow", maxf(.25, night) * (1. - still))
	RenderingServer.global_shader_parameter_set("g_lit", lerpf(1., .5, night))

## Over your shoulder at whoever you talk to: their face, not their back.
func yaw_talk(by: Vector2) -> float:
	var a := atan2(main.P.p.x - by.x, main.P.p.y - by.y)
	var best := 0.
	var least := 9.
	for o in [.6, -.6]:
		var y := yaw_in(a + o)
		var d := absf(angle_difference(a + o, y)) + absf(y) * .1
		if d < least:
			least = d
			best = y
	return best
## How far round you may look before a wall stands between: as near to what is asked as the shape of the room allows.
func yaw_in(yaw: float) -> float:
	var want := clampf(wrapf(yaw, -PI, PI), -.62, .62)
	for i in 25:
		var y := want - signf(want if want else 1.) * i * .05
		if absf(y) <= .63 and sees(y):
			return y
	return 0.
## Whether the way from you to the eye is free. Further than seven steps off it passes over the walls.
func sees(y: float) -> bool:
	var p: Vector2 = main.P.p - base(id)
	var way := Vector2(sin(y), cos(y))
	var side := Vector2(way.y, -way.x)
	var l: Array = room.info.out
	for o in [0., -.45, .45]:
		var from: Vector2 = p + side * o
		if o and Geometry2D.is_point_in_polygon(from, outline()) == false:
			continue
		for i in l.size() - 1:
			if Geometry2D.segment_intersects_segment(from, from + way * 7., Vector2(l[i][0], l[i][1]), Vector2(l[i + 1][0], l[i + 1][1])) != null:
				return false
	return true
func outline() -> PackedVector2Array:
	if not room.has_meta("out"):
		room.set_meta("out", PackedVector2Array(room.info.out.map(func(q): return Vector2(q[0], q[1]))))
	return room.get_meta("out")
