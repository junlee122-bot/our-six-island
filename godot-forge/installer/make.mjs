// One file to hand to a friend with Windows: draws the pages, and packs the game into the installer.
//   node godot-forge/installer/make.mjs <chromium> <game.exe> <installer.exe> --version 2027.1.1
// Needs NSIS 3 (makensis on the path, or its place in MAKENSIS). The game comes from godot-forge/release/build.mjs --platform win-x64.
// Beside the installer it lays the picture of what to press when Windows asks (the blue window comes before the installer can say anything): send both, and the guide that lies there too.
// Nothing made here belongs in the repository.
import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, linkSync, mkdtempSync, readdirSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { guide } from '../guide/make.mjs';

const root = fileURLToPath(new URL('../..', import.meta.url)), [chrome, game, out] = process.argv.slice(2, 5), at = process.argv.indexOf('--version'), version = at > 0 ? process.argv[at + 1] : '';
const stop = (t) => { console.error(t); process.exit(1); };
if (!chrome || !game || !out) stop('이렇게 써요: node godot-forge/installer/make.mjs <크로미움> <게임.exe> <설치파일.exe> --version 2027.1.1');
if (!/^\d+\.\d+\.\d+$/.test(version)) stop('--version 을 숫자 셋으로 적어 주세요. 보기: 2027.1.1');
if (!existsSync(game)) stop('게임 파일이 없어요: ' + game);
if (resolve(out).startsWith(resolve(root) + sep)) stop('설치 파일은 저장소 밖에 만들어 주세요.');
const run = (c, a) => { const r = spawnSync(c, a, { stdio: ['ignore', 'inherit', 'inherit'], env: { ...process.env, LC_ALL: 'C.UTF-8' } }); if (r.error?.code === 'ENOENT') stop('찾을 수 없어요: ' + c + ' (NSIS 3을 깔거나 MAKENSIS에 자리를 적어 주세요)'); return r.status === 0; };
const told = await guide().catch((e) => stop(e.message)), paper = join(dirname(resolve(out)), '범타듀밸리2 안내서.html');
const art = mkdtempSync(join(tmpdir(), 'moshi-installer-')), made = join(dirname(resolve(out)), `.${Date.now()}.exe`), beside = join(dirname(resolve(out)), '파란 창이 뜨면.png');
let ok = false;
try {
  // With the game lying right beside the pictures: makensis stumbles over a Korean path where the computer speaks no Korean.
  const plain = join(art, 'game.exe'); try { linkSync(resolve(game), plain); } catch { copyFileSync(game, plain); }
  ok = run(process.execPath, [join(root, 'godot-forge/brand/forge.mjs'), chrome, art]) && ['100', '125', '150', '175', '200'].every((k) => readdirSync(join(art, k)).length > 10)
    && run(process.env.MAKENSIS || 'makensis', ['-V2', `-DEXE=${plain}`, `-DOUT=${made}`, `-DVERSION=${version}`, `-DART=${art}`, `-DICON=${join(root, 'godot/icon.ico')}`, join(root, 'godot-forge/installer/windows.nsi')]);
  if (ok) { renameSync(made, out); copyFileSync(join(art, 'blue.png'), beside); writeFileSync(paper, told); } // only a finished one gets the name
} finally { rmSync(art, { recursive: true, force: true }); rmSync(made, { force: true }); }
if (!ok) stop('설치 파일을 만들지 못했어요. 바로 위의 말을 봐 주세요.');
console.log(`다 됐어요: ${out} (${Math.round(statSync(out).size / 1e6)}MB)\n친구에게 함께 보낼 것: ${beside}, ${paper}`);
