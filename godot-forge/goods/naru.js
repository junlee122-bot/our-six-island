// What 나루 brings (godot/stay.gd): two paper boats, the things that stand before the door on the morning of the move, and what hangs beside it.
// Real sizes in metres; what stands sits on y 0, what hangs has its nail at the middle and its back on z 0. A boat's bow is toward +z, the water at y 0.
import * as T from 'three';
import { box, cyl, ball, sweep } from '../kit.js';
const PI = Math.PI, RED = '#d8574a', PAPER = '#fbf6e8', NAVY = '#3f5474', YELLOW = '#f2c14e', OAK = '#c79a6c', NUT = '#8a6245', ROPE = '#dcc193';
const both = (tris) => { const l = []; for (const [a, b, c] of tris) l.push([a, b, c], [a, c, b]); const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(l.flat(2), 3)); g.computeVertexNormals(); return g; };
/** Folded from one sheet: two sides that lean out and rise to both ends, and the peak that stays in the middle. */
export const boat = (b, c, inner, t = {}, s = 1) => {
  const L = 0.17 * s, W = 0.062 * s, H = 0.075 * s, D = -0.012 * s, k = [0, D, L * 0.62], q = [0, D, -L * 0.62], bow = [0, H, L], stern = [0, H, -L], l = [-W, H * 0.62, 0], r = [W, H * 0.62, 0], peak = [0, H * 1.75, 0], f = [0, H * 0.45, L * 0.55], e = [0, H * 0.45, -L * 0.55];
  b.add(both([[k, bow, l], [k, l, q], [q, l, stern], [k, r, bow], [k, q, r], [q, stern, r]]), c, t); b.add(both([[l, bow, f], [r, f, bow], [l, e, stern], [r, stern, e]]), inner, t); b.add(both([[f, peak, l], [f, r, peak], [e, l, peak], [e, peak, r]]), c, t);
};
const crate = (b, x, y, z, w, h, d, r, c = OAK) => { const t = (px, py, pz) => { const a = Math.cos(r), s = Math.sin(r); return { p: [x + px * a + pz * s, y + py, z - px * s + pz * a], r: [0, r, 0] }; }; b.add(box(w - 0.03, h - 0.02, d - 0.03, 0.01), NUT, t(0, h / 2, 0)); for (const s of [-1, 1]) for (let i = 0; i < 3; i++) { const v = h * (i + 0.5) / 3; b.add(box(w, h / 3 - 0.018, 0.022, 0.006, 2), c, t(0, v, s * d / 2)); b.add(box(0.022, h / 3 - 0.018, d - 0.02, 0.006, 2), c, t(s * w / 2, v, 0)); } for (const s of [-1, 1]) for (const q of [-1, 1]) b.add(box(0.05, h + 0.01, 0.05, 0.008, 2), '#b1835a', t(s * (w / 2 - 0.004), h / 2, q * (d / 2 - 0.004))); };
export const NARU = {
  boatred(b) { boat(b, RED, '#ef8d7e'); },
  boatpaper(b) { boat(b, PAPER, '#e7dfcb'); for (const y of [0.03, 0.045]) b.add(box(0.05, 0.0035, 0.0015, 0.0005), NAVY, { p: [0.052, y, 0.012], r: [0, 0.42, 0.1] }); },
  /** The morning of the move: two crates, a coil of rope, an oar tied to them, and on top the first thing to be unpacked. */
  movein(b) {
    crate(b, 0, 0, 0, 0.66, 0.44, 0.5, 0.12); crate(b, 0.62, 0, 0.12, 0.46, 0.34, 0.42, -0.3, '#bd8f62'); crate(b, -0.04, 0.45, 0, 0.42, 0.28, 0.36, -0.18, '#d2a878');
    for (let i = 0; i < 4; i++) b.add(new T.TorusGeometry(0.15 - i * 0.012, 0.022, 9, 34).rotateX(PI / 2), ROPE, { p: [0.62, 0.36 + i * 0.036, 0.12] }); b.add(sweep([[0.76, 0.37, 0.14], [0.9, 0.22, 0.2], [0.93, 0.02, 0.33], [1.06, 0.018, 0.42]], 0.02, { n: 8 }), ROPE);
    const oar = { r: [0.0, 0.0, -0.2] }; b.add(cyl(0.022, 0.026, 1.55, 12), '#b98a5c', { p: [-0.5, 0.78, 0.02], ...oar }).add(box(0.17, 0.48, 0.03, 0.02, 3), RED, { p: [-0.33, 1.6, 0.02], ...oar }).add(box(0.175, 0.07, 0.034, 0.015, 2), PAPER, { p: [-0.36, 1.45, 0.02], ...oar });
    boat(b, RED, '#ef8d7e', { p: [-0.04, 0.75, 0.02], r: [0, 0.7, 0] }, 1.15); b.add(box(0.3, 0.02, 0.24, 0.008, 2), NAVY, { p: [-0.02, 0.742, 0.0], r: [0, 0.2, 0] });
  },
  /** Beside the door: a board like the stern of a boat, and a red one sailing on it. The name is written over it in the game. */
  nameplate(b) {
    const S = new T.Shape(); S.moveTo(-0.36, 0.13); S.quadraticCurveTo(0, 0.19, 0.36, 0.13); S.quadraticCurveTo(0.33, -0.07, 0.2, -0.15); S.quadraticCurveTo(0, -0.19, -0.2, -0.15); S.quadraticCurveTo(-0.33, -0.07, -0.36, 0.13); b.add(new T.ExtrudeGeometry(S, { depth: 0.022, bevelEnabled: true, bevelSize: 0.008, bevelThickness: 0.008, bevelSegments: 2, curveSegments: 20 }), OAK, { p: [0, 0, 0.01] });
    b.add(sweep([[-0.345, 0.125, 0.045], [0, 0.177, 0.045], [0.345, 0.125, 0.045]], 0.011, { n: 8 }), NAVY); for (const s of [-1, 1]) b.add(cyl(0.012, 0.012, 0.02, 12).rotateX(PI / 2), YELLOW, { p: [s * 0.29, 0.085, 0.045] }, 'metal');
    b.add(sweep(Array.from({ length: 17 }, (_, i) => [-0.17 + i * 0.02125, -0.112 + 0.008 * Math.sin(i * 1.55), 0.043]), 0.0055, { n: 6 }), '#7fb0c4');
  },
  /** What keeps an empty house shut: boards before the panes, a bag over the lamp. In the house's own measure (moshi/build.js, `tall`), its middle on the ground. */
  vacant(b) {
    const W = ['#b28c66', '#a8825d', '#ba946d'], shut = (x, y, z, w, h) => { const n = Math.round(w / 0.19); for (let i = 0; i < n; i++) b.add(box(w / n - 0.012, h, 0.035, 0.012, 2), W[i % 3], { p: [x - w / 2 + (i + 0.5) * w / n, y, z] }); for (const s of [-1, 1]) b.add(box(w - 0.06, 0.09, 0.03, 0.012, 2), '#8f6c4b', { p: [x, y + s * h * 0.3, z + 0.03] }); };
    shut(-1.15, 1.73, 1.945, 1.2, 1.06); for (const s of [-1, 1]) shut(s * 0.95, 3.8, 1.945, 0.95, 1.14); const disc = (p, r, turn) => { b.add(cyl(r, r, 0.05, 30).rotateX(PI / 2).rotateY(turn), W[1], { p }, 'clay'); };
    for (const s of [-1, 1]) disc([s * 2.09, 1.74, 0], 0.44, s * PI / 2); disc([0, 5.61, 1.97], 0.36, 0); disc([0.75, 1.765, 2.0], 0.185, 0);
    b.add(ball(0.19, 20, 14), '#d9cdb2', { p: [1.6, 1.99, 2.14], s: [0.95, 1.2, 0.95] }).add(new T.TorusGeometry(0.075, 0.017, 8, 20).rotateX(PI / 2), ROPE, { p: [1.6, 2.2, 2.14] });
  },
  /** A street door while somebody goes through: the dusk of a hall behind it, a light far in, and the leaf swung out to the left. */
  doorway(b) {
    const r = 0.5, sh = (g) => { const S = new T.Shape(); S.moveTo(-r - g, 0); S.lineTo(-r - g, 1.42); S.absarc(0, 1.42, r + g, PI, 0, true); S.lineTo(r + g, 0); return S; }; b.add(new T.ExtrudeGeometry(sh(0.05), { depth: 0.02, bevelEnabled: false, curveSegments: 22 }), '#6b4a33', { p: [0, 0, 0.13] }); b.add(new T.ExtrudeGeometry(sh(-0.02), { depth: 0.012, bevelEnabled: false, curveSegments: 22 }), '#4a3528', { p: [0, 0, 0.145] }); b.add(new T.ExtrudeGeometry(sh(-0.16), { depth: 0.006, bevelEnabled: false, curveSegments: 22 }), '#8a5f3a', { p: [0, 0, 0.158] }); b.add(cyl(0.12, 0.12, 0.006, 24).rotateX(PI / 2), '#ffe2a0', { p: [0.08, 1.35, 0.17] }, 'lamp');
    const a = -1.95, c = Math.cos(a), s = Math.sin(a); b.add(box(0.96, 1.8, 0.07, 0.03, 2), '#a8744c', { p: [-r + c * 0.48, 0.92, 0.17 - s * 0.48], r: [0, a, 0] }); for (const y of [0.5, 1.36]) b.add(box(0.7, 0.62, 0.09, 0.02, 2), '#b9855a', { p: [-r + c * 0.48, y, 0.17 - s * 0.48], r: [0, a, 0] }); b.add(ball(0.04, 12, 9), YELLOW, { p: [-r + c * 0.86 + s * 0.06, 0.95, 0.17 - s * 0.86 + c * 0.06] }, 'metal');
  },
  flagred(b) { b.add(cyl(0.0035, 0.0045, 0.17, 8), NUT, { p: [0, 0.085, 0] }).add(ball(0.007, 10, 8), YELLOW, { p: [0, 0.172, 0] }); b.add(both([[[0, 0.165, 0], [0, 0.105, 0], [0.085, 0.135, 0.006]]]), RED); },
};
