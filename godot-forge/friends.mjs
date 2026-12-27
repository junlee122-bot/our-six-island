// Turns a split Tripo model into wardrobe pieces on the village's shared skeleton.
//   node friends.mjs <folder with <id>-seg.glb> <out folder> [id…]
// Every friend is cut into hair, head, arms, legs, top, bottom, shoes. Pieces
// share one size and one skeleton, so any top fits any friend.
import { ironFace, paintFace, pictureEyes } from './face.mjs';
import { createRequire } from 'node:module'; import { readFile, writeFile, mkdir, readdir } from 'node:fs/promises';
const req = createRequire(process.env.MESHTOOLS ?? import.meta.url), load = (n) => import(req.resolve(n));
const { NodeIO } = await load('@gltf-transform/core'), { ALL_EXTENSIONS } = await load('@gltf-transform/extensions'), { MeshoptDecoder, MeshoptSimplifier } = await load('meshoptimizer'), sharp = createRequire(import.meta.url)('sharp');
await MeshoptDecoder.ready; await MeshoptSimplifier.ready; MeshoptSimplifier.useExperimentalFeatures = true;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.decoder': MeshoptDecoder });
import { glasses } from './specs.mjs'; import { LOOKS, FIT } from './looks.mjs';
export const IDS = ['dowon', 'gangjae', 'minseo', 'seungjun', 'minjae', 'jaemin', 'hohyeon', 'yuchan'];
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), ss = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
/** Collar height every body is scaled to, and the joints (metres, x = the person's left). */
export const COLLAR = 0.84, JOINTS = { hips: [0, 0.46, 0], chest: [0, 0.55, 0], head: [0, 0.84, -0.01], legL: [0.11, 0.44, 0], legR: [-0.11, 0.44, 0], shinL: [0.115, 0.24, 0], shinR: [-0.115, 0.24, 0], armL: [0.148, 0.748, -0.005], armR: [-0.148, 0.748, -0.005], foreL: [0.25, 0.637, 0], foreR: [-0.25, 0.637, 0], handL: [0.325, 0.575, 0.01], handR: [-0.325, 0.575, 0.01] };
export const BONES = Object.keys(JOINTS), B = Object.fromEntries(BONES.map((b, i) => [b, i]));

async function read(file) {
  const d = await io.read(file), out = [];
  for (const n of d.getRoot().listNodes()) { const m = n.getMesh(); if (!m) continue; const w = n.getWorldMatrix(); for (const p of m.listPrimitives()) {
    const P = p.getAttribute('POSITION'), N = p.getAttribute('NORMAL'), U = p.getAttribute('TEXCOORD_0'), c = P.getCount(), pos = new Float32Array(c * 3), nor = new Float32Array(c * 3), uv = new Float32Array(c * 2), a = [];
    for (let i = 0; i < c; i++) { P.getElement(i, a); const x = w[0] * a[0] + w[4] * a[1] + w[8] * a[2] + w[12], y = w[1] * a[0] + w[5] * a[1] + w[9] * a[2] + w[13], z = w[2] * a[0] + w[6] * a[1] + w[10] * a[2] + w[14]; pos.set([-z, y, x], i * 3); N.getElement(i, a); nor.set([-a[2], a[1], a[0]], i * 3); U.getElement(i, a); uv.set([a[0], a[1]], i * 2); }
    const im = sharp(Buffer.from(p.getMaterial().getBaseColorTexture().getImage())).removeAlpha(), { data, info } = await im.raw().toBuffer({ resolveWithObject: true });
    out.push({ name: n.getName(), pos, nor, uv, idx: Uint32Array.from(p.getIndices().getArray()), tex: data, w: info.width, h: info.height });
  } }
  return out;
}
export function stats(p) {
  const lo = [9, 9, 9], hi = [-9, -9, -9], c = [0, 0, 0], col = [0, 0, 0], n = p.pos.length / 3; let sk = 0;
  for (let i = 0; i < n; i++) { for (let k = 0; k < 3; k++) { const v = p.pos[i * 3 + k]; lo[k] = Math.min(lo[k], v); hi[k] = Math.max(hi[k], v); c[k] += v / n; } const q = (clamp(Math.floor(p.uv[i * 2 + 1] * p.h), 0, p.h - 1) * p.w + clamp(Math.floor(p.uv[i * 2] * p.w), 0, p.w - 1)) * 3, r = p.tex[q], g = p.tex[q + 1], b = p.tex[q + 2]; col[0] += r / n; col[1] += g / n; col[2] += b / n; if (r > 130 && r - b > 45 && r > g && g > b * 0.95) sk++; }
  return { lo, hi, c, col: col.map(Math.round), skin: sk / n, n };
}
/** What a piece is, from where it sits and whether it is skin. */
function kind(s) { // heights in metres on the 1.6 m figure
  const y0 = s.lo[1], y1 = s.hi[1], cy = s.c[1], side = Math.abs(s.c[0]), wide = s.hi[0] - s.lo[0], pale = Math.min(...s.col) > 232;
  if (pale && (wide < 0.01 || s.hi[2] - s.lo[2] < 0.01)) return 'drop';
  if (y1 > 1.3 && s.skin < 0.4) return 'hair'; if (y1 > 1.05 && y0 > 0.7) return s.skin > 0.45 && s.n > 4000 ? 'head' : side > 0.25 || s.n > 6000 ? 'hair' : 'face';
  if (y1 < 0.22) return 'shoes'; if (y1 < 0.6 && cy < 0.42 && side < 0.2) return s.skin > 0.5 ? 'legs' : y1 > 0.3 ? 'bottom' : 'shoes';
  if (side > 0.13) return s.skin > 0.5 ? 'arms' : 'sleeve'; if (y0 > 0.82) return s.skin > 0.4 ? 'head' : 'hair'; return 'top';
}
const sample = (p, i) => { const q = (clamp(Math.floor(p.uv[i * 2 + 1] * p.h), 0, p.h - 1) * p.w + clamp(Math.floor(p.uv[i * 2] * p.w), 0, p.w - 1)) * 3; return [p.tex[q], p.tex[q + 1], p.tex[q + 2]]; };
/** Cuts a piece in two where the colour says so: [yes, no]. */
function cutBy(p, test, rounds = 4) {
  const { id, nb, n } = weld([p]); let f = new Float32Array(n), c = new Float32Array(n); id[0].forEach((v, i) => { f[v] += test(sample(p, i)) ? 1 : 0; c[v]++; }); for (let v = 0; v < n; v++) f[v] /= c[v] || 1;
  for (let k = 0; k < rounds; k++) { const g = f.slice(); for (let v = 0; v < n; v++) { let a = f[v]; for (const w of nb[v]) a += f[w]; g[v] = a / (nb[v].length + 1); } f = g; }
  const yes = [], no = []; for (let i = 0; i < p.idx.length; i += 3) { const t = [p.idx[i], p.idx[i + 1], p.idx[i + 2]], q = t.reduce((a, v) => a + f[id[0][v]], 0) / 3; (q > 0.5 ? yes : no).push(...t); }
  return [yes, no].map((x) => sub(p, x));
}
export function sub(p, list) { const map = new Map(), idx = Uint32Array.from(list.map((v) => { if (!map.has(v)) map.set(v, map.size); return map.get(v); })), cut = (a, k) => { const o = new Float32Array(map.size * k); for (const [from, to] of map) for (let q = 0; q < k; q++) o[to * k + q] = a[from * k + q]; return o; }; const o = { ...p, pos: cut(p.pos, 3), nor: cut(p.nor, 3), uv: cut(p.uv, 2), idx, tex: Buffer.from(p.tex) }; if (map.size) o.s = stats(o); return o; }
/** The largest connected lump of a piece, and the rest. */
function lump(p) { const { id, nb, n } = weld([p]), g = new Int32Array(n).fill(-1), size = []; for (let v = 0; v < n; v++) { if (g[v] >= 0) continue; const st = [v]; g[v] = size.length; let c = 0; while (st.length) { const u = st.pop(); c++; for (const w of nb[u]) if (g[w] < 0) { g[w] = size.length; st.push(w); } } size.push(c); } const big = size.indexOf(Math.max(...size)), a = [], b = []; for (let i = 0; i < p.idx.length; i += 3) (g[id[0][p.idx[i]]] === big ? a : b).push(p.idx[i], p.idx[i + 1], p.idx[i + 2]); return [sub(p, a), sub(p, b)]; }
const isSkin = ([r, g, b]) => r > 130 && r - b > 45 && r > g, isDark = (c) => Math.max(...c) < 92;
function separate(ps, log) {
  const out = []; for (const p of ps) {
    if (p.whole) { out.push(p); continue; } // cream cloth reads as skin; leave it be
    if (p.shoe) { const [shoe, rest] = cutBy(p, (c) => Math.min(...c) > 120); shoe.kind = 'shoes'; rest.kind = p.kind; out.push(shoe, rest); continue; } // trouser and shoe came as one
    if (p.kind === 'hair' && p.s.skin > 0.1 && !ps.some((q) => q.kind === 'head')) { const [dark, rest] = cutBy(p, isDark, 2), [hair, bits] = lump(dark); hair.kind = 'hair'; bits.kind = 'face'; rest.kind = 'head'; log(`  머리와 얼굴을 색으로 나눔: ${hair.s.n} / ${rest.s.n} / ${bits.idx.length ? bits.s.n : 0}`); out.push(hair, rest); if (bits.idx.length) out.push(bits); continue; }
    if (['arms', 'legs', 'bottom', 'top', 'sleeve'].includes(p.kind) && p.s.skin > 0.2 && p.s.skin < 0.85) { const [skin, cloth] = cutBy(p, isSkin), low = p.s.c[1] < 0.32 && Math.abs(p.s.c[0]) < 0.115; if (skin.idx.length > 300 && cloth.idx.length > 300) { skin.kind = low ? 'legs' : 'arms'; cloth.kind = low ? (cloth.s.c[1] < 0.2 ? 'shoes' : 'bottom') : 'sleeve'; if (low && cloth.s.hi[1] - cloth.s.lo[1] > 0.2) { const mid = skin.s.c[1], a = [], b = []; for (let i = 0; i < cloth.idx.length; i += 3) (cloth.pos[cloth.idx[i] * 3 + 1] < mid ? a : b).push(cloth.idx[i], cloth.idx[i + 1], cloth.idx[i + 2]); const sock = sub(cloth, a), short = sub(cloth, b); sock.kind = 'shoes'; short.kind = 'bottom'; out.push(skin, sock, short); continue; } out.push(skin, cloth); continue; } }
    out.push(p); } return out;
}
/** Cuts away pale slivers of the picture's white backdrop that the modeller fused to the hair. */
const isPale = (c) => Math.min(...c) > 105 && Math.max(...c) - Math.min(...c) < 34;
function sweep(p, log) {
  if (p.kind !== 'hair' && !(p.kind === 'shoes' && Math.max(...p.s.col) < 70)) return p; const [pale, hair] = cutBy(p, isPale, 1); if (!pale.idx.length) return p;
  const [big, crumbs] = lump(hair); log(`  흰 조각 ${pale.idx.length / 3}면, 부스러기 ${crumbs.idx.length / 3}면 버림`); return { ...(crumbs.idx.length < 3000 && p.kind === 'hair' ? big : hair), kind: p.kind };
}
/** Neighbours over welded positions, so cuts between pieces do not count as edges. */
export function weld(ps) { const key = new Map(), id = ps.map((p) => { const a = new Uint32Array(p.pos.length / 3); for (let i = 0; i < a.length; i++) { const k = `${Math.round(p.pos[i * 3] * 4e4)},${Math.round(p.pos[i * 3 + 1] * 4e4)},${Math.round(p.pos[i * 3 + 2] * 4e4)}`; let v = key.get(k); if (v === undefined) key.set(k, (v = key.size)); a[i] = v; } return a; }), nb = Array.from({ length: key.size }, () => new Set()); ps.forEach((p, q) => { const I = p.idx, a = id[q]; for (let i = 0; i < I.length; i += 3) for (let k = 0; k < 3; k++) { const u = a[I[i + k]], v = a[I[i + ((k + 1) % 3)]]; if (u !== v) { nb[u].add(v); nb[v].add(u); } } }); return { id, nb: nb.map((s) => Uint32Array.from(s)), n: key.size }; }
/** How much a spot of the face may be ironed out: cheeks and jaw yes; eyes, nose, mouth, ears no. */
function ironing(x, y, z, f) {
  const u = Math.abs(x) / f.half, v = (y - f.chin) / f.tall; // 0 chin … 1 brow
  if (v > 0.62) return 0; const mouth = Math.hypot(u / 0.42, (v - 0.27) / 0.2), nose = Math.hypot(u / 0.2, (v - 0.46) / 0.16), eye = Math.hypot((u - 0.48) / 0.4, (v - 0.66) / 0.25), ear = ss(0.86, 0.97, u) * ss(0.12, 0.3, v);
  return ss(1.0, 1.35, mouth) * ss(1.0, 1.4, nose) * ss(1.0, 1.3, eye) * (1 - ear) * ss(0.62, 0.5, v);
}
function smoothFace(p, f, log) {
  const { id, nb, n } = weld([p]), P = new Float32Array(n * 3), m = new Float32Array(n); id[0].forEach((v, i) => { for (let k = 0; k < 3; k++) P[v * 3 + k] = p.pos[i * 3 + k]; }); for (let v = 0; v < n; v++) m[v] = ironing(P[v * 3], P[v * 3 + 1], P[v * 3 + 2], f);
  const O = P.slice(); let Q = P.slice(); for (let it = 0; it < 90; it++) { const s = it % 2 ? -0.505 : 0.5; const R = Q.slice(); for (let v = 0; v < n; v++) { if (!m[v] || !nb[v].length) continue; for (let k = 0; k < 3; k++) { let a = 0; for (const w of nb[v]) a += Q[w * 3 + k]; R[v * 3 + k] = Q[v * 3 + k] + (a / nb[v].length - Q[v * 3 + k]) * s * m[v]; } } Q = R; }
  let far = 0; for (let v = 0; v < n; v++) far = Math.max(far, Math.hypot(Q[v * 3] - O[v * 3], Q[v * 3 + 1] - O[v * 3 + 1], Q[v * 3 + 2] - O[v * 3 + 2])); log(`  얼굴선 다듬기: 최대 ${(far * 1000).toFixed(1)}mm`);
  id[0].forEach((v, i) => { for (let k = 0; k < 3; k++) p.pos[i * 3 + k] = Q[v * 3 + k]; }); normals([p]);
  // The same strip on the picture: blend towards the skin around it.
  const W = p.w, H = p.h, mask = new Float32Array(W * H), cov = new Uint8Array(W * H); raster(p, (q, a, b, c, i0, i1, i2) => { const g = (k) => a * p.pos[i0 * 3 + k] + b * p.pos[i1 * 3 + k] + c * p.pos[i2 * 3 + k]; cov[q] = 1; mask[q] = ironing(g(0), g(1), g(2), f); });
  const t = Float32Array.from(p.tex), R = Math.round(W / 26), blur = (src, dx, dy) => { const o = new Float32Array(src.length); for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const q = y * W + x; if (!cov[q]) continue; let s0 = 0, s1 = 0, s2 = 0, w = 0; for (let k = -R; k <= R; k++) { const X = x + dx * k, Y = y + dy * k; if (X < 0 || Y < 0 || X >= W || Y >= H) continue; const j = Y * W + X; if (!cov[j] || mask[j] < 0.05) continue; const e = Math.exp((-3 * k * k) / (R * R)); s0 += src[j * 3] * e; s1 += src[j * 3 + 1] * e; s2 += src[j * 3 + 2] * e; w += e; } if (w) { o[q * 3] = s0 / w; o[q * 3 + 1] = s1 / w; o[q * 3 + 2] = s2 / w; } else for (let k = 0; k < 3; k++) o[q * 3 + k] = src[q * 3 + k]; } return o; };
  const bl = blur(blur(t, 1, 0), 0, 1); for (let q = 0; q < W * H; q++) if (mask[q] > 0) for (let k = 0; k < 3; k++) p.tex[q * 3 + k] = t[q * 3 + k] + (bl[q * 3 + k] - t[q * 3 + k]) * mask[q];
}
function raster(p, fn) { const W = p.w, H = p.h; for (let i = 0; i < p.idx.length; i += 3) { const [a, b, c] = [p.idx[i], p.idx[i + 1], p.idx[i + 2]], ax = p.uv[a * 2] * W, ay = p.uv[a * 2 + 1] * H, bx = p.uv[b * 2] * W, by = p.uv[b * 2 + 1] * H, cx = p.uv[c * 2] * W, cy = p.uv[c * 2 + 1] * H, D = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay); if (Math.abs(D) < 1e-9) continue; for (let y = Math.max(0, Math.floor(Math.min(ay, by, cy) - 1)); y <= Math.min(H - 1, Math.max(ay, by, cy) + 1); y++) for (let x = Math.max(0, Math.floor(Math.min(ax, bx, cx) - 1)); x <= Math.min(W - 1, Math.max(ax, bx, cx) + 1); x++) { const px = x + 0.5, py = y + 0.5, v = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / D, w = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / D, u = 1 - v - w, e = -0.6; if (u < e || v < e || w < e) continue; const s = clamp(u) + clamp(v) + clamp(w); fn(y * W + x, clamp(u) / s, clamp(v) / s, clamp(w) / s, a, b, c); } } }
export function normals(ps) { const { id, n } = weld(ps), N = new Float32Array(n * 3); ps.forEach((p, q) => { for (let i = 0; i < p.idx.length; i += 3) { const t = [0, 1, 2].map((k) => p.idx[i + k]), [a, b, c] = t.map((v) => [p.pos[v * 3], p.pos[v * 3 + 1], p.pos[v * 3 + 2]]), u = b.map((v, k) => v - a[k]), w = c.map((v, k) => v - a[k]), x = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]; for (const v of t) for (let k = 0; k < 3; k++) N[id[q][v] * 3 + k] += x[k]; } }); ps.forEach((p, q) => id[q].forEach((v, i) => { const l = Math.hypot(N[v * 3], N[v * 3 + 1], N[v * 3 + 2]) || 1; for (let k = 0; k < 3; k++) p.nor[i * 3 + k] = N[v * 3 + k] / l; })); }
/** First guess of which bone holds a point, by piece; then the seams are melted together. */
function bone(kind, x, y) {
  const w = new Float32Array(BONES.length), a = Math.abs(x), s = x > 0 ? 'L' : 'R', mix = (p, q, t) => { w[B[p]] += 1 - t; w[B[q]] += t; };
  if (kind === 'hair' || kind === 'face' || kind === 'glasses') w[B.head] = 1; else if (kind === 'head') mix('head', 'chest', ss(0.865, 0.815, y));
  else if (kind === 'arms' || kind === 'sleeve') { // measured along the arm, which stands out from the body
    const [ax, ay] = JOINTS.armL, [hx, hy] = JOINTS.handL, [ex, ey] = JOINTS.foreL, L = Math.hypot(hx - ax, hy - ay), along = (px, py) => ((px - ax) * (hx - ax) + (py - ay) * (hy - ay)) / L, t = along(a, y), e = along(ex, ey);
    if (t < 0.03) mix('chest', 'arm' + s, ss(-0.045, 0.03, t)); else if (t < (e + L) / 2) mix('arm' + s, 'fore' + s, ss(e - 0.03, e + 0.03, t)); else mix('fore' + s, 'hand' + s, ss(L - 0.02, L + 0.02, t));
  } else if (kind === 'legs' || kind === 'bottom') { if (y > 0.38) mix('hips', 'leg' + s, ss(0.49, 0.38, y) * ss(0.0, 0.05, a)); else mix('leg' + s, 'shin' + s, ss(0.3, 0.18, y)); }
  else if (kind === 'shoes') w[B['shin' + s]] = 1; else mix('chest', 'hips', ss(0.6, 0.49, y)); return w;
}
/** Typical skin colour of a piece, to match arms and legs to a new wearer. */
function tone(p) { const l = []; for (let i = 0; i < p.pos.length / 3; i += 3) { const c = sample(p, i); if (isSkin(c)) l.push(c); } return l.length ? [0, 1, 2].map((k) => l.map((c) => c[k]).sort((a, b) => a - b)[l.length >> 1]) : null; }
/** Hands rest against the trousers in the model; they must not pull on each other. */
const apart = (kind, b) => (kind === 'arms' ? /^(hips|leg|shin)/ : ['bottom', 'legs', 'shoes'].includes(kind) ? /^(arm|fore|hand)/ : kind === 'top' ? /^(fore|hand|shin)/ : /^$/).test(b);
/** Brings a friend to the shared mannequin: same face, same reach, same shoes, same skin and same softness of black. */
function fit(keep, look, log) {
  const all = (kinds) => keep.filter((p) => kinds.includes(p.kind)), ext = (l, k, fn) => { let m = 0; for (const p of l) for (let i = 0; i < p.pos.length; i += 3) m = Math.max(m, fn(p.pos[i], p.pos[i + 1], p.pos[i + 2])); return m; };
  const heads = all(['head']), big = [...heads].sort((a, b) => b.s.n - a.s.n)[0]; let chin = 9; for (let i = 0; i < big.pos.length; i += 3) if (big.pos[i + 2] > big.s.hi[2] - 0.12 && Math.abs(big.pos[i]) < 0.05) chin = Math.min(chin, big.pos[i + 1]);
  const lo = Math.min(...heads.map((p) => p.s.lo[0])), hi = Math.max(...heads.map((p) => p.s.hi[0])), mid = (lo + hi) / 2, H = (FIT.face / (hi - lo)) * (look?.head ?? 1);
  const arms = all(['arms']), reach = ext(arms, 0, (x) => Math.abs(x)), K = clamp(FIT.reach / reach, 0.94, 1.18); let hand = 9; for (const p of arms) hand = Math.min(hand, p.s.lo[1]); const drop = hand - FIT.hand;
  for (const p of keep) {
    const up = ['hair', 'head', 'face'].includes(p.kind);
    for (let i = 0; i < p.pos.length; i += 3) { let x = p.pos[i], y = p.pos[i + 1], z = p.pos[i + 2];
      if (up) { const t = p.kind === 'hair' ? ss(chin - 0.42, chin + 0.02, y) : ss(chin - 0.05, chin + 0.01, y), k = K + (H - K) * t; x = (x - mid) * k; z = (z + 0.01) * k - 0.01; y = FIT.chin + (y - chin) * (y > chin ? H : 1); }
      else { x *= K; z *= K; const a = Math.abs(x); if (['arms', 'sleeve', 'top'].includes(p.kind)) y -= drop * ss(0.13, FIT.reach, a); }
      p.pos[i] = x; p.pos[i + 1] = y; p.pos[i + 2] = z; }
    p.s = stats(p);
  }
  // Colour: one skin for every face, arm and leg; blacks that keep their folds.
  for (const p of keep) { let g = null; if (['head', 'arms', 'legs', 'face'].includes(p.kind)) { const t = tone(p.kind === 'face' ? big : p); if (t) g = FIT.skin.map((v, k) => clamp(v / t[k], 0.85, 1.35)); } const dye = p.kind === 'hair' ? look?.hair : null;
    for (let q = 0; q < p.tex.length; q += 3) { if (dye) { const l = (p.tex[q] * 0.5 + p.tex[q + 1] * 0.3 + p.tex[q + 2] * 0.2) / dye.of; for (let k = 0; k < 3; k++) p.tex[q + k] = clamp(dye.to[k] * Math.pow(l, dye.pow ?? 0.8), 0, 255); } else for (let k = 0; k < 3; k++) { let v = p.tex[q + k]; if (g) v *= 1 + (g[k] - 1) * ss(60, 150, p.tex[q]); else v += [15, 14, 17][k] * (1 - v / 255) ** 4; p.tex[q + k] = clamp(v, 0, 255); } } }
  log(`  맞춤: 머리 ×${H.toFixed(3)} 몸 ×${K.toFixed(3)} 손 ${(-drop * 1000).toFixed(0)}mm 턱 ${chin.toFixed(3)}→${FIT.chin}`);
}
/** Slims a painted brow to the family's fine line: finds it column by column and paints skin over the rest. */
function slimBrow(heads, { lo, hi, half, dark = 118 }, log) {
  const N = 700, sum = new Float32Array(N), cnt = new Float32Array(N), each = (fn) => { for (const p of heads) raster(p, (q, a, b, c, i0, i1, i2) => { const g = (k) => a * p.pos[i0 * 3 + k] + b * p.pos[i1 * 3 + k] + c * p.pos[i2 * 3 + k], x = g(0), y = g(1); if (g(2) < 0.05 || y < lo || y > hi + 0.05 || Math.abs(x) > 0.3 || Math.abs(x) < 0.03) return; fn(p, q, x, y, p.tex[q * 3] * 0.3 + p.tex[q * 3 + 1] * 0.6 + p.tex[q * 3 + 2] * 0.1); }); };
  each((p, q, x, y, l) => { if (l < dark && y > lo && y < hi) { const i = Math.round((x + 0.35) * 1000); sum[i] += y; cnt[i]++; } });
  const mid = new Float32Array(N); for (let i = 0; i < N; i++) { let a = 0, n = 0; for (let k = -14; k <= 14; k++) { a += sum[i + k] || 0; n += cnt[i + k] || 0; } mid[i] = n > 20 ? a / n : 0; }
  const ref = [[], [], []]; each((p, q, x, y, l) => { if (y > hi && l > 150 && Math.abs(x) < 0.2) for (let k = 0; k < 3; k++) ref[k].push(p.tex[q * 3 + k]); }); const skin = ref.map((l, k) => (l.length ? Float32Array.from(l).sort()[l.length >> 1] : FIT.skin[k]));
  let edge = [0, 0].map((_, s) => { let a = N, b = 0; for (let i = s ? 351 : 0; i < (s ? N : 350); i++) if (cnt[i] > 4) { a = Math.min(a, i); b = Math.max(b, i); } return [a, b]; }), n = 0;
  each((p, q, x, y, l) => { const i = Math.round((x + 0.35) * 1000), c = mid[i]; if (!c || Math.abs(y - c) > 0.052) return; const [a, b] = edge[x > 0 ? 1 : 0], u = clamp((i - a) / (b - a)), taper = Math.sqrt(clamp(Math.min(u, 1 - u) * 5)), d = Math.abs(y - c) - half * (0.35 + 0.65 * taper), t = ss(-0.0015, 0.0035, d); if (t <= 0) return; const f = t * ss(lo, lo + 0.006, y); for (let k = 0; k < 3; k++) p.tex[q * 3 + k] += (skin[k] - p.tex[q * 3 + k]) * f; n++; });
  log(`  눈썹 다듬기: ${n}점`);
}
const TRIS = { hair: 15000, head: 6500, face: 900, glasses: 6000, arms: 1500, legs: 1500, top: 5200, sleeve: 1300, bottom: 5000, shoes: 1700 };
/** Under long hair the model painted a dark patch on the back of a light shirt. Plain cloth there. */
export function unstain(tex, w, h) { const l = (q) => tex[q] * 0.3 + tex[q + 1] * 0.6 + tex[q + 2] * 0.1; let n = 0, m = [0, 0, 0]; for (let q = 0; q < tex.length; q += 3) if (l(q) > 190) { n++; for (let k = 0; k < 3; k++) m[k] += tex[q + k]; } m = m.map((v) => (v / n) * 0.985); let a = new Float32Array(w * h); for (let i = 0; i < a.length; i++) a[i] = l(i * 3) < 172 ? 1 : 0; for (let it = 0; it < 7; it++) { const b = a.slice(); for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) { const i = y * w + x; b[i] = it < 4 ? Math.max(a[i], a[i - 1], a[i + 1], a[i - w], a[i + w]) : (a[i] * 2 + a[i - 1] + a[i + 1] + a[i - w] + a[i + w]) / 6; } a = b; } for (let i = 0; i < a.length; i++) for (let k = 0; k < 3; k++) tex[i * 3 + k] += (m[k] - tex[i * 3 + k]) * a[i]; return tex; }
/** Behind the front of the face the first picture is still there: brown smears of the fringe's shadow under the jaw and behind the ears. Plain skin there. */
export function plainSkin(p, log = () => {}) { const t = tone(p); if (!t) return; const { w, h } = p, tex = Buffer.from(p.tex), lum = (r, g, b) => r * 0.3 + g * 0.6 + b * 0.1, T = lum(...t), R = t[0] - t[1]; let a = new Float32Array(w * h), n = 0; for (let i = 0; i < a.length; i++) { const [r, g, b] = [tex[i * 3], tex[i * 3 + 1], tex[i * 3 + 2]]; if (lum(r, g, b) < T * 0.84 || r - g > R + 44 || r - b < 20) { a[i] = 1; n++; } } for (let it = 0; it < 8; it++) { const b = a.slice(); for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) { const i = y * w + x; b[i] = it < 4 ? Math.max(a[i], a[i - 1], a[i + 1], a[i - w], a[i + w]) : (a[i] * 2 + a[i - 1] + a[i + 1] + a[i - w] + a[i + w]) / 6; } a = b; } for (let i = 0; i < a.length; i++) for (let k = 0; k < 3; k++) tex[i * 3 + k] += (t[k] - tex[i * 3 + k]) * Math.min(1, a[i]); p.tex = tex; log(`  옆과 뒤의 얼룩 지우기: ${((n / a.length) * 100).toFixed(0)}%`); }
export async function friend(id, dir, out, fix = {}, log = console.log) {
  const ps = await read(`${dir}/${id}-seg.glb`); log(id); { let lo = 9, hi = -9; for (const p of ps) for (let i = 1; i < p.pos.length; i += 3) { lo = Math.min(lo, p.pos[i]); hi = Math.max(hi, p.pos[i]); } const q = 1.6 / (hi - lo); for (const p of ps) for (let i = 0; i < p.pos.length; i++) p.pos[i] = (p.pos[i] - (i % 3 === 1 ? lo : 0)) * q; } ps.forEach((p, i) => { p.s = stats(p); p.kind = fix[i] ?? kind(p.s); p.whole = fix.whole?.includes(i); p.shoe = fix.shoe?.includes(i); });
  const keep = separate(ps.filter((p) => p.kind !== 'drop'), log).map((p) => sweep(p, log)), top = keep.filter((p) => p.kind === 'top'), foot = Math.min(...keep.map((p) => p.s.lo[1])), collar = fix.collar ?? Math.max(...top.map((p) => p.s.hi[1])), K = COLLAR / (collar - foot); let cx = 0, cz = 0, cn = 0; for (const p of top) for (let i = 0; i < p.pos.length; i += 3) { cx += p.pos[i]; cz += p.pos[i + 2]; cn++; } cx /= cn; cz /= cn;
  for (const p of keep) { for (let i = 0; i < p.pos.length; i += 3) { p.pos[i] = (p.pos[i] - cx) * K; p.pos[i + 1] = (p.pos[i + 1] - foot) * K; p.pos[i + 2] = (p.pos[i + 2] - cz) * K; } p.s = stats(p); }
  keep.forEach((p, i) => log(`  ${i} ${p.kind.padEnd(7)} n${p.s.n} y ${p.s.lo[1].toFixed(2)}–${p.s.hi[1].toFixed(2)} x ${p.s.lo[0].toFixed(2)}–${p.s.hi[0].toFixed(2)} skin ${p.s.skin.toFixed(2)} rgb ${p.s.col}`)); log(`  키 ${Math.max(...keep.map((p) => p.s.hi[1])).toFixed(2)}m 배율 ${K.toFixed(3)}`);
  fit(keep, LOOKS[id], log); if (LOOKS[id]?.brow && !process.env.RAW) slimBrow(keep.filter((p) => ['head', 'face'].includes(p.kind)), LOOKS[id].brow, log);
  const head = keep.filter((p) => p.kind === 'head').sort((a, b) => b.s.n - a.s.n)[0]; { let chin = 9; for (let i = 0; i < head.pos.length; i += 3) if (head.pos[i + 2] > head.s.hi[2] - 0.12 && Math.abs(head.pos[i]) < 0.05) chin = Math.min(chin, head.pos[i + 1]); const f = { chin, half: Math.max(-head.s.lo[0], head.s.hi[0]), tall: fix.tall ?? 0.36 }; log(`  턱 ${chin.toFixed(3)} 반폭 ${f.half.toFixed(3)}`); if (LOOKS[id]?.iron) smoothFace(head, f, log); }
  const isFace = (p) => ['head', 'face'].includes(p.kind), faces = keep.filter(isFace); if (!process.env.RAW) ironFace(faces, log);
  const wear = LOOKS[id]?.glasses; if (wear) { const g = glasses(head, wear); g.s = stats(g); keep.push(g); }
  if (!process.env.RAW) { const done = paintFace(faces, { brow: LOOKS[id]?.brow?.lo, art: await pictureEyes(`${dir}/${id}.jpg`) }, log); for (let i = keep.length - 1; i >= 0; i--) if (isFace(keep[i])) keep.splice(i, 1); keep.push(...done); const front = done[done.length - 1]; // the one whole picture of the face is laid on last
     for (const p of done) if (p !== front) plainSkin(p, log); }
  for (const p of keep) { const goal = TRIS[p.kind] * 3; if (p.idx.length > goal) { const [ix] = MeshoptSimplifier.simplifyWithAttributes(p.idx, p.pos, 3, p.uv, 2, [0.6, 0.6], null, goal, 0.02, ['LockBorder']); p.idx = ix; } const [map, n] = MeshoptSimplifier.compactMesh(p.idx); const cut = (a, k) => { const o = new Float32Array(n * k); map.forEach((v, i) => { if (v !== 0xffffffff) for (let q = 0; q < k; q++) o[v * k + q] = a[i * k + q]; }); return o; }; p.pos = cut(p.pos, 3); p.nor = cut(p.nor, 3); p.uv = cut(p.uv, 2); }
  if (fix.stained) for (const p of keep) if (p.kind === fix.stained || p.kind === 'sleeve') p.tex = unstain(Buffer.from(p.tex), p.w, p.h);
  // Weights, melted across seams so sleeves and shoulders bend together.
  const { id: wid, nb, n } = weld(keep), nB = BONES.length; let W = new Float32Array(n * nB), cnt = new Float32Array(n), soft = new Float32Array(n); keep.forEach((p, q) => wid[q].forEach((v, i) => { const y = p.pos[i * 3 + 1], w = bone(p.kind, p.pos[i * 3], y); for (let b = 0; b < nB; b++) W[v * nB + b] += w[b]; cnt[v]++; if (!['hair', 'face', 'glasses', 'shoes'].includes(p.kind) && y < 0.84) soft[v] = 1; })); for (let v = 0; v < n; v++) for (let b = 0; b < nB; b++) W[v * nB + b] /= cnt[v] || 1;
  for (let it = 0; it < 26; it++) { const R = W.slice(); for (let v = 0; v < n; v++) { if (!soft[v] || !nb[v].length) continue; for (let b = 0; b < nB; b++) { let a = 0; for (const w of nb[v]) a += W[w * nB + b]; R[v * nB + b] = W[v * nB + b] * 0.5 + (a / nb[v].length) * 0.5; } } W = R; }
  const pieces = []; for (const [q, p] of keep.entries()) { const c = p.pos.length / 3, bi = new Int32Array(c * 4), bw = new Float32Array(c * 4); wid[q].forEach((v, i) => { const l = Array.from({ length: nB }, (_, b) => [apart(p.kind, BONES[b]) ? 0 : W[v * nB + b], b]).sort((a, b) => b[0] - a[0]).slice(0, 4), s = l.reduce((a, b) => a + b[0], 0) || 1; l.forEach(([w, b], k) => { bi[i * 4 + k] = b; bw[i * 4 + k] = w / s; }); }); const file = `${id}-${q}`; await sharp(Buffer.from(p.tex), { raw: { width: p.w, height: p.h, channels: 3 } }).png().toFile(`${out}/${file}.png`); const chunks = [p.pos, p.nor, p.uv, bi, bw, Int32Array.from(p.idx)].map((a) => Buffer.from(a.buffer, a.byteOffset, a.byteLength)); await writeFile(`${out}/${file}.bin`, Buffer.concat(chunks)); pieces.push({ file, kind: p.kind === 'sleeve' ? 'top' : p.kind === 'face' ? 'head' : p.kind, v: c, i: p.idx.length, ...(['arms', 'legs', 'head'].includes(p.kind) && { tone: tone(p) }) }); }
  log(`  삼각형 ${pieces.reduce((a, p) => a + p.i / 3, 0) | 0}`); return pieces;
}
if (import.meta.url === `file://${process.argv[1]}`) {
  const [dir, out, ...ids] = process.argv.slice(2); await mkdir(out, { recursive: true }); const fixes = JSON.parse(await readFile(new URL('./friends-fix.json', import.meta.url), 'utf8').catch(() => '{}')); let all = {}; try { all = JSON.parse(await readFile(`${out}/friends.json`, 'utf8')).people; } catch {}
  const there = new Set(await readdir(dir)); for (const id of ids.length ? ids : IDS.filter((k) => there.has(`${k}-seg.glb`))) all[id] = await friend(id, dir, out, fixes[id]); await writeFile(`${out}/friends.json`, JSON.stringify({ joints: JOINTS, people: all }));
}
