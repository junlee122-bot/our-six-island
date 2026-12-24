// Cloudflare village server (server/src/core.ts) with a fake Supabase:
// write order, CAS retry, receipts, memory-only positions, restart recovery,
// auth/rate rules and usage counting. Runs the real game engine.
import test from 'node:test';
import assert from 'node:assert/strict';
import { VillageCore, durableFingerprint, carryVolatile } from '../server/src/core.ts';
import { newLoungeLedger } from '../app/lounge-economy.ts';
import { HttpError } from '../server/src/http.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';

const T0 = Date.parse('2026-09-23T03:00:00Z'); // Wednesday 12:00 KST
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
const token = (sid, exp = (T0 + 3600e3) / 1000) => `${b64({ alg: 'none' })}.${b64({ session_id: sid, exp })}.sig`;

/** In-memory stand-in for the Supabase world row, members and auth. */
function fakeSupabase() {
  const sb = {
    row: { revision: 10, state: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} } },
    calls: [],
    members: new Map(), // uid -> member row
    sessions: new Map(), // token -> { uid, sid }
    failNext: {}, // rpc name -> count of throws
    lostReply: {}, // rpc name -> count: applies, then throws (reply lost)
    hints: [],
    userCalls: 0,
    async rpc(name, args = {}) {
      sb.calls.push(name);
      if (sb.failNext[name] > 0) {
        sb.failNext[name]--;
        throw new HttpError('서버에 저장하지 못했어요.', 503, 'network down');
      }
      const out = sb.apply(name, args);
      if (sb.lostReply[name] > 0) {
        sb.lostReply[name]--;
        throw new HttpError('서버에 저장하지 못했어요.', 503, 'reply lost');
      }
      return out;
    },
    apply(name, args) {
      if (name === 'hh_world_read') return structuredClone({ ...sb.row, now: Date.now() });
      if (name === 'hh_world_commit') {
        if (args.p_expected !== sb.row.revision) return null;
        sb.row = { revision: sb.row.revision + 1, state: structuredClone(args.p_state) };
        return sb.row.revision;
      }
      if (name === 'hh_session_member') {
        const m = sb.members.get(args.p_uid);
        return m && [...sb.sessions.values()].some((s) => s.uid === args.p_uid && s.sid === args.p_session) ? structuredClone(m) : null;
      }
      if (name === 'hh_member') return [...sb.members.values()].find((m) => m.username === args.p_username) ?? null;
      if (name === 'hh_profile_save') {
        const m = [...sb.members.values()].find((x) => x.user_id === args.p_uid);
        if (m.save_revision !== args.p_expected) return { conflict: true, save: m.save, revision: m.save_revision, updatedAt: m.updated_at };
        m.save = args.p_save;
        m.save_revision++;
        return { conflict: false, save: m.save, revision: m.save_revision, updatedAt: m.updated_at };
      }
      throw new Error('unexpected rpc ' + name);
    },
    async getUser(t) {
      sb.userCalls++;
      const s = sb.sessions.get(t);
      return s ? { id: s.uid } : null;
    },
    async broadcast(codes, revision) {
      sb.hints.push({ codes, revision });
    },
    addPlayer(actor) {
      const uid = crypto.randomUUID(),
        sid = crypto.randomUUID(),
        t = token(sid);
      sb.members.set(uid, { user_id: uid, username: ACCOUNT_IDS[actor], actor, save: null, save_revision: 0, updated_at: '2026-09-01', activated: true });
      sb.sessions.set(t, { uid, sid });
      return { uid, auth: 'Bearer ' + t, connection: crypto.randomUUID(), sequence: 0, epoch: 0, code: '' };
    },
    commits() {
      return sb.calls.filter((c) => c === 'hh_world_commit').length;
    },
  };
  return sb;
}

function village(sb, clock, opt = {}) {
  const timers = [],
    store = new Map(),
    flushes = [];
  const core = new VillageCore(
    {
      rpc: sb.rpc,
      getUser: sb.getUser,
      broadcast: sb.broadcast,
      now: () => clock.now,
      setTimer: (fn, ms) => timers.push({ fn, at: clock.now + ms }),
      scheduleFlush: (at) => flushes.push(at),
      usageStore: { get: async (k) => store.get(k), put: async (k, v) => void store.set(k, v) },
      log: () => {},
    },
    opt,
  );
  return { core, timers, store, flushes };
}

async function send(core, p, op, extra = {}) {
  const command = {
    op,
    connection: p.connection,
    code: p.code,
    ...(!['read', 'wallet'].includes(op) ? { requestId: crypto.randomUUID(), sequence: ++p.sequence } : {}),
    ...(['open', 'join'].includes(op) ? { epoch: p.epoch } : {}),
    ...extra,
  };
  const r = await core.handle({ op: 'world', command }, p.auth);
  if (r.status === 200) {
    p.epoch = r.data.epoch ?? p.epoch;
    if (r.data.code) p.code = r.data.code;
  }
  return { ...r, command };
}

const resend = (core, p, command) => core.handle({ op: 'world', command }, p.auth);

function mixedVillage(sb, clock, previous) {
  const { core } = village(sb, clock, { worldRefreshMs: 10000 });
  if (previous) {
    const snapshot = structuredClone({
      v: 1, ...previous.hot, at: clock.now, steps: previous.volatileSteps, dirtySince: previous.dirtySince,
    });
    core.deps.snapshotStore = { load: async () => structuredClone(snapshot), save: async () => {} };
  }
  return core;
}

test('mixed servers: a pre-join wallet sees the latest balance and epoch even inside the cache interval', async () => {
  const sb = fakeSupabase(), clock = { now: T0 }, core = mixedVillage(sb, clock), a = sb.addPlayer(0);
  await send(core, a, 'wallet');
  const outside = village(sb, clock).core, other = { ...a, connection: crypto.randomUUID() };
  await send(outside, other, 'open');
  const grant = await send(outside, other, 'action', { action: { kind: 'daily' } });
  assert.equal(grant.data.ok, true);
  sb.calls.length = 0;
  await send(core, a, 'wallet');
  assert.deepEqual(sb.calls, [], 'background wallet polling still uses the cache');
  // CloudRoom.start() asks for wallet without a connection before opening the room.
  const wallet = await core.handle({ op: 'world', command: { op: 'wallet' } }, a.auth);
  assert.equal(wallet.data.epoch, other.epoch);
  assert.deepEqual(wallet.data.wallet, grant.data.wallet);
  assert.deepEqual(sb.calls, ['hh_world_read']);
  const rejoin = await send(core, a, 'open', { epoch: wallet.data.epoch });
  assert.equal(rejoin.data.ok, true);
  assert.equal(rejoin.data.code, other.code);
});

test('mixed servers: first read after a cold or hibernation wake checks the snapshot before serving it', async () => {
  const sb = fakeSupabase(), clock = { now: T0 }, core = mixedVillage(sb, clock), a = sb.addPlayer(0);
  await send(core, a, 'open');
  const cold = mixedVillage(sb, clock, core), warm = mixedVillage(sb, clock, core);
  warm.warmWake = true;
  const grant = await send(village(sb, clock).core, a, 'action', { action: { kind: 'daily' } });
  assert.equal(grant.data.ok, true);
  sb.failNext.hh_world_read = 1;
  assert.equal((await send(cold, a, 'read')).status, 503, 'unverified snapshot must not be served');
  for (const woken of [cold, warm]) {
    sb.calls.length = 0;
    const first = await send(woken, a, 'read');
    assert.equal(first.status, 200);
    assert.deepEqual(first.data.wallet, grant.data.wallet);
    assert.equal(first.data.revision, grant.data.revision);
    await send(woken, a, 'read');
    assert.equal(sb.calls.filter((c) => c === 'hh_world_read').length, 1);
    assert.equal(sb.commits(), 0, 'the stale snapshot is never written back');
  }
});

test('mixed servers: unchanged snapshot keeps the last move and normal reads still share the cache', async () => {
  const sb = fakeSupabase(), clock = { now: T0 }, core = mixedVillage(sb, clock), a = sb.addPlayer(0);
  await send(core, a, 'open');
  clock.now += 1000;
  const move = await send(core, a, 'action', { action: { kind: 'move', x: 300, y: 300 } });
  const woken = mixedVillage(sb, clock, core);
  woken.warmWake = true;
  sb.calls.length = 0;
  const first = await send(woken, a, 'read');
  assert.ok(first.data.revision > move.data.revision);
  assert.deepEqual(woken.hot.state.rooms, core.hot.state.rooms);
  clock.now += 9999;
  await send(woken, a, 'read');
  assert.equal(sb.calls.filter((c) => c === 'hh_world_read').length, 1);
  clock.now++;
  await send(woken, a, 'read');
  assert.equal(sb.calls.filter((c) => c === 'hh_world_read').length, 2);
  assert.equal(sb.commits(), 0);
});

test('mixed servers: newer integer hints trigger a bounded recheck, never set the revision themselves', async () => {
  const sb = fakeSupabase(), clock = { now: T0 }, core = mixedVillage(sb, clock), a = sb.addPlayer(0);
  await send(core, a, 'open');
  const r = core.hot.revision;
  sb.calls.length = 0;
  for (const hintRevision of [r, r - 1, r + 0.001, String(r + 1), Number.MAX_SAFE_INTEGER + 1])
    await send(core, a, 'read', { hintRevision });
  assert.deepEqual(sb.calls, []);
  const grant = await send(village(sb, clock).core, a, 'action', { action: { kind: 'daily' } });
  assert.equal(grant.data.ok, true);
  sb.calls.length = 0;
  const hintRevision = grant.data.revision;
  const read = await send(core, a, 'read', { hintRevision });
  assert.deepEqual(read.data.wallet, grant.data.wallet);
  await send(core, a, 'read', { hintRevision });
  await send(core, a, 'read', { hintRevision: hintRevision + 1 });
  assert.deepEqual(sb.calls, ['hh_world_read']);
  clock.now += 1000;
  const untrusted = await send(core, a, 'read', { hintRevision: 999999 });
  assert.deepEqual(sb.calls, ['hh_world_read', 'hh_world_read']);
  assert.equal(untrusted.data.revision, hintRevision);
});

test('wake: reads the row once and starts one revision above it', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock),
    a = sb.addPlayer(0);
  const r = await send(core, a, 'wallet');
  assert.equal(r.status, 200);
  // read, the wake bump (+1), then the first wallet registration (+1).
  assert.deepEqual(sb.calls.filter((c) => c.startsWith('hh_world')), ['hh_world_read', 'hh_world_commit', 'hh_world_commit']);
  assert.equal(sb.row.revision, 12);
  assert.equal(r.data.revision, 12);
  // Later requests use memory: no more reads.
  await send(core, a, 'wallet');
  assert.equal(sb.calls.filter((c) => c === 'hh_world_read').length, 1);
});

test('durable action is in the row before the reply; movement stays in memory', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core, flushes } = village(sb, clock),
    a = sb.addPlayer(0);
  const open = await send(core, a, 'open');
  assert.equal(open.status, 200, JSON.stringify(open.data));
  assert.ok(sb.row.state.rooms[a.code], 'room stored before answering');
  assert.equal(open.data.revision, sb.row.revision);
  const before = sb.row.revision,
    commits = sb.commits();
  clock.now += 1000;
  const mv = await send(core, a, 'action', { action: { kind: 'move', x: 300, y: 300 } });
  assert.equal(mv.status, 200, JSON.stringify(mv.data));
  assert.equal(mv.data.ok, true);
  assert.equal(sb.commits(), commits, 'a move is not written');
  assert.equal(sb.row.revision, before);
  assert.equal(mv.data.revision, before + 0.001);
  assert.equal(flushes.length, 1, 'a flush is scheduled for the volatile change');
  assert.ok(flushes[0] - clock.now < 180000 - 30000, 'flushed before leases would expire');
  const me = core.hot.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  const stored = sb.row.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  assert.notDeepEqual([me.x, me.y], [stored.x, stored.y]);
  // Money: the daily grant is durable and carries the position along.
  clock.now += 1000;
  const daily = await send(core, a, 'action', { action: { kind: 'daily' } });
  assert.equal(daily.status, 200, JSON.stringify(daily.data));
  assert.equal(sb.row.revision, before + 1);
  assert.equal(daily.data.revision, before + 1);
  assert.equal(durableFingerprint(sb.row.state), durableFingerprint(core.hot.state));
  const moved = sb.row.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  assert.deepEqual([moved.x, moved.y], [me.x, me.y]);
});

test('failed commit: nothing changes in memory, the retry stores it exactly once', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock),
    a = sb.addPlayer(0);
  await send(core, a, 'wallet');
  const ledger = JSON.stringify(sb.row.state.ledger);
  sb.failNext.hh_world_commit = 1;
  const first = await send(core, a, 'action', { action: { kind: 'daily' } });
  assert.equal(first.status, 503);
  assert.equal(JSON.stringify(core.hot.state.ledger), ledger, 'memory unchanged');
  assert.equal(JSON.stringify(sb.row.state.ledger), ledger);
  const retry = await resend(core, a, first.command);
  assert.equal(retry.status, 200, JSON.stringify(retry.data));
  assert.notEqual(JSON.stringify(sb.row.state.ledger), ledger);
  const commits = sb.commits();
  const again = await resend(core, a, first.command);
  assert.equal(again.status, 200);
  assert.equal(again.data.ok, retry.data.ok);
  assert.equal(sb.commits(), commits, 'receipt replay does not write again');
});

test('commit applied but reply lost: CAS conflict re-reads and the receipt answers the retry', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock),
    a = sb.addPlayer(0);
  await send(core, a, 'wallet');
  sb.lostReply.hh_world_commit = 1;
  const first = await send(core, a, 'action', { action: { kind: 'daily' } });
  assert.equal(first.status, 503);
  const stored = JSON.stringify(sb.row.state.ledger),
    revision = sb.row.revision;
  const retry = await resend(core, a, first.command);
  assert.equal(retry.status, 200, JSON.stringify(retry.data));
  assert.equal(retry.data.ok, true);
  assert.equal(JSON.stringify(sb.row.state.ledger), stored, 'grant not paid twice');
  assert.equal(sb.row.revision, revision, 'receipt replay, no new write');
});

test('mixed servers: a commit on the other server keeps the walking accepted here', async () => {
  const sb = fakeSupabase(), clock = { now: T0 }, core = mixedVillage(sb, clock);
  const a = sb.addPlayer(0), b = sb.addPlayer(1), c = sb.addPlayer(2);
  await send(core, a, 'open');
  b.code = a.code;
  await send(core, b, 'join');
  clock.now += 1000;
  const moved = await send(core, a, 'action', { action: { kind: 'move', x: 80, y: 85 } });
  assert.equal(moved.data.ok, true);
  // A friend on the Supabase fallback commits a durable change to the row.
  const outside = village(sb, clock).core;
  const grant = await send(outside, c, 'action', { action: { kind: 'daily' } });
  assert.equal(grant.data.ok, true);
  clock.now += 10000;
  const walked = core.hot.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  const stored = sb.row.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  assert.notDeepEqual([walked.x, walked.y], [stored.x, stored.y], 'the walk is memory-only so far');
  const read = await send(core, b, 'read');
  const me = core.hot.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  assert.deepEqual([me.x, me.y], [walked.x, walked.y], 'a is not rewound to the last flush');
  const seen = read.data.packet.players.find((p) => p.id === a.uid);
  assert.deepEqual([seen.x, seen.y], [walked.x, walked.y], 'b still sees a where a walked');
  assert.ok(JSON.stringify(core.hot.state.ledger).includes(c.uid), 'the other server’s grant is adopted');
  assert.ok(core.volatileSteps > 0 && core.dirtySince > 0, 'the kept walking is flushed later');
});

test('carryVolatile keeps only fresher walking from this server, never area, seats or a newer fallback step', () => {
  const player = (id, x, extra = {}) => ({ id, x, y: x, area: 'village', ...extra });
  const world = (players, leases, seats = {}) => ({
    rooms: { V: { snapshot: { players, seats }, leases } }, epochs: {},
  });
  const lease = (seen, sequence = 1) => ({ connection: 'c', seen, sequence });
  const prev = world(
    [player('a', 50), player('b', 60), player('c', 70, { area: 'market' }), player('d', 80), player('e', 90)],
    { a: lease(200, 9), b: lease(200), c: lease(200), d: lease(200), e: { ...lease(200), connection: 'other' } },
  );
  const next = world(
    [player('a', 10), player('b', 11), player('c', 12), player('d', 13), player('e', 14)],
    { a: lease(100, 4), b: lease(300), c: lease(100), d: lease(100), e: lease(100) },
    { chess: ['d', null] },
  );
  assert.equal(carryVolatile(prev, next), 1);
  const at = (id) => next.rooms.V.snapshot.players.find((p) => p.id === id).x;
  assert.equal(at('a'), 50, 'fresher here: kept');
  assert.deepEqual(next.rooms.V.leases.a, lease(200, 9));
  assert.equal(at('b'), 11, 'walked on the other server since: row wins');
  assert.equal(at('c'), 12, 'area changed: row wins');
  assert.equal(at('d'), 13, 'seated in the row: row wins');
  assert.equal(at('e'), 14, 'another connection: row wins');
});

test('old server writes the row meanwhile: re-read and apply on top of its change', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock),
    a = sb.addPlayer(0),
    b = sb.addPlayer(1);
  await send(core, a, 'wallet');
  // The old Supabase function grants b's daily on the same row.
  const outside = village(sb, clock).core;
  const viaOld = await send(outside, b, 'action', { action: { kind: 'daily' } });
  assert.equal(viaOld.status, 200);
  const oldRevision = sb.row.revision;
  const r = await send(core, a, 'action', { action: { kind: 'daily' } });
  assert.equal(r.status, 200, JSON.stringify(r.data));
  assert.equal(sb.row.revision, oldRevision + 1);
  assert.ok(JSON.stringify(sb.row.state.ledger).includes(b.uid), 'b’s grant kept');
  assert.ok(JSON.stringify(sb.row.state.ledger).includes(a.uid), 'a’s grant stored');
  assert.ok(r.data.revision > oldRevision);
});

test('restart: positions since the last write are lost, money is not, revisions keep rising', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock),
    a = sb.addPlayer(0);
  await send(core, a, 'open');
  await send(core, a, 'action', { action: { kind: 'daily' } });
  const ledger = JSON.stringify(sb.row.state.ledger);
  let last = 0;
  // An object is evicted without a flush after these moves.
  for (let i = 0; i < 3; i++) {
    clock.now += 600;
    const mv = await send(core, a, 'action', { action: { kind: 'move', x: 200 + i * 40, y: 260 } });
    assert.equal(mv.status, 200, JSON.stringify(mv.data));
    assert.ok(mv.data.revision > last);
    last = mv.data.revision;
  }
  const lastSpot = core.hot.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  const fresh = village(sb, clock).core;
  const r = await send(fresh, a, 'read');
  assert.equal(r.status, 200, JSON.stringify(r.data));
  assert.ok(r.data.revision > last, `${r.data.revision} > ${last}`);
  assert.equal(JSON.stringify(sb.row.state.ledger), ledger);
  const me = fresh.hot.state.rooms[a.code].snapshot.players.find((p) => p.id === a.uid);
  assert.notDeepEqual([me.x, me.y], [lastSpot.x, lastSpot.y], 'last unflushed position is gone');
  assert.ok(fresh.hot.state.rooms[a.code].leases[a.uid], 'still in the room');
});

test('flush writes volatile changes; a conflicting flush adopts the row', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock),
    a = sb.addPlayer(0);
  await send(core, a, 'open');
  clock.now += 800;
  await send(core, a, 'action', { action: { kind: 'move', x: 250, y: 250 } });
  const rev = sb.row.revision;
  await core.flush();
  assert.equal(sb.row.revision, rev + 1);
  assert.equal(core.dirtySince, 0);
  assert.equal(JSON.stringify(sb.row.state.rooms), JSON.stringify(core.hot.state.rooms));
  await core.flush();
  assert.equal(sb.row.revision, rev + 1, 'nothing to flush');
  clock.now += 800;
  await send(core, a, 'action', { action: { kind: 'move', x: 260, y: 250 } });
  sb.row = { ...sb.row, revision: sb.row.revision + 5 };
  await core.flush();
  assert.equal(core.hot.revision, sb.row.revision);
  // The row's lease for a is older than the walk here: it survives the
  // conflict (mixed mode) and goes out with the next flush.
  assert.equal(core.volatileSteps, 1);
  await core.flush();
  assert.equal(JSON.stringify(sb.row.state.rooms), JSON.stringify(core.hot.state.rooms));
  assert.equal(core.volatileSteps, 0);
});

test('movement hints are throttled per room; durable hints go out at once', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core, timers } = village(sb, clock, { volatileHintMs: 2000 }),
    a = sb.addPlayer(0),
    b = sb.addPlayer(1);
  await send(core, a, 'open');
  b.code = a.code;
  await send(core, b, 'join');
  sb.hints.length = 0;
  for (let i = 0; i < 4; i++) {
    clock.now += 500;
    await send(core, a, 'action', { action: { kind: 'move', x: 200 + i * 30, y: 300 } });
  }
  assert.ok(sb.hints.length <= 1, `${sb.hints.length} immediate hints`);
  assert.equal(timers.length, 1, 'one trailing hint queued');
  clock.now = timers[0].at;
  timers[0].fn();
  const last = sb.hints.at(-1);
  assert.equal(last.revision, core.clientRevision(), 'trailing hint carries the latest revision');
});

test('auth: world commands reuse a check for 60 s; profile checks again; bad tokens 401', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock),
    a = sb.addPlayer(0);
  await send(core, a, 'wallet');
  await send(core, a, 'wallet');
  assert.equal(sb.userCalls, 1);
  const prof = await core.handle({ op: 'profile' }, a.auth);
  assert.equal(prof.status, 200);
  assert.equal(prof.data.profile.id, a.uid);
  assert.equal(sb.userCalls, 2);
  clock.now += 61000;
  await send(core, a, 'wallet');
  assert.equal(sb.userCalls, 3);
  assert.equal((await core.handle({ op: 'profile' }, 'Bearer nope')).status, 401);
  // Logged out on the old server: the app session row is gone.
  sb.sessions.clear();
  clock.now += 61000;
  const r = await send(core, a, 'wallet');
  assert.equal(r.status, 401);
  assert.match(r.data.error, /로그인/);
});

test('rate limit: 300 requests per user per minute, like hohyeon-api', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock, { rateLimit: 5 }),
    a = sb.addPlayer(0);
  for (let i = 0; i < 5; i++) assert.equal((await send(core, a, 'wallet')).status, 200);
  assert.equal((await send(core, a, 'wallet')).status, 429);
  clock.now += 60001;
  assert.equal((await send(core, a, 'wallet')).status, 200);
});

test('request shape errors match the Supabase function', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core } = village(sb, clock),
    a = sb.addPlayer(0);
  assert.deepEqual((await core.handle({ op: 'nope' }, a.auth)).data, { error: '지원하지 않는 요청입니다.' });
  assert.equal((await core.handle({ op: 'world', command: { op: 'read', code: 'x'.repeat(600) } }, a.auth)).status, 400);
  assert.equal((await core.handle({ op: 'visit', owner: 99 }, a.auth)).status, 400);
  const save = await core.handle({ op: 'save', revision: -1, save: {} }, a.auth);
  assert.equal(save.status, 400);
});

test('usage: requests are counted per UTC day and stored in batches', async () => {
  const sb = fakeSupabase(),
    clock = { now: T0 },
    { core, store } = village(sb, clock),
    a = sb.addPlayer(0);
  for (let i = 0; i < 60; i++) await send(core, a, 'wallet');
  assert.equal(core.usageCount, 60);
  assert.equal(store.get('usage:2026-09-23'), 50);
  await core.flush();
  clock.now += 24 * 3600e3;
  await send(core, a, 'wallet');
  assert.equal(store.get('usage:2026-09-23'), 60);
  assert.equal(core.usageCount, 1);
  const u = await core.handle({ op: 'usage' }, a.auth);
  assert.equal(u.data.day, '2026-09-24');
});

async function market() {
  const db = fakeSupabase();
  const { core } = village(db, { now: T0 });
  const players = [db.addPlayer(0), db.addPlayer(1), db.addPlayer(2)];
  for (const p of players) {
    const opened = await send(core, p, 'open', { code: 'BEMTADUVLY' });
    assert.equal(opened.data.ok, true);
    const moved = await send(core, p, 'action', { action: { kind: 'area', area: 'market', x: 0, y: 0 } });
    assert.equal(moved.data.ok, true);
  }
  const buy = (p, n) => send(core, p, 'action', { action: { kind: 'buy', item: 'seed-carrot', at: 'general', n } });
  // Hold the existing world lock as if a previous durable write were in flight.
  // Admit each pending command in a known order, then let the lock drain.
  async function burst(...commands) {
    let release;
    const wait = new Promise((done) => { release = done; });
    const barrier = core.locked(() => wait);
    const pending = [];
    // Hashing runs off-thread. A fixed number of event-loop turns can elapse
    // before it finishes on a busy runner. Observe actual admission instead.
    const locked = core.locked.bind(core), order = core.order.bind(core);
    let admit;
    core.locked = (...args) => {
      const queued = locked(...args);
      admit();
      return queued;
    };
    core.order = (...args) => {
      const queued = order(...args);
      admit(); // joining an existing group doesn't acquire another lock
      return queued;
    };
    try {
      for (const command of commands) {
        const previous = core.chain;
        const count = core.waitingOrders?.items.length ?? 0;
        const admitted = new Promise((resolve) => { admit = resolve; });
        const reply = command();
        pending.push(reply);
        await Promise.race([admitted, reply]);
        assert.ok(core.chain !== previous || (core.waitingOrders?.items.length ?? 0) > count, 'command queued before releasing the lock');
      }
    } finally {
      delete core.locked;
      delete core.order;
      release();
    }
    await barrier;
    return Promise.all(pending);
  }
  return { db, core, players, buy, burst };
}

test('consecutive waiting purchases commit once and return final, private player bags', async () => {
  const { db, core, players: [a,b,c], buy, burst } = await market();
  const before = db.commits();
  const replies = await burst(() => buy(a,1), () => buy(b,2), () => buy(c,3));
  assert.deepEqual(replies.map(r => r.data.ok), [true,true,true]);
  assert.equal(db.commits(), before + 1);
  assert.deepEqual(replies.map(r => r.data.life.me.bag.seeds.carrot), [4,5,6]);
  for (const r of replies) assert.equal(r.data.revision, db.row.revision);
  const replay = await resend(core,b,replies[1].command);
  assert.equal(replay.data.life.me.bag.seeds.carrot,5);
  assert.equal(db.commits(),before+1);
});

test('failed group write cannot leak a purchase, a lost reply can be safely replayed', async () => {
  for (const lost of [false, true]) {
    const { db, core, players: [a,b], buy, burst } = await market();
    const prev = core.hot.state;
    (lost ? db.lostReply : db.failNext).hh_world_commit = 1;
    const replies = await burst(() => buy(a,1), () => buy(b,2));
    assert.deepEqual(replies.map(r => r.status), [503,503]);
    assert.equal(core.hot.state,prev);
    const replay = await burst(() => resend(core,a,replies[0].command), () => resend(core,b,replies[1].command));
    assert.deepEqual(replay.map(r => r.data.life.me.bag.seeds.carrot),[4,5]);
    assert.equal(db.row.state.life.bag[a.uid].seeds.carrot,4);
    assert.equal(db.row.state.life.bag[b.uid].seeds.carrot,5);
  }
});

test('read barriers and invalid orders cannot reorder, mask or reject a neighbour’s purchase', async () => {
  const {db,core,players:[a,b,c],buy,burst} = await market();
  const replies = await burst(() => buy(a,1), () => send(core,b,'read'), () => buy(c,2),
    () => send(core,b,'action',{action:{kind:'buy',item:'bad-item',at:'general',n:1}}), () => buy(a,1));
  assert.equal(replies[0].data.ok,true);
  assert.ok(replies[1].data.revision < replies[2].data.revision);
  assert.equal(replies[2].data.ok,true);
  assert.equal(replies[3].data.ok,false);
  assert.equal(replies[4].data.ok,true);
  assert.equal(db.row.state.life.bag[a.uid].seeds.carrot,5);
  assert.equal(db.row.state.life.bag[c.uid].seeds.carrot,5);
});
