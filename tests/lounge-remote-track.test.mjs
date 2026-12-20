import assert from 'node:assert/strict';
import test from 'node:test';
import { RemoteTrack } from '../app/lounge-remote-track.ts';
import {
  HTTP_MOVE_GAP_MS,
  SOCKET_MOVE_GAP_MS,
  moveWaitMs,
} from '../app/lounge-move-lanes.ts';
import {
  advanceRemoteLocomotion,
  initialLocomotion,
  RUN_SPEED_MULTIPLIER,
} from '../app/lounge-locomotion.ts';
import { VIEW_WALK_SPEED } from '../app/lounge-village-camera.ts';
import { INTERIOR_WALK_SPEED } from '../app/lounge-interior-view.ts';

test('continuous walking pays only the remaining interval and leaves room for actions', () => {
  assert.ok(moveWaitMs(false, 0, 10000) < 500);
  assert.equal(moveWaitMs(true, 0, 10000), 0);
  for (const live of [false, true]) {
    const gap = live ? SOCKET_MOVE_GAP_MS : HTTP_MOVE_GAP_MS;
    const sends = Math.ceil(60000 / gap);
    assert.ok(sends + (live ? 2 : 120) < 300);
    if (!live) assert.ok(sends <= 150);
    for (const rtt of [0, 70, 250, 500, 900]) {
      const wait = moveWaitMs(live, 7000, 7000 + rtt);
      assert.equal(rtt + wait, Math.max(gap, rtt));
    }
    assert.ok(
      moveWaitMs(live, 30000, 10000) < 500,
      'clock correction does not freeze sending',
    );
  }
});

test('all scenes track walks and runs across frame rates, without pauses between regular samples', () => {
  for (const fps of [15, 30, 60, 120])
    for (const live of [false, true]) {
      const every = live ? SOCKET_MOVE_GAP_MS : HTTP_MOVE_GAP_MS;
      for (const [speed, snap] of [
        [VIEW_WALK_SPEED, 12],
        [VIEW_WALK_SPEED, 8],
        [VIEW_WALK_SPEED, 3.5],
        [INTERIOR_WALK_SPEED, 30],
      ]) {
        for (const run of [false, true]) {
          const track = new RemoteTrack(0, 0, speed, snap);
          const pace = speed * (run ? RUN_SPEED_MULTIPLIER : 1);
          let last = 0,
            state = initialLocomotion(),
            stalled = 0,
            wrong = 0,
            lag = 0,
            count = 0;
          for (let frame = 0; frame < fps * 8; frame++) {
            const t = (frame * 1000) / fps;
            const goal = (Math.floor(t / every) * every * pace) / 1000;
            const leg = track.step(0, goal, t, live);
            const step = advanceRemoteLocomotion(
              state,
              leg,
              1 / fps,
              speed,
              leg.snapped,
            );
            state = step.state;
            assert.ok(
              leg.z >= last && leg.z <= goal,
              'no backwards correction or extrapolation',
            );
            assert.equal(
              leg.snapped,
              false,
              [fps, live, snap, run, frame].join('/'),
            );
            last = leg.z;
            if (t <= 1800) continue;
            count++;
            lag += t - (1000 * leg.z) / pace;
            if (leg.distance < 0.0001) stalled++;
            if (step.motion !== (run ? 'run' : 'walk')) wrong++;
          }
          const condition = [fps, live, snap, run].join('/');
          assert.equal(stalled, 0, condition);
          assert.equal(wrong, 0, condition);
          assert.ok(lag / count < (live ? 330 : 530), condition);
        }
      }
    }
});

test('uneven socket arrivals keep friends walking through short bursts without increasing delay indefinitely', () => {
  const speed = VIEW_WALK_SPEED;
  const shifts = [0, 26, -20, -10, 10, 60, -20, -30, 30, 20, -21, 5, 25, 110, -35, -17, 48, -34, 21, 35, -35, 38];
  for (const pace of [speed, speed * RUN_SPEED_MULTIPLIER]) {
    const track = new RemoteTrack(0, 0, speed, 12);
    let n = 0, x = 0, stalls = 0, frames = 0, totalLag = 0, speedError = 0;
    for (let frame = 0; frame < 1200; ++frame) {
      const now = frame * 1000 / 60;
      while (n < 80 && now >= n * SOCKET_MOVE_GAP_MS + shifts[n % shifts.length]) ++n;
      const target = Math.max(0, n - 1) * SOCKET_MOVE_GAP_MS * pace / 1000;
      const leg = track.step(target, 0, now, true);
      assert.ok(leg.x >= x && leg.x <= target && !leg.snapped);
      if (n > 4 && n < 80) {
        if (x === leg.x) ++stalls;
        totalLag += now - 1000 * leg.x / pace;
        speedError += Math.abs((leg.x - x) * 60 / pace - 1);
        ++frames;
      }
      x = leg.x;
    }
    assert.equal(x, 79 * SOCKET_MOVE_GAP_MS * pace / 1000);
    assert.ok(stalls / frames < 0.02, 'short delays should rarely stop a stride');
    assert.ok(totalLag / frames < 330, 'do not accumulate playback delay');
    assert.ok(speedError / frames < 0.11, 'avoid accelerating and braking on every packet');
  }
});

test('the socket replay cadence follows sustained 300 ms spacing after a quiet period', () => {
  const speed = VIEW_WALK_SPEED;
  const track = new RemoteTrack(0, 0, speed, 12);
  let stalls = 0, behind = 0;
  for (let t = 0; t <= 20_000; t += 10) {
    const walking = Math.max(0, t - 5000);
    const target = Math.floor(walking / 300) * speed * 0.3;
    const leg = track.step(target, 0, t, true);
    if (walking < 4000) continue;
    if (leg.distance === 0) ++stalls;
    behind = Math.max(behind, walking - leg.x * 1000 / speed);
  }
  assert.equal(stalls, 0);
  assert.ok(behind < 390);
});

test('a transport switch, jitter, duplicates and a long outage never carry a player through their destination', () => {
  const track = new RemoteTrack(0, 0, 5.2, 8);
  const route = [
    [0, 1],
    [190, 2],
    [340, 3],
    [710, 5],
    [1190, 7],
    [1690, 8],
  ];
  let x = 0;
  for (let t = 0; t < 5000; t += 10) {
    const goal = route.filter(([at]) => at <= t).at(-1)[1];
    const leg = track.step(goal, 0, t, t < 520);
    assert.ok(leg.x >= x && leg.x <= goal);
    if (t > 2400) assert.equal(leg.x, 8);
    x = leg.x;
  }
  assert.equal(track.step(8, 0, 5010, false).distance, 0);
  track.step(8, -1, 5020, false);
  assert.ok(track.step(8, -1, 5170, false).vertical < 0);
});

test('a late frame finishes the previous leg, while teleports and tab resumes never count as strides', () => {
  const track = new RemoteTrack(0, 0, 5.2, 8);
  track.step(2, 0, 100, false);
  const dropped = track.step(4, 0, 450, false);
  assert.ok(dropped.x > 1.5 && dropped.x <= 2);
  assert.equal(dropped.snapped, false);
  const resumed = track.step(6, 0, 5000, false);
  assert.equal(resumed.x, 6);
  assert.equal(resumed.snapped, true);
  assert.equal(resumed.distance, 0);
  const warp = track.step(-25, 13, 5020, true);
  assert.equal(warp.snapped, true);
  assert.equal(warp.distance, 0);
  assert.equal(warp.x, -25);
  assert.equal(warp.z, 13);
  assert.equal(track.step(-25, 13, 5040, true).distance, 0);
});
