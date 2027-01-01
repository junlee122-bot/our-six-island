// What stays behind when the residents have had something out between themselves (godot/town.gd): a cup on a thick mat, a clacker carved to sound like an old umbrella, a book left open.
// Real sizes in metres; stands on y 0, the front looks to +z.
import * as T from 'three';
import { box, cyl, ball, lathe, sweep } from '../kit.js';
const PI = Math.PI, OAK = '#c39a6b', NUT = '#8a6245', CREAM = '#fbf6ec', CLAY = '#b9785a', TEA = '#c98f4a', NAVY = '#3f5474', RED = '#d8574a', BLUE = '#8fb3c9', LEAF = '#8aa874';
const stool = (b, h, r) => { b.add(cyl(r, r, 0.04, 40), OAK, { p: [0, h - 0.02, 0] }); b.add(new T.TorusGeometry(r - 0.004, 0.012, 8, 44).rotateX(PI / 2), NUT, { p: [0, h - 0.028, 0] }); for (let i = 0; i < 3; i++) { const a = i * 2 * PI / 3 + 0.5; b.add(sweep([[Math.cos(a) * r * 0.6, h - 0.04, Math.sin(a) * r * 0.6], [Math.cos(a) * r * 0.86, 0, Math.sin(a) * r * 0.86]], 0.02, { n: 5 }), NUT); } };
/** Knitted, and twice as thick as it need be: nothing clinks on it. */
const mat = (b, x, y, z, r, c) => { b.add(cyl(r, r, 0.022, 34), c, { p: [x, y + 0.011, z] }); for (let i = 1; i < 5; i++) b.add(new T.TorusGeometry(r * i / 4.4, 0.006, 6, 34).rotateX(PI / 2), i % 2 ? CREAM : c, { p: [x, y + 0.022, z] }); };
const cup = (b, x, y, z, s, c, a) => {
  b.add(lathe([[0, 0], [0.038 * s, 0], [0.05 * s, 0.02 * s], [0.055 * s, 0.09 * s], [0.05 * s, 0.09 * s], [0.045 * s, 0.024 * s], [0, 0.018 * s]], 36), c, { p: [x, y, z] }).add(cyl(0.049 * s, 0.049 * s, 0.004, 32), TEA, { p: [x, y + 0.074 * s, z] });
  b.add(new T.TorusGeometry(0.026 * s, 0.008 * s, 8, 22), c, { p: [x + Math.cos(a) * 0.062 * s, y + 0.047 * s, z - Math.sin(a) * 0.062 * s], r: [0, a, 0] });
};
const cloth = (b, h) => { b.add(box(0.2, 0.012, 0.15, 0.005, 2), '#e9eef0', { p: [0.1, h + 0.006, -0.1], r: [0, 0.35, 0] }); b.add(box(0.2, 0.013, 0.018, 0.002), BLUE, { p: [0.12, h + 0.007, -0.055], r: [0, 0.35, 0] }); };
const race = (b) => { b.add(box(0.5, 0.05, 0.38, 0.015, 2), OAK, { p: [0, 0.4, 0] }); for (const s of [-1, 1]) { b.add(box(0.05, 0.38, 0.34, 0.012), NUT, { p: [s * 0.19, 0.19, 0] }); } b.add(box(0.36, 0.04, 0.05, 0.01), NUT, { p: [0, 0.16, 0] }); };
const page = (b, y, small) => {
  b.add(box(0.33, 0.022, 0.235, 0.006, 2), '#6f8f86', { p: [0, y + 0.011, 0], r: [0, 0.12, 0] });
  for (const s of [-1, 1]) { const c = Math.cos(0.12), n = Math.sin(0.12), at = (x, z, h) => [x * c + z * n, y + h, -x * n + z * c]; b.add(box(0.152, 0.024, 0.215, 0.008, 3), CREAM, { p: at(s * 0.078, 0, 0.032), r: [0, 0.12, s * 0.06] });
    for (let i = 0; i < (s > 0 && small ? 5 : 8); i++) b.add(box(0.108 - (i % 3) * 0.014, 0.0012, 0.0035, 0.0004), '#a79a86', { p: at(s * 0.076 - 0.003 * (i % 3), -0.08 + i * 0.021, 0.0455 + 0.0002 * i), r: [0, 0.12, s * 0.06] }); }
};
const sail = (b, x, y, z, a, s, c) => { const L = 0.17 * s, W = 0.062 * s, H = 0.07 * s, tri = (l) => { const o = []; for (const [p, q, r] of l) o.push([p, q, r], [p, r, q]); const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(o.flat(2), 3)); g.computeVertexNormals(); return g; };
  const k = [0, 0, L * 0.6], q = [0, 0, -L * 0.6], bow = [0, H, L], st = [0, H, -L], l = [-W, H * 0.62, 0], r = [W, H * 0.62, 0], pk = [0, H * 1.8, 0], f = [0, H * 0.45, L * 0.55], e = [0, H * 0.45, -L * 0.55];
  b.add(tri([[k, bow, l], [k, l, q], [q, l, st], [k, r, bow], [k, q, r], [q, st, r], [f, pk, l], [f, r, pk], [e, l, pk], [e, pk, r]]), c, { p: [x, y, z], r: [0, a, 0] }); };
const desk = (b) => { b.add(box(0.58, 0.04, 0.4, 0.012, 2), OAK, { p: [0, 0.48, 0] }); b.add(box(0.5, 0.05, 0.32, 0.01), NUT, { p: [0, 0.445, 0] }); for (const x of [-1, 1]) for (const z of [-1, 1]) b.add(cyl(0.018, 0.024, 0.44, 12), NUT, { p: [x * 0.24, 0.22, z * 0.145] }); };
/** A bit of board somebody has just painted, still wet: bare wood at the end where you may touch it. */
const swatch = (b, x, y, z, a, c) => { const n = Math.sin(a), k = Math.cos(a); b.add(box(0.095, 0.014, 0.15, 0.004, 2), '#dcc19a', { p: [x, y + 0.007, z], r: [0, a, 0] }); b.add(box(0.087, 0.006, 0.108, 0.003, 2), c, { p: [x - n * 0.016, y + 0.0155, z - k * 0.016], r: [0, a, 0] }); };
const SAGE = '#7d9c7a', OCHRE = '#dda64c', LINEN = '#eee6d6';
const peg = (b, x, y, z, a) => { for (const s of [-1, 1]) b.add(box(0.011, 0.014, 0.085, 0.004, 2), '#c98f58', { p: [x + Math.cos(a) * s * 0.0075, y, z - Math.sin(a) * s * 0.0075], r: [0, a + s * 0.05, 0] }); b.add(new T.TorusGeometry(0.012, 0.0025, 6, 16), '#8d9aa0', { p: [x, y, z], r: [0, a, 0] }); };
export const ACROSS = {
  /** Tidied up, and now one of the two colours cannot be seen. */
  swatchshut(b) { desk(b); swatch(b, -0.17, 0.5, 0.02, 0.1, SAGE); swatch(b, 0.15, 0.5, -0.03, -0.12, OCHRE);
    for (const [i, h] of [[0, 0.15], [1, 0.155], [2, 0.145], [3, 0.15]]) b.add(box(0.016, h, 0.24, 0.007, 3), i % 2 ? '#e6dcc9' : LINEN, { p: [0.0 + i * 0.017, 0.5 + h / 2, 0.01], r: [0, 0.06, (i - 1.5) * 0.03] }); b.add(box(0.072, 0.014, 0.245, 0.005, 2), BLUE, { p: [0.026, 0.535, 0.01], r: [0, 0.06, 0] }); },
  /** Spread out again. Where the peg sits the cloth is in use. */
  swatchopen(b) { desk(b); b.add(box(0.5, 0.007, 0.35, 0.003, 2), LINEN, { p: [0.0, 0.5035, 0.01], r: [0, 0.03, 0] }); b.add(box(0.5, 0.008, 0.02, 0.002), BLUE, { p: [0, 0.5038, 0.15], r: [0, 0.03, 0] });
    b.add(box(0.5, 0.13, 0.007, 0.003, 2), LINEN, { p: [0, 0.442, 0.2085], r: [0, 0, 0] }); b.add(box(0.5, 0.012, 0.03, 0.005, 2), LINEN, { p: [0, 0.503, 0.197] }); b.add(box(0.5, 0.018, 0.008, 0.002), BLUE, { p: [0, 0.395, 0.209] });
    swatch(b, -0.09, 0.507, -0.02, 0.08, SAGE); swatch(b, 0.05, 0.507, -0.025, -0.06, OCHRE); peg(b, 0.215, 0.512, 0.135, 0.5); },
  /** Turned over: done? No. Somebody is only reading. */
  cupover(b) { desk(b); page(b, 0.5, false); const y = 0.5; b.add(lathe([[0, 0], [0.05, 0], [0.07, 0.012], [0.066, 0.016], [0, 0.008]], 36), CREAM, { p: [0.225, y, 0.06] });
    b.add(lathe([[0, 0.092], [0.038, 0.092], [0.05, 0.072], [0.055, 0.002], [0.05, 0.002], [0.045, 0.068], [0, 0.074]], 36), CREAM, { p: [0.225, y + 0.01, 0.06] }); b.add(new T.TorusGeometry(0.026, 0.008, 8, 22), CREAM, { p: [0.285, y + 0.055, 0.075], r: [0, -0.25, 0] }); },
  /** Both cups look at the book. */
  cupturn(b) { desk(b); page(b, 0.5, false); for (const [x, z, s, c, a] of [[0.235, 0.085, 1, CREAM, PI - 0.15], [0.232, -0.085, 0.92, CLAY, PI + 0.15]]) { b.add(lathe([[0, 0], [0.05, 0], [0.066, 0.012], [0.062, 0.016], [0, 0.008]], 36), c, { p: [x, 0.5, z] }); cup(b, x, 0.51, z, s, c, a); } },

  acrosscup(b) { stool(b, 0.42, 0.2); mat(b, -0.05, 0.42, 0.03, 0.075, LEAF); cup(b, -0.05, 0.442, 0.03, 1, CREAM, 0.5); cloth(b, 0.42); },
  /** The big one is barley tea, for somebody who orders with one finger. The small one is the host's own. */
  acrosscups(b) { stool(b, 0.42, 0.22); mat(b, -0.085, 0.42, 0.045, 0.092, LEAF); cup(b, -0.085, 0.442, 0.045, 1.35, CLAY, 2.6); mat(b, 0.085, 0.42, 0.07, 0.068, '#d9a98c'); cup(b, 0.085, 0.442, 0.07, 0.9, CREAM, 0.4); cloth(b, 0.42); },
  /** An umbrella rib, a peg and a round face on the inner side: shaken, it clacks as the old handle did. */
  acrossclack(b) {
    b.add(cyl(0.15, 0.17, 0.05, 34), NUT, { p: [0, 0.025, 0] }).add(cyl(0.018, 0.024, 0.86, 14), OAK, { p: [0, 0.47, 0] }).add(ball(0.03, 14, 10), OAK, { p: [0, 0.91, 0] });
    b.add(sweep([[0, 0.87, 0], [0.07, 0.905, 0.02], [0.15, 0.89, 0.04], [0.16, 0.86, 0.045]], 0.011, { n: 14 }), OAK); b.add(sweep([[0.155, 0.87, 0.043], [0.157, 0.82, 0.044], [0.155, 0.77, 0.045]], 0.004, { n: 6 }), RED);
    const P = [0.155, 0.69, 0.045]; b.add(cyl(0.075, 0.075, 0.03, 34).rotateX(PI / 2), '#e0bd8c', { p: P }).add(new T.TorusGeometry(0.075, 0.009, 8, 34), NUT, { p: P });
    for (const s of [-1, 1]) b.add(ball(0.007, 10, 8), '#5a4334', { p: [P[0] + s * 0.024, P[1] + 0.012, P[2] + 0.015], s: [1, 1.2, 0.5] });
    b.add(sweep([[P[0] - 0.026, P[1] - 0.014, P[2] + 0.016], [P[0], P[1] - 0.03, P[2] + 0.017], [P[0] + 0.026, P[1] - 0.014, P[2] + 0.016]], 0.0036, { n: 12 }), '#5a4334');
    for (const [x, l, c] of [[-0.03, 0.12, NUT], [0.005, 0.15, '#b98a5c'], [0.036, 0.11, NUT]]) { b.add(cyl(0.0025, 0.0025, 0.04, 6), CREAM, { p: [P[0] + x, P[1] - 0.09, P[2]] }).add(cyl(0.009, 0.007, l, 10), c, { p: [P[0] + x, P[1] - 0.105 - l / 2, P[2]] }); }
  },
  /** Not shut: one boat is still out, down in the margin. */
  acrossbook(b) { race(b); page(b, 0.425, true); sail(b, 0.105, 0.474, 0.075, 1.2, 0.16, RED); b.add(sweep([[0.0, 0.47, -0.1], [0.01, 0.474, 0.09], [0.02, 0.43, 0.15], [0.03, 0.36, 0.2]], 0.005, { n: 12 }), RED); },
  /** All of them in, the last one too, and the flag laid down. */
  acrossboats(b) {
    race(b); for (const [x, z, a, s, c] of [[-0.15, 0.03, 0.25, 0.62, RED], [-0.02, 0.05, 0.1, 0.6, CREAM], [0.11, 0.02, -0.15, 0.6, BLUE], [0.19, -0.1, 0.5, 0.42, '#f2c14e']]) sail(b, x, 0.426, z, a, s, c);
    b.add(cyl(0.007, 0.007, 0.42, 10).rotateZ(PI / 2), NUT, { p: [-0.02, 0.434, -0.14], r: [0, 0.08, 0] }); b.add(box(0.13, 0.006, 0.09, 0.002), NAVY, { p: [-0.14, 0.43, -0.09], r: [0, 0.08, 0] }); for (let i = 0; i < 3; i++) b.add(box(0.03, 0.007, 0.03, 0.001), CREAM, { p: [-0.18 + i * 0.04, 0.431, -0.105 + (i % 2) * 0.03], r: [0, 0.08, 0] });
  },
};
