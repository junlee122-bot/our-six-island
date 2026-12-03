// 배 위 사건 (낚시 대확장 FX3 B4): a small show past the boat while the
// sailing's event is on (life.fishx.seaEvent): dolphins leaping alongside, a
// whale surfacing with a spout, a turtle paddling by, or a silver school
// circling under the hull. Simple shapes, no assets; the server decides the
// event, this only draws it. Lives in the 먼바다 set's root (sea space).
import * as THREE from 'three';
import { SEA_Y } from './lounge-offshore-scene';
import type { SeaEventKind } from './lounge-fish-together';

const SCHOOL_N = 90;

export class SeaEventPod {
  readonly root = new THREE.Group();
  private owned: { dispose(): void }[] = [];
  private dolphins: THREE.Mesh[] = [];
  private whale: THREE.Group;
  private spout: THREE.Mesh<THREE.ConeGeometry, THREE.MeshBasicMaterial>;
  private turtle: THREE.Group;
  private school: THREE.Points<THREE.BufferGeometry, THREE.PointsMaterial>;
  private kind: SeaEventKind | null = null;

  constructor(parent: THREE.Object3D) {
    parent.add(this.root);
    this.root.visible = false;
    // Dolphins: three grey bodies with a fin.
    const bodyGeo = new THREE.SphereGeometry(0.5, 12, 8);
    bodyGeo.scale(2.4, 0.7, 0.7);
    const finGeo = new THREE.ConeGeometry(0.22, 0.55, 6);
    const grey = new THREE.MeshLambertMaterial({ color: '#7d8ea0' });
    for (let i = 0; i < 3; i++) {
      const d = new THREE.Mesh(bodyGeo, grey);
      const fin = new THREE.Mesh(finGeo, grey);
      fin.position.set(0, 0.42, 0);
      d.add(fin);
      this.dolphins.push(d);
      this.root.add(d);
    }
    // Whale: a long dark back far off, and a white spout.
    const backGeo = new THREE.SphereGeometry(1, 16, 10);
    backGeo.scale(6, 1.3, 2);
    const dark = new THREE.MeshLambertMaterial({ color: '#33424f' });
    this.whale = new THREE.Group();
    this.whale.add(new THREE.Mesh(backGeo, dark));
    const spoutGeo = new THREE.ConeGeometry(0.6, 3.2, 10, 1, true);
    const spoutMat = new THREE.MeshBasicMaterial({ color: '#f4f8fb', transparent: true, opacity: 0.75, depthWrite: false });
    this.spout = new THREE.Mesh(spoutGeo, spoutMat);
    this.spout.rotation.x = Math.PI;
    this.spout.position.set(-2.5, 2.4, 0);
    this.whale.add(this.spout);
    this.root.add(this.whale);
    // Turtle: a green shell and a head.
    const shellGeo = new THREE.SphereGeometry(0.7, 12, 8, 0, Math.PI * 2, 0, Math.PI / 2);
    shellGeo.scale(1.3, 0.6, 1);
    const headGeo = new THREE.SphereGeometry(0.22, 10, 8);
    const green = new THREE.MeshLambertMaterial({ color: '#4f7f53' });
    const skin = new THREE.MeshLambertMaterial({ color: '#94a86a' });
    this.turtle = new THREE.Group();
    this.turtle.add(new THREE.Mesh(shellGeo, green));
    const head = new THREE.Mesh(headGeo, skin);
    head.position.set(1.0, 0.08, 0);
    this.turtle.add(head);
    this.root.add(this.turtle);
    // School: silver points under the surface.
    const schoolGeo = new THREE.BufferGeometry();
    schoolGeo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(SCHOOL_N * 3), 3));
    const schoolMat = new THREE.PointsMaterial({ color: '#dfe9f2', size: 0.22, transparent: true, opacity: 0.85, depthWrite: false });
    this.school = new THREE.Points(schoolGeo, schoolMat);
    this.root.add(this.school);
    this.owned.push(bodyGeo, finGeo, grey, backGeo, dark, spoutGeo, spoutMat, shellGeo, headGeo, green, skin, schoolGeo, schoolMat);
  }

  /** The event now (null: nothing), animated by `t` (ms). Returns whether anything is drawn. */
  update(kind: SeaEventKind | null, t: number): boolean {
    if (kind !== this.kind) {
      this.kind = kind;
      this.root.visible = !!kind;
      for (const d of this.dolphins) d.visible = kind === 'dolphin';
      this.whale.visible = kind === 'whale';
      this.turtle.visible = kind === 'turtle';
      this.school.visible = kind === 'school';
    }
    if (!kind) return false;
    const s = t / 1000;
    if (kind === 'dolphin')
      this.dolphins.forEach((d, i) => {
        // Leaps along the starboard side, one after another.
        const p = (s * 0.45 + i * 0.33) % 1;
        const arc = Math.sin(p * Math.PI);
        d.position.set(7 + i * 1.2, SEA_Y - 0.4 + arc * 2.2, -14 + p * 22);
        d.rotation.set(0, -Math.PI / 2, (p - 0.5) * -1.8);
      });
    else if (kind === 'whale') {
      const p = (s * 0.08) % 1;
      this.whale.position.set(-26 + p * 10, SEA_Y - 0.6 + Math.max(0, Math.sin(s * 0.5)) * 0.9, -38);
      const puff = (s * 0.35) % 1;
      this.spout.visible = puff < 0.4;
      this.spout.scale.setScalar(0.4 + puff * 1.6);
      this.spout.material.opacity = 0.8 * (1 - puff / 0.4);
    } else if (kind === 'turtle') {
      const p = (s * 0.05) % 1;
      this.turtle.position.set(-7 + Math.sin(s * 0.7) * 0.6, SEA_Y + 0.05 + Math.sin(s * 1.3) * 0.05, -16 + p * 24);
      this.turtle.rotation.set(0, -Math.PI / 2, 0);
    } else {
      const pos = this.school.geometry.attributes.position as THREE.BufferAttribute;
      for (let i = 0; i < SCHOOL_N; i++) {
        const a = s * 0.9 + (i / SCHOOL_N) * Math.PI * 2,
          r = 4 + (i % 7) * 0.35;
        pos.setXYZ(i, Math.cos(a) * r + 6, SEA_Y - 0.25 - (i % 5) * 0.08, Math.sin(a) * r * 0.6 - 4);
      }
      pos.needsUpdate = true;
    }
    return true;
  }

  dispose() {
    this.root.removeFromParent();
    for (const o of this.owned) o.dispose();
  }
}
