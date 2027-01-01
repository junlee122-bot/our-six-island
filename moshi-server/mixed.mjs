// node moshi-server/mixed.mjs <godot> <folder of an older checkout> : friends do not all get the new game on the same day, nor on the day the server does.
// The older game walks with today's on the older server; then the server is renewed over the same store, and everybody and everything is still there.
//   git worktree add --detach <folder> <commit>, then copy godot/people/*.scn and godot/baked into it and open it once with --import
import { existsSync } from 'node:fs';
import { inside, kit, letter, nap, near, until } from './kit.mjs';
const [godot, old] = process.argv.slice(2);
if (!old) { console.error('node moshi-server/mixed.mjs <godot> <older checkout>'); process.exit(1); }
const k = await kit(godot), { ok, owner, ask } = k;
try {
  await k.serve(old);
  const codes = {}; for (const w of ['minjae', 'jaemin']) codes[w] = (await owner('invite', w)).code;
  const [a, b] = await Promise.all([k.game('new'), k.game('old', old)]);
  await Promise.all([letter(a, codes.minjae), letter(b, codes.jaemin)]);
  const [la, lb] = await Promise.all([inside(a), inside(b)]);
  ok(`today's game and the older one, on the older server: ${la?.who}, ${lb?.who}`, la?.who === 'minjae' && lb?.who === 'jaemin');
  const seen = (g, w, f) => until(async () => { const e = (await g.look()).mates?.[w]; return e && f(e) && e; });
  const both = async (when) => {
    for (const g of [a, b]) { await g.gd('story.stop()'); await g.gd('stop()'); }
    await a.gd('go(Vector2(1.0, 5.4))'); await b.gd('go(Vector2(3.0, 6.0))');
    ok(`${when}: each sees where the other stands`, await seen(a, 'jaemin', (e) => e.seen && near(e.p, [3, 6], 0.1)) && await seen(b, 'minjae', (e) => e.seen && near(e.p, [1, 5.4], 0.1)));
    await a.gd('P.set("act", "eat")'); await a.gd('P.fig.serve("broth")'); ok(`${when}: eating, which the older ones may not know`, await seen(b, 'minjae', (e) => e.act === 'eat')); await a.gd('stop()');
    ok(`${when}: and standing again`, await seen(b, 'minjae', (e) => e.act === 'idle'));
    await b.gd('feel("laugh")'); ok(`${when}: a laugh`, await seen(a, 'jaemin', (e) => e.feel));
    await b.gd('net.say("안녕")'); ok(`${when}: a word`, await until(async () => (await a.look()).log?.some((l) => l.includes('안녕'))));
  };
  await both('older server');
  // each writes their page there
  await a.gd('purse.mine().set("beom", 4321)'); await b.gd('purse.mine().set("beom", 1234)');
  for (const g of [a, b]) { await g.gd('keep()'); await g.gd('net.page.changed()'); }
  const pages = async () => Object.fromEntries((await ask('/owner/export')).books.map((q) => [q.who, JSON.parse(q.page)]));
  ok('both pages are on the older server', await until(async () => { const p = await pages(); return p.minjae?.mine.beom === 4321 && p.jaemin?.mine.beom === 1234; }, 30000));
  if (!existsSync(`${old}/moshi-server/src/homes.ts`)) ok('the older server tells nothing of homes: the first bed, and nothing breaks', (await a.gd('homes.told')) === false && (await a.gd('homes.of("jaemin").put.size()')) === 1);
  const was = JSON.stringify(await pages()), keys = (await ask('/owner/export')).keys.length;
  // the server is renewed: the same store, today's words
  k.kill(); await nap(1500); await k.serve();
  const now = await ask('/owner/export');
  ok('the newer server finds every page and every key', JSON.stringify(Object.fromEntries(now.books.map((q) => [q.who, JSON.parse(q.page)]))) === was && now.keys.length === keys);
  ok('both games come back by themselves', await until(async () => (await a.look()).mates?.jaemin && (await b.look()).mates?.minjae, 45000));
  await both('newer server');
  ok('the newer one tells today’s game of the home at the older one', await until(async () => (await a.gd('homes.told')) === true && (await a.gd('homes.seen.has("jaemin")')) === true));
  await b.gd('purse.mine().set("beom", 1300)'); await b.gd('keep()'); await b.gd('net.page.changed()');
  ok('the older game goes on writing', await until(async () => (await pages()).jaemin?.mine.beom === 1300, 30000));
  // and back again, as when a new server has to be taken back
  await a.gd('purse.mine().set("beom", 5000)'); await a.gd('keep()'); await a.gd('net.page.changed()'); await until(async () => (await pages()).minjae?.mine.beom === 5000, 30000);
  k.kill(); await nap(1500); await k.serve(old); const back = await pages();
  ok('the server of before, put back, still finds the newest pages', back.minjae?.mine.beom === 5000 && back.jaemin?.mine.beom === 1300);
  ok('and the games are there again', await until(async () => (await a.look()).mates?.jaemin && (await b.look()).mates?.minjae, 45000));
  for (const [n, g] of [["today's", a], ['the older', b]]) ok(`no errors in ${n} game: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
  await Promise.all([a.quit(), b.quit()]); await nap(300);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
