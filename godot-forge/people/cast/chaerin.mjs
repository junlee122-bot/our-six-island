// 채린: the ninth friend. Cocoa waves past the shoulder under a fringe that falls open, a plait from each temple, one held by a ripe tomato with its green star, a cream blouse with
// full sleeves under a tomato-red pinafore, a small tomato stitched on its pocket. Built here until her picture is drawn.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { smirk, spark } from '../paint.mjs'; import { intoSkirt } from '../../clothes/workshop.mjs'; import { bare as whole } from '../../salon/bare.mjs'; import { salon } from '../../salon/tools.mjs';
export const name = '채린';
/** A tomato: five soft lobes, a star of leaves, a stem. */
export const tomato = (t, K, p, s, look = [0, 0, 1], skirt = false) => { const { mul, hex, lerp, sweep } = K, red = hex('#d2452f'), leaf = hex('#6f9a4c'), n0 = t.pos.length / 3;
  const l = Math.hypot(...look), f = look.map((v) => v / l), up = Math.abs(f[1]) > 0.9 ? [0, 0, -1] : [0, 1, 0], r = [up[1] * f[2] - up[2] * f[1], up[2] * f[0] - up[0] * f[2], up[0] * f[1] - up[1] * f[0]], rl = Math.hypot(...r), R = r.map((v) => v / rl), U = [f[1] * R[2] - f[2] * R[1], f[2] * R[0] - f[0] * R[2], f[0] * R[1] - f[1] * R[0]], tip = 0.62, at = (x, y0, z0) => { const y = y0 * Math.cos(tip) - z0 * Math.sin(tip), z = y0 * Math.sin(tip) + z0 * Math.cos(tip); return [0, 1, 2].map((k) => p[k] + s * (x * R[k] + y * U[k] + z * f[k])); };
  t.sheet(44, 26, (u, w) => { const a = u * Math.PI * 2, v = lerp(-1.5, 1.5, w), q = (1 + 0.055 * Math.cos(a * 5) * Math.cos(v)) * Math.cos(v), dip = 0.2 * Math.exp(-(((1.5 - v) / 0.42) ** 2)); return at(Math.sin(a) * q, Math.sin(v) * 0.82 - dip, Math.cos(a) * q); }, (u, w) => mul(red, 0.9 + 0.16 * Math.exp(-(((w - 0.68) / 0.16) ** 2)) * (0.5 + 0.5 * Math.cos((u - 0.12) * Math.PI * 2)) + 0.03 * Math.cos(u * Math.PI * 10)), { ring: true, px: [120, 80] });
  for (let i = 0; i < 5; i++) { const a = (i / 5) * Math.PI * 2 + 0.3; t.sheet(5, 9, (u, w) => { const e = (u - 0.5) * 0.62 * Math.sin(Math.PI * Math.min(1, w * 0.9 + 0.12)), d = 0.05 + w * 0.86; return at(Math.sin(a) * d + Math.cos(a) * e, 0.73 - 0.4 * w * w + 0.05 * Math.sin(w * 4) , Math.cos(a) * d - Math.sin(a) * e); }, (u) => mul(leaf, 0.88 + 0.2 * Math.abs(u - 0.5)), { px: [16, 24] }); }
  t.add(sweep([at(0, 0.6, 0), at(0.03, 0.86, 0), at(0.12, 1.04, 0.04)], 0.085 * s, { n: 7 }), mul(leaf, 0.82)); if (skirt) for (let i = n0; i < t.pos.length / 3; i++) t.skirt.push(i); };
export default async (K) => {
  const { TAU, people, sweat, top, shoes, bottom, under, band, bow, strap, mul, hex, noise, out, lerp, ss, clamp, Trim, bones } = K, A = armour(K);
  const cream = hex('#fbf5e9'), milk = hex('#eee3cf'), red = hex('#c4513f'), deep = hex('#a13f33'), leaf = hex('#6f9a5c'), pearl = hex('#fffaf0'), cocoa = hex('#6a4334');
  const weft = (c, u, w) => mul(c, 0.965 + 0.045 * noise(u * 150, w * 150));
  const base = intoSkirt(sweat()); for (const p of base) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = Math.abs(p.pos[i]) < 0.24 ? 1 - 0.17 * ss(0.68, 0.56, y) : 1; p.pos[i] *= k; p.pos[i + 2] *= k; }
  let trim = null; await top('x_chaerin', name, 0, '', base, (q) => weft(cream, q.u, q.v), (t, S) => { trim = t;
    A.close(t, () => {
      // The bib and its two straps, crossing at the back.
      t.sheet(40, 24, (u, w) => { const s = (u - 0.5) * 2, a = s * lerp(0.5, 0.74, w); return S.P(a, lerp(0.762 - 0.012 * s * s, 0.55, w), 0.017 + 0.004 * Math.sin(Math.PI * u)); }, (u, w) => (Math.min(u, 1 - u) < 0.035 || w < 0.045 ? deep : weft(red, u, w)), { px: [220, 150] });
      for (const e of [-1, 1]) t.sheet(8, 60, (u, w) => { const k = u - 0.5, a = e * lerp(0.4, Math.PI + 0.3, w), over = Math.pow(Math.sin(Math.PI * Math.min(1, w / 0.86)), 0.55) * (w < 0.86 ? 1 : 0), y = lerp(lerp(0.755, 0.56, ss(0.35, 1, w)), S.top(a) - 0.03, over), back = ss(0.55, 0.8, w); return S.P(a + k * lerp(0.13, 0.1, back) * (w < 0.3 ? 1 : lerp(0.3, 1, back)) * (back ? e : 1), y + k * lerp(0.03, 0.045, back), lerp(0.02, 0.008, ss(0.55, 0.9, over)) + 0.004 * Math.sin(Math.PI * u)); }, (u) => (Math.min(u, 1 - u) < 0.12 ? deep : red), { px: [24, 160] });
      for (const e of [-1, 1]) { const p = S.P(e * 0.39, 0.742, 0.032); t.add(new T.SphereGeometry(1, 16, 10), pearl, { p, s: [0.016, 0.016, 0.007] }); }
      // Round collar in two halves, a thin leaf-green ribbon under it.
      for (const e of [-1, 1]) t.sheet(26, 10, (u, w) => { const a = e * lerp(0.05, 2.9, u), r = lerp(0.0, 0.07 * Math.pow(Math.sin(Math.PI * clamp(0.08 + u * 0.92)), 0.35), w); return S.P(a, S.top(a) + 0.01 - r, 0.02 + 0.016 * Math.sin(Math.PI * 0.6 * w)); }, (u, w) => (w > 0.86 ? milk : pearl), { px: [90, 40] });
      band(t, S, red, { y: [0.515, 0.57], o: 0.016, h: 0.013, paint: (u, w) => (Math.min(w, 1 - w) < 0.1 ? deep : weft(red, u, w)), px: [260, 40] });
    }); bow(t, S.P(0, 0.79, 0.05), [0, 0.1, 1], 0.042, leaf, { tails: 1.35, knot: mul(leaf, 0.86) });
    A.cloth(t, 0.42, 0.72, 0.098, 0.066, (u, w) => (w > 0.88 ? milk : weft(cream, u, w)));
  }, 'minjae'); A.steady(out.x_chaerin, trim, bones);
  const t = new Trim(), fall = (a, y, o) => { const r = lerp(0.15, 0.25, Math.pow(ss(0.56, 0.24, y), 0.8)) + 0.012 * Math.abs(Math.sin(a)) + o; return [Math.sin(a) * r, y, Math.cos(a) * r]; };
  t.sheet(170, 24, (u, w) => { const a = (u - 0.5) * TAU; return fall(a, lerp(0.552, 0.245, w), 0.004 + 0.011 * Math.sin(a * 12) * ss(0.1, 1, w)); }, (u, w) => (w > 0.965 ? deep : Math.abs(w - 0.9) < 0.012 ? cream : mul(red, 0.93 + 0.07 * Math.sin(u * TAU * 12 + 0.5))), { ring: true, px: [860, 150], sk: true });
  // One pocket, one tomato.
  t.sheet(22, 14, (u, w) => { const a = lerp(0.36, 0.9, u), s = Math.abs(u - 0.5) * 2; return fall(a, lerp(0.45, 0.335 + 0.03 * s ** 3, w), 0.026); }, (u, w) => (Math.min(u, 1 - u) < 0.06 || w > 0.93 || w < 0.1 ? milk : weft(cream, u, w)), { px: [110, 80], sk: true });
  { const a = 0.63, p = fall(a, 0.392, 0.036); tomato(t, K, p, 0.024, [Math.sin(a), 0.1, Math.cos(a)], true); }
  under(t, 0.34, 0.19, milk); bottom('y_chaerin', name, 0, '', [], t, true);
  await shoes('z_chaerin', name, 0, '', 'minseo', (q) => (q.y < 0.02 ? cocoa : mul(deep, 0.98 + 0.06 * noise(q.x * 80, q.z * 80))), (t, at) => strap(t, mul(deep, 0.85), pearl, at), 0.92, true);
  // Hair: a fringe that falls open over the brows, a plait from each temple meeting behind, heavy soft waves below.
  const nut = [128, 80, 60], B = salon(K).start('minseo', { slim: 0.08 }), { on } = B;
  for (const e of [-1, 1]) B.plait((t) => on(e * lerp(0.82, Math.PI + 0.02, t), lerp(0.66, 0.2, Math.pow(t, 0.8)) + 0.05 * Math.sin(Math.PI * t), lerp(-0.045, 0.03, Math.min(1, t * 5))), 0.034, { turns: 6 });
  for (const q of B.own) for (let i = 0; i < q.pos.length; i += 3) { const y = q.pos[i + 1]; if (y < 0.92 && q.pos[i + 2] < 0.12) { const k = 1 - 0.2 * ss(0.95, 0.8, y); q.pos[i + 1] = 0.92 - (0.92 - y) * 0.5; q.pos[i] *= k; q.pos[i + 2] *= k; } } // the straight hair under the waves ends above theirs
  B.waves({ low: 0.45, curl: 1.3, tipOut: 0.05, wide: 0.385, W0: 1.5, n: 19, r: 1.02 }); B.cheeks({ low: 0.7, r: 0.034, x: 0.335, curl: 0.026, end: 0.5 });
  K.bow(B.tie, on(Math.PI, 0.2, 0.07), [0, 0.1, -1], 0.06, [244, 234, 214], { tails: -1 });
  const hair = K.dyed((B.out ??= B.done()).filter((q) => q.kind === 'hair'), { of: 181, to: nut, pow: 1.25 });
  const h = new Trim(); tomato(h, K, on(0.8, 0.56, 0.075), 0.062, [0.66, 0.42, 0.62]); tomato(h, K, on(1.06, 0.42, 0.07), 0.04, [0.82, 0.3, 0.46]);
  const pin = h.piece('hair', people.dowon.filter((q) => q.kind === 'hair'), bones), head = whole(K, 'dowon');
  const brows = head.filter((q) => q.kind === 'brow').map((q) => { const o = K.copy(q); for (let i = 0; i < o.tex.length; i++) o.tex[i] = [104, 66, 50][i % 3]; return { ...o, kind: 'head' }; });
  const face = smirk(K, spark(K, head.filter((q) => q.kind === 'head'), [[-0.16, 1.009], [0.1645, 1.0155]]), { tilt: 0.003, wide: 0.036 });
  return [hair, B.out.filter((q) => q.kind === 'tie').map((q) => ({ ...q, kind: 'hair' })), pin, face, brows, out.x_chaerin, out.y_chaerin, out.z_chaerin];
};
