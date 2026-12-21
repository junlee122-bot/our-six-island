import assert from 'node:assert/strict';
import test from 'node:test';
import * as THREE from 'three';
import {
  VILLAGE_BEACH_TRAIL, VILLAGE_BOUNDS, VILLAGE_PATHS,
  VILLAGE_PLACES, VILLAGE_RIVER,
} from '../app/lounge-village-layout.ts';
import { villageInlayGeometry } from '../app/lounge-village-inlays.ts';

const geometry = villageInlayGeometry();
const surface = new THREE.Mesh(geometry, new THREE.MeshBasicMaterial());
const ray = new THREE.Raycaster(undefined, new THREE.Vector3(0, -1, 0));
function height(x, z) {
  ray.ray.origin.set(x, 10, z);
  return ray.intersectObject(surface)[0]?.point.y;
}

test('village ground art is a single deterministic indexed draw within the island', () => {
  assert.ok(geometry.index.count / 3 < 1000);
  assert.equal(geometry.groups.length, 0);
  const { position, uv, normal } = geometry.attributes;
  assert.equal(position.count, uv.count);
  assert.ok(uv.array.every(t => t > 0 && t < 1));
  for (let i = 0; i < position.count; ++i) {
    assert.ok(normal.getY(i) > 0.94);
    assert.ok(Math.abs(position.getX(i)) < VILLAGE_BOUNDS.width / 2);
    assert.ok(Math.abs(position.getZ(i)) <= VILLAGE_BOUNDS.depth / 2);
  }
  assert.deepEqual(position.array, villageInlayGeometry().attributes.position.array);
});

test('paving covers the shared routes, including turns, without hiding contact shadows', () => {
  for (const p of VILLAGE_PATHS) {
    if (VILLAGE_BEACH_TRAIL.includes(p)) continue; // the winding dirt track has a separate mesh
    const [x, z, x1, z1] = p;
    for (const f of [0, 0.5, 1]) {
      const h = height(x + (x1 - x) * f, z + (z1 - z) * f);
      assert.ok(h > 0.115 && (h < 0.2 || Math.abs(h - 0.66) < 1e-4), JSON.stringify([p, f, h]));
    }
  }
});

test('bridge decks, river banks, sand and roof tiles match their underlying surfaces', () => {
  const mid = (VILLAGE_RIVER.minZ + VILLAGE_RIVER.maxZ) / 2;
  for (const { x, halfWidth } of VILLAGE_RIVER.bridges) {
    for (const side of [-1, 1]) {
      assert.ok(Math.abs(height(x + side * (halfWidth - 0.2), mid) - 0.66) < 1e-4);
      assert.ok((height(x + side * (halfWidth + 0.6), mid) ?? 0) < 0.19);
    }
  }
  assert.ok(Math.abs(height(12, VILLAGE_RIVER.maxZ + 0.6) - 0.17) < 1e-4);
  assert.ok(Math.abs(height(10, 40) - 0.07) < 1e-4);
  const roof = VILLAGE_PLACES.find(p => p.kind === 'casino');
  for (const side of [-1, 1]) {
    assert.ok(Math.abs(height(roof.x + side * 2.2, roof.z) - 4.42) < 1e-4);
  }
});
