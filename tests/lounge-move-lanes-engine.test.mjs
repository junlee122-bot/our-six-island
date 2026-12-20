// needsPosition (lounge-move-lanes.ts) against the cloud engine itself: every
// place in cloudTransition that reads my coordinates (player.x / player.y, or
// hands the player object to a helper such as castReachOk, nearPortal,
// atHubCounter) must be guarded by an action that needsPosition flushes the
// walking sample for. And every kind on the list must still have such a
// check (no stale entries). A new coordinate check behind an unknown guard
// fails here with its line, so the list is reviewed before it ships.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import { POSITION_KINDS, needsPosition } from '../app/lounge-move-lanes.ts';
import { hubCounterFor } from '../app/lounge-hub-counters.ts';
import { FISHX_ACTION_KINDS, fishxActionPlace } from '../app/lounge-fish-together-data.ts';

const SRC = await fs.readFile(new URL('../app/lounge-cloud-engine.ts', import.meta.url), 'utf8');
const LINES = SRC.split('\n');
/** The kinds hubCounterFor answers for, read from its own source (and checked against it). */
const HUB_COUNTER_KINDS = [...(await fs.readFile(new URL('../app/lounge-hub-counters.ts', import.meta.url), 'utf8'))
  .match(/export function hubCounterFor[\s\S]*?\n\}/)[0].matchAll(/kind === '(\w+)'/g)].map((m) => m[1]);
assert.ok(HUB_COUNTER_KINDS.length >= 4 && HUB_COUNTER_KINDS.every((k) => hubCounterFor(k)), 'hub counter kinds read');

/** Cover the single-request entry point and the shared transaction body. */
function transitionRange() {
  const start = LINES.findIndex((l) => l.startsWith('export function cloudTransition('));
  assert.ok(start > 0, 'cloudTransition found');
  const stage = LINES.findIndex((l) => l.startsWith('export function stageCloudTransition('));
  assert.ok(stage > start, 'shared transaction follows cloudTransition');
  let end = LINES.findIndex((l, i) => i > stage && /^(export |function |const |\/\*\*)/.test(l));
  if (end < 0) end = LINES.length;
  return [start, end];
}

/** A line that reads my position: x/y directly, or the whole player handed to a helper. */
const PLAYER_ARG = /[(,]\s*(player!?|aboard)\s*[,)]/;
const FIND_ARG = /[(,]\s*entry\?\.snapshot\.players\.find\(\(p\) => p\.id === member\.id\)\)/;
const isSink = (line) => /\b(player|aboard)!?\.(x|y)\b/.test(line) || PLAYER_ARG.test(line) || FIND_ARG.test(line);

/** What the guard text names: literal kinds, and action predicates. */
function guardOf(text) {
  const kinds = [...text.matchAll(/kind === '(\w+)'/g)].map((m) => m[1]);
  for (const m of text.matchAll(/\[([^\]]*)\]\.includes\([^)]*\bkind\b/g)) kinds.push(...[...m[1].matchAll(/'(\w+)'/g)].map((k) => k[1]));
  const predicates = [...text.matchAll(/\b(is[A-Z]\w*Action|hubCounterFor)\(/g)].map((m) => m[1]);
  return { kinds, predicates };
}

const indent = (l) => l.match(/^\s*/)[0].length;

/**
 * The guard of a sink: the text from its innermost enclosing block header down
 * to the sink (so `const counter = hubCounterFor(…)` above an `if` counts); if
 * that names no action, the next enclosing header out, and so on.
 */
function guardFor(i, start) {
  let level = indent(LINES[i]), from = i;
  const own = guardOf(LINES[i]);
  if (own.kinds.length || own.predicates.length) return { ...own, line: i };
  for (let j = i - 1; j > start; j--) {
    const l = LINES[j];
    if (!l.trim() || indent(l) >= level || !/\{\s*$/.test(l)) continue;
    const g = guardOf(LINES.slice(j, from + 1).join('\n'));
    if (g.kinds.length || g.predicates.length) return { ...g, line: j };
    level = indent(l);
    from = j;
  }
  return null;
}

/** Predicates a coordinate check may hide behind, and how needsPosition covers each. */
const PREDICATES = {
  hubCounterFor: () => HUB_COUNTER_KINDS.map((kind) => ({ kind })),
  // Only the 빈 유리병 actions with a shore spot are checked against where I stand.
  isFishxAction: () => FISHX_ACTION_KINDS.map((kind) => ({ kind, spot: 'river' })).filter((a) => { const p = fishxActionPlace(a); return !!p && 'spot' in p; }),
};

function sinks() {
  const [start, end] = transitionRange();
  const found = [];
  for (let i = start; i < end; i++) if (isSink(LINES[i])) found.push({ i, guard: guardFor(i, start) });
  return found;
}

test('the scan finds the coordinate checks it is meant to (so a silent miss cannot pass)', () => {
  const at = sinks().map((s) => LINES[s.i]);
  for (const helper of ['nearPortal(', 'castReachOk(', 'iceHoleAt(', 'driftPointAt(', 'atHubCounter(', 'nearBalcony(', 'x: player.x'])
    assert.ok(at.some((l) => l.includes(helper)), `found a check using ${helper}`);
  assert.ok(at.length >= 10, `${at.length} coordinate checks`);
});

test('every coordinate check in cloudTransition sits behind an action needsPosition flushes for', () => {
  const missing = [];
  for (const { i, guard } of sinks()) {
    const where = `lounge-cloud-engine.ts:${i + 1}: ${LINES[i].trim().slice(0, 110)}`;
    if (!guard) { missing.push(`${where}\n    no action kind or predicate guards it`); continue; }
    for (const kind of guard.kinds)
      if (!needsPosition({ kind })) missing.push(`${where}\n    guarded by kind '${kind}', which needsPosition does not flush for`);
    // A literal kind next to its predicate (driftPick inside isFishWatersAction) is the narrower guard.
    if (guard.kinds.length) continue;
    for (const p of guard.predicates) {
      if (!PREDICATES[p]) { missing.push(`${where}\n    guarded by ${p}(…): add its kinds to needsPosition, then list the predicate in this test`); continue; }
      for (const a of PREDICATES[p]()) if (!needsPosition(a)) missing.push(`${where}\n    ${p} kind '${a.kind}' is not flushed for`);
    }
  }
  assert.deepEqual(missing, [], 'add these to POSITION_KINDS in app/lounge-move-lanes.ts:\n  ' + missing.join('\n  '));
});

test('every kind on the list still has a coordinate check in the engine (no stale entries)', () => {
  const guarded = new Set(sinks().flatMap((s) => s.guard?.kinds ?? []));
  const stale = [...POSITION_KINDS].filter((k) => !guarded.has(k));
  assert.deepEqual(stale, [], 'these no longer read my position in cloudTransition: drop them from POSITION_KINDS');
});

test('the predicates the list relies on still cover what the engine checks', () => {
  for (const kind of HUB_COUNTER_KINDS) assert.equal(needsPosition({ kind }), true, kind);
  assert.equal(needsPosition({ kind: 'bottleLaunch', spot: 'river' }), true);
  // Area-only fishx (the bottle shop) and reading a bottle need no position.
  assert.equal(needsPosition({ kind: 'bottleBuy' }), false);
  assert.equal(needsPosition({ kind: 'bottleRead', id: 'x' }), false);
});
