// node godot-forge/release/check_build.mjs : does the tool that makes the game to hand out stop when it should? With a stand-in for Godot and for the game; nothing real is made.
import { spawnSync } from 'node:child_process';
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, symlinkSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { twin, within } from './where.mjs';
import { paper } from './lan.mjs';
import { PARTS, mark, stale } from '../from.mjs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
const here = resolve(fileURLToPath(new URL('.', import.meta.url))), dir = mkdtempSync(join(tmpdir(), 'moshi-check-build-'));
const began = Date.now(); let bad = 0, asked = 0; const ok = (what, yes, more = '') => { asked++; if (!yes) { bad++; console.log('PROBLEM', what, more); } };
const script = (name, body) => { const f = join(dir, name); writeFileSync(f, `#!${process.execPath}\n${body}`); chmodSync(f, 0o755); return f; };
if (process.platform === 'win32') { console.log('여기서는 못 해요: 리눅스나 맥에서.'); process.exit(0); }
try {
  // ---- the tool that makes it
  const godot = script('godot.cjs', `const fs = require('fs'), path = require('path'), a = process.argv.slice(2), at = a[a.indexOf('--path') + 1], ill = process.env.ILL ?? '';
if (a.includes('--import')) { if (ill === 'import says') console.log('SCRIPT ERROR: Parse Error: something'); process.exit(ill === 'import' ? 1 : 0); }
const x = a.findIndex((q) => q.startsWith('--export')); if (x >= 0) { if (ill !== 'export') fs.writeFileSync(a[x + 2], 'a game'); process.exit(0); }
const w = JSON.parse(fs.readFileSync(path.join(at, 'want.json'))); console.log('LOOK ' + JSON.stringify({ lost: ill === 'lost' ? ['res://a.gd'] : [], n: w.seen.length, server: JSON.parse(fs.readFileSync(path.join(at, '../godot/server.json'))) }));`);
  const good = script('good.mjs', ''), sick = script('sick.mjs', 'process.exit(1)');
  for (const [ill, exit, made] of [['', good, true], ['import', good, false], ['import says', good, false], ['export', good, false], ['lost', good, false], ['', sick, false]]) {
    const out = join(dir, `out-${asked}`); mkdirSync(out);
    const r = spawnSync(process.execPath, [join(here, 'build.mjs'), godot, '--for', 'solo', '--dirty', '--out', out], { encoding: 'utf8', env: { ...process.env, ILL: ill, MOSHI_EXIT_CHECK: exit } }), l = existsSync(out) ? readdirSync(out, { recursive: true }).map(String) : [];
    const zip = l.some((f) => f.endsWith('.zip')), page = l.some((f) => f.endsWith('made.json'));
    ok(`${ill || (made ? 'all is well' : 'it does not shut well')}: ${made ? 'made' : 'nothing to hand out'}`, (r.status === 0) === made && zip === made && page === made, `${r.status} ${l.join()} ${(r.stdout + r.stderr).slice(-300)}`);
  }
  ok('nothing is left lying about, however it ended', !readdirSync(tmpdir()).some((f) => /^moshi-build-/.test(f) && statSync(join(tmpdir(), f)).mtimeMs > began));
  { const out = join(dir, 'twice'), make = (...x) => spawnSync(process.execPath, [join(here, 'build.mjs'), godot, '--for', 'solo', '--dirty', '--out', out, ...x], { encoding: 'utf8', env: { ...process.env, ILL: '', MOSHI_EXIT_CHECK: good } }), a = make('--seq', '5'), one = readdirSync(out)[0], page = readFileSync(join(out, one, 'made.json'), 'utf8'), b = make('--seq', '5');
    ok('what was made once is never made over', a.status === 0 && b.status === 1 && /이미 만든 판/.test(b.stderr) && readFileSync(join(out, one, 'made.json'), 'utf8') === page && readdirSync(out).length === 1, b.stdout + b.stderr); const e = make('--seq', '6'); ok('another number has a place of its own, and the first stays', e.status === 0 && readdirSync(out).length === 2 && readFileSync(join(out, one, 'made.json'), 'utf8') === page, readdirSync(out).join());
    const f = spawnSync(process.execPath, [join(here, 'build.mjs'), godot, '--for', 'solo', '--dirty', '--out', join(here, 'x')], { encoding: 'utf8' }); ok('not into this repository', f.status === 1 && /공개/.test(f.stderr)); }
  { // an address about the house, or one that is not: each only where it belongs
    const crt = join(dir, 'line.crt'); writeFileSync(crt, paper('192.168.0.9').crt); const make = (url, ...x) => spawnSync(process.execPath, [join(here, 'build.mjs'), godot, '--for', 'test', '--dirty', '--out', join(dir, 'drill'), ...x], { encoding: 'utf8', env: { ...process.env, MOSHI_URL_TEST: url } }).stderr;
    ok('no game to hand out for an address about the house', /집 안에서만 통하는/.test(make('https://192.168.0.9:1'))); ok('no practice game for one out in the world', /집 안 주소로만/.test(make('https://example.com', '--practice', crt)));
    ok('and none for friends alone or for the real island', ['solo', 'main'].every((w) => /--for test와 함께/.test(spawnSync(process.execPath, [join(here, 'build.mjs'), godot, '--for', w, '--dirty', '--practice', crt], { encoding: 'utf8' }).stderr))); ok('nothing was made of it', !existsSync(join(dir, 'drill')));
    const from = join(dir, '한 글', 'a'); mkdirSync(join(from, 'b'), { recursive: true }); writeFileSync(join(from, 'b/글.txt'), '모시'); writeFileSync(join(from, 'no'), ''); twin(from, join(dir, '사 본'), (f) => !f.endsWith('no')); ok('a folder is copied whole, whatever it is called', readFileSync(join(dir, '사 본/b/글.txt'), 'utf8') === '모시' && !existsSync(join(dir, '사 본/no')));
  }
  { // what was baked from older drawings is not handed out
    const at = join(dir, 'older'), say = (part, from) => writeFileSync(join(at, PARTS[part][1]), JSON.stringify({ from })), names = async () => (await stale(at)).map((q) => q[0]).join(); for (const d of ['baked', 'goods']) mkdirSync(join(at, d), { recursive: true });
    ok('nothing says what it was baked from', (await names()) === 'island,rooms,goods'); for (const part in PARTS) say(part, await mark(PARTS[part][0])); ok('all of today', (await names()) === ''); say('rooms', 'f00d'); ok('the rooms are older', (await names()) === 'rooms'); ok('and here they are as they should be', !(await stale()).length);
  }
  // ---- where things lie: as Windows writes it, and through links
  { const W = path.win32, really = (f) => W.resolve(f), R = 'C:\\games\\모시'; for (const [f, yes] of [[R, true], [R + '\\build\\k.pem', true], ['c:\\GAMES\\모시\\k.pem', true], [R + '/release/k.pem', true], ['C:\\games\\모시-열쇠\\k.pem', false], ['C:\\games\\k.pem', false], ['D:\\games\\모시\\k.pem', false], [R + '\\..k\\k.pem', true]]) ok(`${f}: ${yes ? 'inside' : 'outside'}`, within(R, f, W, really) === yes);
    const repo = join(dir, 'repo'), far = join(dir, 'far'); mkdirSync(repo); mkdirSync(far); symlinkSync(repo, join(far, 'link')); symlinkSync(far, join(repo, 'out')); for (const [f, yes] of [[join(far, 'k.pem'), false], [join(far, 'link/k.pem'), true], [join(far, 'link/not/yet/k.pem'), true], [join(repo, 'out/k.pem'), true]]) ok(`by a link: ${f.slice(dir.length)}`, within(repo, f) === yes); }
  // ---- the tool that plays it and shuts it
  const game = (name, body) => { mkdirSync(join(dir, name)); return script(join(name, 'game.cjs'), `const fs = require('fs'), a = process.argv.slice(2), log = a[a.indexOf('--log-file') + 1], first = a.includes('--quit-after');\n${body}`); };
  const run = (exe) => spawnSync(process.execPath, [join(here, 'exit.mjs'), exe, '--times', '1'], { encoding: 'utf8' });
  for (const [name, body, fine] of [
    ['silent, but it is in its book', `fs.writeFileSync(log, first ? 'Godot' : 'Godot\\nplayed\\n');`, true],
    ['says it aloud', `console.log(first ? '' : 'played');`, true],
    ['silent, and no book at all', ``, false],
    ['silent, and the book breaks off', `fs.writeFileSync(log, 'Godot\\n');`, false],
    ['played, and tripped over a script', `fs.writeFileSync(log, 'SCRIPT ERROR: x\\nplayed\\n');`, false],
    ['played, and fell as it shut', `fs.writeFileSync(log, 'played\\n'); process.exit(3);`, false],
  ]) { const r = run(game(`g${asked}`, body)); ok(`${name}: ${fine ? 'fine' : 'not fine'}`, (r.status === 0) === fine, r.stdout + r.stderr); }
} finally { rmSync(dir, { recursive: true, force: true }); }
console.log(`asked ${asked}, problems ${bad}`); process.exit(bad ? 1 : 0);
