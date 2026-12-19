import type { Surface } from './lounge-footsteps.ts';
import {
  VILLAGE_BEACH,
  VILLAGE_BOARDWALK,
  VILLAGE_HARBOR,
  VILLAGE_LAKE,
  VILLAGE_PATHS,
  VILLAGE_PIER,
  VILLAGE_RIVER,
  VILLAGE_ROCKS,
  VILLAGE_TERRACE,
  type VillagePoint,
} from './lounge-village-layout.ts';

/** Includes the ramps the walker climbs on either bank. */
export function onVillageBridge({ x, z }: VillagePoint): boolean {
  return z > VILLAGE_RIVER.minZ - 0.7 && z < VILLAGE_RIVER.maxZ + 0.7 &&
    VILLAGE_RIVER.bridges.some((b) => Math.abs(x - b.x) < b.halfWidth);
}

/** Shared by the paving renderer and the sound at intersections. */
export const pavedVillageRoad = (width: number) => width > 1.6;

/** Sample on heel strikes. Raised decks take precedence over the roads below them. */
export function villageSurface(p: VillagePoint): Surface {
  const { x, z } = p;
  if (onVillageBridge(p)) return 'planks';
  const boardwalk = VILLAGE_BOARDWALK;
  if (x >= boardwalk.x1 && x <= boardwalk.x2 && Math.abs(z - boardwalk.z) <= 0.85) return 'planks';
  const lakeEdge = VILLAGE_LAKE.x - VILLAGE_LAKE.radius;
  if (x >= lakeEdge - 0.6 && x <= lakeEdge + 2.6 && Math.abs(z - VILLAGE_LAKE.dockZ) <= 0.65) return 'planks';
  if (x >= VILLAGE_PIER.x - 1.2 && Math.abs(z - VILLAGE_PIER.z) <= VILLAGE_PIER.width / 2) return 'planks';
  if (z >= VILLAGE_HARBOR.z - 0.46 && Math.abs(x - VILLAGE_HARBOR.x) <= VILLAGE_HARBOR.width / 2) return 'planks';
  if (Math.hypot(x - VILLAGE_ROCKS.x, z - VILLAGE_ROCKS.z) <= VILLAGE_ROCKS.radius + 1) return 'gravel';
  if (z >= VILLAGE_BEACH.z0) return 'sand';
  const terrace = VILLAGE_TERRACE;
  if (Math.abs(x - terrace.x) <= terrace.width / 2 && Math.abs(z - terrace.z) <= terrace.depth / 2) return 'wood';

  // Wide paths use the stone insets in buildVillageWorld. At a junction
  // the stones remain visible over a narrower earth lane.
  let surface: Surface = 'grass';
  for (const [x0, z0, x1, z1, width] of VILLAGE_PATHS) {
    const r = width / 2;
    if (x < Math.min(x0, x1) - r || x > Math.max(x0, x1) + r ||
        z < Math.min(z0, z1) - r || z > Math.max(z0, z1) + r) continue;
    const dx = x1 - x0, dz = z1 - z0;
    const t = Math.min(1, Math.max(0, ((x - x0) * dx + (z - z0) * dz) / (dx * dx + dz * dz)));
    if (Math.hypot(x - x0 - t * dx, z - z0 - t * dz) > r) continue;
    if (pavedVillageRoad(width)) return 'stone';
    surface = 'dirt';
  }
  return surface;
}
