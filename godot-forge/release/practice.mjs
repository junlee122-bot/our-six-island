// 연습 섬. An island for a Windows computer and a Mac on one home network, without any server being put up and without a payment: this computer is the island,
// the private place for parcels (moshi-patch/) and the page from which the two games are fetched, for as long as this runs.
//   node godot-forge/release/practice.mjs <godot> --work <folder outside this repository> [--at 192.168.0.5] [--seq 41 --show 0.4.1] [--when "2027-08-12 21:45"]
// --when: the island's clock (Korean time) starts there, to see an evening that is months away. Only forward, and last of all: what is written down on that day stays written.
// It makes both games (the same commit, the same number), lays the first parcel on trial, says where to fetch them and then waits for a word:
//   코드 민재 | 친구 | 소식 43 글 | 공개 | 창고 끄기 | 창고 켜기 | 최소 42 | 끝
// The folder keeps everything, so that it can be opened again tomorrow with the same games. Nothing of the real test island is used: other keys, another
// place for the saves (MoshiIslandPractice), another name. Whoever is not in the house gets no answer.
import { spawn, spawnSync } from 'node:child_process';
import { createReadStream, existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { randomBytes } from 'node:crypto';
import { createServer as plain, request } from 'node:http';
import { createServer as sealed } from 'node:https';
import { connect } from 'node:net';
import { join, resolve } from 'node:path';
import { createInterface } from 'node:readline';
import { fileURLToPath } from 'node:url';
import { home, mine, paper } from './lan.mjs';
import { practice } from './list.mjs';
import { within } from './where.mjs';
const root = resolve(fileURLToPath(new URL('../..', import.meta.url))), [exe, ...a] = process.argv.slice(2), opt = (k) => (a.includes(k) ? a[a.indexOf(k) + 1] : undefined), stop = (s) => { console.error('멈춤: ' + s); process.exit(1); }, nap = (ms) => new Promise((r) => setTimeout(r, ms));
const godot = exe && resolve(exe), work = opt('--work') && resolve(opt('--work')); if (!godot || !existsSync(godot) || !work) stop('node godot-forge/release/practice.mjs <고도> --work <저장소 밖의 폴더>'); if (within(root, work)) stop('이 저장소는 공개예요. 저장소 밖의 폴더를 적어 주세요.');
const D = { isle: 18801, box: 18802, games: 18803, inIsle: 18811, inBox: 18812 }, seq = Number(opt('--seq') ?? 41), show = opt('--show') ?? '0.4.1';
mkdirSync(work, { recursive: true }); const f = (...x) => join(work, ...x), note = f('practice.json');
// ---- the first time: an address, a paper for it, keys that are for nothing else
if (!existsSync(note)) {
  const l = mine(), at = opt('--at') ?? l[0]; if (!at) stop('이 컴퓨터의 집 안 주소를 못 찾았어요. 와이파이에 이은 뒤 다시 하거나 --at 192.168.0.5처럼 적어 주세요.'); if (!opt('--at') && l.length > 1) stop(`주소가 여럿이에요: ${l.join(', ')}. 맥과 같은 와이파이의 것을 --at으로 적어 주세요.`);
  if (!home(at)) stop('집 안 주소(10.*, 172.16~31.*, 192.168.*)로만 열어요. 바깥에 여는 도구가 아니에요.');
  const p = paper(at), k = practice(); mkdirSync(f('keys')); mkdirSync(f('shelf')); mkdirSync(f('games'));
  for (const [n, s] of [['line.key', p.key], ['line.crt', p.crt], ['list.key', k.privateKey], ['list.pub', k.publicKey]]) writeFileSync(f('keys', n), s, { mode: 0o600 });
  writeFileSync(note, JSON.stringify({ at, pass: randomBytes(32).toString('base64url'), owner: randomBytes(24).toString('base64url'), since: Date.now() }), { mode: 0o600 });
}
const me = JSON.parse(readFileSync(note, 'utf8')); if (opt('--at') && opt('--at') !== me.at) stop(`이 폴더의 게임은 ${me.at}만 알아요. 주소가 바뀌었으면 새 폴더로 시작해 주세요.`); if (Date.now() - me.since > 29 * 864e5) stop('한 달이 지나 인증서가 끝났어요. 새 폴더로 시작해 주세요.'); if (!mine().includes(me.at) && !me.at.startsWith('127.')) stop(`이 컴퓨터의 주소가 이제 ${me.at}가 아니에요. 같은 와이파이인지 봐 주세요.`);
// ---- this computer is the island
const kids = [], end = () => { for (const k of kids) if (process.platform === 'win32') spawnSync('taskkill', ['/pid', String(k.pid), '/t', '/f']); else try { process.kill(-k.pid, 'SIGKILL'); } catch { /* gone */ } }; process.on('exit', end); for (const s of ['SIGINT', 'SIGTERM']) process.on(s, () => process.exit(0));
const wr = (conf, port, keep, vars, ...x) => { const k = spawn(process.execPath, [join(root, 'node_modules/wrangler/bin/wrangler.js'), 'dev', '--config', conf, ...x, '--port', String(port), '--ip', '127.0.0.1', '--inspector-port', '0', '--persist-to', keep, ...Object.entries(vars).flatMap(([n, v]) => ['--var', `${n}:${v}`]), '--show-interactive-dev-session=false', '--log-level', 'warn'], { cwd: root, detached: true, stdio: 'ignore', env: { ...process.env, CI: '1', WRANGLER_SEND_METRICS: 'false' } }); kids.push(k); };
const when = opt('--when'), then = when && /^\d{4}-\d\d-\d\d \d\d:\d\d$/.test(when) ? Date.parse(when.replace(' ', 'T') + ':00+09:00') : NaN; if (when !== undefined && !(then > Date.now())) stop('--when은 앞으로 올 때를 "2027-08-12 21:45"처럼 적어 주세요.');
wr('moshi-server/wrangler.jsonc', D.inIsle, f('isle'), { OWNER_KEY: me.owner, STAGE: 'test', PASS_KEY: me.pass, ...(when ? { PRACTICE: 'yes', CLOCK: String(then - Date.now()) } : {}) }); wr('moshi-patch/wrangler.jsonc', D.inBox, f('box'), { PASS_KEY: me.pass }, '--env', 'test');
const up = async (port) => { for (let i = 0; i < 300; i++) { if (await fetch(`http://127.0.0.1:${port}/health`).then((r) => r.ok).catch(() => false)) return; await nap(200); } stop('연습 섬이 켜지지 않아요. 다른 연습 섬이 켜져 있는지 봐 주세요.'); };
await up(D.inIsle); await up(D.inBox);
let shut = false; const near = (s) => { const ip = (s.remoteAddress ?? '').replace('::ffff:', ''); return home(ip) || ip === me.at; };
/** The door: sealed on the outside, plain on the inside, and only for the house. Nothing of the owner's goes through it. */
const door = (port, to, closed = () => false) => {
  const s = sealed({ key: readFileSync(f('keys/line.key')), cert: readFileSync(f('keys/line.crt')) }, (q, r) => {
    if (!near(q.socket) || closed()) return q.socket.destroy(); if (q.url.startsWith('/owner')) return r.writeHead(404).end();
    const t = request({ host: '127.0.0.1', port: to, path: q.url, method: q.method, headers: q.headers }, (o) => { r.writeHead(o.statusCode, o.headers); o.pipe(r); }); t.on('error', () => q.socket.destroy()); q.pipe(t);
  });
  s.on('upgrade', (q, sock, head) => { if (!near(sock) || closed()) return sock.destroy(); const t = connect(to, '127.0.0.1', () => { t.write(`${q.method} ${q.url} HTTP/1.1\r\n${Array.from({ length: q.rawHeaders.length / 2 }, (_, i) => `${q.rawHeaders[i * 2]}: ${q.rawHeaders[i * 2 + 1]}`).join('\r\n')}\r\n\r\n`); if (head.length) t.write(head); t.pipe(sock); sock.pipe(t); }); for (const z of [t, sock]) z.on('error', () => { t.destroy(); sock.destroy(); }); });
  s.on('tlsClientError', () => {}); s.on('error', (x) => stop(`문(${port})을 열지 못했어요: ${x.code}`)); return new Promise((done) => s.listen(port, '0.0.0.0', () => done(s)));
};
await door(D.isle, D.inIsle); await door(D.box, D.inBox, () => shut);
// ---- the two games, if they are not made yet
const env = { ...process.env, MOSHI_URL_TEST: `https://${me.at}:${D.isle}`, MOSHI_PATCH_URL_TEST: `https://${me.at}:${D.box}`, MOSHI_PATCH_PUB_TEST: f('keys/list.pub') }, tool = (file, ...x) => new Promise((done) => { const k = spawn(process.execPath, [join(root, file), ...x], { cwd: root, stdio: ['ignore', 'pipe', 'pipe'], env }); let s = ''; for (const o of [k.stdout, k.stderr]) o.on('data', (d) => (s += d)); k.on('exit', (c) => done({ ok: c === 0, s: s.trim() })); });
const loose = a.includes('--dirty') ? ['--dirty'] : [], kinds = ['win-x64', 'mac-universal', ...(a.includes('--linux') ? ['linux-x64'] : [])], built = () => Object.fromEntries(readdirSync(f('games')).filter((d) => existsSync(f('games', d, 'made.json'))).map((d) => { const m = JSON.parse(readFileSync(f('games', d, 'made.json'), 'utf8')); return [m.platform, { ...m, dir: f('games', d) }]; }));
for (const k of kinds) if (!built()[k]) { console.log(`${k} 게임을 만들고 있어요 (몇 분)…`); const r = await tool('godot-forge/release/build.mjs', godot, '--for', 'test', '--practice', f('keys/line.crt'), '--platform', k, '--seq', String(seq), '--show', show, '--out', f('games'), ...loose); if (!r.ok) stop(r.s); }
const games = built(); if (new Set(kinds.map((k) => games[k].commit + games[k].seq)).size > 1) stop('두 게임의 소스가 달라요. 새 폴더로 다시 시작해 주세요.');
const parcel = async (n, news) => { const r = await tool('godot-forge/release/patch.mjs', 'make', godot, '--base', kinds.map((k) => games[k].dir).join(','), '--seq', String(n), '--show', show.replace(/\d+$/, (q) => Number(q) + n - seq), '--news', news, '--shelf', f('shelf'), '--key', f('keys/list.key'), '--with', join(root, 'godot-forge/parcels/42'), ...loose); return r.ok ? lay('trial') : r.s; };
const lay = async (c) => { const r = await tool('moshi-patch/put.mjs', f('shelf'), 'test', c, '--local', f('box')); return r.s.split('\n').at(-1); };
if (!existsSync(f('shelf/test/trial.json'))) { console.log('첫 꾸러미를 만들고 있어요…'); console.log(await parcel(seq + 1, '우체국 앞에 엽서 꽂이가 생겼어요')); }
else for (const c of ['trial', 'all']) if (existsSync(f(`shelf/test/${c}.json`))) await lay(c); // what was there yesterday is there today
// ---- where they are fetched from: as from any page, so that both computers ask what they would ask a friend
const zips = Object.fromEntries(Object.values(games).filter((g) => g.platform !== 'linux-x64').map((g) => { const n = readdirSync(g.dir).find((q) => q.endsWith('.zip')); return ['/' + (g.platform === 'win-x64' ? 'windows' : 'mac') + '.zip', join(g.dir, n)]; }));
plain((q, r) => { if (!near(q.socket)) return q.socket.destroy(); const z = zips[q.url]; if (z) { r.writeHead(200, { 'content-type': 'application/zip', 'content-length': statSync(z).size, 'content-disposition': `attachment; filename="moshi-practice${q.url.replace('/', '-')}"` }); return createReadStream(z).pipe(r); } r.writeHead(q.url === '/' ? 200 : 404, { 'content-type': 'text/html; charset=utf-8' }).end(`<!doctype html><meta name=viewport content="width=device-width"><title>연습 섬</title><body style="font:18px/1.7 system-ui;margin:12vh auto;max-width:26em;padding:0 16px"><h1>연습 섬</h1><p>집 안에서만 열리는 연습판이에요. 시험이 끝나면 지워 주세요.<p><a href="/windows.zip">윈도우 게임 받기</a><p><a href="/mac.zip">맥 게임 받기</a><p>${games['win-x64'].name} · ${seq}번`); }).on('error', (x) => stop(`받는 곳을 열지 못했어요: ${x.code}`)).listen(D.games, '0.0.0.0');
// ---- the owner's hand, from here only
const ask = async (path, body) => { const r = await fetch(`http://127.0.0.1:${D.inIsle}/owner/${path}`, { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${me.owner}`, 'content-type': 'application/json' }, body: body && JSON.stringify(body) }); return { ok: r.ok, ...(await r.json().catch(() => ({}))) }; };
const who = (await ask('friends')).friends, all = async () => { const r = await tool('godot-forge/release/patch.mjs', 'all', '--stage', 'test', '--shelf', f('shelf'), '--pub', f('keys/list.pub')); if (!r.ok) return r.s; const s = await lay('all'), n = Number(/나갔어요: (\d+)/.exec(r.s)?.[1]); await ask('release', { seq: n }); return `${r.s}\n${s}. 켜져 있는 게임에도 알렸어요.`; }; // whoever is playing looks at once
const WORDS = {
  코드: async (n) => { const q = who.find((x) => x.name === n); return q ? `${n}의 초대 코드: ${(await ask('invite', { who: q.who })).code}` : `누구요? ${who.map((x) => x.name).join(', ')}`; },
  친구: async () => (await ask('friends')).friends.filter((q) => q.computers || q.here || q.invited).map((q) => `${q.name}: ${q.here ? '섬에 있어요' : '없어요'}, 컴퓨터 ${q.computers}대${q.book?.rev ? `, 기록 ${q.book.rev}번 받음` : ''}`).join('\n') || '아직 아무도 안 왔어요.',
  소식: async (n, ...x) => (Number(n) > seq ? await parcel(Number(n), x.join(' ') || `새 소식 ${n}`) : `${seq + 1}보다 큰 번호를 적어 주세요.`), 공개: all,
  창고: async (x) => { shut = x === '끄기'; return shut ? '창고가 멈췄어요. 게임은 그대로 켜져야 해요.' : '창고가 다시 열렸어요.'; },
  최소: async (n) => { const r = await ask('release', { min: Number(n), wait: 0, urgent: true }); return r.ok ? `이제 ${n}번부터 들어올 수 있어요.` : JSON.stringify(r); },
};
console.log(`\n연습 섬이 열렸어요 (${games['win-x64'].name}, ${seq}번)\n  게임 받는 곳: http://${me.at}:${D.games}  (맥과 윈도우에서 이 주소를 열어요. 같은 와이파이여야 해요)\n  할 수 있는 말: 코드 민재 | 친구 | 소식 43 글 | 공개 | 창고 끄기 | 창고 켜기 | 최소 42 | 끝\n`);
const l = createInterface({ input: process.stdin }); for await (const s of l) { const [w, ...x] = s.trim().split(/\s+/); if (w === '끝') break; if (w) console.log(WORDS[w] ? await WORDS[w](...x).catch((q) => '안 됐어요: ' + q.message) : '코드 | 친구 | 소식 | 공개 | 창고 | 최소 | 끝'); } process.exit(0);
