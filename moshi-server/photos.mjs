// node moshi-server/photos.mjs <godot> : pictures in the hall. Three real games and a real server on this computer: three stand together and one picture comes of it, it hangs only when all three have
// said so, a fourth who was not in it learns of it only then, one takes it down and it goes with its note and nothing else; a server that falls over in between; an older page; a copy put back.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const press = async (g, name) => { const q = `book.stage.find_child("${name}", true, false)`; const yes = await until(() => g.gd(`${q} != null and not ${q}.disabled`)); if (!yes) return ok(`${name} can be pressed on ${await g.gd('book.mode')}`, false); await g.gd(`${q}.emit_signal("pressed")`); };
const on = async (g) => (await g.look()).state === 'on', hall = (g, x) => g.gd(`go(shop.base("hall") + Vector2(${x}, -1.0))`), sit = (g) => g.gd('album.sit'), all = async (g, x, f) => ((await g.gd(`album.${x}`)) ?? []).map(f), mine = (g) => all(g, 'mine', (q) => q.id), wall = (g) => all(g, 'wall', (q) => [q.id, q.slot]), notes = (g) => all(g, 'notes', (q) => q.words);
const is = (g, x) => until(() => g.gd(x)), page = (g, p) => g.gd(`open_book("${p}")`);
const raw = async () => JSON.stringify(await k.ask('/owner/export'));
try {
  await serve(); const names = ['dowon', 'minseo', 'minjae', 'chaerin'], [a, b, c, d] = await Promise.all(['a', 'b', 'c', 'd'].map((n) => game(n)));
  const codes = []; for (const n of names) codes.push((await owner('invite', n)).code);
  await Promise.all([a, b, c, d].map((g, i) => letter(g, codes[i]))); const l = await Promise.all([a, b, c, d].map(inside)); ok(`four are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === names.join());
  for (const g of [a, b, c, d]) await g.gd('stop()');
  ok('they know of pictures', await until(async () => (await Promise.all([a, b, c, d].map((g) => g.gd('album.up()')))).every(Boolean)));
  const up = async (g, x) => { await until(async () => { await g.gd('stop()'); await hall(g, x); await nap(600); return (await g.gd('shop.id')) === 'hall' && (await g.gd('nap.step')) === ''; }, 20000); }; await Promise.all([up(a, 0), up(b, -1), up(c, 1), up(d, 2.5)]); await nap(800); await until(async () => (await a.gd('album.near().size()')) === 3);
  // ---- three stand together, by the buttons; the fourth hears nothing of it
  const at = await b.gd('[P.p.x, P.p.y, c.yaw]');
  await page(a, 'camera'); await press(a, 'With_minseo'); await press(a, 'With_minjae'); await press(a, 'Call');
  ok('both are asked', (await is(b, '!album.sit.is_empty() and not album.sit.in')) && (await is(c, '!album.sit.is_empty() and not album.sit.in')));
  ok('and nothing opens before them', !(await b.gd('book.visible')) && !(await c.gd('talking')));
  ok('the fourth knows nothing', JSON.stringify(await sit(d)) === '{}');
  await page(b, 'camera'); await press(b, 'In'); await page(c, 'camera'); await press(c, 'In'); ok('three stand there', await until(async () => (await sit(a)).seats?.length === 3));
  await press(b, 'Face_glad'); await press(c, 'Face_wink'); await press(a, 'Face_oh'); await until(async () => (await sit(a)).seats.map((q) => q.face).sort().join() === 'glad,oh,wink');
  ok('not before all are ready', await a.gd('book.stage.find_child("Snap", true, false).disabled')); await press(b, 'Ready'); await press(c, 'Ready'); await press(a, 'Snap');
  ok('one picture in three albums', await until(async () => (await Promise.all([a, b, c].map(mine))).every((q) => q.length === 1))); const id = (await mine(a))[0];
  ok('the same one', (await Promise.all([a, b, c].map(mine))).every((q) => q[0] === id)); ok('and none in the fourth', (await mine(d)).length === 0 && (await wall(d)).length === 0);
  ok('with their own faces', (await a.gd('album.mine[0].slots')).map((q) => q.who + q.face).sort().join() === 'dowonoh,minjaewink,minseoglad');
  const then = await b.gd('[P.p.x, P.p.y, c.yaw]'); ok(`nobody was moved for it: ${at} ${then}`, at.every((v, i) => Math.abs(v - then[i]) < 0.02));
  for (const g of [a, b, c]) await g.gd('book.close()');
  // ---- may it hang? One yes is not two
  await a.gd(`album.ask("hang", "${id}", {"slot": 1, "frame": "oak"})`); ok('they are asked', (await is(b, '!album.asks().is_empty()')) && (await is(c, '!album.asks().is_empty()')));
  ok('the fourth is told nothing', (await wall(d)).length === 0 && !(await d.gd('album.news.size()')));
  await page(b, 'frames'); await press(b, 'Mine'); await press(b, 'Yes'); await until(async () => (await b.gd('album.asks().size()')) === 0); await nap(300); ok('one is missing', (await Promise.all([a, b, c, d].map(wall))).every((q) => !q.length));
  // the server falls over, and the question stands
  k.kill(); await nap(500); await serve(); ok('back again', await until(async () => (await Promise.all([a, b, c, d].map(on))).every(Boolean), 40000)); await until(async () => (await mine(c)).length === 1);
  await page(c, 'frames'); await press(c, 'Mine'); await press(c, 'Yes'); ok('now it hangs for everybody', await until(async () => (await Promise.all([a, b, c, d].map(wall))).every((q) => JSON.stringify(q) === `[["${id}",1]]`))); ok('in the room too', await is(d, 'shop.id == "hall" and album.hung.size() == 2'));
  for (const g of [b, c]) await g.gd('book.close()');
  // ---- a second one that hangs beside it, and words under both
  await d.gd('album.call_([])'); await until(async () => (await sit(d)).in); await d.gd('album.ask("snap", album.sit.id, {"rev": album.sit.rev, "wear": album.worn()})'); await until(async () => (await mine(d)).length === 1); const solo = (await mine(d))[0]; ok('nobody else knows of hers', (await mine(a)).length === 1);
  await d.gd(`album.ask("hang", "${solo}", {"slot": 2, "frame": "paper"})`); await until(async () => (await wall(a)).length === 2);
  await d.gd(`album.ask("note", "note-under-three", {"kind": "photo", "photo": "${id}", "words": "셋이 섰네"})`); await a.gd(`album.ask("note", "note-under-one", {"kind": "photo", "photo": "${solo}", "words": "혼자도 좋다"})`); await b.gd('album.ask("note", "note-of-the-day", {"kind": "day", "photo": "", "words": "오늘 바람이 좋아"})');
  ok('three notes for all', await until(async () => (await Promise.all([a, b, c, d].map(notes))).every((q) => q.length === 3)));
  // ---- one of the three takes it down, alone
  const copy = await k.ask('/owner/export'); await c.gd(`album.ask("down", "${id}")`);
  ok('that one is down, with what stood under it', await until(async () => (await Promise.all([a, b, c, d].map(wall))).every((q) => JSON.stringify(q) === `[["${solo}",2]]`) && (await Promise.all([a, b, c, d].map(notes))).every((q) => q.slice().sort().join() === '오늘 바람이 좋아,혼자도 좋다')));
  ok('the three still have it', (await Promise.all([a, b, c].map(mine))).every((q) => q.includes(id))); ok('and the fourth never had', !(await mine(d)).includes(id));
  // ---- one does not want to be in it at all
  await b.gd(`album.ask("gone", "${id}")`); ok('there is no such picture', await until(async () => (await Promise.all([a, b, c].map(mine))).every((q) => !q.length))); ok('nowhere on the island', !(await raw()).includes(id));
  // ---- somebody goes in the middle of it
  await a.gd('album.call_(["minseo"])'); await until(async () => (await sit(b)).id); await b.gd('album.ask("in", album.sit.id)'); await until(async () => (await sit(a)).seats?.length === 2); await b.quit(); ok('the other one stands there alone', await until(async () => (await sit(a)).seats?.length === 1)); await a.gd('album.ask("out", album.sit.id)'); await until(async () => JSON.stringify(await sit(a)) === '{}');
  ok('said no by walking out', await (async () => { await a.gd('album.call_(["minjae"])'); await until(async () => (await sit(c)).id); await c.gd('album.ask("in", album.sit.id)'); await until(async () => (await sit(c)).in); await c.gd('go(Vector2(0, 8))'); return until(async () => (await sit(a)).seats?.length === 1); })());
  ok('in a copy nothing hangs', copy.shots?.length === 2 && copy.notes?.length === 3 && !copy.sittings && copy.shots.every((q) => q.slot === 0 && q.sure === '[]'));
  // ---- a camera of your own, as the others see it in your hands
  for (const g of [a, c]) { await g.gd('album.sit and album.ask("out", album.sit.id)'); await g.gd('book.close()'); await g.gd('stop()'); } await up(a, 0); await up(c, 2);
  await a.gd('purse.mine().set("beom", 9000)'); await a.gd('frames.buy("cam")'); const hands = async () => { const h = await c.gd('[net.mates.dowon.fig.clip, net.mates.dowon.fig.tool_k]'); return Array.isArray(h) ? h : ['?', '?']; };
  await until(async () => (await hands())[0] === ''); await a.gd('snap.alone()'); await a.gd('snap.set("bare", true)');
  ok('they look through it', await until(async () => JSON.stringify(await hands()) === '["cam_look","camera"]', 15000)); await a.gd('snap.snap()');
  const saw = new Set(); await until(async () => { const h = await hands(); saw.add(h[0]); return h[0] === '' && h[1] === '' && saw.size > 2; }, 15000);
  ok(`click, a look at it, and away: ${[...saw]}`, ['cam_peek', 'cam_away', ''].every((q) => saw.has(q)));
  for (const [n, g] of Object.entries({ a, c, d })) ok(`${n}: no errors: ${g.errors.slice(0, 2)}`, !g.errors.length);
} catch (e) { ok(`it went through: ${e.stack}`, false); }
await k.done();
