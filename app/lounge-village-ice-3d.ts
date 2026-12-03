// 낚시 FX5 village layer: in winter the 호수 and 연못 wear an ice sheet with
// the ice-hole marks (an open hole is dark water ringed with chipped snow, an
// uncut one a faint scratched circle), and 어군 거품 boils up as a handful of
// bubbles at its water. Cheap on purpose: two sheets, four hole pairs and one
// 12-instance mesh; nothing animates unless a bubble is up (~15 fps then).
import * as THREE from 'three';
import { VILLAGE_LAKE, VILLAGE_POND, type VillagePoint } from './lounge-village-layout';
import { ICE_HOLES, ICE_HOLE_BY_ID } from './lounge-fish-ice';
import { bubbleAt } from './lounge-fish-events';
import { FISH_STAND, bobberPoint } from './lounge-village-spots';
import type { Spot, VillageSpot } from './lounge-items';

const ICE = new THREE.MeshStandardMaterial({ color: '#e4f1f6', roughness: 0.28, metalness: 0.05, transparent: true, opacity: 0.94 });
const HOLE = new THREE.MeshBasicMaterial({ color: '#1f4456' });
const SNOW = new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 0.9 });
const MARK = new THREE.MeshBasicMaterial({ color: '#9fbfcc', transparent: true, opacity: 0.7 });
const BUBBLE = new THREE.MeshStandardMaterial({ color: '#e9fbff', roughness: 0.15, transparent: true, opacity: 0.8 });
const BUBBLES = 12;

/** Where a bubble shows in the hub (null: a harbor-district spot, drawn there by nobody yet). */
function bubblePoint(spot: Spot): VillagePoint | null {
  if (spot === 'ice') return ICE_HOLE_BY_ID['lake-1'].point;
  if (spot in FISH_STAND) return bobberPoint(spot, FISH_STAND[spot as VillageSpot]);
  return null;
}

export class VillageIceLayer {
  readonly root = new THREE.Group();
  private sheets: THREE.Mesh[] = [];
  private holes = new Map<string, { open: THREE.Group; mark: THREE.Mesh }>();
  private bubbles: THREE.InstancedMesh;
  private bubbleKey = '';
  private lastKey = '';
  private lastCheck = 0;
  private lastTick = 0;
  private dummy = new THREE.Object3D();
  private reducedQuery: MediaQueryList | null = null;
  constructor(parent: THREE.Object3D) {
    try {
      this.reducedQuery = matchMedia('(prefers-reduced-motion: reduce)');
    } catch {}
    this.root.name = 'village-ice';
    parent.add(this.root);
    for (const [w, y] of [
      // Just above the lily pads (they sleep under the ice).
      [VILLAGE_LAKE, 0.205],
      [VILLAGE_POND, 0.205],
    ] as const) {
      const sheet = new THREE.Mesh(new THREE.CircleGeometry(w.radius - 0.02, 40), ICE);
      sheet.rotation.x = -Math.PI / 2;
      sheet.position.set(w.x, y, w.z);
      sheet.receiveShadow = true;
      sheet.visible = false;
      sheet.name = `ice-${w.id}`;
      this.sheets.push(sheet);
      this.root.add(sheet);
    }
    const holeGeo = new THREE.CircleGeometry(0.3, 20),
      rimGeo = new THREE.RingGeometry(0.3, 0.46, 20),
      markGeo = new THREE.RingGeometry(0.27, 0.31, 20);
    for (const h of ICE_HOLES) {
      const y = 0.211;
      const open = new THREE.Group();
      const water = new THREE.Mesh(holeGeo, HOLE),
        rim = new THREE.Mesh(rimGeo, SNOW);
      for (const m of [water, rim]) {
        m.rotation.x = -Math.PI / 2;
        m.position.set(h.point.x, y + (m === rim ? 0.004 : 0), h.point.z);
        open.add(m);
      }
      const mark = new THREE.Mesh(markGeo, MARK);
      mark.rotation.x = -Math.PI / 2;
      mark.position.set(h.point.x, y, h.point.z);
      open.visible = false;
      mark.visible = false;
      open.name = `ice-hole-${h.id}`;
      this.holes.set(h.id, { open, mark });
      this.root.add(open, mark);
    }
    this.bubbles = new THREE.InstancedMesh(new THREE.SphereGeometry(0.09, 8, 6), BUBBLE, BUBBLES);
    this.bubbles.visible = false;
    this.bubbles.frustumCulled = false;
    this.bubbles.name = 'fish-bubbles';
    this.root.add(this.bubbles);
  }

  /** Frozen waters and today's open holes. True when something changed. */
  update(frozen: boolean, open: readonly string[]): boolean {
    const key = `${frozen}:${[...open].sort().join(',')}`;
    if (key === this.lastKey) return false;
    this.lastKey = key;
    for (const s of this.sheets) s.visible = frozen;
    for (const [id, h] of this.holes) {
      h.open.visible = frozen && open.includes(id);
      h.mark.visible = frozen && !open.includes(id);
    }
    return true;
  }

  /** The 어군 거품 (from the shared clock). True when a frame should render. */
  tick(now: number, server: number): boolean {
    const reduced = !!this.reducedQuery?.matches;
    let changed = false;
    if (now - this.lastCheck > 1_000) {
      this.lastCheck = now;
      const b = bubbleAt(server),
        at = b ? bubblePoint(b.spot) : null,
        key = at ? `${b!.start}:${at.x}:${at.z}` : '';
      if (key !== this.bubbleKey) {
        this.bubbleKey = key;
        this.bubbles.visible = !!at;
        if (at) this.bubbles.position.set(at.x, 0, at.z);
        changed = true;
      }
    }
    if (!this.bubbles.visible || (reduced && !changed)) return changed;
    if (!changed && now - this.lastTick < 66) return false;
    this.lastTick = now;
    const t = now / 1000;
    for (let i = 0; i < BUBBLES; i++) {
      const a = i * 2.39996,
        r = 0.25 + (i % 4) * 0.22,
        rise = reduced ? 0.5 : (t * (0.6 + (i % 3) * 0.25) + i * 0.37) % 1;
      this.dummy.position.set(Math.cos(a + t * 0.4) * r, 0.18 + rise * 0.35, Math.sin(a + t * 0.4) * r);
      this.dummy.scale.setScalar(0.6 + (1 - rise) * 0.8);
      this.dummy.updateMatrix();
      this.bubbles.setMatrixAt(i, this.dummy.matrix);
    }
    this.bubbles.instanceMatrix.needsUpdate = true;
    return true;
  }
}
