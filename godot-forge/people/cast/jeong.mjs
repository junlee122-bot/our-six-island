// 예림이: keeps the card table at the hall. From the old picture: a black bob swept to one side, ivory silk from collar to
// floor, two long strings of pearls, a gold flower. New here: a plum sash and a sprig of plum blossom in her hair. Five red
// cards open like a fan when she greets somebody.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { hairdo } from '../hair.mjs'; import { smirk, draw } from '../paint.mjs'; import { FIT } from '../../looks.mjs';
export const name = '예림이';
export default async (K) => {
  const { TAU, people, sweat, puff, top, pants, shoes, band, bow, mul, mix, hex, noise, out, lerp, ss, clamp, Trim, bones, sweep } = K, A = armour(K);
  const silk = hex('#fbf5e9'), fold = hex('#e8dcc6'), plum = hex('#74304f'), deep = hex('#571f3a'), gold = hex('#cfa04a'), pearl = hex('#fffaf0'), coal = hex('#2b262c'), red = hex('#b8313c'), pink = hex('#f3b3c4');
  const silken = (c, u, w) => mul(c, 0.96 + 0.05 * noise(u * 60, w * 60) + 0.03 * Math.sin(w * 60 + u * 24)), base = puff(sweat(), 0.08, 0.4, 0.98); for (const p of base) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = Math.abs(p.pos[i]) < 0.24 ? 1 - 0.19 * ss(0.69, 0.57, y) * ss(0.42, 0.52, y) : 0.95; p.pos[i] *= k; p.pos[i + 2] *= k; }
  let trim = null; await top('x_jeong', name, 0, '', base, (q) => (q.part === 'arm' ? silken(plum, q.u, q.v) : q.y < 0.57 ? plum : mul(silk, 0.965 + 0.03 * noise(q.u * 60, q.v * 60))), (t, S) => { trim = t;
    // A tall collar crossed like a jeogori, soft folds beneath it.
    t.sheet(70, 10, (u, w) => { const a = u * TAU, r = lerp(0.114, 0.119, w); return [Math.sin(a) * r, lerp(0.8, 0.874, w), Math.cos(a) * r * 0.94]; }, (u, w) => (w > 0.9 ? gold : mul(silk, 0.95 + 0.05 * Math.sin(w * 26))), { ring: true, px: [160, 30] });
    A.close(t, () => { for (let k = 0; k < 3; k++) t.sheet(40, 6, (u, w) => { const s = (u - 0.5) * 2, y = 0.79 - k * 0.028 - (0.05 + 0.018 * k) * (1 - s * s) + lerp(0.012, -0.012, w); return S.P(s * (0.36 + 0.05 * k), y, 0.004 + 0.011 * Math.sin(Math.PI * clamp(w, 0.01, 0.99))); }, (u, w) => mix(silk, fold, 0.5 * w), { px: [90, 14] }); });
    // A short plum jacket, open in front, ivory along its edge as on a jeogori, a branch in gold behind.
    const open = (y) => 0.5 + 0.22 * ss(0.8, 0.6, y); A.close(t, () => { t.sheet(110, 20, (u, w) => { const y = lerp(0.835, 0.572, w), lim = open(y), a = lerp(lim, TAU - lim, u); return S.P(a, Math.min(y, S.top(a) + 0.004), 0.012 + 0.01 * ss(0.66, 0.58, y)); }, (u, w) => (Math.min(u, 1 - u) < 0.03 ? silk : Math.min(u, 1 - u) < 0.037 || w > 0.965 ? gold : silken(plum, u, w)), { px: [620, 170] }); });
    // The sash and its bow at one side; cuffs in the same plum.
    A.close(t, () => { band(t, S, plum, { y: [0.505, 0.578], o: 0.012, h: 0.014, paint: (u, w) => (Math.min(w, 1 - w) < 0.07 ? gold : mul(plum, 0.93 + 0.1 * Math.sin(w * 18))), px: [300, 50] }); bow(t, S.P(0.72, 0.54, 0.04), [0.66, 0, 0.75], 0.085, plum, { tails: 2.2, knot: deep }); });
    A.cloth(t, 0.86, 0.99, 0.063, 0.061, (u, w) => (w < 0.1 ? gold : silk));
    // Pearls, one string longer than the other.
    for (const [low, wide, n] of [[0.665, 0.4, 26], [0.612, 0.46, 32]]) for (let i = 0; i < n; i++) { const s = (i / (n - 1) - 0.5) * 2, a = s * wide * (1 - 0.12 * (1 - Math.abs(s))), y = lerp(low, 0.8, Math.pow(Math.abs(s), 1.7)); t.add(new T.SphereGeometry(0.0078, 10, 8), pearl, { p: S.P(a, y, 0.022) }); }
    { const p = S.P(0.78, 0.745, 0.03), n = [Math.sin(0.78), 0.2, Math.cos(0.78)], q = new T.Quaternion().setFromUnitVectors(new T.Vector3(0, 0, 1), new T.Vector3(...n).normalize()); for (let i = 0; i < 6; i++) { const a = (i / 6) * TAU, v = new T.Vector3(Math.cos(a) * 0.017, Math.sin(a) * 0.017, 0).applyQuaternion(q); t.add(new T.SphereGeometry(1, 12, 8).scale(0.0115, 0.0115, 0.006), gold, { p: p.map((x, k) => x + v.getComponent(k)), look: n }); } t.add(new T.SphereGeometry(0.0085, 12, 8), pearl, { p: p.map((x, k) => x + n[k] * 0.007) }); }
  }, 'minjae'); A.steady(out.x_jeong, trim, bones);
  // Wide trousers with a crease; black shoes.
  await pants('y_jeong', name, 0, '', 'seungjun', (q) => mul(silk, 0.965 + 0.03 * noise(q.u * 60, q.v * 60)), (x, y, z) => { const c = Math.sign(x) * 0.112, k = 1 - 0.1 * ss(0.44, 0.34, y) + 0.3 * ss(0.32, 0.1, y); return [c + (x - c) * k, y, (z + 0.02) * k - 0.02]; });
  await shoes('z_jeong', name, 0, '', 'minseo', (q) => (q.y < 0.02 ? mul(coal, 0.8) : coal), null, 0.88, true);
  // Hair: a bob turned under at the chin, swept across from one side.
  const ink = [54, 46, 54], own = K.dyed(people.dowon.filter((p) => p.kind === 'hair'), { of: 104, to: ink, pow: 1 }), bare = people.dowon.filter((p) => p.kind === 'head'), H = hairdo(K, A, own, bare, ink, hex('#6b4a5a')), { c, on, curve } = H;
  H.fringe([0.62, 1.05], [[-1.36, -0.3, 0.068, 0.014], [-1.08, -0.12, 0.074, 0.02], [-0.76, 0.0, 0.074, 0.028], [-0.42, 0.08, 0.066, 0.032], [-0.1, 0.14, 0.05, 0.03], [1.02, -0.02, 0.056, 0.02], [1.32, -0.26, 0.062, 0.014]], { y: 0.35 });
  H.waves({ low: 0.86, curl: 0.35, tipOut: -0.045, wide: 0.42, W0: 1.25, n: 17, r: 1.05 });
  for (const e of [-1, 1]) H.lock(curve(26, (t) => { const y = lerp(1.24, 0.93, t); return [e * (0.33 + 0.02 * Math.sin(t * 3) - 0.05 * t * t), y, 0.1 + 0.07 * t * t]; }), 0.056, 2, { flat: 0.5, y: 0.4 });
  const locks = H.piece(), h = new Trim();
  // Plum blossom over one ear, pearl drops.
  { const at = on(1.2, 0.36, 0.05), n = new T.Vector3(Math.sin(1.2), 0.32, Math.cos(1.2)).normalize(), q = new T.Quaternion().setFromUnitVectors(new T.Vector3(0, 0, 1), n), P = (x, y, z) => { const v = new T.Vector3(x, y, z).applyQuaternion(q); return [at[0] + v.x, at[1] + v.y, at[2] + v.z]; }; h.add(sweep([P(-0.09, 0.09, 0), P(-0.04, 0.035, 0.012), P(0.02, -0.02, 0.012), P(0.05, -0.085, 0.004)], 0.0055, { n: 6 }), hex('#5d3a34')); for (const [x, y, s, col] of [[0, 0, 1.05, pink], [-0.062, 0.058, 0.72, mix(pink, [255, 255, 255], 0.35)], [0.036, -0.066, 0.62, pink]]) { for (let i = 0; i < 5; i++) { const a = (i / 5) * TAU + 0.3; h.add(new T.SphereGeometry(1, 12, 8).scale(0.0205 * s, 0.0205 * s, 0.009), i % 2 ? col : mix(col, [255, 255, 255], 0.16), { p: P(x + Math.cos(a) * 0.024 * s, y + Math.sin(a) * 0.024 * s, 0.016), look: n.toArray() }); } h.add(new T.SphereGeometry(0.0095 * s, 10, 8), gold, { p: P(x, y, 0.025) }); } }
  for (const e of [-1, 1]) h.add(new T.SphereGeometry(0.0155, 14, 10), pearl, { p: [e * 0.352, 0.945, 0.05] });
  const sprig = h.piece('hat', own.map((p) => ({ ...p, kind: 'hat' })), bones);
  let face = smirk(K, K.brows(K.skin(bare, FIT.skin, [hex('#3a1f22'), hex('#a3624c')]), [58, 46, 52]), { tilt: 0.007, wide: 0.036 });
  // Lips: a little red.
  face = draw(K, face, (X, Y, at, h0) => { const s = X / 0.027, y = 0.944 + 0.004 * s * s + 0.004 * s, k = Math.sqrt(Math.max(0, 1 - s * s)), up = 0.0055 * k * (1 - 0.35 * Math.exp(-((s / 0.22) ** 2))), low = 0.0085 * k, m = Math.max(0, Math.min(ss(-0.001, 0.0015, y + up - Y), ss(-0.001, 0.0015, Y - y + low))); return m > 0 && Math.abs(s) < 1 ? [h0.map((v, i) => lerp(v, [200, 74, 78][i], Math.abs(Y - y) < 0.0016 ? 0.2 : 0.8)), m] : null; }, [-0.03, 0.03, 0.925, 0.96]);
  // The cards.
  const k = new Trim(), at = [-0.405, 0.56, 0.1]; for (let i = 0; i < 5; i++) { const m = new T.Matrix4().makeTranslation(at[0], at[1] - 0.02, at[2] + 0.004 * i).multiply(new T.Matrix4().makeRotationZ((2 - i) * 0.25)), put = (g, col) => { g.applyMatrix4(m); k.add(g, col, {}); }; put(new T.BoxGeometry(0.056, 0.092, 0.0034).translate(0, 0.095, 0), red); put(new T.BoxGeometry(0.047, 0.083, 0.0008).translate(0, 0.095, 0.0021), i === 4 ? hex('#f6ecd6') : mul(red, 1.16)); if (i === 4) { put(new T.CylinderGeometry(0.013, 0.013, 0.001, 22).rotateX(Math.PI / 2).translate(0.004, 0.112, 0.0028), hex('#efe0a8')); put(new T.CylinderGeometry(0.023, 0.023, 0.001, 24, 1, false, Math.PI / 2, Math.PI).rotateX(-Math.PI / 2).translate(0, 0.055, 0.0028), coal); } }
  const cards = k.piece('hang', out.x_jeong.filter((p) => p.kind === 'arms').map((p) => ({ ...p, kind: 'hang' })), bones);
  return [own, locks, sprig, face, out.x_jeong, out.y_jeong, out.z_jeong, cards];
};
