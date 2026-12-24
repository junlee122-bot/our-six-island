// Exercise the shipped fetch path without a real account or network.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import ts from 'typescript';
import { maintenanceNow, setMaintenance } from '../app/lounge-maintenance.ts';

const file = new URL('../app/lounge-auth.ts', import.meta.url);
const { outputText } = ts.transpileModule(await readFile(file, 'utf8'), {
  compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.ESNext },
});
const source = outputText
  .replace(/import .* from ['"]@supabase\/supabase-js['"];?/, '')
  .replace(/from ['"](\.\/[^'"]+)['"]/g, (_, spec) => 'from ' + JSON.stringify(new URL(spec + '.ts', file).href));
const cf = 'https://bumtadew-village.junlee122.workers.dev';
const api = '/functions/v1/hohyeon-api';
async function client(replies, search = '') {
  const calls = [], events = [];
  const name = crypto.randomUUID();
  globalThis[name] = {
    createClient: () => ({ auth: { getSession: async () => ({ data: { session: { user: { id: 'one' }, access_token: 'fixture' } } }) } }),
    window: { location: { search, hostname: 'example.com' }, dispatchEvent: (event) => events.push(event.type) },
    fetch: async (url, init) => {
      calls.push({ url, body: init.body });
      const reply = replies.shift();
      if (reply instanceof Error) throw reply;
      assert.ok(reply, 'unexpected fetch');
      return reply;
    },
  };
  try {
    const code = 'const {createClient, window, fetch} = globalThis[' + JSON.stringify(name) +
      '], navigator = {onLine:true}, localStorage = null;\n' + source;
    return { calls, events, ...await import('data:text/javascript;base64,' + Buffer.from(code).toString('base64')) };
  } finally {
    delete globalThis[name];
  }
}

test('login/status always use Supabase, gameplay defaults to Worker, off uses original API', async () => {
  const c = await client([Response.json({ ok: true, maintenance: null }), Response.json({ profile: 1 })]);
  await c.pingMaintenance();
  assert.equal(await c.fetchProfile(), 1);
  assert.deepEqual(c.calls.map(x => x.url), [c.CLOUD_URL + '/functions/v1/hohyeon-auth', cf + api]);
  const off = await client([Response.json({ profile: 2 })], '?server=off');
  assert.equal(await off.fetchProfile(), 2);
  assert.equal(off.calls[0].url, c.CLOUD_URL + api);
});

test('profile bootstrap survives an unreachable Worker, HTML outage page or bad gateway without leaving it', async () => {
  for (const failed of [new TypeError('network'), new Response('unavailable', { status: 503 }), Response.json({}, { status: 502 })]) {
    const c = await client([failed, Response.json({ profile: 8 }), Response.json({ profile: 8 })]);
    assert.equal(await c.fetchProfile(), 8);
    assert.equal(await c.fetchProfile(), 8);
    // Supabase answers the failed read once; the next call is back on the Worker.
    assert.deepEqual(c.calls.map(x => x.url), [cf + api, c.CLOUD_URL + api, cf + api]);
    assert.deepEqual(c.events, []);
    assert.equal(c.cfServer(), cf);
  }
});

test('two bootstrap outages in a row trip the page to Supabase', async () => {
  const fail = () => Response.json({}, { status: 502 });
  const c = await client([fail(), Response.json({ profile: 1 }), fail(), Response.json({ profile: 2 }), Response.json({ profile: 3 })]);
  assert.equal(await c.fetchProfile(), 1);
  assert.equal(await c.fetchProfile(), 2);
  assert.equal(await c.fetchProfile(), 3);
  assert.deepEqual(c.calls.map(x => x.url), [cf + api, c.CLOUD_URL + api, cf + api, c.CLOUD_URL + api, c.CLOUD_URL + api]);
  assert.deepEqual(c.events, [c.SERVER_FALLBACK_EVENT]);
  assert.equal(c.cfServer(), '');
});

test('denials, busy responses and maintenance never switch servers', async () => {
  for (const status of [401, 403, 409, 429, 503]) {
    const maintenance = status === 503 ? { note: '점검' } : null;
    const c = await client([Response.json({ error: 'denied', maintenance }, { status })]);
    await assert.rejects(c.fetchProfile(), { status });
    assert.equal(c.calls.length, 1);
    assert.equal(c.cfServer(), cf);
    assert.deepEqual(c.events, status === 401 ? ['hohyeon-session-expired'] : []);
    assert.deepEqual(maintenanceNow(), maintenance);
    setMaintenance(null);
  }
});

test('fallback preserves the command receipt and never replays an ambiguous profile save', async () => {
  const c = await client([new Error(), Response.json({}, { status: 504 }), Response.json({ ok: true })]);
  const body = { op: 'world', command: { op: 'action', action: { kind: 'buy' }, requestId: 'receipt', sequence: 3 } };
  await assert.rejects(c.cloudCall('hohyeon-api', body), { status: 503 });
  assert.deepEqual(await c.cloudCall('hohyeon-api', body), { ok: true });
  assert.deepEqual(c.calls.map(x => x.url), [cf + api, cf + api, c.CLOUD_URL + api]);
  assert.ok(c.calls.every(x => x.body === JSON.stringify(body)));
  const save = await client([new Error(), new Error()]);
  save.noteCfOutage(true);
  await assert.rejects(save.cloudCall('hohyeon-api', { op: 'save', revision: 9, save: {} }), { status: 503 });
  assert.equal(save.calls.length, 1);
  assert.equal(save.cfServer(), '');
});
