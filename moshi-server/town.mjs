// node moshi-server/town.mjs <godot> : two real games and a real server on this computer, at a quarter past the hour, when the residents have something among themselves.
// One friend stands by the tea house, the other far off: both games have the same two going to the same place, it is written once, and only who was there has seen it.
// Then the server is away for forty days with nobody on the island, and nothing has happened to anybody.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const at = (month, d, h, min) => { k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${Date.UTC(2027, month - 1, d, h - 9, min) - Date.now()}`]; };
const T = 'story.days.town', plan = (g) => g.gd(`[${T}.plan().get("k"), ${T}.plan().get("a"), ${T}.plan().get("b"), ${T}.plan().get("at"), ${T}.plan().get("act", {}).get("id"), ${T}.r]`), book = (g) => g.gd(`[${T}.ties, ${T}.now, ${T}.acts]`);
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b), on = async (g) => (await g.look()).state === 'on';
try {
  at(4, 10, 13, 19); await serve();
  const [a, b] = await Promise.all([game('a'), game('b')]), [ca, cb] = [(await owner('invite', 'dowon')).code, (await owner('invite', 'chaerin')).code];
  await Promise.all([letter(a, ca), letter(b, cb)]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,chaerin');
  const [p, q] = [await plan(a), await plan(b)]; ok(`the same in both: ${p} / ${q}`, same(p, q) && p[4] === 'HK02.1');
  await a.gd('stop()'); await a.gd('go(Vector2(27.4, -35.6))'); await b.gd('go(Vector2(0, 12))');
  ok('it has been, for both', await until(async () => (await book(a))[1].length === 1 && (await book(b))[1].length === 1, 200000));
  const [x, y] = [await book(a), await book(b)]; ok(`the same is written: ${JSON.stringify(x)}`, same(x, y) && same(x[1], [[2, 'charong', 'frieren', 'act', 'HK02.1']]) && Object.keys(x[2]).join() === 'HK02.1');
  ok('only who was there has seen it', (await a.gd('purse.mine().get("town", {}).get("saw", {}).has("HK02.1")')) === true && (await b.gd('purse.mine().get("town", {}).get("saw", {}).has("HK02.1")')) === false);
  k.kill(); await nap(800); at(5, 20, 13, 19); await serve(); // forty days
  ok('back again', await until(async () => (await on(a)) && (await on(b)), 60000));
  ok('forty days without anybody: nothing but what was', await until(async () => { const [u, v] = [await book(a), await book(b)]; return same(u, v) && u[1].length === 0 && same(Object.keys(u[0]), ['charong:frieren']) && same(u[0]['charong:frieren'].slice(0, 2), [1, 0]) && same(Object.keys(u[2]), ['HK02.1']); }, 20000));
  const [u, v] = [await plan(a), await plan(b)]; ok(`and the next is the next: ${u} / ${v}`, same(u, v) && u[4] === 'HK04.1');
  await a.gd('stop()'); await a.gd('go(Vector2(20, -34))'); ok('the cup stands there', await until(() => a.gd(`${T}.props.has("HK02")`), 8000));
  for (const [i, g] of [a, b].entries()) ok(`no errors in ${'ab'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
