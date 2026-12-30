// node moshi-server/check.mjs [--slow] : the island's server, whole, on this computer
// Nothing outside is touched. With --slow it also waits out a computer that was switched off (two minutes).
import { spawn } from 'node:child_process';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import WebSocket from 'ws';
import { as_, hear, tidy } from './src/words.ts';
import { newCode, readCode, spoken } from './src/keys.ts';

const slow = process.argv.includes('--slow'), port = 8800 + Math.floor(Math.random() * 100), at = `http://127.0.0.1:${port}`, OWNER = 'an-owner-key-for-this-check-only', dir = await mkdtemp(join(tmpdir(), 'moshi-'));
let bad = 0, asked = 0;
const ok = (what, yes) => { asked++; if (!yes) { bad++; console.log('BAD', what); } };
const until = async (f, ms = 3000) => { for (let i = 0; i < ms / 50 && !f(); i++) await nap(50); return !!f(); };
const nap = (ms) => new Promise((r) => setTimeout(r, ms));

// ---- words and codes by themselves
ok('a line is one line', tidy('  안녕\n\u202e 친구\u0000  야 ') === '안녕 친구 야');
ok('eighty letters and no more', Array.from(tidy('가'.repeat(200))).length === 80 && Array.from(tidy('🐟'.repeat(200))).length === 80);
ok('a family stays together', tidy('👨\u200d👩\u200d👧') === '👨\u200d👩\u200d👧');
for (const s of ['', '[]', 'null', '7', '{"t":"at"}', '{"t":"at","p":[1,2,3,4],"s":1}', '{"t":"at","p":[1,2,3,4,"5"],"s":1}', '{"t":"at","p":[1e9,2,3,4,5],"s":1}', '{"t":"at","p":[null,2,3,4,5],"s":1}', '{"t":"say","text":"   "}', '{"t":"say","text":7}', '{"t":"as","as":{"act":"<b>"}}', '{"t":"as","as":[]}', '{"t":"wear","wear":{"top":"../../x"}}', '{"t":"gone","who":"dowon"}', `{"t":"say","text":"${'x'.repeat(2000)}"}`]) ok(`not let through: ${s.slice(0, 50)}`, hear(s) === null);
ok('only what is known is passed on', JSON.stringify(as_({ act: 'sit', evil: 'x', __proto__: { a: 1 }, seat: 0.4812345, cup: true, hop: false })) === '{"act":"sit","seat":0.481,"cup":true}');
const many = new Set(Array.from({ length: 5000 }, newCode));
ok('codes differ and read back', many.size === 5000 && [...many].every((c) => readCode(spoken(c).toLowerCase()) === c && readCode(` ${c} `) === c));
ok('no code from nonsense', [null, 7, '', 'AAAA', '0000-0000-0000', 'A'.repeat(50)].every((c) => readCode(c) === null));

// ---- the server
const child = spawn('node_modules/.bin/wrangler', ['dev', '--config', 'moshi-server/wrangler.jsonc', '--port', String(port), '--ip', '127.0.0.1', '--persist-to', dir, '--var', `OWNER_KEY:${OWNER}`, '--show-interactive-dev-session=false'], { detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: 'false', CI: '1' } });
let log = ''; child.stdout.on('data', (d) => (log += d)); child.stderr.on('data', (d) => (log += d));
const end = () => { try { process.kill(-child.pid, 'SIGKILL'); } catch { /* gone */ } };
for (const s of ['SIGTERM', 'SIGINT', 'exit']) process.on(s, () => { end(); if (s !== 'exit') process.exit(1); });
const stop = async () => { end(); await nap(300); await rm(dir, { recursive: true, force: true }); };
const call = async (path, { key, body, method, headers } = {}) => { const r = await fetch(at + path, { method: method ?? (body ? 'POST' : 'GET'), headers: { ...(key ? { authorization: `Bearer ${key}` } : {}), 'x-moshi': '1', ...headers }, body: body && JSON.stringify(body) }); return { status: r.status, ...(await r.json().catch(() => ({}))) }; };
const walk = (key, headers = {}) => new Promise((done) => {
  const ws = new WebSocket(at.replace('http', 'ws') + '/walk', { headers: { authorization: `Bearer ${key}`, 'x-moshi': '1', ...headers } }), me = { ws, got: [], shut: null, status: 101 };
  me.send = (o) => ws.send(typeof o === 'string' ? o : JSON.stringify(o)); me.of = (t) => me.got.filter((m) => m.t === t);
  ws.on('message', (d) => { const s = String(d); if (s === 'pong') me.pong = true; else { me.got.push(JSON.parse(s)); if (me.got.length === 1) done(me); } });
  ws.on('close', (code) => { me.shut = code; });
  Object.defineProperty(me, 'told', { get: () => me.shut ?? ws._closeCode }); /* the goodbye has come, though this computer may not have hung up yet */ ws.on('unexpected-response', (_, r) => { me.status = r.statusCode; done(me); }); ws.on('error', () => {});
});
try {
  for (let i = 0; i < 60; i++) { try { await fetch(at + '/hello'); break; } catch { await nap(500); } }
  ok('nobody without a key', (await call('/hello')).status === 401 && (await call('/hello', { key: 'x'.repeat(43) })).status === 401);
  ok('nothing else is there', (await call('/')).status === 404 && (await call('/owner/none', { key: OWNER })).status === 404);
  ok('no walking in by the back', (await walk('x'.repeat(43))).status === 401);
  ok('a page elsewhere may not ask', (await call('/owner/friends', { key: OWNER, headers: { origin: 'https://elsewhere.example' } })).status === 403);
  ok('the owner sees nine', (await call('/owner/friends', { key: OWNER })).friends?.length === 9);
  ok('a wrong owner sees nothing', (await call('/owner/friends', { key: 'not-the-owner-at-all' })).status === 401);
  const page = await fetch(at + '/owner'), html = await page.text();
  ok('the owner page tells nothing by itself', page.status === 200 && !html.includes(OWNER) && !/hohyeon|호현/.test(html) && page.headers.get('content-security-policy').includes("default-src 'none'"));

  const invite = async (who, path = 'invite') => (await call(`/owner/${path}`, { key: OWNER, body: { who } })).code, join = (code) => call('/join', { body: { code } });
  const first = await invite('jaemin'), second = await invite('jaemin');
  ok('a newer letter makes the older one void', (await join(first)).status === 404);
  const yuha = await join(second.toLowerCase().replaceAll('-', ' '));
  ok(`the code says who: ${yuha.who}`, yuha.status === 200 && yuha.who === 'jaemin' && yuha.key.length === 43);
  ok('it opens the door once', (await join(second)).status === 404);
  ok('two at the same moment: one gets in', await (async () => { const c = await invite('gangjae'), r = await Promise.all([join(c), join(c), join(c)]); return r.filter((q) => q.status === 200).length === 1; })());
  const hello = await call('/hello', { key: yuha.key });
  ok('and the key says it again', hello.who === 'jaemin' && hello.v === 1 && Math.abs(hello.now - Date.now()) < 3000);
  ok('an old game is told so', (await call('/hello', { key: yuha.key, headers: { 'x-moshi': '0' } })).status === 426);
  const minjae = await join(await invite('minjae'));

  // ---- together
  const a = await walk(yuha.key), b = await walk(minjae.key);
  ok('an empty island, then one friend on it', a.got[0].friends.length === 0 && b.got[0].friends.map((f) => f.who).join() === 'jaemin');
  await nap(100); ok('the first hears of the second', a.of('came').length === 1 && a.of('came')[0].who === 'minjae');
  a.send({ t: 'wear', wear: { top: 'jaemin', hair: 'h_cloud' } }); a.send({ t: 'as', as: { act: 'sit', pose: 'chair', seat: 0.48 } }); a.send({ t: 'at', p: [1, 2.4, 5.4, 0.3, 0], s: 12345 }); a.send({ t: 'say', text: '안녕!\n나 왔어' });
  a.send('nonsense'); a.send({ t: 'gone', who: 'minjae' }); a.send({ t: 'say', text: 'x', who: 'hohyeon' });
  await nap(200);
  ok('seen, dressed, placed and heard', b.of('wear')[0]?.wear.hair === 'h_cloud' && b.of('as')[0]?.as.act === 'sit' && b.of('at')[0]?.at.p[2] === 5.4 && b.of('say')[0]?.text === '안녕! 나 왔어');
  ok('nobody speaks as another', b.got.slice(1).every((m) => m.who === 'jaemin') && b.of('gone').length === 0);
  ok('and does not hear their own echo', a.of('say').length === 0);
  const c = await walk((await join(await invite('hohyeon'))).key), seen = c.got[0].friends.find((f) => f.who === 'jaemin');
  ok('whoever comes later sees them as they are', c.got[0].friends.length === 2 && seen.at.p[0] === 1 && seen.as.pose === 'chair' && seen.wear.top === 'jaemin' && !('text' in seen));
  a.send('ping'); await nap(100); ok('a sign of life is answered', a.pong);

  b.send({ t: 'as', as: { act: 'ride' } }); a.send({ t: 'as', as: { act: 'ride' } }); await nap(150); ok('민재 is seen riding, and nobody else is', a.of('as').at(-1)?.as.act === 'ride' && b.of('as').at(-1)?.as.act === 'idle'); b.send({ t: 'as', as: { act: 'idle' } });

  // ---- coming and going
  const a2 = await walk(yuha.key); await until(() => a.told === 4001);
  ok('one friend, one body', a.told === 4001 && b.of('gone').length === 0 && b.of('came').filter((m) => m.who === 'jaemin').length === 1);
  a2.ws.close(); await until(() => b.of('gone').length); ok('gone is heard once', b.of('gone').length === 1 && b.of('gone')[0].who === 'jaemin');
  const a3 = await walk(yuha.key); a3.ws.terminate(); await until(() => b.of('gone').length > 1); ok('a broken line too', b.of('gone').length === 2);
  const t0 = Date.now(); for (let i = 0; i < 100; i++) c.send({ t: 'at', p: [i, 0, 0, 0, 6], s: t0 + i }); await until(() => c.told === 4008);
  ok('a flood is shut out', c.told === 4008 && b.of('gone').some((m) => m.who === 'hohyeon'));
  const d = await walk(yuha.key); for (let i = 0; i < 40; i++) { d.send({ t: 'at', p: [i / 10, 0, 0, 0, 3], s: t0 + i * 100 }); await nap(60); } await nap(100);
  ok('ten a second is no flood', d.shut === null && b.of('at').filter((m) => m.who === 'jaemin').length >= 40);

  // ---- computers
  const pc2 = await join(await invite('jaemin')); ok('a second computer, and the first still good', (await call('/hello', { key: yuha.key })).status === 200 && (await call('/hello', { key: pc2.key })).status === 200);
  const pc3 = await join(await invite('jaemin')); await until(() => d.told === 4003);
  ok('a third puts out the first, even while it is here', (await call('/hello', { key: yuha.key })).status === 401 && d.told === 4003 && (await call('/hello', { key: pc2.key })).status === 200);
  const e = await walk(pc2.key), lost = await invite('jaemin', 'cut'); await until(() => e.told === 4003);
  const back = await join(lost); ok(`lost: all are put out, and one new letter: ${e.told} ${back.status} ${back.who} ${back.wait}`, e.told === 4003 && (await call('/hello', { key: pc3.key })).status === 401 && back.who === 'jaemin');
  const list = (await call('/owner/friends', { key: OWNER })).friends, m = list.find((f) => f.who === 'minjae');
  ok('the owner sees who is here', m.here && m.computers === 1 && m.seen > t0 - 60000 && !list.find((f) => f.who === 'dowon').computers);
  ok('no fingerprint is shown', !/[0-9a-f]{40}/.test(JSON.stringify(list)));

  // ---- guessing
  const good = await invite('dowon'); let last;
  for (let i = 0; i < 6; i++) last = await join(newCode());
  ok(`five wrong codes and a rest: ${last.status}, ${last.wait}s`, last.status === 429 && last.wait > 500);
  const early = await join(good); ok(`even the right one must wait: ${early.status} ${early.wait}`, early.status === 429);
  ok('the others walk on', b.shut === null && (await call('/hello', { key: minjae.key })).status === 200);
  for (let i = 0; i < 6; i++) last = await call('/owner/friends', { key: `wrong-owner-key-${i}` });
  ok('the owner’s door the same', last.status === 429 && (await call('/owner/friends', { key: OWNER })).status === 429);

  if (slow) {
    // one friend stays silent, as a computer whose plug was pulled; the other says "ping" as the game does
    b.send('ping'); const beat = setInterval(() => b.send('ping'), 20_000), f = await walk(back.key), n = b.of('gone').length, t = Date.now();
    await until(() => f.told === 4009, 140_000); await nap(300); clearInterval(beat); const took = Math.round((Date.now() - t) / 1000);
    ok(`switched off: gone after a while, and the others hear it: ${f.told} ${took}s`, f.told === 4009 && took >= 65 && b.of('gone').length === n + 1); ok('whoever still answers stays', b.shut === null);
  }
  b.ws.close();
} catch (x) { bad++; console.log('BAD it broke off:', x); console.log(log.slice(-1500)); } finally { await stop(); }
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
