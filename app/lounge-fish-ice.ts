// 얼음낚시 자리 (낚시 대확장 FX5 · D1, design-fishing-expansion-2026-12.md §5).
// In winter the village 호수 and 연못 freeze. Their open-water spots ('lake',
// 'pond') take no casts then; instead there are ICE_HOLES on the ice by the
// shore. A friend with the 얼음 끌 cuts a hole (it stays open for the KST day,
// for everyone), and the ice-hole spot ('ice') can be fished from beside an
// open hole. Pure geometry and the freeze rule; the state lives in
// lounge-fish-season.ts.
import { VILLAGE_LAKE, VILLAGE_POND, villageCanWalk, type VillagePoint } from './lounge-village-layout.ts';
import { seasonOfDay } from './lounge-calendar.ts';
import { fishFestOnDay, FISH_FEST_BY_KIND } from './lounge-fish-festival.ts';

export type IceWater = 'lake' | 'pond';
export type IceHole = {
  id: string;
  name: string;
  water: IceWater;
  /** The hole on the ice (village world units). */
  point: VillagePoint;
  /** A walkable shore point beside it (where you stand). */
  stand: VillagePoint;
};
/** How far from a hole you can fish or cut it (client; the server adds CAST_SLACK). */
export const ICE_REACH = 2;

function shoreNear(p: VillagePoint): VillagePoint {
  if (villageCanWalk(p)) return { x: Math.round(p.x * 100) / 100, z: Math.round(p.z * 100) / 100 };
  for (let r = 0.2; r <= 2; r += 0.2)
    for (let a = 0; a < 12; a++) {
      const q = { x: Math.round((p.x + Math.cos((a / 12) * Math.PI * 2) * r) * 100) / 100, z: Math.round((p.z + Math.sin((a / 12) * Math.PI * 2) * r) * 100) / 100 };
      if (villageCanWalk(q)) return q;
    }
  return p;
}
function holeAt(id: string, name: string, water: IceWater, deg: number): IceHole {
  const w = water === 'lake' ? VILLAGE_LAKE : VILLAGE_POND,
    a = (deg * Math.PI) / 180,
    inside = w.radius - (water === 'lake' ? 1.1 : 0.9);
  const point = { x: Math.round((w.x + Math.cos(a) * inside) * 100) / 100, z: Math.round((w.z + Math.sin(a) * inside) * 100) / 100 };
  const stand = shoreNear({ x: w.x + Math.cos(a) * (w.radius + 0.6), z: w.z + Math.sin(a) * (w.radius + 0.6) });
  return { id, name, water, point, stand };
}
/**
 * The holes: three on the lake's west shore beside the 선착장 (8 friends fit at
 * the 빙어 축제) and one on the pond's south edge, by its usual stand.
 */
export const ICE_HOLES: readonly IceHole[] = [
  // Clear of the 선착장 deck (west, 180°) so every hole shows from above.
  holeAt('lake-1', '호수 얼음 구멍 1', 'lake', 150),
  holeAt('lake-2', '호수 얼음 구멍 2', 'lake', 120),
  holeAt('lake-3', '호수 얼음 구멍 3', 'lake', 212),
  holeAt('pond', '연못 얼음 구멍', 'pond', 90),
];
export const ICE_HOLE_BY_ID: Readonly<Record<string, IceHole>> = Object.fromEntries(ICE_HOLES.map((h) => [h.id, h]));
export const isIceHole = (id: unknown): id is string => typeof id === 'string' && Object.hasOwn(ICE_HOLE_BY_ID, id);

/** The village waters are frozen on KST day `day`: game winter, or an ice festival day. */
export const iceFrozen = (day: number) => {
  if (seasonOfDay(day) === 'winter') return true;
  const fest = fishFestOnDay(day);
  return !!fest && FISH_FEST_BY_KIND[fest.kind].spots.includes('ice');
};
/** The nearest hole and how far `p` stands from its edge of reach (0 inside ICE_REACH). */
export function nearestIceHole(p: VillagePoint): { hole: IceHole; distance: number } {
  let best = { hole: ICE_HOLES[0], distance: Infinity };
  for (const hole of ICE_HOLES) {
    const d = Math.max(0, Math.hypot(p.x - hole.point.x, p.z - hole.point.z) - ICE_REACH);
    if (d < best.distance) best = { hole, distance: d };
  }
  return best;
}
/** Whether a spot's water is frozen over (no open-water casts there). */
export const frozenSpot = (spot: string, day: number) => (spot === 'pond' || spot === 'lake') && iceFrozen(day);
