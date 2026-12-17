// node --experimental-strip-types --no-warnings scripts/verify-lounge-reactions.mjs --out ./review
// Compare every resident's face at dialogue size and check the actual images
// and canvas renderer. Neither login nor a connection to a live room is needed.
import { build } from 'esbuild';
import { mkdir, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { launchBrowser, serve } from './ui-harness.mjs';

const out = process.argv[process.argv.indexOf('--out') + 1];
if (!process.argv.includes('--out') || !out)
  throw new Error('Use --out <folder>');
await mkdir(out, { recursive: true });
const input = `
import {NPC_IDS} from './app/lounge-npc-data.ts';
import {portraitArt} from './app/lounge-expression-marks.ts';
import {createSpeaker} from './app/lounge-portrait-canvas.ts';
import {reactionLabel} from './app/lounge-portrait-motion.ts';
window.api={NPC_IDS,portraitArt,createSpeaker,reactionLabel};`;
const js = (
  await build({
    stdin: { resolveDir: process.cwd(), contents: input, loader: 'ts' },
    write: false,
    bundle: true,
    format: 'iife',
    target: 'es2022',
  })
).outputFiles[0].text;
const b = await launchBrowser();
const server = await serve('public');
try {
  const page = await b.newPage({ viewport: { width: 1200, height: 1530 } });
  await page.route('**/*', (r) =>
    r.request().url().startsWith(server.url) ? r.continue() : r.abort(),
  );
  await page.route(server.url + 'probe', (r) =>
    r.fulfill({
      contentType: 'text/html',
      body: '<!doctype html><meta charset="utf-8"><body style="margin:0">',
    }),
  );
  await page.goto(server.url + 'probe');
  await page.addScriptTag({ content: js });
  const results = await page.evaluate(async () => {
    const { NPC_IDS, portraitArt, createSpeaker, reactionLabel } = window.api;
    const faces = Object.keys(reactionLabel);
    let count = 0;
    const images = new Map();
    for (const [index, npc] of NPC_IDS.entries()) {
      if (index % 15 === 0) {
        const sheet = document.createElement('canvas');
        sheet.width = faces.length * 120;
        sheet.height = 100 * Math.min(15, NPC_IDS.length - index) + 30;
        document.body.append(sheet);
        const d = sheet.getContext('2d');
        d.fillStyle = '#f6ebce';
        d.fillRect(0, 0, sheet.width, sheet.height);
        d.fillStyle = '#3a2b27';
        d.font = '14px sans-serif';
        faces.forEach((face, i) =>
          d.fillText(reactionLabel[face], i * 120 + 12, 20),
        );
      }
      const ctx = document.body.lastElementChild.getContext('2d');
      const y = (index % 15) * 100 + 30;
      for (const [col, face] of faces.entries()) {
        const art = portraitArt(npc, face);
        const img = images.get(art.url) ?? new Image();
        if (!img.src) {
          img.src = art.url;
          await img.decode();
          images.set(art.url, img);
        }
        if (
          img.naturalWidth < art.x + art.w ||
          img.naturalHeight < art.y + art.h
        )
          throw new Error(npc + ' sheet bounds');
        const r = { face, gesture: 'still', warmth: face === 'fond' ? 3 : 0 };
        for (const compact of [false, true]) {
          const c = document.createElement('canvas');
          c.width = compact ? 180 : 240;
          c.height = compact ? 180 : 360;
          const paint = createSpeaker(c, img, art, npc, compact);
          paint(r, 0, true, true);
          const d = c.getContext('2d', { willReadFrequently: true });
          const sample = () =>
            d.getImageData(
              c.width * 0.42,
              c.height * (compact ? 0.42 : 0.27),
              26,
              26,
            ).data;
          const initial = sample();
          if (!initial.some((v, i) => i % 4 === 3 && v > 100))
            throw new Error(npc + ' empty face ' + face);
          paint(r, 3, false, true);
          const still = sample();
          if (initial.some((v, i) => v !== still[i]))
            throw new Error(npc + ' moved with reduced motion');
          if (!compact) {
            const x = col * 120;
            ctx.drawImage(c, 0, 0, 240, 198, x, y, 120, 99);
            if (!col) {
              ctx.fillStyle = '#fff7e6';
              ctx.fillRect(0, y + 83, 74, 16);
              ctx.fillStyle = '#493412';
              ctx.font = '12px sans-serif';
              ctx.fillText(npc, 3, y + 96);
            }
          }
          paint(r, 0.28, true, false);
          count++;
        }
      }
    }
    return { count, residents: NPC_IDS.length, faces, images: images.size };
  });
  const sheets = await page.locator('body>canvas').all();
  for (const [i, item] of sheets.entries())
    await item.screenshot({ path: join(out, 'sheet-' + i + '.png') });
  await writeFile(
    join(out, 'results.json'),
    JSON.stringify(results, null, 2) + '\n',
  );
  console.log(JSON.stringify(results));
} finally {
  await b.close();
  server.close();
}
