// What lies on the bottom of the three waters one looks into at the museum (godot/pond_page.gd). Seen from the front; the middle stays free for whoever swims there.
import * as T from 'three';
import { cyl, blob, sweep } from '../kit.js';
const PI = Math.PI, at = (i, k) => (((Math.sin(i * 12.9898 + k * 78.233) * 43758.5453) % 1) + 1) % 1;
/** A floor of sand that rises to the back and the sides; `wave` lays ripples in it. */
const sand = (b, c, wave = 0) => { const nu = 120, nv = 90, pos = [], idx = []; for (let v = 0; v <= nv; v++) for (let u = 0; u <= nu; u++) { const x = (u / nu - 0.5) * 11, z = 2.6 - (v / nv) * 7.6, r = Math.hypot(x * 0.8, Math.min(0, z) * 1.1); pos.push(x, 0.5 * Math.max(0, (r - 2.1) / 3) ** 1.5 + Math.sin(x * 1.3 + z) * 0.025 + wave * Math.sin(z * 9 + Math.sin(x * 1.4) * 1.5), z); } for (let v = 0; v < nv; v++) for (let u = 0; u < nu; u++) { const a = v * (nu + 1) + u; idx.push(a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1); } const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals(); b.add(g, c); };
const rocks = (b, l, cols) => l.forEach(([x, z, r, h = 0.8], i) => b.add(blob(r, 3, 0.16), cols[i % cols.length], { p: [x, r * h * 0.35, z], s: [1.2, h, 1], r: [0, i * 1.3, 0] }, 'clay', 0.03));
const gravel = (b, n, cols, w, z0, z1, s = 1) => { for (let i = 0; i < n; i++) b.add(blob((0.035 + at(i, 1) * 0.045) * s, 1, 0.15), cols[Math.floor(at(i, 2) * cols.length)], { p: [(at(i, 3) - 0.5) * w, 0.02, z0 + at(i, 4) * (z1 - z0)], s: [1.2, 0.6, 1], r: [0, i, 0] }); };
/** A tuft of long leaves that lean with the water. */
const weed = (b, x, z, n, h, cols, lean = 0.1, t = 0.045) => { for (let i = 0; i < n; i++) { const a = i * 2.4, r = 0.05 + 0.02 * i, H = h * (0.65 + 0.35 * at(i, x * 7 + 5)), X = x + Math.cos(a) * r, Z = z + Math.sin(a) * r * 0.6; b.add(sweep([[X, 0, Z], [X + lean * 0.5 + Math.cos(a) * 0.05, H * 0.45, Z], [X + lean * 1.6 - Math.cos(a) * 0.05, H * 0.8, Z], [X + lean * 3, H, Z]], (u) => t * (1 - u * 0.85) + 0.004, { n: 6, ry: 0.28 }), cols[i % cols.length]); } };
export const TANK = {
  tank_fresh(b) { // a brook that widens into a lake: round stones, green leaves, a root
    sand(b, '#cfc79c'); const S = ['#8f9f98', '#a7ad98', '#b9a586'], G = ['#5f9a5a', '#7fae62', '#4f8a5e'];
    rocks(b, [[-2.3, -0.9, 0.55], [-1.75, -1.5, 0.4], [-2.8, -0.2, 0.34], [2.2, -1.4, 0.46], [2.75, -0.7, 0.3, 0.6], [0.6, -2.3, 0.36], [-0.55, -0.35, 0.16, 0.6], [1.15, 0.35, 0.13, 0.6], [-1.2, 0.55, 0.14, 0.55]], S);
    gravel(b, 120, ['#a7b3a6', '#c6ab88', '#8f9f98', '#e0d8be', '#9c8f78'], 6.4, -2.2, 1.5);
    for (const [x, z, n, h] of [[-3.1, -1.3, 9, 1.7], [-1.0, -2.3, 8, 1.35], [1.5, -2.2, 9, 1.6], [3.1, -1.3, 9, 1.9], [2.35, 0.1, 5, 0.6], [-2.05, 0.35, 5, 0.55], [0.1, -2.7, 7, 1.1]]) weed(b, x, z, n, h, G);
    b.add(sweep([[3.4, 0.05, -1.0], [2.5, 0.42, -1.3], [1.75, 0.5, -1.75], [1.05, 0.28, -1.9], [0.75, 0.02, -2.0]], (t) => 0.13 * (1 - t * 0.55), { n: 9 }), '#8a6a4c', {}, 'clay', 0.03); b.add(sweep([[2.1, 0.5, -1.5], [2.0, 0.85, -1.75], [1.75, 1.08, -1.9]], (t) => 0.06 * (1 - t * 0.6), { n: 7 }), '#8a6a4c');
  },
  tank_mouth(b) { // where the river meets the sea: long ripples, pebbles on one side and shells on the other, reeds that lean
    sand(b, '#d8c9a0', 0.03); rocks(b, [[-2.6, -1.1, 0.5, 0.6], [-1.9, -1.9, 0.38, 0.6], [-3.1, -0.3, 0.3, 0.6], [2.7, -1.6, 0.34, 0.6], [0.3, -2.5, 0.3, 0.55]], ['#9aa39a', '#b1a68c']);
    gravel(b, 90, ['#a7b3a6', '#b7a88e', '#8f9f98'], 3.4, -2.2, 1.2); for (const [x, z, n, h] of [[-3.0, -1.7, 11, 2.0], [-2.1, -2.5, 9, 1.7], [3.0, -2.1, 7, 1.2], [1.2, -2.8, 6, 0.95]]) weed(b, x, z, n, h, ['#8fa465', '#a9b574', '#7a9458'], 0.16, 0.034);
    for (let i = 0; i < 9; i++) { const x = 1.1 + at(i, 8) * 2.2, z = -1.6 + at(i, 9) * 2.4; b.add(new T.SphereGeometry(0.085, 14, 8, 0, 2 * PI, 0, PI / 2), ['#f0dccb', '#e2b9a5', '#f6efe2'][i % 3], { p: [x, 0.02, z], s: [1.15, 0.45, 1], r: [0.1, i, 0] }); }
  },
  tank_sea(b) { // the sand under the sea: pale and open, two rocks with what grows on them
    sand(b, '#ecdcb4', 0.02); rocks(b, [[-2.7, -1.5, 0.62], [-2.05, -2.0, 0.42], [2.5, -1.9, 0.52], [3.1, -1.2, 0.36], [-3.3, -0.7, 0.3, 0.6]], ['#8d8f98', '#a39a98', '#7f8a92']);
    for (const [x, y, z, h, c] of [[-2.75, 0.5, -1.35, 0.55, '#d9826f'], [-2.3, 0.35, -1.75, 0.42, '#e6a98c'], [2.45, 0.45, -1.7, 0.5, '#c97f93'], [3.05, 0.3, -1.05, 0.34, '#e6a98c']]) for (let i = 0; i < 6; i++) { const a = (i / 6) * 2 * PI, e = 0.16 + 0.05 * (i % 2); b.add(sweep([[x, y - 0.12, z], [x + Math.cos(a) * e * 0.6, y + h * 0.45, z + Math.sin(a) * e * 0.4], [x + Math.cos(a) * e * 1.5, y + h * (0.8 + 0.2 * (i % 2)), z + Math.sin(a) * e]], (t) => 0.045 * (1 - t * 0.45), { n: 7 }), c); }
    for (const [x, z, n, h] of [[-1.6, -2.7, 7, 1.5], [1.5, -2.8, 7, 1.3], [-3.4, -1.9, 6, 1.7]]) weed(b, x, z, n, h, ['#6f8a4f', '#8a9a55', '#5c7a55'], 0.06, 0.07);
    for (let i = 0; i < 7; i++) { const x = -1.9 + at(i, 8) * 4, z = -1.3 + at(i, 9) * 2.3; b.add(new T.SphereGeometry(0.08, 14, 8, 0, 2 * PI, 0, PI / 2), ['#f0dccb', '#e2b9a5', '#f6efe2'][i % 3], { p: [x, 0.02, z], s: [1.15, 0.45, 1], r: [0.1, i, 0] }); }
    { const s = new T.Shape(); for (let i = 0; i < 10; i++) { const a = (i / 10) * 2 * PI + 0.3, r = i % 2 ? 0.055 : 0.15; s[i ? 'lineTo' : 'moveTo'](Math.cos(a) * r, Math.sin(a) * r); } b.add(new T.ExtrudeGeometry(s, { depth: 0.02, bevelEnabled: true, bevelSize: 0.02, bevelThickness: 0.016, bevelSegments: 3 }).rotateX(-PI / 2), '#dd8b5f', { p: [1.5, 0.05, 0.2] }); } void cyl;
  },
};
