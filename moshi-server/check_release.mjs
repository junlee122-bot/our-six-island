// node --experimental-strip-types --no-warnings moshi-server/check_release.mjs : which games may come in, asked the same way at every door;
// a letter that an old game may not open stays unopened; the time that is left to bring things home; notices and hours, and what is not taken.
import { DatabaseSync } from 'node:sqlite';
import { WebSocket } from 'ws';
import { kit, nap, until } from './kit.mjs';
import { GRACE, Release, live } from './src/release.ts';
const k = await kit(), { ok } = k, HOUR = 3_600_000;
const nothing = () => { const db = new DatabaseSync(':memory:'); return { exec(q, ...x) { if (/^\s*(CREATE)/i.test(q)) { db.exec(q); return { toArray: () => [], one: () => ({}) }; } const s = db.prepare(q), l = /^\s*(SELECT)/i.test(q) ? s.all(...x) : (s.run(...x), []); return { toArray: () => l, one: () => l[0] }; } }; };
const asks = (seq, v = 2) => new Request('http://x/', { headers: { 'x-moshi': String(v), ...(seq === null ? {} : { 'x-moshi-seq': String(seq) }) } });
try {
  // ---- the rule by itself, by the clock
  { const r = new Release(nothing()), t = 1_800_000_000_000, may = (seq, path, at, v, few = false) => r.refuse(asks(seq, v), path, few, at) === null;
    ok('nothing said yet: everybody as before', ['/join', '/hello', '/walk', '/book', '/homes', '/isle'].every((p) => may(null, p, t) && may(null, p, t, 1)) && !may(null, '/join', t, 0));
    ok('an island that begins with a few: only who knows of homes', !may(null, '/join', t, 1, true) && may(null, '/join', t, 2, true));
    ok('41 is out, and nobody has to have it', r.set({ seq: 41 }, t) === '' && may(null, '/walk', t) && r.rule().seq === 41);
    ok('nobody can be asked for one that is not there', r.set({ min: 42 }, t) === 'nobody has that one yet'); ok('nor at once', r.set({ min: 40, wait: 5 }, t) === 'half an hour at least');
    ok('40 is needed from half an hour on', r.set({ min: 40, wait: 30 }, t) === '' && may(39, '/join', t + 29 * 60_000) && !may(39, '/join', t + 31 * 60_000) && !may(null, '/walk', t + 31 * 60_000) && may(40, '/walk', t + 31 * 60_000));
    ok('whoever is still here brings their page home', ['/book', '/isle'].every((p) => may(39, p, t + 31 * 60_000) && may(39, p, t + 59 * 60_000) && !may(39, p, t + 30 * 60_000 + GRACE)) && ['/homes', '/hello'].every((p) => !may(39, p, t + 31 * 60_000)));
    ok('it never goes back', r.set({ seq: 40 }, t) === 'it never goes back' && r.set({ min: 39 }, t) === 'it never goes back' && r.set({ seq: 42 }, t) === '' && r.rule().from === t + 30 * 60_000);
    ok('nonsense', [{ seq: 1.5 }, { seq: '43' }, { seq: -1 }, { min: null, seq: NaN }].every((b) => r.set(b, t) !== '')); ok('a number that is none is an old game', !may('abc', '/hello', t + HOUR) && !may('41.5', '/hello', t + HOUR)); }
  { const t = 1_800_000_000_000, e = { id: 'song-1', kind: 'gather', title: '저녁 모임', place: 'hall', at: t, until: t + HOUR }, n = { id: 'n1', text: '오늘 저녁 여덟 시에 회관에서 만나요', until: t };
    ok('a notice and an hour', live({ notice: n, events: [e] }).events.length === 1 && live({}).notice === null);
    ok('nothing else is taken', [{ notice: { ...n, text: '<b>x</b>' } }, { notice: { ...n, text: 'x'.repeat(81) } }, { notice: { ...n, text: 'a\nb' } }, { notice: { ...n, until: 5 } }, { events: [{ ...e, kind: 'script' }] }, { events: [{ ...e, place: 'http' }] }, { events: [{ ...e, until: t - 1 }] }, { events: [{ ...e, until: t + 9 * HOUR }] }, { events: [e, e] }, { events: 'x' }, { events: [null] }].every((b) => typeof live(b) === 'string'));
    ok('and what else is in it is left out', JSON.stringify(live({ events: [{ ...e, url: 'https://x', run: 'x' }] })).includes('url') === false); }

  // ---- a real one
  await k.serve(); const { url, owner } = k, call = async (path, key, body, seq = null, method, v = 2) => { const r = await fetch(url + path, { method: method ?? (body ? 'POST' : 'GET'), headers: { ...(key ? { authorization: `Bearer ${key}` } : {}), 'x-moshi': String(v), ...(seq === null ? {} : { 'x-moshi-seq': String(seq) }) }, body: body && JSON.stringify(body) }); return { status: r.status, ...(await r.json().catch(() => ({}))) }; };
  const code = async (w) => (await owner('invite', w)).code, walk = (key, seq) => new Promise((done) => { const ws = new WebSocket(url.replace('http', 'ws') + '/walk', { headers: { authorization: `Bearer ${key}`, 'x-moshi': '2', ...(seq === null ? {} : { 'x-moshi-seq': String(seq) }) } }), me = { ws, got: [], status: 101 }; ws.on('message', (d) => { me.got.push(JSON.parse(String(d))); if (me.got.length === 1) done(me); }); ws.on('unexpected-response', (_, r) => { me.status = r.statusCode; done(me); }); ws.on('close', (c) => { me.shut = c; }); ws.on('error', () => {}); });
  const c1 = await code('dowon'), a = await call('/join', '', { code: c1 }, null), page = { who: 'dowon', v: 1, mine: { beom: 5 } }; ok('before anything is said an older game comes in', a.status === 200);
  const here = await walk(a.key, null); ok('told at the door what is out', here.got[0].release.seq === 0 && here.got[0].live.notice === null);
  ok('only the owner says so', (await call('/owner/release', a.key, { seq: 9 })).status === 401 && (await call('/owner/release')).status === 405);
  const T = Date.now(); await k.ask('/owner/live', { notice: { id: 'n1', text: '음악마당에서 만나요', until: T + HOUR }, events: [{ id: 'g1', kind: 'gather', title: '저녁 모임', place: 'hall', at: T + 600_000, until: T + HOUR }] });
  await until(() => here.got.some((m) => m.t === 'live')); ok('a notice is heard while they walk, and nothing is fetched', here.got.find((m) => m.t === 'live')?.live.events[0].place === 'hall' && (await call('/hello', a.key)).live.notice.id === 'n1'); ok('a wrong one changes nothing', (await k.ask('/owner/live', { notice: { id: 'n2', text: '', until: T } })).status === 400 && (await call('/hello', a.key)).live.notice.id === 'n1');
  ok('7 is out, and 7 is needed at once', (await k.ask('/owner/release', { seq: 7, min: 7, wait: 0, urgent: true })).status === 200); await until(() => here.got.some((m) => m.t === 'release')); ok('whoever is here hears of it, and is not thrown out', here.got.find((m) => m.t === 'release')?.release.min === 7 && here.shut === undefined);
  const c2 = await code('minseo'), no = await call('/join', '', { code: c2 }, 6); ok(`an old game with a new letter: ${no.status}, ${no.why}, ${no.min}`, no.status === 426 && no.why === 'release' && no.min === 7 && no.key === undefined);
  for (let i = 0; i < 7; i++) await call('/join', '', { code: c2 }, 6); const yes = await call('/join', '', { code: c2 }, 7); ok('the letter was not opened, nor counted as wrong: with the new game it opens', yes.status === 200 && yes.who === 'minseo'); ok('once', (await call('/join', '', { code: c2 }, 7)).status === 404);
  ok('no other door is open to it either', (await call('/hello', a.key, null, 6)).status === 426 && (await call('/homes', a.key, null, 6)).status === 426 && (await walk(a.key, 6)).status === 426 && (await call('/hello', a.key, null, 7)).status === 200);
  ok('but what they have can still be brought home', (await call('/book', a.key, null, 6)).status === 200 && (await call('/book', a.key, { base: 0, id: 'an-old-page-1', page }, 6, 'PUT')).status === 200 && (await call('/book', a.key, null, 7)).rev === 1);
  ok('and one that speaks another tongue is told the same', (await call('/hello', a.key, null, 7, 'GET', 0)).why === 'words'); ok('the key was good all the while', (await call('/hello', a.key, null, 7)).who === 'dowon');
  const copy = await k.ask('/owner/export'); ok('a copy of the island says nothing of releases', !JSON.stringify(copy).includes('"release"')); const { status, ...c } = copy; await k.ask('/owner/import', { copy: c, over: true }); await nap(200); ok('and putting one back does not bring an old rule back', (await call('/hello', a.key, null, 6)).status === 426 && (await call('/hello', a.key, null, 7)).status === 200);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-1200)); }
await k.done();
