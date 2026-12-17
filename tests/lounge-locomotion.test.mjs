import test from 'node:test';
import assert from 'node:assert/strict';
import {
  advanceLocomotion,
  advanceRemoteLocomotion,
  initialLocomotion,
  locomotionChanged,
  remoteStepDistance,
  RUN_SPEED_MULTIPLIER,
} from '../app/lounge-locomotion.ts';
import {
  gaitCycle,
  GAIT_CYCLES_PER_PHASE,
  rigPoseIndex,
} from '../app/lounge-gait.ts';
import { VIEW_WALK_SPEED } from '../app/lounge-village-camera.ts';
import { INTERIOR_WALK_SPEED } from '../app/lounge-interior-view.ts';

test('locomotion phase advances from actual travel and preserves facing while idle', () => {
  const start = { phase: 2, facing: 1 };
  const blocked = advanceLocomotion(
    start,
    { distance: 0, horizontal: -1 },
    'walk',
    5.2,
  );
  assert.equal(blocked.motion, 'idle');
  assert.deepEqual(blocked.state, start);

  const stepped = advanceLocomotion(
    blocked.state,
    { distance: 2.6, horizontal: -0.4 },
    'walk',
    5.2,
  );
  assert.equal(stepped.motion, 'walk');
  assert.equal(stepped.state.phase, 2.5);
  assert.equal(stepped.state.facing, -1);
});

test('phase follows traveled distance while horizontal projection controls facing', () => {
  const state = { phase: 0, facing: -1 };
  const walk = advanceLocomotion(
    state,
    { distance: 5.2, horizontal: 0 },
    'walk',
    5.2,
  );
  const run = advanceLocomotion(
    state,
    { distance: 5.2, horizontal: 0 },
    'run',
    5.2,
  );
  assert.equal(walk.state.phase, 1);
  assert.equal(run.state.phase, 1);
  const runningForOneSecond = advanceLocomotion(
    state,
    { distance: 5.2 * RUN_SPEED_MULTIPLIER, horizontal: 0 },
    'run',
    5.2,
  );
  assert.equal(runningForOneSecond.state.phase, RUN_SPEED_MULTIPLIER);
  assert.equal(walk.state.facing, -1);
  assert.equal(run.state.facing, -1);
  assert.equal(run.motion, 'run');
});

test('invalid and negative distances cannot advance the animation phase', () => {
  const state = { phase: 1.25, facing: 1 };
  assert.equal(
    advanceLocomotion(state, { distance: -1, horizontal: -5 }, 'run', 2.25)
      .motion,
    'idle',
  );
  assert.deepEqual(
    advanceLocomotion(
      state,
      { distance: Number.NaN, horizontal: Number.NaN },
      'walk',
      2.25,
    ).state,
    state,
  );
});

test('a speed change after three walking seconds keeps the same foot planted', () => {
  const walk = advanceLocomotion(
    initialLocomotion(),
    { distance: VIEW_WALK_SPEED * 3, horizontal: 1 },
    'walk',
    VIEW_WALK_SPEED,
  );
  const pause = advanceLocomotion(
    walk.state,
    { distance: 0, horizontal: -1 },
    'run',
    VIEW_WALK_SPEED,
  );
  const run = advanceLocomotion(
    pause.state,
    { distance: VIEW_WALK_SPEED * 0.01, horizontal: 1 },
    'run',
    VIEW_WALK_SPEED,
  );
  assert.equal(walk.state.phase, 3);
  assert.equal(pause.state, walk.state);
  assert.equal(
    rigPoseIndex('walk', walk.state.phase),
    rigPoseIndex('run', run.state.phase),
  );
  const cycle = 0.01 * GAIT_CYCLES_PER_PHASE.run;
  assert.ok(Math.abs(gaitCycle('run', run.state.phase) - cycle) < 1e-9);
  const resume = advanceLocomotion(
    run.state,
    { distance: VIEW_WALK_SPEED * 0.05, horizontal: 1 },
    'walk',
    VIEW_WALK_SPEED,
  );
  assert.ok(
    Math.abs(
      gaitCycle('walk', resume.state.phase) -
        cycle -
        0.05 * GAIT_CYCLES_PER_PHASE.walk,
    ) < 1e-9,
  );
});

test('only new travel changes the stride through repeated shifts at different frame rates', () => {
  for (const fps of [30, 60, 120]) {
    let state = initialLocomotion(),
      cycles = 0;
    for (let frame = 0; frame < fps * 8; frame++) {
      const mode = frame % 7 < 4 ? 'walk' : 'run';
      const travel = (mode === 'walk' ? 1 : RUN_SPEED_MULTIPLIER) / fps;
      const delta = {
        distance: VIEW_WALK_SPEED * travel,
        horizontal: 0,
        vertical: 1,
      };
      state = advanceLocomotion(state, delta, mode, VIEW_WALK_SPEED).state;
      cycles += travel * GAIT_CYCLES_PER_PHASE[mode];
      assert.ok(
        Math.abs(state.phase * GAIT_CYCLES_PER_PHASE[mode] - cycles) < 1e-9,
      );
    }
  }
});

test('all four directions follow actual steps and survive idle, blocked input and near-vertical drift', () => {
  const move = (state, horizontal, vertical) =>
    advanceLocomotion(
      state,
      { distance: Math.hypot(horizontal, vertical), horizontal, vertical },
      'walk',
      VIEW_WALK_SPEED,
    );
  const left = move(initialLocomotion(), -1, 0);
  assert.equal(left.state.direction, 'side');
  assert.equal(left.state.facing, -1);
  const up = move(left.state, 0.01, -1);
  assert.equal(up.state.direction, 'back');
  assert.equal(up.state.facing, -1);
  const idle = advanceLocomotion(
    up.state,
    { distance: 0, horizontal: 1, vertical: 1 },
    'run',
    VIEW_WALK_SPEED,
  );
  assert.equal(idle.state, up.state);
  const down = move(idle.state, 0, 1);
  assert.equal(down.state.direction, 'front');
  assert.ok(locomotionChanged({ motion: 'walk', locomotion: up.state }, down));
  const right = move(down.state, 1, -1);
  assert.equal(right.state.direction, 'side');
  assert.equal(right.state.facing, 1);
  assert.equal(move(right.state, 0.9, -1).state.direction, 'side');
  assert.equal(move(up.state, 0.9, -1).state.direction, 'back');
});

test('arrival and seating orient a stationary figure without spending a stride', () => {
  for (const [x, z, direction, facing] of [
    [0, -1, 'back', 1],
    [0, 1, 'front', 1],
    [-1, 0, 'side', -1],
    [1, 0, 'side', 1],
  ]) {
    assert.deepEqual(initialLocomotion({ x, z }), {
      phase: 0,
      facing,
      direction,
    });
  }
});

test('remote runs are visible across update intervals and interior units, walks stay walks', () => {
  for (const [scene, interval, speed] of [
    ['outdoor', 0.18, VIEW_WALK_SPEED],
    ['bedroom', 0.22, VIEW_WALK_SPEED],
    ['interior', 0.15, INTERIOR_WALK_SPEED],
  ]) {
    for (const mode of ['walk', 'run']) {
      for (const fps of [30, 60, 120]) {
        let state = initialLocomotion(),
          goal = 0,
          position = 0,
          last = 0;
        const dt = 1 / fps;
        for (let frame = 1; frame <= fps * 4; frame++) {
          if (frame * dt - last > interval) {
            last = frame * dt;
            goal = last * speed * (mode === 'run' ? RUN_SPEED_MULTIPLIER : 1);
          }
          const distance = remoteStepDistance(goal - position, dt, speed);
          position += distance;
          const step = advanceRemoteLocomotion(
            state,
            { distance, horizontal: 0, vertical: -distance },
            dt,
            speed,
          );
          state = step.state;
          if (frame > fps) {
            assert.equal(
              step.motion,
              mode,
              scene + ' at ' + fps + ' fps, frame ' + frame,
            );
            assert.equal(state.direction, 'back');
          }
        }
        assert.ok(goal - position < speed * 0.5, scene + ' keeps up');
      }
    }
  }
});

test('remote snaps clear catch-up speed and never reverse facing or count as a stride', () => {
  const state = {
    ...initialLocomotion({ x: -1, z: 0 }),
    phase: 2.7,
    mode: 'run',
    speed: 8,
  };
  const snap = advanceRemoteLocomotion(
    state,
    { distance: 99, horizontal: 95, vertical: 4 },
    1 / 60,
    VIEW_WALK_SPEED,
    true,
  );
  assert.equal(snap.motion, 'idle');
  assert.deepEqual(snap.state, { ...state, speed: 0 });
  const after = advanceRemoteLocomotion(
    snap.state,
    { distance: 0.08, horizontal: 0, vertical: 0.08 },
    1 / 60,
    VIEW_WALK_SPEED,
  );
  assert.equal(after.motion, 'walk');
  assert.equal(after.state.direction, 'front');
});

test('footsteps follow the initial plant and each half-stride at any frame rate', () => {
  for (const mode of ['walk', 'run']) {
    for (const fps of [30, 60, 120]) {
      const speed =
        VIEW_WALK_SPEED * (mode === 'run' ? RUN_SPEED_MULTIPLIER : 1);
      const gap = VIEW_WALK_SPEED / (speed * GAIT_CYCLES_PER_PHASE[mode] * 2);
      const hits = [];
      let state = initialLocomotion();
      for (let frame = 1; frame <= 6 * fps; frame++) {
        const step = advanceLocomotion(
          state,
          { distance: speed / fps, horizontal: 1 },
          mode,
          VIEW_WALK_SPEED,
        );
        if (step.footfall) hits.push(frame);
        state = step.state;
      }
      assert.equal(hits.length, Math.floor(6 / gap + 1e-9) + 1);
      hits.forEach((frame, i) => {
        assert.equal(frame, i === 0 ? 1 : Math.ceil(i * gap * fps - 1e-9));
      });
    }
  }
});

test('holding a wall and switching speed at heel strike never replay the same footstep', () => {
  const move = (state, travel, mode) =>
    advanceLocomotion(
      state,
      { distance: travel * VIEW_WALK_SPEED, horizontal: 1 },
      mode,
      VIEW_WALK_SPEED,
    );
  const start = move(initialLocomotion(), 0.01, 'walk');
  const heel = move(
    start.state,
    0.5 / GAIT_CYCLES_PER_PHASE.walk - 0.01,
    'walk',
  );
  assert.ok(heel.footfall);
  const stop = move(heel.state, 0, 'run');
  assert.equal(stop.footfall, false);
  const resume = move(stop.state, 0.01, 'run');
  assert.equal(resume.footfall, false);
  assert.ok(
    move(resume.state, 0.5 / GAIT_CYCLES_PER_PHASE.run - 0.01, 'run').footfall,
  );
});
