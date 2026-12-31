// node moshi-server/move.mjs <godot> : an island that begins with eight, three real games on it, and 나루 who moves in.
// Two ask in the same moment; the night goes by; the one who was not there comes in the morning; the server falls over; an older copy is put back.
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k; k.few = true;
const lives = (g) => g.gd('ledger.lives("naru")'), door = (g) => g.gd('shop.shut_doors.is_empty()'), coming = (g) => g.gd('story.stay.expected()'), all = async (what, f, gs, want, most = 20000) => { let l = []; const yes = await until(async () => { l = await Promise.all(gs.map(f)); return l.every((v) => v === want); }, most); ok(`${what}: ${JSON.stringify(l)}`, !!yes); };
const near = (n) => `bond.all().set("naru", {"n": ${n}, "met": 1, "last": 1, "day": -1, "up": 0, "hi": -1, "gift": -1, "said": {"known": 1}, "tastes": {}, "reached": {}, "stay": {"boat": 1, "pick": 0, "word": 1, "last": 1}})`;
try {
  await serve(); const [a, b] = await Promise.all([game('a'), game('b')]), code = async (w) => (await owner('invite', w)).code, [ca, cb, cc] = [await code('minjae'), await code('jaemin'), await code('hohyeon')];
  await Promise.all([letter(a, ca), letter(b, cb)]); const l = await Promise.all([a, b].map(inside)); ok(`two are in: ${l.map((q) => q?.who)}`, l.map((q) => q?.who).join() === 'minjae,jaemin'); for (const g of [a, b]) await g.gd('stop()');
  await all('eight live here', (g) => g.gd('ledger.live.size()'), [a, b], 8); await all('no door at the empty house', door, [a, b], false); await all('차롱 goes home at night', (g) => g.gd('ledger.lives("charong")'), [a, b], false);
  // not close enough, and then both at once: their pages go before them
  await a.gd(near(9)); await a.gd('keep()'); await a.gd('story.stay.flip()'); await until(async () => !(await a.gd('story.stay.asking'))); await nap(300); ok('nine is not enough, whatever the game thinks', !(await coming(a)) && (await a.gd('story.stay.may_flip()')));
  for (const g of [a, b]) { await g.gd(near(20)); await g.gd('keep()'); } await Promise.all([a, b].map((g) => g.gd('story.stay.flip()'))); await all('two ask in the same moment, and both see the flag', coming, [a, b], true);
  const copy = async () => { const { status, ...c } = await k.ask('/owner/export'); return c; }, c0 = await copy(); ok('one move is written down', c0.moves.length === 1 && c0.homes.length === 8); await all('nobody has come yet', lives, [a, b], false);
  // the night goes by: yesterday is laid into the copy
  const c1 = structuredClone(c0); for (const q of [...c1.moves, ...c1.homes, ...c1.awake]) q.day--; ok('the night', (await k.ask('/owner/import', { copy: c1, over: true })).status === 200);
  await all('they come in again, and 나루 lives here', lives, [a, b], true, 40000); await all('a door to knock at', door, [a, b], true); await all('the crates, for both', (g) => g.gd('story.stay.left.size()'), [a, b], 2);
  const c = await game('c'); await letter(c, cc); await inside(c); await all('who comes later finds the same', async (g) => (await lives(g)) && (await door(g)) && (await g.gd('ledger.since("naru")')) === (await a.gd('ledger.since("naru")')), [a, b, c], true); ok('and has no part of what the others did', (await c.gd('bond.all().has("naru")')) === false);
  // their page is turned back: the house stays
  const olds = (await k.ask('/owner/olds?who=minjae')).olds; if (olds?.length) await k.owner('turn', 'minjae', { rev: olds.at(-1).rev }); await nap(500); await all('a page turned back moves nobody out', lives, [b, c], true);
  // the server falls over; and comes up without the word that made it begin with a few
  k.kill(); await nap(700); k.few = false; await serve(); await all('the line is back, the houses are as they were', async (g) => (await g.look()).state === 'on' && (await lives(g)), [b, c], true, 45000);
  // the game is closed and opened: the evening is right before the line is laid
  await c.quit(); await nap(400); const d = await game('c'); ok('opened again, it remembers', (await lives(d)) && (await d.gd('ledger.few()')));
  // an island as they all were, put in its place
  const old = await copy(); for (const t of ['isle', 'homes', 'moves', 'awake']) delete old[t]; ok('a copy from before there were houses', (await k.ask('/owner/import', { copy: old, over: true })).status === 200); await all('and everyone lives there again, but for the guests', async (g) => (await g.gd('ledger.lives("charong")')) && !(await lives(g)) && !(await door(g)), [b], true, 45000);
  for (const [i, g] of [a, b, c, d].entries()) ok(`no errors in ${'abcd'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
