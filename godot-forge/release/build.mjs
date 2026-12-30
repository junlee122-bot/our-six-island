// Makes a game to hand out. Nothing in the project is changed: it is built from a copy, with that island's own settings laid in.
//   node godot-forge/release/build.mjs <godot> --for test     walks to the test island
//   node godot-forge/release/build.mjs <godot> --for main     walks to the real one (not open yet)
//   node godot-forge/release/build.mjs <godot> --for solo     alone, without a server
//   ... --out <folder>    where to (outside this repository by default: ../moshi-out)
//   ... --mac             the Mac's too
//   ... --debug           with the debug template, should a release one still trip somewhere
//   ... --dirty           although something is not committed yet; the name says so
// The address is read from MOSHI_URL_TEST or MOSHI_URL_MAIN and is never written into the repository. Without it nothing is made:
// a game for an island never turns into a game for one alone. Afterwards the pack is opened and looked through, and on Windows
// the game is started, played and shut a few times (exit.mjs).
import { execFileSync, spawnSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { crc32, deflateRawSync } from 'node:zlib';

// Where each one keeps its saves. These names never change again: whoever renames one takes everybody's island away.
// The test one is called after the first build that was handed out, and stays so in every later test build.
const SAVES = { test: 'MoshiIslandTest-0ac00fa', main: '', solo: '' }; // '' = Godot's own place under the game's name, where it has been from the first day
const NAMES = { test: ['MoshiIsland-Test.exe', '범타듀밸리2-시험섬'], main: ['범타듀밸리2.exe', '범타듀밸리2'], solo: ['범타듀밸리2.exe', '범타듀밸리2-혼자'] };
// Drawn and baked by tools, not by the editor; a fresh checkout does not have them all.
const BAKED = ['people/me.scn', 'people/gab.scn', 'shaders/water.res', 'baked/island.scn', 'baked/splat.res', 'baked/land.bin', 'baked/land.json', 'baked/leans.json', 'baked/rooms.json'];

const a = process.argv.slice(2), opt = (k) => (a.includes(k) ? a[a.indexOf(k) + 1] : undefined), has = (k) => a.includes(k);
const root = resolve(fileURLToPath(new URL('../..', import.meta.url))), game = join(root, 'godot'), godot = a[0] && resolve(a[0]), isle = opt('--for');
const stop = (s) => { console.error('멈춤: ' + s); process.exit(1); };
if (!godot || !existsSync(godot) || !(isle in SAVES)) stop('node godot-forge/release/build.mjs <고도> --for test|main|solo');
const TRY = process.platform === 'win32' ? '' : process.env.MOSHI_EXIT_CHECK ?? ''; // check_build.mjs puts a stand-in here; on Windows it is always the real one
const git = (...x) => execFileSync('git', x, { cwd: root, encoding: 'utf8' }).trim(), dirty = git('status', '--porcelain', '--', 'godot') !== '';
if (dirty && !has('--dirty')) stop('godot에 아직 커밋하지 않은 것이 있어요. 나눠 준 판이 어느 소스인지 알 수 있게 먼저 커밋해 주세요 (시험이면 --dirty).');
const commit = git('rev-parse', '--short', 'HEAD') + (dirty ? '-dirty' : ''), name = `${isle}-${commit}`, out = resolve(opt('--out') ?? join(root, '..', 'moshi-out'), name);
if ((out + '/').startsWith(root + '/') || out.startsWith(root + '\\')) stop('이 저장소는 공개라서 여기에는 만들지 않아요. --out으로 다른 폴더를 적어 주세요.');

// ---- the island's address
const URL_ = isle === 'solo' ? '' : (process.env[`MOSHI_URL_${isle.toUpperCase()}`] ?? '').trim().replace(/\/+$/, '');
if (isle !== 'solo') {
  if (!/^https:\/\/[^/]+$/.test(URL_) && !(has('--dirty') && /^http:\/\/127\.0\.0\.1:\d+$/.test(URL_))) // a rehearsal on this computer
    stop(`MOSHI_URL_${isle.toUpperCase()}에 섬 주소(https://...)를 넣어 주세요. 주소 없이는 만들지 않아요.`);
  const h = await fetch(URL_ + '/health', { signal: AbortSignal.timeout(20000) }).then((r) => r.json()).catch(() => null);
  if (!h?.ok) stop('그 주소에서 섬이 대답하지 않아요.');
  if (h.stage !== isle) stop(`그 주소는 ${isle} 섬이 아니라 ${h.stage} 섬이에요.`);
  const v = Number(readFileSync(join(game, 'net.gd'), 'utf8').match(/^const V := (\d+)/m)?.[1]);
  if (h.v !== v) stop(`섬은 ${h.v}번 말을, 이 게임은 ${v}번 말을 써요. 서버를 먼저 맞춰 주세요.`);
}

// ---- a copy, with its own settings
const lack = BAKED.filter((f) => !existsSync(join(game, f)));
if (lack.length) stop(`구워 둔 것이 빠졌어요: ${lack.join(', ')}. godot/README.md의 순서대로 먼저 구워 주세요.`);
const work = mkdtempSync(join(tmpdir(), 'moshi-build-')), copy = join(work, 'godot');
const run = (args, dir = copy) => { const r = spawnSync(godot, ['--headless', '--path', dir, ...args], { encoding: 'utf8', maxBuffer: 1 << 28 }); return { code: r.status, out: (r.stdout ?? '') + (r.stderr ?? '') }; };
let bad = 0; const ok = (what, yes, more = '') => { if (!yes) bad++; console.log(yes ? '  ok   ' : 'PROBLEM', what, yes ? '' : more); };
try {
  console.log(`${name} 만드는 중`);
  cpSync(game, copy, { recursive: true, filter: (f) => !/^(raw|build)([\\/]|$)/.test(relative(game, f)) });
  writeFileSync(join(copy, 'server.json'), JSON.stringify({ url: URL_, build: name, stage: isle }));
  const p = join(copy, 'project.godot'), at = '[application]\n'; let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
  if (!s.includes(at) || /custom_user_dir/.test(s)) throw Error('project.godot is not as this tool knows it');
  writeFileSync(p, s.replace(at, `${at}config/version="${name}"\n${SAVES[isle] ? `config/use_custom_user_dir=true\nconfig/custom_user_dir_name="${SAVES[isle]}"\n` : ''}`));
  const im = run(['--import']); ok('everything is read in', im.code === 0 && !/SCRIPT ERROR|Parse Error|Failed loading/.test(im.out), `끝낸 번호 ${im.code}\n` + im.out.split('\n').filter((l) => /ERROR|Error|Failed/.test(l)).slice(0, 6).join('\n')); // what a fresh checkout has not read yet
  if (bad) stop('사본을 읽어 들이지 못해서 만들지 않아요.');

  // ---- made
  rmSync(out, { recursive: true, force: true }); mkdirSync(out, { recursive: true });
  const kind = has('--debug') ? '--export-debug' : '--export-release', exe = join(out, NAMES[isle][0]);
  const w = run([kind, 'Windows', exe]); ok('the Windows game is made', existsSync(exe) && !/SCRIPT ERROR|Parse Error|^ERROR/m.test(w.out), w.out.split('\n').filter((l) => /ERROR/.test(l)).slice(0, 6).join('\n'));
  if (has('--mac')) { const mac = join(out, `${NAMES[isle][1]}-맥.zip`), m = run([kind, 'macOS', mac]); ok('the Mac game is made', existsSync(mac), m.out.slice(-600)); }

  // ---- looked through, as the game itself will see it
  const seen = []; const walk = (d) => { for (const e of readdirSync(d, { withFileTypes: true })) { const f = join(d, e.name), r = relative(copy, f).replaceAll('\\', '/'); if (e.isDirectory()) { if (r !== '.godot') walk(f); } else if (!/^(probe|bake|check\w*|look_\w*)\.gd$|\.(import|uid|md|cfg|godot|gitignore|gdshaderinc)$|^\.git/.test(r)) seen.push('res://' + r); } }; walk(copy);
  const empty = join(work, 'look'); mkdirSync(empty); writeFileSync(join(empty, 'project.godot'), 'config_version=5\n');
  writeFileSync(join(empty, 'want.json'), JSON.stringify({ exe, seen }));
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
  ok('and it knows its own island', got.server.stage === isle && got.server.build === name && got.server.url === URL_);
  const raw = readFileSync(exe), secrets = ['MOSHI_OWNER_KEY', 'MOSHI_OWNER_KEY_TEST', 'CLOUDFLARE_API_TOKEN'].map((k) => process.env[k]?.trim()).filter((v) => v && v.length > 11);
  ok('no secret in it', secrets.every((v) => !raw.includes(v)));
  if (bad) stop('이 판은 나눠 주지 마세요.');

  // ---- started and shut, where that can be done
  if (process.platform === 'win32' || TRY) ok('it plays and shuts well', spawnSync(process.execPath, [TRY || join(root, 'godot-forge/release/exit.mjs'), exe, '--times', '2'], { stdio: 'inherit' }).status === 0);
  if (bad) stop('켜고 끄기에서 문제가 있어요. 압축 파일을 만들지 않았으니 나눠 주지 마세요.');
  else console.log('  --   윈도우에서 켜고 끄기: 여기서는 못 해요. 윈도우에서 node godot-forge/release/exit.mjs <exe>');

  // ---- wrapped up: the game and one page, nothing else
  const page = ['범타듀밸리2' + (isle === 'test' ? ' 시험판' : ''), '', `1. 압축을 풀고 ${NAMES[isle][0]}를 켜요. "Windows의 PC 보호"가 뜨면 추가 정보 → 실행을 눌러요.`, ...(isle === 'solo' ? [] : ['2. 받은 초대 코드를 한 번만 넣어요. 다음부터는 컴퓨터가 기억해요. 코드는 다른 사람에게 알려 주지 마세요.']), `${isle === 'solo' ? 2 : 3}. 새 판을 받으면 예전 파일을 지우고 새 파일을 켜면 돼요. 기록은 따로 저장되어 그대로 있어요.`, '', `판 이름: ${name}`, ''].join('\r\n');
  zip(join(out, `${NAMES[isle][1]}-Windows.zip`), [[NAMES[isle][0], raw], ['읽어 주세요.txt', Buffer.from('\ufeff' + page)]]);
  writeFileSync(join(out, 'made.json'), JSON.stringify({ name, isle, commit, saves: SAVES[isle] || 'app_userdata/범타듀밸리2', template: has('--debug') ? 'debug' : 'release', size: statSync(exe).size, at: new Date().toISOString() }, null, 1));
  console.log(bad ? '문제가 있어요.' : `다 됐어요: ${out}${isle === 'solo' ? '' : `\n나눠 준 뒤에는 서버에 이 이름을 알려 주세요: node moshi-server/deploy.mjs ${isle} --go --build ${name}`}`);
} finally { rmSync(work, { recursive: true, force: true }); }
process.exit(bad ? 1 : 0);

function zip(file, l) {
  const parts = [], dir = []; let at = 0; const d = new Date(), time = (d.getHours() << 11) | (d.getMinutes() << 5) | (d.getSeconds() >> 1), day = ((d.getFullYear() - 1980) << 9) | ((d.getMonth() + 1) << 5) | d.getDate();
  for (const [n, b] of l) {
    const nm = Buffer.from(n), z = deflateRawSync(b, { level: 6 }), h = Buffer.alloc(30), c = Buffer.alloc(46), crc = crc32(b);
    h.writeUInt32LE(0x04034b50, 0); for (const [v, o] of [[20, 4], [0x800, 6], [8, 8], [time, 10], [day, 12], [nm.length, 26]]) h.writeUInt16LE(v, o); for (const [v, o] of [[crc, 14], [z.length, 18], [b.length, 22]]) h.writeUInt32LE(v, o);
    c.writeUInt32LE(0x02014b50, 0); for (const [v, o] of [[20, 4], [20, 6], [0x800, 8], [8, 10], [time, 12], [day, 14], [nm.length, 28]]) c.writeUInt16LE(v, o); for (const [v, o] of [[crc, 16], [z.length, 20], [b.length, 24], [at, 42]]) c.writeUInt32LE(v, o);
    parts.push(h, nm, z); dir.push(c, nm); at += 30 + nm.length + z.length;
  }
  const size = dir.reduce((n, b) => n + b.length, 0), e = Buffer.alloc(22); e.writeUInt32LE(0x06054b50, 0); e.writeUInt16LE(l.length, 8); e.writeUInt16LE(l.length, 10); e.writeUInt32LE(size, 12); e.writeUInt32LE(at, 16);
  writeFileSync(file, Buffer.concat([...parts, ...dir, e]));
}
