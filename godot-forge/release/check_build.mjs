// node godot-forge/release/check_build.mjs : does the tool that makes the game to hand out stop when it should? With a stand-in for Godot and for the game; nothing real is made.
import { spawnSync } from 'node:child_process';
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
const here = resolve(fileURLToPath(new URL('.', import.meta.url))), dir = mkdtempSync(join(tmpdir(), 'moshi-check-build-'));
let bad = 0, asked = 0; const ok = (what, yes, more = '') => { asked++; if (!yes) { bad++; console.log('PROBLEM', what, more); } };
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
