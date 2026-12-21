import test from 'node:test';
import assert from 'node:assert/strict';
import { TravelResolution } from '../app/lounge-travel-resolution.ts';
import { readSettings } from '../app/lounge-settings.ts';

function route(base = 1, width = 1920, height = 1080) {
  const travel = new TravelResolution();
  travel.reset(base, width, height);
  let t = 0;
  const frame = (dt, moving = true, cap = 0, enabled = true) => travel.sample(t += dt, moving, cap, enabled);
  const run = (n, ...args) => Array.from({length: n}, () => frame(...args));
  return { frame, run, travel };
}

test('brief hitches, screen changes, 30 fps cap and ordinary walking do not reduce quality', () => {
  const { frame, run } = route();
  for (const d of [4000, 68, 24, 105, 2200, 210]) {
    assert.equal(frame(d), 1);
    assert.ok(run(60, 16.7).every((s) => s === 1));
  }
  assert.ok(run(120, 34, true, 30).every((s) => s === 1));
  assert.ok(run(60, 38, true, 30).every((s) => s === 1));
});

test('sustained stalls reduce the 3D buffer, holding across short stops, then restore at rest', () => {
  const { frame, run } = route();
  assert.equal(run(14, 60).at(-1), 0.72);
  assert.equal(frame(500, false), 0.72);
  assert.equal(frame(350), 0.72);
  assert.equal(frame(1700, false), 0.72);
  assert.equal(frame(101, false), 1);
  assert.equal(run(14, 60).at(-1), 0.72);
  assert.equal(frame(17, true, 0, false), 1);
  assert.equal(run(40, 150, true, 0, false).at(-1), 1);
});

test('three late frames downshift by one step, recovery requires sustained headroom', () => {
  const { run } = route();
  run(4, 70);
  assert.equal(run(37, 16).at(-1), 0.86);
  assert.equal(run(360, 16.67).at(-1), 0.86);
  assert.equal(run(300, 16.67).at(-1), 1);
});

test('repeated missed refreshes on 60 Hz count even below 35 ms, occasional ones do not', () => {
  const { frame } = route();
  frame(16);
  for (let i = 0; i < 90; i++) assert.equal(frame(i % 10 ? 16.67 : 33.33), 1);
  let ratio = 1;
  for (let i = 0; i < 36; i++) ratio = frame(i % 4 ? 16.67 : 33.33, true, 60);
  assert.equal(ratio, 0.86);
  // Occasional misses at this scale prevent a hasty jump back up.
  for (let i = 0; i < 600; i++) assert.equal(frame(i % 10 ? 16.67 : 33.33), 0.86);
  assert.equal(frame(1900, false), 1);
  for (let i = 0; i < 90; i++) assert.equal(frame(33.33, true, 30), 1);
});

test('only sustained overload at 72% can reach the 648p floor on FHD', () => {
  const { frame, run } = route();
  assert.equal(run(14, 60).at(-1), 0.72);
  assert.ok(run(20, 60).every((v) => v === 0.72));
  assert.equal(run(30, 60).at(-1), 0.60);
  assert.equal(frame(1801, false), 1);
  const hd = route(1, 1600, 900);
  assert.equal(hd.run(100, 60).at(-1), 0.72);
});

test('avoid a buffer resize in the middle of a stall without starving a slow device', () => {
  const a = route();
  assert.equal(a.run(9, 100).at(-1), 1);
  assert.equal(a.frame(16.67), 0.72);
  const b = route();
  assert.equal(b.run(10, 100).at(-1), 1);
  assert.equal(b.frame(100), 0.72);
  assert.equal(b.frame(30, true, 0, false), 1);
});

test('small buffers keep a readable minimum and a resize resets the frame history', () => {
  const { travel, run } = route(1, 1280, 720);
  assert.equal(run(30, 80).at(-1), 0.9);
  travel.reset(1, 960, 540);
  assert.ok(run(100, 60).every((scale) => scale === 1));
  travel.reset(1.5, 1536, 864);
  assert.equal(run(1, 120).at(-1), 1.5);
  assert.equal(run(20, 88).at(-1), 1.5 * 0.72);
});

test('pre-patch preferences keep their preset and can opt out locally', () => {
  const old = readSettings('{"version":2,"quality":"high","fpsCap":30}');
  assert.equal(old.quality, 'high');
  assert.equal(old.smoothTravel, true);
  assert.equal(readSettings(JSON.stringify({...old, smoothTravel:false})).smoothTravel, false);
});
