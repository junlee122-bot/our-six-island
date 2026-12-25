// Dumps the plaza's shapes for the Godot version: same geometry, no look.
import * as T from 'three';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { buildWorld, solids } from './src/world.js';
import { friend, keeper } from './src/figure.js';

const chunks = []; let size = 0; const meshes = [], images = [], texId = new Map();
const put = (arr) => { const b = new Uint8Array(arr.buffer, arr.byteOffset, arr.byteLength), at = size; chunks.push(b); size += b.length; return [at, b.length]; };
const srgb = (v) => (v <= 0.0031308 ? v * 12.92 : 1.055 * Math.max(0, v) ** (1 / 2.4) - 0.055);
const tex = (t) => { if (!texId.has(t)) { texId.set(t, images.length); images.push(t.image.toDataURL('image/png')); } return texId.get(t); };
const r4 = (v) => Math.round(v * 1e5) / 1e5;
function mesh(g) {
  if (!g.index && g.attributes.position.count > 200) g = mergeVertices(g, 1e-4);
  const p = new Float32Array(g.attributes.position.array), n = g.attributes.normal ? new Float32Array(g.attributes.normal.array) : null, m = { v: put(p) };
  if (!n) { g.computeVertexNormals(); m.n = put(new Float32Array(g.attributes.normal.array)); } else m.n = put(n);
  if (g.attributes.color) { const c = g.attributes.color, o = new Float32Array(c.count * 4); for (let i = 0; i < c.count; i++) o.set([srgb(c.getX(i)), srgb(c.getY(i)), srgb(c.getZ(i)), 1], i * 4); m.c = put(o); }
  if (g.attributes.uv) m.u = put(new Float32Array(g.attributes.uv.array).map((v, i) => (i % 2 ? 1 - v : v)));
  // Godot winds triangles the other way round.
  const src = g.index ? g.index.array : Uint32Array.from({ length: p.length / 3 }, (_, i) => i), ix = new Int32Array(src.length); for (let i = 0; i < ix.length; i += 3) { ix[i] = src[i]; ix[i + 1] = src[i + 2]; ix[i + 2] = src[i + 1]; } m.i = put(ix);
  meshes.push(m); return meshes.length - 1;
}
const TILE = 9, tileOf = (x, z) => Math.floor((x + 18) / TILE) * 8 + Math.floor((z + 18) / TILE);
function split(g) {
  if (!g.index) g = mergeVertices(g, 1e-4); if (!g.attributes.normal) g.computeVertexNormals();
  const p = g.attributes.position, ix = g.index.array, bins = new Map();
  for (let i = 0; i < ix.length; i += 3) { const k = tileOf((p.getX(ix[i]) + p.getX(ix[i + 1]) + p.getX(ix[i + 2])) / 3, (p.getZ(ix[i]) + p.getZ(ix[i + 1]) + p.getZ(ix[i + 2])) / 3); if (!bins.has(k)) bins.set(k, []); bins.get(k).push(ix[i], ix[i + 1], ix[i + 2]); }
  return [...bins.values()].map((list) => { const map = new Map(), o = new T.BufferGeometry(), idx = list.map((v) => { if (!map.has(v)) map.set(v, map.size); return map.get(v); }); for (const [n, a] of Object.entries(g.attributes)) { const arr = new Float32Array(map.size * a.itemSize); for (const [from, to] of map) for (let c = 0; c < a.itemSize; c++) arr[to * a.itemSize + c] = a.array[from * a.itemSize + c]; o.setAttribute(n, new T.BufferAttribute(arr, a.itemSize)); } o.setIndex(idx); return o; });
}
function tree(o, key) {
  const q = o.quaternion, d = { n: o.name, p: o.position.toArray().map(r4), q: [q.x, q.y, q.z, q.w].map(r4), s: o.scale.toArray().map(r4) };
  if (!o.visible) d.hide = 1;
  if (o.isMesh) {
    d.k = key(o); const big = ['ground', 'clay', 'stone', 'gloss', 'metal', 'paper', 'lamp'].includes(d.k) && o.parent?.isScene && !o.isInstancedMesh;
    if (big) { const base = { q: d.q, p: d.p, s: d.s, n: '', k: d.k, c: [], ...(o.castShadow && { cast: 1 }) }; delete d.k; d.c = split(o.geometry).map((g) => ({ ...base, m: mesh(g) })); d.n = ''; return d; }
    d.m = mesh(o.geometry); if (o.castShadow) d.cast = 1; if (o.material.map) d.t = tex(o.material.map);
    if (o.isInstancedMesh) { const N = o.count, a = new Float32Array(N * 16), e = o.instanceMatrix.array, c = new T.Color(); for (let i = 0; i < N; i++) { const k = i * 16; a.set([e[k], e[k + 4], e[k + 8], e[k + 12], e[k + 1], e[k + 5], e[k + 9], e[k + 13], e[k + 2], e[k + 6], e[k + 10], e[k + 14]], k); o.getColorAt(i, c); a.set([srgb(c.r), srgb(c.g), srgb(c.b), 1], k + 12); } const bins = new Map(); for (let i = 0; i < N; i++) { const k = tileOf(a[i * 16 + 3], a[i * 16 + 11]); if (!bins.has(k)) bins.set(k, []); bins.get(k).push(i); } const { m, k, cast } = d; delete d.m; delete d.k; delete d.cast; d.n = k; d.c = [...bins.values()].map((l) => { const b = new Float32Array(l.length * 16); l.forEach((i, j) => b.set(a.subarray(i * 16, i * 16 + 16), j * 16)); return { n: '', p: [0, 0, 0], q: [0, 0, 0, 1], s: [1, 1, 1], m, k, ...(cast && { cast }), inst: [l.length, ...put(b)], c: [] }; }); return d; }
  }
  d.c = o.children.filter((x) => !x.isLight).map((x) => tree(x, key)); return d;
}
const run = async () => {
  await Promise.all([document.fonts.load('40px "Yeon Sung"', '범마을회관등불잡화점붕어빵'), document.fonts.ready]);
  const scene = new T.Scene(), w = buildWorld(scene); w.redraw.forEach((f) => f());
  for (const o of w.pools) scene.remove(o); // real lights in Godot
  const ground = scene.children[0], sides = scene.children[1], I = [];
  const key = (o) => {
    if (o === ground) return 'ground'; if (o === sides) return 'sides'; const i = w.waters.indexOf(o.material); if (i === 0) return 'basin'; if (i === 1) return 'river'; if (i > 1) return 'cut';
    if (o.material.isShaderMaterial) return 'fall'; if (o === w.fallen) return 'fallen'; if (o === w.grass) return 'grass'; if (o.isInstancedMesh) { I.push(1); return o.count > 5000 ? 'leaves' : 'flowers'; } if (o.material.map) return 'sign'; return o.name || 'clay';
  };
  w.snowman.name = 'snowman'; let duck = 0; for (const o of scene.children) if (o.isGroup && o !== w.snowman) o.name = 'duck' + duck++;
  const me = friend(), gab = keeper(() => 0), out = { world: tree(scene, key), me: tree(me.root, (o) => o.name), gab: tree(gab.root, (o) => o.name), faces: {}, meshes, solids, lamps: w.lamps, spots: w.lampSpots, steam: w.steam, chimney: w.chimney };
  for (const [n, f] of [['me', me], ['gab', gab]]) out.faces[n] = Object.fromEntries(Object.entries(f.maps).map(([k, t]) => [k, tex(t)]));
  const all = new Uint8Array(size); let at = 0; for (const c of chunks) { all.set(c, at); at += c.length; }
  let s = ''; for (let i = 0; i < all.length; i += 32768) s += String.fromCharCode.apply(null, all.subarray(i, i + 32768));
  return { json: JSON.stringify(out), bin: btoa(s), images };
};
window.dump = run;
