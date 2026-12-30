// The one way a newer server goes up. Without --go it only looks and says what it would do.
//   node moshi-server/deploy.mjs test                     look: is everything there, is it the right island, is the key the right one
//   node moshi-server/deploy.mjs test --go                a copy first, then up, then looked over; taken back by itself when anything is wrong
//   ... --build test-abc1234   also tells every game that this build is out now. Without it the build the server knows stays as it is
//   ... --first                an island that has never been up. The only time the owner's key is laid down. It is never replaced by this tool
// What it needs comes from the surroundings and is never written down or shown. Each island has its own; the other's is never used instead:
//   test: MOSHI_URL_TEST, MOSHI_OWNER_KEY_TEST      main: MOSHI_URL_MAIN, MOSHI_OWNER_KEY
//   Cloudflare: CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID, or a computer that is logged in with wrangler
import { execFileSync, spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const a = process.argv.slice(2), isle = a[0], has = (k) => a.includes(k), go = has('--go'), first = has('--first'), build = has('--build') ? a[a.indexOf('--build') + 1] : null;
class Stop extends Error {}
const stop = (s) => { throw new Stop(s); }, say = (s) => console.log(s);
const WANT = { test: ['MOSHI_URL_TEST', 'MOSHI_OWNER_KEY_TEST'], main: ['MOSHI_URL_MAIN', 'MOSHI_OWNER_KEY'] }[isle];
const root = fileURLToPath(new URL('..', import.meta.url)), git = (...x) => execFileSync('git', x, { cwd: root, encoding: 'utf8' }).trim(), nap = (ms) => new Promise((r) => setTimeout(r, ms));
let url = '', key = '';
const hide = (s) => [url, url.replace(/^https?:\/\//, ''), key].filter((x) => x.length > 7).reduce((t, x) => t.replaceAll(x, '***'), s).replace(/[\w.-]+\.workers\.dev/g, '***'); // this repository and its logs are public
const wrangler = (...x) => { // `in` goes through stdin only
  const input = typeof x.at(-1) === 'object' ? x.pop().in : undefined, w = process.env.MOSHI_WRANGLER || 'node_modules/wrangler/bin/wrangler.js'; // a stand-in, for check_deploy alone
  const r = spawnSync(process.execPath, [w, ...x, '--config', 'moshi-server/wrangler.jsonc', '--env', isle], { cwd: root, input, encoding: 'utf8', env: { ...process.env, WRANGLER_SEND_METRICS: 'false' } });
  const said = hide(`${r.stdout ?? ''}${r.stderr ?? ''}`.trim()); if (said) say(said.replace(/^/gm, '    ')); return r.status === 0;
};
const ask = async (path, body) => { try { const r = await fetch(url + path, { method: body ? 'POST' : 'GET', headers: { ...(path.startsWith('/owner') ? { authorization: `Bearer ${key}` } : {}), 'content-type': 'application/json' }, body: body && JSON.stringify(body), signal: AbortSignal.timeout(20000) }); return { status: r.status, ...(await r.json().catch(() => ({}))) }; } catch { return { status: 0 }; } };
const books = (o) => new Map(o.books.map((b) => [b.who, b.rev]));

async function run() {
  if (!WANT) stop('어느 섬인지 적어 주세요: node moshi-server/deploy.mjs test | main');
  const lack = WANT.filter((k) => !process.env[k]?.trim());
  if (lack.length) stop(`비어 있는 값이 있어서 멈췄어요: ${lack.join(', ')}. 다른 섬의 값으로 대신하지 않아요.`);
  [url, key] = WANT.map((k) => process.env[k].trim()); url = url.replace(/\/+$/, '');
  if (!/^https:\/\/|^http:\/\/127\.0\.0\.1:/.test(url)) stop('주소는 https로 시작해야 해요.');
  if (key.length < 24) stop('운영자 열쇠가 24자보다 짧아요.');
  if (isle === 'main' && process.env.MOSHI_OWNER_KEY_TEST?.trim() === key) stop('진짜 섬과 시험 섬의 운영자 열쇠가 같아요. 서로 달라야 해요.');
  if (build !== null && !/^[\w.-]{3,40}$/.test(build ?? '')) stop('--build 뒤에 판 이름을 적어 주세요.');
  const commit = git('rev-parse', '--short', 'HEAD');
  if (!process.env.MOSHI_WRANGLER && git('status', '--porcelain', '--', 'moshi-server')) stop('moshi-server에 아직 커밋하지 않은 것이 있어요. 올린 것이 무엇인지 알 수 있게 먼저 커밋해 주세요.');

  const was = await ask('/health');
  if (first) { if (was.ok) stop('이 주소에서 이미 섬이 대답해요. --first는 아직 한 번도 올리지 않은 섬에만 써요.'); if (was.status !== 404) stop(`이 주소가 빈 자리인지 알 수 없어요 (${was.status || '닿지 않음'}). 인터넷과 주소를 확인하고 다시 해 주세요. 닿지 않는 것을 새 섬으로 여기지 않아요.`); }
  else {
    if (was.status !== 200 || was.ok !== true) stop(`지금 섬이 대답하지 않아요 (${was.status}). 주소를 확인해 주세요.`);
    if (was.stage !== isle) stop(`이 주소는 ${isle} 섬이 아니라 ${was.stage || '모르는'} 섬이에요.`);
  }
  const now = first ? null : await ask('/owner/friends');
  if (now?.status === 401) stop('가지고 있는 운영자 열쇠가 서버의 것과 달라요. 서버의 열쇠는 바꾸지 않아요. 맞는 열쇠를 넣어 주세요.');
  if (now && now.status !== 200) stop(`운영자 화면이 대답하지 않아요 (${now.status}).`);
  const named = build ?? now?.build ?? '';
  say(`${isle} 섬 · 지금 ${was.commit || '커밋 모름'} → ${commit} · 게임 판 ${now?.build || '없음'}${build ? ` → ${build}` : ' 그대로'} · 지금 ${now ? now.friends.filter((f) => f.here).length : 0}명이 섬에 있어요`);
  if (!wrangler('deploy', '--dry-run')) stop('서버를 묶는 데 실패했어요.');
  if (!go) { say('여기까지는 보기만 했어요. 올리려면 --go를 붙여 주세요.'); return; }

  let before = null;
  if (!first) { // nothing goes up before there is a copy of what is there
    const c = await ask('/owner/backup', { who: 'all' }); if (c.status !== 200 || !c.name) stop(`백업이 되지 않아서 올리지 않았어요 (${c.status}).`);
    before = await ask('/owner/export'); if (before.status !== 200) stop('지금 기록을 읽지 못해서 올리지 않았어요.');
    say(`백업: ${c.name}, ${before.books.length}명의 기록`);
  }
  if (!wrangler('deploy', '--var', `COMMIT:${commit}`, ...(named ? ['--var', `BUILD:${named}`] : []), '--message', `${isle}-${commit}`)) stop('올리지 못했어요. 예전 서버가 그대로 있어요.');
  if (first && !wrangler('secret', 'put', 'OWNER_KEY', { in: key })) stop('섬은 올라갔지만 운영자 열쇠를 넣지 못했어요. 열쇠를 넣을 때까지 아무도 들어올 수 없어요.');
  let why = '';
  for (let n = 0; n < 20; n++) { // the new one takes a moment to be everywhere
    const h = await ask('/health'), f = h.commit === commit ? await ask('/owner/friends') : null, after = f?.status === 200 ? await ask('/owner/export') : null;
    why = h.status !== 200 ? `대답하지 않음 (${h.status})` : h.commit !== commit ? `아직 예전 서버 (${h.commit || '모름'})` : h.stage !== isle ? `다른 섬 (${h.stage})` : f.status !== 200 ? `운영자 열쇠가 통하지 않음 (${f.status})` : f.friends.length !== 9 ? '친구가 아홉이 아님' : !f.bucket ? '백업 상자가 이어지지 않음' : after.status !== 200 ? '기록을 읽지 못함' : '';
    if (!why && before) { const b = books(after); for (const [w, rev] of books(before)) if (!(b.get(w) >= rev)) why = `${w}의 기록이 예전보다 오래됨`; if (after.keys.length < before.keys.length) why = '컴퓨터 열쇠가 줄어듦'; }
    if (!why) { say(`올렸어요. ${isle} 섬 · ${commit} · 게임 판 ${named || '없음'}. 기록과 열쇠가 그대로 있는 것을 확인했어요.`); return; }
    await nap(process.env.MOSHI_WRANGLER ? 100 : 3000);
  }
  if (first) stop(`올라간 섬이 이상해요: ${why}.`);
  const back = wrangler('rollback', '--yes', '--message', `${commit}-went-wrong`);
  stop(`올라간 섬이 이상해서(${why}) ${back ? '바로 전 서버로 되돌렸어요.' : '되돌리려 했지만 실패했어요. Cloudflare 화면에서 되돌려 주세요.'} 기록은 지우지 않았어요.`);
}
try { await run(); } catch (e) { if (!(e instanceof Stop)) throw new Error(hide(String(e?.message))); console.error(`멈춤: ${e.message}`); process.exitCode = 1; }
