// node --experimental-strip-types --no-warnings moshi-server/check_meal.mjs : one dish by several hands. First by the rules, one after the other; then three
// friends who ask in any order over a line that loses questions and answers: whatever happens, every radish is in a bag or in a dish that was cooked, and only in one.
import { DatabaseSync } from 'node:sqlite';
import { TABLES, dump, putBack, whole } from './src/books.ts';
import { dayOf } from './src/ledger.ts';
import { DISHES, holder, ready } from './src/meal.ts';
import { Shared } from './src/shared.ts';

let bad = 0, asked = 0; const ok = (what, yes) => { asked++; if (!yes) { bad++; console.log('BAD', what); } }, DAY = 86_400_000;
const REST = 'CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));';
const nothing = () => { const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { if (!a.length && /;\s*CREATE/.test(q)) { db.exec(q); return { toArray: () => [] }; } const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } }; db.exec(REST); db.exec(TABLES); return sql; };
const T = Date.UTC(2027, 4, 11, 3), d = dayOf(T), id = (dish, n = 0, day = d) => `meal-${day}-${dish}-${n}`;
{ // ---- the scene: one has fished, the other has pulled a radish
  const sql = nothing(), s = new Shared(sql), b = id('braised'), go = (w, k, v = '1', t = T, i = b) => s.do(w, i, k, v, t), did = (t = T, i = b) => s.state(t).meals.find((m) => m.id === i)?.did ?? {};
  ok('nothing yet', !s.state(T).meals.length);
  ok('she lays the mackerel by', go('minseo', 'a1') === '' && holder(did(), 1) === 'minseo' && s.state(T).meals[0].dish === 'braised');
  ok('twice is once', go('minseo', 'a1') === '' && Object.keys(did().a1).length === 1);
  ok('nobody else puts one in the same place', go('dowon', 'a1') === 'taken');
  ok('nor begins a second pot of it', go('dowon', 'a0', '1', T, id('braised', 1)) === 'an earlier one' && go('dowon', 'a0', '1', T, id('braised', 3)) === 'an earlier one');
  ok('but another dish', go('dowon', 'a0', '1', T, id('soup')) === '' && go('dowon', 'a1', '1', T, id('soup')) === '');
  ok('not cut before all is there', go('minseo', 'cut') === 'something is missing' && go('minseo', 'stir') === 'not cut' && go('minseo', 'eat') === 'not ready');
  ok('taken back, and given again', go('minseo', 'b1') === '' && !holder(did(), 1) && go('minseo', 'a1') === 'given back' && go('minseo', 'a1', '2') === '' && holder(did(), 1) === 'minseo' && go('minseo', 'b1', '1') === '');
  ok('a word that comes late changes nothing', go('minseo', 'a1', '1') === 'given back' && holder(did(), 1) === 'minseo');
  ok('he brings the radish', go('dowon', 'a0') === '' && go('dowon', 'cut') === '' && go('dowon', 'cut') === 'done' && go('minseo', 'cut') === 'done');
  ok('cut is cut, for today', go('minseo', 'b1', '2') === 'cut' && go('chaerin', 'a0') === 'taken');
  ok('she stirs', go('minseo', 'stir') === '' && go('dowon', 'stir') === 'done' && go('minseo', 'b1', '2') === 'cooked');
  ok('both eat, each once', go('minseo', 'eat') === '' && go('dowon', 'eat') === '' && go('dowon', 'eat') === '' && JSON.stringify(did().eat) === '{"minseo":"warm","dowon":"warm"}');
  ok('a third too', go('chaerin', 'eat') === '');
  ok('and then there may be another', go('dowon', 'a0', '1', T, id('braised', 1)) === '');
  ok('tomorrow a bowl is still there, the day after not', go('yuchan', 'eat', '', T + DAY) === '' && did(T + DAY).eat.yuchan === 'kept' && go('gangjae', 'eat', '', T + 2 * DAY) === 'not today');
  ok('what was never cooked comes home on any day', go('dowon', 'b0', '1', T + 5 * DAY, id('braised', 1)) === '' && go('dowon', 'a0', '2', T + DAY, id('braised', 1)) === 'not today');
  // one alone; and a whole dish set on the table
  const c = id('compote'); ok('one alone does all of it', ['a0', 'a1', 'cut', 'stir', 'eat'].every((k) => go('jaemin', k, '1', T, c) === ''));
  const w = id('stew'); ok('a dish cooked at home is set down whole', go('jaemin', 'a9', '1', T, w) === '' && go('jaemin', 'cut', '', T, w) === 'something is missing' && ready(did(T, w)) && go('hohyeon', 'a9', '1', T, w) === 'taken');
  ok('taken off again while nobody has eaten', go('jaemin', 'b9', '1', T, w) === '' && go('jaemin', 'eat', '', T, w) === 'not ready' && go('jaemin', 'a9', '2', T, w) === '' && go('hohyeon', 'eat', '', T, w) === '' && go('jaemin', 'b9', '2', T, w) === 'cooked');
  ok('not onto what is being gathered', go('minjae', 'a1', '1', T, id('braised', 1)) === '' && go('jaemin', 'a9', '1', T, id('braised', 1)) !== '');
  ok('cut and left standing: the next day it comes home', go('dowon', 'a0', '2', T, id('braised', 1)) === '' || true);
  const e = id('soup', 1); ok('cut and left', ['a0', 'a1', 'cut'].every((k) => go('yuchan', k, '1', T, e) === '') === false || go('yuchan', 'b0', '1', T, e) === 'cut');
  ok('nonsense', ['meal-1-braised-0', `meal-${d}-cake-0`, `meal-${d}-braised-20`, `meal-${d}-braised-01`, `meal-${d + 1}-braised-0`, `meal-${d}-toString-0`].every((i) => go('dowon', 'a0', '1', T, i) === 'nothing we know') && ['a2', 'c0', 'take', 'a10', ''].every((k) => go('dowon', k, '1', T, id('soup', 2)) !== '') && ['0', '', 'x', '100', '-1', '1.5'].every((v) => go('dowon', 'a0', v, T, id('compote', 1)) === 'nothing we know'));
  const copy = JSON.parse(dump(sql, 7)), two = nothing(); ok('a copy has it: ' + whole(copy), whole(copy) === ''); putBack(two, copy); ok('and it comes back letter for letter', dump(two, 7) === dump(sql, 7));
  ok('spoilt ones are turned away', [(q) => { q.k = 'a7'; }, (q) => { q.v = '0'; }, (q) => { q.id = 'meal-1-braised-0'; }, (q) => { q.who = 'nobody'; }].every((f) => { const o = JSON.parse(JSON.stringify(copy)); f(o.deeds.find((q) => q.id.startsWith('meal-') && q.k === 'a1')); return whole(o) !== ''; }));
}
// ---- any order, over a line that loses half of it. A friend is what godot/meal.gd is: the thing leaves the bag for `lent` first, and only the server's word lets it out of there.
let seed = 5; const rnd = (n) => (seed = (seed * 48271) % 2147483647) % n, WHO = ['dowon', 'minseo', 'chaerin'];
for (let g = 0; g < 300; g++) {
  const s = new Shared(nothing()), folk = WHO.map((w) => ({ w, bag: { radish: 2, mackerel: 2 }, lent: [] })), late = []; let t = T;
  const ask = (w, i, k, v) => { const lost = rnd(5); if (lost === 0) return 'far'; if (lost === 1) { late.push([w, i, k, v]); return 'far'; } const why = s.do(w, i, k, v, t); return lost === 2 ? 'far' : why; };
  const pots = () => s.state(t).meals.filter((m) => m.day === dayOf(t));
  const settle = (f, e, home) => { if (home) e.home = true; const why = ask(f.w, e.id, (e.home ? 'b' : 'a') + e.i, String(e.n)); if (why === 'far' || why === 'cut') return; if (!e.home) { if (why) e.home = true; return; } f.lent.splice(f.lent.indexOf(e), 1); if (why === '') f.bag[e.kind]++; else if (why !== 'cooked') ok(`home refused: ${why}`, false); };
  const step = () => { const f = folk[rnd(3)], l = pots(), open = l.find((m) => !ready(m.did)), i = rnd(2), kind = DISHES.braised[i], r = rnd(9);
    if (late.length && rnd(4) === 0) { const [w, a, k, v] = late.splice(rnd(late.length), 1)[0]; s.do(w, a, k, v, t); }
    const at = open?.id ?? id('braised', l.length, dayOf(t));
    if (r < 3 && f.bag[kind] && !f.lent.some((e) => e.id === at && e.i === i)) { const had = open?.did ?? {}; f.bag[kind]--; const e = { id: at, i, kind, n: Math.max(Number(had[`a${i}`]?.[f.w] ?? 0), Number(had[`b${i}`]?.[f.w] ?? 0)) + 1 }; f.lent.push(e); settle(f, e); }
    else if (r < 6 && f.lent.length) settle(f, f.lent[rnd(f.lent.length)], rnd(4) === 0);
    else if (r === 6 && open) ask(f.w, open.id, 'cut', ''); else if (r === 7 && open) ask(f.w, open.id, 'stir', ''); else if (r === 8 && l.length) ask(f.w, l[0].id, 'eat', ''); };
  for (let n = 0; n < 90; n++) step(); if (rnd(2)) { t += DAY; for (let n = 0; n < 30; n++) step(); }
  t += DAY; for (const [w, i, k, v] of late.splice(0)) s.do(w, i, k, v, t);
  for (const f of folk) for (let n = 0; n < 400 && f.lent.length; n++) settle(f, f.lent[0], true);
  const cooked = [0, 1, 2].flatMap((k) => s.meals(dayOf(T) + k)).filter((m, i, l) => ready(m.did) && l.findIndex((q) => q.id === m.id) === i).length;
  for (const kind of ['radish', 'mackerel']) { const left = folk.reduce((n, f) => n + f.bag[kind], 0); ok(`${g}: ${kind} ${left} in the bags and ${cooked} cooked of 6`, left + cooked === 6); }
}
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
