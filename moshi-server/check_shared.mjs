// node --experimental-strip-types --no-warnings moshi-server/check_shared.mjs : what is done together. First on an island made of nothing, hour by hour;
// then on a real server on this computer whose clock has been set to an evening in January. Nothing outside is touched.
import { spawn } from 'node:child_process';
import { mkdtemp, rm } from 'node:fs/promises';
import { DatabaseSync } from 'node:sqlite';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import WebSocket from 'ws';
import { TABLES, dump, putBack, whole } from './src/books.ts';
import { dayOf } from './src/ledger.ts';
import { BORN, LATE, Shared } from './src/shared.ts';
import { FRIENDS } from './src/words.ts';

let bad = 0, asked = 0;
const ok = (what, yes) => { asked++; if (!yes) { bad++; console.log('BAD', what); } }, nap = (ms) => new Promise((r) => setTimeout(r, ms)), DAY = 86_400_000;
const REST = 'CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));';
const nothing = () => { const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { if (!a.length && /;\s*CREATE/.test(q)) { db.exec(q); return { toArray: () => [] }; } const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } }; db.exec(REST); db.exec(TABLES); return sql; };
const seoul = (y, m, d, h = 12, mi = 0, s = 0) => Date.UTC(y, m - 1, d, h - 9, mi, s);

{ // ---- hour by hour
  const sql = nothing(), s = new Shared(sql), d = dayOf(seoul(2027, 1, 14)), id = `soup-${d}-0`, at = (h, m, x = 0) => seoul(2027, 1, 14, h, m, x);
  ok('the days', JSON.stringify(s.state(seoul(2027, 1, 3)).plan.soup) === JSON.stringify([d, d + 3]) && JSON.stringify(s.state(seoul(2027, 1, 18, 6)).plan.soup) === JSON.stringify([dayOf(seoul(2028, 1, 14)), dayOf(seoul(2028, 1, 17))]));
  ok('nothing on other days', !s.state(seoul(2027, 1, 14, 4, 59)).rounds.soup && !s.state(seoul(2027, 1, 18, 5)).rounds.soup && s.do('dowon', `soup-${d - 1}-0`, 'add', 'carrot', seoul(2027, 1, 13)) === 'not today');
  ok('the last one is still on until five', !!s.state(seoul(2027, 1, 18, 4, 59)).rounds.soup);
  ok('ten to nine', s.state(at(5, 0)).rounds.soup[0].at === at(20, 50) && s.state(at(23, 59)).rounds.soup[0].at === at(20, 50) && s.state(seoul(2027, 1, 15, 4)).rounds.soup[0].id === id);
  ok('from the morning something may go into the pot', s.do('dowon', id, 'add', 'carrot', at(5, 0)) === '' && s.do('minseo', id, 'add', 'radish', at(20, 50, 59)) === '');
  ok('once', s.do('dowon', id, 'add', 'radish', at(6, 0)) === '' && s.state(at(6, 0)).rounds.soup[0].did.add.dowon === 'carrot' && sql.exec('SELECT id FROM deeds').toArray().length === 2);
  ok('not when it is shared out, nor what we do not grow', s.do('yuchan', id, 'add', 'carrot', at(20, 51)) === 'not the hour' && s.do('yuchan', id, 'add', 'gold', at(12, 0)) === 'not the hour');
  ok('stirring has its time', s.do('dowon', id, 'stir', '', at(20, 50, 19)) === 'not the hour' && s.do('dowon', id, 'stir', '', at(20, 50, 20)) === '' && s.do('minseo', id, 'stir', '', at(20, 51, 2)) === 'not the hour');
  ok('nobody eats before it is done', s.do('dowon', id, 'eat', '', at(20, 50, 59)) === 'not the hour');
  ok('together, whatever the game says of it', s.do('dowon', id, 'eat', 'kept', at(20, 51)) === '' && s.do('minseo', id, 'eat', '', at(20, 52, 29)) === '' && s.do('hohyeon', id, 'eat', 'warm', at(20, 52, 30)) === '' && s.do('minjae', id, 'eat', '', seoul(2027, 1, 15, 4, 59)) === '');
  const r = s.state(at(23, 0)).rounds.soup[0]; ok(`who ate with whom: ${JSON.stringify(r.did.eat)}`, r.did.eat.dowon === 'warm' && r.did.eat.minseo === 'warm' && r.did.eat.hohyeon === 'kept' && r.did.eat.minjae === 'kept');
  ok('the next morning last evening is remembered, and a new pot hangs', s.state(seoul(2027, 1, 15, 5)).was.soup.id === id && !Object.keys(s.state(seoul(2027, 1, 15, 5)).rounds.soup[0].did).length && s.do('chaerin', id, 'eat', '', seoul(2027, 1, 15, 5)) === 'not today');
  ok('the morning after the last evening too, and then no more', (s.do('gangjae', `soup-${d + 3}-0`, 'add', 'carrot', seoul(2027, 1, 17)), !!s.state(seoul(2027, 1, 18, 9)).was.soup) && !s.state(seoul(2027, 1, 19, 9)).was.soup);
  ok('nonsense', ['soup', `soup-${d}`, `soup-${d}-1`, `soup-${d}-00`, `soup-${d}-0-1`, `soup-0${d}-0`, `__proto__-${d}-0`, `constructor-${d}-0`, `soup-${d}-length`, ''].every((q) => s.do('yuchan', q, 'add', 'carrot', at(12, 0)) === 'not today') && ['toString', '__proto__', 'sign', ''].every((k) => s.do('yuchan', id, k, 'carrot', at(12, 0)) === 'nothing we know'));
  ok('nine at once: nine carrots', (() => { const n = `soup-${d + 1}-0`, t = seoul(2027, 1, 15); return [...FRIENDS, ...FRIENDS].every((w) => s.do(w, n, 'add', 'carrot', t) === '') && Object.keys(s.state(t).rounds.soup[0].did.add).length === 9; })());
  // ---- the books of a birthday
  const aug = seoul(2027, 8, 2), t = s.state(aug); ok(`two books, and nobody guessed at: ${Object.keys(t.books)}`, Object.keys(t.books).sort().join() === 'born-2027-dowon,born-2027-minseo' && Object.keys(BORN).length === 6);
  ok('one signs each by itself', s.do('seungjun', 'born-2027-dowon', 'sign', '2', aug) === '' && s.state(aug).books['born-2027-dowon'].seungjun === '2' && !s.state(aug).books['born-2027-minseo'].seungjun && s.do('minseo', 'born-2027-dowon', 'sign', '0', aug) === '');
  ok('not one\'s own', s.do('dowon', 'born-2027-dowon', 'sign', '1', aug) === 'your own book'); ok('nobody\'s own words', ['6', '12', '', 'hello', '-1'].every((v) => s.do('yuchan', 'born-2027-dowon', 'sign', v, aug) === 'not a line we know') && s.do('yuchan', 'born-2027-dowon', 'add', '1', aug) === 'not a line we know');
  ok('a week, and no longer', s.do('yuchan', 'born-2027-dowon', 'sign', '1', seoul(2027, 8, 2 + LATE + 1, 4, 59)) === '' && s.do('chaerin', 'born-2027-dowon', 'sign', '1', seoul(2027, 8, 2 + LATE + 1, 5)) === 'not today' && s.do('chaerin', 'born-2027-dowon', 'sign', '1', seoul(2027, 8, 2, 4, 59)) === 'not today');
  ok('nor for those of whom nobody knows', ['jaemin', 'yuchan', 'chaerin'].every((w) => s.do('seungjun', `born-2027-${w}`, 'sign', '1', aug) === 'not today'));
  // ---- handkerchiefs in the spring
  const apr = seoul(2027, 4, 8), c1 = '0a50' + '1f33' + '2k77', c2 = c1 + '3zz1'; const hang = (t) => s.state(t).books['wing-2027'];
  ok('the line hangs for a week', !hang(seoul(2027, 4, 8, 4)) && !!hang(seoul(2027, 4, 8, 5)) && !!hang(seoul(2027, 4, 15, 4, 59)) && !hang(seoul(2027, 4, 15, 5)) && s.state(seoul(2027, 5, 1)).plan.wing[0] === dayOf(seoul(2028, 4, 8)) && s.state(seoul(2027, 1, 1)).plan.wing[0] === dayOf(apr));
  ok('hung, and hung again', s.do('dowon', 'wing-2027', 'hang', c1, apr) === '' && s.do('minseo', 'wing-2027', 'hang', c1, apr + 1) === '' && s.do('dowon', 'wing-2027', 'hang', c2, apr + 2) === '' && hang(apr).dowon === c2 && Object.keys(hang(apr)).join() === 'dowon,minseo');
  ok('only petals', ['', c1.slice(0, 8), c1 + c1 + c1, '4a50' + c1, 'hello world', '0A50' + c1, c1 + '0'].every((v) => s.do('yuchan', 'wing-2027', 'hang', v, apr) === 'nothing we know') && s.do('yuchan', 'wing-2027', 'sign', '1', apr) !== '' && s.do('yuchan', 'wing-2027', 'hang', c1, seoul(2027, 4, 15, 5)) !== '' && s.do('yuchan', 'wing-2026', 'hang', c1, apr) !== '');
  // ---- lights over the bay
  const L = dayOf(seoul(2027, 8, 10)), T = (i, x) => L * DAY - 4 * 3_600_000 + [7 * 60 + 50, 15 * 60 + 50, 16 * 60 + 50][i] * 60_000 + x * 1000;
  ok('three times a day', s.state(T(0, 0)).rounds.lights.map((r) => r.at).join() === [T(0, 0), T(1, 0), T(2, 0)].join() && T(0, 0) === seoul(2027, 8, 10, 12, 50));
  ok('up to twenty seconds', s.do('dowon', `lights-${L}-0`, 'send', 'coral', T(0, -601)) === 'not the hour' && s.do('dowon', `lights-${L}-0`, 'send', 'coral', T(0, -600)) === '' && s.do('minseo', `lights-${L}-0`, 'send', c2, T(0, 19.999)) === '' && s.do('yuchan', `lights-${L}-0`, 'send', 'ring', T(0, 20)) === 'not the hour');
  ok('another shape, the same place in the row', s.do('dowon', `lights-${L}-0`, 'send', 'star', T(0, 5)) === '' && JSON.stringify(s.state(T(0, 6)).rounds.lights[0].did.send) === JSON.stringify({ dowon: 'star', minseo: c2 }) && s.do('dowon', `lights-${L}-0`, 'send', 'ring', T(0, 21)) === 'not the hour' && s.state(T(0, 6)).rounds.lights[0].did.send.dowon === 'star');
  ok('then a colour, once', s.do('yuchan', `lights-${L}-0`, 'wave', 'teal', T(0, 19.9)) === 'not the hour' && s.do('yuchan', `lights-${L}-0`, 'wave', 'teal', T(0, 63.999)) === '' && s.do('yuchan', `lights-${L}-0`, 'wave', 'honey', T(0, 30)) === '' && s.state(T(0, 70)).rounds.lights[0].did.wave.yuchan === 'teal' && s.do('dowon', `lights-${L}-0`, 'wave', 'teal', T(0, 64)) === 'not the hour');
  ok('who was looking', s.do('dowon', `lights-${L}-0`, 'see', '', T(0, 65)) === 'not the hour' && s.do('dowon', `lights-${L}-0`, 'see', '', T(0, 68)) === '' && s.do('minseo', `lights-${L}-0`, 'see', '', T(0, 90)) === 'not the hour');
  ok('each showing by itself', !Object.keys(s.state(T(1, 0)).rounds.lights[1].did).length);
  // ---- the long names of October
  const oct = seoul(2027, 10, 8), mine = 'name-2027-dowon', name = (t = oct) => JSON.stringify(s.state(t).books[mine]);
  ok('a week in October', JSON.stringify(s.state(seoul(2027, 5, 1)).plan.name) === JSON.stringify([dayOf(oct), dayOf(oct) + 6]) && s.state(seoul(2027, 10, 15, 4, 59)).plan.name[0] === dayOf(oct) && s.state(seoul(2027, 10, 15, 5)).plan.name[0] === dayOf(seoul(2028, 10, 8)) && !name());
  ok('no word before there is a picture', s.do('minseo', mine, 'word', '03', oct) === 'no room' && !name());
  ok('hung, and thought better of', s.do('dowon', mine, 'hang', 'c05x', oct) === '' && s.do('dowon', mine, 'hang', 'p07xteal', oct + 1) === '' && name() === '{"dowon":"p07xteal"}');
  ok('no word where there is no room', s.do('minseo', mine, 'word', '03', oct + 2) === 'no room' && s.do('dowon', mine, 'hang', 'p07oteal', oct + 3) === '' && s.do('minseo', mine, 'word', '03', oct + 4) === '');
  ok('the name stays once others have joined; the room and the corner do not', s.do('dowon', mine, 'hang', 'c07o', oct + 5) === 'others have joined' && s.do('dowon', mine, 'hang', 'p08o', oct + 5) === 'others have joined' && s.do('dowon', mine, 'hang', 'p07o' + c1, oct + 5) === '' && name() === JSON.stringify({ dowon: 'p07o' + c1, minseo: '03' }));
  ok('nine words, in the order they came, one from each', FRIENDS.filter((w) => w !== 'dowon' && w !== 'minseo').every((w, i) => s.do(w, mine, 'word', String(10 + i), oct + 10 + i) === '') && s.do('minseo', mine, 'word', '23', oct + 30) === '' && Object.keys(JSON.parse(name())).join() === ['dowon', 'minseo', ...FRIENDS.filter((w) => w !== 'dowon' && w !== 'minseo')].join() && JSON.parse(name()).minseo === '23');
  ok('closed again: what is there stays', s.do('dowon', mine, 'hang', 'p07x', oct + 40) === '' && s.do('minseo', mine, 'word', '01', oct + 41) === 'no room' && Object.keys(JSON.parse(name())).length === 9);
  ok('nonsense about names', ['', 'c5x', 'c24o', 'q01o', 'c01', 'c01oblue', 'c01o0a5', 'c01O'].every((v) => s.do('yuchan', 'name-2027-yuchan', 'hang', v, oct) === 'nothing we know') && ['24', '1', '', 'aa', '001'].every((v) => s.do('yuchan', mine, 'word', v, oct) === 'nothing we know') && s.do('yuchan', mine, 'hang', 'c01o', oct) === 'nothing we know' && s.do('dowon', mine, 'word', '01', oct) === 'nothing we know' && ['name-2027-nobody', 'name-2026-yuchan', 'name-2027', 'name-2027-yuchan-1', 'name-2027-__proto__'].every((q) => s.do('yuchan', q, 'hang', 'c01o', oct) === 'not today') && s.do('yuchan', 'name-2027-yuchan', 'hang', 'c01o', seoul(2027, 10, 15, 5)) === 'not today' && !s.state(seoul(2027, 10, 15, 5)).books[mine]);
  // ---- copies
  const c = JSON.parse(dump(sql, 7)), two = nothing(); ok('a copy has it', whole(c) === '' && c.deeds.length === 35); putBack(two, c); ok('and it comes back letter for letter', dump(two, 7) === dump(sql, 7));
  const old = JSON.parse(dump(nothing(), 7)); ok('one from before there was any is whole, and says nothing of it', whole(old) === '' && !('deeds' in old));
  ok('spoilt ones are turned away', [(q) => q.deeds.push({ ...q.deeds[0] }), (q) => { q.deeds[0].who = 'nobody'; }, (q) => { q.deeds[0].v = 'A word of theirs'; }, (q) => { q.deeds[0].id = 'party-1'; }, (q) => { q.deeds.find((r) => r.k === 'word').v = '99'; }, (q) => { q.deeds.find((r) => r.id === 'name-2027-dowon').who = 'minseo'; }, (q) => { q.deeds[0].k = 'steal'; }, (q) => { q.deeds[0].at = 'now'; }, (q) => { q.deeds = 3; }].every((f) => { const q = structuredClone(c); f(q); return whole(q) !== ''; }));
}

// ---- a real server, at 20:50:10 on the fourteenth of January
const OWNER = 'an-owner-key-for-this-check-only', kids = [], port = 9400 + Math.floor(Math.random() * 90); let log = '';
const end = () => { for (const k of kids) try { process.kill(-k.pid, 'SIGKILL'); } catch { /* gone */ } };
for (const s of ['SIGTERM', 'SIGINT', 'exit']) process.on(s, () => { end(); if (s !== 'exit') process.exit(1); });
const serve = async (p, to, dir, stage = 'local') => {
  const k = spawn('node_modules/.bin/wrangler', ['dev', '--config', 'moshi-server/wrangler.jsonc', '--port', String(p), '--ip', '127.0.0.1', '--inspector-port', String(p + 400), '--persist-to', dir, '--var', `OWNER_KEY:${OWNER}`, '--var', `STAGE:${stage}`, '--var', `CLOCK:${to - Date.now()}`], { detached: true, stdio: ['ignore', 'pipe', 'pipe'] });
  kids.push(k); k.stdout.on('data', (d) => (log += d)); k.stderr.on('data', (d) => (log += d));
  const at = `http://127.0.0.1:${p}`; for (let i = 0; i < 80; i++) try { await fetch(at + '/health'); break; } catch { await nap(400); }
  const call = async (path, key, body) => { const r = await fetch(at + path, { method: body ? 'POST' : 'GET', headers: { ...(key ? { authorization: `Bearer ${key}` } : {}), 'x-moshi': '2' }, body: body && JSON.stringify(body) }); return { status: r.status, ...(await r.json()) }; };
  const walk = (key) => new Promise((done) => { const ws = new WebSocket(at.replace('http', 'ws') + '/walk', { headers: { authorization: `Bearer ${key}`, 'x-moshi': '2' } }), me = { ws, got: [] }; ws.on('message', (d) => { me.got.push(JSON.parse(String(d))); done(me); }); });
  const come = async (who) => (await call('/join', '', { code: (await call('/owner/invite', OWNER, { who })).code })).key;
  return { k, call, walk, come };
};
const dirs = [];
try {
  dirs.push(await mkdtemp(join(tmpdir(), 'moshi-')), await mkdtemp(join(tmpdir(), 'moshi-')));
  let a = await serve(port, seoul(2027, 1, 14, 20, 49, 50), dirs[0]); const keys = {}; for (const w of FRIENDS) keys[w] = await a.come(w);
  const one = await a.walk(keys.dowon), two = await a.walk(keys.minseo), h = one.got[0], id = h.shared.rounds.soup[0].id;
  ok('coming in one is told', h.now > seoul(2027, 1, 14, 20, 49) && h.now < seoul(2027, 1, 14, 20, 51) && h.shared.rounds.soup[0].at === seoul(2027, 1, 14, 20, 50) && !Object.keys(h.shared.books).length);
  ok('not by strangers, nor from afar, nor nonsense', (await a.call('/did', '', { id, k: 'add', v: 'carrot' })).status === 401 && (await a.call('/did', keys.yuchan, { id, k: 'add', v: 'carrot' })).error === 'not here' && (await a.call('/did', keys.dowon, { id, k: 7, v: 'carrot' })).status === 400);
  const ten = await Promise.all(Array.from({ length: 10 }, () => a.call('/did', keys.dowon, { id, k: 'add', v: 'carrot' }))); await nap(200);
  ok('ten times at once is once, and the others hear of it once', ten.every((r) => r.status === 200 && r.shared.rounds.soup[0].did.add.dowon === 'carrot') && two.got.filter((m) => m.t === 'shared').length === 1);
  const early = await a.call('/did', keys.dowon, { id, k: 'eat', v: '' }); ok('too early, and one hears how it stands', early.status === 409 && early.error === 'not the hour' && !!early.shared.rounds.soup);
  // the server falls over in the middle of the evening
  process.kill(-a.k.pid, 'SIGKILL'); await nap(500); a = await serve(port, seoul(2027, 1, 14, 20, 51, 5), dirs[0]);
  const back = await a.walk(keys.dowon), late = await a.walk(keys.chaerin); ok('it stands up again and the carrot is still in the pot', back.got[0].shared.rounds.soup[0].did.add.dowon === 'carrot' && JSON.stringify(late.got[0].shared) === JSON.stringify(back.got[0].shared));
  const e = await a.call('/did', keys.chaerin, { id, k: 'eat', v: '' }); ok('every answer has its number', Number.isFinite(e.turn) && e.turn > early.turn); ok('who comes in the middle eats with the others', e.status === 200 && e.shared.rounds.soup[0].did.eat.chaerin === 'warm');
  const { status, ...copy } = await a.call('/owner/export', OWNER); ok('it is in the copy', status === 200 && copy.deeds.length === 2 && whole(copy) === '');
  const b = await serve(port + 1, seoul(2027, 1, 14, 20, 50), dirs[1], 'test'), k = await b.come('dowon'); ok('an island that is out in the world does not have its clock set', Math.abs((await b.call('/hello', k)).now - Date.now()) < 60_000);
} catch (x) { bad++; console.log('BAD it broke off:', x); console.log(log.slice(-1500)); } finally { end(); await nap(300); for (const d of dirs) await rm(d, { recursive: true, force: true }); }
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
