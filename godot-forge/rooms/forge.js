// Dumps every room: shapes by material, signs, lights, and where people stand.
import { mergeGeometries, mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { FIRST } from './rooms.js'; import { MORE } from './more.js'; import { HOMES } from './homes.js'; import { LIGHT } from './light.js'; import { HALLS } from './halls.js'; import { NESTS } from './nests.js'; import { OWN } from './own.js'; import { BACK1, BACK2 } from './back.js'; import { COME } from './come.js'; import { WANDER } from './wander.js';
const ROOMS = { ...FIRST, ...MORE, ...LIGHT, ...HALLS, ...HOMES, ...NESTS, ...OWN, ...BACK1, ...BACK2, ...COME, ...WANDER };
const chunks = [], meshes = [], images = []; let size = 0;
const put = (a) => { const b = new Uint8Array(a.buffer, a.byteOffset, a.byteLength), at = size; chunks.push(b); size += b.length; return [at, b.length]; };
const srgb = (v) => (v <= 0.0031308 ? v * 12.92 : 1.055 * Math.max(0, v) ** (1 / 2.4) - 0.055);
function mesh(g) {
  g = mergeVertices(g, 1e-4); const c = g.attributes.color, o = new Float32Array(c.count * 4); for (let i = 0; i < c.count; i++) o.set([srgb(c.getX(i)), srgb(c.getY(i)), srgb(c.getZ(i)), 1], i * 4);
  const s = g.index.array, ix = new Int32Array(s.length); for (let i = 0; i < s.length; i += 3) { ix[i] = s[i]; ix[i + 1] = s[i + 2]; ix[i + 2] = s[i + 1]; }
  meshes.push({ v: put(new Float32Array(g.attributes.position.array)), n: put(new Float32Array(g.attributes.normal.array)), c: put(o), i: put(ix) }); return meshes.length - 1;
}
window.dump = async () => {
  await Promise.all([document.fonts.load('40px "Yeon Sung"', '느긋한빵집'), document.fonts.ready]); const rooms = {};
  for (const [id, f] of Object.entries(ROOMS)) { const w = f(); rooms[id] = { c: Object.entries(w.b.parts).map(([k, l]) => ({ k, m: mesh(mergeGeometries(l)) })), s: w.signs.map((s) => { images.push(s.t.image.toDataURL('image/png')); return { t: images.length - 1, w: s.w, h: s.h, p: s.p, r: s.r }; }), glows: w.glows, places: w.places, rails: w.rails ?? [], forms: w.forms ?? [], fire: w.fire ?? null, mirrors: w.mirrors ?? [], seats: w.seats ?? [], more: w.more ?? {}, out: w.out.map((q) => q.map((v) => Math.round(v * 100) / 100)) }; }
  const all = new Uint8Array(size); let q = 0; for (const c of chunks) { all.set(c, q); q += c.length; } let s = ''; for (let i = 0; i < all.length; i += 32768) s += String.fromCharCode.apply(null, all.subarray(i, i + 32768));
  return { json: JSON.stringify({ meshes, rooms }), bin: btoa(s), images };
};
