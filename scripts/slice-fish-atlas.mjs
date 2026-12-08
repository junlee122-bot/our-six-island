// Slices the painted fish icon atlases (Higgsfield, 6×6 on magenta or already
// transparent) into one 128px WebP per id with the magenta keyed to alpha.
// The sources stay in public/assets/lounge/fishing/_originals/ (see
// generation.json there). A null id leaves its cell unused; SINGLES are one
// icon per file (a cell repainted on its own).
//
//   node scripts/slice-fish-atlas.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';

const root = fileURLToPath(new URL('../', import.meta.url));
const dir = path.join(root, 'public/assets/lounge/fishing');
export const FISH_ATLAS_IDS = [
  ['crucian', 'carp', 'koi', 'catfish', 'mandarin', 'eel'],
  ['trout', 'sweetfish', 'lenok', 'rainbow', 'snakehead', 'skygazer'],
  ['mackerel', 'seabream', 'flounder', 'yellowtail', 'hairtail', 'squid'],
  ['mullet', 'sandfish', 'filefish', 'octopus', 'blackbream', 'rockfish'],
  ['goldcarp', 'moonhairtail', 'blossomtrout', 'lakelord', 'icecod', 'crab'],
  ['snail', 'shrimp', 'clam', 'oyster', 'conch', 'chest'],
];
// 2026-12 fishing expansion: the 106 species without a painting, plus the
// message bottle and the driftwood crate (FX3/FX7). 백조어 is repainted alone.
export const FISH_ATLAS_IDS_2 = [
  ['minnow', 'medaka', 'goldfish', 'smelt', 'loach', 'crayfish'],
  ['kkeokji', 'shiri', 'beodeulchi', 'mochi', 'bluegill', 'blackbass'],
  ['kkeuri', 'nuchi', 'bagrid', 'moraemuji', 'ureo', 'hwangeo'],
  ['lamprey', 'swampeel', 'dongsari', 'ddeokbungeo', 'gaksibungeo', 'napjaru'],
  ['hyangeo', 'gasigogi', 'galgyeoni', 'dolgogi', 'eoreumchi', 'jagasari'],
  ['kkuguri', 'beodeulgae', 'yeonjunmochi', 'songeo', 'dukjunggae', 'miyugi'],
];
export const FISH_ATLAS_IDS_3 = [
  ['tunggari', 'sturgeon', 'nunbulgae', 'keungasigogi', 'salchi', null],
  ['chammaja', 'daenong', 'hwangssogari', 'baekdutrout', 'millcatfish', 'bass'],
  ['shad', 'puffer', 'greenling', 'jacopever', 'horsemackerel', 'conger'],
  ['mitre', 'halfbeak', 'goby', 'beka', 'webfoot', 'whiting'],
  ['gurnard', 'lionfish', 'opaleye', 'herring', 'dodari', 'saury'],
  ['blenny', 'stingray', 'spanishmackerel', 'amberjack', 'croaker', 'knifejaw'],
];
export const FISH_ATLAS_IDS_4 = [
  ['longtooth', 'giantsquid', 'sunfish', 'bluefin', 'marlin', 'swordfish'],
  ['mahimahi', 'skipjack', 'flyingfish', 'scorpionfish', 'stonefish', 'skate'],
  ['monkfish', 'atka', 'snowcrab', 'kingcrab', 'barracuda', 'stripedbonito'],
  ['grunt', 'tigerperch', 'grouper', 'kelpgrouper', 'redrockfish', 'goldrockfish'],
  ['anglerlamp', 'snailfish', 'hagfish', 'greateramberjack', 'sailfish', 'dawnbream'],
  ['morningstar', 'goldtuna', 'deeplantern', 'rainbowsunfish', 'bottle', 'driftcrate'],
];
// 2026-12 FX3/FX5 fish (얼음·유성우·협동 대물) and fishing gear for the later phases.
export const FISH_ATLAS_IDS_5 = [
  ['capelin', 'icecrucian', 'wintertrout', 'arcticchar', 'burbot', 'icepike'],
  ['icekingsalmon', 'starminnow', 'starsaury', 'cometray', 'bosskoi', 'bosstrout'],
  ['bossturtle', 'bossknifejaw', 'bossgizzard', 'bossmandarin', 'bosscod', 'bosscatfish'],
  ['icechisel', 'lure-spinner', 'lure-egi', 'lure-jig', 'lure-worm', 'float-calm'],
  ['float-twin', 'bait-target', 'bait-roe', 'bottle-empty', 'gyotaku', 'aqua-small'],
  ['aqua-mid', 'guild-flag', 'trophy-smelt', 'rod-charm', 'trophy-boss', 'star-lantern'],
];
// 2026-12 FX7 새 물 (여섯섬 열대 바다, 지하호수, 표류물 일부).
export const FISH_ATLAS_IDS_6 = [
  ['damselfish', 'neondamsel', 'butterflyfish', 'stripedcatfish', 'bluestripe', 'goatfish'],
  ['rabbitfish', 'needlefish', 'trevally', 'squirrelfish', 'batfish', 'greatbarracuda'],
  ['parrotfish', 'picassotrigger', 'clownfish', 'moorishidol', 'peacockmantis', 'wahoo'],
  ['giantgrouper', 'humphead', 'sunsetmarlin', 'coralqueen', 'cavefish', 'glowshrimp'],
  ['cavecrab', 'cavesculpin', 'ghostfish', 'crystalloach', 'olm', 'gemeel'],
  ['crystaldragon', 'driftwood', 'seaglass', 'fishnet', 'buoy', 'coconut'],
];
// FX7 표류물 나머지 + FX9 축제 가구 (3×3; the last two cells are empty).
export const FISH_ATLAS_IDS_7 = [
  ['shipbell', 'mapscrap', 'compass'],
  ['pearlshell', 'fest-blossom-lamp', 'fest-squid-lamp'],
  ['fest-shad-grill', null, null],
];
const ATLASES = [
  { file: 'fish-icons-atlas.png', ids: FISH_ATLAS_IDS },
  // Delivered with a transparent background: no magenta key (it would eat pink fish).
  { file: 'fish-icons-atlas-2.png', ids: FISH_ATLAS_IDS_2, key: false },
  { file: 'fish-icons-atlas-3.png', ids: FISH_ATLAS_IDS_3, key: false },
  { file: 'fish-icons-atlas-4.png', ids: FISH_ATLAS_IDS_4, key: false },
  // Glowing neighbours touch through their halos here: blobs are found on the solid body (strong).
  { file: 'fish-icons-atlas-5.png', ids: FISH_ATLAS_IDS_5, key: false, strong: 96 },
  { file: 'fish-icons-atlas-6.png', ids: FISH_ATLAS_IDS_6, key: false, strong: 96 },
  { file: 'fish-icons-atlas-7.png', ids: FISH_ATLAS_IDS_7, key: false, strong: 96 },
];
const SINGLES = [
  { file: 'fish-icon-baekjoeo.png', id: 'baekjoeo' },
  { file: 'fish-icon-stormsail.png', id: 'stormsail' },
];
const SIZE = 128;

async function keyed(src, key = true) {
const { data, info } = await sharp(src).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
const W = info.width,
  H = info.height,
  cw = Math.floor(W / 6),
  ch = Math.floor(H / 6);
// Magenta key: distance from (255,0,255); soft edge; remove magenta spill on the rim.
const out = Buffer.from(data);
for (let i = 0; key && i < W * H; i++) {
  const r = out[i * 4],
    g = out[i * 4 + 1],
    b = out[i * 4 + 2];
  const magenta = Math.min(r, b) - g; // high on the background and its glow halo
  if (magenta > 150) out[i * 4 + 3] = 0;
  else if (magenta > 70) {
    out[i * 4 + 3] = Math.round(255 * (1 - (magenta - 70) / 80));
    const m = Math.min(r, b);
    out[i * 4] = Math.min(r, g + (r - m) + Math.round((m - g) * 0.35));
    out[i * 4 + 2] = Math.min(b, g + (b - m) + Math.round((m - g) * 0.35));
  }
}
// Fully transparent pixels carry no colour (some sources leave noise there).
for (let i = 0; i < W * H; i++) if (out[i * 4 + 3] === 0) out[i * 4] = out[i * 4 + 1] = out[i * 4 + 2] = 0;
return { buf: await sharp(out, { raw: { width: W, height: H, channels: 4 } }).png().toBuffer(), cw, ch };
}
const written = [];
async function writeIcon(raw, id) {
  const cell = await sharp(raw).trim({ threshold: 1 }).png().toBuffer();
  const file = path.join(dir, `${id}.webp`);
  await sharp(cell)
    .resize(SIZE, SIZE, { fit: 'contain', background: { r: 0, g: 0, b: 0, alpha: 0 } })
    .webp({ quality: 86, alphaQuality: 90 })
    .toFile(file);
  written.push(`${id}.webp ${fs.statSync(file).size}B`);
}
fs.mkdirSync(dir, { recursive: true });
/**
 * Cuts each icon by its own outline rather than the grid lines: a fin or a
 * glow that crosses into the next cell stays with its fish, and nothing of a
 * neighbour lands in the cell. Every connected blob goes to the cell holding
 * its centre; specks under DUST pixels are dropped.
 */
const DUST = 40;
/**
 * With `strong`, blobs are found on pixels at least that opaque (a faint halo
 * cannot glue two icons together); a fainter pixel joins the cell whose solid
 * blobs' box (grown by HALO px) holds it, preferring the grid cell it is in.
 */
const HALO = 48;
async function cells(buf, strong = 9, N = 6) {
  const { data, info } = await sharp(buf).raw().toBuffer({ resolveWithObject: true });
  const W = info.width,
    H = info.height,
    cw = W / N,
    ch = H / N;
  const label = new Int32Array(W * H).fill(-1);
  const blobs = [];
  const stack = new Int32Array(W * H);
  for (let start = 0; start < W * H; start++) {
    if (label[start] !== -1 || data[start * 4 + 3] < strong) continue;
    const id = blobs.length;
    let n = 0,
      sx = 0,
      sy = 0,
      top = 0;
    stack[top++] = start;
    label[start] = id;
    while (top) {
      const p = stack[--top],
        x = p % W,
        y = (p - x) / W;
      n++;
      sx += x;
      sy += y;
      for (let dy = -1; dy <= 1; dy++)
        for (let dx = -1; dx <= 1; dx++) {
          const nx = x + dx,
            ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue;
          const q = ny * W + nx;
          if (label[q] === -1 && data[q * 4 + 3] >= strong) {
            label[q] = id;
            stack[top++] = q;
          }
        }
    }
    blobs.push({ n, cell: Math.min(N - 1, Math.floor(sy / n / ch)) * N + Math.min(N - 1, Math.floor(sx / n / cw)) });
  }
  const out = Array.from({ length: N * N }, () => Buffer.alloc(W * H * 4));
  const box = Array.from({ length: N * N }, () => [Infinity, Infinity, -Infinity, -Infinity]);
  for (let p = 0; p < W * H; p++) {
    const b = label[p];
    if (b < 0 || blobs[b].n < DUST) continue;
    data.copy(out[blobs[b].cell], p * 4, p * 4, p * 4 + 4);
    const x = p % W,
      y = (p - x) / W,
      r = box[blobs[b].cell];
    r[0] = Math.min(r[0], x);
    r[1] = Math.min(r[1], y);
    r[2] = Math.max(r[2], x);
    r[3] = Math.max(r[3], y);
  }
  if (strong > 9)
    for (let p = 0; p < W * H; p++) {
      if (label[p] >= 0 || data[p * 4 + 3] <= 8) continue;
      const x = p % W,
        y = (p - x) / W,
        home = Math.min(N - 1, Math.floor(y / ch)) * N + Math.min(N - 1, Math.floor(x / cw));
      const inside = (c) => x >= box[c][0] - HALO && x <= box[c][2] + HALO && y >= box[c][1] - HALO && y <= box[c][3] + HALO;
      const c = inside(home) ? home : box.findIndex((_, i) => inside(i));
      if (c >= 0) data.copy(out[c], p * 4, p * 4, p * 4 + 4);
    }
  return Promise.all(out.map((px) => sharp(px, { raw: { width: W, height: H, channels: 4 } }).png().toBuffer()));
}
for (const atlas of ATLASES) {
  const { buf, cw, ch } = await keyed(path.join(dir, '_originals', atlas.file), atlas.key !== false);
  // The first atlas keeps its grid cut (its icons are already in the game as they are).
  const N = atlas.ids.length;
  const byBlob = atlas.key === false ? await cells(buf, atlas.strong, N) : null;
  for (let row = 0; row < N; row++)
    for (let col = 0; col < N; col++) {
      const id = atlas.ids[row][col];
      if (!id) continue;
      await writeIcon(byBlob ? byBlob[row * N + col] : await sharp(buf).extract({ left: col * cw, top: row * ch, width: cw, height: ch }).png().toBuffer(), id);
    }
}
for (const single of SINGLES) await writeIcon((await keyed(path.join(dir, '_originals', single.file))).buf, single.id);
console.log(written.join('\n'));
