// Small parts of a resident's day. A task can only take place during a real
// stop at one of its venues. No duplicate clocks or position changes here.
import type { NpcId } from './lounge-npc-data.ts';

export type NpcRoutine = {
  minute: number;
  places: readonly string[];
  task: string;
  line: string;
  gesture: 'look' | 'stretch' | 'nod' | 'wave' | 'talk';
};

const at = (hour: number, minute: number, places: string[], task: string, line: string, gesture: NpcRoutine['gesture']): NpcRoutine =>
  ({ minute: hour * 60 + minute, places, task, line, gesture });

export const ROUTINES: Record<NpcId, readonly NpcRoutine[]> = {
  lumi: [
    at(11, 0, ['m.lumi-cafe'], '컵으로 박자 맞추기', '얼음이 녹으면 음이 바뀌어. 들어 봐!', 'nod'),
    at(15, 0, ['v.casino-yard', 'v.lumi-flower'], '새 후렴 연습', '한 소절만 더! 이번엔 안 틀려.', 'wave'),
  ],
  maehwa: [
    at(9, 0, ['m.maehwa'], '제철 찻감 고르기', '찻잎 향을 보랬지, 값을 보랬나.', 'look'),
    at(13, 0, ['t.maehwa'], '안주 한 접시 나누기', '자, 한 점 남았다. 눈치 보지 말고.', 'wave'),
  ],
  captain: [
    at(8, 0, ['tavern.captain'], '선원들 아침 수프 끓이기', '국자 하나로 배 한 척을 먹여 봤지.', 'talk'),
    at(21, 30, ['tavern.captain'], '손님들 항해담 받아 적기', '그래서 그 파도가 집채만 했다고?', 'look'),
  ],
  realtor: [
    at(11, 0, ['realty-in', 'realty-model'], '창가 볕 재기', '여기 식탁 놓으면 아침이 좋겠죠?', 'look'),
    at(22, 0, ['t.bar-5'], '냅킨에 우리 집 그리기', '미선 씨가 원하던 부엌은 이쪽에…', 'nod'),
  ],
  misun: [
    at(14, 0, ['m.misun', 'realty-in', 'realty-model'], '시세 적기', '아유, 저번 주에 사 둘걸 그랬어!', 'look'),
    at(22, 0, ['t.misun'], '형만 씨의 도면 고치기', '여보, 냉장고 문이 안 열리잖아요!', 'talk'),
  ],
  carpenter: [
    at(10, 30, ['furniture-in'], '자투리 나무로 손잡이 깎기', '요만해도 서랍 하나는 살린다 아이가.', 'nod'),
    at(18, 40, ['v.park', 'v.park-2', 'v.hall-late'], '낡은 벤치 치수 재기', '높이를 쬐매 낮추면 발이 닿겠네.', 'look'),
  ],
  rose: [
    at(10, 40, ['general.browse'], '흠집 난 보석 감정', '이건 금이 아니라 바닷물이 든 자국이야.', 'look'),
    at(17, 30, ['hb.rose-sunset', 'casino.rose'], '밀물 시간 표시하기', '바다에도 돈에도 들고 나는 때가 있지.', 'nod'),
  ],
  nyamo: [
    at(7, 30, ['bank.nyamo'], '도장과 통장 짝 맞추기', '도장을 찾았어요. 손에 쥐고 있었네요.', 'look'),
    at(16, 0, ['bank.nyamo'], '저금통 동전 세기', '백아흔여덟, 백아흔… 첫 장부터 다시요.', 'stretch'),
  ],
  gwen: [
    at(9, 30, ['salon.gwen'], '가위 날 맞추기', '사각, 사각. 오늘 소리가 참 예뻐요!', 'nod'),
    at(14, 30, ['salon.gwen'], '새 땋기 견본 만들기', '한 올만 빼 볼까요? 봐요, 꽃 같죠?', 'wave'),
  ],
  nasera: [
    at(7, 10, ['coop.owner'], '첫 수확물 무게 달기', '물기까지 값에 넣을 수는 없지요.', 'look'),
    at(18, 0, ['fa.lane'], '작물 키 재서 기록하기', '어제 남긴 눈금보다 한 뼘 컸군요.', 'nod'),
  ],
  frieren: [
    at(11, 0, ['bakery.owner'], '첫 빵 나눠 맛보기', '끝 조각은 내 거야. 제일 바삭하거든.', 'nod'),
    at(15, 0, ['v.plaza-bench', 'm.cafe-3'], '빵 타이머를 베고 낮잠', '…울리면 깨워 줘. 두 번 울리면.', 'stretch'),
  ],
  thresh: [
    at(10, 20, ['general.owner'], '주인 잃은 물건에 이름표 달기', '이 작은 열쇠는 무슨 문을 열까요?', 'look'),
    at(19, 0, ['v.harbor'], '등불에 쓸 바닷빛 모으기', '쉿. 빛도 놀라면 달아나거든요.', 'wave'),
  ],
  sinjjajang: [
    at(7, 30, ['m.post'], '주소 번진 편지 가려내기', '지붕이 빨간 집이라… 셋이나 됩니다!', 'look'),
    at(14, 50, ['v.board'], '모서리 들뜬 공고 다시 붙이기', '압정 하나만 더 있으면 됩니다!', 'wave'),
  ],
  volibas: [
    at(8, 30, ['m.police'], '분실물 짝 찾아 주기', '왼쪽 장갑 둘! 사건이 복잡해졌군.', 'look'),
    at(14, 20, ['v.pond'], '오리 가족 수 세기', '마지막 한 마리, 대열로 복귀하라!', 'wave'),
  ],
  janna: [
    at(8, 0, ['v.plaza'], '풍향 리본으로 바람 읽기', '지금 제 앞머리가 가리키는 쪽입니다!', 'wave'),
    at(16, 30, ['m.newspaper'], '내일 아침 신문 제목 뽑기', '한 글자만 줄이면 사진도 들어가요!', 'look'),
  ],
  gabung: [
    at(5, 30, ['hb.lighthouse-door'], '등대 렌즈에 낀 소금 닦기', '저 멀리 작은 배까지 보인다!', 'wave'),
    at(15, 50, ['hb.lighthouse-yard'], '예비 심지 꼬기', '오늘 밤을 맡길 녀석이다. 튼튼하지?', 'nod'),
  ],
  lux: [
    at(5, 30, ['hb.auction'], '경매 종소리 시험', '첫 종은 연습이에요! 아직 손 내리세요!', 'wave'),
    at(12, 0, ['hb.lighthouse-door'], '등대지기 도시락 배달', '앗, 국물은 한 방울도 안 샜어요!', 'nod'),
  ],
  himmel: [
    at(8, 10, ['bakery.helper'], '첫 손님 몫으로 빵 남기기', '가장 잘생긴 빵부터 골라 둘까?', 'nod'),
    at(15, 40, ['v.plaza'], '동상에 쓸 자세 연습', '이 각도라면 비둘기도 반하겠지.', 'stretch'),
  ],
  beatrice: [
    at(13, 0, ['m.cafe-6', 'bakery.seat-cafe-3'], '반납된 책에서 책갈피 찾기', '빵 부스러기를 꽂아 둔 건 누구인 거야!', 'look'),
    at(20, 0, ['hl.library-steps'], '밤 독자에게 책 읽어 주기', '이 장만 더 읽어 줄 거야. 딱 한 장.', 'talk'),
  ],
  bocchi: [
    at(10, 40, ['hb.shed', 'hl.park-corner'], '기타 줄 하나씩 맞추기', '이, 이건 연주가 아니라 조율이에요…!', 'nod'),
    at(13, 20, ['hb.bench-w', 'hb.shed'], '파도 소리 채보하기', '여, 여기서 한 박자 쉬면… 되겠다.', 'look'),
  ],
  tsunade: [
    at(10, 0, ['hl.garden-e'], '막 딴 약초 묶어 말리기', '향이 진하지? 한 줌이면 충분해.', 'nod'),
    at(15, 30, ['hl.garden-w', 'm.bench-w'], '이웃에게 건넬 씨앗 소분', '봉투째 심겠단 소리는 하지 마라!', 'wave'),
  ],
  makima: [
    at(11, 20, ['m.stall-sw', 'hb.quay-2'], '단골이 부탁한 상자 빼 두기', '누가 올지 알아요. 한 칸은 비워 두죠.', 'nod'),
    at(17, 30, ['t.bar-3'], '빈 의자에 외투 걸어 두기', '여긴 누군가 오기로 한 자리예요.', 'look'),
  ],
  yanineko: [
    at(11, 30, ['hl.library-steps'], '책을 펼쳐 얼굴 가리고 낮잠', '읽고 있어… 눈으로는 아니고.', 'stretch'),
    at(13, 30, ['m.cafe-4', 'hb.board'], '생선 냄새 나는 도시락 찾기', '한 입만… 어, 이거 내 도시락이네.', 'look'),
  ],
  muzan: [
    at(12, 0, ['broker.board', 'bakery.seat-cafe-3'], '차 마시며 시세 읽기', '차가 식기 전에 결론이 나겠군요.', 'look'),
    at(22, 40, ['t.muzan'], '장부에 실수 기록하기', '빈칸이 없는 장부가 정직한 법이지요.', 'nod'),
  ],
  nilah: [
    at(7, 40, ['rc.stream-w', 'rc.coop'], '송아지 부르는 휘파람 연습', '하하! 닭이 먼저 달려왔잖아!', 'wave'),
    at(18, 0, ['rc.coop'], '닭장에 늦게 온 막내 기다리기', '막내야! 또 남의 둥지에서 자니?', 'look'),
  ],
  haku: [
    at(7, 20, ['rc.orchard-row-b', 'rc.pavilion-2'], '떨어진 사과에 날짜 적기', '먼저 익은 순서대로 나눠 드려요.', 'nod'),
    at(17, 30, ['rc.stones'], '징검돌에 걸린 잎 띄워 보내기', '저 잎이 다리를 먼저 지날 것 같아요.', 'wave'),
  ],
  ornn: [
    at(11, 10, ['fh.smithy-yard', 'smithy.owner'], '작은 종 울림 시험', '한 번 치면 세 번 울려야 한다.', 'look'),
    at(15, 10, ['fh.mine-yard'], '쪼갠 돌의 속빛 살피기', '겉이 번쩍인다고 다 쓸 만한 건 아니다.', 'nod'),
  ],
  mercy: [
    at(12, 0, ['fh.bench-clinic'], '커피 식는 동안 어깨 풀기', '같이 해 볼까요? 천천히, 둘, 셋.', 'stretch'),
    at(15, 10, ['fh.board', 'clinic.owner'], '왕진 갈 집 순서 확인하기', '언덕길부터 가면 해 지기 전에 닿겠어요.', 'look'),
  ],
  shinichi: [
    at(11, 20, ['fh.tent'], '뒤집힌 카드 한 장 찾기', '딱 한 장만 모서리가 닳아 있네.', 'look'),
    at(13, 30, ['fh.bench-plaza', 'fh.tent'], '단서 수첩에 발자국 그리기', '두 사람이 같은 신발을 신었다면?', 'nod'),
  ],
};
