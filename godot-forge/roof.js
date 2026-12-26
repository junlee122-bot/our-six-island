// Korean tiled roof: concave slopes, corners that lift, rows of convex
// tiles, plastered ridges and painted rafters under the eaves.
import * as T from 'three';
import { sweep, cyl, clamp, box } from './kit.js';

const V = (x, y, z) => new T.Vector3(x, y, z);

function skin(fn, nu, nv, thick) {
  const top = [], idx = [], N = (nu + 1) * (nv + 1);
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) top.push(fn(i / nu, j / nv));
  const pos = [...top, ...top.map((p) => V(p.x, p.y - thick, p.z))].flatMap((p) => [p.x, p.y, p.z]);
  for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
    const a = j * (nu + 1) + i, b = a + 1, c = a + nu + 1, d = c + 1;
    idx.push(a, c, b, b, c, d, a + N, b + N, c + N, b + N, d + N, c + N);
  }
  const edge = (a, b) => idx.push(a, b, a + N, b, b + N, a + N, b, a, a + N, b, a + N, b + N);
  for (let i = 0; i < nu; i++) edge(nv * (nu + 1) + i, nv * (nu + 1) + i + 1);
  for (let j = 0; j < nv; j++) { edge(j * (nu + 1), (j + 1) * (nu + 1)); edge(j * (nu + 1) + nu, (j + 1) * (nu + 1) + nu); }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals();
  // Outward side up, whichever way the surface function runs.
  if (g.attributes.normal.getY(Math.floor(N / 2)) < 0) { for (let i = 0; i < idx.length; i += 3) [idx[i], idx[i + 1]] = [idx[i + 1], idx[i]]; g.setIndex(idx); g.computeVertexNormals(); }
  return g;
}

export function tileRoof(b, o) {
  const { x, y, z, Lr, Le, D, H, vg = 0.5, lift = 0.5, flare = 0.05, gap = 0.27, tile = '#3d4a57', rib = '#4b5a68', cap = '#9fb0b8', ridge = '#e9e6dc', gable = '#e6dcc6', rafter = '#2f7d6b', tip = '#c9452f', rib_r = 0.075, rafters = true } = o;
  const Y = (v) => H * Math.pow(Math.max(0, 1 - v), 1.45), Z = (v) => D * v, X = (v) => (v <= vg || vg >= 1 ? Lr : Lr + ((Le - Lr) * (v - vg)) / (1 - vg));
  const k = (c, v) => 1 + flare * c ** 4 * v * v, up = (c, v) => lift * c ** 3.4 * v ** 2.2;
  const F = (s, v, d) => { const c = Math.abs(s); return V(x + s * X(v) * k(c, v), y + Y(v) + up(c, v), z + d * Z(v) * k(c, v)); };
  const S = (t, v, d) => { const c = Math.abs(t); return V(x + d * X(v) * k(c, v), y + Y(v) + up(c, v), z + t * Z(v) * k(c, v)); };
  const raise = (p, h) => V(p.x, p.y + h, p.z);
  for (const d of [1, -1]) {
    b.add(skin((u, v) => F(u * 2 - 1, v, d), 28, 12, 0.14), tile, {}, 'clay', 0.01);
    const n = Math.floor(Le / gap);
    for (let i = -n; i <= n; i++) {
      const xi = i * gap, ax = Math.abs(xi), v0 = ax <= Lr - 0.05 || vg >= 1 ? 0.03 : vg + ((ax - Lr) / (Le - Lr)) * (1 - vg);
      if (v0 > 0.96) continue;
      const pts = []; for (let j = 0; j <= 8; j++) { const v = v0 + (1.005 - v0) * (j / 8); pts.push(raise(F(clamp(xi / X(v), -1, 1), v, d), 0.01)); }
      b.add(sweep(pts, rib_r, { n: 4, half: true, caps: false }), rib, {}, 'clay', 0.02);
      const e = pts[8];
      b.add(cyl(rib_r * 1.12, rib_r * 1.12, 0.05, 8), cap, { p: [e.x, e.y + 0.02, e.z], r: [Math.PI / 2, 0, 0] });
    }
    if (rafters) for (let i = 0, m = Math.round((Le * 2) / 0.42); i <= m; i++) {
      const s = -0.95 + (1.9 * i) / m, a = F(s, 0.55, d), e = F(s, 0.965, d);
      b.add(sweep([raise(a, -0.26), raise(e, -0.2)], 0.055, { n: 6 }), rafter);
      b.add(cyl(0.058, 0.058, 0.02, 8), tip, { p: [e.x, e.y - 0.2, e.z + d * 0.012], r: [Math.PI / 2, 0, 0] });
    }
    if (vg < 1) {
      b.add(skin((u, v) => S(u * 2 - 1, vg + v * (1 - vg), d), 18, 6, 0.14), tile, {}, 'clay', 0.01);
      const m = Math.floor(D / gap);
      for (let i = -m; i <= m; i++) {
        const zi = i * gap, v0 = Math.max(vg + 0.01, Math.abs(zi) / D);
        if (v0 > 0.96) continue;
        const pts = []; for (let j = 0; j <= 6; j++) { const v = v0 + (1.005 - v0) * (j / 6); pts.push(raise(S(clamp(zi / Z(v), -1, 1), v, d), 0.01)); }
        b.add(sweep(pts, rib_r, { n: 4, half: true, caps: false }), rib, {}, 'clay', 0.02);
        const e = pts[6];
        b.add(cyl(rib_r * 1.12, rib_r * 1.12, 0.05, 8), cap, { p: [e.x, e.y + 0.02, e.z], r: [0, 0, Math.PI / 2] });
      }
      for (const q of [1, -1]) {
        const pts = []; for (let j = 0; j <= 9; j++) pts.push(raise(F(q, vg + (0.98 - vg) * (j / 9), d), 0.1));
        b.add(sweep(pts, (t) => 0.13 + 0.03 * t, { n: 8, ry: 1.25 }), ridge);
      }
    }
    // Gable wall and the ridge that runs down its edge.
    const g = new T.BufferGeometry(), pos = [], ex = x + d * (Lr - 0.12);
    for (let j = 0; j < 8; j++) {
      const v0 = (vg * j) / 8, v1 = (vg * (j + 1)) / 8, q = (v, s) => [ex, y + Y(v) - 0.05, z + s * Z(v)], base = y + Y(vg) - 0.1;
      const A = q(v0, -1), B = q(v1, -1), C = q(v1, 1), Dd = q(v0, 1);
      pos.push(...A, ...B, ...C, ...A, ...C, ...Dd, ...C, ...B, ...A, ...Dd, ...C, ...A);
      if (j === 7) pos.push(...B, ex, base, B[2], ...C);
    }
    g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.computeVertexNormals();
    b.add(g, gable);
    for (const q of [1, -1]) {
      const pts = []; for (let j = 0; j <= 6; j++) { const v = 0.02 + (vg - 0.02) * (j / 6); pts.push(V(x + d * Lr, y + Y(v) + 0.09, z + q * Z(v))); }
      b.add(sweep(pts, 0.12, { n: 8, ry: 1.2 }), ridge);
    }
  }
  const pts = []; for (let i = -8; i <= 8; i++) pts.push(V(x + (i / 8) * (Lr + 0.12), y + H + 0.14 + 0.16 * Math.abs(i / 8) ** 3, z));
  b.add(sweep(pts, 0.17, { n: 8, ry: 1.35 }), ridge);
  b.add(sweep(pts.map((p) => raise(p, 0.22)), 0.1, { n: 6 }), rib);
  for (const q of [1, -1]) b.add(box(0.2, 0.42, 0.3, 0.08, 2), rib, { p: [x + q * (Lr + 0.1), y + H + 0.5, z], r: [0, 0, -q * 0.25] });
}
