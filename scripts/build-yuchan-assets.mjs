// Deterministic packaging of the Higgsfield illustration, not new artwork.
// Keep the private reference photograph out of this repository.
import sharp from 'sharp';
import { fileURLToPath } from 'node:url';
const asset = (path) => fileURLToPath(new URL(`../public/assets/lounge/${path}`, import.meta.url));
const input = asset('yuchan-atlas.png');
const { data, info } = await sharp(input).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
// The source has no purple clothing: remove both the solid key and its
// antialiased spill before resampling, so login and world art share clean edges.
for (let k = 0; k < data.length; k += 4) {
  const r = data[k], g = data[k + 1], b = data[k + 2];
  if (Math.min(r, b) - g > 20 && r > g * 1.1 && b > g * 1.1) data[k + 3] = 0;
}
await sharp(data, { raw: { width: info.width, height: info.height, channels: 4 } })
  .webp({ lossless: true }).toFile(asset('yuchan-atlas.webp'));
// Login art must use the game's cleanup, default look and framing too. Keep
// this atlas builder from silently restoring the old independent login crop.
console.log('Yuchan: lossless wardrobe atlas built. Run node scripts/build-login-figures.mjs to refresh all eight login figures.');
