// The line behind the shops in October (godot/harvest.gd): poles in the colours of the season, a frame that turns, the strips a name is written on,
// the boards 뚜깡 puts behind them when the name grows, his table, and what has been brought in from the fields. Real sizes in metres, on y 0; what hangs has its upper edge at the origin.
import * as T from 'three';
import { box, cyl, ball, cap, lathe, sweep } from '../kit.js';
const PI = Math.PI, OAK = '#c39a6b', NUT = '#8a6245', BRASS = '#d9a441', CREAM = '#fff8e8', STRAW = '#dcb96c', ORANGE = '#ec8a3c', PUMP = '#e39a3a', LEAF = '#8aa352', RUST = '#c0603f', IRON = '#5b6068';
const pumpkin = (b, x, z, s, a = 0) => { for (let i = 0; i < 9; i++) { const t = a + i * 2 * PI / 9; b.add(ball(0.1, 16, 12), i % 2 ? PUMP : '#eba84c', { p: [x + Math.cos(t) * 0.066 * s, 0.092 * s, z + Math.sin(t) * 0.066 * s], s: [s, 0.95 * s, s] }); } b.add(sweep([[0, 0.17, 0], [0.008, 0.21, 0], [0.035, 0.238, 0.01]].map((p) => [x + p[0] * s, p[1] * s, z + p[2] * s]), 0.014 * s, { n: 8 }), '#7f8a4a'); };
const carrot = (b, p, r, s = 1) => { b.add(lathe([[0, 0], [0.012, 0.01], [0.034, 0.12], [0.036, 0.15], [0.02, 0.165], [0, 0.166]], 16), ORANGE, { p, r, s }); };
export const HARVEST = {
  namepole(b) {
    b.add(cyl(0.04, 0.05, 2.14, 14), NUT, { p: [0, 1.07, 0] }).add(cyl(0.14, 0.18, 0.07, 22), '#b9ab98', { p: [0, 0.035, 0] });
    for (let i = 0; i < 13; i++) { const a = i * 2.4, r = 0.05 + 0.02 * (i % 3); b.add(sweep([[Math.cos(a) * 0.045, 1.42, Math.sin(a) * 0.045], [Math.cos(a) * r, 1.62, Math.sin(a) * r], [Math.cos(a) * (r + 0.05), 1.8 - 0.02 * (i % 4), Math.sin(a) * (r + 0.05)]], 0.006, { n: 8 }), STRAW); b.add(ball(0.013, 8, 6), '#e9cd86', { p: [Math.cos(a) * (r + 0.053), 1.81 - 0.02 * (i % 4), Math.sin(a) * (r + 0.053)], s: [1, 2.2, 1] }); }
    b.add(cyl(0.07, 0.066, 0.05, 18), RUST, { p: [0, 1.55, 0] }); for (const s of [-1, 1]) b.add(sweep([[s * 0.02, 1.54, 0.066], [s * 0.05, 1.47, 0.08], [s * 0.035, 1.38, 0.074]], 0.011, { n: 8 }), RUST); b.add(ball(0.05, 14, 10), BRASS, { p: [0, 2.16, 0] }, 'metal');
  },
  /** A sheet between two rods, on a ring: cream before, and the back is left to the lamp behind it. */
  nameframe(b) {
    b.add(new T.TorusGeometry(0.018, 0.005, 7, 18), BRASS, { p: [0, 0, 0] }, 'metal'); for (const s of [-1, 1]) b.add(cap(0.0035, 0.2, 5), NUT, { p: [s * 0.1, -0.042, 0], r: [0, 0, s * (PI / 2 - 0.27)] });
    for (const y of [-0.075, -0.585]) { b.add(cyl(0.013, 0.013, 0.68, 12).rotateZ(PI / 2), OAK, { p: [0, y, 0] }); for (const s of [-1, 1]) b.add(ball(0.018, 12, 8), NUT, { p: [s * 0.345, y, 0] }); } b.add(box(0.63, 0.5, 0.007, 0.004), CREAM, { p: [0, -0.33, 0] });
  },
  nametag(b) { b.add(box(0.56, 0.1, 0.006, 0.012, 2), CREAM, { p: [0, -0.056, 0] }); for (const s of [-1, 1]) b.add(cyl(0.0025, 0.0025, 0.03, 5), NUT, { p: [s * 0.2, 0, 0] }); },
  nametagc(b) { b.add(box(0.56, 0.1, 0.007, 0.012, 2), '#f6b27a', { p: [0, -0.056, 0] }); for (const s of [-1, 1]) b.add(cyl(0.0025, 0.0025, 0.03, 5), NUT, { p: [s * 0.2, 0, 0] }); },
  nametagp(b) { b.add(box(0.56, 0.1, 0.007, 0.012, 2), '#f0c768', { p: [0, -0.056, 0] }); for (const s of [-1, 1]) b.add(cyl(0.0025, 0.0025, 0.03, 5), NUT, { p: [s * 0.2, 0, 0] }); },
  /** One more board behind three more words: not quite the same wood each time, and the nails are straight. */
  nameboard(b) { b.add(box(0.64, 0.325, 0.016, 0.01, 2), OAK, { p: [0, -0.17, -0.014] }); for (const y of [-0.09, -0.2, -0.27]) b.add(box(0.6, 0.0035, 0.002, 0.001), '#a57c52', { p: [0, y, -0.0055] }); for (const x of [-0.3, 0.3]) for (const y of [-0.04, -0.3]) b.add(ball(0.0085, 10, 7), IRON, { p: [x, y, -0.005], s: [1, 1, 0.6] }, 'metal'); },
  /** What is left on the line the day after: a peg with nothing in it. */
  namepeg(b) { for (const s of [-1, 1]) b.add(box(0.012, 0.075, 0.016, 0.004), '#d8b283', { p: [s * 0.007, -0.02, 0], r: [0, 0, s * 0.07] }); b.add(new T.TorusGeometry(0.01, 0.003, 6, 14), IRON, { p: [0, -0.014, 0.009] }, 'metal'); },
  namestand(b) {
    b.add(box(1.3, 0.05, 0.66, 0.018, 2), OAK, { p: [0, 0.6, 0] }); for (const x of [-0.5, 0.5]) { for (const s of [-1, 1]) b.add(cyl(0.024, 0.028, 0.64, 10), NUT, { p: [x, 0.3, s * 0.18], r: [s * 0.32, 0, 0] }); b.add(box(0.04, 0.035, 0.3, 0.01), NUT, { p: [x, 0.27, 0] }); }
    b.add(box(0.44, 0.006, 0.34, 0.003), CREAM, { p: [-0.18, 0.629, 0.06], r: [0, 0.1, 0] }).add(box(0.44, 0.006, 0.34, 0.003), '#fdf0d4', { p: [-0.2, 0.635, 0.05], r: [0, -0.06, 0] });
    b.add(sweep([[-0.28, 0.642, 0.12], [-0.23, 0.642, 0.02], [-0.17, 0.642, 0.0], [-0.12, 0.642, -0.05]], 0.006, { n: 14 }), ORANGE); // somebody has begun
    b.add(lathe([[0, 0], [0.055, 0], [0.06, 0.1], [0.052, 0.1], [0.048, 0.01], [0, 0.01]], 24), '#8fb3a4', { p: [0.16, 0.625, -0.14] }); ['#ec8a3c', '#e0b03f', '#8aa352', '#c0603f', '#5f8fa3'].forEach((c, i) => { const a = i * 1.26; b.add(cyl(0.01, 0.01, 0.13, 9), c, { p: [0.16 + Math.cos(a) * 0.028, 0.71, -0.14 + Math.sin(a) * 0.028], r: [Math.sin(a) * 0.25, 0, -Math.cos(a) * 0.25] }).add(cyl(0.001, 0.0095, 0.022, 9), c, { p: [0.16 + Math.cos(a) * 0.047, 0.784, -0.14 + Math.sin(a) * 0.047], r: [Math.sin(a) * 0.25, 0, -Math.cos(a) * 0.25] }); });
    for (let i = 0; i < 7; i++) b.add(box(0.26, 0.005, 0.06, 0.002), i % 2 ? '#fdf0d4' : CREAM, { p: [0.14 + (i % 3) * 0.006, 0.628 + i * 0.006, 0.17], r: [0, 0.05 * ((i % 3) - 1), 0] });
    b.add(box(0.075, 0.04, 0.04, 0.008), IRON, { p: [0.47, 0.647, 0.09] }, 'metal').add(cyl(0.011, 0.013, 0.22, 10).rotateX(PI / 2), NUT, { p: [0.47, 0.645, -0.03] }); for (let i = 0; i < 5; i++) b.add(cyl(0.0025, 0.0025, 0.04, 5).rotateZ(PI / 2), IRON, { p: [0.4 + (i % 2) * 0.03, 0.63, 0.19 + i * 0.012], r: [0, i * 0.7, 0] }, 'metal');
    for (let i = 0; i < 3; i++) b.add(box(0.5, 0.018, 0.2, 0.006, 2), i % 2 ? '#b78a5c' : OAK, { p: [0.02, 0.36 + i * 0.019 - 0.07, 0], r: [0, 0.03 * i, 0] }); b.add(ball(0.03, 12, 8), LEAF, { p: [-0.55, 0.64, -0.2], s: [1.6, 0.3, 0.9] });
    { const t = { add: (g, c, o = {}) => b.add(g, c, { ...o, p: [(o.p?.[0] ?? 0) - 0.5, (o.p?.[1] ?? 0) + 0.625, (o.p?.[2] ?? 0) - 0.17] }) }; pumpkin(t, 0, 0, 0.75, 0.3); }
  },
  /** Straw, pumpkins of three sizes, and a crate of carrots with their leaves on. */
  fallpile(b) {
    b.add(box(0.95, 0.42, 0.5, 0.06, 3), STRAW, { p: [0, 0.21, 0] }); for (const x of [-0.26, 0.26]) b.add(box(0.022, 0.432, 0.512, 0.06, 3), RUST, { p: [x, 0.21, 0] }); for (let i = 0; i < 46; i++) { const a = i * 2.4, u = ((i * 0.61) % 1) - 0.5, v = ((i * 0.37) % 1); b.add(cap(0.004, 0.1, 4), i % 3 ? '#e9cd86' : '#c9a457', { p: [u * 0.9, 0.05 + v * 0.36, (i % 2 ? 1 : -1) * 0.252], r: [0, 0, a] }); }
    { const t = { add: (g, c, o = {}) => b.add(g, c, { ...o, p: [(o.p?.[0] ?? 0) - 0.14, (o.p?.[1] ?? 0) + 0.41, (o.p?.[2] ?? 0)] }) }; pumpkin(t, 0, 0, 1.25, 0.2); } pumpkin(b, 0.42, 0.46, 1.5, 0.9); pumpkin(b, 0.04, 0.5, 0.95, 0.4);
    b.add(box(0.46, 0.025, 0.34, 0.008), OAK, { p: [-0.55, 0.04, 0.45] }); for (const s of [-1, 1]) for (const y of [0.075, 0.15]) { b.add(box(0.48, 0.06, 0.018, 0.006), OAK, { p: [-0.55, y, 0.45 + s * 0.165] }); b.add(box(0.018, 0.06, 0.34, 0.006), OAK, { p: [-0.55 + s * 0.23, y, 0.45] }); }
    for (let i = 0; i < 9; i++) { const x = -0.72 + (i % 5) * 0.08, z = 0.36 + (i > 4 ? 0.09 : 0); carrot(b, [x, 0.13 + (i > 4 ? 0.035 : 0), z], [1.35, 0, 0.1 * ((i % 3) - 1)], 1.15); for (let k = 0; k < 3; k++) b.add(sweep([[x, 0.17, z + 0.18], [x + (k - 1) * 0.02, 0.21, z + 0.23], [x + (k - 1) * 0.045, 0.2 + 0.01 * k, z + 0.29]], 0.006, { n: 6 }), LEAF); }
  },
};
