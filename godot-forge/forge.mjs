// node godot-forge/forge.mjs <chromium> : builds the island into godot/raw
import { build } from 'esbuild'; import { chromium } from 'playwright-core'; import { writeFile, mkdir } from 'node:fs/promises';
const here = new URL('.', import.meta.url).pathname, out = here + '../godot/raw/'; await mkdir(out, { recursive: true });
const only = process.argv[3], bundle = async (f) => (await build({ entryPoints: [here + f], bundle: true, format: 'iife', write: false })).outputFiles[0].text;
const b = await chromium.launch({ executablePath: process.argv[2] }), p = await b.newPage(); p.setDefaultTimeout(0); p.on('pageerror', (e) => console.log(e.message)); p.on('console', (m) => console.log(m.text()));
for (const [src, name, img] of [['people.js', 'people', 'p'], ['forge.js', 'island', 's']]) {
  if (only && only !== name) continue;
  await p.setContent('<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Yeon+Sung"><body>', { waitUntil: 'load' }); await p.addScriptTag({ content: await bundle(src) });
  const r = await p.evaluate(() => window.dump()); await writeFile(out + name + '.json', r.json); await writeFile(out + name + '.bin', Buffer.from(r.bin, 'base64')); for (const [i, d] of r.images.entries()) await writeFile(out + img + i + '.png', Buffer.from(d.split(',')[1], 'base64'));
  const o = JSON.parse(r.json); console.log(name, (r.bin.length * 0.75e-6).toFixed(1) + 'MB', o.counts ? `lamps ${o.lamps.length} solids ${o.solids.length}` : '');
}
await b.close();
