// 성장 (tech tree P1) static data: the six personal skills (XP curve, daily
// cap, catch-up rules, level perks, professions), the blacksmith's tools and
// tiers, the shared 마을 개척 research, the ores and the daily material nodes
// (bushes, logs, rocks) around the village edge. A leaf module: no imports, so
// lounge-items.ts (ore items, flags, action kinds) and the engines can use it
// at module top level without touching the lounge-life import cycle.
// Engine: lounge-growth.ts. UI: lounge/GrowthPanel.tsx, lounge/Forge.tsx.

// ---------------------------------------------------------------- skills
export type SkillId = 'farm' | 'fish' | 'forage' | 'mine' | 'craft' | 'ranch';
/** The sixth, 목축 (design-skill-tree.md §6), came last: older saves simply have no 'ranch' XP. */
export const SKILLS: readonly SkillId[] = ['farm', 'fish', 'forage', 'mine', 'craft', 'ranch'];
export const SKILL_INFO: Record<SkillId, { name: string; verb: string; note: string; color: string }> = {
  farm: { name: '농사', verb: '심고 가꾸고 거두기', note: '물 주기와 수확에서 자라요. 오래 자라는 작물, 은별·금별일수록 더 많이.', color: '#5f8a55' },
  fish: { name: '낚시', verb: '물고기 낚기', note: '낚을 때마다 자라요. 드문 물고기일수록 훨씬 많이, 놓쳐도 조금.', color: '#4f8aa6' },
  forage: { name: '채집', verb: '줍고 잡고 베기', note: '채집·곤충 잡기와 마을 가장자리 잡목·통나무 베기에서 자라요.', color: '#a07a3c' },
  mine: { name: '광업', verb: '바위 깨기', note: '바위를 깨면 자라요. 광석·보석·화석이 나오면 더, 광산의 새 층에 처음 내려가면 또.', color: '#7a7f8c' },
  craft: { name: '솜씨', verb: '요리하고 만들기', note: '요리와 제작 한 번마다 자라요.', color: '#c2703a' },
  ranch: { name: '목축', verb: '동물 돌보기', note: '목장 동물을 돌보고(건초 주기·쓰다듬기) 알·우유·털을 거두면 자라요.', color: '#b0646e' },
};
export const MAX_LEVEL = 10;
/** Cumulative XP for Lv1..Lv10 (index = level − 1). */
export const LEVEL_XP = [0, 60, 160, 320, 560, 900, 1_400, 2_100, 3_100, 4_500] as const;
export const levelOf = (xp: number) => {
  let lv = 1;
  while (lv < MAX_LEVEL && xp >= LEVEL_XP[lv]) lv++;
  return lv;
};
/**
 * XP a day counts in full per skill; past it each point counts OVER_CAP_RATE.
 * Tuned on the 120-day sim (p1/sim-p1.mjs): 100 / 10% keeps hard-core ≈ 2.3×
 * a regular player's XP while regular pacing (Lv10 farm ~day 77) is unchanged.
 */
export const SOFT_CAP = 100;
export const OVER_CAP_RATE = 0.1;
/** Rested XP: per skill per day away, at most REST_MAX; while it lasts XP is doubled. */
export const REST_PER_DAY = 100;
export const REST_MAX = 300;
/** At least CATCH_UP_GAP levels behind the village median of a skill: XP ×CATCH_UP. */
export const CATCH_UP = 1.5;
export const CATCH_UP_GAP = 2;
/** Retro XP from lifetime stats is capped at this level (professions stay a choice). */
export const RETRO_LEVEL = 5;
export const RETRO_PER: Record<string, number> = { harvest: 4, fish: 4, forage: 5, bug: 4, cook: 6, craft: 4 };
/** 운명 다시 보기 at 신이치's, the first time for a skill (doubles each time: lounge-growth-talents.ts respecPrice). */
export const RESPEC_PRICE = 500_000;
/** Base XP per action (before quality, catch-up, rest and the daily cap). */
export const XP = {
  water: 1,
  harvestBase: 2,
  harvestHourMax: 12,
  fishCommon: 3,
  fishUncommon: 6,
  fishRare: 12,
  fishLegend: 50,
  fishMiss: 1,
  forage: 5,
  bug: 4,
  bush: 3,
  log: 5,
  rock: 3,
  ore: 2,
  cook: 6,
  craft: 4,
  /** 목축: each animal fed and petted, and each egg / milk / wool collected. */
  care: 4,
  product: 2,
} as const;
/** Fish XP by FishDef.weight (≥20 common, 10–19 uncommon, 2–9 rare, ≤1 legend). */
export const fishXp = (weight: number) =>
  weight <= 1 ? XP.fishLegend : weight < 10 ? XP.fishRare : weight < 20 ? XP.fishUncommon : XP.fishCommon;

// ---------------------------------------------------------------- modifiers
/** Everything skills, professions and tools change in the engines (0 = none). */
export type GrowthMods = {
  /** % faster growth for crops planted now. */
  growSpeed: number;
  /** Gold-star chance +%p for crops planted now. */
  goldPts: number;
  /** Seasonal crops may be planted in any season on my own farm. */
  offSeason: boolean;
  /** Crop sale price bonus (share, 0.1 = +10%). */
  cropSell: number;
  /** Extra bonus for silver/gold crops. */
  starSell: number;
  /** Bite window ×(1 + x). */
  biteWindow: number;
  /** Legendary fish weight ×(1 + x). */
  legend: number;
  /** Rare fish at sea / harbor / rocks ×(1 + x). */
  seaRare: number;
  /** Extra bait per bait craft. */
  baitExtra: number;
  /** Chance (0–1) a cast keeps its bait. */
  baitKeep: number;
  /** Fish sale price bonus. */
  fishSell: number;
  /** Chance (0–1) a forage gives one more. */
  forageDouble: number;
  /** Flowers always give two. */
  flowerDouble: boolean;
  /** Extra wood per bush/log. */
  woodBonus: number;
  /** Wood ×. */
  woodMult: number;
  /** Stone ×. */
  stoneMult: number;
  /** Copper chance +%p on rocks. */
  copperPts: number;
  /** Extra copper when a rock gives copper. */
  oreBonus: number;
  /** Copper × when found. */
  oreMult: number;
  /** Extra daily bush / rock nodes. */
  extraBush: number;
  extraRock: number;
  /** Chance (0–1) a cook makes one more. */
  cookExtra: number;
  /** Share of craft materials saved (per input, rounded down, ≥1 kept). */
  craftDiscount: number;
  /** Dish buff lasts until 06:00 KST the next day. */
  longBuff: boolean;
  /** Dish sale price bonus. */
  dishSell: number;
  /** Tool upgrade: share of ore saved / share of 범 saved. */
  toolOre: number;
  toolBeom: number;
  /** Extra fertilizer per fertilizer craft (농사 Lv2). */
  fertExtra: number;
  /** Deluxe fertilizer needs one less fertilizer (농사 Lv7). */
  deluxeCheap: boolean;  // ---- 재능 · 목축 (design-skill-tree.md §4·§6)
  /** Chance (0–1) a planted seed is not used up (재능 씨앗 아끼기). */
  seedKeep: number;
  /** Share of the crow chance taken away (0.5 = half). */
  crowGuard: number;
  /** Trellis crops cast no shade behind them. */
  noShade: boolean;
  /** Giant crop chance ×(1 + x). */
  giantMult: number;
  /** Demand steps softened for crops / fish / ranch goods (each 1 = one step less per sale band). */
  demandCrop: number;
  demandFish: number;
  demandRanch: number;
  /** 품평회 score ×(1 + x). */
  fairBonus: number;
  /** Reel gauge drains ×(1 − x). */
  reelEase: number;
  /** Chance (0–1) a crab pot gives one more. */
  trapExtra: number;
  /** Rare fish at night (game 20–05) ×(1 + x). */
  nightRare: number;
  /** Treasure chest chance ×(1 + x). */
  treasure: number;
  /** Fish size ×(1 + x). */
  bigFish: number;
  /** No seasickness at sea; one more game hour on a voyage. */
  seaLegs: boolean;
  /** Bait craft needs this many fewer of each material (≥ 1 kept). */
  baitCheap: number;
  /** Today's forage spots show on the minimap. */
  forageMap: boolean;
  /** Chance (0–1) a caught bug gives one more. */
  bugExtra: number;
  /** Fruit tree regrow wait ×(1 − x). */
  fruitFast: number;
  /** Dish buffs from forage dishes ×(1 + x). */
  herbBuff: number;
  /** Affinity from flower gifts ×(1 + x). */
  flowerGift: number;
  /** Wood sale price bonus. */
  woodSell: number;
  /** Today's vein floors show on the mine board. */
  veinHint: boolean;
  /** Fossil chance ×(1 + x). */
  fossil: number;
  /** Rocks fewer before the ladder shows. */
  ladderEarly: number;
  /** Gem sale price bonus. */
  gemSell: number;
  /** A tool at the forge is ready at 18:00 the same day (left before 18:00). */
  forgeFast: boolean;
  /** The lift starts this many floors deeper. */
  liftPlus: number;
  /** Processing machine time ×(1 − x). */
  machineFast: number;
  /** Artisan goods sale price bonus. */
  artisanSell: number;
  /** Dish buff duration ×(1 + x). */
  buffLong: number;
  /** Affinity from dish gifts ×(1 + x). */
  dishGift: number;
  /** Share of wood furniture materials saved. */
  furnCheap: number;
  /** Chance (0–1) my machine makes two. */
  machineDouble: number;
  /** 목축: 정 +x more on every care. */
  petLove: number;
  /** Chance (0–1) a care gives one more 정. */
  loveExtra: number;
  /** Chance (0–1) feeding keeps its hay. */
  hayKeep: number;
  /** Share off the hay price. */
  hayCheap: number;
  /** Missed days forgiven before 정 drops. */
  loveGrace: number;
  /** Extra wool when a sheep gives wool. */
  woolExtra: number;
  /** Chance +%p an animal not yet bonded gives the big product. */
  bigPts: number;
  /** Care XP ×(1 + x) at game 05–09. */
  ranchMorning: number;
  /** Animals say what they want (speech bubbles). */
  animalTalk: boolean;
  /** A 정 10 animal gives this many more products a day. */
  bondExtra: number;
  /** Share off animal prices. */
  animalCheap: number;
  /** 우리 농장 F5 양식장: more fish the pond holds (재능 양식장 지기). */
  pondCap: number;
  /** 양식장: roe chance +%p per output (재능 알 받기). */
  pondRoe: number;
  // ---- 축산 가공품 (치즈·마요, 치즈 장인 갈래) and level perks opened with their regions
  /** Sale price bonus for ranch artisan goods (치즈·마요네즈), on top of artisanSell. */
  ranchArtisan: number;
  /** Ranch artisan goods machine time ×(1 − x), on top of machineFast. */
  ranchFast: number;
  /** Chance +%p a ranch artisan good comes out one star better (보통 → 은별, 큰 알·진한 우유 은별 → 금별). */
  ranchStar: number;
  /** 숲 깊은 곳 mushroom logs: 영지 chance +%p (else 송이). */
  yeongjiPts: number;
  /** The lift also stops at my deepest floor. */
  liftDeep: boolean;
};
export const NO_MODS: Readonly<GrowthMods> = Object.freeze({
  growSpeed: 0,
  goldPts: 0,
  offSeason: false,
  cropSell: 0,
  starSell: 0,
  biteWindow: 0,
  legend: 0,
  seaRare: 0,
  baitExtra: 0,
  baitKeep: 0,
  fishSell: 0,
  forageDouble: 0,
  flowerDouble: false,
  woodBonus: 0,
  woodMult: 1,
  stoneMult: 1,
  copperPts: 0,
  oreBonus: 0,
  oreMult: 1,
  extraBush: 0,
  extraRock: 0,
  cookExtra: 0,
  craftDiscount: 0,
  longBuff: false,
  dishSell: 0,
  toolOre: 0,
  toolBeom: 0,
  fertExtra: 0,
  deluxeCheap: false,
  seedKeep: 0,
  crowGuard: 0,
  noShade: false,
  giantMult: 0,
  demandCrop: 0,
  demandFish: 0,
  demandRanch: 0,
  fairBonus: 0,
  reelEase: 0,
  trapExtra: 0,
  nightRare: 0,
  treasure: 0,
  bigFish: 0,
  seaLegs: false,
  baitCheap: 0,
  forageMap: false,
  bugExtra: 0,
  fruitFast: 0,
  herbBuff: 0,
  flowerGift: 0,
  woodSell: 0,
  veinHint: false,
  fossil: 0,
  ladderEarly: 0,
  gemSell: 0,
  forgeFast: false,
  liftPlus: 0,
  machineFast: 0,
  artisanSell: 0,
  buffLong: 0,
  dishGift: 0,
  furnCheap: 0,
  machineDouble: 0,
  petLove: 0,
  loveExtra: 0,
  hayKeep: 0,
  hayCheap: 0,
  loveGrace: 0,
  woolExtra: 0,
  bigPts: 0,
  ranchMorning: 0,
  animalTalk: false,
  bondExtra: 0,
  animalCheap: 0,
  pondCap: 0,
  pondRoe: 0,
  ranchArtisan: 0,
  ranchFast: 0,
  ranchStar: 0,
  yeongjiPts: 0,
  liftDeep: false,
});
type ModPatch = Partial<GrowthMods>;

// ---------------------------------------------------------------- level perks
/**
 * One small unlock per level (numbers stay small). `soon` = arrives with a
 * later region: none is left since 잠긴 레벨 보상 정리 (2026-10-07) opened
 * the ones whose region exists and swapped the rest for small effects
 * usable today; the field stays for a future region's perk.
 */
export type LevelPerk = { level: number; text: string; mods?: ModPatch; soon?: string };
export const LEVEL_PERKS: Record<SkillId, readonly LevelPerk[]> = {
  farm: [
    { level: 2, text: '퇴비 · 비료를 만들면 1개 더', mods: { fertExtra: 1 } },
    { level: 3, text: '괭이 손맛 · 금별 확률 +2%p · 밭 2단계(8×6) 열림', mods: { goldPts: 2 } },
    { level: 4, text: '옹기 레시피 · 과일나무 자리(내 부지)' },
    { level: 5, text: '전문가 선택 ① · 덩굴 시렁 (포도·완두콩·홉)' },
    { level: 6, text: '기본 스프링클러 · 밭 3단계(10×8) 열림' },
    { level: 7, text: '고급 비료 재료 −1 · 개인 온실(내 부지)', mods: { deluxeCheap: true } },
    { level: 8, text: '품질 스프링클러 · 품종 개량소(내 부지)' },
    { level: 9, text: '씨앗 제조기 · 서리 덮개(겨울에도 밭 1/4)' },
    { level: 10, text: '전문가 선택 ② · 밭 4단계(12×10) · 명인 표지판' },
  ],
  fish: [
    { level: 2, text: '미끼 제작 3→4개', mods: { baitExtra: 1 } },
    { level: 3, text: '통발 손질 · 통발에서 10% 확률로 하나 더', mods: { trapExtra: 0.1 } },
    { level: 4, text: '입질 창 +5%', mods: { biteWindow: 0.05 } },
    { level: 5, text: '전문가 선택 ① · 양식장(내 부지, 작은 연못 5마리)' },
    { level: 6, text: '통발 한 개 더 놓기 (3→4개)' },
    { level: 7, text: '입질 창 +5% 더', mods: { biteWindow: 0.05 } },
    { level: 8, text: '양식장 중간 연못(10마리) · 희귀 물고기 알림은 기상 관측소 뒤' },
    { level: 9, text: '전설 물고기 확률 ×1.1', mods: { legend: 0.1 } },
    { level: 10, text: '전문가 선택 ②' },
  ],
  forage: [
    { level: 2, text: '과일 따기 손 · 과일나무 재수확 대기 −10%', mods: { fruitFast: 0.1 } },
    { level: 3, text: '잡목 1곳 더 (매일)', mods: { extraBush: 1 } },
    { level: 4, text: '벌통 레시피' },
    { level: 5, text: '전문가 선택 ①' },
    { level: 6, text: '채집할 때 10% 확률로 하나 더', mods: { forageDouble: 0.1 } },
    { level: 7, text: '벌레를 잡을 때 10% 확률로 하나 더', mods: { bugExtra: 0.1 } },
    { level: 8, text: '잡목에서 나무 +1', mods: { woodBonus: 1 } },
    { level: 9, text: '숲 깊은 곳 버섯 통나무에서 영지 확률 +10%p', mods: { yeongjiPts: 10 } },
    { level: 10, text: '전문가 선택 ②' },
  ],
  mine: [
    { level: 2, text: '화석 확률 ×1.2', mods: { fossil: 0.2 } },
    { level: 3, text: '광석 확률 +3%p', mods: { copperPts: 3 } },
    { level: 4, text: '바위 1곳 더 (매일)', mods: { extraRock: 1 } },
    { level: 5, text: '전문가 선택 ①' },
    { level: 6, text: '보석 감정 · 보석 원석 판매가 +10%', mods: { gemSell: 0.1 } },
    { level: 7, text: '큰 망치질 · 광산에서 바위 1개 덜 깨도 사다리가 나와요', mods: { ladderEarly: 1 } },
    { level: 8, text: '광석 확률 +3%p 더', mods: { copperPts: 3 } },
    { level: 9, text: '승강기로 내가 간 가장 깊은 층까지', mods: { liftDeep: true } },
    { level: 10, text: '전문가 선택 ②' },
  ],
  craft: [
    { level: 2, text: '요리할 때 5% 확률로 하나 더', mods: { cookExtra: 0.05 } },
    { level: 3, text: '제작 재료 −10%', mods: { craftDiscount: 0.1 } },
    { level: 4, text: '숙성통 레시피' },
    { level: 5, text: '전문가 선택 ①' },
    { level: 6, text: '가공 기계 시간 −5%', mods: { machineFast: 0.05 } },
    { level: 7, text: '요리 효과 시간 +10%', mods: { buffLong: 0.1 } },
    { level: 8, text: '원목 가구 제작 나무 −10%', mods: { furnCheap: 0.1 } },
    { level: 9, text: '내 가공 기계가 5% 확률로 2개를 만들어요', mods: { machineDouble: 0.05 } },
    { level: 10, text: '전문가 선택 ②' },
  ],
  ranch: [
    { level: 2, text: '돌볼 때 10% 확률로 애정 +1 더', mods: { loveExtra: 0.1 } },
    { level: 3, text: '건초 값 −10% · 농장 닭장 증축(닭 칸 +4) 열림', mods: { hayCheap: 0.1 } },
    { level: 4, text: '치즈·마요네즈 한 단계 좋은 별 확률 +5%p', mods: { ranchStar: 5 } },
    { level: 5, text: '전문가 선택 ①' },
    { level: 6, text: '하루 못 와도 애정이 줄지 않아요 (한 번 봐줌)', mods: { loveGrace: 1 } },
    { level: 7, text: '털 깎기 솜씨 · 양털 +1 · 농장 축사 2층(소·양 칸 +4) 열림', mods: { woolExtra: 1 } },
    { level: 8, text: '큰 알·진한 우유 확률 +5%p', mods: { bigPts: 5 } },
    { level: 9, text: '건초를 먹일 때 10% 확률로 건초가 줄지 않아요', mods: { hayKeep: 0.1 } },
    { level: 10, text: '전문가 선택 ②' },
  ],
};

// ---------------------------------------------------------------- professions
export type ProfDef = {
  id: string;
  skill: SkillId;
  /** 5 = first pick; 10 = second pick (under `parent`). */
  level: 5 | 10;
  parent?: string;
  name: string;
  text: string;
  mods: ModPatch;
  /** Shown but not choosable yet, and why. */
  lock?: string;
};
const prof = (id: string, skill: SkillId, level: 5 | 10, name: string, text: string, mods: ModPatch, parent?: string, lock?: string): ProfDef => ({
  id,
  skill,
  level,
  name,
  text,
  mods,
  ...(parent ? { parent } : {}),
  ...(lock ? { lock } : {}),
});
export const PROFESSIONS: readonly ProfDef[] = [
  prof('farm-a', 'farm', 5, '정원사', '새로 심는 작물이 10% 빨리 자라요', { growSpeed: 10 }),
  prof('farm-b', 'farm', 5, '장터 농부', '작물 판매가 +10%', { cropSell: 0.1 }),
  prof('farm-a1', 'farm', 10, '금손', '금별 확률 +8%p', { goldPts: 8 }, 'farm-a'),
  prof('farm-a2', 'farm', 10, '온실지기', '내 밭에는 철 지난 작물도 심어요', { offSeason: true }, 'farm-a'),
  prof('farm-b1', 'farm', 10, '명인', '은별·금별 작물 판매가 +20% 더', { starSell: 0.2 }, 'farm-b'),
  prof('farm-b2', 'farm', 10, '큰손 농부', '작물 판매가 +15% 더', { cropSell: 0.15 }, 'farm-b'),
  prof('fish-a', 'fish', 5, '어부', '입질 창이 15% 넓어져요', { biteWindow: 0.15 }),
  prof('fish-b', 'fish', 5, '미끼꾼', '미끼 제작 +2개, 미끼가 30% 확률로 남아요', { baitExtra: 2, baitKeep: 0.3 }),
  prof('fish-a1', 'fish', 10, '낚시왕', '전설 물고기 확률 ×1.5', { legend: 0.5 }, 'fish-a'),
  prof('fish-a2', 'fish', 10, '바다사나이', '바다·항구·갯바위 희귀 물고기 ×1.3', { seaRare: 0.3 }, 'fish-a'),
  prof('fish-b1', 'fish', 10, '미끼 연구가', '미끼가 남을 확률 60%', { baitKeep: 0.3 }, 'fish-b'),
  prof('fish-b2', 'fish', 10, '수산 시장', '물고기 판매가 +15%', { fishSell: 0.15 }, 'fish-b'),
  prof('forage-a', 'forage', 5, '약초꾼', '채집할 때 25% 확률로 하나 더', { forageDouble: 0.25 }),
  prof('forage-b', 'forage', 5, '나무꾼', '잡목·통나무에서 나무 +1', { woodBonus: 1 }),
  prof('forage-a1', 'forage', 10, '심마니', '하나 더 확률 50%로', { forageDouble: 0.25 }, 'forage-a'),
  prof('forage-a2', 'forage', 10, '꽃집', '꽃은 늘 두 송이', { flowerDouble: true }, 'forage-a'),
  prof('forage-b1', 'forage', 10, '벌목왕', '나무 두 배', { woodMult: 2 }, 'forage-b'),
  prof('forage-b2', 'forage', 10, '숲지기', '매일 잡목 2곳 더', { extraBush: 2 }, 'forage-b'),
  prof('mine-a', 'mine', 5, '광부', '광석이 나오면 +1', { oreBonus: 1 }),
  prof('mine-b', 'mine', 5, '탐광꾼', '광석 확률 +10%p', { copperPts: 10 }),
  prof('mine-a1', 'mine', 10, '대장장이', '도구 광석 비용 −25%', { toolOre: 0.25 }, 'mine-a'),
  prof('mine-a2', 'mine', 10, '돌깨기 명수', '돌 두 배', { stoneMult: 2 }, 'mine-a'),
  prof('mine-b1', 'mine', 10, '광맥꾼', '광석이 나오면 두 배', { oreMult: 2 }, 'mine-b'),
  prof('mine-b2', 'mine', 10, '부지런한 광부', '매일 바위 2곳 더', { extraRock: 2 }, 'mine-b'),
  prof('craft-a', 'craft', 5, '요리사', '요리할 때 20% 확률로 하나 더', { cookExtra: 0.2 }),
  prof('craft-b', 'craft', 5, '공예가', '제작 재료 −25%', { craftDiscount: 0.25 }),
  prof('craft-a1', 'craft', 10, '미식가', '요리 효과가 다음 날 아침 6시까지', { longBuff: true }, 'craft-a'),
  prof('craft-a2', 'craft', 10, '잔치꾼', '요리 판매가 +25%', { dishSell: 0.25 }, 'craft-a'),
  prof('craft-b1', 'craft', 10, '목수', '제작 재료 −40%', { craftDiscount: 0.15 }, 'craft-b'),
  prof('craft-b2', 'craft', 10, '대장간 단골', '도구 업그레이드 범 −20%', { toolBeom: 0.2 }, 'craft-b'),
  // 목축 (design-skill-tree.md §6).
  prof('ranch-a', 'ranch', 5, '목동', '돌볼 때 50% 확률로 애정 +1 더', { loveExtra: 0.5 }),
  // 치즈 장인: 축산 가공품 = 치즈 (우유 → 숙성통) and 마요네즈 (달걀 → 옹기), lounge-farm-data.ts RANCH_ARTISAN_GOODS.
  prof('ranch-b', 'ranch', 5, '치즈 장인', '축산 가공품(치즈·마요네즈) 판매가 +20%', { ranchArtisan: 0.2 }),
  prof('ranch-a1', 'ranch', 10, '동물 친구', '애정 10인 동물이 하루 한 번 축산물 하나 더', { bondExtra: 1 }, 'ranch-a'),
  prof('ranch-a2', 'ranch', 10, '목장 주인', '동물 값 −25%', { animalCheap: 0.25 }, 'ranch-a'),
  prof('ranch-b1', 'ranch', 10, '숙성 장인', '축산 가공품 시간 −25%', { ranchFast: 0.25 }, 'ranch-b'),
  prof('ranch-b2', 'ranch', 10, '장인 공방', '축산 가공품 판매가 +15% 더', { ranchArtisan: 0.15 }, 'ranch-b'),
];
export const PROF_BY_ID: Readonly<Record<string, ProfDef>> = Object.fromEntries(PROFESSIONS.map((p) => [p.id, p]));
export const isProfId = (id: unknown): id is string =>
  typeof id === 'string' && Object.prototype.hasOwnProperty.call(PROF_BY_ID, id);
/** Picks offered for a skill at a level ('' parent = the Lv5 pair). */
export const profChoices = (skill: SkillId, parent?: string) =>
  PROFESSIONS.filter((p) => p.skill === skill && (parent ? p.parent === parent : p.level === 5));

/** Adds a patch onto mods (numbers add, multipliers multiply, flags or). */
export function addMods(into: GrowthMods, patch: ModPatch) {
  for (const [k, v] of Object.entries(patch) as [keyof GrowthMods, number | boolean][]) {
    if (typeof v === 'boolean') (into[k] as boolean) = (into[k] as boolean) || v;
    else if (k === 'woodMult' || k === 'stoneMult' || k === 'oreMult') (into[k] as number) = (into[k] as number) * v;
    else (into[k] as number) = (into[k] as number) + v;
  }
  return into;
}

// ---------------------------------------------------------------- ores
/** Ore items (inventory ids). Only copper drops in the village (P1). */
export const ORE_ITEMS = [
  { id: 'copper', name: '구리 광석', sell: 30, note: '마을 가장자리 바위에서 가끔 나와요. 대장간 2단계 도구 재료.' },
  { id: 'iron', name: '철 광석', sell: 60, note: '뒷산 광산 6층부터 나와요. (다음 개척)' },
  { id: 'gold', name: '금 광석', sell: 150, note: '광산 11층부터 나와요. (다음 개척)' },
  { id: 'gem', name: '보석 원석', sell: 300, note: '광산 깊은 곳에서 드물게 나와요. (다음 개척)' },
] as const;
export type OreId = (typeof ORE_ITEMS)[number]['id'];
/** 성장 P2 items: 뒷산/광산 finds (fossils go to the museum), 숲 깊은 곳's wood and mushrooms. */
export const REGION_ITEMS = [
  { id: 'hardwood', name: '단단한 나무', kind: 'material', sell: 80, museum: false, note: '숲 깊은 곳의 큰 그루터기에서 나와요. 도끼 3단계가 필요해요.' },
  { id: 'songi', name: '송이', kind: 'forage', sell: 600, museum: true, note: '숲 깊은 곳 버섯 통나무에서 드물게. 향이 진해요.' },
  { id: 'yeongji', name: '영지', kind: 'forage', sell: 900, museum: true, note: '숲 깊은 곳 버섯 통나무의 붉은 보물.' },
  { id: 'fossil-shell', name: '암모나이트 화석', kind: 'fossil', sell: 0, museum: true, note: '광산 1~5층. 소용돌이 껍데기가 그대로예요.' },
  { id: 'fossil-leaf', name: '잎 화석', kind: 'fossil', sell: 0, museum: true, note: '광산 1~5층. 옛 숲의 잎맥.' },
  { id: 'fossil-fish', name: '물고기 화석', kind: 'fossil', sell: 0, museum: true, note: '광산 6~10층. 뼈 하나하나가 보여요.' },
  { id: 'fossil-fern', name: '고사리 화석', kind: 'fossil', sell: 0, museum: true, note: '광산 6~10층.' },
  { id: 'fossil-trilobite', name: '삼엽충 화석', kind: 'fossil', sell: 0, museum: true, note: '광산 11~15층. 아주 오래된 바다의 흔적.' },
  { id: 'fossil-tooth', name: '공룡 이빨 화석', kind: 'fossil', sell: 0, museum: true, note: '광산 16~20층. 마을 박물관의 자랑거리.' },
] as const;
/** XP for mine finds (on top of XP.rock / XP.ore). */
export const MINE_XP = { gem: 10, fossil: 20, newFloor: 15 } as const;

// ---------------------------------------------------------------- tools
export type ToolId = 'can' | 'hoe' | 'rod' | 'axe' | 'pickaxe';
export const TOOLS: readonly ToolId[] = ['can', 'hoe', 'rod', 'axe', 'pickaxe'];
export type ToolTier = 1 | 2 | 3 | 4 | 5;
export const TIER_NAME: Record<ToolTier, string> = { 1: '헌', 2: '구리', 3: '철', 4: '금', 5: '별빛' };
export const TOOL_INFO: Record<ToolId, { name: string; skill: SkillId; tiers: Record<ToolTier, string> }> = {
  can: {
    name: '물뿌리개',
    skill: 'farm',
    // Reach of a watering (lounge-farm-soil CAN_FORGE_REACH; 오른's range upgrade can give more).
    tiers: { 1: '한 칸씩 물 주기', 2: '한 번에 가로 3칸(1×3)', 3: '가로 3칸(1×3)', 4: '한 번에 둘레 3×3', 5: '둘레 3×3' },
  },
  hoe: {
    name: '괭이',
    skill: 'farm',
    tiers: { 1: '기본 품질', 2: '금별 확률 +3%p', 3: '+6%p', 4: '+9%p', 5: '+12%p' },
  },
  rod: {
    name: '낚싯대',
    skill: 'fish',
    tiers: { 1: '강·연못·호수', 2: '입질 창 ×1.25 · 폭포 소', 3: '입질 창 ×1.5 · 희귀 ×1.5', 4: '섬 깊은 바다 · 입질 창 ×1.75', 5: '전설 확률 ×1.3' },
  },
  axe: {
    name: '도끼',
    skill: 'forage',
    tiers: { 1: '잡목·통나무 베기', 2: '통나무 나무 +1 · 숲 통나무 치우기', 3: '나무 +2 · 큰 그루터기', 4: '나무 +50%', 5: '나무 두 배' },
  },
  pickaxe: {
    name: '곡괭이',
    skill: 'mine',
    tiers: { 1: '바위 깨기 · 광산 1~5층', 2: '광석 확률 +5%p · 광산 6~10층', 3: '광석 +10%p · 광산 11~15층', 4: '광석 +10%p · 광산 16~20층', 5: '광산 21~30층 · 광석 +10%' },
  },
};
/** Upgrade to a tier: 범 + ore (tier 2 needs only copper, which the village rocks give). */
export const TOOL_COST: Record<2 | 3 | 4 | 5, { beom: number; mats: Readonly<Record<string, number>> }> = {
  2: { beom: 15_000, mats: { copper: 8 } },
  3: { beom: 50_000, mats: { iron: 8, copper: 4 } },
  4: { beom: 120_000, mats: { gold: 8, iron: 4 } },
  5: { beom: 250_000, mats: { gold: 10, gem: 2 } },
};
/** The rod keeps its fishing-shop path for tiers 2–3 (lounge-life-plus ROD_PRICE); 4–5 open with 여섯섬 항로. */
export const ROD_FORGE_FROM = 4;
/** Tool effects the engines read. */
export const HOE_TIER_PTS = [0, 0, 3, 6, 9, 12] as const;
export const AXE_TIER_WOOD = [0, 0, 1, 2, 2, 2] as const;
export const AXE_TIER_MULT = [1, 1, 1, 1, 1.5, 2] as const;
export const PICK_TIER_COPPER = [0, 0, 5, 10, 10, 10] as const;
/** When a tool left at the forge is ready: 06:00 KST the next calendar day. */
export const FORGE_READY_HOUR = 6;
/** Senior discount: a tool this many tiers below the village's best costs half. */
export const SENIOR_GAP = 2;
/** 촌장 편지 "첫 도구": break this many village rocks → a copper pickaxe, free. */
export const FIRST_TOOL_ROCKS = 10;

// ---------------------------------------------------------------- research
export type ResearchDef = {
  id: string;
  code: string;
  name: string;
  /** Village flag set when finished (lounge-items VILLAGE_FLAGS). */
  flag: string;
  requires: readonly string[];
  /** A bundle/project flag that must exist too (여섯섬 항로: 선착장). */
  requiresFlag?: string;
  beom: number;
  mats: Readonly<Record<string, number>>;
  /** What it opens (board card). */
  opens: string;
  /** Region preview line. */
  preview: string;
  /** false = shown as 준비 중 (its region ships in a later update). */
  live: boolean;
};
export const RESEARCH: readonly ResearchDef[] = [
  { id: 'forge', code: 'V1', name: '대장간 재건', flag: 'forge', requires: [], beom: 150_000, mats: { wood: 120, stone: 100 }, opens: '대장간과 대장장이 오른 · 도구 2단계', preview: '북서쪽 폭포 아래 무너진 공방을 다시 세워요. 맡긴 도구는 다음 날 아침 6시에 찾아요.', live: true },
  { id: 'trail', code: 'V2', name: '산길 정비', flag: 'trail', requires: ['forge'], beom: 250_000, mats: { wood: 150, stone: 200 }, opens: '뒷산 · 광산 1~10층 · 숲 깊은 곳 입구', preview: '북쪽 돌담 틈 너머 산길 계단. 소나무 능선과 곰 동굴 광산 입구, 서쪽엔 쓰러진 통나무가 막은 숲 깊은 곳.', live: true },
  { id: 'lift', code: 'V3', name: '광산 승강기', flag: 'lift', requires: ['trail'], beom: 350_000, mats: { copper: 60, stone: 150, wood: 100 }, opens: '광산 11~20층 · 5층마다 승강기', preview: '광차 레일과 등불이 이어진 깊은 굴. 5층마다 승강기로 곧장 내려가요.', live: true },
  // Stage 3 (design-npcs-stage3.md §1): finishing it opens ④ 목장·과수원 (village flag 'district-ranch').
  { id: 'orchardHill', code: 'V4', name: '들길 개간', flag: 'orchardHill', requires: ['trail'], beom: 400_000, mats: { wood: 200, fertilizer: 30 }, opens: '④ 목장·과수원 구역 · 닐라와 하쿠 · 친구마다 과일나무 3그루', preview: '북동쪽 들길 너머 닐라의 목장과 하쿠의 강물 과수원. 닭·소·양, 살구·복숭아·사과·배·귤.', live: true },
  { id: 'ranch', code: 'V5', name: '목장 울타리', flag: 'ranch', requires: ['orchardHill'], beom: 600_000, mats: { wood: 300, stone: 150, iron: 30 }, opens: '우리 농장 축사·닭장 · 사일로 건초 · 매일 거름', preview: '우리 농장 동쪽 부지에 친구들이 함께 짓는 축사와 닭장. 내 동물을 닐라 목장에서 데려와 키우고, 풀은 건초로, 거름은 비료로.', live: true },
  { id: 'weather', code: 'V8', name: '기상 관측소', flag: 'weather', requires: ['lift'], beom: 500_000, mats: { copper: 40, iron: 40 }, opens: '내일 날씨 예보 · 스프링클러 레시피', preview: '뒷산 능선의 작은 풍향계 관측소.', live: false },
  { id: 'onsen', code: 'V6', name: '온천 발굴', flag: 'onsen', requires: ['lift'], beom: 900_000, mats: { iron: 60, gold: 20, stone: 300 }, opens: '온천 마을 · 노곤노곤 버프', preview: '뒷산 동쪽 능선의 김 오르는 노천탕과 족욕.', live: false },
  { id: 'ferry', code: 'V7', name: '여섯섬 항로', flag: 'ferry', requires: ['ranch'], requiresFlag: 'dock', beom: 1_200_000, mats: { wood: 400, iron: 80, gold: 30 }, opens: '여섯섬 항로 배 · 여섯섬 바다 낚시 · 낚싯대 4·5단계', preview: '항구 큰 선착장에서 배를 타고 가는 야자수와 현무암 섬. 산호초 바다의 열대 물고기.', live: true },
  { id: 'deep', code: 'V9', name: '깊은 굴', flag: 'deep', requires: ['onsen'], beom: 1_500_000, mats: { gold: 40, gem: 10 }, opens: '광산 21~30층 · 별빛 광석', preview: '수정이 자라는 가장 깊은 굴.', live: false },
];
export const RESEARCH_BY_ID: Readonly<Record<string, ResearchDef>> = Object.fromEntries(RESEARCH.map((r) => [r.id, r]));
/** Different friends that must help before a project may finish (lifted after RESEARCH_RELAX_DAYS). */
export const RESEARCH_HELPERS = 3;
export const RESEARCH_RELAX_DAYS = 7;
/** Smallest 범 gift (or what is left); also each missing helper's reserved share. */
export const RESEARCH_MIN_BEOM = 1_000;
/** Research flags and what they read as on the board (merged into VILLAGE_FLAGS). */
export const RESEARCH_FLAGS: Record<string, string> = Object.fromEntries(RESEARCH.map((r) => [r.flag, `${r.name} · ${r.opens}`]));

// ---------------------------------------------------------------- material nodes
export type NodeKind = 'bush' | 'log' | 'rock' | 'tree' | 'stump' | 'shroom';
/** Where a node grows: the village edge (P1) or a region (P2). */
export type NodeArea = 'village' | 'hill' | 'woods';
export const NODE_INFO: Record<NodeKind, { name: string; verb: string; tool: ToolId; skill: SkillId; tier?: number }> = {
  bush: { name: '잡목', verb: '베기', tool: 'axe', skill: 'forage' },
  log: { name: '통나무 더미', verb: '쪼개기', tool: 'axe', skill: 'forage' },
  rock: { name: '바위', verb: '깨기', tool: 'pickaxe', skill: 'mine' },
  tree: { name: '큰 나무', verb: '베기', tool: 'axe', skill: 'forage' },
  stump: { name: '큰 그루터기', verb: '쪼개기', tool: 'axe', skill: 'forage', tier: 3 },
  shroom: { name: '버섯 통나무', verb: '따기', tool: 'axe', skill: 'forage' },
};
/**
 * Candidate spots near the village edge (x/z on walkable ground, off every
 * path, no collider: they never block a route). Each day a hashed few are up.
 */
export const NODE_SPOTS: readonly { id: string; kind: NodeKind; x: number; z: number; area?: NodeArea }[] = [
  { id: 'r1', kind: 'rock', x: -43.6, z: -13.9 },
  { id: 'r2', kind: 'rock', x: -45, z: 10 },
  { id: 'r3', kind: 'rock', x: -19.2, z: -31.2 },
  { id: 'r4', kind: 'rock', x: 21.6, z: -34.9 },
  { id: 'r5', kind: 'rock', x: 42.6, z: -6.6 },
  { id: 'r6', kind: 'rock', x: -30, z: 33 },
  { id: 'r7', kind: 'rock', x: 26, z: 31 },
  { id: 'r8', kind: 'rock', x: 44.8, z: 25.8 },
  { id: 'r9', kind: 'rock', x: -8, z: -36 },
  { id: 'b1', kind: 'bush', x: -40.5, z: -24.2 },
  { id: 'b2', kind: 'bush', x: -45, z: -0.4 }, // moved off the 계단 road to 언덕 주택가 (2026-09-30)
  { id: 'b3', kind: 'bush', x: -42, z: 28 },
  { id: 'b4', kind: 'bush', x: 16.8, z: -31.2 },
  { id: 'b5', kind: 'bush', x: 42, z: -15 },
  { id: 'b6', kind: 'bush', x: -12, z: 31 },
  { id: 'b7', kind: 'bush', x: 44, z: 18 },
  { id: 'b8', kind: 'bush', x: 30.5, z: -32 },
  { id: 'l1', kind: 'log', x: -46, z: 18 },
  { id: 'l2', kind: 'log', x: -28, z: -35 },
  { id: 'l4', kind: 'log', x: 19.6, z: 26.1 },
  { id: 'l5', kind: 'log', x: -2.2, z: -31.2 },
  // 뒷산 (P2): a logging ridge (area coordinates, lounge-areas.ts HILL).
  ...([
    ['ht1', 'tree', -18, -9], ['ht2', 'tree', -12, -15], ['ht3', 'tree', -4, -16], ['ht4', 'tree', 4, -15.5], ['ht5', 'tree', -21, 3], ['ht6', 'tree', 21, 6],
    ['hb1', 'bush', -15, 5], ['hb2', 'bush', -8, 9], ['hb3', 'bush', 9, 10], ['hb4', 'bush', 18, -2], ['hb5', 'bush', -20, 11], ['hb6', 'bush', 6, -8],
    ['hr1', 'rock', 10, -5], ['hr2', 'rock', 22, -9], ['hr3', 'rock', -6, -6], ['hr4', 'rock', 13, 4], ['hr5', 'rock', -14, -3], ['hr6', 'rock', 23, 13], ['hr7', 'rock', 1, 2], ['hr8', 'rock', -23, -13],
  ] as const).map(([id, kind, x, z]) => ({ id, kind, x, z, area: 'hill' as const })),
  // 숲 깊은 곳 (P2): old stumps (axe 3), trees and mushroom logs.
  ...([
    ['ws1', 'stump', -12, -8], ['ws2', 'stump', 8, -10], ['ws3', 'stump', -4, 9], ['ws4', 'stump', 12, 7],
    ['wt1', 'tree', -16, 2], ['wt2', 'tree', 2, -13], ['wt3', 'tree', 16, -3], ['wt4', 'tree', -9, 13], ['wt5', 'tree', 5, 3],
    ['wm1', 'shroom', -17, -12], ['wm2', 'shroom', -2, -3], ['wm3', 'shroom', 14, 13], ['wm4', 'shroom', -14, 9],
  ] as const).map(([id, kind, x, z]) => ({ id, kind, x, z, area: 'woods' as const })),
];
export const NODE_BY_ID: Readonly<Record<string, (typeof NODE_SPOTS)[number]>> = Object.fromEntries(NODE_SPOTS.map((n) => [n.id, n]));
/** Nodes up each day (shared positions; each friend breaks their own copy). */
export const NODES_PER_DAY: Record<NodeArea, Partial<Record<NodeKind, number>>> = {
  village: { bush: 2, log: 1, rock: 3 },
  hill: { tree: 3, bush: 4, rock: 5 },
  woods: { stump: 2, tree: 3, shroom: 2 },
};
/** Base yields (wood; stone for rocks; 단단한 나무 for stumps; one mushroom per log). */
export const NODE_YIELD = { bush: 2, log: 3, rock: 2, tree: 5, stump: 2, shroom: 1 } as const;
/** Skill XP per node (rocks: see XP.rock / XP.ore). */
export const NODE_XP: Record<NodeKind, number> = { bush: 3, log: 5, rock: 3, tree: 8, stump: 10, shroom: 5 };
/** Copper from a village rock: chance and amount (1–2, mean 1.3). */
export const COPPER_CHANCE = 20;

// ---------------------------------------------------------------- actions
/** Life actions of the growth engine (names must not collide with other life/room actions). */
export const GROWTH_ACTION_KINDS = [
  'chooseProf',
  'respec',
  // 기술 트리: a talent point spent (design-skill-tree.md §7).
  'pickTalent',
  'forge',
  'forgePickup',
  'forgeGift',
  'research',
  'chop',
  'smash',
  // 성장 P2: 광산 floors and the 숲 깊은 곳 log.
  'mineGo',
  'mineRock',
  'clearGate',
] as const;
/** Shared gates cleared once for everyone (숲 깊은 곳's fallen log: axe tier 2). */
export const GATES: Record<string, { name: string; tool: ToolId; tier: number; flag: string }> = {
  woods: { name: '숲 깊은 곳의 쓰러진 통나무', tool: 'axe', tier: 2, flag: 'trail' },
};
export type GrowthActionKind = (typeof GROWTH_ACTION_KINDS)[number];
