// 낚싯대 꾸미기 (낚시 FX8) in the village scene: a small rod with its charm in
// the hand of a figure that is fishing (me while the fishing board is open,
// friends the server lists as fishing right now). Colours come from the
// 꾸미기 each friend picked (life.fishGear.rods); looks only. Each rod owns
// its geometry and materials, so the scene's disposeObject frees them.
import * as THREE from 'three';
import { ROD_DECO_LOOK, ROD_DEFAULT_LOOK } from './lounge-fish-gear-data.ts';

export type RodHold = {
  group: THREE.Group;
  rod: THREE.MeshBasicMaterial;
  charm: THREE.MeshBasicMaterial;
  deco: string | null;
  facing: 1 | -1;
};
const ROD_LEN = 1.35;

/** A hidden rod, ready to be added to a figure's group. */
export function makeRodHold(): RodHold {
  const rod = new THREE.MeshBasicMaterial({ color: ROD_DEFAULT_LOOK.rod, toneMapped: false });
  const charm = new THREE.MeshBasicMaterial({ color: ROD_DEFAULT_LOOK.charm, toneMapped: false });
  const stick = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.035, ROD_LEN, 6), rod);
  stick.position.y = ROD_LEN / 2;
  const bead = new THREE.Mesh(new THREE.SphereGeometry(0.075, 10, 8), charm);
  bead.position.set(0, ROD_LEN * 0.62, 0.05);
  const pivot = new THREE.Group();
  pivot.add(stick, bead);
  const group = new THREE.Group();
  group.add(pivot);
  group.name = 'fish-rod';
  group.visible = false;
  const h: RodHold = { group, rod, charm, deco: null, facing: 1 };
  place(h, 1);
  return h;
}
function place(h: RodHold, facing: 1 | -1) {
  h.facing = facing;
  // From the hand at waist height, leaning out over the water on the side the figure faces.
  h.group.position.set(0.22 * facing, 0.72, 0.06);
  h.group.children[0].rotation.set(0, 0, -0.75 * facing);
}
/** Shows or hides the rod and paints it with `deco` (null: the plain rod); true when anything changed. */
export function setRodHold(h: RodHold, on: boolean, deco: string | null | undefined, facing: 1 | -1): boolean {
  let changed = false;
  if (h.group.visible !== on) {
    h.group.visible = on;
    changed = true;
  }
  if (!on) return changed;
  const d = deco && Object.hasOwn(ROD_DECO_LOOK, deco) ? deco : null;
  if (d !== h.deco) {
    const look = d ? ROD_DECO_LOOK[d] : ROD_DEFAULT_LOOK;
    h.rod.color.set(look.rod);
    h.charm.color.set(look.charm);
    h.deco = d;
    changed = true;
  }
  if (facing !== h.facing) {
    place(h, facing);
    changed = true;
  }
  return changed;
}
/** Actors the server lists as fishing right now (any spot). */
export function fishingActors(anglers: Partial<Record<string, number[]>> | undefined): Set<number> {
  const out = new Set<number>();
  for (const list of Object.values(anglers ?? {})) for (const a of list ?? []) out.add(a);
  return out;
}
