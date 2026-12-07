// 물가 위치 확인 (낚시 대확장 FX1, design-fishing-expansion-2026-12.md §7-2):
// the server checks that a cast starts where the line can reach the water,
// like 먼바다 already does (deck only). Pure geometry, no three.js.
//
//   - hub spots ('river', 'pond', …): in the village, within FISH_REACH of that
//     water (lounge-village-spots.ts) or of its FISH_STAND;
//   - 항구 구역 ('breakwater', 'pier'): in the harbor, at one of its stands
//     (lounge-harbor-layout.ts HARBOR_SPOTS);
//   - 'offshore': on the boat's deck (the fishing engine checks the voyage).
//
// The server knows the last position the client sent, which can trail the
// screen by a walking sample (moves go out every 180 ms and are batched for
// up to 500 ms; the client sends the final sample ahead of a cast), so every
// reach gets CAST_SLACK on top. A new place (얼음 구멍, 열대 바다, 지하호수)
// adds its Spot id and its stands here.
import type { Spot, VillageSpot } from './lounge-items.ts';
import { FISH_REACH, FISH_STAND, fishSpotDistances } from './lounge-village-spots.ts';
import { VILLAGE_RAPIDS, VILLAGE_RIVER, villageFromNetwork, type VillagePoint } from './lounge-village-layout.ts';
import { HARBOR_SPOTS } from './lounge-harbor-layout.ts';
import { regionFromNetwork } from './lounge-areas.ts';
import { nearestIceHole } from './lounge-fish-ice.ts';
// FX7: the 지하호수 stand (the floor is the fishing engine's check) and the harbor drift points.
import { caveLakeDistance } from './lounge-fish-data-cave.ts';
import { DRIFT_POINTS, DRIFT_REACH } from './lounge-fish-data-drift.ts';

/** Extra world units on every reach for the movement delay. */
export const CAST_SLACK = 2.5;
export const CAST_REJECT = '물가에 가까이 가서 던져 주세요.';
const VILLAGE: readonly string[] = ['river', 'pond', 'sea', 'rapids', 'falls', 'lake', 'rocks', 'harbor', 'bridge'] satisfies readonly VillageSpot[];
const HARBOR: readonly string[] = ['breakwater', 'pier'];

/** Which area a spot is fished from (null: a spot this module does not place). */
export function castArea(spot: Spot): 'village' | 'harbor' | 'offshore' | 'mine' | null {
  if (VILLAGE.includes(spot) || spot === 'ice') return 'village';
  if (HARBOR.includes(spot)) return 'harbor';
  // FX7: 여섯섬 바다 is fished from the ferry's deck (the 먼바다 deck scene), the 지하호수 in the mine.
  if (spot === 'cave') return 'mine';
  return spot === 'offshore' || spot === 'tropic' ? 'offshore' : null;
}

/**
 * How far `p` (village world units) is from casting at a hub spot. The river
 * and the rapids are one bank split at VILLAGE_RAPIDS.x1 and a bridge deck is
 * measured from its rails, so a position a step behind (or a step past the
 * split) still counts within CAST_SLACK.
 */
export function villageCastDistance(spot: VillageSpot, p: VillagePoint): number {
  const stand = FISH_STAND[spot],
    fromStand = Math.max(0, Math.hypot(p.x - stand.x, p.z - stand.z) - FISH_REACH);
  const bank = Math.max(0, VILLAGE_RIVER.minZ - p.z, p.z - VILLAGE_RIVER.maxZ);
  let water: number;
  if (spot === 'river') water = Math.max(bank, VILLAGE_RAPIDS.x1 - p.x);
  else if (spot === 'rapids') water = Math.max(bank, p.x - VILLAGE_RAPIDS.x1);
  else if (spot === 'bridge')
    water = Math.min(
      ...VILLAGE_RIVER.bridges.map((b) => Math.max(0, Math.abs(p.x - b.x) - b.halfWidth, VILLAGE_RIVER.minZ - 0.3 - p.z, p.z - VILLAGE_RIVER.maxZ - 0.3)),
    );
  else water = fishSpotDistances(p).find((d) => d.spot === spot)?.distance ?? Infinity;
  return Math.min(fromStand, Math.max(0, water - FISH_REACH));
}

/** How far a harbor point is from the nearest stand of that spot (0 inside its reach). */
export function harborCastDistance(spot: Spot, p: { x: number; z: number }): number {
  let best = Infinity;
  for (const s of HARBOR_SPOTS) if (s.spot === spot) best = Math.min(best, Math.max(0, Math.hypot(p.x - s.stand.x, p.z - s.stand.z) - s.reach));
  return best;
}

/**
 * Whether a friend standing at network point `net` in `area` may cast at
 * `spot` (the cloud engine's check; the client's own reach is stricter).
 */
export function castReachOk(spot: Spot, area: string, net: { x: number; y: number }): boolean {
  const where = castArea(spot);
  if (!where || area !== where) return false;
  if (where === 'offshore') return true;
  if (!Number.isFinite(net.x) || !Number.isFinite(net.y)) return false;
  // FX5 얼음 구멍: beside one of the holes (which one is open is the fishing engine's check).
  if (spot === 'ice') return nearestIceHole(villageFromNetwork(net)).distance <= CAST_SLACK;
  if (where === 'mine') return caveLakeDistance(regionFromNetwork('mine', net)) <= CAST_SLACK;
  if (where === 'village') return villageCastDistance(spot as VillageSpot, villageFromNetwork(net)) <= CAST_SLACK;
  return harborCastDistance(spot, regionFromNetwork('harbor', net)) <= CAST_SLACK;
}

/**
 * FX5: the ice hole a friend at network point `net` in `area` stands by
 * (within ICE_REACH + CAST_SLACK), or null. The cloud engine stamps it on
 * 얼음 구멍 casts and 구멍 뚫기 so the client never names the hole.
 */
export function iceHoleAt(area: string, net: { x: number; y: number }): string | null {
  if (area !== 'village' || !Number.isFinite(net.x) || !Number.isFinite(net.y)) return null;
  const near = nearestIceHole(villageFromNetwork(net));
  return near.distance <= CAST_SLACK ? near.hole.id : null;
}

/**
 * FX7: the drift point a friend at network point `net` in `area` stands by
 * (within DRIFT_REACH + CAST_SLACK), or null. The cloud engine stamps it on
 * 표류물 줍기 so the client never names the point.
 */
export function driftPointAt(area: string, net: { x: number; y: number }): string | null {
  if (area !== 'harbor' || !Number.isFinite(net.x) || !Number.isFinite(net.y)) return null;
  const p = regionFromNetwork('harbor', net);
  let best: { id: string; d: number } | null = null;
  for (const d of DRIFT_POINTS) {
    const dist = Math.hypot(p.x - d.x, p.z - d.z);
    if (dist <= DRIFT_REACH + CAST_SLACK && (!best || dist < best.d)) best = { id: d.id, d: dist };
  }
  return best?.id ?? null;
}
