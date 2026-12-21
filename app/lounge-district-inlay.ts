// District paths are wayfinding art only. All marks (including doorstep
// tiles and the inlaid plaza roundel) share one indexed, opaque mesh.
// Nothing here participates in collision, picking, lighting or the tick.
import * as THREE from 'three';
import type { DistrictId } from './lounge-districts';

type Point = { x: number; z: number };
type Strip = Point & { w: number; d: number; tone: string };
export type StreetPlan = {
  paving: readonly Strip[];
  entries: readonly (Point & { color?: string })[];
  center: Point;
  deck?: Point & { w: number; d: number };
};
type Point2 = [number, number];
const INK = {
  farm:     { trim: '#846143', mid: '#bd9359', light: '#e5c48b', accent: '#58815b' },
  ranch:    { trim: '#83553d', mid: '#b88859', light: '#e3c58c', accent: '#924b38' },
  market:   { trim: '#99563b', mid: '#bd7b50', light: '#efd398', accent: '#427d78' },
  hillside: { trim: '#877165', mid: '#b39a80', light: '#e9d6b2', accent: '#996174' },
  foothill: { trim: '#66574f', mid: '#978576', light: '#dfc69d', accent: '#a55f40' },
  harbor:   { trim: '#49636a', mid: '#929d97', light: '#e0ceb1', accent: '#377786' },
};

// The highest paved lane sits at 0.034. Small layer gaps keep motifs
// comfortably above it without raising thresholds under the character.
const BASE = 0.038;
const TAU = 2 * Math.PI;

class Inlay {
  private positions: number[] = [];
  private colors: number[] = [];
  private indices: number[] = [];
  private color = new THREE.Color();
  private ink: typeof INK[DistrictId];

  private readonly district: DistrictId;
  constructor(district: DistrictId) {
    this.district = district;
    this.ink = INK[district];
  }

  /** A convex polygon ordered clockwise as seen on the minimap (+z south). */
  private tile(points: Point2[], paint: string, layer: number) {
    const start = this.positions.length / 3;
    const c = this.color.set(paint);
    for (const [x, z] of points) {
      this.positions.push(x, BASE + layer * 0.002, z);
      this.colors.push(c.r, c.g, c.b);
    }
    for (let i = 2; i < points.length; i++) this.indices.push(start, start + i, start + i - 1);
  }

  private bar(x: number, z: number, w: number, d: number, paint: string, layer = 0) {
    const u = w / 2, v = d / 2;
    this.tile([[x - u, z - v], [x + u, z - v], [x + u, z + v], [x - u, z + v]], paint, layer);
  }

  private oval(x: number, z: number, w: number, d: number, paint: string, layer: number, angle = 0, n = 8) {
    const sx = Math.cos(angle), sz = Math.sin(angle);
    const pts: Point2[] = [];
    for (let i = 0; i < n; i++) {
      const a = TAU * i / n;
      const u = w * Math.cos(a) * 0.5, v = d * Math.sin(a) * 0.5;
      pts.push([x + u * sx - v * sz, z + u * sz + v * sx]);
    }
    this.tile(pts, paint, layer);
  }

  // Short grasses, berry heads and little pairs of stones. Keep the outer
  // silhouette broken up, with no new alpha cards or animated scenery.
  private verge(x: number, z: number, seed: number) {
    if (seed % 3 === 0) {
      this.oval(x, z, 0.38, 0.21, '#9e9178', 0, -0.33, 5);
      this.oval(x, z - 0.04, 0.31, 0.14, '#cfc2a6', 1, -0.33, 5);
      this.oval(x + 0.25, z + 0.09, 0.18, 0.15, '#a89b83', 0, 0, 5);
    } else {
      for (const s of [-1, 0, 1]) {
        const tip = x + s * 0.3;
        this.tile([[tip, z - (s ? 0.14 : 0.31)], [x + 0.1, z + 0.11], [x - 0.09, z + 0.11]], s ? '#899256' : '#68774f', 0);
      }
      this.oval(x, z - 0.29, 0.18, 0.15, seed % 2 ? '#db8366' : '#f3c052', 1, 0, 5);
      this.oval(x + 0.24, z - 0.13, 0.15, 0.13, '#fff1cd', 1, 0, 5);
    }
  }

  /** Short ends of broad plazas. Continue the kerb around the corners,
   * leaving a break for the paths from the garden, shops and fields. */
  private apron(p: Strip, plan: StreetPlan) {
    const { mid, light, trim } = this.ink;
    const n = Math.round(p.d / 0.94);
    const step = p.d / n;
    for (const s of [-1, 1]) {
      const x = p.x + s * (p.w / 2 - 0.16);
      for (let i = 0; i < n; i++) {
        const z = p.z + (i + 0.5) * step - p.d / 2;
        if (Math.abs(z - p.z) < 1.19) continue;
        this.bar(x, z, 0.29, step - 0.04, i % 3 ? mid : light);
        this.bar(x - s * 0.16, z, 0.045, step, trim);
        if (i === 1 || i === n - 2) this.verge(x + s * 0.51, z, i + 2 * s);
      }
    }
    // A broken ring of wedge-shaped pavers keys the motif into the floor.
    const r = this.district === 'market' ? 2.09 : 1.74;
    for (let j = 0; j < 20; j++) {
      const a = j * TAU / 20, b = a + TAU / 20 - 0.014;
      const at = (t: number, d: number): Point2 => [plan.center.x + Math.cos(t) * d, plan.center.z + Math.sin(t) * d];
      this.tile([at(a, r), at(a, r + 0.26), at(b, r + 0.26), at(b, r)], j % 5 ? light : mid, 1);
    }
    if (this.district === 'market') {
      for (const side of [-1, 1]) {
        for (let i = 0; i < 6; i++) {
          const x = p.x + side * (2.65 + i * 0.83);
          for (const offset of [-0.72, 0.72]) {
            this.oval(x, p.z + offset, 0.49, 0.49, i % 2 ? mid : this.ink.accent, 1, 0, 4);
            this.oval(x, p.z + offset, 0.2, 0.2, light, 2, 0, 4);
          }
        }
      }
    }
  }

  /** A stepping-stone approach between a courtyard and the nearest path. */
  steps(x: number, z: number, dx: number, dz: number, n: number) {
    for (let i = 0; i < n; i++) {
      const a = x + i * dx + (dz ? Math.sin(i * 5) * 0.13 : 0);
      const b = z + i * dz + (dx ? Math.sin(i * 5) * 0.13 : 0);
      const angle = (dx ? Math.PI / 2 : 0) + Math.sin(i * 4) * 0.17;
      this.oval(a, b + 0.05, 1.05, 0.6, this.ink.trim, 0, angle, 6);
      this.oval(a, b, 1.04, 0.57, i % 3 ? this.ink.light : this.ink.mid, 1, angle, 6);
      if (i % 3 === 1) this.verge(a + (dz ? 0.8 : 0), b + (dx ? 0.78 : 0), i + 1);
    }
  }

  /** Leave crossings and approaches open, even where two strips overlap. */
  roads(plan: StreetPlan) {
    const { mid, light, trim, accent } = this.ink;
    const rural = this.district === 'farm' || this.district === 'ranch';
    const cobbled = this.district === 'hillside' || this.district === 'foothill';
    for (const p of plan.paving) {
      if (p.tone === 'wood' || p.tone === 'stair') continue;
      const alongX = p.w >= p.d;
      const length = Math.max(p.w, p.d);
      const half = Math.min(p.w, p.d) / 2;
      const count = Math.ceil(length / (rural ? 2.1 : 1.1));
      const stride = length / count;
      if (p.w > 6 && p.d > 5) this.apron(p, plan);
      for (const side of [-1, 1]) for (let i = 0; i < count; i++) {
        const along = (i + 0.5) * stride - length / 2;
        const across = side * (half - 0.14);
        const x = p.x + (alongX ? along : across), z = p.z + (alongX ? across : along);
        if (plan.paving.some(q => p !== q && Math.abs(q.x - x) < q.w / 2 + 0.36 && Math.abs(q.z - z) < q.d / 2 + 0.36)) continue;
        if (plan.entries.some(q => Math.abs(q.x - x) < 1.1 && Math.abs(q.z - z) < 0.86)) continue;
        if (half > 0.98 && (i + side * 2) % (rural ? 6 : 5) === 0) {
          const u = x + (alongX ? 0 : side * 0.65), v = z + (alongX ? side * 0.65 : 0);
          const water = this.district === 'harbor' && v > p.z && p.tone === 'quay'
            || this.district === 'ranch' && Math.abs(u) < 2;
          if (!water && !(this.district === 'farm' && v < -7)) this.verge(u, v, i + side);
        }
        const edge = (offset: number, w: number, d: number, color: string, layer = 0) =>
          this.bar(x - (alongX ? 0 : side * offset), z - (alongX ? side * offset : 0), alongX ? w : d, alongX ? d : w, color, layer);
        if (rural) {
          // Worn wagon ruts. Leave the short paths between fields uncluttered.
          if (half > 0.9 && half < 2) edge(half - 0.72, stride * 0.94, 0.065, '#96724e');
          if ((i + side) % 3 === 0) edge(0, stride * 0.47, 0.12, light);
          else edge(0, stride * 0.72, 0.08, mid);
        } else {
          edge(0, stride - 0.035, 0.23, cobbled ? (i % 3 ? mid : light) : i % 5 ? mid : accent);
          edge(0.135, stride, 0.055, trim, 1);
          if (!cobbled) edge(0.23, stride, 0.05, light);
        }
      }
    }
  }

  entry({ x, z, color = this.ink.accent }: Point & { color?: string }) {
    const { light, trim } = this.ink;
    if (this.district === 'market') {
      // Fringed, shop-coloured woven mats below the service counters.
      this.bar(x, z, 1.95, 1.02, color, 2);
      for (const side of [-1, 1]) {
        this.bar(x, z + side * 0.39, 1.95, 0.05, light, 3);
        for (let j = -3; j <= 3; j++) this.bar(x + side, z + j * 0.14, 0.14, 0.075, light, 3);
        this.oval(x + side * 0.64, z, 0.3, 0.34, light, 3, 0, 4);
      }
      return;
    }
    // A stone apron and two inset colour bands that match the house sign.
    this.bar(x, z - 0.19, 1.58, 0.87, trim, 2);
    this.bar(x, z - 0.19, 1.48, 0.77, light, 3);
    this.bar(x, z - 0.19, 1.38, 0.66, color, 4);
    for (const side of [-1, 1]) {
      this.bar(x + side * 0.54, z - 0.19, 0.055, 0.66, light, 5);
      this.oval(x + side * 0.35, z + 0.38, 0.64, 0.32, this.ink.mid, 2, side * 0.06);
    }
    this.oval(x, z - 0.19, 0.44, 0.31, light, 5, 0, 4);
  }

  /** Distinct local emblems. All pieces lie flat in the pavement. */
  roundel({ x, z }: Point) {
    const { trim, mid, light, accent } = this.ink;
    const size = this.district === 'ranch' ? 2.52 : this.district === 'market' ? 4.1 : 3.4;
    this.oval(x, z, size, size, trim, 2, 0, 24);
    this.oval(x, z, size - 0.17, size - 0.17, light, 3, 0, 24);
    this.oval(x, z, size - 0.35, size - 0.35, mid, 4, 0, 24);
    if (this.district === 'farm') {
      this.bar(x, z + 0.27, 0.1, 1.22, accent, 5);
      for (const side of [-1, 1]) {
        this.oval(x + side * 0.47, z - 0.29, 1.16, 0.54, accent, 5, -side * 0.54);
        this.oval(x + side * 0.41, z - 0.2, 0.83, 0.07, light, 6, -side * 0.54);
      }
      this.oval(x, z + 0.78, 1.12, 0.25, trim, 6);
    } else if (this.district === 'ranch') {
      // Horseshoe with brass nailheads.
      this.oval(x, z, 1.45, 1.66, accent, 5, 0, 14);
      this.oval(x, z, 0.82, 1, mid, 6, 0, 14);
      this.bar(x, z - 0.56, 0.84, 0.64, mid, 7);
      for (const side of [-1, 1]) for (const off of [-0.24, 0.12, 0.48])
        this.oval(x + side * (0.56 - off * off * 0.75), z + off, 0.12, 0.12, light, 8);
    } else if (this.district === 'foothill') {
      for (const side of [-1, 1]) {
        const a = x + side * 0.36, top = z - (side < 0 ? 0.94 : 0.5);
        this.tile([[a, top], [a + 0.78, z + 0.59], [a - 0.78, z + 0.59]], side < 0 ? trim : accent, side < 0 ? 5 : 6);
        this.tile([[a, top], [a + 0.24, top + (z + 0.59 - top) * 0.31], [a - 0.24, top + (z + 0.59 - top) * 0.31]], light, 7);
      }
      this.bar(x, z + 0.78, 1.5, 0.075, light, 5);
    } else if (this.district === 'hillside') {
      for (let j = 0; j < 6; j++) {
        const a = j * TAU / 6;
        this.oval(x + 0.63 * Math.cos(a), z + 0.63 * Math.sin(a), 1.03, 0.63, j % 2 ? accent : light, 5, a);
      }
      this.oval(x, z, 0.59, 0.59, trim, 6);
      this.oval(x, z, 0.4, 0.4, '#f6c678', 7);
    } else {
      // A woven eight-point star at the market, a compass rose at the pier.
      const harbor = this.district === 'harbor';
      for (let j = 0; j < 8; j++) {
        const a = j * TAU / 8;
        const diamond = (r: number, b: number): Point2 => [x + Math.cos(b) * r, z + Math.sin(b) * r];
        const tip = diamond((j % 2 && harbor ? 0.31 : 0.42) * size, a);
        const inset = harbor ? 0.41 : 0.81;
        this.tile([[x, z], diamond(inset, a - TAU / 16), tip], harbor && j === 6 ? '#b95139' : accent, 5);
        this.tile([[x, z], tip, diamond(inset, a + TAU / 16)], light, 5);
      }
      this.oval(x, z, 0.6, 0.6, trim, 6);
      this.oval(x, z, 0.39, 0.39, light, 7);
    }
  }

  /** The dock and bridge are raised. Plank seams and rivets are part of this
   * batch too, replacing a row of separate meshes at the harbor. */
  planks(deck: NonNullable<StreetPlan['deck']>) {
    const pier = this.district === 'harbor';
    const length = pier ? deck.d : deck.w, width = pier ? deck.w : deck.d;
    const n = Math.ceil(length / 0.55);
    const level = ((pier ? 0.194 : 0.234) - BASE) / 0.002;
    for (let i = 0; i < n; i++) {
      const offset = (i + 0.5) * length / n - length / 2;
      const x = deck.x + (pier ? 0 : offset), z = deck.z + (pier ? offset : 0);
      this.bar(x, z, pier ? width - 0.1 : 0.045, pier ? 0.045 : width - 0.1, '#714728', level);
      for (const side of [-1, 1]) {
        const edge = side * (width / 2 - 0.28);
        this.oval(x + (pier ? edge : 0.13), z + (pier ? 0.13 : edge), 0.095, 0.095, '#d5ac70', level, 0, 6);
      }
    }
  }

  geometry() {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.positions, 3));
    const uv = new Float32Array(this.positions.length / 3 * 2);
    for (let i = 0; i < this.positions.length; i += 3) {
      uv[i / 3 * 2] = this.positions[i] / 4;
      uv[i / 3 * 2 + 1] = -this.positions[i + 2] / 4;
    }
    g.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
    g.setAttribute('color', new THREE.Float32BufferAttribute(this.colors, 3));
    g.setIndex(this.indices);
    g.computeVertexNormals();
    return g;
  }
}

export function districtInlay(district: DistrictId, plan: StreetPlan) {
  const art = new Inlay(district);
  art.roads(plan);
  const { x, z } = plan.center;
  if (district === 'hillside') {
    art.steps(x - 1.2, z - 4, -0.4, -0.75, 6);
    art.steps(x - 5.45, z, -0.76, -0.1, 4);
    art.steps(x + 5.45, z, 0.76, 0.26, 9);
  } else if (district === 'farm') {
    for (const side of [-1, 1]) {
      art.steps(x + side * 2.45, z, side * 0.79, -0.15, 7);
      art.steps(x, z + side * 2.45, 0, side * 0.73, 4);
    }
  } else if (district === 'ranch') {
    for (const p of plan.entries) if (p.z < z - 4) art.steps(p.x, z - 2, 0, -0.73, 3);
  }
  for (const entry of plan.entries) art.entry(entry);
  art.roundel(plan.center);
  if (plan.deck) art.planks(plan.deck);
  return art.geometry();
}
