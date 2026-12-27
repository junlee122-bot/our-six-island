// 번쩍 (draft, the name may change): first at every race and loudest at every finish. Cropped cinnamon hair that stands up on its own, thick brows drawn
// together, a mustard windbreaker over a cream shirt, a towel round the neck, charcoal running trousers with a pale stripe, orange laces. A whistle.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { hairdo } from '../hair.mjs'; import { laugh, draw } from '../paint.mjs'; import { FIT } from '../../looks.mjs';
export const name = '번쩍';
export default async (K) => {
  const { TAU, people, sweat, top, pants, shoes, crew, mul, hex, noise, out, lerp, ss, clamp, Trim, bones, sweep } = K, A = armour(K);
  const mustard = hex('#d3a23f'), deep = hex('#a87c2c'), cream = hex('#f6efdf'), shade = hex('#ddd2ba'), coal = hex('#474751'), pale = hex('#cfc9bd'), towel = hex('#dfe9e6'), stripe = hex('#7fa6a0'), orange = hex('#dd7a45'), brass = hex('#cfa24e');
  const nylon = (c, u, w) => mul(c, 0.95 + 0.06 * noise(u * 22, w * 22) + 0.02 * noise(u * 190, w * 190)), base = sweat();
  const open = (y) => lerp(0.2, 0.46, ss(0.8, 0.52, y));
  let trim = null; await top('x_beonjjeok', name, 0, '', base, (q) => (q.part === 'arm' ? (q.t > 0.88 ? deep : Math.abs(((q.u + 1) % 1) - 0.25) < 0.035 ? cream : nylon(mustard, q.u, q.v)) : mul(cream, 0.97 + 0.03 * noise(q.u * 90, q.v * 90))), (t, S) => { trim = t;
    A.close(t, () => { crew(t, S, shade);
      t.sheet(110, 26, (u, w) => { const y0 = lerp(0.822, 0.5, w), l = open(y0), a = lerp(l, TAU - l, u); return S.P(a, y0, 0.018 + 0.01 * Math.sin(Math.PI * w) + 0.006 * Math.sin(a * 6) * w); }, (u, w) => (w > 0.92 ? deep : Math.min(u, 1 - u) < 0.014 ? brass : Math.min(u, 1 - u) < 0.03 ? deep : nylon(mustard, u * 3, w)), { px: [620, 170] });
      for (const e of [-1, 1]) t.sheet(12, 14, (u, w) => S.P(e * lerp(0.72, 1.12, u), lerp(0.6, 0.545, w) + (u - 0.5) * 0.02 * e, 0.034 + 0.003 * Math.sin(Math.PI * w)), (u, w) => (Math.abs(w - 0.5) < 0.2 ? deep : nylon(mustard, u, w)), { px: [40, 30] });
      // The towel: round the neck, ends down the front.
      const run = (w) => { const e = w < 0.5 ? -1 : 1, v = Math.abs(w - 0.5) * 2; if (v < 0.45) return [Math.PI - e * (v / 0.45) * (Math.PI - 0.62), 0.838]; const d = (v - 0.45) / 0.55; return [e * lerp(0.62, 0.5, ss(0, 0.5, d)), lerp(0.838, e < 0 ? 0.62 : 0.59, d)]; };
      t.sheet(90, 10, (u, w) => { const [a, y] = run(u), v = Math.abs(u - 0.5) * 2, side = (w - 0.5) * 0.074, flat = ss(0.36, 0.54, v); return S.P(a + side * flat * 6, Math.min(y, S.top(a) + 0.03) + side * (1 - flat) * 0.6, 0.052 + 0.012 * Math.sin(Math.PI * w)); }, (u, w) => { const v = Math.min(u, 1 - u); return v < 0.012 ? cream : v > 0.035 && v < 0.055 ? stripe : mul(towel, 0.93 + 0.09 * noise(u * 300, w * 40)); }, { px: [900, 40] }); });
    { const p = S.P(0, 0.668, 0.05); t.add(sweep([S.P(-0.36, 0.8, 0.03), S.P(-0.2, 0.735, 0.04), [p[0], p[1] + 0.02, p[2]], S.P(0.2, 0.735, 0.04), S.P(0.36, 0.8, 0.03)], 0.0038, { n: 6 }), orange); t.add(new T.CylinderGeometry(0.015, 0.015, 0.02, 18).rotateZ(Math.PI / 2), brass, { p }); t.add(new T.BoxGeometry(0.016, 0.011, 0.034), brass, { p: [p[0], p[1] + 0.009, p[2] + 0.014] }); }
  }, 'minjae'); A.steady(out.x_beonjjeok, trim, bones);
  await pants('y_beonjjeok', name, 0, '', 'seungjun', (q) => (Math.abs(Math.abs(q.x) - 0.2) < 0.035 && Math.abs(q.z) < 0.02 ? pale : q.y < 0.14 ? mul(coal, 0.8) : nylon(coal, q.u, q.v)), (x, y, z) => { const c = Math.sign(x) * 0.11, k = 1 - 0.18 * ss(0.36, 0.12, y); return [c + (x - c) * k, y, (z + 0.02) * k - 0.02]; });
  await shoes('z_beonjjeok', name, 0, '', 'minseo', (q) => (q.y < 0.03 ? cream : q.y < 0.04 ? orange : mul(pale, 0.98 + 0.04 * noise(q.x * 80, q.z * 80))), (t, at) => { for (const e of [-1, 1]) for (const [y, z] of [[0.088, 0.085], [0.1, 0.066], [0.112, 0.046]]) t.add(new T.CapsuleGeometry(0.0055, 0.036, 4, 8).rotateZ(Math.PI / 2), orange, { p: [e * at[0], y, at[1] + z + 0.012] }); }, 0.96);
  // Hair: short, every lock with a mind of its own.
  const spice = [172, 104, 66], own = K.dyed(people.gangjae.filter((p) => p.kind === 'hair'), { of: 40, to: spice, pow: 0.36 }), bare = people.gangjae.filter((p) => p.kind === 'head');
  for (const p of own) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1]; if (y < 1.0) p.pos[i + 1] = 1.0 - (1.0 - y) * 0.45; }
  const H = hairdo(K, A, own, bare, spice, hex('#8a4a2e')), { c, on, curve } = H;
  H.fringe([0.22, 1.2], [[-1.3, -0.12, 0.06, 0.018], [-1.02, 0.02, 0.066, 0.026], [-0.74, -0.02, 0.06, 0.03], [-0.48, 0.05, 0.056, 0.034], [-0.22, -0.05, 0.05, 0.034], [0.04, 0.06, 0.044, 0.036], [0.62, 0.1, 0.06, 0.032], [0.94, 0.02, 0.064, 0.026], [1.26, -0.12, 0.06, 0.018]], { y: 0.45, down: 0.55 });
  // Three tiers from the crown down, each lock lying on the head and kicking out at its tip.
  let k = 0; for (const [e1, n, r, kick] of [[0.02, 15, 0.07, 0.06], [0.4, 13, 0.074, 0.07], [0.8, 9, 0.066, 0.075]]) for (let i = 0; i < n; i++) { const a = ((i + (n % 2 ? 0.5 : 0)) / n) * TAU + 0.12 * Math.sin(k * 2.4), f = Math.abs(Math.atan2(Math.sin(a), Math.cos(a))); k++; if (f < 1.2) continue; const low = e1 + 0.12 * Math.sin(k * 1.7), bend = 0.16 * (k % 2 ? 1 : -1); H.lock(H.ease(curve(26, (t) => on(a + bend * Math.sin(Math.PI * t * 0.8), lerp(1.34, low, Math.pow(t, 0.95)), 0.008 + 0.012 * Math.sin(Math.PI * t) + kick * ss(0.62, 1, t) ** 1.5)), 2), r, k, { up: 0.4, down: 0.55, flat: 0.36, y: 0.5, mid: c }); }
  for (const [a, d] of [[-0.35, 0.11], [0.15, 0.13], [0.6, 0.09]]) H.lock(H.ease(curve(16, (t) => { const p = on(a + 2.6, lerp(1.45, 1.25, t), 0.0 + d * Math.sin(t * 1.4)); return [p[0] + a * 0.1 * t, p[1] + 0.02 * t, p[2]]; }), 1), 0.04, k++, { up: 0.15, down: 0.35, flat: 0.5, y: 0.5, mid: c });
  const locks = H.piece(), h = new Trim(); { const p = on(0.95, 0.18, 0.04); for (const r of [0.45, -0.45]) h.add(new T.BoxGeometry(0.058, 0.0095, 0.008).rotateZ(r), stripe, { p, look: [0.8, 0.15, 0.6] }); }
  const pins = h.piece('hat', own.map((p) => ({ ...p, kind: 'hat' })), bones);
  let face = K.brows(K.skin(bare.filter((p) => p.kind !== 'brow'), FIT.skin, [hex('#23413c'), hex('#6fc0ac')]), FIT.skin);
  // Brows drawn together, and one small sharp tooth in a wide grin.
  const brow = [104, 56, 36]; face = draw(K, face, (X, Y) => { const x = Math.abs(X); if (x < 0.052 || x > 0.165) return null; const s = (x - 0.052) / 0.113, y = 1.108 + 0.04 * s - 0.014 * s * s, w = lerp(0.0085, 0.004, s), k = ss(w + 0.0015, w - 0.0015, Math.abs(Y - y)); return k > 0 ? [brow, k] : null; }, [-0.17, 0.17, 1.08, 1.17]);
  face = laugh(K, face, { wide: 0.044, deep: 0.026 }); face = draw(K, face, (X, Y) => { const d = 0.9445 - Y, k = d > 0 && d < 0.0135 && Math.abs(X - 0.026) < 0.0055 * (1 - d / 0.0135) ? 1 : 0; return k ? [[252, 248, 244], 1] : null; }, [0.015, 0.04, 0.92, 0.95]);
  // The big whistle she blows at the finish.
  const b = new Trim(), at = [-0.405, 0.5, 0.11]; b.add(new T.CylinderGeometry(0.036, 0.036, 0.042, 28).rotateZ(Math.PI / 2), brass, { p: at }); b.add(new T.BoxGeometry(0.036, 0.024, 0.08), brass, { p: [at[0], at[1] + 0.022, at[2] + 0.04] }); b.add(new T.BoxGeometry(0.026, 0.006, 0.02), hex('#6a4a22'), { p: [at[0], at[1] + 0.035, at[2] + 0.018] }); b.add(new T.TorusGeometry(0.012, 0.003, 7, 18), orange, { p: [at[0], at[1] + 0.012, at[2] - 0.045] }); b.add(sweep([[at[0], at[1] + 0.01, at[2] - 0.05], [at[0] - 0.01, at[1] - 0.05, at[2] - 0.06], [at[0] + 0.005, at[1] - 0.12, at[2] - 0.05]], 0.0042, { n: 6 }), orange);
  const whistle = b.piece('hang', out.x_beonjjeok.filter((p) => p.kind === 'arms').map((p) => ({ ...p, kind: 'hang' })), bones); void clamp;
  return [own, locks, pins, face, out.x_beonjjeok, out.y_beonjjeok, out.z_beonjjeok, whistle];
};
