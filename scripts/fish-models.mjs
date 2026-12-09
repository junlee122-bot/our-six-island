// Normalizes the generated 3D trophy fish (Higgsfield sam_3_3d, from the
// painted icons; see public/models/village/fish-legends/generation.json) to
// the kArchive fish models' frame so FishCatchModel shows them the same way:
// length along X with the head at −X, back up (+Y), resting on y = 0, 0.45 m
// long. The generator writes no normals and leaves metalness at its default
// of 1 (black under the trophy's lights), so normals are computed and the
// material is made matte.
//
//   node scripts/fish-models.mjs <dir with raw <id>.glb>
//   node scripts/optimize-assets.mjs models village/fish-legends
//
// The first writes public/models/_originals/village/fish-legends/<id>.glb and
// a copy at the web path; the second compresses the web copy (WebP, quantized).
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { NodeIO, getBounds } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { normals, flatten, dedup, prune, textureCompress } from '@gltf-transform/functions';
import sharp from 'sharp';

const root = fileURLToPath(new URL('../', import.meta.url));
const rel = 'village/fish-legends';
const outOriginal = path.join(root, 'public/models/_originals', rel);
const outWeb = path.join(root, 'public/models', rel);
const LENGTH = 0.45;
// The generator lays a fish along X or along Z, head either way. The longer
// horizontal side is turned onto X (a quarter turn about Y maps +Z → −X); the
// ids in FLIP came out head toward +X after that (checked by eye in a side
// render) and get a half turn.
const FLIP = new Set((process.env.FISH_FLIP ?? '').split(',').filter(Boolean));
// Fish the generator laid on their side, painted face up (꼬리별 가오리 seen
// from above, the curled 호수의 주인): stood up so the trophy camera, which
// looks along −Z, sees the painted face rather than an edge. yaw fixes the
// turn in that plane (null: the automatic long-axis turn).
const STAND = { cometray: { yaw: null }, lakelord: { yaw: 0 } };

const mul = (p, q) => [
  p[3] * q[0] + p[0] * q[3] + p[1] * q[2] - p[2] * q[1],
  p[3] * q[1] - p[0] * q[2] + p[1] * q[3] + p[2] * q[0],
  p[3] * q[2] + p[0] * q[1] - p[1] * q[0] + p[2] * q[3],
  p[3] * q[3] - p[0] * q[0] - p[1] * q[1] - p[2] * q[2],
];

const src = process.argv[2];
if (!src) throw new Error('usage: node scripts/fish-models.mjs <dir with raw <id>.glb>');
fs.mkdirSync(outOriginal, { recursive: true });
fs.mkdirSync(outWeb, { recursive: true });
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
for (const file of fs.readdirSync(src).filter((f) => f.endsWith('.glb')).sort()) {
  const id = file.slice(0, -4);
  const doc = await io.read(path.join(src, file));
  await doc.transform(normals({ overwrite: false }));
  for (const material of doc.getRoot().listMaterials()) material.setMetallicFactor(0).setRoughnessFactor(0.85);
  const scene = doc.getRoot().getDefaultScene() ?? doc.getRoot().listScenes()[0];
  const holder = doc.createNode(`fish-${id}`);
  for (const child of scene.listChildren()) {
    scene.removeChild(child);
    holder.addChild(child);
  }
  scene.addChild(holder);
  const raw = getBounds(scene);
  const auto = raw.max[2] - raw.min[2] > raw.max[0] - raw.min[0] ? -Math.PI / 2 : 0;
  const a = (STAND[id]?.yaw ?? auto) + (FLIP.has(id) ? Math.PI : 0);
  const yaw = [0, Math.sin(a / 2), 0, Math.cos(a / 2)];
  // A quarter turn about X after the yaw: the back (+Y) turns to face +Z.
  const h = STAND[id] ? Math.PI / 4 : 0;
  const pitch = [Math.sin(h), 0, 0, Math.cos(h)];
  holder.setRotation(STAND[id] ? mul(pitch, yaw) : yaw);
  let b = getBounds(scene);
  const s = LENGTH / Math.max(b.max[0] - b.min[0], 1e-6);
  holder.setScale([s, s, s]);
  b = getBounds(scene);
  holder.setTranslation([-(b.min[0] + b.max[0]) / 2, -b.min[1], -(b.min[2] + b.max[2]) / 2]);
  // The texture was lifted from a ~340 px painted icon: 1024² WebP keeps all of
  // it and keeps the stored original small (the web copy is cut to 512²).
  await doc.transform(flatten(), dedup(), prune(), textureCompress({ encoder: sharp, targetFormat: 'webp', quality: 95, resize: [1024, 1024] }));
  const original = path.join(outOriginal, `${id}.glb`);
  await io.write(original, doc);
  fs.copyFileSync(original, path.join(outWeb, `${id}.glb`));
  const e = getBounds(doc.getRoot().listScenes()[0]);
  console.log(id, e.min.map((v) => v.toFixed(3)).join(','), '→', e.max.map((v) => v.toFixed(3)).join(','));
}
