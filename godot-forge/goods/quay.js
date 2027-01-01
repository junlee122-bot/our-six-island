// The other side of the water: the little landing where everybody waits for their first boat (godot/quay.gd). Whoever goes stands at x 0, z 0 on
// the boards, the camera is toward +z and the sea with the island on the horizon toward -z. Metres; the boards are at y 0, the water about a metre below.
import * as T from 'three';
import { box, cyl, ball, cap, lathe, sweep, blob } from '../kit.js';
const PI = Math.PI, OAK = ['#c9a27a', '#bf9870', '#d0ab84', '#b99069', '#c49c74'], NUT = '#8a6245', DARK = '#6d4c37', CREAM = '#f7ecd6', TEAL = '#5f9d9b', CORAL = '#e58b78', LEAF = '#7fae52', ROPE = '#dcc79c', GOLD = '#efc05c', STONE = '#b9b4a6';
const hang = (b, p, q, sag, r, col) => b.add(sweep(Array.from({ length: 13 }, (_, i) => { const t = i / 12; return [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t - sag * 4 * t * (1 - t), p[2] + (q[2] - p[2]) * t]; }), r, { n: 8 }), col);
const pile = (b, x, z, top, r = 0.13) => { b.add(cyl(r, r * 1.08, top + 1.9, 16), NUT, { p: [x, (top - 1.9) / 2, z] }); b.add(ball(r * 1.04, 16, 8), '#a37a56', { p: [x, top, z], s: [1, 0.3, 1] }); };
const flowers = (b, x, z, cols, s = 1) => { b.add(lathe([[0, 0], [0.2, 0], [0.25, 0.3], [0.27, 0.32], [0.24, 0.34], [0.2, 0.31], [0, 0.3]], 26), '#c98a63', { p: [x, 0, z], s }); for (let i = 0; i < 9; i++) { const a = i * 2.4, r = 0.17 * Math.sqrt(i / 9), h = 0.38 + 0.1 * Math.sin(i * 1.7); b.add(ball(0.095, 12, 8), i % 2 ? LEAF : '#93bd66', { p: [x + Math.cos(a) * r * 1.2 * s, (h - 0.05) * s, z + Math.sin(a) * r * 1.2 * s], s: [s, 0.7 * s, s] }); b.add(ball(0.052, 12, 8), cols[i % cols.length], { p: [x + Math.cos(a) * r * 1.35 * s, (h + 0.055) * s, z + Math.sin(a) * r * 1.35 * s], s: [s, 0.72 * s, s] }); } };
const ring = (b, p, r, t, rot = [0, 0, 0]) => { for (let i = 0; i < 8; i++) b.add(new T.TorusGeometry(r, t, 12, 10, PI / 4 + 0.01).rotateZ(i * PI / 4), i % 2 ? '#fff8ea' : CORAL, { p, r: rot }); };
export const QUAY = {
  quay(b) {
    // boards out to the edge, no two quite the same colour
    for (let i = 0; i < 46; i++) { const x = -11.3 + i * 0.5; b.add(box(0.475, 0.12, 9.2, 0.03, 2), OAK[(i * 7 + (i >> 2)) % 5], { p: [x, -0.06 - 0.006 * (i % 3), 1.4] }); }
    b.add(box(23, 0.04, 9, 0.01), DARK, { p: [0, -0.16, 1.45] }); b.add(box(23.4, 0.3, 0.26, 0.06, 2), NUT, { p: [0, -0.3, -3.05] }); for (let x = -11; x <= 11; x += 2.2) b.add(cyl(0.15, 0.16, 2, 14), DARK, { p: [x, -1.2, -2.95] });
    // the way out to the boat
    for (let i = 0; i < 11; i++) b.add(box(1.7, 0.11, 0.47, 0.03, 2), OAK[(i * 3 + 1) % 5], { p: [-1.8, -0.06, -3.42 - i * 0.5] }); for (const s of [-1, 1]) { b.add(box(0.14, 0.2, 5.5, 0.04, 2), NUT, { p: [-1.8 + s * 0.72, -0.2, -5.9] }); for (const z of [-4.4, -8.4]) pile(b, -1.8 + s * 0.92, z, z < -8 ? 0.62 : 0.5); }
    for (const [z, k] of [[-4.4, 0], [-8.4, 1]]) for (let i = 0; i < 3; i++) b.add(new T.TorusGeometry(0.15, 0.028, 8, 20).rotateX(PI / 2), ROPE, { p: [-2.72, 0.2 + k * 0.1 + i * 0.05, z] });
    // rope along the edge, left open where the boat lies
    const rail = [[-9.6], [-7.6], [-5.6], [-3.7], [0.3], [2.3], [4.3], [6.3], [8.3]].map(([x]) => x); for (const x of rail) { b.add(cyl(0.065, 0.08, 0.72, 14), CREAM, { p: [x, 0.36, -2.75] }); b.add(ball(0.095, 14, 10), TEAL, { p: [x, 0.75, -2.75] }, 'gloss'); }
    rail.forEach((x, i) => { const n = rail[i + 1]; if (n !== undefined && n - x < 3) for (const y of [0.6, 0.34]) hang(b, [x, y, -2.75], [n, y, -2.75], 0.09, 0.022, ROPE); });
    ring(b, [-4.65, 0.42, -2.66], 0.25, 0.07); ring(b, [3.3, 0.42, -2.66], 0.25, 0.07);
    // where tickets are sold: cream boards, a counter, a striped awning and, so that nobody has to ask, a lifebelt on the roof
    { const X = 4.6, Z = -1.35; b.add(box(2.5, 2.3, 1.7, 0.06, 2), CREAM, { p: [X, 1.15, Z] }); for (let i = 0; i < 7; i++) b.add(box(0.02, 0.86, 0.02, 0.008), '#dccbb0', { p: [X - 1.1 + i * 0.366, 0.44, Z + 0.86] }); b.add(box(2.56, 0.12, 1.76, 0.04, 2), TEAL, { p: [X, 0.06, Z] });
      b.add(box(1.5, 0.82, 0.05, 0.03, 2), DARK, { p: [X - 0.2, 1.42, Z + 0.84] }); b.add(box(1.34, 0.68, 0.05, 0.02, 2), '#ffe3ad', { p: [X - 0.2, 1.42, Z + 0.855] }, 'paper'); for (const dx of [-0.23, 0.23]) b.add(box(0.045, 0.7, 0.05, 0.012), OAK[1], { p: [X - 0.2 + dx, 1.42, Z + 0.87] }); b.add(box(1.72, 0.08, 0.4, 0.03, 2), OAK[2], { p: [X - 0.2, 0.96, Z + 1.0] });
      b.add(lathe([[0, 0], [0.07, 0], [0.075, 0.012], [0.05, 0.06], [0.018, 0.09], [0.018, 0.1], [0, 0.105]], 22), GOLD, { p: [X + 0.35, 1.0, Z + 1.05] }, 'metal'); b.add(box(0.2, 0.012, 0.09, 0.004), '#f5d6a0', { p: [X - 0.55, 1.01, Z + 1.06], r: [0, 0.3, 0] });
      for (let i = 0; i < 9; i++) b.add(box(0.226, 0.05, 0.86, 0.022, 2), i % 2 ? '#fff6e6' : CORAL, { p: [X - 1.1 + i * 0.225, 2.02, Z + 1.18], r: [0.42, 0, 0] }); for (let i = 0; i < 9; i++) b.add(ball(0.112, 14, 8), i % 2 ? '#fff6e6' : CORAL, { p: [X - 1.1 + i * 0.225, 1.83, Z + 1.575], s: [1, 0.72, 0.2] });
      for (const s of [-1, 1]) for (let k = 0; k < 5; k++) b.add(box(2.86, 0.07, 0.36, 0.03, 2), k % 2 ? '#568f8d' : TEAL, { p: [X, 2.98 - 0.145 * k, Z + s * (0.13 + 0.245 * k)], r: [s * 0.52, 0, 0] }); b.add(cyl(0.07, 0.07, 2.9, 12), '#4b807e', { p: [X, 3.03, Z], r: [0, 0, PI / 2] });
      { const g = new T.Shape([new T.Vector2(-0.86, 0), new T.Vector2(0.86, 0), new T.Vector2(0, 0.66)]); for (const dx of [-1.24, 1.16]) b.add(new T.ExtrudeGeometry(g, { depth: 0.08, bevelEnabled: false }).rotateY(PI / 2), CREAM, { p: [X + dx, 2.29, Z] }); }
      ring(b, [X, 3.62, Z], 0.42, 0.13); for (const s of [-1, 1]) b.add(cyl(0.035, 0.035, 0.3, 8), DARK, { p: [X + s * 0.18, 3.16, Z] });
      b.add(box(2.05, 0.46, 0.07, 0.05, 3), DARK, { p: [X - 0.1, 2.5, Z + 1.02] }); b.add(box(1.95, 0.37, 0.07, 0.04, 3), '#fbf6ea', { p: [X - 0.1, 2.5, Z + 1.035] });
      flowers(b, X - 1.62, Z + 0.95, ['#f4b9c0', '#fff6e6']); flowers(b, X + 1.5, Z + 1.0, ['#f2c65b', '#fff6e6'], 1.1); }
    // a lamp, and paper flags from it to the roof
    b.add(cyl(0.06, 0.085, 3.1, 14), TEAL, { p: [-3.7, 1.55, -2.35] }); b.add(lathe([[0, 0], [0.17, 0], [0.19, 0.05], [0.11, 0.16], [0.09, 0.2], [0, 0.2]], 18), TEAL, { p: [-3.7, 0, -2.35] }); b.add(lathe([[0, 0], [0.13, 0.02], [0.17, 0.17], [0.12, 0.3], [0, 0.32]], 20), '#ffe2a4', { p: [-3.7, 3.1, -2.35] }, 'lamp'); b.add(lathe([[0.02, 0.17], [0.1, 0.12], [0.21, 0], [0.2, -0.02], [0, 0.02]], 20), '#4b807e', { p: [-3.7, 3.4, -2.35] });
    { const p = [-3.7, 3.35, -2.35], q = [3.25, 3.02, -1.4]; hang(b, p, q, 0.42, 0.014, ROPE); for (let i = 1; i < 21; i++) { const t = i / 21, x = p[0] + (q[0] - p[0]) * t, y = p[1] + (q[1] - p[1]) * t - 1.68 * t * (1 - t), z = p[2] + (q[2] - p[2]) * t, s = new T.Shape([new T.Vector2(-0.11, 0), new T.Vector2(0.11, 0), new T.Vector2(0, -0.2)]); b.add(new T.ExtrudeGeometry(s, { depth: 0.008, bevelEnabled: false }), [CORAL, '#f0d087', '#8fb8a8', '#fff6e6'][i % 4], { p: [x, y, z], r: [0.08 * Math.sin(i * 2), -0.14, 0.05 * Math.sin(i)] }); } }
    flowers(b, -4.4, -2.05, ['#fff6e6', '#f2c65b'], 1.15); flowers(b, 1.25, -2.25, ['#b8a6d9', '#fff6e6'], 0.95);
    // what is waiting to go over as well
    b.add(box(0.72, 0.52, 0.6, 0.05, 2), OAK[3], { p: [2.35, 0.26, -2.0], r: [0, 0.2, 0] }); for (const y of [0.13, 0.39]) b.add(box(0.75, 0.06, 0.63, 0.02), NUT, { p: [2.35, y, -2.0], r: [0, 0.2, 0] }); b.add(box(0.5, 0.36, 0.44, 0.04, 2), OAK[0], { p: [2.3, 0.7, -2.02], r: [0, -0.15, 0] }); b.add(box(0.52, 0.05, 0.46, 0.02), CORAL, { p: [2.3, 0.7, -2.02], r: [0, -0.15, 0] });
    // far out on the left, a small light on its rock
    for (const [x, z, r] of [[-12.6, -17, 1.7], [-14.2, -16.4, 1.3], [-11.3, -17.6, 1.1]]) b.add(blob(r, 2, 0.16, 1.2, x), STONE, { p: [x, -1.1, z], s: [1, 0.62, 1] }); for (let i = 0; i < 4; i++) b.add(cyl(0.5 - i * 0.06, 0.56 - i * 0.06, 0.62, 22), i % 2 ? '#fff8ea' : CORAL, { p: [-12.6, 0.1 + i * 0.6, -17] }); b.add(cyl(0.44, 0.44, 0.08, 22), DARK, { p: [-12.6, 2.27, -17] }); b.add(cyl(0.2, 0.2, 0.36, 16), '#ffe2a4', { p: [-12.6, 2.48, -17] }, 'lamp'); b.add(lathe([[0, 0.28], [0.1, 0.2], [0.34, 0], [0, 0]], 20), CORAL, { p: [-12.6, 2.66, -17] });
  },
  /** Something to try things on at: a rail (the clothes themselves are hung on it in the game) and a looking glass. */
  quayrail(b) {
    for (const s of [-1, 1]) { b.add(sweep([[s * 0.92, 0.03, 0.26], [s * 0.92, 0.3, 0.05], [s * 0.92, 1.42, 0]], 0.028, { n: 10 }), NUT); b.add(sweep([[s * 0.92, 0.03, -0.26], [s * 0.92, 0.3, -0.05], [s * 0.92, 0.6, 0]], 0.028, { n: 10 }), NUT); b.add(ball(0.045, 14, 10), GOLD, { p: [s * 0.92, 1.45, 0] }, 'metal'); }
    b.add(cyl(0.024, 0.024, 1.84, 12), '#a37a56', { p: [0, 1.36, 0], r: [0, 0, PI / 2] }); b.add(box(1.8, 0.05, 0.34, 0.02, 2), OAK[1], { p: [0, 0.16, 0] });
    for (let i = 0; i < 14; i++) { const x = -0.8125 + i * 0.125; b.add(sweep([[x - 0.0, 1.27, 0], [x, 1.33, 0], [x, 1.385, 0.02], [x, 1.37, 0.045]], 0.008, { n: 6 }), GOLD, {}, 'metal'); b.add(sweep([[x - 0.07, 1.2, 0.11], [x, 1.275, 0], [x + 0.07, 1.2, -0.11]], 0.016, { n: 8 }), OAK[2]); }
  },
  quayglass(b) {
    for (const s of [-1, 1]) { b.add(sweep([[s * 0.42, 0.02, 0.24], [s * 0.42, 0.1, 0], [s * 0.42, 1.0, 0]], 0.03, { n: 10 }), NUT); b.add(sweep([[s * 0.42, 0.02, -0.26], [s * 0.42, 0.1, 0]], 0.03, { n: 10 }), NUT); b.add(ball(0.05, 14, 10), GOLD, { p: [s * 0.42, 1.0, 0] }, 'metal'); }
    b.add(new T.TorusGeometry(0.4, 0.045, 12, 48), '#a37a56', { p: [0, 0.98, 0], s: [0.86, 1.72, 1], r: [-0.12, 0, 0] }); b.add(cyl(0.4, 0.4, 0.02, 48), '#cfe6ea', { p: [0, 0.98, 0], r: [PI / 2 - 0.12, 0, 0], s: [0.86, 1, 1.72] }, 'gloss');
    for (const [y, w, x] of [[1.2, 0.05, -0.08], [1.08, 0.025, 0.05]]) b.add(box(0.34, w, 0.008, 0.004), '#f4fbfb', { p: [x, y, 0.012 - (y - 0.98) * 0.12], r: [-0.12, 0, 0.75] }, 'gloss');
  },
  /** A gull without its wings; they are hung on in the game, where they beat. Its beak is toward +z. */
  gull(b) {
    b.add(ball(0.13, 22, 16), '#fbfaf5', { p: [0, 0, 0], s: [0.82, 0.74, 1.6] }); b.add(ball(0.088, 20, 14), '#fbfaf5', { p: [0, 0.075, 0.19] }); b.add(lathe([[0, 0], [0.028, 0.002], [0.02, 0.06], [0.006, 0.085], [0, 0.086]], 14), '#eda84c', { p: [0, 0.062, 0.265], r: [PI / 2 + 0.12, 0, 0] }); for (const s of [-1, 1]) b.add(ball(0.0135, 12, 8), '#2b2524', { p: [s * 0.062, 0.095, 0.243] }, 'gloss');
    b.add(box(0.13, 0.022, 0.18, 0.01, 2), '#e9ebea', { p: [0, 0.015, -0.24], r: [0.12, 0, 0] });
  },
  gullwing(b) { // the right one, from the shoulder outward along +x
    const s = new T.Shape(); s.moveTo(0, 0.09); s.quadraticCurveTo(0.2, 0.17, 0.42, 0.04); s.lineTo(0.56, -0.1); s.quadraticCurveTo(0.4, -0.08, 0.3, -0.1); s.quadraticCurveTo(0.14, -0.14, 0, -0.1); const g = new T.ExtrudeGeometry(s, { depth: 0.014, bevelEnabled: true, bevelSize: 0.008, bevelThickness: 0.006, bevelSegments: 2, curveSegments: 14 }).rotateX(PI / 2); b.add(g, '#c6d0d6');
    const e = new T.Shape(); e.moveTo(0.43, 0.03); e.lineTo(0.565, -0.105); e.quadraticCurveTo(0.48, -0.09, 0.42, -0.092); e.lineTo(0.43, 0.03); b.add(new T.ExtrudeGeometry(e, { depth: 0.022, bevelEnabled: true, bevelSize: 0.006, bevelThickness: 0.004, bevelSegments: 1 }).rotateX(PI / 2), '#59636b', { p: [0, 0.004, 0] });
  },
  gullfeet(b) { for (const s of [-1, 1]) { b.add(cyl(0.008, 0.008, 0.1, 8), '#eda84c', { p: [s * 0.04, 0.05, 0] }); b.add(box(0.05, 0.01, 0.06, 0.004), '#eda84c', { p: [s * 0.04, 0.005, 0.015] }); } },
};
