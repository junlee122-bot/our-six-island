// node --experimental-strip-types --no-warnings moshi-server/check_parcel.mjs : what goes from friend to friend goes once. The rules one by one; copies; and then friends who send,
// take, fetch back, swap, eat, sell, change their minds and lose their line in any order, on computers that go out and with older pages chosen over newer ones: at the end every
// bread and every 범 is somewhere, and only there.
import { DatabaseSync } from 'node:sqlite';
import { Books, TABLES, dump, putBack, whole } from './src/books.ts';
import { IDLE, MOST, EACH, Parcels } from './src/parcel.ts';

let bad = 0, asked = 0; const ok = (what, yes) => { asked++; if (!yes) { bad++; if (bad < 30) console.log('BAD', what); } }, same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const REST = 'CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));';
const nothing = () => { const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { if (!a.length && /;\s*CREATE/.test(q)) { db.exec(q); return { toArray: () => [] }; } const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } }; db.exec(REST); sql.exec(TABLES); return sql; };

/** An island with its books; `here` stand on it. */
const isle = () => {
  const sql = nothing(), books = new Books(sql), p = new Parcels(sql), here = new Set(['minjae', 'dowon', 'hohyeon']); let w = 0;
  const o = { sql, books, p, here, put: (who, mine, at = 1) => books.write(who, books.when(who).rev, `w-${++w}-write`, JSON.stringify({ who, v: 1, me: { who }, mine: { beom: 0, bag: [], ...mine }, museum: {} }), false, at),
    page: (who) => books.read(who)?.page, ask: (who, q, now = 1000) => p.do(who, q, { page: o.page, known: (x) => books.when(x).rev > 0, here: (x) => here.has(x) }, now) };
  for (const x of ['minjae', 'dowon', 'hohyeon']) o.put(x, {});
  return o;
};
const gift = (id, to, k, n, l = []) => ({ out: { id, t: 'gift', to, i: [k, n, l] } }), moved = (o, who) => o.p.after(who, 0).map((l) => [l.id, l.i, l.b]);
{ // ---- one envelope
  const a = isle();
  ok('not before it is out of the bag', a.ask('minjae', { op: 'send', id: 'gift-0001' }) === 'wait' && same(a.p.state('minjae'), { no: 0, in: [], out: [] }));
  a.put('minjae', gift('gift-0001', 'dowon', 'carp', 2, [41.2, 30]));
  ok('sent', a.ask('minjae', { op: 'send', id: 'gift-0001' }) === '' && a.p.state('dowon').in.length === 1 && same(a.p.state('dowon').in[0].i, ['carp', 2, [41.2, 30]]));
  ok('and again: once', a.ask('minjae', { op: 'send', id: 'gift-0001' }) === '' && a.p.state('dowon').in.length === 1 && same(moved(a, 'minjae'), [['gift-0001', [['carp', -2, [41.2, 30]]], 0]]));
  ok('nobody else sees it', same(a.p.state('hohyeon'), { no: 0, in: [], out: [] }));
  for (const op of ['take', 'refuse']) ok('nor can another ' + op, a.ask('hohyeon', { op, id: 'gift-0001' }) === 'not yours' && a.ask('minjae', { op, id: 'gift-0001' }) === 'not yours');
  ok('nor fetch it back', a.ask('dowon', { op: 'home', id: 'gift-0001' }) === 'not yours' && a.ask('hohyeon', { op: 'send', id: 'gift-0001' }) === 'not yours');
  ok('taken', a.ask('dowon', { op: 'take', id: 'gift-0001' }) === '' && same(moved(a, 'dowon'), [['gift-0001', [['carp', 2, [41.2, 30]]], 0]]));
  ok('and again, as another question: once', a.ask('dowon', { op: 'take', id: 'gift-0001' }, 9999) === '' && moved(a, 'dowon').length === 1);
  ok('too late to fetch it back, or to send it back', a.ask('minjae', { op: 'home', id: 'gift-0001' }) === 'taken' && a.ask('dowon', { op: 'refuse', id: 'gift-0001' }) === 'taken' && moved(a, 'minjae').length === 1);
  a.put('minjae', gift('gift-0002', 'dowon', 'apple', 1)); a.ask('minjae', { op: 'send', id: 'gift-0002' });
  ok('fetched back', a.ask('minjae', { op: 'home', id: 'gift-0002' }) === '' && a.ask('minjae', { op: 'home', id: 'gift-0002' }, 5000) === '' && moved(a, 'minjae').length === 3 && a.ask('dowon', { op: 'take', id: 'gift-0002' }) === 'gone back' && moved(a, 'dowon').length === 1);
  a.put('minjae', gift('gift-0003', 'dowon', 'apple', 1)); a.ask('minjae', { op: 'send', id: 'gift-0003' });
  ok('sent back with thanks', a.ask('dowon', { op: 'refuse', id: 'gift-0003' }) === '' && a.p.state('dowon').in.length === 0 && a.p.state('minjae').out[0].back === true && moved(a, 'minjae').length === 4);
  ok('and then it is there to be fetched', a.ask('dowon', { op: 'take', id: 'gift-0003' }) === 'gone back' && a.ask('minjae', { op: 'home', id: 'gift-0003' }) === '' && moved(a, 'minjae').length === 5 && a.p.state('minjae').out.length === 0);
  const nos = a.p.after('minjae', 0).map((l) => l.no); ok('lines go up', nos.every((n, i) => !i || n > nos[i - 1]) && same(a.p.after('minjae', nos[1]).map((l) => l.no), nos.slice(2)));
  // ---- what will not do
  for (const [why, o] of Object.entries({ 'not like this': [gift('gift-0010', 'minjae', 'apple', 1), gift('gift-0011', 'nobody', 'apple', 1), gift('gift-0012', 'dowon', 'apple', 0), gift('gift-0013', 'dowon', 'apple', 21), gift('gift-0014', 'dowon', 'apple', 1.5), gift('gift-0015', 'dowon', 'apple', -1), gift('gift-0016', 'dowon', '__proto__', 1), gift('gift-0017', 'dowon', 'carp', 2, [41]), gift('gift-0018', 'dowon', 'carp', 1, ['long'])], 'not here yet': [gift('gift-0019', 'yuchan', 'apple', 1)] })) for (const g of o) {
    a.put('minjae', g); const id = g.out.id, n = moved(a, 'minjae').length;
    ok(`${id}: ${why}`, a.ask('minjae', { op: 'send', id }) === why && moved(a, 'minjae').length === n);
    a.put('minjae', gift(id, 'dowon', 'apple', 1)); ok('and it stays so: a question long on its way cannot send what is back in the bag', a.ask('minjae', { op: 'send', id }) === why && moved(a, 'minjae').length === n && a.p.state('dowon').in.length === 0);
  }
  ok('nonsense', [undefined, 4, '', 'x', 'a b c d e f g', {}].every((id) => a.ask('minjae', { op: 'send', id }) === 'what?') && a.ask('minjae', { op: 'sing', id: 'gift-0001' }) === 'what?' && ['take', 'refuse', 'home'].every((op) => a.ask('minjae', { op, id: 'gift-none-1' }) === 'not yours'));
  for (let i = 0; i < EACH + 1; i++) { const id = `gift-01${i}0`; a.put('minjae', gift(id, 'dowon', 'apple', 1)); ok('so many to one', a.ask('minjae', { op: 'send', id }) === (i < EACH ? '' : 'enough for them')); }
  a.put('yuchan', {}); a.put('chaerin', {}); a.put('gangjae', {}); let n = EACH;
  for (const to of ['hohyeon', 'yuchan', 'chaerin', 'gangjae']) for (let i = 0; i < EACH; i++) { const id = `gift-${to}-${i}`; a.put('minjae', gift(id, to, 'apple', 1)); ok('so many in all', a.ask('minjae', { op: 'send', id }) === (n++ < MOST ? '' : 'too many')); }
}
const give = (...i) => ({ i: i.filter((q) => q[0] !== 'beom').map(([k, n]) => [k, n, []]), b: i.find((q) => q[0] === 'beom')?.[1] ?? 0 }), put = (a, who, rev, s, id = 'swap-0001') => a.put(who, { out: { id: `${id}.${rev}`, t: 'swap', ...s } });
{ // ---- hands for hands
  const a = isle(), S = { id: 'swap-0001' }, A = give(['apple', 3], ['bread_salt', 1]), B = give(['beom', 280]);
  ok('only with who is here', a.ask('minjae', { op: 'begin', ...S, to: 'yuchan' }) === 'not here' && a.ask('minjae', { op: 'begin', ...S, to: 'minjae' }) === 'not like this');
  ok('begun', a.ask('minjae', { op: 'begin', ...S, to: 'dowon' }) === '' && a.ask('minjae', { op: 'begin', ...S, to: 'dowon' }) === '' && a.p.state('dowon').swap.with === 'minjae' && a.p.state('hohyeon').swap === undefined);
  ok('one at a time', a.ask('hohyeon', { op: 'begin', id: 'swap-0002', to: 'dowon' }) === 'they are at one' && a.ask('dowon', { op: 'begin', id: 'swap-0003', to: 'hohyeon' }) === 'you are at one');
  ok('laid out', a.ask('minjae', { op: 'lay', ...S, rev: 1, give: A }) === '' && a.ask('dowon', { op: 'lay', ...S, rev: 2, give: B }) === '' && a.p.state('minjae').swap.rev === 3 && a.p.state('minjae').swap.theirs.b === 280 && a.p.state('dowon').swap.mine.b === 280);
  ok('a hand that was still at the old one', a.ask('minjae', { op: 'lay', ...S, rev: 2, give: A }) === 'changed');
  ok('only one of them pays', a.ask('minjae', { op: 'lay', ...S, rev: 3, give: give(['beom', 5]) }) === 'only one of you pays');
  for (const q of [give(['apple', 0]), give(['apple', 21]), give(['apple', 1], ['apple', 1]), give(['a', 1], ['b', 1], ['c', 1], ['d', 1]), give(['beom', -1]), give(['beom', 1.5]), null, 4, {}, { i: 'x', b: 0 }]) ok('not like this: ' + JSON.stringify(q), a.ask('minjae', { op: 'lay', ...S, rev: 3, give: q }) === 'not like this');
  ok('nobody else has a say', ['lay', 'yes'].every((op) => a.ask('hohyeon', { op, ...S, rev: 3, give: A }) === 'not yours'));
  ok('not before it is out of the bag', a.ask('minjae', { op: 'yes', ...S, rev: 3 }) === 'wait');
  put(a, 'minjae', 3, give(['apple', 2], ['bread_salt', 1])); ok('nor something else than was said', a.ask('minjae', { op: 'yes', ...S, rev: 3 }) === 'wait');
  put(a, 'minjae', 3, A); ok('yes', a.ask('minjae', { op: 'yes', ...S, rev: 3 }) === '' && same(a.p.state('dowon').swap.yes, ['minjae']) && moved(a, 'minjae').length === 0);
  ok('280 is made 200', a.ask('dowon', { op: 'lay', ...S, rev: 3, give: give(['beom', 200]) }) === '' && same(a.p.state('minjae').swap.yes, []) && a.p.state('minjae').swap.rev === 4);
  ok('and the yes of before counts for nothing, however late it comes', a.ask('minjae', { op: 'yes', ...S, rev: 3 }) === 'changed' && same(a.p.state('minjae').swap.yes, []) && a.ask('minjae', { op: 'yes', ...S, rev: 4 }) === 'wait');
  put(a, 'dowon', 4, give(['beom', 200])); ok('the other one first', a.ask('dowon', { op: 'yes', ...S, rev: 4 }) === '');
  ok('has second thoughts', a.ask('dowon', { op: 'no', ...S, rev: 4 }) === '' && a.p.state('dowon').swap.rev === 5 && a.ask('dowon', { op: 'yes', ...S, rev: 4 }) === 'changed');
  put(a, 'minjae', 5, A); put(a, 'dowon', 5, give(['beom', 200]));
  ok('both', a.ask('minjae', { op: 'yes', ...S, rev: 5 }) === '' && a.ask('dowon', { op: 'yes', ...S, rev: 5 }) === '');
  const done = [[['swap-0001.5', [['apple', -3, []], ['bread_salt', -1, []]], 200]], [['swap-0001.5', [['apple', 3, []], ['bread_salt', 1, []]], -200]]];
  ok('all of it at once', same([moved(a, 'minjae'), moved(a, 'dowon')], done) && a.p.state('minjae').swap === undefined);
  ok('asked again, or to stop: it is done, and once', a.ask('dowon', { op: 'yes', ...S, rev: 5 }, 7000) === '' && a.ask('minjae', { op: 'yes', ...S, rev: 5 }) === '' && a.ask('minjae', { op: 'no', ...S, rev: 5 }) === 'done' && a.ask('minjae', { op: 'leave', ...S, rev: 5 }) === 'done' && same([moved(a, 'minjae'), moved(a, 'dowon')], done));
  ok('and cannot be laid out anew', a.ask('minjae', { op: 'lay', ...S, rev: 5, give: A }) === 'shut' && a.ask('minjae', { op: 'begin', ...S, to: 'dowon' }) === '' && a.p.state('minjae').swap === undefined);
  // ---- the last moment
  const T = { id: 'swap-0009' }; a.ask('minjae', { op: 'begin', ...T, to: 'dowon' }); a.ask('minjae', { op: 'lay', ...T, rev: 1, give: give(['apple', 1]) });
  ok('nothing for nothing', a.ask('minjae', { op: 'yes', ...T, rev: 2 }) === 'nothing for nothing');
  a.ask('dowon', { op: 'lay', ...T, rev: 2, give: give(['carp', 1]) }); put(a, 'minjae', 3, give(['apple', 1]), 'swap-0009'); a.ask('minjae', { op: 'yes', ...T, rev: 3 });
  a.put('minjae', { bag: [{ k: 'apple', n: 1, cm: 0 }] }); put(a, 'dowon', 3, give(['carp', 1]), 'swap-0009'); // he has said yes, and then there is another page of his
  ok('what was laid by is gone from his page: neither side is touched', a.ask('dowon', { op: 'yes', ...T, rev: 3 }) === 'changed' && moved(a, 'dowon').length === 1 && moved(a, 'minjae').length === 1 && a.p.state('dowon').swap.rev === 4);
  ok('idle', same(a.p.quiet(1000 + IDLE), []) && same(a.p.quiet(1001 + IDLE), ['minjae', 'dowon']) && a.p.state('minjae').swap === undefined && a.ask('dowon', { op: 'yes', ...T, rev: 4 }) === 'shut' && a.ask('dowon', { op: 'no', ...T, rev: 3 }) === '');
  { const U = { id: 'swap-0012' }; a.ask('minjae', { op: 'begin', ...U, to: 'hohyeon' }); a.ask('minjae', { op: 'lay', ...U, rev: 1, give: give(['apple', 1]) }); a.ask('hohyeon', { op: 'lay', ...U, rev: 2, give: give(['carp', 1]) }); put(a, 'minjae', 3, give(['apple', 1]), 'swap-0012');
    for (const t of [1000, 60_000, 110_000]) a.ask('minjae', { op: 'yes', ...U, rev: 3 }, t);
    ok('a yes said again and again keeps nobody waiting any longer', same(a.p.quiet(1001 + IDLE), ['minjae', 'hohyeon'])); }
  { // ---- a copy in which the two sides do not add up is not put back
    const b = isle(), c = () => JSON.parse(dump(b.sql, 5)); b.put('minjae', gift('gift-0001', 'dowon', 'carp', 2, [41.2, 30])); b.ask('minjae', { op: 'send', id: 'gift-0001' }); b.ask('dowon', { op: 'take', id: 'gift-0001' });
    b.put('minjae', gift('gift-0002', 'dowon', 'apple', 3)); b.ask('minjae', { op: 'send', id: 'gift-0002' }); b.ask('minjae', { op: 'home', id: 'gift-0002' });
    b.ask('minjae', { op: 'begin', ...S, to: 'dowon' }); b.ask('minjae', { op: 'lay', ...S, rev: 1, give: A }); b.ask('dowon', { op: 'lay', ...S, rev: 2, give: B }); put(b, 'minjae', 3, A); put(b, 'dowon', 3, B); b.ask('minjae', { op: 'yes', ...S, rev: 3 }); b.ask('dowon', { op: 'yes', ...S, rev: 3 });
    ok('a good copy', whole(c()) === '' && c().lines.length === 6);
    const wry = { 'one fewer': (j) => { j.i[0][1] -= Math.sign(j.i[0][1]); if (j.i[0][2].length) j.i[0][2].pop(); }, 'another thing': (j) => { j.i[0][0] = 'mackerel'; }, 'the other way': (j) => { j.i[0][1] *= -1; }, '범 out of nowhere': (j) => { j.b += 7; } };
    for (const [what, f] of Object.entries(wry)) for (const i of c().lines.keys()) { const d = c(), j = JSON.parse(d.lines[i].j); f(j); d.lines[i].j = JSON.stringify(j); ok(`line ${i}, ${what}: ${whole(d)}`, /add up|fit/.test(whole(d))); }
    const d = c(), j = JSON.parse(d.lines[0].j); j.i[0][2][0] = 99; d.lines[0].j = JSON.stringify(j); ok('a longer fish', /add up/.test(whole(d))); }
  a.ask('hohyeon', { op: 'begin', id: 'swap-0010', to: 'dowon' }); ok('gone', same(a.p.quiet(1000, 'minjae'), []) && same(a.p.quiet(1000, 'dowon'), ['hohyeon', 'dowon']) && a.ask('dowon', { op: 'begin', id: 'swap-0011', to: 'hohyeon' }) === '');
  ok('left', a.ask('hohyeon', { op: 'leave', id: 'swap-0011', rev: 1 }) === '' && a.p.state('dowon').swap === undefined && a.ask('hohyeon', { op: 'no', id: 'swap-none', rev: 1 }) === '');
  // ---- copies
  a.put('minjae', gift('gift-0030', 'dowon', 'apple', 1)); a.ask('minjae', { op: 'send', id: 'gift-0030' }); a.ask('minjae', { op: 'begin', id: 'swap-0012', to: 'dowon' });
  a.put('minjae', gift('gift-0031', 'dowon', 'apple', 1)); a.ask('minjae', { op: 'send', id: 'gift-0031' }); a.ask('minjae', { op: 'home', id: 'gift-0031' }); a.put('minjae', gift('gift-0032', 'nobody', 'apple', 1)); a.ask('minjae', { op: 'send', id: 'gift-0032' });
  const text = dump(a.sql, 5), copy = JSON.parse(text), c = isle(); ok('a copy is whole: ' + whole(copy), whole(copy) === ''); putBack(c.sql, copy);
  ok('put back it is the same, but that nobody stands before anybody', dump(c.sql, 5) === text && c.p.state('minjae').swap === undefined && c.p.state('dowon').in.length === 1 && c.ask('dowon', { op: 'take', id: 'gift-0030' }) === '' && c.ask('dowon', { op: 'take', id: 'gift-0030' }) === '' && moved(c, 'dowon').length === 2);
  ok('and what was settled stays settled', c.ask('minjae', { op: 'yes', ...S, rev: 5 }) === '' && moved(c, 'minjae').length === moved(a, 'minjae').length);
  for (const [what, f] of Object.entries({ 'a line twice': (o) => o.lines.push({ ...o.lines[0], no: 999999 }), 'a line of nobody': (o) => { o.lines[0].who = 'nobody'; }, 'a taken one without a line': (o) => { o.parcels[0].state = 'taken'; }, 'one that never left a bag': (o) => { o.lines = o.lines.filter((l) => l.id !== 'gift-0030'); }, 'a half swap': (o) => { o.lines = o.lines.filter((l) => !(l.who === 'dowon' && l.id === 'swap-0001.5')); }, 'nonsense in a line': (o) => { o.lines[0].j = '{"i":[["apple","1"]],"b":0}'; }, 'more than all the money': (o) => { o.lines[0].j = '{"i":[],"b":1e300}'; }, 'an odd state': (o) => { o.parcels[0].state = 'x'; } })) { const o = JSON.parse(text); f(o); ok('turned away: ' + what, whole(o) !== ''); }
  const old = JSON.parse(text); delete old.lines; delete old.parcels; delete old.swaps; ok('a copy from before there was any', whole(old) === ''); ok('an island without one says nothing of it', !('parcels' in JSON.parse(dump(isle().sql, 5))));
}

// ---- three friends as the game does it, over a line that loses questions and answers, on computers that go out, with an old page chosen now and then
{
  const KINDS = ['apple', 'carp', 'bread_salt'], W = ['minjae', 'dowon', 'hohyeon'];
  const count = (m, k) => m.bag[k] ?? 0, copy = (o) => JSON.parse(JSON.stringify(o));
  let games = 0, sent = 0, swapped = 0, turned = 0, fetched = 0;
  for (let seed = 1; seed <= 400; seed++) {
    let x = seed * 7919; const rnd = (n) => { x = (x + 0x6d2b79f5) | 0; let t = Math.imul(x ^ (x >>> 15), 1 | x); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return Math.floor((((t ^ (t >>> 14)) >>> 0) / 4294967296) * n); };
    const a = isle(); let clock = 1_000_000; const born = { beom: 0 }, spent = { beom: 0 }; for (const k of KINDS) { born[k] = 0; spent[k] = 0; }
    /** Each has a page on the computer (what is written there), and the one that runs in the game. */
    const g = Object.fromEntries(W.map((who) => { const m = { beom: 500, bag: { apple: 4, carp: 2, bread_salt: 3 }, tab: 0 }; born.beom += 500; for (const k of KINDS) born[k] += m.bag[k]; return [who, { who, m, dirty: true, late: [] }]; }));
    const save = (q) => { q.dirty = true; }, flush = (q) => { if (rnd(6) === 0) return false; a.books.write(q.who, a.books.when(q.who).rev, `w-${seed}-${clock}-${rnd(1e9)}`, JSON.stringify({ who: q.who, v: 1, me: { who: q.who }, mine: { ...q.m, beom: q.m.beom, bag: [], sack: q.m.bag }, museum: {} }), false, clock); q.dirty = false; return true; };
    /** The lines after the tab, each once (godot/parcel.gd does the same). */
    const apply = (q, lines) => { for (const l of lines) { if (l.no <= q.m.tab) continue; const mine = q.m.out?.id === l.id; for (const [k, n] of l.i) { if (n < 0 && mine) continue; q.m.bag[k] = count(q.m, k) + n; } q.m.beom += mine && l.b < 0 ? 0 : l.b; if (mine) { if (l.b > 0 === false && q.m.out.b === undefined) { /* an envelope */ } delete q.m.out; } q.m.tab = l.no; } save(q); };
    const ask = (q, body, then) => { const lost = rnd(5); if (lost === 0) { q.late.push(body); return; } const why = a.ask(q.who, body, clock); if (lost === 1) return; const lines = a.p.after(q.who, q.m.tab); apply(q, lines); then?.(why); };
    const back = (q) => { const o = q.m.out; if (!o) return; for (const [k, n] of o.t === 'gift' ? [o.i] : o.i) q.m.bag[k] = count(q.m, k) + n; q.m.beom += o.b ?? 0; delete q.m.out; save(q); };
    const settle = (q) => { const o = q.m.out; if (!o || !flush(q)) return; if (o.t === 'gift') ask(q, { op: 'send', id: o.id }, (why) => { if (why && why !== 'wait' && q.m.out?.id === o.id) back(q); });
      else { const [id, rev] = o.id.split('.'), s = a.p.state(q.who).swap; if (s?.id === id && s.rev === Number(rev) && rnd(4)) ask(q, { op: 'yes', id, rev: Number(rev) }, (why) => { if (why && why !== 'wait' && q.m.out?.id === o.id) ask(q, { op: 'no', id, rev: Number(rev) }, (w) => { if (!w && q.m.out?.id === o.id) back(q); }); }); else ask(q, { op: 'no', id, rev: Number(rev) }, (w) => { if (!w && q.m.out?.id === o.id) back(q); }); } };
    for (let step = 0; step < 120; step++) {
      clock += rnd(20_000); const q = g[W[rnd(3)]], m = q.m, do_ = a.p.state(q.who).swap && rnd(3) ? 7 + rnd(7) : rnd(12), k = KINDS[rnd(3)], other = W.filter((w) => w !== q.who)[rnd(2)], st = a.p.state(q.who);
      if (q.late.length && rnd(3) === 0) a.ask(q.who, q.late.splice(rnd(q.late.length), 1)[0], clock); // a question that was long on its way
      if (do_ === 0 && count(m, k)) { m.bag[k]--; spent[k]++; save(q); } // eaten
      else if (do_ === 1 && count(m, k)) { m.bag[k]--; spent[k]++; m.beom += 50; born.beom += 50; save(q); } // sold
      else if (do_ === 2) { m.bag[k] = count(m, k) + 1; born[k]++; save(q); } // found
      else if (do_ === 3 && !m.out && count(m, k)) { const n = 1 + rnd(count(m, k)); m.bag[k] -= n; m.out = { id: `gift-${seed}-${step}-x`, t: 'gift', to: other, i: [k, n, []] }; save(q); sent++; settle(q); }
      else if (do_ === 4 && st.in.length) ask(q, { op: rnd(4) ? 'take' : 'refuse', id: st.in[rnd(st.in.length)].id });
      else if (do_ === 5 && st.out.length) { fetched++; ask(q, { op: 'home', id: st.out[rnd(st.out.length)].id }); }
      else if (do_ === 6 && !st.swap) ask(q, { op: 'begin', id: `swap-${seed}-${step}-x`, to: other });
      else if ((do_ === 7 || do_ === 8) && st.swap && !m.out && (!(st.swap.mine.b || st.swap.mine.i.length) || rnd(5) === 0)) { const s = st.swap, pays = !s.theirs.b && rnd(2) && m.beom > 10; ask(q, { op: 'lay', id: s.id, rev: s.rev - (rnd(9) === 0), give: { i: pays || !count(m, k) ? [] : [[k, 1 + rnd(count(m, k)), []]], b: pays ? 1 + rnd(m.beom) : 0 } }); }
      else if (do_ >= 9 && st.swap && !m.out) { const s = st.swap; if (s.mine.i.every(([x_, n]) => count(m, x_) >= n) && m.beom >= s.mine.b && (s.mine.i.length || s.mine.b)) { for (const [x_, n] of s.mine.i) m.bag[x_] -= n; m.beom -= s.mine.b; m.out = { id: `${s.id}.${s.rev}`, t: 'swap', ...copy(s.mine) }; save(q); settle(q); } }
      else if (m.out) settle(q);
      if (rnd(60) === 0) { clock += IDLE + 1; a.p.quiet(clock); }
      if (rnd(80) === 0) a.p.quiet(clock, q.who);
    }
    // everybody comes to rest: the questions that were under way arrive, and each settles what is out
    for (const q of Object.values(g)) for (const b of q.late.splice(0)) a.ask(q.who, b, clock);
    for (let i = 0; i < 60; i++) for (const q of Object.values(g)) { if (q.m.out) settle(q); ask(q, { op: 'look' }); }
    games++;
    const waiting = W.flatMap((w) => a.p.state(w).in.map((p) => p.i)).concat(W.flatMap((w) => a.p.state(w).out.filter((p) => p.back).map((p) => p.i)));
    ok(`${seed}: nothing is left between`, W.every((w) => !g[w].m.out && g[w].m.tab === a.p.last(w)));
    for (const k of KINDS) { const there = W.reduce((s, w) => s + count(g[w].m, k), 0) + waiting.filter((i) => i[0] === k).reduce((s, i) => s + i[1], 0); ok(`${seed}: ${k} ${there}, and there were ${born[k] - spent[k]}`, there === born[k] - spent[k] && W.every((w) => count(g[w].m, k) >= 0)); }
    const money = W.reduce((s, w) => s + g[w].m.beom, 0); ok(`${seed}: ${money} 범, and there were ${born.beom}`, money === born.beom && W.every((w) => g[w].m.beom >= 0));
    swapped += a.sql.exec("SELECT COUNT(*) AS n FROM swaps WHERE state = 'done'").one().n;
    const d = JSON.parse(dump(a.sql, 5)); ok(`${seed}: a copy of it is whole: ${whole(d)}`, whole(d) === '');
    // ---- an older page of one of them, chosen over the newest or turned back to: as if nothing had been done but what lies in the lines
    const w = W[seed % 3], before = copy(g[w].m), older = { beom: 500, bag: { apple: 40, carp: 20, bread_salt: 30 }, tab: 0 }, q = { who: w, m: older, late: [] }; apply(q, a.p.after(w, 0)); const once = copy(q.m); apply(q, a.p.after(w, 0)); turned++;
    const net = a.p.after(w, 0).reduce((s, l) => { for (const [k, n] of l.i) s[k] = (s[k] ?? 0) + n; s.beom += l.b; return s; }, { beom: 0 });
    ok(`${seed}: an older page is brought up to date, and once`, same(once, q.m) && q.m.tab === before.tab && KINDS.every((k) => q.m.bag[k] === older.bag[k] && q.m.bag[k] === { apple: 40, carp: 20, bread_salt: 30 }[k] + (net[k] ?? 0)) && q.m.beom === 500 + net.beom);
  }
  console.log(`${games} islands: ${sent} envelopes, ${fetched} fetched back, ${swapped} swaps settled, ${turned} older pages`);
  ok('enough happened', sent > 1000 && swapped > 100);
}
console.log(`asked ${asked} problems ${bad}`); process.exit(bad ? 1 : 0);
