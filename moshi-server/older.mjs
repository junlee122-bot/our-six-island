// node moshi-server/older.mjs <godot> : a real game that has become old, and every answer the island can give to a page. With a letter that must not be
// lost; in the middle of a walk; and before it begins anew: only when this computer and the island have the same page, or it stays as it is.
// The second half speaks with a stand-in for the island that answers whatever it is told to.
import { createServer } from 'node:http';
import { inside, kit, letter, nap, until } from './kit.mjs';
const k = await kit(process.argv[2]), { ok, owner, game, serve } = k, step = (g, s, ms = 8000) => until(async () => (await g.look()).step === s, ms);
const real = k.url; let stand;
try {
  await serve(); const a = await game('a'); await a.gd('renew.set("rehearsal", true)');
  await k.ask('/owner/release', { seq: 7, min: 7, wait: 0, urgent: true }); await a.gd('net.set("seq", 6)'); const code = (await owner('invite', 'dowon')).code; await letter(a, code);
  ok('an old game with a new letter is told of it', await step(a, 'old')); const why = await a.gd('title.trouble.find_children("*", "Label", true, false).map(func(l): return l.text)').catch(() => null); ok('no key was made', (await a.gd('net.key')) === '');
  await a.gd('net.set("seq", 7)'); await letter(a, code); ok('the same letter opens the door for the new one', (await inside(a))?.who === 'dowon'); await a.gd('stop()');
  // in the middle of a walk
  await k.ask('/owner/live', { notice: { id: 'n1', text: '우체국에 새 편지가 왔어요', until: Date.now() + 3_600_000 }, events: [{ id: 'g1', kind: 'gather', title: '저녁 모임', place: 'hall', at: Date.now() - 1000, until: Date.now() + 3_600_000 }] });
  ok('a notice, and an hour that has come, are heard', await until(async () => (await a.gd('news.told.size()')) === 2, 8000)); ok('and stand in the calendar', String(await a.gd('news.calendar()')).includes('모시모시 회관에서 저녁 모임'));
  await k.ask('/owner/release', { seq: 8, min: 8, wait: 0, urgent: true }); await nap(800); ok('8 is needed now: the walk goes on', (await a.look()).state === 'on' && (await a.gd('renew.need')) === 8);
  k.kill(); await nap(600); await serve(); ok('the line breaks, and it is not let in again: nobody is shown the first page for it', await until(async () => (await a.gd('net.too_old')) === true, 40000)); await nap(300); { const l = await a.look(); ok(`still walking, alone: ${l.title} '${l.state}'`, l.title === false && l.state === ''); }
  await a.gd('purse.mine().set("beom", 4321)'); await a.gd('keep()'); await a.gd('net.page.write()'); ok('what they did meanwhile is still brought home', await until(async () => JSON.parse((await k.ask('/owner/export')).books[0]?.page ?? '{}').mine?.beom === 4321)); ok('no errors', !a.errors.length || console.log(a.errors)); await a.quit(); k.kill(); await nap(500);

  // ---- the stand-in, at the same door
  const s = { book: 200, get: 200, rev: 3, page: null, wrote: [], lose: false, hang: false, page_id: '' };
  stand = createServer((q, r) => { let b = ''; q.on('data', (d) => (b += d)); q.on('end', () => {
    const say = (c, o) => { r.writeHead(c, { 'content-type': 'application/json' }); r.end(JSON.stringify(o)); };
    if (q.url === '/hello') return say(200, { who: 'dowon', v: 2, now: Date.now(), build: '' });
    if (q.url.startsWith('/book') && q.method === 'GET') return s.get === 200 ? say(200, s.page ? { rev: s.rev, at: 1, turned: false, had: s.wrote.some((w) => q.url.endsWith(w.id)), page: s.page } : { rev: 0, at: 0 }) : say(s.get, { error: 'x' });
    if (q.url === '/book') { const o = JSON.parse(b); if (s.hang) return; if (s.book === 200) { if (!s.wrote.some((w) => w.id === o.id)) { s.wrote.push(o); s.rev++; s.page = o.page; } if (s.lose) return q.socket.destroy(); return say(200, { rev: s.rev, at: 1 }); } return say(s.book, { error: 'x', rev: s.rev }); }
    say(404, {}); }); }); await new Promise((d) => stand.listen(k.port, '127.0.0.1', d));
  const b = await game('a'); await b.gd('renew.set("rehearsal", true)'); ok('the key is still here', (await b.gd('net.key')).length === 43); // the same computer again
  for (const [st, want] of [[426, 'old'], [500, 'far'], [503, 'far'], [404, 'far']]) { s.get = st; await b.gd('title._knock()'); ok(`the page cannot be read (${st}): ${want}, and nobody goes in over it`, await step(b, want)); } ok('and the key is kept', (await b.gd('net.key')).length === 43);
  s.get = 200; s.book = 200; await b.gd('title._knock()'); await until(async () => !(await b.look()).title); const rich = (n) => b.gd(`purse.mine().set("beom", ${n})`).then(() => b.gd('keep()')), anew = async (n, ms = 24000) => { await b.gd('renew.set("begun", false)'); await b.gd('renew.set("why", "")'); await rich(n); await b.gd('renew._over()'); await until(async () => (await b.gd('renew.begun')) || (await b.gd('renew.why')), ms); return [await b.gd('renew.begun'), await b.gd('renew.why')]; };
  let g = await anew(100); ok(`all is well: it begins anew, and the last page is there: ${g}`, g[0] && s.page.mine.beom === 100);
  s.lose = true; setTimeout(() => { s.lose = false; }, 2500); let n = s.wrote.length; g = await anew(200); ok(`written, but the answer is lost: asked again by the same name, written once: ${g} ${s.wrote.length - n}`, g[0] && s.page.mine.beom === 200 && s.wrote.length - n === 1);
  for (const [st, word] of [[409, '더 새로운 기록'], [423, '다른 컴퓨터'], [503, '아직 답이 없어요']]) { s.book = st; if (st === 409) { s.rev++; s.page = { ...s.page, mine: { ...s.page.mine, beom: 777 } }; } g = await anew(300 + st); ok(`${st}: it stays as it is, and says why: ${g[1]}`, !g[0] && g[1].includes(word)); s.book = 200; if (st === 409) { await b.gd('title.open()'); await nap(500); await b.gd('title._knock()'); ok('409: asked which', await step(b, 'two')); await b.gd('title._choose(false)'); await until(async () => !(await b.look()).title); } g = await anew(310 + st); ok(`${st}, and then it is over: anew after all: ${g[1]}`, g[0] && s.page.mine.beom === 310 + st); }
  s.book = 426; g = await anew(999); ok(`426: only the new one can write it. It is written down here, and it begins anew: ${g}`, g[0] && (await b.gd('net.page.old')) === true && (await b.gd('net.page.sent.has_all(["id", "mark"])')) === true && s.page.mine.beom !== 999); s.book = 200; await b.quit(); await nap(400); const c = await game('a'); await c.gd('title._knock()'); await until(async () => !(await c.look()).title); await c.gd('net.page.write()'); ok('and there, once the new one is up', await until(async () => s.page.mine.beom === 999));
  ok(`no errors: ${[...b.errors, ...c.errors].slice(0, 4).join(' | ')}`, !b.errors.length && !c.errors.length); void why;
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
stand?.closeAllConnections(); stand?.close(); void real; await k.done();
