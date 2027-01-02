// node --experimental-strip-types --no-warnings moshi-server/check_chat.mjs
// Runs the actual worker on loopback, with fresh in-memory tables and fake players.
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { setTimeout as sleep } from 'node:timers/promises';
import { build } from 'esbuild';
import { Miniflare } from 'miniflare';
import WebSocket from 'ws';
import { hear } from './src/words.ts';
import { routeChat } from './src/chat.ts';

let checked = 0;
const eq = (got, expected, note) => { assert.deepEqual(got, expected, note); checked++; };
const parse = (m) => hear(JSON.stringify(m));
const near = { t: 'chat', id: 1, scope: 'near', text: '안녕!' };
const secret = { t: 'chat', id: 1, scope: 'whisper', text: '조개껍질 한 쌍', to: 'minjae' };
const bad = { t: 'invalid_chat', id: 1 };
for (const scope of [null, '', 'global', 'whisper', 1]) eq(parse({ ...near, scope }), bad, 'unknown scope or missing recipient');
for (const text of [null, 4, '\u200d', '  \n ', '\u200f', '\ud800', '가'.repeat(81)]) eq(parse({ ...near, text }), bad);
for (const id of [null, 0, 1.5, '1', -1, 1e24]) eq(parse({ ...near, id }), { ...bad, id: 0 });
for (const feel of ['laugh', 'sad', 'wow', 'thanks', 'wave', 'question', 'sleep', 'heart']) eq(parse({ ...near, feel }), { ...near, feel });
eq(parse({ ...near, feel: 'zzz', who: 'nobody', junk: true }), near);
eq(parse({ ...near, text: '힝\n\u202e  ㅋㅋㅋ ' }).text, '힝 ㅋㅋㅋ');
eq(parse({ ...near, text: '🐠'.repeat(80) }).text, '🐠'.repeat(80));
eq(parse({ ...secret, feel: 'wave' }), secret);
eq(parse({ ...secret, to: 'nobody' }), bad);
eq(parse({ ...secret, scope: 'island' }), bad);
eq(parse({ ...secret, scope: 'near' }), bad);
eq(parse({ ...secret, t: 'say' }), null);
eq(parse({ t: 'typing', on: true, to: 'dowon' }), null);
eq(parse({ t: 'typing', on: true, scope: 'island' }), null);
eq(parse({ t: 'typing', on: true, text: 'not a draft' }), { t: 'typing', on: true });
eq(hear('x'.repeat(1201)), null);

// Deterministic boundary checks with no sleep.
const at = { p: [0, 0, 0, 0, 0], s: 1 };
const seat = (who) => ({ who, at, room: 'world', chat: { id: 0 } });
const me = seat('dowon'), site = seat('minjae'), got = [];
let sends = true;
const send = (m, now) => routeChat(me, parse(m), now, () => [{ site, send: (v) => { if (sends) got.push(v); return sends; } }]);
eq(send(secret, 0), { ...secret, who: me.who });
eq(send({ t: 'chat_ready' }, 5), null);
eq(send(secret, 10).why, 'repeat');
eq(send({ ...near, id: 2 }, 799).why, 'slow');
eq(send({ ...near, id: 3 }, 800).text, near.text);
eq(send({ ...near, id: 2 }, 1600).why, 'repeat');
eq(got.length, 2);
sends = false;
eq(send({ ...secret, id: 4 }, 1600).why, 'unavailable');
sends = true;
eq(send({ ...secret, id: 5, to: me.who }, 2400).why, 'invalid');
eq(send({ ...secret, id: 6, to: 'hohyeon' }, 3200).why, 'unavailable');
site.as = { off: true };
eq(send({ ...near, id: 7 }, 4000).alone, true);
site.as = {}; me.as = { off: true };
eq(send({ ...near, id: 8 }, 4800).why, 'away');
me.as = {}; site.at = { ...at, p: [0, 26.001, 0, 0, 0] };
eq(send({ ...near, id: 9 }, 5600).alone, true);
site.at = at;
send({ t: 'typing', on: true }, 5601); send({ t: 'typing', on: true }, 5602);
send({ t: 'typing', on: false }, 5603); send({ t: 'typing', on: false }, 5604);
eq(got.slice(2), [{ t: 'typing', on: true, who: me.who }, { t: 'typing', on: false, who: me.who }]);
eq(/text|조개|to"|minjae/.test(JSON.stringify(me.chat)), false, 'no message or recipient retained on the socket');

// No external address, owner account, persisted directory, game save or real R2.
const { outputFiles: [js] } = await build({ entryPoints: ['moshi-server/src/worker.ts'], bundle: true, external: ['cloudflare:*'], format: 'esm', write: false });
const owner = 'only-for-this-throwaway-chat-check';
const mf = new Miniflare({
  host: '127.0.0.1', port: 0, compatibilityDate: '2026-05-01', modules: true, script: js.text,
  durableObjects: { ISLAND: { className: 'Island', useSQLite: true } }, bindings: { STAGE: 'local', OWNER_KEY: owner },
});
const clients = [];
try {
  const root = await mf.ready;
  assert.equal(root.hostname, '127.0.0.1');
  const ask = async (path, body) => {
    const response = await fetch(new URL(path, root), { method: body ? 'POST' : 'GET', body: body && JSON.stringify(body), headers: {
      'x-moshi': '2', ...(path.startsWith('/owner/') && { authorization: 'Bearer ' + owner }),
    } });
    assert.equal(response.status, 200, path);
    return response.json();
  };
  const until = async (f) => {
    const stop = Date.now() + 6000;
    while (!f()) { if (Date.now() > stop) throw Error('late: ' + f); await sleep(10); }
  };
  const walk = async (who, v2 = true) => {
    const { code } = await ask('/owner/invite', { who }), { key } = await ask('/join', { code });
    const ws = new WebSocket(new URL('/walk', root).href.replace('http:', 'ws:'), { headers: { 'x-moshi': v2 ? '2' : '1', authorization: 'Bearer ' + key } });
    const seen = [];
    const client = { who, ws, seen, of: (type) => seen.filter(x => x.t === type), send: (o) => ws.send(JSON.stringify(o)) };
    clients.push(client);
    ws.on('message', raw => seen.push(JSON.parse(String(raw))));
    await once(ws, 'open');
    await until(() => seen.length);
    eq(seen[0].chat, 2);
    if (v2) client.send({ t: 'chat_ready' });
    return client;
  };
  // The bell is a FIFO barrier on the sending socket and every other socket.
  const flush = async (from) => {
    const watch = clients.filter(c => c !== from);
    const n = c => c.of('call').filter(m => m.who === from.who).length;
    const counts = watch.map(n);
    from.send({ t: 'call' });
    await until(() => watch.every((c, i) => n(c) > counts[i]));
  };
  const a = await walk('dowon'), b = await walk('minjae'), c = await walk('chaerin'), d = await walk('minseo'), old = await walk('jaemin', false);
  const place = (client, x, room = 'world') => client.send({ t: 'at', p: [x, 0, 0, 0, 0], s: 7, room });
  place(a, 0); place(b, 26); place(c, 26.001); place(d, 0, 'room:hall'); place(old, 0);
  await Promise.all(clients.map(flush));
  a.send({ t: 'typing', on: true, text: 'draft' });
  a.send({ t: 'typing', on: false });
  a.send({ ...near, who: 'not-me', feel: 'wave' });
  a.send({ t: 'chat_ready' }); a.send({ ...near, scope: 'island' });
  await flush(a);
  await until(() => a.of('chat_error').length);
  eq(b.of('typing'), [true, false].map(on => ({ t: 'typing', who: a.who, on })));
  eq(b.of('chat'), [{ ...near, who: a.who, feel: 'wave' }]);
  eq(a.of('chat'), b.of('chat'));
  eq(a.of('chat_error'), [{ t: 'chat_error', id: 1, why: 'repeat' }]);
  for (const x of [c, d, old]) eq([x.of('typing'), x.of('chat'), x.of('say')], [[], [], []], '26.001m or other room or legacy');
  d.send({ ...secret, feel: 'laugh', who: a.who });
  d.send({ ...secret, t: 'say' });
  d.send({ ...secret, scope: 'island', id: 2 });
  await flush(d);
  await until(() => d.of('chat_error').length);
  eq(d.of('chat'), [{ ...secret, who: d.who }]);
  eq(b.of('chat').at(-1), { ...secret, who: d.who });
  eq(d.of('chat_error')[0].why, 'invalid');
  for (const x of [a, c, old]) eq(JSON.stringify(x.seen).includes(secret.text), false, 'no whisper copies');
  eq(JSON.stringify(await ask('/owner/export')).includes(secret.text), false, 'no chat in export');
  c.send({ ...near, scope: 'island', feel: 'wave' });
  await flush(c);
  eq(a.of('chat').at(-1), { ...near, who: c.who, scope: 'island' });
  eq(old.of('say'), [{ t: 'say', who: c.who, text: near.text }]);
  old.send({ t: 'say', text: '옛 판에서도', who: a.who });
  old.send({ ...near, scope: 'whisper', to: b.who });
  await flush(old);
  await until(() => old.of('chat_error').length);
  eq(old.of('chat_error').at(-1).why, 'upgrade');
  eq(a.of('say'), [{ t: 'say', who: old.who, text: '옛 판에서도' }]);
  b.send({ ...secret, to: old.who });
  await flush(b);
  await until(() => b.of('chat_error').length);
  eq(b.of('chat_error').at(-1).why, 'upgrade');
  eq(JSON.stringify(old.seen).includes(secret.text), false, 'no downgrade');
  const late = await walk('hohyeon');
  eq(JSON.stringify(late.seen[0]).includes(secret.text), false, 'no chat history on connection');
  eq(late.seen[0].friends.some(f => f.at && ('room' in f.at || 'chat' in f)), false, 'internal routing data is not broadcast');
  place(late, 0); late.send({ t: 'as', as: { off: true } }); late.send({ t: 'as', as: { act: 'idle' } });
  late.send(near);
  await until(() => late.of('chat_error').length);
  eq(late.of('chat_error')[0].why, 'away', 'resume requires fresh coordinates');
  await sleep(820);
  a.send({ ...secret, id: 2, to: 'gangjae' });
  await until(() => a.of('chat_error').length > 1);
  eq(a.of('chat_error').at(-1).why, 'unavailable');
  place(late, 500, 'room:own');
  late.send({ ...near, id: 2 });
  await until(() => late.of('chat').length);
  eq(late.of('chat')[0].alone, true);
  console.log('chat checks', checked, 'including', clients.length, 'loopback WebSockets, all passed');
} finally {
  for (const { ws } of clients) ws.terminate();
  await mf.dispose();
}
