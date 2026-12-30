// node moshi-server/check_deploy.mjs : the way up, without going up. A stand-in for wrangler and an island made of nothing:
// what is missing stops it, the other island's key is never used, the key is never replaced, and a bad server is taken back.
import { execFileSync, spawn } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const KEY = 'the-test-islands-own-key-000', OTHER = 'the-real-islands-own-key-111', dir = mkdtempSync(join(tmpdir(), 'moshi-')), stand = join(dir, 'wrangler.mjs');
const commit = execFileSync('git', ['rev-parse', '--short', 'HEAD'], { encoding: 'utf8' }).trim();
let asked = 0, bad = 0; const ok = (what, yes, more = '') => { asked++; if (!yes) { bad++; console.log('BAD', what, more); } };
const fresh = () => ({ stage: 'test', key: KEY, commit: '', build: 'test-0ac00fa', books: [{ who: 'jaemin', rev: 4 }, { who: 'minjae', rev: 9 }], keys: [{}, {}], calls: [], copies: 0 });
let isle = fresh(), ill = {};
const srv = createServer(async (q, r) => {
  let text = ''; for await (const d of q) text += d;
  const send = (st, o) => { r.writeHead(st, { 'content-type': 'application/json' }); r.end(JSON.stringify(o)); };
  if (q.url === '/__wrangler') { const { x, input } = JSON.parse(text), vars = Object.fromEntries(x.flatMap((v, i) => (x[i - 1] === '--var' ? [v.split(/:(.*)/s).slice(0, 2)] : []))); isle.calls.push(x.slice(0, x[0] === 'secret' ? 3 : 1).join(' ') + (x.includes('--dry-run') ? ' dry' : '')); isle.args = x;
    if (x[0] === 'deploy' && !x.includes('--dry-run')) { if (ill.noUp) return send(500, {}); isle.before = { commit: isle.commit, build: isle.build, books: isle.books }; isle.up = true; isle.commit = ill.stuck ? isle.commit : vars.COMMIT; isle.build = vars.BUILD ?? ''; if (ill.loses) isle.books = [{ who: 'jaemin', rev: 1 }]; }
    if (x[0] === 'secret') isle.key = input; if (x[0] === 'rollback') Object.assign(isle, isle.before); return send(200, {}); }
  if (isle.down && !isle.up) return send(isle.down === true ? 404 : isle.down, {});
  if (q.url === '/health') return send(200, { ok: true, v: 1, stage: isle.stage, commit: isle.commit });
  if (q.headers.authorization !== `Bearer ${isle.key}`) return send(401, { error: 'not the owner' });
  if (q.url === '/owner/friends') return send(200, { friends: Array(9).fill({}), build: isle.build, bucket: true });
  if (q.url === '/owner/backup') { if (ill.noCopy) return send(500, {}); isle.copies++; return send(200, { name: 'by-hand/x.json' }); }
  if (q.url === '/owner/export') return send(200, { books: isle.books, keys: isle.keys });
  send(404, {});
}).listen(0, '127.0.0.1');
await new Promise((r) => srv.once('listening', r));
const url = `http://127.0.0.1:${srv.address().port}`;
writeFileSync(stand, `import { readFileSync } from 'node:fs'; const x = process.argv.slice(2), input = x[0] === 'secret' ? readFileSync(0, 'utf8') : ''; const r = await fetch('${url}/__wrangler', { method: 'POST', body: JSON.stringify({ x, input }) }); console.log('up at ${url} and https://moshi-island-test.somebody.workers.dev'); process.exit(r.ok ? 0 : 1);`);
const run = (args, env = {}) => new Promise((done) => {
  const clean = Object.fromEntries(Object.entries(process.env).filter(([k]) => !k.startsWith('MOSHI_') && !k.startsWith('CLOUDFLARE_'))), c = spawn(process.execPath, ['moshi-server/deploy.mjs', ...args], { env: { ...clean, MOSHI_WRANGLER: stand, MOSHI_URL_TEST: url, MOSHI_OWNER_KEY_TEST: KEY, ...env } }); let out = '';
  c.stdout.on('data', (d) => (out += d)); c.stderr.on('data', (d) => (out += d)); c.on('close', (code) => done({ code, out }));
});
const set = (o = {}, i = {}) => { isle = { ...fresh(), ...o }; ill = i; }, ups = () => isle.calls.filter((c) => c === 'deploy').length;
try {
  let r = await run(['test']); ok('only looking', r.code === 0 && isle.calls.join() === 'deploy dry' && isle.copies === 0, r.out);
  set(); r = await run(['test', '--go']); ok('up: a copy first, the key untouched, the build kept', r.code === 0 && isle.calls.join() === 'deploy dry,deploy' && isle.copies === 1 && isle.commit === commit && isle.build === 'test-0ac00fa' && isle.key === KEY, r.out);
  ok('no address and no key in what is said', !r.out.includes(url) && !r.out.includes('workers.dev') && !r.out.includes(KEY));
  set(); r = await run(['test', '--go', '--build', 'test-new1']); ok('a new build is told when asked', r.code === 0 && isle.build === 'test-new1', r.out);
  for (const k of ['MOSHI_URL_TEST', 'MOSHI_OWNER_KEY_TEST']) { set(); r = await run(['test', '--go'], { [k]: '' }); ok(`nothing without ${k}`, r.code === 1 && r.out.includes(k) && !isle.calls.length, r.out); }
  set({ stage: 'main', key: OTHER }); r = await run(['main', '--go'], { MOSHI_URL_MAIN: url }); ok('the real island never takes the test key', r.code === 1 && r.out.includes('MOSHI_OWNER_KEY') && !isle.calls.length, r.out);
  r = await run(['main', '--go'], { MOSHI_URL_MAIN: url, MOSHI_OWNER_KEY: KEY }); ok('nor the same key twice', r.code === 1 && !isle.calls.length, r.out);
  set({ stage: 'main' }); r = await run(['test', '--go']); ok('not onto the other island', r.code === 1 && !isle.calls.length, r.out);
  set({ key: OTHER }); r = await run(['test', '--go']); ok('a key that is not the server’s: stop, and leave the server’s alone', r.code === 1 && !isle.calls.length && isle.key === OTHER, r.out);
  set({}, { noCopy: true }); r = await run(['test', '--go']); ok('no copy, no going up', r.code === 1 && ups() === 0, r.out);
  set({}, { noUp: true }); r = await run(['test', '--go']); ok('it did not go up', r.code === 1 && isle.commit === '' && !isle.calls.includes('rollback'), r.out);
  set({ commit: 'old' }, { stuck: true }); r = await run(['test', '--go']); ok('the new one never answers: taken back', r.code === 1 && isle.calls.at(-1) === 'rollback', r.out);
  set({ commit: 'old' }, { loses: true }); r = await run(['test', '--go']); ok('pages went missing: taken back', r.code === 1 && isle.calls.at(-1) === 'rollback' && isle.commit === 'old' && isle.books.length === 2, r.out);
  set(); r = await run(['test', '--go', '--first']); ok('first is only for the first time', r.code === 1 && !isle.calls.length, r.out);
  set({ key: '', books: [], keys: [] }); isle.down = true; r = await run(['test', '--go', '--first']); ok('the very first time', r.code === 0 && isle.key === KEY && isle.calls.includes('secret put OWNER_KEY'), r.out + isle.calls);
  for (const code of [500, 503]) { set({ key: OTHER }); isle.down = code; r = await run(['test', '--go', '--first']); ok(`an island that is ill (${code}) is not a new one`, r.code === 1 && !isle.calls.length && isle.key === OTHER, r.out); }
  set({ key: OTHER }); r = await run(['test', '--go', '--first'], { MOSHI_URL_TEST: 'http://127.0.0.1:9' }); ok('nor one that cannot be reached', r.code === 1 && !isle.calls.length && isle.key === OTHER, r.out);
  r = await run(['somewhere']); ok('no such island', r.code === 1);
} finally { srv.close(); rmSync(dir, { recursive: true, force: true }); }
console.log('asked', asked, 'problems', bad); process.exit(bad ? 1 : 0);
