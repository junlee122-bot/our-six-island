// 포롱 (draft, the name may change): looks after whoever feels poorly. Night-blue hair in long loose waves, an ivory robe that hangs to the shins, an
// apricot shawl pinned with an amber drop, a band of dried flowers at the waist. A stoppered jar of herbs that glows like a small sun comes up in greeting.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { hairdo } from '../hair.mjs'; import { smirk, clear, forehead } from '../paint.mjs'; import { FIT } from '../../looks.mjs'; import { intoSkirt } from '../../clothes/workshop.mjs';
export const name = '포롱';
export default async (K) => {
  const { TAU, people, sweat, top, shoes, bottom, under, band, strap, mul, mix, hex, noise, out, lerp, ss, clamp, Trim, bones, sweep } = K, A = armour(K);
  const ivory = hex('#f3ead8'), shade = hex('#dccfb4'), apricot = hex('#e2a988'), rust = hex('#c07f62'), amber = hex('#e6a13e'), brass = hex('#c99a4c'), ink = hex('#3c4a6e'), leaf = hex('#8fa37a'), cork = hex('#b98a5c');
  const weft = (c, u, w) => mul(c, 0.965 + 0.045 * noise(u * 150, w * 150));
  const base = intoSkirt(sweat()); for (const p of base) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = Math.abs(p.pos[i]) < 0.24 ? 1 - 0.16 * ss(0.68, 0.56, y) : 1; p.pos[i] *= k; p.pos[i + 2] *= k; }
  let trim = null; await top('x_porong', name, 0, '', base, (q) => weft(ivory, q.u, q.v), (t, S) => { trim = t;
    A.close(t, () => { band(t, S, ink, { y: [0.512, 0.572], o: 0.016, h: 0.013, paint: (u, w) => (Math.min(w, 1 - w) < 0.1 ? brass : weft(ink, u, w)), px: [260, 40] });
      // The shawl: round the shoulders, crossing low in front, its edge in soft points.
      t.sheet(120, 18, (u, w) => { const a = (u - 0.5) * TAU, f = Math.abs(a), y1 = lerp(0.6, 0.665, ss(0, 1.4, f)) - 0.05 * ss(2.2, 3.1, f) + 0.012 * Math.abs(Math.sin(a * 7)); return S.P(a, lerp(Math.min(S.top(a), 0.838) + 0.004, y1, w), 0.02 + 0.026 * Math.sin(Math.PI * 0.5 * w) + 0.004 * Math.sin(a * 9) * w); }, (u, w) => (w > 0.93 ? rust : Math.abs(w - 0.84) < 0.018 ? ivory : weft(apricot, u * 2, w)), { ring: true, px: [700, 110] }); });
    const p = S.P(0, 0.742, 0.06); t.add(new T.SphereGeometry(1, 18, 12), brass, { p, s: [0.026, 0.026, 0.01] }); t.add(new T.SphereGeometry(1, 16, 12), amber, { p: [p[0], p[1], p[2] + 0.007], s: [0.018, 0.018, 0.012] }); t.add(new T.SphereGeometry(1, 14, 10), amber, { p: [p[0], p[1] - 0.042, p[2] + 0.004], s: [0.0095, 0.014, 0.0085] });
    A.cloth(t, 0.72, 0.97, 0.076, 0.094, (u, w) => (w > 0.9 ? brass : w > 0.82 ? ink : weft(ivory, u, w)));
  }, 'minjae'); A.steady(out.x_porong, trim, bones);
  const t = new Trim(), fall = (a, y, o) => { const r = lerp(0.15, 0.236, Math.pow(ss(0.56, 0.14, y), 0.9)) + 0.012 * Math.abs(Math.sin(a)) + o; return [Math.sin(a) * r, y, Math.cos(a) * r]; };
  t.sheet(170, 26, (u, w) => { const a = (u - 0.5) * TAU; return fall(a, lerp(0.552, 0.135, w), 0.004 + 0.008 * Math.sin(a * 11) * ss(0.1, 1, w)); }, (u, w) => (w > 0.965 ? brass : w > 0.9 ? ink : Math.abs(w - 0.87) < 0.008 ? apricot : mul(ivory, 0.94 + 0.06 * Math.sin(u * TAU * 11 + 0.5))), { ring: true, px: [860, 190], sk: true });
  { const n = t.pos.length / 3; for (let i = 0; i < 9; i++) { const a = lerp(0.35, 1.25, i / 8), y = 0.53 - 0.035 * Math.sin(i * 2.1) - 0.05 * (i % 3) / 2, p = fall(a, y, 0.036), look = [Math.sin(a), 0.1, Math.cos(a)]; t.add(new T.SphereGeometry(1, 10, 8), pick([amber, ivory, leaf, rust], i), { p, s: [0.013, 0.013, 0.008], look }); t.add(new T.CapsuleGeometry(0.003, 0.05, 3, 6), leaf, { p: [p[0], p[1] - 0.035, p[2]], look }); } for (let i = n; i < t.pos.length / 3; i++) t.skirt.push(i); }
  under(t, 0.28, 0.17, shade); bottom('y_porong', name, 0, '', [], t, true);
  await shoes('z_porong', name, 0, '', 'minseo', (q) => (q.y < 0.02 ? hex('#4a4038') : mul(ink, 0.95 + 0.06 * noise(q.x * 80, q.z * 80))), (t, at) => strap(t, brass, amber, at), 0.92, true);
  // Hair: a soft parted fringe, a long fall of waves behind.
  const night = [74, 88, 132], own = K.dyed(people.dowon.filter((p) => p.kind === 'hair'), { of: 104, to: night, pow: 0.85 }), bare = people.dowon.filter((p) => p.kind === 'head'), H = hairdo(K, A, own, bare, night, hex('#7d8fc0')), { on, curve } = H;
  H.wisps({ part: 0.0, y: 0.3, tufts: [[-1.02, -0.42, 0.06, -0.05], [-0.82, -0.2, 0.078, -0.07], [-0.58, -0.08, 0.08, -0.09], [-0.34, -0.02, 0.066, -0.08], [-0.46, -0.13, 0.03, -0.05], [1.02, -0.42, 0.06, 0.05], [0.82, -0.2, 0.078, 0.07], [0.58, -0.08, 0.08, 0.09], [0.34, -0.02, 0.066, 0.08], [0.14, -0.1, 0.034, 0.04]] });
  H.waves({ low: 0.36, curl: 0.9, tipOut: 0.05, wide: 0.37, W0: 1.36, n: 19, r: 1.0 });
  for (const e of [-1, 1]) H.lock(H.ease(curve(50, (t) => { const v = Math.min(1, t / 0.45), q = on(e * lerp(0.2, 1.02, Math.pow(v, 0.8)), lerp(1.2, -0.15, Math.pow(v, 1.15)), 0.02), y = t < 0.45 ? q[1] : lerp(on(e, -0.15)[1], 0.56, (t - 0.45) / 0.55), m = ss(0.34, 0.54, t); return [lerp(q[0], e * (0.31 + 0.02 * Math.sin(t * 11)), m), y, lerp(q[2], 0.16 + 0.03 * Math.sin(t * 8), m)]; }), 4), 0.05, e + 3, { up: 0.35, down: 0.5, flat: 0.45, y: 0.6 });
  const locks = H.piece(), h = new Trim(); { const g = on(-1.05, 0.28, 0.045), n = [-0.85, 0.3, 0.5]; for (let i = 0; i < 5; i++) { const a = (i / 5) * TAU + 0.3; h.add(new T.SphereGeometry(1, 12, 8).scale(0.028, 0.016, 0.006).translate(0.026, 0, 0).rotateZ(a), ivory, { p: g, look: n }); } h.add(new T.SphereGeometry(0.014, 12, 8), amber, { p: g.map((v, k) => v + n[k] * 0.012) }); for (const [x, y] of [[0.0, -0.05], [-0.01, -0.082]]) h.add(new T.SphereGeometry(0.0095, 10, 8), brass, { p: [g[0] + x, g[1] + y, g[2] + 0.004] }); }
  const flower = h.piece('hat', own.map((p) => ({ ...p, kind: 'hat' })), bones);
  const face = smirk(K, K.brows(K.skin(clear(K, bare), FIT.skin, [hex('#6a3c14'), hex('#f0b45a')]), [70, 80, 118]), { tilt: 0.0, wide: 0.034 });
  // The jar.
  const b = new Trim(), at = [-0.41, 0.44, 0.12]; b.sheet(30, 24, (u, w) => { const a = u * TAU, r = w < 0.72 ? 0.052 * Math.pow(Math.sin(Math.PI * clamp(0.16 + w * 0.75)), 0.35) : lerp(0.043, 0.024, ss(0.72, 0.86, w)); return [at[0] + Math.sin(a) * r, at[1] - 0.06 + 0.13 * w, at[2] + Math.cos(a) * r]; }, (u, w) => (w > 0.7 ? hex('#dfe9df') : mix(hex('#ffd27a'), hex('#f7a24a'), Math.abs(Math.sin(u * TAU * 2 + w * 5)) * 0.7)), { ring: true, px: [100, 70] }); b.add(new T.CylinderGeometry(0.022, 0.019, 0.03, 16), cork, { p: [at[0], at[1] + 0.08, at[2]] }); b.add(new T.TorusGeometry(0.029, 0.004, 7, 22).rotateX(Math.PI / 2), ink, { p: [at[0], at[1] + 0.052, at[2]] }); b.add(sweep(Array.from({ length: 15 }, (_, i) => { const a = lerp(-1.5, 1.5, i / 14); return [at[0] + Math.sin(a) * 0.028, at[1] + 0.054 + 0.05 * Math.cos(a), at[2]]; }), 0.0035, { n: 6 }), ink);
  const jar = b.piece('hang', out.x_porong.filter((p) => p.kind === 'arms').map((p) => ({ ...p, kind: 'hang' })), bones);
  return [own, locks, flower, face, forehead(K, face), out.x_porong, out.y_porong, out.z_porong, jar];
};
const pick = (l, i) => l[i % l.length];
