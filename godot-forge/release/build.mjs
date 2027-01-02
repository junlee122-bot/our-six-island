// Makes a game to hand out. Nothing in the project is changed: it is built from a copy, with that island's own settings laid in.
//   node godot-forge/release/build.mjs <godot> --for test     walks to the test island
//   node godot-forge/release/build.mjs <godot> --for main     walks to the real one (not open yet)
//   node godot-forge/release/build.mjs <godot> --for solo     alone, without a server
//   ... --platform win-x64 | mac-universal    one kind of computer at a time (Windows if nothing is said); each has a folder of its own, so
//                         both can be made at once and neither clears the other away
//   ... --seq 41 --show 0.4.1    the number of the release, the same for both kinds, and how a friend would say it
//   ... --out <folder>    where to (outside this repository by default: ../moshi-out)
//   ... --debug           with the debug template, should a release one still trip somewhere
//   ... --dirty           although something is not committed yet; the name says so
//   ... --practice <crt>  for an island about the house only (practice.mjs): another name, another place for its saves, and that one paper laid in
// The address is read from MOSHI_URL_TEST or MOSHI_URL_MAIN and is never written into the repository. Without it nothing is made:
// a game for an island never turns into a game for one alone.
// A game that fetches what is new by itself also needs MOSHI_PATCH_URL_TEST (or _MAIN) and MOSHI_PATCH_PUB_TEST (or _MAIN): a file with the public
// half of the key, and never the other. Without the two it is a game as before, that fetches nothing. keep/ is for patch.mjs and is not handed out. Afterwards the pack is opened and looked through, and on Windows
// the game is started, played and shut a few times (exit.mjs).
import { execFileSync, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { get } from 'node:https';
import { homedir, tmpdir } from 'node:os';
import { join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createPublicKey } from 'node:crypto';
import { sha } from './list.mjs';
import { entries } from './pck.mjs';
import { called, machines, rewrite, unzip, zip } from './zip.mjs';
import { twin, within } from './where.mjs';
import { home } from './lan.mjs';
import { stale } from '../from.mjs';

// Where each one keeps its saves. These names never change again: whoever renames one takes everybody's island away.
// The test one is called after the first build that was handed out, and stays so in every later test build.
const SAVES = { test: 'MoshiIslandTest-0ac00fa', main: '', solo: '' }; // '' = Godot's own place under the game's name, where it has been from the first day
const NAMES = { test: ['MoshiIsland-Test.exe', '범타듀밸리2-시험섬'], main: ['범타듀밸리2.exe', '범타듀밸리2'], solo: ['범타듀밸리2.exe', '범타듀밸리2-혼자'] };
// Drawn and baked by tools, not by the editor; a fresh checkout does not have them all.
const DRILL = { saves: 'MoshiIslandPractice', names: ['MoshiIsland-Practice.exe', '범타듀밸리2-연습'] }; // never where the real test island keeps anything
// A Mac takes an app for broken when the files inside it have Korean names: its paper of seals is written in one spelling and read in another. So inside it is
// called this, for ever, and everything a friend sees (the app, the menu, the window) is Korean as before. Its saves lie where they always have: see MACHOME.
const INSIDE = 'MoshiIsland', TITLE = '범타듀밸리2', MACHOME = `Godot/app_userdata/${TITLE}`;
const PLATFORMS = { 'win-x64': 'Windows', 'mac-universal': 'macOS', 'linux-x64': 'Linux' }; // the last is handed to nobody: it is what the checks can really start here
const BAKED = ['people/me.scn', 'people/gab.scn', 'shaders/water.res', 'baked/island.scn', 'baked/splat.res', 'baked/land.bin', 'baked/land.json', 'baked/leans.json', 'baked/rooms.json'];

const a = process.argv.slice(2), opt = (k) => (a.includes(k) ? a[a.indexOf(k) + 1] : undefined), has = (k) => a.includes(k);
const root = resolve(fileURLToPath(new URL('../..', import.meta.url))), game = join(root, 'godot'), godot = a[0] && resolve(a[0]), isle = opt('--for'), platform = opt('--platform') ?? 'win-x64', mac = platform === 'mac-universal', seq = Number(opt('--seq') ?? 0), show = opt('--show') ?? '0.1.0';
const stop = (s) => { console.error('멈춤: ' + s); process.exit(1); };
if (!godot || !existsSync(godot) || !(isle in SAVES)) stop('node godot-forge/release/build.mjs <고도> --for test|main|solo --platform win-x64|mac-universal');
if (has('--mac')) stop('맥은 따로 만들어요: --platform mac-universal');
if (!(platform in PLATFORMS) || platform === 'linux-x64' && !has('--dirty')) stop('--platform 뒤에는 win-x64나 mac-universal을 적어 주세요.');
if (!Number.isSafeInteger(seq) || seq < 0 || !/^\d+\.\d+\.\d+$/.test(show)) stop('--seq는 정수, --show는 0.4.1처럼 적어 주세요.');
const TRY = process.platform === 'win32' ? '' : process.env.MOSHI_EXIT_CHECK ?? ''; // check_build.mjs puts a stand-in here; on Windows it is always the real one
const drill = opt('--practice') && readFileSync(resolve(opt('--practice')), 'utf8'); if (drill && (isle !== 'test' || !/^-----BEGIN CERTIFICATE-----/.test(drill) || /PRIVATE/.test(drill))) stop('--practice는 --for test와 함께, 인증서 파일로만 써요 (practice.mjs가 해 줘요).');
if (drill) { SAVES.test = DRILL.saves; NAMES.test = DRILL.names; }
const id = isle === 'main' ? '' : drill ? '.practice' : '.' + isle;
const git = (...x) => execFileSync('git', x, { cwd: root, encoding: 'utf8' }).trim(), dirty = git('status', '--porcelain', '--', 'godot') !== '';
if (dirty && !has('--dirty')) stop('godot에 아직 커밋하지 않은 것이 있어요. 나눠 준 판이 어느 소스인지 알 수 있게 먼저 커밋해 주세요 (시험이면 --dirty).');
const commit = git('rev-parse', '--short', 'HEAD') + (dirty ? '-dirty' : ''), name = `${drill ? 'practice' : isle}-${commit}`, done = resolve(opt('--out') ?? join(root, '..', 'moshi-out'), `${name}-${seq}-${platform}`), out = done + '.making';
if (existsSync(done)) stop(`이미 만든 판이에요: ${done}. 나눠 준 판의 폴더는 다음 꾸러미의 바탕이라 지우거나 덮어쓰지 않아요. 새로 만들려면 --seq를 올리거나 --out으로 다른 곳을 적어 주세요.`);
if (within(root, done)) stop('이 저장소는 공개라서 여기에는 만들지 않아요. --out으로 다른 폴더를 적어 주세요.');

// ---- the island's address
const ask = (u) => new Promise((done, no) => { get(u, { ca: drill, timeout: 20000 }, (r) => { let s = ''; r.on('data', (d) => (s += d)); r.on('end', () => done({ json: () => JSON.parse(s) })); }).on('error', no); }); // believing the one paper, as that game will
const URL_ = isle === 'solo' ? '' : (process.env[`MOSHI_URL_${isle.toUpperCase()}`] ?? '').trim().replace(/\/+$/, '');
if (isle !== 'solo') {
  if (!/^https:\/\/[^/]+$/.test(URL_) && !(has('--dirty') && /^http:\/\/127\.0\.0\.1:\d+$/.test(URL_))) // a rehearsal on this computer
    stop(`MOSHI_URL_${isle.toUpperCase()}에 섬 주소(https://...)를 넣어 주세요. 주소 없이는 만들지 않아요.`);
  const far = (u) => !home(new URL(u).hostname); if (/^https/.test(URL_) && far(URL_) === !!drill) stop(drill ? '연습판은 집 안 주소로만 만들어요.' : '집 안에서만 통하는 주소예요. 나눠 줄 판은 만들지 않아요. 연습은 practice.mjs로 해요.');
  const h = await (drill ? ask : fetch)(URL_ + '/health', { signal: AbortSignal.timeout(20000) }).then((r) => r.json()).catch(() => null);
  if (!h?.ok) stop('그 주소에서 섬이 대답하지 않아요.');
  if (h.stage !== isle) stop(`그 주소는 ${isle} 섬이 아니라 ${h.stage} 섬이에요.`);
  const v = Number(readFileSync(join(game, 'net.gd'), 'utf8').match(/^const V := (\d+)/m)?.[1]);
  if (h.v !== v) stop(`섬은 ${h.v}번 말을, 이 게임은 ${v}번 말을 써요. 서버를 먼저 맞춰 주세요.`);
}

// ---- where it asks for what is new, and whom it believes
const UP = isle.toUpperCase(), PATCH = isle === 'solo' ? '' : (process.env[`MOSHI_PATCH_URL_${UP}`] ?? '').trim().replace(/\/+$/, ''), pubs = [];
if (PATCH) {
  if (!/^https:\/\/[^/]+(\/[\w-]+)*$/.test(PATCH) && !(has('--dirty') && /^http:\/\/127\.0\.0\.1:\d+$/.test(PATCH))) stop(`MOSHI_PATCH_URL_${UP}는 https로 시작해야 해요.`);
  for (const f of (process.env[`MOSHI_PATCH_PUB_${UP}`] ?? '').split(',').map((x) => x.trim()).filter(Boolean)) { // one, or two while the old one is being replaced
    const pem = readFileSync(f, 'utf8'); if (/PRIVATE/.test(pem)) stop('이건 비밀 열쇠예요. 게임에는 공개 열쇠만 들어가요.');
    const k = createPublicKey(pem); if (k.asymmetricKeyType !== 'rsa' || k.asymmetricKeyDetails.modulusLength < 3072) stop('RSA 3072 이상의 공개 열쇠가 필요해요.');
    const spki = k.export({ type: 'spki', format: 'pem' }); pubs.push({ id: `${isle}-${sha(Buffer.from(spki)).slice(0, 12)}`, pem: spki });
  }
  if (!pubs.length) stop(`MOSHI_PATCH_PUB_${UP}에 공개 열쇠 파일을 적어 주세요. 확인할 수 없는 것은 받지 않게 만들어요.`);
  if (!seq) stop('새 소식을 받는 판에는 --seq가 있어야 해요.');
}

// ---- a copy, with its own settings
const lack = BAKED.filter((f) => !existsSync(join(game, f)));
if (lack.length) stop(`구워 둔 것이 빠졌어요: ${lack.join(', ')}. godot/README.md의 순서대로 먼저 구워 주세요.`);
const old = await stale(); if (old.length) stop(`구워 둔 것이 지금 코드와 달라요: ${old.map(([part, why]) => `${part} (${why})`).join(', ')}. 다시 구운 뒤에 만들어 주세요 (node godot-forge/from.mjs가 알려 줘요).`);
const work = mkdtempSync(join(tmpdir(), 'moshi-build-')), copy = join(work, 'godot'); for (const s of ['SIGINT', 'SIGTERM']) process.on(s, () => process.exit(1)); process.on('exit', () => rmSync(work, { recursive: true, force: true })); // however it ends: it is four hundred megabytes
const run = (args, dir = copy) => { const r = spawnSync(godot, ['--headless', '--path', dir, ...args], { encoding: 'utf8', maxBuffer: 1 << 28 }); return { code: r.status, out: (r.stdout ?? '') + (r.stderr ?? '') }; };
let bad = 0; const ok = (what, yes, more = '') => { if (!yes) bad++; console.log(yes ? '  ok   ' : 'PROBLEM', what, yes ? '' : more); };
try {
  console.log(`${name} 만드는 중`);
  twin(game, copy, (f) => !/^(raw|build)([\\/]|$)/.test(relative(game, f)));
  writeFileSync(join(copy, 'server.json'), JSON.stringify({ url: URL_, build: name, stage: isle, patch: PATCH }));
  const base = `${platform}-${name}-${seq}${dirty ? `-${Date.now().toString(36)}` : ''}`; writeFileSync(join(copy, 'boot/base.json'), JSON.stringify({ target: platform, base, seq, show })); writeFileSync(join(copy, 'boot/keys.json'), JSON.stringify({ test: [], main: [], [isle]: pubs }));
  const p = join(copy, 'project.godot'), at = '[application]\n'; let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
  if (!s.includes(at) || /custom_user_dir/.test(s)) throw Error('project.godot is not as this tool knows it');
  writeFileSync(p, s.replace(at, `${at}config/version="${name}"\n${SAVES[isle] ? `config/use_custom_user_dir=true\nconfig/custom_user_dir_name="${SAVES[isle]}"\n` : ''}`) + (drill ? '\n[network]\n\ntls/certificate_bundle_override="res://practice.crt"\n' : ''));
  if (drill) { if (/^\[network\]/m.test(s)) throw Error('project.godot already says something of the network'); writeFileSync(join(copy, 'practice.crt'), drill); const f = join(copy, 'export_presets.cfg'); writeFileSync(f, readFileSync(f, 'utf8').replaceAll('include_filter="', 'include_filter="practice.crt,')); }
  if (mac) writeFileSync(p, readFileSync(p, 'utf8').replace(`config/name="${TITLE}"\n`, `config/name="${INSIDE}"\n${SAVES[isle] ? '' : `config/use_custom_user_dir=true\nconfig/custom_user_dir_name="${MACHOME}"\n`}`));
  if (platform === 'linux-x64') { const f = join(copy, 'export_presets.cfg'), t = readFileSync(f, 'utf8'), w = t.slice(0, t.indexOf('[preset.1]')); writeFileSync(f, `${t.trimEnd()}\n\n${w.replace('[preset.0]', '[preset.2]').replace('[preset.0.options]', '[preset.2.options]').replace('name="Windows"', 'name="Linux"').replace('platform="Windows Desktop"', 'platform="Linux"')}`); }
  if (mac) { // the Mac asks a program for its number too; the trial one is another program, so that both can lie side by side
    const f = join(copy, 'export_presets.cfg'), t = readFileSync(f, 'utf8'), u = t.replace('application/short_version="0.1"', `application/short_version="${show}"`).replace('application/version="0.1"', `application/version="${Math.max(1, seq)}"`).replace('io.github.junlee122bot.beomtadew.valley"', `io.github.junlee122bot.beomtadew.valley${id}"`);
    if (u.split('\n').filter((l, i) => l !== t.split('\n')[i]).length < (isle === 'main' ? 2 : 3)) throw Error('export_presets.cfg is not as this tool knows it'); writeFileSync(f, u);
  }
  const lay = Object.fromEntries(['project.godot', 'export_presets.cfg'].map((f) => [f, readFileSync(join(copy, f), 'utf8')]));
  if (mac) { // the name a friend sees stands in the app's own paper, which is sealed: so it is Korean before the seal is set
    const v = spawnSync(godot, ['--version'], { encoding: 'utf8' }).stdout.trim().split('.official')[0], home_ = { win32: join(process.env.APPDATA ?? '', 'Godot'), darwin: join(homedir(), 'Library/Application Support/Godot') }[process.platform] ?? join(process.env.XDG_DATA_HOME ?? join(homedir(), '.local/share'), 'godot');
    const from = join(home_, 'export_templates', v, 'macos.zip'), to = join(work, 'macos.zip'); if (!existsSync(from)) stop(`맥용 내보내기 틀이 없어요: ${from}`);
    let n = 0; writeFileSync(to, rewrite(readFileSync(from), (q) => (q.name.endsWith('/Contents/Info.plist') ? Buffer.from(q.read().toString('utf8').replace(/(<key>CFBundle(?:Display)?Name<\/key>\s*<string>)\$name/g, (_, h) => (n++, h + TITLE))) : null)));
    if (n !== 2) stop('맥용 내보내기 틀이 이 도구가 아는 모양이 아니에요.');
    const f = join(copy, 'export_presets.cfg'), t = readFileSync(f, 'utf8'), at_ = '[preset.1.options]\n'; if (!t.includes(at_)) throw Error('export_presets.cfg is not as this tool knows it'); writeFileSync(f, t.replace(at_, `${at_}custom_template/release=${JSON.stringify(to.replaceAll('\\', '/'))}\ncustom_template/debug=${JSON.stringify(to.replaceAll('\\', '/'))}\n`));
  }
  const im = run(['--import']); ok('everything is read in', im.code === 0 && !/SCRIPT ERROR|Parse Error|Failed loading/.test(im.out), `끝낸 번호 ${im.code}\n` + im.out.split('\n').filter((l) => /ERROR|Error|Failed/.test(l)).slice(0, 6).join('\n')); // what a fresh checkout has not read yet
  if (bad) stop('사본을 읽어 들이지 못해서 만들지 않아요.');

  // ---- made
  rmSync(out, { recursive: true, force: true }); mkdirSync(out, { recursive: true });
  const kind = has('--debug') ? '--export-debug' : '--export-release', exe = join(out, mac ? `${NAMES[isle][1]}-맥.zip` : NAMES[isle][0]);
  const w = run([kind, PLATFORMS[platform], exe]); ok(`the ${PLATFORMS[platform]} game is made`, existsSync(exe) && !/SCRIPT ERROR|Parse Error|^ERROR/m.test(w.out), w.out.split('\n').filter((l) => /ERROR/.test(l)).slice(0, 6).join('\n'));
  if (bad) stop('만들지 못했어요.');
  if (mac) writeFileSync(exe, called(readFileSync(exe), (f) => f.replace(/^[^/]+\.app(?=\/)/, `${TITLE}.app`))); // the folder itself is not in the seal
  mkdirSync(join(out, 'keep')); const pack = join(out, 'keep/base.pck'), whole = readFileSync(exe); let plist = '';
  if (mac) { // looked at from outside, as well as can be done away from a Mac
    const l = unzip(whole), f = (re) => l.find((q) => re.test(q.name)), prog = f(/\.app\/Contents\/MacOS\/[^/]+$/), pck = f(/\.app\/Contents\/Resources\/[^/]+\.pck$/), info = f(/\.app\/Contents\/Info\.plist$/);
    ok('every file in it comes out whole', l.every((q) => { try { q.name.endsWith('/') || q.read(); return true; } catch { return false; } })); ok('one program, its pack and its papers', !!prog && !!pck && !!info && new Set(l.map((q) => q.name.split('/')[0])).size === 1);
    if (bad) stop('맥 앱의 모양이 이상해요.');
    ok(`the program may be started: ${prog.mode.toString(8)}`, (prog.mode & 0o111) === 0o111); const m = machines(prog.read()); ok(`for both kinds of Mac: ${m}`, m.includes('arm64') && m.includes('x86_64'));
    plist = info.read().toString('utf8'); const v = (k) => new RegExp(`<key>${k}</key>\\s*<string>([^<]*)</string>`).exec(plist)?.[1];
    ok(`its papers: ${v('CFBundleIdentifier')} ${v('CFBundleShortVersionString')} (${v('CFBundleVersion')}), from ${v('LSMinimumSystemVersion') ?? '?'}`, v('CFBundleIdentifier') === `io.github.junlee122bot.beomtadew.valley${id}` && v('CFBundleShortVersionString') === show && v('CFBundleVersion') === String(Math.max(1, seq)));
    ok(`inside every name is plain, outside it is ${v('CFBundleDisplayName')}`, l.every((q) => q.name.startsWith(`${TITLE}.app/`) && /^[\x20-\x7e]+$/.test(q.name.slice(TITLE.length))) && v('CFBundleExecutable') === INSIDE && v('CFBundleName') === TITLE && v('CFBundleDisplayName') === TITLE);
    ok('sealed for trying out', !!f(/_CodeSignature\/CodeResources$/)); console.log('  --   애플의 배포 서명과 공증은 없어요. 받은 맥에서 실행이 막힐 수 있어요. 켜 보는 것은 맥에서만 할 수 있어요.');
    writeFileSync(pack, pck.read());
  } else if (process.env.ILL === undefined) writeFileSync(pack, whole.subarray(whole.length - 12 - Number(whole.readBigUInt64LE(whole.length - 12)), whole.length - 12));
  const inside = existsSync(pack) ? entries(readFileSync(pack)) : []; if (inside.length) ok(`its pack can be read by the tool for parcels: ${inside.length} files`, inside.some((q) => q.name === 'boot/boot.gdc') && inside.some((q) => q.name === 'project.binary'));

  // ---- looked through, as the game itself will see it
  const seen = []; const walk = (d) => { for (const e of readdirSync(d, { withFileTypes: true })) { const f = join(d, e.name), r = relative(copy, f).replaceAll('\\', '/'); if (e.isDirectory()) { if (r !== '.godot') walk(f); } else if (!/^(probe|bake|check\w*|look_\w*)\.gd$|\.(import|uid|md|cfg|godot|gitignore|gdshaderinc)$|^\.git/.test(r)) seen.push('res://' + r); } }; walk(copy);
  const empty = join(work, 'look'); mkdirSync(empty); writeFileSync(join(empty, 'project.godot'), 'config_version=5\n');
  writeFileSync(join(empty, 'want.json'), JSON.stringify({ exe: mac ? pack : exe, seen }));
  writeFileSync(join(empty, 'look.gd'), `extends SceneTree
func _init() -> void:
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://want.json"))
	if not ProjectSettings.load_resource_pack(o.exe):
		print("LOOK ", JSON.stringify({lost = ["the pack itself"], server = {}, n = 0}))
	else:
		print("LOOK ", JSON.stringify({lost = o.seen.filter(func(f): return not FileAccess.file_exists(f) and not FileAccess.file_exists(f + ".remap") and not FileAccess.file_exists(f + ".import")), n = o.seen.size(), server = JSON.parse_string(FileAccess.get_file_as_string("res://server.json"))}))
	quit()
`);
  const l = run(['--script', 'look.gd'], empty), got = JSON.parse(l.out.match(/^LOOK (.*)$/m)?.[1] ?? '{"lost":["no answer"],"server":{}}');
  ok(`everything is in it: ${got.n} things`, got.lost.length === 0, `빠진 것: ${got.lost.slice(0, 12).join(', ')}`);
  ok('and it knows its own island', got.server.stage === isle && got.server.build === name && got.server.url === URL_ && got.server.patch === PATCH);
  const raw = mac ? readFileSync(pack) : whole, secrets = ['MOSHI_OWNER_KEY', 'MOSHI_OWNER_KEY_TEST', 'CLOUDFLARE_API_TOKEN'].map((k) => process.env[k]?.trim()).filter((v) => v && v.length > 11);
  ok('no secret in it', secrets.every((v) => !raw.includes(v)) && !(existsSync(pack) ? readFileSync(pack) : raw).includes('PRIVATE KEY-----\n')); // the engine itself knows how such a key begins; the pack has no reason to
  if (bad) stop('이 판은 나눠 주지 마세요.');

  // ---- started and shut, where that can be done
  const tried = !mac && (process.platform === 'win32' || TRY); if (tried) ok('it plays and shuts well', spawnSync(process.execPath, [TRY || join(root, 'godot-forge/release/exit.mjs'), exe, '--times', '2'], { stdio: 'inherit' }).status === 0);
  if (bad) stop('켜고 끄기에서 문제가 있어요. 압축 파일을 만들지 않았으니 나눠 주지 마세요.');
  if (!tried) console.log(mac ? '  --   켜고 끄기: 맥에서만 볼 수 있어요. 여기서는 안 봤어요.' : '  --   윈도우에서 켜고 끄기: 여기서는 못 해요. 윈도우에서 node godot-forge/release/exit.mjs <exe>');

  // ---- wrapped up: the game and one page, nothing else
  const page = ['범타듀밸리2' + (drill ? ' 연습판 (집 안에서만 통해요. 다른 사람에게 주지 마세요)' : isle === 'test' ? ' 시험판' : ''), '', mac ? '1. 압축을 풀고 범타듀밸리2 앱을 응용 프로그램 폴더에 넣은 뒤 켜요. 시험판이라 애플의 확인이 없어서 막힐 수 있어요. 그때는 운영자에게 알려 주세요.' : `1. 압축을 풀고 ${NAMES[isle][0]}를 켜요. "Windows의 PC 보호"가 뜨면 추가 정보 → 실행을 눌러요.`, ...(isle === 'solo' ? [] : ['2. 받은 초대 코드를 한 번만 넣어요. 다음부터는 컴퓨터가 기억해요. 코드는 다른 사람에게 알려 주지 마세요.']), `${isle === 'solo' ? 2 : 3}. ${PATCH ? '다음부터는 켤 때 새 소식을 저절로 받아요. 파일을 다시 받을 일은 거의 없어요.' : '새 판을 받으면 예전 파일을 지우고 새 파일을 켜면 돼요.'} 기록은 따로 저장되어 그대로 있어요.`, '', `판 이름: ${name}`, ''].join('\r\n');
  if (mac) writeFileSync(join(out, '읽어 주세요.txt'), '\ufeff' + page); else zip(join(out, `${NAMES[isle][1]}-Windows.zip`), [[NAMES[isle][0], raw], ['읽어 주세요.txt', Buffer.from('\ufeff' + page)]]);
  writeFileSync(join(out, 'made.json'), JSON.stringify({ name, isle, commit, platform, base, seq, show, host: Number(readFileSync(join(game, 'boot/patch.gd'), 'utf8').match(/^const HOST := (\d+)/m)?.[1]), keys: pubs, pack: existsSync(pack) ? sha(readFileSync(pack)) : '', files: Object.fromEntries(readdirSync(out).filter((f) => statSync(join(out, f)).isFile()).map((f) => [f, sha(readFileSync(join(out, f)))])), lay, // the address is only in the pack itself
    saves: SAVES[isle] || 'app_userdata/범타듀밸리2', template: has('--debug') ? 'debug' : 'release', size: statSync(exe).size, at: new Date().toISOString() }, null, 1));
  if (!bad) renameSync(out, done); // only now, whole, under its own name: and from here on nobody touches it any more
  console.log(bad ? '문제가 있어요.' : `다 됐어요: ${done}\n이 폴더를 통째로 잘 두세요. 여기서 시작한 친구에게 보낼 꾸러미는 이 폴더가 있어야 만들 수 있어요.${isle === 'solo' || drill ? '' : `\n나눠 준 뒤에는 서버에 이 이름을 알려 주세요: node moshi-server/deploy.mjs ${isle} --go --build ${name}`}`);
} finally { rmSync(work, { recursive: true, force: true }); }
process.exit(bad ? 1 : 0);
