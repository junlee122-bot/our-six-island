// What hangs over the fire in the hall and stands about it (godot/hearth.gd): the kettle of every day, the pot of a January evening, what goes into it, and the slate that remembers.
// Real sizes in metres, on y 0; what hangs is built where it hangs.
import * as T from 'three';
import { box, cyl, ball, cap, lathe, sweep } from '../kit.js';
const PI = Math.PI, IRON = '#50565e', DARK = '#4c5158', BRASS = '#d9a441', OAK = '#c39a6b', NUT = '#8a6245', CARROT = '#ef8f45', LEAF = '#7fae52', SNOW = '#fbf6ec', STRAW = '#d9b77c';
const weave = (b, r, h) => { b.add(lathe([[0, 0], [r * 0.82, 0], [r * 0.9, h * 0.3], [r, h], [r * 0.9, h], [r * 0.8, h * 0.35], [0, 0.03]], 30), STRAW); for (let j = 0; j < 4; j++) b.add(new T.TorusGeometry(r * (0.86 + 0.045 * j) + 0.004, 0.011, 6, 30).rotateX(PI / 2), j % 2 ? '#c99f62' : '#e6ca95', { p: [0, h * (0.14 + 0.24 * j), 0] }); b.add(new T.TorusGeometry(r * 0.96, 0.02, 8, 34).rotateX(PI / 2), '#b98a52', { p: [0, h, 0] }); };
const stand = (b, h) => { b.add(cyl(0.2, 0.2, 0.035, 34), OAK, { p: [0, h, 0] }); for (let i = 0; i < 3; i++) { const a = i * 2 * PI / 3 + 0.4; b.add(sweep([[Math.cos(a) * 0.13, h, Math.sin(a) * 0.13], [Math.cos(a) * 0.19, 0, Math.sin(a) * 0.19]], 0.019, { n: 8 }), NUT); } };
const carrot = (b, p, r, s = 1) => { b.add(lathe([[0, 0], [0.012, 0.01], [0.034, 0.12], [0.036, 0.15], [0.02, 0.165], [0, 0.166]], 16), CARROT, { p, r, s }); };
export const HEARTH = {
  /** The kettle that hangs there all year. */
  hallkettle(b) {
    b.add(lathe([[0, 0], [0.14, 0.01], [0.22, 0.12], [0.2, 0.22], [0.1, 0.27], [0, 0.28]], 26), IRON, { p: [0, 0.78, 0] }).add(ball(0.03, 9, 7), BRASS, { p: [0, 1.08, 0] }, 'metal');
    b.add(sweep([[0.19, 0.93, 0], [0.32, 1.0, 0], [0.34, 1.07, 0]], 0.03, { n: 7 }), IRON).add(sweep([[-0.17, 1.0, 0], [-0.1, 1.17, 0], [0.1, 1.17, 0], [0.17, 1.0, 0]], 0.015, { n: 6 }), IRON);
  },
  /** A round-bellied pot for nine, with the soup standing at y 0.755. */
  souppot(b) {
    b.add(lathe([[0, 0.47], [0.16, 0.475], [0.28, 0.54], [0.325, 0.66], [0.31, 0.78], [0.335, 0.815], [0.345, 0.83], [0.318, 0.835], [0.3, 0.815], [0.295, 0.78], [0.3, 0.7], [0, 0.6]], 48), IRON);
    b.add(new T.TorusGeometry(0.327, 0.007, 7, 48).rotateX(PI / 2), BRASS, { p: [0, 0.7, 0] }, 'metal');
    for (const s of [-1, 1]) b.add(new T.TorusGeometry(0.03, 0.01, 7, 18), DARK, { p: [s * 0.335, 0.8, 0], r: [0, PI / 2, 0] }, 'metal');
    b.add(sweep([[-0.335, 0.815, 0], [-0.3, 0.98, 0], [-0.14, 1.09, 0], [0, 1.115, 0], [0.14, 1.09, 0], [0.3, 0.98, 0], [0.335, 0.815, 0]], 0.012, { n: 26 }), DARK, {}, 'metal');
    b.add(lathe([[0, 0.752], [0.2, 0.754], [0.29, 0.756], [0.297, 0.762]], 48), '#e2b56f'); b.add(new T.TorusGeometry(0.17, 0.004, 5, 40).rotateX(PI / 2), '#efcd92', { p: [0.03, 0.756, 0.02], s: [1, 0.4, 0.86] }); b.add(new T.TorusGeometry(0.08, 0.0035, 5, 30).rotateX(PI / 2), '#efcd92', { p: [-0.05, 0.756, -0.03], s: [1, 0.4, 0.8] });
    for (let i = 0; i < 9; i++) { const a = i * 2.4, r = 0.06 + 0.2 * ((i * 0.37) % 1); b.add(ball(0.009, 8, 5), LEAF, { p: [Math.cos(a) * r, 0.757, Math.sin(a) * r], s: [1.4, 0.3, 0.8], r: [0, a, 0] }); }
  },
  /** One piece of carrot, one half moon of radish: these go in, and are seen to float. */
  soupcarrot(b) { b.add(cyl(0.034, 0.036, 0.024, 20), CARROT, { p: [0, 0.012, 0] }); b.add(cyl(0.013, 0.013, 0.003, 14), '#f8b273', { p: [0, 0.0245, 0] }); },
  soupradish(b) { const s = new T.Shape(); s.absarc(0, 0, 0.046, 0, PI, false); s.lineTo(0.046, 0); b.add(new T.ExtrudeGeometry(s, { depth: 0.02, bevelEnabled: true, bevelSize: 0.004, bevelThickness: 0.004, bevelSegments: 2, curveSegments: 18 }).rotateX(-PI / 2), SNOW, { p: [0, 0.004, 0.018] }); b.add(new T.TorusGeometry(0.036, 0.0025, 5, 18, PI).rotateX(-PI / 2), '#dfe9c8', { p: [0, 0.03, 0.018] }); },
  /** Two baskets on little stands by the way in. */
  carrotbasket(b) { stand(b, 0.36); const k = b; const at = 0.38; const B = { add: (g, c, o = {}, m) => k.add(g, c, { ...o, p: [(o.p ?? [0, 0, 0])[0], (o.p ?? [0, 0, 0])[1] + at, (o.p ?? [0, 0, 0])[2]] }, m) }; weave(B, 0.17, 0.12);
    for (const [x, z, a, t] of [[-0.05, 0.02, 0.3, 1.2], [0.05, 0.03, 2.4, 1.25], [0, -0.05, 4.2, 1.15], [0.02, 0.0, 5.4, 1.0], [-0.03, 0.06, 1.4, 1.1]]) { const d = [Math.sin(a) * 0.08, 0, Math.cos(a) * 0.08]; carrot(B, [x - d[0], 0.125, z - d[2]], [t * Math.cos(a), 0, -t * Math.sin(a)], 1.05); }
    for (let i = 0; i < 6; i++) { const a = i * 1.05; B.add(cap(0.006, 0.09, 5), LEAF, { p: [Math.cos(a) * 0.1, 0.17, Math.sin(a) * 0.1], r: [Math.sin(a) * 0.8, 0, -Math.cos(a) * 0.8] }); } },
  radishbasket(b) { stand(b, 0.36); const at = 0.38, B = { add: (g, c, o = {}, m) => b.add(g, c, { ...o, p: [(o.p ?? [0, 0, 0])[0], (o.p ?? [0, 0, 0])[1] + at, (o.p ?? [0, 0, 0])[2]] }, m) }; weave(B, 0.17, 0.12);
    for (const [x, z, a] of [[-0.06, 0.03, 0.4], [0.06, 0.02, 2.0], [0.0, -0.07, 3.6]]) { B.add(lathe([[0, 0], [0.02, 0.01], [0.056, 0.07], [0.058, 0.12], [0.03, 0.15], [0, 0.152]], 20), SNOW, { p: [x, 0.07, z], r: [0.5 * Math.cos(a), 0, -0.5 * Math.sin(a)] }); B.add(ball(0.035, 12, 8), '#b9cf8d', { p: [x + 0.06 * Math.sin(a), 0.205, z + 0.06 * Math.cos(a)], s: [1, 0.5, 1] }); for (let i = 0; i < 4; i++) { const q = a + (i - 1.5) * 0.5; B.add(cap(0.007, 0.08, 5), LEAF, { p: [x + 0.085 * Math.sin(q), 0.245, z + 0.085 * Math.cos(q)], r: [0.6 * Math.cos(q), 0, -0.6 * Math.sin(q)] }); } } },
  /** A slate on two legs, for what was in the pot and how many bowls. The front looks to +z, leaning back a little. */
  hallslate(b) { for (const s of [-1, 1]) { b.add(box(0.035, 0.86, 0.03, 0.01), NUT, { p: [s * 0.27, 0.43, 0], r: [-0.14, 0, 0] }); b.add(box(0.03, 0.8, 0.025, 0.01), NUT, { p: [s * 0.27, 0.4, -0.16], r: [0.2, 0, 0] }); } b.add(box(0.58, 0.5, 0.022, 0.012, 2), OAK, { p: [0, 0.58, -0.012], r: [-0.14, 0, 0] }); b.add(box(0.5, 0.42, 0.012, 0.006), '#46554f', { p: [0, 0.582, 0.0025], r: [-0.14, 0, 0] }); b.add(cap(0.008, 0.045, 6).rotateZ(PI / 2), SNOW, { p: [0.16, 0.345, 0.055] }); b.add(box(0.4, 0.016, 0.05, 0.006), NUT, { p: [0, 0.33, 0.05] }); },
};
/** Two poles and a line under the cherry trees, a mat with petals on it, and what is hung up there (godot/spring.gd). */
export const SPRING = {
  linepole(b) { b.add(cyl(0.035, 0.045, 2.08, 14), NUT, { p: [0, 1.04, 0] }).add(ball(0.055, 14, 10), BRASS, { p: [0, 2.1, 0] }, 'metal').add(cyl(0.13, 0.17, 0.07, 22), '#b9ab98', { p: [0, 0.035, 0] }); b.add(new T.TorusGeometry(0.045, 0.012, 7, 18).rotateX(PI / 2), '#8a6f58', { p: [0, 1.98, 0] }); b.add(sweep([[0.03, 1.95, 0.04], [0.06, 1.8, 0.06], [0.03, 1.66, 0.05]], 0.012, { n: 8 }), '#f2a6b8'); b.add(sweep([[-0.02, 1.95, 0.045], [-0.06, 1.84, 0.065], [-0.07, 1.74, 0.06]], 0.012, { n: 8 }), '#f2a6b8'); },
  /** Its upper edge at the origin, where the pegs hold it. */
  hanky(b) { b.add(box(0.47, 0.47, 0.006, 0.01, 2), '#fffaf1', { p: [0, -0.255, 0] }); for (const [x, y, w, h] of [[0, -0.03, 0.45, 0.012], [0, -0.48, 0.45, 0.012], [-0.225, -0.255, 0.012, 0.45], [0.225, -0.255, 0.012, 0.45]]) b.add(box(w, h, 0.009, 0.003), '#ecb9c1', { p: [x, y, 0] }); for (const s of [-1, 1]) b.add(box(0.018, 0.075, 0.03, 0.005), OAK, { p: [s * 0.17, -0.012, 0] }); },
  wingbody(b) { b.add(ball(0.013, 12, 10), '#6b5141', { s: [1, 5.6, 1] }); for (const s of [-1, 1]) { b.add(sweep([[0, 0.066, 0], [s * 0.014, 0.1, 0.002], [s * 0.034, 0.122, 0.004]], 0.0024, { n: 8 }), '#6b5141'); b.add(ball(0.0055, 8, 6), '#6b5141', { p: [s * 0.035, 0.123, 0.004] }); } },
  foldmat(b) {
    b.add(box(2.1, 0.022, 1.45, 0.01, 2), '#dfe6cf', { p: [0, 0.012, 0] }); for (const s of [-1, 1]) for (let i = 0; i < 2; i++) b.add(box(2.1, 0.004, 0.05, 0.001), i ? '#f2a6b8' : '#fffaf1', { p: [0, 0.024, s * (0.6 - i * 0.1)] });
    b.add(box(0.74, 0.05, 0.44, 0.02, 2), OAK, { p: [0, 0.19, -0.1] }); for (const [x, z] of [[-0.3, 0.06], [0.3, 0.06], [-0.3, -0.26], [0.3, -0.26]]) b.add(cyl(0.02, 0.016, 0.17, 10), NUT, { p: [x, 0.09, z] });
    b.add(box(0.3, 0.01, 0.3, 0.004), '#fffaf1', { p: [-0.13, 0.221, -0.1], r: [0, 0.12, 0] }); for (let i = 0; i < 4; i++) b.add(box(0.17, 0.012, 0.17, 0.005), ['#fffaf1', '#fbe3e4', '#fffaf1', '#eef0d8'][i], { p: [-0.72, 0.032 + i * 0.013, 0.15], r: [0, 0.2 + i * 0.05, 0] });
    b.add(lathe([[0, 0], [0.1, 0], [0.135, 0.07], [0.125, 0.07], [0.095, 0.015], [0, 0.015]], 28), STRAW, { p: [0.2, 0.215, -0.1] }); const C = ['#f6b3c4', '#f29fb8', '#f2c14a', '#a493da', '#93bd6c']; for (let i = 0; i < 46; i++) { const a = i * 2.4, r = 0.1 * Math.sqrt((i % 23) / 23); b.add(ball(0.02, 7, 5), C[i % 5 === 0 ? 1 : i % 5], { p: [0.2 + Math.cos(a) * r, 0.255 + 0.02 * ((i * 0.37) % 1) + (i > 23 ? 0.012 : 0), -0.1 + Math.sin(a) * r], s: [1, 0.24, 0.72], r: [Math.sin(i) * 0.5, a, Math.cos(i * 2) * 0.5] }); }
    for (let i = 0; i < 15; i++) { const a = i * 2.4, r = 0.3 + 0.5 * ((i * 0.61) % 1); b.add(ball(0.022, 7, 5), C[i % 2], { p: [Math.cos(a) * r * 1.2, 0.03, 0.15 + Math.sin(a) * r * 0.6], s: [1, 0.14, 0.7], r: [0, a, 0] }); }
    for (const s of [-1, 1]) b.add(ball(0.2, 20, 10), s < 0 ? '#f2a6b8' : '#8fb3c9', { p: [s * 0.42, 0.075, 0.42], s: [1, 0.3, 1] });
  },
};
/** The paper table by the fishing hut and the small lamps on the bay (godot/lights.gd). */
export const SUMMER = {
  lightstand(b) {
    b.add(box(1.16, 0.045, 0.62, 0.018, 2), OAK, { p: [0, 0.6, 0] }); for (const [x, z] of [[-0.5, 0.22], [0.5, 0.22], [-0.5, -0.22], [0.5, -0.22]]) b.add(cyl(0.024, 0.03, 0.59, 10), NUT, { p: [x, 0.295, z] }); b.add(box(1.0, 0.03, 0.03, 0.008), NUT, { p: [0, 0.2, -0.22] });
    b.add(box(1.2, 0.012, 0.3, 0.004), '#3f7f8c', { p: [0, 0.628, 0] }); for (const s of [-1, 1]) b.add(box(0.012, 0.2, 0.3, 0.004), '#3f7f8c', { p: [s * 0.6, 0.53, 0] });
    b.add(lathe([[0, 0], [0.1, 0], [0.19, 0.06], [0.21, 0.12], [0.195, 0.12], [0.175, 0.065], [0, 0.05]], 36), '#e9e2d2', { p: [-0.24, 0.634, 0.02] }).add(cyl(0.186, 0.186, 0.006, 36), '#4d93a8', { p: [-0.24, 0.732, 0.02] });
    for (let i = 0; i < 6; i++) b.add(box(0.19, 0.005, 0.19, 0.002), ['#fffaf1', '#f9d5cf', '#fffaf1', '#cfe8e4', '#fffaf1', '#fbe6b4'][i], { p: [0.22, 0.637 + i * 0.006, 0.05], r: [0, 0.1 + i * 0.06, 0] });
    for (let i = 0; i < 3; i++) { const h = 0.13 - i * 0.025; b.add(cyl(0.022, 0.026, h, 12), '#fdf6e6', { p: [0.42 + (i % 2) * 0.06, 0.634 + h / 2, -0.14 + i * 0.09] }); b.add(ball(0.012, 8, 8), '#ffcf7a', { p: [0.42 + (i % 2) * 0.06, 0.65 + h, -0.14 + i * 0.09], s: [1, 1.7, 1] }); }
    b.add(cyl(0.018, 0.02, 1.15, 10), NUT, { p: [-0.5, 1.1, -0.24] }).add(cyl(0.018, 0.02, 1.15, 10), NUT, { p: [0.5, 1.1, -0.24] }).add(cyl(0.013, 0.013, 1.1, 8), NUT, { p: [0, 1.62, -0.24], r: [0, 0, PI / 2] });
    for (const [x, c] of [[-0.3, '#ff9a8a'], [0, '#5cc7bc'], [0.3, '#f5c25a']]) b.add(cyl(0.003, 0.003, 0.12, 5), '#8a6f58', { p: [x, 1.56, -0.24] }).add(box(0.15, 0.17, 0.008, 0.004), '#fffaf1', { p: [x, 1.42, -0.24] }).add(new T.TorusGeometry(0.045, 0.012, 7, 22), c, { p: [x, 1.42, -0.232] });
  },
  /** The morning after the last evening: what flew up, stood in a pail of sea water, and scraps of its paper on the ground. */
  lightpail(b) {
    b.add(lathe([[0, 0], [0.13, 0], [0.135, 0.01], [0.185, 0.3], [0.195, 0.31], [0.18, 0.31], [0.13, 0.03], [0, 0.03]], 34), '#6f8f9b'); for (const y of [0.09, 0.24]) b.add(new T.TorusGeometry(0.135 + 0.055 * (y / 0.3), 0.007, 6, 34).rotateX(PI / 2), '#58747f', { p: [0, y, 0] }); b.add(cyl(0.168, 0.168, 0.005, 34), '#4d93a8', { p: [0, 0.225, 0] });
    b.add(sweep([[-0.19, 0.3, 0], [-0.2, 0.2, 0.09], [-0.09, 0.12, 0.2], [0.09, 0.12, 0.2], [0.2, 0.2, 0.09], [0.19, 0.3, 0]], 0.006, { n: 24 }), '#58747f');
    for (const [x, z, a, l, c] of [[-0.07, 0.02, 0.24, 0.36, '#ff9a8a'], [0.05, -0.05, -0.16, 0.42, '#5cc7bc'], [0.07, 0.06, -0.34, 0.31, '#f5c25a']]) { b.add(cyl(0.026, 0.026, l, 16), '#fbf3e2', { p: [x - a * 0.12, 0.09 + l / 2, z], r: [0, 0, a] }); b.add(cyl(0.0275, 0.0275, 0.05, 16), c, { p: [x - a * 0.12 - Math.sin(a) * l * 0.3, 0.09 + l * 0.8, z], r: [0, 0, a] }); b.add(cyl(0.021, 0.021, 0.006, 14), '#4a4440', { p: [x - a * 0.12 - Math.sin(a) * l * 0.5, 0.09 + l / 2 + Math.cos(a) * l * 0.5, z], r: [0, 0, a] }); }
    for (let i = 0; i < 11; i++) { const a = i * 2.4, r = 0.3 + 0.34 * ((i * 0.61) % 1); b.add(box(0.05, 0.003, 0.034, 0.001), ['#ff9a8a', '#5cc7bc', '#f5c25a', '#fffaf1'][i % 4], { p: [Math.cos(a) * r, 0.006, Math.sin(a) * r], r: [0, a * 1.7, 0.08 * Math.sin(i)] }); }
  },
  waterlamp(b) { b.add(cyl(0.17, 0.12, 0.05, 6), OAK, { p: [0, 0.03, 0] }); for (let i = 0; i < 6; i++) { const a = (i / 6) * PI * 2; b.add(box(0.012, 0.26, 0.012, 0.003), NUT, { p: [Math.cos(a) * 0.14, 0.18, Math.sin(a) * 0.14] }); } b.add(new T.TorusGeometry(0.14, 0.008, 6, 6).rotateX(PI / 2), NUT, { p: [0, 0.31, 0] }); },
};
