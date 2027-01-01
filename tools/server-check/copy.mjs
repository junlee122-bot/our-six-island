// 진짜 시험 섬의 사본을 받아, 새 서버가 그대로 읽는지 이 컴퓨터 안에서만 본다. 섬에는 읽기(GET) 두 번뿐이고 아무것도 바꾸지 않는다.
//   (새 소스 폴더에서)  node tools/server-check/copy.mjs            섬에서 사본을 받아 본다
//                       node tools/server-check/copy.mjs <사본.json>  받아 둔 사본으로 다시 본다
// 주소와 열쇠는 MOSHI_URL_TEST, MOSHI_OWNER_KEY_TEST에서 읽고, 없으면 물어본다. 화면에는 주소, 열쇠, 친구 이름, 글을 내지 않고 개수만 낸다.
import { spawn, spawnSync } from 'node:child_process';
import { randomBytes } from 'node:crypto';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:net';
import { homedir, tmpdir } from 'node:os';
import { join, relative, resolve, isAbsolute } from 'node:path';
import { createInterface } from 'node:readline';

const WR = 'node_modules/wrangler/bin/wrangler.js', win = process.platform === 'win32', nap = (ms) => new Promise((r) => setTimeout(r, ms)), OWNER = randomBytes(24).toString('hex');
class Stop extends Error {}
let bad = 0, asked = 0, kid = null, url = '', key = '';
const ok = (w, y) => { asked++; if (!y) bad++; console.log(y ? '  됨  ' : '  안됨', w); return y; };
const hide = (s) => [url, url.replace(/^https?:\/\//, ''), key].filter((x) => x.length > 5).reduce((t, x) => t.replaceAll(x, '***'), String(s)).replace(/[\w.-]+\.workers\.dev/g, '***');
const type = (q) => new Promise((done) => { const r = createInterface({ input: process.stdin, output: process.stdout, terminal: true }); r.question(q + ' (화면에 보이지 않아요): ', (a) => { r.close(); console.log(); done(a.trim()); }); r._writeToOutput = () => {}; });
const ask = async (base, path, k, body) => { const r = await fetch(new URL(path, base), { method: body ? 'POST' : 'GET', redirect: 'error', headers: { authorization: `Bearer ${k}`, 'content-type': 'application/json' }, body: body && JSON.stringify(body), signal: AbortSignal.timeout(60000) }); return { ...(await r.json().catch(() => ({}))), status: r.status }; };
const tables = (o) => Object.keys(o).filter((t) => Array.isArray(o[t])).sort(), lines = (rows) => JSON.stringify((rows ?? []).map((r) => JSON.stringify(Object.entries(r).sort())).sort());
const still = (t, r) => (t === 'letters' ? { ...r, watch: '', aloud: 0 } : r); // 누구에게 보여 주던 중인지는 사본에 들지 않는다
const MUST = ['books', 'days', 'invites', 'keys', 'olds', 'writes']; // 비어 있어도 늘 들어 있는 표. 그 뒤에 생긴 표는 비면 사본에 없다
const wrong = (o) => (o?.moshi !== 1 ? `moshi 값이 1이 아니에요` : !Number.isFinite(o.at) ? '내보낸 시각이 없어요' : MUST.filter((t) => !(t in o)).length ? `표가 빠졌어요: ${MUST.filter((t) => !(t in o)).map((t) => NAME[t] ?? t).join(', ')}` : Object.entries(o).some(([t, v]) => !['moshi', 'at', 'status'].includes(t) && !(Array.isArray(v) && v.every((x) => x && typeof x === 'object' && !Array.isArray(x)))) ? '표가 아닌 것이 섞여 있어요' : '');
/** 두 사본에서 달라진 표. 어느 한쪽에만 있는 표도 달라진 것이다. */
const differ = (a, b) => [...new Set([...tables(a), ...tables(b)])].sort().map((t) => [t, !(t in a) ? '새로 생김' : !(t in b) ? '사라짐' : lines(a[t]) !== lines(b[t]) ? '내용이 바뀜' : '']).filter(([, w]) => w);
const NAME = { books: '친구들의 기록', olds: '지난 기록', writes: '받아 적은 차례', keys: '쓰던 컴퓨터의 열쇠', invites: '초대 코드' };
const shut = () => { if (!kid) return; if (win) spawnSync('taskkill', ['/pid', String(kid.pid), '/t', '/f']); else try { process.kill(-kid.pid, 'SIGKILL'); } catch { /* 이미 꺼졌다 */ } kid = null; };
const dir = mkdtempSync(join(tmpdir(), 'moshi-copy-')), sweep = () => { shut(); try { rmSync(dir, { recursive: true, force: true, maxRetries: 20, retryDelay: 200 }); } catch { console.log('치우지 못한 임시 폴더:', dir); } };
for (const s of ['SIGINT', 'SIGTERM']) process.on(s, () => { sweep(); process.exit(1); });
try {
  if (!existsSync('moshi-server/src/museum.ts') || !existsSync(WR)) throw new Stop('새 소스 폴더에서, npm ci를 한 뒤에 돌려 주세요.');
  // ---- 사본
  let file = process.argv[2], o;
  if (file) o = JSON.parse(readFileSync(file, 'utf8'));
  else {
    url = process.env.MOSHI_URL_TEST || await type('시험 섬 주소'); key = process.env.MOSHI_OWNER_KEY_TEST || await type('시험 섬 운영자 열쇠');
    if (!/^https:\/\/|^http:\/\/127\.0\.0\.1:/.test(url)) throw new Stop('주소는 https로 시작해야 해요.');
    const h = await ask(url, '/health', ''); if (h.status !== 200) throw new Stop(`섬이 대답하지 않아요 (${h.status}).`);
    console.log(`떠 있는 섬: ${h.stage ?? '이름 없음'}, 서버 소스 ${h.commit ?? '모름'}, 나눠 준 게임 ${h.build ?? '모름'}`);
    if (h.stage && h.stage !== 'test') throw new Stop('시험 섬이 아니에요. 그만둘게요.');
    o = await ask(url, '/owner/export', key); if (o.status !== 200) throw new Stop(`섬이 사본을 주지 않아요 (${o.status}). 열쇠를 확인해 주세요.`); delete o.status;
    const to = join(homedir(), 'moshi-copies'), r = relative(resolve('.'), to); if (!r || (!r.startsWith('..') && !isAbsolute(r))) throw new Stop('이 저장소 안에는 사본을 두지 않아요.');
    mkdirSync(to, { recursive: true }); file = join(to, `moshi-${new Date().toISOString().slice(0, 19).replace(/:/g, '')}-${randomBytes(3).toString('hex')}.json`); writeFileSync(file, JSON.stringify(o), { mode: 0o600, flag: 'wx' });
    console.log(`사본을 받았어요: ${file}\n친구들의 기록이 들어 있으니 올리거나 보내지 마세요.`);
  }
  if (wrong(o)) throw new Stop(`섬의 사본이 아니에요. ${wrong(o)}`);
  console.log(`사본 크기 ${(Buffer.byteLength(JSON.stringify(o)) / 1048576).toFixed(2)}MB. ${tables(o).map((t) => `${NAME[t] ?? t} ${o[t].length}`).join(', ')}`);
  ok('한 번에 되돌려 놓을 수 있는 크기', Buffer.byteLength(JSON.stringify({ copy: o })) < 24 << 20);
  // ---- 새 서버, 이 컴퓨터 안에서만
  const free = () => new Promise((done) => { const s = createServer(); s.listen(0, '127.0.0.1', () => { const { port } = s.address(); s.close(() => done(port)); }); }), port = await free(), eye = await free(), here = `http://127.0.0.1:${port}`; let said = '';
  kid = spawn(process.execPath, [WR, 'dev', '--local', '--config', 'moshi-server/wrangler.jsonc', '--port', String(port), '--ip', '127.0.0.1', '--inspector-port', String(eye), '--persist-to', dir, '--var', `OWNER_KEY:${OWNER}`, '--var', 'STAGE:test', '--show-interactive-dev-session=false', '--log-level', 'warn'], { detached: !win, windowsHide: true, stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, MOSHI_URL_TEST: '', MOSHI_OWNER_KEY_TEST: '', WRANGLER_SEND_METRICS: 'false', CI: '1' } });
  kid.stdout.on('data', (d) => (said += d)); kid.stderr.on('data', (d) => (said += d));
  let up = false; for (let i = 0; i < 300 && !up; i++) { up = await fetch(here + '/health').then((r) => r.ok).catch(() => false); if (!up) await nap(200); }
  if (!up) throw new Stop(`새 서버가 이 컴퓨터에서 켜지지 않아요.\n${hide(said).slice(-800)}`);
  const put = await ask(here, '/owner/import', OWNER, { copy: o }); if (ok(`새 서버가 사본을 받아들인다${put.status === 200 ? '' : ` (${put.status} ${hide(put.error ?? '')})`}`, put.status === 200)) {
    const got = await ask(here, '/owner/export', OWNER), ill = got.status !== 200 ? got.status : wrong(got); ok(`새 서버가 내보낸 사본도 온전하다${ill ? ` (${ill})` : ''}`, !ill);
    for (const t of tables(o)) ok(`${NAME[t] ?? t} ${o[t].length}줄이 한 글자도 다르지 않다`, Array.isArray(got[t]) && lines(got[t]) === lines(o[t].map((r) => still(t, r))));
    console.log(`  새로 생긴 장부 ${tables(got).filter((t) => !(t in o)).length}가지. 하나로 합쳐진 박물관의 전시 ${got.shown?.length ?? 0}가지`);
    const f = await ask(here, '/owner/friends', OWNER); ok('운영자 화면이 열린다', f.status === 200);
    const b = await ask(here, '/owner/backup', OWNER, { who: 'all' }); ok('새 서버가 이 자료로 백업하고 다시 읽어 확인한다', b.status === 200);
  }
  // ---- 진짜 섬은 그대로인가 (읽기만)
  if (url) {
    const z = await ask(url, '/owner/export', key), ill = z.status !== 200 ? `대답 ${z.status}` : wrong(z);
    if (ok(`진짜 섬을 다시 읽었고 온전하다${ill ? ` (${ill}). 그대로인지는 알 수 없어요` : ''}`, !ill)) { const moved = differ(o, z); console.log(moved.length ? `  참고: 그사이 섬에서 달라진 표 ${moved.length}가지: ${moved.map(([t, w]) => `${NAME[t] ?? t} ${w}`).join(', ')}. 누가 놀고 있으면 그럴 수 있어요. 이 도구는 읽기만 했어요` : '  진짜 섬은 처음 그대로예요'); }
  }
} catch (x) { bad++; console.log('그만뒀어요:', hide(x instanceof Stop ? x.message : `${x?.name}: ${x?.message} ${x?.cause?.code ?? ''}`)); }
sweep(); console.log(`확인 ${asked}가지, 문제 ${bad}가지`); process.exitCode = bad ? 1 : 0;
