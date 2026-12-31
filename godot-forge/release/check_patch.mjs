// node godot-forge/release/check_patch.mjs <godot> : the first screen (godot/boot/) with a tiny game behind it, a pretend shelf, and keys made for this one run.
// What is new comes by itself, for either kind of computer; what is not as it was signed never reaches the game; a line that breaks is gone on with;
// a parcel that does not start is given up after the second time, and the one before is played. The same for both targets: only the names differ here,
// this computer is neither of them.
import { spawn } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, unlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { write } from './pck.mjs';
import { TARGETS, list, practice, seal, sha, unseal } from './list.mjs';
import { shelf } from './shelf.mjs';
const godot = resolve(process.argv[2]), root = resolve(fileURLToPath(new URL('../..', import.meta.url))), dir = mkdtempSync(join(tmpdir(), 'moshi-patch-')), only = process.argv[3];
let bad = 0, asked = 0; const ok = (what, yes, more = '') => { asked++; if (!yes) { bad++; console.log('PROBLEM', what, more); } };
const store = join(dir, 'shelf'), mine = practice(), other = practice(), FAR = 4_000_000_000; mkdirSync(join(store, 'test/packs'), { recursive: true });
const sh = await shelf(store);
function project(target) {
  const p = join(dir, target); mkdirSync(join(p, 'fonts'), { recursive: true }); cpSync(join(root, 'godot/boot'), join(p, 'boot'), { recursive: true });
  for (const f of ['YeonSung.ttf', 'GothicA1-Bold.ttf']) cpSync(join(root, 'godot/fonts', f), join(p, 'fonts', f));
  writeFileSync(join(p, 'project.godot'), `config_version=5\n[application]\nconfig/name="patch-check"\nrun/main_scene="res://boot/boot.tscn"\nconfig/features=PackedStringArray("4.8")\n`);
  writeFileSync(join(p, 'server.json'), JSON.stringify({ url: '', build: 'x', stage: 'test', patch: sh.url })); writeFileSync(join(p, 'boot/base.json'), JSON.stringify({ target, base: `base-${target}` }));
  writeFileSync(join(p, 'boot/keys.json'), JSON.stringify({ test: [{ id: 'practice', pem: mine.publicKey }], main: [] })); writeFileSync(join(p, 'news.json'), '{"word":"spring"}');
  writeFileSync(join(p, 'main.gd'), `extends Node
func _ready() -> void:
	var m: Dictionary = Engine.get_meta("patch")
	var word: String = JSON.parse_string(FileAccess.get_file_as_string("res://news.json")).word
	print("GAME ", JSON.stringify({word = word, seq = m.now.get("list", {}).get("seq", 0), said = m.p.said, code = load("res://extra.gd").new().say() if ResourceLoader.exists("res://extra.gd") else ""}))
	if word == "falls":
		OS.kill(OS.get_process_id())
	m.p.arrived(m.now)
	get_tree().quit()
`);
  writeFileSync(join(p, 'main.tscn'), '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://main.gd" id="1"]\n[node name="Main" type="Node"]\nscript = ExtResource("1")\n');
  return p;
}
const run = (p, home, args = [], env = {}) => new Promise((done) => {
  mkdirSync(home, { recursive: true }); const k = spawn(godot, ['--headless', '--path', p, ...args], { env: { ...process.env, XDG_DATA_HOME: home, MOSHI_BOOT: 'ask', ...env } }); let s = ''; k.stdout.on('data', (d) => (s += d)); k.stderr.on('data', (d) => (s += d));
  const t = setTimeout(() => k.kill('SIGKILL'), 45000); k.on('close', (code) => { clearTimeout(t); const g = /^GAME (.*)$/m.exec(s); done({ ...(g ? JSON.parse(g[1]) : {}), exit: code, s, odd: s.split('\n').filter((l) => /SCRIPT ERROR|Parse Error/.test(l)) }); });
});
const lay = (b) => { const id = sha(b); writeFileSync(join(store, 'test/packs', id + '.pck'), b); return { sha256: id, bytes: b.length }; };
const out = (seq, packs, { key = mine, change = {}, raw, channel = 'all', id = 'practice' } = {}) => writeFileSync(join(store, `test/${channel}.json`), seal(raw ?? list({ stage: 'test', seq, show: `0.4.${seq}`, news: '우체국 앞에 작은 우편함이 생겼어요', expires: FAR, targets: Object.fromEntries(TARGETS.map((t) => [t, { host: 1, base: `base-${t}`, packs: packs[t] ?? packs, ...change }])) }), id, key.privateKey));
const news = (word, more = {}) => write({ 'news.json': Buffer.from(JSON.stringify({ word })), ...more });
const user = (home) => { const d = join(home, 'godot/app_userdata/patch-check/patch/test'); return { d, files: existsSync(d) ? readdirSync(d) : [], state: () => JSON.parse(readFileSync(join(d, 'state.json'), 'utf8')) }; };
try {
  const P = Object.fromEntries(TARGETS.map((t) => [t, project(t)])); for (const t of TARGETS) await run(P[t], join(dir, 'im'), ['--import']);
  const parts = {
    async both() { for (const t of TARGETS) { const p = P[t], home = join(dir, 'h-' + t);
      rmSync(join(store, 'test/all.json'), { force: true }); let r = await run(p, home); ok(`${t}: nothing out yet, the game as it is`, r.word === 'spring' && r.seq === 0 && r.exit === 0 && !r.odd.length, r.s.slice(-600));
      out(41, Object.fromEntries(TARGETS.map((x) => [x, [lay(news('summer ' + x))]]))); r = await run(p, home); ok(`${t}: the first start after it: fetched, looked through, there: ${r.word}`, r.word === 'summer ' + t && r.seq === 41, r.s.slice(-600));
      const n = sh.asked.filter((q) => q.includes('/packs/')).length; r = await run(p, home); ok(`${t}: and the next time nothing is fetched again`, r.word === 'summer ' + t && sh.asked.filter((q) => q.includes('/packs/')).length === n);
      sh.ill = 'down'; r = await run(p, home); ok(`${t}: without a line, what is here`, r.word === 'summer ' + t && r.said === 'far'); sh.ill = '';
      out(42, [lay(news('autumn')), lay(write({ 'extra.gd': Buffer.from('extends RefCounted\nfunc say() -> String: return "new words"\n') }))]); r = await run(p, home); ok(`${t}: two parcels in their order, and code in one of them`, r.word === 'autumn' && r.code === 'new words' && r.seq === 42, r.s.slice(-600));
      out(43, [lay(write({ 'fresh.gd': Buffer.from('class_name Fresh extends RefCounted\nstatic func say() -> String: return "a new kind of thing"\n'), 'extra.gd': Buffer.from('extends RefCounted\nfunc say() -> String: return Fresh.say()\n'), 'news.json': Buffer.from('{"word":"autumn"}'), '.godot/global_script_class_cache.cfg': Buffer.from('list=[{\n"base": &"RefCounted",\n"class": &"Fresh",\n"icon": "",\n"is_abstract": false,\n"is_tool": false,\n"language": &"GDScript",\n"path": "res://fresh.gd"\n}]\n') }))]); r = await run(p, home); ok(`${t}: a class the base has never heard of: ${r.code}`, r.code === 'a new kind of thing' && !r.odd.length, r.s.slice(-900)); out(44, [lay(news('autumn')), lay(write({ 'extra.gd': Buffer.from('extends RefCounted\nfunc say() -> String: return "new words"\n') }))]); r = await run(p, home);
      const u = user(home); ok(`${t}: only what is of use is kept: ${u.files}`, u.files.filter((f) => f.endsWith('.pck')).length === 3 && !u.files.some((f) => f.endsWith('.part')) && u.state().trying === '' && u.state().seen === 44); } },
    async lies() { const p = P['win-x64'], home = join(dir, 'lies'), good = [lay(news('summer'))]; out(41, good); await run(p, home); const is = async (what, why) => { const r = await run(p, home); ok(`${what}: ${r.said}`, r.word === 'summer' && r.seq === 41 && r.said.startsWith(why) && !r.odd.length, JSON.stringify([r.word, r.seq, r.said])); };
      const x = [lay(news('wrong'))], raw = (o) => ({ raw: Buffer.from(typeof o === 'string' ? o : JSON.stringify({ game: 'moshi2', stage: 'test', seq: 50, show: '0.5.0', news: '', expires: FAR, targets: { 'win-x64': { host: 1, base: 'base-win-x64', packs: x } }, ...o })) });
      out(50, x, { key: other }); await is('signed by somebody else', 'signature'); out(50, x, { id: 'another' }); await is('a key we have never heard of', 'signature');
      out(50, x); const f = join(store, 'test/all.json'), e = JSON.parse(readFileSync(f, 'utf8')); writeFileSync(f, JSON.stringify({ ...e, m: Buffer.from(Buffer.from(e.m, 'base64').toString().replace('"seq":50', '"seq":51')).toString('base64') })); await is('one number changed after it was signed', 'signature'); writeFileSync(f, '<html>sign in</html>'); await is('a page of the hotel', 'envelope');
      for (const [what, o, why] of [['another game', { game: 'moshi1' }, 'stage'], ['the other island', { stage: 'main' }, 'stage'], ['past its day', { expires: 1_700_000_000 }, 'expired'], ['older than what we have seen', { seq: 40 }, 'older'], ['the same number, other things', { seq: 41 }, 'another with'], ['only for the other computer', { targets: { 'mac-universal': { host: 1, base: 'base-win-x64', packs: x } } }, 'target'], ['for a newer first screen', { targets: { 'win-x64': { host: 2, base: 'base-win-x64', packs: x } } }, 'host'], ['for another base', { targets: { 'win-x64': { host: 1, base: 'base-old', packs: x } } }, 'base'], ['too many', { targets: { 'win-x64': { host: 1, base: 'base-win-x64', packs: Array(9).fill(x[0]) } } }, 'parcels'], ['a name that climbs', { targets: { 'win-x64': { host: 1, base: 'base-win-x64', packs: [{ sha256: '../../../../../../x', bytes: 5 }] } } }, 'parcels'], ['larger than it may be', { targets: { 'win-x64': { host: 1, base: 'base-win-x64', packs: [{ sha256: 'a'.repeat(64), bytes: 900 << 20 }] } } }, 'parcels'], ['half a number', { seq: 50.5 }, 'list'], ['no list', '[]', 'list'], ['twice the same word', JSON.stringify({ game: 'moshi2', stage: 'test', seq: 50, show: '1.0', expires: FAR, targets: {} }).replace('"seq":50', '"seq":50,"seq":51'), 'list']]) { out(0, x, raw(o)); await is(what, why); } },
    async parcels() { const p = P['win-x64'], home = join(dir, 'parcels'); out(41, [lay(news('summer'))]); await run(p, home); let seq = 50; const is = async (what, b, why, spoil) => { const q = lay(b); if (spoil) writeFileSync(join(store, 'test/packs', q.sha256 + '.pck'), spoil(b)); out(++seq, [q]); const r = await run(p, home), u = user(home); ok(`${what}: ${r.said}`, r.word === 'summer' && r.said.startsWith(why) && !u.files.includes(q.sha256 + '.pck') && !r.odd.length, JSON.stringify([r.word, r.said, u.files])); };
      await is('one byte is another', news('wrong'), 'content', (b) => { const c = Buffer.from(b); c[c.length - 1] ^= 1; return c; }); await is('shorter than it says', news('wrong'), 'far', (b) => b.subarray(0, 60)); await is('no parcel at all', Buffer.alloc(500, 7), 'not a parcel');
      for (const n of ['boot/patch.gd', 'boot/keys.json', 'server.json', 'project.binary', 'fonts/YeonSung.ttf', '../outside.gd', 'x/evil.dll', '.godot/extension_list.cfg']) await is(`it brings ${n}`, news('wrong', { [n]: Buffer.from('x') }), 'forbidden');
      out(++seq, [lay(news('winter'))]); const r = await run(p, home); ok('and a good one after all that comes in', r.word === 'winter', r.word); },
    async line() { const p = P['mac-universal'], big = (w) => news(w, { 'big.bin': Buffer.alloc(18 << 20, w) }), is = async (what, home, w, said = '') => { const r = await run(p, home); ok(`${what}: ${r.word} ${r.said}`, r.word === w && r.said.startsWith(said), r.s.slice(-400)); return r; };
      out(41, [lay(big('summer'))]); sh.cut = 3; sh.asked.length = 0; await is('the line breaks three times', join(dir, 'l1'), 'summer'); const l = sh.asked.filter((q) => q.includes('packs')).map((q) => +q.split(' ')[1].split('-')[0]); ok(`it is gone on with, not begun anew: ${l.map((n) => n >> 20)}`, l.filter((n) => n === 0).length === 1);
      const h2 = join(dir, 'l2'); sh.cut = 99; await is('it breaks for good', h2, 'spring', 'far'); const part = user(h2).files.find((f) => f.endsWith('.part')); ok(`what came is kept: ${part}`, !!part); sh.cut = 0; sh.asked.length = 0; await is('the next day', h2, 'summer'); ok('from where it was', sh.asked.filter((q) => q.includes('packs')).every((q) => !/ 0-/.test(q)));
      sh.ill = 'no ranges'; const h3 = join(dir, 'l3'); await is('a shelf that knows no pieces', h3, 'summer'); sh.ill = 'other piece'; out(42, [lay(big('autumn'))]); await is('one that gives another piece than was asked', h3, 'summer', 'far'); sh.ill = ''; await is('and the right ones again', h3, 'autumn'); },
    async falls() { const p = P['win-x64'], home = join(dir, 'falls'); out(41, [lay(news('summer'))]); await run(p, home); out(42, [lay(news('falls'))]); let r = await run(p, home); ok('it falls as it wakes', r.word === 'falls'); r = await run(p, home); ok('once may be the light going out: one more try', r.word === 'falls'); r = await run(p, home); ok('not a third: the one before is played', r.word === 'summer' && r.seq === 41, r.s.slice(-500));
      const n = sh.asked.length; r = await run(p, home); ok('and it is not fetched again either', r.word === 'summer' && !sh.asked.slice(n).some((q) => q.includes('packs'))); out(43, [lay(news('mended'))]); r = await run(p, home); ok('the mended one, under a higher number, comes in', r.word === 'mended' && r.seq === 43);
      const u = user(home), f = u.files.find((q) => q.startsWith(JSON.parse(unseal(u.state().good, 'practice', mine.publicKey).raw).targets['win-x64'].packs[0].sha256)) ?? readdirSync(u.d).find((q) => q.endsWith('.pck')); for (const q of readdirSync(u.d)) if (q.endsWith('.pck')) writeFileSync(join(u.d, q), 'spoiled'); sh.ill = 'down'; r = await run(p, home); ok(`what lies here is looked at every time (${!!f}): spoiled, so the bare game`, r.word === 'spring' && r.seq === 0); sh.ill = ''; r = await run(p, home); ok('and fetched anew', r.word === 'mended');
      writeFileSync(join(u.d, 'state.json'), '{"good": 5, "bad": "x", "seen": []'); r = await run(p, home); ok('a spoiled note of it is no more than a new start', r.word === 'mended' && !r.odd.length); const s = u.state(); writeFileSync(join(u.d, 'state.json'), JSON.stringify({ ...s, good: s.good.replace(/"m":"..../, '"m":"AAAA') })); sh.ill = 'down'; r = await run(p, home); ok('a list changed by hand on this computer is not believed', r.word === 'spring'); sh.ill = ''; },
    async owner() { const p = P['win-x64'], home = join(dir, 'owner'), base = join(home, 'godot/app_userdata/patch-check/patch'); out(41, [lay(news('summer'))]); out(42, [lay(news('trial'))], { channel: 'trial' }); let r = await run(p, home); ok('everybody: not yet', r.word === 'summer'); mkdirSync(base, { recursive: true }); writeFileSync(join(base, 'trial-test'), ''); r = await run(p, home); ok('the owner: first', r.word === 'trial'); unlinkSync(join(base, 'trial-test')); rmSync(join(store, 'test/trial.json'));
      let threw = ''; try { list({ stage: 'test', seq: 9, show: '0.9', expires: FAR, targets: { 'win-x64': { host: 1, base: 'b', packs: [] } } }); } catch (x) { threw = x.message; } ok(`a list without the Mac cannot be made: ${threw}`, /mac/.test(threw)); },
  };
  for (const k of only ? [only] : Object.keys(parts)) await parts[k]();
} catch (x) { bad++; console.log('PROBLEM it broke off:', x); } finally { await sh.stop(); rmSync(dir, { recursive: true, force: true }); }
console.log(`asked ${asked} problems ${bad}`); process.exit(bad ? 1 : 0);
