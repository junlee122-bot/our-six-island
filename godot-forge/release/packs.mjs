// What friends get for Windows and for the Mac, tried without either: the pack out of each finished game is run here, headless, by this computer's own Godot.
// It asks the pretended shelf as that game would, gets the parcel made for that kind of computer, and says what it is made of afterwards. The programs
// themselves, the windows and the sound are not looked at by this; that needs a real one of each.
//   node godot-forge/release/packs.mjs <godot> <build folder>,<build folder> --shelf <folder with a trial on it>
import { spawn } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { twin } from './where.mjs';
import { read } from './pck.mjs';
import { shelf } from './shelf.mjs';
const [godot, dirs, ...a] = process.argv.slice(2), work = mkdtempSync(join(tmpdir(), 'moshi-packs-')), hall = join(work, 'shelf'), exe = join(work, 'godot'); let asked = 0, bad = 0;
const ok = (what, yes) => { asked++; if (!yes) bad++; console.log(yes ? '  ok   ' : 'PROBLEM', what); };
twin(resolve(a[a.indexOf('--shelf') + 1]), hall); copyFileSync(resolve(godot), exe); writeFileSync(join(work, 'override.cfg'), '[autoload]\nWalk="*res://everything.gd"\n'); let s = null;
const run = (d, home) => new Promise((done) => { mkdirSync(home, { recursive: true }); const facts = join(work, 'facts'); rmSync(facts, { force: true }); copyFileSync(join(d, 'keep/base.pck'), join(work, 'godot.pck')); /* beside the program and under its name, as a game that was handed out finds it: only then is override.cfg read */ const k = spawn(exe, ['--headless'], { cwd: work, env: { ...process.env, XDG_DATA_HOME: home, MOSHI_BOOT: 'ask', MOSHI_FACTS: facts } }); let said = ''; k.stdout.on('data', (x) => (said += x)); k.stderr.on('data', (x) => (said += x)); const t = setTimeout(() => k.kill('SIGKILL'), 120000); k.on('close', () => { clearTimeout(t); done({ ...(existsSync(facts) ? JSON.parse(readFileSync(facts, 'utf8').split('\n')[0]) : {}), said }); }); });
try {
  for (const d of dirs.split(',').map((x) => resolve(x))) {
    const made = JSON.parse(readFileSync(join(d, 'made.json'), 'utf8')), at = JSON.parse(read(readFileSync(join(d, 'keep/base.pck')), 'server.json')).patch, port = /^http:\/\/127\.0\.0\.1:(\d+)$/.exec(at)?.[1]; if (!port) throw Error('이 판은 진짜 주소를 알고 있어요. 연습에는 이 컴퓨터의 주소로 만든 판만 써요.'); s ??= await shelf(hall, Number(port));
    const all = join(hall, made.isle, 'all.json'), home = join(work, made.platform); rmSync(all, { force: true }); const x = await run(d, home); ok(`${made.platform}: as it was handed out: ${x.seq}, ${JSON.stringify(x.things)}`, x.seq === made.seq && x.things?.length === 0 && x.stamps === 'as it was'); if (x.seq === undefined) console.log(x.said.slice(-1200));
    copyFileSync(join(hall, made.isle, 'trial.json'), all); const list = JSON.parse(Buffer.from(JSON.parse(readFileSync(all, 'utf8')).m, 'base64')), mine = list.targets[made.platform].packs[0].sha256; s.asked.length = 0; const y = await run(d, home); ok(`${made.platform}: with the parcel: ${y.seq}, ${JSON.stringify(y.things)}, "${y.stamps}"`, y.seq === list.seq && y.things?.length === 1 && y.stamps !== 'as it was'); ok(`${made.platform}: its own, and no other`, s.asked.filter((q) => q.includes('/packs/')).length > 0 && s.asked.filter((q) => q.includes('/packs/')).every((q) => q.includes(mine))); ok('no errors', !/SCRIPT ERROR|Parse Error|Failed loading/.test(x.said + y.said));
  }
} catch (x) { bad++; console.log('PROBLEM it broke off:', x); } finally { await s?.stop(); rmSync(work, { recursive: true, force: true }); }
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
