// Vinyl-toy people: one shared skeleton and one set of motions. A person is
// a spec (size, colours, hair, clothes, props) hung on the same joints.
import * as T from 'three';
import { clay, Builder, box, cyl, ball, cap, lathe, blob, sweep, clamp, lerp, signTexture, smoothen } from './kit.js';

const HR = 0.36;
const headShape = (g) => {
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    let x = p.getX(i), y = p.getY(i), z = p.getZ(i);
    const t = Math.max(0, -y / HR); // narrower, softer chin
    x *= 1 - 0.17 * t * t; z *= 1 - 0.12 * t * t;
    p.setXYZ(i, x * 1.0, y * 1.02, z * 0.96);
  }
  g.computeVertexNormals(); return g;
};

function face(spec) {
  const S = 512, eyes = (g, mode) => {
    const { iris = '#3a2a24', brow = '#241c1c', browW = 11, lash = '#1d1718', eyeY = 268, gap = 86, blush = 'rgba(236,124,104,.34)', rx = 35, ry = 45 } = spec;
    for (const d of [-1, 1]) {
      const x = 256 + d * gap;
      g.fillStyle = blush; g.beginPath(); g.ellipse(x + d * 30, eyeY + 70, 34, 18, 0, 0, 7); g.fill();
      g.strokeStyle = brow; g.lineWidth = browW; g.lineCap = 'round';
      g.beginPath(); g.moveTo(x - d * 34, eyeY - ry - 20 + (spec.browTilt ?? 4)); g.quadraticCurveTo(x + d * 4, eyeY - ry - 34, x + d * 40, eyeY - ry - 16); g.stroke();
      if (mode === 'open') {
        g.fillStyle = '#fdfdf9'; g.beginPath(); g.ellipse(x, eyeY, rx, ry, 0, 0, 7); g.fill();
        const gr = g.createLinearGradient(0, eyeY - ry, 0, eyeY + ry); gr.addColorStop(0, '#120c0d'); gr.addColorStop(0.5, iris); gr.addColorStop(1, spec.iris2 ?? iris);
        g.fillStyle = gr; g.beginPath(); g.ellipse(x - d * 3, eyeY + 3, rx * 0.8, ry * 0.88, 0, 0, 7); g.fill();
        g.fillStyle = '#140d0e'; g.beginPath(); g.ellipse(x - d * 3, eyeY + 2, rx * 0.4, ry * 0.48, 0, 0, 7); g.fill();
        g.fillStyle = '#fff'; g.beginPath(); g.ellipse(x - 11, eyeY - 16, 10, 13, 0, 0, 7); g.fill(); g.beginPath(); g.arc(x + 11, eyeY + 20, 5.5, 0, 7); g.fill();
        g.strokeStyle = lash; g.lineWidth = 11; g.beginPath(); g.ellipse(x, eyeY - 1, rx + 2, ry, 0, Math.PI * 1.06, Math.PI * 1.94); g.stroke();
        g.lineWidth = 9; g.beginPath(); g.moveTo(x + d * rx, eyeY - 15); g.lineTo(x + d * (rx + 11), eyeY - 24); g.stroke();
      } else {
        g.strokeStyle = lash; g.lineWidth = 12; g.beginPath();
        if (mode === 'smile') g.ellipse(x, eyeY + 18, rx, 30, 0, Math.PI * 1.08, Math.PI * 1.92); else g.ellipse(x, eyeY - 2, rx, 20, 0, Math.PI * 0.1, Math.PI * 0.9);
        g.stroke();
      }
    }
    if (spec.mouth !== false) {
      g.strokeStyle = '#7c3a33'; g.lineWidth = 7; g.lineCap = 'round'; g.beginPath();
      if (mode === 'smile') { g.fillStyle = '#8c2f2f'; g.moveTo(224, eyeY + 78); g.quadraticCurveTo(256, eyeY + 122, 288, eyeY + 78); g.closePath(); g.fill(); g.stroke(); }
      else { g.moveTo(238, eyeY + 82); g.quadraticCurveTo(256, eyeY + 94, 274, eyeY + 82); g.stroke(); }
    }
  };
  return Object.fromEntries(['open', 'blink', 'smile'].map((m) => [m, signTexture(S, S, (g) => eyes(g, m))]));
}

/** A close cap of hair; `line(x)` is the hairline height across the brow. */
const scalp = (line, nape, [sx, sy, sz] = [1.05, 1.1, 1.08]) => {
  const g = new T.SphereGeometry(HR, 76, 60), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i) / HR, y = p.getY(i) / HR, z = p.getZ(i) / HR;
    const lim = lerp(nape, line(x), clamp((z + 0.28) * 3.2)), s = lerp(0.84, 1, clamp((y - lim) * 7 + 0.5));
    p.setXYZ(i, x * HR * sx * s, y * HR * (y > 0 ? sy : 1.02) * s, z * HR * sz * s);
  }
  return smoothen(g);
};
/** One strand of moulded hair: thick at the root, pointed, curved. */
const lock = (from, to, bulge, w) => {
  const a = new T.Vector3(...from), c = new T.Vector3(...to), m = a.clone().add(c).multiplyScalar(0.5).add(new T.Vector3(...bulge));
  const pts = []; for (let i = 0; i <= 7; i++) { const t = i / 7; pts.push(a.clone().multiplyScalar((1 - t) ** 2).addScaledVector(m, 2 * t * (1 - t)).addScaledVector(c, t * t)); }
  return sweep(pts, (t) => w * Math.sqrt(1 - t * 0.985) * (0.75 + 0.5 * Math.sin(t * 2.2)), { n: 7, ry: 0.62 });
};

export function makeFigure(spec) {
  const root = new T.Group(), body = new T.Group(); root.add(body);
  const M = {
    clay: clay({ vertexColors: true, roughness: 0.68 }, { snow: 0.12, wet: 0.35, grain: 0.35 }),
    metal: clay({ vertexColors: true, roughness: 0.34, metalness: 0.35 }, { snow: 0.1, wet: 0.2, grain: 0.2 }),
  };
  const J = {}, joint = (name, parent, x, y, z) => { const g = new T.Group(); g.name = name; g.position.set(x, y, z); parent.add(g); return (J[name] = g); };
  const fill = (g, fn) => { const b = new Builder(); fn(b); b.build(M, g); };
  const leg = spec.leg ?? 0.44, tor = spec.torso ?? 0.44, wide = spec.wide ?? 1;
  joint('hips', body, 0, leg, 0); joint('chest', J.hips, 0, 0.08, 0); joint('head', J.chest, 0, tor - 0.02, 0.01);
  for (const [n, d] of [['L', 1], ['R', -1]]) {
    joint('leg' + n, J.hips, d * 0.105 * wide, 0.02, 0); joint('shin' + n, J['leg' + n], 0, -leg * 0.48, 0);
    joint('arm' + n, J.chest, d * 0.2 * wide, tor - 0.13, 0); joint('fore' + n, J['arm' + n], 0, -0.17, 0); joint('hand' + n, J['fore' + n], 0, -0.17, 0);
  }
  // Head
  const skin = spec.skin ?? '#f6d2b8';
  fill(J.head, (b) => {
    b.add(headShape(new T.SphereGeometry(HR, 30, 24)), skin, { p: [0, 0.33, 0] });
    for (const d of [-1, 1]) b.add(ball(0.07, 10, 8), skin, { p: [d * 0.35, 0.28, 0.0], s: [0.5, 1, 0.8] });
    b.add(cyl(0.085, 0.1, 0.1, 10), skin, { p: [0, 0, 0] });
    b.add(ball(0.024, 10, 8), new T.Color(skin).offsetHSL(0, 0.05, -0.04), { p: [0, 0.262, 0.342], s: [1, 0.85, 0.8] });
    spec.hair(b, { HR, lock, blob, ball, sweep, box, cyl, lathe });
  });
  const maps = face(spec.face);
  const fg = new T.SphereGeometry(HR * 1.006, 30, 22, Math.PI * 0.5 - 1.05, 2.1, 0.5, 2.1);
  headShape(fg);
  const fm = clay({ map: maps.open, transparent: true, roughness: 0.6, polygonOffset: true, polygonOffsetFactor: -2 }, { snow: 0, wet: 0, grain: 0 });
  const fMesh = new T.Mesh(fg, fm); fMesh.name = 'face'; fMesh.position.y = 0.33; fMesh.receiveShadow = true; J.head.add(fMesh);
  // Body, arms and legs, then whatever the person wears over them.
  spec.wear({ J, fill, M, leg, tor, wide, skin, root, K: { box, cyl, ball, cap, lathe, blob, sweep, lock } });

  const st = { t: 0, phase: 0, v: 0, act: 'idle', mix: {}, blink: 2, smile: 0, look: 0, w: { walk: 0, sit: 0, dance: 0, fish: 0, wave: 0, eat: 0, hold: 0 } };
  const rot = (n, x, y = 0, z = 0) => J[n].rotation.set(x, y, z);
  function update(dt, { speed = 0, act = 'idle', hold = 0, lookY = 0 } = {}) {
    st.t += dt; const t = st.t, w = st.w, f = 1 - Math.exp(-dt * 10);
    st.v = lerp(st.v, speed, 1 - Math.exp(-dt * 12)); st.phase += st.v * dt * 3.35 / (spec.scale ?? 1);
    for (const k of ['sit', 'dance', 'fish', 'wave', 'eat']) w[k] = lerp(w[k], act === k ? 1 : 0, f);
    w.walk = clamp(st.v / 2.2); w.hold = lerp(w.hold, hold, f);
    const run = clamp((st.v - 3) / 2), p = st.phase, s = Math.sin(p), c = Math.cos(p), W = w.walk * (1 - w.sit), br = Math.sin(t * 2.1);
    const amp = (0.62 + 0.35 * run) * W;
    let L = [s * amp, -s * amp], K = [Math.max(0, -c) * (0.75 + 0.6 * run) * W, Math.max(0, c) * (0.75 + 0.6 * run) * W];
    let aL = [-s * amp * 0.9, 0, 0.13 + 0.05 * W], aR = [s * amp * 0.9, 0, -0.13 - 0.05 * W], fL = -(0.18 + 0.3 * W + 0.8 * run), fR = fL;
    let hy = Math.abs(c) * 0.035 * W - 0.012 * W, lean = 0.05 * W + 0.14 * run, tw = s * 0.12 * W, hx = 0, hz = 0, by = 0, bz = 0;
    const mix = (a, b, k) => a.map((v, i) => lerp(v, b[i], k));
    if (w.dance > 0.01) {
      const q = w.dance, b = t * 7.4, u = Math.sin(b), u2 = Math.sin(b / 2);
      hy += Math.abs(u) * 0.07 * q; tw += u2 * 0.4 * q; hz += u * 0.12 * q; bz += u2 * 0.07 * q;
      aL = mix(aL, [-2.35 + u * 0.35, 0, 0.55 + u2 * 0.4], q); aR = mix(aR, [-2.35 - u * 0.35, 0, -0.55 + u2 * 0.4], q);
      fL = lerp(fL, -0.6 - u * 0.4, q); fR = lerp(fR, -0.6 + u * 0.4, q);
      L = mix(L, [Math.max(0, u) * -0.55, Math.max(0, -u) * -0.55], q); K = mix(K, [Math.max(0, u) * 0.9, Math.max(0, -u) * 0.9], q);
    }
    if (w.wave > 0.01) { aR = mix(aR, [-2.75, 0, -0.45 + Math.sin(t * 11) * 0.22], w.wave); fR = lerp(fR, -0.35, w.wave); hz -= 0.08 * w.wave; }
    if (w.sit > 0.01) {
      L = mix(L, [-1.5, -1.5], w.sit); K = mix(K, [1.42 + br * 0.06, 1.42 - br * 0.06], w.sit); hy = lerp(hy, (spec.seat ?? 0.43) - leg, w.sit);
      aL = mix(aL, [-0.55, 0, 0.12], w.sit); aR = mix(aR, [-0.55, 0, -0.12], w.sit); fL = lerp(fL, -0.5, w.sit); fR = lerp(fR, -0.5, w.sit); lean *= 1 - w.sit;
    }
    if (w.fish > 0.01) { const j = Math.sin(t * 1.3) * 0.04; aL = mix(aL, [-0.95 + j, 0, -0.22], w.fish); aR = mix(aR, [-1.05 + j, 0, 0.16], w.fish); fL = lerp(fL, -0.6, w.fish); fR = lerp(fR, -0.5, w.fish); lean += 0.06 * w.fish; hx += 0.12 * w.fish; }
    if (w.eat > 0.01) { const m = Math.sin(t * 6) * 0.05; aR = mix(aR, [-1.35 + m, 0, 0.42], w.eat); fR = lerp(fR, -1.55, w.eat); aL = mix(aL, [-1.35 + m, 0, -0.42], w.eat); fL = lerp(fL, -1.55, w.eat); hx += 0.1 * w.eat + m; }
    if (w.hold > 0.01) { if (spec.holdR) { aR = mix(aR, spec.holdPose, w.hold); fR = lerp(fR, spec.holdFore, w.hold); } else { aL = mix(aL, spec.holdPose, w.hold); fL = lerp(fL, spec.holdFore, w.hold); } }
    rot('legL', L[0]); rot('legR', L[1]); rot('shinL', K[0]); rot('shinR', K[1]);
    rot('armL', ...aL); rot('armR', ...aR); rot('foreL', fL); rot('foreR', fR);
    J.hips.position.y = leg + hy; rot('hips', 0, tw * 0.5, bz); rot('chest', lean + br * 0.008, -tw, 0); J.chest.scale.setScalar(1 + br * 0.006);
    st.look = lerp(st.look, clamp(lookY, -1, 1), 1 - Math.exp(-dt * 6));
    rot('head', hx - lean * 0.7 + br * 0.012, st.look + tw * 0.4, hz + Math.sin(t * 0.7) * 0.02);
    st.blink -= dt; if (st.blink < -0.12) st.blink = 1.8 + Math.random() * 3;
    st.smile = Math.max(0, st.smile - dt);
    const want = act === 'dance' || act === 'eat' || st.smile > 0 ? maps.smile : st.blink < 0 ? maps.blink : maps.open;
    if (fm.map !== want) fm.map = want;
    spec.tick?.({ dt, t, v: st.v, phase: p, J, act, root });
    return { step: Math.floor(p / Math.PI) };
  }
  root.scale.setScalar(spec.scale ?? 1);
  return { root, J, maps, update, state: st, spec };
}

// ---------------------------------------------------------------- the friend
export function friend() {
  const hair = '#26222b', tee = '#f4f3ee', pants = '#2b2d38';
  const parts = {};
  const f = makeFigure({
    face: { iris: '#4b3126', iris2: '#8a5a3c', brow: '#2a2228', browW: 8 },
    hair(b, k) {
      b.add(scalp((x) => 0.42 - 0.75 * x * x, -0.62), hair, { p: [0, 0.335, -0.012] });
      const L = (a, c, bu, w) => b.add(k.lock(a, c, bu, w), hair, { p: [0, 0.33, 0] }, 'clay', 0.02);
      // Tousled fringe, side locks, crown and nape.
      for (const [x, tx, ty, w] of [[-0.24, -0.315, 0.06, 0.07], [-0.17, -0.215, 0.115, 0.075], [-0.08, -0.125, 0.105, 0.08], [0.0, -0.02, 0.135, 0.078], [0.08, 0.075, 0.105, 0.08], [0.17, 0.18, 0.13, 0.075], [0.24, 0.3, 0.07, 0.07]])
        L([x * 0.7, 0.335, 0.12], [tx, ty, Math.sqrt(0.133 - tx * tx) - 0.005], [0, 0.07, 0.11], w);
      for (const d of [-1, 1]) { L([d * 0.29, 0.22, 0.06], [d * 0.355, -0.06, 0.12], [d * 0.05, 0, 0.02], 0.06); L([d * 0.3, 0.16, -0.06], [d * 0.36, -0.1, -0.05], [d * 0.05, 0, -0.01], 0.07); L([d * 0.24, 0.05, -0.24], [d * 0.26, -0.25, -0.2], [d * 0.03, 0, -0.05], 0.085); }
      for (const [a, c] of [[[0.02, 0.36, 0.02], [0.13, 0.475, 0.05]], [[-0.08, 0.35, 0.0], [-0.2, 0.46, 0.02]], [[0.12, 0.33, -0.08], [0.27, 0.38, -0.1]], [[-0.13, 0.32, -0.1], [-0.27, 0.36, -0.16]], [[0, 0.34, -0.12], [-0.02, 0.45, -0.24]], [[-0.02, 0.05, -0.32], [0.02, -0.27, -0.27]], [[0.12, 0.05, -0.3], [0.13, -0.27, -0.25]], [[-0.13, 0.05, -0.3], [-0.14, -0.26, -0.25]]])
        L(a, c, [0, 0.04, -0.01], 0.078);
    },
    wear({ J, fill, leg, skin, K }) {
      fill(J.hips, (b) => { b.add(K.lathe([[0, -0.08], [0.15, -0.07], [0.185, 0.02], [0.178, 0.12], [0, 0.13]], 18), pants, { s: [1, 1, 0.82] }); });
      fill(J.chest, (b) => {
        b.add(K.lathe([[0, -0.02], [0.2, -0.02], [0.205, 0.03], [0.192, 0.16], [0.18, 0.27], [0.13, 0.345], [0.085, 0.365], [0, 0.37]], 22), tee, { s: [1.06, 1, 0.82] });
        b.add(new T.TorusGeometry(0.092, 0.017, 8, 20), '#e4e2da', { p: [0, 0.362, 0.004], r: [Math.PI / 2 - 0.12, 0, 0], s: [1, 0.9, 1] });
      });
      for (const n of ['L', 'R']) {
        fill(J['arm' + n], (b) => { b.add(K.lathe([[0, -0.15], [0.083, -0.15], [0.08, -0.05], [0.062, 0.02], [0, 0.045]], 14), tee); b.add(K.cap(0.047, 0.1), skin, { p: [0, -0.11, 0] }); });
        fill(J['fore' + n], (b) => b.add(K.cap(0.045, 0.1), skin, { p: [0, -0.07, 0] }));
        fill(J['hand' + n], (b) => { b.add(K.ball(0.062, 12, 10), skin, { s: [0.85, 1.05, 1] }); b.add(K.ball(0.024, 8, 6), skin, { p: [0, 0.01, 0.055] }); });
        fill(J['leg' + n], (b) => b.add(K.lathe([[0, -0.24], [0.09, -0.24], [0.1, -0.1], [0.098, 0.02], [0, 0.05]], 14), pants));
        fill(J['shin' + n], (b) => { b.add(K.lathe([[0, -0.17], [0.112, -0.17], [0.104, -0.08], [0.09, 0.03], [0, 0.05]], 14), pants); b.add(K.box(0.135, 0.09, 0.23, 0.045, 3), '#f2efe8', { p: [0, -0.187, 0.035] }); b.add(K.box(0.142, 0.035, 0.24, 0.016, 2), '#c9452f', { p: [0, -0.218, 0.035] }); });
      }
      // Swappable: scarf for snow, umbrella for rain, rod, 붕어빵.
      const add = (name, parent, fn) => { const g = new T.Group(); g.name = 'part_' + name; parent.add(g); fill(g, fn); g.visible = false; parts[name] = g; return g; };
      add('scarf', J.chest, (b) => {
        b.add(new T.TorusGeometry(0.135, 0.062, 10, 24), '#c8402f', { p: [0, 0.4, 0.01], r: [Math.PI / 2 - 0.15, 0, 0], s: [1, 0.92, 1] });
        b.add(K.sweep([[0.07, 0.4, 0.15], [0.1, 0.28, 0.2], [0.09, 0.14, 0.19]], 0.058, { n: 8, ry: 0.42 }), '#c8402f'); b.add(K.box(0.115, 0.03, 0.05, 0.012), '#f1e6d2', { p: [0.09, 0.17, 0.19] });
      });
      add('umbrella', J.handL, (b) => {
        b.add(K.cyl(0.011, 0.011, 1.4, 8), '#e9e4da', { p: [0, 0.3, 0] }); b.add(K.sweep([[0, -0.38, 0], [0, -0.44, 0.02], [0, -0.45, 0.06], [0, -0.41, 0.08]], 0.016), '#8a5a36');
        const g = K.lathe([[0.01, 0.97], [0.2, 0.93], [0.4, 0.82], [0.56, 0.64], [0.55, 0.63], [0.38, 0.79], [0.2, 0.9], [0.01, 0.94]], 8); g.computeVertexNormals(); b.add(g, '#e8b23a', { s: [1.12, 1, 1.12] }); b.add(K.ball(0.025, 8, 6), '#c8402f', { p: [0, 0.98, 0] });
      });
      
      add('rod', J.handR, (b) => { b.add(K.sweep([[0, -0.16, -0.05], [0, 0.0, 0.05], [0, 0.55, 0.5], [0, 1.25, 1.0], [0, 1.62, 1.32]], (t) => 0.018 - 0.012 * t, { n: 6 }), '#7b4a28'); b.add(K.cyl(0.045, 0.045, 0.05, 12), '#3d4a57', { p: [0, 0.06, 0.02], r: [0, 0, Math.PI / 2] }); });
      add('bun', J.handR, (b) => bun(b, [0, -0.06, 0.07], 0.9));
    },
    tick({ J }) {
      // The umbrella stays upright whatever the arm does.
      const u = parts.umbrella; if (u.visible) { J.handL.updateWorldMatrix(true, false); const q = new T.Quaternion(); J.handL.getWorldQuaternion(q); u.quaternion.copy(q.invert()); u.position.set(0, 0.3, 0).applyQuaternion(u.quaternion); }
    },
    holdPose: [-0.9, 0, -0.42], holdFore: -1.35,
  });
  f.parts = parts;
  return f;
}
/** 붕어빵, facing right. */
export function bun(b, p, s = 1, r = [0, 0, 0]) {
  const c = '#c98a45', g = new T.Group(); void g;
  const add = (geo, t, col = c) => b.add(geo, col, { p: [p[0] + t.p[0] * s, p[1] + t.p[1] * s, p[2] + (t.p[2] ?? 0) * s], r: t.r ?? r, s: (Array.isArray(t.s) ? t.s : [t.s ?? 1, t.s ?? 1, t.s ?? 1]).map((v) => v * s) }, 'clay', 0.02);
  add(ball(0.075, 14, 10), { p: [0.0, 0, 0], s: [1.35, 0.9, 0.5] }); add(ball(0.05, 10, 8), { p: [-0.115, 0.03, 0], s: [0.8, 0.9, 0.45], r: [0, 0, 0.5] }); add(ball(0.05, 10, 8), { p: [-0.115, -0.03, 0], s: [0.8, 0.9, 0.45], r: [0, 0, -0.5] });
  add(ball(0.01, 6, 5), { p: [0.062, 0.02, 0.034] }, '#4a2b16'); add(ball(0.03, 8, 6), { p: [0, 0.062, 0], s: [1.3, 0.7, 0.4] });
}

// ------------------------------------------------- 가붕, the lighthouse keeper
export function keeper(lampOn) {
  const hair = '#7a4526', blue = '#2450a4', gold = '#dba53a', leather = '#6d3d22', steel = '#e4e2da';
  let cape, capeBase, lampLight, glassMat;
  const f = makeFigure({
    scale: 1.12, wide: 1.32, leg: 0.45, torso: 0.5, skin: '#f0bf98', seat: 0.4,
    face: { iris: '#5b3320', iris2: '#a06a3c', brow: '#5f3219', browW: 19, browTilt: 6, mouth: false, gap: 86, eyeY: 262, rx: 33, ry: 41 },
    hair(b, k) {
      b.add(scalp((x) => 0.4 - 0.55 * x * x, -0.55, [1.04, 1.08, 1.06]), hair, { p: [0, 0.335, -0.008] });
      const L = (a, c, bu, w) => b.add(k.lock(a, c, bu, w), hair, { p: [0, 0.33, 0] }, 'clay', 0.025);
      // Short, thick and brushed to one side.
      for (const [x, tx, ty, w] of [[-0.22, -0.3, 0.1, 0.062], [-0.15, -0.23, 0.145, 0.07], [-0.06, -0.14, 0.155, 0.074], [0.03, -0.05, 0.17, 0.076], [0.1, 0.05, 0.165, 0.074], [0.17, 0.15, 0.17, 0.07], [0.23, 0.25, 0.14, 0.064]])
        L([x * 0.75 + 0.06, 0.345, 0.1], [tx, ty, Math.sqrt(0.133 - tx * tx) + 0.005], [0.02, 0.075, 0.1], w);
      for (const [a, c] of [[[0.02, 0.35, 0.06], [0.16, 0.46, 0.1]], [[-0.08, 0.35, 0.04], [0.02, 0.485, 0.04]], [[-0.16, 0.32, 0.0], [-0.17, 0.445, -0.02]], [[0.12, 0.33, -0.02], [0.27, 0.41, -0.03]], [[0.02, 0.35, -0.1], [0.08, 0.455, -0.17]], [[-0.13, 0.31, -0.13], [-0.2, 0.39, -0.21]], [[0.15, 0.28, -0.15], [0.25, 0.33, -0.23]]]) L(a, c, [0, 0.03, 0], 0.076);
      for (const d of [-1, 1]) { L([d * 0.31, 0.17, 0.05], [d * 0.355, -0.02, 0.09], [d * 0.03, 0, 0], 0.05); L([d * 0.28, 0.04, -0.18], [d * 0.27, -0.2, -0.19], [d * 0.03, 0, -0.04], 0.075); L([d * 0.1, 0.04, -0.33], [d * 0.1, -0.23, -0.27], [0, 0, -0.04], 0.09); }
      // Trimmed beard, moustache, open smile.
      const bd = '#7c4526', bg = new T.SphereGeometry(HR, 76, 60), q = bg.attributes.position;
      for (let i = 0; i < q.count; i++) {
        const x = q.getX(i) / HR, y = q.getY(i) / HR, z = q.getZ(i) / HR, top = -0.5 + 0.62 * Math.abs(x) ** 1.7, on = clamp((top - y) * 8 + 0.5) * clamp((z + 0.02) * 6), t = Math.max(0, -y);
        const s = lerp(0.84, 1.035 + 0.012 * Math.sin(x * 34 + y * 9), on); q.setXYZ(i, x * HR * s * (1 - 0.17 * t * t), y * HR * 1.03 * s, z * HR * s * (1 - 0.1 * t * t));
      }
      b.add(smoothen(bg), bd, { p: [0, 0.33, 0] });
      for (const d of [-1, 1]) b.add(k.sweep([[d * 0.004, 0.226, 0.35], [d * 0.05, 0.228, 0.35], [d * 0.1, 0.206, 0.325], [d * 0.15, 0.216, 0.295]], (t) => 0.026 * (1 - 0.82 * t) + 0.003, { n: 8 }), bd);
      b.add(k.ball(0.048, 16, 12), '#8a2f2a', { p: [0, 0.178, 0.318], s: [1.2, 0.62, 0.62] }); b.add(k.box(0.088, 0.016, 0.022, 0.006), '#fbf8f0', { p: [0, 0.198, 0.343] });
    },
    wear({ J, fill, M, K, root }) {
      fill(J.hips, (b) => {
        b.add(K.lathe([[0, -0.09], [0.19, -0.08], [0.215, 0.03], [0.2, 0.12], [0, 0.13]], 18), '#3c2a22', { s: [1, 1, 0.84] });
        // Tunic skirt in two panels, gold hem, anchor badge.
        for (const d of [-1, 1]) { b.add(K.box(0.2, 0.25, 0.035, 0.016, 2), blue, { p: [d * 0.105, -0.05, 0.178], r: [-0.12, d * 0.16, 0] }); b.add(K.box(0.2, 0.025, 0.04, 0.01), gold, { p: [d * 0.105, -0.17, 0.194], r: [-0.12, d * 0.16, 0] }); b.add(K.box(0.035, 0.24, 0.3, 0.016, 2), blue, { p: [d * 0.232, -0.045, 0], r: [0, 0, d * 0.12] }); }
        b.add(new T.TorusGeometry(0.2, 0.034, 8, 26), leather, { p: [0, 0.1, 0], r: [Math.PI / 2, 0, 0], s: [1.06, 0.86, 1] }); b.add(K.box(0.095, 0.08, 0.035, 0.014, 2), gold, { p: [0, 0.1, 0.2] }, 'metal'); b.add(K.box(0.05, 0.036, 0.04, 0.008), leather, { p: [0, 0.1, 0.205] });
        b.add(K.box(0.09, 0.11, 0.07, 0.025, 2), leather, { p: [-0.2, 0.02, 0.13], r: [0, -0.5, 0] });
        for (let i = 0; i < 3; i++) b.add(new T.TorusGeometry(0.068 + i * 0.006, 0.014, 6, 18), '#c69a5a', { p: [0.225, -0.01, 0.12 - i * 0.02], r: [0, 1.0, 0], s: [1, 1.25, 1] });
      });
      fill(J.chest, (b) => {
        b.add(K.lathe([[0, -0.02], [0.215, -0.02], [0.235, 0.1], [0.25, 0.23], [0.2, 0.35], [0.11, 0.4], [0, 0.41]], 22), blue, { s: [1.05, 1, 0.84] });
        b.add(K.lathe([[0.226, 0.09], [0.252, 0.16], [0.262, 0.24], [0.215, 0.35], [0.18, 0.37]], 22), steel, { s: [1.05, 1, 0.86] }, 'metal');
        b.add(K.sweep([[-0.17, 0.33, 0.165], [0, 0.2, 0.236], [0.17, 0.33, 0.165]], 0.017), gold, {}, 'metal'); b.add(new T.OctahedronGeometry(0.05), gold, { p: [0, 0.2, 0.245], s: [0.9, 1.2, 0.5] }, 'metal');
        b.add(K.sweep([[0.2, 0.34, 0.12], [0.02, 0.16, 0.24], [-0.18, 0.03, 0.18]], 0.022, { ry: 0.5 }), leather);
        b.add(new T.TorusGeometry(0.15, 0.058, 10, 24), blue, { p: [0, 0.4, 0], r: [Math.PI / 2 - 0.12, 0, 0], s: [1.15, 0.95, 1] });
      });
      for (const [n, d] of [['L', 1], ['R', -1]]) {
        fill(J['arm' + n], (b) => {
          b.add(K.cap(0.066, 0.1), '#f1ece0', { p: [0, -0.1, 0] });
          b.add(K.lathe([[0, 0.115], [0.075, 0.095], [0.128, 0.035], [0.158, -0.05], [0.145, -0.06], [0, 0.0]], 16), steel, { p: [d * 0.03, 0.012, 0], r: [0, 0, d * 0.32] }, 'metal'); b.add(new T.TorusGeometry(0.156, 0.016, 6, 24), gold, { p: [d * 0.046, -0.036, 0], r: [Math.PI / 2, -d * 0.32, 0] }, 'metal');
        });
        fill(J['fore' + n], (b) => { b.add(K.lathe([[0, -0.15], [0.078, -0.145], [0.088, -0.02], [0.095, 0.02], [0, 0.03]], 14), leather); b.add(new T.TorusGeometry(0.09, 0.012, 6, 18), gold, { p: [0, 0.0, 0], r: [Math.PI / 2, 0, 0] }, 'metal'); });
        fill(J['hand' + n], (b) => b.add(K.ball(0.078, 12, 10), leather, { s: [0.9, 1, 1] }));
        fill(J['leg' + n], (b) => b.add(K.cap(0.093, 0.1), '#3c2a22', { p: [0, -0.1, 0] }));
        fill(J['shin' + n], (b) => { b.add(K.lathe([[0, -0.19], [0.098, -0.18], [0.1, -0.06], [0.122, 0.05], [0.1, 0.075], [0, 0.07]], 16), leather); b.add(new T.TorusGeometry(0.118, 0.014, 6, 20), gold, { p: [0, 0.045, 0], r: [Math.PI / 2, 0, 0] }, 'metal'); b.add(K.box(0.17, 0.1, 0.27, 0.05, 3), '#5a3019', { p: [0, -0.165, 0.04] }); });
      }
      // Cape: a cloth sheet swung by speed and wind.
      cape = new T.PlaneGeometry(1, 1, 10, 9); capeBase = cape.attributes.position.array.slice();
      const hem = signTexture(128, 256, (g, w, h) => { g.fillStyle = blue; g.fillRect(0, 0, w, h); g.fillStyle = gold; g.fillRect(0, h - 26, w, 9); g.fillRect(0, h - 11, w, 5); });
      const m = clay({ map: hem, side: T.DoubleSide, roughness: 0.78 }, { snow: 0.2, wet: 0.4, grain: 0.4 });
      const mesh = new T.Mesh(cape, m); mesh.name = 'cape'; mesh.castShadow = true; mesh.receiveShadow = true; mesh.frustumCulled = false; J.chest.add(mesh);
      // Lantern in the left hand: the light in his story, so it is a real light.
      const lan = new T.Group(); J.handR.add(lan); lan.name = 'lantern';
      fill(lan, (b) => {
        b.add(new T.TorusGeometry(0.07, 0.012, 6, 18, Math.PI), gold, { p: [0, -0.1, 0] }, 'metal');
        b.add(K.lathe([[0, -0.1], [0.05, -0.11], [0.062, -0.13], [0.115, -0.17], [0.12, -0.19], [0, -0.19]], 8), gold, {}, 'metal'); b.add(K.lathe([[0, -0.43], [0.125, -0.43], [0.125, -0.4], [0.1, -0.385], [0, -0.385]], 8), gold, {}, 'metal');
        for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; b.add(K.cyl(0.009, 0.009, 0.2, 6), gold, { p: [Math.cos(a) * 0.098, -0.29, Math.sin(a) * 0.098] }, 'metal'); }
      });
      glassMat = new T.MeshStandardMaterial({ color: '#ffe3a0', emissive: '#ffb347', emissiveIntensity: 1, roughness: 0.3 });
      const glass = new T.Mesh(cyl(0.078, 0.078, 0.19, 10), glassMat); glass.name = 'glass'; glass.position.y = -0.29; lan.add(glass);
      lampLight = new T.PointLight('#ffb35c', 0, 9, 1.7); lampLight.position.set(0, -0.2, 0); lan.add(lampLight);
      void M; void root;
    },
    tick({ t, v, phase, J }) {
      const a = cape.attributes.position, s = clamp(v / 4);
      for (let i = 0; i < a.count; i++) {
        const u = capeBase[i * 3], q = 0.5 - capeBase[i * 3 + 1], w = 0.27 + 0.2 * q, wave = Math.sin(t * 3.2 - q * 4 + u * 5) * 0.022 * q * (1 + 2 * s) + Math.sin(phase * 2 - q * 3) * 0.035 * q * s;
        a.setXYZ(i, u * 2 * w, 0.385 - q * (0.72 - 0.12 * s), -0.13 - 0.11 * (1 - (u * 2) ** 2) - q * (0.1 + 0.34 * s) + wave);
      }
      a.needsUpdate = true; cape.computeVertexNormals();
      const l = J.handR.getObjectByName('lantern'), q = new T.Quaternion(); J.handR.getWorldQuaternion(q); l.quaternion.copy(q.invert()); l.rotateZ(Math.sin(phase) * 0.12 * s + Math.sin(t * 1.4) * 0.04);
      const on = lampOn(), fl = 1 + 0.06 * Math.sin(t * 13) * Math.sin(t * 7.3); glassMat.emissiveIntensity = (0.35 + 2.6 * on) * fl; lampLight.intensity = 11 * on * fl;
    },
    holdR: true, holdPose: [-1.75, 0, -0.62], holdFore: -0.62,
  });
  return f;
}
