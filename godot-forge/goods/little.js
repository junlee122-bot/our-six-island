// Hats and bags for the friends (godot/trinket.gd). A hat is drawn from the neck joint up, z ahead; a bag from the middle of its back, z away from whoever carries it.
// Straps and belts are not here: they are laid over whatever is worn at the moment.
import * as T from 'three';
import { box, cyl, ball, sweep } from '../kit.js';
const PI = Math.PI, BRASS = '#d0a94e', CREAM = '#f3ead6';
const grid = (nu, nv, f, flip = false) => { const pos = [], idx = []; for (let v = 0; v <= nv; v++) for (let u = 0; u <= nu; u++) pos.push(...f(u / nu, v / nv)); for (let v = 0; v < nv; v++) for (let u = 0; u < nu; u++) { const a = v * (nu + 1) + u, b = a + 1, c = a + nu + 1, d = c + 1; idx.push(...(flip ? [a, c, b, b, c, d] : [a, b, c, b, d, c])); } const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals(); return g; };
/** How a hat sits: the same three numbers are in trinket.gd (CAPS), where the hair under it is laid flat. */
const SIT = { p: [0, 0.368, -0.012], r: [-0.15, 0, 0] }, R = [0.398, 0.276, 0.402];
const dome = (k, seam = 0) => (u, v) => { const a = u * 2 * PI, e = v * PI / 2, s = Math.min(1, Math.cos(e) * 1.6); let near = 9; for (let i = 0; i < 6; i++) { const d = Math.abs(((a - (i / 6) * 2 * PI - PI / 6 + 3 * PI) % (2 * PI)) - PI); near = Math.min(near, d); } const r = k * (1 - seam * s * Math.exp(-((near / 0.045) ** 2))), w = Math.cos(e) ** 0.66; return [Math.sin(a) * w * R[0] * r, Math.sin(e) * R[1] * r, Math.cos(a) * w * R[2] * r]; };
export const LITTLE = {
  w_cap_shore(b) { // a soft cap with a short peak and one line of stitching that goes up and down like water
    const c = '#527c90', d = '#436a7d';
    b.add(grid(96, 18, dome(1, 0.014)), c, SIT); b.add(grid(48, 10, dome(0.975), true), '#3b5c6c', SIT);
    const rim = (k, y) => (u) => [Math.sin(u) * R[0] * k, y, Math.cos(u) * R[2] * k], loop = (k, y, n = 72) => Array.from({ length: n + 1 }, (_, i) => rim(k, typeof y === 'function' ? y((i / n) * 2 * PI) : y)((i / n) * 2 * PI));
    b.add(grid(96, 1, (u, v) => rim(1.006, v * 0.05 - 0.004)(u * 2 * PI)), d, SIT); b.add(sweep(loop(0.993, -0.004), 0.0095, { n: 8, caps: false }), d, SIT);
    b.add(sweep(loop(1.008, (a) => 0.024 + 0.0075 * Math.sin(a * 22), 264), 0.0032, { n: 6, caps: false }), CREAM, SIT);
    b.add(ball(0.021, 14, 8), d, { p: [0, SIT.p[1] + Math.cos(0.15) * R[1], SIT.p[2] - Math.sin(0.15) * R[1]], s: [1, 0.55, 1], r: SIT.r });
    const wide = 1.02, peak = (off, sh) => (u, v) => { const a = (u * 2 - 1) * wide, k = Math.cos((u * 2 - 1) * PI / 2) ** 0.55, out = 0.15 * k * v, side = Math.sin(a) ** 2; return [Math.sin(a) * (R[0] * (0.985 + sh) + out * 0.62), off - 0.012 - v * v * 0.08 * k - side * (0.03 + 0.03 * v), Math.cos(a) * (R[2] * (0.985 + sh)) + out]; };
    b.add(grid(44, 7, peak(0.013, 0)), c, SIT); b.add(grid(44, 7, peak(0, 0), true), d, SIT);
    b.add(sweep(Array.from({ length: 45 }, (_, i) => peak(0.0065, 0)(i / 44, 1)), 0.0078, { n: 8 }), d, SIT);
  },
  w_bag_pocket(b) { // a flat half moon with one button
    const c = '#af7146', half = (w, h, n = 22) => { const s = new T.Shape(); s.moveTo(-w, 0.012); s.quadraticCurveTo(-w, 0.03, -w + 0.02, 0.03); s.lineTo(w - 0.02, 0.03); s.quadraticCurveTo(w, 0.03, w, 0.012); for (let i = 1; i <= n; i++) { const a = (i / n) * PI; s.lineTo(Math.cos(a) * w, 0.012 - Math.sin(a) ** 0.8 * h); } return s; }, ex = (s, z, bv) => new T.ExtrudeGeometry(s, { depth: z, bevelEnabled: true, bevelSize: bv, bevelThickness: bv, bevelSegments: 4, curveSegments: 14 });
    b.add(ex(half(0.083, 0.105), 0.024, 0.014), c, { p: [0, 0, 0.014] }); b.add(ex(half(0.086, 0.058), 0.006, 0.006), '#9a5f39', { p: [0, 0.004, 0.049] });
    const edge = Array.from({ length: 27 }, (_, i) => { const a = (i / 26) * PI; return [Math.cos(a) * 0.08, 0.014 - Math.sin(a) ** 0.8 * 0.052, 0.0618]; }); for (let i = 0; i < 26; i += 2) b.add(sweep([edge[i], edge[i + 1]], 0.0017, { n: 5 }), CREAM);
    b.add(cyl(0.0145, 0.0155, 0.008, 20).rotateX(PI / 2), CREAM, { p: [0, -0.031, 0.066] }, 'gloss'); for (const x of [-0.0045, 0.0045]) b.add(cyl(0.0022, 0.0022, 0.002, 8).rotateX(PI / 2), '#8a5a3a', { p: [x, -0.031, 0.0703] });
    b.add(box(0.13, 0.03, 0.014, 0.005), '#8a5433', { p: [0, 0.02, 0.006] });
  },
  w_bag_blue(b) { // the night boat: a square flap and an anchor drawn in thread
    const c = '#415565', f = '#4d6577', L = '#8a5a3c';
    b.add(box(0.27, 0.27, 0.105, 0.035, 4), c, { p: [0, 0, 0.053] }); b.add(box(0.272, 0.05, 0.109, 0.024, 3), L, { p: [0, -0.112, 0.0535] });
    b.add(box(0.19, 0.1, 0.03, 0.014, 3), '#394b5a', { p: [0, -0.052, 0.112] });
    b.add(box(0.284, 0.022, 0.125, 0.011, 3), f, { p: [0, 0.135, 0.058] }); b.add(box(0.284, 0.185, 0.018, 0.009, 3), f, { p: [0, 0.052, 0.124], r: [-0.035, 0, 0] });
    const z = 0.1355, t = (p, r = 0.0034) => b.add(sweep(p.map(([x, y]) => [x, y + 0.062, z + (0.062 - y) * 0.0]), r, { n: 6 }), CREAM); t([[0, 0.034], [0, -0.045]]); t([[-0.022, 0.018], [0.022, 0.018]]); t(Array.from({ length: 13 }, (_, i) => { const a = PI + (i / 12) * PI; return [Math.cos(a) * 0.042, -0.006 + Math.sin(a) * 0.04]; })); t(Array.from({ length: 13 }, (_, i) => { const a = (i / 12) * 2 * PI; return [Math.sin(a) * 0.0095, 0.043 + Math.cos(a) * 0.0095]; }), 0.003); for (const s of [-1, 1]) t([[s * 0.053, -0.013], [s * 0.042, -0.003], [s * 0.032, -0.016]]);
    b.add(box(0.022, 0.05, 0.008, 0.003), L, { p: [0, -0.052, 0.135] }); b.add(box(0.034, 0.022, 0.011, 0.004), BRASS, { p: [0, -0.058, 0.136] }, 'gloss');
    b.add(sweep([[-0.035, 0.142, 0.03], [-0.03, 0.172, 0.03], [0, 0.182, 0.03], [0.03, 0.172, 0.03], [0.035, 0.142, 0.03]], 0.0075, { n: 8 }), L);
  },
};
