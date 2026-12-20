// Exercise the production handler with local Auth / PostgREST responses only.
import test from 'node:test';
import assert from 'node:assert/strict';
import { newLoungeLedger } from '../app/lounge-economy.ts';
import { ACCOUNT_IDS } from '../app/lounge-roster.ts';

test('Edge rejects stale sessions and excess traffic, retries a revision conflict with the supplied snapshot', async (t) => {
  const endpoint = 'https://edge-fixture.invalid';
  const uid = crypto.randomUUID(), sid = crypto.randomUUID();
  const token = 'dummy.' + Buffer.from(JSON.stringify({ session_id: sid })).toString('base64url') + '.dummy';
  const member = { user_id: uid, actor: 0, username: ACCOUNT_IDS[0], save: null };
  const row = { revision: 11, now: Date.UTC(2026, 9, 7, 4), state: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} } };
  const ops = [], metrics = [];
  const prior = { Deno: globalThis.Deno, fetch: globalThis.fetch };
  t.after(() => { Object.assign(globalThis, prior); });
  const env = { SUPABASE_URL: endpoint, SUPABASE_SERVICE_ROLE_KEY: 'dummy' };
  let handle, mode = 'expired', conflicts = 0;
  globalThis.Deno = { env: { get: (k) => env[k] }, serve: (fn) => { handle = fn; } };
  t.mock.method(console, 'log', (line) => metrics.push(JSON.parse(line)));
  globalThis.fetch = async (url, init) => {
    const req = new Request(url, init);
    const { origin, pathname } = new URL(req.url);
    assert.equal(origin, endpoint);
    if (pathname === '/auth/v1/user') return Response.json({ id: uid });
    if (pathname === '/realtime/v1/api/broadcast') return Response.json({});
    const args = await req.json();
    const op = pathname.split('/').at(-1);
    ops.push(op);
    if (op === 'hh_world_begin') {
      assert.deepEqual(args, { p_uid: uid, p_session: sid });
      if (mode === 'expired') return Response.json(null);
      if (mode === 'limited') return Response.json({ limited: true });
      return Response.json({ member, row });
    }
    assert.equal(op, 'hh_world_apply');
    assert.equal(args.p_expected, row.revision);
    if (mode === 'conflict') {
      mode = 'ok';
      conflicts++;
      row.revision++;
      row.state.receipts[crypto.randomUUID()] = [];
      return Response.json({ retry: row });
    }
    row.state = args.p_state;
    return Response.json({ revision: ++row.revision });
  };
  await import('../supabase/functions/hohyeon-api/index.ts');
  const connection = crypto.randomUUID();
  const send = async (command) => {
    const res = await handle(new Request(endpoint, { method: 'POST', headers: { authorization: 'Bearer ' + token },
      body: JSON.stringify({ op: 'world', command: { ...command, connection } }) }));
    return { status: res.status, data: await res.json() };
  };
  const open = { op: 'open', epoch: 0, requestId: crypto.randomUUID(), sequence: 1, code: 'BEMTADUVLY' };
  assert.equal((await send(open)).status, 401);
  mode = 'limited';
  assert.equal((await send(open)).status, 429);
  assert.deepEqual(ops.splice(0), ['hh_world_begin', 'hh_world_begin']);
  mode = 'ok';
  const first = await send(open);
  assert.equal(first.data.ok, true);
  const code = first.data.code;
  const act = (sequence, action) => ({ op: 'action', sequence, code, requestId: crypto.randomUUID(), action });
  assert.equal((await send(act(2, { kind: 'area', area: 'market', x: 0, y: 0 }))).data.ok, true);
  const buy = act(3, { kind: 'buy', item: 'seed-carrot', at: 'general', n: 1 });
  ops.length = 0;
  mode = 'conflict';
  const result = await send(buy);
  assert.equal(result.data.ok, true);
  assert.equal(conflicts, 1);
  assert.deepEqual(ops, ['hh_world_begin', 'hh_world_apply', 'hh_world_apply']);
  assert.equal(result.data.life.me.bag.seeds.carrot, 4);
  assert.equal(result.data.revision, row.revision);
  assert.equal(result.data.packet.players.find(p => p.id === uid).balance, row.state.ledger.accounts['wallet-' + uid]);
  const rev = row.revision;
  assert.equal((await send(buy)).data.life.me.bag.seeds.carrot, 4);
  assert.equal(row.revision, rev, 'replayed purchase neither charges nor rewrites the row');
  const timing = metrics.find(({event}) => event === 'action_timing');
  assert.equal(timing.attempts, 2);
  assert.equal(timing.action, 'buy');
  assert.ok(timing.totalMs >= timing.readyMs);
  for (const secret of [uid, token, sid, buy.requestId]) assert.ok(!JSON.stringify(timing).includes(secret));
});
