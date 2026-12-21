import assert from 'node:assert/strict';
import test from 'node:test';
import * as THREE from 'three';
import { districtInlay } from '../app/lounge-district-inlay.ts';
import { FARM_HOUSES, FARM_PAVING, FARM_YARD, HOME_ROOFS } from '../app/lounge-farm-layout.ts';
import { MARKET_PAVING, MARKET_SHOPS } from '../app/lounge-market-layout.ts';
import { HILL_HOUSES, HILL_LIBRARY, HILL_YOUTH, HILL_PARK, HILLSIDE_PAVING } from '../app/lounge-hillside-layout.ts';
import { FOOTHILL_BUILDINGS, FOOTHILL_PAVING, FOOTHILL_PLAZA } from '../app/lounge-foothill-layout.ts';
import { HARBOR_BUILDINGS, HARBOR_PAVING, HARBOR_PIER, HARBOR_SHORE_Z } from '../app/lounge-harbor-layout.ts';
import { RANCH_BRIDGE, RANCH_BUILDINGS, RANCH_EXIT, RANCH_HOUSES, RANCH_PAVING } from '../app/lounge-ranch-layout.ts';

const doors = items => items.map(b => ({ ...b.door, color: b.sign?.line }));
const plans = {
  farm: { paving: FARM_PAVING, center: FARM_YARD, entries: FARM_HOUSES.map(h => ({ ...h.door, color: HOME_ROOFS[h.actor] })) },
  market: { paving: MARKET_PAVING, center: MARKET_PAVING.find(p => p.tone === 'plaza'), entries: MARKET_SHOPS.map(s => s.counter) },
  hillside: { paving: HILLSIDE_PAVING, center: HILL_PARK, entries: doors([...HILL_HOUSES, HILL_LIBRARY, HILL_YOUTH]) },
  foothill: { paving: FOOTHILL_PAVING, center: FOOTHILL_PLAZA, entries: doors(FOOTHILL_BUILDINGS) },
  harbor: { paving: HARBOR_PAVING, center: { x: HARBOR_PIER.x, z: HARBOR_SHORE_Z - 2.4 }, entries: doors(HARBOR_BUILDINGS), deck: HARBOR_PIER },
  ranch: { paving: RANCH_PAVING, center: { x: RANCH_EXIT.x, z: RANCH_BRIDGE.z }, entries: doors([...RANCH_BUILDINGS, ...RANCH_HOUSES]), deck: RANCH_BRIDGE },
};

for (const [id, plan] of Object.entries(plans)) {
  test(id + ' paving is a single bounded draw with upright emblems, thresholds and deck seams', () => {
    const g = districtInlay(id, plan);
    const { position, normal, color, uv } = g.attributes;
    assert.equal(uv.count, position.count);
    assert.ok(uv.array.every(Number.isFinite));
    assert.equal(g.groups.length, 0);
    assert.ok(g.index.count / 3 <= 2500, id + ' triangle budget');
    assert.equal(position.count, color.count);
    assert.ok(color.array.every(c => c >= 0 && c <= 1));
    assert.ok(position.array.every(Number.isFinite));
    for (let i = 0; i < normal.count; ++i) assert.ok(normal.getY(i) > 0.99);
    assert.deepEqual(position.array, districtInlay(id, plan).attributes.position.array);
    const surface = new THREE.Mesh(g);
    const ray = new THREE.Raycaster(undefined, new THREE.Vector3(0, -1, 0));
    for (const p of [plan.center, ...plan.entries]) {
      ray.ray.origin.set(p.x, 2, p.z);
      const y = ray.intersectObject(surface)[0]?.point.y;
      assert.ok(y > 0.034 && y < 0.06, 'missing art at ' + JSON.stringify(p));
    }
    g.computeBoundingBox();
    const top = id === 'harbor' ? 0.194 : id === 'ranch' ? 0.234 : 0.06;
    if (plan.deck) assert.ok(Math.abs(g.boundingBox.max.y - top) < 1e-5);
    else assert.ok(g.boundingBox.max.y < top);
  });
}

test('road borders break at junctions and do not cover stair steps', () => {
  const paving = [
    { x: 0, z: 0, w: 20, d: 4, tone: 'road' },
    { x: 0, z: 0, w: 4, d: 20, tone: 'road' },
    { x: 20, z: 0, w: 4, d: 6, tone: 'stair' },
  ];
  const g = districtInlay('market', { paving, entries: [], center: { x: -30, z: 0 } });
  const p = g.attributes.position;
  for (let i = 0; i < p.count; ++i) {
    assert.ok(Math.abs(p.getX(i)) > 1.8 || Math.abs(p.getZ(i)) > 1.8);
    assert.ok(p.getX(i) <= 10);
  }
});
