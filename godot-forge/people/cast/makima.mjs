// 마키마: keeps the clothes shop; 그웬 sews, she sells. From the old picture: rose-red hair, a fringe cut nearly straight, a
// long thin lock beside each cheek, one thick plait; amber eyes, an ivory shirt, a black tie, dark green trousers, brown shoes.
// New here: a waistcoat, black gloves and a tape measure round her neck. A coat on a hanger comes up when she greets somebody.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { hairdo } from '../hair.mjs'; import { smirk, clear, forehead } from '../paint.mjs'; import { FIT } from '../../looks.mjs';
export const name = '마키마';
export default async (K) => {
  const { TAU, people, sweat, top, pants, shoes, collar, button, mul, mix, hex, noise, out, lerp, ss, clamp, Trim, bones, sweep, copy } = K, A = armour(K);
  const ivory = hex('#f4eee0'), shade = hex('#ddd3bf'), green = hex('#46544e'), deep = hex('#343f3b'), coal = hex('#2c2a2e'), gold = hex('#cfa04a'), tape = hex('#efcf72'), brown = hex('#8d5a37'), sole = hex('#4a2f20'), glove = hex('#38353c');
  const base = sweat(); for (const p of base) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = Math.abs(p.pos[i]) < 0.24 ? 1 - 0.18 * ss(0.69, 0.57, y) * ss(0.42, 0.52, y) : 0.95; p.pos[i] *= k; p.pos[i + 2] *= k; }
  const open = (y) => (y > 0.672 ? 0.02 + 0.5 * Math.pow((y - 0.672) / 0.13, 0.85) : 0.02);
  let trim = null; await top('x_makima', name, 0, '', base, (q) => (q.part !== 'arm' && q.y < 0.57 ? deep : mul(ivory, 0.965 + 0.04 * noise(q.u * 90, q.v * 90))), (t, S) => { trim = t;
    A.close(t, () => {
      // Waistcoat: dark green, cut to the waist, a lighter edge.
      t.sheet(110, 24, (u, w) => { const y0 = lerp(0.8, 0.52, w), lim = open(y0), a = lerp(lim, TAU - lim, u), f = Math.abs(Math.atan2(Math.sin(a), Math.cos(a))), y = lerp(0.8 - 0.05 * Math.exp(-(((f - 1.55) / 0.42) ** 2)), 0.522 - 0.03 * Math.exp(-(((f - 0.24) / 0.2) ** 2)), w); return S.P(a, y, 0.012 + 0.005 * Math.pow(Math.sin(Math.PI * clamp(w, 0.001, 0.999)), 0.3)); }, (u, w) => (Math.min(u, 1 - u) < 0.01 || w > 0.97 || w < 0.025 ? deep : mul(green, 0.96 + 0.06 * noise(u * 200, w * 150))), { px: [620, 180] });
      for (const y of [0.638, 0.594, 0.55]) button(t, S, 0, y, 0.0105, gold, 0.02);
      // Shirt collar, a narrow black tie tucked away under the waistcoat.
      collar(t, S, ivory, (d) => (d < 60 ? 0.06 - d * 0.0003 : 0.036), { gap: 9, stand: 0.014, o: 0.014 });
      t.sheet(10, 18, (u, w) => { const y = lerp(0.775, 0.655, w), k = lerp(0.1, 0.16, w), q = S.P((u - 0.5) * k * 1.4, y, 0.014); q[2] += 0.007 * Math.sin(Math.PI * u); return q; }, (u) => mul(coal, 1 + 0.18 * Math.sin(Math.PI * u)), { px: [30, 70] }); t.add(new T.SphereGeometry(1, 14, 10).scale(0.021, 0.018, 0.015), mul(coal, 1.15), { p: S.P(0, 0.776, 0.025) });
      // The tape measure: round the neck, both ends down the front, a brass tip on each.
      const run = (w) => { const e = w < 0.5 ? -1 : 1, v = Math.abs(w - 0.5) * 2; if (v < 0.42) { const a = Math.PI - e * (v / 0.42) * (Math.PI - 0.72); return [a, 0.832]; } const d = (v - 0.42) / 0.58; return [e * lerp(0.72, 0.58, ss(0, 0.5, d)), lerp(0.832, e < 0 ? 0.6 : 0.565, d)]; };
      t.sheet(90, 5, (u, w) => { const [a, y] = run(u), v = Math.abs(u - 0.5) * 2, side = (w - 0.5) * 0.036, flat = ss(0.34, 0.5, v), q = S.P(a + side * flat * 6.2, Math.min(y, S.top(a) + 0.02) + side * (1 - flat), lerp(0.05, 0.03, ss(0.4, 0.62, v))); return q; }, (u, w) => (Math.min(u, 1 - u) < 0.012 ? gold : ((u * 70) % 1) < 0.12 && w < (Math.floor(u * 70) % 5 ? 0.35 : 0.7) ? coal : tape), { px: [900, 24] });
    });
    A.cloth(t, 0.84, 0.96, 0.064, 0.062, (u, w) => (w < 0.1 || w > 0.9 ? shade : ivory)); A.cloth(t, 0.95, 1.03, 0.054, 0.056, (u, w) => (w > 0.8 ? mul(glove, 1.3) : glove));
  }, 'minjae'); A.steady(out.x_makima, trim, bones);
  out.x_makima = out.x_makima.map((p) => { if (p.kind !== 'arms') return p; const o = copy(p); for (let q = 0; q < o.tex.length; q += 3) { const l = (p.tex[q] * 0.3 + p.tex[q + 1] * 0.6 + p.tex[q + 2] * 0.1) / 200; for (let k = 0; k < 3; k++) o.tex[q + k] = Math.min(255, glove[k] * l); } o.tone = FIT.skin; return o; }); // gloves: the game would tint them back to skin otherwise
  await pants('y_makima', name, 0, '', 'seungjun', (q) => (q.y > 0.455 ? deep : mul(green, 0.86 + 0.05 * noise(q.u * 200, q.v * 200))), (x, y, z) => { const c = Math.sign(x) * 0.11, k = 1 - 0.18 * ss(0.4, 0.12, y); return [c + (x - c) * k, y, (z + 0.02) * k - 0.02]; });
  await shoes('z_makima', name, 0, '', 'minseo', (q) => (q.y < 0.022 ? sole : mul(brown, 0.97 + 0.05 * noise(q.x * 80, q.z * 80))), (t, at) => { for (const e of [-1, 1]) for (const [y, z] of [[0.092, 0.075], [0.106, 0.052]]) t.add(new T.CapsuleGeometry(0.0045, 0.03, 4, 8).rotateZ(Math.PI / 2), sole, { p: [e * at[0], y, at[1] + z + 0.012] }); }, 0.92, true);
  // Hair: drawn in at the nape, then one thick plait brought forward over her left shoulder.
  const rose = [202, 96, 92], own = K.dyed(people.dowon.filter((p) => p.kind === 'hair'), { of: 104, to: rose, pow: 0.9 }), bare = people.dowon.filter((p) => p.kind === 'head');
  for (const p of own) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = ss(0.16, 0.02, p.pos[i + 2]) * ss(1.12, 1.0, y), n = 1 - 0.34 * k * ss(1.06, 0.86, y); p.pos[i + 1] = lerp(y, 1.0 - (1.0 - y) * 0.82, k * ss(1.0, 0.95, y)); p.pos[i] *= n; p.pos[i + 2] = (p.pos[i + 2] + 0.02) * n - 0.02; }
  const H = hairdo(K, A, own, bare, rose, hex('#9c3a44')), { c, on, curve } = H;
  H.wisps({ part: 0.1, y: 0.35, tufts: [[-0.98, -0.34, 0.056, -0.05], [-0.76, -0.17, 0.076, -0.06], [-0.52, -0.12, 0.078, -0.07], [-0.28, -0.09, 0.07, -0.05], [-0.4, -0.14, 0.032, -0.03], [0.96, -0.34, 0.056, 0.05], [0.74, -0.18, 0.076, 0.06], [0.5, -0.13, 0.078, 0.07], [0.25, -0.1, 0.07, 0.05], [0.0, -0.13, 0.052, 0.03], [0.38, -0.15, 0.032, 0.03]] });
  // Beside the face: one long thin lock each side, down to the collarbone, coming to a point.
  for (const e of [-1, 1]) { H.lock(H.ease(curve(50, (t) => { const v = Math.min(1, t / 0.5), q = on(e * lerp(0.2, 0.98, Math.pow(v, 0.8)), lerp(1.2, -0.15, Math.pow(v, 1.15)), 0.024), y = t < 0.5 ? q[1] : lerp(on(e, -0.15)[1], 0.66, (t - 0.5) / 0.5), m = ss(0.36, 0.56, t); return [lerp(q[0], e * (0.318 + 0.014 * Math.sin(Math.PI * t) - 0.06 * ss(0.7, 1, t)), m), y, lerp(q[2], 0.165 + 0.05 * ss(0.5, 1, t), m)]; }), 4), 0.05, 0, { up: 0.4, down: 0.5, flat: 0.4, y: 0.6 }); }
  const spine = new T.CatmullRomCurve3([[0.06, 1.0, -0.17], [0.17, 0.915, -0.262], [0.315, 0.865, -0.13], [0.345, 0.79, 0.06], [0.3, 0.69, 0.185], [0.265, 0.57, 0.225], [0.255, 0.47, 0.22]].map((p) => new T.Vector3(...p))), at = (t) => spine.getPointAt(clamp(t, 0, 1)).toArray();
  H.plait(at, 0.064, { turns: 4.6, out: [0, 0.7, -0.1] });
  for (let k = 0; k < 7; k++) { const a = (k / 7) * TAU, q = at(1); H.lock(curve(16, (t) => [q[0] + Math.cos(a) * 0.034 * Math.sin(Math.PI * Math.min(1, t * 0.8 + 0.1)), q[1] - 0.135 * t - 0.01 * (k % 2), q[2] + Math.sin(a) * 0.03 * Math.sin(Math.PI * Math.min(1, t * 0.8 + 0.1))]), 0.026, k, { up: 0.2, down: 0.4, flat: 0.7, y: 0.8 }); }
  const locks = H.piece(), h = new Trim(); { const q = at(0.985); h.add(new T.TorusGeometry(0.036, 0.013, 10, 24).rotateX(Math.PI / 2), coal, { p: q }); h.add(new T.SphereGeometry(0.011, 12, 8), gold, { p: [q[0] + 0.01, q[1], q[2] + 0.048] }); }
  const tie = h.piece('hat', own.map((p) => ({ ...p, kind: 'hat' })), bones);
  const face = smirk(K, K.brows(K.skin(clear(K, bare), FIT.skin, [hex('#6e3f10'), hex('#f3c64c')]), [170, 74, 72]), { tilt: 0.003, wide: 0.036 });
  // A little coat on a wooden hanger. Grip at [-0.405, 0.505, 0.09].
  const b = new Trim(), g = [-0.405, 0.435, 0.1], wood = hex('#b9814f'), cloth = hex('#e9dcc2'), P = (x, y, z = 0) => [g[0] + x, g[1] + y, g[2] + z]; b.add(sweep([P(0, 0.075), P(0.018, 0.09), P(0.022, 0.112), P(0, 0.128), P(-0.022, 0.112)], 0.004, { n: 6 }), gold); b.add(sweep([P(0, 0.077), P(0, 0.045), P(0, 0.008)], 0.004, { n: 6 }), gold); for (const e of [-1, 1]) b.add(sweep([P(0, 0.01), P(e * 0.045, -0.006), P(e * 0.085, -0.032)], 0.0075, { n: 7 }), wood);
  b.sheet(40, 16, (u, w) => { const a = u * TAU, wide = lerp(0.072, 0.092, w) * (w < 0.12 ? lerp(0.3, 1, Math.sqrt(w / 0.12)) : 1); return P(Math.sin(a) * wide, lerp(0.004, -0.17, w), Math.cos(a) * lerp(0.02, 0.034, w)); }, (u, w) => { const f = Math.min(u, 1 - u); return w > 0.96 || (f < 0.012) ? mul(cloth, 0.78) : f > 0.03 && f < 0.05 && [0.35, 0.55, 0.75].some((y) => Math.abs(w - y) < 0.025) ? coal : f < 0.16 && w < 0.2 && w > 0.2 - f ? mul(cloth, 1.06) : cloth; }, { ring: true, px: [220, 120] }); for (const e of [-1, 1]) b.sheet(16, 10, (u, w) => { const a = u * TAU, r = lerp(0.024, 0.021, w); return P(e * (0.07 + 0.036 * w) + Math.cos(a) * r * 0.8, lerp(-0.026, -0.13, w) + Math.cos(a) * r * 0.4 * e, Math.sin(a) * r); }, (u, w) => (w > 0.88 ? mul(cloth, 0.8) : cloth), { ring: true, px: [30, 40] });
  const coat = b.piece('hang', out.x_makima.filter((p) => p.kind === 'arms').map((p) => ({ ...p, kind: 'hang' })), bones); void mix;
  return [own, locks, tie, face, forehead(K, face), out.x_makima, out.y_makima, out.z_makima, coat];
};
