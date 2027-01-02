// 모시모시 섬: a crescent holding a round, shallow bay. The plaza stands on the
// water; the village climbs three terraces behind it like seats round a stage.
// x runs east, z runs south, metres.
import { clamp, lerp, smooth } from '../kit.js';
export const HX = 208, HZ = 176, CELL = 0.5;
export const PLAZA = { x: 0, z: 0, r: 10, y: 2.4 }, BAY = { x: 2, z: 60, r: 46 };
export const n2 = (x, z) => Math.sin(x * 1.1 + Math.sin(z * 0.9) * 1.3) * 0.5 + Math.sin(z * 1.7 + x * 0.6 + 2) * 0.3 + Math.sin(x * 3.3 + z * 2.9) * 0.2;
const seg = (x, z, a, b) => { const dx = b[0] - a[0], dz = b[1] - a[1], t = clamp(((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz || 1)); return [Math.hypot(x - a[0] - dx * t, z - a[1] - dz * t), t]; };
const bump = (x, z, cx, cz, rx, rz) => Math.exp(-(((x - cx) / rx) ** 2) - ((z - cz) / rz) ** 2);
const smax = (a, b, k = 9) => { const h = clamp(0.5 + (0.5 * (a - b)) / k); return lerp(b, a, h) + k * h * (1 - h); };

/** Streams: x, z, water level, always a little under its banks. The first falls twice beside the plaza. `mouth`: how much it widens at its end. */
export const POOL = { x: -14, z: -71, r: 5.4, y: 10.3 }, LAKE = { x: 72, z: -27, r: 13, y: 2.1 };
/** Still water: the lake, a lily pond by the bamboo, and the star tarn up on the mountain. */
export const LAKES = [LAKE, { x: -101, z: -15, r: 8.5, y: 2.1 }, { x: -20, z: -111, r: 9, y: 17.4 }];
export const RIVERS = [
  { w: 1.9, mouth: 0, p: [[-19.6, -103.4, 17.36], [-17, -96, 15.55], [-14.6, -88, 15.35], [-14, -80, 15.28], [-14, -76, 15.2]] },
  { w: 2.2, p: [[-14, -67, 10.25], [-16.5, -60, 10.2], [-18, -56.2, 10.15], [-18.6, -53.2, 6.0], [-20, -48, 5.95], [-24, -40, 5.85], [-23, -33, 5.8], [-21.4, -29.6, 5.75], [-20.6, -26.8, 1.9], [-18.6, -18, 1.75], [-16.6, -8, 1.45], [-15.8, 2, 1.0], [-15.6, 10, 0.4], [-15, 18, -0.05], [-14, 30, -0.1]] },
  { w: 1.7, p: [[64, -16.5, 2.08], [57, -7, 1.75], [51, 3, 1.25], [45, 12, 0.6], [39.6, 21, 0.0], [34, 30, -0.1]] },
];
/** Where a stream drops: middle, facing, half width, top and foot. */
export const FALLS = [
  { x: -14, z: -75.4, r: 0, w: 2.2, top: 15.2, foot: 10.2, run: 4.6 },
  { x: -18.2, z: -55.2, r: -0.2, w: 2.3, top: 10.2, foot: 5.9, run: 2.6 },
  { x: -21.0, z: -28.6, r: 0.25, w: 2.3, top: 5.85, foot: 1.8, run: 2.4 },
];
const arc = (r, a, b, n) => Array.from({ length: n + 1 }, (_, i) => { const t = (lerp(a, b, i / n) * Math.PI) / 180; return [BAY.x + Math.cos(t) * r, BAY.z + Math.sin(t) * r]; });
export const ROADS = [
  { id: 'prom', w: 2.1, kind: 'stone', p: arc(51, 196, 328, 18) },
  { id: 'market', w: 2.8, kind: 'stone', p: [[8, -1], [19, -4], [30, -5], [41, -3.2], [50, 0.8], [59, 5.4], [70, 9.5], [84, 12]] },
  { id: 'west', w: 2.0, kind: 'stone', p: [[-8, -1.5], [-16, -3], [-26, -5], [-40, -5.4], [-52, -5]] },
  { id: 'fields', w: 1.4, kind: 'dirt', p: [[-52, -5], [-66, -5.5], [-79, -2], [-88, 9], [-90, 26], [-86, 44], [-72, 62], [-55, 78]] },
  { id: 'stair', w: 1.7, kind: 'stone', p: [[6.6, -6.6], [10.4, -15], [10.8, -25], [7, -36], [8, -46], [11.5, -57], [11, -67], [16, -78], [25, -86]] },
  { id: 'low', w: 1.4, kind: 'stone', p: [[7, -36], [-6, -38.4], [-23, -39.6], [-38, -38], [-54, -33.6], [-68, -26], [-79, -14], [-80, -2]] },
  { id: 'lowEast', w: 1.4, kind: 'stone', p: [[7, -36], [22, -38], [38, -36.4], [50, -31], [54, -22], [52.4, -11], [48, -4.6], [45, -2.2]] },
  { id: 'high', w: 1.4, kind: 'stone', p: [[-32, -60], [-18, -61], [-2, -59.4], [11.5, -57], [26, -59], [42, -56.4], [52, -51]] },
  { id: 'east', w: 1.3, kind: 'dirt', p: [[84, 12], [94, 21], [98, 36], [93, 52], [80, 68], [69, 81], [67.6, 90], [62, 95.4]] },
  { id: 'lake', w: 1.1, kind: 'dirt', p: [[84, 12], [92, -2], [93, -18], [88, -36], [74, -44], [60, -38], [51, -32]] },
  { id: 'cove', w: 1.2, kind: 'dirt', p: [[45.4, 33], [54, 35.4], [64, 33.6], [75, 35], [84, 38], [93, 40]] },
  { id: 'flower', w: 1.3, kind: 'dirt', p: [[-88, 9], [-103, 1], [-119, 7], [-128, 22], [-127, 43], [-115, 60], [-94, 70], [-72, 62]] },
  { id: 'grove', w: 1.2, kind: 'dirt', p: [[-68, -26], [-86, -32], [-104, -37], [-124, -34], [-136, -22], [-134, -6], [-119, 7]] },
  { id: 'upwest', w: 1.2, kind: 'stone', p: [[-32, -60], [-50, -65], [-72, -71], [-94, -68], [-112, -55], [-124, -34]] },
  { id: 'peak', w: 1.2, kind: 'dirt', p: [[25, -86], [33, -98], [24, -112], [6, -122], [-18, -127], [-42, -122], [-60, -110], [-70, -92], [-72, -71]] },
  { id: 'pines', w: 1.2, kind: 'dirt', p: [[33, -98], [50, -98], [70, -90], [94, -77], [114, -62], [124, -42], [120, -20], [106, -8], [92, -2]] },
  { id: 'coast', w: 1.3, kind: 'dirt', p: [[94, 21], [110, 17], [125, 24], [131, 42], [125, 60], [108, 74], [80, 68]] },
  { id: 'brook', w: 0.95, kind: 'stone', p: [[-23.4, -4.8], [-21.0, -0.8], [-20.7, 4.2], [-21.7, 9.2], [-23.6, 14.4]] },
  { id: 'farm', w: 1.1, kind: 'dirt', p: [[-52, -5], [-54, 8], [-56.5, 22], [-60, 36], [-64, 49], [-72, 62]] },
];
/** Where 몽글's story and the flock walk (godot/story.gd, flock.gd): whatever is added to the island, nothing solid grows here. */
const PASTURE = [[-83.6, 20.2], [-79, 19.8], [-79.2, 26], [-76.2, 29.2], [-76.2, 33.9], [-85, 33]], STORY = [[-81.6, 18.6], [-87.2, 20.4], [-88.6, 26.4], [-70.9, 28.2], [-77.1, 31.7], [-79.6, 32]];
export const kept = (x, z, r) => STORY.some((q) => Math.hypot(q[0] - x, q[1] - z) < r + 1) || PASTURE.reduce((o, a, i) => { const b = PASTURE[(i + 1) % PASTURE.length]; return (a[1] > z) !== (b[1] > z) && x < ((b[0] - a[0]) * (z - a[1])) / (b[1] - a[1]) + a[0] ? !o : o; }, false);
/** Bridges (arch) and decks. */
export const SPANS = [
  { id: 'west', kind: 'arch', a: [-12.2, -2.2], b: [-21.4, -4.0], w: 1.75, up: 0.9 },
  { id: 'prom', kind: 'arch', a: [-10.8, 10.6], b: [-20.6, 14.0], w: 1.8, up: 0.8 },
  { id: 'low', kind: 'arch', a: [-19.2, -39.3], b: [-28.6, -39.2], w: 1.2, up: 0.8 },
  { id: 'high', kind: 'arch', a: [-11.6, -60.4], b: [-21.6, -60.9], w: 1.2, up: 0.8 },
  { id: 'market', kind: 'arch', a: [47.6, -0.4], b: [56.6, 4.3], w: 2.0, up: 0.8 },
  { id: 'prom2', kind: 'arch', a: [36.4, 21.4], b: [44.0, 29.6], w: 1.7, up: 0.7 },
  { id: 'pier', kind: 'deck', a: [13.4, 11.7], b: [13.4, 37], w: 1.6, y0: 1.5, y1: 1.2 },
  { id: 'pierT', kind: 'deck', a: [6.6, 36], b: [20.2, 36], w: 1.5, y0: 1.2, y1: 1.2 },
  { id: 'isle', kind: 'arch', a: [-28.6, 22.2], b: [-17.4, 41.4], w: 1.1, y0: 1.75, y1: 1.7, up: 1.5 },
  { id: 'jetty', kind: 'deck', a: [58.5, 57], b: [45, 60], w: 1.2, y0: 1.2, y1: 1.2 },
  { id: 'lakedock', kind: 'deck', a: [57.6, -26], b: [67, -27], w: 1.0, y0: 2.75, y1: 2.55 },
];
/** Decks added after the trees were planted: built last of all, so that no number drawn before them changes (the island keeps every tree and rock). */
export const LATE = [
  { id: 'jettyramp', kind: 'deck', a: [63.7, 57.74], b: [58.2, 56.97], w: 1.2, y0: 0.26, y1: 1.2 }, // from the sand of the eastern bay up to the small jetty
];
export const ISLE = { x: -14.4, z: 47, r: 8.2 };

const FRIENDS = ['승준', '도원', '강재', '민서', '민재', '유하', '호현', '유찬', '채린'];
/** id, name, x, z, facing (0 = south), width, depth. Ground level follows the terrace. */
export const PLACES = [
  ['hall', '모시모시 회관', 0, -16.6, 0, 10.4, 6.4],
  ['post', '우체국', 17.4, -11.4, 0.1, 5.2, 4.4], ['bakery', '느긋한 빵집', 25.6, -12.8, 0, 6.0, 4.8], ['general', '등불 잡화점', 34.4, -12.4, -0.08, 5.6, 4.6], ['tailor', '보송 옷집', 43.0, -9.6, -0.36, 5.6, 4.6],
  ['antique', '밤 골동품', 62.6, -2.2, -0.42, 5.0, 4.6], ['tavern', '허풍 주점', -31.6, 10.6, 0.62, 7.0, 5.4], ['harbor', '낚시 기록소', 30.0, 9.0, -0.5, 5.4, 4.4],
  ['playhouse', '놀이집', -25.0, 3.0, 1.22, 8.0, 5.0], ['realty', '집 안내소', -27.6, -11.6, 0.1, 4.8, 4.0], ['seed', '씨앗 가게', -37.6, -12.4, 0, 6.0, 4.6], ['wood', '목공방', -48.6, -12.0, 0.05, 6.0, 4.8],
  ['tea', '날개 찻집', 22.0, -45.0, 0.05, 6.2, 6.2], ['smithy', '모루 대장간', 35.6, -43.6, -0.1, 5.8, 4.8], ['fortune', '운세 천막', 47.4, -40.2, -0.35, 4.4, 4.4],
  ['museum', '모시 박물관', -1.4, -66.8, 0, 11.0, 6.6], ['onsen', '곰 온천', 34.0, -65.4, -0.05, 7.6, 5.0], ['weather', '바람 관측소', 30.6, -87.6, -0.3, 4.2, 4.2],
  ['mill', '풍차', -97.4, 35.0, 0.95, 5.0, 5.0], ['barn', '웃는 목장', -75.0, 25.0, 0.7, 7.4, 5.6], ['orchard', '강물 과수원', -72.0, -13.6, 0.15, 5.0, 4.2], ['lighthouse', '등대', 60.6, 90.0, -0.3, 6.4, 5.6],
  ['herb', '약초 오두막', -60.0, -78.6, 0.1, 5.4, 4.6], ['box', '상자 집', -113.0, -44.6, 0.35, 5.0, 4.6], ['prow', '뱃머리 집', 113.4, 61.6, -0.95, 5.4, 5.0],
  ...[[-96, -45.4, 0.25], [-136.4, 27.4, 1.3], [139.6, 50, -1.4]].map(([x, z, r], i) => [`lot${i}`, '빈 집터', x, z, r, 5.0, 4.2]),
  ...[[-86, -79, 0.2], [-104, -70, 0.45], [58, -98.6, -0.1], [82, -92, -0.3]].map(([x, z, r], i) => [`lot${i + 4}`, '이웃 빈터', x, z, r, 5.0, 4.2]),
  ...[[120.4, 33.4, -1.1], [103, 31.4, -0.3], [121.6, 47.6, -1.3]].map(([x, z, r], i) => [`guest${i}`, '손님 집', x, z, r, 4.6, 4.0]),
  ...[[-33, -46.6, 0.05], [-45.4, -44.2, 0.2], [-57.4, -40.0, 0.35], [-70.4, -32.6, 0.6], [-28.4, -67.6, 0.1], [-42.4, -69.0, 0.15], [46.4, -63.6, -0.2], [101, 8, -0.7], [98.4, -10, -1.2], [63.4, -47, -0.3]].map(([x, z, r], i) => [`nh${i}`, '주민 집', x, z, r, 5.0, 4.2]),
  ...[[-58.6, -13.4, 0.05], [-46.4, 5.6, 0.35], [-65.6, 13.6, 0.7], [-76.0, 6.8, 0.4], [74.6, 1.4, -0.35], [85.4, 28.0, -0.9], [84.6, 45.6, -1.2], [66.4, 19.6, -0.9], [112, 8.2, -0.1]].map(([x, z, r], i) => [`home${i}`, `${FRIENDS[i]}네 집`, x, z, r, 5.0, 4.2]),
].map(([id, name, x, z, r, w, d]) => ({ id, name, x, z, r, w, d }));
/** Residents' own beds, there to be looked at: centre, columns, rows, what grows. */
export const FIELDS = [
  [-98.6, 19.0, 5, 5, 'wheat'], [-80.6, 38.0, 6, 5, 'tulip'], [-73.0, 45.0, 5, 4, 'tulip'], [-37.6, -4.0 + 4.2, 6, 2, 'tulip'],
  [-111, 16, 11, 4, 'tulip'], [-112, 23, 14, 4, 'canola'], [-112, 30, 14, 4, 'lavender'], [-111, 37, 13, 4, 'tulip'], [-109, 44, 12, 4, 'canola'], [-105, 51, 10, 4, 'lavender'],
].map(([x, z, c, r, kind]) => ({ x, z, c, r, kind }));

/** Smooth curve through points, resampled about every metre. */
export function curve(p, step = 1) {
  const o = []; for (let i = 0; i < p.length - 1; i++) { const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], d = p[Math.min(p.length - 1, i + 2)], n = Math.max(1, Math.ceil(Math.hypot(c[0] - b[0], c[1] - b[1]) / step)); for (let k = 0; k < n; k++) { const t = k / n; o.push(b.map((_, q) => (q === 2 ? lerp(b[2], c[2], t) : 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t ** 3)))); } }
  o.push(p.at(-1)); return o;
}
for (const r of RIVERS) r.c = curve(r.p, 1); for (const r of ROADS) r.c = curve(r.p, 1.2);
const near = (c, x, z) => { let m = 1e9, k = 0, u = 0; const b = (c.box ??= c.reduce((q, p) => [Math.min(q[0], p[0]), Math.min(q[1], p[1]), Math.max(q[2], p[0]), Math.max(q[3], p[1])], [1e9, 1e9, -1e9, -1e9])); if (x < b[0] - 9 || z < b[1] - 9 || x > b[2] + 9 || z > b[3] + 9) return [1e9, 0, 0]; for (let i = 0; i < c.length - 1; i++) { if (Math.abs(c[i][0] - x) > m + 3 || Math.abs(c[i][1] - z) > m + 3) continue; const [d, t] = seg(x, z, c[i], c[i + 1]); if (d < m) { m = d; k = i; u = t; } } return [m, k, u]; };
/** Nearest stream: distance, water level, half width. */
export function river(x, z) {
  let best = { d: 1e9, y: 0, w: 2 }; for (const r of RIVERS) { const [d, k, u] = near(r.c, x, z), s = (k + u) / (r.c.length - 1), w = r.w * (0.95 + 0.14 * Math.sin(s * 23)) + (r.mouth ?? 1.6) * smooth(0.8, 1, s); if (d - w < best.d - best.w) best = { d, y: lerp(r.c[k][2], r.c[Math.min(k + 1, r.c.length - 1)][2], u), w, s }; } return best;
}
export function road(x, z) { let best = { d: 1e9, r: ROADS[0] }; for (const r of ROADS) { const [d] = near(r.c, x, z); if (d - r.w < best.d) best = { d: d - r.w, r }; } return best; }
/** Metres inside the coast (negative at sea). */
export function shore(x, z) {
  const a = Math.atan2(z + 30, x), wob = 2.6 * Math.sin(a * 5 + 1) + 2.0 * Math.sin(a * 9 + 2.5) + 1.2 * Math.sin(a * 17);
  let s = (1 - Math.hypot(x / 175, (z + 53) / 109)) * 109 + wob;
  s = smax(s, 30 - seg(x, z, [-76, 0], [-78, 46])[0] + wob * 0.5); s = smax(s, 17 - seg(x, z, [-78, 46], [-50, 84])[0] + wob * 0.4);
  s = smax(s, 27 - seg(x, z, [84, 0], [86, 42])[0] + wob * 0.5); s = smax(s, 14 - seg(x, z, [86, 42], [66, 80])[0]); s = smax(s, 13.5 - Math.hypot(x - 62, z - 88), 5);
  s = smax(s, 36 - seg(x, z, [-112, 10], [-100, 66])[0] + wob * 0.6); s = smax(s, 33 - seg(x, z, [110, 0], [112, 58])[0] + wob * 0.6);
  const bay = Math.hypot(x - BAY.x, z - BAY.z) - BAY.r - 0.8 * Math.sin(Math.atan2(z - BAY.z, x - BAY.x) * 11); s = -smax(-s, -bay, 6);
  return Math.max(s, ISLE.r - Math.hypot(x - ISLE.x, z - ISLE.z) - 0.6 * Math.sin(Math.atan2(z - ISLE.z, x - ISLE.x) * 5), 5.5 - Math.hypot((x - 172) * 0.8, z - 112), 7 - Math.hypot(x + 170, (z - 104) * 1.2));
}
/** How sandy the coast is: long beaches inside the west arm and at its tip. */
export const beach = (x, z) => { const w = smooth(-26, -36, x) * smooth(14, 26, z), e = smooth(40, 48, x) * smooth(34, 44, z) * smooth(80, 66, x); return Math.max(w, e, smooth(-160, -166, x) * smooth(92, 98, z), smooth(124, 134, x) * smooth(4, 20, z), smooth(-128, -138, x) * smooth(14, 30, z)); };
/** Terraces follow the bay, so every step looks at the water. */
const step = (x, z) => z + (x * x) / 560 + 1.6 * Math.sin(x * 0.09 + 1);
function base(x, z) {
  const s = shore(x, z), sand = beach(x, z), q = step(x, z), edge = smooth(160, 130, Math.abs(x));
  let h = 2.5 + 0.3 * n2(x * 0.08, z * 0.08);
  h += 3.7 * smooth(-25.6, -29.4, q) * edge + 4.3 * smooth(-51, -55, q) * edge + 5.2 * smooth(-72.5, -77, q) * edge * smooth(112, 84, Math.abs(x + 6));
  h += (17 * bump(x, z, -46, -142, 30, 15) + 13 * bump(x, z, 22, -140, 28, 14) + 9 * bump(x, z, -96, -108, 20, 15) + 11 * bump(x, z, 78, -118, 27, 14) + 5 * bump(x, z, 118, -86, 18, 12)) * (1 + 0.16 * n2(x * 0.21, z * 0.21));
  h += 3.6 * bump(x, z, -98, 34, 13, 13) + 4.6 * bump(x, z, 61, 90, 11, 10) + 2.2 * bump(x, z, 104, 34, 12, 22) + 3.4 * bump(x, z, -112, 32, 18, 24) + 3 * bump(x, z, 146, -46, 16, 22) + 2.6 * bump(x, z, -146, -40, 14, 20);
  h -= 0.7 * smooth(20, 11, Math.hypot(x - LAKE.x, z - LAKE.z)); { const L = LAKES[1]; h = lerp(h, 2.6, smooth(20, 11, Math.hypot(x - L.x, z - L.z))); } { const L = LAKES[2]; h = lerp(h, 17.9, smooth(19, 11, Math.hypot(x - L.x, z - L.z))); }
  if (Math.hypot(x - ISLE.x, z - ISLE.z) < 14) h = 1.1 + 1.6 * bump(x, z, ISLE.x - 1, ISLE.z + 1, 5.6, 5.6);
  // Sea bed: shelving and pale inside the bay, steep outside.
  const inBay = smooth(BAY.r + 40, BAY.r - 2, Math.hypot(x - BAY.x, z - BAY.z)), sea = lerp(-5.5, -2.3, inBay);
  return lerp(sea, h, sand > 0.02 ? lerp(smooth(-2, 4, s), smooth(-9, 10, s), sand) : lerp(smooth(-2.4, 3.2, s), smooth(-3.4, 1.6, s), inBay));
}
const level = (x, z, r = 2.6) => { let s = 0, n = 0; for (let i = -2; i <= 2; i++) for (let j = -2; j <= 2; j++) { s += base(x + (i * r) / 2, z + (j * r) / 2); n++; } return s / n; };
for (const p of PLACES) p.y = +Math.max(1.9, level(p.x, p.z)).toFixed(2); for (const f of FIELDS) f.y = +level(f.x, f.z).toFixed(2);
PLACES.find((p) => p.id === 'hall').y = 2.9;
const PADS = PLACES.map((p) => ({ ...p, c: Math.cos(p.r), s: Math.sin(p.r) }));
const boxD = (p, x, z, m = 0) => { const dx = x - p.x, dz = z - p.z, u = dx * p.c - dz * p.s, v = dx * p.s + dz * p.c; return Math.hypot(Math.max(0, Math.abs(u) - p.w / 2 - m), Math.max(0, Math.abs(v) - p.d / 2 - m)); };
export const padOf = (x, z, m = 0) => PADS.find((p) => boxD(p, x, z, m) <= 0);
for (const r of ROADS) { r.h = r.c.map(([x, z]) => Math.max(1.55, level(x, z, 3))); for (let k = 0; k < (r.id === 'stair' ? 5 : 9); k++) r.h = r.h.map((v, i) => (r.h[Math.max(0, i - 1)] + v * 2 + r.h[Math.min(r.h.length - 1, i + 1)]) / 4); if (r.id === 'prom') r.h = r.h.map(() => 1.75); }
/** Where a road climbs, it climbs evenly, and in steps: stone on the paved roads, logs on the earth ones. */
const RUNS = []; for (const r of ROADS) {
  const on = (i) => SPANS.some((s) => { const v = [s.b[0] - s.a[0], s.b[1] - s.a[1]], p = [r.c[i][0] - s.a[0], r.c[i][1] - s.a[1]], L = Math.hypot(...v), t = (p[0] * v[0] + p[1] * v[1]) / L; return t > -1.4 && t < L + 1.4 && Math.abs(p[0] * v[1] - p[1] * v[0]) / L < 3; });
  const len = (i) => Math.hypot(r.c[i + 1][0] - r.c[i][0], r.c[i + 1][1] - r.c[i][1]), steep = (i) => Math.abs(r.h[i + 1] - r.h[i]) / len(i) > (r.kind === 'stone' ? 0.16 : 0.2) && !on(i) && !on(i + 1);
  for (let i = 0; i < r.c.length - 1; i++) { if (!steep(i)) continue; let k = i; while (k + 1 < r.c.length - 1 && steep(k + 1) && Math.sign(r.h[k + 2] - r.h[k + 1]) === Math.sign(r.h[i + 1] - r.h[i])) k++;
    let L = 0; for (let q = i; q <= k; q++) L += len(q); const rise = r.h[k + 1] - r.h[i]; if (L > 1.8 && Math.abs(rise) > 0.7) { let s = 0; const a = r.h[i]; for (let q = i; q < k; q++) { s += len(q); r.h[q + 1] = a + (rise * s) / L; } RUNS.push({ r, i, k: k + 1, L, rise }); } i = k; }
}
const roadY = (x, z) => { let y = 0, w = 0; for (const r of ROADS) r.c.forEach(([a, b], i) => { const d = Math.hypot(a - x, b - z); if (d < 3) { y += r.h[i] / (d + 0.2); w += 1 / (d + 0.2); } }); return w ? y / w : null; };
for (const s of SPANS) if (s.kind === 'arch' && s.y0 === undefined) { const w = river((s.a[0] + s.b[0]) / 2, (s.a[1] + s.b[1]) / 2).y + 0.35; s.y0 = Math.max(roadY(...s.a) ?? w, w); s.y1 = Math.max(roadY(...s.b) ?? w, w); }
let flights = []; // set below, once the land is known
export function ground(x, z) { const h = land(x, z), s = flights.length ? stepAt(x, z, 0.3) : null; return s ? Math.min(h, s.y - 0.04) : h; }
function land(x, z) {
  let h = base(x, z); const pd = Math.hypot(x - PLAZA.x, z - PLAZA.z);
  h = lerp(PLAZA.y, h, smooth(PLAZA.r + 0.4, PLAZA.r + (z > 4 ? 2.6 : 6), pd));
  let w = 0, y = 0, m = 0; for (const r of ROADS) { const [d, k, u] = near(r.c, x, z), t = smooth(r.w + (r.id === 'prom' ? 1.2 : 3), r.w + 0.2, d); if (t > 0) { const v = lerp(r.h[k], r.h[Math.min(k + 1, r.h.length - 1)], u); w += t; y += v * t; m = Math.max(m, t); } }
  if (w) h = lerp(h, y / w, m * smooth(PLAZA.r - 1, PLAZA.r + 2, pd));
  w = y = m = 0; for (const p of PADS) { if (Math.abs(p.x - x) > 12 || Math.abs(p.z - z) > 12) continue; const t = smooth(3.2, 0.5, boxD(p, x, z)); if (t > 0) { w += t; y += p.y * t; m = Math.max(m, t); } } if (w) h = lerp(h, y / w, m);
  for (const f of FIELDS) { const t = smooth(2.2, 0.2, Math.max(Math.abs(x - f.x) - f.c / 2, Math.abs(z - f.z) - f.r / 2)); h = lerp(h, f.y, t); }
  const rv = river(x, z); if (rv.d < rv.w + 3) h = Math.min(h, lerp(rv.y - 1.0, Math.max(h, rv.y + 0.3), smooth(rv.w - 0.8, rv.w + 0.8, rv.d)));
  h = Math.min(h, lerp(POOL.y - 1.4, 99, smooth(POOL.r - 1.6, POOL.r + 0.8, Math.hypot(x - POOL.x, z - POOL.z))));
  for (const L of LAKES) { if (Math.abs(x - L.x) > L.r + 6 || Math.abs(z - L.z) > L.r + 6) continue; const ld = Math.hypot(x - L.x, (z - L.z) * 1.15) + 1.1 * Math.sin(Math.atan2(z - L.z, x - L.x) * 3 + 1); h = lerp(Math.min(h, L.y - 1.4), h, smooth(L.r - 2.8, L.r + 0.6, ld)); if (ld > L.r - 0.4 && ld < L.r + 3 && rv.d > rv.w + 0.4) h = Math.max(h, L.y + 0.3); }
  return h;
}
export function span(x, z) { for (const s of SPANS) { const dx = s.b[0] - s.a[0], dz = s.b[1] - s.a[1], L = Math.hypot(dx, dz), t = ((x - s.a[0]) * dx + (z - s.a[1]) * dz) / (L * L), o = Math.abs((x - s.a[0]) * dz - (z - s.a[1]) * dx) / L; if (t >= -0.02 && t <= 1.02 && o <= s.w) return { s, t, o }; } return null; }
export function waterY(x, z) { for (const L of LAKES) if (Math.hypot(x - L.x, (z - L.z) * 1.15) < L.r + 1.6) return L.y; if (Math.hypot(x - POOL.x, z - POOL.z) < POOL.r + 0.6 && z > FALLS[0].z - 0.6) return POOL.y; const r = river(x, z); // above the fall it is the stream's own height
  return r.d < r.w + 0.5 && r.y > 0 ? r.y : 0; }
/** Neighbourhoods, each with its own trees and colours. */
export function region(x, z) {
  if (Math.hypot(x - ISLE.x, z - ISLE.z) < 11) return 'isle'; if (step(x, z) < -78 || z < -96) return 'hill'; if (x < -92 && z < -20) return 'grove'; if (x < -98) return 'meadow'; if (x > 52 && z < -6) return 'woods'; if (x > 74 && z > 14) return 'cape'; if (z < -25) return 'terrace'; if (x < -54) return 'fields'; return 'village';
}
/** Every tread: middle, uphill direction, half depth, half width, height of its top. `n` counts along one flight. */
export const STEPS = RUNS.flatMap(({ r, i, k, L, rise }, run) => {
  const up = Math.sign(rise), n = Math.max(3, Math.round(Math.max(Math.abs(rise) / 0.21, L / 0.62))), P = [], at = (s) => { let q = i, a = 0; for (; q < k; q++) { const l = Math.hypot(r.c[q + 1][0] - r.c[q][0], r.c[q + 1][1] - r.c[q][1]); if (a + l >= s || q === k - 1) { const t = (s - a) / l; return [lerp(r.c[q][0], r.c[q + 1][0], t), lerp(r.c[q][1], r.c[q + 1][1], t)]; } a += l; } };
  for (let j = 0; j < n; j++) { const s = up > 0 ? ((j + 0.5) / n) * L : L - ((j + 0.5) / n) * L, a = at(s - 0.1), b = at(s + 0.1), c = at(s), l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, d = L / n, e = at(Math.min(L, Math.max(0, s + up * (d / 2 - 0.01)))); P.push({ road: r.id, kind: r.kind, run, n: j, x: c[0], z: c[1], dx: ((b[0] - a[0]) / l) * up, dz: ((b[1] - a[1]) / l) * up, d: d / 2, w: r.w + 0.05, y: ground(...e) + 0.02 }); }
  const y0 = P[0].y, y1 = P[n - 1].y; P.forEach((p, j) => { p.y = y0 + ((y1 - y0) * j) / (n - 1); }); return P;
}); flights = STEPS;
export const stepAt = (x, z, m = 0) => (flights.length ? flights : STEPS).find((s) => { if (Math.abs(x - s.x) > 3 || Math.abs(z - s.z) > 3) return false; const u = (x - s.x) * s.dx + (z - s.z) * s.dz, v = (x - s.x) * -s.dz + (z - s.z) * s.dx; return Math.abs(u) <= s.d + m && Math.abs(v) <= s.w + m; });
