// node --experimental-strip-types --no-warnings moshi-server/check_life.mjs : what has come of the residents' own doings (the quiet cup of the tea house).
// On an island made of nothing, hour by hour; the same rain as the game has it; copies; two hundred islands at random. Nothing outside is touched.
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { TABLES, dump, putBack, whole } from './src/books.ts';
import { dayOf } from './src/ledger.ts';
import { DAY, Life, ROUND, VISIT, rains, roundOf } from './src/life.ts';

let bad = 0, asked = 0;
const ok = (what, yes) => { asked++; if (!yes) { bad++; console.log('BAD', what); } };
const REST = 'CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));';
const nothing = () => { const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { if (!a.length && /;\s*CREATE/.test(q)) { db.exec(q); return { toArray: () => [] }; } const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } }; db.exec(REST); db.exec(TABLES); return sql; };
const r0 = roundOf(Date.UTC(2027, 3, 12)), T = (r, u = 300) => r * ROUND + u * 1000;
/** The first hour from `r` on that is such an hour, on a day later than `after`. */
const next = (r, want, after = -1) => { while (!want(r) || dayOf(T(r)) <= after) r++; return r; };
const visit = (r) => rains(T(r)) && r % 3 !== 0, rain = (r) => rains(T(r)), dry = (r) => !rains(T(r));

{ // ---- the same words on both sides
  const g = readFileSync(new URL('../godot/hush.gd', import.meta.url), 'utf8'), n = readFileSync(new URL('../godot/net.gd', import.meta.url), 'utf8');
  ok('the same hours of a visit', g.includes(`const VISIT := [${VISIT.map((v) => `${v}.`).join(', ')}]`) && g.includes('posmod(round_(), 3) == 0')); ok('the same dice', n.includes('(hour * 1103515245 + 12345) >> 8, 100)') && n.includes('dice < 78'));
  for (const id of ['heard', 'made', 'try', 'cloth', 'set', 'back']) ok(`the game has ${id}`, g.includes(`"hush.${id}": `));
  const l = Array.from({ length: 24 * 365 }, (_, i) => r0 + i), wet = l.filter(rain).length / l.length; ok(`it rains now and then: ${wet.toFixed(3)}`, wet > 0.1 && wet < 0.25);
  ok('never in winter', l.every((r) => ![12, 1, 2].includes(new Date(T(r) + 9 * 3_600_000).getUTCMonth() + 1) || !rain(r)));
}
{ // ---- hour by hour
  const sql = nothing(), s = new Life(sql), say = (r, id, u) => s.do({ r, id }, T(r, u));
  ok('nothing to begin with', JSON.stringify(s.state(T(r0))) === JSON.stringify({ r: r0, facts: {} }));
  const a = next(r0, visit), d = next(r0, dry), t = next(r0, (r) => rain(r) && r % 3 === 0);
  ok('nonsense', [undefined, null, 3, '', 'hush', 'hush.Heard', 'toString', '__proto__', 'hush.heard '].every((id) => say(a, id) === 'nothing we know') && [undefined, null, 1.5, `${a}`, -1, a - 1, a + 1].every((r) => s.do({ r, id: 'hush.heard' }, T(a)) === 'not the hour'));
  ok('not in the dry', say(d, 'hush.heard') === 'no rain' && say(d, 'hush.try') === 'no rain'); ok('not when she does not come', say(t, 'hush.heard') === 'not the hour');
  ok('nor before she is there, nor after', say(a, 'hush.heard', VISIT[0] - 1) === 'not the hour' && say(a, 'hush.heard', VISIT[1] + 31) === 'not the hour' && say(a, 'hush.try', DAY + 1) === 'no rain');
  ok('nothing before its time', ['hush.made', 'hush.cloth', 'hush.set', 'hush.back'].every((id) => say(a, id) === 'not before the one before')); ok('and nothing is written of all that', !Object.keys(s.state(T(a)).facts).length);
  ok('heard', say(a, 'hush.heard') === '' && say(a, 'hush.heard') === '' && s.state(T(a)).facts['hush.heard'] === a); ok('made the same day: no', say(a, 'hush.made', 1500) === 'one a day'); const same = next(a + 1, () => true); ok('nor an hour later', dayOf(T(same)) !== dayOf(T(a)) || say(same, 'hush.made') === 'one a day');
  const was = JSON.stringify(s.state(T(a)).facts); ok('nobody is here for an hour, a day, a month: nothing has happened', [1, 24, 720].every((h) => JSON.stringify(s.state(T(a + h)).facts) === was));
  const b = next(a, dry, dayOf(T(a))); ok('made, on another day, in any weather', say(b, 'hush.made', 2500) === ''); const c = next(b, visit, dayOf(T(b))); ok('not back: there is no cloth', say(c, 'hush.back') === 'not before the one before');
  ok('set', say(c, 'hush.set') === ''); const e = next(c, rain, dayOf(T(c))); ok('then she needs no cloth', say(e, 'hush.try') === 'it went another way' && say(next(e, visit), 'hush.back') === 'not before the one before'); ok('said again a month later it is still that once', say(next(e + 700, dry), 'hush.set') === '' && s.state(T(e)).facts['hush.set'] === c);
  const copy = JSON.parse(dump(sql, 7)), other = nothing(); ok('a copy has it', whole(copy) === '' && copy.lived.length === 3); putBack(other, copy); ok('and it comes back letter for letter', dump(other, 7) === dump(sql, 7));
  const old = JSON.parse(dump(nothing(), 7)); delete old.lived; ok('one from before there was any is whole', whole(old) === ''); const bent = (f) => { const q = structuredClone(copy); f(q.lived, q); return whole(q); };
  ok('a step lost', bent((l) => l.splice(0, 1)) !== '' && bent((l) => l.splice(1, 1)) !== ''); ok('two on one day', bent((l) => { l[1].r = l[0].r; }) !== ''); ok('the wrong way round', bent((l) => { [l[0].r, l[1].r] = [l[1].r, l[0].r]; }) !== ''); ok('a word nobody knows', bent((l) => { l[0].id = 'hush.sold'; }) !== '');
  ok('a number that is none', bent((l) => { l[0].r = `${l[0].r}`; }) !== '' && bent((l) => { l[0].r = -1; }) !== ''); ok('twice the same', bent((l) => l.push({ ...l[0] })) !== '');
}
{ // ---- the other way: her own cloth first
  const s = new Life(nothing()), say = (r, id) => s.do({ r, id }, T(r)); let r = next(r0, rain); ok('a cloth', say(r, 'hush.try') === '' && say(r, 'hush.cloth') === 'one a day'); r = next(r, visit, dayOf(T(r))); ok('he hears it meanwhile', say(r, 'hush.heard') === '');
  r = next(r, rain, dayOf(T(r))); ok('folded', say(r, 'hush.cloth') === ''); r = next(r, dry, dayOf(T(r))); ok('made all the same', say(r, 'hush.made') === ''); r = next(r, visit, dayOf(T(r))); ok('it does not go under the cup', say(r, 'hush.set') === 'it went another way'); ok('it is given back', say(r, 'hush.back') === '');
}
for (let n = 0; n < 200; n++) { // ---- whatever is said, whenever: what stands written is always whole
  const sql = nothing(), s = new Life(sql), ids = ['hush.heard', 'hush.made', 'hush.try', 'hush.cloth', 'hush.set', 'hush.back']; let r = r0 + n * 31, x = n * 7919 + 1; const dice = (k) => { x = (x * 48271) % 2147483647; return x % k; };
  for (let i = 0; i < 260; i++) { r += dice(5); s.do({ r: r - (dice(9) === 0 ? 1 : 0), id: ids[dice(6)] }, T(r, dice(3600))); }
  const f = s.state(T(r)).facts; ok(`island ${n}: ${JSON.stringify(f)}`, whole(JSON.parse(dump(sql, 7))) === '' && !('hush.set' in f && ('hush.cloth' in f || 'hush.back' in f)));
}
console.log(`asked ${asked} problems ${bad}`); process.exit(bad ? 1 : 0);
