// 신형만: plots, moving house, a bigger room. From his old picture: short black curls, thick brows, a lavender-blue suit
// worn open over an untucked shirt, a mustard tie pulled loose, brown shoes. The keys come out when he greets somebody.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { hairdo } from '../hair.mjs'; import { laugh, draw } from '../paint.mjs';
export const name = '신형만';
export default async (K) => {
  const { TAU, people, sweat, top, pants, shoes, collar, button, mul, mix, hex, noise, out, lerp, ss, clamp, Trim, bones, hash } = K, A = armour(K);
  const suit = hex('#8087b6'), dim = hex('#6d74a2'), white = hex('#f7f4ee'), tie = hex('#b98a35'), knotC = hex('#a77a2c'), gold = hex('#d2a24c'), brown = hex('#6b4430'), sole = hex('#3e2a22');
  const cloth = (c) => (u, w) => mul(c, 0.965 + 0.05 * noise(u * 210, w * 190)), g = (y) => lerp(0.3, 0.62, ss(0.8, 0.44, y)); // how wide the jacket stands open
  const base = sweat(); for (const p of base) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = Math.abs(p.pos[i]) < 0.24 ? 1 - 0.07 * ss(0.68, 0.56, y) : 1; p.pos[i] *= k; p.pos[i + 2] *= k; }
  let trim = null; await top('x_hyungman', name, 0, '', base, (q) => (q.part === 'arm' ? (q.t > 0.9 ? white : q.t > 0.875 ? dim : mul(suit, 0.965 + 0.05 * noise(q.u * 200, q.v * 200))) : mul(white, 0.98 + 0.02 * noise(q.u * 90, q.v * 90))), (t, S) => { trim = t;
    // The jacket, front edges falling away; a vent behind.
    A.close(t, () => t.sheet(120, 28, (u, w) => { const y = lerp(0.835, 0.4, w), lim = g(y), a = lerp(lim, TAU - lim, u), top0 = Math.min(S.top(a) + 0.004, 0.836), yy = lerp(top0, 0.4 + 0.012 * Math.cos(a), w), o = 0.01 + 0.012 * ss(0.6, 0.42, yy) + 0.006 * Math.sin(a * 5) * ss(0.55, 0.42, yy); const r = Math.min(Math.max(S.R(a, Math.max(0.49, yy)), 0.15) + o, 0.112 + (0.85 - yy) / 1.35); return [Math.sin(a) * r, yy, Math.cos(a) * r]; }, (u, w) => (w > 0.975 || Math.min(u, 1 - u) < 0.006 ? dim : Math.abs(u - 0.5) < 0.002 && w > 0.2 ? dim : cloth(suit)(u, w)), { px: [620, 220] }));
    // Lapels, a pocket and its flap on each side, two buttons left undone.
    for (const e of [-1, 1]) { t.sheet(14, 20, (u, w) => { const y = lerp(0.79, 0.6, w), lim = g(y), wide = 0.42 * Math.sin(Math.PI * Math.min(1, 0.16 + w * 0.84)) ** 0.8 * (w < 0.33 ? 1 : 1) + 0.02, a = e * (lim - 0.02 + wide * u); return S.P(a, y + 0.02 * u * ss(0.5, 0.2, w), 0.024 + 0.008 * Math.sin(Math.PI * clamp(u, 0, 1)) ** 0.5 - 0.022 * ss(0.25, 0, w)); }, (u, w) => (u > 0.93 || Math.abs(w - 0.34 - 0.07 * u) < 0.014 ? dim : mul(suit, 1.05)), { px: [60, 90] });
      t.sheet(12, 6, (u, w) => { const a = e * lerp(0.86, 1.4, u); return S.P(a, lerp(0.51, 0.478, w), 0.028 + 0.006 * Math.sin(Math.PI * clamp(u, 0.01, 0.99)) ** 0.4); }, (u, w) => (w > 0.84 || Math.min(u, 1 - u) < 0.05 ? dim : mul(suit, 1.03)), { px: [48, 20] }); }
    for (const y of [0.578, 0.52]) button(t, S, -g(y) - 0.07, y, 0.011, brown, 0.026);
    // Shirt collar, the tie a little askew.
    collar(t, S, white, (d) => (d < 60 ? 0.058 - d * 0.0003 : 0.034), { gap: 10, stand: 0.014, o: 0.012 });
    const at = (s, y) => S.P(s / 0.13 + 0.05, y, 0.018); t.sheet(10, 26, (u, w) => { const y = lerp(0.764, 0.535, w), k = lerp(0.017, 0.037, ss(0, 0.8, w)) * (w > 0.9 ? 1 - (w - 0.9) / 0.1 * 0.98 : 1), q = at((u - 0.5) * 2 * k + 0.012 * w, y); q[2] += 0.007 * Math.sin(Math.PI * u) + 0.012 * Math.sin(Math.PI * w); return q; }, (u, w) => (Math.abs(((w * 4 + u * 0.7) % 1) - 0.5) < 0.09 ? mul(tie, 1.22) : tie), { px: [40, 130] }); t.add(new T.SphereGeometry(1, 16, 12).scale(0.025, 0.021, 0.016), knotC, { p: S.P(0.05, 0.768, 0.026) });
  }, 'minjae'); A.steady(out.x_hyungman, trim, bones);
  await pants('y_hyungman', name, 0, '', 'seungjun', (q) => mul(suit, 0.95 + 0.05 * noise(q.u * 200, q.v * 200)));
  await shoes('z_hyungman', name, 0, '', 'minseo', (q) => (q.y < 0.024 ? sole : mul(brown, 0.97 + 0.05 * noise(q.x * 80, q.z * 80))), null, 0.9, true);
  // Hair: a short crop with a heap of curls on it.
  const ink = [50, 44, 50], own = K.flip(K.dyed(people.hohyeon.filter((p) => p.kind === 'hair'), { of: 38, to: ink, pow: 0.7 })), bare = K.flip(people.hohyeon.filter((p) => p.kind === 'head')), H = hairdo(K, A, own, bare, ink, ink), { c, on } = H;
  const curls = new Trim(); let n = 0; for (let j = 0; j < 9; j++) { const e = lerp(0.12, 1.5, j / 8), m = Math.max(1, Math.round(21 * Math.cos(e))); for (let i = 0; i < m; i++) { const a = ((i + (j % 2) * 0.5) / m) * TAU + 0.16 * hash(n, 3), front = Math.abs(Math.atan2(Math.sin(a), Math.cos(a))) < 1.25, r = 0.05 + 0.02 * hash(n, 7); n++; if (front && j < 3) continue; const p = on(a, e + 0.05 * hash(n, 5), 0.002 + 0.014 * hash(n, 11)); curls.add(new T.SphereGeometry(r, 16, 12).scale(1.12, 1.12, 0.62), mul(ink, 0.97 + 0.12 * hash(n, 13)), { p, look: p.map((v, k) => v - c[k]) }); } }
  const heap = curls.piece('hair', own, bones);
  // Face: the brows twice as thick, a big easy laugh.
  const brow = [38, 32, 38], dark = (p) => p[0] * 0.3 + p[1] * 0.6 + p[2] * 0.1; let face = K.brows(bare, brow); face = draw(K, face, (X, Y, at) => { let k = 0; for (const [i, j] of [[0, 0.008], [0, -0.008], [0.006, 0.005], [-0.006, 0.005], [0.006, -0.005], [-0.006, -0.005], [0, 0.0125], [0, -0.0125]]) { if (Y + j < 1.118) continue; k = Math.max(k, ss(150, 90, dark(at(X + i, Y + j)))); } return k > 0 ? [brow, k] : null; }, [-0.232, 0.232, 1.125, 1.25]);
  face = laugh(K, face, { wide: 0.041, deep: 0.03 });
  // Keys to three front doors.
  const k = new Trim(), at = [-0.405, 0.622, 0.105]; k.add(new T.TorusGeometry(0.03, 0.0042, 8, 26), gold, { p: [at[0], at[1] + 0.052, at[2] + 0.01] }); for (const [a, col] of [[-0.42, hex('#c8ced8')], [0.02, gold], [0.46, hex('#b98a5a')]]) { const m = new T.Matrix4().makeTranslation(at[0], at[1] + 0.028, at[2] + 0.014 + a * 0.01).multiply(new T.Matrix4().makeRotationZ(a)), put = (g2) => { g2.applyMatrix4(m); k.add(g2, col, {}); }; put(new T.TorusGeometry(0.015, 0.005, 8, 18).translate(0, -0.016, 0)); put(new T.BoxGeometry(0.0085, 0.062, 0.006).translate(0, -0.06, 0)); put(new T.BoxGeometry(0.016, 0.0075, 0.006).translate(0.009, -0.086, 0)); put(new T.BoxGeometry(0.013, 0.0075, 0.006).translate(0.008, -0.071, 0)); }
  const keys = k.piece('hang', out.x_hyungman.filter((p) => p.kind === 'arms').map((p) => ({ ...p, kind: 'hang' })), bones); void mix;
  return [own, heap, face, out.x_hyungman, out.y_hyungman, out.z_hyungman, keys];
};
