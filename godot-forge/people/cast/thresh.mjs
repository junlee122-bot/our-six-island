// 쓰레쉬: the lamp shop. From the old picture: a curtain of mint hair cut straight across the brow, green eyes, a smile with
// a few too many teeth, a charcoal suit and a white choker. The green lantern is lit after dark.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { hairdo } from '../hair.mjs'; import { jacket } from '../tailor.mjs'; import { draw } from '../paint.mjs'; import { FIT } from '../../looks.mjs';
export const name = '쓰레쉬';
export default async (K) => {
  const { TAU, people, sweat, top, pants, shoes, button, mul, mix, hex, noise, out, lerp, ss, clamp, Trim, bones, sweep } = K, A = armour(K);
  const suit = hex('#45444c'), dim = hex('#33323a'), ivory = hex('#eaf1ea'), jade = hex('#2f8f73'), glow = hex('#7ff0c0'), gold = hex('#c9a052'), wine = hex('#5e3334'), iron = hex('#2f3f3c');
  const base = sweat(); for (const p of base) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = Math.abs(p.pos[i]) < 0.24 ? 1 - 0.14 * ss(0.68, 0.57, y) * ss(0.44, 0.52, y) : 1; p.pos[i] *= k; p.pos[i + 2] *= k; }
  let trim = null; await top('x_thresh', name, 0, '', base, (q) => (q.part === 'arm' ? (q.t > 0.94 ? ivory : mul(suit, 0.96 + 0.05 * noise(q.u * 200, q.v * 200))) : mul(ivory, 0.98 + 0.02 * noise(q.u * 90, q.v * 90))), (t, S) => { trim = t;
    // A high ivory blouse, a jade ribbon, the jacket fastened over it.
    t.sheet(60, 8, (u, w) => { const a = u * TAU, r = lerp(0.112, 0.117, w); return [Math.sin(a) * r, lerp(0.81, 0.868, w), Math.cos(a) * r * 0.94]; }, (u, w) => (Math.abs(w - 0.5) < 0.12 ? jade : ivory), { ring: true, px: [120, 24] }); A.gem(t, [0, 0.838, 0.116], 0.0165, [0, 0, 1], glow, gold);
    jacket(K, A, t, S, { suit, dim, open: (y) => (y > 0.655 ? 0.03 + 0.5 * Math.pow((y - 0.655) / 0.15, 0.85) : y > 0.52 ? 0.03 : 0.03 + 0.3 * ss(0.52, 0.42, y)), y1: 0.42, lapel: 0.4, flare: 0.026, low: 0.5 });
    for (const y of [0.632, 0.572]) button(t, S, 0, y, 0.0125, gold, 0.026);
  }, 'minjae'); A.steady(out.x_thresh, trim, bones);
  await pants('y_thresh', name, 0, '', 'seungjun', (q) => mul(suit, 0.94 + 0.05 * noise(q.u * 200, q.v * 200)), (x, y, z) => { const c = Math.sign(x) * 0.112, k = 1 - 0.14 * ss(0.36, 0.1, y); return [c + (x - c) * k, y, (z + 0.02) * k - 0.02]; });
  await shoes('z_thresh', name, 0, '', 'minseo', (q) => (q.y < 0.022 ? hex('#33201f') : mul(wine, 0.98 + 0.04 * noise(q.x * 80, q.z * 80))), null, 0.9, true);
  // Hair: 민서's long straight fall, mint.
  const mint = [158, 228, 200], own = K.dyed(people.minseo.filter((p) => p.kind === 'hair'), { of: 34, to: mint, pow: 0.3 }), bare = people.minseo.filter((p) => p.kind === 'head'), H = hairdo(K, A, own, bare, mint, hex('#4fb795')), { curve } = H;
  for (const e of [-1, 1]) H.lock(curve(36, (t) => { const y = lerp(1.3, 0.5, t); return [e * (0.3 + 0.075 * ss(0, 0.35, t) + 0.02 * Math.sin(t * 5)), y, lerp(-0.02, 0.045, ss(0, 0.4, t))]; }), 0.05, 4, { up: 0.4, flat: 0.45, y: 0.6 });
  const locks = H.piece();
  // Face: brows and eyes; the smile shows its teeth.
  let face = K.brows(K.skin(bare, FIT.skin, [hex('#0f5a45'), hex('#63e0ac')]), [64, 140, 114]); const my = 0.941, wide = 0.047; face = draw(K, face, (X, Y, at, h) => { const m = ss(0.066, 0.056, Math.abs(X)) * ss(0.03, 0.02, Math.abs(Y - my)), L = at(-0.07, Y), R = at(0.07, Y); let c = h.map((v, k) => lerp(v, lerp(L[k], R[k], (X + 0.07) / 0.14), m)); const s = X / wide, up = my + 0.0125 * s * s, low = up - 0.0165 * Math.pow(Math.max(0, 1 - Math.abs(s) ** 2.2), 0.8), d = Math.min(up - Y, Y - low), inside = Math.abs(s) < 1 ? ss(-0.0012, 0.0012, d) : 0, gap = Math.abs((((X / 0.0105 + 0.5) % 1) + 1) % 1 - 0.5) > 0.42 ? 0.35 : 0, line = Math.max(ss(0.003, 0.0014, Math.abs(Y - up)) * ss(1.08, 1, Math.abs(s)), inside * ss(0.002, 0.0008, d)); c = c.map((v, k) => lerp(v, lerp([250, 250, 244][k], [150, 160, 156][k], gap), inside)); return [c.map((v, k) => lerp(v, [92, 60, 62][k], line * 0.9)), 1]; }, [-0.075, 0.075, my - 0.05, my + 0.05]);
  // The lantern: iron, eight-sided, green within. Ring at [-0.405, 0.505, 0.09].
  const l = new Trim(), hx = -0.405, hy = 0.505, hz = 0.09, cyl = (r0, r1, h, y, col, n = 6) => l.add(new T.CylinderGeometry(r0, r1, h, n), col, { p: [hx, hy + y, hz] }); l.add(new T.TorusGeometry(0.024, 0.0045, 8, 22), iron, { p: [hx, hy - 0.02, hz] }); cyl(0.008, 0.03, 0.03, -0.055, iron); cyl(0.034, 0.055, 0.02, -0.079, jade); cyl(0.042, 0.036, 0.1, -0.139, glow); cyl(0.052, 0.034, 0.018, -0.198, jade); cyl(0.022, 0.004, 0.034, -0.224, iron); for (let i = 0; i < 6; i++) { const a = ((i + 0.5) / 6) * TAU; l.add(sweep([[hx + Math.cos(a) * 0.053, hy - 0.086, hz + Math.sin(a) * 0.053], [hx + Math.cos(a) * 0.058, hy - 0.139, hz + Math.sin(a) * 0.058], [hx + Math.cos(a) * 0.046, hy - 0.195, hz + Math.sin(a) * 0.046]], 0.004, { n: 5 }), iron); }
  const lantern = l.piece('hang', out.x_thresh.filter((p) => p.kind === 'arms').map((p) => ({ ...p, kind: 'hang' })), bones); void mix; void clamp;
  return [own, locks, face, out.x_thresh, out.y_thresh, out.z_thresh, lantern];
};
