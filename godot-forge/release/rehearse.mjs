// The whole way once, with finished games on this computer: an island and a shelf that are only pretended, a game that was handed out, a parcel, and what becomes of it.
//   node godot-forge/release/rehearse.mjs <build folder of build.mjs --dirty> --shelf <folder with a trial on it> --pub <public key file> [--shots <folder>] [--private]
// The build must have been made for addresses of this computer (127.0.0.1); a game that knows a real island is not touched. The saves lie in a folder that is thrown away.
import { spawn, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, unlinkSync, writeFileSync } from 'node:fs';
import { randomBytes } from 'node:crypto';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { twin } from './where.mjs';
import { read } from './pck.mjs';
import { shelf } from './shelf.mjs';
const root = resolve(fileURLToPath(new URL('../..', import.meta.url))), a = process.argv.slice(2), opt = (k) => (a.includes(k) ? a[a.indexOf(k) + 1] : undefined), dir = resolve(a[0] ?? ''), OWNER = 'an-owner-key-for-this-check-only', nap = (ms) => new Promise((r) => setTimeout(r, ms));
const until = async (f, ms) => { const t = Date.now(); let v; do { v = await f(); if (v) return v; await nap(200); } while (Date.now() - t < ms); return v; };
let asked = 0, bad = 0; const ok = (what, yes) => { asked++; if (!yes) bad++; console.log(yes ? '  ok   ' : 'PROBLEM', what); };
const made = JSON.parse(readFileSync(join(dir, 'made.json'), 'utf8')), at = JSON.parse(read(readFileSync(join(dir, 'keep/base.pck')), 'server.json')), here = /^http:\/\/127\.0\.0\.1:(\d+)$/; if (!here.test(at.url) || !here.test(at.patch)) throw Error('이 판은 진짜 주소를 알고 있어요. 연습에는 이 컴퓨터의 주소로 만든 판만 써요.');
const work = mkdtempSync(join(tmpdir(), 'moshi-rehearsal-')), hall = join(work, 'shelf'), play = join(work, '범타듀밸리2 시험판') /* a name such as friends have */; twin(resolve(opt('--shelf')), hall); rmSync(join(hall, made.isle, 'all.json'), { force: true }); mkdirSync(play);
const exe = readdirSync(dir).find((f) => f.endsWith('.exe') || f.endsWith('.x86_64')); twin(join(dir, exe), join(play, exe)); writeFileSync(join(play, 'override.cfg'), '[autoload]\nWalk="*res://everything.gd"\n' + (process.platform === 'linux' ? '[display]\nwindow/size/window_width_override=480\nwindow/size/window_height_override=270\n[rendering]\nscaling_3d/scale=0.5\nanti_aliasing/quality/msaa_3d=0\nlights_and_shadows/directional_shadow/size=512\n' : '')); // without a graphics card every picture takes long: small ones, then
const kids = [], end = () => { for (const k of kids) if (process.platform === 'win32') spawnSync('taskkill', ['/pid', String(k.pid), '/t', '/f']); else try { process.kill(-k.pid, 'SIGKILL'); } catch { /* gone */ } }; process.on('exit', end); process.on('SIGTERM', () => process.exit(1)); process.on('SIGINT', () => process.exit(1));
// --private: the parcels lie in the real private place (moshi-patch/), run here, and the pretended shelf only stands before it, to be able to fall over
const SECRET = a.includes('--private') ? randomBytes(32).toString('base64url') : '', box = join(work, 'box'), port2 = 18791, laid = (c) => { if (SECRET) { const r = spawnSync(process.execPath, [join(root, 'moshi-patch/put.mjs'), hall, made.isle, c, '--local', box], { encoding: 'utf8' }); ok(`laid in the private place: ${c} ${(r.stdout + r.stderr).trim().split('\n').at(-1)}`, r.status === 0); } };
const wr = (dir_, ...x) => spawn(process.execPath, [join(root, 'node_modules/wrangler/bin/wrangler.js'), 'dev', '--config', dir_, ...x, '--ip', '127.0.0.1', '--inspector-port', '0', '--show-interactive-dev-session=false', '--log-level', 'warn'], { cwd: root, detached: true, stdio: 'ignore', env: { ...process.env, CI: '1', WRANGLER_SEND_METRICS: 'false' } });
if (SECRET) kids.push(wr('moshi-patch/wrangler.jsonc', '--env', made.isle, '--port', String(port2), '--persist-to', box, '--var', `PASS_KEY:${SECRET}`));
const isle = spawn(process.execPath, [join(root, 'node_modules/wrangler/bin/wrangler.js'), 'dev', '--config', 'moshi-server/wrangler.jsonc', '--port', here.exec(at.url)[1], '--ip', '127.0.0.1', '--inspector-port', '0', '--persist-to', join(work, 'isle'), '--var', `OWNER_KEY:${OWNER}`, '--var', `STAGE:${made.isle}`, ...(SECRET ? ['--var', `PASS_KEY:${SECRET}`] : []), '--show-interactive-dev-session=false', '--log-level', 'warn'], { cwd: root, detached: true, stdio: 'ignore', env: { ...process.env, CI: '1', WRANGLER_SEND_METRICS: 'false' } }); kids.push(isle);
const owner = (p, o) => fetch(at.url + '/owner/' + p, { method: 'POST', headers: { authorization: `Bearer ${OWNER}`, 'content-type': 'application/json' }, body: JSON.stringify(o) }).then((r) => r.json());
const shots = opt('--shots') && resolve(opt('--shots'));
/** One game of a friend's; what it says of itself comes back line by line, also from the one that begins anew after it. */
function game(friend, env = {}) {
  const home = join(work, friend), facts = join(work, `${friend}-${Date.now()}.facts`); for (const d of ['Roaming', 'Local', 'data']) mkdirSync(join(home, d), { recursive: true });
  const k = spawn(join(play, exe), process.platform === 'linux' ? ['--audio-driver', 'Dummy'] : [], { detached: true, stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, APPDATA: join(home, 'Roaming'), LOCALAPPDATA: join(home, 'Local'), XDG_DATA_HOME: join(home, 'data'), MOSHI_FACTS: facts, ...env } }); kids.push(k); const me = { said: '', gone: null }; k.stdout.on('data', (d) => (me.said += d)); k.stderr.on('data', (d) => (me.said += d)); k.on('exit', (c) => (me.gone = c));
  me.all = () => (existsSync(facts) ? readFileSync(facts, 'utf8').split('\n').filter(Boolean).map((l) => JSON.parse(l)) : []); me.fact = (f, ms = 600000) => until(() => me.all().find(f), ms); me.close = () => until(() => me.gone !== null, 60000); me.clean = () => !/SCRIPT ERROR|Parse Error|corruption/.test(me.said); return me;
}
let s = null;
try {
  ok('the pretended island is up', !!(await until(() => fetch(at.url + '/health').then((r) => r.ok).catch(() => false), 40000))); s = await shelf(hall, Number(here.exec(at.patch)[1])); if (SECRET) { laid('trial'); s.behind = `http://127.0.0.1:${port2}`; ok('the private place answers, and to nobody without a pass', !!(await until(() => fetch(`${s.behind}/${made.isle}/trial.json`).then((r) => r.status === 401).catch(() => false), 40000))); } const trial = JSON.parse(Buffer.from(JSON.parse(readFileSync(join(hall, made.isle, 'trial.json'), 'utf8')).m, 'base64')), code = async (w) => (await owner('invite', { who: w })).code;
  const [c1, c2, c3] = [await code('minjae'), await code('dowon'), await code('hohyeon')];
  // a friend plays with what was handed out; the parcel is only on trial
  const one = game('one', { MOSHI_LETTER: c1, MOSHI_MARK: '1', MOSHI_STAY: String(trial.seq), ...(shots ? { MOSHI_SHOT: join(shots, 'reh') } : {}) }), f1 = await one.fact((q) => q.at === 'stands'); console.log('   ', JSON.stringify(f1)); if (!f1) console.log(one.said.slice(-1500));
  ok(`the game as it was handed out: ${f1?.seq}, nothing by the post office`, f1?.seq === made.seq && f1.things.length === 0 && f1.stamps === 'as it was' && f1.key && f1.kept && f1.state); await nap(8000); ok('what is on trial is for nobody else', !one.all().some((q) => q.at === 'card'));
  // the one press
  const r = spawnSync(process.execPath, [join(root, 'godot-forge/release/patch.mjs'), 'all', '--stage', made.isle, '--shelf', hall, '--pub', resolve(opt('--pub'))], { encoding: 'utf8' }); ok(`the one press: ${(r.stdout + r.stderr).trim()}`, r.status === 0); laid('all');
  const f2 = await one.fact((q) => q.at === 'card'); ok(`the card comes while it is being played: ${f2?.news}`, f2?.seq === made.seq); const f3 = await one.fact((q) => q.at === 'stands' && q.seq === trial.seq); console.log('   ', JSON.stringify(f3)); if (!f3) console.log(JSON.stringify(one.all()), one.said.slice(-1500));
  ok('it begins anew by itself, with the box and the new words', f3?.things.length === 1 && f3.stamps !== 'as it was' && f3.show === trial.show); ok(`and is the same friend with the same purse: ${f1?.beom} ${f3?.beom}`, f3?.who === f1?.who && f3.key && f3.kept && f3.beom === f1.beom + 7 /* it marks again */); await one.close(); ok('no errors', one.clean());
  // another friend, whose line to the shelf is down
  s.ill = 'down'; const two = game('two', { MOSHI_LETTER: c2 }), g1 = await two.fact((q) => q.at === 'stands'); ok(`the shelf is down: another friend plays ${g1?.seq} all the same`, g1?.seq === made.seq && g1.key); await two.close(); ok('no errors', two.clean());
  // it is there again; and a third, who still has the old one, is on the island at the same time
  const old = game('three', { MOSHI_LETTER: c3, MOSHI_MEET: '600' }), o1 = await old.fact((q) => q.at === 'stands'); ok(`a third with the old one: ${o1?.seq}`, o1?.seq === made.seq); s.ill = ''; const last = game('two', { MOSHI_MEET: '600' }), h = await last.fact((q) => q.at === 'stands'); ok(`the next start has it at once: ${h?.seq}, ${JSON.stringify(h?.things)}`, h?.seq === trial.seq && h.things.length === 1 && h.who === g1?.who && h.beom === g1.beom);
  const [m1, m2] = [await old.fact((q) => q.at === 'met'), await last.fact((q) => q.at === 'met')]; ok(`the old one and the new one on one island: ${JSON.stringify([m1, m2])}`, m1?.seq === made.seq && m2?.seq === trial.seq && m1.mates.includes(m2.who) && m2.mates.includes(m1.who)); await last.close(); await old.close(); ok('no errors in either', last.clean() && old.clean());
} catch (x) { bad++; console.log('PROBLEM it broke off:', x); }
await s?.stop(); end(); await nap(500); if (existsSync(join(play, 'override.cfg'))) unlinkSync(join(play, 'override.cfg')); rmSync(work, { recursive: true, force: true }); console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
