// 위치 줄과 행동 줄 (lounge-move-lanes.ts): an action leaves at once even while
// a walking sample is on the wire, and whichever the server commits first, the
// action is never turned away for its sequence; a stale move is dropped
// quietly and sent once more. The real CloudRoom runs against the real cloud
// engine; `serve` answers like hohyeon-api (a CloudError becomes an HTTP error).
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import ts from 'typescript';
import { cloudTransition, commandHash, CloudError } from '../app/lounge-cloud-engine.ts';
import { newLoungeLedger, validateLedger } from '../app/lounge-economy.ts';
import { defaultLook } from '../app/lounge-look.ts';
import { ACCOUNT_IDS } from '../app/lounge-roster.ts';
import { CAS_ATTEMPTS, MOVE_CAS_ATTEMPTS, casAttemptsFor, isMoveCommand, needsPosition } from '../app/lounge-move-lanes.ts';

const NOW = Date.UTC(2026, 11, 12, 4);
let serial = 0;
const flush = async () => { for (let i = 0; i < 12; i++) await Promise.resolve(); };

async function fixture(t) {
  t.mock.timers.enable({ apis: ['setTimeout', 'Date'], now: NOW });
  const member = { id: crypto.randomUUID(), actor: 3, username: ACCOUNT_IDS[3] };
  let world = { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} }, revision = 0;
  const calls = [], key = `__moveLaneTest${++serial}`;
  const channel = { on() { return this; }, subscribe() { return this; }, async unsubscribe() {} };
  class AccountError extends Error { constructor(message, status) { super(message); this.status = status; } }
  globalThis[key] = {
    cloud: { channel: () => channel, realtime: { async setAuth() {} } },
    cloudCall: (_endpoint, body) => new Promise((resolve, reject) => calls.push({ command: structuredClone(body.command), resolve, reject, settled: false })),
    AccountError, apiReply: async () => ({}), cfServer: () => '', noteCfOutage() {}, SERVER_FALLBACK_EVENT: 'test-fallback', setNpcWorld() {}, setServerClockOffset() {},
    friendlyError: (e) => typeof e === 'string' ? e : e?.message ?? 'error',
    lastRoomKey: (id) => `test-room-${id}`, recall: () => null, remember() {},
  };
  const file = new URL('../app/lounge-cloud-room.ts', import.meta.url);
  const stub = 'data:text/javascript;base64,' + Buffer.from(`export const {cloud,cloudCall,AccountError,apiReply,cfServer,noteCfOutage,SERVER_FALLBACK_EVENT,setNpcWorld,setServerClockOffset,friendlyError,lastRoomKey,recall,remember}=globalThis.${key};`).toString('base64');
  const { outputText } = ts.transpileModule(await fs.readFile(file, 'utf8'), { compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.ESNext } });
  const stubbed = new Set(['./lounge-auth', './lounge-npc-schedule', './lounge/feedback', './lounge-settings', './lounge-turn-timer']);
  const source = outputText.replace(/from\s+(['"])([^'"]+)\1/g, (_all, _quote, specifier) => `from ${JSON.stringify(stubbed.has(specifier) ? stub : new URL(specifier + '.ts', file).href)}`);
  const { CloudRoom } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));
  const room = new CloudRoom({ ...member, save: null, revision: 0, updatedAt: '' });
  t.after(() => { room.dispose(); delete globalThis[key]; t.mock.timers.reset(); });
  /** The server commits call `index` now (any order): like hohyeon-api, a CloudError is an HTTP error. */
  async function serve(index) {
    const c = calls[index];
    assert.ok(c && !c.settled, `pending call ${index}`);
    c.settled = true;
    let next;
    try {
      next = cloudTransition(world, member, c.command, await commandHash(c.command), Date.now());
    } catch (e) {
      if (!(e instanceof CloudError)) throw e;
      c.reject(new AccountError(e.message, e.status));
      await flush();
      return { ok: false, http: e.status, error: e.message };
    }
    world = next.state;
    if (next.changed) revision++;
    validateLedger(world.ledger);
    c.resolve({ ...next.response, revision });
    await flush();
    return next.response;
  }
  const joining = room.start('host', 'BEMTADUVLY', defaultLook(3)); await flush();
  await serve(0); await flush(); await serve(1); assert.equal(await joining, true);
  return {
    room, calls, serve, get world() { return world; },
    self: () => room.snapshot().players.find((p) => p.id === member.id),
    pending: () => calls.flatMap((c, i) => (c.settled ? [] : [i])),
    async tick(ms) { t.mock.timers.tick(ms); await flush(); },
  };
}
const STALE = '이미 처리했거나 순서가 지난 요청입니다.';
const kind = (c) => c.command.action?.kind ?? c.command.op;

test('an action leaves at once while a walking sample is still on the wire', async (t) => {
  const h = await fixture(t);
  await h.room.action({ kind: 'move', x: 55, y: 64 }); await h.tick(500);
  assert.equal(kind(h.calls[2]), 'move');
  const status = h.room.life({ kind: 'status', text: '산책 중' }); await flush();
  assert.equal(h.calls.length, 4, 'the action did not wait for the move answer');
  assert.equal(kind(h.calls[3]), 'status');
  assert.ok(h.calls[3].command.sequence > h.calls[2].command.sequence, 'the action outnumbers the move in flight');
  // Served in the order sent: both land.
  assert.equal((await h.serve(2)).ok, true);
  assert.equal((await h.serve(3)).ok, true);
  assert.equal(await status, true);
  assert.equal(h.self().x, 55);
});

test('served the other way round: the action lands, the stale move is dropped quietly and sent once more', async (t) => {
  const h = await fixture(t);
  await h.room.action({ kind: 'move', x: 61, y: 66 }); await h.tick(500);
  const status = h.room.life({ kind: 'status', text: '수확 중' }); await flush();
  const action = await h.serve(3);
  assert.equal(action.ok, true, action.error);
  assert.equal(await status, true);
  const stale = await h.serve(2);
  assert.equal(stale.http, 409, 'the server turns the older move away by its sequence');
  assert.equal(h.room.snapshot().error ?? '', '', 'no toast for a dropped position write');
  assert.equal(h.room.snapshot().link.state, 'ok', 'a dropped move is not a lost connection');
  assert.equal(h.self().x, 61, 'the local prediction is kept');
  await h.tick(500);
  assert.equal(h.calls.length, 5);
  assert.deepEqual(h.calls[4].command.action, { kind: 'move', x: 61, y: 66 }, 'the same sample goes again, unchanged on the wire');
  assert.ok(h.calls[4].command.sequence > h.calls[3].command.sequence);
  assert.notEqual(h.calls[4].command.requestId, h.calls[2].command.requestId);
  assert.equal((await h.serve(4)).ok, true);
  assert.equal(h.self().x, 61);
  const server = h.world.rooms.BEMTADUVLY.snapshot.players.find((p) => p.actor === 3);
  assert.deepEqual([server.x, server.y], [61, 66], 'the server knows where I stopped');
});

test('a sample is sent again only once, and not at all once I walked on', async (t) => {
  const h = await fixture(t);
  await h.room.action({ kind: 'move', x: 40, y: 60 }); await h.tick(500);
  h.room.life({ kind: 'status', text: 'a' }); await flush();
  await h.serve(3); await h.serve(2); await h.tick(500);
  assert.equal(kind(h.calls[4]), 'move', 'first resend');
  h.room.life({ kind: 'status', text: 'b' }); await flush();
  await h.serve(5); assert.equal((await h.serve(4)).http, 409);
  await h.tick(2000);
  assert.equal(h.calls.length, 6, 'no second resend of the same sample');
  // Walked on: the dropped sample is not resent over the newer one.
  await h.room.action({ kind: 'move', x: 45, y: 62 }); await h.tick(500);
  h.room.life({ kind: 'status', text: 'c' }); await flush();
  await h.room.action({ kind: 'move', x: 47, y: 63 });
  await h.serve(7); await h.serve(6); await h.tick(500);
  assert.deepEqual(h.calls[8].command.action, { kind: 'move', x: 47, y: 63 });
});

test('a move never leaves while an action is on the wire', async (t) => {
  const h = await fixture(t);
  const buy = h.room.life({ kind: 'status', text: '구매 중' }); await flush();
  await h.room.action({ kind: 'move', x: 50, y: 70 }); await h.tick(2000);
  assert.equal(h.calls.length, 3, 'the move waits for the action answer');
  await h.serve(2); assert.equal(await buy, true); await flush();
  assert.equal(kind(h.calls[3]), 'move');
  assert.ok(h.calls[3].command.sequence > h.calls[2].command.sequence);
});

test('an action the server checks against my position waits for the last sample', async (t) => {
  const h = await fixture(t);
  await h.room.action({ kind: 'move', x: 52, y: 61 });
  const talk = h.room.life({ kind: 'npcSocial', npc: 'nana', op: 'talk' }); await flush();
  assert.equal(h.calls.length, 3, 'the pending sample was flushed at once, the talk waits');
  assert.equal(kind(h.calls[2]), 'move');
  await h.serve(2); await flush();
  assert.equal(kind(h.calls[3]), 'npcSocial');
  assert.ok(h.calls[3].command.sequence > h.calls[2].command.sequence);
  await h.serve(3); await talk;
});

test('any interleaving and any server order: no action is ever turned away for its sequence', async (t) => {
  const h = await fixture(t);
  let seed = 7;
  const rand = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
  const actionCalls = new Set();
  for (let step = 0; step < 160; step++) {
    const r = rand();
    if (r < 0.35) await h.room.action({ kind: 'move', x: 20 + Math.floor(rand() * 60), y: 50 + Math.floor(rand() * 35) });
    else if (r < 0.5) {
      void h.room.life({ kind: 'status', text: 's' + step });
      await flush();
    } else if (r < 0.65) await h.tick(250);
    else {
      const open = h.pending();
      if (open.length) {
        const i = open[Math.floor(rand() * open.length)];
        const isAction = kind(h.calls[i]) === 'status';
        if (isAction) actionCalls.add(i);
        const res = await h.serve(i);
        // (A status may still be refused for its own reasons, e.g. written too often.)
        if (isAction) assert.ok(res.http === undefined && res.error !== STALE, `action ${i}: ${res.error}`);
        else assert.ok(res.ok || res.http === 409, `move ${i}: ${res.error}`);
      }
    }
    // At most one action and one move on the wire, and the action is numbered above the move.
    const open = h.pending().map((i) => h.calls[i]);
    const acts = open.filter((c) => kind(c) !== 'move'), moves = open.filter((c) => kind(c) === 'move');
    assert.ok(acts.length <= 1 && moves.length <= 1, `step ${step}: ${open.map(kind).join(",")}`);
    if (acts.length && moves.length) assert.ok(acts[0].command.sequence > moves[0].command.sequence);
  }
  while (h.pending().length) {
    for (const i of h.pending()) {
      const res = await h.serve(i);
      if (kind(h.calls[i]) === 'status') assert.ok(res.http === undefined && res.error !== STALE, res.error);
    }
    await h.tick(1000);
  }
  assert.ok(actionCalls.size > 10, 'the schedule exercised many actions');
  assert.equal(h.room.snapshot().link.state, 'ok');
});

test('server lane rules: a move gives its CAS up early, actions keep the full budget', () => {
  assert.equal(casAttemptsFor({ op: 'action', action: { kind: 'move', x: 1, y: 2 } }), MOVE_CAS_ATTEMPTS);
  assert.equal(casAttemptsFor({ op: 'action', action: { kind: 'harvest' } }), CAS_ATTEMPTS);
  assert.equal(casAttemptsFor({ op: 'read' }), CAS_ATTEMPTS);
  assert.ok(MOVE_CAS_ATTEMPTS < CAS_ATTEMPTS && MOVE_CAS_ATTEMPTS >= 2);
  for (const bad of [null, 'move', { op: 'move' }, { op: 'action' }, { op: 'action', action: 'move' }]) assert.equal(isMoveCommand(bad), false);
  for (const k of ['portal', 'anglerCast', 'iceDrill', 'driftPick', 'npcSocial', 'npcChat', 'companion', 'birthdayCheer', 'seaView', 'buyFurniture', 'upgradeHouse'])
    assert.equal(needsPosition({ kind: k }), true, k);
  for (const k of ['harvest', 'plant', 'water', 'buy', 'sell', 'status', 'move', 'area'])
    assert.equal(needsPosition({ kind: k }), false, k);
  assert.equal(needsPosition(null), false);
});

test('the Edge function uses the lane rule (attempts and a quiet 409 for a dropped move)', async () => {
  const src = await fs.readFile(new URL('../supabase/functions/hohyeon-api/index.ts', import.meta.url), 'utf8');
  assert.match(src, /const attempts = casAttemptsFor\(b\.command\)/);
  assert.match(src, /attempt < attempts/);
  assert.match(src, /isMoveCommand\(b\.command\)[\s\S]{0,300}HttpError\([^)]*409\)/);
});
