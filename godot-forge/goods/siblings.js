// 가붕's and 럭스's chapters (godot/beam.gd): a plate on the lever of the great light, with a signal of your own; and on the counter of the
// record house a price card. Real sizes in metres. The plate has its nail at the top and its back on z 0; the cards stand on y 0.
import * as T from 'three';
import { box, cyl, ball, sweep } from '../kit.js';
const PI = Math.PI, CREAM = '#fbf3df', NAVY = '#41566e', NUT = '#8a6245', OAK = '#bd8f62', GOLD = '#d2a857', CORAL = '#d9826b', INK = '#4a4038', BLUE = '#7fa6bd';
/** What the light does, as one would write it down: a round for a short one, a bar for a long one. */
const plate = (b, marks) => { b.add(sweep([[-0.05, -0.03, 0.006], [0, 0, 0.004], [0.05, -0.03, 0.006]], 0.0028, { n: 6 }), NUT).add(box(0.17, 0.088, 0.014, 0.012, 3), NAVY, { p: [0, -0.07, 0.008] }).add(box(0.15, 0.068, 0.006, 0.008, 2), CREAM, { p: [0, -0.07, 0.0145] }); const w = marks.reduce((s, m) => s + m, 0) + 0.016 * (marks.length - 1); let x = -w / 2; for (const m of marks) { b.add(box(m, 0.017, 0.006, 0.0083, 4), GOLD, { p: [x + m / 2, -0.07, 0.019] }, 'metal'); x += m + 0.016; } };
const card = (b, c) => { b.add(box(0.26, 0.026, 0.09, 0.01, 2), NUT, { p: [0, 0.013, 0] }).add(box(0.24, 0.17, 0.012, 0.012, 3), c, { p: [0, 0.112, 0], r: [-0.12, 0, 0] }).add(box(0.212, 0.142, 0.006, 0.008, 2), CREAM, { p: [0, 0.1125, 0.0075], r: [-0.12, 0, 0] }); };
const on = (x, y, z = 0.012) => [x, 0.112 + y * 0.993, z - y * 0.12]; // a place on the slanting card
const smile = (b, x, y, r) => b.add(sweep(Array.from({ length: 9 }, (_, i) => { const a = PI * (1.16 + 0.68 * i / 8); return on(x + Math.cos(a) * r, y + r * 0.55 + Math.sin(a) * r); }), 0.0042, { n: 6 }), CORAL).add(ball(0.0055, 10, 8), INK, { p: on(x - r * 0.42, y + r * 0.62) }).add(ball(0.0055, 10, 8), INK, { p: on(x + r * 0.42, y + r * 0.62) });
export const SIBLINGS = {
  signalmine(b) { plate(b, [0.017, 0.07]); }, signaltwo(b) { plate(b, [0.017, 0.017]); },
  /** The second customer pays with two smiles. */
  pricetwice(b) { card(b, BLUE); smile(b, -0.05, -0.01, 0.036); smile(b, 0.05, -0.01, 0.036); },
  /** The first customer of the day, for once: herself. A rosette, and one ray for every colour she likes. */
  pricefirst(b) { card(b, GOLD); ['#d9826b', '#e0a86a', '#e3cb7d', '#8fb58a', '#7fa6bd', '#7f86ad', '#a586ab'].forEach((c, i) => { const a = i / 7 * 2 * PI + PI / 2; b.add(box(0.012, 0.03, 0.004, 0.004, 2), c, { p: on(Math.cos(a) * 0.036, 0.008 + Math.sin(a) * 0.036), r: [-0.12, 0, a - PI / 2] }); }); b.add(cyl(0.021, 0.021, 0.008, 26).rotateX(PI / 2), GOLD, { p: on(0, 0.008, 0.013), r: [-0.12, 0, 0] }, 'metal'); for (const s of [-1, 1]) b.add(box(0.012, 0.036, 0.003, 0.003, 2), CORAL, { p: on(s * 0.011, -0.05, 0.0125), r: [-0.12, 0, s * 0.22] }); },
  /** The book of what is owed: thin, because nobody ever pays, and nobody is ever asked. */
  tabbook(b) { for (const s of [-1, 1]) { b.add(box(0.15, 0.01, 0.21, 0.005, 2), BLUE, { p: [s * 0.076, 0.005, 0], r: [0, 0, s * 0.03] }).add(box(0.138, 0.014, 0.196, 0.005, 2), CREAM, { p: [s * 0.073, 0.016, 0], r: [0, 0, s * 0.05] }); for (let i = 0; i < 5; i++) b.add(box(0.1 - (i * 37 % 4) * 0.012, 0.001, 0.0026, 0.0005), i === 4 && s > 0 ? CORAL : INK, { p: [s * 0.074 - 0.01, 0.0245, -0.07 + i * 0.03], r: [0, 0, s * 0.05] }); } b.add(cyl(0.0055, 0.0055, 0.15, 10).rotateX(PI / 2), OAK, { p: [0.17, 0.0255, 0.02], r: [0, 0.4, 0] }); },
};
