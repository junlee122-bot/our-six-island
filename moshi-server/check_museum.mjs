// node --experimental-strip-types --no-warnings moshi-server/check_museum.mjs : one museum for the whole island. The rules; the change from everybody's own;
// copies; one friend's page turned back; and then friends who give in any order over a line that loses questions and answers: no shell is ever lost or there twice.
import { DatabaseSync } from 'node:sqlite';
import { Books, TABLES, dump, putBack, whole } from './src/books.ts';
import { readFileSync } from 'node:fs';
import { Museum, TAKES } from './src/museum.ts';

let bad = 0, asked = 0; const ok = (what, yes) => { asked++; if (!yes) { bad++; console.log('BAD', what); } }, same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const REST = 'CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));';
const nothing = () => { const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { if (!a.length && /;\s*CREATE/.test(q)) { db.exec(q); return { toArray: () => [] }; } const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } }; db.exec(REST); db.exec(TABLES); return sql; };
const page = (who, bag, more = {}, museum = {}) => JSON.stringify({ who, v: 1, me: { who }, mine: { beom: 100, bag, ...more }, museum });
const isle = (open = true) => { const sql = nothing(), books = new Books(sql), m = new Museum(sql); if (open) m.open(1000); let n = 0; return { sql, books, m, put: (who, p, at) => books.write(who, books.when(who).rev, `write-${who}-${++n}`, p, false, at), give: (who, id, at) => m.give(who, id, books.read(who)?.page, at), bag: (who) => JSON.parse(books.read(who).page).mine.bag }; };
const carp = [{ k: 'carp', n: 2, cm: 41 }], gift = (id, ...l) => ({ gift: { id, l: l.map((k) => [k, 0]) } });
{ // ---- what is taken: the same here and in the game, and what is not goes home
  const g = readFileSync(new URL('../godot/hall.gd', import.meta.url), 'utf8'), l = (n) => [...g.match(new RegExp(`^const ${n} := (?:FIRST \\+ )?\\[(.*)\\]$`, 'm'))[1].matchAll(/"(\w+)"/g)].map((q) => q[1]);
  ok('one list in both', same([...l('FIRST'), ...l('TAKES')], TAKES) && l('FIRST').length === 24 && TAKES.length === 29 && new Set(TAKES).size === 29);
  const a = isle(); a.put('minjae', page('minjae', [], { gift: { id: 'gift-0031', l: [['goldfish', 9.4], ['pea', 0], ['olive_flounder', 44.1], ['whale', 900]] } }), 1100);
  ok('five more swim here, and what nobody asked for goes home', same(a.give('minjae', 'gift-0031', 1200), { got: ['goldfish', 'olive_flounder'] }) && same(Object.keys(a.m.state().shown), ['goldfish', 'olive_flounder']));
}
{ // ---- two come with a carp each
  const a = isle(), b = isle();
  ok('an empty one', same(a.m.state(), { shown: {}, takes: TAKES }));
  ok('not without a page', a.give('minjae', 'gift-0001', 1100).why === 'not on your page');
  a.put('minjae', page('minjae', carp), 1100); a.put('hohyeon', page('hohyeon', carp), 1100);
  ok('not while it is still in the bag', a.give('minjae', 'gift-0001', 1200).why === 'not on your page' && same(a.m.state().shown, {}));
  a.put('minjae', page('minjae', [{ k: 'carp', n: 1, cm: 41 }], gift('gift-0001', 'carp')), 1200); a.put('hohyeon', page('hohyeon', [{ k: 'carp', n: 1, cm: 41 }], gift('gift-0002', 'carp', 'shell')), 1200);
  ok('the first', same(a.give('minjae', 'gift-0001', 1300), { got: ['carp'] }));
  ok('the second hears that it goes home, and what of theirs stands', same(a.give('hohyeon', 'gift-0002', 1300), { got: ['shell'] }));
  ok('both see the same', same(a.m.state().shown, { carp: ['minjae'], shell: ['hohyeon'] }));
  ok('asked again: the same', same(a.give('minjae', 'gift-0001', 9000), { got: ['carp'] }) && same(a.give('hohyeon', 'gift-0002', 9000), { got: ['shell'] }) && same(Object.keys(a.m.state().shown), ['carp', 'shell']));
  a.put('minjae', page('minjae', [{ k: 'carp', n: 1, cm: 41 }]), 1400);
  ok('and after it is off their page', same(a.give('minjae', 'gift-0001', 9000), { got: ['carp'] }));
  ok('nobody asks with the name of another\'s', a.give('hohyeon', 'gift-0001', 9000).why === 'not on your page' && a.give('minjae', 'gift-0002', 9000).why === 'not on your page');
  ok('another island has its own', same(b.m.state().shown, {}));
  a.put('dowon', page('dowon', [], {}, { carp: 'dowon', goldfish: 'dowon' }), 1500); a.m.open(1600);
  ok('an old game\'s page changes nothing here', same(a.m.state().shown, { carp: ['minjae'], shell: ['hohyeon'] }));
  ok('nonsense', [undefined, 4, '', 'x', 'a b c d e f', {}].every((id) => a.give('minjae', id, 1).why === 'what?'));
  a.put('dowon', page('dowon', [], { gift: { id: 'gift-0009', l: [['__proto__', 0], 4, null, ['UP', 0], ['moon_shell', 0], ['a'.repeat(40), 0], ['apple', 0], ['apple', 0]] } }), 1700);
  ok('nor does nonsense on a page', same(a.give('dowon', 'gift-0009', 1800), { got: ['apple'] }));
  // ---- copies
  const text = dump(a.sql, 5), copy = JSON.parse(text), c = isle(false);
  ok('a copy is whole: ' + whole(copy), whole(copy) === ''); putBack(c.sql, copy); c.m.open(99999);
  ok('put back it is the same, opened again or not', dump(c.sql, 5) === text && same(c.give('minjae', 'gift-0001', 1), { got: ['carp'] }));
  ok('spoilt ones are turned away', [(o) => { o.shown[0].givers = 'nobody'; }, (o) => { o.shown[0].givers = 'minjae,dowon'; }, (o) => { o.shown[0].givers = 'dowon,minjae'; }, (o) => { o.shown[0].k = 'A'; }, (o) => { o.hall = []; }, (o) => { delete o.hall; }, (o) => { o.hall.push(o.hall[0]); }, (o) => { o.shown.push(o.shown[0]); }, (o) => { o.shown[0].at = 'x'; }, (o) => { o.shown[0].id = '?'; }].every((f) => { const o = JSON.parse(text); f(o); return whole(o) !== ''; }));
  const none = isle(), e = JSON.parse(dump(none.sql, 5)); ok('an empty one that was opened says so', whole(e) === '' && e.hall.length === 1 && !e.shown);
}
{ // ---- from everybody's own museum to one
  const a = isle(false);
  a.put('minjae', page('minjae', carp, {}, { carp: 'minjae', scallop: 'minjae' }), 10); a.put('hohyeon', page('hohyeon', carp, {}, { carp: 'hohyeon', moon_shell: 'hohyeon', scallop: 'minjae', odd: 'nobody', 'no good': 'minjae' }), 20);
  const old = JSON.parse(dump(a.sql, 5)); delete old.hall; delete old.shown;
  a.m.open(1000); const want = { carp: ['hohyeon', 'minjae'], moon_shell: ['hohyeon'], scallop: ['minjae'] };
  ok('laid together, and nobody is called the first where nobody knows: ' + JSON.stringify(a.m.state()), same(a.m.state().shown, want));
  ok('nobody\'s bag is touched', same(a.bag('minjae'), carp) && same(a.bag('hohyeon'), carp));
  const text = dump(a.sql, 5); a.m.open(2000); ok('once', dump(a.sql, 5) === text);
  const c = isle(false); ok('an older copy without one', whole(old) === ''); putBack(c.sql, old); c.m.open(3000); ok('is laid together when it is put back', same(c.m.state().shown, want));
  a.put('minjae', page('minjae', [{ k: 'carp', n: 1, cm: 41 }], gift('gift-0011', 'carp')), 1100); ok('what stood there from before is not asked for again', same(a.give('minjae', 'gift-0011', 1200), { got: [] }) && same(a.m.state().shown, want));
}
{ // ---- one friend's page is turned back
  const a = isle(), back = (w, rev) => a.books.turn(w, rev, 14_000_000, (p, at) => a.m.since(w, p, at));
  a.put('minjae', page('minjae', [...carp, { k: 'apple', n: 1, cm: 0 }]), 5_000_000); // 1
  a.put('minjae', page('minjae', [{ k: 'carp', n: 1, cm: 41 }], gift('gift-0021', 'carp', 'apple')), 9_000_000); // 2
  a.give('minjae', 'gift-0021', 9_000_100); a.put('minjae', page('minjae', [{ k: 'carp', n: 1, cm: 41 }]), 13_000_000); // 3
  ok('two older pages are kept', same(a.books.olds('minjae').map((o) => o.rev), [2, 1]));
  back('minjae', 1); ok('what stands in the museum is not in the bag again: ' + JSON.stringify(a.bag('minjae')), same(a.bag('minjae'), [{ k: 'carp', n: 1, cm: 41 }]));
  ok('and the museum is as it was', same(a.m.state().shown, { apple: ['minjae'], carp: ['minjae'] }));
  back('minjae', 2); ok('on the page where it was on its way it is so again', JSON.parse(a.books.read('minjae').page).mine.gift.id === 'gift-0021' && same(a.bag('minjae'), [{ k: 'carp', n: 1, cm: 41 }]) && same(a.give('minjae', 'gift-0021', 1).got.sort(), ['apple', 'carp']));
  back('minjae', 3); ok('and forward again nothing more is gone', same(a.bag('minjae'), [{ k: 'carp', n: 1, cm: 41 }]));
}
// ---- any order, over a line that loses half of it, with games switched off in between
let seed = 11; const rnd = (n) => (seed = (seed * 48271) % 2147483647) % n, WHO = ['dowon', 'minseo', 'chaerin', 'yuchan'], KINDS = ['carp', 'goldfish', 'conch'];
for (let g = 0; g < 300; g++) {
  const a = isle(); let t = 2000, n = 0; const folk = WHO.map((w) => ({ w, bag: Object.fromEntries(KINDS.map((k) => [k, 2])), gift: null, sent: '' }));
  const text = (f) => page(f.w, KINDS.filter((k) => f.bag[k]).map((k) => ({ k, n: f.bag[k], cm: 0 })), f.gift ? { gift: f.gift } : {});
  const act = (f) => { t += 10; const r = rnd(4);
    if (r === 0 && !f.gift) { const l = KINDS.filter((k) => f.bag[k] && !a.m.state().shown[k] | rnd(2) && f.bag[k]); if (l.length) { l.forEach((k) => f.bag[k]--); f.gift = { id: `gift-${g}-${f.w}-${++n}`, l: l.map((k) => [k, 0]) }; } }
    if (r === 1) a.put(f.w, text(f), t);
    if (r >= 2 && f.gift) { const lost = rnd(4); if (!lost) return; const q = a.give(f.w, f.gift.id, t); if (lost === 1 || q.why) return; for (const [k] of f.gift.l) if (!q.got.includes(k)) f.bag[k]++; f.gift = null; } };
  for (let i = 0; i < 120; i++) act(folk[rnd(4)]);
  for (const f of folk) for (let i = 0; i < 200 && f.gift; i++) { a.put(f.w, text(f), ++t); act(f); if (!f.gift) break; }
  for (const k of KINDS) { const left = folk.reduce((s, f) => s + f.bag[k] + (f.gift?.l.some((q) => q[0] === k) ? 1 : 0), 0), there = a.m.state().shown[k] ? 1 : 0; ok(`${g}: ${k} ${left} and ${there} of 8`, left + there === 8); }
}
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
