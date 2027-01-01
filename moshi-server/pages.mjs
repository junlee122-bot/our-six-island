// node moshi-server/pages.mjs <godot> : one friend's page, from the first letter through lost lines, a second computer and the owner's hand
import { inside, kit, letter, nap, until } from './kit.mjs';
import { readFile, readdir } from 'node:fs/promises';
import { join } from 'node:path';

const k = await kit(process.argv[2]), { ok, owner, game, serve } = k;
const there = async () => { const o = await k.ask('/owner/export'); return o.books.map((b) => ({ ...b, page: JSON.parse(b.page) })).find((b) => b.who === 'jaemin'); };
const folder = async (name) => join(k.dir, 'home/godot/app_userdata', (await readdir(join(k.dir, 'home/godot/app_userdata')))[0], `net_${name}`), leaf = async (name) => JSON.parse(await readFile(join(await folder(name), 'island.json'), 'utf8'));
const go = async (g) => { await g.gd('stop()'); await g.gd('net.page.set("t", 99.0)'); };
const beom = (g) => g.gd('purse.mine().beom'), rich = async (g, n) => { await g.gd(`purse.mine().set("beom", ${n})`); await g.gd('keep()'); await g.gd('net.page.set("t", 99.0)'); };
// The practice stand (wrangler dev) now and then answers a bare 503. Then the first page says so, and one presses once more, as a person would.
const door = async (g) => { for (let i = 0; i < 4; i++) { await g.gd('title._knock()'); const l = await until(async () => { const q = await g.look(); return q.step !== 'asking' && q; }, 20000); if (l?.step !== 'far') return; console.log('  (no answer at the door; knocked again)'); } };
try {
  await serve();
  // the first computer: what is here goes there
  let a = await game('a'); await rich(a, 1234); await letter(a, (await owner('invite', 'jaemin')).code); ok('in', (await inside(a))?.who === 'jaemin'); await go(a);
  let t = await until(there); ok(`the page is on the island: ${t?.rev} ${t?.page.mine.beom}`, t?.rev >= 1 && t.page.who === 'jaemin');
  await rich(a, 5000); await a.gd('purse.add("minnow", 12.5)'); await a.gd('purse.add("shell", 0.0)'); await rich(a, 5000); t = await until(async () => { const q = await there(); return q.page.mine.beom === 5000 && q; }); ok('and follows', t?.page.mine.beom === 5000);
  await until(async () => !(await a.gd('net.page.owed')) && !(await a.gd('net.page.busy'))); const rev = (await there()).rev; await a.gd('keep()'); await a.gd('net.page.set("t", 99.0)'); await nap(1200); ok('nothing new, nothing written', (await there()).rev === rev && (await a.gd('net.page.owed')) === false);
  // the server falls while something is being written
  k.kill(); await rich(a, 6000); await nap(1500); ok('kept here meanwhile', (await leaf('a')).all.jaemin.beom === 6000 && (await a.gd('net.page.owed')) === true);
  await serve(); await until(async () => (await a.look()).state === 'on', 30000); await a.gd('net.page.set("t", 99.0)'); t = await until(async () => { const q = await there(); return q.page.mine.beom === 6000 && q; }); ok('and there when the line is back', t?.page.mine.beom === 6000);
  // leaving at once after a change
  await a.gd('purse.mine().set("beom", 6100)'); await a.gd('keep()'); await a.gd('title.open()'); ok('the last change goes along when you leave', await until(async () => (await there()).page.mine.beom === 6100));
  await a.quit(); await nap(500);
  // a second computer: the island's page comes here
  let b = await game('b'); await letter(b, (await owner('invite', 'jaemin')).code); ok('in from another computer', await inside(b)); await until(async () => (await beom(b)) === 6100, 3000); ok(`with everything: ${await beom(b)}`, (await beom(b)) === 6100 && (await leaf('b')).all.jaemin.beom === 6100); await b.gd('stop()');
  await rich(b, 7000); await until(async () => (await there()).page.mine.beom === 7000);
  // the first again: only the island's has changed
  a = await game('a'); await door(a); ok('back at the first', await inside(a)); ok(`it has what the second one wrote: ${await beom(a)}`, (await beom(a)) === 7000); ok('the second makes room', await until(async () => (await b.look()).title)); await a.gd('stop()');
  ok('what was here is laid by', (await readdir(await folder('a'))).some((f) => f.includes('before-island')) && (await readdir(join(await folder('a'), 'days'))).length === 1);
  // both changed: you are asked
  await rich(a, 7100); await until(async () => (await there()).page.mine.beom === 7100); await b.gd('purse.mine().set("beom", 7777)'); await b.gd('keep()'); await a.quit(); await nap(400);
  await door(b); let s = await until(async () => { const l = await b.look(); return l.step === 'two' && l; }); ok(`two pages, and nobody guesses: ${s?.why}`, s && (await b.gd('net.page.theirs.page.mine.beom')) === 7100);
  await b.gd('title._choose(false)'); ok('mine', await inside(b)); await b.gd('stop()'); await b.gd('net.page.set("t", 99.0)'); ok('goes there', await until(async () => (await there()).page.mine.beom === 7777)); const olds = (await k.ask('/owner/olds?who=jaemin')).olds; ok('the other is laid aside there', olds.some((o) => o.beom === 7100));
  // the owner turns it back
  await owner('turn', 'jaemin', { rev: olds.find((o) => o.beom === 7100).rev }); s = await until(async () => { const l = await b.look(); return l.title && l.step === 'far' && l; }); ok(`told so: ${s?.why}`, s?.why?.some((l) => l.includes('되돌')));
  await door(b); ok('and it is so', (await inside(b)) && (await beom(b)) === 7100);
  // another friend's page never mixes in
  const c = await game('c'); await letter(c, (await owner('invite', 'minjae')).code); ok('민재', (await inside(c))?.who === 'minjae'); await go(c); await until(async () => (await k.ask('/owner/export')).books.length === 2);
  const all = (await k.ask('/owner/export')).books; ok('two friends, two pages', all.length === 2 && all.every((q) => JSON.parse(q.page).who === q.who) && (await beom(c)) === 1000 && (await beom(b)) === 7100);
  // the first day, with others about: nobody sees you before you are on the pier, and it is remembered on the island
  const d = await game('d'); await d.gd('set_meta("no_boat", false)'); await letter(d, (await owner('invite', 'dowon')).code); await until(async () => (await d.look()).step === 'look'); await d.gd('title.boarding.go({})'); await nap(700); // how to look, and the landing across the water
  for (let i = 0; i < 2; i++) { await d.gd('title.boarding.quay.hurry()'); await nap(200); } await until(async () => (await d.look()).title === false); await nap(1500);
  ok('on the boat, not yet on the island', (await d.look()).state === '' && !(await c.look()).mates?.dowon && (await d.gd('story.arrival.stage')) === 'boat');
  await d.gd('story.arrival.set("t", 8.5)'); await until(async () => (await d.gd('talking')) === true, 20000); /* down the gangplank first */ for (let i = 0; i < 6; i++) await d.gd('next_line()'); s = await until(async () => { const e = (await c.look()).mates?.dowon; return e?.p[0] && e; }); ok(`on the pier, and seen there: ${s?.p}`, s && Math.hypot(s.p[0] - 13.5, s.p[1] - 34.1) < 1);
  // each step waits for the one before it, not for a while; and says how long it took when something is amiss
  const steps = [], t0 = Date.now(), step = async (what, f) => { const yes = await until(f, 20000); steps.push(`${what} ${yes ? '' : 'NOT '}${Date.now() - t0}ms`); return yes; };
  await step('asked', async () => (await d.gd('hud.picks.visible')) || (await d.gd('next_line()'), false));
  await d.gd('pick(2)'); await step('noted here', async () => (await d.gd('story.arrival.at()')) === 4);
  await step('said', async () => !(await d.gd('talking')) || (await d.gd('next_line()'), false));
  await d.gd('keep()'); await d.gd('net.page.set("t", 99.0)');
  const knows = await step('noted there', async () => { const q = (await k.ask('/owner/export')).books.map((x) => JSON.parse(x.page)).find((x) => x.who === 'dowon'); return q?.mine.arrive === 4; });
  ok(`straight in, and the island knows${knows ? '' : ': ' + steps.join(', ') + `; ${JSON.stringify(await d.look())}, owed ${await d.gd('net.page.owed')}, busy ${await d.gd('net.page.busy')}`}`, knows);
  for (const [i, g] of [a, b, c, d].entries()) ok(`no errors in ${'abcd'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
