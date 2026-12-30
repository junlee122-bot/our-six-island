// node godot-forge/moshi/water.mjs : one small picture that every water of the island is moved by
// red and green: which way the surface leans; blue: how high it stands; alpha: a net of light, thin and open.
// It repeats without a seam, and far away its smaller copies calm down by themselves.
import { writeFileSync } from 'node:fs';
import { deflateSync } from 'node:zlib';
const N = 256, TAU = Math.PI * 2;
let seed = 7; const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);
// Round, unhurried waves: a sum of sines that each fit the picture a whole number of times.
const waves = [];
for (let i = 0; i < 46; i++) { const f = 2 + 9 * rnd() ** 1.5, a = rnd() * TAU, kx = Math.round(Math.cos(a) * f), ky = Math.round(Math.sin(a) * f), k = Math.hypot(kx, ky); if (k >= 1.5) waves.push([kx, ky, rnd() * TAU, 1 / k ** 1.25]); }
const H = new Float64Array(N * N), at = (x, y) => H[((y + N) % N) * N + ((x + N) % N)];
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { let h = 0; for (const [kx, ky, p, a] of waves) h += a * Math.sin(TAU * (kx * x + ky * y) / N + p); H[y * N + x] = h; }
let lo = Infinity, hi = -Infinity; for (const h of H) { lo = Math.min(lo, h); hi = Math.max(hi, h); }
for (let i = 0; i < H.length; i++) H[i] = (H[i] - lo) / (hi - lo);
// The net: how nearly two drops are equally far, so only the borders between them are bright.
const G = 7, drops = []; for (let y = 0; y < G; y++) for (let x = 0; x < G; x++) drops.push([(x + 0.5 + (rnd() - 0.5) * 0.85) / G, (y + 0.5 + (rnd() - 0.5) * 0.85) / G]);
const net = (x, y) => { let a = 9, b = 9; for (const [u, v] of drops) { let dx = Math.abs(x - u), dy = Math.abs(y - v); dx = Math.min(dx, 1 - dx); dy = Math.min(dy, 1 - dy); const d = Math.hypot(dx, dy) * G; if (d < a) { b = a; a = d; } else if (d < b) b = d; } return Math.exp(-(((b - a) / 0.16) ** 1.3)) * (0.55 + 0.45 * Math.min(1, a / 0.6)); };
let most = 0; for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) most = Math.max(most, Math.hypot(at(x + 1, y) - at(x - 1, y), at(x, y + 1) - at(x, y - 1)));
const px = Buffer.alloc((N * 4 + 1) * N), b = (v) => Math.max(0, Math.min(255, Math.round(v * 255)));
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const o = y * (N * 4 + 1) + 1 + x * 4; px[o] = b(0.5 + (at(x + 1, y) - at(x - 1, y)) / most / 2); px[o + 1] = b(0.5 + (at(x, y + 1) - at(x, y - 1)) / most / 2); px[o + 2] = b(at(x, y)); px[o + 3] = b(net((x + 0.5) / N, (y + 0.5) / N)); }
const crc = (d) => { let c = ~0; for (const v of d) { c ^= v; for (let i = 0; i < 8; i++) c = (c >>> 1) ^ (c & 1 ? 0xedb88320 : 0); } return ~c >>> 0; };
const part = (t, d) => { const h = Buffer.alloc(4), e = Buffer.alloc(4), q = Buffer.concat([Buffer.from(t), d]); h.writeUInt32BE(d.length); e.writeUInt32BE(crc(q)); return Buffer.concat([h, q, e]); };
const head = Buffer.alloc(13); head.writeUInt32BE(N, 0); head.writeUInt32BE(N, 4); head.set([8, 6, 0, 0, 0], 8);
writeFileSync(new URL('../../godot/raw/water.png', import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', head), part('IDAT', deflateSync(px, { level: 9 })), part('IEND', Buffer.alloc(0))]));
console.log('water.png', waves.length, 'waves');
