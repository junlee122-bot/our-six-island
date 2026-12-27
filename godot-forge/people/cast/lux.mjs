// 럭스: fishing records, 가붕's sister. From her old picture: a great fall of wavy golden hair with a black band and one
// curl that will not lie down, a glossy blue apron over silver and gold plate, blue stones on the shoulders, navy scarf and
// sleeves, blue rubber boots. The brass bell comes out when she calls to somebody.
import * as T from 'three'; import { armour } from '../armour.mjs'; import { hairdo } from '../hair.mjs'; import { laugh } from '../paint.mjs'; import { FIT } from '../../looks.mjs';
export const name = '럭스';
export default async (K) => {
  const { TAU, people, sweat, top, shoes, under, bottom, bow, of, copy, mul, mix, hex, noise, out, lerp, ss, clamp, Trim, bones, joints, weave, sweep, wool } = K, A = armour(K);
  const silver = hex('#e2e6ec'), shade = hex('#b4bdcb'), gold = hex('#d3a24c'), pale = hex('#f2d590'), blue = hex('#2f69ad'), deep = hex('#234f8c'), navy = hex('#2b2f56'), ink = hex('#23243a'), stone = hex('#2456c8'), white = hex('#f6f3ee'), boot = hex('#33529c'), wood = hex('#7a4a2f');
  const steel = (u, w) => mix(silver, shade, 0.5 + 0.5 * Math.sin((u - 0.35) * 5 + w * 2)), wet = (c, u, w, k = 1) => { const a = Math.abs(((u * 1.6 + w * 0.35 + 0.04 * Math.sin(w * 5)) % 1) - 0.42); return mix(mul(c, 0.97 + 0.04 * noise(u * 30, w * 30)), hex('#7fb2e2'), 0.3 * k * ss(0.09, 0.0, a) * ss(0.02, 0.2, w) * ss(1, 0.6, w)); };
  const base = sweat(); let trim = null; for (const p of base) for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1], k = Math.abs(p.pos[i]) < 0.24 ? 1 - 0.13 * ss(0.68, 0.56, y) : 1; p.pos[i] *= k; p.pos[i + 2] *= k; } // drawn in at the waist
  /** Things that ride on the arm with the plates. */
  const riding = (t, e, part, fn) => { const n = t.pos.length / 3; fn(); (t.metal ??= []).push([n, t.pos.length / 3, e, part]); };
  await top('x_lux', name, 0, '', base, wool(navy), (t, S) => { trim = t;
    A.plate(t, S, (u, w) => { const s = (u - 0.5) * 2; return [s * lerp(1.25, 1.05, w), lerp(0.805, 0.6, w)]; }, (u, w) => { const s = Math.abs(u - 0.5) * 2, v = w - 0.36 + s * 0.3; return Math.abs(v) < 0.05 ? gold : v < 0 ? pale : s < 0.03 ? shade : steel(u, w); }, gold, { o: 0.014, h: 0.02, e: 0.05, px: [240, 190], n: [34, 22] });
    // The bib, its straps and two brass buttons.
    t.sheet(30, 18, (u, w) => { const s = (u - 0.5) * 2, k = Math.pow(Math.sin(Math.PI * clamp(u, 0.001, 0.999)), 0.2); return S.P(s * lerp(0.62, 1.12, w), lerp(0.695 - 0.01 * (1 - s * s), 0.525, w), 0.018 + 0.014 * k + 0.004 * Math.sin(Math.PI * w)); }, (u, w) => (w < 0.07 || Math.min(u, 1 - u) < 0.03 ? deep : wet(blue, u, w)), { px: [180, 130] });
    for (const e of [-1, 1]) { t.sheet(8, 16, (u, w) => S.P(e * lerp(0.52, 0.66, w) + (u - 0.5) * 0.17, lerp(0.668, 0.822, w), 0.036 + 0.004 * Math.sin(Math.PI * u) - 0.012 * ss(0.8, 1, w)), (u) => (Math.min(u, 1 - u) < 0.14 ? mul(deep, 0.86) : deep), { px: [24, 48] }); const p = S.P(e * 0.53, 0.679, 0.045); t.add(new T.SphereGeometry(1, 16, 10), gold, { p, s: [0.019, 0.019, 0.009], look: [Math.sin(e * 0.53), 0.1, 1] }); t.add(new T.TorusGeometry(0.0125, 0.0028, 8, 18), pale, { p: [p[0], p[1], p[2] + 0.006], look: [Math.sin(e * 0.53), 0.1, 1] }); }
    // The tie, knotted in front.
    K.band(t, S, deep, { y: [0.515, 0.56], o: 0.02, h: 0.018, paint: (u, w) => mul(deep, 0.94 + 0.12 * Math.abs(Math.sin(w * Math.PI * 2))), px: [64, 48] }); bow(t, S.P(0, 0.542, 0.044), [0, 0, 1], 0.082, mul(blue, 1.06), { tails: 1.1, knot: mul(deep, 1.1) });
    // Shoulders: a white fall of cloth, then plate with a gold ridge and a blue stone.
    const edge = (u, w) => (w > 0.85 || w < 0.05 || Math.min(u, 1 - u) < 0.045 || Math.abs(w - 0.3 - 0.5 * Math.abs(u - 0.5)) < 0.04 ? gold : steel(u, w));
    A.shoulders(t, [[0.05, 0.135, 0.088, 0.1, (u, w) => (Math.abs(((u * 5) % 1) - 0.5) > 0.46 ? mul(white, 0.84) : mul(white, 0.94 + 0.06 * w))], [-0.045, 0.085, 0.086, 0.123, edge]], { peak: 0.014, flare: 0.012, wide: 3.7 });
    for (const e of [-1, 1]) { const { on } = A.arm(e); riding(t, e, 'arm', () => { for (const [a, r] of [[0.62, 0.03]]) { const p = on(0.045, a * 1, 0.118), q = on(0.045, a, 0.2); A.gem(t, p, r, [q[0] - p[0], q[1] - p[1], q[2] - p[2]], stone, gold); } }); }
    A.cuff(t, 0.86, 0.97, 0.06, 0.057, (u, w) => (Math.abs(w - 0.5) < 0.2 ? navy : gold));
    // Scarf.
    for (const [y, r, h, f] of [[0.822, 0.126, 0.03, 0], [0.793, 0.146, 0.034, 1.7]]) t.sheet(72, 14, (u, w) => { const a = u * TAU, q = w * TAU, rr = r + 0.01 * Math.sin(a * 3 + f) + Math.cos(q) * 0.028; return [Math.sin(a) * rr, y + 0.012 * Math.sin(a * 2 + f) - 0.018 * Math.cos(a) + Math.sin(q) * h * 0.72, Math.cos(a) * rr * 0.94]; }, (u, w) => mul(navy, 0.98 + 0.14 * Math.sin(w * TAU * 2 + u * 22)), { ring: true, px: [360, 60] });
    // Her tape measure, on the left hip.
    { const p = S.P(1.12, 0.49, 0.062), look = [Math.sin(1.12), 0, Math.cos(1.12)]; t.add(new T.CylinderGeometry(0.036, 0.036, 0.024, 24).rotateX(Math.PI / 2), wood, { p, look }); t.add(new T.TorusGeometry(0.035, 0.005, 8, 26), gold, { p: [p[0] + look[0] * 0.012, p[1], p[2] + look[2] * 0.012], look }); t.add(new T.SphereGeometry(0.011, 12, 8), gold, { p: [p[0] + look[0] * 0.014, p[1], p[2] + look[2] * 0.014] }); t.add(new T.BoxGeometry(0.018, 0.05, 0.004), pale, { p: [p[0] + 0.012, p[1] - 0.052, p[2] - 0.012], look }); }
  }, 'minjae');
  A.rigid(out.x_lux, trim, bones);
  // Dark leggings, a short navy skirt behind, the apron in front of it.
  const t = new Trim(), R = (a, y) => lerp(0.158, 0.21, ss(0.54, 0.24, y)) + 0.02 * Math.abs(Math.sin(a)), fall = (a, y, o) => [Math.sin(a) * (R(a, y) + o), y, Math.cos(a) * (R(a, y) + o)];
  t.sheet(60, 20, (u, w) => { const a = (u - 0.5) * TAU; return fall(a, lerp(0.545, 0.325, w), 0.006 * Math.sin(a * 11) * w); }, (u, w) => (w > 0.95 ? gold : mul(navy, 0.93 + 0.07 * Math.sin(u * TAU * 11))), { ring: true, px: [360, 120], sk: true });
  t.sheet(56, 28, (u, w) => { const s = (u - 0.5) * 2, a = s * lerp(1.5, 1.62, w); return fall(a, lerp(0.55, 0.278 + 0.016 * s * s, w), 0.016 + 0.007 * Math.sin(a * 5 + 0.7) * w + 0.012 * w * w); }, (u, w) => (Math.min(u, 1 - u) < 0.012 || w > 0.97 ? deep : wet(blue, u * 1.8, w)), { px: [420, 240], sk: true });
  t.sheet(24, 12, (u, w) => { const s = (u - 0.5) * 2, a = s * lerp(0.56, 0.52, w), y = lerp(0.45, 0.355 - 0.012 * (1 - s * s), w); return fall(a, y, 0.03 + 0.007 * Math.sin(a * 5 + 0.7) * 0.5 + 0.008 * Math.pow(Math.sin(Math.PI * clamp(u, 0.001, 0.999)) * Math.sin(Math.PI * clamp(0.1 + w * 0.88)), 0.4)); }, (u, w) => (w < 0.09 || Math.min(u, 1 - u) < 0.025 || w > 0.95 || Math.abs(u - 0.5) < 0.012 ? deep : wet(mul(blue, 1.03), u, w, 0.7)), { px: [200, 90], sk: true });
  under(t, 0.42, 0.14, navy); const legs = [...of('gangjae', 'bottom').filter((p) => p.pos.length > 300), ...people.body.map((p) => ({ ...copy(p), kind: 'bottom' }))]; for (const p of legs) { for (let i = 0; i < p.pos.length; i += 3) { const y = p.pos[i + 1]; if (y > 0.3) { const k = 1 - 0.16 * ss(0.3, 0.42, y); p.pos[i] *= k; p.pos[i + 2] *= k; } } await weave(p, joints, () => ink, { size: Math.min(p.w, 512), fold: 0.5 }); } bottom('y_lux', name, 0, '', legs, t);
  // Rubber boots: gold rim and welt, a buckle on the outside.
  await shoes('z_lux', name, 0, '', 'minseo', (q) => (q.y < 0.024 ? ink : Math.abs(q.y - 0.03) < 0.006 ? gold : mix(mul(boot, 0.97), hex('#9db6ea'), 0.5 * ss(0.02, 0.0, Math.abs(q.z - 0.05 - 0.3 * (q.y - 0.07))) * ss(0.05, 0.07, q.y))), (t, at) => { A.greaves(t, at, 0.098, 0.256, 0, 0.086, 0.1, (u, w) => (w > 0.88 ? gold : w > 0.85 ? deep : mix(mul(boot, 0.95 + 0.06 * w), hex('#9db6ea'), 0.5 * ss(0.03, 0, Math.abs(u - 0.6 - 0.02 * Math.sin(w * 5))) * ss(0.1, 0.3, w)))); for (const e of [-1, 1]) { const x = e * at[0] + e * 0.104, z = at[1] + 0.012; t.add(new T.BoxGeometry(0.012, 0.03, 0.03), gold, { p: [x, 0.206, z] }); t.add(new T.BoxGeometry(0.014, 0.014, 0.014), boot, { p: [x + e * 0.001, 0.206, z] }); } }, 0.98);
  // ---- Hair: 강재's cut, parted off the forehead, dyed; over it a fringe swept from her left, and a long fall of waves behind.
  const blond = [250, 205, 112], own = K.dyed(people.gangjae.filter((p) => p.kind === 'hair'), { of: 40, to: blond, pow: 0.3 }), bare = people.gangjae.filter((p) => p.kind === 'head');
  const H = hairdo(K, A, own, bare, blond, hex('#eba95c')), { on, curve } = H;
  H.fringe([0.42, 1.2], [[-1.42, -0.2, 0.06, 0.012], [-1.12, -0.02, 0.066, 0.018], [-0.8, 0.09, 0.066, 0.026], [-0.46, 0.17, 0.06, 0.03], [-0.17, 0.27, 0.046, 0.034], [1.0, 0.1, 0.05, 0.016], [1.3, -0.12, 0.058, 0.012]]);
  H.waves();
  // A loose tress before each shoulder, and the curl on top.
  for (const e of [-1, 1]) H.lock(curve(34, (t) => { const y = lerp(1.25, 0.66, t); return [e * (0.32 + 0.015 * ss(0, 0.2, t) + 0.022 * Math.sin(y * 19) + 0.035 * t * t), y, 0.075 + 0.02 * t + 0.016 * Math.cos(y * 19)]; }), 0.042, 3);
  { const p = on(0.3, 1.28, -0.01); H.lock(curve(28, (t) => { const q = t * 3.9; return [p[0] + 0.02 + 0.062 * (1 - Math.cos(q)) * (1 - 0.15 * t), p[1] + 0.075 * Math.sin(q) * (1 - 0.35 * t) + 0.055 * ss(0, 0.5, t), p[2] + 0.02 * t]; }), 0.02, 2, { up: 0.12, down: 0.3, flat: 0.6 }); }
  const locks = H.piece(), ribbon = H.ribbon([...own, locks], ink);
  // ---- Face: blue eyes, honey brows, and the wide laugh of her picture.
  const face = laugh(K, K.brows(K.skin(bare, FIT.skin, [hex('#1d3a78'), hex('#7cc0f4')]), [186, 134, 72]));
  // The bell. Grip at [-0.405, 0.505, 0.09], mouth up; figure.gd rocks it.
  const b = new Trim(), at = (y) => [-0.405, 0.505 + y, 0.09], brass = hex('#d0a045'), turned = (pts, n = 30) => new T.LatheGeometry(pts.map(([x, y]) => new T.Vector2(x, y)), n);
  b.add(turned([[0.001, -0.052], [0.014, -0.05], [0.017, -0.04], [0.013, -0.015], [0.015, 0.02], [0.011, 0.04], [0.001, 0.041]]), wood, { p: at(0) }); b.add(turned([[0.001, 0.036], [0.016, 0.038], [0.017, 0.048], [0.012, 0.052], [0.022, 0.058], [0.036, 0.066], [0.043, 0.085], [0.049, 0.115], [0.06, 0.138], [0.073, 0.15], [0.074, 0.157], [0.066, 0.155], [0.05, 0.135], [0.04, 0.1], [0.03, 0.075], [0.001, 0.07]]), brass, { p: at(0) }); b.add(new T.TorusGeometry(0.0725, 0.0045, 8, 34).rotateX(Math.PI / 2), pale, { p: at(0.153) }); b.add(new T.SphereGeometry(0.014, 14, 10), pale, { p: at(0.135) });
  const hands = out.x_lux.filter((p) => p.kind === 'arms'), bell = b.piece('hang', hands.map((p) => ({ ...p, kind: 'hang' })), bones);
  return [own, locks, ribbon, face, out.x_lux, out.y_lux, out.z_lux, bell];
};
