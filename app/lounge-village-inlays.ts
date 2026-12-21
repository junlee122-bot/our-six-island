// Opaque ground art. All ribbons and inlays are baked into one indexed mesh
// at village construction. No decal sprites, per-frame work or extra files.
import * as THREE from 'three';
import {
  VILLAGE_BEACH,
  VILLAGE_BEACH_TRAIL,
  VILLAGE_BOUNDS,
  VILLAGE_PATHS,
  VILLAGE_PLACES,
  VILLAGE_RIVER,
} from './lounge-village-layout.ts';
import { pavedVillageRoad } from './lounge-village-trail.ts';

type Tile = readonly [x: number, y: number, width: number, height: number];
const W = 768, H = 512, TAU = Math.PI * 2;
const tiles = {
  plaza: [0, 0, 256, 256], sand: [0, 256, 256, 224],
  scallop: [0, 480, 32, 32], starfish: [32, 480, 32, 32],
  bridge: [256, 0, 256, 128], roof: [256, 128, 256, 128],
  surf: [256, 256, 256, 64], dune: [256, 320, 256, 64],
  stone: [512, 0, 256, 128], pine: [512, 128, 256, 64],
  apple: [512, 192, 256, 64], lotus: [512, 256, 256, 64],
  shell: [512, 320, 256, 64], dirt: [512, 384, 256, 64], bank: [512, 448, 256, 64],
} as const satisfies Record<string, Tile>;
const trails = {
  pine: { badge: [256, 384, 64, 64], color: '#50775f' },
  apple: { badge: [320, 384, 64, 64], color: '#b65e48' },
  lotus: { badge: [384, 384, 64, 64], color: '#507f8c' },
  shell: { badge: [448, 384, 64, 64], color: '#2f8784' },
  falls: { badge: [256, 448, 64, 64], color: '#527698' },
  camp: { badge: [320, 448, 64, 64], color: '#927248' },
  shop: { badge: [384, 448, 64, 64], color: '#995c4a' },
  harbor: { badge: [448, 448, 64, 64], color: '#405e74' },
} as const satisfies Record<string, { badge: Tile; color: string }>;
type Trail = keyof typeof trails;
const motifs: readonly [Trail, number, number][] = [
  ['pine', 0, -33], ['pine', 0, -19], ['pine', 0, -9],
  ['apple', -27, -3], ['apple', -27, 5], ['apple', -27, 10],
  ['lotus', 27, -5], ['lotus', 27, 10], ['lotus', 28.5, -26],
  ['shell', 0, 20], ['camp', 5, 24], ['shell', 5, 33.4],
  ['falls', -28.5, -33], ['falls', -35.4, -37.8],
  ['shop', -27, 25.4], ['harbor', 30, 33.4], ['harbor', 35.9, 42.9],
];

function paint(c: CanvasRenderingContext2D) {
  let seed = 4612;
  const rand = () => ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296);
  function oval(x: number, y: number, a: number, b: number, color: string, angle = 0) {
    c.fillStyle = color;
    c.beginPath();
    c.ellipse(x, y, a, b, angle, 0, TAU);
    c.fill();
  }
  function line(ink: string, width: number, ...points: number[]) {
    c.strokeStyle = ink;
    c.lineWidth = width;
    c.beginPath();
    for (let i = 0; i < points.length; i += 2) c.lineTo(points[i], points[i + 1]);
    c.stroke();
  }
  function tile([x, y, w, h]: Tile, base: string, draw: () => void) {
    c.save();
    c.translate(x, y);
    c.beginPath();
    c.rect(0, 0, w, h);
    c.clip();
    c.fillStyle = base;
    c.fillRect(0, 0, w, h);
    draw();
    c.restore();
  }
  function pebble(x: number, y: number, r: number, color: string) {
    oval(x, y + 1.6, r, r * 0.74, '#78513155');
    oval(x, y, r, r * 0.74, color);
  }
  function flecks(height: number, n: number) {
    for (let i = 0; i < n; i++) {
      c.fillStyle = i % 3 ? '#aa7b4b48' : '#fffde792';
      c.fillRect(rand() * 256, rand() * height, 1 + rand() * 4, 1.5);
    }
  }
  c.lineCap = c.lineJoin = 'round';
  const ivory = '#fff1cf', ochre = '#d6a758', slate = '#618884';
  // An eight-petal compass rose with alternating glazed lozenges. The
  // fountain covers its centre. Large details still read on a small screen.
  tile(tiles.plaza, '#a68465', () => {
    c.translate(128, 128);
    for (const [r, color] of [[121, ivory], [115, slate], [110, '#eacda1'], [88, slate], [84, ivory]] as const)
      oval(0, 0, r, r, color);
    for (let i = 0; i < 32; i++) {
      c.rotate(TAU / 32);
      line('#ab8e70', 1.6, 114, 0, 125, 0);
      c.fillStyle = i % 4 ? (i % 2 ? ivory : slate) : '#be7351';
      c.beginPath();
      c.moveTo(89, 0); c.lineTo(99, -8);
      c.lineTo(109, 0); c.lineTo(99, 8); c.fill();
      if (i % 4 === 0) {
        line(ochre, 3, 83, 0, 90, 0);
        oval(99, 0, 3, 3, ivory);
      }
    }
  });
  tile(tiles.stone, '#ae8f70', () => {
    const shades = ['#e8d3ad', '#e5cda8', '#edd9b7', '#e0c8a4'];
    for (let row = 0; row < 3; row++) {
      for (let x = row % 2 ? -32 : 0; x < 256; x += 64) {
        const y = 17 + row * 32;
        c.fillStyle = shades[Math.floor(rand() * 4)];
        c.beginPath(); c.roundRect(x + 1, y, 62, 30, 4); c.fill();
        line('#ffefc99e', 2, x + 4, y + 2, x + 58, y + 2);
      }
    }
    for (const y of [9, 119]) {
      for (let x = 0; x < 256; x += 32) {
        c.fillStyle = x % 128 ? '#c59f76' : '#82998a';
        c.fillRect(x + 1, y - 5, 30, 10);
      }
    }
    flecks(128, 120);
  });

  // The edge stones echo each junction's inlaid motif.
  for (const key of ['pine', 'apple', 'lotus', 'shell', 'dirt'] as const) {
    tile(tiles[key], '#dfc99e', () => {
      for (const y of [0, 64]) {
        line('#bea071', 10, 0, y, 256, y);
        for (let x = 7; x < 255; x += 12 + rand() * 9) {
          const r = rand() * 3 + 3;
          const color = key !== 'dirt' && rand() < 0.24 ? trails[key].color : rand() < 0.5 ? '#c4ae88' : '#f4dfbc';
          pebble(x, y ? 57 : 6, r, color);
        }
      }
      flecks(64, 115);
    });
  }
  for (const [key, style] of Object.entries(trails)) {
    tile(style.badge, '#a38a67', () => {
      oval(32, 32, 29, 29, ivory);
      oval(32, 32, 25, 25, style.color);
      if (key === 'pine') {
        line(ivory, 4, 32, 22, 32, 48);
        for (const y of [23, 31, 39]) {
          const w = (y - 9) / 2;
          line(ivory, 5, 32 - w, y + 2, 32, y - 7, 32 + w, y + 2);
        }
      } else if (key === 'apple') {
        oval(26, 36, 10, 12, ivory, -0.3);
        oval(38, 36, 10, 12, ivory, 0.3);
        oval(38, 18, 7, 3, ivory, -0.5);
      } else if (key === 'lotus') {
        for (const a of [-0.83, 0, 0.83]) oval(32 + Math.sin(a) * 14, 29, 5, 13, ivory, a);
        line(ivory, 3, 18, 44, 46, 44);
      } else if (key === 'shell') {
        for (let i = -2; i <= 2; i++) line(ivory, 5, 32 + i * 1.7, 44, 32 + i * 8, 18 + i * i * 2);
        line(ivory, 3, 25, 48, 39, 48);
      } else if (key === 'falls') {
        for (const x of [24, 32, 40]) line(ivory, 4, x, 18, x, 33);
        line(ivory, 4, 16, 40, 24, 44, 32, 40, 40, 44, 48, 40);
      } else if (key === 'camp') {
        line(ivory, 4, 28, 16, 46, 44, 18, 44, 36, 16);
        line(ivory, 3, 32, 33, 32, 44);
      } else if (key === 'shop') {
        line(ivory, 4, 20, 34, 20, 44, 44, 44, 44, 34);
        for (const x of [20, 28, 36, 44]) line(ivory, 6, x, 22, x, 29);
      } else {
        oval(32, 20, 6, 6, ivory);
        oval(32, 20, 2.5, 2.5, style.color);
        line(ivory, 4, 32, 26, 32, 46);
        line(ivory, 4, 22, 31, 42, 31);
        line(ivory, 4, 17, 37, 22, 43, 32, 46, 42, 43, 47, 37);
      }
    });
  }
  tile(tiles.bridge, '#81543a', () => {
    for (let x = 0; x < 256; x += 16) {
      c.fillStyle = x % 48 ? '#c8955c' : '#d6a66c';
      c.fillRect(x + 1, 0, 14, 128);
      line('#e7b87e', 1.5, x + 2, 0, x + 2, 128);
      for (let i = 0; i < 4; i++) {
        const u = x + 4 + rand() * 9, v = rand() * 120;
        line('#a572477e', 1, u, v, u + 1, v + 14 + rand() * 32);
      }
      for (const y of [11, 117]) oval(x + 8, y, 2.2, 2.2, '#795139');
    }
    for (const y of [4, 124]) line(ochre, 4, 0, y, 256, y);
  });
  tile(tiles.roof, '#345f58', () => {
    for (let y = 0; y < 128; y += 16) {
      for (let x = y % 32 ? -12 : 0; x < 256; x += 24) {
        c.fillStyle = ['#5d8c76', '#507e70', '#658f79'][Math.floor(rand() * 3)];
        c.beginPath(); c.roundRect(x, y, 23, 15, 2); c.fill();
        line('#83a990', 1, x + 2, y + 2, x + 20, y + 2);
      }
    }
    line('#32574c', 16, 0, 118, 256, 118);
    line(ochre, 3, 0, 109, 256, 109);
    for (let i = 8; i < 256; i += 16) oval(i, 118, 3, 4, ivory);
  });
  tile(tiles.bank, '#cbb483', () => {
    line('#95886c', 30, 0, 60, 256, 60);
    for (let x = -4; x < 265; x += 20) {
      pebble(x, 48 - rand() * 6, 11 + rand() * 5, rand() > 0.4 ? '#b8ac91' : '#dacaab');
      pebble(x + 10, 20 + rand() * 8, rand() * 6 + 4, '#dacaab');
    }
    flecks(64, 95);
  });
  tile(tiles.sand, '#f3e2be', () => {
    for (let i = 0; i < 24; i++) {
      const x = rand() * 256, y = rand() * 224;
      oval(x, y, rand() * 24 + 6, 2, i % 2 ? '#ddbc8788' : '#fff0cc', -0.1);
    }
    flecks(224, 300);
  });
  tile(tiles.scallop, '#f3e2be', () => {
    for (let i = -2; i <= 2; i++) line('#ce9469', 3, 16 + i, 22, 16 + i * 4, 10 + i * i * 1.5);
  });
  tile(tiles.starfish, '#f3e2be', () => {
    for (let i = 0; i < 5; i++) line('#d88961', 4, 16, 16, 16 + Math.sin(i * TAU / 5) * 10, 16 - Math.cos(i * TAU / 5) * 10);
    oval(16, 16, 2.5, 2.5, ivory);
  });
  for (const coast of [true, false]) tile(coast ? tiles.surf : tiles.dune, '#f3e2be', () => {
    for (let i = 0; i <= 256; i += 2) {
      const y = (coast ? 35 : 20) + Math.cos(i * TAU / 256) * 6 + Math.sin(i * TAU / 64) * 3;
      c.fillStyle = coast ? '#d3b481' : '#d9c398';
      c.fillRect(i, coast ? y : 0, 2, coast ? 64 - y : y);
      if (coast) {
        c.fillStyle = '#a0c5ba';
        c.fillRect(i, y + 9, 2, 55 - y);
        c.fillStyle = ivory;
        c.fillRect(i, y + 6, 2, 3);
      } else if (i % 16 === 0) pebble(i, y, 2 + rand() * 3, '#b49e73');
    }
    flecks(64, 55);
  });
}

/** One mesh even at full zoom-out. Road heights are between the worn
 * beach trail (0.115) and the contact shadows at walkers' feet (0.205). */
export function villageInlayGeometry() {
  const xyz: number[] = [], uv: number[] = [], index: number[] = [];
  function vertex(t: Tile, u: number, v: number, x: number, y: number, z: number) {
    // Inset to sample within a tile, including the first mip levels.
    uv.push((t[0] + 2 + u * (t[2] - 4)) / W, 1 - (t[1] + 2 + v * (t[3] - 4)) / H);
    xyz.push(x, y, z);
  }
  function disk(t: Tile, x: number, z: number, r: number, sides: number) {
    const base = xyz.length / 3;
    vertex(t, 0.5, 0.5, x, 0.184, z);
    for (let i = 0; i < sides; i++) {
      const a = TAU * i / sides, dx = Math.cos(a), dz = Math.sin(a);
      vertex(t, 0.5 + dx / 2, 0.5 + dz / 2, x + dx * r, 0.184, z + dz * r);
      index.push(base, base + 1 + ((i + 1) % sides), base + 1 + i);
    }
  }
  // Strip between two centres. Tile spacing stays in world units.
  function strip(t: Tile, x0: number, z0: number, x1: number, z1: number, w: number, y: number, span: number, slope = 0) {
    const dx = x1 - x0, dz = z1 - z0, len = Math.hypot(dx, dz);
    const nx = -dz * w / (2 * len), nz = dx * w / (2 * len);
    const n = Math.max(1, Math.round(len / span));
    for (let i = 0; i < n; i++) {
      const base = xyz.length / 3;
      for (const u of [0, 1]) {
        const f = (u + i) / n;
        vertex(t, u, 0, x0 + dx * f - nx, y, z0 + dz * f - nz);
        vertex(t, u, 1, x0 + dx * f + nx, y + slope, z0 + dz * f + nz);
      }
      index.push(base, base + 1, base + 2, base + 1, base + 3, base + 2);
    }
  }

  // Junctions have overlapping shoulders. Place only intersecting ribbons
  // on different levels, with broad civic paving over the earth lanes.
  const layers: { left: number; right: number; top: number; bottom: number }[][] = [];
  for (const path of VILLAGE_PATHS) {
    if (VILLAGE_BEACH_TRAIL.includes(path)) continue;
    const [x0, z0, x1, z1, w] = path;
    const left = Math.min(x0, x1) - w, right = Math.max(x0, x1) + w;
    const top = Math.min(z0, z1) - w, bottom = Math.max(z0, z1) + w;
    let tier = 0;
    while (layers[tier]?.some(b => left < b.right && top < b.bottom && right > b.left && bottom > b.top)) tier++;
    (layers[tier] ??= []).push({ left, right, top, bottom });
    const paved = pavedVillageRoad(w);
    const x = (x0 + x1) / 2, z = (z0 + z1) / 2;
    const t = paved ? tiles.stone : x > 28 && z < -9 ? tiles.lotus : z < -9 ? tiles.pine :
      z > 17 ? (x < -10 && z < 27 ? tiles.apple : tiles.shell) :
      x < -12 ? tiles.apple : x > 12 ? tiles.lotus : tiles.dirt;
    // Short extensions close the triangular cracks left at turns.
    const length = Math.hypot(x1 - x0, z1 - z0);
    const dx = (x1 - x0) / length * w * 0.22, dz = (z1 - z0) / length * w * 0.22;
    strip(t, x0 - dx, z0 - dz, x1 + dx, z1 + dz, w, (paved ? 0.153 : 0.124) + tier * 0.0016,
      paved ? w * 2.2 : 6);
  }
  disk(tiles.plaza, 0, 0, 3.26, 48);
  for (const [key, x, z] of motifs) disk(trails[key].badge, x, z, 0.6, 16);

  const { bridges, minZ, maxZ } = VILLAGE_RIVER;
  const half = VILLAGE_BOUNDS.width / 2 - 0.6;
  strip(tiles.bank, -half, minZ - 0.49, half, minZ - 0.49, 0.72, 0.17, 4.6);
  strip(tiles.bank, half, maxZ + 0.49, -half, maxZ + 0.49, 0.72, 0.17, 4.6);
  for (const b of bridges) {
    const r = b.halfWidth + 0.09, z = (minZ + maxZ) / 2;
    strip(tiles.bridge, b.x - r, z, b.x + r, z, maxZ - minZ + 0.72, 0.66, r * 2);
  }

  const north = VILLAGE_BEACH.z0 + 0.4, south = VILLAGE_BOUNDS.depth / 2;
  strip(tiles.dune, -half, north + 0.7, half, north + 0.7, 1.4, 0.07, 8);
  const d = south - north - 3.2;
  strip(tiles.sand, -half, north + 1.4 + d / 2, half, north + 1.4 + d / 2, d, 0.07, 9.5);
  strip(tiles.surf, -half, south - 0.9, half, south - 0.9, 1.8, 0.07, 7);
  // Separate from the repeating sand so the tide leaves an uneven scatter.
  for (let i = 0, x = 2 - half; x < half - 1; i++, x += 4.8 + 2.9 * Math.sin(i * 2.2)) {
    const z = north + 1.4 + d * (0.62 + 0.26 * Math.sin(i * 4.2));
    const r = 0.26 + 0.08 * Math.cos(i * 1.7), a = 0.7 * Math.sin(i * 3.6);
    const dx = r * Math.cos(a), dz = r * Math.sin(a);
    strip(i % 3 ? tiles.scallop : tiles.starfish, x - dx, z - dz, x + dx, z + dz, r * 2, 0.08, 1);
  }

  // The two slopes follow buildCivicHall. Keep its original shadow casters.
  const casino = VILLAGE_PLACES.find(p => p.kind === 'casino');
  if (casino) for (const side of [-1, 1]) {
    const x = casino.x + side * 2.2;
    strip(tiles.roof, x, casino.z + side * 3.35, x, casino.z - side * 3.35, 4.4, 5.11, 6.7, -1.38);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(xyz, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(index);
  g.computeVertexNormals();
  return g;
}

export function villageInlays() {
  const canvas = document.createElement('canvas');
  canvas.width = W;
  canvas.height = H;
  paint(canvas.getContext('2d')!);
  const map = new THREE.CanvasTexture(canvas);
  map.colorSpace = THREE.SRGBColorSpace;
  const mesh = new THREE.Mesh(villageInlayGeometry(), new THREE.MeshLambertMaterial({ map }));
  mesh.name = 'village-inlays';
  mesh.renderOrder = 1;
  mesh.receiveShadow = true;
  return mesh;
}
