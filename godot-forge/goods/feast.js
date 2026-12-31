// What is set out when there is something to celebrate (godot/feast.gd): the birthday table on the plaza, one cake however many names, a candle for each, and a paper hat for an iguana.
// Real sizes in metres, on y 0.
import * as T from 'three';
import { box, cyl, ball, cap, lathe, sweep } from '../kit.js';
const PI = Math.PI, CREAM = '#fff6e6', OAK = '#c79a6c', NUT = '#8a6245', CORAL = '#e58b78', LEAF = '#7fae52', BERRY = '#d9534a', CLOTH = '#eadbbd';
const berry = (b, x, y, z, s = 1) => { b.add(lathe([[0, 0], [0.014, 0.004], [0.028, 0.026], [0.024, 0.042], [0.01, 0.05], [0, 0.05]], 16), BERRY, { p: [x, y, z], s }, 'gloss'); for (let i = 0; i < 5; i++) { const a = i * 2 * PI / 5; b.add(ball(0.009, 8, 6), LEAF, { p: [x + Math.cos(a) * 0.014 * s, y + 0.049 * s, z + Math.sin(a) * 0.014 * s], s: [1.5 * s, 0.35 * s, 0.7 * s], r: [0, -a, 0] }); } };
const puff = (b, x, y, z, s = 1) => { for (const [r, h] of [[0.026, 0], [0.019, 0.014], [0.011, 0.026]]) b.add(ball(r, 14, 9), CREAM, { p: [x, y + (h + 0.008) * s, z], s: [s, 0.62 * s, s] }); };
export const FEAST = {
  /** A round table with a cloth that falls in soft folds, and a row of small paper flags around its edge. */
  feasttable(b) {
    b.add(cyl(0.06, 0.075, 0.66, 18), NUT, { p: [0, 0.33, 0] }); for (let i = 0; i < 4; i++) { const a = i * PI / 2 + PI / 4; b.add(sweep([[0, 0.12, 0], [Math.cos(a) * 0.2, 0.09, Math.sin(a) * 0.2], [Math.cos(a) * 0.36, 0.02, Math.sin(a) * 0.36]], 0.028, { n: 10 }), NUT); }
    b.add(cyl(0.62, 0.62, 0.035, 60), OAK, { p: [0, 0.68, 0] });
    const n = 132, m = 9, v = [], ix = []; for (let k = 0; k <= m; k++) for (let i = 0; i <= n; i++) { const a = (i / n) * 2 * PI, t = k / m, f = Math.max(0, t - 0.12) / 0.88, r = 0.635 + 0.045 * f + 0.032 * f * Math.sin(a * 11) + 0.012 * f * Math.sin(a * 5 + 1); v.push(Math.cos(a) * r, 0.712 - 0.34 * t - 0.012 * f * Math.sin(a * 11 + 0.6), Math.sin(a) * r); }
    for (let k = 0; k < m; k++) for (let i = 0; i < n; i++) { const p = k * (n + 1) + i, q = p + n + 1; ix.push(p, p + 1, q, p + 1, q + 1, q); }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(v, 3)); g.setIndex(ix); g.computeVertexNormals(); b.add(g, CLOTH);
    b.add(lathe([[0, 0.704], [0.6, 0.704], [0.628, 0.707], [0.64, 0.7]], 72), CLOTH); for (const [r, w] of [[0.5, 0.011], [0.525, 0.004]]) b.add(new T.TorusGeometry(r, w, 6, 72).rotateX(PI / 2), '#9fbfae', { p: [0, 0.7085, 0], s: [1, 0.18, 1] });
    for (let i = 0; i < 22; i++) { const a = (i / 22) * 2 * PI, s = new T.Shape([new T.Vector2(-0.05, 0), new T.Vector2(0.05, 0), new T.Vector2(0, -0.085)]); b.add(new T.ExtrudeGeometry(s, { depth: 0.004, bevelEnabled: false }), [CORAL, '#f0c869', '#8fb8a8'][i % 3], { p: [Math.cos(a) * 0.69, 0.655 - 0.02 * Math.abs(Math.sin(a * 5.5)), Math.sin(a) * 0.69], r: [0, PI / 2 - a, 0] }); }
  },
  /** Two layers on a stand, cream that has run a little, and strawberries. The middle is left free for candles: y 0.335. */
  feastcake(b) {
    b.add(lathe([[0, 0], [0.13, 0], [0.12, 0.018], [0.035, 0.03], [0.03, 0.07], [0.09, 0.09], [0.31, 0.094], [0.318, 0.106], [0.3, 0.106], [0, 0.1]], 56), '#dfe9e2', {}, 'gloss');
    b.add(lathe([[0, 0.1], [0.25, 0.1], [0.262, 0.112], [0.262, 0.2], [0.246, 0.218], [0, 0.22]], 60), CREAM); b.add(cyl(0.2635, 0.2635, 0.03, 60), CORAL, { p: [0, 0.135, 0] }); b.add(cyl(0.2645, 0.2645, 0.006, 60), '#f6cfc2', { p: [0, 0.135, 0] });
    b.add(lathe([[0, 0.21], [0.155, 0.21], [0.165, 0.222], [0.165, 0.316], [0.15, 0.333], [0, 0.335]], 52), '#f9dcd2'); for (let i = 0; i < 17; i++) { const a = (i / 17) * 2 * PI, l = 0.018 + 0.026 * Math.abs(Math.sin(i * 2.3)); b.add(ball(0.0215, 12, 9), CREAM, { p: [Math.cos(a) * 0.153, 0.325 - l * 0.7, Math.sin(a) * 0.153], s: [1, l / 0.0215 + 0.5, 1] }); } b.add(lathe([[0, 0.332], [0.148, 0.332], [0.163, 0.322]], 52), CREAM);
    for (let i = 0; i < 10; i++) { const a = (i / 10) * 2 * PI + 0.2; puff(b, Math.cos(a) * 0.212, 0.219, Math.sin(a) * 0.212, 1.05); if (i % 2) berry(b, Math.cos(a) * 0.212, 0.247, Math.sin(a) * 0.212, 0.95); } for (let i = 0; i < 7; i++) { const a = (i / 7) * 2 * PI; puff(b, Math.cos(a) * 0.115, 0.334, Math.sin(a) * 0.115, 0.8); if (i % 7 !== 3) berry(b, Math.cos(a) * 0.115, 0.353, Math.sin(a) * 0.115, 0.7); }
  },
  /** A slice on a small plate, with its strawberry. */
  cakeslice(b) {
    b.add(lathe([[0, 0], [0.05, 0], [0.095, 0.012], [0.1, 0.018], [0.05, 0.008], [0, 0.008]], 36), '#dfe9e2', {}, 'gloss');
    const s = new T.Shape(); s.moveTo(0, 0.075); s.lineTo(-0.042, -0.045); s.quadraticCurveTo(0, -0.062, 0.042, -0.045); s.lineTo(0, 0.075); for (const [h, y, c, k] of [[0.02, 0.01, '#f3d9a6', 1], [0.007, 0.03, CORAL, 1.02], [0.02, 0.037, '#f3d9a6', 1], [0.014, 0.057, CREAM, 1.05]]) b.add(new T.ExtrudeGeometry(s, { depth: h, bevelEnabled: false, curveSegments: 8 }).rotateX(PI / 2), c, { p: [0, y + h, 0], s: [k, 1, k] }); puff(b, 0, 0.071, -0.022, 0.75); berry(b, 0, 0.087, -0.022, 0.7);
  },
  /** One candle, turned like a barley stick; the flame is a thing of its own, so that it can go out. */
  feastcandle(b) { b.add(cyl(0.009, 0.0095, 0.1, 14), '#fffaf0', { p: [0, 0.05, 0] }); for (const [c, o] of [['#8fb8a8', 0], ['#f0c869', PI]]) b.add(sweep(Array.from({ length: 26 }, (_, i) => { const u = i / 25; return [Math.cos(u * 9 + o) * 0.0088, 0.004 + u * 0.092, Math.sin(u * 9 + o) * 0.0088]; }), 0.0032, { n: 40 }), c); b.add(cyl(0.0014, 0.0014, 0.014, 6), '#4a3a30', { p: [0, 0.106, 0] }); },
  feastflame(b) { b.add(lathe([[0, 0], [0.0075, 0.006], [0.0085, 0.014], [0.004, 0.029], [0, 0.038]], 14), '#ffd27a', {}, 'lamp'); },
  /** A small folded card of wood to write a name on. The front looks to +z. */
  feastname(b) { b.add(box(0.23, 0.1, 0.012, 0.008, 2), '#ecd2a4', { p: [0, 0.052, 0], r: [-0.16, 0, 0] }); b.add(box(0.2, 0.012, 0.05, 0.005, 2), OAK, { p: [0, 0.006, 0.004] }); berry(b, -0.095, 0.1, 0.0, 0.5); },
  /** The morning after, on the same table: the stand with crumbs on it, plates in a pile, the forks, and a cloth somebody meant to come back to. The candles lie beside it (godot/morrow.gd). */
  feastover(b) {
    b.add(lathe([[0, 0], [0.13, 0], [0.12, 0.018], [0.035, 0.03], [0.03, 0.07], [0.09, 0.09], [0.31, 0.094], [0.318, 0.106], [0.3, 0.106], [0, 0.1]], 56), '#dfe9e2', { p: [-0.12, 0, -0.16], s: 0.8 }, 'gloss');
    for (let i = 0; i < 21; i++) { const a = i * 2.4, r = 0.03 + 0.17 * ((i * 0.43) % 1); b.add(ball(0.009 + 0.006 * ((i * 0.7) % 1), 6, 5), i % 4 ? '#f3d9a6' : CREAM, { p: [-0.12 + Math.cos(a) * r, 0.088, -0.16 + Math.sin(a) * r], s: [1.2, 0.6, 1] }); }
    b.add(lathe([[0, 0], [0.07, 0.004], [0.085, 0.012], [0.05, 0.016], [0, 0.014]], 20), CREAM, { p: [-0.17, 0.083, -0.11], s: [1, 1, 0.55], r: [0, 0.6, 0] });
    for (let i = 0; i < 5; i++) b.add(lathe([[0, 0], [0.05, 0], [0.095, 0.012], [0.1, 0.018], [0.05, 0.008], [0, 0.008]], 32), i % 2 ? '#f4eadb' : '#dfe9e2', { p: [0.32 + 0.006 * Math.sin(i * 2), i * 0.0115, -0.08 + 0.006 * Math.cos(i * 3)] }, 'gloss');
    for (let i = 0; i < 3; i++) { b.add(cap(0.0035, 0.09, 6).rotateZ(PI / 2), '#c3c7c4', { p: [0.33, 0.069 + i * 0.004, -0.08], r: [0, 0.5 + i * 0.8, 0] }, 'metal'); }
    b.add(box(0.2, 0.016, 0.15, 0.007, 2), '#8fb8a8', { p: [-0.34, 0.008, 0.2], r: [0, 0.4, 0] }); b.add(box(0.19, 0.016, 0.08, 0.007, 2), '#a5c9ba', { p: [-0.33, 0.022, 0.185], r: [0, 0.52, 0.03] });
  },
  /** A small book lying open, for a line from each friend. */
  feastbook(b) { b.add(box(0.2, 0.012, 0.14, 0.005, 2), CORAL, { p: [0, 0.006, 0] }); for (const s of [-1, 1]) { b.add(box(0.092, 0.012, 0.126, 0.005, 2), '#fff6e6', { p: [s * 0.046, 0.017, 0], r: [0, 0, s * 0.07] }); for (let i = 0; i < 3; i++) b.add(box(0.06, 0.002, 0.004, 0.001), '#c9b58c', { p: [s * 0.046, 0.0245 + 0.0, -0.032 + i * 0.026], r: [0, 0, s * 0.07] }); } b.add(cap(0.004, 0.1, 6).rotateZ(PI / 2), NUT, { p: [0.05, 0.031, 0.045], r: [0, 0.5, 0] }); },
  /** The paper hat 요동이 wears on 민재's day: a cone, two bands, a tuft, and a string that nobody has tied. */
  feasthat(b) { b.add(lathe([[0.085, 0], [0.08, 0.004], [0.004, 0.2], [0, 0.2]], 34), '#fff6e6'); for (const [y, c] of [[0.04, '#6fa89a'], [0.095, '#f0c869'], [0.148, '#6fa89a']]) { const r = 0.0855 - 0.0835 * (y / 0.2) + 0.0025; b.add(new T.TorusGeometry(r, 0.0085, 7, 34).rotateX(PI / 2), c, { p: [0, y, 0] }); } for (let i = 0; i < 11; i++) { const a = i * 2.4, u = (i % 5) / 5; b.add(ball(0.018, 9, 7), ['#f0c869', '#fff6e6', '#6fa89a'][i % 3], { p: [Math.cos(a) * 0.016, 0.205 + u * 0.018, Math.sin(a) * 0.016] }); } },
  /** '개인 기록': a little board on the counter, turned to the door. */
  restboard(b) { for (const s of [-1, 1]) b.add(cyl(0.008, 0.01, 0.2, 10), NUT, { p: [s * 0.13, 0.1, 0.01], r: [-0.12, 0, 0] }); b.add(box(0.32, 0.17, 0.016, 0.012, 2), '#f0dfb8', { p: [0, 0.14, 0], r: [-0.12, 0, 0] }); b.add(box(0.34, 0.016, 0.026, 0.006), NUT, { p: [0, 0.228, -0.011] }); b.add(sweep([[0.12, 0.226, 0.01], [0.14, 0.19, 0.022], [0.128, 0.16, 0.024]], 0.003, { n: 8 }), LEAF); b.add(ball(0.012, 9, 7), LEAF, { p: [0.128, 0.158, 0.026], s: [1.3, 0.7, 0.4], r: [0, 0, 0.6] }); },
};
