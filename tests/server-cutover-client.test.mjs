// Mixed clients: the actual CloudRoom and VillageSocket, with scripted HTTP,
// WebSocket frames and Supabase Realtime broadcasts. No network or credentials.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { setImmediate as settle } from 'node:timers/promises';
import ts from 'typescript';
import { defaultLook } from '../app/lounge-look.ts';
import { realtime } from '../app/lounge-village-socket.ts';

// Resolve the browser's extensionless imports as in server-m2.test.mjs.
const file = new URL('../app/lounge-cloud-room.ts', import.meta.url);
const { outputText } = ts.transpileModule(await readFile(file, 'utf8'), {
  compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.ESNext },
});
const stubbed = new Set(['./lounge-auth', './lounge-npc-schedule', './lounge/feedback', './lounge-settings', './lounge-turn-timer']);
const moduleUrl = (s) => 'data:text/javascript;base64,' + Buffer.from(s).toString('base64');
async function loadRoom(services) {
  const key = crypto.randomUUID();
  globalThis[key] = services;
  try {
    const stub = moduleUrl(`export const {${Object.keys(services).join(',')}} = globalThis["${key}"]`);
    const source = outputText.replace(/from\s+(['"])([^'"]+)\1/g, (_, _q, spec) =>
      'from ' + JSON.stringify(stubbed.has(spec) ? stub : new URL(spec + '.ts', file).href));
    return await import(moduleUrl(source));
  } finally {
    delete globalThis[key];
  }
}

async function client(t) {
  t.mock.timers.enable({ apis: ['setTimeout', 'Date'], now: 1_800_000_000_000 });
  const account = { id: crypto.randomUUID(), actor: 3, username: 'me', save: null, revision: 0 };
  const state = { cf: true, revision: 10.125, x: 50, hold: null, wsStatus: 200 };
  const http = [], sent = [], outages = [];
  let socket, broadcast;
  const channel = {
    on(_kind, { event }, fn) {
      if (event === 'revision') broadcast = fn;
      return this;
    },
    subscribe() { return this; },
    async unsubscribe() {},
  };
  function response(command) {
    const code = command.op === 'wallet' ? '' : command.code;
    return {
      ok: true, status: 200, code, epoch: 1, host: account.id,
      revision: state.revision, serverNow: Date.now(),
      packet: code ? { players: [{ id: 'friend', actor: 4, x: state.x, y: 50 }] } : null,
    };
  }
  const event = 'test-server-fallback';
  class AccountError extends Error {}
  const { CloudRoom, VILLAGE_CODE } = await loadRoom({
    cloud: {
      channel: () => channel,
      realtime: { async setAuth() {} },
      auth: {
        getSession: async () => ({ data: { session: { user: account, access_token: 'fake' } } }),
        onAuthStateChange: () => ({ data: { subscription: { unsubscribe() {} } } }),
      },
    },
    cloudCall: async (_fn, { command }) => {
      http.push({ cf: state.cf, command });
      const answer = response(command);
      if (state.hold?.op === command.op) await state.hold.wait;
      return answer;
    },
    AccountError,
    apiReply: async (_fn, status, data) => {
      if (status !== 200) throw Object.assign(new AccountError(data.error), { status });
      return data;
    },
    cfServer: () => state.cf ? 'https://village.invalid' : '',
    noteCfOutage: (outage) => outages.push(outage),
    SERVER_FALLBACK_EVENT: event,
    setNpcWorld() {}, setServerClockOffset() {}, friendlyError: String,
    lastRoomKey: () => 'room', recall: () => null, remember() {},
  });
  const originals = ['window', 'document', 'WebSocket'].map((k) => [k, Object.getOwnPropertyDescriptor(globalThis, k)]);
  globalThis.window = new EventTarget();
  globalThis.document = Object.assign(new EventTarget(), { visibilityState: 'visible' });
  globalThis.WebSocket = class {
    constructor() { socket = this; }
    open() { this.readyState = 1; this.onopen(); }
    close() { this.readyState = 3; }
    send(frame) {
      const { t, id, command } = JSON.parse(frame);
      if (t !== 'w') return;
      sent.push(command);
      const status = state.wsStatus;
      const data = status === 200 ? response(command) : { error: 'unavailable' };
      queueMicrotask(() => this.onmessage?.({ data: JSON.stringify({ t: 'r', id, status, data }) }));
    }
  };
  const room = new CloudRoom(account);
  t.after(() => {
    room.dispose();
    for (const [k, descriptor] of originals) {
      if (descriptor) Object.defineProperty(globalThis, k, descriptor);
      else delete globalThis[k];
    }
  });
  room.init();
  await settle();
  return {
    room, socket, state, http, sent, outages,
    start: (role = 'host') => room.start(role, VILLAGE_CODE, defaultLook(account.actor)),
    x: () => room.snapshot().players.find((p) => p.id === 'friend')?.x,
    hint: (revision) => broadcast({ payload: { revision } }),
    tick: async (ms) => { t.mock.timers.tick(ms); await settle(); },
    pause(op) {
      const { promise, resolve } = Promise.withResolvers();
      state.hold = { op, wait: promise };
      return () => { state.hold = null; resolve(); };
    },
    fallback() {
      Object.assign(state, { cf: false, revision: 10, x: 21 });
      window.dispatchEvent(new Event(event));
    },
  };
}

test('CloudRoom: a live socket forwards the newest integer Realtime hint in one read', async (t) => {
  const h = await client(t);
  assert.equal(await h.start(), true);
  h.socket.open();
  await settle();
  assert.equal(realtime.live, true);
  const before = h.sent.length;
  h.hint(10);
  h.hint(10.125);
  h.hint(10.25);
  await h.tick(1000);
  assert.equal(h.sent.length, before, 'already applied or a temporary Worker revision delivered by socket');
  Object.assign(h.state, { revision: 12, x: 71 });
  h.hint(11);
  h.hint(12);
  h.hint(11);
  await h.tick(1000);
  assert.deepEqual(h.sent.slice(before).map((c) => [c.op, c.hintRevision]), [['read', 12]]);
  assert.equal(h.x(), 71);
});

test('CloudRoom: a socket 502 counts as an outage and HTTP retries the exact purchase receipt', async (t) => {
  const h = await client(t);
  assert.equal(await h.start(), true);
  h.socket.open();
  await settle();
  h.state.wsStatus = 502;
  const done = await h.room.life({ kind: 'buy', item: 'seed-carrot', at: 'general', n: 2 });
  assert.equal(done, true);
  assert.ok(h.outages.includes(true));
  const command = h.sent.find((c) => c.action?.kind === 'buy');
  assert.ok(command?.requestId && command.sequence);
  assert.deepEqual(h.http.filter(({ command: c }) => c.op === 'action').map((r) => r.command), [command]);
});

test('CloudRoom: fallback closes the socket and accepts the durable integer under the last fractional revision', async (t) => {
  const h = await client(t);
  assert.equal(await h.start(), true);
  h.socket.open();
  await settle();
  assert.equal(h.x(), 50);
  h.fallback();
  assert.equal(h.socket.readyState, 3);
  assert.equal(realtime.live, false);
  await settle();
  Object.assign(h.state, { revision: 9, x: 4 });
  await h.room.refresh();
  assert.notEqual(h.x(), 4, 'the last committed revision is still a lower bound');
  Object.assign(h.state, { revision: 10, x: 21 });
  await h.room.refresh();
  assert.equal(h.x(), 21, '10 replaces the Worker’s temporary 10.125');
  const before = h.http.length;
  Object.assign(h.state, { revision: 11, x: 22 });
  await h.tick(8500);
  assert.ok(h.http.length > before, 'HTTP safety polling resumes');
  assert.equal(h.http.at(-1).cf, false);
  assert.equal(h.x(), 22);
});

test('CloudRoom: an in-flight Worker HTTP read cannot restore a fractional revision after fallback', async (t) => {
  const h = await client(t);
  assert.equal(await h.start(), true);
  Object.assign(h.state, { revision: 10.25, x: 99 });
  const release = h.pause('read');
  const pending = h.room.refresh();
  await settle();
  assert.equal(h.http.at(-1).command.op, 'read');
  h.fallback();
  release();
  await pending;
  assert.notEqual(h.x(), 99);
  await h.tick(1000);
  assert.equal(h.x(), 21, 'the client catches up without a manual reconnect');
});

for (const [role, op] of [['host', 'open'], ['guest', 'join']]) {
  test(`CloudRoom: socket opened during HTTP ${op} registers the room promptly`, async (t) => {
    const h = await client(t);
    const release = h.pause(op);
    const starting = h.start(role);
    await settle();
    const { command } = h.http.at(-1);
    assert.equal(command.op, op);
    h.socket.open();
    await settle();
    const before = h.sent.length;
    release();
    assert.equal(await starting, true);
    await h.tick(1000);
    const reads = h.sent.slice(before).filter((c) => c.op === 'read');
    assert.equal(reads.length, 1, 'register before the 45 s safety poll');
    assert.equal(reads[0].code, command.code);
    assert.equal(reads[0].connection, command.connection);
  });
}
