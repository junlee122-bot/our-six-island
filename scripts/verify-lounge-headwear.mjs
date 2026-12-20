// node --experimental-strip-types scripts/verify-lounge-headwear.mjs
// Offline canvas regression for headwear. Optional first argument: contact sheet path.
import assert from 'node:assert/strict';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { build } from 'esbuild';
import { launchBrowser, serve } from './ui-harness.mjs';
import { ACTOR_IDS, ACTORS } from '../app/lounge-roster.ts';
import {
  collectionsFor,
  defaultLook,
  DEFAULT_SEPARATES,
} from '../app/lounge-look.ts';

const root = fileURLToPath(new URL('../', import.meta.url));
const bundle = await build({
  stdin: {
    resolveDir: root,
    contents:
      "import {loungeSprites} from './app/lounge-sprites.ts'; window.sprites=loungeSprites();",
  },
  write: false,
  bundle: true,
  format: 'iife',
  target: 'es2022',
});

async function check({ actor, name, basic, outfits }) {
  const sprites = await window.sprites;
  const canvas = document.createElement('canvas');
  const w = (canvas.width = 240);
  const h = (canvas.height = 320);
  const ctx = canvas.getContext('2d', { willReadFrequently: true });
  const row = document.querySelector('table').insertRow();
  row.insertCell().textContent = name;
  let cases = 0;
  const failures = [];
  function render(look, direction, motion, keep, reaction) {
    sprites.draw(canvas, actor, look, motion, 0.14, false, motion === 'idle', {
      direction,
      reaction,
      blink: false,
    });
    if (keep) {
      const tile = document.createElement('canvas');
      tile.width = 190;
      tile.height = 150;
      tile.getContext('2d').drawImage(canvas, -25, 0);
      row.insertCell().append(tile);
    }
    const data = ctx.getImageData(0, 0, w, h).data;
    return {
      pixels: new Uint32Array(data.buffer),
      anchor: sprites.bodyRows(canvas),
    };
  }
  for (const outfit of outfits) {
    const look = { ...basic, ...outfit };
    await sprites.warmMotion(actor, look);
    const gallery = !look.layers && look.collection === 'classic';
    const motions =
      look.collection === 'classic' ? ['idle', 'walk', 'run'] : ['idle'];
    for (const motion of motions) {
      for (const direction of ['front', 'side', 'back']) {
        const keep = gallery && motion === 'idle';
        const bare = render(look, direction, motion, keep);
        for (const hat of ['berry-beret', 'harbor-cap']) {
          const { pixels, anchor } = render(
            { ...look, hat },
            direction,
            motion,
            keep,
          );
          let changed = 0,
            below = 0,
            lowest = 0;
          for (let i = 0; i < pixels.length; i++) {
            if (pixels[i] === bare.pixels[i]) continue;
            changed++;
            lowest = Math.floor(i / w);
            if (lowest > 78) below++;
          }
          cases++;
          // Different crop bounds can round a few antialiased edge pixels
          // differently. A subpixel shift of the rig changes thousands.
          if (
            changed < 1600 ||
            below > 12 ||
            pixels.slice(0, w).some((p) => p >>> 24 > 127) ||
            anchor?.bottom !== bare.anchor?.bottom ||
            anchor?.top !== bare.anchor?.top
          ) {
            failures.push({
              name,
              outfit,
              direction,
              motion,
              hat,
              changed,
              below,
              lowest,
            });
          }
          if (motion === 'idle' && direction === 'front') {
            const smile = render({ ...look, hat }, direction, motion, false, {
              face: 'laugh',
              gesture: 'laugh',
              warmth: 2,
            });
            const delta = smile.pixels.reduce(
              (n, p, i) => n + Number(p !== pixels[i]),
              0,
            );
            if (
              delta < 100 ||
              smile.pixels.slice(0, w * 46).some((p, i) => p !== pixels[i])
            )
              failures.push({ name, outfit, hat, expression: false, delta });
          }
        }
        const restored = render(look, direction, motion, false);
        if (restored.pixels.some((p, i) => p !== bare.pixels[i]))
          failures.push({ name, outfit, direction, motion, restore: false });
      }
    }
  }
  return { cases, failures };
}

const server = await serve(path.join(root, 'public'));
let browser;
try {
  browser = await launchBrowser();
  const page = await browser.newPage({
    viewport: { width: 1820, height: 1500 },
  });
  const failures = [];
  let cases = 0;
  page.on('pageerror', (e) => failures.push(e.message));
  page.on('response', (r) => {
    if (!r.ok()) failures.push(r.url());
  });
  await page.route('**/*', (r) => {
    const url = r.request().url();
    if (url === server.url)
      return r.fulfill({
        contentType: 'text/html',
        body: '<meta charset="utf-8"><style>body{background:#f6efdf;color:#294e42;font:16px system-ui}td:nth-child(n+5):nth-child(-n+7){background:#dfeae0}</style><table></table>',
      });
    return url.startsWith(server.url) ? r.continue() : r.abort();
  });
  await page.goto(server.url);
  await page.addScriptTag({ content: bundle.outputFiles[0].text });
  for (const actor of ACTOR_IDS) {
    for (const hairstyle of actor === 0
      ? ['signature', 'buns']
      : ['signature']) {
      const result = await page.evaluate(check, {
        actor,
        name: ACTORS[actor] + (hairstyle === 'buns' ? ' · 경단' : ''),
        basic: { ...defaultLook(actor), hairstyle },
        outfits: [
          ...collectionsFor(actor).map(({ id }) => ({ collection: id })),
          {
            layers: DEFAULT_SEPARATES,
            clip: true,
            glasses: 'round',
            hairColor: '#814539',
          },
        ],
      });
      cases += result.cases;
      failures.push(...result.failures);
    }
  }
  if (process.argv[2])
    await page.locator('table').screenshot({ path: process.argv[2] });
  console.log({
    cases,
    failed: failures.length,
    sample: JSON.stringify(failures.slice(0, 5)),
  });
  assert.equal(failures.length, 0);
} finally {
  await browser?.close();
  server.close();
}
