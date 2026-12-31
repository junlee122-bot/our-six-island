// Lays what patch.mjs has made into the private place: first the parcels, then, when every one of them has been read back whole, the one list that points at them.
//   node moshi-patch/put.mjs <shelf folder> test trial --local <folder>     into a pretended place on this computer
//   node moshi-patch/put.mjs <shelf folder> test all                        looks only: what would go, and is it whole
// Into the real one it does not go yet: the owner has not opened any (37장). The list itself is signed; whoever could write here could still change nothing in it.
import { spawnSync } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { TARGETS, sha } from '../godot-forge/release/list.mjs';
const root = fileURLToPath(new URL('..', import.meta.url)), [from, stage, channel, ...a] = process.argv.slice(2), at = a.includes('--local') ? resolve(a[a.indexOf('--local') + 1]) : null, stop = (s) => { console.error('멈춤: ' + s); process.exit(1); };
if (!from || !['test', 'main'].includes(stage) || !['trial', 'all'].includes(channel)) stop('node moshi-patch/put.mjs <창고 폴더> test|main trial|all [--local <폴더>]'); if (a.includes('--go')) stop('진짜 창고는 아직 열지 않았어요.');
const f = join(resolve(from), stage, `${channel}.json`); if (!existsSync(f)) stop('그 통로에 올릴 목록이 없어요.');
const raw = readFileSync(f), list = JSON.parse(Buffer.from(JSON.parse(raw).m, 'base64')); if (list.stage !== stage || TARGETS.some((t) => !list.targets[t])) stop('이 섬의 목록이 아니거나 한쪽 기기가 빠졌어요.');
const packs = [...new Set(Object.values(list.targets).flatMap((t) => t.packs.map((p) => p.sha256)))], file = (h) => join(resolve(from), stage, 'packs', `${h}.pck`); for (const h of packs) if (!existsSync(file(h)) || sha(readFileSync(file(h))) !== h) stop('목록에 적힌 파일이 없거나 내용이 달라요.');
console.log(`${stage} ${channel}: ${list.seq} (${list.show}) · 파일 ${packs.length}개`); if (!at) { console.log('여기까지는 보기만 했어요.'); process.exit(0); }
const box = `moshi-patch-${stage}`, work = mkdtempSync(join(tmpdir(), 'moshi-put-')), w = (...x) => spawnSync(process.execPath, ['node_modules/wrangler/bin/wrangler.js', 'r2', 'object', ...x, '--local', '--persist-to', at, '--config', 'moshi-patch/wrangler.jsonc', '--env', stage], { cwd: root, encoding: 'utf8', env: { ...process.env, CI: '1', WRANGLER_SEND_METRICS: 'false' } }), back = (name) => { const t = join(work, 'back'); rmSync(t, { force: true }); return w('get', `${box}/${name}`, '--file', t).status === 0 && existsSync(t) ? readFileSync(t) : null; };
try {
  for (const h of packs) { const name = `${stage}/packs/${h}.pck`; if (sha(back(name) ?? '') === h) continue; const r = w('put', `${box}/${name}`, '--file', file(h)); if (r.status !== 0 || sha(back(name) ?? '') !== h) throw Error('파일을 놓지 못했어요. 목록은 그대로예요.\n' + (r.stderr || r.stdout).slice(-400)); }
  const name = `${stage}/${channel}.json`, was = back(name), old = was && JSON.parse(Buffer.from(JSON.parse(was).m, 'base64')).seq; if (old > list.seq || old === list.seq && !was.equals(raw)) throw Error(`거기에는 이미 ${old}번이 있어요. 더 높은 번호여야 해요.`);
  writeFileSync(join(work, 'list'), raw); if (w('put', `${box}/${name}`, '--file', join(work, 'list')).status !== 0 || !back(name)?.equals(raw)) throw Error('목록을 놓지 못했어요.'); console.log(`놓았어요: ${list.seq}`);
} catch (x) { process.exitCode = 1; console.error('멈춤: ' + x.message); } finally { rmSync(work, { recursive: true, force: true }); }
