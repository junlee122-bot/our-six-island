// What is on the board and in the pot of the kitchen behind the bakery (godot/stove.gd): each dish by itself, before it is done and after, so that
// it can be told with the names covered up. In metres; what is in the pot has the surface at y 0 and the middle of the pot at 0, 0.
import * as T from 'three';
import { box, cyl, ball, blob, lathe, sweep } from '../kit.js';
const PI = Math.PI, LEEK = '#86b255', PALELEEK = '#b7d68b', SKIN = '#2f6f80', BELLY = '#dfe8e8', CARROT = '#ef8b3a', RADISH = '#f8f6ec';
const top = (b, c, r = 0.194) => b.add(cyl(r, r - 0.006, 0.02, 40), c, { p: [0, -0.01, 0] }, 'gloss');
/** A thick slice cut in half, flat side to +z, standing r wide and h high. */
const half = (r, h) => { const s = new T.Shape(); s.absarc(0, 0, r - 0.004, 0, PI, false); s.closePath(); return new T.ExtrudeGeometry(s, { depth: h - 0.008, bevelEnabled: true, bevelSize: 0.004, bevelThickness: 0.004, bevelSegments: 2, curveSegments: 14 }).rotateX(PI / 2).translate(0, h / 2, 0); };
const leek = (b, x, y, z, i, s = 1) => b.add(new T.TorusGeometry(0.0095 * s, 0.0038 * s, 6, 14).rotateX(PI / 2), i % 2 ? LEEK : PALELEEK, { p: [x, y, z], r: [0.12 * (i % 3), 0, 0.1] });
/** A cut across a mackerel: silver below, blue above with the sea's own scribble on it. `a` how it is turned, `glaze` when it has simmered. */
const cut = (b, [x, y, z], a, s, glaze) => {
  const o = (px, py, pz) => [x + (px * Math.cos(a) + pz * Math.sin(a)) * s, y + py * s, z + (-px * Math.sin(a) + pz * Math.cos(a)) * s];
  b.add(ball(0.05, 22, 14), glaze ? '#e3d6bd' : BELLY, { p: o(0, 0, 0), s: [1.35 * s, 0.62 * s, 0.9 * s], r: [0, a, 0] }, 'gloss');
  b.add(ball(0.05, 22, 14), glaze ? '#2b5d69' : SKIN, { p: o(0, 0.009, -0.004), s: [1.32 * s, 0.6 * s, 0.84 * s], r: [0, a, 0] }, 'gloss');
  for (let i = 0; i < 4; i++) { const q = -0.042 + i * 0.027, w = 0.026; b.add(sweep([[...o(q, 0.031, -w)], [...o(q + 0.009, 0.0395, -w * 0.3)], [...o(q - 0.004, 0.0395, w * 0.35)], [...o(q + 0.007, 0.032, w)]], 0.0032 * s, { n: 8 }), '#12353f', {}, 'gloss'); }
  for (const e of [-1, 1]) b.add(cyl(0.02 * s, 0.02 * s, 0.004, 18).rotateZ(PI / 2), glaze ? '#f0dcc0' : '#f3dcd4', { p: o(e * 0.0635, 0.002, 0), r: [0, a, 0] }, 'gloss');
};
const bowl = (b, c, inside) => { b.add(lathe([[0, 0], [0.056, 0], [0.06, 0.012], [0.118, 0.034], [0.14, 0.066], [0.13, 0.068], [0.108, 0.04], [0, 0.022]], 38), c, {}, 'gloss'); b.add(new T.TorusGeometry(0.135, 0.0045, 7, 42).rotateX(PI / 2), inside, { p: [0, 0.068, 0] }, 'gloss'); };
const ring5 = (n, r, t = 0) => Array.from({ length: n }, (_, i) => [Math.cos(i * 2 * PI / n + t) * r, Math.sin(i * 2 * PI / n + t) * r, i * 2 * PI / n + t]);
export const COOK = {
  // ---- carrot soup: a wide, even orange; a flower that the ladle leaves turning
  potsoup0(b) { top(b, '#f4d9a0'); for (const [x, z, a] of [...ring5(6, 0.13), ...ring5(3, 0.055, 0.5)]) { b.add(cyl(0.031, 0.029, 0.018, 18), CARROT, { p: [x, 0.004, z], r: [0.16 * Math.cos(a), 0, 0.16 * Math.sin(a)] }, 'gloss'); b.add(cyl(0.013, 0.013, 0.003, 12), '#f7b264', { p: [x, 0.0135, z], r: [0.16 * Math.cos(a), 0, 0.16 * Math.sin(a)] }); } },
  potsoup1(b) { top(b, '#ee9443'); for (const [x, z, a] of ring5(5, 0.062)) b.add(new T.TorusGeometry(0.034, 0.0065, 7, 22, PI * 1.25).rotateX(PI / 2), '#fdf1da', { p: [x, 0.001, z], r: [0, -a + 0.9, 0], s: [1, 0.5, 1] }, 'gloss'); b.add(ball(0.015, 12, 8), '#fdf1da', { p: [0, 0.001, 0], s: [1, 0.4, 1] }, 'gloss'); for (const [x, z, a] of ring5(7, 0.142, 0.3)) b.add(ball(0.008, 8, 6), LEEK, { p: [x, 0.002, z], s: [1.5, 0.4, 0.8], r: [0, a, 0] }); },
  // ---- mackerel braised on radish: thick half moons under it, a little dark gravy, the skin comes up shining
  potbraised0(b) { top(b, '#dcb27a'); for (const [x, z, a] of ring5(5, 0.112)) b.add(half(0.056, 0.034), RADISH, { p: [x, -0.006, z], r: [0.05, -a - PI / 2, 0.04] }); b.add(half(0.056, 0.034), RADISH, { p: [0.0, -0.004, 0.02] }); cut(b, [-0.045, 0.03, -0.035], 0.5, 1, false); cut(b, [0.05, 0.03, 0.045], 0.35, 0.95, false); },
  potbraised1(b) { top(b, '#7e4420', 0.19); for (const [x, z, a] of ring5(5, 0.112)) { b.add(half(0.058, 0.03), '#e2a758', { p: [x, 0.0, z], r: [0.09, -a - PI / 2, 0.06] }, 'gem'); } b.add(half(0.058, 0.03), '#e2a758', { p: [0, 0.002, 0.02] }, 'gem'); cut(b, [-0.045, 0.034, -0.035], 0.5, 1.02, true); cut(b, [0.05, 0.034, 0.045], 0.35, 0.97, true); for (let i = 0; i < 11; i++) leek(b, Math.cos(i * 2.4) * 0.03 * Math.sqrt(i + 1), i < 4 ? 0.064 : 0.024, Math.sin(i * 2.4) * 0.03 * Math.sqrt(i + 1), i, 1.15); },
  // ---- the other two
  potstew1(b) { top(b, '#f1e3bd'); for (const [x, z] of [[-0.06, 0.02], [0.05, -0.05], [0.06, 0.07]]) { b.add(blob(0.034, 2, 0.08), '#fbf6ee', { p: [x, 0.002, z], s: [1.4, 0.6, 1] }); b.add(box(0.07, 0.006, 0.04, 0.003), '#8fa5ad', { p: [x, 0.021, z], r: [0, x * 6, 0] }, 'gloss'); } for (const [x, z] of ring5(4, 0.13, 0.4)) b.add(cyl(0.028, 0.028, 0.012, 18), RADISH, { p: [x, 0.002, z], r: [0.1, 0, 0.1] }); for (let i = 0; i < 9; i++) leek(b, Math.cos(i * 2.1) * 0.095, 0.003, Math.sin(i * 2.1) * 0.095, i); },
  potcompote1(b) { top(b, '#e9b04a'); for (const [x, z, a] of [...ring5(6, 0.125), ...ring5(3, 0.05, 0.7)]) b.add(half(0.036, 0.02), Math.round(a * 3) % 2 ? '#f6d98c' : '#f1c56a', { p: [x, 0.002, z], r: [0.12, a, 0.1] }, 'gem'); b.add(sweep([[-0.05, 0.004, 0.02], [0.0, 0.007, 0.0], [0.05, 0.004, -0.02]], 0.009, { n: 7 }), '#8a5836'); },
  // ---- on the board. What is cut stands with the uncut end at x 0 and grows to -x; a piece has its middle at 0.
  boardcarrot(b) { b.add(lathe([[0, 0], [0.012, 0.004], [0.03, 0.09], [0.036, 0.2], [0.028, 0.222], [0, 0.224]], 18).rotateZ(-PI / 2), CARROT, { p: [-0.224, 0.034, 0] }, 'gloss'); for (const r of [-0.5, 0, 0.5]) b.add(sweep([[-0.004, 0.036, 0], [0.03, 0.046, r * 0.03], [0.07, 0.044, r * 0.09]], 0.006, { n: 6 }), LEEK); },
  piececarrot(b) { b.add(cyl(0.031, 0.031, 0.013, 18), CARROT, { p: [0, 0.0065, 0] }, 'gloss'); b.add(cyl(0.013, 0.013, 0.003, 12), '#f7b264', { p: [0, 0.013, 0] }); },
  boardradish(b) { b.add(lathe([[0, 0], [0.02, 0.004], [0.05, 0.03], [0.056, 0.1], [0.056, 0.19], [0.04, 0.222], [0, 0.226]], 24).rotateZ(-PI / 2), RADISH, { p: [-0.224, 0.054, 0] }, 'gloss'); b.add(lathe([[0.0565, 0], [0.0575, 0.03], [0.045, 0.058], [0, 0.062]], 24).rotateZ(-PI / 2), '#b9d48c', { p: [-0.062, 0.054, 0] }, 'gloss'); for (const r of [-0.5, 0, 0.5]) b.add(sweep([[-0.004, 0.056, 0], [0.03, 0.068, r * 0.03], [0.075, 0.062, r * 0.1]], 0.007, { n: 6 }), LEEK); },
  pieceradish(b) { b.add(half(0.053, 0.026), RADISH, { p: [0, 0, -0.02] }, 'gloss'); },
  boardapple(b) { b.add(ball(0.055, 22, 16), '#d9473c', { p: [-0.09, 0.05, 0], s: [1, 0.92, 1] }, 'gloss'); b.add(cyl(0.004, 0.005, 0.03, 7), '#7a5236', { p: [-0.09, 0.11, 0], r: [0, 0, 0.2] }); },
  pieceapple(b) { b.add(half(0.034, 0.018), '#f8e6b4', {}); b.add(sweep([[0.034, 0.009, 0], [0.024, 0.009, -0.024], [0, 0.009, -0.034], [-0.024, 0.009, -0.024], [-0.034, 0.009, 0]], 0.0065, { n: 10 }), '#d9473c'); },
  boardplate(b) { b.add(lathe([[0, 0], [0.08, 0], [0.125, 0.014], [0.12, 0.019], [0.078, 0.007], [0, 0.007]], 34), '#eef0e6', { s: [1.25, 1, 0.8] }, 'gloss'); b.add(new T.TorusGeometry(0.113, 0.0028, 6, 40).rotateX(PI / 2), '#6f94b8', { p: [0, 0.0155, 0], s: [1.25, 1, 0.8] }, 'gloss'); },
  // ---- in the hands
  braised(b) { bowl(b, '#4f6f78', '#cfdad6'); b.add(cyl(0.108, 0.1, 0.008, 34), '#7e4420', { p: [0, 0.038, 0] }, 'gloss'); for (const [x, z, a] of [[-0.058, 0.03, 0.4], [0.058, 0.026, -0.5], [0.0, -0.055, 3.0], [0.004, 0.058, 0.1]]) b.add(half(0.046, 0.024), '#e2a758', { p: [x, 0.041, z], r: [0.12, a, 0.06] }, 'gem'); cut(b, [-0.026, 0.078, -0.012], 0.55, 0.78, true); cut(b, [0.04, 0.074, 0.026], 0.35, 0.72, true); for (let i = 0; i < 8; i++) leek(b, Math.cos(i * 2.4) * 0.022 * Math.sqrt(i + 0.6), i < 4 ? 0.105 : 0.075, Math.sin(i * 2.4) * 0.022 * Math.sqrt(i + 0.6), i, 0.85); },
};
