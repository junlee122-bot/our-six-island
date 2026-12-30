// The flock of the laughing pasture, and what 몽글's five stories leave behind. Sheep stand on y 0, noses at +z, and are put together
// in godot/flock.gd: a body, a head that nods on its neck, four short legs.
import * as T from 'three';
import { box, cyl, ball, lathe, sweep } from '../kit.js';
const PI = Math.PI, V = (x, y, z) => new T.Vector3(x, y, z);
const MILK = { wool: '#fffdf8', fold: '#fbeedd', face: '#f3d5bb', ear: '#ecc4a8' }, COCOA = { wool: '#b09080', fold: '#9a7b6d', face: '#f6dcc6', ear: '#c79d88' }, PINK = '#f2a49a', DARK = '#2f2422';
/** A cloud of wool in one piece: big soft puffs that run into one another, with warm folds instead of dark cracks. */
const wool = (b, c, r, n, col, { amp = 0.25, wide = 0.8, turn = 0.4, fine = 14 } = {}) => {
  const g = new T.IcosahedronGeometry(1, fine), P = g.attributes.position, tops = Array.from({ length: n }, (_, i) => { const y = 1 - (2 * (i + 0.5)) / n, q = Math.sqrt(1 - y * y), a = i * 2.39996 + turn; return [V(Math.cos(a) * q, y, Math.sin(a) * q), 0.86 + 0.28 * ((i * 0.618) % 1)]; });
  const w = Math.sqrt((4 * PI) / n) * wide, d = V(), puff = (d) => { let sum = 0; for (const [t, k] of tops) { const a = Math.acos(Math.min(1, d.dot(t))) / (w * k); if (a < 1) sum += Math.exp(14 * Math.sqrt(1 - a * a) * k) - 1; } return Math.log(1 + sum) / 14; };
  const at = (d) => { const h = puff(d), k = 1 - amp * 0.5 + amp * h; return [V(c[0] + d.x * r[0] * k, c[1] + d.y * r[1] * k, c[2] + d.z * r[2] * k), h]; };
  const N = new Float32Array(P.count * 3), C = new Float32Array(P.count * 3), hi = new T.Color(col.wool), lo = new T.Color(col.fold), mix = new T.Color(), u = V(), v = V(), x = V(), y = V();
  for (let i = 0; i < P.count; i++) { d.fromBufferAttribute(P, i).normalize(); const [p, h] = at(d); u.set(-d.z, 0.001, d.x).normalize(); v.crossVectors(d, u).normalize();
    x.copy(at(u.clone().multiplyScalar(0.03).add(d).normalize())[0]).sub(p); y.copy(at(v.clone().multiplyScalar(0.03).add(d).normalize())[0]).sub(p); const m = x.cross(y).normalize(); if (m.dot(d) < 0) m.negate();
    m.lerp(V(d.x / r[0], d.y / r[1], d.z / r[2]).normalize(), 0.62).normalize(); m.toArray(N, i * 3); mix.lerpColors(lo, hi, Math.min(1, Math.max(0, (h - 0.3) / 0.5))).toArray(C, i * 3); P.setXYZ(i, p.x, p.y, p.z); }
  g.deleteAttribute('uv'); g.setAttribute('normal', new T.BufferAttribute(N, 3)); g.setAttribute('color', new T.BufferAttribute(C, 3)); (b.parts.wool ??= []).push(g.index ? g.toNonIndexed() : g); };
const body = (b, col) => { wool(b, [0, 0.345, -0.01], [0.3, 0.256, 0.298], 36, col); wool(b, [0, 0.4, -0.31], [0.088, 0.082, 0.08], 7, col, { amp: 0.2, fine: 6 }); };
/** The neck is at 0. A big round face, low wide eyes, a cap of wool, ears that hang out sideways. */
const head = (b, asleep, col) => { const f = [0, 0.075, 0.13], R = [0.172, 0.152, 0.142];
  const on = (x, y, out = 0) => [f[0] + x, f[1] + y, f[2] + R[2] * Math.sqrt(Math.max(0, 1 - (x / R[0]) ** 2 - (y / R[1]) ** 2)) + out];
  b.add(ball(1, 32, 22), col.face, { p: f, s: R }, 'clay'); b.add(ball(1, 28, 20), col.face, { p: [0, 0.03, 0.222], s: [0.083, 0.058, 0.066] }, 'clay');
  wool(b, [0, 0.135, 0.075], [0.206, 0.158, 0.166], 20, col, { amp: 0.24, turn: 1.1, fine: 12 }); wool(b, [0, 0.232, 0.155], [0.112, 0.07, 0.078], 9, col, { amp: 0.28, fine: 8 });
  for (const s of [-1, 1]) {
    b.add(ball(1, 22, 16), col.ear, { p: [s * 0.225, 0.075, 0.075], s: [0.092, 0.03, 0.05], r: [0.25, 0, s * -0.42] }, 'clay'); b.add(ball(1, 18, 12), PINK, { p: [s * 0.23, 0.0765, 0.0985], s: [0.066, 0.02, 0.034], r: [0.25, 0, s * -0.42] }, 'clay');
    const e = on(s * 0.083, -0.008, -0.004), t = Math.asin(0.083 / R[0]) * 0.8;
    if (asleep) b.add(sweep(Array.from({ length: 11 }, (_, i) => { const a = (i / 10 - 0.5) * 2.5, x = s * 0.083 + 0.031 * Math.sin(a); return on(x, -0.002 - 0.02 * Math.cos(a), 0.003); }), 0.0058, { n: 7 }), DARK, {}, 'gloss');
    else { b.add(ball(1, 26, 20), DARK, { p: e, s: [0.032, 0.041, 0.014], r: [0, s * t, 0] }, 'gloss');
      const n = V(Math.sin(s * t), 0, Math.cos(t)), side = V(Math.cos(t), 0, -Math.sin(s * t)), dot = (x, y, r) => b.add(ball(1, 14, 10), '#ffffff', { p: [e[0] + n.x * 0.0125 + side.x * x, e[1] + y, e[2] + n.z * 0.0125 + side.z * x], s: [r, r, r * 0.4], r: [0, s * t, 0] }, 'gloss'); dot(0.0095, 0.016, 0.0108); dot(-0.0105, -0.015, 0.0054); }
    b.add(ball(1, 18, 12), '#f7a99c', { p: on(s * 0.112, -0.056, -0.002), s: [0.03, 0.018, 0.009], r: [0.3, s * 0.8, 0] }, 'clay');
    b.add(sweep(Array.from({ length: 10 }, (_, i) => { const a = (i / 9) * 2.75, x = 0.0145 * (1 - Math.cos(a)); return [s * x, 0.0225 - 0.0125 * Math.sin(a), 0.2885 - x * x * 9]; }), 0.0034, { n: 7 }), '#8a5a4e', {}, 'clay'); }
  b.add(ball(1, 18, 12), '#e08b80', { p: [0, 0.046, 0.283], s: [0.0185, 0.0125, 0.0095] }, 'clay'); };
const bell = (b, metal, clean) => { b.add(lathe([[0.012, 0.092], [0.03, 0.086], [0.042, 0.055], [0.05, 0.018], [0.06, 0.004], [0.057, 0], [0.046, 0.016], [0.036, 0.05], [0, 0.078]], 26), metal, {}, clean ? 'metal' : 'clay'); b.add(ball(0.013, 12, 9), clean ? '#8a6a3a' : '#5d4a38', { p: [0, 0.004, 0] }); b.add(new T.TorusGeometry(0.014, 0.0042, 7, 18), clean ? '#b98f4e' : '#6d5a48', { p: [0, 0.103, 0] }); };
export const FLOCK = {
  sheep(b) { body(b, MILK); }, sheep_b(b) { body(b, COCOA); },
  sheep_h(b) { head(b, false, MILK); }, sheep_z(b) { head(b, true, MILK); }, sheep_bh(b) { head(b, false, COCOA); }, sheep_bz(b) { head(b, true, COCOA); },
  sheep_leg(b) { b.add(lathe([[0.03, 0], [0.043, -0.05], [0.043, -0.15], [0.047, -0.2]], 18), '#f0cdb2', {}, 'clay'); b.add(lathe([[0, -0.235], [0.044, -0.235], [0.053, -0.222], [0.05, -0.192], [0, -0.19]], 18), '#7a5a4e', {}, 'clay'); },
  bell(b) { bell(b, '#d9ab5c', true); b.add(sweep([[0, 0.11, 0], [0.03, 0.128, 0.004], [0.052, 0.1, 0.01]], 0.0055, { n: 6 }), '#7f9a86'); },
  bell_mud(b) { bell(b, '#8d7656', false); for (let i = 0; i < 14; i++) { const a = i * 2.4, y = 0.012 + (i % 5) * 0.014; b.add(ball(0.011 + (i % 3) * 0.004, 8, 6), i % 2 ? '#6d5642' : '#7b634b', { p: [Math.cos(a) * (0.056 - y * 0.32), y, Math.sin(a) * (0.056 - y * 0.32)], s: [1, 0.8, 1] }); } },
  // a strip of sage cloth wound round a handle, the tails tied
  wrap(b) { for (let i = 0; i < 6; i++) b.add(new T.TorusGeometry(0.031, 0.0115, 8, 22).rotateX(PI / 2), i % 2 ? '#7f9a86' : '#8fa995', { p: [0, i * 0.0185, 0], r: [0.13, 0, 0.1] }); b.add(ball(0.018, 12, 9), '#7f9a86', { p: [0, 0.05, 0.043] }); for (const s of [-1, 1]) b.add(box(0.026, 0.11, 0.006, 0.003, 2), '#8fa995', { p: [s * 0.022, -0.008, 0.05], r: [0.1, 0, s * 0.3] }); },
  // grass someone has lain on: pressed flat, all one way round
  nest(b) { for (let i = 0; i < 70; i++) { const a = i * 2.4, r = 0.09 + 0.33 * Math.sqrt((i * 0.618) % 1), g = new T.ConeGeometry(0.02, 0.24, 4).scale(1, 1, 0.25).rotateX(PI / 2 - 0.09); b.add(g, ['#7fa452', '#90b55e', '#a3c26c'][i % 3], { p: [Math.cos(a) * r, 0.022, Math.sin(a) * r], r: [0, -a + 0.35, 0] }); } },
  prints(b) { for (let i = 0; i < 9; i++) for (const s of [-1, 1]) for (const e of [-1, 1]) b.add(ball(1, 9, 6), '#8a6f4e', { p: [s * 0.075 + e * 0.013 + Math.sin(i * 0.7) * 0.08, 0.003, i * 0.3 + (s > 0 ? 0.15 : 0)], s: [0.012, 0.0035, 0.026], r: [0, e * 0.18, 0] }); },
  // the night pen: rails like the pasture's own, and a gate hung at x 0
  penrail(b) { for (const x of [-0.72, 0.72]) b.add(cyl(0.05, 0.06, 1.0, 9), '#8f6440', { p: [x, 0.45, 0] }, 'clay', 0.03); for (const y of [0.38, 0.72]) b.add(box(1.52, 0.09, 0.05, 0.02), '#a8743f', { p: [0, y, 0.05] }, 'clay', 0.03); },
  pengate(b) { for (const y of [0.26, 0.5, 0.76]) b.add(box(1.36, 0.085, 0.045, 0.02), '#b9834a', { p: [0.74, y, 0] }, 'clay', 0.02); for (const x of [0.12, 1.36]) b.add(box(0.09, 0.66, 0.06, 0.02), '#a8743f', { p: [x, 0.51, 0.012] }); const l = Math.hypot(1.2, 0.46); b.add(box(l, 0.07, 0.035, 0.015), '#a8743f', { p: [0.74, 0.51, -0.03], r: [0, 0, 0.366] }); for (const y of [0.3, 0.72]) b.add(cyl(0.022, 0.022, 0.1, 10), '#5d5149', { p: [0.04, y, 0] }, 'metal'); b.add(cyl(0.02, 0.02, 0.17, 12), '#7a5636', { p: [1.28, 0.76, 0.09] }); for (const y of [0.69, 0.83]) b.add(cyl(0.012, 0.012, 0.07, 8).rotateX(PI / 2), '#5d5149', { p: [1.28, y, 0.055] }, 'metal'); },
  gatepost(b) { b.add(cyl(0.065, 0.075, 1.16, 12), '#8f6440', { p: [0, 0.53, 0] }, 'clay', 0.02); b.add(ball(0.078, 16, 10), '#a8743f', { p: [0, 1.12, 0], s: [1, 0.7, 1] }); },
  glint(b) { for (const r of [0, PI / 2]) b.add(box(0.13, 0.014, 0.014, 0.006), '#fff3c4', { p: [0, 0, 0], r: [0, 0, r + 0.2] }, 'gem'); b.add(ball(0.02, 10, 8), '#fffbe6', {}, 'gem'); },
  // furniture: a cushion clipped from the whole flock
  cloudseat(b) { wool(b, [0, 0.105, 0], [0.36, 0.125, 0.31], 30, MILK); },
};
void cyl;
