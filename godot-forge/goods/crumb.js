// 프리렌's five chapters (godot/crumb.gd): the bread of the day before yesterday, one more old box, a bread drawn in flour, names on a flour sack, and today's bread.
// Real sizes in metres. What stands sits on y 0, front toward +z.
import * as T from 'three';
import { box, cyl, ball, lathe, sweep } from '../kit.js';
const PI = Math.PI, NUT = '#8a6245', OAK = '#c79a6c', CREAM = '#fbf1de', CRUST = '#b9743a', GOLD = '#d3924e', SOFT = '#fbe7bd', SAGE = '#a9b79a', WINE = '#a8574f', INK = '#5b4a3e', FLOUR = '#fffaf0', BRASS = '#c9a25a', CINN = '#9a5a34';
const ringed = (n, f) => Array.from({ length: n + 1 }, (_, i) => f((i / n) * 2 * PI));
/** A long loaf lying along x from x0 to x1, its ends round, or torn open on one side: then the crumb shows. */
const loaf = (b, x0, x1, { r = 0.075, torn = 0, y = 0, z = 0 } = {}) => {
  const L = x1 - x0, n = 22, at = (i) => { const t = i / n, e0 = torn < 0 ? 1 : Math.min(1, Math.sqrt(Math.max(0, 1 - (1 - Math.min(1, t * L / r)) ** 2))), e1 = torn > 0 ? 1 : Math.min(1, Math.sqrt(Math.max(0, 1 - (1 - Math.min(1, (1 - t) * L / r)) ** 2))); return Math.max(0.002, r * e0 * e1); };
  b.add(lathe(Array.from({ length: n + 1 }, (_, i) => [at(i), (i / n) * L]).concat([[0, L]]), 40).rotateZ(-PI / 2), GOLD, { p: [x0, y + r * 0.74, z], s: [1, 0.78, 1.06] }, 'clay', 0.03);
  for (let i = 0; i < Math.max(1, Math.round(L / 0.085)); i++) { const c = x0 + (i + 0.6) * (L / Math.max(1, Math.round(L / 0.085))); if (c < x0 + 0.03 || c > x1 - 0.03) continue; b.add(sweep([[c - 0.026, y + r * 1.3, z + 0.042], [c, y + r * 1.525, z], [c + 0.022, y + r * 1.32, z - 0.042]], (t) => 0.006 + 0.006 * Math.sin(t * PI), { n: 8 }), '#f0cf96'); }
  if (torn) { const x = torn > 0 ? x1 : x0; for (let i = 0; i < 26; i++) { const a = i * 2.4, q = Math.sqrt(i / 26) * r * 0.78; b.add(ball(0.0145 + (i % 3) * 0.003, 9, 7), i % 4 ? SOFT : '#f4d79f', { p: [x + torn * (0.003 + (i % 5) * 0.0028), y + r * 0.74 + Math.sin(a) * q * 0.76, z + Math.cos(a) * q] }); } }
};
const slice = (b, p, rot, s = 1, whole = true) => { // one slice lying on its side: a brown rim, a light middle
  const o = { p, r: [0, rot, 0] }, sh = new T.Shape(); ringed(40, (a) => [Math.cos(a) * 0.074 * s, Math.sin(a) * 0.058 * s]).forEach(([x, y], i) => (i ? sh.lineTo(x, y) : sh.moveTo(x, y)));
  const mk = (k, h) => { const c = new T.Shape(); ringed(40, (a) => [Math.cos(a) * 0.074 * s * k, Math.sin(a) * 0.058 * s * k]).forEach(([x, y], i) => (i ? c.lineTo(x, y) : c.moveTo(x, y))); return new T.ExtrudeGeometry(c, { depth: h, bevelEnabled: true, bevelSize: 0.002, bevelThickness: 0.002, bevelSegments: 2 }).rotateX(-PI / 2); };
  if (whole) b.add(mk(1, 0.02), CRUST, o); b.add(mk(whole ? 0.86 : 0.84, 0.0225), SOFT, o); for (const [x, z, r] of [[0.02, 0.01, 0.006], [-0.026, -0.012, 0.005], [-0.006, 0.022, 0.004], [0.034, -0.016, 0.004]]) b.add(cyl(r * s, r * s, 0.001, 10), '#efd09a', { p: [p[0] + x * Math.cos(rot) * s + z * Math.sin(rot) * s, p[1] + 0.0252, p[2] - x * Math.sin(rot) * s + z * Math.cos(rot) * s] });
};
const ends = (b, p, rot) => { const c = Math.cos(rot), s = Math.sin(rot); for (const k of [-1, 1]) b.add(ball(0.05, 20, 14), CRUST, { p: [p[0] + k * 0.052 * c, p[1] + 0.02, p[2] - k * 0.052 * s], r: [0.25 * k, rot, 0], s: [0.95, 0.5, 0.8] }, 'clay', 0.03).add(sweep([[p[0] + k * 0.052 * c - 0.02, p[1] + 0.044, p[2] - k * 0.052 * s + 0.016], [p[0] + k * 0.052 * c + 0.02, p[1] + 0.045, p[2] - k * 0.052 * s - 0.012]], 0.0045, { n: 5 }), '#f0cf96'); };
const plate = (b, r = 0.17, c = '#eef0e6') => b.add(lathe([[0, 0], [r * 0.6, 0], [r * 0.92, 0.012], [r, 0.022], [r * 0.97, 0.024], [r * 0.6, 0.009], [0, 0.008]], 52), c, {}, 'gloss').add(new T.TorusGeometry(r * 0.985, 0.0026, 6, 60).rotateX(PI / 2), '#7fa6a0', { p: [0, 0.0235, 0] });
const box_ = (b, lid) => { // an old box, its boards a little apart; `lid`: how far it stands open
  const w = 0.36, d = 0.25, h = 0.19; for (const z of [-1, 1]) for (let i = 0; i < 3; i++) b.add(box(w, h / 3 - 0.004, 0.018, 0.004), i % 2 ? '#a77f58' : '#b38a62', { p: [0, h / 6 + (i * h) / 3, z * (d / 2 - 0.009)], r: [0, 0, 0.004 * (i - 1)] }); for (const x of [-1, 1]) for (let i = 0; i < 3; i++) b.add(box(0.018, h / 3 - 0.004, d - 0.03, 0.004), i % 2 ? '#9c754f' : '#a77f58', { p: [x * (w / 2 - 0.012), h / 6 + (i * h) / 3, 0] }); b.add(box(w - 0.02, 0.012, d - 0.02, 0.002), '#7c5b3e', { p: [0, 0.008, 0] });
  for (const x of [-0.13, 0.13]) b.add(box(0.03, h + 0.004, 0.006, 0.002), NUT, { p: [x, h / 2, d / 2 + 0.003] }); for (const x of [-1, 1]) for (const y of [0.03, h - 0.03]) b.add(ball(0.006, 8, 6), BRASS, { p: [x * 0.13, y, d / 2 + 0.008] }, 'metal');
  const c = Math.cos(lid), s = Math.sin(lid), at = (y, z) => [h + (z + d / 2) * s + y * c, -d / 2 + (z + d / 2) * c - y * s], put = (g, col, x, y, z, k) => { const [Y, Z] = at(y, z); b.add(g, col, { p: [x, Y, Z], r: [-lid, 0, 0] }, k); };
  for (let i = 0; i < 3; i++) put(box(w + 0.02, 0.02, (d + 0.01) / 3 - 0.004, 0.005), i % 2 ? '#a77f58' : '#b68e66', 0, 0.01, ((i - 1) * (d + 0.01)) / 3); for (const x of [-0.13, 0.13]) put(box(0.03, 0.007, d + 0.012, 0.002), NUT, x, 0.0235, 0); put(box(0.05, 0.03, 0.01, 0.004), BRASS, 0, lid ? 0.0 : -0.008, d / 2 + 0.009, 'metal'); if (!lid) b.add(new T.TorusGeometry(0.013, 0.004, 8, 20), BRASS, { p: [0, h - 0.028, d / 2 + 0.014] }, 'metal');
  return at;
};
const stick = (b, p, r, l = 0.15) => { for (const s of [-1, 1]) b.add(cyl(0.009, 0.009, l, 14).rotateZ(PI / 2), s < 0 ? CINN : '#a9683e', { p: [p[0], p[1], p[2]], r: [0, r, 0] }, 'clay', 0.03); };
const board = (b) => { b.add(box(0.5, 0.022, 0.34, 0.01, 3), OAK, { p: [0, 0.011, 0] }); b.add(box(0.07, 0.022, 0.1, 0.01, 2), OAK, { p: [0.275, 0.011, 0] }); b.add(ball(1, 44, 12), FLOUR, { p: [0, 0.021, 0], s: [0.215, 0.0045, 0.145] }, 'paper'); for (let i = 0; i < 26; i++) { const a = i * 2.4, q = 0.9 + (i % 5) * 0.05; b.add(ball(0.0042 + (i % 3) * 0.002, 7, 5), FLOUR, { p: [Math.cos(a) * 0.215 * q, 0.023, Math.sin(a) * 0.145 * q], s: [1, 0.3, 1] }); } };
const drawn = (b, pts, r = 0.0052) => b.add(sweep(pts.map(([x, z]) => [x, 0.0262, z]), r, { n: 6, ry: 0.34 }), '#a97a4c');
const HAND = [[-0.05, 0.105], [-0.062, 0.05], [-0.07, 0.02], [-0.118, -0.018], [-0.112, -0.038], [-0.088, -0.032], [-0.056, -0.012], [-0.06, -0.075], [-0.046, -0.088], [-0.034, -0.075], [-0.029, -0.02], [-0.022, -0.1], [-0.008, -0.114], [0.005, -0.1], [0.002, -0.02], [0.017, -0.094], [0.031, -0.104], [0.042, -0.09], [0.031, -0.014], [0.05, -0.066], [0.063, -0.073], [0.072, -0.06], [0.058, 0.02], [0.052, 0.06], [0.044, 0.105]];
const ROUND = ringed(36, (a) => [Math.cos(a) * 0.125, Math.sin(a) * 0.083 * (1 + 0.1 * Math.cos(2 * a)) + (Math.sin(a) < 0 ? 0.012 * Math.cos(a) ** 2 : 0)]);
const cloth = (b, flat) => { // a flour sack, washed and cut open. It hangs from a rod, or lies flat; the names themselves are written in the game
  const p = flat ? (x, y, z = 0) => [x, 0.004 + z, -y] : (x, y, z = 0) => [x, y, z], g = new T.PlaneGeometry(1.16, 0.74, 48, 24), a = g.attributes.position; for (let i = 0; i < a.count; i++) { const x = a.getX(i), y = a.getY(i); a.setZ(i, flat ? 0.0015 * Math.sin(x * 9) * Math.cos(y * 7) : 0.011 * Math.sin(x * 11 + 0.6) * (0.5 - y / 0.74)); a.setY(i, y + (flat ? 0 : 0.008 * Math.sin(x * 6) * (y < 0 ? 1 : 0))); } g.computeVertexNormals();
  const t = flat ? { p: [0, 0.004, 0], r: [-PI / 2, 0, 0] } : { p: [0, 0, 0] }; b.add(g, '#efe3c8', t, 'paper'); for (const [y, w] of [[-0.318, 0.012], [-0.296, 0.005]]) b.add(box(1.15, w, 0.0012, 0.0005), SAGE, { p: p(0, y, 0.008), r: flat ? [-PI / 2, 0, 0] : [0, 0, 0] });
  for (let i = 0; i < 29; i++) b.add(box(0.02, 0.0035, 0.0015, 0.0006), WINE, { p: p(-0.56 + i * 0.04, 0.352, 0.007), r: flat ? [-PI / 2, 0, 0] : [0, 0, 0] });
  if (!flat) { b.add(cyl(0.013, 0.013, 1.3, 14).rotateZ(PI / 2), NUT, { p: [0, 0.385, 0.01] }); for (const s of [-1, 1]) b.add(ball(0.021, 14, 10), NUT, { p: [s * 0.66, 0.385, 0.01] }); for (const x of [-0.45, 0, 0.45]) b.add(new T.TorusGeometry(0.02, 0.005, 8, 20).rotateY(PI / 2), WINE, { p: [x, 0.375, 0.01] }); }
};
const notebook = (b, kind) => { // small, open, a pencil by it. What was liked is drawn on the left; on the right the last page, when there is one
  for (const s of [-1, 1]) { b.add(box(0.15, 0.007, 0.2, 0.004), SAGE, { p: [s * 0.076, 0.0035, 0] }); b.add(box(0.14, 0.014, 0.188, 0.005, 2), CREAM, { p: [s * 0.072, 0.012, 0], r: [0, 0, s * 0.035] }); } const dr = (pts, r = 0.0026, c = INK) => b.add(sweep(pts.map(([x, z]) => [x, 0.0225, z]), r, { n: 6, ry: 0.4 }), c);
  const ov = (x, z, k, col, r) => dr(ringed(28, (a) => [x + Math.cos(a) * 0.046 * k, z + Math.sin(a) * 0.033 * k]), r, col);
  const first = kind.split('_')[0], last = kind.split('_')[1]; if (first === 'crust') { ov(-0.074, -0.025, 1, CRUST, 0.0068); ov(-0.074, -0.025, 0.7, '#e2cda4', 0.0018); } if (first === 'soft') { ov(-0.074, -0.025, 1, '#cdb48a', 0.0018); b.add(ball(0.03, 24, 10), '#eeb978', { p: [-0.074, 0.0205, -0.025], s: [1.1, 0.07, 0.8] }); }
  for (let i = 0; i < 3; i++) dr([[-0.116, 0.034 + i * 0.016], [-0.116 + 0.06 + (i % 2) * 0.02, 0.034 + i * 0.016]], 0.0013); if (last === 'half') { const pts = ringed(28, (a) => [Math.cos(a) * 0.046, Math.sin(a) * 0.033]).filter(([x]) => x <= 0.001); dr(pts.map(([x, z]) => [0.07 + x, -0.025 + z]), 0.005, CRUST); dr([[0.07, -0.058], [0.07, 0.008]], 0.0022, CRUST); dr(pts.map(([x, z]) => [0.082 - x, -0.02 + z]), 0.005, CRUST); dr([[0.082, -0.053], [0.082, 0.013]], 0.0022, CRUST); }
  if (last === 'date') { ov(0.074, -0.02, 1.08, WINE, 0.0034); ov(0.074, -0.02, 0.9, WINE, 0.0014); } if (last) for (let i = 0; i < 2; i++) dr([[0.032, 0.044 + i * 0.016], [0.098 - i * 0.02, 0.044 + i * 0.016]], 0.0013);
  b.add(cyl(0.0052, 0.0052, 0.15, 8).rotateX(PI / 2), '#d9a33f', { p: [0.178, 0.006, 0.01], r: [0, 0.22, 0] }).add(cyl(0.0052, 0.001, 0.018, 8).rotateX(-PI / 2), '#f0dfc0', { p: [0.1965, 0.006, 0.092], r: [0, 0.22, 0] });
};
export const CRUMB = {
  breadstand(b) { b.add(box(0.84, 0.035, 0.44, 0.016, 3), OAK, { p: [0, 0.505, 0] }); b.add(box(0.74, 0.03, 0.34, 0.01), NUT, { p: [0, 0.475, 0] }); for (const x of [-0.35, 0.35]) for (const z of [-0.15, 0.15]) b.add(cyl(0.021, 0.016, 0.475, 14), NUT, { p: [x, 0.236, z], r: [z * 0.35, 0, -x * 0.12] }); b.add(box(0.66, 0.022, 0.024, 0.008), OAK, { p: [0, 0.16, 0] }); },
  oldbread(b) { plate(b, 0.19); loaf(b, -0.155, 0.155, { y: 0.012 }); },
  oldbreadsnap(b) { plate(b, 0.19); loaf(b, -0.165, 0.025, { y: 0.012, torn: 1 }); loaf(b, 0.082, 0.165, { y: 0.012, torn: -1, z: 0.02 }); for (let i = 0; i < 9; i++) b.add(ball(0.004 + (i % 3) * 0.0018, 7, 5), i % 2 ? CRUST : SOFT, { p: [0.05 + Math.cos(i * 2.4) * 0.028, 0.0125, 0.05 + Math.sin(i * 2.4) * 0.03] }); },
  oldbox(b) { box_(b, 0); },
  oldboxopen(b) { box_(b, 1.9); },
  oldboxcinn(b) { const at = box_(b, 0.16); void at; stick(b, [0.02, 0.238, 0.03], 0.5); stick(b, [-0.01, 0.234, 0.055], -0.25, 0.12); },
  oldboxtied(b) { box_(b, 0); b.add(sweep([[-0.05, 0.0, 0.137], [-0.05, 0.215, 0.137], [-0.05, 0.221, 0], [-0.05, 0.215, -0.137], [-0.05, 0, -0.137]], 0.0062, { n: 9 }), WINE); b.add(sweep([[0.193, 0.1, 0.1], [0.193, 0.216, 0.05], [0, 0.224, 0.03], [-0.193, 0.216, 0.05], [-0.193, 0.1, 0.1]], 0.0062, { n: 9 }), WINE); for (const s of [-1, 1]) b.add(sweep([[-0.05, 0.226, 0.03], [-0.05 + s * 0.045, 0.25, 0.045], [-0.05 + s * 0.06, 0.232, 0.055], [-0.05, 0.226, 0.03]], 0.0062, { n: 9 }), WINE).add(sweep([[-0.05, 0.226, 0.03], [-0.05 + s * 0.02, 0.228, 0.075], [-0.05 + s * 0.034, 0.212, 0.125]], 0.0055, { n: 7 }), WINE); b.add(ball(0.011, 12, 9), WINE, { p: [-0.05, 0.229, 0.03] }); },
  flourboard(b) { board(b); },
  flourhand(b) { board(b); drawn(b, HAND); for (const [x, z] of [[-0.046, -0.048], [-0.008, -0.062], [0.03, -0.056], [0.056, -0.034]]) drawn(b, [[x - 0.008, z], [x + 0.008, z + 0.001]], 0.003); },
  flourround(b) { board(b); drawn(b, ROUND); for (const x of [-0.055, 0, 0.055]) drawn(b, [[x - 0.016, 0.03], [x + 0.014, -0.034]], 0.0042); },
  nameflat(b) { cloth(b, true); },
  namecloth(b) { cloth(b, false); },
  todaybread(b) { plate(b, 0.19); loaf(b, -0.16, 0.16, { y: 0.012, r: 0.08 }); },
  todaycrust(b) { plate(b, 0.19); loaf(b, -0.17, -0.02, { y: 0.012, torn: 1, r: 0.072, z: -0.03 }); ends(b, [0.075, 0.014, 0.045], 0.3); },
  todaysoft(b) { plate(b, 0.19); loaf(b, -0.17, -0.02, { y: 0.012, torn: 1, r: 0.072, z: -0.03 }); slice(b, [0.06, 0.013, 0.03], 0.3, 1.12); slice(b, [0.105, 0.037, 0.07], 0.9, 1.06); },
  crustbit(b) { b.add(ball(0.05, 20, 14), CRUST, { p: [0, 0, 0], s: [0.95, 0.62, 0.8] }, 'clay', 0.03).add(sweep([[-0.022, 0.028, 0.014], [0.02, 0.029, -0.012]], 0.0045, { n: 5 }), '#f0cf96'); },
  softbit(b) { slice(b, [0, -0.012, 0], 0, 0.9, false); },
  tastecrust(b) { notebook(b, 'crust'); }, tastesoft(b) { notebook(b, 'soft'); },
  tastecrusthalf(b) { notebook(b, 'crust_half'); }, tastecrustdate(b) { notebook(b, 'crust_date'); }, tastesofthalf(b) { notebook(b, 'soft_half'); }, tastesoftdate(b) { notebook(b, 'soft_date'); },
};
