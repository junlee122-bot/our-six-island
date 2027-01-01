// Cuts the game's pictures for the guide: what matters in the middle, no half of a button at the edge.
//   node godot-forge/guide/pics.mjs <folder with the pictures of godot/look_guide.gd>   (1600 by 900 each; those that are not there stay as they were)
// hello.webp is the installer's first page, photographed while it ran.
import { existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';

const from = process.argv[2], to = join(dirname(fileURLToPath(import.meta.url)), 'pics');
if (!from) { console.error('이렇게 써요: node godot-forge/guide/pics.mjs <사진 폴더>'); process.exit(1); }
const CUT = { sail: [0, 0, 1600, 900, 1600], code: [200, 0, 1200, 900], look: [345, 0, 1200, 900], quay: [150, 0, 1200, 900], wake: [285, 145, 900, 675], fish: [400, 0, 1200, 900], talk: [0, 0, 1600, 900, 1200], plaza: [0, 0, 1600, 900, 1200], map: [0, 0, 1600, 900, 1200] };
for (const [k, [left, top, width, height, wide = 1000]] of Object.entries(CUT)) {
  const f = join(from, k + '.png'); if (!existsSync(f)) { console.log('없음', k); continue; }
  await sharp(f).extract({ left, top, width, height }).resize({ width: Math.min(wide, width) }).webp({ quality: 82, effort: 6 }).toFile(join(to, k + '.webp')); console.log('넣음', k);
}
