import assert from 'node:assert/strict';
import test from 'node:test';
import {
  VILLAGE_BEACH_TRAIL,
  VILLAGE_DISTRICTS,
  VILLAGE_PATHS,
  VILLAGE_RIVER,
  VILLAGE_START,
  villageLineClear,
  villagePath,
} from '../app/lounge-village-layout.ts';
import { onVillageBridge, villageSurface } from '../app/lounge-village-trail.ts';
import { portalAt } from '../app/lounge-portals.ts';

const beach = VILLAGE_DISTRICTS.find((district) => district.id === 'south-beach').point;
const surfaceAt = (x, z) => villageSurface({ x, z });

test('the beach shortcut is marked on the map without sending walkers through the camp', () => {
  for (const segment of VILLAGE_BEACH_TRAIL) {
    assert.ok(VILLAGE_PATHS.includes(segment));
    const [x, z, x1, z1] = segment;
    assert.ok(villageLineClear({ x, z }, { x: x1, z: z1 }));
  }
  for (const [start, end] of [[VILLAGE_START, beach], [beach, portalAt('village').point]]) {
    const path = villagePath(start, end);
    assert.deepEqual(path.at(-1), end);
    let length = 0, from = start;
    for (const point of path) {
      assert.ok(villageLineClear(from, point));
      length += Math.hypot(point.x - from.x, point.z - from.z);
      from = point;
    }
    if (start === VILLAGE_START) assert.ok(length <= 25.23, 'keep the original 25.22-unit shortcut');
  }
});

test('a walk from the plaza to the beach changes footfall once per surface', () => {
  const sounds = [];
  let from = VILLAGE_START;
  for (const point of villagePath(from, beach)) {
    for (let i = 0; i <= 200; i++) {
      const surface = surfaceAt(from.x + (point.x - from.x) * i / 200, from.z + (point.z - from.z) * i / 200);
      if (surface !== sounds.at(-1)) sounds.push(surface);
    }
    from = point;
  }
  assert.deepEqual(sounds, ['stone', 'planks', 'dirt', 'sand']);
});

test('bridge ramps match player elevation and override the paved route underneath', () => {
  for (const { x, halfWidth } of VILLAGE_RIVER.bridges) {
    for (const z of [VILLAGE_RIVER.minZ - 0.6, 15, VILLAGE_RIVER.maxZ + 0.6]) {
      assert.ok(onVillageBridge({ x, z }));
      assert.equal(surfaceAt(x, z), 'planks');
      assert.equal(onVillageBridge({ x: x + halfWidth + 0.1, z }), false);
    }
    assert.notEqual(surfaceAt(x, VILLAGE_RIVER.maxZ + 0.8), 'planks');
  }
});

test('the hub distinguishes deck, meadow, earth, stone, boards, shingle and sand', () => {
  assert.equal(surfaceAt(33, -5), 'planks');
  assert.equal(surfaceAt(55, 24), 'planks');
  assert.equal(surfaceAt(35, -26), 'planks');
  assert.equal(surfaceAt(36, 43.6), 'planks');
  assert.equal(surfaceAt(-8, 8), 'wood');
  assert.equal(surfaceAt(-19, 41.5), 'gravel');
  assert.equal(surfaceAt(10, 38), 'sand');
  assert.equal(surfaceAt(0, 20), 'stone');
  assert.equal(surfaceAt(-4, 22), 'dirt');
  assert.equal(surfaceAt(-4, 24), 'grass');
});
