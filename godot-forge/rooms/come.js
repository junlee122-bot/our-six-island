// Homes of those who move in later. One thought in each room, as in nests.js.
// 나루: whoever races alone needs both sides of the board. So the whole room is a course, and the winner's name has always been the same.
import * as T from 'three';
import { box, cyl, ball, lathe, sweep, lerp } from '../kit.js';
import { Work } from '../build.js';
import { pick, spot, pane, boards, rug, lantern, tin, stool, basket } from './rooms.js';
import { PI, OAK, NUT, IVORY, BRASS, NAVY, ROPE, ring, cushion, cup, walls, table, shelf, bed, rope, shoes } from './own.js';
import { boat } from '../goods/naru.js';
const RED = '#d8574a', PAPER = '#fbf6e8', WATER = '#8fc4d0', YELLOW = '#f2c14e', SAND = '#ecdfc2';
const sail = (k, x, y, z, r, c = PAPER, s = 1.35) => boat(k, c, c === RED ? '#ef8d7e' : '#e7dfcb', { p: [x, y, z], r: [0, r, 0] }, s);

function dock() {
  const w = new Work(), b = w.b, SEA = '#5f86a0', TR = '#f4ead3', P = [[-4.3, 3.2], [-4.3, -2.95], [4.3, -2.95], [4.3, 3.2]]; boards(b, P, ['#c9a273', '#bd9566', '#d2ad80', '#c49b6c'], 0.42);
  const [L, K, R] = walls(b, P, { col: '#f5eddb', low: SEA, trim: TR, h: 3.2, lowH: 0.8 });
  pane(K, -1.95, 2.02, 1.7, 1.45, TR); pane(K, 1.15, 2.02, 1.7, 1.45, TR); // toward the water
  // the course: a long gutter on trestles under both windows, a start and a finish, two boats on it
  { const k = spot(b, -0.4, -2.38), N = 6.0; for (const x of [-2.6, -0.9, 0.9, 2.6]) for (const s of [-1, 1]) k.add(cyl(0.035, 0.045, 0.74, 10), NUT, { p: [x, 0.36, s * 0.16], r: [-s * 0.12, 0, 0] }); for (const s of [-1, 1]) k.add(box(N, 0.2, 0.05, 0.02, 2), OAK, { p: [0, 0.82, s * 0.25] }).add(box(0.05, 0.2, 0.55, 0.02, 2), OAK, { p: [s * N / 2, 0.82, 0] }); k.add(box(N, 0.04, 0.5, 0.01), NUT, { p: [0, 0.74, 0] }).add(box(N - 0.06, 0.02, 0.46, 0.004), WATER, { p: [0, 0.852, 0] }, 'gloss');
    for (let i = 0; i < 9; i++) k.add(sweep(Array.from({ length: 9 }, (_, j) => [-2.7 + i * 0.66 + j * 0.03, 0.8635, -0.12 + ((i * 7) % 5) * 0.06 + 0.012 * Math.sin(j * 1.5)]), 0.006, { n: 5, ry: 0.35 }), '#e4f3f3'); k.add(box(0.012, 0.012, 0.46, 0.003), PAPER, { p: [-2.45, 0.865, 0] });
    for (const s of [-1, 1]) k.add(cyl(0.02, 0.02, 0.44, 10), NUT, { p: [2.45, 1.1, s * 0.25] }); for (let i = 0; i < 8; i++) for (let j = 0; j < 2; j++) k.add(box(0.012, 0.066, 0.063, 0.003), (i + j) & 1 ? '#3b3f47' : PAPER, { p: [2.45, 1.29 - j * 0.066, -0.22 + i * 0.063] });
    sail(k, 0.35, 0.875, -0.1, PI / 2, RED); sail(k, 0.05, 0.875, 0.1, PI / 2 + 0.06); }
  // the board of winners. Two places, one name; under them a third line that nobody has filled
  { const k = R, X = -0.75; k.add(box(1.75, 1.2, 0.06, 0.03, 2), NUT, { p: [X, 1.98, 0.05] }).add(box(1.6, 1.06, 0.03, 0.01), '#35525a', { p: [X, 1.98, 0.078] }); for (const y of [2.2, 1.9]) k.add(box(1.42, 0.008, 0.006, 0.002), '#a9c3c2', { p: [X, y - 0.12, 0.097] }); k.add(box(0.7, 0.05, 0.1, 0.02), OAK, { p: [X, 1.36, 0.1] }).add(cyl(0.017, 0.017, 0.11, 10).rotateZ(PI / 2), PAPER, { p: [X - 0.1, 1.4, 0.12] }).add(box(0.13, 0.05, 0.07, 0.015, 2), '#5d6f86', { p: [X + 0.18, 1.41, 0.12] });
    const Z = [-2.95, 3.2], at = (Z[0] + Z[1]) / 2 + X; w.board = [4.3, 1.98, at]; const o = { plain: true, bg: '#35525a', fg: '#fff3d8', r: [0, -PI / 2, 0] }; w.sign('1등  나루', 1.15, 0.24, [4.197, 2.24, at], o); w.sign('2등  나루', 1.15, 0.24, [4.197, 1.94, at], { ...o, fg: '#e3dcc8' }); }
  // the workbench: a plank being planed, curls of wood, a jar of red paper; and an oar that is being given its stripe
  { const k = spot(b, 3.72, 1.55, -PI / 2); table(k, 1.7, 0.72, 0.84, OAK); k.add(box(1.15, 0.05, 0.2, 0.012, 2), '#e3c79c', { p: [-0.15, 0.87, 0.02] }).add(box(0.27, 0.09, 0.1, 0.03, 3), NUT, { p: [0.12, 0.94, 0.02] }).add(ball(0.035, 12, 10), NUT, { p: [0.2, 1.0, 0.02] }); for (let i = 0; i < 7; i++) k.add(new T.TorusGeometry(0.026 + (i % 3) * 0.006, 0.006, 6, 16, 5.2), '#f0dcb6', { p: [-0.62 + ((i * 5) % 7) * 0.13, i % 2 ? 0.87 : 0.03, i % 2 ? 0.2 : 0.42 + (i % 3) * 0.08], r: [i, i * 1.3, 0] }); tin(k, 0.62, 0.845, -0.14, RED, 0.9); k.add(box(0.2, 0.012, 0.16, 0.004), RED, { p: [0.6, 0.85, 0.16], r: [0, 0.3, 0] }).add(box(0.2, 0.012, 0.16, 0.004), PAPER, { p: [0.57, 0.86, 0.17], r: [0, -0.1, 0] }); }
  // a shelf for those that have raced: the older, the paler
  shelf(L, 0.85, 1.62, 2.1, 0.28); shelf(L, 0.85, 2.16, 2.1, 0.28); for (let i = 0; i < 9; i++) sail(L, 0.02 + (i % 5) * 0.42 + (i > 4 ? 0.18 : 0), i > 4 ? 2.21 : 1.67, 0.17, 1.1 + (i % 3) * 0.3, pick([PAPER, '#f3e3cf', RED, '#e9dcc0', '#efc4b8'], i), 1.2);
  // the bed in the hull of a boat that sails no more
  { const k = spot(b, -3.05, 1.05), LEN = 2.5, n = 14; for (const s of [-1, 1]) for (let j = 0; j < 3; j++) k.add(sweep(Array.from({ length: n + 1 }, (_, i) => { const t = i / n * 2 - 1, q = Math.sqrt(Math.max(0, 1 - Math.abs(t) ** 2.6)); return [s * (0.44 + j * 0.09) * q, 0.14 + j * 0.15 + 0.12 * t * t, t * LEN / 2]; }), 0.075, { n: 8, ry: 1 }), [NAVY, SEA, IVORY][j]); for (const z of [-0.62, 0.62]) k.add(box(1.1, 0.12, 0.13, 0.03, 2), NUT, { p: [0, 0.06, z] });
    k.add(box(0.84, 0.16, 1.9, 0.07, 4), '#f7ecd6', { p: [0, 0.36, 0] }).add(box(0.56, 0.14, 0.34, 0.065, 4), IVORY, { p: [0, 0.5, -0.7], r: [-0.12, 0, 0] }).add(box(0.9, 0.14, 1.12, 0.065, 4), YELLOW, { p: [0, 0.46, 0.3] }).add(box(0.91, 0.145, 0.18, 0.06, 4), IVORY, { p: [0, 0.465, -0.2] }); }
  { const k = spot(b, -3.95, -1.35, PI / 2); for (const x of [-0.36, 0, 0.36]) k.add(cyl(0.02, 0.02, 0.1, 10).rotateX(PI / 2), BRASS, { p: [x, 1.72, -0.28] }, 'gloss'); k.add(box(1.0, 0.09, 0.04, 0.02, 2), NUT, { p: [0, 1.72, -0.32] }); k.add(box(0.3, 0.52, 0.09, 0.05, 3), NAVY, { p: [-0.36, 1.42, -0.26] }).add(sweep([[0, 1.7, -0.24], [-0.09, 1.5, -0.25], [0.08, 1.42, -0.24], [0, 1.68, -0.23]], 0.03, { n: 7, ry: 0.5 }), YELLOW); for (let i = 0; i < 4; i++) k.add(ring(0.17 - i * 0.012, 0.022, false), ROPE, { p: [0.36, 1.5, -0.25 + i * 0.03] }); }
  // lanes on the floor, as far as the door: and where they end, a chair for whoever watches
  for (const x of [-1.05, -0.15, 0.75]) for (let i = 0; i < 6; i++) b.add(box(0.05, 0.01, 0.42, 0.004), SAND, { p: [x, 0.006, -1.45 + i * 0.68] }); for (let i = 0; i < 14; i++) for (let j = 0; j < 2; j++) b.add(box(0.128, 0.012, 0.128, 0.003), (i + j) & 1 ? '#4c5158' : PAPER, { p: [-1.05 + 0.064 + i * 0.13, 0.007, 2.1 + j * 0.128] });
  rug(b, 1.95, 0.15, 0.95, 0.85, [SEA, SAND, RED]); cushion(b, 1.5, 0.2, 0.05, YELLOW); cushion(b, 2.45, 0.05, 0.05, NAVY); { const k = spot(b, 1.95, 0.6); k.add(box(0.5, 0.2, 0.34, 0.03, 2), OAK, { p: [0, 0.14, 0] }); cup(k, -0.11, 0.245, 0, PAPER, 1.1); cup(k, 0.12, 0.245, 0.03, RED, 1.1); }
  basket(spot(b, 2.9, -1.35), 0, 0, 0, 0.5, 0.36, 0.2); for (let i = 0; i < 4; i++) b.add(cyl(0.02, 0.02, 0.5 + i * 0.05, 9), pick([PAPER, RED, WATER, PAPER], i), { p: [2.8 + i * 0.07, 0.32, -1.36 + (i % 2) * 0.09], r: [0.12, 0, 0.1 - i * 0.07] });
  shoes(b, 1.35, 2.72, NAVY, -0.1); w.seats = [[1.5, 0.2, 0.45, 0.2, 0, 'floor'], [2.45, 0.05, -0.45, 0.2, 0, 'floor']];
  lantern(w, -2.0, 2.7, 0.3, 0.95, '#ffe6b4', 0, 0); lantern(w, 2.1, 2.75, 0.5, 0.95, '#ffe6b4', 0, 0); for (const [x, y, z, r, e] of [[-2.0, 2.3, 0.4, 5, 0.9], [2.1, 2.35, 0.6, 5, 0.9], [0, 2.2, -1.7, 4.4, 0.7]]) w.glow(x, y, z, r, e);
  w.places = { keeper: [0.9, -1.45, 0.1] }; w.out = P; return w;
}
export const COME = { dock }; void lathe, void lerp, void stool;
