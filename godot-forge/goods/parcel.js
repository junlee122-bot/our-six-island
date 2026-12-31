// Things that come with a parcel, after the game was handed out. They are baked like all the others, and only the parcel carries them.
import { box, cyl, ball, sweep } from '../kit.js';
const NUT = '#8a6245', WOOD = '#b98a5c', CREAM = '#fbf1de', TEAL = '#3f8f8b', SUN = '#f0b35a', SKY = '#a9d3dc', SEA = '#4f97a8', RED = '#c9635a', LEAF = '#7f9f63', PINK = '#e39a92';
/** A postcard, painted with the few things one sees from the pier; standing on a ledge at z, leaning back. */
const card = (b, x, y, z, i) => {
  const lean = -0.24, at = (u, v, d = 0) => [x + u, y + 0.075 + v * Math.cos(lean) , z + v * Math.sin(lean) + d], r = [lean, 0, (i % 3 - 1) * 0.05], bit = (w, h, col, u, v, d = 0.004) => b.add(box(w, h, 0.003, 0.0012), col, { p: at(u, v, d), r });
  b.add(box(0.125, 0.15, 0.005, 0.002), CREAM, { p: at(0, 0), r }); bit(0.106, 0.128, [SKY, '#f6d9b2', '#cfe3c4', '#2f4a63'][i % 4], 0, 0);
  if (i % 4 === 0) { bit(0.106, 0.045, SEA, 0, -0.041, 0.006); bit(0.05, 0.014, RED, 0.01, -0.016, 0.008); bit(0.006, 0.05, NUT, 0.01, 0.014, 0.008); bit(0.028, 0.032, '#ffffff', 0.027, 0.018, 0.009); }
  if (i % 4 === 1) { b.add(ball(0.02, 18, 12), SUN, { p: at(0, 0.012, 0.005), s: [1, 1, 0.2] }); bit(0.106, 0.045, TEAL, 0, -0.041, 0.006); bit(0.04, 0.006, SUN, 0, -0.03, 0.008); }
  if (i % 4 === 2) { bit(0.006, 0.06, LEAF, 0, -0.03, 0.006); b.add(ball(0.019, 18, 12), PINK, { p: at(0, 0.014, 0.006), s: [1, 1.15, 0.25] }); bit(0.03, 0.012, LEAF, 0.012, -0.03, 0.006); }
  if (i % 4 === 3) { bit(0.024, 0.07, CREAM, -0.012, -0.012, 0.006); bit(0.028, 0.014, RED, -0.012, 0.03, 0.007); bit(0.05, 0.01, SUN, 0.026, 0.031, 0.006); }
};
export const PARCEL = {
  /** A rack of postcards for the post office's door: two slanting legs behind, three ledges with a string before each, and one gap where a card was just taken. */
  cardrack(b) {
    for (const s of [-1, 1]) { b.add(box(0.045, 1.12, 0.04, 0.012, 2), NUT, { p: [s * 0.33, 0.55, -0.02], r: [-0.2, 0, 0] }); b.add(box(0.035, 1.0, 0.03, 0.01, 2), NUT, { p: [s * 0.29, 0.49, -0.27], r: [0.22, 0, 0] }); b.add(ball(0.028, 18, 12), WOOD, { p: [s * 0.33, 1.115, -0.132] }); }
    b.add(box(0.7, 0.16, 0.025, 0.02, 3), TEAL, { p: [0, 1.03, -0.09], r: [-0.2, 0, 0] }); b.add(box(0.12, 0.08, 0.006, 0.004), CREAM, { p: [0, 1.035, -0.072], r: [-0.2, 0, 0] }); for (const s of [-1, 1]) b.add(sweep([[s * 0.055, 1.07, -0.075], [0, 1.03, -0.067]], 0.0035, { n: 4 }), RED);
    [0.24, 0.5, 0.76].forEach((y, k) => { const z = 0.075 - k * 0.053; b.add(box(0.66, 0.026, 0.075, 0.008, 2), WOOD, { p: [0, y, z] }); b.add(box(0.64, 0.17, 0.012, 0.004), '#caa27a', { p: [0, y + 0.095, z - 0.06], r: [-0.2, 0, 0] }); b.add(sweep([[-0.33, y + 0.05, z + 0.03], [0, y + 0.036, z + 0.036], [0.33, y + 0.05, z + 0.03]], 0.004, { n: 14 }), CREAM); for (let i = 0; i < 4; i++) if (k !== 1 || i !== 2) card(b, -0.225 + i * 0.15, y + 0.012, z + 0.004, i + k); });
    b.add(cyl(0.05, 0.038, 0.09, 24), RED, { p: [0.46, 0.045, 0.02] }).add(cyl(0.043, 0.043, 0.01, 24), '#6b4a38', { p: [0.46, 0.086, 0.02] }); b.add(cyl(0.005, 0.005, 0.1, 8), LEAF, { p: [0.46, 0.14, 0.02] }).add(ball(0.026, 18, 14), PINK, { p: [0.46, 0.2, 0.02], s: [1, 1.2, 1] });
  },
};
