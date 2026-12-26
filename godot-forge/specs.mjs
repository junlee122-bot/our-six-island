// Glasses made to measure: rims sized to the eyes, resting just off the face,
// arms running back along the temples to behind the ears.
const add = (a, b, s = 1) => a.map((v, i) => v + b[i] * s), sub = (a, b) => a.map((v, i) => v - b[i]), dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], unit = (a) => { const l = Math.hypot(...a) || 1; return a.map((v) => v / l); };

/** Looks at a skin mesh along one axis: the outermost point under (u, v), or null. */
function probe(p, axis, sign) {
  const [a, b] = [0, 1, 2].filter((k) => k !== axis), C = 0.02, grid = new Map(), P = p.pos, I = p.idx;
  for (let i = 0; i < I.length; i += 3) { const t = [I[i], I[i + 1], I[i + 2]], u = t.map((v) => P[v * 3 + a]), w = t.map((v) => P[v * 3 + b]); for (let x = Math.floor(Math.min(...u) / C); x <= Math.floor(Math.max(...u) / C); x++) for (let y = Math.floor(Math.min(...w) / C); y <= Math.floor(Math.max(...w) / C); y++) { const k = x + ',' + y; if (!grid.has(k)) grid.set(k, []); grid.get(k).push(t); } }
  return (u, w) => { let best = null; for (const t of grid.get(Math.floor(u / C) + ',' + Math.floor(w / C)) ?? []) { const [A, B, D] = t.map((v) => [P[v * 3 + a], P[v * 3 + b], P[v * 3 + axis]]), d = (B[0] - A[0]) * (D[1] - A[1]) - (D[0] - A[0]) * (B[1] - A[1]); if (Math.abs(d) < 1e-12) continue; const s = ((u - A[0]) * (D[1] - A[1]) - (D[0] - A[0]) * (w - A[1])) / d, r = ((B[0] - A[0]) * (w - A[1]) - (u - A[0]) * (B[1] - A[1])) / d; if (s < -1e-3 || r < -1e-3 || s + r > 1.001) continue; const z = A[2] + (B[2] - A[2]) * s + (D[2] - A[2]) * r; if (best === null || z * sign > best * sign) best = z; } return best; };
}
/** A tube along points; `size(t)` gives [across, along-normal] radii. */
function tube(out, pts, size, closed, up) {
  const n = pts.length, R = 10, base = out.pos.length / 3;
  for (let i = 0; i < n; i++) { const a = pts[closed ? (i + n - 1) % n : Math.max(0, i - 1)], b = pts[closed ? (i + 1) % n : Math.min(n - 1, i + 1)], t = unit(sub(b, a)), s = unit(cross(up, t)), v = unit(cross(t, s)), [rs, rv] = size(i / (n - 1)); for (let k = 0; k < R; k++) { const q = (k / R) * Math.PI * 2, c = Math.cos(q), d = Math.sin(q); out.pos.push(...add(add(pts[i], s, c * rs), v, d * rv)); out.nor.push(...unit(add(s.map((x) => (x * c) / rs), v, d / rv))); out.uv.push(0.5, 0.5); } }
  for (let i = 0; i < (closed ? n : n - 1); i++) for (let k = 0; k < R; k++) { const a = base + i * R + k, b = base + i * R + ((k + 1) % R), c = base + ((i + 1) % n) * R + k, d = base + ((i + 1) % n) * R + ((k + 1) % R); out.idx.push(a, c, b, b, c, d); }
  if (!closed) for (const [e, f] of [[0, 1], [n - 1, 0]]) { const c = out.pos.length / 3; out.pos.push(...pts[e]); out.nor.push(...unit(sub(pts[e], pts[e ? e - 1 : 1]))); out.uv.push(0.5, 0.5); for (let k = 0; k < R; k++) { const a = base + e * R + k, b = base + e * R + ((k + 1) % R); f ? out.idx.push(c, b, a) : out.idx.push(c, a, b); } }
}
/** style: { x, y: eye centre; w, h: half size of a lens; box: 2 round … 4 square; r: rim; colour, top: heavier brow line } */
export function glasses(head, style) {
  const { x, y, w, h, box = 2.3, r = 0.0042, colour = [40, 30, 28], top = 1, gap = 0.006, lift = 0.35, ear } = style;
  const front = probe(head, 2, 1), side = probe(head, 0, 1), out = { pos: [], nor: [], uv: [], idx: [] }, N = 64, shape = (q) => { const c = Math.cos(q), s = Math.sin(q); return [Math.sign(c) * Math.abs(c) ** (2 / box) * w, Math.sign(s) * Math.abs(s) ** (2 / box) * h * (s < 0 ? 1.04 : 0.96)]; };
  // One gently wrapped plane for both lenses, pushed forward until nothing touches the face.
  const wrap = (px) => -0.55 * px * px, ring = Array.from({ length: N }, (_, i) => shape((i / N) * Math.PI * 2)); let z = -9;
  for (const d of [-1, 1]) for (const [a, b] of [...ring, [0, 0]]) { const s = front(d * x + a, y + b); if (s !== null) z = Math.max(z, s - wrap(d * x + a)); } z += gap + r;
  const at = (px, py) => [px, py, z + wrap(px)];
  for (const d of [-1, 1]) {
    tube(out, ring.map(([a, b]) => at(d * x + a, y + b)), (t) => [r * (1 + (top - 1) * Math.max(0, Math.sin(t * Math.PI * 2)) ** 0.7), r * 0.9], true, [0, 0, 1]);
    const hy = y + h * lift, outer = x + w * (1 - Math.abs(lift) ** box) ** (1 / box), e = ear ?? { y: hy + 0.004, z: head.s.lo[2] * 0.25 }, H = at(d * (outer + r), hy), path = [H, [H[0] + d * 0.008, hy, H[2] - 0.004]], z0 = H[2] - 0.012, M = 14; let wide = Math.abs(H[0]) + 0.008;
    for (let i = 0; i <= M; i++) { const t = i / M, pz = z0 + (e.z - z0) * t, py = hy + (e.y - hy) * t, s = side(py, pz); const want = Math.min((s ?? wide) + 0.005, wide + 0.012); wide = Math.max(want, wide - 0.02); path.push([d * wide, py, pz]); }
    path.push([d * (wide - 0.004), e.y - 0.012, e.z - 0.02], [d * (wide - 0.01), e.y - 0.035, e.z - 0.034]); tube(out, path, () => [r * 0.8, r * 1.05], false, [0, 1, 0]);
  }
  const inner = x - w; tube(out, Array.from({ length: 13 }, (_, i) => { const t = i / 6 - 1, p = at(t * (inner + r * 0.4), y + h * 0.3 + (1 - t * t) * 0.009); p[2] += (1 - t * t) * 0.004; return p; }), () => [r * 0.85, r * 0.85], false, [0, 1, 0]);
  const S = 8, tex = Buffer.alloc(S * S * 3); for (let i = 0; i < S * S; i++) tex.set(colour, i * 3);
  return { name: 'glasses', kind: 'glasses', pos: Float32Array.from(out.pos), nor: Float32Array.from(out.nor), uv: Float32Array.from(out.uv), idx: Uint32Array.from(out.idx), tex, w: S, h: S };
}
