// Plays 200 matches of 허풍 카드 with the rules of 범타듀밸리1 and writes down what every seat sees after every step, hashed.
//   node godot-forge/cards/trace.mjs godot/raw/liarsbar.json     then: godot --headless --path godot --script check_liarsbar.gd
import { writeFileSync } from 'fs'; import { createHash } from 'crypto';
import { newLiarsBar, liarsBarAction, liarsBarAdvance, liarsBarView, liarsBarBot, liarsBarActor, liarsBarDefault, liarsBarSettlement, lbVerify } from '../../app/lounge-liarsbar.ts';
const flat = (v) => (v === null || v === undefined ? 'null' : Array.isArray(v) ? `[${v.map(flat).join(',')}]` : typeof v === 'object' ? `{${Object.keys(v).sort().map((k) => `${k}:${flat(v[k])}`).join(',')}}` : String(v));
const out = []; let steps = 0; void liarsBarSettlement;
for (let m = 0; m < 200; m++) {
  let s = (m * 7919 + 17) % 2147483647; const next = () => (s = (s * 16807) % 2147483647), pick = (n) => next() % n, rnd = () => (next() % 1000000) / 1000000;
  const n = 2 + (m % 3), stake = [0, 100, 1000][m % 3], id = `t${m}`; let g = newLiarsBar(id, n, stake, m % 5, undefined, pick); const h = createHash('sha256'); let k = 0;
  const note = () => { for (let i = -1; i < n; i++) h.update(flat(liarsBarView(g, i))); steps++; k++; }; note();
  while (g.phase !== 'over') { const a = liarsBarActor(g); if (a < 0) g = liarsBarAdvance(g, pick); else { const r = rnd(); const mv = r < 0.01 && k > 6 ? { kind: 'forfeit' } : r < 0.08 ? liarsBarDefault(g, a) : liarsBarBot(liarsBarView(g, a), m % 2 ? 'easy' : 'normal', rnd); g = liarsBarAction(g, a, mv, { auto: r < 0.08 && r >= 0.01, pick }); } note(); }
  for (let i = 0; i < n; i++) if (!lbVerify(liarsBarView(g, i), i)) throw new Error('the promise about the chamber does not hold');
  out.push([n, stake, m % 5, k, g.winner, h.digest('hex')]);
}
writeFileSync(process.argv[2], JSON.stringify(out)); console.log(out.length, 'matches,', steps, 'steps');
