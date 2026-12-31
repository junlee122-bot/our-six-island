// One bowl of carrot soup for two (godot/supper.gd): the mat by the pasture, the low tray on it, and the soup itself.
// Real sizes in metres, on y 0.
import * as T from 'three';
import { box, cyl, ball, blob, lathe, sweep } from '../kit.js';
const PI = Math.PI, OAK = '#c79a6c', NUT = '#8a6245', STRAW = ['#e2cc94', '#d9c088', '#ead7a4'], BLUE = '#6f94b8', CREAM = '#fbf1de', LEAF = '#7fae52';
const bowl = (b, x, y, z, c, s = 1) => { b.add(lathe([[0, 0], [0.05, 0], [0.055, 0.014], [0.105, 0.05], [0.122, 0.095], [0.113, 0.097], [0.095, 0.055], [0, 0.03]], 34), c, { p: [x, y, z], s }, 'gloss'); b.add(new T.TorusGeometry(0.1175, 0.005, 7, 38).rotateX(PI / 2), '#eef0e6', { p: [x, y + 0.097 * s, z], s }, 'gloss'); };
const soup = (b, x, y, z, s = 1) => { b.add(cyl(0.104, 0.1, 0.006, 34), '#ee9a4d', { p: [x, y + 0.078 * s, z], s }, 'gloss'); b.add(new T.TorusGeometry(0.045, 0.006, 7, 30, PI * 1.5).rotateX(PI / 2), CREAM, { p: [x, y + 0.081 * s, z], s: [s, s * 0.35, s] }, 'gloss'); for (let i = 0; i < 4; i++) { const a = i * 1.7 + 0.5; b.add(cyl(0.017, 0.017, 0.008, 14), '#e27a2e', { p: [x + Math.cos(a) * 0.066 * s, y + 0.083 * s, z + Math.sin(a) * 0.066 * s], s, r: [0.12, 0, 0.1] }); } for (let i = 0; i < 3; i++) b.add(ball(0.011, 9, 7), LEAF, { p: [x + 0.012 * (i - 1) * s, y + 0.085 * s, z + (0.01 - 0.012 * (i % 2)) * s], s: [1.3, 0.4, 0.8], r: [0, i * 1.9, 0] }); };
export const SUPPER = {
  carrotsoup(b) { bowl(b, 0, 0, 0, '#e8c99a'); soup(b, 0, 0, 0); },
  /** Woven by hand: broad straw bands, a blue hem, and one corner that the sheep have been at. */
  picnic(b) {
    const W = 2.5, D = 2.0, n = 14, m = 11;
    b.add(box(W, 0.016, D, 0.008), '#cdb277', { p: [0, 0.012, 0] });
    for (let i = 0; i < n; i++) for (let k = 0; k < m; k++) if (!(i > n - 2 && k > m - 2)) b.add(box(W / n - 0.012, 0.012, D / m - 0.012, 0.005), STRAW[(i * 2 + k * 3) % 3], { p: [-W / 2 + (i + 0.5) * W / n, 0.022 + ((i + k) % 2) * 0.004, -D / 2 + (k + 0.5) * D / m] });
    for (const s of [-1, 1]) { b.add(box(W + 0.06, 0.03, 0.07, 0.012, 2), BLUE, { p: [0, 0.018, s * D / 2] }); b.add(box(0.07, 0.03, D + 0.04, 0.012, 2), BLUE, { p: [s * W / 2, 0.018, 0] }); }
    for (let i = 0; i < 12; i++) b.add(box(0.07, 0.006, 0.02, 0.003), CREAM, { p: [-1.15 + i * 0.21, 0.036, D / 2], r: [0, 0.4, 0] }); for (let i = 0; i < 6; i++) b.add(sweep([[W / 2 - 0.05, 0.03, D / 2 - 0.1 + i * 0.022], [W / 2 + 0.05 + 0.02 * (i % 3), 0.04, D / 2 - 0.08 + i * 0.03], [W / 2 + 0.11 + 0.02 * (i % 2), 0.012, D / 2 - 0.1 + i * 0.045]], 0.004, { n: 5 }), STRAW[i % 3]);
    for (const [x, z, r, c] of [[-0.62, 0.28, 0.1, '#8fae9a'], [0.62, 0.28, -0.12, '#d9a998']]) { b.add(box(0.44, 0.075, 0.42, 0.035, 3), c, { p: [x, 0.062, z], r: [0, r, 0] }); b.add(ball(0.018, 12, 8), CREAM, { p: [x, 0.102, z], s: [1, 0.4, 1] }); }
  },
  /** A tray on four short legs, a cloth that is a little too long for it, and a jug with a flower out of the field. */
  lowtray(b) {
    b.add(cyl(0.36, 0.35, 0.028, 44), OAK, { p: [0, 0.2, 0], s: [1.25, 1, 0.86] }); b.add(new T.TorusGeometry(0.36, 0.016, 8, 52).rotateX(PI / 2), NUT, { p: [0, 0.22, 0], s: [1.25, 1, 0.86] }); for (const s of [-1, 1]) for (const q of [-1, 1]) b.add(cyl(0.026, 0.02, 0.19, 12), NUT, { p: [s * 0.27, 0.095, q * 0.18], r: [q * 0.1, 0, -s * 0.12] });
    b.add(box(0.26, 0.006, 0.6, 0.003), '#f3e6cc', { p: [0.02, 0.218, 0] }); for (const q of [-1, 1]) b.add(box(0.26, 0.006, 0.09, 0.003), BLUE, { p: [0.02, 0.2185, q * 0.2] });
    b.add(lathe([[0, 0], [0.036, 0], [0.05, 0.03], [0.045, 0.075], [0.026, 0.1], [0.034, 0.118], [0.028, 0.118], [0.02, 0.1], [0, 0.09]], 28), BLUE, { p: [0.03, 0.222, -0.17] }, 'gloss'); b.add(sweep([[0.03, 0.31, -0.17], [0.05, 0.38, -0.175], [0.045, 0.43, -0.16]], 0.005, { n: 6 }), LEAF); for (let i = 0; i < 8; i++) { const a = i * PI / 4; b.add(ball(0.016, 10, 7), '#fffaf0', { p: [0.045 + Math.cos(a) * 0.024, 0.44, -0.155 + Math.sin(a) * 0.024], s: [1.1, 0.35, 0.8], r: [0, -a, 0] }); } b.add(ball(0.013, 10, 8), '#f2c14e', { p: [0.045, 0.446, -0.155] });
  },
};
