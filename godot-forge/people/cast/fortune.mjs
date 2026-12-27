// 미스 포츈: captain of the harbour boat. From her old picture: long coral-red waves, a navy three-cornered hat braided in
// gold, teal eyes, white blouse with a brooch, navy waistcoat and breeches, boots with turned-down tops. A gold coin
// turns up in her fingers when she greets somebody.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { hairdo } from '../hair.mjs'; import { smirk } from '../paint.mjs'; import { FIT } from '../../looks.mjs'; import { intoSkirt } from '../../clothes/workshop.mjs';
export const name = '미스 포츈';
export default async (K) => {
  const { TAU, people, sweat, top, pants, shoes, puff, band, button, collar, mul, mix, hex, noise, out, lerp, ss, clamp, Trim, bones, joints, sweep, wool } = K, A = armour(K);
  const navy = hex('#26375c'), deep = hex('#1b2844'), gold = hex('#d0a04e'), pale = hex('#f0d08a'), white = hex('#f8f4ec'), brown = hex('#5a3a2c'), wine = hex('#7c2c38');
  const base = intoSkirt(puff(sweat(), 0.2, 0.3, 0.95)); for (const p of base) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = Math.abs(p.pos[i]) < 0.24 ? 1 - 0.13 * ss(0.68, 0.56, y) : 1; p.pos[i] *= k; p.pos[i + 2] *= k; }
  let trim = null; await top('x_fortune', name, 0, '', base, (q) => mul(white, 0.97 + 0.03 * noise(q.u * 90, q.v * 90)), (t, S) => { trim = t;
    // Waistcoat: open in a V to the ribs, two points at the hem, gold along every edge.
    const V = (a) => Math.min(S.top(a) + 0.002, 0.655 + 0.2 * Math.pow(Math.min(1, Math.abs(a) / 0.85), 1.1)), hem = (a) => 0.522 - 0.03 * Math.max(0, 1 - Math.abs(Math.abs(a) - 0.2) / 0.2);
    A.close(t, () => t.sheet(120, 18, (u, w) => { const a = (u - 0.5) * TAU; return S.P(a, lerp(V(a), hem(a), w), 0.006 + 0.014 * Math.pow(Math.sin(Math.PI * clamp(w, 0.02, 0.98)), 0.3)); }, (u, w) => { const a = Math.abs(u - 0.5) * TAU; return w < 0.055 || w > 0.95 ? gold : a < 0.012 ? deep : Math.abs(a - 0.5 - 0.3 * w) < 0.012 ? mul(navy, 0.8) : mul(navy, 0.97 + 0.05 * noise(u * 260, w * 90)); }, { ring: true, px: [620, 110] }));
    for (const y of [0.632, 0.594, 0.556]) button(t, S, 0, y, 0.0125, gold, 0.02);
    // Gathers down the shirt front, a collar, a brooch.
    t.sheet(16, 12, (u, w) => { const s = (u - 0.5) * 2; return S.P(s * lerp(0.3, 0.1, w), lerp(0.79, 0.66, w), 0.008 + 0.01 * Math.abs(Math.sin(u * Math.PI * 3)) * (1 - 0.4 * w)); }, (u) => mul(white, 0.9 + 0.1 * Math.abs(Math.sin(u * Math.PI * 3))), { px: [60, 40] });
    collar(t, S, white, (d) => (d < 60 ? 0.05 - d * 0.0002 : 0.036), { gap: 7, stand: 0.012, o: 0.012 }); A.gem(t, S.P(0, 0.788, 0.032), 0.02, [0, 0.1, 1], gold, pale);
    // Belt, buckle, and the tails of a captain's coat at each hip.
    band(t, S, brown, { y: [0.488, 0.527], o: 0.014, h: 0.015, paint: (u, w) => (Math.min(w, 1 - w) < 0.14 ? mul(brown, 0.8) : brown), px: [128, 32] }); { const p = S.P(0, 0.507, 0.034); for (const [w, h, x, y] of [[0.062, 0.01, 0, 0.022], [0.062, 0.01, 0, -0.022], [0.01, 0.052, -0.027, 0], [0.01, 0.052, 0.027, 0]]) t.add(new T.BoxGeometry(w, h, 0.011), gold, { p: [p[0] + x, p[1] + y, p[2]] }); t.add(new T.BoxGeometry(0.03, 0.007, 0.01), pale, { p: [p[0] + 0.004, p[1], p[2] + 0.003] }); }
    for (const e of [-1, 1]) t.sheet(24, 16, (u, w) => { const s = (u - 0.5) * 2, a = e * lerp(0.62, 2.75, u), y1 = lerp(0.4, 0.3, ss(0, 0.45, u)) - 0.03 * Math.max(0, 1 - Math.abs(u - 0.42) / 0.2), y = lerp(0.505, y1, w), R = lerp(0.182, 0.225, w) + 0.012 * Math.abs(Math.sin(a)); void s; return [Math.sin(a) * R, y, Math.cos(a) * R]; }, (u, w) => (w > 0.9 || u < 0.06 || u > 0.97 ? gold : Math.hypot((u - 0.36) * 3.4, (w - 0.62) * 1.5) < 0.2 && (Math.abs(u - 0.36) < 0.022 || Math.abs(Math.hypot((u - 0.36) * 3.4, (w - 0.7) * 1.5) - 0.13) < 0.035) ? gold : mul(navy, 0.95 + 0.06 * noise(u * 90, w * 60))), { px: [160, 100], sk: true });
    A.cuff(t, 0.82, 0.97, 0.071, 0.064, (u, w) => (w < 0.08 || w > 0.92 ? mul(white, 0.86) : white));
  }, 'minjae'); A.steady(out.x_fortune, trim, bones);
  await pants('y_fortune', name, 0, '', 'seungjun', wool(navy), (x, y, z) => { const k = 1 - 0.46 * ss(0.31, 0.24, y), c = Math.sign(x) * 0.112; return [c + (x - c) * k, y - 0.035 * ss(0.33, 0.24, y), (z + 0.02) * k - 0.02]; });
  await shoes('z_fortune', name, 0, '', 'minseo', (q) => (q.y < 0.022 ? deep : Math.abs(q.y - 0.029) < 0.006 ? gold : q.z > 0.085 && q.y < 0.062 ? gold : mul(navy, 0.96 + 0.05 * noise(q.x * 90, q.z * 90 + q.y * 60))), (t, at) => {
    A.greaves(t, at, 0.098, 0.262, 0, 0.084, 0.096, (u, w) => mul(navy, 0.98 - 0.06 * w), [96, 64]);
    for (const e of [-1, 1]) t.sheet(44, 10, (u, w) => { const a = u * TAU - Math.PI, pt = 0.03 * Math.max(0, 1 - Math.abs(Math.abs(a) - 0.55) / 0.5), y = lerp(0.268, 0.206 - pt, w), r = lerp(0.098, 0.122, w) + 0.006 * Math.sin(Math.PI * w); return [e * at[0] + Math.sin(a) * r, y, at[1] + 0.004 + Math.cos(a) * r * 1.03]; }, (u, w) => { const a = Math.abs(((u * TAU - Math.PI) + Math.PI) % TAU - Math.PI); return w > 0.84 || w < 0.09 ? gold : Math.abs(w - 0.5 - 0.13 * Math.sin(a * 6)) < 0.05 ? gold : navy; }, { ring: true, px: [220, 60] });
  }, 0.98);
  // Hair.
  const coral = [224, 92, 56], own = K.dyed(people.gangjae.filter((p) => p.kind === 'hair'), { of: 40, to: coral, pow: 0.36 }), bare = people.gangjae.filter((p) => p.kind === 'head'), H = hairdo(K, A, own, bare, coral, hex('#c23f2a')), { c, on, curve } = H;
  H.fringe([0.45, 0.86], [[-1.4, -0.16, 0.064, 0.014], [-1.08, 0, 0.07, 0.02], [-0.76, 0.06, 0.07, 0.028], [-0.42, 0.14, 0.062, 0.032], [0.95, 0.08, 0.055, 0.02], [1.28, -0.12, 0.062, 0.014]], { y: 0.3 }); H.waves({ low: 0.36, curl: 1.45, tipOut: 0.085, wide: 0.42, r: 1.05 });
  for (const e of [-1, 1]) H.lock(curve(36, (t) => { const y = lerp(1.25, 0.58, t); return [e * (0.33 + 0.03 * Math.sin(y * 17 + 0.5) + 0.05 * t * t), y, 0.085 + 0.02 * t + 0.022 * Math.cos(y * 17)]; }), 0.05, 3, { flat: 0.5 });
  const locks = H.piece();
  // The hat: a low crown and a brim turned up on three sides, highest over the brow. It sits a little to one side.
  const h = new Trim(), tilt = new T.Matrix4().makeTranslation(...c).multiply(new T.Matrix4().makeRotationFromEuler(new T.Euler(-0.03, 0, 0.075))).multiply(new T.Matrix4().makeTranslation(-c[0], -c[1], -c[2])), sit = (p) => new T.Vector3(...p).applyMatrix4(tilt).toArray(), e0 = 0.5, foot = (a) => { let r = 0; for (let k = -4; k <= 4; k++) r += Math.hypot(...on(a + k * 0.16, e0).map((v, i) => (i === 1 ? 0 : v - c[i]))) / 9; return r + 0.024; }, near = (a, m, w) => Math.exp(-(((Math.atan2(Math.sin(a - m), Math.cos(a - m))) / w) ** 2));
  const y0 = c[1] + Math.sin(e0) * 0.41, corner = (a) => near(a, 1.35, 0.42) + near(a, -1.35, 0.42), rise = (a) => 0.15 + 0.13 * near(a, 0, 0.75) + 0.045 * near(a, 0, 0.17) + 0.03 * near(a, Math.PI, 0.9) - 0.055 * corner(a), wideOut = (a) => 0.035 + 0.1 * corner(a) + 0.02 * near(a, 0, 0.5), brim = (a, w, o = 0) => { const r = foot(a) + wideOut(a) * Math.pow(w, 0.8) + o + 0.02 * Math.sin(Math.PI * w), y = y0 - 0.012 + rise(a) * Math.pow(w, 1.25); return sit([Math.sin(a) * r, y, c[2] + Math.cos(a) * r]); };
  h.sheet(72, 16, (u, w) => { const a = u * TAU, e = lerp(e0 - 0.03, Math.PI / 2, w), r = Math.max(foot(a) / Math.cos(e0) * (1 - 0.06 * w), H.rad(a, e) + 0.052); return sit([c[0] + Math.cos(e) * Math.sin(a) * r, c[1] + Math.sin(e) * r, c[2] + Math.cos(e) * Math.cos(a) * r]); }, () => deep, { ring: true, px: [16, 16] });
  const felt = (u, w) => { const a = (u - 0.5) * TAU, s = Math.sin(a * 22), x = a * 2.2, y = w - 0.2; if (w > 0.955) return gold; if (Math.abs(w - 0.83 - 0.02 * s) < 0.022) return gold; if (Math.abs(w - 0.13 - 0.03 * s) < 0.026) return gold; if (Math.abs(a) < 0.5) { if (Math.abs(x) < 0.03 && y > 0.05 && y < 0.55) return gold; for (const [m, r] of [[0.16, 0.24], [0.29, 0.18], [0.41, 0.11]]) if (Math.abs(y - m - 0.12 * Math.abs(x) / r + 0.03) < 0.028 && Math.abs(x) < r) return gold; } return mul(navy, 0.97 + 0.06 * noise(u * 300, w * 70)); };
  h.sheet(160, 16, (u, w) => brim((u - 0.5) * TAU, w), felt, { ring: true, px: [1010, 330] }); h.sheet(120, 10, (u, w) => brim((u - 0.5) * TAU, w, -0.014), () => deep, { ring: true, px: [16, 16] });
  h.add(sweep(Array.from({ length: 161 }, (_, i) => brim((i / 160) * TAU, 1, -0.006)), 0.0095, { n: 7 }), gold);
  for (const e of [-1, 1]) { h.add(new T.SphereGeometry(0.0085, 10, 8), pale, { p: [e * 0.352, 0.958, 0.045] }); h.add(new T.SphereGeometry(1, 12, 10).scale(0.012, 0.024, 0.01), hex('#dfe5ee'), { p: [e * 0.354, 0.925, 0.047] }); }
  const hat = h.piece('hat', own.map((p) => ({ ...p, kind: 'hat' })), bones);
  const face = smirk(K, K.brows(K.skin(bare, FIT.skin, [hex('#0d4f5c'), hex('#56d3cf')]), [158, 66, 40]));
  // The coin, between finger and thumb. Grip at [-0.405, 0.505, 0.09].
  const k = new Trim(), at = [-0.405, 0.578, 0.1]; k.add(new T.CylinderGeometry(0.046, 0.046, 0.011, 30).rotateX(Math.PI / 2), gold, { p: at }); k.add(new T.TorusGeometry(0.043, 0.005, 8, 32), pale, { p: [at[0], at[1], at[2] + 0.005] }); for (let i = 0; i < 6; i++) k.add(new T.BoxGeometry(0.007, 0.036, 0.004).rotateZ((i / 6) * Math.PI), pale, { p: [at[0], at[1], at[2] + 0.0065] });
  const coin = k.piece('hang', out.x_fortune.filter((p) => p.kind === 'arms').map((p) => ({ ...p, kind: 'hang' })), bones); void wine; void joints; void mix;
  return [own, locks, hat, face, out.x_fortune, out.y_fortune, out.z_fortune, coin];
};
