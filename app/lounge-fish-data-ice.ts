// 얼음낚시 어종 (낚시 대확장 FX5 · D1, handover/design/design-fishing-expansion-2026-12.md §5).
// Six winter species and one legend that bite only through an ice hole
// (Spot 'ice': the frozen 호수·연못 in winter, opened with the 얼음 끌), their
// fight profiles and builds, and the chisel itself. Pure data: registered in
// lounge-fish-packs.ts (fish) and lounge-items.ts (the chisel), so this module
// imports types only.
//
// Prices sit inside the existing range of each rarity (흔함 90–1,000, 가끔
// 700–1,400, 드묾 1,000–3,000, 전설 7,800–10,400), like design §8 asks.
import type { FishDef, ItemDef } from './lounge-items.ts';
import type { FishProfile } from './lounge-fish-data.ts';

/**
 * Ice-hole fish. The legend keeps `seasons: []` like every new-flow legend so
 * the legacy cast never picks it; its real season lives in ICE_PROFILE.
 */
export const ICE_FISH: readonly FishDef[] = [
  { id: 'capelin', name: '열빙어', emoji: '', spots: ['ice'], seasons: ['winter'], time: 'any', sky: 'any', weight: 45, sell: 240, cm: [12, 20], windowMs: 1_000, note: '알을 가득 품고 얼음 밑을 떼 지어 다녀요. 구우면 고소해요.' },
  { id: 'icecrucian', name: '얼음 붕어', emoji: '', spots: ['ice'], seasons: ['winter'], time: 'day', sky: 'any', weight: 30, sell: 330, cm: [12, 28], windowMs: 1_000, note: '얼음 밑 바닥에서 겨울잠을 자다 깬 듯 느릿느릿 미끼를 물어요. 등이 서리처럼 희끗해요.' },
  { id: 'wintertrout', name: '겨울 송어', emoji: '', spots: ['ice'], seasons: ['winter'], time: 'any', sky: 'any', weight: 18, sell: 980, cm: [30, 65], windowMs: 800, note: '겨울이 되면 등이 짙어지는 송어. 얼음 아래에서도 힘이 넘쳐요.' },
  { id: 'arcticchar', name: '곤들매기', emoji: '', spots: ['ice'], seasons: ['winter'], time: 'any', sky: 'any', weight: 12, sell: 1_200, cm: [25, 60], windowMs: 750, note: '배가 노을처럼 붉게 물드는 찬물의 귀한 손님.' },
  { id: 'burbot', name: '모오캐', emoji: '', spots: ['ice'], seasons: ['winter'], time: 'night', sky: 'any', weight: 8, sell: 1_650, cm: [30, 80], windowMs: 700, note: '민물에 사는 단 하나의 대구 친척. 한겨울 밤에만 얼음 밑을 어슬렁거려요.' },
  { id: 'icepike', name: '강꼬치고기', emoji: '', spots: ['ice'], seasons: ['winter'], time: 'day', sky: 'any', weight: 6, sell: 2_100, cm: [50, 110], windowMs: 650, note: '길쭉한 주둥이에 이빨이 가득. 얼음 구멍 아래로 번개처럼 덮쳐요.' },
  // 전설
  { id: 'icekingsalmon', name: '얼음 왕연어', emoji: '', spots: ['ice'], seasons: [], time: 'any', sky: 'any', weight: 1, sell: 9_600, cm: [90, 150], windowMs: 450, note: '눈 내리는 겨울 새벽, 얼음 밑에서 은빛 왕관을 쓴 연어가 구멍을 올려다본대요.' },
];

export const ICE_PROFILE: Readonly<Record<string, FishProfile>> = {
  capelin: { behaviour: 'calm', difficulty: 18 },
  icecrucian: { behaviour: 'calm', difficulty: 22 },
  wintertrout: { behaviour: 'dart', difficulty: 46 },
  arcticchar: { behaviour: 'mixed', difficulty: 52 },
  burbot: { behaviour: 'sink', difficulty: 64 },
  icepike: { behaviour: 'dart', difficulty: 70 },
  icekingsalmon: { behaviour: 'mixed', difficulty: 90, hours: [4, 9], season: 'winter', weather: ['snow', 'cloudy'], legend: { level: 6, rod: 3 } },
};

/** Body builds for catch-card grams (long fish are light). */
export const ICE_BUILD: Readonly<Record<string, number>> = { capelin: 0.7, burbot: 0.75, icepike: 0.6, icecrucian: 1.25, icekingsalmon: 0.9 };

// ---------------------------------------------------------------- the chisel
/** 얼음 끌: bought at the village 대장간 (오른), kept (not used up). */
export const ICE_CHISEL = 'ice-chisel';
export const ICE_CHISEL_PRICE = 3_000;
export const ICE_TOOL_ITEMS: readonly ItemDef[] = [
  { id: ICE_CHISEL, name: '얼음 끌', emoji: '', cat: 'tool', kind: 'tool', sell: 0, note: '겨울에 언 호수·연못에 낚시 구멍을 뚫어요. 닳지 않아요.' },
];
