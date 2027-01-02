// node moshi-server/homes.mjs <godot> : three real games and one home. What its owner puts where is what the others see, in the house and in the yard,
// while they are in it, while the owner is away, and after the line was lost; and nothing the others do changes any of it
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const HOME = 'homes.here';
/** What stands in minjae's home, by the book this game goes by; and what really stands in the room this game is in. */
const book = async (g) => JSON.stringify(await g.gd('homes.of("minjae").put')), size = (g) => g.gd('homes.of("minjae").size'), room = (g) => g.gd('t_room()'), yard = (g) => g.gd('t_yard("minjae")'), crops = (g) => g.gd('t_crops("minjae")');
/** The same but for the last millimetres: what is written down is rounded. */
const alike = (p, q) => { const [x, y] = [p, q].map((v) => JSON.stringify(v).split(/[\s",[\]]+/)); return x.length === y.length && x.every((w, i) => w === y[i] || Math.abs(w - y[i]) < 0.015); };
const same = async (what, f, gs, most = 25000) => { let l = []; const yes = await until(async () => { l = await Promise.all(gs.map(f)); return l.every((v) => alike(v, l[0])) && l; }, most); ok(`${what}: ${JSON.stringify(yes ? l[0] : l).slice(0, 300)}`, !!yes); return l[0]; };
const into = async (g, id = 'home4') => { await g.gd('stop()'); await g.gd(`go(shop.mats["${id}"])`); return until(async () => (await g.gd(HOME)) === id); }, soon = (g) => g.gd('net.page.set("t", 99.0)');
try {
  await serve(); const [a, b, c] = await Promise.all([game('a'), game('b'), game('c')]), code = async (w) => (await owner('invite', w)).code;
  const [ca, cb, cc] = [await code('minjae'), await code('jaemin'), await code('hohyeon')]; await Promise.all([letter(a, ca), letter(b, cb), letter(c, cc)]);
  const l = await Promise.all([a, b, c].map(inside)); ok(`three are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'minjae,jaemin,hohyeon');
  for (const g of [a, b, c]) await g.gd('stop()');
  await same('one yard, before anybody has touched it', yard, [a, b, c]);
  // the home is dressed and made larger while one of the others stands in it
  await a.gd('purse.mine().set("beom", 400000)'); await into(b); await into(a);
  for (const w of ['stool', 'piano', 'floorlamp', 'bigplant']) { ok(`buys ${w}`, await a.gd(`homes.buy("${w}")`)); ok(`and sets it down`, await a.gd(`homes.take_out("${w}")`)); }
  await soon(a); ok('six things stand there', (await room(a)).length === 6); await same('the one who is visiting sees them come', room, [a, b]); await same('and the one outside knows of them', book, [a, b, c]);
  ok('nobody but the owner moves them', !(await b.gd('homes.mine()')) && (await b.gd('haul.near(P.p, P.a, 4.0).is_empty()')));
  ok('the walls move out', await a.gd('homes.build("size")')); ok('and there is an upstairs', await a.gd('homes.build("up")')); await soon(a);
  await same('as large for everybody', size, [a, b, c]); ok('the visitor is still in it, on their feet', (await b.gd(HOME)) === 'home4' && (await b.gd('homes.shell("home4")')) === 'home2' && (await b.gd('Place.stand(P.p, 0.15)')) !== false);
  await a.gd('homes.dress("wall", "mint")'); await a.gd('homes.buy("bigplant")'); await a.gd('shop.climb(true)'); await until(async () => (await a.gd(HOME)) === 'up4'); await a.gd('homes.take_out("bigplant")'); await soon(a);
  await into(c, 'up4'); ok('two are upstairs', (await a.gd(HOME)) === 'up4' && (await c.gd(HOME)) === 'up4'); await same('and see the same there', room, [a, c]);
  await same('and downstairs', room, [b]); await into(a); await same('down again', room, [a, b]);
  // the room as it was kept (room_looks.gd): the others see it change once, whole, and hear nothing of the slots, their names or the stamp
  const L = 'homes.looks', put = (q, undo) => a.gd(`${L}.put(${q}, ${L}.plan(${q}), false, ${undo})`), full = (await room(a)).length; await a.gd('go(shop.mats["home4"])');
  ok('free to, once the door has shut', await until(async () => (await a.gd(`${L}.wait_()`)) === '')); ok('kept, and called something', await a.gd(`${L}.keep(0)`) && await a.gd(`${L}.call_it(0, "비밀 이름")`)); for (const w of ['piano', 'bigplant']) ok(`${w} put away`, await a.gd(`t_store("${w}")`)); await soon(a); await same('two fewer', room, [a, b]);
  ok('set up again in one go', await put(`${L}.slot(0)`, false)); await soon(a); ok('all of it', (await same('for the visitor too', room, [a, b])).length === full); ok('and turned back', await put(`${L}.back()`, true)); await soon(a); ok('once', (await same('for both', room, [a, b])).length === full - 2 && await a.gd(`${L}.back().is_empty()`));
  ok('no word of what was kept goes to a friend', !/비밀|slots|rooms|S39/.test(JSON.stringify(await b.gd('homes.seen')) + JSON.stringify(await c.gd('homes.seen')))); ok('a visitor can keep nothing here', !(await b.gd(`${L}.keep(0)`)));
  ok('the piano comes back', await put(`${L}.slot(0)`, false)); await soon(a); await same('as before', room, [a, b]);
  // the yard and what grows in it
  await a.gd('go(Vector2(1.0, 5.4))'); await until(async () => (await a.gd(HOME)) === ''); await a.gd('t_nudge()'); await a.gd('t_sow("radish")'); await soon(a);
  await same('the yard after something was moved', yard, [a, b, c]); await same('and what grows', crops, [a, b, c]);
  // painted outside: everybody sees the three colours, nobody hears what else was ever bought
  const coat = (g) => g.gd('paint.on("minjae")'); ok('painted', await a.gd('paint.put({"roof": "bay", "door": "honey", "wall": ""}, 3050)')); ok('and another roof, the first still owned', await a.gd('paint.put({"roof": "night", "door": "honey", "wall": ""}, 2800)')); await soon(a);
  await same('one home, one paint', coat, [a, b, c]); ok('laid on for the others', !!(await until(async () => (await b.gd('paint.laid.get(4, {})')).roof === 'night' && (await c.gd('paint.laid.get(4, {})')).door === 'honey')));
  ok('the other roof is the owner\'s own business', !JSON.stringify(await b.gd('homes.seen.get("minjae")')).includes('bay')); ok('and a visitor paints only their own', (await b.gd('paint.page().on.roof')) === '');
  // the owner goes; the visitor stays, and is not shut in
  await into(a); await into(b); await a.gd('title.open()'); ok('the owner is gone: asleep in bed', await until(async () => (await b.gd('homes.sleeper.get("who", "")')) === 'minjae')); await same('and all is as it was', room, [b]); const kept = await room(b);
  await b.gd('shop.doing("leave")'); ok('the visitor walks out of the door', await until(async () => (await b.gd(HOME)) === '')); await into(b); ok('and in again', JSON.stringify(await room(b)) === JSON.stringify(kept));
  await a.gd('title._knock()'); await inside(a); ok('the owner is back: nobody in the bed', await until(async () => (await b.gd('homes.sleeper.is_empty()')) === true));
  // the line is lost, and things have changed meanwhile
  await a.gd('stop()'); await into(a); k.kill(); await nap(800); ok('takes something away with nobody hearing it', await a.gd('t_store("stool")')); await serve();
  await until(async () => (await a.look()).state === 'on' && (await b.look()).state === 'on' && (await c.look()).state === 'on', 40000); await soon(a); await same('when the line is back they agree again', room, [a, b]); await same('and on the paint', coat, [a, b, c]); ok('without the stool', !JSON.stringify(await room(b)).includes('stool'));
  // whoever comes later, and at another computer
  await c.quit(); await nap(300); const d = await game('c'); await d.gd('title._knock()'); await inside(d); await into(d); await same('whoever comes later sees the same', room, [a, b, d]); await same('and the same paint', coat, [a, b, d]);
  // nothing of it is theirs
  const all = async () => (await k.ask('/owner/export')).books.map((q) => JSON.parse(q.page)); for (const g of [b, d]) { await g.gd('net.page.changed()'); await soon(g); } await until(async () => (await all()).length === 3, 30000); // each of the others has written a page of their own by now
  const pages = await all(), clean = pages.filter((p) => p.who !== 'minjae').map((p) => [p.who, p.mine.home.size, p.mine.home.up, p.mine.home.put.length, p.mine.yard.length, p.mine.crops.length]); ok(`and nobody else's page holds a word of it: ${JSON.stringify(clean)}`, clean.length === 2 && clean.every((q) => JSON.stringify(q.slice(1)) === '[0,false,2,0,0]')); ok('nor their own books', !(await b.gd('purse.all.has("minjae")')) && !(await d.gd('purse.all.has("minjae")')));
  for (const [i, g] of [a, b, c, d].entries()) ok(`no errors in ${'abcd'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
