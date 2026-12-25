// The plaza corner: a slab of village about 36 by 28 metres, built from code.
import * as T from 'three';
import { U, rnd, rr, clamp, lerp, smooth, clay, Builder, box, cyl, ball, cap, lathe, blob, sweep, signTexture, tint, place } from './kit.js';
import { tileRoof } from './roof.js';
import { bun } from './figure.js';

export const HX = 18, HZ = 14, WATER = -0.4;
export const riverZ = (x) => 9.7 + 0.45 * Math.sin(x * 0.28 + 0.6);
const BRIDGE = { x: 2, half: 1.05, len: 2.95 }, DECK = { x0: -7.1, x1: -4.9, z0: 6.7, z1: 9.0 };
const PLAZA = { x: 2, z: -0.4, r: 5.9 };
const PATHS = [[2, -0.4, -6, -4.6], [2, -0.4, 10.4, -5.2], [2, -0.4, 2, 7.2], [-2.4, 2.4, -6, 6.9], [-3, 0.2, -18, 1.2], [2, 12.6, 18, 12.9]];
const segD = (x, z, [ax, az, bx, bz]) => { const dx = bx - ax, dz = bz - az, t = clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)); return Math.hypot(x - ax - dx * t, z - az - dz * t); };
const n2 = (x, z) => Math.sin(x * 1.1 + Math.sin(z * 0.9) * 1.3) * 0.5 + Math.sin(z * 1.7 + x * 0.6 + 2) * 0.3 + Math.sin(x * 3.3 + z * 2.9) * 0.2;
const pathD = (x, z) => Math.min(...PATHS.map((p) => segD(x, z, p)));
export function groundY(x, z) {
  const d = Math.abs(z - riverZ(x)), flat = smooth(PLAZA.r + 0.2, PLAZA.r + 2, Math.hypot(x - PLAZA.x, z - PLAZA.z)) * smooth(0.8, 2, pathD(x, z)) * smooth(-4.4, -3.4, z);
  return -0.95 * (1 - smooth(1.4, 2.45, d)) + 0.09 * n2(x * 0.6, z * 0.6) * flat;
}
const onBridge = (x, z) => Math.abs(x - BRIDGE.x) < BRIDGE.half && Math.abs(z - riverZ(BRIDGE.x)) < BRIDGE.len;
const bridgeY = (z) => 0.07 + 0.72 * (1 - ((z - riverZ(BRIDGE.x)) / BRIDGE.len) ** 2);
const onDeck = (x, z) => x > DECK.x0 && x < DECK.x1 && z > DECK.z0 && z < DECK.z1;
export function walkY(x, z) {
  if (onBridge(x, z)) return bridgeY(z);
  if (onDeck(x, z)) return 0.16;
  return groundY(x, z) + (Math.hypot(x - PLAZA.x, z - PLAZA.z) < PLAZA.r ? 0.06 : 0);
}
export const solids = [];
const solid = (x, z, a, b) => solids.push(b === undefined ? { x, z, r: a } : { x, z, hx: a, hz: b });
/** Moves a body of radius r, sliding along whatever is in the way. */
export function slide(p, nx, nz, r = 0.3) {
  const ok = (x, z) => {
    if (Math.abs(x) > HX - 0.7 || Math.abs(z) > HZ - 0.6) return false;
    const inB = onBridge(x, z), wasB = onBridge(p.x, p.z);
    if (inB || wasB) { if (Math.abs(x - BRIDGE.x) > BRIDGE.half - 0.32 && Math.abs(z - riverZ(x)) < BRIDGE.len - 0.05) return false; if (inB) return true; }
    if (onDeck(x, z)) return x > DECK.x0 + 0.25 && x < DECK.x1 - 0.25 && z < DECK.z1 - 0.35 || z < 7.4;
    if (Math.abs(z - riverZ(x)) < 2.15) return false;
    for (const s of solids) if (s.r ? Math.hypot(x - s.x, z - s.z) < s.r + r : Math.abs(x - s.x) < s.hx + r && Math.abs(z - s.z) < s.hz + r) return false;
    return true;
  };
  if (ok(nx, nz)) { p.x = nx; p.z = nz; return true; }
  if (ok(nx, p.z)) { p.x = nx; return true; }
  if (ok(p.x, nz)) { p.z = nz; return true; }
  return false;
}
export const nearWater = (x, z) => (onDeck(x, z) && z > 7.8) || (!onBridge(x, z) && Math.abs(z - riverZ(x)) < 2.75);

export function buildWorld(scene) {
  const M = {
    clay: clay({ vertexColors: true }, { puff: 0.02 }),
    ground: clay({ vertexColors: true, roughness: 0.95 }, { puff: 0.07, ground: 1, grain: 1.5 }),
    stone: clay({ vertexColors: true, roughness: 0.8 }, { puff: 0.03, ground: 1, grain: 1.3 }),
    gloss: clay({ vertexColors: true, roughness: 0.28 }, { grain: 0.5 }),
    metal: clay({ vertexColors: true, roughness: 0.4, metalness: 0.4 }, { grain: 0.5 }),
    paper: clay({ vertexColors: true, emissive: '#ffb763', emissiveIntensity: 0 }, { glow: 1, snow: 0.3 }),
    lamp: clay({ vertexColors: true, emissive: '#ffc27a', emissiveIntensity: 0 }, { glow: 1, snow: 0.4 }),
  };
  const b = new Builder(), out = { M, lampSpots: [], redraw: [], tick: [] };
  const wood = '#7d5233', dark = '#5b3a26', red = '#8f3b2b', plaster = '#efe6d2', green = '#2f7d6b', verm = '#c9452f';

  // ---- ground
  const nx = 200, nz = 156, pos = [], col = [], idx = [], C = (h) => new T.Color(h);
  const gA = C('#9da765'), gB = C('#bcb074'), gC = C('#869b62'), dirt = C('#c9a878'), dirt2 = C('#b38d5f'), mud = C('#8a6d4c'), bed = C('#5f6f62'), c = C('#fff');
  for (let j = 0; j <= nz; j++) for (let i = 0; i <= nx; i++) {
    const x = (i / nx * 2 - 1) * HX, z = (j / nz * 2 - 1) * HZ, y = groundY(x, z), n = n2(x * 0.9, z * 0.9), pd = Math.min(pathD(x, z), Math.max(0, Math.hypot(x - PLAZA.x, z - PLAZA.z) - PLAZA.r + 0.4)), d = Math.abs(z - riverZ(x));
    c.copy(gA).lerp(gB, clamp(0.5 + n * 0.8)).lerp(gC, clamp(n2(x * 0.35 + 5, z * 0.4) * 0.9));
    const yard = smooth(2.2, 0.4, Math.max(Math.abs(x + 6) - 5.2, Math.abs(z + 7.5) - 3.4)) + smooth(1.6, 0.2, Math.max(Math.abs(x - 10.5) - 3.4, Math.abs(z + 7.5) - 3));
    c.lerp(dirt2.clone().lerp(dirt, clamp(0.5 + n)), Math.max(1 - smooth(0.55 + n * 0.25, 1.25 + n * 0.3, pd), clamp(yard) * 0.85));
    c.lerp(mud, 1 - smooth(2.0, 2.7, d)).lerp(bed, 1 - smooth(1.2, 1.8, d));
    pos.push(x, y, z); col.push(c.r, c.g, c.b);
  }
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const a = j * (nx + 1) + i, d = a + nx + 1; idx.push(a, d, a + 1, a + 1, d, d + 1); }
  const gg = new T.BufferGeometry(); gg.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); gg.setAttribute('color', new T.Float32BufferAttribute(col, 3)); gg.setIndex(idx); gg.computeVertexNormals();
  const gm = new T.Mesh(gg, M.ground); gm.receiveShadow = true; scene.add(gm);
  // Cut-earth sides.
  const strata = [[0, '#7f8a45'], [0.12, '#6b4c33'], [0.5, '#7c5537'], [0.85, '#9a6d45'], [1.25, '#8a5f40'], [1.7, '#a98a66'], [2.05, '#7f756a'], [2.7, '#6e675f']];
  const per = []; for (let i = 0; i < 180; i++) per.push([-HX + (i / 180) * 2 * HX, HZ]); for (let i = 0; i < 140; i++) per.push([HX, HZ - (i / 140) * 2 * HZ]); for (let i = 0; i < 180; i++) per.push([HX - (i / 180) * 2 * HX, -HZ]); for (let i = 0; i <= 140; i++) per.push([-HX, -HZ + (i / 140) * 2 * HZ]);
  const sp = [], sc = [], si = [], R = strata.length * 2 - 1;
  per.forEach(([x, z]) => {
    const y = groundY(x, z);
    for (let k = 0; k < R; k++) {
      const s = strata[Math.floor(k / 2) + (k % 2 ? 1 : 0)][0], q = k === 0 ? 0 : s + (s > 0.2 ? 0.09 * Math.sin(x * 0.7 + z * 0.9 + k) + 0.05 * Math.sin(x * 2.3 - z * 2.1) : 0) - (k % 2 ? 0.015 : 0);
      const dep = k === 0 ? 0 : 0.03 + 0.05 * Math.sin(x * 3.1 + z * 2.7 + s * 6), e = [Math.abs(x) === HX ? Math.sign(x) : 0, Math.abs(z) === HZ ? Math.sign(z) : 0];
      sp.push(x - e[0] * dep, Math.min(y, Math.max(-2.7, y * smooth(1.6, 0, s) - q)), z - e[1] * dep);
      c.set(strata[Math.floor(k / 2)][1]).offsetHSL(0, 0, 0.02 * Math.sin(x * 5 + z * 4 + s * 9)); sc.push(c.r, c.g, c.b);
    }
  });
  for (let i = 0; i < per.length - 1; i++) for (let k = 0; k < R - 1; k++) { const a = i * R + k, d = a + R; si.push(a, a + 1, d, d, a + 1, d + 1); }
  const sg = new T.BufferGeometry(); sg.setAttribute('position', new T.Float32BufferAttribute(sp, 3)); sg.setAttribute('color', new T.Float32BufferAttribute(sc, 3)); sg.setIndex(si); sg.computeVertexNormals();
  scene.add(new T.Mesh(sg, clay({ vertexColors: true, side: T.DoubleSide, roughness: 0.95 }, { snow: 0.4, wet: 0.2, grain: 2 })));
  for (let i = 0; i < 90; i++) { const [x, z] = per[Math.floor(rnd() * (per.length - 1))]; b.add(blob(rr(0.06, 0.2), 0, 0.25), '#8d8478', { p: [x * 0.997, rr(-2.4, -0.7), z * 0.997], s: [1, 0.7, 1] }, 'clay', 0.05); }

  // ---- paving: rings of granite round the fountain
  const gran = ['#cfc8ba', '#c3bcae', '#d8d0bf', '#b9b3a8', '#d2c4ad'];
  const arc = (r0, r1, a0, a1, h) => {
    const g = new T.BufferGeometry(), p = [], id = [], n = 4, e = 0.035;
    const P = (r, a, y) => p.push(Math.cos(a) * r, y, Math.sin(a) * r);
    for (let i = 0; i <= n; i++) { const a = lerp(a0, a1, i / n), ai = lerp(a0 + e / r1, a1 - e / r1, i / n); P(r0, a, 0); P(r0, a, h - e); P(r0 + e, ai, h); P(r1 - e, ai, h); P(r1, a, h - e); P(r1, a, 0); }
    for (let i = 0; i < n; i++) for (let k = 0; k < 5; k++) { const q = i * 6 + k; id.push(q, q + 6, q + 1, q + 6, q + 7, q + 1); }
    for (const [s, f] of [[0, 0], [n * 6, 1]]) { const t = f ? [0, 1, 4, 0, 4, 5, 1, 2, 3, 1, 3, 4].reverse() : [0, 1, 4, 0, 4, 5, 1, 2, 3, 1, 3, 4]; id.push(...t.map((v) => v + s)); }
    g.setAttribute('position', new T.Float32BufferAttribute(p, 3)); g.setIndex(id); const u = g.toNonIndexed(); u.computeVertexNormals(); return u;
  };
  const rings = [1.7, 2.35, 3.0, 3.6, 4.25, 4.9, 5.5, 5.95];
  for (let k = 0; k < rings.length - 1; k++) {
    const r0 = rings[k] + 0.025, r1 = rings[k + 1] - 0.025, n = Math.round((r0 * 6.283) / (k === 3 || k === 6 ? 0.55 : 0.95)), off = rr(0, 1);
    for (let i = 0; i < n; i++) { const a0 = ((i + off) / n) * 6.2832, a1 = ((i + 1 + off) / n) * 6.2832, gp = 0.025 / r0; b.add(arc(r0, r1, a0 + gp, a1 - gp, 0.075 + rr(-0.012, 0.012)), k === 3 ? '#7f8f8c' : k === 6 ? '#a9a496' : gran[Math.floor(rnd() * 5)], { p: [PLAZA.x, 0, PLAZA.z] }, 'stone', 0.03); }
  }
  // Stepping stones on the paths.
  for (const [ax, az, bx, bz] of PATHS) { const L = Math.hypot(bx - ax, bz - az); for (let s = 0.4; s < L; s += rr(0.62, 0.82)) { const x = ax + ((bx - ax) * s) / L + rr(-0.35, 0.35), z = az + ((bz - az) * s) / L + rr(-0.3, 0.3); if (Math.hypot(x - PLAZA.x, z - PLAZA.z) < PLAZA.r + 0.45 || Math.abs(z - riverZ(x)) < 2.9 || Math.abs(x) > HX - 0.6) continue; b.add(blob(rr(0.26, 0.4), 1, 0.12), gran[Math.floor(rnd() * 5)], { p: [x, groundY(x, z) + 0.0, z], s: [1, 0.16, rr(0.75, 1)], r: [0, rr(0, 6), 0] }, 'stone', 0.04); } }

  hall(b, M, scene, out, { wood, dark, red, plaster, green, verm });
  shop(b, M, scene, out, { wood, dark, red, plaster, green, verm });
  fountain(b, scene, out);
  river(b, scene, out, wood, dark, green);
  cart(b, scene, out, wood, verm);
  walls(b);
  lights(b, scene, out, dark, verm);
  props(b, scene, out, wood, dark, verm);
  trees(b, scene, out);
  grass(scene, out);
  b.build(M, scene);
  return out;
}

const plane = (scene, w, h, tex, p, r = [0, 0, 0]) => { const m = new T.Mesh(new T.PlaneGeometry(w, h), clay({ map: tex, transparent: true, roughness: 0.7 }, { snow: 0.2, wet: 0.2, grain: 0.3 })); m.position.set(...p); m.rotation.set(...r); m.receiveShadow = true; scene.add(m); return m; };
export const BOARD = '"Yeon Sung","Gowun Batang",serif';

function hall(b, M, scene, out, { wood, dark, red, plaster, green, verm }) {
  const X = -6, Z = -8.2, W = 4.1, D = 2.45, F = 0.62; // platform top
  // Platform courses, coping, steps.
  for (const [h, y, inset] of [[0.3, 0.13, 0], [0.26, 0.4, 0.05]]) for (const s of [1, -1]) {
    for (let x = -W - 0.6; x < W + 0.55;) { const w = Math.min(rr(0.55, 1.0), W + 0.6 - x); b.add(box(w - 0.02, h, 0.4, 0.045, 2), '#bdb5a5', { p: [X + x + w / 2, y, Z + s * (D + 0.45 - inset)] }, 'stone', 0.05); x += w; }
    for (let z = -D - 0.3; z < D + 0.3;) { const w = Math.min(rr(0.55, 0.9), D + 0.3 - z + 0.02); b.add(box(0.4, h, w - 0.02, 0.045, 2), '#bdb5a5', { p: [X + s * (W + 0.45 - inset), y, Z + z + w / 2] }, 'stone', 0.05); z += w; }
  }
  b.add(box(W * 2 + 1.25, 0.1, D * 2 + 1.25, 0.03, 2), '#d1c9b8', { p: [X, F - 0.05, Z] }, 'stone');
  for (let i = 0; i < 3; i++) b.add(box(2.5 - i * 0.12, 0.2, 0.36, 0.04, 2), '#c9c1b0', { p: [X, 0.1 + i * 0.17, Z + D + 1.45 - i * 0.33] }, 'stone', 0.02);
  for (const s of [1, -1]) b.add(blob(0.26, 1, 0.1), '#b0a898', { p: [X + s * 1.55, 0.18, Z + D + 1.2], s: [0.8, 1.1, 1.3] }, 'stone');
  solids.push({ x: X, z: Z + 0.05, hx: W + 0.7, hz: D + 0.72 }, { x: X, z: Z + D + 1.1, hx: 1.3, hz: 0.45 });
  // Timber floor and frame.
  for (let i = 0; i < 26; i++) b.add(box(0.3, 0.1, D * 2 + 0.2, 0.015), '#a9743f', { p: [X - W + 0.16 + i * 0.315, F + 0.2, Z] }, 'clay', 0.05);
  b.add(box(W * 2 + 0.3, 0.16, 0.12, 0.02), dark, { p: [X, F + 0.16, Z + D + 0.1] });
  const base = F + 0.25, top = base + 2.45, xs = [-4, -2.4, -0.8, 0.8, 2.4, 4];
  for (const x of xs) for (const z of [D - 0.05, 1.05, -D + 0.05]) {
    b.add(cyl(0.135, 0.15, 2.45, 14), red, { p: [X + x, base + 1.2, Z + z] }); b.add(cyl(0.17, 0.2, 0.2, 12), '#c4bcab', { p: [X + x, F + 0.12, Z + z] }, 'stone');
    if (z > 2) { b.add(cyl(0.142, 0.142, 0.28, 14), green, { p: [X + x, top - 0.18, Z + z] }); for (const [y, cc] of [[-0.34, '#e9dfc6'], [-0.03, verm]]) b.add(cyl(0.146, 0.146, 0.035, 14), cc, { p: [X + x, top + y, Z + z] }); }
  }
  // Painted beams: green field, vermilion and white bands, end motifs.
  for (const [z, y] of [[D - 0.05, top], [1.05, top - 0.02], [-D + 0.05, top]]) {
    b.add(box(W * 2 + 0.6, 0.26, 0.2, 0.03, 2), green, { p: [X, y + 0.1, Z + z] }); b.add(box(W * 2 + 0.7, 0.07, 0.24, 0.02), verm, { p: [X, y + 0.27, Z + z] });
    if (z > 2) {
      for (const x of xs) { for (const [dx, cc] of [[0, '#d9a13a'], [0.14, '#f1e6d2'], [-0.14, '#f1e6d2'], [0.23, '#2f5da0'], [-0.23, '#2f5da0']]) b.add(box(0.075, 0.262, 0.212, 0.01), cc, { p: [X + x + dx, y + 0.1, Z + z] }); b.add(box(0.3, 0.15, 0.62, 0.05, 2), '#3b8a77', { p: [X + x, y + 0.4, Z + z] }); b.add(ball(0.07, 8, 6), verm, { p: [X + x, y + 0.4, Z + z + 0.32] }); }
      for (let i = 0; i < 5; i++) for (const [r, cc, k] of [[0.105, '#f1e6d2', 0], [0.08, verm, 0.004], [0.045, '#e2b04a', 0.008]]) b.add(cyl(r, r, 0.012, 14), cc, { p: [X - 3.2 + i * 1.6, y + 0.1, Z + z + 0.102 + k], r: [Math.PI / 2, 0, 0] });
    }
  }
  for (const s of [1, -1]) b.add(box(0.2, 0.26, D * 2, 0.03, 2), green, { p: [X + s * 4, top + 0.1, Z] });
  // Walls: plaster over wainscot; lattice doors in the front.
  const wz = Z + 1.05;
  for (let i = 0; i < 5; i++) {
    const cx = X - 3.2 + i * 1.6, end = i === 0 || i === 4;
    if (end) { b.add(box(1.34, 1.5, 0.1, 0.02), plaster, { p: [cx, base + 1.6, wz] }); b.add(box(1.34, 0.72, 0.13, 0.02), wood, { p: [cx, base + 0.42, wz] }); lattice(b, cx, base + 1.55, wz + 0.05, 0.84, 0.9, 5, 5, dark); }
    else for (const s of [-1, 1]) lattice(b, cx + s * 0.335, base + 1.2, wz + 0.02, 0.63, 2.0, 4, 11, dark, 0.42);
    b.add(box(1.36, 0.09, 0.16, 0.02), dark, { p: [cx, base + 2.29, wz] }); b.add(box(1.34, 0.1, 0.18, 0.02), dark, { p: [cx, base + 0.06, wz] });
  }
  b.add(box(W * 2 - 0.1, 2.4, 0.1, 0.02), plaster, { p: [X, base + 1.2, Z - D + 0.05] });
  for (const s of [1, -1]) { b.add(box(0.1, 1.6, 3.3, 0.02), plaster, { p: [X + s * 4, base + 1.55, Z - 0.7] }); b.add(box(0.13, 0.72, 3.3, 0.02), wood, { p: [X + s * 4, base + 0.42, Z - 0.7] }); b.add(box(0.15, 0.1, 3.3, 0.02), dark, { p: [X + s * 4, base + 0.82, Z - 0.7] }); }
  // Low railing on the veranda sides.
  for (const s of [1, -1]) for (const a of [3.2]) { b.add(cap(0.045, 1.3), dark, { p: [X + s * a, base + 0.62, Z + D - 0.02], r: [0, 0, Math.PI / 2] }); for (let k = -3; k <= 3; k++) b.add(box(0.04, 0.5, 0.04, 0.01), dark, { p: [X + s * a + k * 0.2, base + 0.36, Z + D - 0.02] }); b.add(box(1.4, 0.05, 0.05, 0.01), dark, { p: [X + s * a, base + 0.14, Z + D - 0.02] }); }
  tileRoof(b, { x: X, y: top + 0.62, z: Z, Lr: 3.7, Le: 5.25, D: 3.75, H: 2.05, lift: 0.62, flare: 0.06, gap: 0.29 });
  // Name board.
  b.add(box(2.3, 0.72, 0.1, 0.03, 2), '#2a2320', { p: [X, top - 0.5, Z + D + 0.36], r: [0.1, 0, 0] }); b.add(box(2.42, 0.84, 0.06, 0.03, 2), '#b8792f', { p: [X, top - 0.5, Z + D + 0.33], r: [0.1, 0, 0] });
  const t = signTexture(512, 160, (g, w, h) => { g.fillStyle = '#2a2320'; g.fillRect(0, 0, w, h); g.fillStyle = '#f0d594'; g.font = `104px ${BOARD}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('범마을회관', w / 2, h / 2 + 6, w - 40); });
  out.redraw.push(t.redraw); plane(scene, 2.18, 0.62, t, [X, top - 0.5, Z + D + 0.414], [0.1, 0, 0]);
  // Shoes left on the step, a cushion, a broom.
  for (const s of [0, 1]) b.add(box(0.1, 0.07, 0.22, 0.03, 2), ['#2d3a55', '#2d3a55'][s], { p: [X + 0.95 + s * 0.13, F + 0.04, Z + D + 0.34] });
  for (let i = 0; i < 3; i++) b.add(box(0.55, 0.09, 0.55, 0.04, 2), ['#c9452f', '#e0a83c', '#3a6ea5'][i], { p: [X - 1.9 + (i % 2) * 0.03, base + 0.06 + i * 0.09, Z + 1.75], r: [0, i * 0.14, 0] });
  // Sauce-jar terrace.
  const jx = -0.2, jz = -9.6; b.add(box(2.5, 0.22, 2.0, 0.06, 2), '#b7afa0', { p: [jx, 0.1, jz] }, 'stone'); solid(jx, jz, 1.3, 1.05);
  for (const [x, z, s] of [[-0.8, -0.55, 1.05], [-0.05, -0.6, 1.2], [0.75, -0.5, 1], [-0.75, 0.2, 0.75], [0, 0.15, 0.85], [0.7, 0.25, 0.7], [-0.4, 0.68, 0.48], [0.3, 0.7, 0.52]]) {
    const k = rr(-0.02, 0.02); b.add(lathe([[0, 0], [0.2, 0], [0.32, 0.2], [0.37, 0.44], [0.33, 0.66], [0.24, 0.78], [0.27, 0.82], [0, 0.82]], 20), new T.Color('#5a3322').offsetHSL(0, 0, k), { p: [jx + x, 0.21, jz + z], s }, 'gloss'); b.add(lathe([[0.3, 0.8], [0.31, 0.84], [0.2, 0.92], [0.06, 0.95], [0.05, 1.01], [0, 1.02]], 20), '#6a3d28', { p: [jx + x, 0.21, jz + z], s }, 'gloss');
  }
}
/** Paper panel behind a wooden lattice; `kick` is a solid lower part. */
function lattice(b, x, y, z, w, h, nx, ny, col, kick = 0) {
  b.add(box(w - 0.02, h - kick, 0.02, 0.004), '#fff0d2', { p: [x, y + kick / 2, z - 0.01] }, 'paper');
  if (kick) b.add(box(w - 0.04, kick, 0.05, 0.01), '#8a5a36', { p: [x, y - h / 2 + kick / 2, z] });
  for (const s of [-1, 1]) { b.add(box(0.055, h, 0.07, 0.01), col, { p: [x + (s * w) / 2, y, z + 0.01] }); b.add(box(w, 0.055, 0.07, 0.01), col, { p: [x, y + (s * h) / 2, z + 0.01] }); }
  for (let i = 1; i < nx; i++) b.add(box(0.018, h - kick, 0.03, 0.004), col, { p: [x - w / 2 + (i * w) / nx, y + kick / 2, z + 0.012] });
  for (let i = 1; i < ny; i++) if (ny < 8 || i % 4 !== 0) b.add(box(w, 0.018, 0.03, 0.004), col, { p: [x, y - h / 2 + kick + (i * (h - kick)) / ny, z + 0.014] });
}

function shop(b, M, scene, out, { wood, dark, plaster }) {
  const X = 10.6, Z = -8.7, W = 2.9, D = 2.0; solid(X, Z, W + 0.15, D + 0.2);
  b.add(box(W * 2 + 0.3, 0.3, D * 2 + 0.3, 0.05, 2), '#a59c8d', { p: [X, 0.12, Z] }, 'stone');
  b.add(box(W * 2, 2.8, D * 2, 0.04), '#f0dfbd', { p: [X, 1.65, Z] });
  for (const x of [-W, -0.5, 1.25, W]) b.add(box(0.2, 2.8, 0.2, 0.03, 2), dark, { p: [X + x, 1.65, Z + D] });
  for (const y of [0.35, 2.55, 3.0]) b.add(box(W * 2 + 0.2, 0.17, 0.2, 0.03, 2), dark, { p: [X, y, Z + D + 0.01] });
  for (const s of [-1, 1]) for (const z of [-0.7, 0.7]) b.add(box(0.12, 2.8, 0.14, 0.02), dark, { p: [X + s * W, 1.65, Z + z] });
  // Big window with shelves of goods, half-door, small round window.
  b.add(box(2.1, 1.55, 0.05, 0.01), '#ffd99a', { p: [X - 1.7, 1.62, Z + D + 0.02] }, 'paper');
  for (const y of [0.88, 1.42, 1.96]) b.add(box(2.15, 0.05, 0.3, 0.01), wood, { p: [X - 1.7, y, Z + D + 0.14] });
  const goods = ['#c9452f', '#e0a83c', '#3f7f6d', '#f1e6d2', '#4a6fa5', '#d9804f', '#7a4b6e'];
  for (const y of [0.9, 1.44]) for (let i = 0; i < 9; i++) { const h = rr(0.18, 0.36), x = X - 2.62 + i * 0.23; b.add(i % 3 === 1 ? lathe([[0, 0], [0.07, 0], [0.09, h * 0.5], [0.05, h * 0.85], [0.06, h], [0, h]], 12) : i % 3 === 2 ? ball(0.085, 10, 8) : box(0.15, h, 0.14, 0.02, 2), goods[Math.floor(rnd() * 7)], { p: [x, y + (i % 3 === 0 ? h / 2 + 0.02 : i % 3 === 2 ? 0.1 : 0.02), Z + D + 0.16] }, 'gloss', 0.03); }
  for (const s of [-2.77, -0.62]) b.add(box(0.09, 1.65, 0.12, 0.02), dark, { p: [X + s, 1.62, Z + D + 0.06] });
  b.add(box(1.4, 2.1, 0.08, 0.02), wood, { p: [X + 0.38, 1.36, Z + D + 0.02] }); lattice(b, X + 0.38, 1.4, Z + D + 0.08, 1.2, 1.95, 6, 9, dark, 0.7);
  lattice(b, X + 2.05, 1.7, Z + D + 0.1, 0.9, 0.9, 4, 4, dark);
  // Striped awning.
  for (let i = 0; i < 12; i++) { const x = X - 2.92 + i * 0.235; b.add(sweep([[x, 2.62, Z + D + 0.1], [x, 2.44, Z + D + 0.6], [x, 2.2, Z + D + 1.05], [x, 2.03, Z + D + 1.08]], 0.119, { n: 6, ry: 0.22 }), i % 2 ? '#f6ecd8' : '#c9452f'); }
  for (const x of [-2.95, -0.25]) b.add(cap(0.03, 1.0), dark, { p: [X + x, 2.2, Z + D + 0.55], r: [Math.PI / 2 + 0.45, 0, 0] });
  tileRoof(b, { x: X, y: 3.05, z: Z, Lr: 3.45, Le: 3.45, D: 2.95, H: 1.65, vg: 1, lift: 0.2, flare: 0.03, gap: 0.3, tile: '#b5562f', rib: '#cb6a3c', cap: '#e39a63', ridge: '#f0e2c6', gable: '#f0dfbd', rafter: '#7d5233', tip: '#e9d6b0', rafters: true });
  b.add(cyl(0.2, 0.24, 1.0, 10), '#a5674a', { p: [X + 1.9, 4.6, Z - 1.1] }); b.add(cyl(0.27, 0.27, 0.12, 10), '#7e4a35', { p: [X + 1.9, 5.1, Z - 1.1] }); out.chimney = [X + 1.9, 5.3, Z - 1.1];
  // Sign.
  b.add(box(2.7, 0.62, 0.1, 0.04, 2), '#e9d3a0', { p: [X + 0.9, 2.78, Z + D + 0.2] }); b.add(box(2.82, 0.74, 0.06, 0.04, 2), dark, { p: [X + 0.9, 2.78, Z + D + 0.16] });
  const t = signTexture(512, 120, (g, w, h) => { g.fillStyle = '#e9d3a0'; g.fillRect(0, 0, w, h); g.fillStyle = '#7e2a1e'; g.font = `88px ${BOARD}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('등불 잡화점', w / 2, h / 2 + 5, w - 30); });
  out.redraw.push(t.redraw); plane(scene, 2.55, 0.54, t, [X + 0.9, 2.78, Z + D + 0.256]);
  // Crates of autumn produce along the front.
  const crate = (x, z, col, kind) => { b.add(box(0.72, 0.36, 0.5, 0.03, 2), '#a8743f', { p: [x, 0.42, z], r: [0.28, 0, 0] }); b.add(box(0.7, 0.36, 0.4, 0.02), dark, { p: [x, 0.17, z - 0.05] }); for (let i = 0; i < 12; i++) b.add(kind === 'leaf' ? blob(0.13, 1, 0.3) : ball(0.095, 10, 8), col, { p: [x - 0.25 + (i % 4) * 0.165, 0.66 - Math.floor(i / 4) * 0.055 + 0.03, z - 0.17 + Math.floor(i / 4) * 0.16], s: kind === 'sq' ? [1, 0.75, 1] : 1 }, 'clay', 0.05); };
  crate(X - 2.4, Z + D + 0.75, '#e2782c', 'sq'); crate(X - 1.6, Z + D + 0.75, '#8fae55', 'leaf'); crate(X - 0.8, Z + D + 0.75, '#b5372c'); solid(X - 1.6, Z + D + 0.75, 1.2, 0.3);
  for (const [x, z, s] of [[3.1, 0.6, 1], [2.55, 0.95, 0.75], [3.25, 1.2, 0.6]]) { for (let k = 0; k < 9; k++) { const a = (k / 9) * 6.283; b.add(ball(0.17, 10, 8), '#dc7a2b', { p: [X + x + Math.cos(a) * 0.15 * s, 0.2 * s, Z + D + z + Math.sin(a) * 0.15 * s], s: [s * 0.8, s * 1.15, s * 0.8] }, 'clay', 0.02); } b.add(sweep([[X + x, 0.36 * s, Z + D + z], [X + x + 0.03, 0.46 * s, Z + D + z], [X + x + 0.09, 0.5 * s, Z + D + z]], 0.03), '#5d7238'); solid(X + x, Z + D + z, 0.25 * s); }
  // Firewood under the west eave.
  for (let j = 0; j < 4; j++) for (let i = 0; i < 6 - (j % 2); i++) { const x = X - W - 0.35, z = Z - 1.1 + i * 0.27 + (j % 2) * 0.13, y = 0.2 + j * 0.23; b.add(cyl(0.125, 0.125, 0.55, 9), '#7a5638', { p: [x, y, z], r: [0, 0, Math.PI / 2] }, 'clay', 0.05); b.add(cyl(0.1, 0.1, 0.56, 9), '#d8b27c', { p: [x, y, z], r: [0, 0, Math.PI / 2] }, 'clay', 0.04); }
  solid(X - W - 0.35, Z - 0.4, 0.4, 0.95);
}

export const waterMat = (deep, shallow, opts = {}) => new T.ShaderMaterial({
  transparent: true, side: opts.side ?? T.FrontSide,
  uniforms: { uTime: U.uTime, uSky: U.uSky, uRain: U.uRain, uSnow: U.uSnow, uDeep: { value: new T.Color(deep) }, uShal: { value: new T.Color(shallow) }, uLit: { value: 1 }, uGlow: { value: 0 }, uFlow: { value: opts.flow ?? 0.5 }, uRiver: { value: opts.river ? 1 : 0 }, uSun: { value: new T.Vector3(0, 1, 0) }, uSunC: { value: new T.Color('#fff') }, uL: { value: opts.lamps ?? [new T.Vector3(0, -99, 0), new T.Vector3(0, -99, 0), new T.Vector3(0, -99, 0)] } },
  vertexShader: 'varying vec3 w;varying vec3 nn;void main(){vec4 p=modelMatrix*vec4(position,1.);w=p.xyz;nn=normalize(mat3(modelMatrix)*normal);gl_Position=projectionMatrix*viewMatrix*p;}',
  fragmentShader: `varying vec3 w;varying vec3 nn;uniform float uTime,uRain,uSnow,uLit,uGlow,uFlow,uRiver;uniform vec3 uSky,uDeep,uShal,uSun,uSunC,uL[3];
    float h(vec2 p){p=fract(p*vec2(.1031,.103));p+=dot(p,p.yx+33.3);return fract((p.x+p.y)*p.x*7.);}
    float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
    float hh(vec2 p){vec2 q=p+vec2(uTime*uFlow,0.);return n(q*vec2(1.3,2.6))*.6+n(q*vec2(3.1,5.)+vec2(uTime*.3,4.))*.3+n(q*8.-uTime*.5)*.1;}
    void main(){ vec3 V=normalize(cameraPosition-w); float e=.06; float a=hh(w.xz);
      vec3 N=normalize(vec3((a-hh(w.xz+vec2(e,0)))*1.3,1.,(a-hh(w.xz+vec2(0,e)))*1.3)); if(nn.y<.5) N=nn;
      float d=1.; if(uRiver>.5){ float rz=9.7+.45*sin(w.x*.28+.6); d=abs(w.z-rz)/1.95; }
      vec3 c=mix(uDeep,uShal,uRiver>.5?smoothstep(.25,1.,d):.4+.5*a);
      float fr=pow(1.-max(dot(V,N),0.),3.); c=c*uLit; c=mix(c,uSky*(.55+.45*uLit),.12+.7*fr);
      float foam=uRiver>.5?smoothstep(.86,.98,d+(a-.5)*.22):0.; float line=smoothstep(.66,.7,a)*smoothstep(.78,.72,a);
      c=mix(c,vec3(.93,.97,1.)*(.25+.75*uLit),foam*.65+line*.16);
      vec3 H=normalize(V+uSun); c+=uSunC*pow(max(dot(N,H),0.),180.)*1.6;
      for(int i=0;i<3;i++){vec3 L=uL[i]-w;float q=length(L);vec3 h2=normalize(V+L/q);c+=vec3(1.,.62,.26)*uGlow*(pow(max(dot(N,h2),0.),40.)*2.2/(1.+q*.25)+.25/(1.+q*q*.25));}
      vec2 cl=floor(w.xz*1.7),f=fract(w.xz*1.7)-.5;float r=h(cl+3.),t=fract(uTime*.9+r);c+=smoothstep(.06,0.,abs(length(f-(r-.5)*.4)-t*.42))*(1.-t)*uRain*.2;
      float ice=uSnow*smoothstep(.62,.86,d+(a-.5)*.3)*uRiver; c=mix(c,vec3(.8,.9,.97)*(.2+.8*uLit),ice*.85);
      gl_FragColor=vec4(c,mix(.86,.97,max(fr,ice))); }`,
});

function fountain(b, scene, out) {
  const X = PLAZA.x, Z = PLAZA.z, cel = '#8fb8a4', cel2 = '#a9cbb8'; solid(X, Z, 1.95);
  b.add(lathe([[1.5, 0], [1.82, 0], [1.86, 0.1], [1.78, 0.18], [1.72, 0.42], [1.84, 0.5], [1.84, 0.6], [1.6, 0.62], [1.54, 0.5], [1.52, 0.1]], 48), cel, { p: [X, 0.02, Z] }, 'gloss');
  for (let i = 0; i < 16; i++) { const a = (i / 16) * 6.283; b.add(ball(0.14, 10, 8), cel2, { p: [X + Math.cos(a) * 1.755, 0.31, Z + Math.sin(a) * 1.755], s: [1, 0.85, 0.5], r: [0, -a + Math.PI / 2, 0] }, 'gloss'); }
  b.add(lathe([[0, 0], [0.42, 0], [0.34, 0.2], [0.16, 0.42], [0.15, 0.75], [0.24, 0.9], [0.6, 1.02], [0.82, 1.16], [0.86, 1.2], [0.8, 1.21], [0.5, 1.1], [0, 1.08]], 36), cel, { p: [X, 0.1, Z] }, 'gloss');
  b.add(lathe([[0, 1.08], [0.15, 1.1], [0.1, 1.3], [0.12, 1.42], [0.34, 1.54], [0.38, 1.58], [0.2, 1.57], [0, 1.54]], 28), cel2, { p: [X, 0.1, Z] }, 'gloss');
  for (let i = 0; i < 6; i++) { const a = (i / 6) * 6.283; b.add(blob(0.09, 1, 0.1), cel2, { p: [X + Math.cos(a) * 0.09, 1.76, Z + Math.sin(a) * 0.09], s: [0.7, 1.35, 0.7], r: [Math.sin(a) * 0.35, 0, -Math.cos(a) * 0.35] }, 'gloss'); }
  const wm = waterMat('#2f7f86', '#7cc3bd', { flow: 0.1 }); out.waters = [wm];
  for (const [r, y] of [[1.56, 0.5], [0.76, 1.27], [0.31, 1.655]]) { const m = new T.Mesh(new T.CircleGeometry(r, 40), wm); m.rotation.x = -Math.PI / 2; m.position.set(X, y, Z); scene.add(m); }
  // Falling water: thin curtains with streaks sliding down.
  const fm = new T.ShaderMaterial({ transparent: true, depthWrite: false, side: T.DoubleSide, uniforms: { uTime: U.uTime, uLit: wm.uniforms.uLit, uGlow: wm.uniforms.uGlow },
    vertexShader: 'varying vec2 q;void main(){q=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: 'varying vec2 q;uniform float uTime,uLit,uGlow;float h(float n){return fract(sin(n)*43758.5);}void main(){float c=floor(q.x*190.);float s=fract(q.y*1.4+uTime*(1.1+h(c)*.5)+h(c+9.));float a=smoothstep(.0,.3,s)*smoothstep(1.,.5,s)*step(.25,h(c+3.));gl_FragColor=vec4(vec3(.86,.96,1.)*(.2+.8*uLit)+vec3(.5,.3,.12)*uGlow,a*.55);}' });
  const fall = (r0, r1, y0, y1) => { const g = new T.LatheGeometry([0, 0.25, 0.5, 0.75, 1].map((t) => new T.Vector2(lerp(r0, r1, t), lerp(y0, y1, t * t))), 40); const m = new T.Mesh(g, fm); m.position.set(X, 0, Z); scene.add(m); };
  fall(0.86, 1.05, 1.3, 0.5); fall(0.385, 0.52, 1.68, 1.28);
}

function river(b, scene, out, wood, dark, green) {
  const shape = [], id = [], n = 90; for (let i = 0; i <= n; i++) { const x = -HX + (i / n) * 2 * HX, z = riverZ(x); shape.push(x, WATER, z - 2.1, x, WATER, z + 2.1); if (i < n) { const a = i * 2; id.push(a, a + 1, a + 2, a + 2, a + 1, a + 3); } }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(shape, 3)); g.setIndex(id); g.computeVertexNormals();
  const lamps = [new T.Vector3(5.1, 2.1, 6.9), new T.Vector3(-4.5, 1.8, 6.5), new T.Vector3(9.4, 2, 3)];
  const wm = waterMat('#2c6f80', '#6fb0a6', { flow: 0.55, river: true, lamps }); out.waters.push(wm); scene.add(new T.Mesh(g, wm));
  // The cut faces show the water like a block of resin.
  for (const s of [1, -1]) { const p = [], q = [], k = 24, x = s * (HX + 0.004), z0 = riverZ(s * HX); for (let i = 0; i <= k; i++) { const z = z0 - 2.05 + (i / k) * 4.1; p.push(x, WATER, z, x, Math.min(WATER, groundY(x, z)), z); if (i < k) { const a = i * 2; q.push(...(s > 0 ? [a, a + 2, a + 1, a + 2, a + 3, a + 1] : [a, a + 1, a + 2, a + 2, a + 1, a + 3])); } } const e = new T.BufferGeometry(); e.setAttribute('position', new T.Float32BufferAttribute(p, 3)); e.setIndex(q); e.computeVertexNormals(); scene.add(new T.Mesh(e, waterMat('#2f7484', '#4d9a9c', { side: T.DoubleSide }))); out.waters.push(scene.children.at(-1).material); }
  // Banks: stones, reeds.
  for (let i = 0; i < 210; i++) { const x = rr(-HX + 0.3, HX - 0.3), s = rnd() < 0.55 ? -1 : 1, z = riverZ(x) + s * rr(1.75, 2.3); if (Math.abs(x - 2) < 1.5 || (s < 0 && x > -7.4 && x < -4.6)) continue; const r = rr(0.1, 0.36); b.add(blob(r, 1, 0.22), ['#a39a8b', '#8f8a80', '#b5a993', '#7f827c'][i % 4], { p: [x, groundY(x, z) + r * 0.15, z], s: [1, 0.68, 1], r: [0, rr(0, 6), 0] }, 'clay', 0.06); }
  // Bridge.
  const bz = riverZ(2), bx = BRIDGE.x, L = BRIDGE.len;
  for (let i = 0; i < 27; i++) { const z = bz - L + 0.1 + i * ((2 * L - 0.2) / 26), sl = (0.72 * 2 * (z - bz)) / (L * L); b.add(box(2.12, 0.08, 0.205, 0.02, 2), '#a8713f', { p: [bx + rr(-0.02, 0.02), bridgeY(z) - 0.045, z], r: [Math.atan(-sl) * -1, 0, 0] }, 'clay', 0.06); }
  const arcP = (dx, dy, k = 14, m = L) => Array.from({ length: k + 1 }, (_, i) => { const z = bz - m + (i / k) * 2 * m; return [bx + dx, bridgeY(clamp(z, bz - L, bz + L)) + dy, z]; });
  for (const s of [-1, 1]) {
    b.add(sweep(arcP(s * 0.98, -0.18), 0.11, { n: 8, ry: 1.3 }), dark); b.add(sweep(arcP(s * 1.06, 0.72), 0.06, { n: 8 }), '#b5432f'); b.add(sweep(arcP(s * 1.06, 0.36), 0.035, { n: 6 }), '#b5432f');
    for (let i = 0; i <= 6; i++) { const z = bz - L + 0.08 + i * ((2 * L - 0.16) / 6), e = i === 0 || i === 6; b.add(cyl(e ? 0.09 : 0.055, e ? 0.1 : 0.055, e ? 1.15 : 0.8, 10), e ? '#8f3b2b' : '#b5432f', { p: [bx + s * 1.06, bridgeY(z) + (e ? 0.4 : 0.35), z] }); if (e) { b.add(ball(0.12, 12, 8), green, { p: [bx + s * 1.06, bridgeY(z) + 1.02, z], s: [1, 0.9, 1] }); b.add(cyl(0.115, 0.115, 0.05, 10), '#e0a83c', { p: [bx + s * 1.06, bridgeY(z) + 0.92, z] }); solid(bx + s * 1.06, z, 0.02); } }
    for (const z of [bz - 1.1, bz + 1.1]) b.add(cyl(0.12, 0.14, 1.5, 10), dark, { p: [bx + s * 0.85, -0.45, z] });
  }
  // Fishing deck.
  for (let i = 0; i < 11; i++) b.add(box(2.2, 0.07, 0.19, 0.02, 2), '#9a6a3f', { p: [-6 + rr(-0.03, 0.03), 0.12, 6.82 + i * 0.208] }, 'clay', 0.07);
  for (const [x, z] of [[-7, 7], [-5, 7], [-7, 8.9], [-5, 8.9]]) { b.add(cyl(0.09, 0.1, 1.5, 9), dark, { p: [x, -0.32 + (z > 8 ? 0.2 : 0), z] }); }
  b.add(lathe([[0, 0], [0.15, 0], [0.18, 0.3], [0.16, 0.3], [0.14, 0.04], [0, 0.04]], 14), '#6f8fa0', { p: [-5.2, 0.16, 7.4] }, 'metal'); b.add(sweep([[-5.38, 0.44, 7.4], [-5.3, 0.6, 7.4], [-5.1, 0.6, 7.4], [-5.02, 0.44, 7.4]], 0.012), '#444');
  b.add(box(0.34, 0.2, 0.24, 0.04, 2), '#3f7f6d', { p: [-6.75, 0.26, 7.35], r: [0, 0.3, 0] });
  // Ducks.
  const duck = (s, cx, sp) => { const o = new T.Group(), d = new Builder(); d.add(blob(0.2, 2, 0.05), s ? '#8a6a48' : '#f3efe4', { s: [0.85, 0.7, 1.25] }); d.add(ball(0.11, 12, 10), s ? '#2f6b52' : '#f3efe4', { p: [0, 0.2, 0.19] }); d.add(box(0.09, 0.035, 0.11, 0.015, 2), '#e29a35', { p: [0, 0.185, 0.31] }); for (const q of [-1, 1]) { d.add(ball(0.016, 6, 5), '#1d1718', { p: [q * 0.075, 0.23, 0.26] }); d.add(blob(0.13, 1, 0.05), s ? '#74563a' : '#e3ddcd', { p: [q * 0.13, 0.04, -0.02], s: [0.4, 0.6, 1.2] }); } d.add(ball(0.07, 8, 6), s ? '#5b4430' : '#f3efe4', { p: [0, 0.07, -0.25], s: [0.7, 0.7, 1.3] }); d.build({ clay: clay({ vertexColors: true }, { snow: 0.1 }) }, o); scene.add(o);
    out.tick.push((t) => { const a = t * sp + s * 2, x = cx + Math.cos(a) * 1.9; o.position.set(x, WATER + 0.06 + Math.sin(t * 2 + s) * 0.015, riverZ(x) + Math.sin(a) * 0.75); o.rotation.y = Math.atan2(-Math.sin(a) * 1.9, Math.cos(a) * 0.75) + (sp < 0 ? Math.PI : 0); }); };
  duck(0, 8.5, 0.13); duck(1, 9.6, 0.13);
}

export const CART = { x: 8.6, z: 2.2 };
function cart(b, scene, out, wood, verm) {
  const { x: X, z: Z } = CART; solid(X, Z - 0.15, 1.15, 0.6);
  b.add(box(2.1, 0.8, 0.95, 0.05, 2), '#d9552f', { p: [X, 0.78, Z] }); b.add(box(2.25, 0.09, 1.1, 0.03, 2), '#e8dcc2', { p: [X, 1.21, Z] }); b.add(box(2.0, 0.2, 0.03, 0.01), '#f4e7c8', { p: [X, 0.98, Z + 0.485] });
  for (let i = 0; i < 8; i++) b.add(box(0.02, 0.5, 0.02, 0.005), '#b9421f', { p: [X - 0.9 + i * 0.26, 0.62, Z + 0.48] });
  for (const s of [-1, 1]) { b.add(new T.TorusGeometry(0.3, 0.045, 8, 24), '#4a3a30', { p: [X + s * 1.12, 0.32, Z + 0.1], r: [0, Math.PI / 2, 0] }); for (let k = 0; k < 4; k++) b.add(box(0.03, 0.56, 0.035, 0.01), wood, { p: [X + s * 1.12, 0.32, Z + 0.1], r: [(k * Math.PI) / 4, 0, 0] }); for (const z of [-0.45, 0.45]) b.add(cyl(0.03, 0.03, 1.55, 8), wood, { p: [X + s * 0.98, 1.95, Z + z] }); }
  for (let i = 0; i < 10; i++) { const x = X - 1.215 + i * 0.27; b.add(sweep([[x, 2.55, Z - 0.75], [x, 2.88, Z - 0.35], [x, 2.98, Z], [x, 2.88, Z + 0.4], [x, 2.55, Z + 0.85], [x, 2.36, Z + 0.88]], 0.137, { n: 6, ry: 0.2 }), i % 2 ? '#f6ecd8' : verm); }
  // Griddle, moulds, rows of finished buns, kettle of batter.
  b.add(box(0.95, 0.12, 0.62, 0.03, 2), '#34312f', { p: [X + 0.42, 1.31, Z - 0.02] }, 'metal'); for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) bun(b, [X + 0.14 + i * 0.29, 1.4, Z - 0.14 + j * 0.27], 0.78, [-Math.PI / 2, 0, 0]);
  b.add(box(0.8, 0.05, 0.6, 0.02), '#c79a5e', { p: [X - 0.55, 1.28, Z + 0.05] }); for (let i = 0; i < 4; i++) bun(b, [X - 0.82 + i * 0.18, 1.41, Z + 0.12], 0.85, [0, 0.9, 0]);
  b.add(lathe([[0, 0], [0.13, 0], [0.16, 0.12], [0.1, 0.24], [0, 0.27]], 16), '#e0b23c', { p: [X + 0.02, 1.26, Z - 0.3] }, 'metal');
  b.add(ball(0.075, 12, 10), '#fff1cc', { p: [X, 2.38, Z + 0.2] }, 'lamp'); b.add(cyl(0.012, 0.012, 0.45, 5), '#333', { p: [X, 2.65, Z + 0.2] });
  const t = signTexture(384, 128, (g, w, h) => { g.fillStyle = '#f7ecd2'; g.fillRect(0, 0, w, h); g.fillStyle = '#b5321f'; g.font = `92px ${BOARD}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('붕어빵', w / 2 - 40, h / 2 + 6); g.strokeStyle = '#b5321f'; g.lineWidth = 7; g.beginPath(); g.ellipse(318, 66, 34, 20, 0, 0, 7); g.moveTo(286, 66); g.lineTo(262, 46); g.lineTo(262, 86); g.closePath(); g.stroke(); });
  out.redraw.push(t.redraw); plane(scene, 1.5, 0.5, t, [X, 0.75, Z + 0.492]); out.steam = [X + 0.4, 1.5, Z];
}

function walls(b) {
  const run = (x0, z0, x1, z1) => {
    const L = Math.hypot(x1 - x0, z1 - z0), a = Math.atan2(z1 - z0, x1 - x0), at = (s, o = 0) => [x0 + Math.cos(a) * s - Math.sin(a) * o, z0 + Math.sin(a) * s + Math.cos(a) * o];
    const [mx, mz] = at(L / 2); b.add(box(L, 1.02, 0.36, 0.04), '#c0a988', { p: [mx, 0.5, mz], r: [0, -a, 0] });
    for (let j = 0; j < 4; j++) for (let s = 0.12 + (j % 2) * 0.15; s < L - 0.1; s += rr(0.28, 0.42)) for (const o of [0.17, -0.17]) { const [x, z] = at(s, o); b.add(blob(rr(0.13, 0.18), 0, 0.14), ['#a29a8c', '#8e8880', '#b6aa96', '#9a8b76'][Math.floor(rnd() * 4)], { p: [x, 0.16 + j * 0.24, z], s: [1.15, 0.72, 0.55], r: [0, -a, 0] }, 'clay', 0.05); }
    for (const o of [1, -1]) for (let s = 0.12; s < L; s += 0.24) { const [ax, az] = at(s, 0.02 * o), [ex, ez] = at(s, 0.36 * o); b.add(sweep([[ax, 1.26, az], [ex, 1.05, ez]], 0.085, { n: 5, half: true, caps: false }), '#4b5a68', {}, 'clay', 0.03); b.add(cyl(0.08, 0.08, 0.03, 7), '#9fb0b8', { p: [ex, 1.07, ez], r: [Math.PI / 2, 0, a ? Math.PI / 2 : 0] }); }
    for (const o of [1, -1]) { const [x, z] = at(L / 2, 0.19 * o); b.add(box(L, 0.05, 0.42, 0.01), '#3d4a57', { p: [x, 1.12, z], r: a ? [0, -a, 0] : [o * 0.52, 0, 0] }); }
    const [r0, q0] = at(0), [r1, q1] = at(L); b.add(sweep([[r0, 1.3, q0], [r1, 1.3, q1]], 0.1, { n: 8, ry: 1.1 }), '#e9e6dc');
    solid(mx, mz, a ? 0.35 : L / 2, a ? L / 2 : 0.35);
  };
  run(-17.4, -13.2, 17.4, -13.2); run(-17.3, -12.8, -17.3, -1.0); run(17.3, -12.8, 17.3, -2.4);
}

function lights(b, scene, out, dark, verm) {
  out.lamps = [];
  const chorong = (x, y, z, s = 1) => { b.add(lathe([[0, 0.17], [0.1, 0.17], [0.155, 0.1], [0.165, 0]], 14), '#e0402a', { p: [x, y, z], s }, 'lamp'); b.add(lathe([[0.165, 0], [0.155, -0.1], [0.1, -0.17], [0, -0.17]], 14), '#2f62b8', { p: [x, y, z], s }, 'lamp'); for (const d of [0.185, -0.185]) b.add(cyl(0.105, 0.105, 0.04, 12), '#d9a13a', { p: [x, y + d * s, z], s }); b.add(cyl(0.022, 0.006, 0.18, 6), '#d9a13a', { p: [x, y - 0.29 * s, z], s }); };
  const string = (a, c, n, sag = 0.7) => { const pts = Array.from({ length: 25 }, (_, i) => { const t = i / 24; return [lerp(a[0], c[0], t), lerp(a[1], c[1], t) - sag * 4 * t * (1 - t), lerp(a[2], c[2], t)]; }); b.add(sweep(pts, 0.014, { n: 5 }), '#3a2c22'); for (let i = 1; i < n; i++) { const t = i / n; chorong(lerp(a[0], c[0], t), lerp(a[1], c[1], t) - sag * 4 * t * (1 - t) - 0.27, lerp(a[2], c[2], t)); } };
  const pole = (x, z, h = 3.5) => { b.add(cyl(0.065, 0.09, h, 10), dark, { p: [x, h / 2, z] }); b.add(cyl(0.16, 0.2, 0.22, 10), '#a9a294', { p: [x, 0.1, z] }, 'stone'); b.add(ball(0.1, 10, 8), verm, { p: [x, h + 0.04, z] }); solid(x, z, 0.16); };
  pole(-2.4, -4.3); pole(8.3, -4.7); pole(9.9, 4.6);
  string([-2.4, 3.45, -4.3], [8.3, 3.45, -4.7], 12); string([8.3, 3.45, -4.7], [9.9, 3.45, 4.6], 10);
  for (const x of [-9.4, -2.6]) chorong(x, 3.05, -4.95, 1.35);
  const spot = (x, z, r, s = 1, y = 0) => out.lampSpots.push({ x, z, r, s, y });
  for (let i = 0; i < 5; i++) spot(-1 + i * 2.2, -4.3, 2.4, 0.4); for (let i = 0; i < 4; i++) spot(8.7 + i * 0.35, -3 + i * 2.2, 2.3, 0.4);
  spot(-6, -4.2, 5, 0.75); spot(9.4, -5.2, 3.6, 0.8); spot(CART.x, CART.z + 1.4, 3, 1);
  // Street lamps with a tiled cap and a paper box.
  const lamp = (x, z, dir = 1) => { b.add(box(0.3, 0.26, 0.3, 0.05, 2), '#aaa395', { p: [x, 0.12, z] }, 'stone'); b.add(cyl(0.05, 0.075, 2.3, 10), dark, { p: [x, 1.3, z] }); b.add(sweep([[x, 2.25, z], [x + dir * 0.2, 2.5, z], [x + dir * 0.55, 2.52, z]], 0.035), dark); const lx = x + dir * 0.5; b.add(box(0.26, 0.36, 0.26, 0.02, 2), '#ffe3ae', { p: [lx, 2.14, z] }, 'lamp'); for (const i of [-1, 1]) for (const j of [-1, 1]) b.add(box(0.03, 0.4, 0.03, 0.005), dark, { p: [lx + i * 0.13, 2.14, z + j * 0.13] }); b.add(new T.ConeGeometry(0.29, 0.17, 4), '#3d4a57', { p: [lx, 2.41, z], r: [0, Math.PI / 4, 0] }); b.add(box(0.3, 0.035, 0.3, 0.01), dark, { p: [lx, 1.95, z] }); solid(x, z, 0.18); out.lamps.push([lx, 2.05, z]); spot(lx, z, 2.9, 1); };
  lamp(5.6, 6.9, -1); lamp(-8.6, 2.6, 1); lamp(5.3, -5.5, 1); lamp(-13.6, -2.2, 1); lamp(12.6, 6.0, -1);
  const tex = signTexture(128, 128, (g) => { const r = g.createRadialGradient(64, 64, 0, 64, 64, 64); r.addColorStop(0, 'rgba(255,190,110,1)'); r.addColorStop(0.35, 'rgba(255,160,80,.45)'); r.addColorStop(1, 'rgba(255,140,60,0)'); g.fillStyle = r; g.fillRect(0, 0, 128, 128); });
  out.pools = [];
  for (const s of out.lampSpots) { const m = new T.Mesh(new T.PlaneGeometry(s.r * 2, s.r * 2), new T.MeshBasicMaterial({ map: tex, transparent: true, depthWrite: false, blending: T.AdditiveBlending, opacity: 0, polygonOffset: true, polygonOffsetFactor: -4 })); m.rotation.x = -Math.PI / 2; m.position.set(s.x, 0.13, s.z); m.userData.k = s.s; m.renderOrder = 2; scene.add(m); out.pools.push(m); }
}

export const BENCH = { x: -4.5, z: 3.2 };
function props(b, scene, out, wood, dark, verm) {
  const { x: X, z: Z } = BENCH;
  for (let i = 0; i < 4; i++) b.add(box(1.9, 0.06, 0.12, 0.02, 2), '#a8713f', { p: [X, 0.45, Z - 0.17 + i * 0.135] }, 'clay', 0.04); for (let i = 0; i < 3; i++) b.add(box(1.9, 0.12, 0.05, 0.02, 2), '#a8713f', { p: [X, 0.63 + i * 0.16, Z - 0.29 - i * 0.03], r: [-0.18, 0, 0] }, 'clay', 0.04);
  for (const s of [-0.82, 0.82]) { b.add(box(0.09, 0.44, 0.5, 0.03, 2), '#3d4a57', { p: [X + s, 0.22, Z] }, 'metal'); b.add(box(0.08, 0.72, 0.07, 0.02), '#3d4a57', { p: [X + s, 0.72, Z - 0.33], r: [-0.18, 0, 0] }, 'metal'); } solid(X, Z - 0.15, 1.0, 0.2);
  // Notice board.
  const nx = -9.4, nz = -2.6; for (const s of [-0.75, 0.75]) b.add(cyl(0.06, 0.07, 1.75, 9), dark, { p: [nx + s, 0.88, nz] }); b.add(box(1.6, 0.95, 0.08, 0.03, 2), '#b98a55', { p: [nx, 1.18, nz + 0.02] }); b.add(box(1.72, 0.09, 0.12, 0.02), dark, { p: [nx, 0.7, nz + 0.02] });
  for (let i = -3; i <= 3; i++) for (const s of [1, -1]) b.add(sweep([[nx + i * 0.27, 1.98, nz], [nx + i * 0.27, 1.75, nz + s * 0.34]], 0.1, { n: 5, half: true, caps: false }), '#4b5a68'); b.add(sweep([[nx - 0.95, 1.99, nz], [nx + 0.95, 1.99, nz]], 0.08), '#e9e6dc'); solid(nx, nz, 0.85, 0.15);
  for (const [x, y, w, h, c, r] of [[-0.45, 1.28, 0.42, 0.5, '#f8f1de', 0.04], [0.05, 1.2, 0.36, 0.42, '#f3dca4', -0.06], [0.48, 1.3, 0.38, 0.5, '#f8f1de', 0.05]]) { b.add(box(w, h, 0.015, 0.003), c, { p: [nx + x, y, nz + 0.07], r: [0, 0, r] }); b.add(ball(0.022, 6, 5), verm, { p: [nx + x, y + h / 2 - 0.05, nz + 0.085] }); for (let k = 0; k < 4; k++) b.add(box(w * 0.65, 0.018, 0.004, 0.001), '#8c7a66', { p: [nx + x, y + 0.08 - k * 0.075, nz + 0.079], r: [0, 0, r] }); }
  // Stone lantern and stone cairn by the hall, a pair of guardian posts at the west gate.
  const lx = -0.9, lz = -5.9; for (const [r0, r1, h, y] of [[0.32, 0.38, 0.18, 0.09], [0.14, 0.17, 0.7, 0.5], [0.3, 0.2, 0.14, 0.9]]) b.add(cyl(r0, r1, h, 8), '#b9b2a4', { p: [lx, y, lz] }, 'stone'); b.add(cyl(0.2, 0.2, 0.36, 8), '#ffdca0', { p: [lx, 1.14, lz] }, 'lamp'); for (let i = 0; i < 4; i++) { const a = (i * Math.PI) / 2 + 0.785; b.add(box(0.12, 0.38, 0.12, 0.02), '#b9b2a4', { p: [lx + Math.cos(a) * 0.2, 1.14, lz + Math.sin(a) * 0.2], r: [0, -a, 0] }, 'stone'); } b.add(lathe([[0, 0.36], [0.12, 0.28], [0.42, 0.06], [0.44, 0], [0, 0]], 8), '#aaa395', { p: [lx, 1.33, lz] }, 'stone'); b.add(ball(0.09, 10, 8), '#aaa395', { p: [lx, 1.73, lz] }, 'stone'); solid(lx, lz, 0.4);
  const cx = -14.8, cz = 3.4; for (let j = 0; j < 7; j++) for (let i = 0; i < 9 - j; i++) { const a = rr(0, 6.28), r = (1 - j / 7) * 0.62 * Math.sqrt(rnd()); b.add(blob(rr(0.15, 0.22), 1, 0.2), ['#a29a8c', '#8e8880', '#b6aa96'][i % 3], { p: [cx + Math.cos(a) * r, 0.1 + j * 0.19, cz + Math.sin(a) * r], s: [1.1, 0.65, 1] }, 'clay', 0.05); } solid(cx, cz, 0.8);
  for (const [x, c, m] of [[-0.75, '#8a5c3a', 0], [0.75, '#7a4e33', 1]]) { const px = -16.2, pz = 1.2 + x * 1.9; b.add(cyl(0.2, 0.23, 1.9, 12), c, { p: [px, 0.95, pz] }); b.add(lathe([[0, 0.3], [0.17, 0.27], [0.3, 0.06], [0.3, 0], [0, 0]], 14), m ? '#3b2d28' : '#2f2a2a', { p: [px, 1.88, pz] }); for (const s of [-1, 1]) { b.add(ball(0.06, 10, 8), '#f6efdc', { p: [px + 0.18, 1.6, pz + s * 0.085] }); b.add(ball(0.03, 8, 6), '#1d1718', { p: [px + 0.235, 1.6, pz + s * 0.085] }); b.add(cap(0.022, 0.1), '#2a201c', { p: [px + 0.21, 1.71, pz + s * 0.085], r: [Math.PI / 2 + s * 0.3, 0, 0] }); } b.add(blob(0.075, 1, 0.1), c, { p: [px + 0.23, 1.47, pz], s: [1, 1.3, 0.8] }); b.add(box(0.05, 0.09, 0.2, 0.02, 2), '#f6efdc', { p: [px + 0.21, 1.31, pz] }); b.add(box(0.02, 0.09, 0.008, 0.002), '#3a2620', { p: [px + 0.237, 1.31, pz] }); solid(px, pz, 0.3); }
  // Cat asleep on the hall step.
  const cat = [-7.6, 0.62, -5.35]; b.add(blob(0.2, 2, 0.05), '#e8a050', { p: [cat[0], cat[1] + 0.12, cat[2]], s: [1.35, 0.75, 1] }); b.add(ball(0.115, 14, 10), '#e8a050', { p: [cat[0] + 0.2, cat[1] + 0.12, cat[2] + 0.13] }); for (const s of [-1, 1]) { b.add(new T.ConeGeometry(0.04, 0.07, 4), '#d98c3a', { p: [cat[0] + 0.2 + s * 0.06, cat[1] + 0.24, cat[2] + 0.12] }); b.add(box(0.035, 0.007, 0.01, 0.002), '#5a3318', { p: [cat[0] + 0.2 + s * 0.045, cat[1] + 0.13, cat[2] + 0.242] }); } b.add(ball(0.05, 10, 8), '#fbf3e2', { p: [cat[0] + 0.2, cat[1] + 0.09, cat[2] + 0.21], s: [1.1, 0.75, 0.8] }); b.add(sweep([[cat[0] - 0.24, cat[1] + 0.06, cat[2] + 0.05], [cat[0] - 0.15, cat[1] + 0.05, cat[2] + 0.23], [cat[0] + 0.05, cat[1] + 0.045, cat[2] + 0.27]], 0.04), '#d98c3a');
  // Snowman, revealed as snow settles.
  const sm = new T.Group(), s = new Builder(); sm.position.set(6.6, 0, 4.9);
  s.add(blob(0.42, 2, 0.05), '#f4f7fb', { p: [0, 0.36, 0], s: [1, 0.92, 1] }); s.add(blob(0.3, 2, 0.05), '#f4f7fb', { p: [0, 0.92, 0] }); for (const q of [-1, 1]) { s.add(ball(0.032, 8, 6), '#231d1d', { p: [q * 0.1, 0.98, 0.27] }); s.add(sweep([[q * 0.38, 0.5, 0], [q * 0.6, 0.68, 0.05], [q * 0.74, 0.8, 0.02]], 0.022), '#6b4a30'); } s.add(new T.ConeGeometry(0.035, 0.22, 8), '#e0762c', { p: [0, 0.91, 0.38], r: [Math.PI / 2, 0, 0] }); s.add(new T.TorusGeometry(0.23, 0.06, 8, 22), '#2f7d6b', { p: [0, 0.7, 0], r: [Math.PI / 2, 0, 0] }); s.add(lathe([[0, 0.2], [0.17, 0.2], [0.18, 0.02], [0.3, 0.02], [0.3, 0], [0, 0]], 18), '#2a2628', { p: [0.02, 1.15, 0], r: [0, 0, -0.1] }); s.build({ clay: clay({ vertexColors: true }, { snow: 0.3 }) }, sm); scene.add(sm); out.snowman = sm;
}

function trees(b, scene, out) {
  const inst = [];
  const puff = (x, y, z, r, cols, n, flat = 1, size = 1) => { b.add(blob(r * 0.86, 1, 0.2), cols[0], { p: [x, y, z], s: [1, flat, 1] }, 'clay', 0.03); for (let i = 0; i < n; i++) { const u = rnd() * 2 - 1, a = rnd() * 6.283, q = Math.sqrt(1 - u * u), v = new T.Vector3(Math.cos(a) * q, u, Math.sin(a) * q); if (v.y < -0.75) continue; const k = r * rr(0.8, 1.06); inst.push([x + v.x * k, y + v.y * k * flat, z + v.z * k, v, cols[1 + Math.floor(rnd() * (cols.length - 1))], size * rr(0.8, 1.25)]); } };
  const trunk = (pts, r, c = '#6b4a34') => b.add(sweep(pts, (t) => r * (1 - 0.62 * t) * (1 + 0.35 * Math.max(0, 0.12 - t) * 8), { n: 9 }), c);
  const ginkgo = (x, z, s) => { trunk([[x, -0.1, z], [x + 0.05 * s, 1 * s, z], [x - 0.03, 2.2 * s, z + 0.05], [x, 3.6 * s, z]], 0.2 * s, '#7d6a55'); solid(x, z, 0.32 * s); const C = ['#c9921f', '#f0bd35', '#f7cf52', '#e2a427', '#d8b63a']; for (const [dx, y, dz, r] of [[0, 2.3, 0, 1.15], [-0.75, 2.0, 0.2, 0.75], [0.8, 2.1, -0.1, 0.8], [0.1, 1.95, 0.75, 0.75], [0, 3.2, 0, 0.9], [-0.4, 2.8, 0.45, 0.65], [0.05, 4.0, 0, 0.55]]) puff(x + dx * s, y * s, z + dz * s, r * s, C, Math.round(330 * r * r * s)); };
  const maple = (x, z, s) => { trunk([[x, -0.1, z], [x + 0.12, 0.8 * s, z], [x - 0.05, 1.7 * s, z]], 0.17 * s, '#5b4336'); solid(x, z, 0.28 * s); const C = ['#9c2f22', '#c8412f', '#d9572f', '#b5332c', '#e2743a']; for (const [dx, y, dz, r] of [[0, 2.1, 0, 0.95], [-0.8, 1.75, 0.1, 0.65], [0.8, 1.8, 0.1, 0.7], [0, 1.7, 0.7, 0.65], [0.1, 2.75, -0.1, 0.65]]) { puff(x + dx * s, y * s, z + dz * s, r * s, C, Math.round(330 * r * r * s), 0.75); trunk([[x, 1.1 * s, z], [x + dx * s * 0.7, y * s * 0.95, z + dz * s * 0.7]], 0.07 * s, '#5b4336'); } };
  const pine = (x, z, s, lean = 0.5) => { const P = [[x, -0.1, z], [x + lean * 0.5, 0.9 * s, z + 0.05], [x + lean * 0.2, 1.9 * s, z - 0.05], [x + lean, 2.9 * s, z], [x + lean * 0.9, 3.9 * s, z]]; trunk(P, 0.2 * s, '#a0563a'); solid(x, z, 0.3 * s); const C = ['#2f5b41', '#3c7350', '#4a8257', '#33664b', '#5a8e58']; for (const [dx, y, dz, r] of [[lean * 0.9, 4.0, 0, 0.95], [lean + 0.95, 3.25, 0.15, 0.8], [lean - 1.0, 3.1, 0.1, 0.8], [-0.75, 2.2, 0.3, 0.65], [lean * 0.4 + 0.95, 2.1, -0.1, 0.6], [lean, 3.3, 0.7, 0.6]]) { puff(x + dx * s, y * s, z + dz * s, r * s, C, Math.round(260 * r * r * s), 0.4, 0.85); trunk([[x + lean * 0.5, (y - 0.7) * s, z], [x + dx * s * 0.8, (y - 0.15) * s, z + dz * s * 0.8]], 0.06 * s, '#8a4a34'); } };
  pine(-15.4, -10.8, 1.25, 0.5); pine(-12.2, -11.4, 1.0, -0.4); pine(4.2, -11.6, 1.2, 0.5); pine(15.9, -11, 1.1, -0.5); pine(-15.8, 12.6, 0.85, 0.4);
  ginkgo(1.6, -11.2, 1.05); ginkgo(15.7, -5.0, 1.15); ginkgo(-14.4, -5.6, 1.15); maple(6.2, -11.4, 1.15); maple(14.9, 1.0, 1.05); maple(-10.6, 5.4, 0.95); maple(10.8, 13, 0.6);
  // Persimmon: bare enough to show the fruit.
  { const x = -12.6, z = 0.2, C = ['#8a7a3a', '#c88a35', '#a8a04a', '#d9a13a']; solid(x, z, 0.3); trunk([[x, -0.1, z], [x + 0.1, 0.9, z], [x - 0.05, 1.8, z], [x + 0.1, 2.9, z]], 0.17, '#5a4638'); const tips = [[-1.3, 2.5, 0.2], [1.35, 2.6, 0.1], [-0.6, 3.3, 0.4], [0.75, 3.4, 0.3], [0.1, 2.5, 1.1], [0.1, 3.7, -0.1], [-0.8, 2.1, 0.9], [0.9, 2.1, 0.8]]; for (const [dx, y, dz] of tips) { trunk([[x, 1.4, z], [x + dx * 0.5, y - 0.45, z + dz * 0.5], [x + dx, y, z + dz]], 0.075, '#5a4638'); for (let i = 0; i < 4; i++) { const fx = x + dx * rr(0.6, 1.05) + rr(-0.2, 0.2), fz = z + dz * rr(0.6, 1.05) + rr(-0.2, 0.2), fy = y - rr(0.1, 0.45); b.add(ball(0.115, 12, 9), '#ee7a22', { p: [fx, fy, fz], s: [1, 0.86, 1] }, 'gloss', 0.03); b.add(cyl(0.05, 0.05, 0.02, 5), '#5d6b32', { p: [fx, fy + 0.1, fz] }); } for (let i = 0; i < 34; i++) { const v = new T.Vector3(rr(-1, 1), rr(-0.4, 1), rr(-1, 1)).normalize(); inst.push([x + dx + v.x * 0.45, y + v.y * 0.35, z + dz + v.z * 0.45, v, C[i % 4], 1.25]); } } }
  // Shrubs along the wall and round the hall.
  for (const [x, z, r] of [[-11.2, -6.4, 0.5], [-11.4, -8.6, 0.6], [7.2, -12.3, 0.55], [12.4, -12.3, 0.6], [-16.4, -3.2, 0.5], [16.4, -8, 0.55], [2.6, -8.4, 0.42], [3.4, -8.8, 0.55], [14.4, -5.9, 0.4], [-9, 12.9, 0.5], [6, 13, 0.4], [16.6, 6.2, 0.5]]) { puff(x, r * 0.55, z, r, ['#5d7a40', '#6f8d48', '#86994c', '#5f8045'], 90, 0.8, 0.8); solid(x, z, r * 0.8); }
  const g = new T.BufferGeometry(), k = 0.115; g.setAttribute('position', new T.Float32BufferAttribute([0, -k, 0, k * 0.72, 0, 0.022, 0, k, 0, -k * 0.72, 0, 0.022], 3)); g.setAttribute('normal', new T.Float32BufferAttribute([0, 0, 1, 0.4, 0, 0.9, 0, 0, 1, -0.4, 0, 0.9], 3)); g.setIndex([0, 1, 2, 0, 2, 3]);
  const m = new T.InstancedMesh(g, clay({ side: T.DoubleSide, roughness: 0.75 }, { sway: 0.05 }), inst.length), o = new T.Object3D(), z = new T.Vector3(0, 0, 1), q2 = new T.Quaternion(), c = new T.Color();
  inst.forEach(([x, y, zz, v, col, s], i) => { o.position.set(x, y, zz); o.quaternion.setFromUnitVectors(z, v.clone().add(new T.Vector3(rr(-0.45, 0.45), rr(-0.1, 0.6), rr(-0.45, 0.45))).normalize()); q2.setFromAxisAngle(z, rr(0, 6.28)); o.quaternion.multiply(q2); o.scale.setScalar(s); o.updateMatrix(); m.setMatrixAt(i, o.matrix); m.setColorAt(i, c.set(col).offsetHSL(rr(-0.01, 0.01), 0, rr(-0.04, 0.04))); });
  m.castShadow = true; m.receiveShadow = true; m.frustumCulled = false; scene.add(m); out.leaves = inst.length;
}

function grass(scene, out) {
  const free = (x, z, m) => { if (Math.hypot(x - PLAZA.x, z - PLAZA.z) < PLAZA.r + 0.15 || pathD(x, z) < 0.75 * m || Math.abs(z - riverZ(x)) < 2.25 || onDeck(x, z)) return false; if (Math.abs(x + 6) < 5.0 && z < -4.6 && z > -11.6) return false; return !solids.some((s) => (s.r ? Math.hypot(x - s.x, z - s.z) < s.r * 0.7 : Math.abs(x - s.x) < s.hx && Math.abs(z - s.z) < s.hz)); };
  const place1 = (geo, mat, n, cols, sc, m = 1, clump = 0) => {
    const im = new T.InstancedMesh(geo, mat, n), o = new T.Object3D(), c = new T.Color(); let k = 0, cx = 0, cz = 0;
    for (let i = 0; i < n * 6 && k < n; i++) { if (clump && (k % clump === 0)) { cx = rr(-17, 17); cz = rr(-13, 13); } const x = clump ? cx + rr(-0.8, 0.8) : rr(-17.8, 17.8), z = clump ? cz + rr(-0.6, 0.6) : rr(-13.8, 13.8); if (Math.abs(x) > 17.85 || Math.abs(z) > 13.85 || !free(x, z, m)) { if (clump && k % clump === 0) k = k; continue; } o.position.set(x, groundY(x, z) - 0.01, z); o.rotation.set(rr(-0.15, 0.15), rr(0, 6.28), rr(-0.15, 0.15)); o.scale.setScalar(rr(...sc)); o.updateMatrix(); im.setMatrixAt(k, o.matrix); im.setColorAt(k, c.set(cols[Math.floor(rnd() * cols.length)]).offsetHSL(0, 0, rr(-0.03, 0.03))); k++; }
    im.count = k; im.receiveShadow = true; im.frustumCulled = false; scene.add(im); return im;
  };
  // A tuft is five bent blades.
  const p = [], n = []; for (let i = 0; i < 5; i++) { const a = (i / 5) * 6.283 + 0.4, d = [Math.cos(a), Math.sin(a)], s = [-d[1] * 0.018, d[0] * 0.018], h = 0.14 + 0.05 * (i % 3); const A = [d[0] * 0.02 - s[0], 0, d[1] * 0.02 - s[1]], B = [d[0] * 0.02 + s[0], 0, d[1] * 0.02 + s[1]], Cc = [d[0] * 0.05 + s[0] * 0.7, h * 0.6, d[1] * 0.05 + s[1] * 0.7], D = [d[0] * 0.05 - s[0] * 0.7, h * 0.6, d[1] * 0.05 - s[1] * 0.7], E = [d[0] * 0.11, h, d[1] * 0.11]; p.push(...A, ...B, ...Cc, ...A, ...Cc, ...D, ...D, ...Cc, ...E); for (let k = 0; k < 9; k++) n.push(d[0] * 0.25, 0.95, d[1] * 0.25); }
  const tuft = new T.BufferGeometry(); tuft.setAttribute('position', new T.Float32BufferAttribute(p, 3)); tuft.setAttribute('normal', new T.Float32BufferAttribute(n, 3));
  out.grass = place1(tuft, clay({ side: T.DoubleSide }, { sway: 0.35, bury: 0.62 }), 9000, ['#a4ad6b', '#b9b375', '#8fa166', '#cbbd80', '#a9b070'], [0.7, 1.35]);
  // Cosmos flowers in drifts.
  const f = new Builder(), h = new T.Group(); f.add(cyl(0.008, 0.01, 0.4, 5), '#6f8d48', { p: [0, 0.2, 0] }); for (let i = 0; i < 6; i++) { const a = (i / 6) * 6.283; f.add(ball(0.05, 5, 3), '#ffffff', { p: [Math.cos(a) * 0.055, 0.41, Math.sin(a) * 0.055], s: [1, 0.25, 0.75], r: [0, -a, 0] }); } f.add(ball(0.027, 5, 3), '#f0b32e', { p: [0, 0.425, 0] });
  f.build({ clay: null }, h); place1(h.children[0].geometry, clay({ vertexColors: true }, { sway: 0.22, bury: 0.5 }), 620, ['#e58aa8', '#f3c3d2', '#ffffff', '#d85f8c'], [0.75, 1.2], 1.3, 14);
  // Fallen leaves.
  const l = new T.CircleGeometry(0.06, 5); l.rotateX(-Math.PI / 2); l.translate(0, 0.045, 0);
  const lm = new T.InstancedMesh(l, clay({ side: T.DoubleSide }, { bury: 1 }), 900), o = new T.Object3D(), c = new T.Color(); let k = 0;
  for (const [x, z, s, cols] of [[1.6, -10.4, 1.7, 0], [15.4, -4.6, 1.9, 0], [-14.2, -5, 2, 0], [6.2, -10.6, 1.7, 1], [14.7, 1.4, 2, 1], [-10.6, 5.4, 1.8, 1], [2, -1, 5, 2]]) for (let i = 0; i < 128 && k < 900; i++) { const a = rr(0, 6.28), r = s * Math.sqrt(rnd()) * 1.2, px = x + Math.cos(a) * r, pz = z + Math.sin(a) * r; if (Math.abs(pz - riverZ(px)) < 2.3 || Math.abs(px) > 17.8 || Math.hypot(px - PLAZA.x, pz - PLAZA.z) < 1.9) continue; o.position.set(px, walkY(px, pz) + 0.012, pz); o.rotation.set(rr(-0.2, 0.2), rr(0, 6), rr(-0.2, 0.2)); o.scale.setScalar(rr(0.7, 1.4)); o.updateMatrix(); lm.setMatrixAt(k, o.matrix); lm.setColorAt(k++, c.set([['#f0bd35', '#e2a427'], ['#c8412f', '#d9572f'], ['#e2a427', '#c8412f', '#f0bd35']][cols][i % 2])); }
  lm.count = k; lm.receiveShadow = true; lm.frustumCulled = false; scene.add(lm); out.fallen = lm;
}
