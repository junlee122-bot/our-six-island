// node moshi-server/life.mjs <godot> [an older checkout] : three real games and a real server on this computer, in the rain: 뚜깡 comes over to the tea house.
// Two friends are in the room, one after the other, the third is out in the street: all see the two in the same places, it is written once, and only who was in the room has seen it.
// A dry day later one of them sees the coaster made; on the next rainy day it is laid under the cup, for everybody. Then, if there is one, an older server: nothing is kept, and nothing breaks.
import { rains, ROUND } from './src/life.ts';
import { dayOf } from './src/ledger.ts';
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), old = process.argv[3], { ok, owner, game, serve } = k, H = 'story.days.hush', body = (w) => `story.nests.body("${w}")`, sleep = (r, u) => { k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${r * ROUND + u * 1000 - Date.now()}`]; };
const same = (...l) => l.every((x) => JSON.stringify(x) === JSON.stringify(l[0])), on = async (g) => (await g.look()).state === 'on', facts = (g) => g.gd(`${H}.facts`), saw = (g, id) => g.gd(`bond.of("ttukkang").said.has("${id}_saw")`);
const at = async (g) => (await Promise.all(['ttukkang', 'charong'].map((w) => g.gd(`[${body(w)}["p"].x, ${body(w)}["p"].y]`)))).flat().map((x) => Math.round(x * 100) / 100), go = async (g, room, x, z) => { await g.gd('stop()'); await g.gd(`shop._move("${room}")`); await g.gd(`P.set("p", Vector2(${x}, ${z}) + ${room ? `shop.base("${room}")` : 'Vector2(0, 0)'})`); };
try {
  const [a, b, c] = await Promise.all(['a', 'b', 'c'].map((n) => game(n))), G = [a, b, c];
  const free = async (r) => { const l = await a.gd(`story.days.today(${dayOf(r * ROUND)})`); return !JSON.stringify(l).match(/ttukkang|charong/); };
  const next = async (r, wet) => { const d = dayOf(r * ROUND); do r++; while (dayOf(r * ROUND) <= d || rains(r * ROUND) !== wet || (wet && r % 3 === 0) || !(await free(r))); return r; };
  let r = await next(Math.floor(Date.UTC(2027, 3, 11, 3) / ROUND), true); sleep(r, 330); await serve();
  const codes = []; for (const w of ['dowon', 'chaerin', 'minseo']) codes.push((await owner('invite', w)).code); await Promise.all(G.map((g, i) => letter(g, codes[i]))); const l = await Promise.all(G.map(inside)); ok(`three are in: ${l.map((q) => q?.who)}`, l.every(Boolean));
  const how = (g) => g.gd(`[sky.time, sky.weather, story.days.since(), ${H}.round_(), ${H}.visits(), ${H}.here, story.days.going.has("ttukkang")]`); console.log('as they wake', JSON.stringify(await Promise.all(G.map(how))));
  for (const g of G) for (const w of ['charong', 'ttukkang']) await g.gd(`bond.of("${w}").set("met", 1)`);
  await go(a, 'tea', 0.6, 0.9); await go(c, '', 20, -36); await nap(1500);
  const [p, q] = [await at(a), await at(c)]; ok(`she is there, in the same place for all: ${p} / ${q}`, same(p, q) && p[0] > 1000 && p[2] > 1000);
  ok('it is written', await until(async () => 'hush.heard' in (await facts(a)), 90000)); await go(b, 'tea', -0.8, 1.2); await nap(1000);
  ok('all have heard so, and of the same hour', await until(async () => same(...(await Promise.all(G.map(facts)))) && (await facts(c))['hush.heard'] === r, 8000)); ok('who was there has seen it', await until(() => saw(a, 'hush.heard'), 5000)); ok('who has just come in has not, nor who is outside', !(await saw(b, 'hush.heard')) && !(await saw(c, 'hush.heard')));
  ok('and still sees them in the same places', same(await at(a), await at(b), await at(c))); ok('the second friend sees it from its beginning', await until(() => saw(b, 'hush.heard'), 90000)); ok('it stays what it was; the third knows nothing', (await facts(b))['hush.heard'] === r && !(await saw(c, 'hush.heard')));
  const turn = async (wet, u) => { k.kill(); await nap(600); r = await next(r, wet); sleep(r, u); await serve(); ok('back again', await until(async () => (await Promise.all(G.map(on))).every(Boolean), 60000)); };
  await turn(false, 300); for (const g of G) await go(g, '', 0, 12); const home = await until(async () => { const l = await at(a); return Math.hypot(l[0] - 36.5, l[1] + 39.1) < 0.1 && l; }, 90000), [x, z] = home || [0, 0]; ok('she has walked home to her forge', home); await go(a, '', x + 0.3, z + 2.4);
  ok('made, before the eyes of one', await until(async () => 'hush.made' in (await facts(c)), 120000)); await nap(500); ok('only theirs', (await saw(a, 'hush.made')) === true && !(await saw(b, 'hush.made')) && !(await saw(c, 'hush.made')));
  await turn(true, 330); await go(a, 'tea', 0.6, 0.9); await go(b, 'tea', -0.8, 1.2); await go(c, '', 20, -36);
  ok('laid under the cup, once', await until(async () => 'hush.set' in (await facts(c)), 150000)); const both = await until(async () => (await saw(a, 'hush.set')) && (await saw(b, 'hush.set')), 90000); ok('two have seen it, each to its end', both);
  if (!both) for (const g of [a, b]) console.log('   ', JSON.stringify(await g.gd(`[${H}.play, ${H}.seen, ${H}.owed, ${H}.rest, ${H}.visits(), ${H}._due(), story.days.since(), care, ${H}.still]`))); // what stood in the way
  ok('the third has not', !(await saw(c, 'hush.set')) && same(...(await Promise.all(G.map(facts)))));
  const e = await k.ask('/owner/export'); ok(`three lines in the copy: ${JSON.stringify(e.lived)}`, e.lived?.length === 3);
  await turn(false, 300); await go(c, 'tea', 0.6, 0.9); await nap(800); ok('whoever comes another day sees it lying there', (await c.gd(`${H}.pad()`)) === 'hush');
  if (old) {
    k.kill(); await nap(600); r = await next(r, true); sleep(r, 330); await serve(old); ok('an older server', await until(async () => (await Promise.all(G.map(on))).every(Boolean), 60000)); await go(a, 'tea', 0.6, 0.9); await go(b, '', 20, -36); await nap(1500);
    ok('she comes all the same, in one place', await until(async () => { const [x, y] = [await at(a), await at(b)]; return same(x, y) && x[0] > 1000; }, 90000)); // the clock has jumped under them, so she may still be on her way
    ok('nothing lies there, nothing is claimed', (await a.gd(`${H}.pad()`)) === '' && same(await facts(a), {})); ok('she has heard it', await until(() => a.gd('bond.of("charong").said.has("hush_old")'), 90000)); ok('and nothing is owed', same(await a.gd(`${H}.owed`), []));
  }
  for (const [i, g] of G.entries()) ok(`no errors in ${'abc'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
