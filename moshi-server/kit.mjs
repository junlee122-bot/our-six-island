// What together.mjs, pages.mjs and crowd.mjs share: a server on this computer, the owner's hand, and real games told what to do.
import { spawn } from 'node:child_process';
import { appendFile, mkdtemp, rm, writeFile } from 'node:fs/promises';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

export const nap = (ms) => new Promise((r) => setTimeout(r, ms)), near = (a, b, d) => Math.hypot(a[0] - b[0], a[1] - b[1]) < d;
export const until = async (f, ms = 15000) => { const t = Date.now(); let v; do { v = await f(); if (v) return v; await nap(100); } while (Date.now() - t < ms); return v; };
export const OWNER = 'an-owner-key-for-this-check-only';
/** A door nobody uses: two checks at once never end up at one server. */
const free = () => new Promise((done) => { const s = createServer(); s.listen(0, '127.0.0.1', () => { const { port } = s.address(); s.close(() => done(port)); }); });
export async function kit(godot = '') {
  const port = await free(), eye = await free(), url = `http://127.0.0.1:${port}`, dir = await mkdtemp(join(tmpdir(), 'moshi-')), kids = [], me = { url, port, dir, log: '', asked: 0, bad: 0, server: null };
  me.ok = (what, yes) => { me.asked++; if (!yes) { me.bad++; console.log('BAD', what); } };
  const end = () => { for (const k of kids) try { process.kill(-k.pid, 'SIGKILL'); } catch { /* gone */ } };
  for (const s of ['SIGTERM', 'SIGINT', 'exit']) process.on(s, () => { end(); if (s !== 'exit') process.exit(1); });
  me.few = false; // an island that begins with eight neighbours (ledger.ts)
  me.serve = async (from = '.') => { // `from`: a checkout of another day, to see an older server with today's games
    me.server = spawn('node_modules/.bin/wrangler', ['dev', '--config', join(from, 'moshi-server/wrangler.jsonc'), '--port', String(port), '--ip', '127.0.0.1', '--inspector-port', String(eye), '--persist-to', dir, '--var', `OWNER_KEY:${OWNER}`, ...(me.few ? ['--var', 'ISLE:few'] : []), ...(me.more ?? []), '--show-interactive-dev-session=false', '--log-level', 'warn'], { detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: 'false', CI: '1' } });
    kids.push(me.server); me.server.stdout.on('data', (d) => (me.log += d)); me.server.stderr.on('data', (d) => (me.log += d));
    await until(async () => { try { return (await fetch(url + '/health')).ok; } catch { return false; } }, 30000);
  };
  me.kill = () => process.kill(-me.server.pid, 'SIGKILL');
  me.ask = async (path, body, key = OWNER) => { const r = await fetch(url + path, { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${key}`, 'content-type': 'application/json', 'x-moshi': '2' }, body: body && JSON.stringify(body) }); return { status: r.status, ...(await r.json().catch(() => ({}))) }; };
  me.owner = (path, who, more) => me.ask(`/owner/${path}`, { who, ...more });
  me.game = async (name, from = '.') => {
  const orders = join(dir, name + '.orders'); await writeFile(orders, '');
  const g = spawn(godot, ['--headless', '--path', join(from, 'godot'), '--script', 'check_net.gd'], { detached: true, env: { ...process.env, XDG_DATA_HOME: join(dir, 'home'), MOSHI_URL: url, MOSHI_AS: name, MOSHI_ORDERS: orders } }), g_ = { errors: [], ready: false }, waits = new Map(); kids.push(g);
  let rest = '', n = 0;
  const hear = (d) => { const l = (rest + d).split('\n'); rest = l.pop(); for (const s of l) { if (s === 'SAY ready') g_.ready = true; else if (s.startsWith('SAY ')) { const o = JSON.parse(s.slice(4)); waits.get(o.n)?.(o); } else if (/SCRIPT ERROR|Parse Error/.test(s)) g_.errors.push(s); else if (/^\s+at: .*\.gd:/.test(s)) g_.errors.push(s); } };
  g.stdout.on('data', hear); g.stderr.on('data', hear);
  const tell = (o) => new Promise((done) => { o.n = ++n; const t = setTimeout(() => done({ late: true }), 20000); waits.set(o.n, (r) => { clearTimeout(t); done(r); }); void appendFile(orders, JSON.stringify(o) + '\n'); });
  Object.assign(g_, { gd: async (x) => (await tell({ do: 'gd', x })).got, key: (k, down) => tell({ do: 'key', k, down }), tap: (k) => tell({ do: 'tap', k }), type: (x) => tell({ do: 'type', x }), look: async () => (await tell({ do: 'look' })).got ?? {}, quit: () => tell({ do: 'quit' }) });
  await until(() => g_.ready, 60000); return g_;
};
  me.done = async () => { end(); await nap(300); await rm(dir, { recursive: true, force: true }); console.log('asked', me.asked, 'problems', me.bad); process.exit(me.bad ? 1 : 0); };
  return me;
}
/** The keys the checks press. */
export const KEY = { A: 65, D: 68, X: 88, W: 87, ENTER: 4194309 };
/** The letter with the code in it, into a game's hands. */
export const letter = async (g, code) => { await g.gd('title.go("code")'); await g.gd(`title.code.set("text", "${code}")`); await g.gd('title._enter_code()'); };
export const inside = (g) => until(async () => { const l = await g.look(); return l.state === 'on' && !l.title && l; }, 25000);
