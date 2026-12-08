// 어종 묶음 등록 (낚시 대확장 FX1, handover/design/design-fishing-expansion-2026-12.md §9).
//
// New fish arrive in their own data file (lounge-fish-data-<name>.ts), and
// that file is registered here with one line in FISH_PACKS. The shared
// catalogs then pick it up without being edited:
//   - lounge-items.ts FISH            ← pack.fish   (after the base and upgrade fish)
//   - lounge-fish-data.ts FISH_PROFILE ← pack.profile
//   - lounge-fish-engine.ts BUILD     ← pack.build  (grams on catch cards)
//   - fishAvailable / the 수첩         ← pack.gate   (rod tier / bait on the hook)
//   - lounge-items.ts DISHES          ← pack.dishes (after every older dish)
//
// A data file must import types only (lounge-items and lounge-fish-data
// import this registry at load). A new place (얼음 구멍, 열대 바다, 지하호수)
// still needs its Spot id in lounge-items.ts SPOT_INFO and a stand where the
// server checks the line (lounge-fish-reach.ts); a pack only adds the fish.
import type { DishDef, FishDef } from './lounge-items.ts';
import type { BaitId, FishProfile } from './lounge-fish-data.ts';
// 민물 어종 확장 (its dishes stay inside FISH_DISHES, where they always were listed).
import { FISH_GATE, FRESH_BUILD, FRESH_FISH, FRESH_PROFILE } from './lounge-fish-data-fresh.ts';
// 먼바다 낚싯배 · 바다 어종 대량 추가.
import { SEA_BUILD, SEA_DISHES, SEA_FISH, SEA_PROFILE } from './lounge-fish-sea-data.ts';
// FX3 협동 대물: eight boss fish (no spots: only a boss round hooks one).
import { BOSS_BUILD, BOSS_FISH, BOSS_PROFILE } from './lounge-fish-boss-data.ts';
// FX5: 얼음 구멍 (D1) and 유성우 밤 (D5) fish.
import { ICE_BUILD, ICE_FISH, ICE_PROFILE } from './lounge-fish-data-ice.ts';
import { EVENT_BUILD, EVENT_FISH, EVENT_GATE, EVENT_PROFILE, type FishEventId } from './lounge-fish-data-event.ts';
// FX6: 태풍 돛새치 (the second event legend).
import { LEGEND_EVENT_BUILD, LEGEND_EVENT_FISH, LEGEND_EVENT_GATE, LEGEND_EVENT_PROFILE } from './lounge-fish-data-legend.ts';
// FX7: 여섯섬 열대 바다 (D2) and 광산 지하호수 (D4).
import { TROPIC_BUILD, TROPIC_FISH, TROPIC_GATE, TROPIC_PROFILE } from './lounge-fish-data-tropic.ts';
import { CAVE_BUILD, CAVE_FISH, CAVE_PROFILE } from './lounge-fish-data-cave.ts';

/**
 * Extra conditions on a fish: a minimum rod tier and/or one bait on the hook;
 * `event`: bites only while that fishing event is on (FX5, lounge-fish-events.ts),
 * in any season.
 */
export type PackGate = { rod?: number; bait?: BaitId; event?: FishEventId };
export type FishPack = {
  /** Short id for tests and reports ('fresh', 'sea', 'ice', …). */
  id: string;
  fish: readonly FishDef[];
  /** Fight profiles of the pack's rod fish (missing ids fall back to profileOf's rarity default). */
  profile?: Readonly<Record<string, FishProfile>>;
  /** Body builds (g per cm³ ×1e-3) for the grams on catch cards; 1 when missing. */
  build?: Readonly<Record<string, number>>;
  gate?: Readonly<Record<string, PackGate>>;
  dishes?: readonly DishDef[];
};

/** Register a new data file here (order = catalog order). */
export const FISH_PACKS: readonly FishPack[] = [
  { id: 'fresh', fish: FRESH_FISH, profile: FRESH_PROFILE, build: FRESH_BUILD, gate: FISH_GATE },
  { id: 'sea', fish: SEA_FISH, profile: SEA_PROFILE, build: SEA_BUILD, dishes: SEA_DISHES },
  { id: 'boss', fish: BOSS_FISH, profile: BOSS_PROFILE, build: BOSS_BUILD },
  { id: 'ice', fish: ICE_FISH, profile: ICE_PROFILE, build: ICE_BUILD },
  { id: 'event', fish: EVENT_FISH, profile: EVENT_PROFILE, build: EVENT_BUILD, gate: EVENT_GATE },
  { id: 'legend', fish: LEGEND_EVENT_FISH, profile: LEGEND_EVENT_PROFILE, build: LEGEND_EVENT_BUILD, gate: LEGEND_EVENT_GATE },
  { id: 'tropic', fish: TROPIC_FISH, profile: TROPIC_PROFILE, build: TROPIC_BUILD, gate: TROPIC_GATE },
  { id: 'cave', fish: CAVE_FISH, profile: CAVE_PROFILE, build: CAVE_BUILD },
];

export const PACK_FISH: readonly FishDef[] = FISH_PACKS.flatMap((p) => p.fish);
export const PACK_PROFILE: Readonly<Record<string, FishProfile>> = Object.assign({}, ...FISH_PACKS.map((p) => p.profile ?? {}));
export const PACK_BUILD: Readonly<Record<string, number>> = Object.assign({}, ...FISH_PACKS.map((p) => p.build ?? {}));
export const PACK_GATE: Readonly<Record<string, PackGate>> = Object.assign({}, ...FISH_PACKS.map((p) => p.gate ?? {}));
export const PACK_DISHES: readonly DishDef[] = FISH_PACKS.flatMap((p) => p.dishes ?? []);

/**
 * Whether a fish's gate lets this cast through. `rod` undefined lets any rod
 * through; `bait` undefined skips the bait check (the spot card shows what
 * could bite), null means a cast with no bait. An event fish needs its event
 * in `events` (none given: not on).
 */
export function packGateOk(id: string, rod?: number, bait?: BaitId | null, events?: readonly string[]) {
  const g = Object.hasOwn(PACK_GATE, id) ? PACK_GATE[id] : undefined;
  if (!g) return true;
  if (g.rod && rod !== undefined && rod < g.rod) return false;
  if (g.bait && bait !== undefined && bait !== g.bait) return false;
  if (g.event && !events?.includes(g.event)) return false;
  return true;
}
/** The event an event fish waits for (it then bites in any season). */
export const packEvent = (id: string): FishEventId | undefined => (Object.hasOwn(PACK_GATE, id) ? PACK_GATE[id].event : undefined);
