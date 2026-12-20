// Server M2 (village WebSocket): position pushes and their scope, view pushes
// after durable changes, action answers, waking from hibernation, usage of
// WebSocket messages (server/src/core.ts with fake peers and a fake Supabase);
// the client socket (app/lounge-village-socket.ts) with a fake WebSocket:
// answers, pushes, reconnect, timeout; the Supabase fallback
// (app/lounge-server-pick.ts); and CloudRoom over the socket.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import ts from 'typescript';
import { VillageCore, slimMoveReply, samePlace, WS_MESSAGES_PER_REQUEST } from '../server/src/core.ts';
import { newLoungeLedger, validateLedger } from '../app/lounge-economy.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';
import { cloudTransition, commandHash, CloudError } from '../app/lounge-cloud-engine.ts';
import { defaultLook } from '../app/lounge-look.ts';
import { VillageSocket, SocketDown, reconnectDelay } from '../app/lounge-village-socket.ts';
import { chosenServer, ServerFallback, FALLBACK_AFTER, SERVER_KEY } from '../app/lounge-server-pick.ts';

const T0 = Date.parse('2026-09-23T03:00:00Z');
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
const token = (sid) => `${b64({ alg: 'none' })}.${b64({ session_id: sid, exp: (T0 + 3600e3) / 1000 })}.sig`;

function fakeSupabase() {
  const sb = {
    row: { revision: 10, state: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} } },
    calls: [],
    members: new Map(),
    sessions: new Map(),
    async rpc(name, args = {}) {
      sb.calls.push(name);
      if (name === 'hh_world_read') return structuredClone(sb.row);
      if (name === 'hh_world_commit') {
        if (args.p_expected !== sb.row.revision) return null;
        sb.row = { revision: sb.row.revision + 1, state: structuredClone(args.p_state) };
        return sb.row.revision;
      }
      if (name === 'hh_session_member') {
        const m = sb.members.get(args.p_uid);
        return m && [...sb.sessions.values()].some((s) => s.uid === args.p_uid && s.sid === args.p_session) ? structuredClone(m) : null;
      }
      throw new Error('unexpected rpc ' + name);
    },
    async getUser(t) {
      const s = sb.sessions.get(t);
      return s ? { id: s.uid } : null;
    },
    async broadcast() {},
    addPlayer(actor) {
      const uid = crypto.randomUUID(),
        sid = crypto.randomUUID(),
        t = token(sid);
      sb.members.set(uid, { user_id: uid, username: ACCOUNT_IDS[actor], actor, save: null, save_revision: 0, updated_at: '2026-09-01', activated: true });
      sb.sessions.set(t, { uid, sid });
      return { uid, token: t, auth: 'Bearer ' + t, connection: crypto.randomUUID(), sequence: 0, epoch: 0, code: '', key: 'ws-' + actor, inbox: [] };
    },
  };
  return sb;
}

/** Core with fake peers (one socket per player) and a fake DO storage. */
function village(sb, clock, players, storage = new Map(), opt = {}) {
  const timers = [];
  const deps = {
    rpc: sb.rpc,
    getUser: sb.getUser,
    broadcast: sb.broadcast,
    now: () => clock.now,
    setTimer: (fn, ms) => {
      const t = { fn, at: clock.now + ms, done: false };
      timers.push(t);
      return t;
    },
    clearTimer: (t) => {
      if (t) t.done = true;
    },
    scheduleFlush: () => {},
    usageStore: { get: async (k) => storage.get(k), put: async (k, v) => void storage.set(k, structuredClone(v)) },
    snapshotStore: { load: async () => structuredClone(storage.get('snapshot')), save: async (s) => void storage.set('snapshot', structuredClone(s)) },
    peers: () =>
      players.map((p) => ({
        key: p.key,
        uid: p.uid,
        token: p.token,
        code: p.code || null,
        connection: p.connection,
        send: (m) => p.inbox.push(structuredClone(m)),
      })),
    log: () => {},
  };
  const core = new VillageCore(deps, opt);
  /** Runs due timers (snapshot saves, coalesced pushes) and waits for them. */
  const run = async (ms = 0) => {
    clock.now += ms;
    for (const t of timers) if (!t.done && t.at <= clock.now) {
      t.done = true;
      t.fn();
    }
    // Pushes hash commands (crypto.subtle runs off-thread): give them real time.
    for (let i = 0; i < 25; i++) await new Promise((r) => setTimeout(r, 2));
  };
  return { core, timers, storage, run };
}

/** A world command as a socket sends it (origin = the player's socket key). */
async function send(core, p, op, extra = {}) {
  const command = {
    op,
    connection: p.connection,
    code: p.code,
    ...(!['read', 'wallet'].includes(op) ? { requestId: crypto.randomUUID(), sequence: ++p.sequence } : {}),
    ...(['open', 'join'].includes(op) ? { epoch: p.epoch } : {}),
    ...extra,
  };
  const r = await core.handle({ op: 'world', command }, p.auth, undefined, p.key);
  if (r.status === 200) {
    p.epoch = r.data.epoch ?? p.epoch;
    if (r.data.code) p.code = r.data.code;
  }
  return r;
}

async function twoInVillage(opt) {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    a = sb.addPlayer(0),
    b = sb.addPlayer(1),
    v = village(sb, clock, [a, b], undefined, opt);
  assert.equal((await send(v.core, a, 'open', { code: 'BEMTADUVLY', look: defaultLook(0) })).status, 200);
  assert.equal((await send(v.core, b, 'open', { code: 'BEMTADUVLY', look: defaultLook(1) })).status, 200);
  await v.run(100);
  a.inbox.length = b.inbox.length = 0;
  return { sb, clock, a, b, ...v };
}

test('eight simultaneous wallets share an in-flight check, a later wallet checks again', async () => {
  const sb = fakeSupabase(), clock = { now: T0 };
  const players = Array.from({ length: 8 }, (_, i) => sb.addPlayer(i));
  const { core } = village(sb, clock, players, undefined, { worldRefreshMs: 10000 });
  await send(core, players[0], 'wallet');
  const reads = () => sb.calls.filter(c => c === 'hh_world_read').length;
  const before = reads();
  const gate = Promise.withResolvers(), queued = Promise.withResolvers();
  const locked = core.locked.bind(core);
  let waiting = 0;
  const barrier = locked(() => gate.promise);
  core.locked = fn => {
    const pending = locked(fn);
    if (++waiting === players.length) queued.resolve();
    return pending;
  };
  const replies = Promise.all(players.map(p => send(core, p, 'wallet', { connection: undefined })));
  await queued.promise;
  gate.resolve();
  await barrier;
  assert.ok((await replies).every(r => r.status === 200));
  assert.equal(reads(), before + 1);
  await send(core, players[0], 'wallet', { connection: undefined });
  assert.equal(reads(), before + 2);
});

test('eight sockets: a walk finishes during the coalescing window, seven purchases share one save', async () => {
  const sb = fakeSupabase(), clock = { now: T0 };
  const players = Array.from({ length: 8 }, (_, i) => sb.addPlayer(i));
  const { core, timers, run } = village(sb, clock, players, undefined, { orderWindowMs: 36 });
  const commits = () => sb.calls.filter(c => c === 'hh_world_commit').length;
  const order = core.order.bind(core);
  let admit;
  core.order = item => {
    const reply = order(item);
    admit();
    return reply;
  };
  // Dispatch in a known order while only the fake coalescing timer is held.
  async function wave(op, extra, buyers = 8) {
    const requests = [];
    for (const [i, p] of players.entries()) {
      const ready = Promise.withResolvers();
      admit = ready.resolve;
      const request = send(core, p, op, extra(i));
      requests.push(request);
      await Promise.race([request, ready.promise]);
    }
    const timer = timers.find(t => !t.done && t.at === clock.now + 36);
    assert.ok(timer);
    if (buyers === 7) {
      const early = await requests[7];
      assert.ok(early.data.ok);
      assert.equal(early.data.life, undefined);
      assert.equal(early.data.revision, sb.row.revision + 0.001);
    }
    timer.done = true;
    const before = commits();
    timer.fn();
    const replies = await Promise.all(requests);
    assert.ok(replies.every(r => r.status === 200 && r.data.ok));
    assert.equal(commits(), before + 1);
    assert.ok(replies.slice(0, buyers).every(r => r.data.revision === sb.row.revision));
    return replies;
  }
  await send(core, players[0], 'wallet');
  const opened = await wave('open', () => ({ code: 'BEMTADUVLY' }));
  assert.ok(opened.every(r => r.data.packet.players.length === 8));
  await wave('action', () => ({ action: { kind: 'area', area: 'market', x: 0, y: 0 } }));
  const buying = await wave('action', i => ({ action: i < 7
    ? { kind: 'buy', item: 'seed-carrot', at: 'general', n: i + 1 }
    : { kind: 'move', x: 45, y: 55 } }), 7);
  assert.deepEqual(buying.slice(0, 7).map(r => r.data.life.me.bag.seeds.carrot), [4,5,6,7,8,9,10]);
  assert.equal(buying[0].data.packet.players.find(p => p.id === players[7].uid).x, 45);
  assert.ok(players[0].inbox.some(m => m.t === 'pos' && m.id === players[7].uid));
  await run(50);
  assert.ok(players.slice(0,7).every(p => !p.inbox.some(m => m.t === 'view')), 'buyers already have the final view');
  assert.ok(!players[7].inbox.some(m => m.t === 'view'), 'private seed purchases do not broadcast just because a friend walked');
  const publicAction = send(core, players[0], 'action', { action: { kind: 'daily' } });
  assert.ok((await publicAction).data.ok);
  await run(50);
  assert.ok(players[7].inbox.some(m => m.t === 'view' && m.data.life.me.bag.seeds.carrot === 3),
    'public changes still deliver the walker’s own private view');
  const before = commits();
  const alone = await send(core, players[7], 'action', { action: { kind: 'move', x: 46, y: 55 } });
  assert.equal(alone.data.ok, true);
  assert.equal(alone.data.packet, undefined);
  assert.equal(alone.data.life, undefined);
  assert.equal(commits(), before);
});

// Hold just the next DB write. The promise cannot finish until we release
// it, so an early receipt actually proves concurrency, regardless of CPU speed.
async function heldPurchase() {
  const v = await twoInVillage();
  const { core, a, b, run } = v;
  for (const p of [a,b]) {
    const r = await send(core, p, 'action', { action: { kind: 'area', area: 'market', x: 0, y: 0 } });
    assert.ok(r.data.ok);
  }
  await run(50);
  a.inbox.length = b.inbox.length = 0;
  const entered = Promise.withResolvers(), release = Promise.withResolvers();
  const rpc = core.deps.rpc;
  core.deps.rpc = async (name, args) => {
    if (name === 'hh_world_commit') {
      core.deps.rpc = rpc;
      entered.resolve(args.p_state);
      await release.promise;
    }
    return rpc(name, args);
  };
  const spot = state => state.rooms[b.code].snapshot.players.find(p => p.id === b.uid);
  const order = { requestId: crypto.randomUUID(), sequence: a.sequence + 1,
    action: { kind: 'buy', at: 'general', item: 'seed-carrot', n: 1 } };
  const purchase = send(core, a, 'action', order);
  const draft = await entered.promise;
  return { ...v, spot, order, draft, release, purchase };
}

test('walks overtake a held purchase, never expose it and survive the next flush and retry', async () => {
  const { a, b, core, sb, release, spot, purchase, draft, storage, run } = await heldPurchase();
  const original = structuredClone(draft);
  const revision = sb.row.revision;
  assert.notDeepEqual(draft.ledger, sb.row.state.ledger);
  const step = { requestId: crypto.randomUUID(), sequence: b.sequence + 2, action: { kind: 'move', x: 56, y: 68 } };
  const one = await send(core, b, 'action', { action: { kind: 'move', x: 53, y: 66 } });
  const two = await send(core, b, 'action', step);
  assert.deepEqual([one.data.revision, two.data.revision], [revision + .001, revision + .002]);
  assert.equal(two.data.wallet, undefined);
  assert.equal(two.data.packet, undefined);
  assert.deepEqual(a.inbox.filter(m => m.t === 'pos').map(m => m.x), [53, 56]);
  assert.deepEqual(core.hot.state.ledger, sb.row.state.ledger);
  assert.deepEqual(draft, original);
  assert.equal(spot(core.hot.state).x, 56);
  release.resolve();
  const saved = await purchase;
  assert.ok(saved.data.ok);
  assert.equal(saved.data.life.me.bag.seeds.carrot, 4);
  assert.equal(saved.data.packet.players.find(p => p.id === b.uid).x, 56);
  assert.equal(saved.data.revision, revision + 1.002);
  assert.deepEqual(sb.row.state, original, 'no change to the RPC body');
  assert.equal(core.volatileSteps, 2);
  assert.ok(core.dirtySince);
  await run(3001);
  assert.equal(spot(storage.get('snapshot').state).x, 56);
  await core.flush();
  assert.equal(spot(sb.row.state).x, 56);
  assert.equal(sb.row.state.rooms[b.code].leases[b.uid].sequence, step.sequence);
  const replay = await send(core, b, 'action', step);
  assert.ok(replay.data.ok);
  assert.equal(core.volatileSteps, 0);
  assert.deepEqual(core.hot.state.ledger, original.ledger);
});

test('the buyer’s own movement stays ordered and an invalid lease never sends a position', async () => {
  const { a, b, core, release, purchase } = await heldPurchase();
  const ownWalk = send(core, a, 'action', { action: { kind: 'move', x: 50, y: 70 } });
  const otherDevice = send(core, b, 'action', { connection: crypto.randomUUID(), action: { kind: 'move', x: 69, y: 80 } });
  // Wait until both commands have reached the order barrier.
  for (let i = 0; i < 100 && core.writing.size < 3; ++i) await new Promise(r => setTimeout(r, 2));
  assert.equal(core.writing.size, 3);
  assert.deepEqual([...a.inbox, ...b.inbox], []);
  release.resolve();
  const [saved, moved, invalid] = await Promise.all([purchase, ownWalk, otherDevice]);
  assert.ok(saved.data.ok && moved.data.ok);
  assert.ok(moved.data.revision > saved.data.revision);
  assert.equal(invalid.data.ok, false);
  assert.ok(!a.inbox.some(m => m.t === 'pos' && m.x === 69));
});

test('a refresh crossing the order timer preserves a walk even before the first CAS', async () => {
  const { core, a, b, sb, clock, run } = await twoInVillage({ worldRefreshMs: 10000 });
  for (const p of [a,b]) {
    const r = await send(core, p, 'action', { action: { kind: 'area', area: 'market', x: 0, y: 0 } });
    assert.ok(r.data.ok);
  }
  await run(50);
  core.opt.orderWindowMs = 36;
  clock.now = core.hot.loadedAt + 9995;
  const timer = Promise.withResolvers(), set = core.deps.setTimer;
  core.deps.setTimer = (fn, ms) => ms === 12 ? timer.resolve(fn) : set(fn, ms);
  const order = send(core, a, 'action', { action: { kind: 'buy', at: 'general', item: 'seed-carrot', n: 1 } });
  const finish = await timer.promise;
  const walk = await send(core, b, 'action', { action: { kind: 'move', x: 44, y: 51 } });
  assert.ok(walk.data.ok);
  clock.now += 12;
  sb.row.revision++;
  finish();
  const saved = await order;
  assert.equal(saved.data.life.me.bag.seeds.carrot, 4);
  assert.equal(saved.data.packet.players.find(p => p.id === b.uid).x, 44);
  assert.equal(sb.row.state.rooms[b.code].leases[b.uid].sequence, b.sequence);
});

test('failed purchase leaves independent walk intact, retry buys once', async () => {
  const { a, b, core, sb, release, spot, purchase, order } = await heldPurchase();
  const wallet = structuredClone(sb.row.state.ledger);
  assert.ok((await send(core, b, 'action', { action: { kind: 'move', x: 65, y: 49 } })).data.ok);
  release.reject(new Error('simulated outage'));
  assert.ok((await purchase).status >= 500);
  assert.deepEqual(core.hot.state.ledger, wallet);
  assert.equal(spot(core.hot.state).x, 65);
  assert.ok(!core.hot.state.receipts[a.uid].some(r => r.id === order.requestId));
  for (let i = 0; i < 2; ++i) {
    const saved = await send(core, a, 'action', order);
    assert.equal(saved.data.life.me.bag.seeds.carrot, 4);
  }
  assert.equal(spot(sb.row.state).x, 65);
});

for (const takeover of [false, true]) test('CAS conflict rechecks the walking lease, takeover=' + takeover, async () => {
  const { b, core, sb, release, spot, purchase } = await heldPurchase();
  assert.ok((await send(core, b, 'action', { action: { kind: 'move', x: 61, y: 53 } })).data.ok);
  sb.row.revision++;
  if (takeover) {
    sb.row.state.rooms[b.code].leases[b.uid].connection = crypto.randomUUID();
    spot(sb.row.state).x = 36;
  }
  release.resolve();
  const saved = await purchase;
  assert.equal(saved.data.life.me.bag.seeds.carrot, 4);
  assert.equal(spot(sb.row.state).x, takeover ? 36 : 61);
  assert.equal(spot(core.hot.state).x, takeover ? 36 : 61);
});

test('a move is pushed at once to a friend in the same place, never back to the mover', async () => {
  const { core, a, b, clock } = await twoInVillage();
  clock.now += 1000;
  const mv = await send(core, a, 'action', { action: { kind: 'move', x: 40, y: 60 } });
  assert.equal(mv.status, 200);
  const pos = b.inbox.filter((m) => m.t === 'pos');
  assert.equal(pos.length, 1, 'pushed before any timer runs');
  const stored = core.hot.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  assert.deepEqual([pos[0].id, pos[0].x, pos[0].y, pos[0].area], [a.uid, stored.x, stored.y, stored.area]);
  assert.equal(pos[0].revision, mv.data.revision);
  assert.equal(a.inbox.length, 0, 'the mover gets only its answer');
});

test('scope: a friend in another place does not get my steps', async () => {
  const { core, a, b, clock, run } = await twoInVillage();
  clock.now += 1000;
  const inside = await send(core, b, 'action', { action: { kind: 'area', area: 'home', home: 1 } });
  assert.equal(inside.status, 200, JSON.stringify(inside.data));
  await run(100);
  b.inbox.length = 0;
  clock.now += 1000;
  await send(core, a, 'action', { action: { kind: 'move', x: 30, y: 30 } });
  assert.equal(b.inbox.filter((m) => m.t === 'pos').length, 0);
  assert.equal(samePlace({ area: 'home', home: 2, actor: 0 }, { area: 'home', home: 2, actor: 5 }), true);
  assert.equal(samePlace({ area: 'home', actor: 0 }, { area: 'home', actor: 1 }), false, 'each in their own room');
  assert.equal(samePlace({ actor: 0 }, { area: 'village', actor: 1 }), true);
});

test('durable change: other sockets get their own fresh view (coalesced), the sender only its answer', async () => {
  const { core, a, b, clock, run } = await twoInVillage();
  clock.now += 1000;
  const daily = await send(core, a, 'action', { action: { kind: 'daily' } });
  assert.equal(daily.status, 200, JSON.stringify(daily.data));
  const status = await send(core, a, 'action', { action: { kind: 'status', text: '산책' } });
  assert.equal(status.status, 200);
  assert.equal(b.inbox.length, 0, 'pushes wait for the coalescing window');
  await run(50);
  const views = b.inbox.filter((m) => m.t === 'view');
  assert.equal(views.length, 1, 'two changes, one push');
  assert.ok(views[0].data.revision >= status.data.revision);
  assert.ok(views[0].data.packet.players.some((p) => p.id === a.uid));
  assert.equal(a.inbox.length, 0);
});

test('push to a socket whose session ended: a "changed" signal instead of a view', async () => {
  const { core, sb, a, b, clock, run } = await twoInVillage({ authCacheMs: 1000 });
  sb.sessions.delete(b.token);
  clock.now += 5000;
  await send(core, a, 'action', { action: { kind: 'daily' } });
  await run(50);
  assert.deepEqual(b.inbox.map((m) => m.t), ['changed']);
});

test('action answers over the socket keep receipts: the same request answers once, a move answer is slim', async () => {
  const { core, a, sb, clock } = await twoInVillage();
  clock.now += 1000;
  const command = { op: 'action', code: a.code, connection: a.connection, requestId: crypto.randomUUID(), sequence: ++a.sequence, action: { kind: 'daily' } };
  const first = await core.handle({ op: 'world', command }, a.auth, undefined, a.key);
  const commits = sb.calls.filter((c) => c === 'hh_world_commit').length;
  // The socket dropped before the answer: the client resends the same body over HTTP.
  const again = await core.handle({ op: 'world', command }, a.auth);
  assert.equal(again.status, 200);
  assert.equal(again.data.ok, first.data.ok);
  assert.equal(sb.calls.filter((c) => c === 'hh_world_commit').length, commits, 'no second write');
  const mv = await send(core, a, 'action', { action: { kind: 'move', x: 50, y: 50 } });
  const slim = slimMoveReply(mv.data);
  assert.equal(slim.slim, true);
  assert.equal(slim.packet, undefined);
  assert.equal(slim.revision, mv.data.revision);
});

test('hibernation: the next instance wakes from the local snapshot without Supabase and keeps positions', async () => {
  const { core, a, b, clock, run, sb, storage } = await twoInVillage();
  clock.now += 1000;
  const mv = await send(core, a, 'action', { action: { kind: 'move', x: 22, y: 77 } });
  const spot = core.hot.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  await run(3000); // quiet moment: snapshot saved
  assert.equal(storage.get('snapshot').steps, core.volatileSteps);
  // Evicted while sockets stay open; a new instance wakes for the next message.
  const reads = sb.calls.filter((c) => c === 'hh_world_read').length;
  const next = village(sb, clock, [a, b], storage);
  next.core.warmWake = true;
  const r = await send(next.core, b, 'read');
  assert.equal(r.status, 200);
  assert.equal(sb.calls.filter((c) => c === 'hh_world_read').length, reads, 'no row read on wake');
  assert.ok(r.data.revision > mv.data.revision && r.data.revision < Math.floor(mv.data.revision) + 1, 'above every answer before, still the same stored revision');
  const seen = r.data.packet.players.find((p) => p.id === a.uid);
  assert.deepEqual([seen.x, seen.y], [spot.x, spot.y], 'positions survive');
  // A cold start (no sockets) jumps past steps it may have missed.
  const cold = village(sb, clock, [a, b], storage);
  const c = await send(cold.core, b, 'read');
  assert.ok(c.data.revision > mv.data.revision, 'revisions never go back');
  // A stale snapshot after a cold start is ignored: the row is read again.
  clock.now += 11 * 60000;
  const stale = village(sb, clock, [a, b], new Map([['snapshot', storage.get('snapshot')]]));
  await send(stale.core, b, 'wallet');
  assert.ok(sb.calls.filter((x) => x === 'hh_world_read').length > reads);
});

test('hibernation: the flush alarm restores the snapshot and writes the moves', async () => {
  const { core, a, b, clock, run, sb, storage } = await twoInVillage();
  clock.now += 1000;
  await send(core, a, 'action', { action: { kind: 'move', x: 61, y: 39 } });
  const spot = core.hot.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  await run(3000);
  const woken = village(sb, clock, [a, b], storage);
  woken.core.warmWake = true;
  await woken.core.flush();
  const stored = sb.row.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  assert.deepEqual([stored.x, stored.y], [spot.x, spot.y]);
});

test('usage: incoming socket messages count 1/20, outgoing are free, connects and alarms count', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    v = village(sb, clock, []);
  for (let i = 0; i < 41; i++) await v.core.countUsage('wsIn');
  for (let i = 0; i < 500; i++) await v.core.countUsage('wsOut');
  await v.core.countUsage('connect');
  await v.core.countUsage('alarm');
  await v.core.countRequest();
  assert.equal(WS_MESSAGES_PER_REQUEST, 20);
  const u = v.core.usageView();
  assert.equal(u.requests, 1 + 1 + 1 + Math.ceil(41 / 20));
  assert.deepEqual(u.ws, { in: 41, out: 500, connects: 1, alarms: 1 });
  // A new instance (after hibernation) carries on from storage.
  const again = village(sb, clock, [], v.storage);
  await again.core.countUsage('wsIn');
  assert.equal(again.core.usageView().ws.in, 42);
});

// ---------- client socket ----------
class FakeWs {
  static all = [];
  constructor(url, protocols) {
    this.url = url;
    this.protocols = protocols;
    this.readyState = 0;
    this.sent = [];
    this.onopen = this.onclose = this.onerror = this.onmessage = null;
    FakeWs.all.push(this);
  }
  send(d) {
    this.sent.push(d);
  }
  close() {
    this.readyState = 3;
  }
  open() {
    this.readyState = 1;
    this.onopen?.({});
  }
  drop() {
    this.readyState = 3;
    this.onclose?.({ code: 1006 });
  }
  reply(data) {
    this.onmessage?.({ data: JSON.stringify(data) });
  }
  last() {
    return JSON.parse(this.sent.at(-1));
  }
}

function socketFixture() {
  FakeWs.all = [];
  const timers = [];
  const pushes = [],
    lives = [];
  let tok = 'tok-1';
  const s = new VillageSocket({
    url: 'ws://x/functions/v1/hohyeon-api/ws',
    token: () => tok,
    onPush: (m) => pushes.push(m),
    onLive: (l) => lives.push(l),
    WebSocket: FakeWs,
    setTimer: (fn, ms) => {
      const t = { fn, ms, done: false };
      timers.push(t);
      return t;
    },
    clearTimer: (t) => t && (t.done = true),
    random: () => 0,
  });
  const fire = (pred = () => true) => {
    for (const t of timers.splice(0)) if (!t.done && pred(t)) t.fn();
      else if (!t.done) timers.push(t);
  };
  return { s, timers, pushes, lives, fire, setToken: (t) => (tok = t) };
}

test('socket: token as subprotocol, answers matched by id, pushes delivered', async () => {
  const { s, pushes, lives } = socketFixture();
  s.start();
  const ws = FakeWs.all[0];
  assert.deepEqual(ws.protocols, ['bumtadew', 'tok-1']);
  await assert.rejects(s.request({ op: 'read' }, 1000), SocketDown, 'not open yet');
  ws.open();
  assert.deepEqual(lives, [true]);
  const p1 = s.request({ op: 'read' }, 1000),
    p2 = s.request({ op: 'action' }, 1000);
  const [m1, m2] = ws.sent.map((d) => JSON.parse(d));
  assert.deepEqual([m1.t, m2.t, m1.command.op], ['w', 'w', 'read']);
  ws.reply({ t: 'r', id: m2.id, status: 409, data: { error: 'x' } });
  ws.reply({ t: 'r', id: m1.id, status: 200, data: { ok: true } });
  assert.deepEqual(await p1, { status: 200, data: { ok: true } });
  assert.deepEqual(await p2, { status: 409, data: { error: 'x' } });
  ws.reply({ t: 'pos', code: 'C', id: 'u', x: 1, y: 2, area: 'village', revision: 3 });
  ws.reply({ t: 'changed', revision: 4 });
  assert.deepEqual(pushes.map((p) => p.t), ['pos', 'changed']);
});

test('socket: a drop fails pending requests (caller goes to HTTP) and reconnects with backoff', async () => {
  const { s, timers, lives, fire } = socketFixture();
  s.start();
  FakeWs.all[0].open();
  const p = s.request({ op: 'read' }, 5000);
  FakeWs.all[0].drop();
  await assert.rejects(p, SocketDown);
  assert.deepEqual(lives, [true, false]);
  assert.equal(timers.filter((t) => !t.done && t.ms === reconnectDelay(0, () => 0)).length, 1, 'retry in 1 s');
  fire((t) => t.ms === 1000);
  assert.equal(FakeWs.all.length, 2);
  FakeWs.all[1].drop(); // failed to open
  assert.ok(timers.some((t) => !t.done && t.ms === 2000), 'then 2 s');
  assert.equal(reconnectDelay(10, () => 0), 30000, 'capped');
});

test('socket: no answer in time rejects, closes and reconnects; a refreshed token is sent once', async () => {
  const { s, fire, setToken } = socketFixture();
  s.start();
  const ws = FakeWs.all[0];
  ws.open();
  const p = s.request({ op: 'read' }, 3000);
  fire((t) => t.ms === 3000);
  await assert.rejects(p, SocketDown);
  assert.equal(s.live, false);
  fire((t) => t.ms === 1000);
  const ws2 = FakeWs.all[1];
  ws2.open();
  setToken('tok-2');
  s.refreshToken();
  s.refreshToken();
  assert.deepEqual(ws2.sent.map((d) => JSON.parse(d)), [{ t: 'auth', token: 'tok-2' }]);
  s.stop();
  assert.equal(s.live, false);
});

test('Cloudflare by default, persistent opt-out and page-only fallback on two consecutive outages', () => {
  const store = new Map();
  const ls = { getItem: (k) => store.get(k) ?? null, setItem: (k, v) => store.set(k, v), removeItem: (k) => store.delete(k) };
  const CF = 'https://bumtadew-village.junlee122.workers.dev';
  assert.equal(chosenServer(CF, '', ls), CF);
  assert.equal(chosenServer(CF, '?server=cf', ls), CF);
  assert.equal(store.get(SERVER_KEY), 'cf');
  assert.equal(chosenServer(CF, '', ls), CF, 'remembered');
  for (const other of ['https://evil.example.com', 'https://another.workers.dev', 'http://localhost:8787']) {
    assert.equal(chosenServer(CF, '?server=' + other, ls), CF);
    store.set(SERVER_KEY, other);
    assert.equal(chosenServer(CF, '', ls), CF);
  }
  assert.equal(chosenServer(CF, '?server=http://localhost:8787', ls, 'localhost'), 'http://localhost:8787');
  assert.equal(chosenServer(CF, '?server=off', ls), '');
  assert.equal(chosenServer(CF, '', ls), '');
  assert.equal(chosenServer(CF, '?server=cf', ls), CF);
  assert.equal(chosenServer(CF, '', null), CF);
  assert.equal(chosenServer(CF, '?server=off', null), '');
  const denied = { getItem() { throw Error(); }, setItem() { throw Error(); } };
  assert.equal(chosenServer(CF, '', denied), CF);
  assert.equal(chosenServer(CF, '?server=off', denied), '');
  let tripped = 0;
  const f = new ServerFallback(() => tripped++);
  f.note(true);
  f.note(false);
  f.note(true);
  assert.equal(f.tripped, false, 'a success in between resets');
  f.note(true);
  assert.equal(FALLBACK_AFTER, 2);
  assert.equal(tripped, 1);
  f.note(false);
  assert.equal(f.tripped, true, 'stays on Supabase for this page');
  assert.equal(ServerFallback.isOutage({ network: true }), true);
  assert.equal(ServerFallback.isOutage({ status: 503, json: false }), true, 'Cloudflare error page (1027)');
  assert.equal(ServerFallback.isOutage({ status: 503, json: true }), false, 'a JSON 503 is the server talking');
  assert.equal(ServerFallback.isOutage({ status: 502, json: true }), true);
  assert.equal(ServerFallback.isOutage({ status: 409, json: true }), false);
});

// ---------- CloudRoom over the socket ----------
const flush = async () => {
  for (let i = 0; i < 20; i++) await Promise.resolve();
};
let serial = 0;
async function roomFixture(t) {
  t.mock.timers.enable({ apis: ['setTimeout', 'Date'], now: T0 });
  FakeWs.all = [];
  const member = { id: crypto.randomUUID(), actor: 3, username: ACCOUNT_IDS[3] };
  const friend = { id: crypto.randomUUID(), actor: 4, username: ACCOUNT_IDS[4] };
  let world = { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} },
    revision = 0;
  const http = [],
    key = `__m2RoomTest${++serial}`;
  class AccountError extends Error {
    constructor(message, status) {
      super(message);
      this.status = status;
    }
  }
  const run = async (who, command) => {
    try {
      const next = cloudTransition(world, who, command, await commandHash(command), Date.now());
      world = next.state;
      validateLedger(world.ledger);
      if (next.changed) revision += 0.001;
      return { status: 200, data: { ...next.response, revision: Math.round(revision * 1000) / 1000 } };
    } catch (e) {
      if (!(e instanceof CloudError)) throw e;
      return { status: e.status, data: { error: e.message } };
    }
  };
  const channel = { on() { return this; }, subscribe() { return this; }, async unsubscribe() {} };
  globalThis[key] = {
    cloud: {
      channel: () => channel,
      realtime: { async setAuth() {} },
      auth: {
        getSession: async () => ({ data: { session: { access_token: 'tok', user: { id: member.id } } } }),
        onAuthStateChange: () => ({ data: { subscription: { unsubscribe() {} } } }),
      },
    },
    cloudCall: async (_fn, body) => {
      http.push(structuredClone(body.command));
      const r = await run(member, body.command);
      if (r.status !== 200) throw new AccountError(r.data.error, r.status);
      return r.data;
    },
    AccountError,
    apiReply: async (_fn, status, data) => {
      if (status !== 200) throw new AccountError(data.error, status);
      return data;
    },
    cfServer: () => 'http://localhost:8787',
    noteCfOutage() {},
    SERVER_FALLBACK_EVENT: 'test-fallback',
    setNpcWorld() {},
    setServerClockOffset() {},
    friendlyError: (e) => (typeof e === 'string' ? e : (e?.message ?? 'error')),
    lastRoomKey: (id) => `test-room-${id}`,
    recall: () => null,
    remember() {},
  };
  const hadWindow = 'window' in globalThis,
    hadWs = 'WebSocket' in globalThis,
    oldWs = globalThis.WebSocket;
  globalThis.window ??= globalThis;
  globalThis.WebSocket = FakeWs;
  const file = new URL('../app/lounge-cloud-room.ts', import.meta.url);
  const stub =
    'data:text/javascript;base64,' +
    Buffer.from(
      `export const {cloud,cloudCall,AccountError,apiReply,cfServer,noteCfOutage,SERVER_FALLBACK_EVENT,setNpcWorld,setServerClockOffset,friendlyError,lastRoomKey,recall,remember}=globalThis.${key};`,
    ).toString('base64');
  const { outputText } = ts.transpileModule(await fs.readFile(file, 'utf8'), { compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.ESNext } });
  const stubbed = new Set(['./lounge-auth', './lounge-npc-schedule', './lounge/feedback', './lounge-settings', './lounge-turn-timer']);
  const source = outputText.replace(/from\s+(['"])([^'"]+)\1/g, (_a, _q, spec) => `from ${JSON.stringify(stubbed.has(spec) ? stub : new URL(spec + '.ts', file).href)}`);
  const { CloudRoom } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));
  const room = new CloudRoom({ ...member, save: null, revision: 0, updatedAt: '' });
  t.after(() => {
    room.dispose();
    delete globalThis[key];
    if (!hadWindow) delete globalThis.window;
    if (hadWs) globalThis.WebSocket = oldWs;
    else delete globalThis.WebSocket;
    t.mock.timers.reset();
  });
  /** The fake village server answers every queued socket message. */
  const serve = async () => {
    const ws = FakeWs.all.at(-1);
    let n = 0;
    while (ws.served < ws.sent.length) {
      const msg = JSON.parse(ws.sent[ws.served++]);
      if (msg.t !== 'w') continue;
      const r = await run(member, msg.command);
      const move = msg.command.action?.kind === 'move' && r.status === 200 && r.data.ok;
      ws.reply({ t: 'r', id: msg.id, status: r.status, data: move ? slimMoveReply(r.data) : r.data });
      n++;
      await flush();
    }
    return n;
  };
  const tick = async (ms) => {
    t.mock.timers.tick(ms);
    await flush();
  };
  // Join over HTTP first (the socket opens on its own), like a real start.
  room.init();
  await flush();
  const ws = FakeWs.all[0];
  ws.served = 0;
  const joining = room.start('host', 'BEMTADUVLY', defaultLook(3));
  await flush();
  await flush();
  assert.equal(await joining, true);
  // The friend joins too (directly in the world).
  const fr = { op: 'open', code: 'BEMTADUVLY', connection: crypto.randomUUID(), requestId: crypto.randomUUID(), sequence: 1, epoch: 0, look: defaultLook(4) };
  await run(friend, fr);
  return { room, ws, http, serve, tick, run, member, friend, fr };
}

test('CloudRoom: over the open socket, moves go ~4.5/s and stop when still; the 8 s poll is off', async (t) => {
  const h = await roomFixture(t);
  h.ws.open();
  await flush();
  assert.equal(h.ws.sent.length, 1, 'a catch-up read on open');
  await h.serve();
  const httpBefore = h.http.length;
  h.room.action({ kind: 'move', x: 50, y: 50 });
  await h.tick(1);
  h.room.action({ kind: 'move', x: 51, y: 50 });
  await h.tick(230);
  const moves = () => h.ws.sent.map((d) => JSON.parse(d)).filter((m) => m.command?.action?.kind === 'move');
  assert.equal(moves().length, 1, 'one sample on the wire at a time');
  await h.serve();
  await h.tick(1);
  assert.equal(moves().length, 2, 'the newer sample goes as soon as the gap allows');
  assert.equal(moves()[1].command.action.x, 51);
  h.room.action({ kind: 'move', x: 52, y: 50 });
  await h.serve();
  await h.tick(100);
  assert.equal(moves().length, 2, 'not before the 220 ms gap');
  await h.tick(130);
  assert.equal(moves().length, 3);
  await h.serve();
  // Standing still: the same spot again sends nothing.
  h.room.action({ kind: 'move', x: 52, y: 50 });
  await h.tick(1000);
  assert.equal(moves().length, 3);
  // No 8 s read while the socket is open; the 45 s safety read goes over it.
  const reads = () => h.ws.sent.map((d) => JSON.parse(d)).filter((m) => m.command?.op === 'read').length;
  const r0 = reads();
  await h.tick(9000);
  assert.equal(reads(), r0);
  await h.tick(37000);
  assert.equal(reads(), r0 + 1);
  assert.equal(h.http.length, httpBefore, 'nothing over HTTP meanwhile');
});

test('CloudRoom: a pushed view brings a friend in, pushed positions move them', async (t) => {
  const h = await roomFixture(t);
  h.ws.open();
  await flush();
  await h.serve();
  const code = h.room.snapshot().code;
  // The friend walks into a house (a durable change): the server pushes my read.
  const inside = await h.run(h.friend, { ...h.fr, op: 'action', requestId: crypto.randomUUID(), sequence: 2, action: { kind: 'area', area: 'home', home: 4 } });
  assert.equal(inside.status, 200, JSON.stringify(inside.data));
  assert.notEqual(h.room.snapshot().players.find((p) => p.id === h.friend.id)?.area, 'home');
  const connection = JSON.parse(h.ws.sent[0]).command.connection;
  const view = await h.run(h.member, { op: 'read', code, connection });
  h.ws.reply({ t: 'view', data: view.data });
  await flush();
  assert.equal(h.room.snapshot().players.find((p) => p.id === h.friend.id)?.area, 'home', 'seen from the push, no read sent');
  assert.equal(h.ws.sent.length, 1);
  h.ws.reply({ t: 'pos', code, id: h.friend.id, x: 33, y: 44, area: 'village', revision: view.data.revision });
  h.ws.reply({ t: 'pos', code: 'OTHERROOM1', id: h.friend.id, x: 1, y: 1, area: 'village', revision: view.data.revision });
  await h.tick(60);
  const moved = h.room.snapshot().players.find((p) => p.id === h.friend.id);
  assert.deepEqual([moved.x, moved.y], [33, 44]);
});

test('CloudRoom: the socket drops mid-action: the same body goes over HTTP (one receipt), then reconnects', async (t) => {
  const h = await roomFixture(t);
  h.ws.open();
  await flush();
  await h.serve();
  const done = h.room.life({ kind: 'status', text: '낚시 중' });
  await flush();
  const sent = h.ws.sent.map((d) => JSON.parse(d)).at(-1);
  assert.equal(sent.command.action.kind, 'status');
  h.ws.drop();
  await flush();
  assert.equal(await done, true);
  const viaHttp = h.http.at(-1);
  assert.equal(viaHttp.requestId, sent.command.requestId, 'same request id');
  assert.equal(viaHttp.sequence, sent.command.sequence);
  // While it is down the 8 s poll is back (over HTTP).
  const before = h.http.length;
  await h.tick(8500);
  assert.ok(h.http.length > before);
  // It reconnects by itself.
  await h.tick(1500);
  assert.equal(FakeWs.all.length, 2);
});

test('CloudRoom: a 401 over the socket (stale server-side token) re-sends the token and lets HTTP decide', async (t) => {
  const h = await roomFixture(t);
  h.ws.open();
  await flush();
  await h.serve();
  const done = h.room.life({ kind: 'status', text: '토큰' });
  await flush();
  const msg = JSON.parse(h.ws.sent.at(-1));
  h.ws.served = h.ws.sent.length;
  h.ws.reply({ t: 'r', id: msg.id, status: 401, data: { error: '다시 로그인해 주세요.' } });
  await flush();
  assert.equal(await done, true, 'answered over HTTP with my current token');
  assert.equal(h.http.at(-1).requestId, msg.command.requestId);
  assert.ok(h.ws.sent.map((d) => JSON.parse(d)).some((m) => m.t === 'auth'), 'token sent again');
});

test('hibernation stays possible: lease-refreshing reads do not arm the snapshot timer, moves do', async () => {
  const { core, a, b, clock, run, storage } = await twoInVillage();
  await run(5000);
  const saved = storage.get('snapshot')?.at;
  for (let i = 0; i < 3; i++) {
    clock.now += 41000; // past SEEN_REFRESH_MS: each read refreshes my lease (a memory-only change)
    assert.equal((await send(core, b, 'read')).status, 200);
    await run(3000);
  }
  assert.equal(storage.get('snapshot')?.at, saved, 'no snapshot write for reads');
  await send(core, a, 'action', { action: { kind: 'move', x: 10, y: 90 } });
  await run(3000);
  assert.notEqual(storage.get('snapshot')?.at, saved);
});

test('CloudRoom: a walk publishes one predicted view per sample, without rendering the send or slim ack', async (t) => {
  const h = await roomFixture(t);
  h.ws.open();
  await flush();
  await h.serve();
  let notices = 0;
  const off = h.room.subscribe(() => { notices++; });
  for (let i = 0; i < 12; i++) {
    await h.room.action({ kind: 'move', x: 51 + i, y: 54 });
    await h.tick(220);
    assert.equal(await h.serve(), 1);
  }
  off();
  assert.equal(notices, 12);
  assert.equal(h.room.snapshot().pending, 0);
  const action = h.room.life({ kind: 'status', text: '산책 중' });
  assert.equal(h.room.snapshot().pending, 1);
  await flush();
  await h.serve();
  assert.equal(await action, true);
  assert.equal(h.room.snapshot().pending, 0);
});

test('CloudRoom: a delayed friend position cannot rewind a newer action reply', async (t) => {
  const h = await roomFixture(t);
  h.ws.open();
  await flush();
  await h.serve();
  const friend = () => h.room.snapshot().players.find((p) => p.id === h.friend.id);
  const step = await h.run(h.friend, { ...h.fr, op: 'action', requestId: crypto.randomUUID(), sequence: 2, action: { kind: 'move', x: 54, y: 64 } });
  const pos = { t: 'pos', code: h.fr.code, id: h.friend.id, area: 'village', x: 54, y: 64, revision: step.data.revision };
  h.ws.reply(pos);
  await h.run(h.friend, { ...h.fr, op: 'action', requestId: crypto.randomUUID(), sequence: 3, action: { kind: 'move', x: 58, y: 64 } });
  const action = h.room.life({ kind: 'status', text: '옆에 있어' });
  await flush();
  await h.serve();
  assert.equal(await action, true);
  assert.equal(friend().x, 58);
  await h.tick(60);
  assert.equal(friend().x, 58, 'discard a stale sample still waiting for the 50 ms batch');
  h.ws.reply(pos);
  await h.tick(60);
  assert.equal(friend().x, 58, 'discard a late sample after the full packet');
});
