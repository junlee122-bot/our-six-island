// node moshi-server/check.mjs [--slow] : the island's server, whole, on this computer
// Nothing outside is touched. With --slow it also waits out a computer that was switched off (a minute).
import { spawn } from 'node:child_process';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import WebSocket from 'ws';
import { FRIENDS, VERSION, as_, hear, tidy } from './src/words.ts';
import { failed, health, keep, nights, prune, vouch } from './src/copies.ts';
import { DatabaseSync } from 'node:sqlite';
import { TABLES, dump, putBack, whole } from './src/books.ts';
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

// ---- the nights' copies, in a box made of nothing
{
  const DAY = 86_400_000, HOUR_ = 3_600_000, t0 = Date.UTC(2026, 0, 1, 20, 20), box = (o = {}) => { const m = new Map(); let now = t0; return { m, at: (t) => { now = t; }, put: async (k, v, q) => { if (o.full || o.put?.(k)) throw new Error('full'); m.set(k, { key: k, v: o.spoils ? v.slice(1) : v, size: v.length, uploaded: new Date(now), customMetadata: q.customMetadata }); }, get: async (k) => { if (o.get?.(k)) throw new Error('no answer'); const q = m.get(k); return q ? { ...q, text: async () => { if (o.text?.(k)) throw new Error('cut short'); return q.v; }, json: async () => JSON.parse(q.v) } : null; }, head: async (k) => m.get(k) ?? null, delete: async (l) => { if (o.stuck) throw new Error('not now'); for (const k of [l].flat()) m.delete(k); }, list: async ({ prefix, cursor = '0' }) => { const l = [...m.keys()].filter((k) => k.startsWith(prefix)).sort(), n = Number(cursor); return { objects: l.slice(n, n + 25).map((k) => m.get(k)), truncated: n + 25 < l.length, cursor: String(n + 25) }; } }; };
  const isle = (n) => JSON.stringify({ moshi: 1, at: 1, invites: [], keys: [], olds: [], days: [], writes: [], books: FRIENDS.slice(0, n).map((who) => ({ who, rev: 1, at: 1, id: 'x', page: JSON.stringify({ who, v: 1, mine: { beom: 5 } }) })) }), name = (t) => `nightly/${new Date(t + 9 * 3600_000).toISOString().slice(0, 10)}`;
  const b = box(); await keep(b, 'by-hand/2025-01-01T000000', isle(9)); let t = t0;
  for (let i = 0; i < 95; i++, t += DAY) { b.at(t); await keep(b, name(t), isle(9)); await prune(b, t); }
  const h = await health(b, t - DAY + 3600_000); ok(`ninety-five nights: two months are kept, ${h.count}`, h.count === 61 && h.wrong === '' && h.books === 9 && h.last.startsWith(name(t - DAY)));
  ok('a night was missed: late', (await health(b, t + 3 * 3600_000)).wrong === 'late');
  await prune(b, t + 400 * DAY); ok('whatever happens the newest thirty stay, and what was made by hand', (await nights(b)).length === 30 && [...b.m.keys()].some((k) => k.startsWith('by-hand/2025-01-01T000000')));
  b.at(t); await keep(b, name(t), isle(8)); ok('fewer friends than the night before', (await health(b, t)).wrong === 'fewer');
  const fails = async (o, s) => { try { await keep(box(o), 'nightly/2026-01-01', s); return false; } catch { return true; } };
  ok('a full box, a spoilt copy and half an island are no copies', await fails({ full: true }, isle(1)) && await fails({ spoils: true }, isle(1)) && await fails({}, '{"moshi":1}'));
  // the copy is there but was never read to its end: by an error of any kind, tidied away or not, it does not count and touches nothing that does
  const says = { get: (k) => k.startsWith('nightly/'), text: (k) => k.startsWith('nightly/'), put: (k) => k.startsWith('proved/'), spoils: true };
  for (const [k, v] of Object.entries(says)) for (const stuck of [false, true]) {
    const o = {}, s = box(o); s.at(t0); const first = (await keep(s, name(t0), isle(9))).name; Object.assign(o, { [k]: v, stuck });
    let threw = 0; for (const [at_, n] of [[t0 + 3600_000, name(t0)], [t0 + DAY, name(t0 + DAY)]]) { s.at(at_); try { await keep(s, n, isle(7)); } catch { threw++; } }
    delete o[k]; const l = await nights(s), h1 = await health(s, t0 + 2 * 3600_000), good = JSON.parse(s.m.get(first).v).books.length;
    ok(`half a copy is none (${k}${stuck ? ', and it cannot be thrown out' : ''}): ${l.length}`, threw === 2 && l.length === 1 && good === 9 && h1.last === first && h1.books === 9 && h1.wrong === '');
    await failed(s, t0 + DAY, 'no answer'); const h2 = await health(s, t0 + DAY + 60_000); ok('and the owner sees the last good one and what went wrong', h2.wrong === 'failed' && h2.books === 9 && h2.failed.why === 'no answer');
    delete o.stuck; s.at(t0 + 2 * DAY); await keep(s, name(t0 + 2 * DAY), isle(9)); ok('the next good night puts it right', (await health(s, t0 + 2 * DAY + 60_000)).wrong === '' && (await nights(s)).length === 2);
    const n0 = s.m.size; await prune(s, t0 + 90 * DAY); ok('and nothing is thrown out that nobody has looked through', s.m.size === n0);
  }
  // two at once, each step of the one between the steps of the other: whatever was called good is there afterwards and is its own
  for (let turn = 0; turn < 40; turn++) {
    let seed = turn * 7919 + 1; const slowly = () => nap((seed = (seed * 1103515245 + 12345) & 0x7fffffff) % 4), o = turn % 4 ? {} : { text: (k) => k.startsWith('nightly/') && (seed & 3) === 0 }, m = box(o), s = { ...m };
    for (const k of ['put', 'get', 'head', 'delete', 'list']) s[k] = async (...a) => { await slowly(); const r = await m[k](...a); await slowly(); return r; };
    m.at(t0); const r = await Promise.allSettled([7, 9, 8].map(async (n) => ({ n, c: await keep(s, name(t0), isle(n)) }))), good = r.filter((q) => q.status === 'fulfilled').map((q) => q.value); o.text = undefined;
    if (!(good.every(({ n, c }) => m.m.get(c.name)?.v === isle(n) && m.m.has('proved/' + c.name)) && new Set(good.map((q) => q.c.name)).size === good.length && (await health(m, t0)).count === good.length)) { ok(`three at once, turn ${turn}`, false); break; }
    if (turn === 39) ok('three at once in one night, forty different ways: each good one stays its own', true);
  }
  { // what older islands left: without any mark, with a mark and no slip, broken off half way, spoilt later, not an island at all
    const { createHash } = await import('node:crypto'), sha = (x) => createHash('sha256').update(x).digest('hex'), s = box(), lay = (d, v, meta = {}) => { s.at(t0 + d * DAY); return s.put(`${name(t0 + d * DAY)}.json`, v, { customMetadata: meta }); }, n = (d) => `${name(t0 + d * DAY)}.json`;
    await lay(0, isle(7)); await lay(1, isle(7), { books: '7', olds: '0', sha: sha(isle(7)) }); await lay(2, isle(9).slice(0, 80), { books: '9', olds: '0', sha: sha(isle(9)) }); await lay(3, isle(8), { books: '9', olds: '0', sha: sha(isle(9)) }); await lay(4, '{"moshi":1}');
    const before = new Map([...s.m].map(([k, q]) => [k, q.v])), h0 = await health(s, t0 + 5 * DAY); ok('not looked through yet: told so, and not counted', h0.wrong === 'unsure' && h0.unsure === 5 && h0.count === 0);
    s.at(t0 + 100 * DAY); await keep(s, name(t0 + 100 * DAY), isle(9)); await prune(s, t0 + 100 * DAY + 1); ok('a hundred days later not one of them is thrown out unseen', [0, 1, 2, 3, 4].every((d) => s.m.has(n(d))));
    const v = await vouch(s, t0 + 101 * DAY, 3), w = await vouch(s, t0 + 101 * DAY); ok(`the whole ones are found: ${v.good.concat(w.good)}`, [...new Set(v.good.concat(w.good))].sort().join() === [n(0), n(1)].join() && v.left === 2);
    ok('and the others named, with why', w.doubtful.map((q) => q.why).join() === 'no invites,not what was written,breaks off');
    const h1 = await health(s, t0 + 100 * DAY + HOUR_); ok('now they count', h1.count === 3 && h1.unsure === 0 && h1.broken === 3 && h1.shape === 1 && h1.wrong === ''); ok('and not a letter in them has changed', [...before].every(([k, q]) => s.m.get(k).v === q));
    await prune(s, t0 + 200 * DAY); ok('old, but fewer than thirty nights: all stay', [0, 1, 2, 3, 4].every((d) => s.m.has(n(d)))); ok('looked through twice changes nothing', (await vouch(s, t0 + 101 * DAY)).good.length === 0);
    for (let d = 101; d < 140; d++) { s.at(t0 + d * DAY); await keep(s, name(t0 + d * DAY), isle(9)); await keep(s, name(t0 + d * DAY), isle(9)); } await prune(s, t0 + 200 * DAY); const l = await nights(s);
    ok(`with enough newer nights the old proved ones go, the doubtful stay: ${l.length}`, !s.m.has(n(0)) && !s.m.has(n(1)) && !s.m.has('proved/' + n(1)) && [2, 3, 4].every((d) => s.m.has(n(d))) && new Set(l.map((q) => q.name.slice(8, 18))).size === 30 && l.length === 60);
  }
  { // twenty that are no good, the newest, and one good one behind them; and once they have been looked at, their turn comes round again
    const s = box(), lay = (d, v) => { s.at(t0 + d * DAY); return s.put(`${name(t0 + d * DAY)}.json`, v, {}); }, late = t0 + 40 * DAY; for (let d = 1; d <= 45; d++) await lay(d % 45, d === 45 ? isle(9) : '{"moshi":1');
    const v = []; for (let i = 0; i < 4; i++) v.push(await vouch(s, late + i * DAY + 10 * DAY)); ok(`the good one behind the bad ones is reached: ${v.map((q) => [q.good.length, q.doubtful.length, q.left])}`, v[2].good.length === 1 && v.map((q) => q.left).join() === '25,5,0,0');
    const all = new Set(v.flatMap((q) => q.doubtful.map((o) => o.name))); ok(`nobody is passed over: ${all.size}`, all.size === 44); const [mended] = v[0].doubtful; s.m.get(mended.name).v = isle(9); s.m.get(mended.name).size = isle(9).length; let again = 0; for (let i = 0; i < 3; i++) again += (await vouch(s, late + (20 + i) * DAY)).good.length; ok('one that could not be read then and can now is found later', again === 1 && !s.m.has('doubt/' + mended.name));
  }
  { // slips that say nothing, half, or something of another copy
    const { createHash } = await import('node:crypto'), sha = (x) => createHash('sha256').update(x).digest('hex'), v = isle(7).slice(0, 90), right = { form: '2', sha: sha(v), size: String(v.length), books: '7' };
    for (const [what, meta] of [['empty', {}], ['none', undefined], ['no sum', { ...right, sha: '' }], ['no size', { ...right, size: '' }], ['another size', { ...right, size: '91' }], ['nobody in it', { ...right, books: '' }], ['less than nobody', { ...right, books: '-1' }], ['older', { ...right, form: '1' }], ['words for a number', { ...right, size: 'ninety' }]]) {
      const s = box(), k = name(t0) + '.json'; await s.put(k, v, {}); await s.put('proved/' + k, '{}', { customMetadata: meta }); const h0 = await health(s, t0 + DAY), w = await vouch(s, t0 + DAY);
      for (let d = 60; d < 95; d++) { s.at(t0 + d * DAY); await keep(s, name(t0 + d * DAY), isle(9)); } await prune(s, t0 + 300 * DAY); ok(`a slip that is ${what}: does not count, is looked at, and the copy stays`, h0.count === 0 && w.doubtful.length === 1 && s.m.has(k));
    }
    const s = box(), k = name(t0) + '.json'; await s.put(k, v, {}); await s.put('proved/' + k, '{}', { customMetadata: { ...right, sha: sha('something else') } }); for (let d = 60; d < 95; d++) { s.at(t0 + d * DAY); await keep(s, name(t0 + d * DAY), isle(9)); }
    await prune(s, t0 + 300 * DAY); ok('a slip that looks right and is not: found out before anything is thrown away', s.m.has(k) && !s.m.has('proved/' + k) && s.m.has('doubt/' + k)); ok('the newest thirty are there whatever happens', (await nights(s)).length === 30);
  }
  // once it had a slip and now it says something else, of the same length and as whole as before: neither the next night nor the tenth takes it for good, or throws it out
  for (const sha_ of [false, true]) {
    const o = {}, s = box(o), v = isle(2), w = v.replace('beom\\":5', 'beom\\":6'); s.at(t0); let k = name(t0) + '.json'; if (sha_) k = (await keep(s, name(t0), v)).name; else { await s.put(k, v, {}); await vouch(s, t0 + 2 * DAY); } const kind = sha_ ? 'with a mark' : 'without one';
    for (let d = 70; d <= 100; d++) { s.at(t0 + d * DAY); await keep(s, name(t0 + d * DAY), isle(9)); } s.m.get(k).v = w; ok(`changed, ${kind}: it had its slip`, v !== w && v.length === w.length && s.m.has('proved/' + k));
    o.put = (q) => q.startsWith('doubt/'); await prune(s, t0 + 101 * DAY); ok('nobody could note it down: it is still there, and so is its slip', s.m.get(k)?.v === w && s.m.has('proved/' + k)); delete o.put;
    let fine = true; for (let d = 101; d < 111; d++) { s.at(t0 + d * DAY); if (d > 101) await keep(s, name(t0 + d * DAY), isle(9)); if (d === 104) o.text = (q) => q === k; const r = await vouch(s, t0 + d * DAY); delete o.text; await prune(s, t0 + d * DAY); const h = await health(s, t0 + d * DAY + HOUR_); fine &&= !r.good.includes(k) && s.m.get(k)?.v === w && !(await nights(s)).some((q) => q.name === k) && h.broken === 1 && h.wrong === '' && h.count > 30; }
    ok(`ten nights, ${kind}: it stays, does not count, and the new ones go on`, fine);
    s.m.get(k).v = v; const back = await vouch(s, t0 + 111 * DAY); ok('and when it says again what its slip said, it counts again', back.good.includes(k) && (await nights(s)).some((q) => q.name === k) && !s.m.has('doubt/' + k));
  }
  { // the same, noted by a server from before there was a `held`: the reason alone is enough
    const s = box(), k = name(t0) + '.json'; s.at(t0); await s.put(k, isle(2), {}); await s.put('doubt/' + k, '{}', { customMetadata: { at: String(t0 + DAY), why: 'not what its slip says' } }); const r = await vouch(s, t0 + 9 * DAY); ok('an older note is kept to as well', r.good.length === 0 && s.m.has(k) && (await vouch(s, t0 + 10 * DAY)).good.length === 0);
    const q = name(t0 + DAY) + '.json'; await s.put(q, isle(2), {}); await s.put('doubt/' + q, '{}', { customMetadata: { at: String(t0 + DAY), why: 'could not be read' } }); ok('one that only could not be read is tried again', (await vouch(s, t0 + 11 * DAY)).good.join() === q);
  }
  { // nine yesterday, eight this morning, and eight again: still told
    const s = box(); s.at(t0); await keep(s, name(t0), isle(9)); const w = []; for (const n of [8, 8, 9]) { s.at(t0 + DAY + w.length * 60_000); await keep(s, name(t0 + DAY), isle(n)); w.push((await health(s, t0 + DAY + HOUR_)).wrong); } ok(`fewer than the day before, tried again: ${w}`, w.join() === 'fewer,fewer,');
    const o = box(); for (const n of [9, 8]) { o.at(t0 + (9 - n) * 60_000); await keep(o, name(t0), isle(n)); } ok('fewer than this morning', (await health(o, t0 + HOUR_)).wrong === 'fewer');
  }
  { // whatever is said to be whole can be put back, and comes out again letter for letter; whatever cannot be put back is never said to be whole
    const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } };
    db.exec(TABLES); db.exec('CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));');
    const page = (who, beom) => JSON.stringify({ who, v: 1, mine: { beom } }), full = () => ({ moshi: 1, at: 7, invites: [{ code: 'a', who: 'dowon', until: 9 }, { code: 'b', who: 'dowon', until: 9 }], keys: [{ key: 'k', who: 'dowon', made: 1, seen: 2 }, { key: 'l', who: 'minseo', made: 1, seen: 2 }], books: FRIENDS.map((who, i) => ({ who, rev: 3 + i, at: 5, id: 'w' + i, page: page(who, i) })), olds: [1, 2].flatMap((rev) => ['dowon', 'minseo'].map((who) => ({ who, rev, at: rev, page: page(who, 1) }))), days: [{ day: '2026-01-01', k: 'in', n: 3 }, { day: '2026-01-02', k: 'in', n: 3 }], writes: [{ id: 'w1', who: 'dowon', rev: 1 }, { id: 'w2', who: 'dowon', rev: 2 }] });
    const same = (a, b) => Object.keys(full()).filter((t) => Array.isArray(a[t])).every((t) => JSON.stringify(a[t].map((r) => JSON.stringify(Object.entries(r).sort())).sort()) === JSON.stringify(b[t].map((r) => JSON.stringify(Object.entries(r).sort())).sort()));
    const tried = (d) => { db.exec('BEGIN'); try { putBack(sql, d); return same(JSON.parse(dump(sql, 7)), d); } catch { return false; } finally { db.exec('ROLLBACK'); } };
    ok('a full copy is whole and comes back the same', whole(full()) === '' && tried(full()));
    let lost = 0, held = 0, turned = 0, seed = 5; const r = (n) => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) % n, junk = [null, undefined, 1.5, NaN, '', '9', 'dowon', -1, 0, 2 ** 60, [], {}, true, 'a\0b'];
    for (let i = 0; i < 4000; i++) { const d = full(), ts = Object.keys(d).filter((t) => Array.isArray(d[t])), t = ts[r(ts.length)], l = d[t], row = l[r(l.length)], c = Object.keys(row)[r(Object.keys(row).length)]; [() => l.push({ ...row }), () => { row[c] = junk[r(junk.length)]; }, () => { delete row[c]; }, () => { row[c] = l[r(l.length)][c]; }, () => l.splice(r(l.length), 1), () => { delete d[t]; }, () => { d[t] = junk[r(junk.length)]; }][r(7)](); const said = whole(d) === ''; let text; try { text = JSON.parse(JSON.stringify(d)); } catch { continue; } if (said && !tried(text)) lost++; else if (said) held++; else turned++; }
    ok(`four thousand spoilt copies: ${held} can be put back and are the same, ${turned} are turned away, ${lost} would have broken`, lost === 0 && held > 300 && turned > 1500); ok('what a newer island kept is not lost without a word', whole({ ...full(), pairs: [] }).startsWith('a newer')); db.close();
  }
  ok('without a box the owner is told', (await health(undefined, 0)).wrong === 'no bucket');
}

// ---- the server
let log = ''; const extra = [];
const serve = (p, d) => { const c = spawn('node_modules/.bin/wrangler', ['dev', '--config', 'moshi-server/wrangler.jsonc', '--port', String(p), '--ip', '127.0.0.1', '--inspector-port', String(p + 400), '--persist-to', d, '--var', `OWNER_KEY:${OWNER}`, '--show-interactive-dev-session=false', '--test-scheduled'], { detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: 'false', CI: '1' } }); c.stdout.on('data', (x) => (log += x)); c.stderr.on('data', (x) => (log += x)); return c; };
const up = async (a) => { for (let i = 0; i < 60; i++) { try { await fetch(a + '/hello'); return; } catch { await nap(500); } } };
const child = serve(port, dir);
const end = () => { for (const c of [child, ...extra.map((e) => e[0])]) try { process.kill(-c.pid, 'SIGKILL'); } catch { /* gone */ } };
for (const s of ['SIGTERM', 'SIGINT', 'exit']) process.on(s, () => { end(); if (s !== 'exit') process.exit(1); });
const stop = async () => { end(); await nap(300); for (const d of [dir, ...extra.map((e) => e[1])]) await rm(d, { recursive: true, force: true }); };
// The practice stand (wrangler dev), not the island, now and then answers a PUT with a bare 503, "please try again". The game asks again word for word; so does this.
const sent = async (f) => { for (let i = 0; ; i++) { const r = await f(); if (i > 3 || r.status !== 503 || r.error) return r; await nap(300); } };
const call = async (path, { key, body, method, headers } = {}, a = at) => { const r = await fetch(a + path, { method: method ?? (body ? 'POST' : 'GET'), headers: { ...(key ? { authorization: `Bearer ${key}` } : {}), 'x-moshi': '1', ...headers }, body: body && JSON.stringify(body) }); return { status: r.status, ...(await r.json().catch(() => ({}))) }; };
const walk = (key, headers = {}) => new Promise((done) => {
  const ws = new WebSocket(at.replace('http', 'ws') + '/walk', { headers: { authorization: `Bearer ${key}`, 'x-moshi': '1', ...headers } }), me = { ws, got: [], shut: null, status: 101 };
  me.send = (o) => ws.send(typeof o === 'string' ? o : JSON.stringify(o)); me.of = (t) => me.got.filter((m) => m.t === t);
  ws.on('message', (d) => { const s = String(d); if (s === 'pong') me.pong = true; else { const m = JSON.parse(s); if (m.t === 'ats') me.got.push(...m.l.map((q) => ({ t: 'at', ...q }))); else me.got.push(m); if (me.got.length === 1) done(me); } });
  ws.on('close', (code) => { me.shut = code; });
  Object.defineProperty(me, 'told', { get: () => me.shut ?? ws._closeCode }); /* the goodbye has come, though this computer may not have hung up yet */ ws.on('unexpected-response', (_, r) => { me.status = r.statusCode; done(me); }); ws.on('error', () => {});
});
try {
  await up(at);
  ok('nobody without a key', (await call('/hello')).status === 401 && (await call('/hello', { key: 'x'.repeat(43) })).status === 401);
  ok('it is alive', (await call('/health')).ok === true);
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
  ok('and the key says it again', hello.who === 'jaemin' && hello.v === VERSION && Math.abs(hello.now - Date.now()) < 3000);
  ok('an old game is told so', (await call('/hello', { key: yuha.key, headers: { 'x-moshi': '0' } })).status === 426);
  const minjae = await join(await invite('minjae'));

  // ---- together
  const a = await walk(yuha.key), b = await walk(minjae.key);
  ok('an empty island, then one friend on it', a.got[0].friends.length === 0 && b.got[0].friends.map((f) => f.who).join() === 'jaemin');
  await nap(100); ok('the first hears of the second', a.of('came').length === 1 && a.of('came')[0].who === 'minjae');
  a.send({ t: 'wear', wear: { top: 'jaemin', hair: 'h_cloud' } }); a.send({ t: 'as', as: { act: 'sit', pose: 'chair', seat: 0.48 } }); a.send({ t: 'at', p: [1, 2.4, 5.4, 0.3, 0], s: 12345 }); a.send({ t: 'say', text: '안녕!\n나 왔어' });
  a.send('nonsense'); a.send({ t: 'gone', who: 'minjae' }); a.send({ t: 'say', text: 'x', who: 'hohyeon' });
  a.send({ t: 'call', who: 'dowon', text: 'x' }); await until(() => b.of('call').length); ok('the bell of the hall is heard, and who rang it', JSON.stringify(b.of('call')) === '[{"t":"call","who":"jaemin"}]' && a.of('call').length === 0);
  await nap(200);
  ok('seen, dressed, placed and heard', b.of('wear')[0]?.wear.hair === 'h_cloud' && b.of('as')[0]?.as.act === 'sit' && b.of('at')[0]?.at.p[2] === 5.4 && b.of('say')[0]?.text === '안녕! 나 왔어');
  ok('nobody speaks as another', b.got.slice(1).every((m) => m.who === 'jaemin') && b.of('gone').length === 0);
  ok('and does not hear their own echo', a.of('say').length === 0);
  const c = await walk((await join(await invite('hohyeon'))).key), seen = c.got[0].friends.find((f) => f.who === 'jaemin');
  ok('whoever comes later sees them as they are', c.got[0].friends.length === 2 && seen.at.p[0] === 1 && seen.as.pose === 'chair' && seen.wear.top === 'jaemin' && !('text' in seen));
  a.send('ping'); await nap(100); ok('a sign of life is answered', a.pong);

  b.send({ t: 'as', as: { act: 'ride' } }); a.send({ t: 'as', as: { act: 'ride' } }); await nap(150); ok('민재 is seen riding, and nobody else is', a.of('as').at(-1)?.as.act === 'ride' && b.of('as').at(-1)?.as.act === 'idle'); b.send({ t: 'as', as: { act: 'idle' } });

  // ---- coming and going
  const a2 = await walk(yuha.key); await until(() => a.told === 4001 && b.of('came').some((m) => m.who === 'jaemin'));
  ok('one friend, one body', a.told === 4001 && b.of('gone').length === 0 && b.of('came').filter((m) => m.who === 'jaemin').length === 1);
  a2.ws.close(); await until(() => b.of('gone').length); ok('gone is heard once', b.of('gone').length === 1 && b.of('gone')[0].who === 'jaemin');
  const a3 = await walk(yuha.key); a3.ws.terminate(); await until(() => b.of('gone').length > 1); ok('a broken line too', b.of('gone').length === 2);
  const t0 = Date.now(); for (let i = 0; i < 100; i++) c.send({ t: 'at', p: [i, 0, 0, 0, 6], s: t0 + i }); await until(() => c.told === 4008);
  ok('a flood is shut out', c.told === 4008 && b.of('gone').some((m) => m.who === 'hohyeon'));
  const d = await walk(yuha.key); for (let i = 0; i < 40; i++) { d.send({ t: 'at', p: [i / 10, 0, 0, 0, 3], s: t0 + i * 100 }); await nap(60); } await nap(100);
  ok('ten a second is no flood', d.shut === null && b.of('at').filter((m) => m.who === 'jaemin' && m.at.s >= t0).length >= 20 && b.of('at').at(-1).at.p[0] === 3.9);

  // ---- computers
  const pc2 = await join(await invite('jaemin')); ok('a second computer, and the first still good', (await call('/hello', { key: yuha.key })).status === 200 && (await call('/hello', { key: pc2.key })).status === 200);
  const pc3 = await join(await invite('jaemin')); await until(() => d.told === 4003);
  ok('a third puts out the first, even while it is here', (await call('/hello', { key: yuha.key })).status === 401 && d.told === 4003 && (await call('/hello', { key: pc2.key })).status === 200);
  const e = await walk(pc2.key), lost = await invite('jaemin', 'cut'); await until(() => e.told === 4003);
  const back = await join(lost); ok(`lost: all are put out, and one new letter: ${e.told} ${back.status} ${back.who} ${back.wait}`, e.told === 4003 && (await call('/hello', { key: pc3.key })).status === 401 && back.who === 'jaemin');
  const list = (await call('/owner/friends', { key: OWNER })).friends, m = list.find((f) => f.who === 'minjae');
  ok('the owner sees who is here', m.here && m.computers === 1 && m.seen > t0 - 60000 && !list.find((f) => f.who === 'dowon').computers);
  ok('no fingerprint is shown', !/[0-9a-f]{40}/.test(JSON.stringify(list)));

  // ---- each friend's page
  const pageOf = (who, beom, bag = []) => ({ who, v: 1, mine: { beom, bag, home: { size: 0 } } }), put = (key, base, page, id = `check-${Math.random().toString(36).slice(2)}`) => sent(() => call('/book', { key, method: 'PUT', body: { base, id, page } })), book = (key) => call('/book', { key });
  ok('no page yet', (await book(back.key)).rev === 0 && (await call('/book')).status === 401);
  const w1 = await put(back.key, 0, pageOf('jaemin', 1000), 'the-first-writing');
  ok('written', w1.status === 200 && w1.rev === 1 && (await book(back.key)).page.mine.beom === 1000);
  ok('asked twice, written once', (await put(back.key, 0, pageOf('jaemin', 1000), 'the-first-writing')).rev === 1);
  ok('not over a page they have not read', (await put(back.key, 0, pageOf('jaemin', 5))).status === 409 && (await book(back.key)).page.mine.beom === 1000);
  ok('nobody writes for another', (await put(minjae.key, 0, pageOf('jaemin', 9))).status === 400 && (await book(minjae.key)).rev === 0);
  for (const p of [null, {}, { who: 'jaemin' }, pageOf('jaemin', -1), pageOf('jaemin', 'x'), pageOf('jaemin', 1e13)]) ok(`not a page: ${JSON.stringify(p)?.slice(0, 40)}`, (await put(back.key, 1, p)).status === 400);
  ok('too long a page', (await put(back.key, 1, pageOf('jaemin', 1, ['x'.repeat(300 * 1024)]))).status === 413 && (await put(back.key, 1, pageOf('jaemin', 1, ['x'.repeat(900 * 1024)]))).status === 413);
  const race = await Promise.all([1, 2, 3, 4, 5].map((n) => put(back.key, 1, pageOf('jaemin', 2000 + n)))); ok('five at once: one is written', race.filter((q) => q.status === 200).length === 1 && race.filter((q) => q.status === 409).length === 4 && (await book(back.key)).rev === 2);
  const f1 = await walk(back.key), other = await join(await invite('jaemin'));
  ok('while they walk at one computer, another writes nothing', (await put(other.key, 2, pageOf('jaemin', 1))).status === 423 && (await put(back.key, 2, pageOf('jaemin', 3000, ['a long bag '.repeat(50)]))).rev === 3); f1.ws.close(); await nap(200);
  ok('another reads it', (await book(other.key)).page.mine.beom === 3000);
  ok('nearly all of it gone at once: the one before is laid aside', (await put(other.key, 3, pageOf('jaemin', 0))).rev === 4 && (await call('/owner/olds?who=jaemin', { key: OWNER })).olds.some((o) => o.rev === 3 && o.beom === 3000));
  const f2 = await walk(other.key), turned = await call('/owner/turn', { key: OWNER, body: { who: 'jaemin', rev: 3 } }); await until(() => f2.told === 4010);
  const now5 = await book(other.key); ok('the owner turns it back, and they are asked in again', turned.rev === 5 && f2.told === 4010 && now5.page.mine.beom === 3000 && now5.turned === true && (await call('/owner/olds?who=jaemin', { key: OWNER })).olds.some((o) => o.rev === 4));
  ok('only what is there', (await call('/owner/turn', { key: OWNER, body: { who: 'jaemin', rev: 77 } })).status === 404 && (await call('/owner/turn', { key: other.key, body: { who: 'jaemin', rev: 1 } })).status === 401);
  // how their line is: only the owner sees it
  const f3 = await walk(other.key); f3.send({ t: 'how', ms: 41.234, worst: 90, again: 2, fps: 60 }); await nap(150); const l3 = await call('/owner/friends', { key: OWNER }), j3 = l3.friends.find((f) => f.who === 'jaemin');
  ok('the owner sees how the line is', j3.how?.ms === 41.234 && j3.how.again === 2 && j3.book.rev === 5 && l3.today.in > 5 && l3.today.clash >= 5 && b.of('how').length === 0); f3.ws.close();

  // ---- a copy of everything, and a new island out of it
  const hand = await call('/owner/backup', { key: OWNER, body: { who: 'all' } }); ok('a copy into the bucket, read back', /^by-hand\/\d{4}/.test(hand.name ?? '') && hand.books === 1 && hand.size > 1000);
  // what the owner's other tools on their own computer read; more may be added, nothing may go
  const o = await call('/owner/friends', { key: OWNER }), has = (q, l) => l.every((k) => k in q);
  ok('the shape the owner’s tools know', has(o, ['friends', 'today', 'days', 'build', 'bucket', 'size']) && o.friends.length === 9 && o.friends.every((f) => has(f, ['who', 'name', 'here', 'computers', 'seen', 'invited', 'book']) && has(f.book, ['rev', 'at'])));
  const inv = await call('/owner/invite', { key: OWNER, body: { who: 'yuchan' } }); ok('and an invitation’s', has(inv, ['who', 'name', 'code', 'days']) && /^[A-Z0-9]{4}(-[A-Z0-9]{4}){2}$/.test(inv.code) && inv.days === 14);
  ok('no night yet, and the owner is told so', o.backup.wrong === 'none yet' && o.backup.count === 0);
  const { status: st, ...copy } = await call('/owner/export', { key: OWNER }); ok('and one to take away', st === 200 && copy.books.length === 1 && copy.keys.length >= 3 && !JSON.stringify(copy).includes(other.key));
  ok('not by strangers', (await call('/owner/export', { key: other.key })).status === 401);
  const dir2 = await mkdtemp(`${tmpdir()}/moshi-`), port2 = port + 100, at2 = at.replace(port, port2), child2 = serve(port2, dir2); extra.push([child2, dir2]);
  await up(at2); const there = (path, o) => call(path, o, at2);
  ok('a new island knows nobody', (await there('/hello', { key: other.key })).status === 401);
  ok('nothing is put back from nonsense', (await there('/owner/import', { key: OWNER, body: { copy: { ...copy, books: [{ ...copy.books[0], who: 'nobody' }] } } })).status === 400 && (await there('/owner/import', { key: OWNER, body: { copy: { ...copy, olds: undefined } } })).status === 400 && (await there('/hello', { key: other.key })).status === 401);
  await there('/owner/invite', { key: OWNER, body: { who: 'minseo' } }); ok('somebody has been asked here: not empty any more', (await there('/owner/import', { key: OWNER, body: { copy } })).status === 409 && (await there('/owner/export', { key: OWNER })).invites.length === 1);
  ok('put back', (await there('/owner/import', { key: OWNER, body: { copy, over: true } })).books === 1);
  const again = await there('/book', { key: other.key }); ok('the same key opens it, and the page is the same', (await there('/hello', { key: other.key })).who === 'jaemin' && again.rev === 5 && JSON.stringify(again.page) === JSON.stringify(now5.page) && (await there('/owner/olds?who=jaemin', { key: OWNER })).olds.length === (await call('/owner/olds?who=jaemin', { key: OWNER })).olds.length);
  ok('and not over pages without a word', (await there('/owner/import', { key: OWNER, body: { copy } })).status === 409 && (await there('/owner/import', { key: OWNER, body: { copy, over: true } })).status === 200);
  back.key = other.key;

  // ---- guessing
  const good = await invite('dowon'); let last;
  for (let i = 0; i < 6; i++) last = await join(newCode());
  ok(`five wrong codes and a rest: ${last.status}, ${last.wait}s`, last.status === 429 && last.wait > 500);
  const early = await join(good); ok(`even the right one must wait: ${early.status} ${early.wait}`, early.status === 429);
  ok('the others walk on', b.shut === null && (await call('/hello', { key: minjae.key })).status === 200);
  for (let i = 0; i < 6; i++) last = await call('/owner/friends', { key: `wrong-owner-key-${i}` });
  ok('the owner’s door the same', last.status === 429 && (await call('/owner/friends', { key: OWNER })).status === 429);

// ---- the nights
  const night = async (at_, t) => (await fetch(`${at_}/__scheduled?cron=20+20+*+*+*${t ? `&time=${t}` : ''}`)).status === 200, DAY_ = 86_400_000;
  await call('/health'); ok('a night’s copy', await night(at)); const told = async (at_) => (await call('/owner/friends', { key: OWNER }, at_)).backup;
  const h1 = await told(at2); ok('the other island has none', h1.wrong === 'none yet');
  ok('only the owner looks through the older copies', (await call('/owner/vouch', { key: OWNER, body: { who: 'all' } }, at2)).left === 0 && (await call('/owner/vouch', { key: 'not-the-owner', body: { who: 'all' } }, at2)).status === 401);
  await night(at2); const h2 = await told(at2); ok(`and then one: ${h2.last}, ${h2.books} books`, h2.count === 1 && h2.wrong === '' && h2.books === 1 && /^nightly\/\d{4}-\d\d-\d\d-[0-9a-f]{8}\.json$/.test(h2.last));
  if (slow) {
    // one friend stays silent, as a computer whose plug was pulled; the other says "ping" as the game does
    b.send('ping'); const beat = setInterval(() => b.send('ping'), 8_000), f = await walk(back.key), n = b.of('gone').length, t = Date.now();
    await until(() => f.told === 4009, 140_000); await nap(300); clearInterval(beat); const took = Math.round((Date.now() - t) / 1000);
    ok(`switched off: gone after a while, and the others hear it: ${f.told} ${took}s`, f.told === 4009 && took >= 27 && took <= 46 && b.of('gone').length === n + 1); ok('whoever still answers stays', b.shut === null);
  }
  // ---- a home as the others see it
  { const mine = await walk(other.key), theirs = await walk(minjae.key), full = { who: 'jaemin', v: 1, me: { who: 'jaemin', hair: 'h_cloud', top: 'jaemin', dye: '' }, museum: { shell: 'jaemin' }, mine: { beom: 98765, bag: [{ k: 'apple', n: 3 }], own: ['top:t_secret'], bond: { nasera: { n: 77 } }, post: { box: [{ w: 'nasera', k: 'w1' }] }, yard: [['stool', 80.123456, 20, 0.5], ['<b>', 1, 2, 3], ['stool', null, 2, 3]], crops: [['radish', 81, 21, 20000, true]],
      home: { size: 1, up: true, box: { piano: 4 }, own: { wall: ['mint'] }, look: { wall: 'mint', floor: '', quilt: 'rose' }, put: [['cot', 0, -2.2, -1.2, 0], ['piano', 1, 1, 1, 9], ['x'.repeat(40), 0, 1, 1, 0], 7] } } }, homes = (key) => call('/homes', { key });
    let r = (await book(other.key)).rev; const at0 = theirs.of('home').length, one = await put(other.key, r, full); await until(() => theirs.of('home').length > at0);
    const told = theirs.of('home').at(-1), s = JSON.stringify(told); ok('the others hear of it at once', told.who === 'jaemin' && told.rev === one.rev && told.home.size === 1 && told.home.up && told.home.look.wall === 'mint' && JSON.stringify(told.home.put) === '[["cot",0,-2.2,-1.2,0],["piano",1,1,1,9]]' && JSON.stringify(told.home.yard) === '[["stool",80.123,20,0.5]]' && told.home.crops.length === 1 && told.home.wear.hair === 'h_cloud');
    ok('and of nothing else that is theirs', !/98765|apple|bond|nasera|secret|box|own|museum|bag|post/.test(s) && Object.keys(told.home).sort().join() === 'crops,look,put,size,up,wear,yard' && mine.of('home').length === 0);
    { const { home: open_ } = await import('./src/homes.ts'), home = (page) => open_(JSON.stringify(page)), f = home({ who: 'dowon', mine: { crops: [['carrot', 1.5, 2, 20000, true], ['moonmelon', 3.25, 2, 20001, false], ['pea', 4, 2, 20002, false]], farm: { v: 1, hoe: true, told: 3, at: [1.23456, 2], a: 0.5, n: 7, tilled: [0, 0, 1, -1, 55, 'x', 11], more: { 'moonmelon 3.25 2.00 20001': 1, 'carrot 1.50 2.00 19999': 1 }, odd: ['carrot'] } } });
      ok('the small field: where it is, which of the plants are the odd ones, and nothing of what was found or said', JSON.stringify(f.farm) === '{"at":[1.235,2],"a":0.5,"n":0,"tilled":[0,1,11]}' && JSON.stringify(f.odd) === '[1]');
      { const w = (top, trim) => home({ who: 'dowon', me: { who: 'dowon', top }, mine: { trim } }).wear.sew; ok('what is sewn on the top they wear, and on no other', w('t_rib', { t_rib: 'carrot:hem', dowon: 'pea:chest' }) === 'carrot:hem' && w('t_pin', { t_rib: 'carrot:hem' }) === undefined && w('t_rib', { t_rib: '<b>:hem' }) === undefined && w('t_rib', 3) === undefined && JSON.stringify(hear(JSON.stringify({ t: 'wear', wear: { top: 't_rib', sew: 'carrot:hem' } })).wear) === '{"top":"t_rib","sew":"carrot:hem"}'); }
      { const snaps = [{ id: '1-a', w: 'lux', d: 20449, l: '꽃 언덕', f: ['glad', 'plain'], p: ['wave', 'still'], coat: 'winter', wear: { top: 't_rib' } }, { id: '1-b', w: '', o: true, d: 3, l: '<b>', f: 3, p: [1, '<b>'], wear: { top: '<b>' } }, { id: '1-c', w: 'gwen', d: 3, l: 'secret' }], on = (hang) => home({ who: 'dowon', mine: { snaps, frames: { cam: true, have: { oak: 3 }, hang } } });
        const h = on([[0, 'B', -2.90004, 1.66, 'oak', '1-a'], [1, 'L', 1, 1.66, 'big', '1-b'], [0, 'R', 0, 1.2, 'ink', ''], [0, 'R', 1, 1.2, 'ink', '9-z']]);
        ok('what hangs on the walls: in which frame, and who is in it', JSON.stringify(h.hang) === JSON.stringify([[0, 'B', -2.9, 1.66, 'oak', { id: '1-a', w: 'lux', d: 20449, f: ['glad', 'plain'], p: ['wave', 'still'], coat: 'winter', wear: { top: 't_rib' } }], [1, 'L', 1, 1.66, 'big', { id: '1-b', w: '', d: 3, f: ['', ''], p: ['', ''], coat: '', wear: {}, o: true }], [0, 'R', 0, 1.2, 'ink', {}], [0, 'R', 1, 1.2, 'ink', {}]]));
        ok('not where it was taken, nor what does not hang, nor what waits in the store room', !/꽃|secret|gwen|have|cam/.test(JSON.stringify(h)));
        ok('a home without any reads as it always did', !('hang' in on([])) && !('hang' in home({ who: 'dowon', mine: {} })));
        ok('nonsense does not hang', [3, {}, [3], [[0, 'X', 0, 1, 'oak', '']], [[0, 'B', null, 1, 'oak', '']], [[0, 'B', 0, 1, '<b>', '']], [[0, 'B', 0, 1, 'oak']]].every((q) => !('hang' in on(q))) && on(Array.from({ length: 99 }, () => [0, 'B', 0, 1, 'oak', '1-a'])).hang.length === 24); }
      ok('nonsense is no field', [3, {}, { at: [1] }, { at: [null, 2], a: 0 }, { at: [1, 2] }].every((farm) => !('farm' in home({ who: 'dowon', mine: { farm } })))); }
    r = one.rev; const n = theirs.of('home').length; r = (await put(other.key, r, { ...full, mine: { ...full.mine, beom: 5 } })).rev; await nap(200); ok('money comes and goes unheard', theirs.of('home').length === n);
    const list = (await homes(minjae.key)).homes; ok('asked for, it is the same', list.length === 1 && list[0].who === 'jaemin' && list[0].rev === r && JSON.stringify(list[0].home) === JSON.stringify(told.home) && (await homes(other.key)).homes.length === 0);
    ok('not for strangers', (await call('/homes')).status === 401 && (await call('/homes', { key: 'x'.repeat(43) })).status === 401 && (await call('/homes', { key: minjae.key, method: 'POST', body: {} })).status === 405);
    const lots = { ...full, mine: { ...full.mine, home: { ...full.mine.home, put: Array.from({ length: 900 }, () => ['stool', 0, 1.2345, 1.2345, 1.2345]) } } }; const laid = await put(other.key, r, lots); await until(() => theirs.of('home').length > n, 10_000); ok(`however much there is, it is a small word: ${JSON.stringify(theirs.of('home').at(-1)).length}, page ${JSON.stringify(laid).slice(0, 90)}, open ${theirs.shut === null}`, theirs.of('home').at(-1).home.put.length === 240 && JSON.stringify(theirs.of('home').at(-1)).length < 16000);
    mine.ws.close(); theirs.ws.close(); await nap(200); }
  b.ws.close();
} catch (x) { bad++; console.log('BAD it broke off:', x); console.log(log.slice(-1500)); } finally { await stop(); }
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
