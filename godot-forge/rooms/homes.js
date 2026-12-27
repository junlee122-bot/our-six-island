// The friends' own homes: three sizes of one room and a loft. All that is there is the room; everything else is bought and carried in.
// The plaster is painted nearly white: every friend's own colour is laid over it in the game.
import * as T from 'three';
import { box, cyl, ball, sweep, lathe } from '../kit.js';
import { Work } from '../build.js';
import { boards, pane, spot, beam, lantern } from './rooms.js';
const PI = Math.PI, TRIM = '#fffaf0', OAK = '#c39a6b', FLOOR = ['#d9b485', '#cda678', '#e2c094', '#d3ac7e'], PALE = '#f7f4ee';
/** Plaster from a to b as seen from inside, boards to the hip, a rail over them. Gaps in the boards where a window comes low. */
function side(b, a, c, h = 3.0) {
  const L = Math.hypot(c[0] - a[0], c[1] - a[1]), k = spot(b, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2, -Math.atan2(c[1] - a[1], c[0] - a[0]));
  k.add(box(L + 0.12, h, 0.2, 0.02), PALE, { p: [0, h / 2, -0.1] }, 'wall'); const n = Math.round(L / 0.34);
  for (let i = 0; i < n; i++) k.add(box(L / n - 0.016, 0.82, 0.05, 0.018), i % 2 ? '#efe2cc' : '#f3e8d5', { p: [-L / 2 + ((i + 0.5) * L) / n, 0.41, 0.02] }, 'clay', 0.015);
  k.add(box(L, 0.08, 0.12, 0.03, 2), TRIM, { p: [0, 0.85, 0.05] }).add(box(L, 0.15, 0.1, 0.03, 2), TRIM, { p: [0, 0.075, 0.06] }).add(box(L + 0.1, 0.13, 0.28, 0.05, 2), OAK, { p: [0, h + 0.05, -0.08] }); return k;
}
/** Two cloths drawn aside from a window. */
const curtains = (k, x, y, w, h, c) => { k.add(cyl(0.022, 0.022, w + 0.7, 10), OAK, { p: [x, y + h / 2 + 0.2, 0.17], r: [0, 0, PI / 2] }); for (const s of [-1, 1]) { k.add(ball(0.045, 12, 9), OAK, { p: [x + s * (w / 2 + 0.36), y + h / 2 + 0.2, 0.17] }); for (let i = 0; i < 4; i++) k.add(sweep([[x + s * (w / 2 + 0.26 - i * 0.075), y + h / 2 + 0.18, 0.17], [x + s * (w / 2 + 0.27 - i * 0.062), y, 0.18], [x + s * (w / 2 + 0.25 - i * 0.07), y - h / 2 - 0.22, 0.17]], 0.046, { n: 8, ry: 0.6 }), i % 2 ? c : '#fbf3e4', {}, 'clay', 0.01); } };
function shell(X, Z, { wins, h = 3.0, lamps }) {
  const w = new Work(), b = w.b, F = 2.75, P = [[-X, F], [-X, -Z], [X, -Z], [X, F]]; boards(b, P, FLOOR, 0.36);
  const L = side(b, P[0], P[1], h), B = side(b, P[1], P[2], h), R = side(b, P[2], P[3], h), K = { L, B, R };
  for (const [s, x, y, a, q, kind] of wins) { pane(K[s], x, y, a, q, TRIM, kind === 'round'); if (kind !== 'round') curtains(K[s], x, y, a, q, '#dfe7dc'); }
  b.add(box(2 * X + 0.2, 0.26, 0.2, 0.05, 2), '#b58a5c', { p: [0, -0.16, F + 0.04] }); // the cut edge of the floor
  for (const [x, z] of lamps) { lantern(w, x, 2.62, z, 0.85, '#fff0d2', 3, 2); w.glow(x, 2.25, z, 5, 0.95); }
  w.places = {}; w.seats = []; w.out = P; return w;
}
const home1 = () => shell(3.0, 2.35, { wins: [['B', 0.9, 1.85, 1.35, 1.3], ['L', 0.2, 1.95, 0.95, 0.95, 'round']], lamps: [[0, 0.1]] });
const home2 = () => shell(4.1, 3.1, { wins: [['B', -1.5, 1.85, 1.35, 1.3], ['B', 1.0, 1.85, 1.35, 1.3], ['L', 0.3, 1.95, 1.05, 1.05, 'round']], lamps: [[-1.9, -0.2], [1.9, -0.2]] });
const home3 = () => shell(5.3, 3.9, { wins: [['B', -2.9, 1.85, 1.35, 1.3], ['B', -0.2, 1.9, 1.9, 1.4], ['L', 0.4, 1.9, 1.35, 1.3], ['R', 0.5, 1.95, 1.05, 1.05, 'round']], lamps: [[-2.6, -0.6], [0.4, -1.3], [2.9, 0.4]] });
/** Under the roof: a sloping ceiling's beams, one big round window. The stair comes up by the front, with a rail round it. */
function loft() {
  const w = shell(4.1, 2.7, { h: 2.5, wins: [['B', 0, 1.5, 1.55, 1.55, 'round']], lamps: [[-2.0, 0], [2.0, 0]] }), b = w.b;
  for (const s of [-1, 1]) b.add(sweep([[s * 4.05, 1.5, -2.62], [s * 2.2, 2.75, -2.6], [0, 3.45, -2.6]], 0.085, { n: 8 }), OAK); beam(b, [-4.1, -2.62], [4.1, -2.62], 2.52, 0.14, OAK); b.add(box(0.14, 1.0, 0.14, 0.03), OAK, { p: [0, 3.0, -2.6] });
  return w;
}
export const HOMES = { home1, home2, home3, loft }; void T, void lathe;
