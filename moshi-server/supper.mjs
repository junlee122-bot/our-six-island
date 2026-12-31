// node moshi-server/supper.mjs <godot> : an evening of soup with two real games and a real server on this computer, its clock set to the fourteenth of January.
// The games know the hour only from the server. One helps and leaves; the other is there to the end; then the server falls over and all is still so. Nothing outside is touched.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const at = (h, m, s) => { k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${Date.UTC(2027, 0, 14, h - 9, m, s) - Date.now()}`]; };
const pot = (g) => g.gd('shared.now("soup").get("did", {})'), word = (g) => g.gd('nearest()'), mine = (g) => g.gd('purse.mine().get("deeds", {}).values()');
const to = async (g, x, z) => { await g.gd('stop()'); await g.gd(`go(shop.mats.hall + Vector2(${x}, ${z - 2.95}))`); await nap(300); };
const press = async (g, what, most = 12000) => { const w = await until(async () => { const o = await word(g); return o?.[1]?.includes(what) && o; }, most); ok(`${what}: ${JSON.stringify(w || await word(g))}`, !!w); await g.gd('doing("act")'); await nap(400); await until(() => g.gd('play.job.is_empty()'), 8000); };
try {
  at(20, 47, 50); await serve();
  const [a, b] = await Promise.all([game('a'), game('b')]), [ca, cb] = [(await owner('invite', 'dowon')).code, (await owner('invite', 'chaerin')).code];
  await Promise.all([letter(a, ca), letter(b, cb)]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,chaerin');
  for (const g of [a, b]) await g.gd('stop()');
  const s = await a.gd('t_since()'); ok(`the game has the hour of the island: ${s}`, s > -140 && s < 0);
  for (const g of [a, b]) { await g.gd('go(shop.mats.hall)'); ok('into the hall', await until(async () => (await g.gd('shop.id')) === 'hall')); }
  ok('the pot hangs there', await until(() => a.gd('hearth.pot != null')) && await until(() => b.gd('hearth.pot != null')));
  // both put something in, each before the other's eyes
  await to(a, -0.7, 2.35); await press(a, '당근 한 조각 집기'); await to(a, 0, 1.5); await press(a, '냄비에 당근 넣기');
  ok('it falls in at the other\'s too', await until(() => b.gd('hearth.bits.has("dowon")')));
  await to(b, 0.7, 2.35); await press(b, '무 한 조각 집기'); await to(b, 0.6, 1.4); await press(b, '냄비에 무 넣기'); ok('and the other way', await until(() => a.gd('hearth.bits.size() == 2')));
  // the hour comes by itself
  await press(a, '저어 보기', 170000); ok('stirred', !!(await until(async () => (await pot(b)).stir?.dowon)));
  await b.quit(); // she has to go before it is done
  await press(a, '수프 한 그릇 받기', 70000); ok('eaten at the fire, and she is not said to have been there', await until(async () => JSON.stringify(await mine(a)) === JSON.stringify([{ v: 'warm', with: [] }])));
  // the server falls over
  const had = JSON.stringify(await pot(a)); k.kill(); await nap(800); at(22, 30, 0); await serve();
  ok('back again', await until(async () => (await a.look()).state === 'on', 40000)); ok(`all of it still stands: ${had}`, JSON.stringify(await pot(a)) === had);
  // she comes back late: a bowl has been laid by
  const c = await game('b'); await c.gd('title._knock()'); await inside(c); await c.gd('stop()'); await c.gd('go(shop.mats.hall)'); await until(async () => (await c.gd('shop.id')) === 'hall'); await to(c, 0, 1.5);
  await press(c, '남겨 둔 수프 먹기'); ok('hers', await until(async () => JSON.stringify(await mine(c)) === JSON.stringify([{ v: 'kept', with: [] }])));
  await nap(500); ok('and his page does not say that they ate together', JSON.stringify(await mine(a)) === JSON.stringify([{ v: 'warm', with: [] }]));
  // the next morning
  k.kill(); await nap(800); k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${Date.UTC(2027, 0, 15, 0, 0, 0) - Date.now()}`]; await serve(); await until(async () => (await a.look()).state === 'on' && (await c.look()).state === 'on', 40000);
  await until(async () => (await a.gd('hearth.tells()')).length); ok(`the slate says the same to both: ${await a.gd('hearth.tells()')}`, (await a.gd('hearth.tells()')).join() === '당근 1조각, 무 1조각,빈 그릇 2개' && (await c.gd('hearth.tells()')).join() === (await a.gd('hearth.tells()')).join());
  ok('and a clean pot', await until(async () => !Object.keys(await pot(a)).length));
  for (const [i, g] of [a, b, c].entries()) ok(`no errors in ${'abc'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
