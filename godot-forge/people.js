// The people, exported joint by joint.
import * as T from 'three';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { friend, keeper } from './figure.js';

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
function tree(o, key) {
  const q = o.quaternion, d = { n: o.name, p: o.position.toArray().map(r4), q: [q.x, q.y, q.z, q.w].map(r4), s: o.scale.toArray().map(r4) };
  if (!o.visible) d.hide = 1;
  if (o.isMesh) {
    d.k = key(o); d.m = mesh(o.geometry); if (o.castShadow) d.cast = 1; if (o.material.map) d.t = tex(o.material.map);
  }
  d.c = o.children.filter((x) => !x.isLight).map((x) => tree(x, key)); return d;
}
const run = async () => {
  const me = friend(), gab = keeper(() => 0), out = { me: tree(me.root, (o) => o.name), gab: tree(gab.root, (o) => o.name), faces: {}, meshes };
  for (const [n, f] of [['me', me], ['gab', gab]]) out.faces[n] = Object.fromEntries(Object.entries(f.maps).map(([k, t]) => [k, tex(t)]));
  const cape = gab.root.getObjectByName('cape'); out.cape = tex(cape.material.map);
  const all = new Uint8Array(size); let at = 0; for (const c of chunks) { all.set(c, at); at += c.length; } let s = ''; for (let i = 0; i < all.length; i += 32768) s += String.fromCharCode.apply(null, all.subarray(i, i + 32768));
  return { json: JSON.stringify(out), bin: btoa(s), images };
};
window.dump = run;
