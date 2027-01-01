// node moshi-server/meal.mjs <godot> : one has fished, the other pulls a radish, and there is one dish. Two real games and a real server on this computer.
// Then the line breaks while something is laid by; the server falls over in the middle of a pot; one of them does everything alone. Nothing outside is touched.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k, line = (q) => JSON.stringify(q, (_, v) => (v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.entries(v).sort()) : v)), same = (a, b) => line(a) === line(b);
const has = (g, w) => g.gd(`play.have("${w}")`), word = async (g) => (await g.gd('nearest()'))?.[1] ?? '', still = (g) => until(() => g.gd('play.job.is_empty()'), 15000), pot = (g, i) => g.gd(`meal.find("${i}").get("did", {})`), deed = (g, i) => g.gd(`purse.mine().get("deeds", {}).get("${i}")`);
const turn = async (g, what, most = 9) => { for (let i = 0; i < most; i++) { if ((await word(g)).includes(what)) return true; await g.gd('play.other()'); await nap(80); } return !!(await until(async () => (await word(g)).includes(what), 2500)); };
const to = async (g, at) => { await g.gd('stop()'); await g.gd(`go(${at})`); await nap(250); }, kitchen = (g, x = 0) => to(g, `play.spots.kitchen.p + Vector2(0.9, ${-x})`), table = (g, s) => to(g, `Vector2(meal.table.position.x, meal.table.position.z) + Vector2(${s * 1.1}, 0.55)`);
const press = async (g, what) => { const yes = await turn(g, what); ok(`${what}: ${await word(g)}`, yes); await g.gd('doing("act")'); await nap(200); await still(g); await nap(150); };
try {
  await serve(); const [a, b] = await Promise.all([game('a'), game('b')]), [ca, cb] = [(await owner('invite', 'dowon')).code, (await owner('invite', 'minseo')).code];
  await Promise.all([letter(a, ca), letter(b, cb)]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,minseo');
  const day = Math.floor((Date.now() + 4 * 3_600_000) / 86_400_000), id = (dish, n = 0) => `meal-${day}-${dish}-${n}`; for (const g of [a, b]) { await g.gd('stop()'); ok('this island knows of it', await until(() => g.gd('meal.known'))); await g.gd('purse.mine().set("bag", [])'); }
  // he fishes, with the rod and all; she sows, and pulls what has grown
  const fish = async () => { await a.gd('go(Vector2(0, 14))'); await nap(300); await a.gd('doing("fish")'); await nap(300); await a.gd('sea.set("kind", "mackerel")'); const at = Date.now(); let shown = false; while (Date.now() - at < 90000) { await a.gd('sea.set("bot", true)'); const p = await a.gd('sea.phase'); if (p === 'show') { shown = true; await nap(1700); await a.gd('doing("act")'); break; } if (p === 'miss') break; await nap(120); } return shown; };
  const pull = async () => { ok('sown', await b.gd('t_sow("radish")')); await b.gd(`purse.mine().crops[0].set(3, ${day - 3})`); await b.gd('play.lay()'); const c = await b.gd('purse.mine().crops[0]'); await b.gd(`go(Vector2(${c[1]}, ${c[2] + 0.6}))`); await nap(400); await press(b, '무 거두기'); };
  const [caught] = await Promise.all([fish(), pull()]); ok('a mackerel on the hook', caught); ok('one in his bag', await until(async () => (await has(a, 'mackerel')) === 1)); ok('two in hers', (await has(b, 'radish')) === 2);
  // he is at the kitchen first
  await kitchen(a); await press(a, '고등어 먼저 올려 두기'); const one = id('braised'); ok('on the shelf at both', await until(async () => same((await pot(a, one)).a1, { dowon: '1' })) && await until(async () => same((await pot(b, one)).a1, { dowon: '1' }) && (await b.gd('meal.there.size()')) === 1)); ok('and not in his bag', (await has(a, 'mackerel')) === 0);
  await kitchen(b, 0.35); await press(b, '무 보태기 · 고등어 무조림 (도원이 기다려요)'); ok('all of it there, at both', await until(() => a.gd('meal.there.size() == 2')) && await until(() => b.gd('meal.there.size() == 2')));
  // he cuts, and she sees the board; she stirs, and he sees the pot
  await turn(a, '함께 모은 재료 썰기'); await a.gd('doing("act")'); ok('she sees him cut', await until(() => b.gd('play.stove.dish == "braised" and play.stove.cuts > 2'), 5000)); await still(a);
  ok('cut', await until(async () => same((await pot(b, one)).cut, { dowon: 'yes' }))); await turn(b, '냄비에 넣고 젓기'); await b.gd('doing("act")'); ok('he sees what is in the pot', await until(() => a.gd('play.stove.dish == "braised" and play.stove.done != null'), 5000)); await still(b);
  ok('done, and in nobody\'s bag', await until(() => a.gd('meal.dishes().size() == 1')) && (await has(a, 'braised')) === 0 && (await has(b, 'braised')) === 0); ok('nothing is owed', await until(async () => (await a.gd('meal.lent().size()')) + (await b.gd('meal.lent().size()')) === 0));
  // at the table
  await Promise.all([table(a, -1), table(b, 1)]); await Promise.all([a, b].map(async (g) => { ok(`a bowl: ${await word(g)}`, await turn(g, '고등어 무조림 한 그릇 먹기')); await g.gd('doing("act")'); }));
  ok('she sees him eat', await until(() => b.gd('net.mates.dowon.fig.clip == "dine"'), 6000)); ok('two bowls there', await until(() => a.gd('meal.bowls.size() == 2'), 6000));
  const his = { v: 'braised:mackerel:c', with: ['minseo'], day }, hers = { v: 'braised:radish:s', with: ['dowon'], day }; { const y = await until(async () => same(await deed(a, one), his)); ok(`on his page: ${JSON.stringify(await deed(a, one))} ${JSON.stringify(await pot(a, one))}`, y); } { const y = await until(async () => same(await deed(b, one), hers)); ok(`on hers: ${JSON.stringify(await deed(b, one))}`, y); }
  ok('the same place is not taken twice', (await a.gd('P.p.distance_to(net.mates.minseo.p)')) > 1);
  // the server falls over with a radish on the shelf
  await kitchen(b); await press(b, '무 먼저 올려 두기'); ok('one laid by', await until(async () => (await b.gd('meal.lent().size()')) === 1)); k.kill(); await nap(800);
  await a.gd('purse.add("mackerel", 31.0)'); await kitchen(a); ok(`nothing with others while the line is gone: ${await word(a)}`, await until(async () => (await word(a)).includes('끓이기'), 8000) && !(await word(a)).includes('보태기')); ok('his own game still has it', (await has(a, 'mackerel')) === 1);
  await serve(); ok('back again', await until(async () => (await a.look()).state === 'on' && (await b.look()).state === 'on', 40000)); ok('it still lies there', await until(async () => same((await pot(a, id('braised', 1))).a0, { minseo: '1' })));
  await kitchen(b); await press(b, '올려 둔 무 도로 담기'); ok('and she takes it back', await until(async () => (await has(b, 'radish')) === 1 && (await b.gd('meal.lent().size()')) === 0)); ok('gone at his', await until(() => a.gd('meal.open().is_empty()')));
  // both lay a radish down in the same moment
  await a.gd('purse.add("radish", 0.0)'); await a.gd('purse.use("mackerel", 1)'); await Promise.all([kitchen(a, -0.35), kitchen(b, 0.35)]); await Promise.all([turn(a, '무 먼저 올려 두기'), turn(b, '무 먼저 올려 두기')]); await Promise.all([a, b].map((g) => g.gd('doing("act")')));
  ok('one lies there, the other is in its bag again', await until(async () => { const d = await pot(a, id('braised', 1)), n = (await has(a, 'radish')) + (await has(b, 'radish')), o = (await a.gd('meal.lent().size()')) + (await b.gd('meal.lent().size()')); return n === 1 && o === 1 && Object.keys(d.a0 ?? {}).length > 0; }, 12000));
  // she leaves; he can finish by himself
  await b.quit(); await a.gd('purse.add("mackerel", 31.0)'); const two = id('braised', 1); await kitchen(a); if (await a.gd(`meal.holder(meal.find("${two}"), 0) == ""`)) await press(a, '무'); await press(a, '고등어 보태기'); await press(a, '함께 모은 재료 썰기'); await press(a, '냄비에 넣고 젓기'); await table(a, -1); await press(a, '한 그릇 먹기');
  ok(`his alone: ${JSON.stringify(await deed(a, two))}`, await until(async () => same((await deed(a, two))?.with, []), 12000));
  // and the soup of his own goes the old way, into the bag
  await a.gd('stop()'); await a.gd('purse.add("carrot", 0.0)'); await a.gd('purse.add("carrot", 0.0)'); await kitchen(a); await press(a, '당근 수프 끓이기'); ok('his own', await until(async () => (await has(a, 'soup')) === 1, 12000));
  const c = await k.ask('/owner/export'); ok('a copy has the dishes', c.deeds?.some((q) => q.id === one && q.k === 'eat'));
  for (const [i, g] of [a, b].entries()) ok(`no errors in ${'ab'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
