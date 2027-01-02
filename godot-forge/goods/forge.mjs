// node godot-forge/goods/forge.mjs <chromium> <out folder> : builds what can be picked up and carried into <out>/goods.*
import { build } from 'esbuild'; import { mark } from '../from.mjs'; import { chromium } from 'playwright-core'; import { writeFile, mkdir } from 'node:fs/promises';
const here = new URL('.', import.meta.url).pathname, out = process.argv[3].replace(/\/?$/, '/'); await mkdir(out, { recursive: true });
const b = await chromium.launch({ executablePath: process.argv[2] }), p = await b.newPage(); p.setDefaultTimeout(0); p.on('pageerror', (e) => console.log(e.message)); p.on('console', (m) => console.log(m.text()));
await p.setContent('<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Yeon+Sung"><body>', { waitUntil: 'load' }); await p.addScriptTag({ content: (await build({ entryPoints: [here + 'forge.js'], bundle: true, format: 'iife', write: false })).outputFiles[0].text });
const r = await p.evaluate(() => window.dump()); await writeFile(out + 'goods.json', JSON.stringify({ from: await mark('goods'), ...JSON.parse(r.json) })); await writeFile(out + 'goods.bin', Buffer.from(r.bin, 'base64')); for (const [i, d] of r.images.entries()) await writeFile(`${out}r${i}.png`, Buffer.from(d.split(',')[1], 'base64'));
console.log((r.bin.length * 0.75e-6).toFixed(1) + 'MB'); await b.close();
