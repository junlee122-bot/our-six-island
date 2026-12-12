#!/usr/bin/env node
// 위치 줄과 행동 줄: how long an action waits while walking, before and after.
// MOCK SERVER ONLY: the real CloudRoom (this checkout's, and the one in a git
// ref for comparison) runs against the real cloud engine in memory, with each
// call taking a jittered round trip like the Edge function. Nothing leaves the
// machine. Also counts the CORS preflights a browser would add (Chromium keeps
// a preflight 5 s without Access-Control-Max-Age, 2 h with 7200).
//
//   node --experimental-strip-types scripts/measure-move-lanes.mjs [--ref=main] [--seconds=40] [--rtt=300] [--action-ms=1500]
import fs from 'node:fs/promises';
import { execFileSync } from 'node:child_process';
import ts from 'typescript';
import { cloudTransition, commandHash, CloudError } from '../app/lounge-cloud-engine.ts';
import { newLoungeLedger } from '../app/lounge-economy.ts';
import { defaultLook } from '../app/lounge-look.ts';
import { ACCOUNT_IDS } from '../app/lounge-roster.ts';

const args = Object.fromEntries(process.argv.slice(2).map((a) => { const [k, v] = a.replace(/^--/, '').split('='); return [k, v ?? true]; }));
const REF = args.ref ?? 'main', SECONDS = Number(args.seconds ?? 40), RTT = Number(args.rtt ?? 300), ACTION_MS = Number(args['action-ms'] ?? 1500);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const file = new URL('../app/lounge-cloud-room.ts', import.meta.url);

async function load(source, key) {
  class AccountError extends Error { constructor(m, s) { super(m); this.status = s; } }
  const calls = [];
  let world = { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} }, revision = 0;
  const member = { id: crypto.randomUUID(), actor: 3, username: ACCOUNT_IDS[3] };
  globalThis[key] = {
    cloud: { channel: () => ({ on() { return this; }, subscribe() { return this; }, async unsubscribe() {} }), realtime: { async setAuth() {} } },
    // One request: half the trip there, the engine commits atomically, half back.
    cloudCall: async (_fn, body) => {
      const c = body.command, at = performance.now(), trip = RTT * (0.8 + Math.random() * 0.4);
      calls.push({ at, kind: c.action?.kind ?? c.op });
      await sleep(trip / 2);
      let next;
      try { next = cloudTransition(world, member, c, await commandHash(c), Date.now()); }
      catch (e) { await sleep(trip / 2); if (e instanceof CloudError) throw new AccountError(e.message, e.status); throw e; }
      world = next.state; if (next.changed) revision++;
      await sleep(trip / 2);
      return { ...next.response, revision };
    },
    AccountError, setNpcWorld() {}, setServerClockOffset() {},
    friendlyError: (e) => (typeof e === 'string' ? e : e?.message ?? 'error'),
    lastRoomKey: (id) => `m-${id}`, recall: () => null, remember() {},
  };
  const stub = 'data:text/javascript;base64,' + Buffer.from(`export const {cloud,cloudCall,AccountError,setNpcWorld,setServerClockOffset,friendlyError,lastRoomKey,recall,remember}=globalThis.${key};`).toString('base64');
  const { outputText } = ts.transpileModule(source, { compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.ESNext } });
  const stubbed = new Set(['./lounge-auth', './lounge-npc-schedule', './lounge/feedback', './lounge-settings', './lounge-turn-timer']);
  const code = outputText.replace(/from\s+(['"])([^'"]+)\1/g, (_a, _q, s) => `from ${JSON.stringify(stubbed.has(s) ? stub : new URL(s + '.ts', file).href)}`);
  const { CloudRoom } = await import('data:text/javascript;base64,' + Buffer.from(code).toString('base64'));
  return { room: new CloudRoom({ ...member, save: null, revision: 0, updatedAt: '' }), calls, member };
}

async function run(label, source) {
  const { room, calls } = await load(source, '__measure_' + label);
  if (!(await room.start('host', 'BEMTADUVLY', defaultLook(3)))) throw new Error('join failed');
  calls.length = 0;
  const started = performance.now(), until = started + SECONDS * 1000, waits = [];
  let x = 30, dir = 1, nextAction = started + ACTION_MS * Math.random(), n = 0;
  const pending = [];
  while (performance.now() < until) {
    // Walking: the scene reports my position every 100 ms (sent coalesced every 500 ms).
    x += dir * 0.8; if (x > 70 || x < 30) dir = -dir;
    await room.action({ kind: 'move', x, y: 60 });
    if (performance.now() >= nextAction) {
      // E 수확 / 구매 stand-in: a life action the server answers without moving me.
      const t0 = performance.now();
      pending.push(room.life({ kind: 'status', text: 's' + n++ }).then(() => waits.push(performance.now() - t0)));
      nextAction += ACTION_MS * (0.5 + Math.random());
    }
    await sleep(100);
  }
  await Promise.all(pending);
  room.dispose();
  const posts = calls.length;
  // Chromium: a preflight before a POST unless one was cached within the window.
  const preflights = (cacheMs) => { let last = -Infinity, p = 0; for (const c of calls) if (c.at - last > cacheMs) { p++; last = c.at; } return p; };
  const s = [...waits].sort((a, b) => a - b), q = (p) => Math.round(s[Math.min(s.length - 1, Math.floor(p * s.length))]);
  return { label, actions: s.length, p50: q(0.5), p95: q(0.95), max: Math.round(s.at(-1)), posts, moves: calls.filter((c) => c.kind === 'move').length,
    preflightsNoMaxAge: preflights(5000), preflightsMaxAge7200: preflights(7_200_000) };
}

const before = execFileSync('git', ['show', `${REF}:app/lounge-cloud-room.ts`], { encoding: 'utf8' });
const after = await fs.readFile(file, 'utf8');
console.log(`mock server · round trip ${RTT} ms ±20% · ${SECONDS}s walking · an action every ~${ACTION_MS} ms`);
const rows = [await run('before', before), await run('after', after)];
console.table(rows);
process.exit(0);
