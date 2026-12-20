// Bounded eight-player test for an isolated Worker seeded with eightFixture().
// EIGHT_WS_URL = full socket URL. Non-local hosts must return isolated:true
// and ok:true at /health. EIGHT_TOKENS = JSON array of 8 test tokens
// in actor order. EIGHT_DELAY_MS = minimum time between waves (default 240).
// EIGHT_CONTINUOUS=1 also drives four independent walkers during six
// additional rounds of two harvests and two purchases each.
// node --experimental-strip-types --no-warnings server/scripts/live-eight.mjs
// Only the report goes to stdout. Never log headers, tokens or server bodies.
import { setTimeout as sleep } from 'node:timers/promises';
import { CROP_INFO } from '../../app/lounge-life.ts';
import { WS_PROTOCOL } from '../../app/lounge-village-socket.ts';
import { eightFixture, PLOTS, ROUNDS } from './eight-fixture.mjs';

const code = 'BEMTADUVLY';
const moves = 16;
const delay = Number(process.env.EIGHT_DELAY_MS ?? 240);
const now = () => performance.now();
const round = n => Math.round(n * 10) / 10;
const players = eightFixture().players;
const samples = {};
const positions = new Map();
const continuous = process.env.EIGHT_CONTINUOUS === '1';
const market = [players[2], players[3]];
const lastArrival = new Map();
let outOfOrder = 0, outsideArea = 0;
let phase = 'configuration';
class CheckFailure extends Error {}
function check(ok, message) {
  if (!ok) throw new CheckFailure(message);
}
function record(kind, ms, serverMs, dbMs) {
  const row = samples[kind] ??= { elapsed: [], server: [], db: [] };
  row.elapsed.push(ms);
  if (Number.isFinite(serverMs)) row.server.push(serverMs);
  if (Number.isFinite(dbMs)) row.db.push(dbMs);
}
function stats(values) {
  const sorted = [...values].sort((a, b) => a - b);
  const quantile = q => sorted.length ? round(sorted[Math.ceil(sorted.length * q) - 1]) : null;
  return { n: sorted.length, p50Ms: quantile(0.5), p95Ms: quantile(0.95), maxMs: quantile(1) };
}

// All sockets share one monotonic clock. Match the sender's unique movement
// coordinate once per recipient; do not equate a reply with a friend's push.
function receivePosition(actor, m) {
  const item = positions.get(m.id + '/' + m.x);
  if (!item || item.y !== m.y || m.code !== code || item.actor === actor || item.seen.has(actor)) return;
  item.seen.add(actor);
  const at = now();
  if (!item.walk) return record('friendPosition', at - item.start);
  // Two buyers are in the market. Only five peers can see each walker.
  if (market.includes(players[actor])) {
    outsideArea++;
    return;
  }
  record('continuous.friendPosition', at - item.start);
  if (item.overlap) record('continuous.overlapFriend', at - item.start);
  const stream = item.actor + '/' + actor;
  const prev = lastArrival.get(stream);
  if (prev) {
    if (item.start <= prev.sent) outOfOrder++;
    record('continuous.friendGap', at - prev.at);
  }
  lastArrival.set(stream, { sent: item.start, at });
}

function connect(p, url, token) {
  const started = now();
  const ws = p.ws = new WebSocket(url, [WS_PROTOCOL, token]);
  p.connection = crypto.randomUUID();
  p.sequence = 0;
  p.id = 0;
  p.harvests = 0;
  p.buys = 0;
  return new Promise((resolve, reject) => {
    const failure = reason => {
      clearTimeout(timer);
      const e = new CheckFailure('actor ' + p.actor + ': ' + reason);
      reject(e);
      p.pending?.reject(e);
    };
    const timer = setTimeout(() => failure('handshake timeout'), 25_000);
    ws.onerror = () => failure('socket error');
    ws.onclose = () => failure('socket closed');
    ws.onopen = () => {
      clearTimeout(timer);
      if (ws.protocol !== WS_PROTOCOL) return failure('protocol mismatch');
      record('connect', now() - started);
      resolve();
    };
    ws.onmessage = event => {
      if (event.data === 'pong') return;
      let m;
      try { m = JSON.parse(event.data); }
      catch { return failure('invalid message'); }
      if (m.t === 'pos') receivePosition(p.actor, m);
      if (m.t === 'r' && p.pending && p.pending.id === m.id) p.pending.resolve(m);
    };
  });
}

async function request(p, op, action, kind, overlap = false) {
  const mutating = op === 'action' || op === 'open';
  const command = {
    op,
    ...(op !== 'wallet' && { connection: p.connection, code }),
    ...(mutating && { requestId: crypto.randomUUID(), sequence: ++p.sequence }),
    ...(op === 'open' && { epoch: p.epoch }),
    ...(op === 'action' && { action, lifeHash: p.lifeHash, stocksHash: p.stocksHash }),
  };
  check(!p.pending && p.ws.readyState === WebSocket.OPEN, 'socket unavailable');
  const id = ++p.id;
  let timer;
  const start = now();
  if (kind === 'move' || kind === 'continuous.move') {
    positions.set(p.uid + '/' + action.x, {
      start, actor: p.actor, y: action.y, seen: new Set(), walk: kind === 'continuous.move', overlap,
    });
  }
  try {
    const { status, data, serverMs, dbMs } = await new Promise((resolve, reject) => {
      p.pending = { id, resolve, reject };
      timer = setTimeout(() => reject(new CheckFailure('actor ' + p.actor + ': reply timeout')), 25_000);
      p.ws.send(JSON.stringify({ t: 'w', id, command }));
    });
    const elapsed = now() - start;
    check(status === 200 && data?.ok, 'actor ' + p.actor + ': ' + op + ' failed, status ' + (Number.isInteger(status) ? status : '?'));
    if (op !== 'wallet') check(data.code === code, 'unexpected room');
    if (data.lifeHash) p.lifeHash = data.lifeHash;
    if (data.stocksHash) p.stocksHash = data.stocksHash;
    record(kind, elapsed, serverMs, dbMs);
    if (overlap) record('continuous.overlap', elapsed);
    if (kind === 'mixed') record('mixed.' + action.kind, elapsed, serverMs, dbMs);
    if (kind === 'continuous.trade') record('continuous.' + action.kind, elapsed, serverMs, dbMs);
    return data;
  } finally {
    clearTimeout(timer);
    p.pending = null;
  }
}

// One unacknowledged command per client, like the game's movement lane.
// Send every participant's action in a wave before awaiting any reply.
async function wave(group, kind, actionFor) {
  phase = kind;
  const start = now();
  const replies = await Promise.all(group.map(async p => {
    const action = actionFor(p);
    const reply = await request(p, 'action', action, kind);
    if (action.kind === 'harvest') ++p.harvests;
    if (action.kind === 'buy') ++p.buys;
    return reply;
  }));
  await sleep(Math.max(0, delay - (now() - start)));
  return replies;
}
const move = i => p => ({ kind: 'move', x: 35 + i, y: 40 + p.actor * 2 });
const harvest = i => ({ kind: 'harvest', plot: PLOTS[i] });
const buy = () => ({ kind: 'buy', item: 'seed-carrot', at: 'general', n: 1 });
async function enterMarket(group) {
  const replies = await wave(group, 'market', () => ({ kind: 'area', area: 'market', x: 0, y: 0 }));
  for (const [i, p] of group.entries()) p.balance = replies[i].wallet.balance;
}

// Unlike mixed waves, a walker never waits for another socket. Stagger
// starts to sample the middle of saves. Each walker still waits for its
// own ack; a slow one therefore produces a measurable gap at its peers.
async function walkDuringTrades() {
  const walkers = [players[0], players[1], players[6], players[7]];
  const traders = [...market, players[4], players[5]];
  let finished = false;
  async function trade() {
    for (let i = 1; i <= ROUNDS; i++) {
      await wave(traders, 'continuous.trade', p => market.includes(p) ? buy() : harvest(ROUNDS + i));
    }
    finished = true;
  }
  async function walk(p, index) {
    await sleep(delay * (index + 1) / 6);
    // The first two walkers farmed during the preceding mixed waves.
    const offset = moves + (p.actor < 2 ? 0 : ROUNDS);
    let steps = 0, last, overlaps = 0;
    do {
      const start = now();
      last = move(offset + ++steps)(p);
      // Measured on the client, not an assertion about the DB commit phase.
      const pending = traders.some(t => t.pending);
      if (pending) overlaps++;
      await request(p, 'action', last, 'continuous.move', pending);
      await sleep(Math.max(0, delay - (now() - start)));
    } while (!finished && steps < 5 * ROUNDS);
    return { actor: p.actor, steps, overlaps, last, capped: !finished };
  }
  const [, tracks] = await Promise.all([trade(), Promise.all(walkers.map(walk))]);
  phase = 'continuous.verify';
  const state = await request(traders[2], 'read', null, phase);
  for (const t of tracks) {
    const point = state.packet.players.find(p => p.id === players[t.actor].uid);
    check(point?.x === t.last.x && point.y === t.last.y, 'walker position lost during trade');
  }
  return tracks;
}

function walkSummary(tracks) {
  const elapsed = key => samples['continuous.' + key]?.elapsed ?? [];
  const expected = elapsed('move').length * (players.length - market.length - 1);
  const delivered = elapsed('friendPosition').length;
  const gapThresholdMs = delay * 1.5;
  return {
    tracks, expected, delivered, missing: expected - delivered, outOfOrder, outsideArea,
    movesOverInterval: elapsed('move').filter(ms => ms > delay).length,
    gapThresholdMs, gapsOverThreshold: elapsed('friendGap').filter(ms => ms > gapThresholdMs).length,
  };
}

async function run() {
  const url = new URL(process.env.EIGHT_WS_URL);
  const local = ['127.0.0.1', 'localhost', '[::1]'].includes(url.hostname);
  check(url.protocol === 'wss:' || (local && url.protocol === 'ws:'), 'use WSS outside loopback');
  check(!url.username && !url.password && !url.hash, 'invalid test URL');
  if (!local) {
    // No token or gameplay request is sent until the exact origin opts in.
    phase = 'isolation';
    const health = new URL('/health', url);
    health.protocol = 'https:';
    const response = await fetch(health, { redirect: 'error', cache: 'no-store', signal: AbortSignal.timeout(15_000) });
    const status = response.ok && await response.json();
    check(status?.ok === true && status.isolated === true, 'expected an isolated test Worker');
    phase = 'configuration';
  }
  const tokens = JSON.parse(process.env.EIGHT_TOKENS);
  check(Array.isArray(tokens) && tokens.length === 8 && new Set(tokens).size === 8 &&
    tokens.every(t => typeof t === 'string' && t.length > 0), 'eight unique test sessions required');
  check(Number.isInteger(delay) && delay >= 220 && delay <= 1500, 'delay must be 220–1500 ms');

  phase = 'connect';
  const startedAt = new Date().toISOString();
  const start = now();
  await Promise.all(players.map(p => connect(p, url, tokens[p.actor])));
  phase = 'wallet';
  await Promise.all(players.map(async p => {
    const d = await request(p, 'wallet', null, 'wallet');
    // No open/action is sent until all eight replies identify our fresh seed.
    check(d.epoch === 0 && !d.activeRoom && players.every(x => d.life.actors[x.uid] === x.actor) &&
      PLOTS.every(i => d.life.me.farm[i].ready && d.life.me.farm[i].crop === 'carrot') &&
      d.life.me.bag.seeds.carrot === 3 && !d.life.me.bag.produce.carrot, 'expected a fresh eight-player fixture');
    p.epoch = d.epoch;
  }));
  phase = 'join';
  await Promise.all(players.map(p => request(p, 'open', null, 'join')));
  const roomReadyMs = round(now() - start);
  const village = await wave(players, 'village', () => ({ kind: 'area', area: 'village', x: 50, y: 60 }));
  check(village.every(d => d.packet.players.length === 8), 'eight players must share a room');

  await wave(players, 'warm.move', move(0));
  for (let i = 1; i <= moves; i++) await wave(players, 'move', move(i));
  await wave(players, 'warm.harvest', () => harvest(0));
  for (let i = 1; i <= ROUNDS; i++) await wave(players, 'harvest', () => harvest(i));

  // Two market customers, two farmers, four walkers. Each actor then joins
  // the same eight-player purchase test without resetting the previous state.
  await enterMarket(market);
  for (let i = 1; i <= ROUNDS; i++) {
    await wave(players, 'mixed', p => p.actor < 2 ? harvest(ROUNDS + i) : p.actor < 4 ? buy() : move(moves + i)(p));
  }
  const tracks = continuous ? await walkDuringTrades() : null;
  await enterMarket(players.filter(p => !market.includes(p)));
  await wave(players, 'warm.buy', buy);
  for (let i = 1; i <= ROUNDS; i++) await wave(players, 'buy', buy);

  phase = 'verify';
  const final = await Promise.all(players.map(async p => {
    const d = await request(p, 'read', null, 'read');
    const { bag, farm } = d.life.me;
    const harvested = bag.produce.carrot, seeds = bag.seeds.carrot, balance = d.wallet.balance;
    check(d.packet.players.length === 8 && d.packet.players.some(x => x.id === p.uid), 'room membership mismatch');
    check(harvested === p.harvests && PLOTS.slice(0, p.harvests).every(i => !farm[i].crop), 'harvest mismatch');
    check(seeds === 3 + p.buys && balance === p.balance - p.buys * CROP_INFO.carrot.seed, 'seed count or wallet mismatch');
    return { actor: p.actor, harvested, seeds, balanceBeforePurchases: p.balance, balance, revision: d.revision };
  }));
  const expected = moves * players.length * (players.length - 1);
  const delivered = samples.friendPosition?.elapsed.length ?? 0;
  return {
    startedAt, players: players.length, moves, rounds: ROUNDS, delayMs: delay, roomReadyMs,
    durationMs: round(now() - start), friendPositions: { expected, delivered, missing: expected - delivered },
    ...(tracks && { continuous: walkSummary(tracks) }),
    stats: Object.fromEntries(Object.entries(samples).map(([k, v]) => [k, {
      ...stats(v.elapsed),
      ...(v.server.length && { server: stats(v.server) }),
      ...(v.db.length && { db: stats(v.db) }),
    }])),
    samplesMs: samples,
    final,
  };
}

try {
  const result = await run();
  process.stdout.write(JSON.stringify(result, null, 2) + '\n');
} catch (error) {
  console.error(phase + ': ' + (error instanceof CheckFailure ? error.message : 'check test configuration or socket transport'));
  process.exitCode = 1;
} finally {
  for (const p of players) p.ws?.close();
}
