// Measures how smoothly a walking friend is drawn (server M2.1), before and
// after the snapshot-interpolation change, against a local `wrangler dev`.
//
//   CHROMIUM_PATH=/path/to/chrome node --experimental-strip-types scripts/measure-friend-motion.mjs [seconds]
//
// - A fake Supabase (dummy keys, never the real project) and the Worker +
//   Village object under `wrangler dev`, like server/scripts/local-smoke.mjs.
// - Two Chromium pages, each with its own village WebSocket. Every message
//   is delayed one way by base ± jitter (uniform, order kept, like TCP), so a
//   round trip is e.g. 80 ± 40 ms.
// - Page A walks a circle at walking speed (scene units), sampled like the
//   scenes do. Page B draws A every frame and records where.
// - "before": the M2 client — A sends a sample at most every 220 ms and only
//   after the previous answer; B applies pushes in 50 ms batches and walks
//   the figure to the latest point at 1.1× (1.9× when far) walking speed.
// - "after": the M2.1 client — A sends every 160 ms with its own clock (mv.at),
//   up to 4 unanswered; B plays app/lounge-friend-motion.ts (the real module).
//
// The senders/receivers are faithful copies of the client's timing rules,
// not the whole game screen (that needs a real Supabase login).
// Prints a table: stops while walking, speed variation (sd/mean), lag.
import http from 'node:http';
import fs from 'node:fs/promises';
import { spawn } from 'node:child_process';
import { createRequire } from 'node:module';
import ts from 'typescript';
import { newLoungeLedger } from '../app/lounge-economy.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';

const SECONDS = Number(process.argv[2] ?? 20);
const CHROMIUM = process.env.CHROMIUM_PATH;
if (!CHROMIUM) throw new Error('CHROMIUM_PATH is needed');
const SB_PORT = 54339,
  WK_PORT = 8799;
const NETS = [
  { name: '80±40ms', base: 40, jitter: 20 },
  { name: '200±80ms', base: 100, jitter: 40 },
];
/** Scene units per network unit (a region about 60 units across), walking speed as in the scenes. */
const SCALE = 0.6,
  WALK = 5.2;
const CIRCLE = { cx: 50, cy: 65, r: 20 }; // network units, inside the room clamp (x 15..85, y 42..88)

// ---------- fake Supabase ----------
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
const row = { revision: 1, state: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} } };
const members = new Map(),
  sessions = new Map();
for (const actor of [0, 1]) {
  const uid = crypto.randomUUID(),
    sid = crypto.randomUUID();
  members.set(uid, { user_id: uid, username: ACCOUNT_IDS[actor], actor, save: null, save_revision: 0, updated_at: '2026-12-01T00:00:00Z', activated: true });
  sessions.set(`${b64({ alg: 'none' })}.${b64({ session_id: sid, exp: Math.floor(Date.now() / 1000) + 3600 })}.x`, { uid, sid });
}
const [tokA, tokB] = [...sessions.keys()];
const fake = http.createServer(async (req, res) => {
  let body = '';
  for await (const c of req) body += c;
  const send = (status, data) => {
    res.writeHead(status, { 'content-type': 'application/json' });
    res.end(JSON.stringify(data));
  };
  const auth = (req.headers.authorization ?? '').replace(/^Bearer /, '');
  if (req.url === '/auth/v1/user') {
    const s = sessions.get(auth);
    return s ? send(200, { id: s.uid }) : send(401, { msg: 'bad jwt' });
  }
  if (req.url === '/realtime/v1/api/broadcast') return send(202, {});
  const m = req.url.match(/^\/rest\/v1\/rpc\/(\w+)$/);
  if (!m || auth !== 'dummy-service-key') return send(404, { message: 'not found' });
  const a = body ? JSON.parse(body) : {};
  if (m[1] === 'hh_world_read') return send(200, { ...row, now: Date.now() });
  if (m[1] === 'hh_world_commit') {
    if (a.p_expected !== row.revision) return send(200, null);
    row.revision++;
    row.state = a.p_state;
    return send(200, row.revision);
  }
  if (m[1] === 'hh_session_member') {
    const ok = [...sessions.values()].some((s) => s.uid === a.p_uid && s.sid === a.p_session);
    return send(200, ok ? members.get(a.p_uid) : null);
  }
  send(400, { message: 'unknown rpc' });
});
await new Promise((r) => fake.listen(SB_PORT, '127.0.0.1', r));

const wrangler = spawn(
  'npx',
  ['wrangler', 'dev', '--config', 'server/wrangler.jsonc', '--port', String(WK_PORT), '--ip', '127.0.0.1', '--var', `SUPABASE_URL:http://127.0.0.1:${SB_PORT}`, '--var', 'SUPABASE_SERVICE_ROLE_KEY:dummy-service-key', '--log-level', 'warn'],
  { detached: true, stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, WRANGLER_SEND_METRICS: 'false', NO_PROXY: '127.0.0.1,localhost', no_proxy: '127.0.0.1,localhost' } },
);
let out = '';
wrangler.stdout.on('data', (d) => (out += d));
wrangler.stderr.on('data', (d) => (out += d));
const base = `http://127.0.0.1:${WK_PORT}`;
for (let i = 0; ; i++) {
  try {
    if ((await fetch(base + '/health', { signal: AbortSignal.timeout(2000) })).ok) break;
  } catch {}
  if (i > 120) {
    console.error(out);
    throw new Error('wrangler dev did not start');
  }
  await new Promise((r) => setTimeout(r, 500));
}

const api = async (token, body) => {
  const r = await fetch(base + '/functions/v1/hohyeon-api', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify(body),
  });
  return { status: r.status, data: await r.json() };
};
const player = (token) => ({ token, connection: crypto.randomUUID(), sequence: 0, code: '' });
async function join(p, op) {
  const r = await api(p.token, { op: 'world', command: { op, code: p.code || 'BEMTADUVLY', connection: p.connection, requestId: crypto.randomUUID(), sequence: ++p.sequence, epoch: 0 } });
  if (r.status !== 200) throw new Error(op + ' ' + JSON.stringify(r.data));
  p.code = r.data.code;
}

// ---------- the page side ----------
const motionSrc = ts
  .transpileModule(await fs.readFile(new URL('../app/lounge-friend-motion.ts', import.meta.url), 'utf8'), { compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.ESNext } })
  .outputText.replace(/^export /gm, '');
const pageScript = `${motionSrc}
window.FM = { FriendMotion, FriendTrack, feedTrack };
window.now = () => performance.timeOrigin + performance.now();
/** One village socket with one-way delay base ± jitter both ways (order kept). */
window.connect = (o) => new Promise((ok, bad) => {
  const ws = new WebSocket(o.url, ['bumtadew', o.token]);
  let up = 0, down = 0;
  const d = () => o.base + (Math.random() * 2 - 1) * o.jitter;
  window.net = {
    send(m) { const t = Math.max(up, performance.now() + d()); up = t; setTimeout(() => ws.send(JSON.stringify(m)), t - performance.now()); },
    on: () => {},
  };
  ws.onmessage = (ev) => {
    if (typeof ev.data !== 'string' || ev.data === 'pong') return;
    const t = Math.max(down, performance.now() + d()); down = t;
    setTimeout(() => window.net.on(JSON.parse(ev.data)), t - performance.now());
  };
  ws.onerror = () => bad(new Error('socket failed'));
  ws.onopen = () => { window.net.send({ t: 'w', id: 1, command: { op: 'read', code: o.code, connection: o.connection } }); ok(); };
});
`;

/** Walker (page A). The true path: angle advances at WALK / (r·SCALE) rad/s from t0. */
function walker({ send: how, code, connection, sequence, t0, c, scale, walk, seconds }) {
  const w = walk / (c.r * scale);
  const at = (t) => { const a = ((t - t0) / 1000) * w; return { x: c.cx + c.r * Math.cos(a), y: c.cy + c.r * Math.sin(a) }; };
  let seq = sequence, id = 10, inflight = 0, lastSend = -1e9, lastSample = -1e9, sample = null, sent = null;
  const answered = new Map();
  let answeredAt = -1e9;
  window.net.on = (m) => { if (m.t === 'r') { inflight--; answeredAt = performance.now(); answered.set(m.id, m.status); } };
  const { gap, sampleGap, maxInflight, withAt } = how;
  window.walkStats = { sent: 0, refused: 0 };
  return new Promise((done) => {
    const timer = setInterval(() => {
      const p = performance.now();
      // The scene: a sample every sampleGap ms while walking (frame-quantised).
      if (p - lastSample > sampleGap) { lastSample = p; sample = { ...at(window.now()), at: Math.round(p) }; }
      // The room: one at a time after the answer (before) / every gap, up to 4 (after).
      // HTTP waits `gap` after the answer, the socket `gap` after the send.
      const since = how.afterAnswer ? p - answeredAt : p - lastSend;
      if (sample && sample !== sent && inflight < maxInflight && since >= gap) {
        sent = sample; lastSend = p; inflight++; window.walkStats.sent++;
        const command = { op: 'action', code, connection, requestId: crypto.randomUUID(), sequence: ++seq, action: { kind: 'move', x: sample.x, y: sample.y } };
        window.net.send({ t: 'w', id: ++id, command, ...(withAt ? { mv: { at: sample.at } } : {}) });
      }
      if (window.now() - t0 > seconds * 1000) {
        clearInterval(timer);
        window.walkStats.refused = [...answered.values()].filter((s) => s !== 200).length;
        done({ ...window.walkStats, sequence: seq });
      }
    }, 16);
  });
}

/** Observer (page B): draws the friend every ~16 ms and records it (scene units). */
function observer({ mode, scale, walk, seconds, snap }) {
  const frames = [];
  let pos = null, target = null, queue = null, batch = null, lastT = performance.now(), arrivals = 0;
  const fm = new window.FM.FriendMotion(), track = new window.FM.FriendTrack({ snap, walkSpeed: walk });
  let taken = 0, fid = null;
  const conv = (q) => ({ x: q.x * scale, z: q.y * scale });
  window.net.on = (m) => {
    if (m.t !== 'pos') return;
    arrivals++;
    fid ??= m.id;
    window.firstPos ??= m;
    if (mode === 'after') fm.note(m.id, m, { at: m.at, still: !!m.still });
    else { queue = m; batch ??= setTimeout(() => { batch = null; target = conv(queue); }, 50); }
  };
  const t0 = window.now();
  return new Promise((done) => {
    const timer = setInterval(() => {
      const p = performance.now(), dt = Math.min(0.25, (p - lastT) / 1000);
      lastT = p;
      if (mode === 'after') {
        if (fid) taken = window.FM.feedTrack(track, fid, taken, { area: window.firstPos.area }, conv, { x: 0, y: 0 }, fm, p);
        if (track.tail()) { const f = track.step(p); pos = { x: f.x, z: f.z }; }
      } else if (target) {
        pos ??= { ...target };
        const gx = target.x - pos.x, gz = target.z - pos.z, gd = Math.hypot(gx, gz);
        if (gd > snap) pos = { ...target };
        else if (gd > 0.02) { const s = Math.min(gd, walk * (gd > 1.2 ? 1.9 : 1.1) * dt); pos = { x: pos.x + (gx / gd) * s, z: pos.z + (gz / gd) * s }; }
      }
      if (pos) frames.push({ t: window.now(), x: pos.x, z: pos.z, delay: mode === 'after' ? track.delay : null });
      if (window.now() - t0 > seconds * 1000) { clearInterval(timer); done({ frames, arrivals, first: window.firstPos, latest: fid && fm.latest(fid), since: fid && fm.since(fid, 0).length, tail: track.tail() ?? null }); }
    }, 16);
  });
}

function analyse(frames, t0, from) {
  const w = WALK / (CIRCLE.r * SCALE); // rad/s
  const cx = CIRCLE.cx * SCALE, cz = CIRCLE.cy * SCALE;
  const speeds = [],
    lags = [];
  let stops = 0,
    stopped = false;
  for (let i = 1; i < frames.length; i++) {
    const a = frames[i - 1],
      b = frames[i];
    if (b.t - t0 < from) continue;
    const dt = (b.t - a.t) / 1000;
    if (dt <= 0) continue;
    const v = Math.hypot(b.x - a.x, b.z - a.z) / dt;
    speeds.push(v);
    const slow = v < 0.1 * WALK;
    if (slow && !stopped) stops++;
    stopped = slow;
    // Lag: how long ago the true walker was where the figure is drawn.
    const truth = ((b.t - t0) / 1000) * w;
    let drawn = Math.atan2(b.z - cz, b.x - cx);
    let d = truth - drawn;
    d = ((d % (2 * Math.PI)) + 2 * Math.PI) % (2 * Math.PI);
    if (d > Math.PI * 1.5) d -= 2 * Math.PI; // slightly ahead
    lags.push((d / w) * 1000);
  }
  const mean = speeds.reduce((s, v) => s + v, 0) / speeds.length;
  const sd = Math.sqrt(speeds.reduce((s, v) => s + (v - mean) ** 2, 0) / speeds.length);
  lags.sort((x, y) => x - y);
  return { stops, cv: sd / mean, mean, lag: lags.reduce((s, v) => s + v, 0) / lags.length, lag95: lags[Math.floor(lags.length * 0.95)] };
}

const { chromium } = createRequire(import.meta.url)('playwright');
const browser = await chromium.launch({ executablePath: CHROMIUM, args: ['--disable-background-timer-throttling', '--disable-renderer-backgrounding'] });
const results = [];
try {
  const a = player(tokA),
    b = player(tokB);
  await join(a, 'open');
  b.code = a.code;
  await join(b, 'join');
  const url = base.replace('http', 'ws') + '/functions/v1/hohyeon-api/ws';
  const SEND = {
    m2: { gap: 220, sampleGap: 180, maxInflight: 1, withAt: false },
    m21: { gap: 160, sampleGap: 150, maxInflight: 4, withAt: true },
    // A friend on HTTP (socket blocked): 500 ms after each answer, no sender clock.
    http: { gap: 500, sampleGap: 150, maxInflight: 1, withAt: false, afterAnswer: true },
  };
  const runs = [
    ...NETS.flatMap((net) => [
      { net, mode: 'before', send: SEND.m2, label: '전(M2)' },
      { net, mode: 'after', send: SEND.m21, label: '후(M2.1)' },
    ]),
    { net: NETS[0], mode: 'before', send: SEND.http, label: 'HTTP 친구 · 전' },
    { net: NETS[0], mode: 'after', send: SEND.http, label: 'HTTP 친구 · 후' },
  ];
  for (const { net, mode, send, label } of runs) {
      const pages = [];
      for (const p of [a, b]) {
        const pg = await (await browser.newContext()).newPage();
        await pg.goto(base + '/health');
        await pg.addScriptTag({ content: pageScript });
        await pg.evaluate((o) => window.connect(o), { url, token: p.token, code: p.code, connection: p.connection, base: net.base, jitter: net.jitter });
        pages.push(pg);
      }
      await new Promise((r) => setTimeout(r, 800));
      const t0 = await pages[0].evaluate(() => window.now() + 300);
      const [walked, seen] = await Promise.all([
        pages[0].evaluate(walker, { send, code: a.code, connection: a.connection, sequence: a.sequence, t0, c: CIRCLE, scale: SCALE, walk: WALK, seconds: SECONDS }),
        pages[1].evaluate(observer, { mode, scale: SCALE, walk: WALK, seconds: SECONDS + 0.3, snap: 8 }),
      ]);
      a.sequence = walked.sequence;
      if (process.env.MEASURE_DEBUG) console.log(mode, JSON.stringify({ first: seen.first, latest: seen.latest, since: seen.since, tail: seen.tail, frames: seen.frames.length }));
      const s = analyse(seen.frames, t0, 3000);
      const delays = seen.frames.map((f) => f.delay).filter((d) => d !== null);
      results.push({ net: net.name, mode, label, ...s, sentPerSec: walked.sent / SECONDS, pushPerSec: seen.arrivals / SECONDS, refused: walked.refused, delay: delays.length ? delays.reduce((x, y) => x + y, 0) / delays.length : null });
      for (const pg of pages) await pg.context().close();
    }
} catch (e) {
  console.error(out.slice(-3000));
  throw e;
} finally {
  await browser.close();
  try {
    if (wrangler.pid) process.kill(-wrangler.pid, 'SIGTERM');
  } catch {}
  fake.close();
}

const f = (v, d = 0) => (v === null || v === undefined ? '—' : v.toFixed(d));
console.log(`\n${SECONDS}s walking a circle at ${WALK} units/s, first 3 s skipped\n`);
console.log('| 왕복 지연 | 방식 | 멈춤 | 속도 변동(sd/평균) | 평균 속도 | 늦음 평균 / p95 (ms) | 보간 지연(ms) | 보냄/초 | 받음/초 | 버린 위치 |');
console.log('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |');
for (const r of results)
  console.log(`| ${r.net} | ${r.label} | ${r.stops} | ${f(r.cv, 3)} | ${f(r.mean, 2)} | ${f(r.lag)} / ${f(r.lag95)} | ${f(r.delay)} | ${f(r.sentPerSec, 1)} | ${f(r.pushPerSec, 1)} | ${r.refused} |`);
