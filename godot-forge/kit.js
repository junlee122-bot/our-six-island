// Diorama kit: one clay-like material family, geometry helpers and the
// builder that merges static pieces into a few draw calls.
import * as T from 'three';
import { mergeGeometries, mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';

export const U = {
  uSnow: { value: 0 }, uWet: { value: 0 }, uRain: { value: 0 }, uTime: { value: 0 },
  uSky: { value: new T.Color('#bcd8e4') }, uRim: { value: 0.3 }, uWind: { value: 0.5 },
};
export const rnd = (() => { let s = 7; const f = () => ((s = (s * 16807) % 2147483647) / 2147483647); f.at = (v = s) => (s = v); return f; })(); // rnd.at(): where the row of chances stands; rnd.at(s) puts it there
export const rr = (a, b) => a + (b - a) * rnd();
export const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
export const lerp = (a, b, t) => a + (b - a) * t;
export const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };

const NOISE = `
float h31(vec3 p){p=fract(p*vec3(.1031,.103,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}`;

/** Everything shares this: painted unevenness, snow settling on top faces, wet darkening, soft sky rim. */
export function clay(params = {}, { snow = 1, wet = 1, grain = 1, puff = 0, ground = 0, sway = 0, bury = 0, glow = 0 } = {}) {
  const m = new T.MeshStandardMaterial({ roughness: 0.82, metalness: 0, ...params });
  const f = (v) => v.toFixed(3);
  m.customProgramCacheKey = () => ['clay', snow, wet, grain, puff, ground, sway, bury, glow].join();
  m.onBeforeCompile = (s) => {
    Object.assign(s.uniforms, U);
    s.vertexShader = s.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vWP;varying vec3 vWN;uniform float uSnow,uTime,uWind;')
      .replace('#include <begin_vertex>', `#include <begin_vertex>
        transformed.y += ${f(puff)}*uSnow*smoothstep(.45,.95,objectNormal.y);
        #ifdef USE_INSTANCING
          { vec3 ip=instanceMatrix[3].xyz; float sw=sin(uTime*1.7+ip.x*.8+ip.z*1.1)+.5*sin(uTime*4.1+ip.x*3.+ip.z*2.);
            transformed.xz+=${f(sway)}*uWind*sw*(transformed.y+.12); transformed.y*=1.-${f(bury)}*uSnow; }
        #endif`)
      .replace('#include <project_vertex>', `#include <project_vertex>
        { vec4 wq=vec4(transformed,1.); vec3 nq=objectNormal;
        #ifdef USE_INSTANCING
          wq=instanceMatrix*wq; nq=mat3(instanceMatrix)*nq;
        #endif
        vWP=(modelMatrix*wq).xyz; vWN=normalize(mat3(modelMatrix)*nq); }`);
    s.fragmentShader = s.fragmentShader
      .replace('#include <common>', `#include <common>
        varying vec3 vWP;varying vec3 vWN;
        uniform float uSnow,uWet,uRain,uTime,uRim;uniform vec3 uSky;float gSnow=0.,gPud=0.;${NOISE}`)
      .replace('#include <color_fragment>', `#include <color_fragment>
        { vec3 wn=normalize(vWN); float n1=vn(vWP*2.3), n2=vn(vWP*9.);
          diffuseColor.rgb*=1.+${f(grain)}*((n1-.5)*.2+(n2-.5)*.12);
          float up=smoothstep(.0,.35,wn.y);
          diffuseColor.rgb*=1.-${f(wet)}*uWet*(.18+.2*up);
          ${ground ? `
          gPud=smoothstep(.56,.66,vn(vec3(vWP.xz*.42,3.))*.75+n1*.25)*smoothstep(.2,.9,uWet)*smoothstep(.9,.99,wn.y);
          vec2 cell=floor(vWP.xz*1.6); vec2 fr=fract(vWP.xz*1.6)-.5; float hh=h31(vec3(cell,1.));
          float tt=fract(uTime*.9+hh); float ring=smoothstep(.05,.0,abs(length(fr-(hh-.5)*.4)-tt*.42))*(1.-tt)*uRain;
          vec3 pv=normalize(cameraPosition-vWP);
          diffuseColor.rgb=mix(diffuseColor.rgb,mix(diffuseColor.rgb*.45,uSky,.3+.5*pow(1.-pv.y,2.)),gPud);
          diffuseColor.rgb+=ring*(.1+.22*gPud);` : ''}
          float edge=(n1-.5)*.5+(n2-.5)*.22;
          gSnow=${f(snow)}*smoothstep(.0,.16,uSnow*1.35-.62+wn.y*.62+edge*.55-(1.-wn.y)*.25)*smoothstep(.12,.42,wn.y)*step(.01,uSnow);
          gSnow=clamp(gSnow,0.,1.);
          diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.90,.935,.98)*(.97+.05*n2),gSnow);
        }`)
      .replace('#include <normal_fragment_begin>', `#include <normal_fragment_begin>
        ${sway ? 'normal=normalize(vNormal);' : ''}`)
      .replace('#include <roughnessmap_fragment>', `#include <roughnessmap_fragment>
        roughnessFactor=mix(roughnessFactor,.34,${f(wet)}*uWet*.75);
        roughnessFactor=mix(roughnessFactor,.12,gPud); roughnessFactor=mix(roughnessFactor,.88,gSnow);`)
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
${glow ? 'totalEmissiveRadiance*=vColor.rgb;' : ''}`)
      .replace('#include <opaque_fragment>', `
        { vec3 V=normalize(cameraPosition-vWP); float fr=pow(1.-clamp(dot(V,normalize(vWN)),0.,1.),3.);
          outgoingLight+=uSky*uRim*fr*(.35+.65*smoothstep(-.4,.8,vWN.y)); }
        #include <opaque_fragment>`);
  };
  return m;
}

const V = (x, y, z) => new T.Vector3(x, y, z);
const M4 = new T.Matrix4(), Q = new T.Quaternion(), E = new T.Euler();
export function place(g, { p = [0, 0, 0], r = [0, 0, 0], s = 1 } = {}) {
  E.set(...r); Q.setFromEuler(E);
  const sc = typeof s === 'number' ? V(s, s, s) : V(...s);
  g.applyMatrix4(M4.compose(V(...p), Q, sc));
  return g;
}
export function tint(g, color, jitter = 0) {
  const c = new T.Color(color);
  if (jitter) c.offsetHSL(rr(-0.012, 0.012), rr(-jitter, jitter) * 0.5, rr(-jitter, jitter));
  const n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) c.toArray(a, i * 3);
  g.setAttribute('color', new T.BufferAttribute(a, 3));
  return g;
}
const clean = (g) => {
  const o = g.index ? g.toNonIndexed() : g;
  for (const k of Object.keys(o.attributes)) if (!['position', 'normal', 'color'].includes(k)) o.deleteAttribute(k);
  return o;
};

/** Recomputes normals without a visible seam where a sphere closes. */
export const smoothen = (g) => { g.deleteAttribute('uv'); g.deleteAttribute('normal'); const o = mergeVertices(g, 1e-4); o.computeVertexNormals(); return o; };
export const box = (w, h, d, r = 0.04, seg = 1) => new RoundedBoxGeometry(w, h, d, seg, Math.min(r, w / 2.01, h / 2.01, d / 2.01));
export const cyl = (r0, r1, h, n = 12) => new T.CylinderGeometry(r0, r1, h, n, 1);
export const ball = (r, w = 16, h = 12) => new T.SphereGeometry(r, w, h);
export const cap = (r, l, n = 10) => new T.CapsuleGeometry(r, l, 4, n);
/** Turned shape. The profile may be listed top-down or bottom-up; either way it faces outward. */
export const lathe = (pts, n = 20) => {
  let a = 0; for (let i = 1; i < pts.length; i++) a += (pts[i][0] + pts[i - 1][0]) * (pts[i][1] - pts[i - 1][1]);
  return new T.LatheGeometry((a < 0 ? [...pts].reverse() : pts).map(([x, y]) => new T.Vector2(x, y)), n);
};
/** A lumpy ball: rocks, foliage, dough. */
export function blob(r, detail = 2, amp = 0.18, freq = 1.6, seed = rnd() * 99) {
  const g = new T.SphereGeometry(r, 6 + detail * 5, 5 + detail * 4), p = g.attributes.position;
  const v = V(0, 0, 0);
  for (let i = 0; i < p.count; i++) {
    v.fromBufferAttribute(p, i).normalize();
    const n = Math.sin(v.x * freq * 2.1 + seed) * Math.cos(v.y * freq * 2.4 + seed * 1.7) + Math.sin(v.z * freq * 2.7 + seed * 0.6) * 0.8;
    v.multiplyScalar(r * (1 + amp * n * 0.6));
    p.setXYZ(i, v.x, v.y, v.z);
  }
  return smoothen(g);
}
/** Sweeps an ellipse along points (ridges, branches, ropes, scarves). */
export function sweep(pts, rad, { n = 7, ry = 1, caps = true, half = false } = {}) {
  const P = pts.map((p) => (Array.isArray(p) ? V(...p) : p)), pos = [], idx = [];
  const ring = half ? n + 1 : n, up0 = V(0, 1, 0);
  for (let i = 0; i < P.length; i++) {
    const t = P[Math.min(i + 1, P.length - 1)].clone().sub(P[Math.max(i - 1, 0)]).normalize();
    let side = V(0, 0, 0).crossVectors(t, Math.abs(t.y) > 0.95 ? V(0, 0, 1) : up0).normalize();
    const up = V(0, 0, 0).crossVectors(side, t).normalize();
    const r = typeof rad === 'function' ? rad(i / (P.length - 1)) : rad;
    for (let k = 0; k < ring; k++) {
      const a = half ? (k / n) * Math.PI : (k / n) * Math.PI * 2;
      const q = P[i].clone().addScaledVector(side, Math.cos(a) * r).addScaledVector(up, Math.sin(a) * r * ry);
      pos.push(q.x, q.y, q.z);
    }
  }
  const lim = half ? n : ring;
  for (let i = 0; i < P.length - 1; i++) for (let k = 0; k < lim; k++) {
    const a = i * ring + k, b = i * ring + ((k + 1) % ring), c = a + ring, d = b + ring;
    idx.push(a, c, b, b, c, d);
  }
  if (caps) for (const e of [0, P.length - 1]) {
    const c = pos.length / 3; pos.push(P[e].x, P[e].y, P[e].z);
    for (let k = 0; k < lim; k++) { const a = e * ring + k, b = e * ring + ((k + 1) % ring); e ? idx.push(b, a, c) : idx.push(a, b, c); }
  }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals();
  return g;
}

export class Builder {
  constructor() { this.parts = {}; }
  add(g, color, t = {}, bucket = 'clay', jitter = 0) {
    const h = clean(place(g, t)); tint(h, color, jitter);
    if (color?.part) h.userData.part = color.part; // what it is of a home that can be painted (moshi/build.js, mark)
    (this.parts[bucket] ??= []).push(h);
    return this;
  }
  build(materials, parent, { cast = true } = {}) {
    for (const [k, list] of Object.entries(this.parts)) {
      const mesh = new T.Mesh(mergeGeometries(list), materials[k]);
      mesh.castShadow = cast; mesh.receiveShadow = true; mesh.name = k; parent.add(mesh);
    }
    this.parts = {};
  }
}

export function signTexture(w, h, draw) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  const g = c.getContext('2d'), t = new T.CanvasTexture(c);
  t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4;
  t.redraw = () => { g.clearRect(0, 0, w, h); draw(g, w, h); t.needsUpdate = true; };
  t.redraw();
  return t;
}
