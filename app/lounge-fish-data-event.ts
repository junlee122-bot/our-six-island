// 날씨 사건 어종 (낚시 대확장 FX5 · D5, design-fishing-expansion-2026-12.md §5).
// Two 별빛 fish and the 유성우 밤 legend bite only while the meteor shower
// is on (lounge-fish-events.ts: one real night a month). The gate's `event`
// keeps them off every other cast and off the quiet-water visitors.
// The second event legend (design: 2) is FX6's. Pure data, types only.
import type { FishDef } from './lounge-items.ts';
import type { FishProfile } from './lounge-fish-data.ts';

/** Fishing events (lounge-fish-events.ts) a fish can be gated on. */
export type FishEventId = 'meteor' | /** FX6: the night after a storm (lounge-fish-data-legend.ts). */ 'afterstorm';
export const FISH_EVENT_NAME: Readonly<Record<FishEventId, string>> = { meteor: '유성우 밤', afterstorm: '태풍이 지난 밤' };

/**
 * Event fish. They keep `seasons: []` (like the new-flow legends) so the legacy
 * cast and the village prompt never list them; the event gate opens them in
 * any season (lounge-fish-packs packEvent). Weights stay under 10 so no
 * quiet-water fallback picks one up either.
 */
export const EVENT_FISH: readonly FishDef[] = [
  { id: 'starminnow', name: '별빛 피라미', emoji: '', spots: ['river', 'rapids', 'bridge', 'pond', 'lake', 'ice'], seasons: [], time: 'night', sky: 'any', weight: 8, sell: 1_300, cm: [8, 16], windowMs: 750, note: '유성우가 쏟아지는 밤, 별똥이 떨어진 물에서 비늘마다 별빛이 반짝여요.' },
  { id: 'starsaury', name: '별빛 꽁치', emoji: '', spots: ['sea', 'rocks', 'harbor'], seasons: [], time: 'night', sky: 'any', weight: 7, sell: 1_250, cm: [25, 40], windowMs: 700, note: '유성우 밤에 바다 위로 은하수처럼 길게 줄지어 올라와요.' },
  // 전설
  { id: 'cometray', name: '꼬리별 가오리', emoji: '', spots: ['sea'], seasons: [], time: 'night', sky: 'dry', weight: 1, sell: 10_000, cm: [100, 180], windowMs: 450, note: '유성우가 가장 짙은 한밤, 꼬리별처럼 빛나는 꼬리를 끌고 데크 아래를 지나가요.' },
];

export const EVENT_PROFILE: Readonly<Record<string, FishProfile>> = {
  starminnow: { behaviour: 'dart', difficulty: 58 },
  starsaury: { behaviour: 'float', difficulty: 62 },
  // Any season: the meteor night is the season (EVENT_GATE).
  cometray: { behaviour: 'float', difficulty: 91, hours: [22, 3], legend: { level: 7, rod: 3 } },
};

/** Every event fish and the event it waits for. */
export const EVENT_GATE: Readonly<Record<string, { event: FishEventId }>> = {
  starminnow: { event: 'meteor' },
  starsaury: { event: 'meteor' },
  cometray: { event: 'meteor' },
};

export const EVENT_BUILD: Readonly<Record<string, number>> = { starsaury: 0.45, cometray: 0.35 };
