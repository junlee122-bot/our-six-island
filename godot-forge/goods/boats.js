// The boat 민재 arrives on: carved after his 요동이, who is not on it. The bow is toward +z, the water at y 0. The head itself is cut from the real
// one and comes from bake.gd (`-- goods`), so that the two always have the same face; here is everything it sits on.
import * as T from 'three';
import { box, cyl, ball, sweep } from '../kit.js';
const PI = Math.PI, CORAL = '#ee7354', APRICOT = '#ffb27a', CREAM = '#ffe8b3', WHITE = '#fff8ea', WOOD = '#9a6a3f', GOLD = '#ffca57', K = 1.45;
const flat = (tris) => { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(tris.flat(2), 3)); g.computeVertexNormals(); return g; };
const star = (r, n = 4, inner = 0.4) => Array.from({ length: n * 2 }, (_, i) => { const a = (i / n) * PI, q = i % 2 ? r * inner : r; return [Math.sin(a) * q, Math.cos(a) * q]; });
/** Sailcloth between three corners, with the wind in it; and something sewn on both sides of it. */
const cloth = (b, [a, p, q], col, mark) => {
  const at = (u, w, off = 0) => { const x = [0, 1, 2].map((k) => a[k] + (p[k] - a[k]) * u + (q[k] - a[k]) * w); x[0] += 0.5 * Math.sin(PI * Math.min(1, u + w)) * (1 - u * 0.4) + off; return x.map((v) => v * K); }, N = 14, l = [];
  for (let i = 0; i < N; i++) for (let j = 0; j < N - i; j++) { const A = at(i / N, j / N), B = at((i + 1) / N, j / N), C = at(i / N, (j + 1) / N); l.push([A, B, C]); if (j < N - i - 1) l.push([B, at((i + 1) / N, (j + 1) / N), C]); }
  for (const s of [1, -1]) b.add(flat(s > 0 ? l : l.map(([x, y, z]) => [x, z, y])), col, { p: [s * 0.008, 0, 0] }); // seen from either side
  if (!mark) return; const on = (y, z, off) => at((y - a[1]) / (p[1] - a[1]), (z - a[2]) / (q[2] - a[2]), off), [cy, cz, r] = mark, s = star(r), t = [];
  for (const off of [-0.03, 0.03]) for (let i = 0; i < s.length; i++) for (let k = 0; k < 6; k++) { const c = [s[i], s[(i + 1) % s.length]], e = (f, v) => on(cy + v[1] * f, cz + v[0] * f, off), o = [e(k / 6, c[0]), e(k / 6, c[1]), e((k + 1) / 6, c[0]), e((k + 1) / 6, c[1])]; const two = [[o[0], o[2], o[3]], [o[0], o[3], o[1]]]; t.push(...two, ...two.map(([x, y, z]) => [x, z, y])); }
  b.add(flat(t), '#c47f2d');
};
/** A round body along a line that stays in the middle plane: it never twists, however steep it goes. */
const tube = (l, rad, n = 26) => { const pos = [], ix = []; l.forEach((p, i) => { const t = l[Math.min(l.length - 1, i + 1)].clone().sub(l[Math.max(0, i - 1)]).normalize(), up = new T.Vector3(0, t.z, -t.y); for (let k = 0; k < n; k++) { const a = (k / n) * 2 * PI, r = rad(i); pos.push(p.x + Math.cos(a) * r, p.y + up.y * Math.sin(a) * r, p.z + up.z * Math.sin(a) * r); } });
  for (let i = 0; i < l.length - 1; i++) for (let k = 0; k < n; k++) { const a = i * n + k, b = i * n + ((k + 1) % n); ix.push(a, b, a + n, b, b + n, a + n); } const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setIndex(ix); g.computeVertexNormals(); return g; };
const curve = (pts, n) => new T.CatmullRomCurve3(pts.map((p) => new T.Vector3(...p))).getPoints(n);
export const BOATS = {
  ferry(b) {
    const P = []; for (let i = 0; i <= 12; i++) { const t = i / 12; P.push([0.8 * Math.sin(PI * Math.min(1, t * 0.86 + 0.12)) ** 0.7, t]); }
    for (let i = 0; i < 12; i++) { const [w, t] = P[i], w2 = P[i + 1][0], z = (t - 0.46) * 4.2 * K; b.add(box((w + w2) * K, 0.34 * K, 0.36 * K, 0.085, 3), i % 3 === 1 ? '#f28160' : CORAL, { p: [0, 0.24 * K, z] }); b.add(box((w + w2) * 0.9 * K, 0.1 * K, 0.355 * K, 0.05, 2), WHITE, { p: [0, 0.46 * K, z] }); }
    b.add(cyl(0.07, 0.1, 6.1, 12), WOOD, { p: [0, 3.48, 0.29] }); b.add(sweep([[0, 1.23, 0.29], [0, 1.23, -2.75]], 0.062, { n: 8 }), WOOD); b.add(ball(0.13, 14, 10), GOLD, { p: [0, 6.56, 0.29] }, 'gloss');
    cloth(b, [[0, 0.95, 0.12], [0, 4.4, 0.12], [0, 0.95, -1.85]], WHITE, [2.0, -0.62, 0.36]); cloth(b, [[0, 0.8, 0.34], [0, 3.8, 0.3], [0, 0.72, 1.3]], '#99c5ae');
    b.add(flat([[[0, 6.45, 0.29], [0, 6.05, 0.29], [0.04, 6.25, -0.62]], [[0, 6.05, 0.29], [0, 6.45, 0.29], [0.04, 6.25, -0.62]]]), GOLD);
    // the breast the head rests on, pale below
    b.add(ball(1, 34, 24), CORAL, { p: [0, 0.83, 2.23], s: [0.745, 0.52, 0.773] }); b.add(ball(1, 34, 24), CORAL, { p: [0, 1.33, 2.32], s: [0.682, 0.725, 0.735] }); b.add(ball(1, 34, 20), '#ffd9a0', { p: [0, 0.78, 2.5], s: [0.6, 0.46, 0.8] });
    // four fans along his crown
    [[1.95, 2.66, 0.59], [1.89, 2.38, 0.48], [1.72, 2.12, 0.405], [1.54, 1.9, 0.34]].forEach(([y, z, h], i) => { const r = 0.254 - i * 0.019, l = curve([[0, y - 0.21, z], [0, y + 0.03, z - 0.01], [0, y + h * 0.51, z - 0.085], [0, y + h * 0.88, z - 0.194], [0, y + h, z - 0.287]], 16), w = [0.8, 1, 0.8, 0.43, 0.06]; b.add(sweep(l, (t) => { const f = Math.min(3.999, t * 4), k = Math.floor(f); return r * (w[k] + (w[k + 1] - w[k]) * (f - k)); }, { n: 20, ry: 1 }), ['#f26946', '#f0623f', '#ee5d3a', '#e85735'][i], { s: [0.62, 1, 1] }); });
    // his tail, curled up at the stern, in apricot rings
    const tail = curve([[0, 0.35, -2.12], [0, 0.47, -2.5], [0, 0.55, -2.85], [0, 0.62, -3.14], [0, 0.71, -3.42], [0, 0.85, -3.68], [0, 1.03, -3.87], [0, 1.24, -3.99], [0, 1.45, -4.03], [0, 1.63, -3.99], [0, 1.76, -3.9]], 60), R = [0.3, 0.455, 0.45, 0.405, 0.345, 0.285, 0.23, 0.18, 0.13, 0.078, 0.015], rad = (i) => { const f = Math.min(9.999, i / 6), k = Math.floor(f); return R[k] + (R[k + 1] - R[k]) * (f - k); };
    for (let k = 0; k < 10; k++) { const i0 = k * 6; b.add(tube(tail.slice(i0, i0 + 7), (i) => rad(i0 + i)), k > 6 ? '#ffd589' : k % 2 ? APRICOT : CORAL); }
    // a rail you can lean on, and three gold stars to a side
    for (const s of [-1, 1]) {
      const at = (t, y) => [s * (0.8 + 0.31 * Math.sin(t * PI)), y ?? 0.87 + 0.18 * (2 * t - 1) ** 2, -2.38 + 4.46 * t], line = (y) => Array.from({ length: 25 }, (_, i) => at(i / 24, y));
      b.add(sweep(line(), 0.07, { n: 12 }), CREAM); b.add(sweep(line(0.31), 0.095, { n: 12 }), APRICOT);
      for (const t of [0, 0.25, 0.5, 0.75, 1]) { const q = at(t); b.add(cyl(0.062, 0.07, 0.42, 12), '#a26235', { p: [q[0], q[1] - 0.2, q[2]] }); b.add(ball(0.1, 16, 12), GOLD, { p: [q[0], q[1] + 0.06, q[2]] }, 'gloss'); }
      for (const z of [-1.27, -0.17, 0.93]) { const x = s * (z === -0.17 ? 1.22 : 1.12); b.add(cyl(0.25, 0.25, 0.09, 30), '#fff2cd', { p: [x, 0.5, z], r: [0, 0, PI / 2] }); b.add(cyl(0.2, 0.2, 0.11, 30), '#429b88', { p: [x, 0.5, z], r: [0, 0, PI / 2] });
        const p = star(0.16), f = (v, e) => [x + s * e, 0.5 + v[1], z + v[0]]; b.add(flat(p.map((v, i) => { const w = p[(i + 1) % p.length], t = [f([0, 0], 0.085), f(v, 0.062), f(w, 0.062)]; return s > 0 ? t : [t[0], t[2], t[1]]; })), GOLD, {}, 'gloss'); }
    }
  },
};
