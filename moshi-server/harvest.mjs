// node moshi-server/harvest.mjs <godot> : two real games and a real server on this computer, its clock set to the ninth of October, behind the shops.
// One hangs a carrot with one word; the other adds theirs, both at once think better of it, the server falls over in between; a week later the line is gone and the pages are still their own.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const at = (d, h) => { k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${Date.UTC(2027, 9, d, h - 9) - Date.now()}`]; };
const his = 'name-2027-dowon', line = (g) => g.gd(`shared.books.get("${his}")`), deed = (g) => g.gd(`purse.mine().get("deeds", {}).get("${his}")`);
const flat = (o) => (o && typeof o === 'object' && !Array.isArray(o) ? Object.entries(o).sort() : o), same = (a, b) => JSON.stringify(flat(a)) === JSON.stringify(flat(b)), press = (g, n) => g.gd(`book.stage.find_child("${n}", true, false).pressed.emit()`);
const open = async (g) => { await g.gd('stop()'); ok('the line is there', await until(() => g.gd('harvest.n != null'))); await g.gd('go(harvest.TABLE + Vector2(-0.5, 1.3))'); const w = await until(async () => { const o = await g.gd('nearest()'); return o?.[0] === 'name' && o; }); ok(`the table: ${JSON.stringify(w || await g.gd('nearest()'))}`, !!w); await g.gd('doing("act")'); ok('the page', await until(async () => (await g.gd('book.mode')) === 'name' && (await g.gd('book.visible')))); };
try {
  at(9, 14); await serve();
  const [a, b] = await Promise.all([game('a'), game('b')]), [ca, cb] = [(await owner('invite', 'dowon')).code, (await owner('invite', 'chaerin')).code];
  await Promise.all([letter(a, ca), letter(b, cb)]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,chaerin');
  await open(a); await press(a, 'Word16'); await press(a, 'Hang'); ok('it hangs at both', await until(async () => same(await line(a), { dowon: 'c16o' }) && same(await line(b), { dowon: 'c16o' }))); await a.gd('book.close()');
  await open(b); await press(b, 'Of_dowon'); await press(b, 'Word8'); await press(b, 'Add'); ok('a word more, at both', await until(async () => same(await line(a), { dowon: 'c16o', chaerin: '08' }) && same(await line(b), await line(a))));
  ok('on both pages', await until(async () => (await deed(a))?.with?.[0] === 'chaerin:08' && same(await deed(b).then((q) => [q.v, q.with]), ['08', ['dowon']])));
  ok('the strips hang there', await until(async () => (await a.gd('harvest.pics.dowon.o.words.size()')) === 2 && (await b.gd('harvest.pics.dowon.o.words.size()')) === 2));
  // he closes it in the same breath as she thinks of another word: whichever comes first, both see the same
  await open(a); await press(a, 'Room'); await press(b, 'Word10'); await Promise.all([press(a, 'Hang'), press(b, 'Add')]); await nap(1500);
  { const [x, y] = [await line(a), await line(b)]; ok(`the same at both: ${JSON.stringify([x, y])}`, same(x, y) && x.dowon === 'c16x' && ['08', '10'].includes(x.chaerin) && Object.keys(x).length === 2); }
  await a.gd('book.close()'); await b.gd('book.close()');
  k.kill(); await nap(800); at(14, 22); await serve(); ok('back again', await until(async () => (await a.look()).state === 'on' && (await b.look()).state === 'on', 40000)); ok('all still hangs', (await line(a))?.dowon === 'c16x' && same(await line(a), await line(b)));
  k.kill(); await nap(800); at(15, 9); await serve(); ok('and again', await until(async () => (await a.look()).state === 'on' && (await b.look()).state === 'on', 40000));
  ok('taken in after the week', await until(async () => (await a.gd('shared.books.has("name-2027-dowon")')) === false)); await a.gd('stop()'); await a.gd('go(Vector2(0, 30))'); ok('nothing stands there', await until(() => a.gd('harvest.n == null'))); ok('the pages are their own', (await deed(a)).v === 'c16x' && (await deed(b)).with[0] === 'dowon');
  for (const [i, g] of [a, b].entries()) ok(`no errors in ${'ab'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
