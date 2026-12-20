// node --experimental-strip-types --no-warnings server/scripts/bench-village.mjs [rpcMs=20] [rounds=8] [edge|worker|both]
// Local only. Run the real Edge handler or WebSocket VillageCore on one
// village with independent sessions. Includes the engine, simulated RPCs,
// queueing/CAS retries and JSON encoding. Excludes the browser, client RTT,
// TLS and cold boots. Compare revisions with equal parameters. Timings are
// descriptive; only correctness checks are asserted. stdout is JSON, stderr
// contains server diagnostics. rpcMs is a setTimeout delay per auth/database
// call, so OS scheduling and concurrent work can stretch it.
import assert from 'node:assert/strict';
import { setTimeout as sleep } from 'node:timers/promises';
import { VillageCore, slimMoveReply } from '../src/core.ts';
import { ACCOUNT_IDS } from '../../app/lounge-accounts.ts';
import { newLoungeLedger, validateLedger } from '../../app/lounge-economy.ts';
import { openTiles } from '../../app/lounge-farm-data.ts';
import { legacyWet } from '../../app/lounge-farm-soil.ts';
import { CROP_INFO, ensureLifeMember, readLife } from '../../app/lounge-life.ts';

const rpcMs = Number(process.argv[2] ?? 20);
const rounds = Number(process.argv[3] ?? 8);
const target = process.argv[4] ?? 'both';
assert.ok(['edge', 'worker', 'both'].includes(target));
const tiles = openTiles(24);
assert.ok(Number.isInteger(rpcMs) && rpcMs >= 0 && rpcMs <= 500);
assert.ok(Number.isInteger(rounds) && rounds > 0 && rounds < tiles.length);
const origin = Date.parse('2026-09-23T03:00:00Z');
const encode = (data) => Buffer.from(JSON.stringify(data)).toString('base64url');
const round = (n) => Math.round(n * 10) / 10;

// The .invalid host, dummy env, and closed fetch stub ensure this script has
// no network path. Only this CLI process sees these runtime globals.
const endpoint = 'https://benchmark.invalid';
let handle, transport;
if (target !== 'worker') {
  const env = { SUPABASE_URL: endpoint, SUPABASE_SERVICE_ROLE_KEY: 'dummy' };
  globalThis.Deno = { env: { get: (k) => env[k] }, serve: (fn) => { handle = fn; } };
  globalThis.fetch = (url, init) => transport(new Request(url, init));
  // Keep the result on stdout separate from structured Edge diagnostics.
  console.log = console.error;
  await import('../../supabase/functions/hohyeon-api/index.ts');
  assert.equal(typeof handle, 'function');
}

function session(actor) {
  const uid = crypto.randomUUID(), sid = crypto.randomUUID();
  const token = encode({ alg: 'none' }) + '.' + encode({ session_id: sid, exp: origin / 1000 + 3600 }) + '.dummy';
  const member = { user_id: uid, username: ACCOUNT_IDS[actor], actor, save: null, save_revision: 0, updated_at: '2026-09-01', activated: true };
  return { uid, sid, token, member, connection: crypto.randomUUID(), key: 'ws-' + actor, sequence: 0, code: null };
}

function fixture(players) {
  let life = readLife(undefined);
  const grow = CROP_INFO.carrot.growMs, plantedAt = origin - grow - 1000;
  for (const p of players) {
    life = ensureLifeMember(life, p.uid, p.member.actor);
    for (const tile of tiles.slice(0, rounds + 1))
      life.farms[p.uid][tile] = { t: 1, crop: 'carrot', plantedAt, ...legacyWet(plantedAt, plantedAt, grow) };
  }
  return { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {}, life };
}

async function benchmark(count, backend) {
  const edge = backend === 'edge';
  const players = Array.from({ length: count }, (_, i) => session(i));
  const row = { revision: 1, state: fixture(players) };
  const pending = new Set();
  let now = origin, pushes = 0, conflicts = 0, calls = 0, dropped = 0;
  const read = () => structuredClone({ ...row, now });
  const deps = {
    log(level, event) { if (level === 'error') console.error(event); },
    now: () => now,
    async getUser(token) {
      calls++;
      if (rpcMs) await sleep(rpcMs);
      const p = players.find((p) => p.token === token);
      return p ? { id: p.uid } : null;
    },
    async rpc(name, args = {}) {
      calls++;
      if (rpcMs) await sleep(rpcMs);
      if (name === 'hh_rate') return true;
      if (name === 'hh_session_member' || name === 'hh_world_begin') {
        const member = players.find((p) => p.uid === args.p_uid && p.sid === args.p_session)?.member ?? null;
        return name === 'hh_world_begin' && member ? { member, row: read() } : member;
      }
      if (name === 'hh_world_read') return read();
      if (name === 'hh_world_commit' || name === 'hh_world_apply') {
        if (args.p_expected !== row.revision) {
          conflicts++;
          return name === 'hh_world_apply' ? { retry: read() } : null;
        }
        row.state = structuredClone(args.p_state);
        row.revision++;
        return name === 'hh_world_apply' ? { revision: row.revision } : row.revision;
      }
      throw new Error('Unexpected RPC ' + name);
    },
    async broadcast() {},
    peers: () => players.map((p) => ({
      ...p,
      send(message) {
        JSON.stringify(message);
        pushes++;
      },
    })),
    waitUntil(task) {
      pending.add(task);
      task.finally(() => pending.delete(task));
    },
  };
  const core = edge ? null : new VillageCore(deps);
  if (edge) {
    globalThis.EdgeRuntime = { waitUntil: (task) => deps.waitUntil(task) };
    transport = async (req) => {
      const url = new URL(req.url);
      assert.equal(url.origin, endpoint);
      if (url.pathname === '/auth/v1/user') {
        const token = req.headers.get('authorization').replace(/^Bearer /, '');
        return Response.json(await deps.getUser(token));
      }
      if (url.pathname === '/realtime/v1/api/broadcast') return Response.json({});
      const match = url.pathname.match(/^\/rest\/v1\/rpc\/(\w+)$/);
      assert.ok(match, url.pathname);
      return Response.json(await deps.rpc(match[1], await req.json()));
    };
  }

  async function request(p, command) {
    const body = { op: 'world', command }, authorization = 'Bearer ' + p.token;
    if (!edge) return core.handle(body, authorization, undefined, p.key);
    const response = await handle(new Request(endpoint, {
      method: 'POST', headers: { authorization, 'content-type': 'application/json' }, body: JSON.stringify(body),
    }));
    return { status: response.status, data: await response.json() };
  }

  async function send(p, action) {
    const command = {
      connection: p.connection, requestId: crypto.randomUUID(), sequence: ++p.sequence,
      ...(action ? { op: 'action', action, code: p.code } : { op: 'open', code: 'BEMTADUVLY', epoch: 0 }),
      lifeHash: p.lifeHash, stocksHash: p.stocksHash,
    };
    const start = performance.now();
    const { status, data } = await request(p, command);
    const move = action?.kind === 'move';
    if (!edge) JSON.stringify(move ? slimMoveReply(data) : data);
    const elapsed = performance.now() - start;
    if (move && status === 409 && data.error === '다른 요청이 먼저 반영됐어요.') {
      dropped++;
      return elapsed;
    }
    assert.equal(status, 200, data.error);
    assert.equal(data.ok, true, data.error);
    assert.equal(data.code, 'BEMTADUVLY');
    p.code = data.code;
    if (edge || !move) {
      p.lifeHash = data.lifeHash;
      p.stocksHash = data.stocksHash;
    }
    // A durable reply must never precede storage for this player.
    if (action?.kind === 'harvest') assert.equal(row.state.life.farms[p.uid][action.plot].crop, null);
    if (action?.kind === 'buy') {
      assert.equal(row.state.life.bag[p.uid].seeds.carrot, data.life.me.bag.seeds.carrot);
      assert.equal(row.state.ledger.accounts['wallet-' + p.uid], data.wallet.balance);
    }
    return elapsed;
  }

  async function burst(action) {
    now += 500;
    const times = await Promise.all(players.map((p) => send(p, action)));
    // Keep the default coalesced view pushes, and let them finish between
    // bursts so one operation is not charged for the previous one's backlog.
    if (!edge && action?.kind !== 'move') await sleep(55);
    while (pending.size) await Promise.all(pending);
    validateLedger(row.state.ledger);
    return times;
  }

  async function measure(kind, actionFor) {
    const times = [], batches = [];
    const revision = row.revision, startPushes = pushes, startCalls = calls, startConflicts = conflicts, startDrops = dropped;
    for (let i = 1; i <= rounds; i++) {
      const batch = await burst(actionFor(i));
      times.push(...batch);
      batches.push(round(Math.max(...batch)));
    }
    times.sort((a, b) => a - b);
    // All request completions, including intentional stale-position drops.
    const percentile = (q) => round(times[Math.ceil(q * times.length) - 1]);
    return {
      kind, n: times.length, p50Ms: percentile(0.5), p95Ms: percentile(0.95), maxMs: round(times.at(-1)),
      commits: row.revision - revision, rpcAndAuth: calls - startCalls, conflicts: conflicts - startConflicts,
      dropped: dropped - startDrops, peerMessages: pushes - startPushes, burstMaxMs: batches,
    };
  }

  const openMs = (await burst()).map(round);
  assert.equal(row.state.rooms.BEMTADUVLY.snapshot.players.length, count);
  const move = (i) => ({ kind: 'move', x: 300 + i, y: 300 });
  const harvest = (i) => ({ kind: 'harvest', plot: tiles[i] });
  const buy = () => ({ kind: 'buy', item: 'seed-carrot', at: 'general', n: 1 });
  const stats = [];
  // Warm each action once before sampling; only openMs includes cold auth and
  // world startup. No movement is needed to harvest a ripe field here.
  await burst(move(0));
  stats.push(await measure('move', move));
  await burst(harvest(0));
  stats.push(await measure('harvest', harvest));
  await burst({ kind: 'area', area: 'market', x: 0, y: 0 });
  await burst(buy());
  const balances = { ...row.state.ledger.accounts };
  stats.push(await measure('buy', buy));
  for (const { uid } of players) {
    const bag = row.state.life.bag[uid];
    assert.equal(bag.produce.carrot, rounds + 1);
    assert.equal(bag.seeds.carrot, 3 + rounds + 1);
    const wallet = 'wallet-' + uid;
    assert.equal(row.state.ledger.accounts[wallet], balances[wallet] - rounds * CROP_INFO.carrot.seed);
  }
  return { backend, players: count, openMs, stats };
}

const cases = [];
for (const backend of target === 'both' ? ['edge', 'worker'] : [target])
  for (const n of [1, 4, 8]) cases.push(await benchmark(n, backend));
process.stdout.write(JSON.stringify({ node: process.version, rpcMs, rounds, cases }, null, 2) + '\n');
