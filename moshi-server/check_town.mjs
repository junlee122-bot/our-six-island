// node --experimental-strip-types --no-warnings moshi-server/check_town.mjs : what the residents have between themselves. First on an island made of nothing;
// then on a real server on this computer, with nobody there, with two at once, and falling over. Nothing outside is touched.
import { spawn } from 'node:child_process';
import { mkdtemp, rm } from 'node:fs/promises';
import { DatabaseSync } from 'node:sqlite';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import WebSocket from 'ws';
import { TABLES, dump, putBack, whole } from './src/books.ts';
import { dayOf } from './src/ledger.ts';
import { LONG, ROUND, START, Town, roundOf } from './src/town.ts';
import { FRIENDS } from './src/words.ts';

let bad = 0, asked = 0;
const ok = (what, yes) => { asked++; if (!yes) { bad++; console.log('BAD', what); } }, nap = (ms) => new Promise((r) => setTimeout(r, ms)), DAY = 86_400_000;
const REST = 'CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));';
const nothing = () => { const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { if (!a.length && /;\s*CREATE/.test(q)) { db.exec(q); return { toArray: () => [] }; } const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } }; db.exec(REST); db.exec(TABLES); return sql; };
const seoul = (y, m, d, h = 12, mi = 0, s = 0) => Date.UTC(y, m - 1, d, h - 9, mi, s);

{ // ---- hour by hour
  const sql = nothing(), s = new Town(sql), t0 = seoul(2027, 5, 3, 9), r = roundOf(t0), at = (n, i, x = 200) => (r + n) * ROUND + (START[i] + x) * 1000, say = (n, i, a, b, k, v, x) => s.do({ r: r + n, i, a, b, k, v }, at(n, i, x));
  ok('nothing to begin with', JSON.stringify(s.state(t0)) === JSON.stringify({ r, ties: {}, now: [], acts: {}, call: [] }));
  ok('the hour of it', say(0, 0, 'gabung', 'charong', 'ask', 'no', 44) === 'not the hour' && say(0, 0, 'gabung', 'charong', 'ask', 'no', LONG + 31) === 'not the hour' && s.do({ r: r - 1, i: 0, a: 'gabung', b: 'charong', k: 'ask', v: 'no' }, at(0, 0)) === 'not the hour' && s.do({ r: r + 1, i: 0, a: 'gabung', b: 'charong', k: 'ask', v: 'no' }, at(0, 0)) === 'not the hour');
  ok('nonsense', [['gabung', 'gabung', 'ask', 'yes'], ['Gabung', 'charong', 'ask', 'yes'], ['', 'charong', 'ask', 'yes'], [null, 'charong', 'ask', 'yes'], ['gabung', 'charong', 'hug', 'yes'], ['gabung', 'charong', 'pair', 'no'], ['gabung', 'charong', 'act', 'HK2.1'], ['gabung', 'charong', 'act', 'HK02.0'], ['gabung', 'charong', 'ask', 'maybe'], ['a'.repeat(25), 'charong', 'ask', 'yes']].every((q) => say(0, 0, ...q) !== '') && [-1, 3, 1.5, '0', undefined].every((i) => s.do({ r, i, a: 'gabung', b: 'charong', k: 'ask', v: 'yes' }, at(0, 0)) !== '') && !s.state(at(0, 0)).now.length);
  ok('said', say(0, 0, 'gabung', 'charong', 'ask', 'no') === '' && say(0, 0, 'gabung', 'charong', 'ask', 'no') === ''); ok('the first word counts, and the second is told so', say(0, 0, 'lumi', 'gwen', 'ask', 'yes') === 'something else is written' && s.state(at(0, 0)).now.join() === '0,gabung,charong,ask,no');
  ok('until the round is over it is not yet a memory', !Object.keys(s.state(at(0, 2)).ties).length); ok('then it is', JSON.stringify(s.state(at(1, 0)).ties) === JSON.stringify({ 'charong:gabung': [0, 1, r, 'gabung', 'no'] }) && !s.state(at(1, 0)).now.length);
  ok('reading writes nothing', sql.exec('SELECT r FROM ties').toArray().length === 0);
  say(1, 1, 'charong', 'gabung', 'ask', 'yes'); say(2, 0, 'gabung', 'charong', 'pair', 'yes'); ok('laid together', sql.exec('SELECT r FROM met').toArray().length === 1 && JSON.stringify(s.state(at(3, 0)).ties['charong:gabung']) === JSON.stringify([2, 1, r + 2, 'gabung', 'yes']));
  // nobody there: six hours, a day, a month
  const was = JSON.stringify({ ...s.state(at(3, 0)), r: 0 }); ok('nobody is here for six hours, a day, a month: nothing has happened', [6, 24, 24 * 30].every((h) => JSON.stringify({ ...s.state(at(3 + h, 0)), r: 0 }) === was) && sql.exec('SELECT r FROM met').toArray().length === 1);
  // chapters
  ok('not the second before the first', say(3, 2, 'frieren', 'gabung', 'act', 'HK02.2') === 'not before the one before'); ok('the first', say(3, 2, 'charong', 'frieren', 'act', 'HK02.1') === '' && s.state(at(3, 2)).acts['HK02.1'] === r + 3);
  ok('one a day, of whichever story', say(4, 2, 'frieren', 'gabung', 'act', 'HK02.2') === 'one a day' && say(4, 2, 'danchu', 'ttukkang', 'act', 'HK04.1') === 'one a day' && !s.state(at(4, 2)).now.length);
  ok('told twice, it has been once', say(5, 1, 'charong', 'frieren', 'act', 'HK02.1') === '' && !s.state(at(5, 1)).now.length);
  const five = [seoul(2027, 5, 4, 4, 13), seoul(2027, 5, 4, 5, 13)], two = five.map((t) => s.do({ r: roundOf(t), i: 1, a: 'frieren', b: 'gabung', k: 'act', v: 'HK02.2' }, t)); ok(`before five it is still the same day: ${two}`, two.join() === 'one a day,');
  ok('it counts between the two as well', s.state(five[1] + ROUND).ties['frieren:gabung'][0] === 1);
  { // two games of different days (from GPT's review of 12edc41): what is to be is settled once, before it begins, whoever comes first
    for (const [first, second] of [['CF12.1', 'HK02.2'], ['HK02.2', 'CF12.1']]) {
      const two = nothing(), w = new Town(two), cast = { 'CF12.1': ['valkyrie', 'ttukkang'], 'HK02.2': ['frieren', 'gabung'], 'HK02.1': ['charong', 'frieren'] }, n = r + 90, T = (h, x) => (n + h) * ROUND + (START[2] + x) * 1000;
      const go = (h, v, x, call) => w.do({ r: n + h, i: 2, a: cast[v][0], b: cast[v][1], k: 'act', v, ...(call ? { call: 1 } : {}) }, T(h, x));
      ok('one before', go(0, 'HK02.1', 200) === ''); ok('not yet, and not for another hour', go(24, first, -151, 1) === 'not the hour' && go(25, first, 100, 1) === '' && w.state(T(24, 0)).call.length === 0);
      ok(`called: ${first}`, go(48, first, -149, 1) === '' && go(48, first, -149, 1) === ''); const c = w.state(T(48, 0)).call;
      ok('the second says something else, and hears what it is', go(48, second, -100, 1) === '' && JSON.stringify(w.state(T(48, 0)).call) === JSON.stringify(c) && c.length === 1 && c[0][4] === first);
      ok('what was not called is not written, either', go(48, second, 145) === 'something else was called' && !w.state(T(48, 150)).now.length && !(second in w.state(T(48, 150)).acts));
      ok('what was, is, however often it is said', go(48, first, 145) === '' && go(48, first, 146) === '' && w.state(T(48, 150)).acts[first] === n + 48); ok('and a third who has it wrong is told so', go(48, second, 150) === 'something else is written');
      ok('an hour later nothing of it is left', w.state(T(49, 0)).call.length === 0 && go(49, second, -10, 1) === 'one a day' && !('called' in JSON.parse(dump(two, 7))) && whole(JSON.parse(dump(two, 7))) === '');
    }
    const two = nothing(), w = new Town(two), n = r + 90, T = (x) => n * ROUND + (START[2] + x) * 1000, go = (o, x = 0) => w.do({ r: n, i: 2, a: 'lumi', b: 'gwen', k: 'ask', ...o }, T(x));
    ok('nonsense is not called', ['yes', 'race:track:maybe:0', 'race:track:yes:2', 'Race:track:yes:0', null, 3].every((v) => go({ v, call: 1 }) === 'nothing we know') && go({ k: 'pair', v: 'yes', call: 1 }) === 'nothing we know' && go({ k: 'act', v: 'HK02.2', call: 1 }) === 'not before the one before');
    ok('two who go out', go({ v: 'race:terrace:no:0', call: 1 }) === '' && w.state(T(0)).call.join() === '2,lumi,gwen,ask,race:terrace:no:0'); ok('and as it was called, so it is', go({ v: 'yes' }, 100) === 'something else was called' && go({ a: 'naru', v: 'no' }, 100) === 'something else was called' && go({ v: 'no' }, 100) === '');
  }
  // copies
  const c = JSON.parse(dump(sql, 7)), other = nothing(); ok('a copy has it', whole(c) === '' && c.acts.length === 2 && c.met.length >= 1); putBack(other, c); ok('and it comes back letter for letter', dump(other, 7) === dump(sql, 7));
  const old = JSON.parse(dump(nothing(), 7)); ok('one from before there was any is whole', whole(old) === '' && !('acts' in old));
  { // a copy that no island could have written: each of them on its own (from GPT's review of c0e2411, L2)
    const two = nothing(), w = new Town(two), n = r + 60, act = (h, a, b, v) => w.do({ r: n + h, i: 2, a, b, k: 'act', v }, (n + h) * ROUND + (START[2] + 200) * 1000);
    ok('two chapters, a day apart', act(0, 'charong', 'frieren', 'HK02.1') === '' && act(24, 'danchu', 'ttukkang', 'HK04.1') === ''); const copy = JSON.parse(dump(two, 7)), bent = (f) => { const q = structuredClone(copy); f(q); return whole(q); }; ok('is whole; its first has no line of its own any more', whole(copy) === '' && copy.met.length === 1);
    ok('a chapter lost out of it', bent((q) => q.acts.pop()) !== ''); ok('its line at another round than itself', bent((q) => { q.acts[1].r--; }) !== ''); ok('two on one day', bent((q) => { q.acts[0].r = q.acts[1].r - 1; }) !== '');
    ok('the second before the first', bent((q) => { q.acts[0].r = q.acts[1].r + 24; q.acts[1].id = 'HK02.2'; q.met[0].v = 'HK02.2'; }) !== ''); ok('a pair that said no', bent((q) => { q.met[0].k = 'pair'; q.met[0].v = 'no'; }) !== ''); ok('the same chapter told twice in a round', bent((q) => q.met.push({ ...q.met[0], i: 1 })) !== '');
    ok('with the line laid together, it is well', bent((q) => { q.met = []; }) === '');
  }
  ok('spoilt ones are turned away', [(q) => q.met.push({ ...q.met[0] }), (q) => { q.met[0].a = 'No One'; }, (q) => { q.met[0].b = q.met[0].a; }, (q) => { q.met[0].i = 3; }, (q) => { q.acts = q.acts.slice(1); }, (q) => { q.acts[0].id = 'party'; }, (q) => { [q.ties[0].a, q.ties[0].b] = [q.ties[0].b, q.ties[0].a]; }, (q) => { q.ties[0].by = 'lumi'; }, (q) => { q.ties[0].yes = -1; }].every((f) => { const q = structuredClone(c); f(q); return whole(q) !== ''; }));
}

// ---- a real server, on a morning in May
const OWNER = 'an-owner-key-for-this-check-only', kids = [], port = 9500 + Math.floor(Math.random() * 90); let log = '';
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
  dirs.push(await mkdtemp(join(tmpdir(), 'moshi-')));
  const t0 = seoul(2027, 5, 3, 9, 3, 30), r = roundOf(t0), i = 0; let a = await serve(port, t0, dirs[0]); const keys = {}; for (const w of ['dowon', 'minseo', 'yuchan']) keys[w] = await a.come(w);
  const q = { r, i, a: 'gabung', b: 'charong', k: 'ask', v: 'no' }; ok('not from afar, nor by strangers', (await a.call('/town', keys.dowon, q)).error === 'not here' && (await a.call('/town', '', q)).status === 401);
  const [one, two] = await Promise.all([a.walk(keys.dowon), a.walk(keys.minseo)]); ok('two who come at once hear the same', JSON.stringify(one.got[0].town) === JSON.stringify(two.got[0].town) && one.got[0].town.r === r);
  // the same computer twice, and one who says it from the older line
  const again = await a.walk(keys.dowon); await nap(150); ok('one friend, one line', one.ws.readyState > 1);
  const l = await Promise.all([keys.dowon, keys.minseo, keys.dowon, keys.minseo].map((k, n) => a.call('/town', k, n % 2 ? { ...q, a: 'lumi', b: 'gwen', v: 'yes' } : q))); await nap(200);
  ok('both say what they saw: one of them is written, and both hear which', l.every((x) => JSON.stringify(x.town) === JSON.stringify(l[0].town)) && l.filter((x) => x.status === 200).length === 2 && l.filter((x) => x.status === 409 && x.error === 'something else is written').length === 2 && l[0].town.now.length === 1 && two.got.filter((m) => m.t === 'town').length === 1);
  again.ws.close(); await nap(200); ok('while one is still here it goes on', (await a.call('/town', keys.minseo, q)).status === 200); ok('not for one who has gone', (await a.call('/town', keys.dowon, q)).error === 'not here'); two.ws.close(); await nap(200);
  const { status, ...before } = await a.call('/owner/export', OWNER); ok('it is in the copy', status === 200 && before.met.length === 1 && whole(before) === '');
  // the last one has gone and the server falls over; a month later two come at once
  process.kill(-a.k.pid, 'SIGKILL'); await nap(500); a = await serve(port, t0 + 30 * DAY, dirs[0]);
  const { status: _, ...after } = await a.call('/owner/export', OWNER); ok('a month with nobody here: not a line more', JSON.stringify([after.met, after.ties, after.acts, after.homes, after.moves, after.deeds]) === JSON.stringify([before.met, before.ties, before.acts, before.homes, before.moves, before.deeds]));
  const back = await Promise.all([a.walk(keys.dowon), a.walk(keys.minseo), a.walk(keys.yuchan)]); ok('and all who come hear the same of it', back.every((w) => JSON.stringify(w.got[0].town) === JSON.stringify(back[0].got[0].town)) && JSON.stringify(back[0].got[0].town.ties) === '{"charong:gabung":[0,1,' + r + ',"gabung","no"]}' && !back[0].got[0].town.now.length);
} catch (x) { bad++; console.log('BAD it broke off:', x); console.log(log.slice(-1500)); } finally { end(); await nap(300); for (const d of dirs) await rm(d, { recursive: true, force: true }); }
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
