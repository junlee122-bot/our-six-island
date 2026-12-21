import test from 'node:test';
import assert from 'node:assert/strict';
import { FrameSchedule } from '../app/lounge-frame-schedule.ts';
import { walkFrameSeconds } from '../app/lounge-walk-route.ts';

test('movement and resident updates keep their cadence across different display rates', () => {
  for (const display of [30, 60, 75, 90, 120, 144, 165]) {
    for (const cap of [0, 30, 60]) {
      const clock = new FrameSchedule();
      let count = 0, previous = 0, travel = 0;
      for (let i = 0; i < display * 10; ++i) {
        const now = 1000 + i * 1000 / display;
        if (!clock.ready(now, cap)) continue;
        count++;
        travel += walkFrameSeconds(now, previous) * 5.2;
        previous = now;
      }
      assert.equal(count, Math.min(display, cap || display) * 10, display + 'Hz @ ' + cap);
      assert.ok(Math.abs(travel - 52) < .35);
    }
  }
});

test('no burst after pause, first frame after a cap change or clock reset is immediate', () => {
  const clock = new FrameSchedule();
  assert.ok(clock.ready(100, 30));
  assert.ok(!clock.ready(116, 30));
  assert.ok(clock.ready(10000, 30));
  assert.ok(!clock.ready(10001, 30));
  assert.ok(clock.ready(10002, 60));
  assert.ok(!clock.ready(10003, 60));
  assert.ok(clock.ready(300, 60));
  assert.ok(clock.ready(301, 0));
  assert.ok(clock.ready(302, 30));
});
