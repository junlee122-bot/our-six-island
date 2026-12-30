// 요동이: the model that came from the settled drawing, brought to its proportions, given bones and saved for the game.
//   node godot-forge/beasts/yodongi.mjs godot/raw/beasts     (then: godot --headless --path godot --script bake.gd -- beasts)
// Everything below is written in the model's own measure: 1 is nose to tail, z forward, y up, x the creature's left.
import { weld, normals } from '../friends.mjs'; import { createRequire } from 'node:module'; import { mkdir, writeFile } from 'node:fs/promises'; import { fileURLToPath } from 'node:url';
const req = createRequire(process.env.MESHTOOLS ?? import.meta.url), load = (n) => import(req.resolve(n)), sharp = createRequire(import.meta.url)('sharp');
const { NodeIO } = await load('@gltf-transform/core'), { ALL_EXTENSIONS } = await load('@gltf-transform/extensions'), { MeshoptDecoder, MeshoptSimplifier } = await load('meshoptimizer');
await MeshoptDecoder.ready; await MeshoptSimplifier.ready; MeshoptSimplifier.useExperimentalFeatures = true;
const out = process.argv[2] ?? 'godot/raw/beasts', clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), ss = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); }, mix = (a, b, t) => a + (b - a) * t;

/** Metres to one measure. Nose to tail comes to twice a friend's height, the seat to a little under half of it. */
const SIZE = 3.0;
/** The model came out flatter than the drawing and with a smaller head. */
const TALL = 1.15, HEAD = 1.27, NECK = [0.17, 0.245];
export const shape = ([x, y, z], fan) => { const h = ss(0.2, 0.31, z + (y - 0.17) * 0.25) * (fan ? 1 : ss(0.05, 0.1, y)), Y = y * TALL, py = NECK[0] * TALL; const X1 = x * HEAD, Y1 = py + (y - NECK[0]) * HEAD, Z1 = NECK[1] + (z - NECK[1]) * HEAD; return [mix(x, X1, h), mix(Y, Y1, h), mix(z, Z1, h)].map((v) => v * SIZE); };

const PART = { 0: 'trunk', 1: 'hindL', 2: 'hindR', 3: 'head', 4: 'saddle', 5: 'pawR', 6: 'pawL', 7: 'tip', 8: 'fan', 9: 'armR', 10: 'trim', 11: 'crest', 12: 'armL', 13: 'handle', 14: 'eyeR', 15: 'eyeL', 16: 'fan', 17: 'crown', 18: 'cheekL', 19: 'cheekR' };
/** Joints: where, and what each hangs from. */
const J = { body: [0, 0.12, 0.085, ''], hips: [0, 0.115, -0.015, 'body'], neck: [0, 0.145, 0.2, 'body'], head: [0, 0.19, 0.285, 'neck'], fan: [0, 0.152, 0.378, 'head'] };
[[0.105, -0.105], [0.082, -0.18], [0.062, -0.255], [0.055, -0.325], [0.068, -0.39], [0.1, -0.44], [0.142, -0.468]].forEach(([y, z], i) => { J[`tail${i + 1}`] = [0, y, z, i ? `tail${i}` : 'hips']; });
for (const [s, k] of [['L', 1], ['R', -1]]) { J[`arm${s}`] = [0.07 * k, 0.125, 0.215, 'body']; J[`fore${s}`] = [0.125 * k, 0.078, 0.195, `arm${s}`]; J[`paw${s}`] = [0.122 * k, 0.026, 0.245, `fore${s}`]; J[`thigh${s}`] = [0.055 * k, 0.108, -0.045, 'hips']; J[`shin${s}`] = [0.13 * k, 0.082, 0.004, `thigh${s}`]; J[`foot${s}`] = [0.09 * k, 0.024, -0.09, `shin${s}`]; }
const B = Object.keys(J), at = Object.fromEntries(B.map((b, i) => [b, i]));

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.decoder': MeshoptDecoder }), doc = await io.read(fileURLToPath(new URL('./yodongi-seg.glb', import.meta.url))), ps = [];
for (const n of doc.getRoot().listNodes()) { const m = n.getMesh(); if (!m) continue; const w = n.getWorldMatrix(); for (const p of m.listPrimitives()) {
  const P = p.getAttribute('POSITION'), U = p.getAttribute('TEXCOORD_0'), c = P.getCount(), pos = new Float32Array(c * 3), uv = new Float32Array(c * 2), a = [];
  for (let i = 0; i < c; i++) { P.getElement(i, a); const q = [0, 1, 2].map((k) => w[k] * a[0] + w[4 + k] * a[1] + w[8 + k] * a[2] + w[12 + k]); pos.set([-q[2], q[1], q[0]], i * 3); U.getElement(i, a); uv.set([a[0], a[1]], i * 2); }
  const im = await sharp(Buffer.from(p.getMaterial().getBaseColorTexture().getImage())).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  ps.push({ kind: PART[n.getName().match(/\d+$/)[0]], pos, uv, idx: Uint32Array.from(p.getIndices().getArray()), tex: im.data, w: im.info.width, h: im.info.height });
} }

// The parts were measured one by one, so the points along a cut miss each other by a hair and the seams would gape: bring each rim point onto its neighbour's.
{ const near = 9e-4, cell = (v) => Math.floor(v / near), rims = []; ps.forEach((p, q) => { const { id, n } = weld([p]), e = new Map(); for (let i = 0; i < p.idx.length; i += 3) for (let k = 0; k < 3; k++) { const a = id[0][p.idx[i + k]], b = id[0][p.idx[i + ((k + 1) % 3)]], c = a < b ? a * n + b : b * n + a; e.set(c, (e.get(c) ?? 0) + 1); } const rim = new Set(); for (const [c, m] of e) if (m === 1) { rim.add(Math.floor(c / n)); rim.add(c % n); } const own = new Map(); id[0].forEach((v, i) => { if (rim.has(v)) { if (!own.has(v)) own.set(v, { q, at: [...p.pos.slice(i * 3, i * 3 + 3)], all: [] }); own.get(v).all.push(i); } }); rims.push(...own.values()); });
  const grid = new Map(), put = (r) => { const k = r.at.map(cell).join(); if (!grid.has(k)) grid.set(k, []); grid.get(k).push(r); }; let far = 0, joined = 0; for (const r of rims) { const c = r.at.map(cell); let best = near, to = null; for (let x = -1; x < 2; x++) for (let y = -1; y < 2; y++) for (let z = -1; z < 2; z++) for (const o of grid.get([c[0] + x, c[1] + y, c[2] + z].join()) ?? []) { const d = Math.hypot(...o.at.map((v, k) => v - r.at[k])); if (d < best && o.q !== r.q) { best = d; to = o; } } if (to) { joined++; far = Math.max(far, best); for (const i of r.all) ps[r.q].pos.set(to.at, i * 3); } else put(r); } console.log(`rim points ${rims.length}, joined ${joined}, moved at most ${(far * 3000).toFixed(2)} mm`); }

// ---- who moves what
const seg = (p, a, b) => { const d = b.map((v, k) => v - a[k]), t = clamp(d.reduce((s, v, k) => s + v * (p[k] - a[k]), 0) / d.reduce((s, v) => s + v * v, 0)); return Math.hypot(...a.map((v, k) => v + d[k] * t - p[k])); };
const spine = ['tail7', 'tail6', 'tail5', 'tail4', 'tail3', 'tail2', 'tail1', 'hips', 'body', 'neck', 'head'];
function along(p, w) { // the back from the tip of the tail to the head: between which two joints a point lies
  if (p[2] > -0.11) { const n = ss(0.185, 0.25, p[2]), h = ss(0.235, 0.32, p[2] + (p[1] - 0.17) * 0.3), b = ss(-0.1, -0.035, p[2]), t = ss(-0.1, -0.145, p[2]); w[at.head] += h; w[at.neck] += (1 - h) * n; w[at.body] += (1 - h) * (1 - n) * b; w[at.hips] += (1 - h) * (1 - n) * (1 - b) * (1 - t); w[at.tail1] += (1 - h) * (1 - n) * (1 - b) * t; return; }
  let best = 9, k = 0, u = 0; const l = [...spine.slice(0, 7)].reverse(), end = [0, 0.195, -0.45]; for (let i = 0; i < 7; i++) { const a = J[l[i]].slice(0, 3), b = i < 6 ? J[l[i + 1]].slice(0, 3) : end, d = seg([0, p[1], p[2]], a, b); if (d < best) { best = d; k = i; const v = b.map((q, j) => q - a[j]); u = clamp(v.reduce((s, q, j) => s + q * ([0, p[1], p[2]][j] - a[j]), 0) / v.reduce((s, q) => s + q * q, 0)); } }
  // half a bone early it begins to turn, half a bone late it is done
  if (u < 0.5) { const m = 0.5 + u; w[at[l[k]]] += m; w[at[k ? l[k - 1] : 'hips']] += 1 - m; } else { const m = u - 0.5; w[at[l[k]]] += 1 - m; w[at[l[Math.min(6, k + 1)]]] += m; }
}
const soft = (p, l, r) => { const d = l.map(([a, b]) => seg(p, a, b)), m = Math.min(...d); const g = d.map((v) => Math.exp(-(v - m) / r)), t = g.reduce((a, b) => a + b); return g.map((v) => v / t); };
function limb(p, s, hind, w) {
  const n = hind ? ['thigh', 'shin', 'foot'] : ['arm', 'fore', 'paw'], q = n.map((k) => J[k + s].slice(0, 3)), toe = hind ? [0.14 * Math.sign(q[0][0]), 0.012, 0.025] : [0.145 * Math.sign(q[0][0]), 0.012, 0.34];
  const g = soft(p, [[q[0], q[1]], [q[1], q[2]], [q[2], toe]], 0.009); n.forEach((k, i) => { w[at[k + s]] += g[i]; });
}
const FIRM = new Set(['saddle', 'trim', 'handle', 'eyeL', 'eyeR', 'cheekL', 'cheekR', 'crown']);
function first(kind, p) {
  const w = new Float32Array(B.length), s = kind.at(-1);
  if (['saddle', 'trim', 'handle'].includes(kind)) w[at.body] = 1; else if (/^(eye|cheek|crown|head)/.test(kind)) { w[at.head] = 1; if (kind === 'head') { const h = ss(0.235, 0.32, p[2] + (p[1] - 0.17) * 0.3); w[at.head] = h; w[at.neck] = 1 - h; } }
  else if (kind === 'fan') { const f = ss(0.155, 0.115, p[1]); w[at.fan] = f; w[at.head] = 1 - f; } else if (/^arm|^paw/.test(kind)) limb(p, s, false, w); else if (/^hind/.test(kind)) limb(p, s, true, w); else along(p, w);
  return w;
}
const { id, nb, n } = weld(ps), nB = B.length; let W = new Float32Array(n * nB), cnt = new Float32Array(n), free = new Float32Array(n).fill(1);
ps.forEach((p, q) => id[q].forEach((v, i) => { const w = first(p.kind, [p.pos[i * 3], p.pos[i * 3 + 1], p.pos[i * 3 + 2]]); for (let b = 0; b < nB; b++) W[v * nB + b] += w[b]; cnt[v]++; if (FIRM.has(p.kind)) free[v] = 0; if (/^paw/.test(p.kind) || p.kind === 'fan') free[v] = Math.min(free[v], 0.35); }));
for (let v = 0; v < n; v++) for (let b = 0; b < nB; b++) W[v * nB + b] /= cnt[v] || 1;
for (let it = 0; it < 34; it++) { const R = W.slice(); for (let v = 0; v < n; v++) { if (!free[v] || !nb[v].length) continue; for (let b = 0; b < nB; b++) { let a = 0; for (const u of nb[v]) a += W[u * nB + b]; R[v * nB + b] = mix(W[v * nB + b], a / nb[v].length, 0.6 * free[v]); } } W = R; }

// ---- colour: taking the light out of the picture left it dim and brown; each channel is brought back to the drawing
const LIFT = { trim: [1.0, 1.02, 1.27], cheekL: [1, 0.98, 1.2], cheekR: [1, 0.98, 1.2], saddle: [1.08, 1, 1.05], eyeL: [0.9, 0.78, 0.62], eyeR: [0.9, 0.78, 0.62] };
const grade = (c, k) => { if (/^eye/.test(k) && Math.min(...c) > 95) { const l = Math.min(255, Math.max(...c) * 1.06); return [l, l * 0.985, l * 0.955].map(Math.round); } /* the white of the eye and the light in it */ const e = LIFT[k] ?? [1, 1, 1], roll = (v) => (v > 0.88 ? 0.88 + (1 - Math.exp(-(v - 0.88) / 0.12)) * 0.12 : v); return [(c[0] / 255) * 1.1, (c[1] / 255) * 1.25, (c[2] / 255) ** 0.64].map((v, i) => Math.round(255 * roll(clamp(v * e[i], 0, 2)))); };
const med = (p) => { const l = [[], [], []]; for (let i = 0; i < p.uv.length; i += 6) { const q = (clamp(Math.floor(p.uv[i + 1] * p.h), 0, p.h - 1) * p.w + clamp(Math.floor(p.uv[i] * p.w), 0, p.w - 1)) * 3; for (let k = 0; k < 3; k++) l[k].push(p.tex[q + k]); } return l.map((v) => v.sort((a, b) => a - b)[v.length >> 1]); };
// one picture for all of it
const AW = 2048, AH = 2304, atlas = Buffer.alloc(AW * AH * 3); { let x = 0, y = 0, row = 0; for (const p of [...ps].sort((a, b) => b.w - a.w)) { if (x + p.w > AW) { x = 0; y += row; row = 0; } row = Math.max(row, p.h); if (y + p.h > AH) throw Error('no room'); const was = med(p);
  for (let j = 0; j < p.h; j++) for (let i = 0; i < p.w; i++) { const q = (j * p.w + i) * 3; atlas.set(grade([p.tex[q], p.tex[q + 1], p.tex[q + 2]], p.kind), ((y + j) * AW + x + i) * 3); }
  for (let i = 0; i < p.uv.length; i += 2) { p.uv[i] = (x + clamp(p.uv[i], 0.5 / p.w, 1 - 0.5 / p.w) * p.w) / AW; p.uv[i + 1] = (y + clamp(p.uv[i + 1], 0.5 / p.h, 1 - 0.5 / p.h) * p.h) / AH; } x += p.w; console.log(p.kind.padEnd(7), was.join(' ').padEnd(12), '->', grade(was, p.kind).join(' ')); } }

// ---- shape, fewer triangles, and out
const TRIS = { trunk: 6500, hindL: 3400, hindR: 3400, head: 6500, saddle: 2400, pawL: 2600, pawR: 2600, tip: 1500, fan: 1100, armL: 1500, armR: 1500, trim: 2400, crest: 1400, crown: 800, handle: 900, eyeL: 500, eyeR: 500, cheekL: 500, cheekR: 500 };
for (const p of ps) { p.raw = p.pos.slice(); for (let i = 0; i < p.pos.length; i += 3) p.pos.set(shape([p.pos[i], p.pos[i + 1], p.pos[i + 2]], p.kind === 'fan'), i); p.nor = new Float32Array(p.pos.length); } normals(ps);
await mkdir(out, { recursive: true }); const V = [], N = [], T = [], C = [], BI = [], BW = [], I = [];
ps.forEach((p, q) => {
  const goal = TRIS[p.kind] * 3; let ix = p.idx; if (ix.length > goal) [ix] = MeshoptSimplifier.simplifyWithAttributes(p.idx, p.pos, 3, p.uv, 2, [1.2, 1.2], null, goal, 0.02, ['LockBorder']);
  const eye = /^eye/.test(p.kind), lo = [9, 9, 9], hi = [-9, -9, -9]; for (let i = 0; i < p.pos.length; i++) { lo[i % 3] = Math.min(lo[i % 3], p.pos[i]); hi[i % 3] = Math.max(hi[i % 3], p.pos[i]); }
  const map = new Map(); for (const v of ix) { if (!map.has(v)) { map.set(v, V.length / 3); V.push(...p.pos.slice(v * 3, v * 3 + 3)); N.push(...p.nor.slice(v * 3, v * 3 + 3)); T.push(p.uv[v * 2], p.uv[v * 2 + 1]);
    // for the shader: red marks an eye (left .5, right 1), green how high on it; blue a cheek, which can shine
    C.push(eye ? (p.kind === 'eyeL' ? 0.5 : 1) : 0, eye ? (p.pos[v * 3 + 1] - lo[1]) / (hi[1] - lo[1]) : /^crest|^crown/.test(p.kind) ? 0.5 : 0, /^cheek/.test(p.kind) ? 1 : 0, eye ? (p.pos[v * 3 + 2] - lo[2]) / (hi[2] - lo[2]) : 1);
    const l = [...W.slice(id[q][v] * nB, id[q][v] * nB + nB)].map((w, b) => [w, b]).sort((a, b) => b[0] - a[0]).slice(0, 4), t = l.reduce((a, [w]) => a + w, 0); for (const [w, b] of l) { BI.push(b); BW.push(w / t); } } I.push(map.get(v)); }
});
const f = (a, K) => Buffer.from(new K(a).buffer); await writeFile(`${out}/yodongi.bin`, Buffer.concat([f(V, Float32Array), f(N, Float32Array), f(T, Float32Array), f(C, Float32Array), f(BI, Int32Array), f(BW, Float32Array), f(I, Int32Array)]));
await sharp(atlas, { raw: { width: AW, height: AH, channels: 3 } }).png().toFile(`${out}/yodongi.png`);
const box = (k) => { const l = ps.filter((p) => p.kind === k), lo = [9, 9, 9], hi = [-9, -9, -9]; for (const p of l) for (let i = 0; i < p.pos.length; i++) { lo[i % 3] = Math.min(lo[i % 3], p.pos[i]); hi[i % 3] = Math.max(hi[i % 3], p.pos[i]); } return [lo, hi]; };
await writeFile(`${out}/yodongi.json`, JSON.stringify({ v: V.length / 3, joints: Object.fromEntries(B.map((b) => [b, { p: shape(J[b].slice(0, 3)), up: J[b][3] }])), saddle: box('saddle'), handle: box('handle'), cheekL: box('cheekL'), tip: box('tip') }));
const lo = [9, 9, 9], hi = [-9, -9, -9]; V.forEach((v, i) => { lo[i % 3] = Math.min(lo[i % 3], v); hi[i % 3] = Math.max(hi[i % 3], v); }); console.log('box', lo.map((v) => v.toFixed(2)).join(' '), '|', hi.map((v) => v.toFixed(2)).join(' '), 'triangles', I.length / 3, 'points', V.length / 3); for (const k of ['saddle', 'handle', 'eyeL', 'cheekL', 'fan']) console.log(k, ...box(k).map((b) => b.map((v) => v.toFixed(2)).join(' ')));
