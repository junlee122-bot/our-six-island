// What the residents are at for their own sake (godot/life.gd, design paper 54). Real sizes in metres. What is held hangs from the hand that holds it at [0, 0, 0], front toward +z; what stands sits on y 0.
import * as T from 'three';
import { box, cyl, ball, lathe, sweep } from '../kit.js';
const PI = Math.PI, OAT = '#d9c9aa', LINING = '#55636b', DARK = '#4a3b33', OAK = '#c79a6c', NUT = '#8a6245', COPPER = '#c98556', CREAM = '#fbf1de', SAGE = '#93a581', WINE = '#a8505a';
/** The same builder, for a thing that has to be read across a room: everything a little larger than life. */
const big = (b, k) => ({ add(g, col, t = {}, ...more) { g.scale(k, k, k); b.add(g, col, { ...t, p: (t.p ?? [0, 0, 0]).map((v) => v * k) }, ...more); return this; } });
/** How the cloth hangs: round the chest, and in two soft folds at the cut edge below. */
const hang = (x, y) => -1.9 * (x + 0.05) ** 2 + 0.011 * Math.sin(x * 46 + 1) * Math.max(0, 0.05 - y) / 0.13 + 0.004 * Math.sin(y * 30 + x * 20);
const onit = (x, y, z = 0) => [x, y, z + hang(x, y)];
/** Cloth between two edges, each an x for every y: thin at its rim, and round enough within to be wool and no board. */
const cloth = (left, right, y0, y1, h, z = 0) => {
  const n = 22, m = 22, P = [], I = [], W = n + 1, N = W * (m + 1);
  for (const s of [1, -1]) for (let j = 0; j <= m; j++) for (let i = 0; i <= n; i++) { const u = i / n, v = j / m, y0_ = y0 + (y1 - y0) * v, x = left(y0_) + (right(y0_) - left(y0_)) * u, e = Math.min(1, Math.min(u, 1 - u, v, 1 - v) * 9), y = y0_ + 0.012 * Math.sin(u * 2.6) * v - 0.006 * Math.sin(u * 7) * (1 - v); P.push(x, y, z + hang(x, y) + s * h * 0.5 * Math.sqrt(1 - (1 - e) ** 2)); }
  for (const s of [0, 1]) for (let j = 0; j < m; j++) for (let i = 0; i < n; i++) { const a = s * N + j * W + i, q = [a, a + 1, a + W, a + 1, a + W + 1, a + W]; I.push(...(s ? q.reverse() : q)); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setIndex(I); g.computeVertexNormals(); return g;
};
/** One front of a coat to practise on, cut off at the ribs: the edge with its last buttons, turned out so far that the lining shows, and in that the hole. */
const seam = (b, knot) => {
  const fold = (y) => -0.085 + y * 0.26;
  b.add(cloth(() => -0.15, (y) => 0.026 - Math.max(0, y - 0.05) * 0.5, -0.085, 0.125, 0.014), OAT).add(cloth(() => -0.152, fold, -0.083, 0.122, 0.012, 0.012), LINING);
  b.add(sweep([[-0.15, 0.124], [-0.1, 0.14], [-0.05, 0.137], [-0.006, 0.118]].map(([x, y]) => onit(x, y, 0.004)), 0.0135, { n: 10 }), OAT).add(sweep([-0.084, -0.03, 0.03, 0.08, 0.126].map((y) => onit(fold(y), y, 0.014)), 0.0062, { n: 8 }), OAT);
  for (let i = 0; i < 9; i++) b.add(box(0.0022, 0.009, 0.002, 0.0006), NUT, { p: onit(0.013 - Math.max(0, i * 0.02 - 0.12) * 0.5, -0.07 + i * 0.02, 0.0075) });
  for (const y of [0.07, -0.01]) { const at = (dx, dz) => onit(-0.024, y, dz).map((v, i) => (i ? v : v + dx)); b.add(cyl(0.0155, 0.0155, 0.007, 26).rotateX(PI / 2), DARK, { p: at(0, 0.0105) }, 'gloss').add(new T.TorusGeometry(0.0135, 0.0024, 7, 24), DARK, { p: at(0, 0.014) }, 'gloss'); for (const s of [-1, 1]) b.add(cyl(0.002, 0.002, 0.003, 8).rotateX(PI / 2), CREAM, { p: at(s * 0.0042, 0.0147) }); }
  b.add(box(0.03, 0.0046, 0.003, 0.0014), DARK, { p: onit(-0.105, 0.052, 0.0185), r: [0, 0.2, 0.1] }); for (const s of [-1, 1]) b.add(box(0.032, 0.0022, 0.0034, 0.001), OAT, { p: onit(-0.105, 0.052 + s * 0.0042, 0.0187), r: [0, 0.2, 0.1] });
  if (knot) { b.add(ball(0.0095, 14, 10), WINE, { p: onit(-0.083, 0.06, 0.021) }).add(ball(0.0068, 12, 9), WINE, { p: onit(-0.0865, 0.07, 0.0205) }); for (const s of [-1, 1]) b.add(sweep([onit(-0.083, 0.06, 0.022), onit(-0.083 + s * 0.008, 0.044, 0.024), onit(-0.083 + s * 0.011, 0.033, 0.021)], 0.0019, { n: 5 }), WINE); }
};
export const LIFE = {
  seam(b) { seam(b, false); }, seamknot(b) { seam(b, true); },
  /** A stool of the workroom that is not for sitting: thread, a pincushion, and room for the coat front when her hands are needed. */
  seamstool(b) {
    for (let i = 0; i < 3; i++) { const a = i * 2.094 + 0.5; b.add(cyl(0.015, 0.019, 0.47, 10), NUT, { p: [Math.cos(a) * 0.125, 0.235, Math.sin(a) * 0.125], r: [Math.sin(a) * 0.14, 0, -Math.cos(a) * 0.14] }); }
    b.add(cyl(0.2, 0.19, 0.035, 36), OAK, { p: [0, 0.48, 0] }).add(cyl(0.18, 0.18, 0.008, 36), '#e9d9c0', { p: [0, 0.5, 0] });
    b.add(cyl(0.022, 0.022, 0.006, 16), OAK, { p: [0.12, 0.507, 0.06] }).add(cyl(0.017, 0.017, 0.03, 16), WINE, { p: [0.12, 0.524, 0.06] }).add(cyl(0.022, 0.022, 0.006, 16), OAK, { p: [0.12, 0.542, 0.06] });
    b.add(ball(0.032, 18, 12), SAGE, { p: [0.1, 0.515, -0.07], s: [1, 0.72, 1] }); for (let i = 0; i < 4; i++) b.add(cyl(0.0011, 0.0011, 0.034, 5), '#dfe3e2', { p: [0.1 + Math.cos(i * 1.7) * 0.012, 0.546, -0.07 + Math.sin(i * 1.7) * 0.012], r: [0.2 * Math.sin(i * 2), 0, 0.3 * Math.cos(i * 2.4)] }, 'metal').add(ball(0.0042, 8, 6), ['#e9b84f', WINE, CREAM, '#6f94b8'][i], { p: [0.1 + Math.cos(i * 1.7) * 0.012 - 0.005 * Math.cos(i * 2.4), 0.563, -0.07 + Math.sin(i * 1.7) * 0.012 + 0.0034 * Math.sin(i * 2)] }, 'gloss');
  },
  /** By the round window: as high as a hand that lets go of a cup. */
  cupstand(b) {
    b.add(lathe([[0, 0], [0.15, 0], [0.15, 0.018], [0.05, 0.045], [0.026, 0.09], [0.024, 0.3], [0.034, 0.34], [0.024, 0.38], [0.026, 0.5], [0.07, 0.545], [0, 0.55]], 34), NUT); b.add(cyl(0.19, 0.18, 0.026, 44), OAK, { p: [0, 0.56, 0] }).add(new T.TorusGeometry(0.186, 0.009, 8, 48).rotateX(PI / 2), SAGE, { p: [0, 0.573, 0] });
  },
  /** What 뚜깡 makes for under it: wood with a copper hoop on three small feet, and one place left open, so that it says one thing and no more. */
  hush(b) {
    for (let i = 0; i < 3; i++) b.add(ball(0.008, 10, 8), DARK, { p: [Math.cos(i * 2.094 + 0.5) * 0.042, 0.006, Math.sin(i * 2.094 + 0.5) * 0.042], s: [1, 0.75, 1] });
    b.add(cyl(0.062, 0.058, 0.014, 40), NUT, { p: [0, 0.0175, 0] }).add(new T.TorusGeometry(0.0615, 0.0052, 9, 44, PI * 1.84).rotateX(PI / 2).rotateY(0.4), COPPER, { p: [0, 0.021, 0] }, 'metal').add(cyl(0.04, 0.04, 0.002, 30), '#a57c56', { p: [0, 0.0255, 0] });
  },
  /** And what 차롱 finds by herself: a thin cloth folded once, and laid two fingers in from the edge. */
  hushcloth(b) { b.add(box(0.135, 0.008, 0.12, 0.003, 2), '#dfe7df', { p: [0, 0.004, 0], r: [0, 0.16, 0] }).add(box(0.13, 0.007, 0.114, 0.003, 2), '#e9efe7', { p: [0.002, 0.0115, 0.001], r: [0, 0.2, 0] }).add(box(0.13, 0.0012, 0.006, 0.0005), SAGE, { p: [0.011, 0.0155, 0.045], r: [0, 0.2, 0] }); },
  /** A mandarin being peeled in one go: what is open already, and the peel that hangs from it in a curl. */
  mandarin(b) {
    b = big(b, 1.45);
    b.add(ball(0.031, 22, 16), '#f0973a', { p: [0, 0, 0], s: [1, 0.86, 1] }); for (let i = 0; i < 9; i++) { const a = i * 0.698; b.add(ball(0.0125, 10, 8), '#f6b456', { p: [Math.cos(a) * 0.0165, 0.014, Math.sin(a) * 0.0165], s: [0.8, 1.15, 0.8] }); }
    b.add(sweep(Array.from({ length: 26 }, (_, i) => { const a = i * 0.42, u = i / 25; return [Math.cos(a) * (0.031 - u * 0.004), 0.006 - u * 0.088, Math.sin(a) * (0.031 - u * 0.004)]; }), 0.0058, { n: 8 }), '#f0973a').add(ball(0.0036, 8, 6), '#7a8f4a', { p: [0, 0.029, 0] });
  },
  /** A bird folded from wrapping paper, one wing a little short. */
  paperbird(b) {
    b = big(b, 1.75);
    const P = '#9fbfc8', Q = '#7fa3ae'; b.add(box(0.012, 0.024, 0.07, 0.003), Q, { p: [0, 0, 0] });
    for (const s of [-1, 1]) b.add(box(s > 0 ? 0.052 : 0.066, 0.0022, 0.044, 0.0008), P, { p: [s * (s > 0 ? 0.029 : 0.036), 0.016, -0.002], r: [0.08, 0, s * 0.42] });
    b.add(box(0.007, 0.03, 0.01, 0.002), P, { p: [0, 0.018, 0.04], r: [0.6, 0, 0] }).add(box(0.005, 0.007, 0.02, 0.0015), Q, { p: [0, 0.031, 0.054], r: [0.35, 0, 0] }).add(box(0.006, 0.006, 0.036, 0.001), P, { p: [0, 0.014, -0.048], r: [-0.55, 0, 0] });
  },
  /** A pompom of wool, not quite round yet. */
  pompom(b) {
    b = big(b, 1.35);
    b.add(ball(0.03, 18, 14), '#a8505a', { p: [0, 0, 0] }); for (let i = 0; i < 90; i++) { const y = 1 - (i + 0.5) / 45, r = Math.sqrt(1 - y * y), a = i * 2.39996; b.add(ball(0.0072, 7, 5), i % 7 === 3 ? '#f2e6d0' : '#b55c65', { p: [Math.cos(a) * r * 0.031, y * 0.031, Math.sin(a) * r * 0.031] }); }
  },
  /** What thirty stamps bring (godot/gift_page.gd): a small box on a low stand, its lid a finger's breadth open, and before it a shelf for one stamp. The stamp itself is laid on by the game. */
  stampbox(b) {
    for (const x of [-0.165, 0.165]) for (const z of [-0.105, 0.105]) b.add(cyl(0.017, 0.012, 0.15, 12), NUT, { p: [x, 0.075, z] });
    b.add(box(0.42, 0.024, 0.3, 0.008), NUT, { p: [0, 0.16, 0] }).add(box(0.38, 0.215, 0.235, 0.012), OAK, { p: [0, 0.28, -0.022] });
    for (const s of [-1, 1]) for (let i = 0; i < 4; i++) b.add(box(0.004, 0.026, 0.03, 0.001), NUT, { p: [s * 0.1905, 0.205 + i * 0.05, 0.081] });
    b.add(box(0.19, 0.176, 0.006, 0.004), NUT, { p: [0, 0.279, 0.097] }).add(box(0.168, 0.154, 0.006, 0.002), '#f6ead0', { p: [0, 0.279, 0.0995] });
    b.add(box(0.2, 0.012, 0.034, 0.004), NUT, { p: [0, 0.184, 0.113] });
    b.add(box(0.4, 0.028, 0.255, 0.01), '#b98a5c', { p: [0, 0.409, -0.018], r: [-0.07, 0, 0] }).add(box(0.34, 0.005, 0.2, 0.002), OAK, { p: [0, 0.4245, -0.019], r: [-0.07, 0, 0] });
    for (const x of [-0.11, 0.11]) b.add(cyl(0.008, 0.008, 0.05, 12).rotateZ(PI / 2), '#c9a24e', { p: [x, 0.393, -0.143] }, 'gloss');
    b.add(box(0.03, 0.026, 0.008, 0.003), '#c9a24e', { p: [0, 0.404, 0.112] }, 'gloss').add(ball(0.0075, 12, 9), '#c9a24e', { p: [0, 0.394, 0.119] }, 'gloss');
    for (const x of [-0.165, 0.165]) for (const z of [-0.105, 0.105]) b.add(cyl(0.015, 0.015, 0.004, 12), '#a8505a', { p: [x, 0.002, z] });
  },
  /** The notebook in the cover of twenty stamps, shut: two lines, one of each half. */
  wavebook(b) {
    const TEAL = '#3f8f8b', LINE = '#f4ead2';
    b.add(box(0.172, 0.232, 0.006, 0.004), TEAL, { p: [0, 0, 0.015] }).add(box(0.172, 0.232, 0.006, 0.004), TEAL, { p: [0, 0, -0.015] }).add(box(0.16, 0.22, 0.026, 0.002), '#f7efdc', { p: [0.003, 0, 0] }).add(box(0.008, 0.232, 0.034, 0.004), '#357c78', { p: [-0.084, 0, 0] });
    for (const y of [-0.05, -0.072]) b.add(sweep(Array.from({ length: 25 }, (_, i) => [-0.078 + i * 0.00655, y + 0.0065 * Math.sin(i * 0.785 + (y < -0.06 ? 1.6 : 0)), 0.0183]), 0.0022, { n: 6 }), LINE);
    b.add(box(0.07, 0.03, 0.002, 0.001), LINE, { p: [0, 0.055, 0.0182] });
  },
};
