// 떠 있는 서버를 새 서버로 바꾸면 남아 있던 것이 그대로인가. 진짜 서버에는 아무것도 하지 않는다: 이 컴퓨터 안의 가짜 섬에서만 돈다.
//   (새 소스 폴더 안에서)  node <이 파일> <떠 있는 서버의 소스 폴더>
// 떠 있는 것과 같은 소스로 섬을 열어 기록, 열쇠, 안 쓴 초대 코드, 백업을 만들고, 게임의 deploy.mjs로 새 서버를 올린다. 그다음 되돌렸다가 다시 올린다.
import { spawn, spawnSync, execFileSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
const here = process.cwd(), old = resolve(process.argv[2]), { kit, nap, OWNER, until } = await import(pathToFileURL(join(here, 'moshi-server/kit.mjs')));
const k = await kit(), { ask, owner } = k, say = (w, y, more = '') => { k.ok(w, y); console.log(y ? '  ok   ' : 'PROBLEM', w, y ? '' : more); };
const page = (who, beom, more = {}) => ({ who, v: 1, mine: { beom, bag: { carp: 3 } }, ...more }), test = ['--var', 'STAGE:test', '--test-scheduled'];
const same = (a, b, t) => JSON.stringify(a[t].map((r) => JSON.stringify(r)).sort()) === JSON.stringify(b[t].map((r) => JSON.stringify(r)).sort());
const box = (name) => spawnSync('node_modules/.bin/wrangler', ['r2', 'object', 'get', `moshi-backup-local/${name}`, '--local', '--persist-to', k.dir, '--pipe', '--config', 'moshi-server/wrangler.jsonc'], { encoding: 'utf8', maxBuffer: 1 << 27, env: { ...process.env, CI: '1', WRANGLER_SEND_METRICS: 'false' } }).stdout;
const swap = async (from, vars = []) => { k.kill(); await nap(1200); k.more = [...test, ...vars]; await k.serve(from); };
try {
  k.more = [...test, '--var', 'BUILD:test-0ac00fa']; await k.serve(old);
  // ---- 떠 있는 서버에서 지내던 것
  const keys = {}, codes = {};
  for (const w of ['minjae', 'jaemin', 'dowon']) { const c = (await owner('invite', w)).code; keys[w] = (await ask('/join', { code: c })).key; }
  for (const w of ['yuchan', 'gangjae'].filter((w) => w)) codes[w] = (await owner('invite', w)).code;
  const put = async (w, base, p) => { const r = await fetch(k.url + '/book', { method: 'PUT', headers: { authorization: `Bearer ${keys[w]}`, 'content-type': 'application/json', 'x-moshi': '1' }, body: JSON.stringify({ base, id: `check-${w}-${base}`, page: p, over: true }) }); return r.status; };
  for (const [w, n] of [['minjae', 3], ['jaemin', 2], ['dowon', 1]]) for (let i = 0; i < n; i++) if (await put(w, i, page(w, 1000 * (i + 1), { diary: { d: '가'.repeat(50) }, later: { x: i } })) !== 200) throw Error('옛 서버가 기록을 받지 않았다');
  const hand = (await owner('backup', 'all')).name; await fetch(k.url + '/__scheduled?cron=20+20+*+*+*'); await nap(800);
  const was = await ask('/owner/export'); say(`떠 있는 서버: 기록 ${was.books.length}, 지난 기록 ${was.olds.length}, 열쇠 ${was.keys.length}, 안 쓴 초대 ${was.invites.length}`, was.books.length === 3 && was.olds.length === 3 && was.keys.length === 3 && was.invites.length === 2, JSON.stringify(was).slice(0, 400));
  // ---- 게임의 올리는 도구를 그대로 쓴다. wrangler만 가짜다
  const door = createServer(async (q, r) => { let t = ''; for await (const d of q) t += d; const x = JSON.parse(t), v = x.flatMap((s, i) => (x[i - 1] === '--var' ? ['--var', s] : [])); did.push(x[0] + (x.includes('--dry-run') ? ' 보기만' : '')); if (x[0] === 'deploy' && !x.includes('--dry-run')) await swap(here, v); if (x[0] === 'rollback') await swap(old, ['--var', 'BUILD:test-0ac00fa']); r.end(); }).listen(0, '127.0.0.1'); await new Promise((r) => door.once('listening', r));
  const did = [], stand = join(k.dir, 'wrangler.mjs'); writeFileSync(stand, `const r = await fetch('http://127.0.0.1:${door.address().port}', { method: 'POST', body: JSON.stringify(process.argv.slice(2)) }); process.exit(r.ok ? 0 : 1);`);
  const deploy = (...a) => new Promise((done) => { let out = ''; const c = spawn(process.execPath, ['moshi-server/deploy.mjs', 'test', ...a], { env: { ...process.env, MOSHI_WRANGLER: stand, MOSHI_URL_TEST: k.url, MOSHI_OWNER_KEY_TEST: OWNER } }); c.stdout.on('data', (d) => (out += d)); c.stderr.on('data', (d) => (out += d)); c.on('close', (code) => done({ code, out })); });
  const look = await deploy(); say('살펴보기만: 떠 있는 서버를 알아보고, 아무것도 바꾸지 않는다', look.code === 0 && did.join() === 'deploy 보기만', look.out);
  const up = await deploy('--go'), head = execFileSync('git', ['rev-parse', '--short', 'HEAD'], { encoding: 'utf8' }).trim(), h = await ask('/health');
  say(`올리기: 먼저 백업하고, 새 소스 이름(${h.commit})과 게임 이름(${h.build})으로 대답한다`, up.code === 0 && h.commit === head && h.build === 'test-0ac00fa' && /백업: by-hand/.test(up.out) && !did.some((d) => d.startsWith('secret')), up.out);
  const now = await ask('/owner/export'); for (const t of ['books', 'olds', 'writes', 'keys', 'invites']) say(`새 서버: ${t} ${now[t].length}줄, 한 글자도 다르지 않다`, same(was, now, t));
  const hello = await Promise.all(Object.entries(keys).map(async ([w, key]) => (await ask('/hello', undefined, key)).who === w)); say('쓰던 컴퓨터의 열쇠로 그대로 들어온다', hello.every(Boolean));
  const j = await ask('/join', { code: codes.yuchan }); say('보내 둔 안 쓴 초대 코드가 그대로 열린다', j.status === 200 && j.who === 'yuchan', JSON.stringify(j).slice(0, 80)); say('한 번 쓴 코드는 다시 열리지 않는다', (await ask('/join', { code: codes.yuchan })).status === 404);
  const live = await ask('/isle', { id: 'check-isle-1', folk: 'naru' }, keys.minjae); say(`사는 이웃은 지금처럼 모두 (${live.isle?.way})`, live.isle?.way === 'all', JSON.stringify(live).slice(0, 200));
  // ---- 백업
  const kept = JSON.parse(box(hand)); say('떠 있던 서버가 만든 백업이 상자에 그대로 있다', ['books', 'olds', 'keys', 'invites'].every((t) => same(was, kept, t)));
  const n = await owner('backup', 'all'), f = await ask('/owner/friends'); say(`새 서버의 백업: 다시 읽어 확인표까지 (${n.name})`, n.status === 200 && !!box('proved/' + n.name), JSON.stringify([n, f.backup]).slice(0, 300));
  await fetch(k.url + '/__scheduled?cron=20+20+*+*+*'); await nap(1500); const nightly = (await ask('/owner/friends')).backup ?? {}; say(`밤 백업도 된다 (${nightly.last ?? '?'})`, /^nightly\//.test(nightly.last ?? ''), JSON.stringify(nightly));
  // ---- 새 기능을 쓴 뒤 되돌리고, 다시 올린다
  const gift = (await fetch(k.url + '/book', { method: 'PUT', headers: { authorization: `Bearer ${keys.minjae}`, 'content-type': 'application/json', 'x-moshi': '2' }, body: JSON.stringify({ base: 3, id: 'check-minjae-new', page: page('minjae', 7777) }) })).status, room = await ask('/owner/export');
  say('새 서버에서도 이어서 적는다', gift === 200 && JSON.parse(room.books.find((b) => b.who === 'minjae').page).mine.beom === 7777);
  await swap(old, ['--var', 'BUILD:test-0ac00fa']); const back = await ask('/owner/export'); say('예전 서버로 되돌려도 가장 새 기록, 열쇠, 남은 초대가 있다', ['books', 'olds', 'keys', 'invites'].every((t) => same(room, back, t)));
  await swap(here); const again = await ask('/owner/export'); say('다시 새 서버로 올려도 그대로다', ['books', 'olds', 'keys', 'invites'].every((t) => same(room, again, t)));
  // ---- 떠 있던 서버의 백업을 새 서버에 되살리기
  const put_ = await ask('/owner/import', { copy: kept, over: true }), third = await ask('/owner/export'); say('떠 있던 서버의 백업을 새 서버에 되살릴 수 있다', put_.status === 200 && ['books', 'olds', 'keys', 'invites'].every((t) => same(was, third, t)), JSON.stringify(put_)); say('되살린 뒤에도 남은 초대 코드가 열린다', (await ask('/join', { code: codes.gangjae })).who === 'gangjae');
  door.close();
} catch (x) { k.bad++; console.log('PROBLEM 끊겼다:', x, k.log.slice(-1500)); }
await k.done();
