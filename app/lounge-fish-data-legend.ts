// 전설 사냥의 사건 전설 (낚시 대확장 FX6 · A3, D5의 두 번째 사건 전설,
// design-fishing-expansion-2026-12.md §2 A3, §5 D5). 태풍 돛새치 comes up
// only on the night after a storm (lounge-fish-events.ts afterStormNight),
// at the 바닷가 and 갯바위, in any season. Like every legend it bites only
// in the 결전 stage of its 소문 사슬 (lounge-fish-legend.ts). Pure data, types only.
import type { FishDef } from './lounge-items.ts';
import type { FishProfile } from './lounge-fish-data.ts';
import type { PackGate } from './lounge-fish-packs.ts';

export const LEGEND_EVENT_FISH: readonly FishDef[] = [
  { id: 'stormsail', name: '태풍 돛새치', emoji: '', spots: ['sea', 'rocks'], seasons: [], time: 'night', sky: 'any', weight: 1, sell: 10_200, cm: [150, 260], windowMs: 450, note: '태풍이 지나간 밤, 뒤집힌 바다를 가르며 번개 같은 돛지느러미를 세우고 올라와요.' },
];
export const LEGEND_EVENT_PROFILE: Readonly<Record<string, FishProfile>> = {
  stormsail: { behaviour: 'dart', difficulty: 93, hours: [20, 4], legend: { level: 7, rod: 3 } },
};
export const LEGEND_EVENT_GATE: Readonly<Record<string, PackGate>> = { stormsail: { event: 'afterstorm' } };
export const LEGEND_EVENT_BUILD: Readonly<Record<string, number>> = { stormsail: 0.3 };
