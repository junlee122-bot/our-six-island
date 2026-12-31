// node moshi-server/together.mjs <godot> : two real games and a server on this computer, walking together
import { KEY, inside, kit, letter, nap, near, until } from './kit.mjs';

const k = await kit(process.argv[2]), { ok, owner, game, serve } = k, { A, D, X, ENTER, W } = KEY;
k.more = ['--var', 'STAGE:local', '--var', `CLOCK:${Date.UTC(2027, 2, 3, 5, 1) - Date.now()}`]; // the island's hour has just begun: it is day for half an hour, whenever this is run
try {
  await serve();
  const codeA = (await owner('invite', 'minjae')).code, codeB = (await owner('invite', 'jaemin')).code;
  const [a, second] = await Promise.all([game('a'), game('b')]);
  let b = second;
  await a.gd('title.go("press")'); await a.gd('title.go("list")');
  ok('the first page waits for a letter, and nobody is on the bench', await a.gd('title.nobody()') && (await a.look()).state === '');
  // a wrong letter, then the right one
  await letter(a, '2222-3333-4444'); let s = await until(async () => { const l = await a.look(); return l.step === 'code' && l; });
  ok(`a wrong letter is told: ${s?.why}`, s?.why?.some((l) => l.includes('맞지 않는')));
  await Promise.all([letter(a, codeA.toLowerCase()), letter(b, codeB)]);
  let [la, lb] = await Promise.all([inside(a), inside(b)]);
  ok(`the letter says who: ${la?.who}, ${lb?.who}`, la?.who === 'minjae' && lb?.who === 'jaemin');
  la = await until(async () => { const l = await a.look(); return l.here?.includes('유하') && l; }); lb = await b.look();
  ok(`each hears of the other: ${la?.here}, ${lb.here}`, la?.here?.join() === '유하' && lb.here.join() === '민재');
  ok(`one sky: ${la.sky}, ${lb.sky}`, la.sky.join() === lb.sky.join());

  // up, and both to the plaza
  for (const g of [a, b]) { await g.gd('stop()'); }
  await a.gd('go(Vector2(1.0, 5.4))'); await b.gd('go(Vector2(3.0, 6.0))');
  const seen = (g, w, f) => until(async () => { const e = (await g.look()).mates?.[w]; return e && f(e) && e; });
  ok('seen where they stand', await seen(a, 'jaemin', (e) => e.seen && near(e.p, [3, 6], 0.1)) && await seen(b, 'minjae', (e) => e.seen && near(e.p, [1, 5.4], 0.1)));
  // walking: how far behind, and how even
  await a.key(D, true); await nap(700); const path = [], t0 = Date.now();
  while (Date.now() - t0 < 1500) { const [me, you] = await Promise.all([a.look(), b.look()]); path.push([me.p[0] - you.mates.minjae.p[0], you.mates.minjae.p[0], you.mates.minjae.v]); }
  await a.key(D, false); await nap(600);
  const back = path.map((q) => q[0]), worst = Math.max(...back), steps = path.slice(1).map((q, i) => q[1] - path[i][1]);
  ok(`walking is seen as walking: ${Math.max(...path.map((q) => q[2])).toFixed(1)} m/s, at most ${worst.toFixed(2)} m behind, never backward ${Math.min(...steps).toFixed(2)}`, path.some((q) => q[2] > 2.5) && worst < 1.6 && Math.min(...steps) > -0.05);
  let pa = (await a.look()).p; ok('and they stop where you stop', await seen(b, 'minjae', (e) => near(e.p, pa, 0.06) && e.v < 0.1));
  // what is done is seen
  await a.tap(X); ok('sitting down', await seen(b, 'minjae', (e) => e.act === 'sit')); await a.gd('stop()');
  await a.gd('feel("laugh")'); ok('a laugh', await seen(b, 'minjae', (e) => e.feel)); await nap(300);
  await a.gd('doing("tea")'); ok('a cup of tea', await seen(b, 'minjae', (e) => e.cup)); await a.gd('doing("sip")'); ok('and a sip', await seen(b, 'minjae', (e) => e.clip === 'sip')); await nap(2600); await a.gd('doing("sip")'); ok('and one more', await seen(b, 'minjae', (e) => e.clip === 'sip')); await a.gd('set("tea", 0)');
  await nap(3000); await a.gd('doing("dance")'); ok('a dance', await seen(b, 'minjae', (e) => e.act === 'dance')); await a.gd('stop()');
  await a.gd('ride.notes().set("met", true)'); await a.gd('doing("ride")'); await b.gd('doing("ride")');
  ok('민재 comes riding, and is seen up there', await seen(b, 'minjae', (e) => e.act === 'ride' && e.beast && e.high > 0.4)); ok('it carries nobody else', (await b.gd('ride.step')) === '' && (await b.gd('ride.busy()')) === false);
  await nap(900); await a.gd('doing("ride")'); ok('and down again', await seen(b, 'minjae', (e) => e.act === 'idle' && !e.beast && e.high < 0.1));
  await a.gd('me.set("top", "hohyeon")'); await a.gd('put_on(me)'); ok('another coat', await seen(b, 'minjae', (e) => e.wears.top === 'hohyeon'));
  await a.gd('me.set("hair", "h_cloud")'); await a.gd('put_on(me)'); ok('another hair', await seen(b, 'minjae', (e) => e.wears.hair === 'h_cloud'));
  await a.gd('go(Vector2(13.4, 36.8))'); await a.gd('doing("fish")'); ok('fishing, with a rod', await seen(b, 'minjae', (e) => e.act === 'fish' && (e.rod || !e.seen))); await b.gd('go(Vector2(13.4, 33.0))'); ok('and the rod is seen', await seen(b, 'minjae', (e) => e.seen && e.rod)); await a.gd('stop()'); ok('and put away', await seen(b, 'minjae', (e) => !e.rod)); await a.gd('go(Vector2(1.0, 5.4))'); await b.gd('go(Vector2(3.0, 6.0))');
  // talk
  await a.tap(ENTER); ok('Enter opens a line, and nobody walks while writing', await a.gd('hud.typing()'));
  pa = (await a.look()).p; await a.key(W, true); await nap(500); await a.key(W, false); ok('not a step', near((await a.look()).p, pa, 0.05));
  await a.type('안녕! 여기 있었네'); s = await until(async () => { const l = await b.look(); return l.log?.length && l; });
  ok(`heard: ${s?.log}`, s?.log?.[0] === '민재  안녕! 여기 있었네' && (await a.look()).log[0]?.includes('안녕!') && !(await a.gd('hud.typing()')));
  ok('above their head', await b.gd('hud.sheets.has("minjae")'));
  // into a room and out
  await b.gd('go(shop.mats.tavern)'); ok('gone into a room: out of sight', await seen(a, 'jaemin', (e) => !e.seen && e.p[0] > 600)); await a.gd('go(shop.mats.tavern + Vector2(0.0, -1.0))'); ok('and in the same room again', await seen(a, 'jaemin', (e) => e.seen));
  await a.gd('go(Vector2(1.0, 5.4))'); await b.gd('go(Vector2(2.0, 6.0))');

  // a story of one's own: the other sees them go, and not where; and is not seen in it
  const her = await b.gd('[story.seeds.body().p.x, story.seeds.body().p.y]'); await b.gd(`go(Vector2(${her[0] + 0.9}, ${her[1] + 0.4}))`); await b.gd('bond.of("nasera").set("met", 1)'); await b.gd('bond.of("nasera").set("n", 20)'); await a.gd(`go(Vector2(${her[0] + 0.4}, ${her[1] + 1.2}))`);
  ok('both beside 나세라', await seen(a, 'jaemin', (e) => e.seen) && await seen(b, 'minjae', (e) => e.seen)); await b.gd('story.begin("nasera")');
  ok('a story begins: gone for the other, and the list says so', await b.gd('story.running()') && await seen(a, 'jaemin', (e) => !e.seen && !e.here) && (await a.look()).here.join() === '유하 · 이야기 중'); ok('and the other is not in it', await seen(b, 'minjae', (e) => !e.seen && e.here));
  await b.gd('story.stop()'); ok('broken off: both there again', await seen(a, 'jaemin', (e) => e.seen && e.here) && await seen(b, 'minjae', (e) => e.seen) && (await a.look()).here.join() === '유하'); await a.gd('go(Vector2(1.0, 5.4))'); await b.gd('go(Vector2(2.0, 6.0))');

  // the server goes away and comes back
  k.kill(); s = await until(async () => { const l = await a.look(); return l.state !== 'on' && l; }, 60000);
  ok(`cut off, and told so: ${s?.here}`, s?.here?.[0]?.includes('다시 잇는'));
  await a.key(A, true); await nap(400); await a.key(A, false); ok('walking on alone meanwhile', !near((await a.look()).p, s.p, 0.3));
  await serve(); ok('found again by themselves', await until(async () => (await a.look()).mates?.jaemin && (await b.look()).mates?.minjae, 45000));

  // to bed, and home again without a letter
  await b.gd('title.open()'); ok('on the first page nobody is on the island', await until(async () => (await a.look()).here?.join().includes('혼자')));
  await b.quit(); b = await game('b'); await b.gd('title.go("list")'); ok('this computer remembers', await b.gd('net.key != ""') && (await b.look()).who === 'jaemin'); await b.gd('title._knock()'); lb = await inside(b); ok('and in without a letter', lb?.who === 'jaemin');
  await until(async () => (await a.look()).mates?.jaemin);
  // the same friend from another computer
  const c = await game('c'); await letter(c, (await owner('invite', 'jaemin')).code); ok('the second computer is in', (await inside(c))?.who === 'jaemin');
  s = await until(async () => { const l = await b.look(); return l.title && l.step === 'far' && l; }); ok(`the first makes room: ${s?.why}`, s?.why?.some((l) => l.includes('다른 컴퓨터')));
  ok('and there is one of them', Object.keys((await a.look()).mates).join() === 'jaemin');
  // a lost computer
  await owner('cut', 'jaemin'); s = await until(async () => { const l = await c.look(); return l.title && l.step === 'code' && l; }); ok(`put out: ${s?.why}`, s?.why?.some((l) => l.includes('새 초대 코드')) && !(await c.gd('net.key != ""')));
  await b.gd('title._knock()'); ok('the other too', await until(async () => (await b.look()).step === 'code'));
  for (const [i, g] of [a, b, c].entries()) { ok(`no errors in ${'abc'[i]}: ${g.errors.slice(0, 4).join(' | ')}`, !g.errors.length); }
  await Promise.all([a.quit(), b.quit(), c.quit()]); await nap(500);
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
await k.done();
