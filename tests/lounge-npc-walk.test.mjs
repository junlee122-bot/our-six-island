import assert from 'node:assert/strict';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';
import { RESIDENT_WALKS, residentWalkPose, walkOffset } from '../app/lounge-npc-walk.ts';
import { GAIT_CYCLES_PER_PHASE } from '../app/lounge-gait.ts';
import { NPC_IDS } from '../app/lounge-npc-data.ts';

const east = { x: 1, z: 0 };

test('residents turn relative to the camera and mirror only a side profile', () => {
  for (const angle of [0, 0.45, Math.PI / 2, Math.PI, -2.2]) {
    const right = { x: Math.cos(angle), z: -Math.sin(angle) };
    for (const [yaw, direction, flip, cell] of [
      [0, 'front', 1, 1], [Math.PI, 'back', 1, 7],
      [Math.PI / 2, 'side', 1, 4], [-Math.PI / 2, 'side', -1, 4],
    ]) {
      assert.deepEqual(residentWalkPose(angle + yaw, right, 0, false, false), { direction, flip, step: 1, cell });
    }
  }
});

test('the feet alternate on the friends’ distance clock, including after skipped frames', () => {
  const cycle = 1 / GAIT_CYCLES_PER_PHASE.walk;
  for (const [facing, offset] of [[0, 0], [-Math.PI / 2, 3], [Math.PI, 6]]) {
    for (const quarter of [0, 1, 2, 3, 4, 7, 9, 46, 100]) {
      const phase = cycle * (quarter + 0.01) / 4;
      const cell = (walking, reduced) => residentWalkPose(facing, east, phase, walking, reduced).cell;
      assert.equal(cell(true, false), offset + [0, 1, 2, 1][quarter % 4]);
      assert.equal(cell(true, true), offset + 1);
      assert.equal(cell(false, false), offset + 1);
    }
  }
});

test('a resting speaker faces the listener, then resumes the scheduled view; a passing speaker keeps walking', () => {
  const left = { x: -1, z: 0 };
  const pose = (walking, partner) => residentWalkPose(Math.PI, east, 0, walking, false, partner);
  assert.deepEqual(pose(false, left), { direction: 'side', flip: -1, step: 1, cell: 4 });
  assert.equal(pose(false, { x: 0, z: 2 }).direction, 'front');
  assert.equal(pose(false, { x: 0, z: 0 }).direction, 'back');
  assert.equal(pose(false).direction, 'back');
  assert.deepEqual(pose(true, left), pose(true));
});

test('every resident has nine distinct poses, clear gutters and the common 97% foot line', async () => {
  assert.deepEqual(Object.keys(RESIDENT_WALKS).sort(), [...NPC_IDS].sort());
  assert.equal(new Set(Object.values(RESIDENT_WALKS)).size, NPC_IDS.length);
  for (const [id, url] of Object.entries(RESIDENT_WALKS)) {
    const file = fileURLToPath(new URL('../public' + url, import.meta.url));
    const { data, info } = await sharp(file).extractChannel('alpha').raw().toBuffer({ resolveWithObject: true });
    assert.deepEqual([info.width, info.height], [768, 960]);
    const silhouettes = new Set();
    for (let cell = 0; cell < 9; cell++) {
      const uv = walkOffset(cell);
      const left = Math.round(uv.x * info.width);
      const top = Math.round((1 - uv.y) * info.height) - 320;
      assert.equal(left, 256 * (cell % 3));
      assert.equal(top, 320 * Math.floor(cell / 3));
      let crown = 320, sole = 0, area = 0, margin = 256;
      const rows = [];
      for (let y = 0; y < 320; y++) {
        let row = 0;
        for (let x = 0; x < 256; x++) {
          if (data[(top + y) * info.width + left + x] < 125) continue;
          margin = Math.min(margin, x, 255 - x);
          crown = Math.min(crown, y);
          sole = Math.max(sole, y);
          row++;
        }
        rows.push(row);
        area += row;
      }
      const label = id + ' cell ' + cell;
      assert.ok(area > 12000 && margin > 4, label);
      assert.ok(Math.abs(crown - 10) <= 1, label + ' crown ' + crown);
      assert.ok(Math.abs(sole - 309) <= 1, label + ' sole ' + sole);
      silhouettes.add(rows.join(','));
    }
    assert.equal(silhouettes.size, 9);
  }
});
