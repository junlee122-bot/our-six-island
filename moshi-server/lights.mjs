// node moshi-server/lights.mjs <godot> : ninety seconds of the twelfth of August with two real games and a real server on this computer, its clock set to ten to nine.
// One folds a butterfly and sends it; the other picks a shape; the row is the same at both; each lays a colour on the water; one is cut off and comes back in the middle of it; both have it in their notes.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const shift = Date.UTC(2027, 7, 12, 11, 49, 10) - Date.now(), A = '0f80' + '1n61' + '2gb2'; // ten past, 20:49
const press = (g, n) => g.gd(`book.stage.find_child("${n}", true, false).pressed.emit()`);
const did = (g) => g.gd('lights.tonight().get("did", {})'), since = (g) => g.gd('lights.since(lights.tonight())'), row = (g) => g.gd('t_row()');
const word = async (g) => (await g.gd('nearest()'))?.[1];
const till = async (g, t) => { for (;;) { const s = await since(g); if (s >= t) return; await nap(Math.min(2000, (t - s) * 1000 + 20)); } };
try {
  k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${shift}`]; await serve();
  const [a, b] = await Promise.all([game('a'), game('b')]), [ca, cb] = [(await owner('invite', 'dowon')).code, (await owner('invite', 'chaerin')).code];
  await Promise.all([letter(a, ca), letter(b, cb)]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,chaerin');
  for (const g of [a, b]) { await g.gd('stop()'); ok('the stand is there', await until(() => g.gd('lights.n != null'))); await g.gd('go(lights.STAND + Vector2(0, 1.3))'); ok(`it can be opened: ${await word(g)}`, await until(async () => (await word(g)) === '하늘에 보낼 모양 고르기')); await g.gd('doing("act")'); ok('open', await until(() => g.gd('book.visible and book.mode == "lights"'))); }
  // dowon folds one at the stand
  await press(a, 'Fold'); ok('the cloth', (await a.gd('book.mode')) === 'fold'); await a.gd(`t_petals("${A}")`); await press(a, 'Fold'); await press(a, 'Done'); ok('chosen', (await a.gd('book.mode')) === 'lights'); ok('it may be sent now', await a.gd('book.stage.find_child("Send", true, false) != null')); await press(a, 'Send');
  await press(b, 'Shape1'); await press(b, 'Send');
  ok('both have both', await until(async () => { const s = await Promise.all([did(a), did(b)]); return s.every((d) => d.send?.dowon === A && d.send?.chaerin === 'ring'); }));
  for (const g of [a, b]) { await g.gd('book.close()'); await g.gd('go(lights.SPOT)'); }
  await till(a, -20); for (const g of [a, b]) { ok(`first one looks out over the sea: ${await word(g)}`, await until(async () => (await word(g)) === '바다 쪽 바라보기')); await g.gd('doing("act")'); }
  await till(a, 22); const [ra, rb] = await Promise.all([row(a), row(b)]); ok(`one row at both: ${JSON.stringify(ra?.slice(0, 3))}`, ra?.length > 10 && JSON.stringify(ra) === JSON.stringify(rb));
  ok('whose order: as they were sent', ra[0][2] === 'dowon' && ra[1][2] === 'chaerin'); const [sa, sb] = await Promise.all([since(a), since(b)]); ok(`their clocks: ${(sb - sa).toFixed(2)} s apart`, Math.abs(sa - sb) < .4);
  for (const [g, c] of [[a, 'violet'], [b, 'honey']]) { ok(`the ripples: ${await word(g)}`, await until(async () => (await word(g)) === '물결에 색 보태기')); await g.gd('doing("act")'); ok('colours', await until(() => g.gd('lights.bar != null'))); await g.gd(`lights.bar.find_child("Wave_${c}", true, false).pressed.emit()`); }
  ok('both colours at both', await until(async () => { const s = await Promise.all([did(a), did(b)]); return s.every((d) => d.wave?.dowon === 'violet' && d.wave?.chaerin === 'honey'); }));
  k.kill(); await nap(500); k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${shift}`]; ok('it goes on while the line is down', (await a.gd('lights.stage != null and lights.stage.visible')) === true); await serve();
  ok('back in the middle of it', await until(async () => (await a.look()).state === 'on' && (await b.look()).state === 'on', 40000)); ok('nothing was lost', JSON.stringify(await did(a)) === JSON.stringify(await did(b)) && (await did(a)).wave?.dowon === 'violet');
  await till(a, 70); ok(`both saw it: ${JSON.stringify((await did(a)).see)}`, await until(async () => { const s = (await did(a)).see ?? {}; return s.dowon && s.chaerin; }));
  const page = (g) => g.gd('purse.mine().get("deeds", {})'), id = await a.gd('lights.tonight().id');
  for (const [g, v, w] of [[a, `${A}/violet`, 'chaerin'], [b, 'ring/honey', 'dowon']]) { ok(`in the notes, with ${w}`, await until(async () => { const o = (await page(g))[id]; return o?.v === v && o.with.join() === w; })); const p = (await page(g))['paper-2027']; ok(`a paper: ${JSON.stringify(p)}`, p?.v === v.split('/')[0] && p.with.length === 2); }
  await till(a, 112); ok('and it is over', await until(async () => (await a.gd('lights.stage == null')) && (await b.gd('lights.stage == null'))));
  for (const [i, g] of [a, b].entries()) ok(`no errors in ${'ab'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
