// node --experimental-strip-types moshi-server/check_ledger.mjs : who lives in which house, on an island made of nothing and then on a real server on this computer.
// Nothing outside is touched. The days go by in the first part; the second lays yesterday into a copy and puts it back.
import { spawn } from 'node:child_process';
import { mkdtemp, rm } from 'node:fs/promises';
import { DatabaseSync } from 'node:sqlite';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import WebSocket from 'ws';
import { TABLES, bare, dump, putBack, whole } from './src/books.ts';
import { FIRST, Ledger, dayOf } from './src/ledger.ts';
import { FRIENDS } from './src/words.ts';

let bad = 0, asked = 0;
const ok = (what, yes) => { asked++; if (!yes) { bad++; console.log('BAD', what); } }, nap = (ms) => new Promise((r) => setTimeout(r, ms)), DAY = 86_400_000;
const page = (who, n, boat = 1, folk = 'naru') => JSON.stringify({ who, v: 1, mine: { beom: 5, bond: { [folk]: { n, stay: { boat } } } } });
const REST = 'CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));';
const nothing = () => { const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { if (!a.length && /;\s*CREATE/.test(q)) { db.exec(q); return { toArray: () => [] }; } const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } }; db.exec(REST); db.exec(TABLES); return sql; };

{ // ---- the days go by
  const t0 = Date.UTC(2026, 0, 5, 3), sql = nothing(), l = new Ledger(sql), id = (n) => `asking-${n}-00000`;
  ok('five in the morning in Seoul', dayOf(Date.UTC(2026, 0, 5, 19, 59)) + 1 === dayOf(Date.UTC(2026, 0, 5, 20, 0)));
  ok('an island that is lived on has no such book', l.state(t0).way === 'all' && !l.wake(t0) && l.ask('minjae', id(0), 'naru', page('minjae', 99), t0) === 'everyone lives here' && !/homes|isle|awake/.test(dump(sql)));
  l.open(t0); l.open(t0); const s0 = l.state(t0); ok('eight in seven houses', Object.keys(s0.live).length === 8 && new Set(Object.values(s0.live).map((h) => h[0])).size === 7 && s0.coming === null);
  l.wake(t0);
  ok('not to somebody they hardly know', l.ask('minjae', id(1), 'naru', page('minjae', 14), t0) === 'not close enough'); ok('nor before the boat', l.ask('minjae', id(1), 'naru', page('minjae', 40, -1), t0) === 'not close enough');
  ok('nor with a page that is none', [undefined, '', '{}', '{"mine":{"bond":[]}}', '{"mine":{"bond":{"naru":{"n":"99","stay":{"boat":1}}}}}', '{"mine":{"bond":{"naru":{"n":99,"stay":null}}}}'].every((p) => l.ask('minjae', id(1), 'naru', p, t0) === 'not close enough'));
  ok('nor whoever is not to be asked', ['danchu', 'nasera', '__proto__', 'constructor', ''].every((f) => l.ask('minjae', id(1), f, page('minjae', 99, 1, f || 'x'), t0) === 'not yet to be asked'));
  ok('what others know does not add up', FRIENDS.every((w) => l.ask(w, `asking-${w}-1`, 'naru', page(w, 14), t0) === 'not close enough') && l.state(t0).coming === null);
  const all = FRIENDS.map((w) => l.ask(w, `asking-${w}-2`, 'naru', page(w, 20), t0)); ok('nine at once: one move, and nobody is told no', all.every((w) => w === '') && sql.exec('SELECT id FROM moves').toArray().length === 1 && l.state(t0).coming.folk === 'naru');
  const m = l.state(t0).coming; ok('asked again with the same words', l.ask('seungjun', 'asking-seungjun-2', 'naru', undefined, t0) === '' && l.ask('dowon', 'asking-seungjun-2', 'naru', page('dowon', 20), t0) === 'another asking' && JSON.stringify(l.state(t0).coming) === JSON.stringify(m));
  ok('the same day nobody comes', !l.wake(t0 + 3 * 3_600_000) && !l.state(t0).live.naru);
  ok('nobody was here for a week: nothing happened', l.state(t0 + 7 * DAY).coming.folk === 'naru' && !l.state(t0 + 7 * DAY).live.naru);
  const t1 = t0 + 7 * DAY; ok('the next day that somebody is here, there they are', l.wake(t1) && !l.wake(t1) && l.state(t1).live.naru[0] === 'nh3' && l.state(t1).live.naru[1] === dayOf(t1) && l.state(t1).coming === null);
  ok('a clock turned back changes nothing', !l.wake(t0) && l.state(t1).live.naru[1] === dayOf(t1)); ok('who asks late is not told no', l.ask('chaerin', id(9), 'naru', page('chaerin', 20), t1) === '' && sql.exec('SELECT id FROM moves').toArray().length === 1);
  const d = JSON.parse(dump(sql, 7)), two = nothing(), l2 = new Ledger(two); ok('its copy is whole', whole(d) === ''); putBack(two, d); ok('and comes back the same, letter for letter', dump(two, 7) === dump(sql, 7) && JSON.stringify(l2.state(t1)) === JSON.stringify(l.state(t1)));
  const old = JSON.parse(dump(nothing(), 7)); ok('a copy from before there was such a book', whole(old) === '' && !('homes' in old)); putBack(two, old); ok('brings that island back: everyone lives there', l2.state(t1).way === 'all' && !two.exec('SELECT folk FROM homes').toArray().length);
  const spoil = (f) => { const c = structuredClone(d); f(c); return whole(c) !== ''; };
  ok('spoilt books are turned away', [(c) => c.homes.pop(), (c) => { c.homes = c.homes.slice(1); }, (c) => { c.isle = []; }, (c) => { delete c.isle; }, (c) => { c.isle[0].v = 'many'; }, (c) => { c.homes.at(-1).nest = 'prow'; }, (c) => { c.homes.at(-1).nest = '<b>'; }, (c) => { c.homes[0].day = '3'; }, (c) => { c.moves[0].came = 0; }, (c) => { c.moves[0].who = 'nobody'; },
    (c) => { c.moves[0].came = c.moves[0].day; }, (c) => { c.awake.push({ ...c.awake[0] }); }, (c) => { c.homes.push({ ...c.homes[0] }); }, (c) => { c.awake = 7; }, (c) => c.moves.push({ ...c.moves[0], id: 'other-one-1', folk: 'danchu', came: 0 }, { ...c.moves[0], id: 'other-one-2', folk: 'gwen', came: 0 })].every(spoil));
  // whoever shares a house with somebody it is not theirs to share with, in whatever order the rows were written down
  const turns = (c) => c.homes.map((_, i) => ({ ...c, homes: [...c.homes.slice(i), ...c.homes.slice(0, i)] })).flatMap((q) => [q, { ...q, homes: [...q.homes].reverse() }]);
  ok('the order of the rows is nothing wrong', turns(d).every((c) => whole(c) === ''));
  ok('a third in any house is found in every order', [...new Set(d.homes.map((h) => h.nest))].every((nest) => turns({ ...d, homes: [...d.homes, { folk: 'sample_x', nest, day: 1 }] }).every((c) => whole(c) !== '')));
  ok('a house nobody built', d.homes.every((h, i) => spoil((c) => { c.homes[i].nest = 'not_a_house'; })) && spoil((c) => c.moves.push({ ...c.moves[0], id: 'other-one-3', folk: 'charong', nest: 'not_a_house', came: 0 })));
  ok('asked to a house where somebody lives', spoil((c) => c.moves.push({ ...c.moves[0], id: 'other-one-4', folk: 'charong', nest: 'prow', came: 0 })) && !spoil((c) => c.moves.push({ ...c.moves[0], id: 'other-one-5', folk: 'charong', nest: 'pantry', came: 0 })));
  ok('whoever only lives here is nothing somebody has been to', bare(sql));
}
{ // ---- three days with somebody here between the first four, a fortnight after
  // the two who live behind their work: a sign and a nearness of their own, and never the word of another
  { const q = nothing(), i = new Ledger(q), two = (folk, n, did, sign = 'did') => JSON.stringify({ who: 'minjae', v: 1, mine: { beom: 5, bond: { [folk]: { n, stay: { [sign]: did } } } } }); let d = Date.UTC(2026, 0, 5, 3); i.open(d); i.wake(d);
    ok('차롱 and 뚜깡: thirty, and what they did together', ['charong', 'ttukkang'].every((f, k) => i.ask('minjae', `asking-r${k}-1`, f, two(f, 29, 5), d) === 'not close enough' && i.ask('minjae', `asking-r${k}-2`, f, two(f, 99, -1), d) === 'not close enough' && i.ask('minjae', `asking-r${k}-3`, f, two(f, 99, 5, 'boat'), d) === 'not close enough') && i.ask('minjae', 'asking-r0-4', 'charong', two('ttukkang', 99, 5), d) === 'not close enough');
    ok('one at a time', i.ask('minjae', 'asking-r0-5', 'charong', two('charong', 30, 5), d) === '' && i.ask('dowon', 'asking-r1-5', 'ttukkang', two('ttukkang', 30, 5), d) === 'one at a time'); d += DAY; ok('the pantry is hers', i.wake(d) && i.state(d).live.charong[0] === 'pantry');
    ok('and the other not before the crates are unpacked', i.ask('dowon', 'asking-r1-6', 'ttukkang', two('ttukkang', 30, 5), d) === 'so soon after the last'); for (let k = 0; k < 3; k++) i.wake(d += DAY); ok('then she too', i.ask('dowon', 'asking-r1-7', 'ttukkang', two('ttukkang', 30, 5), d) === '' && i.wake(d += DAY) && i.state(d).live.ttukkang[0] === 'mend' && Object.keys(i.state(d).live).length === 10); }
  const { COMING } = await import('./src/ledger.ts'), sql = nothing(), l = new Ledger(sql); let t = Date.UTC(2026, 0, 5, 3), n = 0; const came = [], was = { ...COMING };
  for (const f of ['aa', 'bb', 'cc', 'dd', 'ee']) COMING[f] = { nest: `house_${f}`, need: 15, sign: 'boat' };
  l.open(t); for (let i = 0; i < 60; i++, t += DAY) { if (i % 5 === 3) continue; if (l.wake(t)) came.push(i); const next = ['naru', 'aa', 'bb', 'cc', 'dd', 'ee'][came.length]; if (next) l.ask('dowon', `asking-${n++}-000`, next, page('dowon', 50, 1, next), t); }
  ok(`one after the other: ${came}`, came.join() === '1,6,11,16,31,46' && Object.keys(l.state(t).live).length === 14); for (const k of Object.keys(COMING)) if (!was[k]) delete COMING[k];
}

// ---- the real server, twice: one island that begins with a few, and one as they all were
const OWNER = 'an-owner-key-for-this-check-only', kids = [], port = 9300 + Math.floor(Math.random() * 90); let log = '';
const end = () => { for (const k of kids) try { process.kill(-k.pid, 'SIGKILL'); } catch { /* gone */ } };
for (const s of ['SIGTERM', 'SIGINT', 'exit']) process.on(s, () => { end(); if (s !== 'exit') process.exit(1); });
const dirs = [], serve = async (p, few, dir) => {
  const k = spawn('node_modules/.bin/wrangler', ['dev', '--config', 'moshi-server/wrangler.jsonc', '--port', String(p), '--ip', '127.0.0.1', '--inspector-port', String(p + 400), '--persist-to', dir, '--var', `OWNER_KEY:${OWNER}`, ...(few ? ['--var', 'ISLE:few'] : []), '--show-interactive-dev-session=false', '--log-level', 'warn'], { detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: 'false', CI: '1' } });
  kids.push(k); k.stdout.on('data', (d) => (log += d)); k.stderr.on('data', (d) => (log += d));
  const at = `http://127.0.0.1:${p}`; for (let i = 0; i < 80; i++) try { await fetch(at + '/health'); break; } catch { await nap(400); }
  const call = async (path, key, body, method = body ? 'POST' : 'GET', v = '2') => { for (let i = 0; ; i++) { const r = await fetch(at + path, { method, headers: { ...(key ? { authorization: `Bearer ${key}` } : {}), 'x-moshi': v }, body: body && JSON.stringify(body) }), o = await r.json().catch(() => ({})); if (r.status === 503 && !o.error && i < 4) { await nap(300); continue; } return { status: r.status, ...o }; } };
  const walk = (key, v = '2') => new Promise((done) => { const ws = new WebSocket(at.replace('http', 'ws') + '/walk', { headers: { authorization: `Bearer ${key}`, 'x-moshi': v } }), me = { ws, got: [] }; ws.on('message', (d) => { me.got.push(JSON.parse(String(d))); if (me.got.length === 1) done(me); }); ws.on('unexpected-response', (_, r) => done({ status: r.statusCode })); ws.on('error', () => {}); });
  const come = async (who) => (await call('/join', '', { code: (await call('/owner/invite', OWNER, { who })).code })).key;
  return { k, call, walk, come };
};
try {
  dirs.push(await mkdtemp(join(tmpdir(), 'moshi-')), await mkdtemp(join(tmpdir(), 'moshi-')));
  let [a, b] = await Promise.all([serve(port, true, dirs[0]), serve(port + 1, false, dirs[1])]);
  const keys = {}; for (const w of FRIENDS) keys[w] = await a.come(w);
  ok('a game from before cannot come where not everyone is at home', (await a.call('/hello', keys.dowon, undefined, 'GET', '1')).status === 426 && (await a.walk(keys.dowon, '1')).status === 426 && (await a.call('/hello', keys.dowon)).status === 200);
  const one = await a.walk(keys.dowon), two = await a.walk(keys.minjae), h = one.got[0]; ok('coming in you are told who lives here', h.t === 'here' && h.isle.way === 'few' && Object.keys(h.isle.live).sort().join() === Object.keys(FIRST).sort().join() && h.isle.day === dayOf(Date.now()));
  ok('not by strangers, not from nonsense', (await a.call('/isle', '', { id: 'asking-0001', folk: 'naru' })).status === 401 && (await a.call('/isle', keys.dowon, { id: 'x', folk: 'naru' })).status === 400 && (await a.call('/isle', keys.dowon, { id: 'asking-0001' })).status === 400 && (await a.call('/isle', keys.dowon)).status === 405);
  const no = await a.call('/isle', keys.dowon, { id: 'asking-0001', folk: 'naru', live: { naru: ['nh3', 1] } }); ok('without a page nobody moves', no.status === 409 && no.error === 'not close enough' && no.isle.coming === null);
  for (const w of FRIENDS) if (!['dowon', 'minjae'].includes(w)) await a.call('/book', keys[w], { base: 0, id: `page-of-${w}`, page: JSON.parse(page(w, 30)) }, 'PUT');
  const nine = await Promise.all(FRIENDS.filter((w) => !['dowon', 'minjae'].includes(w)).map((w) => a.call('/isle', keys[w], { id: `asking-${w}-1`, folk: 'naru' }))); await nap(200);
  ok('seven ask in the same moment: one move', nine.every((r) => r.status === 200 && r.isle.coming.folk === 'naru') && (await a.call('/owner/export', OWNER)).moves.length === 1); ok('the others hear of it once', one.got.filter((m) => m.t === 'isle').length === 1 && two.got.filter((m) => m.t === 'isle').length === 1);
  ok('and nobody hears who asked', !/who|seungjun|asking/.test(JSON.stringify(one.got.find((m) => m.t === 'isle')))); ok('the owner sees it too', (await a.call('/owner/friends', OWNER)).isle.coming.folk === 'naru');
  // the night goes by
  const { status, ...copy } = await a.call('/owner/export', OWNER); ok('a copy has it all', status === 200 && copy.homes.length === 8 && copy.awake.length === 1); copy.moves[0].day--; copy.awake[0].day--; for (const x of copy.homes) x.day--;
  ok('put back', (await a.call('/owner/import', OWNER, { copy, over: true })).status === 200); await nap(300); const again = await a.walk(keys.dowon), late = await a.walk(keys.chaerin);
  ok('the next morning they live here, for whoever comes, first or late', again.got[0].isle.live.naru?.[0] === 'nh3' && JSON.stringify(late.got[0].isle) === JSON.stringify(again.got[0].isle) && again.got[0].isle.coming === null);
  ok('turning back one friend\'s page moves nobody out', (await a.call('/book', keys.yuchan, { base: 1, id: 'page-yuchan-2', page: JSON.parse(page('yuchan', 2, -1)) }, 'PUT')).status === 200 && (await a.walk(keys.yuchan)).got[0].isle.live.naru[0] === 'nh3');
  { const after = JSON.stringify((await a.call('/owner/friends', OWNER)).isle); process.kill(-a.k.pid, 'SIGKILL'); await nap(500); a = await serve(port, false, dirs[0]); ok('the server fell over and came back without the setting: the same houses', JSON.stringify((await a.call('/owner/friends', OWNER)).isle) === after); }
  // as they all were
  const old = await b.come('dowon'); ok('there everyone lives, and an older game may come', (await b.walk(old, '1')).got[0].isle.way === 'all' && (await b.call('/isle', old, { id: 'asking-0001', folk: 'naru' })).error === 'everyone lives here');
  const { status: st, ...plain } = await b.call('/owner/export', OWNER); ok('its copy says nothing of houses', st === 200 && !('homes' in plain) && !('isle' in plain));
  process.kill(-b.k.pid, 'SIGKILL'); await nap(500); b = await serve(port + 1, true, dirs[1]); ok('the setting given by mistake to an island that is lived on does nothing', (await b.walk(old, '1')).got[0].isle.way === 'all');
} catch (x) { bad++; console.log('BAD it broke off:', x); console.log(log.slice(-1500)); } finally { end(); await nap(300); for (const d of dirs) await rm(d, { recursive: true, force: true }); }
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
