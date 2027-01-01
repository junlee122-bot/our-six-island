// node moshi-server/museum.mjs <godot> : two friends bring the same fish to the museum in the same moment. Two real games and a real server on this computer.
// One stands there under one name, the other is in its bag again; then the server falls over before the word comes back; a third comes later and sees the same. Umbrellas too.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const n = (g, w) => g.gd(`play.have("${w}")`);
const at = async (g) => { await g.gd('stop()'); await g.gd('go(shop.base("museum") + Vector2(0, 0.2))'); await until(() => g.gd('shop.id == "museum" and shop.room != null'), 15000); };
const stand = (g, w) => g.gd(`hall.who("${w}")`), free = (g) => until(() => g.gd('hall.gift().is_empty()'), 20000), body = (g, w) => g.gd(`shop.room.cases["${w}"][2] != null`);
try {
  await serve(); const [a, b] = await Promise.all([game('a'), game('b')]), codes = [(await owner('invite', 'dowon')).code, (await owner('invite', 'minseo')).code, (await owner('invite', 'chaerin')).code];
  await Promise.all([letter(a, codes[0]), letter(b, codes[1])]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,minseo');
  for (const g of [a, b]) ok('told what stands there, and it is empty', await until(() => g.gd('hall.heard and hall.all().is_empty()')));
  await Promise.all([a, b].map(at)); for (const [i, g] of [a, b].entries()) await g.gd(`purse.add("carp", ${40 + i}.0)`);
  await Promise.all([a, b].map((g) => g.gd('hall.give(["carp"])'))); ok('both have had their answer', (await Promise.all([a, b].map(free))).every(Boolean));
  const left = [await n(a, 'carp'), await n(b, 'carp')], who = await stand(a, 'carp'); ok(`one of the two is gone: ${left}, under the name of ${who}`, left[0] + left[1] === 1 && who.length === 1 && who[0] === (left[0] ? 'minseo' : 'dowon'));
  ok('the same at both, and it swims there', await until(async () => JSON.stringify(await stand(b, 'carp')) === JSON.stringify(who) && (await body(a, 'carp')) && (await body(b, 'carp'))));
  const late = left[0] ? a : b; ok('as long as it was when it came back', (await late.gd('purse.mine().bag[0].cm')) === (left[0] ? 40 : 41)); ok('and it is not taken again', (await late.gd('hall.has("carp")')) === true);
  // different things in one moment
  await a.gd('purse.add("shell", 0.0)'); await b.gd('purse.add("mackerel", 33.0)'); await Promise.all([a.gd('hall.give(["shell"])'), b.gd('hall.give(["mackerel"])')]); await Promise.all([a, b].map(free));
  ok('both stand at both', await until(async () => (await Promise.all([a, b].map((g) => g.gd('hall.all().keys().size()')))).join() === '3,3'));
  // one of those with no stand: a goldfish from each, into the pond under the floor. The later one is told who was first and has its own back, to the millimetre, once
  await a.gd('purse.add("goldfish", 9.4)'); await b.gd('purse.add("goldfish", 12.7)'); await Promise.all([a, b].map((g) => g.gd('hall.give(["goldfish"])'))); await Promise.all([a, b].map(free));
  const gold = [await n(a, 'goldfish'), await n(b, 'goldfish')], first = await stand(a, 'goldfish'), cms = async (g) => (await g.gd('purse.mine().bag')).filter((q) => q.k === 'goldfish').map((q) => [q.n, q.cm]); ok(`one goldfish is gone: ${gold}, ${first}`, gold[0] + gold[1] === 1 && first.join() === (gold[0] ? 'minseo' : 'dowon'));
  ok('with its own length', JSON.stringify(await cms(gold[0] ? a : b)) === (gold[0] ? '[[1,9.4]]' : '[[1,12.7]]')); await nap(1500); ok('and only once', JSON.stringify(await cms(gold[0] ? a : b)) === (gold[0] ? '[[1,9.4]]' : '[[1,12.7]]') && (await (gold[0] ? a : b).gd('hall.gift().is_empty()')));
  ok('it swims in the pond at both', await until(async () => (await Promise.all([a, b].map((g) => g.gd('shop.room.pond.kinds.has("goldfish")')))).every(Boolean)));
  // the line breaks with something on its way
  await a.gd('purse.add("conch", 0.0)'); k.kill(); await a.gd('hall.give(["conch"])'); await nap(1500);
  const held = await a.gd('hall.gift()'), bag = await n(a, 'conch'); ok(`in the bag or on its way, not both: ${bag} ${JSON.stringify(held)}`, bag + (held.l?.length ?? 0) === 1);
  await serve(); ok('back again', await until(async () => (await a.look()).state === 'on' && (await b.look()).state === 'on', 40000));
  if (bag) await a.gd('hall.give(["conch"])'); ok('it stands there once', (await free(a)) && (await n(a, 'conch')) === 0 && (await until(async () => (await stand(b, 'conch')).join() === 'dowon')));
  // his umbrella, as she sees it
  await a.gd('purse.mine().own.append("brolly:navy2")'); await a.gd('me.set("brolly", "navy2")'); await a.gd('put_on(me)'); ok('she sees the colour he bought', await until(() => b.gd('net.mates.dowon.fig.wears.get("brolly") == "navy2"'), 8000));
  // somebody who was not there
  await b.quit(); const c = await game('c'); await letter(c, codes[2]); ok('a third is in', (await inside(c))?.who === 'chaerin'); const all = JSON.stringify(await a.gd('hall.all()'));
  ok(`and finds the same: ${all}`, await until(async () => JSON.stringify(await c.gd('hall.all()')) === all)); ok('nothing of it is in the own page', (await c.gd('purse.museum.is_empty()')) === true);
  const copy = await k.ask('/owner/export'); ok('a copy has the museum', Array.isArray(copy.shown) && copy.shown.length === 5);
  for (const [i, g] of [a, c].entries()) ok(`no errors in ${'ac'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
