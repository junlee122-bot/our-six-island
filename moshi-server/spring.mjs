// node moshi-server/spring.mjs <godot> : an afternoon under the cherry trees with two real games and a real server on this computer, its clock set to the tenth of April.
// One folds and hangs; the other sees it, borrows half of it and hangs theirs; the server falls over; a week later the line has been taken in and the pages are still their own.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const at = (d, h) => { k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${Date.UTC(2027, 3, d, h - 9) - Date.now()}`]; };
const line = (g) => g.gd('shared.books.get("wing-2027")'), mine = (g) => g.gd('purse.mine().get("deeds", {}).get("wing-2027")'), hung = (g) => g.gd('spring.cloths.keys()');
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const A = '0f80' + '1n61' + '2gb2', B = '20p1' + '3g83' + '0fg0' + '1kk4';
const open = async (g) => { await g.gd('stop()'); ok('the mat is there', await until(() => g.gd('spring.n != null'))); await g.gd('go(spring.AT + Vector2(0, 1))'); { const w = await until(async () => { const o = await g.gd('nearest()'); return o?.[1] === '꽃잎 접기' && o; }); ok(`petals lie there: ${JSON.stringify(w || [await g.gd('nearest()'), await g.gd('P.p'), await g.gd('shared.books'), await g.gd('spring.n != null')])}`, !!w); } await g.gd('doing("act")'); ok('the cloth opens', await until(async () => (await g.gd('book.mode')) === 'fold' && (await g.gd('book.visible')))); };
const press = (g, n) => g.gd(`book.stage.find_child("${n}", true, false).pressed.emit()`);
try {
  at(10, 14); await serve();
  const [a, b] = await Promise.all([game('a'), game('b')]), [ca, cb] = [(await owner('invite', 'dowon')).code, (await owner('invite', 'chaerin')).code];
  await Promise.all([letter(a, ca), letter(b, cb)]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,chaerin');
  await open(a); await a.gd(`t_petals("${A}")`); await press(a, 'Fold'); ok('his page', same((await mine(a))?.v, A)); await press(a, 'Hang');
  ok('on the line at both', await until(async () => same(await line(a), { dowon: A }) && same(await line(b), { dowon: A })));
  await a.gd('book.close()'); await open(b); ok('her sheet offers his half', await b.gd('book.stage.find_child("Half_dowon", true, false) != null')); await press(b, 'Half_dowon'); await b.gd(`t_petals("${B}")`); await press(b, 'Fold');
  ok('both halves on her page', same(await mine(b).then((q) => [q?.v, q?.with]), [B, [`dowon:${A}`]])); await press(b, 'Hang'); await b.gd('book.close()');
  ok('two cloths, at both', await until(async () => (await hung(a)).sort().join() === 'chaerin,dowon' && (await hung(b)).sort().join() === 'chaerin,dowon'));
  // he folds a new one: her page keeps the half she had
  await open(a); await a.gd(`t_petals("${B}")`); await press(a, 'Fold'); await press(a, 'Hang'); await a.gd('book.close()');
  ok('changed at both', await until(async () => (await line(b)).dowon === B)); ok('but not on her page', (await mine(b)).with[0] === `dowon:${A}`);
  k.kill(); await nap(800); at(14, 23); await serve(); ok('back again', await until(async () => (await a.look()).state === 'on' && (await b.look()).state === 'on', 40000)); { const l = await line(a); ok(`all still hangs: ${JSON.stringify(l)}`, l?.dowon === B && l?.chaerin === B); }
  k.kill(); await nap(800); at(15, 9); await serve(); ok('and again', await until(async () => (await a.look()).state === 'on' && (await b.look()).state === 'on', 40000));
  ok(`taken in after the week`, await until(async () => (await a.gd('shared.books.has("wing-2027")')) === false)); await a.gd('stop()'); await a.gd('go(Vector2(0, 30))'); ok('nothing stands there', await until(async () => (await a.gd('spring.n == null')))); ok('the pages are their own', (await mine(a)).v === B && (await mine(b)).v === B);
  for (const [i, g] of [a, b].entries()) ok(`no errors in ${'ab'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
