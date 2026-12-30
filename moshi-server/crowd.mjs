// node moshi-server/crowd.mjs [seconds] : nine friends at once, on a good line and on a bad one, coming and going, and the server falling over
// Everything stays on this computer, so what is measured is the server's own work, not the way to it.
import { connect, createServer } from 'node:net';
import { execSync } from 'node:child_process';
import WebSocket from 'ws';
import { kit, nap, until } from './kit.mjs';

const secs = Number(process.argv[2] ?? 12), k = await kit(9500), { ok, owner } = k, NINE = ['seungjun', 'dowon', 'gangjae', 'minseo', 'minjae', 'jaemin', 'hohyeon', 'yuchan', 'chaerin'];
const at = (l, q) => l.length ? l.sort((a, b) => a - b)[Math.min(l.length - 1, Math.floor(l.length * q))] : NaN, line = (l) => `half within ${at(l, 0.5)}ms, 95 of 100 within ${at(l, 0.95)}ms, at worst ${at(l, 1)}ms`;
const memory = () => { try { return Math.round(execSync(`ps -o rss= -g ${k.server.pid} | sort -n | tail -1`).toString().trim() / 1024); } catch { return 0; } };
// A bad line: every bit of it late by a different while, never out of order, sometimes standing still, sometimes cut.
const rough = { late: 40, shake: 60, stall: 0.004, cut: 0.002, cuts: 0 };
const bad = createServer((a) => {
  const b = connect(k.port, '127.0.0.1'), pass = (from, to) => { let due = 0; const line = [], next = () => setTimeout(() => { if (!to.destroyed) to.write(line[0][1]); line.shift(); if (line.length) next(); }, Math.max(0, line[0][0] - Date.now())); from.on('data', (d) => { if (Math.random() < rough.cut) { rough.cuts++; a.destroy(); b.destroy(); return; } due = Math.max(due, Date.now() + rough.late + Math.random() * rough.shake + (Math.random() < rough.stall ? 900 : 0)); line.push([due, d]); if (line.length === 1) next(); }); from.on('close', () => setTimeout(() => to.destroy(), rough.late)); from.on('error', () => {}); };
  pass(a, b); pass(b, a);
}); await new Promise((r) => bad.listen(0, '127.0.0.1', r));
class Bot {
  constructor(who, key) { Object.assign(this, { who, key, here: new Set(), late: [], got: 0, bytes: 0, tries: 0, joins: 0, wanted: false, x: Math.random() * 20, z: Math.random() * 20, told: {} }); }
  go(port = k.port) { this.wanted = true; this.port = port; this.open(); }
  open() {
    const ws = (this.ws = new WebSocket(`ws://127.0.0.1:${this.port}/walk`, { headers: { authorization: `Bearer ${this.key}`, 'x-moshi': '1' }, handshakeTimeout: 4000, perMessageDeflate: false })); this.on = false; this.heard = Date.now();
    ws.on('message', (d) => {
      if (ws !== this.ws) return; const s = String(d); this.heard = Date.now(); this.got++; this.bytes += s.length; if (s === 'pong') return; const m = JSON.parse(s);
      if (m.t === 'here') { this.on = true; this.tries = 0; this.joins++; this.here = new Set(m.friends.map((f) => f.who)); } else if (m.t === 'came') this.here.add(m.who); else if (m.t === 'gone') this.here.delete(m.who);
      else if (m.t === 'ats') for (const q of m.l) { this.late.push(Date.now() - q.at.s); if (!this.here.has(q.who)) this.strangers = (this.strangers ?? 0) + 1; if (this.told[q.who] > q.at.s) this.back = (this.back ?? 0) + 1; this.told[q.who] = q.at.s; }
    });
    ws.on('error', () => {}); ws.on('close', () => { if (ws === this.ws) { this.on = false; if (this.wanted) setTimeout(() => this.wanted && ws === this.ws && this.open(), Math.min(4000, 300 * 2 ** this.tries++) * (0.6 + Math.random() * 0.6)); } });
  }
  step(n) { if (!this.on || this.ws.readyState !== 1) return; this.x += 0.3 * Math.sin(n / 9 + this.key.charCodeAt(0)); this.z += 0.3 * Math.cos(n / 9); this.ws.send(JSON.stringify({ t: 'at', p: [this.x, 2, this.z, 0.1, 3], s: Date.now() })); if (n % 20 === 0) this.ws.send(JSON.stringify({ t: 'as', as: { act: 'idle', n } })); if (n % 80 === 0) this.ws.send('ping'); if (Date.now() - this.heard > 20000) this.ws.terminate(); }
  stop() { this.wanted = false; this.on = false; this.ws?.close(1000); }
}
let n = 0, clock;
const all = (bots) => bots.every((b) => b.on && b.here.size === bots.length - 1), clear = (bots) => { for (const b of bots) Object.assign(b, { late: [], got: 0, bytes: 0, strangers: 0, back: 0 }); }, late = (bots) => bots.flatMap((b) => b.late);
try {
  await k.serve(); const bots = []; for (const who of NINE) bots.push(new Bot(who, (await k.ask('/join', { code: (await owner('invite', who)).code })).key));
  const t0 = Date.now(); for (const b of bots) b.go(); ok('nine at the same moment, and each sees eight', await until(() => all(bots), 8000)); console.log(`nine came in together: ${Date.now() - t0}ms`);
  clock = setInterval(() => { n++; for (const b of bots) b.step(n); }, 100); await nap(500); clear(bots); const m0 = memory(); await nap(secs * 1000);
  const good = late(bots), per = bots.reduce((s, b) => s + b.got, 0) / 9 / secs, kb = bots.reduce((s, b) => s + b.bytes, 0) / 9 / secs / 1024;
  console.log(`all nine walking for ${secs}s: ${line(good)}; each hears ${per.toFixed(1)} messages and ${kb.toFixed(1)}KB a second`); ok('quickly told', at(good, 0.95) < 150 && good.length > secs * 9 * 8 * 5); ok('gathered up', per < 20); ok('nobody unknown, nothing from before', bots.every((b) => !b.strangers && !b.back));
  // coming and going, over and over
  const rounds = Math.max(6, Math.floor(secs / 2)); for (let i = 0; i < rounds; i++) { for (const b of bots) if (Math.random() < 0.6) { if (Math.random() < 0.5) b.ws.terminate(); else { b.stop(); setTimeout(() => b.go(), Math.random() * 500); } } await nap(700); }
  ok('after all that, nine and no ghosts', await until(() => all(bots), 10000)); const f = (await k.ask('/owner/friends')).friends; ok('the owner counts nine', f.filter((q) => q.here).length === 9);
  // the server falls over
  k.kill(); await nap(800); ok('everybody noticed', bots.every((b) => !b.on)); const t1 = Date.now(); await k.serve(); ok('and all are back by themselves', await until(() => all(bots), 20000)); console.log(`back after the server fell: ${Date.now() - t1}ms with its start`);
  // a bad line
  for (const b of bots) b.stop(); await nap(300); for (const b of bots) b.go(bad.address().port); ok('all in on a bad line', await until(() => all(bots), 20000)); clear(bots); const joins = bots.reduce((s, b) => s + b.joins, 0); await nap(secs * 1000);
  const poor = late(bots); console.log(`a bad line (40~100ms each way, standing still now and then, cut ${rough.cuts} times): ${line(poor)}; laid anew ${bots.reduce((s, b) => s + b.joins, 0) - joins} times`); ok('still told', poor.length > secs * 9 * 8 * 3); rough.cut = 0; ok('and all of them there in the end', await until(() => all(bots), 20000)); ok('nothing from before', bots.every((b) => !b.back));
  console.log(`memory: ${m0}MB, then ${memory()}MB`); for (const b of bots) b.stop(); ok('all gone', await until(async () => (await k.ask('/owner/friends')).friends.every((q) => !q.here), 8000));
} catch (x) { k.bad++; console.log('BAD it broke off:', x); console.log(k.log.slice(-800)); }
clearInterval(clock); bad.close(); await k.done();
