// 여섯섬 열대 바다 어종 (낚시 대확장 FX7 · D2, handover/design/design-fishing-expansion-2026-12.md §5).
// Twenty reef fish and two legends that bite only at 'tropic': the reef off
// 여섯섬, reached on the 여섯섬 항로 ferry (V7 research, lounge-fish-waters.ts)
// with a 4단계 낚싯대. The two rarest fish and the sunset legend want the 5단계
// rod (PackGate rod 5 / legend.rod 5), so tiers 4 and 5 both have a reason.
// Pure data: registered in lounge-fish-packs.ts, types only.
//
// Prices sit inside the existing range of each rarity (흔함 90–1,000, 가끔
// 700–1,400, 드묾 1,000–3,000, 전설 7,800–10,400), like design §8 asks.
import type { FishDef } from './lounge-items.ts';
import type { Season } from './lounge-calendar.ts';
import type { FishProfile } from './lounge-fish-data.ts';
import type { PackGate } from './lounge-fish-packs.ts';

const ALL: readonly Season[] = ['spring', 'summer', 'autumn', 'winter'];
const WARM: readonly Season[] = ['spring', 'summer', 'autumn'];
const T = ['tropic'] as const;

export const TROPIC_FISH: readonly FishDef[] = [
  // 흔함
  { id: 'damselfish', name: '자리돔', emoji: '', spots: T, seasons: ALL, time: 'day', sky: 'any', weight: 55, sell: 140, cm: [8, 15], windowMs: 1_100, note: '산호 사이를 떼 지어 다니는 작은 돔. 여섯섬 사람들은 물회로 먹어요.' },
  { id: 'neondamsel', name: '파랑돔', emoji: '', spots: T, seasons: ALL, time: 'day', sky: 'dry', weight: 45, sell: 160, cm: [6, 10], windowMs: 1_050, note: '햇빛을 받으면 네온처럼 파랗게 빛나요. 꼬리만 노래요.' },
  { id: 'butterflyfish', name: '나비고기', emoji: '', spots: T, seasons: ALL, time: 'day', sky: 'any', weight: 42, sell: 210, cm: [10, 20], windowMs: 1_000, note: '노란 몸에 눈을 가리는 검은 띠. 산호 위를 나비처럼 팔랑여요.' },
  { id: 'stripedcatfish', name: '쏠종개', emoji: '', spots: T, seasons: ALL, time: 'night', sky: 'any', weight: 38, sell: 250, cm: [12, 30], windowMs: 950, note: '하얀 줄무늬 메기 무리가 공처럼 뭉쳐 다녀요. 지느러미 가시를 조심해요.' },
  { id: 'bluestripe', name: '청줄돔', emoji: '', spots: T, seasons: ALL, time: 'any', sky: 'any', weight: 34, sell: 310, cm: [15, 25], windowMs: 950, note: '노란 얼굴에 파란 줄이 물결처럼 그려진 예쁜 돔.' },
  { id: 'goatfish', name: '노랑촉수', emoji: '', spots: T, seasons: WARM, time: 'day', sky: 'any', weight: 30, sell: 340, cm: [15, 30], windowMs: 950, note: '턱 밑 수염 두 가닥으로 모래를 더듬으며 먹이를 찾아요.' },
  { id: 'rabbitfish', name: '독가시치', emoji: '', spots: T, seasons: ALL, time: 'day', sky: 'any', weight: 28, sell: 370, cm: [15, 35], windowMs: 900, note: '토끼처럼 오물오물 해초를 뜯어요. 등 가시는 맵싸해요.' },
  { id: 'needlefish', name: '동갈치', emoji: '', spots: T, seasons: ['summer', 'autumn'], time: 'any', sky: 'dry', weight: 24, sell: 400, cm: [40, 90], windowMs: 850, note: '바늘처럼 가는 주둥이로 물 위를 스치듯 뛰어올라요.' },
  { id: 'trevally', name: '갈전갱이', emoji: '', spots: T, seasons: ALL, time: 'any', sky: 'any', weight: 21, sell: 520, cm: [30, 70], windowMs: 800, note: '무리 지어 산호초 가장자리를 사냥하는 힘센 전갱이.' },
  // 가끔
  { id: 'squirrelfish', name: '얼게돔', emoji: '', spots: T, seasons: ALL, time: 'night', sky: 'any', weight: 18, sell: 720, cm: [15, 30], windowMs: 850, note: '붉은 몸에 커다란 눈. 밤이 되면 동굴에서 나와요.' },
  { id: 'batfish', name: '제비활치', emoji: '', spots: T, seasons: WARM, time: 'any', sky: 'any', weight: 16, sell: 740, cm: [20, 45], windowMs: 800, note: '키가 몸길이보다 큰 은빛 원반. 긴 지느러미를 제비 날개처럼 펄럭여요.' },
  { id: 'greatbarracuda', name: '바라쿠다', emoji: '', spots: T, seasons: ALL, time: 'any', sky: 'any', weight: 15, sell: 920, cm: [60, 150], windowMs: 700, note: '은빛 어뢰 같은 몸에 날카로운 이빨. 미끼를 번개처럼 낚아채요.' },
  { id: 'parrotfish', name: '파랑비늘돔', emoji: '', spots: T, seasons: ALL, time: 'day', sky: 'any', weight: 14, sell: 840, cm: [30, 60], windowMs: 800, note: '앵무새 부리 같은 이로 산호를 갉아 하얀 모래를 만들어요.' },
  { id: 'picassotrigger', name: '피카소쥐치복', emoji: '', spots: T, seasons: ['summer', 'autumn', 'winter'], time: 'day', sky: 'dry', weight: 12, sell: 800, cm: [15, 30], windowMs: 750, note: '누가 붓으로 그린 듯한 줄무늬. 화나면 등가시를 세워요.' },
  // 드묾
  { id: 'clownfish', name: '흰동가리', emoji: '', spots: T, seasons: ALL, time: 'day', sky: 'any', weight: 4, sell: 1_300, cm: [6, 11], windowMs: 650, note: '말미잘 집을 지키는 주황색 꼬마. 하얀 띠가 세 줄이에요.' },
  { id: 'moorishidol', name: '깃대돔', emoji: '', spots: T, seasons: WARM, time: 'day', sky: 'dry', weight: 3, sell: 1_450, cm: [12, 22], windowMs: 600, note: '깃발처럼 긴 등지느러미를 휘날리며 헤엄쳐요.' },
  { id: 'peacockmantis', name: '공작갯가재', emoji: '', spots: T, seasons: ALL, time: 'night', sky: 'any', weight: 3, sell: 1_550, cm: [10, 18], windowMs: 600, note: '무지갯빛 몸에 권투 선수 같은 주먹. 조개껍데기도 깨뜨려요.' },
  { id: 'wahoo', name: '꼬치삼치', emoji: '', spots: T, seasons: ['summer', 'autumn'], time: 'day', sky: 'any', weight: 3, sell: 1_700, cm: [80, 170], windowMs: 600, note: '푸른 호랑이 줄무늬의 길쭉한 삼치. 바다에서 가장 빠른 물고기 중 하나예요.' },
  { id: 'giantgrouper', name: '대왕바리', emoji: '', spots: T, seasons: ALL, time: 'any', sky: 'rain', weight: 2, sell: 2_100, cm: [80, 180], windowMs: 550, note: '산호 동굴에 사는 거대한 바리. 입을 벌리면 물이 쑥 빨려 들어가요.' },
  { id: 'humphead', name: '나폴레옹피시', emoji: '', spots: T, seasons: ALL, time: 'day', sky: 'any', weight: 2, sell: 2_300, cm: [70, 160], windowMs: 550, note: '이마에 모자처럼 혹이 솟은 초록 놀래기. 산호초의 어르신이에요.' },
  // 전설
  { id: 'sunsetmarlin', name: '노을 청새치', emoji: '', spots: T, seasons: [], time: 'any', sky: 'dry', weight: 1, sell: 10_300, cm: [200, 330], windowMs: 400, note: '해 질 녘 여섯섬 바다가 붉게 물들면, 노을빛 창을 든 청새치가 수면을 가른대요.' },
  { id: 'coralqueen', name: '산호 여왕', emoji: '', spots: T, seasons: [], time: 'day', sky: 'rain', weight: 1, sell: 9_800, cm: [60, 110], windowMs: 450, note: '비 내리는 아침, 산호초 한가운데서 왕관 같은 지느러미를 펼친 커다란 엔젤피시.' },
];

export const TROPIC_PROFILE: Readonly<Record<string, FishProfile>> = {
  damselfish: { behaviour: 'calm', difficulty: 26 },
  neondamsel: { behaviour: 'dart', difficulty: 30 },
  butterflyfish: { behaviour: 'float', difficulty: 32 },
  stripedcatfish: { behaviour: 'sink', difficulty: 36 },
  bluestripe: { behaviour: 'mixed', difficulty: 40 },
  goatfish: { behaviour: 'sink', difficulty: 40 },
  rabbitfish: { behaviour: 'calm', difficulty: 44 },
  needlefish: { behaviour: 'dart', difficulty: 50 },
  trevally: { behaviour: 'dart', difficulty: 54 },
  squirrelfish: { behaviour: 'mixed', difficulty: 52 },
  batfish: { behaviour: 'float', difficulty: 56 },
  greatbarracuda: { behaviour: 'dart', difficulty: 68 },
  parrotfish: { behaviour: 'mixed', difficulty: 60 },
  picassotrigger: { behaviour: 'dart', difficulty: 62 },
  clownfish: { behaviour: 'dart', difficulty: 64 },
  moorishidol: { behaviour: 'float', difficulty: 70 },
  peacockmantis: { behaviour: 'mixed', difficulty: 74 },
  wahoo: { behaviour: 'dart', difficulty: 78 },
  giantgrouper: { behaviour: 'sink', difficulty: 82 },
  humphead: { behaviour: 'sink', difficulty: 84 },
  // Legends: summer sunset hours on a dry day (5단계 rod); the 산호 여왕 on a rainy autumn morning.
  sunsetmarlin: { behaviour: 'dart', difficulty: 95, hours: [17, 20], season: 'summer', legend: { level: 9, rod: 5 } },
  coralqueen: { behaviour: 'float', difficulty: 92, hours: [6, 11], season: 'autumn', legend: { level: 8, rod: 4 } },
};

/** The two rarest reef fish want the 5단계 rod (the spot itself needs 4단계). */
export const TROPIC_GATE: Readonly<Record<string, PackGate>> = {
  giantgrouper: { rod: 5 },
  humphead: { rod: 5 },
};

/** Body builds for catch-card grams (long fish are light, round ones heavy). */
export const TROPIC_BUILD: Readonly<Record<string, number>> = {
  needlefish: 0.25,
  greatbarracuda: 0.45,
  sunsetmarlin: 0.35,
  wahoo: 0.4,
  batfish: 1.2,
  stripedcatfish: 0.6,
  peacockmantis: 0.6,
  giantgrouper: 1.3,
  humphead: 1.2,
  butterflyfish: 1.1,
  moorishidol: 1.1,
  coralqueen: 1.15,
};
