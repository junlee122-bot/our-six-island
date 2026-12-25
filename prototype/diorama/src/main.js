import * as T from 'three';
import { U, clamp, lerp, smooth, rr } from './kit.js';
import { buildWorld, walkY, slide, nearWater, riverZ, WATER, BENCH, CART, BOARD } from './world.js';
import { friend, keeper } from './figure.js';
import { Sky } from './sky.js';
import { OPEN, TOPICS, BYE } from './talk.js';

const $ = (id) => document.getElementById(id), calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
const canvas = $('view');
let renderer; try { renderer = new T.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' }); } catch { $('load').textContent = '이 브라우저에서는 3D 화면을 켤 수 없어요. 크롬이나 엣지 최신 버전으로 열어 주세요.'; throw new Error('no webgl'); }
renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.PCFShadowMap; renderer.autoClear = false;
const scene = new T.Scene(), camera = new T.PerspectiveCamera(27, 1, 1.5, 140), world = buildWorld(scene);
const sky = new Sky(renderer, scene, camera, world);
const me = friend(), gab = keeper(() => clamp((sky.glow ?? 0) * 1.1)); scene.add(me.root, gab.root);

const P = { x: 1.2, z: 4.55, a: 0.35, v: 0, act: 'idle', path: null }, G = { x: 3.7, z: 3.1, a: -0.6, v: 0, act: 'idle', wait: 3, goal: null, i: 0 };
const cam = { yaw: 0, pitch: 0.36, dist: 13.5, tx: 0, ty: 1, tz: 0, over: calm ? 0 : 1, talk: 0, wide: false, zoom: 13.5 };
let started = false, talking = false;

// ---- footprints: a ring of small dents that fade
const FN = 240, fp = new T.InstancedMesh(new T.CircleGeometry(0.09, 10).rotateX(-Math.PI / 2), new T.MeshBasicMaterial({ color: '#7f93b8', transparent: true, opacity: 0.5, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3 }), FN), fo = new T.Object3D(); fp.frustumCulled = false; fp.count = 0; fp.renderOrder = 1; scene.add(fp); let fi = 0;
const step = (o, side, s = 1) => { if (sky.snow < 0.55) return; const x = o.x + Math.cos(o.a) * side * 0.11 * s, z = o.z - Math.sin(o.a) * side * 0.11 * s; fo.position.set(x, walkY(x, z) + 0.075, z); fo.rotation.set(0, o.a, 0); fo.scale.set(0.75 * s, 1, 1.3 * s); fo.updateMatrix(); fp.setMatrixAt(fi % FN, fo.matrix); fi++; fp.count = Math.min(fi, FN); fp.instanceMatrix.needsUpdate = true; };

// ---- fishing line and float
const bob = new T.Group(); { const m = (c) => new T.MeshStandardMaterial({ color: c, roughness: 0.4 }); const a = new T.Mesh(new T.SphereGeometry(0.075, 12, 8, 0, 7, 0, Math.PI / 2), m('#d8412c')), b = new T.Mesh(new T.SphereGeometry(0.075, 12, 8, 0, 7, Math.PI / 2, Math.PI / 2), m('#fff')); bob.add(a, b); bob.visible = false; scene.add(bob); }
const lineG = new T.BufferGeometry().setAttribute('position', new T.BufferAttribute(new Float32Array(12 * 3), 3)), line = new T.Line(lineG, new T.LineBasicMaterial({ color: '#f2f2f2', transparent: true, opacity: 0.7 })); line.frustumCulled = false; line.visible = false; scene.add(line);
const fishing = { on: false, t: 0, bite: 0, n: 0 }, tipV = new T.Vector3();

// ---- small speech and prompts over the picture
let toastT = 0; const toast = (s) => { $('toast').textContent = s; $('toast').hidden = false; toastT = 2.6; };
const face = (o, x, z) => { o.want = Math.atan2(x - o.x, z - o.z); };
const turn = (o, dt, k = 10) => { if (o.want === undefined) return; let d = o.want - o.a; d = Math.atan2(Math.sin(d), Math.cos(d)); o.a += d * (1 - Math.exp(-dt * k)); };

// ---- what E does here
function nearest() {
  if (P.act === 'fish') return fishing.bite > 0 ? ['hook', '당기기!'] : ['stop', '낚시 그만'];
  if (P.act === 'sit') return ['stop', '일어나기'];
  const d = Math.hypot(P.x - G.x, P.z - G.z); if (d < 2.1) return ['talk', '가붕과 말하기'];
  if (Math.hypot(P.x - CART.x, P.z - CART.z - 0.95) < 1.35) return ['eat', '붕어빵 먹기'];
  if (Math.hypot(P.x - BENCH.x, P.z - BENCH.z - 0.3) < 1.4) return ['sit', '벤치에 앉기'];
  if (nearWater(P.x, P.z)) return ['fish', '낚시하기'];
  return null;
}
const stop = () => { if (P.act === 'sit') { P.z = BENCH.z + 0.62; } P.act = 'idle'; P.lock = 0; fishing.on = false; bob.visible = line.visible = false; };
function doing(k) {
  if (!started) begin();
  if (talking && k !== 'bye') return;
  if (k === 'stop') return stop();
  if (k === 'talk') return talk();
  if (k === 'dance' || k === 'wave') { if (P.act === k) return stop(); stop(); P.act = k; P.lock = k === 'wave' ? 1.6 : 0; if (k === 'wave') { me.state.smile = 1.6; if (Math.hypot(P.x - G.x, P.z - G.z) < 8) G.reply = 0.5; } return; }
  if (k === 'eat') { stop(); face(P, CART.x, CART.z + 4); P.act = 'eat'; P.lock = 4; return toast('팥이 꽉 찼어요'); }
  if (k === 'sit') { stop(); P.act = 'sit'; P.x = clamp(P.x, BENCH.x - 0.5, BENCH.x + 0.5); P.z = BENCH.z + 0.06; P.a = P.want = 0; return; }
  if (k === 'fish') { stop(); const s = P.z < riverZ(P.x) ? 1 : -1; P.want = s > 0 ? 0 : Math.PI; P.act = 'fish'; Object.assign(fishing, { on: true, t: 0, bite: 0, next: rr(2.6, 5), dir: s }); return; }
  if (k === 'hook') { fishing.n++; toast(['붕어를 낚았어요', '피라미를 낚았어요', '잉어를 낚았어요!'][Math.floor(Math.random() * 3)]); me.state.smile = 1.6; Object.assign(fishing, { t: 0, bite: 0, next: rr(3, 6) }); }
}

// ---- talk
let say = [], after = null, typed = 0, full = '';
const st = () => ({ time: sky.time, weather: sky.weather });
function show(lines, then) { say = [...lines]; after = then; nextLine(); }
function nextLine() { if (typed < full.length) { typed = full.length; $('line').textContent = full; return; } if (!say.length) { const f = after; after = null; f?.(); return; } full = say.shift(); typed = 0; $('line').textContent = ''; $('picks').hidden = true; $('more').hidden = false; gab.state.smile = 0.6; }
function choices() { $('more').hidden = true; const box = $('picks'); box.replaceChildren(...[...TOPICS, { q: '또 봐', bye: 1 }].map((t) => { const b = document.createElement('button'); b.type = 'button'; b.textContent = t.q; b.onclick = (e) => { e.stopPropagation(); if (t.bye) show(BYE, end); else show(t.a(st()), t.act ? () => { end(); doing('dance'); G.act = 'dance'; G.wait = 9; } : choices); }; return b; })); box.hidden = false; box.querySelector('button').focus({ preventScroll: true }); }
function talk() { talking = true; P.path = null; stop(); G.goal = null; face(P, G.x, G.z); face(G, P.x, P.z); $('talk').hidden = false; document.body.classList.add('talking'); show(OPEN(st()), choices); }
function end() { talking = false; full = ''; typed = 0; $('talk').hidden = true; document.body.classList.remove('talking'); G.wait = 4; canvas.focus({ preventScroll: true }); }
$('talk').addEventListener('click', () => { if ($('picks').hidden) nextLine(); });

// ---- input
const keys = new Set(), MOVE = { KeyW: [0, -1], ArrowUp: [0, -1], KeyS: [0, 1], ArrowDown: [0, 1], KeyA: [-1, 0], ArrowLeft: [-1, 0], KeyD: [1, 0], ArrowRight: [1, 0] };
addEventListener('keydown', (e) => {
  if (e.ctrlKey || e.metaKey || e.altKey) return;
  const inUi = e.target.closest?.('button');
  if (e.code === 'Escape') { if (!$('cmp').hidden) toggleCmp(false); else if (talking) end(); return; }
  if (!$('cmp').hidden) return;
  if (MOVE[e.code]) { if (talking) return; keys.add(e.code); e.preventDefault(); begin(); }
  else if (e.code.startsWith('Shift')) keys.add('Shift');
  else if (!e.repeat && (e.code === 'KeyE' || (!inUi && (e.code === 'Space' || e.code === 'Enter')))) { e.preventDefault(); if (talking) { if ($('picks').hidden) nextLine(); } else { const n = nearest(); if (n) doing(n[0]); } }
  else if (!e.repeat && e.code === 'KeyQ') doing('dance'); else if (!e.repeat && e.code === 'KeyR') doing('wave');
});
addEventListener('keyup', (e) => { keys.delete(e.code); if (e.code.startsWith('Shift')) keys.delete('Shift'); }); addEventListener('blur', () => keys.clear());
const ptr = new Map(); let moved = 0, pinch = 0; const ray = new T.Raycaster(), ground = new T.Plane(new T.Vector3(0, 1, 0), 0), hit = new T.Vector3();
canvas.addEventListener('pointerdown', (e) => { canvas.setPointerCapture(e.pointerId); ptr.set(e.pointerId, [e.clientX, e.clientY]); moved = ptr.size > 1 ? 99 : 0; pinch = 0; begin(); });
canvas.addEventListener('pointermove', (e) => { const p = ptr.get(e.pointerId); if (!p) return; const dx = e.clientX - p[0], dy = e.clientY - p[1]; ptr.set(e.pointerId, [e.clientX, e.clientY]);
  if (ptr.size === 2) { const [a, b] = [...ptr.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (pinch) cam.zoom = clamp((cam.zoom * pinch) / d, 7.5, 24); pinch = d; return; }
  moved += Math.abs(dx) + Math.abs(dy); if (moved > 9) { cam.yaw = clamp(cam.yaw - dx * 0.005, -1.15, 1.15); cam.pitch = clamp(cam.pitch + dy * 0.003, 0.24, 0.95); } });
const up = (e) => { if (!ptr.delete(e.pointerId)) return; if (e.type === 'pointerup' && moved < 9 && !talking && !cam.wide) { const r = canvas.getBoundingClientRect(); ray.setFromCamera(new T.Vector2(((e.clientX - r.left) / r.width) * 2 - 1, 1 - ((e.clientY - r.top) / r.height) * 2), camera); if (ray.ray.intersectPlane(ground, hit)) { if (Math.hypot(hit.x - G.x, hit.z - G.z) < 1.1) P.path = { x: G.x, z: G.z, near: 1.5, then: 'talk', t: 0 }; else P.path = { x: hit.x, z: hit.z, near: 0.12, t: 0 }; if (['sit', 'fish', 'dance', 'eat'].includes(P.act)) stop(); } } };
canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
canvas.addEventListener('wheel', (e) => { e.preventDefault(); cam.zoom = clamp(cam.zoom * Math.exp(e.deltaY * 0.0011), 7.5, 24); }, { passive: false });
const press = (sel, on) => document.querySelectorAll(sel).forEach((b) => b.setAttribute('aria-pressed', String(on(b))));
const setSky = (t, w, now) => { sky.set(t, w, now); press('[data-time]', (b) => b.dataset.time === sky.time); press('[data-weather]', (b) => b.dataset.weather === sky.weather); };
document.querySelectorAll('[data-time]').forEach((b) => (b.onclick = () => setSky(b.dataset.time))); document.querySelectorAll('[data-weather]').forEach((b) => (b.onclick = () => setSky(null, b.dataset.weather)));
document.querySelectorAll('[data-do]').forEach((b) => (b.onclick = () => doing(b.dataset.do)));
$('act').onclick = () => { const n = nearest(); if (n) doing(n[0]); };
$('wide').onclick = () => { cam.wide = !cam.wide; begin(); $('wide').setAttribute('aria-pressed', String(cam.wide)); $('wide').textContent = cam.wide ? '가까이 보기' : '전체 보기'; };
const toggleCmp = (v) => { $('cmp').hidden = !v; (v ? $('cmpx') : $('cmpo')).focus({ preventScroll: true }); }; $('cmpo').onclick = () => toggleCmp(true); $('cmpx').onclick = () => toggleCmp(false);
function begin() { if (started) return; started = true; $('hint').hidden = false; setTimeout(() => ($('hint').hidden = true), 6000); }

// ---- size and quality
let pr = 1, slow = 0, frames = 0;
function resize() { const w = Math.max(1, innerWidth), h = Math.max(1, innerHeight), cp = [1.75, 1.25, 1, 0.8][sky.q]; pr = Math.min(devicePixelRatio || 1, cp, Math.sqrt(5.2e6 / (w * h))); renderer.setPixelRatio(pr); renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix(); sky.resize(w, h, pr); }
addEventListener('resize', resize); resize();

// ---- people
const LAPS = [[3.7, 3.1], [6.3, -1.8], [2.4, -5.0], [-1.6, -2.6], [-2.2, 1.8], [2.0, 6.6], [6.4, 1.6]]; let last = [0, 0];
function movePlayer(dt) {
  let dx = 0, dz = 0; for (const k of keys) if (MOVE[k]) { dx += MOVE[k][0]; dz += MOVE[k][1]; }
  if (talking) dx = dz = 0;
  if (dx || dz) { P.path = null; const l = Math.hypot(dx, dz), c = Math.cos(cam.yaw), s = Math.sin(cam.yaw); [dx, dz] = [(dx * c + dz * s) / l, (dz * c - dx * s) / l]; if (P.act !== 'idle') stop(); }
  else if (P.path) { const q = P.path, ex = q.x - P.x, ez = q.z - P.z, d = Math.hypot(ex, ez); q.t += dt; if (d < q.near || q.t > 9) { P.path = null; if (q.then === 'talk' && d < 2.2) talk(); } else { dx = ex / d; dz = ez / d; } }
  const run = keys.has('Shift') || (P.path && Math.hypot(P.path.x - P.x, P.path.z - P.z) > 5), sp = dx || dz ? (run ? 4.9 : 2.75) : 0; P.v = lerp(P.v, sp, 1 - Math.exp(-dt * 11));
  if (dx || dz) { P.want = Math.atan2(dx, dz); const nx = P.x + dx * P.v * dt, nz = P.z + dz * P.v * dt; if (Math.hypot(nx - G.x, nz - G.z) < 0.72 && Math.hypot(nx - G.x, nz - G.z) < Math.hypot(P.x - G.x, P.z - G.z)) P.v = 0; else if (!slide(P, nx, nz)) { P.v *= 0.5; if (P.path) P.path = null; } }
  turn(P, dt, 12); if (P.lock > 0 && (P.lock -= dt) <= 0) P.act = 'idle';
}
function moveGab(dt) {
  G.wait -= dt; const d = Math.hypot(P.x - G.x, P.z - G.z); let sp = 0;
  if (talking) face(G, P.x, P.z);
  else if (G.reply > 0) { G.reply -= dt; if (G.reply <= 0) { G.act = 'wave'; G.wait = 2; G.goal = null; } face(G, P.x, P.z); }
  else if (P.act === 'dance' && d < 7) { G.act = 'dance'; G.wait = 1; G.goal = null; face(G, P.x, P.z); }
  else if (G.wait <= 0) {
    if (sky.weather === 'rain' && G.act !== 'spin' && Math.random() < 0.4) { G.act = 'spin'; G.wait = 3; G.goal = null; } else if (!G.goal) { G.act = 'idle'; G.i = (G.i + 1) % LAPS.length; G.goal = LAPS[G.i]; G.stuck = 0; }
  }
  if (G.goal && !talking) { const [x, z] = G.goal, ex = x - G.x, ez = z - G.z, l = Math.hypot(ex, ez); if (l < 0.25 || G.stuck > 1.2 || d < 1.6) { G.goal = null; G.wait = d < 1.6 ? 2.5 : rr(3, 7); } else { sp = 1.45; let ux = ex / l, uz = ez / l; const fx = G.x - 2, fz = G.z + 0.4, fr = Math.hypot(fx, fz); if (fr < 3) { const k = (3 - fr) * 1.2, sg = Math.sign(fx * uz - fz * ux) || 1; ux += (fx / fr) * k + (-fz / fr) * sg * 0.8; uz += (fz / fr) * k + (fx / fr) * sg * 0.8; const n = Math.hypot(ux, uz); ux /= n; uz /= n; } G.want = Math.atan2(ux, uz); if (!slide(G, G.x + ux * G.v * dt, G.z + uz * G.v * dt, 0.38)) G.stuck += dt; } }
  else if (d < 3.2 && G.act === 'idle') face(G, P.x, P.z);
  G.v = lerp(G.v, sp, 1 - Math.exp(-dt * 8)); if (G.act === 'spin') { G.a += dt * 9; G.want = G.a; } else turn(G, dt, 7);
}
function fish(dt) {
  if (P.act !== 'fish') return; const f = fishing; f.t += dt; const cx = P.x + Math.sin(P.want) * 2.5, cz = clamp(P.z + Math.cos(P.want) * 2.7, riverZ(P.x) - 1.3, riverZ(P.x) + 1.3), t = clamp((f.t - 0.35) / 0.55);
  if (f.t > f.next + 0.9 && !f.bite) { f.bite = 1.7; } if (f.bite) { f.bite -= dt; if (f.bite <= 0) { f.bite = 0; f.t = 0.9; f.next = rr(2, 5); toast('놓쳤어요'); } }
  const rod = me.parts.rod; rod.updateWorldMatrix(true, false); tipV.set(0, 1.62, 1.32).applyMatrix4(rod.matrixWorld);
  bob.visible = line.visible = f.t > 0.3; bob.position.set(lerp(tipV.x, cx, t), lerp(tipV.y, WATER, t) + Math.sin(t * Math.PI) * 0.9 + (t === 1 ? (f.bite ? -0.09 + Math.sin(f.t * 26) * 0.05 : Math.sin(U.uTime.value * 2.3) * 0.02 + 0.02) : 0), lerp(tipV.z, cz, t));
  const a = lineG.attributes.position; for (let i = 0; i < 12; i++) { const k = i / 11; a.setXYZ(i, lerp(tipV.x, bob.position.x, k), lerp(tipV.y, bob.position.y + 0.07, k) - Math.sin(k * Math.PI) * (f.bite ? 0.03 : 0.3) * t, lerp(tipV.z, bob.position.z, k)); } a.needsUpdate = true;
}

// ---- camera and labels
const v = new T.Vector3(), tags = [[$('tagMe'), () => me, 1.62], [$('tagG'), () => gab, 1.92]];
function moveCam(dt, now) {
  const k = (s) => (now ? 1 : 1 - Math.exp(-dt * s)); cam.over = lerp(cam.over, started && !cam.wide ? 0 : cam.wide || !started ? 1 : 0, k(1.7)); if (calm && !cam.wide) cam.over = 0; cam.talk = lerp(cam.talk, talking ? 1 : 0, k(3.4)); cam.dist = lerp(cam.dist, cam.zoom, k(7));
  const y = walkY(P.x, P.z), q = cam.talk, o = smooth(0, 1, cam.over), tall = clamp(1.25 / camera.aspect, 1, 2.1);
  const px = lerp(P.x, (P.x + G.x) / 2, q), pz = lerp(P.z, (P.z + G.z) / 2, q); cam.tx = lerp(cam.tx, px, k(6)); cam.tz = lerp(cam.tz, pz, k(6)); cam.fish = lerp(cam.fish ?? 0, P.act === 'fish' ? 1 : 0, k(3)); cam.ty = lerp(cam.ty, y + 1.55 - 1.05 * q - 0.9 * cam.fish, k(6));
  const gx = G.x - P.x, gz = G.z - P.z, ty0 = clamp(gx < 0 ? Math.atan2(gz, -gx) : Math.atan2(-gz, gx), -1, 1); cam.tyaw = lerp(cam.tyaw ?? 0, talking ? ty0 : cam.yaw, k(3)); const side = -0.95 * q * clamp(camera.aspect - 0.9);
  const spin = calm ? 0 : Math.sin(U.uTime.value * 0.12) * 0.16, tx = lerp(clamp(cam.tx, -13.5, 13.5), 0, o), tz = lerp(cam.tz - 0.5 * (1 - q) + cam.fish * 1.3 * (fishing.dir ?? 1), -0.8, o), ty = lerp(cam.ty, 0.2, o), yaw = lerp(lerp(cam.yaw, cam.tyaw, q), cam.yaw * 0.6 + spin, o), pit = lerp(lerp(cam.pitch, 0.24, q), 0.56, o), d = lerp(lerp(cam.dist * (0.75 + 0.25 * tall), 8.2 * tall, q), 66 * clamp(1.62 / camera.aspect, 1, 2.6), o);
  const cx = tx + Math.cos(yaw) * side, cz = tz - Math.sin(yaw) * side; camera.position.set(cx + Math.sin(yaw) * Math.cos(pit) * d, ty + Math.sin(pit) * d, cz + Math.cos(yaw) * Math.cos(pit) * d); camera.lookAt(cx, ty, cz); cam.d = d; cam.o = o; camera.updateMatrixWorld();
}
function labels() {
  const w = innerWidth, h = innerHeight, vis = cam.o < 0.25 && !talking; for (const [el, f, y] of tags) { const r = f().root; v.set(r.position.x, r.position.y + y, r.position.z).project(camera); el.style.opacity = vis ? 1 : 0; el.style.transform = `translate(${((v.x + 1) / 2) * w}px,${((1 - v.y) / 2) * h}px) translate(-50%,-100%)`; }
  const n = started && !talking && !cam.wide ? nearest() : null; $('act').hidden = !n; if (n && $('actT').textContent !== n[1]) $('actT').textContent = n[1]; $('act').classList.toggle('hot', !!n && n[0] === 'hook');
}

// ---- frame
function tick(dt, now) {
  sky.update(dt, v.set(cam.tx * (1 - (cam.o ?? 0)), 0, cam.tz * (1 - (cam.o ?? 0))), cam.o > 0.3 ? 23 : 15); movePlayer(dt); moveGab(dt);
  const cold = sky.snow > 0.35, rain = sky.rain > 0.3, busy = ['fish', 'eat', 'dance', 'sit'].includes(P.act), pt = me.parts; pt.scarf.visible = cold; pt.umbrella.visible = rain && !busy; pt.rod.visible = P.act === 'fish'; pt.bun.visible = P.act === 'eat';
  const y = walkY(P.x, P.z); me.root.position.set(P.x, now ? y : lerp(me.root.position.y, y, 1 - Math.exp(-dt * 16)), P.z); me.root.rotation.y = P.a;
  gab.root.position.set(G.x, now ? walkY(G.x, G.z) : lerp(gab.root.position.y, walkY(G.x, G.z), 1 - Math.exp(-dt * 16)), G.z); gab.root.rotation.y = G.a;
  const near = Math.hypot(P.x - G.x, P.z - G.z) < 3.4, look = (o, q) => { const d = Math.atan2(q.x - o.x, q.z - o.z) - o.a; return near && o.act === 'idle' ? Math.atan2(Math.sin(d), Math.cos(d)) : 0; };
  const a = me.update(dt, { speed: P.v, act: P.act, hold: pt.umbrella.visible ? 1 : 0, lookY: look(P, G) }).step, b = gab.update(dt, { speed: G.v, act: G.act === 'spin' ? 'dance' : G.act, hold: G.act === 'dance' || G.act === 'spin' ? 0 : G.v > 0.5 ? 0.45 : 1, lookY: look(G, P) }).step;
  if (a !== last[0]) { last[0] = a; if (P.v > 1) step(P, a % 2 ? 1 : -1); } if (b !== last[1]) { last[1] = b; if (G.v > 0.7) step(G, b % 2 ? 1 : -1, 1.25); } if (sky.snow < 0.4 && fp.count) { fp.count = 0; fi = 0; }
  fish(dt); for (const f of world.tick) f(U.uTime.value); if (toastT > 0 && (toastT -= dt) <= 0) $('toast').hidden = true;
  if (talking && typed < full.length) { typed = Math.min(full.length, typed + dt * 34); $('line').textContent = full.slice(0, Math.floor(typed)); }
  moveCam(dt, now); labels();
}
const draw = () => sky.render(lerp(cam.d, cam.d, 0), lerp(1, 0.55, cam.o));
let t0 = 0, fc = 0, ft = 0; function loop(t) { requestAnimationFrame(loop); if (window.__hold) return; const raw = (t - t0) / 1000; t0 = t; const dt = Math.min(raw, 0.05); tick(dt); draw(); frames++; fc++; if (t - ft > 1000) { $('fps').textContent = `초당 ${Math.round((fc * 1000) / (t - ft))}장`; fc = 0; ft = t; }
  // Step the picture down if this machine cannot keep up.
  if (frames > 20 && raw < 2) { slow = raw > 0.1 ? slow + 4 : raw > 0.029 ? slow + 1 : Math.max(0, slow - 0.7); if (slow > 45 && sky.q < 3) { sky.q++; slow = 0; frames = 0; if (sky.q === 2) { world.grass.count = Math.floor(world.grass.count / 2); sky.sun.shadow.mapSize.set(1024, 1024); sky.sun.shadow.map?.dispose(); sky.sun.shadow.map = null; } resize(); } } }
setSky('day', 'clear', true); P.want = P.a; tick(0.016, true); renderer.compile(scene, camera); $('load').hidden = true; if (calm) begin(); requestAnimationFrame((t) => { t0 = t; loop(t); });
if (document.fonts) Promise.all([document.fonts.load('40px "Yeon Sung"', '범마을회관등불잡화점붕어빵'), document.fonts.ready]).then(() => world.redraw.forEach((f) => f())).catch(() => {});
void BOARD;
window.__d = { P, G, cam, sky, world, renderer, scene, setSky, begin, doing, talk, nextLine, sim(sec, now) { for (let i = 0; i < sec * 30; i++) tick(1 / 30, now); draw(); } };
