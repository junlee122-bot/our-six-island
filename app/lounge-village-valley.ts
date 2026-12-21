// VILL-2 valley set in the village (three.js): the kArchive yard props (pump,
// gate, 장독대, firewood, crate, shed, scarecrow), the fishing-spot props, the
// nature filler, the stone-wall alley, pavers and the 팔각정. Placement and
// colliders: VILLAGE_VALLEY_PROPS in lounge-village-layout.ts; sources:
// public/models/village/valley/assets.json.
//
// Stream whole GLBs, not individual trees. All placements of a kind use its
// single texture and instanced geometry. Camera motion changes which kinds
// are resident without changing any collider, path or interaction.
import * as THREE from 'three';
import { VALLEY_MODELS } from './lounge-model-assets.ts';
import { VIEW_DIR } from './lounge-village-camera.ts';
import { trackVillageInstances } from './lounge-village-instances.ts';
import {
  VALLEY_CHAIR_OFFSET,
  VALLEY_MODEL_SIZE,
  VILLAGE_VALLEY_PROPS,
  type ValleyModelKey,
  type ValleyProp,
  type ValleyZone,
  type VillagePoint,
} from './lounge-village-layout.ts';
import { FISH_STAND, bobberPoint } from './lounge-village-spots.ts';
import type { Spot } from './lounge-items';
import type { Season } from './lounge-calendar';
import { villageFoliageTint } from './lounge-village-foliage.ts';

type Loader = (url: string) => Promise<THREE.Group>;
const GROUND_Y = 0.03;
// Growth nodes and the tavern use these exact sources. The world owns
// them for its whole lifetime. All other sources belong to this layer.
const SHARED = new Set<ValleyModelKey>(['shrub', 'graniteBoulder', 'firewood', 'hanjiLantern']);
const PREFETCH = 7;
const KEEP = 13;
const MAX_LOADS = 2;
const RELEASE_AFTER_MS = 2500;
const NO_JOBS: readonly Promise<void>[] = [];

/** Camp chairs beside the new stands and the pier, turned toward the water. */
const CHAIRS: ValleyProp[] = (['rapids', 'falls', 'lake', 'rocks', 'harbor', 'sea'] as const satisfies readonly Spot[]).map(
  (spot) => {
    const stand = FISH_STAND[spot],
      bob = bobberPoint(spot, stand);
    const x = stand.x + VALLEY_CHAIR_OFFSET.x,
      z = stand.z + VALLEY_CHAIR_OFFSET.z;
    return {
      model: 'campChair',
      x,
      z,
      s: 0.85,
      rot: Math.atan2(bob.x - x, bob.z - z),
      y: spot === 'harbor' || spot === 'sea' ? 0.3 : 0,
      zone: spot,
    };
  },
);
const ALL_PROPS: readonly ValleyProp[] = [...VILLAGE_VALLEY_PROPS.filter((p) => p.s !== 0), ...CHAIRS];

function matrixOf(p: ValleyProp) {
  const size = VALLEY_MODEL_SIZE[p.model];
  const s = typeof p.s === 'number' ? [p.s, p.s, p.s] : p.s;
  return new THREE.Matrix4().compose(
    new THREE.Vector3(p.x, GROUND_Y + (p.y ?? 0) - size.y0 * s[1], p.z),
    new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), p.rot ?? 0),
    new THREE.Vector3(s[0], s[1], s[2]),
  );
}
// World-space reach including the whole rotated footprint and the extra
// ground depth the camera sees at the top of a hut/tree. Measured once.
function extent(p: ValleyProp) {
  const size = VALLEY_MODEL_SIZE[p.model];
  const [sx, sy, sz] = typeof p.s === 'number' ? [p.s, p.s, p.s] : p.s;
  const radius = Math.hypot(size.w * sx, size.d * sz) / 2;
  const height = size.h * sy + Math.abs(p.y ?? 0) + GROUND_Y;
  return { x: p.x, z: p.z, dx: radius, dz: radius + height * VIEW_DIR.z / VIEW_DIR.y };
}

const PLACEMENTS = [...new Set(ALL_PROPS.map(p => p.model))].map(model => {
  const props = ALL_PROPS.filter(p => p.model === model);
  const zones = new Map<ValleyZone, ValleyProp[]>();
  for (const p of props) {
    if (!zones.has(p.zone)) zones.set(p.zone, []);
    zones.get(p.zone)!.push(p);
  }
  return { model, shared: SHARED.has(model), zones, bounds: props.map(extent) };
});

function instanced(scene: THREE.Object3D, source: THREE.Group, props: readonly ValleyProp[], name: string, shadows: boolean) {
  const group = new THREE.Group();
  group.name = name;
  source.updateMatrixWorld(true);
  const matrices = props.map(matrixOf);
  const tmp = new THREE.Matrix4();
  source.traverse(child => {
    const mesh = child as THREE.Mesh;
    if (!mesh.isMesh) return;
    const batch = new THREE.InstancedMesh(mesh.geometry, mesh.material, matrices.length);
    matrices.forEach((m, i) => batch.setMatrixAt(i, tmp.multiplyMatrices(m, mesh.matrixWorld)));
    batch.instanceMatrix.needsUpdate = true;
    batch.computeBoundingSphere();
    batch.castShadow = shadows;
    batch.receiveShadow = true;
    group.add(batch);
    trackVillageInstances(scene, batch);
  });
  return group;
}
function single(source: THREE.Group, p: ValleyProp, name: string) {
  const holder = new THREE.Group();
  holder.name = name;
  holder.add(source.clone(true));
  holder.applyMatrix4(matrixOf(p));
  holder.traverse((child) => {
    if ((child as THREE.Mesh).isMesh) child.castShadow = child.receiveShadow = true;
  });
  return holder;
}
/** Flat or tiny props do not cast shadows (saves shadow-map draw calls). */
const NO_SHADOW = new Set<ValleyModelKey>(['stonePaver', 'meadowGrass', 'onggi', 'produceCrate']);

export type ValleyUpdate = {
  /** Plots per friend (6 / 9 / 12). */
  plots: Record<number, number>;
  season?: Season | null;
};

// GLBs use a single baked color map. Count each texture once, including
// mipmaps. Dispose the source only after the last placement has detached.
function resources(source: THREE.Group) {
  const materials = new Set<THREE.MeshStandardMaterial>();
  const textures = new Set<THREE.Texture>();
  const geometries = new Set<THREE.BufferGeometry>();
  source.traverse(child => {
    const mesh = child as THREE.Mesh;
    if (!mesh.isMesh) return;
    geometries.add(mesh.geometry);
    for (const mat of Array.isArray(mesh.material) ? mesh.material : [mesh.material]) {
      materials.add(mat as THREE.MeshStandardMaterial);
      for (const value of Object.values(mat)) if (value instanceof THREE.Texture) textures.add(value);
    }
  });
  let bytes = 0;
  for (const t of textures) {
    const image = t.image as { width?: number; height?: number } | undefined;
    if (image?.width && image.height) bytes += (image.width * image.height * 4 * 4) / 3;
  }
  return {
    materials,
    bytes,
    dispose() {
      for (const g of geometries) g.dispose();
      for (const m of materials) m.dispose();
      for (const t of textures) {
        t.dispose();
        (t.image as ImageBitmap | undefined)?.close?.();
      }
    },
  };
}

type Resident = {
  group: THREE.Group;
  asset: ReturnType<typeof resources>;
  lanterns: THREE.MeshStandardMaterial[];
  gated: [THREE.Object3D, number, number][];
};

type Kind = (typeof PLACEMENTS)[number] & {
  distance: number;
  awayAt: number;
  pending: boolean;
  retryAt: number;
  resident?: Resident;
};

export class VillageValleyLayer {
  readonly root = new THREE.Group();
  private scene: THREE.Object3D;
  private sharedLoad?: Loader;
  private ownedLoad?: Loader;
  private placedOne?: (id: string) => void;
  private kinds: Kind[] = PLACEMENTS.map(item => ({
    ...item, distance: Infinity, awayAt: 0, pending: false, retryAt: 0,
  }));
  private releaseTimer?: ReturnType<typeof setTimeout>;
  private paused = false;
  private lastX = Infinity;
  private lastZ = Infinity;
  private lastW = 0;
  private lastD = 0;
  private plots: Record<number, number> = {};
  private night = 0;
  private season: Season | null = null;
  private bytes = 0;
  private count = 0;
  private cells = 0;
  private inFlight = 0;

  constructor(scene: THREE.Object3D) {
    this.scene = scene;
    this.root.name = 'village-valley';
    scene.add(this.root);
  }

  /** Start shared sources with the rest of the world. Only the dedicated
   * loader may return sources that are safe to evict and dispose. */
  loadAll(shared: Loader, placedOne: (id: string) => void, owned: Loader): Promise<void>[] {
    this.sharedLoad = shared;
    this.ownedLoad = owned;
    this.placedOne = placedOne;
    return this.kinds.filter(k => k.shared && !k.pending && !k.resident).map(k => this.start(k));
  }

  private async start(k: Kind) {
    const load = k.shared ? this.sharedLoad! : this.ownedLoad!;
    k.pending = true;
    this.inFlight++;
    try {
      const source = await load(VALLEY_MODELS[k.model]);
      k.retryAt = 0;
      const asset = resources(source);
      // A slow response after a teleport / exit must not resurrect an old
      // zone. If the player returned during the download, keep the result.
      if (!k.shared && (this.paused || k.distance > KEEP)) {
        asset.dispose();
        return;
      }
      this.mount(k, source, asset);
    } catch (error) {
      k.retryAt = performance.now() + 5000;
      throw error;
    } finally {
      k.pending = false;
      this.inFlight--;
    }
  }

  private mount(k: Kind, source: THREE.Group, asset: Resident['asset']) {
    const { model } = k;
    const live: Resident = { group: new THREE.Group(), asset, lanterns: [], gated: [] };
    for (const [zone, props] of k.zones) {
      const fixed = props.filter(p => !p.yard);
      if (fixed.length) live.group.add(instanced(this.scene, source, fixed, `valley-${zone}-${model}`, !NO_SHADOW.has(model)));
      for (const [i, p] of props.filter(p => p.yard).entries()) {
        const object = single(source, p, `valley-${model}-${p.yard!.actor}-${i}`);
        object.visible = (this.plots[p.yard!.actor] ?? 6) >= p.yard!.plots;
        live.gated.push([object, p.yard!.actor, p.yard!.plots]);
        live.group.add(object);
      }
    }
    if (model === 'hanjiLantern') {
      // Clone once per lantern mesh on mount, never on other zone loads.
      live.group.traverse(child => {
        const mesh = child as THREE.Mesh;
        if (!mesh.isMesh) return;
        const m = (mesh.material as THREE.MeshStandardMaterial).clone();
        m.emissive.set('#ffc46b');
        m.emissiveMap = m.map;
        m.emissiveIntensity = this.night * 0.9;
        mesh.material = m;
        live.lanterns.push(m);
      });
    }
    if (model === 'waterPump') {
      const wells = this.scene.getObjectByName('village-yard-wells');
      if (wells) wells.visible = false;
    }
    k.resident = live;
    this.tint(k);
    this.root.add(live.group);
    this.bytes += asset.bytes;
    this.count++;
    this.cells += k.zones.size;
    for (const zone of k.zones.keys())
      this.placedOne?.(`valley${model[0].toUpperCase()}${model.slice(1)}${zone === 'village' ? '' : zone[0].toUpperCase() + zone.slice(1)}`);
  }

  private evict(k: Kind) {
    const live = k.resident;
    if (!live || k.shared) return;
    this.root.remove(live.group);
    // Dispose instance buffers too. This also unregisters camera compaction.
    live.group.traverse(child => {
      const mesh = child as THREE.InstancedMesh;
      if (mesh.isInstancedMesh) mesh.dispose();
    });
    for (const m of live.lanterns) m.dispose();
    live.asset.dispose();
    this.bytes -= live.asset.bytes;
    this.count--;
    this.cells -= k.zones.size;
    k.resident = undefined;
    if (k.model === 'waterPump') {
      const wells = this.scene.getObjectByName('village-yard-wells');
      if (wells) wells.visible = true;
    }
  }

  /** Use the actual camera footprint (including pan and overview). The
   * 7-unit prefetch band covers a running stride; 13 units plus a time
   * margin keeps short reversals from churning GPU buffers. */
  near(point: VillagePoint, camera: THREE.OrthographicCamera, now: number): readonly Promise<void>[] {
    if (this.paused) {
      clearTimeout(this.releaseTimer);
      this.paused = false;
      this.lastX = Infinity;
    }
    if (!this.ownedLoad) return NO_JOBS;
    const w = (camera.right - camera.left) / (2 * camera.zoom);
    const d = (camera.top - camera.bottom) / (2 * camera.zoom * VIEW_DIR.y);
    if (Math.abs(point.x - this.lastX) + Math.abs(point.z - this.lastZ) +
        Math.abs(w - this.lastW) + Math.abs(d - this.lastD) >= 0.5) {
      this.lastX = point.x;
      this.lastZ = point.z;
      this.lastW = w;
      this.lastD = d;
      for (const k of this.kinds) {
        if (k.shared) continue;
        let distance = Infinity;
        for (const p of k.bounds) {
          const x = Math.abs(p.x - point.x) - p.dx - w;
          const z = Math.abs(p.z - point.z) - p.dz - d;
          distance = Math.min(distance, Math.max(x, z));
        }
        if (distance > KEEP && k.distance <= KEEP) k.awayAt = now;
        k.distance = distance;
      }
    }
    // Release one kind per frame on a large pan. A model remains live
    // while ANY of its placements is in range.
    for (const k of this.kinds) {
      if (k.shared || !k.resident || k.distance <= KEEP || now - k.awayAt < RELEASE_AFTER_MS) continue;
      this.evict(k);
      break;
    }
    let jobs: Promise<void>[] | undefined;
    while (this.inFlight < MAX_LOADS) {
      let next: Kind | undefined;
      for (const k of this.kinds) {
        if (k.pending || k.resident || k.retryAt > now || (!k.shared && k.distance > PREFETCH)) continue;
        if (!next || k.distance < next.distance) next = k;
      }
      if (!next) break;
      (jobs ??= []).push(this.start(next));
    }
    return jobs ?? NO_JOBS;
  }

  /** Keep a short indoor visit warm without pinning a whole valley while
   * the player is in another district for the rest of the session. */
  pause() {
    if (this.paused) return;
    this.paused = true;
    this.releaseTimer = setTimeout(() => {
      for (const k of this.kinds) this.evict(k);
    }, 30000);
  }

  textureBytes() { return Math.round(this.bytes); }
  loadedKinds() { return this.count; }
  activeCells() { return this.cells; }
  pendingKinds() {
    let pending = this.inFlight;
    if (!this.paused) for (const k of this.kinds) {
      if (!k.pending && !k.resident && !k.retryAt && (k.shared || k.distance <= PREFETCH)) pending++;
    }
    return pending;
  }
  failedKinds() {
    let failed = 0;
    for (const k of this.kinds) if (!k.pending && k.retryAt && (k.shared || k.distance <= PREFETCH)) failed++;
    return failed;
  }

  private tint(k: Kind) {
    if (!k.resident || !villageFoliageTint(k.model, 'winter')) return;
    const t = villageFoliageTint(k.model, this.season);
    for (const m of k.resident.asset.materials) {
      m.color.set(t?.color ?? '#ffffff');
      m.emissive.set(t?.glow ?? '#000000');
      m.emissiveIntensity = t?.glowIntensity ?? 0;
    }
  }

  /** Farm sizes decide which yard props show; true when something changed. */
  update(u: ValleyUpdate) {
    this.plots = u.plots;
    let changed = false;
    if (u.season !== undefined && u.season !== this.season) {
      this.season = u.season;
      for (const k of this.kinds) this.tint(k);
      changed = true;
    }
    for (const k of this.kinds) {
      if (!k.resident) continue;
      for (const [object, actor, need] of k.resident.gated) {
        const show = (u.plots[actor] ?? 6) >= need;
        if (object.visible !== show) {
          object.visible = show;
          changed = true;
        }
      }
    }
    return changed;
  }

  setNight(level: number) {
    this.night = level;
    for (const k of this.kinds) if (k.resident)
      for (const m of k.resident.lanterns) m.emissiveIntensity = level * 0.9;
  }
}
