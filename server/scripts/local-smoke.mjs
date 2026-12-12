// Local end-to-end check of the Cloudflare village server with `wrangler dev`
// (miniflare): starts a fake Supabase (world row, members, auth, realtime) on
// 127.0.0.1, runs the Worker + Village object against it, and replays the
// requests a client makes (profile, open, move, daily, read, save, visit).
//   node --experimental-strip-types server/scripts/local-smoke.mjs
// Uses dummy keys only; never talks to the real Supabase project.
import http from 'node:http';
import { spawn } from 'node:child_process';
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
  const usage = await api(tokA, { op: 'usage' });
  assert.ok(usage.data.requests >= 10, JSON.stringify(usage.data));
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
