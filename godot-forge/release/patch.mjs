// Makes a parcel for games that were handed out already, and lays it on a shelf (a folder): the trial first, then everybody.
//   node godot-forge/release/patch.mjs make <godot> --base <build folder>,<build folder> --seq 42 --show 0.4.2 --news "우체국 앞에 엽서 꽂이가 생겼어요" --shelf <folder> --key <private key file>
//   node godot-forge/release/patch.mjs check --stage test --shelf <folder> --pub <public key file>      reads everything back, as it lies there
//   node godot-forge/release/patch.mjs all   --stage test --shelf <folder> --pub <public key file>      the one press: what is on trial is for everybody
//   ... --with <folder>   laid over the game first (for a rehearsal)      --days 180   how long the list is good      --dirty
// Each base is a folder of build.mjs, one for each kind of computer; without both nothing is made. A parcel holds only what differs from that base.
// The private key is read from the file named and goes nowhere: not into the parcel, the list, the shelf or what is said here.
// It never goes back to a lower number. To take something back, make the older things anew under a higher one.
import { execFileSync, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { createPublicKey } from 'node:crypto';
import { tmpdir } from 'node:os';
import { join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { TARGETS, list, seal, sha, unseal } from './list.mjs';
import { twin, within } from './where.mjs';
import { entries, read, write } from './pck.mjs';
const [what, ...a] = process.argv.slice(2), opt = (k) => (a.includes(k) ? a[a.indexOf(k) + 1] : undefined), has = (k) => a.includes(k), stop = (s) => { console.error('멈춤: ' + s); process.exit(1); };
const root = resolve(fileURLToPath(new URL('../..', import.meta.url))), game = join(root, 'godot'), shelf = opt('--shelf') && resolve(opt('--shelf')), idOf = (stage, pem) => `${stage}-${sha(Buffer.from(createPublicKey(pem).export({ type: 'spki', format: 'pem' }))).slice(0, 12)}`;
if (!shelf || within(root, shelf)) stop('--shelf에 저장소 밖의 폴더를 적어 주세요.');
const put = (f, s) => { writeFileSync(f + '.new', s); renameSync(f + '.new', f); };
/** What a game would find: every parcel for both kinds is there, as long and with the content the list says. */
function whole(stage, channel, pub) {
  const f = join(shelf, stage, `${channel}.json`); if (!existsSync(f)) return null;
  const e = readFileSync(f, 'utf8'), { list: l } = unseal(e, idOf(stage, pub), pub);
  if (l.stage !== stage || l.expires * 1000 < Date.now() || TARGETS.some((t) => !l.targets[t])) throw Error('목록이 이 섬의 것이 아니거나 날짜가 지났거나 한쪽 기기가 빠졌어요');
  for (const [t, q] of Object.entries(l.targets)) for (const p of q.packs) { const g = join(shelf, stage, 'packs', p.sha256 + '.pck'); if (!existsSync(g)) throw Error(`${t}의 파일이 없어요`); const b = readFileSync(g); if (b.length !== p.bytes || sha(b) !== p.sha256) throw Error(`${t}의 파일이 목록과 달라요`); }
  return { e, l };
}
if (what === 'check' || what === 'all') {
  const stage = opt('--stage'), pub = opt('--pub') && readFileSync(opt('--pub'), 'utf8'); if (!['test', 'main'].includes(stage) || !pub) stop('--stage와 --pub을 적어 주세요.');
  try {
    const trial = whole(stage, 'trial', pub); let now = null; try { now = whole(stage, 'all', pub); } catch (x) { if (what === 'check') throw x; }
    const old = now?.l.seq ?? (existsSync(join(shelf, stage, 'all.json')) ? unseal(readFileSync(join(shelf, stage, 'all.json'), 'utf8'), idOf(stage, pub), pub).list.seq : 0);
    if (what === 'check') console.log(`시험: ${trial ? `${trial.l.seq} (${trial.l.show})` : '없음'} · 모두: ${now ? `${now.l.seq} (${now.l.show})` : '없음'}`);
    else { if (!trial) stop('시험에 올린 것이 없어요.'); if (trial.l.seq <= old) stop(`모두에게 나간 것이 ${old}번이에요. 더 높은 번호여야 해요.`); put(join(shelf, stage, 'all.json'), trial.e); if (whole(stage, 'all', pub).l.seq !== trial.l.seq) stop('올린 뒤 다시 읽어 보니 달라요.'); console.log(`모두에게 나갔어요: ${trial.l.seq} (${trial.l.show}) · ${Object.keys(trial.l.targets).join(', ')}`); }
  } catch (x) { stop(x.message); }
} else if (what === 'make') {
  const godot = a[0] && resolve(a[0]), seq = Number(opt('--seq')), show = opt('--show'), news = opt('--news') ?? '', keyFile = opt('--key'), dirs = (opt('--base') ?? '').split(',').filter(Boolean).map((d) => resolve(d)), over = opt('--with') && resolve(opt('--with'));
  if (!godot || !existsSync(godot) || !dirs.length || !keyFile) stop('위의 쓰는 법을 봐 주세요.'); if (within(root, keyFile)) stop('비밀 열쇠가 저장소 안에 있어요. 이 저장소는 공개예요. 밖으로 옮겨 주세요.'); if (within(shelf, keyFile) || dirs.some((d) => within(d, keyFile))) stop('비밀 열쇠가 나눠 줄 파일과 같은 폴더에 있어요. 따로 두세요.');
  if (execFileSync('git', ['status', '--porcelain', '--', 'godot'], { cwd: root, encoding: 'utf8' }).trim() && !has('--dirty')) stop('godot에 아직 커밋하지 않은 것이 있어요.');
  for (const d of dirs) { const m = JSON.parse(readFileSync(join(d, 'made.json'), 'utf8')), b = join(d, 'keep/base.pck'); if (!existsSync(b) || sha(readFileSync(b)) !== m.pack) stop(`바탕이 만들 때와 달라요: ${d}. 나눠 준 그 판의 폴더가 있어야 해요.`); }
  const pem = readFileSync(keyFile, 'utf8'), pub = createPublicKey(pem).export({ type: 'spki', format: 'pem' }), bases = dirs.map((d) => ({ d, ...JSON.parse(readFileSync(join(d, 'made.json'), 'utf8')) })), stage = bases[0].isle, id = idOf(stage, pub);
  if (bases.some((b) => b.isle !== stage || b.commit !== bases[0].commit || b.seq !== bases[0].seq)) stop('바탕이 되는 판들이 서로 다른 섬이나 다른 소스의 것이에요.');
  if (TARGETS.some((t) => !bases.some((b) => b.platform === t))) stop(`두 기기의 바탕이 모두 있어야 해요: ${TARGETS.filter((t) => !bases.some((b) => b.platform === t)).join(', ')}이 없어요.`);
  if (bases.some((b) => !b.keys.some((k) => k.id === id))) stop('나눠 준 게임이 이 열쇠를 몰라요. 받아도 쓰지 않을 거예요.'); if (!(seq > bases[0].seq)) stop(`바탕이 ${bases[0].seq}번이에요. 더 높은 번호를 적어 주세요.`);
  const NEVER = JSON.parse(readFileSync(join(game, 'boot/patch.gd'), 'utf8').match(/^const NEVER := (\[.*\])$/m)[1]), LOOSE = JSON.parse(readFileSync(join(game, 'boot/patch.gd'), 'utf8').match(/^const LOOSE := (\[.*\])$/m)[1]), BOOT = /^\.godot\/exported\/.*-boot\.scn$/ /* the first screen is written anew at every export, though nothing in it has changed */, targets = {}, laid = []; mkdirSync(join(shelf, stage, 'packs'), { recursive: true });
  const boot = execFileSync('git', ['diff', '--stat', bases[0].commit.replace('-dirty', ''), '--', 'godot/boot', 'godot/project.godot', 'godot/fonts'], { cwd: root, encoding: 'utf8' }).trim(); if (boot && !has('--dirty')) stop('첫 화면이나 프로젝트 설정, 글꼴이 바탕과 달라요. 그건 새 설치 파일로만 나갈 수 있어요.\n' + boot);
  for (const b of bases) {
    const work = mkdtempSync(join(tmpdir(), 'moshi-parcel-')), copy = join(work, 'godot'), base = join(b.d, 'keep/base.pck'), at = join(work, 'parcel.pck'); for (const s of ['SIGINT', 'SIGTERM']) process.on(s, () => process.exit(1)); process.on('exit', () => rmSync(work, { recursive: true, force: true }));
    try {
      console.log(`${b.platform} 꾸러미를 만드는 중`); twin(game, copy, (f) => !/^(raw|build)([\\/]|$)/.test(relative(game, f))); if (over) twin(over, copy);
      const old = readFileSync(base); for (const f of ['server.json', 'boot/base.json', 'boot/keys.json', ...(entries(old).some((q) => q.name === 'practice.crt') ? ['practice.crt'] : [])]) writeFileSync(join(copy, f), read(old, f)); for (const [f, t] of Object.entries(b.lay)) writeFileSync(join(copy, f), t); // word for word what that game has
      const run = (args) => { const r = spawnSync(godot, ['--headless', '--path', copy, ...args], { encoding: 'utf8', maxBuffer: 1 << 28 }), s = (r.stdout ?? '') + (r.stderr ?? ''); if (r.status !== 0 || /SCRIPT ERROR|Parse Error|Failed loading/.test(s)) stop(`고도가 멈췄어요:\n${s.split('\n').filter((l) => /ERROR|Error|Failed/.test(l)).slice(0, 6).join('\n')}`); };
      run(['--import']); run(['--export-patch', { 'win-x64': 'Windows', 'mac-universal': 'macOS', 'linux-x64': 'Linux' }[b.platform], at, '--patches', base]);
      const w = readFileSync(at), keep = entries(w).filter((q) => !BOOT.test(q.name)), p = write(Object.fromEntries(keep.map((q) => [q.name, w.subarray(q.at, q.at + q.size)])), Object.fromEntries(keep.map((q) => [q.name, q.flags]))), l = entries(p), had = new Map(entries(old).map((q) => [q.name, q.md5])), no = l.filter((q) => NEVER.some((n) => q.name === n || n.endsWith('/') && q.name.startsWith(n)) || LOOSE.some((n) => q.name.toLowerCase().endsWith(n)) || q.name.includes('..'));
      if (no.length) stop(`꾸러미로 바꿀 수 없는 것이 들어 있어요: ${no.map((q) => q.name).slice(0, 8).join(', ')}`); if (p.length > 200 << 20) stop('200MB가 넘어요. 새 바탕을 만들 때예요.');
      const h = sha(p); writeFileSync(join(shelf, stage, 'packs', h + '.pck'), p); targets[b.platform] = { host: b.host, base: b.base, packs: [{ sha256: h, bytes: p.length }] }; laid.push(`${b.platform}: ${(p.length / 1024).toFixed(0)}KB, 새것 ${l.filter((q) => !had.has(q.name)).length}, 바뀐 것 ${l.filter((q) => had.has(q.name)).length} (${l.map((q) => q.name).slice(0, 12).join(', ')}${l.length > 12 ? ' …' : ''})`);
    } finally { rmSync(work, { recursive: true, force: true }); }
  }
  put(join(shelf, stage, 'trial.json'), seal(list({ stage, seq, show, news, expires: Math.floor(Date.now() / 1000) + Number(opt('--days') ?? 180) * 86400, targets }), id, pem)); whole(stage, 'trial', pub);
  console.log(laid.join('\n') + `\n시험에 올렸어요: ${seq} (${show}). 확인한 뒤에 all로 모두에게.`);
} else stop('make, check, all 가운데 하나예요.');
