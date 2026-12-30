// The flock of the laughing pasture, and what 몽글's five stories leave behind. Sheep stand on y 0, noses at +z, and are put together
// in godot/flock.gd: a body, a head that nods on its neck, four short legs.
import * as T from 'three';
import { box, cyl, ball, lathe, sweep, place } from '../kit.js';
const PI = Math.PI, V = (x, y, z) => new T.Vector3(x, y, z);
const MILK = { wool: '#fffdf8', fold: '#fbeedd', face: '#f3d5bb', ear: '#ecc4a8' }, COCOA = { wool: '#b09080', fold: '#9a7b6d', face: '#f6dcc6', ear: '#c79d88' }, SKY = { wool: '#ffffff', fold: '#c3d8e6' }, PINK = '#f2a49a', LASH = '#44302a';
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
/** Paints a shape point by point: f(x, y, z) gives the colour, before it is put in its place. */
const painted = (b, g, f, t, bucket = 'clay') => { const P = g.attributes.position, C = new Float32Array(P.count * 3), c = new T.Color(); for (let i = 0; i < P.count; i++) f(P.getX(i), P.getY(i), P.getZ(i), c).toArray(C, i * 3); g.deleteAttribute('uv'); g.setAttribute('color', new T.BufferAttribute(C, 3)); place(g, t); (b.parts[bucket] ??= []).push(g.index ? g.toNonIndexed() : g); };
const ss = (a, b, v) => { const t = Math.min(1, Math.max(0, (v - a) / (b - a))); return t * t * (3 - 2 * t); }, hue = (h) => new T.Color(h);
/** The neck is at 0. A sheep's own face, and a mild one: two small round eyes far apart and low, a painted blush, a small smile. */
const EYE = [0.092, -0.014, 0.0155, 0.0185]; // how far apart, how low, half as wide, half as tall
const head = (b, asleep, col) => { const f = [0, 0.075, 0.13], R = [0.172, 0.15, 0.14];
  const on = (x, y, out = 0) => [f[0] + x, f[1] + y, f[2] + R[2] * Math.sqrt(Math.max(0, 1 - (x / R[0]) ** 2 - (y / R[1]) ** 2)) + out];
  const skin = hue(col.face), blush = hue('#f4a08f'), light = hue(col.face).lerp(hue('#fff4e8'), 0.32);
  painted(b, ball(1, 72, 52), (x, y, z, c) => { const X = x * R[0], Y = y * R[1]; c.copy(skin); if (z > 0) { c.lerp(light, 0.8 * (1 - ss(0.3, 1, Math.hypot(X / 0.088, (Y + 0.05) / 0.062)))); c.lerp(blush, 0.62 * (1 - ss(0.15, 1, Math.hypot((Math.abs(X) - 0.115) / 0.036, (Y + 0.055) / 0.024)))); } return c; }, { p: f, s: R });
  painted(b, ball(1, 40, 28), (x, y, z, c) => c.copy(skin).lerp(light, 0.8 * ss(-0.1, 0.55, z)), { p: [0, 0.024, 0.212], s: [0.068, 0.044, 0.06] });
  wool(b, [0, 0.135, 0.075], [0.206, 0.158, 0.166], 20, col, { amp: 0.24, turn: 1.1, fine: 12 }); wool(b, [0, 0.232, 0.155], [0.112, 0.07, 0.078], 9, col, { amp: 0.28, fine: 8 });
  for (const s of [-1, 1]) {
    painted(b, ball(1, 30, 22), (x, y, z, c) => c.set(col.ear).lerp(hue(PINK), 0.85 * ss(0.35, 0.75, z) * (1 - ss(0.55, 0.95, Math.abs(x)))), { p: [s * 0.225, 0.07, 0.075], s: [0.09, 0.03, 0.05], r: [0.25, 0, s * -0.5] });
    const [ex, ey, w, h] = EYE, a = Math.asin(ex / R[0]) * 0.72, at = (u, v, out) => on(s * ex + u * w, ey + v * h, out);
    if (asleep) b.add(sweep(Array.from({ length: 13 }, (_, i) => { const q = (i / 12 - 0.5) * 2.4; return at(Math.sin(q) * 1.45, 0.3 - 0.95 * Math.cos(q), 0.0022); }), 0.0038, { n: 7 }), LASH, {}, 'gloss');
    else { b.add(ball(1, 26, 20), LASH, { p: at(0, 0, -0.002), s: [w, h, 0.0085], r: [0, s * a, 0] }, 'gloss'); b.add(ball(1, 12, 9), '#ffffff', { p: at(-0.24, 0.36, 0.0056), s: [0.0042, 0.0042, 0.0018], r: [0, s * a, 0] }, 'gloss'); }
    b.add(sweep(Array.from({ length: 10 }, (_, i) => { const a = (i / 9) * 2.6, x = 0.0115 * (1 - Math.cos(a)); return [s * x, 0.0135 - 0.0085 * Math.sin(a), 0.2722 - x * x * 14]; }), 0.0026, { n: 7 }), '#9a5f50', {}, 'clay'); }
  b.add(ball(1, 20, 14), '#dd8f82', { p: [0, 0.036, 0.2685], s: [0.0145, 0.0095, 0.007] }, 'clay'); };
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
  // two shoes stood here, toes to +z
  soles(b) { for (const s of [-1, 1]) for (const [z, w, l] of [[0.03, 0.036, 0.05], [-0.055, 0.028, 0.028]]) b.add(ball(1, 14, 8), '#8a6f4e', { p: [s * 0.062, 0.003, z], s: [w, 0.0035, l], r: [0, s * 0.12, 0] }); },
  // clouds that look like it: noses at +z
  cloudsheep(b) { wool(b, [0, 0.42, -0.02], [0.33, 0.28, 0.46], 24, SKY, { amp: 0.42 }); wool(b, [0, 0.62, 0.42], [0.2, 0.18, 0.2], 11, SKY, { amp: 0.34, fine: 9 }); for (const s of [-1, 1]) { wool(b, [s * 0.2, 0.62, 0.38], [0.1, 0.05, 0.06], 5, SKY, { amp: 0.2, fine: 6 }); for (const z of [0.2, -0.24]) wool(b, [s * 0.15, 0.13, z], [0.075, 0.13, 0.075], 6, SKY, { amp: 0.24, fine: 6 }); } wool(b, [0, 0.5, -0.48], [0.1, 0.09, 0.1], 7, SKY, { amp: 0.3, fine: 6 }); },
  cloudtuft(b) { wool(b, [0, 0.4, 0], [0.24, 0.17, 0.34], 13, SKY, { amp: 0.44, fine: 10 }); },
  cloudlamb(b) { wool(b, [0, 0.4, 0], [0.24, 0.19, 0.3], 16, SKY, { amp: 0.4, fine: 10 }); wool(b, [0, 0.58, 0.32], [0.17, 0.16, 0.17], 9, SKY, { amp: 0.32, fine: 8 }); for (const s of [-1, 1]) { wool(b, [s * 0.17, 0.57, 0.29], [0.085, 0.042, 0.05], 5, SKY, { amp: 0.2, fine: 5 }); for (const z of [0.17, -0.17]) wool(b, [s * 0.12, 0.13, z], [0.06, 0.14, 0.06], 6, SKY, { amp: 0.22, fine: 6 }); } },
  // the night pen: rails like the pasture's own, and a gate hung at x 0
  penrail(b) { for (const x of [-0.72, 0.72]) b.add(cyl(0.05, 0.06, 1.0, 9), '#8f6440', { p: [x, 0.45, 0] }, 'clay', 0.03); for (const y of [0.38, 0.72]) b.add(box(1.52, 0.09, 0.05, 0.02), '#a8743f', { p: [0, y, 0.05] }, 'clay', 0.03); },
  pengate(b) { for (const y of [0.26, 0.5, 0.76]) b.add(box(1.36, 0.085, 0.045, 0.02), '#b9834a', { p: [0.74, y, 0] }, 'clay', 0.02); for (const x of [0.12, 1.36]) b.add(box(0.09, 0.66, 0.06, 0.02), '#a8743f', { p: [x, 0.51, 0.012] }); const l = Math.hypot(1.2, 0.46); b.add(box(l, 0.07, 0.035, 0.015), '#a8743f', { p: [0.74, 0.51, -0.03], r: [0, 0, 0.366] }); for (const y of [0.3, 0.72]) b.add(cyl(0.022, 0.022, 0.1, 10), '#5d5149', { p: [0.04, y, 0] }, 'metal'); b.add(cyl(0.02, 0.02, 0.17, 12), '#7a5636', { p: [1.28, 0.76, 0.09] }); for (const y of [0.69, 0.83]) b.add(cyl(0.012, 0.012, 0.07, 8).rotateX(PI / 2), '#5d5149', { p: [1.28, y, 0.055] }, 'metal'); },
  gatepost(b) { b.add(cyl(0.065, 0.075, 1.16, 12), '#8f6440', { p: [0, 0.53, 0] }, 'clay', 0.02); b.add(ball(0.078, 16, 10), '#a8743f', { p: [0, 1.12, 0], s: [1, 0.7, 1] }); },
  glint(b) { for (const r of [0, PI / 2]) b.add(box(0.13, 0.014, 0.014, 0.006), '#fff3c4', { p: [0, 0, 0], r: [0, 0, r + 0.2] }, 'gem'); b.add(ball(0.02, 10, 8), '#fffbe6', {}, 'gem'); },
  // furniture: a cushion clipped from the whole flock
  cloudseat(b) { wool(b, [0, 0.105, 0], [0.36, 0.125, 0.31], 30, MILK); },
};
void cyl;
