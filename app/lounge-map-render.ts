import type * as THREE from 'three';

// A WebGL context's sample count is fixed when the map is opened.
// Keep text, picking coordinates and sprite filtering independent of it.
export const mapAntialias = (quality: 'low' | 'mid' | 'high') => quality !== 'low';

/** The hub scene is an identity transform. Actors, tool effects and trails
 * live beside the world, never beneath its static geometry. Reuse the
 * last world matrices until a model arrives or the simulation changes. */
export class VillageTransforms {
  private dirty = true;
  private readonly scene: THREE.Scene;
  private readonly world: THREE.Object3D;

  constructor(scene: THREE.Scene, world: THREE.Object3D) {
    this.scene = scene;
    this.world = world;
    scene.matrixWorldAutoUpdate = false;
  }
  invalidate() {
    this.dirty = true;
  }
  prepare(water: THREE.Object3D, seasonal?: THREE.Object3D, ice?: THREE.Object3D) {
    if (this.dirty) {
      this.scene.updateMatrixWorld(true);
      this.dirty = false;
      return;
    }
    for (const item of this.scene.children) {
      if (item !== this.world) item.updateMatrixWorld();
    }
    water.updateMatrixWorld();
    seasonal?.updateMatrixWorld();
    ice?.updateMatrixWorld();
  }
}

/** Actors in a district use their own ground shadows. The shadow map is
 * for buildings, vegetation and moving scenery. Keep the actual sun and
 * its shadow camera locked together between updates. */
export class DistrictShadow {
  private changed = true;
  private x = 0;
  private z = 0;
  private last = -Infinity;
  invalidate() {
    this.changed = true;
  }
  due(now: number, x: number, z: number, live: boolean) {
    const moved = Math.max(Math.abs(x - this.x), Math.abs(z - this.z));
    if (!live && !this.changed && moved < 1.5 && now - this.last < 125) return false;
    this.x = x;
    this.z = z;
    this.last = now;
    this.changed = false;
    return true;
  }
}
