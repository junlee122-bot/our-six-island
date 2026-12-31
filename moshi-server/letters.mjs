// node moshi-server/letters.mjs <godot> : two real games and a real server on this computer, its clock set to the twentieth of December, at the shelf by the post office.
// They write to each other, one thinks better of it at the last moment, the server falls over between the two yeses, both press at once; two letters arrive together. Then one opens hers beside him.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const at = (d, h) => { k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${Date.UTC(2027, 11, d, h - 9) - Date.now()}`]; };
const press = async (g, n) => { const yes = await until(() => g.gd(`book.stage.find_child("${n}", true, false) != null and not book.stage.find_child("${n}", true, false).disabled`)); if (!yes) return ok(`${n} can be pressed`, false); await g.gd(`book.stage.find_child("${n}", true, false).pressed.emit()`); };
const open = async (g) => { await g.gd('stop()'); ok('the shelf is there', await until(() => g.gd('letters.n != null'))); await g.gd('go(letters.SHELF + Vector2(-0.3, 1.0))'); ok('at the shelf', await until(async () => (await g.gd('nearest()'))?.[0] === 'letter')); await g.gd('doing("act")'); ok('the page', await until(async () => (await g.gd('book.mode')) === 'letter' && (await g.gd('book.visible')))); };
const pair = (g, w) => g.gd(`letters.pairs.get("${w}", {})`), box = (g) => g.gd('letters.box()'), on = async (g) => (await g.look()).state === 'on';
try {
  at(20, 14); await serve();
  const [a, b] = await Promise.all([game('a'), game('b')]), [ca, cb] = [(await owner('invite', 'dowon')).code, (await owner('invite', 'chaerin')).code];
  await Promise.all([letter(a, ca), letter(b, cb)]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,chaerin');
  await Promise.all([open(a), open(b)]); await Promise.all([press(a, 'Tab_friend'), press(b, 'Tab_friend')]); await Promise.all([press(a, 'Takes'), press(b, 'Takes')]);
  ok('both take letters', await until(async () => (await a.gd('letters.ready'))?.join() === 'chaerin' && (await b.gd('letters.ready'))?.join() === 'dowon'));
  await press(a, 'To_chaerin'); await press(b, 'To_dowon'); await press(a, 'Line0'); await press(a, 'Send'); ok('she hears that one lies there', await until(async () => (await pair(b, 'dowon'))?.n > 0)); ok('and not what it says', !JSON.stringify(await b.gd('letters.pairs')).includes('별은') && !JSON.stringify(await b.gd('purse.mine()')).includes('별은'));
  await press(b, 'Shape_g'); await press(b, 'Corner1'); await press(b, 'Line1'); await press(b, 'May'); await press(b, 'Send'); ok('two lie there', await until(async () => (await pair(a, 'chaerin'))?.n > 0));
  await press(a, 'Sure'); ok('his yes', await until(async () => (await pair(b, 'dowon'))?.theirs)); await press(b, 'Corner2'); await press(b, 'Send'); ok('another corner, and his yes is gone', await until(async () => (await pair(a, 'chaerin'))?.yes === false && (await pair(b, 'dowon'))?.theirs === false));
  await press(a, 'Sure'); ok('his yes to the new one', await until(async () => (await pair(b, 'dowon'))?.theirs));
  k.kill(); await nap(800); at(21, 9); await serve(); ok('back again', await until(async () => (await on(a)) && (await on(b)), 40000)); ok('all of it still lies there', await until(async () => (await pair(b, 'dowon'))?.theirs && (await pair(a, 'chaerin'))?.yes));
  ok('nothing was sent by one yes', !(await box(a)).length && !(await box(b)).length);
  await Promise.all([press(b, 'Sure'), press(b, 'Sure')].map((q) => q.catch(() => 0))); ok('two letters, together', await until(async () => (await box(a)).length === 1 && (await box(b)).length === 1));
  const [x, y] = [(await box(a))[0], (await box(b))[0]]; ok(`as they were written: ${x.v} ${x.s} / ${y.v} ${y.s}`, x.from === 'chaerin' && x.v.startsWith('g2') && x.s.startsWith('한 짝은') && y.from === 'dowon' && y.v.startsWith('s0') && y.s.startsWith('제일'));
  // he opens his beside her: she wrote it and said that it may be read
  await a.gd('book.close()'); await b.gd('book.close()');
  await a.gd('stop()'); await a.gd('go(letters.SHELF + Vector2(-0.3, 1.0))'); await b.gd('stop()'); await b.gd('go(letters.SHELF + Vector2(0.6, 1.6))'); await nap(600);
  await a.gd('doing("act")'); await until(() => a.gd('book.visible')); await press(a, 'Tab_got'); await press(a, `Got_${x.id}`); await press(a, 'Aloud'); await press(a, 'With_chaerin');
  ok('she is asked', await until(async () => (await b.gd('letters.shown'))?.[0]?.by === 'dowon')); ok('and may read along', (await b.gd('letters.shown'))[0].s.startsWith('한 짝은')); { const w = await until(async () => (await b.gd('letters.offer()'))?.[0] === 'letter_see', 6000); ok(`the key says so: ${JSON.stringify(w || [await b.gd('letters.offer()'), await b.gd('net.mates.dowon.p'), await b.gd('P.p'), await b.gd('letters.shown')])}`, w); }
  await b.gd('doing("act")'); ok('she sees it', await until(() => b.gd('book.visible'))); await press(a, 'Hide'); ok('put away: hers is shut', await until(async () => !(await b.gd('book.visible'))));
  await a.gd('book.close()'); k.kill(); await nap(800); at(27, 9); await serve(); ok('after the week', await until(async () => (await on(a)) && (await on(b)), 40000)); await a.gd('stop()'); await a.gd('go(Vector2(0, 30))'); ok('the shelf is gone', await until(() => a.gd('letters.n == null'))); ok('the letters are not', (await box(a)).length === 1 && (await box(b)).length === 1);
  for (const [i, g] of [a, b].entries()) ok(`no errors in ${'ab'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
