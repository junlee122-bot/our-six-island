// A single baked ground map per region. All coordinates are in the existing
// walking plane, with +z pointing down the canvas. No frame-time painting.
import { CanvasTexture, SRGBColorSpace } from 'three';

type Point = { x: number; z: number };
type Path = { width: number; points: Point[] };
type Brush = CanvasRenderingContext2D;

function surface(w: number, d: number, scale: number, paint: (ctx: Brush) => void) {
  if (typeof document === 'undefined') return null;
  const canvas = document.createElement('canvas');
  canvas.width = Math.ceil(w * scale);
  canvas.height = Math.ceil(d * scale);
  const ctx = canvas.getContext('2d');
  if (!ctx) return null;
  ctx.scale(canvas.width / w, canvas.height / d);
  ctx.translate(w / 2, d / 2);
  paint(ctx);
  const texture = new CanvasTexture(canvas);
  texture.colorSpace = SRGBColorSpace;
  return texture;
}

function noise(seed: number) {
  return () => ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296);
}

function oval(ctx: Brush, x: number, z: number, a: number, b: number, angle: number, color: string) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.ellipse(x, z, a, b, angle, 0, Math.PI * 2);
  ctx.fill();
}

export function trailMap(w: number, d: number, base: string, hill: boolean, paths: Path[]) {
  return surface(w, d, 24, (ctx) => {
    const rand = noise(hill ? 157 : 407);
    ctx.fillStyle = base;
    ctx.fillRect(-w / 2, -d / 2, w, d);
    for (let i = 0; i < w * d * 0.8; i++) {
      const x = (rand() - 0.5) * w, z = (rand() - 0.5) * d, angle = rand() * 3;
      if (i % 4 === 0) {
        const a = 0.45 + rand(), b = 0.3 + rand() * 0.6;
        for (let k = 0; k < 4; k++) {
          oval(ctx, x + 0.42 * Math.cos(angle + 2 * k), z + 0.33 * Math.sin(angle + 2 * k),
            a * 0.8, b * 0.77, angle + k, i % 8 ? '#254b320c' : '#e5e76f0b');
        }
      }
      for (let k = -1; k <= 1; k++) {
        oval(ctx, x + k * 0.13, z + Math.abs(k) * 0.07, 0.05 + rand() * 0.09, 0.043, angle + k * 0.6,
          i % 11 === 0 ? '#f3c86f88' : i % 3 === 0 ? '#1a472b44' : '#d4e77b55');
      }
    }
    const soil = hill ? '#b99769' : '#91734b';
    ctx.lineJoin = ctx.lineCap = 'round';
    for (const [extra, color] of [[0.40, '#36411835'], [0.17, hill ? '#967a4d' : '#625237'], [0, soil]] as const) {
      for (const { width, points } of paths) {
        ctx.strokeStyle = color;
        ctx.lineWidth = width + extra;
        ctx.beginPath();
        for (const { x, z } of points) ctx.lineTo(x, z);
        ctx.stroke();
      }
    }
    for (const { width, points } of paths) {
      for (let i = 1; i < points.length; i++) {
        const a = points[i - 1], b = points[i];
        const len = Math.hypot(b.x - a.x, b.z - a.z);
        ctx.save();
        ctx.translate(a.x, a.z);
        ctx.rotate(Math.atan2(b.z - a.z, b.x - a.x));
        for (let u = 0; u < len; u += 0.12) {
          const v = (rand() < 0.5 ? -1 : 1) * (width * 0.5 + rand() * 0.28 - 0.11);
          oval(ctx, u, v, rand() * 0.24, 0.12, 0, rand() < 0.5 ? soil : '#65613877');
          oval(ctx, u, (rand() - 0.5) * width, 0.04 + rand() * 0.09, 0.045, rand(), '#ffe5a955');
        }
        for (let u = 0.6; u < len; u += 0.8 + rand() * 0.75) {
          const v = (rand() - 0.5) * width * 0.66, angle = rand() - 0.5;
          oval(ctx, u, v + 0.05, 0.24, 0.17, angle, '#48362555');
          oval(ctx, u, v, 0.24, 0.17, angle, hill ? '#ceb48b' : '#ac9063');
        }
        ctx.restore();
      }
    }
  });
}

export function signMap(label: string) {
  return surface(3, 1, 80, (ctx) => {
    ctx.fillStyle = '#624329';
    ctx.fillRect(-1.5, -0.5, 3, 1);
    ctx.fillStyle = '#f5d393';
    ctx.fillRect(-1.43, -0.43, 2.86, 0.86);
    for (const x of [-1.3, 1.3]) oval(ctx, x, 0, 0.055, 0.055, 0, '#a66836');
    ctx.scale(1 / 80, 1 / 80);
    ctx.font = 'bold 53px sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillStyle = '#46291a';
    ctx.fillText(label, 0, 1, 186);
  });
}

export function mineMap(w: number, d: number, tone: string, band: number, entry: Point) {
  return surface(w, d, 48, (ctx) => {
    const rand = noise(902 + band);
    ctx.fillStyle = tone;
    ctx.fillRect(-w / 2, -d / 2, w, d);
    // Faint, staggered slate seams and mineral deposits, distinct from ore markers.
    for (let z = -d / 2; z < d / 2; z += 1.15) {
      for (let x = -w / 2 - rand() * 1.7; x < w / 2; x += 1.8) {
        ctx.beginPath();
        ctx.moveTo(x + 0.19, z);
        ctx.lineTo(x + 1.75, z + 0.03);
        ctx.lineTo(x + 1.74, z + 0.84);
        ctx.lineTo(x + 1.45, z + 1.10);
        ctx.lineTo(x + 0.05, z + 1.09);
        ctx.lineTo(x, z + 0.22);
        ctx.closePath();
        ctx.fillStyle = rand() > 0.5 ? '#fff1c512' : '#160e2321';
        ctx.fill();
        ctx.lineWidth = 0.045;
        ctx.strokeStyle = '#150f1c42';
        ctx.stroke();
      }
    }
    ctx.strokeStyle = ['#efa77273', '#a1dad673', '#ff795d80', '#dba0ff88'][band];
    for (let i = 0; i < 17; i++) {
      let x = (rand() - 0.5) * w, z = (rand() - 0.5) * d;
      ctx.beginPath();
      ctx.moveTo(x, z);
      for (let k = 0; k < 6; k++) ctx.lineTo(x += rand() * 0.39, z += rand() * 0.6 - 0.3);
      ctx.stroke();
    }
    for (const { x, z } of [entry, { x: -4.5, z: -d / 2 }, { x: 4.5, z: -d / 2 }]) {
      const light = ctx.createRadialGradient(x, z, 0, x, z, 2.9);
      light.addColorStop(0, '#ffbc566e');
      light.addColorStop(1, '#ffb44500');
      ctx.fillStyle = light;
      ctx.fillRect(x - 3, z - 3, 6, 6);
    }
    for (let k = 0; k < 5; k++) {
      const z = d / 2 - (k + 1) * 0.36;
      ctx.fillStyle = '#513522';
      ctx.fillRect(entry.x - 0.95, z, 1.9, 0.35);
      ctx.fillStyle = k % 2 ? '#a97547' : '#99673d';
      ctx.fillRect(entry.x - 0.93, z, 1.86, 0.30);
      for (const dx of [-0.76, 0.76]) oval(ctx, entry.x + dx, z + 0.15, 0.045, 0.045, 0, '#493025');
    }
  });
}
