// Dumps every thing you can hold: shapes by material.
import { mergeGeometries, mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { Builder } from '../kit.js';
import { GOODS } from './goods.js';
import { YARD } from './yard.js';
import { TOOLS } from './tools.js';
import { WILD } from './wild.js';
import { HOME } from './home.js';
import { FLOCK } from './flock.js';
import { BOATS } from './boats.js';
import { TALES } from './tales.js';
import { NARU } from './naru.js';
import { SETTLE } from './settle.js';
import { SUPPER } from './supper.js';
import { PARCEL } from './parcel.js';
import { NASERA } from './nasera.js';
import { SIBLINGS } from './siblings.js'; import { LIFE } from './life.js';
import { FIELD } from './field.js'; import { FURROW } from './furrow.js';
import { COOK } from './cook.js'; import { FEAST } from './feast.js'; import { HARVEST } from './harvest.js'; import { LETTERS } from './letters.js'; import { ACROSS } from './across.js'; import { QUAY } from './quay.js'; import { LITTLE } from './little.js'; import { TANK } from './tank.js'; import { ERRAND } from './errand.js'; import { CRUMB } from './crumb.js'; import { HALL } from './hall.js'; import { HEARTH, SPRING, SUMMER } from './hearth.js';
const chunks = [], meshes = []; let size = 0;
const put = (a) => { const b = new Uint8Array(a.buffer, a.byteOffset, a.byteLength), at = size; chunks.push(b); size += b.length; return [at, b.length]; };
const srgb = (v) => (v <= 0.0031308 ? v * 12.92 : 1.055 * Math.max(0, v) ** (1 / 2.4) - 0.055);
function mesh(g) {
  g = mergeVertices(g, 1e-4); const c = g.attributes.color, o = new Float32Array(c.count * 4); for (let i = 0; i < c.count; i++) o.set([srgb(c.getX(i)), srgb(c.getY(i)), srgb(c.getZ(i)), 1], i * 4);
  const s = g.index.array, ix = new Int32Array(s.length); for (let i = 0; i < s.length; i += 3) { ix[i] = s[i]; ix[i + 1] = s[i + 2]; ix[i + 2] = s[i + 1]; }
  meshes.push({ v: put(new Float32Array(g.attributes.position.array)), n: put(new Float32Array(g.attributes.normal.array)), c: put(o), i: put(ix) }); return meshes.length - 1;
}
window.dump = async () => {
  const goods = {}; for (const [id, f] of Object.entries({ ...GOODS, ...YARD, ...TOOLS, ...WILD, ...FIELD, ...FURROW, ...HOME, ...FLOCK, ...BOATS, ...TALES, ...NARU, ...SETTLE, ...SUPPER, ...SIBLINGS, ...LIFE, ...NASERA, ...PARCEL, ...ACROSS, ...FEAST, ...HEARTH, ...SPRING, ...SUMMER, ...HARVEST, ...LETTERS, ...COOK, ...QUAY, ...LITTLE, ...TANK, ...ERRAND, ...CRUMB, ...HALL })) { const b = new Builder(); f(b); goods[id] = Object.entries(b.parts).map(([k, l]) => ({ k, m: mesh(mergeGeometries(l)) })); }
  const all = new Uint8Array(size); let q = 0; for (const c of chunks) { all.set(c, q); q += c.length; } let s = ''; for (let i = 0; i < all.length; i += 32768) s += String.fromCharCode.apply(null, all.subarray(i, i + 32768));
  return { json: JSON.stringify({ meshes, goods }), bin: btoa(s), images: [] };
};
