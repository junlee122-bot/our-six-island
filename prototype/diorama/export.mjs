// node prototype/diorama/export.mjs <chromium> -> prototype/godot/data
import { build } from 'esbuild'; import { chromium } from 'playwright-core'; import { writeFile } from 'node:fs/promises';
const here = new URL('.', import.meta.url).pathname, out = here + '../godot/data/';
const js = (await build({ entryPoints: [here + 'export.js'], bundle: true, format: 'iife', write: false })).outputFiles[0].text;
const b = await chromium.launch({ executablePath: process.argv[2] }), p = await b.newPage(); p.on('pageerror', (e) => console.log(e.message));
await p.setContent('<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Yeon+Sung"><body>', { waitUntil: 'load' }); await p.addScriptTag({ content: js });
const r = await p.evaluate(() => window.dump()); await b.close();
await writeFile(out + 'plaza.json', r.json); await writeFile(out + 'plaza.bin', Buffer.from(r.bin, 'base64')); for (const [i, d] of r.images.entries()) await writeFile(out + `t${i}.png`, Buffer.from(d.split(',')[1], 'base64'));
console.log('bin', (r.bin.length * 0.75 / 1e6).toFixed(1) + 'MB', 'images', r.images.length);
