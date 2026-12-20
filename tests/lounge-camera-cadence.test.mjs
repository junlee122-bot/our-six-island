import test from 'node:test';
import assert from 'node:assert/strict';
import { VIEW_FOLLOW_RATE, VIEW_WALK_SPEED, advanceCameraFocus, followEase } from '../app/lounge-village-camera.ts';
import { MAX_WALK_FRAME_SECONDS, walkFrameSeconds } from '../app/lounge-walk-route.ts';

const near = (actual, expected) => assert.ok(Math.abs(actual - expected) < 1e-9, `${actual} ≠ ${expected}`);

test('an even walk has the same camera track at 60 Hz, 10 Hz and across intermittent stalls', () => {
  for (const periods of [[1000 / 60], [100], [16, 34, 150, 20, 30]]) {
    const at = t => ({ x: -8 + VIEW_WALK_SPEED * t, z: 15 - VIEW_WALK_SPEED * t });
    const focus = at(0);
    let now = 1000;
    for (let i = 0; now < 2000 - 1e-6; i++) {
      const next = now + periods[i % periods.length];
      const seconds = (next - 1000) / 1000;
      advanceCameraFocus(focus, at(seconds), walkFrameSeconds(next, now), false, at((now - 1000) / 1000));
      const expected = at(seconds - (1 - Math.exp(-VIEW_FOLLOW_RATE * seconds)) / VIEW_FOLLOW_RATE);
      near(focus.x, expected.x);
      near(focus.z, expected.z);
      now = next;
    }
    near(now, 2000);
  }
});

test('a stop, a fixed map edge and a manual pan ease to the requested point without drift', () => {
  const focus = { x: 4, z: 2 };
  const edge = { x: 4, z: 3 };
  advanceCameraFocus(focus, edge, 0.1, false, { x: 4, z: 2 });
  const stopped = focus.z;
  assert.ok(stopped > 2 && stopped < 3);
  advanceCameraFocus(focus, edge, 0.25, false);
  near(focus.x, 4);
  near(focus.z, stopped + (3 - stopped) * followEase(0.25));
  for (let i = 0; i < 300; i++) advanceCameraFocus(focus, edge, 1 / 60, false);
  near(focus.z, 3);
  advanceCameraFocus(focus, { x: 0, z: 0 }, 0.1, false);
  near(focus.x, 4 * (1 - followEase(0.1)));
  near(focus.z, 3 * (1 - followEase(0.1)));
});

test('reduced motion and spawn snap immediately, invalid time freezes, tab stalls use the walk cap', () => {
  const focus = { x: 0, z: 0, y: 0 };
  const aim = { x: 100, z: 22 };
  for (const dt of [0, -0.1, NaN, Infinity]) advanceCameraFocus(focus, aim, dt, false);
  assert.deepEqual(focus, { x: 0, z: 0, y: 0 });
  advanceCameraFocus(focus, aim, 50, false);
  near(focus.x, 100 * followEase(MAX_WALK_FRAME_SECONDS));
  advanceCameraFocus(focus, aim, 0, true);
  assert.deepEqual(focus, { ...aim, y: 0 });
  advanceCameraFocus(focus, { x: 99, z: 19 }, 0.15, true, aim);
  assert.deepEqual(focus, { x: 99, z: 19, y: 0 });
});
