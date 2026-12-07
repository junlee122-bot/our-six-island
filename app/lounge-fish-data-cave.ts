// 광산 지하호수 (낚시 대확장 FX7 · D4, handover/design/design-fishing-expansion-2026-12.md §5).
// Two floors of the deep mine (광산 승강기 V3: floors 11–20) hold a still,
// dark lake in the room's south-east corner. Eight cave species and one legend
// bite only at 'cave' (the lake I stand by, on the floor the server knows I
// am on). The deeper lake keeps the two deepest fish to itself (CAVE_DEEP_ONLY).
// Pure data and geometry: fish registered in lounge-fish-packs.ts, types only.
//
// Prices sit inside the existing range of each rarity (흔함 90–1,000, 가끔
// 700–1,400, 드묾 1,000–3,000, 전설 7,800–10,400), like design §8 asks.
import type { FishDef } from './lounge-items.ts';
import type { Season } from './lounge-calendar.ts';
import type { FishProfile } from './lounge-fish-data.ts';

const ALL: readonly Season[] = ['spring', 'summer', 'autumn', 'winter'];
const C = ['cave'] as const;

/** Underground there is no sun or rain: every cave fish bites any hour, any sky. */
export const CAVE_FISH: readonly FishDef[] = [
  // 흔함
  { id: 'cavefish', name: '동굴 장님고기', emoji: '', spots: C, seasons: ALL, time: 'any', sky: 'any', weight: 45, sell: 320, cm: [6, 14], windowMs: 1_050, note: '눈이 없는 대신 온몸으로 물결을 느껴요. 분홍빛 몸이 반투명해요.' },
  { id: 'glowshrimp', name: '발광 새우', emoji: '', spots: C, seasons: ALL, time: 'any', sky: 'any', weight: 40, sell: 280, cm: [3, 7], windowMs: 1_050, note: '건드리면 푸른 빛을 톡 하고 내뿜어요. 지하호수의 등불이에요.' },
  { id: 'cavecrab', name: '동굴 게', emoji: '', spots: C, seasons: ALL, time: 'any', sky: 'any', weight: 26, sell: 460, cm: [5, 12], windowMs: 950, note: '하얗게 바랜 등딱지에 긴 다리. 바위틈에서 더듬더듬 나와요.' },
  { id: 'cavesculpin', name: '동굴 둑중개', emoji: '', spots: C, seasons: ALL, time: 'any', sky: 'any', weight: 22, sell: 540, cm: [8, 18], windowMs: 900, note: '바닥 돌과 똑같은 색으로 숨어 있다가 덥석 물어요.' },
  // 가끔
  { id: 'ghostfish', name: '유령고기', emoji: '', spots: C, seasons: ALL, time: 'any', sky: 'any', weight: 16, sell: 900, cm: [15, 30], windowMs: 800, note: '뼈가 비쳐 보이는 하얀 물고기. 등불을 비추면 스르륵 사라져요.' },
  { id: 'crystalloach', name: '수정 미꾸리', emoji: '', spots: C, seasons: ALL, time: 'any', sky: 'any', weight: 12, sell: 1_150, cm: [10, 22], windowMs: 750, note: '광물을 먹고 자라 비늘이 수정처럼 각져요. 만지면 차가워요.' },
  // 드묾
  { id: 'olm', name: '올름', emoji: '', spots: C, seasons: ALL, time: 'any', sky: 'any', weight: 7, sell: 1_850, cm: [20, 30], windowMs: 650, note: '분홍 아가미를 단 동굴 도롱뇽. 백 년을 산다는 이야기가 있어요.' },
  { id: 'gemeel', name: '보석 뱀장어', emoji: '', spots: C, seasons: ALL, time: 'any', sky: 'any', weight: 5, sell: 2_600, cm: [50, 110], windowMs: 550, note: '깊은 호수 바닥 광맥 사이를 헤엄치며 보석 가루를 몸에 묻혀요.' },
  // 전설
  { id: 'crystaldragon', name: '수정 용고기', emoji: '', spots: C, seasons: [], time: 'any', sky: 'any', weight: 1, sell: 9_400, cm: [90, 160], windowMs: 450, note: '광산 가장 깊은 호수, 수정 지느러미를 단 용 같은 물고기가 등불을 따라 떠오른대요.' },
];

export const CAVE_PROFILE: Readonly<Record<string, FishProfile>> = {
  cavefish: { behaviour: 'calm', difficulty: 28 },
  glowshrimp: { behaviour: 'float', difficulty: 24 },
  cavecrab: { behaviour: 'sink', difficulty: 38 },
  cavesculpin: { behaviour: 'sink', difficulty: 44 },
  ghostfish: { behaviour: 'float', difficulty: 58 },
  crystalloach: { behaviour: 'mixed', difficulty: 62 },
  olm: { behaviour: 'calm', difficulty: 70 },
  gemeel: { behaviour: 'mixed', difficulty: 80 },
  // Winter, the deep night hours (the lake's chill); the deeper lake only.
  crystaldragon: { behaviour: 'mixed', difficulty: 92, hours: [0, 6], season: 'winter', legend: { level: 8, rod: 3 } },
};

export const CAVE_BUILD: Readonly<Record<string, number>> = { glowshrimp: 0.6, cavecrab: 0.9, gemeel: 0.35, olm: 0.4, crystaldragon: 0.5 };

// ---------------------------------------------------------------- the lakes
/** Mine floors with a lake (one in each deep band, 11–15 and 16–20). */
export const CAVE_LAKE_FLOORS: readonly number[] = [13, 18];
/** The deeper lake (its fish below bite only there). */
export const CAVE_DEEP_FLOOR = 18;
export const CAVE_DEEP_ONLY: readonly string[] = ['gemeel', 'crystaldragon'];
/**
 * The lake in the room's south-east corner (mine room x −9…9, z −7…7; the
 * entrance ladder is at x 0 and the lift at x −7.2 on the south wall). Rock
 * cells reach z 4.4, so the pool keeps clear of them. `stand` is where you
 * fish from (walkable, west of the water).
 */
export const CAVE_LAKE = { x: 6.6, z: 5.7, r: 1.25, stand: { x: 4.6, z: 5.8 }, reach: 1.2 } as const;
export const isCaveLakeFloor = (floor: number) => CAVE_LAKE_FLOORS.includes(floor);
/** How far a mine-room point is from fishing the lake (0 inside its reach). */
export const caveLakeDistance = (p: { x: number; z: number }) =>
  Math.min(Math.max(0, Math.hypot(p.x - CAVE_LAKE.stand.x, p.z - CAVE_LAKE.stand.z) - CAVE_LAKE.reach), Math.max(0, Math.hypot(p.x - CAVE_LAKE.x, p.z - CAVE_LAKE.z) - CAVE_LAKE.r - CAVE_LAKE.reach));
