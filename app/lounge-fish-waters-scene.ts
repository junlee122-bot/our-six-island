// 새 물 ② 그림과 손닿음 (낚시 대확장 FX7): what the outdoor scene adds for
// the new waters, kept out of the shared scene files (they call in with one
// line each):
//   - 광산 13·18층: the 지하호수 in the room's south-east corner (dark water,
//     a stone rim, a few glowing shrimp), its walk collider and the
//     "지하호수에서 낚시" reach;
//   - 항구 구역, the day after a storm: what washed up at each drift point
//     (a crate, a log, a buoy … until I pick it up) and the "줍기" reach;
//   - 먼바다 deck during a 여섯섬 ferry trip: the rails cast at 'tropic'.
import * as THREE from 'three';
import type { LifeView } from './lounge-life';
import type { OutdoorArea } from './lounge-areas';
import { CAVE_LAKE, isCaveLakeFloor } from './lounge-fish-data-cave';
import { DRIFT_REACH } from './lounge-fish-data-drift';

export type Fx7Reach = { d: number; a: { kind: 'fish'; spot: 'cave'; label: string } | { kind: 'drift'; point: string; label: string } };
export type Fx7SceneState = { lake: boolean; drifts: readonly { id: string; x: number; z: number; kind: string }[] };

/** What the scene shows for me now (`floor`: the mine floor drawn). */
export function fx7SceneState(area: OutdoorArea, life: LifeView | null | undefined, floor?: number): Fx7SceneState {
  const w = life?.fishWaters;
  return {
    lake: area === 'mine' && !!floor && isCaveLakeFloor(floor),
    drifts: area === 'harbor' && w?.drift.on ? w.drift.points.filter((p) => !p.got) : [],
  };
}
/** Whether the 먼바다 deck is the 여섯섬 ferry right now (rails cast at 'tropic'). */
export const isleDeck = (life: LifeView | null | undefined, now: number) => {
  const t = life?.fishWaters?.isle.trip;
  return !!t && now < t.end;
};
/** The reach entries for where I stand (the area scene adds them to its list). */
export function fx7Reach(area: OutdoorArea, p: { x: number; z: number }, life: LifeView | null | undefined, floor?: number): Fx7Reach[] {
  const s = fx7SceneState(area, life, floor),
    out: Fx7Reach[] = [];
  if (s.lake) {
    const d = Math.hypot(p.x - CAVE_LAKE.stand.x, p.z - CAVE_LAKE.stand.z);
    if (d <= CAVE_LAKE.reach + 0.4) out.push({ d, a: { kind: 'fish', spot: 'cave', label: '지하호수에서 낚시' } });
  }
  for (const dr of s.drifts) {
    const d = Math.hypot(p.x - dr.x, p.z - dr.z);
    if (d <= DRIFT_REACH) out.push({ d: d - 0.1, a: { kind: 'drift', point: dr.id, label: '밀려온 표류물 줍기' } });
  }
  return out;
}

// ---------------------------------------------------------------- drawing
const mat = (color: string, extra: THREE.MeshStandardMaterialParameters = {}) => new THREE.MeshStandardMaterial({ color, roughness: 0.9, metalness: 0, ...extra });
/** A small look per drift kind (box, log, ball, sack). */
const DRIFT_LOOK: Readonly<Record<string, { shape: 'box' | 'log' | 'ball' | 'shell'; color: string }>> = {
  driftcrate: { shape: 'box', color: '#8a6a44' },
  driftwood: { shape: 'log', color: '#e6dccb' },
  seaglass: { shape: 'shell', color: '#7fc8a8' },
  fishnet: { shape: 'ball', color: '#8f9a7a' },
  buoy: { shape: 'ball', color: '#d8453a' },
  coconut: { shape: 'ball', color: '#7a5a3a' },
  shipbell: { shape: 'ball', color: '#9a7a3a' },
  mapscrap: { shape: 'box', color: '#e8d6a8' },
  compass: { shape: 'shell', color: '#c8a43a' },
  pearlshell: { shape: 'shell', color: '#f0e6f0' },
};

export class Fx7Decor {
  readonly group = new THREE.Group();
  private key = '';
  private glow: THREE.Mesh[] = [];
  private marks: THREE.Mesh[] = [];

  constructor(root: THREE.Object3D) {
    this.group.name = 'fx7-waters';
    root.add(this.group);
  }
  update(s: Fx7SceneState | undefined) {
    const key = JSON.stringify(s ?? null);
    if (key === this.key) return;
    this.key = key;
    this.clear();
    if (!s) return;
    if (s.lake) this.buildLake();
    for (const d of s.drifts) this.buildDrift(d);
  }
  tick(t: number) {
    for (const [i, g] of this.glow.entries()) {
      const m = g.material as THREE.MeshBasicMaterial;
      m.opacity = 0.45 + 0.4 * Math.sin(t / 600 + i * 1.7);
    }
    const y = Math.sin(t / 420) * 0.08;
    for (const m of this.marks) m.position.y = (m.userData.y0 ??= m.position.y) + y;
  }
  dispose() {
    this.clear();
    this.group.removeFromParent();
  }
  private clear() {
    this.group.traverse((o) => {
      const m = o as THREE.Mesh;
      if (m.isMesh) {
        m.geometry.dispose();
        for (const x of Array.isArray(m.material) ? m.material : [m.material]) x.dispose();
      }
    });
    this.group.clear();
    this.glow = [];
    this.marks = [];
  }
  private buildLake() {
    const g = new THREE.Group();
    g.name = 'cave-lake';
    const water = new THREE.Mesh(new THREE.CircleGeometry(CAVE_LAKE.r, 28), mat('#0f2a3a', { roughness: 0.25, metalness: 0.2 }));
    water.rotation.x = -Math.PI / 2;
    water.position.y = 0.02;
    g.add(water);
    const rim = new THREE.Mesh(new THREE.RingGeometry(CAVE_LAKE.r, CAVE_LAKE.r + 0.22, 28), mat('#5a5048', { flatShading: true }));
    rim.rotation.x = -Math.PI / 2;
    rim.position.y = 0.03;
    g.add(rim);
    // A few 발광 새우 glints under the surface.
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * Math.PI * 2 + 0.4,
        r = CAVE_LAKE.r * (0.3 + 0.12 * i);
      const dot = new THREE.Mesh(new THREE.CircleGeometry(0.06, 8), new THREE.MeshBasicMaterial({ color: '#7fe6ff', transparent: true, opacity: 0.7 }));
      dot.rotation.x = -Math.PI / 2;
      dot.position.set(Math.cos(a) * r, 0.04, Math.sin(a) * r);
      g.add(dot);
      this.glow.push(dot);
    }
    g.position.set(CAVE_LAKE.x, 0, CAVE_LAKE.z);
    this.group.add(g);
  }
  private buildDrift(d: { id: string; x: number; z: number; kind: string }) {
    const look = DRIFT_LOOK[d.kind] ?? DRIFT_LOOK.driftcrate;
    const g = new THREE.Group();
    g.name = `drift-${d.id}`;
    const m = mat(look.color, { flatShading: true });
    const body =
      look.shape === 'box'
        ? new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.34, 0.4), m)
        : look.shape === 'log'
          ? new THREE.Mesh(new THREE.CylinderGeometry(0.09, 0.11, 0.8, 7), m)
          : look.shape === 'ball'
            ? new THREE.Mesh(new THREE.SphereGeometry(0.2, 10, 8), m)
            : new THREE.Mesh(new THREE.SphereGeometry(0.16, 8, 6, 0, Math.PI * 2, 0, Math.PI / 2), m);
    if (look.shape === 'log') body.rotation.z = Math.PI / 2;
    body.position.y = look.shape === 'box' ? 0.17 : look.shape === 'shell' ? 0.02 : 0.14;
    body.castShadow = true;
    g.add(body);
    // The bobbing mark every pick-up in the regions has (lounge-area-scene MARK).
    const mark = new THREE.Mesh(new THREE.OctahedronGeometry(0.17, 0), new THREE.MeshBasicMaterial({ color: '#7fd0ff' }));
    mark.position.y = 0.85;
    g.add(mark);
    this.marks.push(mark);
    g.position.set(d.x, 0, d.z);
    g.rotation.y = (d.id.charCodeAt(0) % 7) * 0.6;
    this.group.add(g);
  }
}
