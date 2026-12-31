// By the post office in December (godot/letters.gd): a shelf of two bays, one for writing and one for what has come, with two envelopes standing back to back; and the ball of string that is left out the day after.
// Real sizes in metres, on y 0, the front towards +z.
import * as T from 'three';
import { box, cyl, ball, cap, lathe, sweep } from '../kit.js';
const PI = Math.PI, OAK = '#c39a6b', NUT = '#8a6245', KRAFT = '#d3a97b', CREAM = '#fff8e8', CORAL = '#d9543f', TEAL = '#3f8f8b', ROPE = '#e8d3a6', PINE = '#5f8a63', BRASS = '#d9a441';
const parcel = (b, x, y, z, c, s, r = 0, tie = CORAL) => { b.add(box(0.2 * s, 0.2 * s, 0.035, 0.006, 2), c, { p: [x, y + 0.1 * s, z], r: [-0.08, r, 0] }); for (const k of [0, 1]) b.add(box(k ? 0.206 * s : 0.012, k ? 0.012 : 0.206 * s, 0.04, 0.003), tie, { p: [x, y + 0.1 * s, z + 0.001], r: [-0.08, r, 0] }); for (const q of [-1, 1]) b.add(new T.TorusGeometry(0.018, 0.005, 6, 14), tie, { p: [x + q * 0.02, y + 0.1 * s, z + 0.026], r: [0, 0, q * 0.5], s: [1.2, 0.8, 1] }); };
export const LETTERS = {
  foldshelf(b) {
    for (const x of [-0.66, 0.66]) b.add(box(0.06, 1.46, 0.36, 0.014, 2), NUT, { p: [x, 0.73, 0] }); b.add(box(0.05, 0.62, 0.3, 0.01), NUT, { p: [0, 1.12, -0.02] });
    b.add(box(1.42, 0.05, 0.56, 0.016, 2), OAK, { p: [0, 0.78, 0.07] }).add(box(1.28, 0.03, 0.34, 0.01), OAK, { p: [0, 1.13, -0.02] }).add(box(1.28, 0.03, 0.34, 0.01), OAK, { p: [0, 0.24, 0] }).add(box(1.3, 1.2, 0.02, 0.006), '#e6cfa6', { p: [0, 0.84, -0.17] });
    for (let i = 0; i < 9; i++) b.add(box(0.19, 0.022, 0.62, 0.008, 2), i % 2 ? CORAL : '#fdf0e2', { p: [-0.72 + i * 0.18, 1.52 + 0.0, 0.05], r: [0.2, 0, 0] }); for (let i = 0; i < 9; i++) b.add(new T.CylinderGeometry(0.09, 0.09, 0.02, 18, 1, false, 0, PI).rotateX(PI / 2).rotateZ(-PI / 2), i % 2 ? CORAL : '#fdf0e2', { p: [-0.72 + i * 0.18, 1.46, 0.352] });
    // to write: kraft paper, a spool, pencils; the other bay: what has come, with its back to you
    b.add(box(0.34, 0.006, 0.26, 0.002), KRAFT, { p: [-0.32, 0.809, 0.16], r: [0, 0.12, 0] }).add(box(0.24, 0.006, 0.24, 0.002), CREAM, { p: [-0.29, 0.815, 0.17], r: [0, -0.2, 0] }).add(cap(0.006, 0.13, 6), TEAL, { p: [-0.16, 0.825, 0.2], r: [0, 0.5, PI / 2] });
    b.add(cyl(0.05, 0.05, 0.012, 20), NUT, { p: [-0.56, 0.812, 0.1] }).add(cyl(0.05, 0.05, 0.012, 20), NUT, { p: [-0.56, 0.9, 0.1] }); for (let i = 0; i < 7; i++) b.add(new T.TorusGeometry(0.034, 0.006, 6, 20), CORAL, { p: [-0.56, 0.825 + i * 0.0105, 0.1], r: [PI / 2, 0, 0] });
    parcel(b, 0.2, 0.807, 0.0, KRAFT, 1.05, 0.16); parcel(b, 0.43, 0.807, 0.02, '#e3c08f', 0.95, -0.2, TEAL);
    // two the same, back to back; of the one a star looks out, of the other the hem of a mitten
    { const st = new T.Shape(); for (let i = 0; i < 10; i++) { const a = i * PI / 5, r = i % 2 ? 0.022 : 0.05; st[i ? 'lineTo' : 'moveTo'](Math.sin(a) * r, Math.cos(a) * r); } st.closePath(); b.add(new T.ExtrudeGeometry(st, { depth: 0.006, bevelEnabled: false }), BRASS, { p: [-0.25, 1.35, -0.045] }); }
    b.add(box(0.16, 0.12, 0.012, 0.004), KRAFT, { p: [-0.29, 1.21, -0.03], r: [-0.1, 0.24, 0] }).add(box(0.16, 0.12, 0.012, 0.004), KRAFT, { p: [0.27, 1.21, -0.03], r: [-0.1, -0.24, 0] }).add(cap(0.026, 0.05, 8), '#c66a78', { p: [0.29, 1.285, -0.045] }).add(cap(0.011, 0.02, 6), '#c66a78', { p: [0.258, 1.28, -0.045], r: [0, 0, 0.6] });
    for (let i = 0; i < 4; i++) b.add(box(0.2, 0.012, 0.15, 0.003), [CREAM, '#f1d29b', '#cfe0da', CREAM][i], { p: [-0.42, 0.262 + i * 0.012, 0.03], r: [0, 0.08 * (i - 1.5), 0] }); parcel(b, 0.12, 0.255, 0.04, KRAFT, 1.3, 0.1, PINE); parcel(b, 0.42, 0.255, 0.05, '#e9d3ad', 1.05, -0.12);
    for (const s of [-1, 1]) { for (let i = 0; i < 7; i++) b.add(cap(0.012, 0.05, 5), i % 2 ? PINE : '#77a37a', { p: [s * 0.62 + Math.cos(i * 0.9) * 0.05, 1.4 + Math.sin(i * 0.9) * 0.05, 0.2], r: [0.3, 0, i * 0.9 - PI / 2] }); for (let i = 0; i < 3; i++) b.add(ball(0.014, 10, 8), CORAL, { p: [s * 0.62 + (i - 1) * 0.02, 1.4 + (i % 2) * 0.02, 0.235] }); }
  },
  /** String, wound up round again for whoever comes next. */
  foldspool(b) {
    b.add(lathe([[0, 0], [0.075, 0.002], [0.09, 0.016], [0.084, 0.018], [0.07, 0.008], [0, 0.008]], 28), '#cfe0da'); b.add(ball(0.052, 20, 14), ROPE, { p: [0, 0.056, 0] });
    for (let i = 0; i < 11; i++) b.add(new T.TorusGeometry(0.0515, 0.0042, 6, 30), i % 3 ? ROPE : '#d9bf88', { p: [0, 0.056, 0], r: [i * 0.57, i * 0.93, 0] }); b.add(sweep([[0.04, 0.03, 0.03], [0.07, 0.014, 0.05], [0.1, 0.004, 0.03], [0.13, 0.003, 0.05]], 0.0042, { n: 14 }), ROPE);
  },
};
