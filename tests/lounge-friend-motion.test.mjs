import test from 'node:test';
import assert from 'node:assert/strict';
import { FriendMotion, FriendTrack, feedTrack, EXTRAPOLATE_MS } from '../app/lounge-friend-motion.ts';

/** Deterministic jitter. */
function rng(seed) {
  let s = seed >>> 0;
  return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 2 ** 32);
}

/**
 * A friend walks along x at `speed` units/s, sampled every `gap` ms on their
 * clock; each sample arrives after latency base ± jitter (uniform). The
 * receiver draws at 60 fps. Returns per-frame speeds while walking and the
 * lag behind the true position.
 */
function simulate({ gap = 160, base = 40, jitter = 20, timed = true, walkMs = 8000, seed = 1, stopAt = Infinity } = {}) {
  const motion = new FriendMotion(() => 0);
  const track = new FriendTrack({ snap: 8, walkSpeed: 5.2 });
  const r = rng(seed);
  const speed = 5.2;
  const truth = (t) => Math.min(t, stopAt) * speed / 1000;
  const arrivals = [];
  const senderStart = 5000; // sender's own clock is offset from ours
  for (let t = 0; t <= walkMs; t += gap) {
    const still = t >= stopAt;
    arrivals.push({ at: t, arrive: 1000 + t + base + (r() * 2 - 1) * jitter, x: truth(t), still });
    if (still) break;
  }
  arrivals.sort((a, b) => a.arrive - b.arrive);
  const frames = [];
  let taken = 0;
  let k = 0;
  let prev = null;
  for (let now = 1000; now < 1000 + walkMs + 1500; now += 1000 / 60) {
    while (k < arrivals.length && arrivals[k].arrive <= now) {
      const a = arrivals[k++];
      motion.note('f', { x: a.x, y: 0, area: 'village' }, timed ? { at: senderStart + a.at, still: a.still } : undefined, a.arrive);
    }
    taken = feedTrack(track, 'f', taken, { area: 'village' }, (p) => ({ x: p.x, z: p.y }), { x: 0, y: 0 }, motion, now);
    const f = track.step(now);
    if (prev) frames.push({ now, x: f.x, speed: f.speed, moved: (f.x - prev.x) / (1000 / 60) * 1000, lag: truth(now - 1000) - f.x });
    prev = f;
  }
  return { frames, track };
}

function stats(frames, from, to) {
  const w = frames.filter((f) => f.now >= from && f.now <= to);
  const speeds = w.map((f) => f.moved);
  const mean = speeds.reduce((a, b) => a + b, 0) / speeds.length;
  const sd = Math.sqrt(speeds.reduce((a, b) => a + (b - mean) ** 2, 0) / speeds.length);
  let stops = 0, stopped = false;
  for (const s of speeds) {
    if (s < 0.5 && !stopped) stops++;
    stopped = s < 0.5;
  }
  const lag = w.reduce((a, f) => a + f.lag, 0) / w.length;
  return { mean, cv: sd / mean, stops, lag };
}

test('steady walk with jitter: no stops, steady speed, bounded lag', () => {
  for (const [base, jitter] of [[40, 20], [100, 40]]) {
    const { frames } = simulate({ base, jitter });
    const s = stats(frames, 2500, 8500);
    assert.equal(s.stops, 0, `stops at ${base}±${jitter}`);
    assert.ok(s.cv < 0.08, `speed cv ${s.cv} at ${base}±${jitter}`);
    assert.ok(Math.abs(s.mean - 5.2) < 0.3, `mean ${s.mean}`);
    // lag in units: delay × speed; delay should stay under ~0.5 s here
    assert.ok(s.lag < 5.2 * 0.5, `lag ${s.lag}`);
  }
});

test('stop sample: no overshoot past where the friend stopped', () => {
  const { frames } = simulate({ stopAt: 3000 });
  const end = 3000 * 5.2 / 1000;
  const max = Math.max(...frames.map((f) => f.x));
  assert.ok(max <= end + 0.05, `overshoot ${max - end}`);
  assert.ok(Math.abs(frames.at(-1).x - end) < 0.01);
  assert.equal(frames.at(-1).speed, 0);
});

test('empty buffer: extrapolates briefly, then settles back on the last sample', () => {
  const t = new FriendTrack({ snap: 8, walkSpeed: 5.2 });
  for (let i = 0; i <= 10; i++) t.push({ x: i * 0.8, z: 0 }, { t: i * 160, late: 40, timed: true });
  let maxX = 0;
  let f;
  for (let now = 160 * 10; now < 160 * 10 + 3000; now += 16) {
    f = t.step(now);
    maxX = Math.max(maxX, f.x);
  }
  // At most EXTRAPOLATE_MS at full speed plus the ease.
  assert.ok(maxX - 8 <= (5 * (EXTRAPOLATE_MS + 100)) / 1000 + 0.01, `extrapolated ${maxX - 8}`);
  assert.ok(Math.abs(f.x - 8) < 0.01, `settled at ${f.x}`);
});

test('a teleport moves at once', () => {
  const t = new FriendTrack({ snap: 8, walkSpeed: 5.2 });
  t.push({ x: 0, z: 0 }, { t: 0, timed: true });
  t.step(10);
  t.push({ x: 50, z: 0 }, { t: 160, timed: true });
  const f = t.step(20);
  assert.equal(f.x, 50);
  assert.equal(f.snapped, true);
});

test('sparse untimed samples (HTTP hints every 2 s) fall back to following', () => {
  const t = new FriendTrack({ snap: 30, walkSpeed: 5.2 });
  for (let i = 0; i < 6; i++) t.push({ x: i * 10, z: 0 }, { t: i * 2000 });
  assert.equal(t.following, true);
  // Walks there at the old catch-up speed instead of waiting seconds.
  let f;
  for (let now = 10000; now < 12500; now += 16) f = t.step(now);
  assert.ok(Math.abs(f.x - 50) < 0.05, `reached ${f.x}`);
});

test('untimed samples every ~500 ms (HTTP mover) still play without stops', () => {
  const { frames, track } = simulate({ gap: 520, base: 150, jitter: 60, timed: false });
  assert.equal(track.following, false);
  const s = stats(frames, 3000, 8500);
  assert.equal(s.stops, 0);
});

test('registry: sender clock mapping removes arrival jitter; repeats and reloads', () => {
  const m = new FriendMotion(() => 0);
  const a = m.note('f', { x: 1, y: 1 }, { at: 10000 }, 500);
  const b = m.note('f', { x: 2, y: 1 }, { at: 10160 }, 760); // 100 ms late
  const c = m.note('f', { x: 3, y: 1 }, { at: 10320 }, 820); // early: offset drops
  // Spacing follows the sender clock (the offset may only creep up 2 % of a gap).
  assert.ok(Math.abs(b.t - a.t - 160) < 5);
  assert.ok(Math.abs(b.late - 100) < 5);
  assert.ok(c.t > b.t && c.late === 0);
  assert.equal(m.note('f', { x: 9, y: 9 }, { at: 10160 }, 900), null, 'older sample dropped');
  // reload: the sender clock starts over
  const d = m.note('f', { x: 4, y: 1 }, { at: 30 }, 2000);
  assert.ok(d && d.t > c.t);
  assert.equal(m.since('f', b.seq).length, 2);
  // reads are shadowed by fresh pushes while live, but a new place goes through
  assert.equal(m.noteRead('f', { x: 7, y: 7 }, true, 2100), null);
  assert.ok(m.noteRead('f', { x: 7, y: 7, area: 'farm' }, true, 2100));
  assert.ok(m.rate(3000, 2100) > 0);
});
