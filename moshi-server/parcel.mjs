// node moshi-server/parcel.mjs <godot> : from friend to friend, once. Two real games and a real server on this computer: an envelope, its way back, a full bag, the server falling over in between,
// two hands at one envelope; a swap changed at the last moment, and one settled while a line is down; and then the older page of another computer, chosen over the newer one.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const n = (g, w) => g.gd(`play.have("${w}")`), beom = (g) => g.gd('purse.mine().beom'), on = async (g) => (await g.look()).state === 'on', now = (g) => g.gd('parcel.now'), out = (g) => g.gd('parcel.out()');
const give = (g, what, cm = 0, times = 1) => Promise.all(Array.from({ length: times }, () => g.gd(`purse.add("${what}", ${cm.toFixed(1)})`)));
const press = async (g, name) => { const q = `book.stage.find_child("${name}", true, false)`; const yes = await until(() => g.gd(`${q} != null and not ${q}.disabled`)); if (!yes) return ok(`${name} can be pressed`, false); await g.gd(`${q}.emit_signal("pressed")`); };
const both = (x, y, w) => Promise.all([n(x, w), n(y, w)]), quiet = (g) => until(async () => !(await g.gd('parcel.busy')) && !(await out(g)).id && (await now(g)).no <= (await g.gd('parcel.tab()')), 20000), flush = (g) => g.gd('net.page.set("t", 99.0)');
const door = async (g) => { for (let i = 0; i < 4; i++) { await g.gd('title._knock()'); const l = await until(async () => { const q = await g.look(); return q.step !== 'asking' && q; }, 20000); if (l?.step !== 'far') return; } };
try {
  await serve(); let [a, b] = await Promise.all([game('a'), game('b')]); const codes = [(await owner('invite', 'dowon')).code, (await owner('invite', 'minseo')).code];
  await Promise.all([letter(a, codes[0]), letter(b, codes[1])]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'dowon,minseo'); await a.gd('stop()'); await b.gd('stop()');
  ok('told how it stands', await until(async () => (await a.gd('parcel.heard')) && (await b.gd('parcel.heard'))));
  // ---- by the buttons: two carp of four to the other one
  for (const cm of [50, 41.5, 30, 38]) await give(a, 'carp', cm);
  await a.gd('open_book("bag")'); await press(a, 'Friend'); await press(a, 'To_minseo'); await press(a, 'More'); await press(a, 'Send'); ok('out of the bag at once', (await n(a, 'carp')) === 2);
  ok('it lies there for her', await until(async () => (await now(b)).in?.length === 1)); ok('settled here', await quiet(a)); ok('and nothing is in her bag yet', (await n(b, 'carp')) === 0);
  let id = (await now(b)).in[0].id; await b.gd('open_book("parcel")'); await press(b, `Take_${id}`); ok('taken', await until(async () => (await n(b, 'carp')) === 2)); ok('the two smaller ones, as long as they were', JSON.stringify(await b.gd('purse.lengths(purse.mine().bag[0])')) === '[38,30]'); ok('and he keeps the longest', (await a.gd('purse.mine().bag[0].cm')) === 50);
  ok('he hears that it was opened', await until(async () => !(await now(a)).out?.length)); ok('a fish of hers by gift is no catch of hers', (await b.gd('purse.mine().best.has("carp")')) === false);
  await a.gd('book.close()'); await b.gd('book.close()');
  // ---- asked again, by another hand and another name
  await b.gd(`parcel.ask({"op": "take", "id": "${id}"})`); await quiet(b); await a.gd(`parcel.ask({"op": "home", "id": "${id}"})`); await quiet(a); ok('nothing comes of it', (await both(a, b, 'carp')).join() === '2,2');
  // ---- both reach for it at once: he fetches it back, she takes it
  await give(a, 'apple', 0, 3); let sum = 0;
  for (let i = 0; i < 5; i++) {
    await a.gd('parcel.send("minseo", "apple", 1)'); id = (await until(async () => (await now(b)).in?.[0]))?.id; await quiet(a);
    await Promise.all([a.gd(`parcel.home("${id}")`), b.gd(`parcel.take("${id}")`)]); await quiet(a); await quiet(b); await until(async () => !(await now(b)).in?.length && !(await now(a)).out?.length);
    const q = await both(a, b, 'apple'); sum += q[0] + q[1]; if (q[0] === 0) { await give(a, 'apple'); await b.gd('purse.use("apple", 1)'); }
  }
  ok(`five times one of the two had it: ${sum}`, sum === 15);
  // ---- with thanks, and into the bag again
  await give(a, 'shell', 0, 2); await a.gd('parcel.send("minseo", "shell", 2)'); id = (await until(async () => (await now(b)).in?.[0])).id; await b.gd(`parcel.refuse("${id}")`); ok('sent back', await until(async () => (await now(a)).out?.[0]?.back === true)); ok('and waits for him', (await n(a, 'shell')) === 0); await a.gd(`parcel.home("${id}")`); ok('fetched', await until(async () => (await n(a, 'shell')) === 2));
  // ---- a full bag
  await b.gd('t_full()');
  await a.gd('parcel.send("minseo", "shell", 2)'); id = (await until(async () => (await now(b)).in?.[0])).id; await b.gd(`parcel.take("${id}")`); await nap(600); ok('no room for both: it stays shut', (await now(b)).in.length === 1 && (await n(b, 'shell')) === 19);
  await b.gd('purse.use("shell", 1)'); await b.gd(`parcel.take("${id}")`); ok('then there is', await until(async () => (await n(b, 'shell')) === 20)); await b.gd('purse.mine().set("bag", [])'); await b.gd('keep()');
  // ---- the server falls over right after it has left the bag
  await give(a, 'honey', 0, 2); k.kill(); await a.gd('parcel.send("minseo", "honey", 2)'); await nap(1500); ok('in the bag or on its way, never both', (await n(a, 'honey')) + ((await out(a)).i?.[1] ?? 0) === 2);
  await serve(); ok('back again', await until(async () => (await on(a)) && (await on(b)), 40000)); if (await n(a, 'honey')) await a.gd('parcel.send("minseo", "honey", 2)'); id = (await until(async () => (await now(b)).in?.[0], 20000))?.id; ok('one envelope, once', !!id && (await now(b)).in.length === 1 && (await n(a, 'honey')) === 0);
  // ---- he closes his game on the way, and she takes it meanwhile
  await quiet(a); await flush(a); await until(async () => !(await a.gd('net.page.owed'))); await a.quit(); await b.gd(`parcel.take("${id}")`); ok('she has it, with him gone', await until(async () => (await n(b, 'honey')) === 2)); a = await game('a'); await door(a); ok('he is back', await inside(a)); await a.gd('stop()'); await quiet(a); ok('and has none', (await n(a, 'honey')) === 0);
  // ---- hands for hands, by the buttons
  await give(a, 'bread_salt', 0, 1).catch(() => 0); await give(a, 'apple', 0, 3); await b.gd('purse.mine().set("beom", 900)'); await a.gd('purse.mine().set("beom", 1000)'); const had = await n(a, 'apple'), hers = await n(b, 'apple');
  await b.gd('go(P.p)'); await a.gd('go(P.p)'); await a.gd('open_book("parcel")'); await press(a, 'To_minseo'); await press(a, 'Swap'); ok('a table for two', await until(async () => (await now(b)).swap?.with === 'dowon')); await b.gd('open_book("parcel")');
  for (let i = 1; i <= 3; i++) { await press(a, 'Put_apple'); await until(async () => (await now(a)).swap.mine.i[0]?.[1] === i && !(await a.gd('parcel.busy'))); }
  for (let i = 1; i <= 2; i++) { await press(b, 'Beom100'); await until(async () => (await now(b)).swap.mine.b === i * 100 && !(await b.gd('parcel.busy'))); }
  ok('each sees what the other lays out', await until(async () => (await now(a)).swap.theirs.b === 200 && (await now(b)).swap.theirs.i[0]?.[1] === 3)); await press(a, 'Yes'); ok('his yes', await until(async () => (await now(b)).swap.yes?.join() === 'dowon')); ok('and his apples are out of the bag', (await n(a, 'apple')) === had - 3);
  await press(b, 'Beom10'); ok('210 now: his yes is gone', await until(async () => (await now(a)).swap.theirs.b === 210 && !(await now(a)).swap.yes.length)); ok('and his apples are his again', await until(async () => (await n(a, 'apple')) === had, 12000));
  await Promise.all([press(a, 'Yes'), press(b, 'Yes')]); ok('both at once: done', await until(async () => (await n(b, 'apple')) === hers + 3 && (await beom(a)) === 1210, 20000)); await quiet(a); await quiet(b); ok(`and once: ${await beom(a)} ${await beom(b)}`, (await beom(a)) === 1210 && (await beom(b)) === 690 && (await n(a, 'apple')) === had - 3 && (await n(b, 'apple')) === hers + 3 && !(await now(a)).swap.id);
  await a.gd('book.close()'); await b.gd('book.close()');
  // ---- settled while his game is shut: he finds it when he comes back
  await give(a, 'glass', 0, 1); await a.gd('parcel.begin("minseo")'); await until(async () => (await now(b)).swap?.id); await a.gd('parcel.lay([["glass", 1]], 0)'); await until(async () => (await now(b)).swap.theirs.i.length === 1); await b.gd('parcel.lay([], 90)'); await until(async () => (await now(a)).swap.theirs.b === 90 && !(await a.gd('parcel.busy')));
  await a.gd('parcel.agree()'); await until(async () => (await now(b)).swap.yes?.length === 1); await b.gd('parcel.agree()'); await nap(150); await a.quit(); await quiet(b); const q = { glass: await n(b, 'glass'), beom: await beom(b) }; ok(`one way or the other: ${JSON.stringify(q)}`, (q.glass === 1 && q.beom === 600) || (q.glass === 0 && q.beom === 690));
  a = await game('a'); await door(a); ok('in again', await inside(a)); await a.gd('stop()'); await quiet(a); ok('the same is so with him', await until(async () => (await n(a, 'glass')) === 1 - q.glass && (await beom(a)) === (q.glass ? 1300 : 1210)));
  // ---- an older page over a newer one. He has a second computer; what he gives away there is not in the bag of the first
  await a.gd('purse.add("carp", 60.0)'); await a.gd('purse.add("conch", 0.0)'); await a.gd('keep()'); await flush(a); await until(async () => !(await a.gd('net.page.owed')) && !(await a.gd('net.page.busy'))); const carps = await n(a, 'carp'), old = await n(b, 'carp'); await a.quit(); await nap(400);
  const c = await game('c'); await letter(c, (await owner('invite', 'dowon')).code); ok('the second computer', await inside(c)); await c.gd('stop()'); ok('with the same bag', await until(async () => (await n(c, 'carp')) === carps && (await n(c, 'conch')) === 1));
  await c.gd(`parcel.send("minseo", "carp", ${carps})`); id = (await until(async () => (await now(b)).in?.[0]))?.id; await b.gd(`parcel.take("${id}")`); await until(async () => (await n(b, 'carp')) === old + carps); await quiet(c);
  await c.gd('hall.give(["conch"])'); ok('and a conch to the museum', await until(async () => (await c.gd('hall.who("conch")')).join() === 'dowon' && (await c.gd('hall.gift().is_empty()')), 20000)); await flush(c); await until(async () => !(await c.gd('net.page.owed')) && !(await c.gd('net.page.busy'))); await c.quit(); await nap(400);
  a = await game('a'); await a.gd('purse.mine().set("beom", 4321)'); await a.gd('keep()'); await door(a); ok('two pages, and he is asked', await until(async () => (await a.look()).step === 'two')); ok(`the older one has them all: ${await n(a, 'carp')} of ${carps}, ${await n(a, 'conch')}`, (await n(a, 'carp')) === carps && (await n(a, 'conch')) === 1);
  await a.gd('title._choose(false)'); ok('he takes the older one', await inside(a)); await a.gd('stop()'); ok('what he gave away is not in the bag again', await until(async () => (await n(a, 'carp')) === 0, 20000)); ok('nor what stands in the museum', await until(async () => (await n(a, 'conch')) === 0, 20000)); ok('the rest of that page is as it was', (await beom(a)) === 4321 && (await n(b, 'carp')) === old + carps);
  const copy = await k.ask('/owner/export'); ok(`a copy has it all: ${copy.lines?.length} lines, ${copy.parcels?.length} envelopes, ${copy.swaps?.length} swaps`, copy.lines?.length > 10 && copy.parcels?.length >= 9 && copy.swaps?.length === 2);
  for (const [i, g] of [a, b, c].entries()) ok(`no errors in ${'abc'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
