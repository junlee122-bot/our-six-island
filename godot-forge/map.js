// The island: one map without loading doors. x runs east, z runs south, metres.
// Everything that decides where you can walk lives here as plain data.
import { clamp, lerp, smooth } from './kit.js';
export const HX = 96, HZ = 76, CELL = 0.5;

export const RIVER = [[-8, -41, 5.6], [-13, -31, 4.6], [-19, -20, 3.6], [-22, -7, 2.6], [-20, 6, 2.0], [-11, 15, 1.6], [4, 19, 1.3], [17, 24, 0.9], [25, 33, 0.5], [29, 45, 0.1], [31, 62, -0.1], [33, 78, -0.1]];
export const POOL = { x: -8, z: -43, r: 5.2, y: 5.7 }, LAKE = { x: 57, z: -31, r: 10.5, y: 3.0 };
/** Roads: points, half width, surface. */
export const ROADS = [
  { id: 'market', w: 2.7, kind: 'stone', p: [[9, 0], [22, 0.3], [36, -0.2], [49, 0]] },
  { id: 'farm', w: 1.5, kind: 'dirt', p: [[-9, -2], [-16, -5], [-28, -5.5], [-40, 1.5], [-55, 3], [-70, 1]] },
  { id: 'hillside', w: 1.3, kind: 'stone', p: [[-3, -19], [-8, -25], [-16.5, -26.5], [-28, -27], [-39, -31], [-50, -30], [-61, -33]] },
  { id: 'terrace', w: 1.1, kind: 'stone', p: [[-39, -31], [-45, -39], [-55, -43], [-64, -42]] },
  { id: 'foothill', w: 1.4, kind: 'dirt', p: [[4, -19], [9, -25], [18, -30], [29, -31], [38, -37]] },
  { id: 'hallwalk', w: 1.6, kind: 'stone', p: [[8, -4], [8.5, -12], [6, -19], [-3, -19.5], [-8.5, -13], [-8, -4]] },
  { id: 'lake', w: 1.2, kind: 'dirt', p: [[29, -31], [38, -26], [45, -26], [47, -29]] },
  { id: 'museum', w: 1.3, kind: 'dirt', p: [[49, 0], [50.4, -7], [56, -10], [58.5, -19]] },
  { id: 'harbor', w: 1.7, kind: 'stone', p: [[38.5, 0], [39.5, 12], [43, 24], [48, 35], [48, 41]] },
  { id: 'quay', w: 2.2, kind: 'stone', p: [[40, 41.5], [52, 41.5], [66, 40.5]] },
  { id: 'cape', w: 1.2, kind: 'dirt', p: [[66, 40.5], [74, 43], [81, 48]] },
  { id: 'south', w: 1.5, kind: 'stone', p: [[1, 9], [2, 14], [3, 24], [0, 34], [2, 44]] },
  { id: 'camp', w: 1.1, kind: 'dirt', p: [[0, 34], [-12, 31], [-25, 32], [-38, 33], [-48, 28]] },
  { id: 'ranch', w: 1.3, kind: 'dirt', p: [[-40, 1.5], [-43, 16], [-48, 28], [-58, 33]] },
  { id: 'coast', w: 1.0, kind: 'dirt', p: [[2, 44], [14, 41], [22, 38], [31.5, 36], [40, 41.5]] },
  { id: 'eastwood', w: 1.0, kind: 'dirt', p: [[56, -10], [64, -10], [72, -6], [74, 8], [66, 22], [56, 30]] },
  { id: 'falls', w: 1.0, kind: 'dirt', p: [[-8, -25], [-3, -33], [-1.5, -39]] },
];
export const PLAZA = { x: 0, z: 0, r: 9.6 };
/** Decks and bridges: a straight walk with an optional arch. */
export const SPANS = [
  { id: 'west', kind: 'arch', a: [-16.2, -5.1], b: [-28, -5.4], w: 1.35, y0: 3.3, y1: 3.3, up: 1.0 },
  { id: 'north', kind: 'arch', a: [-11.2, -26.0], b: [-21.0, -26.8], w: 1.2, y0: 5.3, y1: 5.3, up: 0.8 },
  { id: 'south', kind: 'arch', a: [2.2, 14.6], b: [3.0, 23.8], w: 1.45, y0: 2.6, y1: 2.6, up: 1.0 },
  { id: 'coast', kind: 'arch', a: [22.4, 38.0], b: [32.6, 36.2], w: 1.15, y0: 1.9, y1: 1.9, up: 0.7 },
  { id: 'pier', kind: 'deck', a: [52, 42], b: [52, 60], w: 1.5, y0: 1.15, y1: 1.15 },
  { id: 'pier2', kind: 'deck', a: [62, 41], b: [62, 54], w: 1.1, y0: 1.15, y1: 1.15 },
  { id: 'lakedock', kind: 'deck', a: [46.4, -29], b: [54.5, -30.4], w: 0.95, y0: 3.45, y1: 3.45 },
  { id: 'fishdeck', kind: 'deck', a: [-7, 11.4], b: [-8.6, 14.6], w: 1.2, y0: 2.25, y1: 2.0 },
];

/** Buildings: where, which way the front looks (0 = south), footprint, flat ground height. */
const FRIENDS = ['도원', '강재', '민서', '승준', '민재', '재민', '호현', '유찬'];
export const PLACES = [
  ['hall', '범마을 회관', 0, -14.4, 0, 9.6, 6.2, 3.2], ['casino', '별빛 카지노', 14.6, -10.6, -0.72, 7.2, 5.6, 3.2], ['salon', '보송 미용실', -14.2, -10.2, 0.8, 5.2, 4.4, 3.2],
  ['realty', '범마을 부동산', -13.6, 5.2, 1.9, 4.6, 4.0, 3.0], ['furniture', '나무결 가구점', 12.4, 11.2, -2.4, 5.6, 4.4, 3.0],
  ['general', '등불 잡화점', 20.0, -6.6, 0, 5.8, 4.2, 3.0], ['bakery', '느긋한 빵집', 27.4, -6.5, 0, 5.4, 4.0, 3.0], ['news', '범마을 신문사', 34.0, -6.4, 0, 4.4, 3.8, 3.0], ['bank', '범마을 은행', 41.2, -6.9, 0, 6.2, 4.8, 3.0],
  ['coop', '범마을 농협', 20.4, 7.0, Math.PI, 5.8, 4.4, 3.0], ['post', '우체국', 27.4, 6.8, Math.PI, 4.6, 3.8, 3.0], ['police', '파출소', 33.4, 6.7, Math.PI, 4.0, 3.6, 3.0], ['stock', '범마을 증권', 45.6, 7.2, Math.PI, 5.4, 4.4, 3.0],
  ['museum', '마을 박물관', 55.4, 0.6, -Math.PI / 2, 8.4, 5.8, 3.4],
  ['smithy', '오른의 대장간', 13.4, -34.6, 0.5, 5.6, 4.6, 7.0], ['clinic', '메르시 의원', 23.6, -37.0, 0, 5.4, 4.2, 7.0], ['mine', '광산', 42.5, -42.5, -0.6, 4.2, 3.0, 8.2],
  ['library', '언덕 도서관', -37.0, -37.6, 0.15, 7.0, 5.0, 7.6], ['nhA', '주민 집', -50.4, -35.4, 0, 4.6, 3.8, 8.4], ['nhB', '주민 집', -58.0, -37.6, 0.1, 4.4, 3.8, 8.8], ['nhC', '주민 집', -51.2, -48.6, 0.2, 4.6, 3.8, 11.2], ['nhD', '주민 집', -60.6, -48.2, 0, 4.4, 3.8, 11.4], ['nhE', '주민 집', -30.4, -32.4, 0, 4.4, 3.8, 6.6],
  ['fishmarket', '범마을 어시장', 43.0, 34.6, 0.1, 6.4, 4.4, 1.9], ['guild', '낚시조합', 54.6, 34.8, 0, 5.4, 4.2, 1.9], ['tavern', '허풍 주점', 63.4, 33.8, -0.12, 6.2, 5.0, 2.0], ['lighthouse', '등대', 84.0, 50.6, -0.7, 5.0, 5.0, 5.2],
  ['barn', '닐라 목장', -56.5, 26.0, 0.35, 7.2, 5.4, 2.8], ['orchardShop', '강물 과수원', -34.4, 27.6, 0.2, 4.6, 3.8, 2.6], ['greenhouse', '마을 온실', -29.6, 10.6, 0.1, 5.6, 4.0, 2.8],
  ...[-33.5, -44.5, -55.5, -66.5].flatMap((x, i) => [[`home${i}`, `${FRIENDS[i]}네 집`, x, -9.6 - (i === 0 ? 0.8 : 0), 0, 4.8, 4.0, 2.9], [`home${i + 4}`, `${FRIENDS[i + 4]}네 집`, [-36.5, -50, -58.5, -67][i], 17.0, Math.PI, 4.8, 4.0, 2.8]]),
].map(([id, name, x, z, r, w, d, y]) => ({ id, name, x, z, r, w, d, y }));
/** Fields: centre, columns, rows (1 m plots). */
export const FIELDS = PLACES.filter((p) => p.id.startsWith('home')).map((p) => { const s = p.r ? -1 : 1; return { home: +p.id.slice(4), x: p.x + (s > 0 ? 1.0 : -1.0), z: p.z + s * 5.2, c: 5, r: 3, y: p.y }; });

const segD = (x, z, a, b) => { const dx = b[0] - a[0], dz = b[1] - a[1], t = clamp(((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz || 1)); return [Math.hypot(x - a[0] - dx * t, z - a[1] - dz * t), t]; };
export const n2 = (x, z) => Math.sin(x * 1.1 + Math.sin(z * 0.9) * 1.3) * 0.5 + Math.sin(z * 1.7 + x * 0.6 + 2) * 0.3 + Math.sin(x * 3.3 + z * 2.9) * 0.2;
/** Smooth curve through points, resampled about every metre. */
export function curve(p, step = 1) {
  const o = []; for (let i = 0; i < p.length - 1; i++) { const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], d = p[Math.min(p.length - 1, i + 2)], n = Math.max(1, Math.ceil(Math.hypot(c[0] - b[0], c[1] - b[1]) / step)); for (let k = 0; k < n; k++) { const t = k / n; o.push(b.map((_, q) => 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t ** 3))); } }
  o.push(p.at(-1)); return o;
}
const RV = curve(RIVER, 1.2); for (const r of ROADS) r.c = curve(r.p, 1.2);
const near = (c, x, z) => { let m = 1e9, k = 0, u = 0; for (let i = 0; i < c.length - 1; i++) { if (Math.abs(c[i][0] - x) > m + 3 || Math.abs(c[i][1] - z) > m + 3) continue; const [d, t] = segD(x, z, c[i], c[i + 1]); if (d < m) { m = d; k = i; u = t; } } return [m, k, u]; };
export function river(x, z) { const [d, k, u] = near(RV, x, z); const y = lerp(RV[k][2], RV[Math.min(k + 1, RV.length - 1)][2], u), s = (k + u) / (RV.length - 1); return { d, y, w: 2.5 + 0.5 * Math.sin(s * 19) + 2.2 * smooth(0.86, 1, s), s }; }
export const riverCurve = RV;
export function road(x, z) { let best = { d: 1e9 }; for (const r of ROADS) { const [d] = near(r.c, x, z); if (d - r.w < best.d) best = { d: d - r.w, r }; } return best; }
/** Metres inside the coast (negative at sea). */
export function shore(x, z) {
  const a = Math.atan2(z / 62, x / 83), k = Math.hypot(x / 83, z / 60), w = 0.035 * Math.sin(a * 5 + 1) + 0.03 * Math.sin(a * 9 + 2.5) + 0.018 * Math.sin(a * 17);
  let s = (1 + w - k) * 62; const cape = 10.5 - Math.hypot((x - 83) * 0.9, z - 50), neck = 5.2 - segD(x, z, [62, 38], [84, 50])[0]; s = Math.max(s, cape, neck, 21 - Math.hypot((x + 58) * 0.9, z + 42), 19 - Math.hypot(x - 57, z + 31));
  const bay = Math.hypot((x - 54) / 1.7, z - 57) - 14; return Math.min(s, bay + (z < 43 ? 9 : 0) * 0 + Math.max(0, 43.6 - z) * 3); // a round harbour bay
}
const bump = (x, z, cx, cz, rx, rz) => Math.exp(-(((x - cx) / rx) ** 2) - ((z - cz) / rz) ** 2);
export const beach = (x, z) => smooth(30, 40, z) * smooth(40, 30, x) * smooth(-60, -44, x);
/** Ground before roads, houses and water are cut in. */
function base(x, z) {
  const s = shore(x, z), sand = beach(x, z);
  let h = 2.7 + 0.35 * n2(x * 0.09, z * 0.09);
  h = lerp(h, 1.6, smooth(26, 40, z)); // the south lies lower
  h += 4.6 * smooth(-22, -31, z) * smooth(70, 45, Math.abs(x)); // foothill shelf
  h += 3.8 * bump(x, z, -56, -48, 17, 12) + 1.2 * bump(x, z, -52, -34, 18, 8);
  const ridge = 25 * bump(x, z, 8, -66, 26, 13) + 17 * bump(x, z, 38, -64, 17, 13) + 15 * bump(x, z, -26, -64, 16, 11) + 7 * bump(x, z, -10, -53, 8, 7);
  h += ridge * (1 + 0.13 * n2(x * 0.23, z * 0.23));
  h -= 4.2 * smooth(17, 11, Math.hypot(x - LAKE.x, z - LAKE.z)) * smooth(-10, -24, z);
  h += 2.4 * bump(x, z, 83, 51, 9, 9);
  const sea = -4.2; h = lerp(sea, h, sand > 0.02 ? lerp(smooth(-2, 4, s), smooth(-7, 13, s), sand) : smooth(-1.6, 3.2, s)); return h;
}
const PADS = PLACES.map((p) => ({ ...p, c: Math.cos(p.r), s: Math.sin(p.r) }));
const boxD = (p, x, z, m = 0) => { const dx = x - p.x, dz = z - p.z, u = dx * p.c - dz * p.s, v = dx * p.s + dz * p.c; return Math.hypot(Math.max(0, Math.abs(u) - p.w / 2 - m), Math.max(0, Math.abs(v) - p.d / 2 - m)); };
export const padOf = (x, z, m = 0) => PADS.find((p) => boxD(p, x, z, m) <= 0);
/** Road heights: each road's own profile, taken from the smoothed land under it. */
for (const r of ROADS) { r.h = r.c.map(([x, z]) => { let s = 0, n = 0; for (let i = -3; i <= 3; i++) for (let j = -3; j <= 3; j++) { s += base(x + i * 1.6, z + j * 1.6); n++; } return Math.max(1.0, s / n); }); for (let k = 0; k < 6; k++) r.h = r.h.map((v, i) => (r.h[Math.max(0, i - 1)] + v * 2 + r.h[Math.min(r.h.length - 1, i + 1)]) / 4); }
for (const s of SPANS) if (s.kind === 'arch') for (const e of ['a', 'b']) { let y = 0, w = 0; for (const r of ROADS) r.c.forEach(([x, z], i) => { const d = Math.hypot(x - s[e][0], z - s[e][1]); if (d < 3) { y += r.h[i] / (d + 0.2); w += 1 / (d + 0.2); } }); if (w) s[e === 'a' ? 'y0' : 'y1'] = Math.max(y / w, river((s.a[0] + s.b[0]) / 2, (s.a[1] + s.b[1]) / 2).y + 0.75); }
export function ground(x, z) {
  let h = base(x, z);
  const pd = Math.hypot(x - PLAZA.x, z - PLAZA.z); h = lerp(3.0, h, smooth(PLAZA.r + 0.5, PLAZA.r + 7, pd));
  let w = 0, y = 0, m = 0; for (const r of ROADS) { const [d, k, u] = near(r.c, x, z), t = smooth(r.w + 3.4, r.w + 0.2, d); if (t > 0) { const v = lerp(r.h[k], r.h[Math.min(k + 1, r.h.length - 1)], u); w += t; y += v * t; m = Math.max(m, t); } }
  if (w) h = lerp(h, y / w, m * smooth(PLAZA.r - 1, PLAZA.r + 3, pd));
  w = y = m = 0; for (const p of PADS) { const t = smooth(3.6, 0.5, boxD(p, x, z)); if (t > 0) { w += t; y += p.y * t; m = Math.max(m, t); } } if (w) h = lerp(h, y / w, m);
  for (const f of FIELDS) { const t = smooth(2.2, 0.2, Math.max(Math.abs(x - f.x) - f.c / 2, Math.abs(z - f.z) - f.r / 2)); h = lerp(h, f.y, t); }
  const rv = river(x, z); if (rv.s < 0.995 || z > 50) h = Math.min(h, lerp(rv.y - 1.15, Math.max(h, rv.y + 0.35), smooth(rv.w - 0.8, rv.w + 0.9, rv.d)));
  h = Math.min(h, lerp(POOL.y - 1.6, 99, smooth(POOL.r - 1.6, POOL.r + 0.8, Math.hypot(x - POOL.x, z - POOL.z))) );
  const ld = Math.hypot(x - LAKE.x, (z - LAKE.z) * 1.12) + 0.8 * Math.sin(Math.atan2(z - LAKE.z, x - LAKE.x) * 3); h = lerp(Math.min(h, LAKE.y - 1.5), h, smooth(LAKE.r - 2.6, LAKE.r + 0.6, ld)); if (ld < LAKE.r + 3) h = Math.max(h, lerp(-9, LAKE.y + 0.3, smooth(LAKE.r - 0.4, LAKE.r + 0.8, ld)));
  return h;
}
/** Where feet go on bridges and decks (or null). */
export function span(x, z) { for (const s of SPANS) { const dx = s.b[0] - s.a[0], dz = s.b[1] - s.a[1], L = Math.hypot(dx, dz), t = ((x - s.a[0]) * dx + (z - s.a[1]) * dz) / (L * L), o = Math.abs((x - s.a[0]) * dz - (z - s.a[1]) * dx) / L; if (t >= -0.02 && t <= 1.02 && o <= s.w) return { s, t, o, y: lerp(s.y0, s.y1, clamp(t)) + (s.up ?? 0) * 4 * clamp(t) * (1 - clamp(t)) }; } return null; }
export function waterY(x, z) { if (Math.hypot(x - LAKE.x, (z - LAKE.z) * 1.12) < LAKE.r + 1.6 && z < -17) return LAKE.y; if (Math.hypot(x - POOL.x, z - POOL.z) < POOL.r + 0.6) return POOL.y; const r = river(x, z); if (r.d < r.w + 0.5 && r.y > 0) return r.y; return 0; }
/** Which of the nine old server areas a spot belongs to. */
export function region(x, z) {
  if (Math.hypot(x - 84, z - 50) < 12) return 'harbor'; if (z < -50 && Math.abs(x) < 60) return 'hill'; if (x > 44 && z < -8) return 'woods'; if (z > 26 && x > 36) return 'harbor'; if (z < -23 && x < -23) return 'hillside'; if (z < -23) return 'foothill';
  if (x > 15 && z < 14) return 'market'; if (x < -24 && z < 23) return 'farm'; if (x < -24) return 'ranch'; return 'village';
}
