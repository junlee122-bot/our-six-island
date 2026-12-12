// Local end-to-end check of the Cloudflare village server with `wrangler dev`
// (miniflare): starts a fake Supabase (world row, members, auth, realtime) on
// 127.0.0.1, runs the Worker + Village object against it, and replays the
// requests a client makes (profile, open, move, daily, read, save, visit).
//   node --experimental-strip-types server/scripts/local-smoke.mjs
// Server M2: then two WebSocket clients (Node's WebSocket, and with
// CHROMIUM_PATH set two real Chromium pages) check that a move reaches the
// friend at once, a durable change pushes a view, and answers come back.
// Uses dummy keys only; never talks to the real Supabase project.
import http from 'node:http';
import { spawn } from 'node:child_process';
import { createRequire } from 'node:module';
import assert from 'node:assert/strict';
import { newLoungeLedger } from '../../app/lounge-economy.ts';
import { ACCOUNT_IDS } from '../../app/lounge-accounts.ts';

const SB_PORT = 54329,
  WK_PORT = 8789;
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
const row = { revision: 1, state: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} } };
const members = new Map(),
  sessions = new Map(),
  calls = [];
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
  if (req.url === '/realtime/v1/api/broadcast') {
    calls.push('broadcast');
    return send(202, {});
  }
  const m = req.url.match(/^\/rest\/v1\/rpc\/(\w+)$/);
  if (!m || auth !== 'dummy-service-key') return send(404, { message: 'not found' });
  const name = m[1],
    a = body ? JSON.parse(body) : {};
  calls.push(name);
  if (name === 'hh_world_read') return send(200, { ...row, now: Date.now() });
  if (name === 'hh_world_commit') {
    if (a.p_expected !== row.revision) return send(200, null);
    row.revision++;
    row.state = a.p_state;
    return send(200, row.revision);
  }
  if (name === 'hh_session_member') {
    const ok = [...sessions.values()].some((s) => s.uid === a.p_uid && s.sid === a.p_session);
    return send(200, ok ? members.get(a.p_uid) : null);
  }
  if (name === 'hh_member') return send(200, [...members.values()].find((x) => x.username === a.p_username) ?? null);
  if (name === 'hh_profile_save') {
    const x = members.get(a.p_uid);
    if (x.save_revision !== a.p_expected) return send(200, { conflict: true, save: x.save, revision: x.save_revision, updatedAt: x.updated_at });
    x.save = a.p_save;
    x.save_revision++;
    return send(200, { conflict: false, save: x.save, revision: x.save_revision, updatedAt: x.updated_at });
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

const step = (s) => process.env.SMOKE_DEBUG && console.log('step', s);
const api = async (token, body) => {
  step(body.op + ' ' + (body.command?.op ?? ''));
  // Same request the client's cloudCall() sends, only the base URL differs.
  const r = await fetch(base + '/functions/v1/hohyeon-api', {
    method: 'POST',
    headers: { apikey: 'sb_publishable_x', 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(20000),
  });
  return { status: r.status, data: await r.json(), headers: r.headers };
};
const player = (token) => ({ token, connection: crypto.randomUUID(), sequence: 0, epoch: 0, code: '' });
const world = async (p, op, extra = {}) => {
  const command = {
    op,
    connection: p.connection,
    code: p.code,
    ...(!['read', 'wallet'].includes(op) ? { requestId: crypto.randomUUID(), sequence: ++p.sequence } : {}),
    ...(['open', 'join'].includes(op) ? { epoch: p.epoch } : {}),
    ...extra,
  };
  const r = await api(p.token, { op: 'world', command });
  if (r.status === 200) {
    p.epoch = r.data.epoch ?? p.epoch;
    if (r.data.code) p.code = r.data.code;
  }
  return r;
};

/** One socket client: answers by id, pushes in a list. */
function socketClient(token) {
  const ws = new WebSocket(base.replace('http', 'ws') + '/functions/v1/hohyeon-api/ws', ['bumtadew', token]);
  const pending = new Map(),
    pushes = [];
  let id = 0;
  ws.onmessage = (ev) => {
    if (ev.data === 'pong') return pushes.push({ t: 'pong', at: performance.now() });
    const m = JSON.parse(ev.data);
    if (m.t === 'r') pending.get(m.id)?.(m);
    else pushes.push({ ...m, at: performance.now() });
  };
  const opened = new Promise((ok, bad) => {
    ws.onopen = ok;
    ws.onerror = () => bad(new Error('socket failed'));
  });
  return {
    ws,
    pushes,
    opened,
    request(command) {
      const n = ++id;
      return new Promise((ok) => {
        pending.set(n, ok);
        ws.send(JSON.stringify({ t: 'w', id: n, command }));
      });
    },
  };
}
const until = async (fn, ms = 3000) => {
  const t0 = performance.now();
  while (!fn()) {
    if (performance.now() - t0 > ms) throw new Error('timed out waiting');
    await new Promise((r) => setTimeout(r, 5));
  }
};

async function sockets(a, b) {
  step('sockets');
  const bad = socketClient('nope');
  await assert.rejects(bad.opened, /socket failed/, 'a bad token cannot open a socket');
  const A = socketClient(a.token),
    B = socketClient(b.token);
  await Promise.all([A.opened, B.opened]);
  assert.equal(A.ws.protocol, 'bumtadew');
  // Each socket says once where it is (the client's catch-up read on open).
  for (const [s, p] of [[A, a], [B, b]]) {
    const r = await s.request({ op: 'read', code: p.code, connection: p.connection });
    assert.equal(r.status, 200, JSON.stringify(r.data));
  }
  const lat = [];
  for (let i = 0; i < 8; i++) {
    const before = B.pushes.length,
      t0 = performance.now();
    const r = await A.request({ op: 'action', code: a.code, connection: a.connection, requestId: crypto.randomUUID(), sequence: ++a.sequence, action: { kind: 'move', x: 120 + i * 9, y: 260 } });
    assert.equal(r.status, 200, JSON.stringify(r.data));
    assert.equal(r.data.slim, true, 'a move answer is slim');
    await until(() => B.pushes.slice(before).some((m) => m.t === 'pos'));
    lat.push(B.pushes.slice(before).find((m) => m.t === 'pos').at - t0);
  }
  assert.equal(A.pushes.filter((m) => m.t === 'pos').length, 0, 'the mover gets no echo');
  const before = B.pushes.length;
  const st = await A.request({ op: 'action', code: a.code, connection: a.connection, requestId: crypto.randomUUID(), sequence: ++a.sequence, action: { kind: 'status', text: '소켓 확인' } });
  assert.equal(st.status, 200, JSON.stringify(st.data));
  await until(() => B.pushes.slice(before).some((m) => m.t === 'view'));
  const view = B.pushes.slice(before).find((m) => m.t === 'view');
  assert.ok(view.data.revision >= st.data.revision);
  A.ws.send('ping');
  await until(() => A.pushes.some((m) => m.t === 'pong'));
  A.ws.close();
  B.ws.close();
  console.log('sockets ok: move → friend push ms', lat.map((x) => Math.round(x)).join(' '));
  if (process.env.CHROMIUM_PATH) await browsers(a, b);
}

/** Two real Chromium pages: the browser's own WebSocket with the token subprotocol. */
async function browsers(a, b) {
  step('browsers');
  // Not a dependency of this repo: the machine's own Playwright (CJS require honours NODE_PATH).
  const { chromium } = createRequire(import.meta.url)('playwright');
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH });
  try {
    const url = base.replace('http', 'ws') + '/functions/v1/hohyeon-api/ws';
    const page = async (p) => {
      const pg = await (await browser.newContext()).newPage();
      await pg.goto(base + '/health');
      await pg.evaluate(
        ([url, token, code, connection]) =>
          new Promise((ok, bad) => {
            const ws = new WebSocket(url, ['bumtadew', token]);
            window.got = [];
            window.ws = ws;
            ws.onmessage = (ev) => window.got.push({ m: JSON.parse(ev.data), at: performance.now() });
            ws.onerror = () => bad(new Error('browser socket failed'));
            ws.onopen = () => {
              ws.send(JSON.stringify({ t: 'w', id: 1, command: { op: 'read', code, connection } }));
              ok();
            };
          }),
        [url, p.token, p.code, p.connection],
      );
      return pg;
    };
    const pa = await page(a),
      pb = await page(b);
    const waitFor = (pg, pred) => pg.waitForFunction(pred, null, { timeout: 5000 });
    await waitFor(pa, () => window.got.some((x) => x.m.t === 'r' && x.m.id === 1));
    await waitFor(pb, () => window.got.some((x) => x.m.t === 'r' && x.m.id === 1));
    await pa.evaluate(
      ([code, connection, sequence]) => {
        window.sentAt = Date.now();
        window.ws.send(JSON.stringify({ t: 'w', id: 2, command: { op: 'action', code, connection, requestId: crypto.randomUUID(), sequence, action: { kind: 'move', x: 333, y: 277 } } }));
      },
      [a.code, a.connection, ++a.sequence],
    );
    const sentAt = await pa.evaluate(() => window.sentAt);
    await waitFor(pb, () => window.got.some((x) => x.m.t === 'pos'));
    const got = Date.now();
    const pos = await pb.evaluate(() => window.got.find((x) => x.m.t === 'pos').m);
    assert.equal(pos.id === undefined, false);
    console.log('browsers ok: move → other browser in', got - sentAt, 'ms (incl. polling)', { x: pos.x, y: pos.y });
  } finally {
    await browser.close();
  }
}

try {
  const pre = await fetch(base + '/functions/v1/hohyeon-api', { method: 'OPTIONS' });
  assert.equal(pre.status, 204);
  assert.equal(pre.headers.get('access-control-max-age'), '86400');
  const a = player(tokA),
    b = player(tokB);
  const prof = await api(tokA, { op: 'profile' });
  assert.equal(prof.status, 200, JSON.stringify(prof.data));
  assert.ok(prof.headers.get('x-request-id'));
  assert.equal((await api('nope', { op: 'profile' })).status, 401);
  const open = await world(a, 'open');
  assert.equal(open.status, 200, JSON.stringify(open.data));
  assert.ok(row.state.rooms[a.code], 'room in the row before the reply');
  b.code = a.code;
  assert.equal((await world(b, 'join')).status, 200);
  const rev = row.revision,
    commits = calls.filter((c) => c === 'hh_world_commit').length;
  for (let i = 0; i < 5; i++) {
    const mv = await world(a, 'action', { action: { kind: 'move', x: 200 + i * 20, y: 300 } });
    assert.equal(mv.status, 200, JSON.stringify(mv.data));
    assert.ok(mv.data.revision > rev && mv.data.revision < rev + 1, String(mv.data.revision));
  }
  assert.equal(calls.filter((c) => c === 'hh_world_commit').length, commits, 'moves stay in memory');
  const daily = await world(b, 'action', { action: { kind: 'daily' } });
  assert.equal(daily.status, 200, JSON.stringify(daily.data));
  assert.equal(row.revision, rev + 1);
  const read = await world(b, 'read');
  assert.equal(read.status, 200);
  assert.ok(read.data.revision >= rev + 1);
  const save = await api(tokA, { op: 'save', revision: 0, save: { version: 999 } });
  assert.ok([200, 400, 409].includes(save.status), JSON.stringify(save.data));
  const visit = await api(tokA, { op: 'visit', owner: 1 });
  assert.equal(visit.status, 200, JSON.stringify(visit.data));
  await sockets(a, b);
  const usage = await api(tokA, { op: 'usage' });
  assert.ok(usage.data.requests >= 10, JSON.stringify(usage.data));
  assert.ok(usage.data.ws.in > 0 && usage.data.ws.connects >= 2, JSON.stringify(usage.data));
  console.log('local smoke ok:', { revision: row.revision, rpcCalls: calls.length, usage: usage.data });
} catch (e) {
  console.error(out.slice(-3000));
  console.error('fake supabase calls:', calls.join(' '));
  throw e;
} finally {
  try {
    if (wrangler.pid) process.kill(-wrangler.pid, 'SIGTERM'); // the whole group: npx, wrangler, workerd
  } catch {}
  fake.close();
}
