// Plates and gear that more than one villager wears.
import * as T from 'three';
export function armour(K) {
  const { TAU, lerp, ss, clamp, mul, joints } = K, V = (a) => new T.Vector3(...a);
  /** A stone in a gold ring. */
  const gem = (t, p, r, look, col, gold) => { t.add(new T.SphereGeometry(1, 18, 12), gold, { p, s: [r * 1.34, r * 1.34, r * 0.42], look }); const n = V(look).normalize(); t.add(new T.IcosahedronGeometry(r, 1).scale(0.82, 1.06, 0.6), col, { p: [p[0] + n.x * r * 0.32, p[1] + n.y * r * 0.32, p[2] + n.z * r * 0.32], look }); };
  /** A plate on the body: `at(u, w)` gives angle and height; raised in the middle, edged. */
  const plate = (t, S, at, col, edge, { o = 0.012, h = 0.012, e = 0.1, px = [96, 96], n = [18, 18], ...r } = {}) => t.sheet(n[0], n[1], (u, w) => { const [a, y] = at(u, w), k = Math.pow(Math.sin(Math.PI * clamp(u, 0.001, 0.999)) * Math.sin(Math.PI * clamp(w, 0.001, 0.999)), 0.22); return S.P(a, y, o - 0.01 + h * k); }, (u, w) => (Math.min(u, 1 - u) < e || Math.min(w, 1 - w) < e ? edge : typeof col === 'function' ? col(u, w) : col), { px, ...r });
  /** Points laid round an arm: `on(along, round, radius)`. e = 1 left, -1 right. */
  const arm = (e) => { const A = V(joints[e > 0 ? 'armL' : 'armR']), H = V(joints[e > 0 ? 'handL' : 'handR']), ax = H.clone().sub(A), L = ax.length(); ax.normalize(); const up = new T.Vector3(0, 1, 0).addScaledVector(ax, -ax.y).normalize(), fw = new T.Vector3().crossVectors(ax, up); return { L, on: (d, a, r) => A.clone().addScaledVector(ax, d).addScaledVector(up, Math.cos(a) * r).addScaledVector(fw, Math.sin(a) * r).toArray() }; };
  const metal = (t, e, part, ...sheet) => { const from = t.pos.length / 3; t.sheet(...sheet); (t.metal ??= []).push([from, t.pos.length / 3, e, part]); };
  /** Shoulder plates from the outermost in: [from, to, radius, radius, paint(u, w)]; `peak` draws the edge to a point. */
  const shoulders = (t, rows, { wide = 3.4, peak = 0.02, flare = 0.01, px = [140, 70] } = {}) => { for (const e of [-1, 1]) { const { on } = arm(e); for (const [d0, d1, r0, r1, paint] of rows) metal(t, e, 'arm', 26, 14, (u, w) => { const a = (u - 0.5) * wide, k = Math.pow(Math.sin(Math.PI * clamp(u, 0.001, 0.999)), 0.3), q = Math.pow(Math.max(0, Math.cos(a)), 4); return on(lerp(d0, d1, w) + peak * q * w, a, lerp(r0, r1, Math.sin(w * Math.PI * 0.5)) * (0.9 + 0.1 * k) + flare * q * w); }, paint, { px }); } };
  /** A cuff or bracer from t0 to t1 of the arm. */
  const cuff = (t, t0, t1, r0, r1, paint, px = [240, 80]) => { for (const e of [-1, 1]) { const { on, L } = arm(e); metal(t, e, 'fore', 28, 12, (u, w) => on(L * lerp(t0, t1, w), u * TAU, lerp(r0, r1, w) + 0.006 * Math.pow(Math.sin(Math.PI * w), 0.3)), paint, { ring: true, px }); } };
  /** Boot tops that rise to a point. */
  const greaves = (t, [cx, cz], y0, y1, peak, r0, r1, paint, px = [256, 160]) => { for (const e of [-1, 1]) t.sheet(36, 14, (u, w) => { const a = u * TAU - Math.PI, p = peak * Math.max(0, 1 - Math.abs(a) / 0.8), y = lerp(y0, y1 + p, w), r = lerp(r0, r1, w) + 0.006 * Math.pow(Math.sin(Math.PI * w), 0.3); return [e * cx + Math.sin(a) * r, y, cz + 0.004 + Math.cos(a) * r * 1.04]; }, paint, { ring: true, px }); };
  /** Metal does not bend: every sheet laid with `metal` moves whole, with the upper arm or the forearm. */
  const rigid = (pieces, trim, bones) => { const q = pieces.find((p) => p.tex === trim.tex); if (!q || !trim.metal) throw new Error('no metal on this trim'); const n = (b) => bones.indexOf(b); for (const [from, to, e, part] of trim.metal) for (let i = from; i < to; i++) { const S = e > 0 ? 'L' : 'R'; q.bi.set(part === 'fore' ? [n('fore' + S), 0, 0, 0] : [n('arm' + S), n('chest'), 0, 0], i * 4); q.bw.set(part === 'fore' ? [1, 0, 0, 0] : [0.72, 0.28, 0, 0], i * 4); } };
  /** Hangs a cloak from the chest and hips only, so it does not split with the legs. */
  const cloak = (q, bones) => { const c = bones.indexOf('chest'), h = bones.indexOf('hips'); for (let i = 0; i < q.pos.length / 3; i++) { const k = ss(0.72, 0.42, q.pos[i * 3 + 1]); q.bi.set([c, h, 0, 0], i * 4); q.bw.set([1 - k, k, 0, 0], i * 4); } return q; };
  /** A lock of hair along a path, flat side out, that never twists. */
  const lock = (t, path, rad, col, flat = 0.4) => t.sheet(12, path.length - 1, (u, w) => { const i = Math.round(w * (path.length - 1)), a = V(path[Math.max(0, i - 1)]), b = V(path[Math.min(path.length - 1, i + 1)]), tan = b.sub(a).normalize(), out = V([path[i][0], 0, path[i][2]]).normalize(), side = new T.Vector3().crossVectors(tan, out).normalize(), up = new T.Vector3().crossVectors(side, tan).normalize(), r = rad(w), q = u * TAU; return V(path[i]).addScaledVector(side, Math.cos(q) * r).addScaledVector(up, Math.sin(q) * r * flat).toArray(); }, (u, w) => mul(col, 0.95 + 0.07 * Math.sin(u * TAU * 3 + 1) + 0.05 * w), { ring: true, px: [48, 48] });
  return { gem, lock, plate, arm, shoulders, cuff, greaves, metal, rigid, cloak, V, mul };
}
