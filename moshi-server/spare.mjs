// node moshi-server/spare.mjs <godot> : three real games and a real server on this computer. What a neighbour does with a free moment (godot/spare.gd) is the same for everybody, whoever came
// first and whatever lies between them; who comes late finds them at it; the door opened again opens on the same; what you did along with them is yours alone; the server is told nothing of it.
import { ROUND } from './src/life.ts';
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k, P = 'story.days.spare', SLOT = 180, WHO = ['makima', 'gwen', 'charong', 'hyungman', 'shanks', 'volibas', 'jeong', 'lux', 'thresh', 'muzan'];
const same = (...l) => l.every((x) => JSON.stringify(x) === JSON.stringify(l[0])), sleep = (r, u) => { k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${r * ROUND + u * 1000 - Date.now()}`]; };
const go = async (g, room, x, z) => { await g.gd('stop()'); await g.gd(`shop._move("${room}")`); await g.gd(`P.set("p", Vector2(${x}, ${z}) + ${room ? `shop.base("${room}")` : 'Vector2(0, 0)'})`); };
const on = async (g) => (await g.look()).state === 'on';
const choice = (g, w, s) => g.gd(`[${P}.choice("${w}", [${P}.clock()[0], ${s}])["id"], ${P}.choice("${w}", [${P}.clock()[0], ${s}])["src"], ${P}.choice("${w}", [${P}.clock()[0], ${s}])["off"], ${P}.choice("${w}", [${P}.clock()[0], ${s}])["secs"]]`);
const seen = (g, w) => g.gd(`[${P}.doing("${w}").get("c", {}).get("id", ""), snappedf(story.nests.body("${w}")["p"].x, .1), snappedf(story.nests.body("${w}")["p"].y, .1)]`);
try {
  const [a, b, c] = await Promise.all(['a', 'b', 'c'].map((n) => game(n))), G = [a, b, c];
  const r = Math.floor(Date.UTC(2027, 3, 12, 3) / ROUND); sleep(r, 200); await serve();
  const codes = []; for (const w of ['dowon', 'chaerin', 'minseo']) codes.push((await owner('invite', w)).code);
  await letter(a, codes[0]); ok('the first is in', await inside(a)); await nap(1500); await go(a, 'clothes', 0, 2.2); // the others come later, and elsewhere
  await Promise.all([b, c].map((g, i) => letter(g, codes[i + 1]))); ok('and the others', (await Promise.all([b, c].map(inside))).every(Boolean));
  for (const g of G) for (const w of WHO) await g.gd(`bond.of("${w}").set("met", 1)`);
  // the whole day of ten people, asked in three computers in three orders
  const plan = async (g, turn) => { const o = {}; const l = [...Array(11).keys()].flatMap((s) => WHO.map((w) => [w, s])); for (const [w, s] of turn(l)) o[w + s] = await choice(g, w, s); return Object.entries(o).sort(([x], [y]) => (x < y ? -1 : 1)); };
  const [x, y, z] = await Promise.all([plan(a, (l) => l), plan(b, (l) => [...l].reverse()), plan(c, (l) => [...l].sort((p, q) => (p[0] + p[1] < q[0] + q[1] ? 1 : -1)))]);
  ok('110 free moments, the same for all three, in whatever order they are asked', same(x, y, z) && x.length === 110 && x.every(([, v]) => Array.isArray(v)));
  const kinds = new Set(x.map(([, v]) => v[0])); ok(`and of many kinds: ${kinds.size}`, kinds.size > 30);
  // one moment in one room: two are there, the third comes in the middle of it
  const plans = Object.fromEntries(x), ROOM = { gwen: 'clothes', makima: 'clothes', charong: 'tea', shanks: 'tavern', hyungman: 'realty', muzan: 'antique' }; let w, s;
  const long = [3, 4, 5, 6, 7, 8].flatMap((s) => Object.keys(ROOM).map((w) => [w, s, plans[w + s]])).filter(([, , q]) => ['own', 'free', 'taught'].includes(q[1])).sort((p, q) => q[2][3] - p[2][3]); // the one that takes longest: there is a good deal to look at
  for (const [v, t] of long) { const at = [5, 90, 175].map((u) => `story.days.stop("${v}", ${t * SLOT + u}.0)`); if ((await a.gd(`[${at}]`)).every((q) => q === '')) { [w, s] = [v, t]; break; } }
  const from = plans[w + s][2], room = ROOM[w]; ok(`${w} has something of their own in moment ${s}: ${plans[w + s]}`, !!w);
  k.kill(); await nap(600); sleep(r, s * SLOT + from - 30); await serve(); ok('back again', await until(async () => (await Promise.all(G.map(on))).every(Boolean), 60000));
  await go(a, room, -0.4, 2.2); await go(b, room, 0.6, 2.4); await go(c, '', 6, 4);
  const at = async (g) => await until(async () => { const l = await seen(g, w); return l?.[0] && l; }, 50000), [p, q] = await Promise.all([at(a), at(b)]);
  ok(`the same thing in the same place: ${p} / ${q}`, p && same(p, q) && p[0] === plans[w + s][0]);
  await go(c, room, 0, 3); const late = await at(c); ok(`who comes late finds them at it: ${late}`, late && same(late, p));
  await go(b, '', 6, 4); await nap(700); await go(b, room, 0.6, 2.4); const back = await at(b); ok(`out and in again: still that: ${back}`, same(back, p));
  const had = (g) => g.gd(`bond.of("${w}").said`).then(JSON.stringify);
  await a.gd(`talk_to(story.nests.body("${w}"))`); for (let i = 0; i < 6; i++) { await nap(300); await a.gd('set("typed", 999)'); await a.gd('next_line()'); } await a.gd('end_talk()'); await nap(300);
  const [m, n, o] = await Promise.all(G.map(had)); ok(`only who asked has heard of it: ${m}`, m.includes('i:') && !n.includes('i:') && !o.includes('i:'));
  const e = JSON.stringify(await k.ask('/owner/export')); ok('the server knows nothing of it', !e.includes(w + '.') && !e.includes('free.') || !JSON.parse(e).lived?.length);
  for (const [i, g] of G.entries()) ok(`no errors in ${'abc'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
