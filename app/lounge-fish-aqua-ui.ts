// 보여 주는 수집 (낚시 대확장 FX4) — screen helpers, no React: which fish
// swim in which aquarium of a room, which 어탁 hangs on which wall piece, the
// swimming paths (deterministic per fish, so a friend sees the same tank) and
// the museum 수족관관's region and season progress. Rules live in
// lounge-fish-aqua.ts; this module only reads the view.
import { FISH, FISH_BY_ID, type Spot } from './lounge-items.ts';
import { AQUA_SLOTS, GYOTAKU, TROPHY_BOSS, isAquaRef, isTakuRef } from './lounge-fish-aqua-data.ts';
import { BOSS_FISH } from './lounge-fish-boss-data.ts';
import { EVENT_FISH } from './lounge-fish-data-event.ts';
import { POT_SEA } from './lounge-fish-data.ts';
import type { AquaFishView, TakuView } from './lounge-fish-aqua.ts';

type Placed = { id: string; ref: string };

/**
 * Tank fish split over the aquariums standing in the room (room order, each
 * aquarium its own slots). Fish beyond the placed slots stay listed in the
 * panel but swim nowhere.
 */
export function aquaFishPerItem(items: readonly Placed[], tank: readonly AquaFishView[]): Map<string, AquaFishView[]> {
  const out = new Map<string, AquaFishView[]>();
  let i = 0;
  for (const it of items) {
    if (!isAquaRef(it.ref)) continue;
    const n = AQUA_SLOTS[it.ref];
    out.set(it.id, tank.slice(i, i + n));
    i += n;
  }
  return out;
}
/** Slots of the aquariums placed in the room (the rest are owned but stored). */
export const aquaPlacedSlots = (items: readonly Placed[]) => items.reduce((s, it) => s + (isAquaRef(it.ref) ? AQUA_SLOTS[it.ref] : 0), 0);

/** 어탁 / 대물 트로피 records over the wall pieces of that kind (room order). */
export function takuPerItem(items: readonly Placed[], taku: readonly TakuView[]): Map<string, TakuView> {
  const out = new Map<string, TakuView>();
  const lists = { [GYOTAKU]: taku.filter((t) => t.kind === 'gyotaku'), [TROPHY_BOSS]: taku.filter((t) => t.kind === 'boss') };
  const at = { [GYOTAKU]: 0, [TROPHY_BOSS]: 0 };
  for (const it of items) {
    if (!isTakuRef(it.ref)) continue;
    const t = lists[it.ref][at[it.ref]++];
    if (t) out.set(it.id, t);
  }
  return out;
}

const hash = (s: string) => {
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619);
  return h >>> 0;
};
/** One fish's swim: band (0..1 of the water height), lap seconds, start offset, size (share of the water height) and bob seconds. */
export type SwimPath = { y: number; dur: number; delay: number; size: number; left: boolean; bob: number };
export function swimPath(id: string, cm: number, i: number, n: number): SwimPath {
  const h = hash(id);
  const band = n > 1 ? (i + 0.5) / n : 0.5;
  // Bigger fish swim slower and look bigger (clamped: a 1cm 송사리 still shows).
  const big = Math.min(1, Math.max(0, (cm || 20) / 120));
  return {
    y: Math.min(0.8, Math.max(0.15, band + (((h >>> 4) % 21) - 10) / 100)),
    dur: Math.round(9 + big * 8 + ((h >>> 9) % 7)),
    delay: -((h >>> 13) % 17),
    size: 0.3 + big * 0.2,
    left: (h & 1) === 1,
    bob: 2 + ((h >>> 17) % 3),
  };
}

// ---------------------------------------------------------------- museum 수족관관
export type AquaRegion = 'fresh' | 'sea' | 'offshore' | 'ice' | 'event';
export const AQUA_REGION_NAME: Readonly<Record<AquaRegion, string>> = { fresh: '민물', sea: '바다', offshore: '먼바다', ice: '얼음', event: '사건' };
export const AQUA_REGIONS: readonly AquaRegion[] = ['fresh', 'sea', 'offshore', 'ice', 'event'];
const SEA: readonly Spot[] = ['sea', 'rocks', 'harbor', 'breakwater', 'pier'];
const EVENT_IDS = new Set([...EVENT_FISH, ...BOSS_FISH].map((f) => f.id));
const POT_SEA_IDS = new Set<string>(POT_SEA);
/** Where a fish belongs in the hall: 사건 (유성우·협동 대물), then its shore water (바다 / 민물), else 먼바다 or 얼음 only. */
export function fishRegion(id: string): AquaRegion {
  const f = FISH_BY_ID[id];
  if (EVENT_IDS.has(id)) return 'event';
  if (!f) return 'fresh';
  // A fish of the ordinary waters stays there even when it also bites through the ice or out at sea.
  const shore = f.spots.filter((s) => s !== 'ice' && s !== 'offshore');
  if (!shore.length && f.spots.includes('offshore')) return 'offshore';
  if (!shore.length && f.spots.includes('ice')) return 'ice';
  if (shore.some((s) => SEA.includes(s)) || POT_SEA_IDS.has(id)) return 'sea';
  return 'fresh';
}
export type AquaSeason = 'spring' | 'summer' | 'autumn' | 'winter';
export const AQUA_SEASONS: readonly AquaSeason[] = ['spring', 'summer', 'autumn', 'winter'];
export const AQUA_SEASON_NAME: Readonly<Record<AquaSeason, string>> = { spring: '봄', summer: '여름', autumn: '가을', winter: '겨울' };
export type AquaProgress = { done: number; total: number; ids: string[] };
/** Donated fish by region and by season (a fish of every season counts in each; legends without a listed season in none). */
export function museumAquaProgress(donated: (id: string) => boolean) {
  const region = Object.fromEntries(AQUA_REGIONS.map((r) => [r, { done: 0, total: 0, ids: [] as string[] }])) as Record<AquaRegion, AquaProgress>;
  const season = Object.fromEntries(AQUA_SEASONS.map((s) => [s, { done: 0, total: 0, ids: [] as string[] }])) as Record<AquaSeason, AquaProgress>;
  for (const f of FISH) {
    const r = region[fishRegion(f.id)];
    r.total++;
    r.ids.push(f.id);
    if (donated(f.id)) r.done++;
    for (const s of f.seasons as readonly AquaSeason[]) {
      const x = season[s];
      if (!x) continue;
      x.total++;
      x.ids.push(f.id);
      if (donated(f.id)) x.done++;
    }
  }
  return { region, season };
}

/** "12월 7일" in the island's time (KST). */
export function aquaDate(at: number) {
  const d = new Date(at + 9 * 3_600_000);
  return `${d.getUTCFullYear()}년 ${d.getUTCMonth() + 1}월 ${d.getUTCDate()}일`;
}
export const TAKU_WHY: Readonly<Record<TakuView['why'], string>> = { record: '마을 기록', legend: '전설', boss: '협동 대물' };
