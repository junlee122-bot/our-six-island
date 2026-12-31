// The island in one file, and back again. The owner's key is read from MOSHI_OWNER_KEY and is never written down or shown.
//   node moshi-server/backup.mjs save <address> <folder>        take a copy; keep the folder outside this repository: it is public
//   node moshi-server/backup.mjs try  <file>                    a rehearsal: put it back on a server on this computer and compare
//   node moshi-server/backup.mjs back <address> <file> [--over] put it back for real; without --over only onto an empty island
import { chmod, mkdir, readFile, writeFile } from 'node:fs/promises';
import { randomBytes } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { isAbsolute, join, relative, resolve } from 'node:path';

const [what, a, b, ...rest] = process.argv.slice(2), key = process.env.MOSHI_OWNER_KEY ?? '';
const out = (s) => { console.error(s); process.exit(1); };
const ask = async (url, path, k, body) => {
  if (!/^https:\/\/|^http:\/\/127\.0\.0\.1:/.test(url)) out('주소는 https로 시작해야 해요.');
  const r = await fetch(new URL(path, url), { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${k}`, 'content-type': 'application/json' }, body: body && JSON.stringify(body) }), o = await r.json().catch(() => ({}));
  if (!r.ok) out(`섬이 거절했어요 (${r.status}): ${o.error ?? ''}`); return o;
};
const names = (o) => `${o.books.length}명의 기록, 지난 기록 ${o.olds.length}개, 컴퓨터 열쇠 ${o.keys.length}개 (${new Date(o.at).toLocaleString('ko-KR', { timeZone: 'Asia/Seoul' })})`;
const tables = (o) => Object.keys(o).filter((t) => Array.isArray(o[t])).sort(), lines = (o, t) => JSON.stringify((o[t] ?? []).map((r) => JSON.stringify(Object.entries(r).sort())).sort()); // every table, whatever order its lines are in
const still = (t, r) => (t === 'letters' ? { ...r, watch: '', aloud: 0 } : r); // the same as in src/books.ts: who is being shown a letter just then is no part of a copy
const inside = (here, dir) => { const r = relative(here, dir); return !r || (!r.startsWith('..') && !isAbsolute(r)); }; // on Windows too

if (what === 'save' && a && b) {
  if (!key) out('MOSHI_OWNER_KEY가 비어 있어요.');
  const dir = resolve(b), here = resolve(fileURLToPath(new URL('..', import.meta.url))); if (inside(here, dir)) out('이 저장소는 공개라서 여기에는 저장하지 않아요. 다른 폴더를 적어 주세요.');
  const o = await ask(a, '/owner/export', key), file = join(dir, `moshi-${new Date(o.at + 9 * 3600e3).toISOString().slice(0, 19).replace(/:/g, '')}-${randomBytes(3).toString('hex')}.json`);
  await mkdir(dir, { recursive: true }); await writeFile(file, JSON.stringify(o), { mode: 0o600, flag: 'wx' }); await chmod(file, 0o600); console.log(`${file}\n${names(o)}`); const mb = Buffer.byteLength(JSON.stringify(o)) / 1048576; if (mb > 18) console.log(`사본이 ${mb.toFixed(0)}MB예요. 24MB를 넘으면 한 번에 되돌려 놓을 수 없어요. 개발자에게 알려 주세요.`);
} else if (what === 'try' && a) {
  const o = JSON.parse(await readFile(a, 'utf8')), { OWNER, kit } = await import('./kit.mjs'), k = await kit(); await k.serve();
  const put = await k.ask('/owner/import', { copy: o }), got = await k.ask('/owner/export'); k.ok(`받아들임: ${put.status} ${put.error ?? ''}`, put.status === 200 && OWNER); for (const t of tables(o)) k.ok(`${t}: ${o[t].length}줄, 한 글자도 다르지 않음${t === 'letters' ? ' (누구에게 보여 주던 중인지만 빼고)' : ''}`, got.status === 200 && lines(got, t) === lines({ [t]: o[t].map((r) => still(t, r)) }, t)); console.log(names(o)); await k.done();
} else if (what === 'back' && a && b) {
  if (!key) out('MOSHI_OWNER_KEY가 비어 있어요.');
  const o = JSON.parse(await readFile(b, 'utf8')), r = await ask(a, '/owner/import', key, { copy: o, over: rest.includes('--over') }); console.log(`${r.books}명의 기록을 되돌려 놓았어요. ${names(o)}`);
} else out('save <주소> <폴더> | try <파일> | back <주소> <파일> [--over]');
