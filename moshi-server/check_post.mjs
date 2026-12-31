// node --experimental-strip-types --no-warnings moshi-server/check_post.mjs : letters between two friends in December. First on an island made of nothing, one wish after another and in every order;
// then on a real server on this computer whose clock has been set to the nineteenth. Nothing outside is touched.
import { spawn } from 'node:child_process';
import { mkdtemp, rm } from 'node:fs/promises';
import { DatabaseSync } from 'node:sqlite';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import WebSocket from 'ws';
import { TABLES, dump, putBack, whole } from './src/books.ts';
import { dayOf } from './src/ledger.ts';
import { Post, WORDS, between } from './src/post.ts';
import { Shared, paper } from './src/shared.ts';
import { FRIENDS } from './src/words.ts';

let bad = 0, asked = 0;
const ok = (what, yes) => { asked++; if (!yes) { bad++; console.log('BAD', what); } }, nap = (ms) => new Promise((r) => setTimeout(r, ms));
const REST = 'CREATE TABLE invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL); CREATE TABLE keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL); CREATE TABLE days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));';
const nothing = () => { const db = new DatabaseSync(':memory:'), sql = { exec: (q, ...a) => { if (!a.length && /;\s*CREATE/.test(q)) { db.exec(q); return { toArray: () => [] }; } const s = db.prepare(q), l = /^select/i.test(q) ? s.all(...a) : (s.run(...a), []); return { toArray: () => l, one: () => l[0] }; } }; db.exec(REST); db.exec(TABLES); return sql; };
const seoul = (y, m, d, h = 12, mi = 0, s = 0) => Date.UTC(y, m - 1, d, h - 9, mi, s), wing = '0f801n612gb2';
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

{ // ---- one wish after another
  const sql = nothing(), p = new Post(sql), t = seoul(2027, 12, 19), all = [...FRIENDS]; let now = t;
  const wish = (who, o, at = (now += 1000)) => p.do(who, o, at, all), of = (who, w, at = now) => p.state(who, at).pairs[w], put = (who, to, words, more = {}) => wish(who, { k: 'put', to, paper: 's0', words, ...more });
  const yes = (who, to) => { const q = of(who, to); return wish(who, { k: 'sure', to, n: q?.mine?.n, m: q?.n }); };
  ok('wrapping paper', ['s0', 'g3', 'b1coral', `s2${wing}`, 'g0c', 'b3p', 's1f0', 's1f5'].every((v) => paper(v) === v) && ['', 's', 's4', 'x0', 's0f6', 's0blue', 's0 c', 'S0', `s0${wing}1`, 's00'].every((v) => !paper(v)));
  ok('nobody takes letters who has not said so', put('dowon', 'hohyeon', '안녕') === 'not ready' && wish('dowon', { k: 'open' }) === '' && put('dowon', 'hohyeon', '안녕') === 'not ready' && same(p.state('hohyeon', now).ready, ['dowon']));
  wish('hohyeon', { k: 'open' }); ok('now', put('dowon', 'hohyeon', '제일 작은 별은 네 쪽에 뒀어.') === '' && of('dowon', 'hohyeon').mine.words.startsWith('제일') && of('dowon', 'hohyeon').n === 0);
  const seen = of('hohyeon', 'dowon'); ok(`the other is told that one lies there, and nothing of it: ${JSON.stringify(seen)}`, seen.mine === null && seen.n > 0 && !JSON.stringify(p.state('hohyeon', now)).includes('별은') && !JSON.stringify(p.state('minseo', now)).match(/별은|fold/));
  ok('no yes to one alone', yes('dowon', 'hohyeon') === 'changed'); ok('the same twice is the same draft', (() => { const n = of('dowon', 'hohyeon').mine.n; put('dowon', 'hohyeon', '제일 작은 별은 네 쪽에 뒀어.'); return of('dowon', 'hohyeon').mine.n === n; })());
  put('hohyeon', 'dowon', '추운 쪽 손부터 넣어.', { paper: 'g1coral', may: true }); ok('one yes sends nothing', yes('dowon', 'hohyeon') === '' && of('hohyeon', 'dowon').theirs && !of('hohyeon', 'dowon').yes && !p.state('hohyeon', now).got.length);
  put('hohyeon', 'dowon', '추운 쪽 손부터 넣어. 꼭.', { paper: 'g1coral', may: true }); ok('changed: the yes is gone with it', !of('dowon', 'hohyeon').yes && !of('hohyeon', 'dowon').theirs);
  const old = of('hohyeon', 'dowon'); put('dowon', 'hohyeon', '제일 작은 별'); ok('a yes to what no longer lies there', wish('hohyeon', { k: 'sure', to: 'dowon', n: old.mine.n, m: old.n }) === 'changed' && yes('hohyeon', 'dowon') === '' && !p.state('dowon', now).got.length);
  const last = of('dowon', 'hohyeon'); ok('both to the very same two: both are sent', yes('dowon', 'hohyeon') === '' && p.state('dowon', now).got[0].words === '추운 쪽 손부터 넣어. 꼭.' && p.state('hohyeon', now).got[0].words === '제일 작은 별' && p.state('hohyeon', now).got[0].from === 'dowon' && !of('dowon', 'hohyeon') && sql.exec('SELECT id FROM letters').toArray().length === 2 && !sql.exec('SELECT id FROM drafts').toArray().length);
  ok('asked again because the answer was lost: it is so', wish('dowon', { k: 'sure', to: 'hohyeon', n: last.mine.n, m: last.n }) === '' && sql.exec('SELECT id FROM letters').toArray().length === 2); ok('one a year between two', put('dowon', 'hohyeon', '또') === 'sent already' && wish('dowon', { k: 'back', to: 'hohyeon' }) === 'sent already');
  // ---- thought better of
  wish('minseo', { k: 'open' }); put('dowon', 'minseo', 'ㄱ'); put('minseo', 'dowon', 'ㄴ'); const was = of('minseo', 'dowon'); yes('minseo', 'dowon'); ok('taken back by one', wish('dowon', { k: 'back', to: 'minseo' }) === '' && !of('minseo', 'dowon') && !p.state('minseo', now).got.length);
  put('dowon', 'minseo', 'ㄱ'); put('minseo', 'dowon', 'ㄴ'); ok('an old yes never fits a new pair', wish('minseo', { k: 'sure', to: 'dowon', n: was.mine.n, m: was.n }) === 'changed' && !of('dowon', 'minseo').theirs);
  yes('minseo', 'dowon'); wish('minseo', { k: 'shut' }); ok('who no longer takes letters', !of('dowon', 'minseo') && put('dowon', 'minseo', 'ㄱ') === 'not ready' && p.state('hohyeon', now).got.length === 1);
  // ---- nine, and every pair its own
  for (const w of FRIENDS) wish(w, { k: 'open' }); const free = FRIENDS.filter((w) => !['dowon', 'hohyeon'].includes(w)), pairs = [['dowon', free[0]], ['hohyeon', free[1]], [free[2], free[3]], [free[4], free[5]]];
  for (const [a, b] of pairs) { put(a, b, `${a}의 편지`); put(b, a, `${b}의 편지`); } for (const [a] of pairs) yes(a, pairs.find((q) => q[0] === a)[1]); for (const [a, b] of pairs) yes(b, a);
  ok('four pairs at the same time, each their own', pairs.every(([a, b]) => p.state(a, now).got.some((q) => q.from === b && q.words === `${b}의 편지`) && p.state(b, now).got.some((q) => q.from === a && q.words === `${a}의 편지`)) && sql.exec('SELECT id FROM letters').toArray().length === 10);
  ok('one may have a pair with everybody', FRIENDS.filter((w) => w !== free[6]).every((w) => put(free[6], w, '안녕') === '') && Object.keys(p.state(free[6], now).pairs).length === 8);
  // ---- to open it before a friend's eyes
  const L = between(2027, 'dowon', 'hohyeon'), show = (who, more, here = all) => p.do(who, { k: 'show', id: L, on: true, ...more }, (now += 1000), here), eyes = (w) => p.state(w, now).shown.filter((q) => q.id === L);
  ok('only the paper, for one friend', show('dowon', { to: 'chaerin' }) === '' && same(eyes('chaerin'), [{ id: L, by: 'dowon', paper: 'g1coral' }]) && FRIENDS.filter((w) => w !== 'chaerin').every((w) => !eyes(w).length));
  ok('the words if both say so', show('dowon', { to: 'chaerin', aloud: true }) === '' && eyes('chaerin')[0].words === '추운 쪽 손부터 넣어. 꼭.' && eyes('chaerin')[0].from === 'hohyeon'); wish('hohyeon', { k: 'may', to: 'dowon', id: L, may: false }); ok('and no longer than both do', !('words' in eyes('chaerin')[0]) && !('from' in eyes('chaerin')[0]) && !p.state('dowon', now).got[0].may);
  ok('the one who got it cannot say yes for the one who wrote it', wish('dowon', { k: 'may', to: 'hohyeon', id: L, may: true }) === '' && !('words' in eyes('chaerin')[0])); wish('hohyeon', { k: 'may', to: 'dowon', id: L, may: true }); ok('taken back by the one who got it', show('dowon', { to: 'chaerin', aloud: false }) === '' && !('words' in eyes('chaerin')[0]));
  ok('only one who is here; and only letters of one\'s own', show('dowon', { to: 'minjae' }, ['dowon']) === 'not here' && show('minseo', { to: 'chaerin' }) === 'no such letter' && p.do('dowon', { k: 'show', id: 'fold-2027-x-y', on: true, to: 'chaerin' }, now, all) === 'no such letter');
  ok('one of them goes: nobody watches', p.hide('chaerin') && !eyes('chaerin').length && !p.hide('chaerin') && show('dowon', { to: 'chaerin' }) === '' && p.hide('dowon') && !eyes('chaerin').length);
  // ---- the week
  ok('until five in the morning after the last day', put('minseo', 'chaerin', '끝', {}) === '' && p.do('minseo', { k: 'back', to: 'chaerin' }, seoul(2027, 12, 26, 4, 59), all) === '' && p.do('minseo', { k: 'put', to: 'chaerin', paper: 's0', words: 'x' }, seoul(2027, 12, 26, 5), all) === 'not today' && p.do('minseo', { k: 'put', to: 'chaerin', paper: 's0', words: 'x' }, seoul(2027, 12, 19, 4, 59), all) === 'not today');
  ok('afterwards what was sent is there still, and drafts are gone from sight', !Object.keys(p.state(free[6], seoul(2027, 12, 26, 5)).pairs).length && p.state('hohyeon', seoul(2029, 3, 1)).got.length === 2); ok('next year anew', p.do('dowon', { k: 'put', to: 'hohyeon', paper: 's0', words: '또' }, seoul(2028, 12, 19), all) === '' && p.state('dowon', seoul(2028, 12, 19)).got.length === 2);
  // ---- nonsense
  ok('nonsense', [{}, { k: 'put' }, { k: 'put', to: 'nobody' }, { k: 'put', to: 'dowon' }, { k: 'x', to: 'minseo' }, { k: 'show', to: 'minseo' }, { k: 'may', to: 'minseo', id: 7 }, { k: 'sure', to: 'minseo', n: 'a', m: null }].every((o) => wish('dowon', o) !== '') && put('dowon', 'minseo', '   ') === 'nothing we know' && put('dowon', 'minseo', 'a', { paper: 'z' }) === 'nothing we know' && put('dowon', 'minseo', 7) === 'nothing we know');
  put('minseo', 'chaerin', `줄\n바꿈\u202e ${'가'.repeat(200)}`); ok('one line, and not too long', Array.from(of('minseo', 'chaerin').mine.words).length === WORDS && of('minseo', 'chaerin').mine.words.startsWith('줄 바꿈 가'));
  // ---- the copy
  const c = JSON.parse(dump(sql)), q = nothing(); ok(`in the copy: ${whole(c)}`, c.letters.length === 10 && c.drafts.length > 0 && whole(c) === ''); putBack(q, c); ok('and back again', same(JSON.parse(dump(q)).letters, c.letters) && same(new Post(q).state('dowon', now), p.state('dowon', now)));
  const spoil = (f) => { const d = structuredClone(c); f(d); return whole(d) !== ''; }; ok('a spoilt copy is not put back', spoil((d) => { d.letters[0].who = 'chaerin'; }) && spoil((d) => { d.letters[0].paper = 'z9'; }) && spoil((d) => { d.letters[0].words = 'a\nb'; }) && spoil((d) => { d.letters[0].aloud = 2; }) && spoil((d) => { d.letters[0].watch = 'nobody'; }) && spoil((d) => { d.drafts[0].id = 'fold-2027-hohyeon-dowon'; }) && spoil((d) => { d.letters.push({ ...d.letters[0] }); }) && spoil((d) => { d.boxes[0].who = 'x'; }));
  { // who is being shown a letter just now: not in a copy, not brought back by an old one (from GPT's review of c0e2411, L1)
    const l = JSON.parse(dump(sql)).letters[0], old = structuredClone(c), o = old.letters.find((x) => x.id === l.id && x.who === l.who); sql.exec('UPDATE letters SET watch = ?, aloud = 1 WHERE id = ? AND who = ?', 'yuchan', l.id, l.who); o.watch = 'yuchan'; o.aloud = 1;
    const now = JSON.parse(dump(sql)); ok('a copy taken meanwhile', now.letters.every((x) => x.watch === '' && x.aloud === 0) && same(now.letters, c.letters) && sql.exec('SELECT watch FROM letters WHERE id = ? AND who = ?', l.id, l.who).one().watch === 'yuchan');
    const back = nothing(); ok('one from before has it, and is well', whole(old) === ''); putBack(back, old); ok('what comes back is the letters and nobody looking on', same(back.exec('SELECT * FROM letters').toArray(), c.letters) && !new Post(back).state('yuchan', t).shown.length);
    sql.exec("UPDATE letters SET watch = '', aloud = 0");
  }
  ok('an island with no letters says nothing of them', !/letters|drafts|boxes/.test(dump(nothing())));
  // ---- the string of folded things, which is everybody's
  const s = new Shared(nothing()); ok('the string', !s.state(seoul(2027, 12, 19, 4)).books['fold-2027'] && same(s.state(t).plan.fold, [dayOf(t), dayOf(t) + 6]) && s.do('dowon', 'fold-2027', 'hang', 'b1coral', t) === '' && s.do('dowon', 'fold-2027', 'hang', 's2', t) === '' && same(s.state(t).books['fold-2027'], { dowon: 's2' }) && s.do('dowon', 'fold-2027', 'hang', 'hello', t) !== '' && s.do('dowon', 'fold-2027', 'hang', 's3', seoul(2027, 12, 26, 5)) !== '' && s.state(seoul(2027, 12, 26, 5)).plan.fold[0] === dayOf(seoul(2028, 12, 19)));
}

{ // ---- in every order: two friends, two hundred games of seventy random wishes. Never one letter without the other, never one that its writer did not say yes to beside the very one that came back
  let sent = 0, wrongs = 0;
  for (let g = 0; g < 200; g++) {
    const sql = nothing(), p = new Post(sql), l = ['dowon', 'minseo']; let now = seoul(2027, 12, 20), r = g * 7919 + 1; const dice = (n) => (r = (r * 48271) % 2147483647) % n, view = {}, said = { dowon: [], minseo: [] };
    for (const w of l) p.do(w, { k: 'open' }, now, l);
    for (let i = 0; i < 70; i++) {
      const w = l[dice(2)], o = l.find((q) => q !== w); now += dice(3); // sometimes in the same millisecond
      const x = dice(8); if (x < 2) view[w] = p.state(w, now).pairs[o]; // what a game believes may be old
      else if (x < 4) p.do(w, { k: 'put', to: o, paper: 's0', words: `${w} ${i}` }, now, l);
      else if (x === 4 && !dice(3)) p.do(w, { k: 'back', to: o }, now, l);
      else if (x > 4) { const q = dice(3) ? p.state(w, now).pairs[o] : view[w]; if (q) { said[w].push(`${q.mine?.n}.${q.n}`); p.do(w, { k: 'sure', to: o, n: q.mine?.n, m: q.n }, now, l); } }
      const m = sql.exec('SELECT who, n FROM letters').toArray(); if (m.length === 1 || m.length > 2) wrongs++;
      if (m.length === 2) { sent++; const [a, b] = l.map((q) => m.find((z) => z.who === q).n); if (!said.dowon.includes(`${a}.${b}`) || !said.minseo.includes(`${b}.${a}`)) wrongs++; break; }
    }
  }
  ok(`in every order: ${sent} of 200 were sent, ${wrongs} wrong`, sent > 120 && wrongs === 0);
}

const OWNER = 'an-owner-key-for-this-check-only', kids = [], port = 9700 + Math.floor(Math.random() * 90); let log = '';
const end = () => { for (const k of kids) try { process.kill(-k.pid, 'SIGKILL'); } catch { /* gone */ } };
for (const s of ['SIGTERM', 'SIGINT', 'exit']) process.on(s, () => { end(); if (s !== 'exit') process.exit(1); });
const serve = async (p, to, dir) => {
  const k = spawn('node_modules/.bin/wrangler', ['dev', '--config', 'moshi-server/wrangler.jsonc', '--port', String(p), '--ip', '127.0.0.1', '--inspector-port', String(p + 400), '--persist-to', dir, '--var', `OWNER_KEY:${OWNER}`, '--var', 'STAGE:local', '--var', `CLOCK:${to - Date.now()}`], { detached: true, stdio: ['ignore', 'pipe', 'pipe'] });
  kids.push(k); k.stdout.on('data', (d) => (log += d)); k.stderr.on('data', (d) => (log += d));
  const at = `http://127.0.0.1:${p}`; for (let i = 0; i < 80; i++) try { await fetch(at + '/health'); break; } catch { await nap(400); }
  const call = async (path, key, body) => { const r = await fetch(at + path, { method: body ? 'POST' : 'GET', headers: { ...(key ? { authorization: `Bearer ${key}` } : {}), 'x-moshi': '2' }, body: body && JSON.stringify(body) }); return { status: r.status, ...(await r.json()) }; };
  const walk = (key) => new Promise((done) => { const ws = new WebSocket(at.replace('http', 'ws') + '/walk', { headers: { authorization: `Bearer ${key}`, 'x-moshi': '2' } }), me = { ws, got: [] }; ws.on('message', (d) => { me.got.push(JSON.parse(String(d))); done(me); }); });
  const come = async (who) => (await call('/join', '', { code: (await call('/owner/invite', OWNER, { who })).code })).key;
  return { k, call, walk, come };
};
const dir = await mkdtemp(join(tmpdir(), 'moshi-'));
try {
  let a = await serve(port, seoul(2027, 12, 19, 14), dir); const key = {}; for (const w of ['dowon', 'hohyeon', 'chaerin']) key[w] = await a.come(w);
  let [one, two, three] = [await a.walk(key.dowon), await a.walk(key.hohyeon), await a.walk(key.chaerin)]; const post = (w, o) => a.call('/post', key[w], o), latest = (m) => m.got.filter((q) => q.post).at(-1).post;
  ok('told on coming in', same(one.got[0].post, { open: false, ready: [], pairs: {}, got: [], sent: [], shown: [] }) && (await a.call('/post', '', { k: 'open' })).status === 401);
  await post('dowon', { k: 'open' }); await post('hohyeon', { k: 'open' }); await post('dowon', { k: 'put', to: 'hohyeon', paper: 's0', words: '비밀 한 줄' }); await nap(200);
  ok('the friend hears that one lies there', latest(two).pairs.dowon.n > 0 && !JSON.stringify([...two.got, ...three.got]).includes('비밀'));
  await post('hohyeon', { k: 'put', to: 'dowon', paper: 'b2p', words: '답장 한 줄', may: true }); await nap(150); const x = latest(one).pairs.hohyeon, y = latest(two).pairs.dowon;
  await post('dowon', { k: 'sure', to: 'hohyeon', n: x.mine.n, m: x.n });
  // the server falls over between the first yes and the second
  process.kill(-a.k.pid, 'SIGKILL'); await nap(500); a = await serve(port, seoul(2027, 12, 25, 23), dir); [one, two, three] = [await a.walk(key.dowon), await a.walk(key.hohyeon), await a.walk(key.chaerin)];
  ok('all of it is as it was', latest(two).pairs.dowon.theirs && !latest(two).pairs.dowon.yes);
  const ten = await Promise.all(Array.from({ length: 10 }, () => post('hohyeon', { k: 'sure', to: 'dowon', n: y.mine.n, m: y.n }))); await nap(200);
  ok('ten times at once is once', ten.every((r) => r.status === 200 && r.post.got.length === 1) && latest(one).got.length === 1 && latest(one).got[0].words === '답장 한 줄' && one.got.filter((q) => q.t === 'post' && q.post.got.length).length === 1); ok('nobody else hears anything', !JSON.stringify(three.got).match(/한 줄|fold-2027-d/));
  const id = latest(one).got[0].id; await post('dowon', { k: 'show', id, to: 'chaerin', on: true, aloud: true }); await nap(150); ok('before the eyes of one', latest(three).shown[0]?.words === '답장 한 줄'); await post('hohyeon', { k: 'may', id, to: 'dowon', may: false }); await nap(150); ok('covered at once', latest(three).shown.length === 1 && !latest(three).shown[0].words);
  one.ws.close(); await nap(400); ok('who goes takes it along', !latest(three).shown.length);
  const { status, ...copy } = await a.call('/owner/export', OWNER); ok('in the copy', status === 200 && copy.letters.length === 2 && whole(copy) === '');
} catch (x) { bad++; console.log('BAD it broke off:', x); console.log(log.slice(-1500)); } finally { end(); await nap(300); await rm(dir, { recursive: true, force: true }); }
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
