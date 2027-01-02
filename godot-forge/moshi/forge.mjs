// node godot-forge/moshi/forge.mjs <chromium> <out folder> : builds 모시모시 섬 into <out>/island.*
import { build } from 'esbuild'; import { mark } from '../from.mjs'; import { chromium } from 'playwright-core'; import { writeFile, mkdir } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { installSignFont } from '../sign-font.mjs';
const here = fileURLToPath(new URL('.', import.meta.url)), out = process.argv[3].replace(/\/?$/, '/'); await mkdir(out, { recursive: true });
const b = await chromium.launch({ executablePath: process.argv[2] });
try {
  const p = await b.newPage({ offline: true });
  p.on('pageerror', e => console.log(e.message)); p.on('console', m => console.log(m.text()));
  await installSignFont(p);
  await p.addScriptTag({ content: (await build({ entryPoints: [here + 'forge.js'], bundle: true, format: 'iife', write: false })).outputFiles[0].text });
  const r = await p.evaluate(() => window.dump()); await writeFile(out + 'island.json', JSON.stringify({ from: await mark('moshi'), ...JSON.parse(r.json) })); await writeFile(out + 'island.bin', Buffer.from(r.bin, 'base64')); for (const [i, d] of r.images.entries()) await writeFile(`${out}s${i}.png`, Buffer.from(d.split(',')[1], 'base64'));
  console.log((r.bin.length * 0.75e-6).toFixed(1) + 'MB', JSON.stringify(JSON.parse(r.json).counts));
} finally {
  await b.close();
}
