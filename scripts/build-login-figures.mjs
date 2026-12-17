// Render the login figures through the same wardrobe, keying and framing as
// the game. No generated artwork, account, cloud API or saved look is involved.
// node scripts/build-login-figures.mjs [--check] [--out <dir>] [--report <file>]
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createHash } from 'node:crypto';
import assert from 'node:assert/strict';
import sharp from 'sharp';
import { createServer } from 'vite';
import { chromium } from 'playwright-core';

const root = fileURLToPath(new URL('../', import.meta.url));
const args = process.argv.slice(2);
const option = (key, fallback) => {
  const index = args.indexOf(key);
  if (index < 0) return fallback;
  assert.ok(args[index + 1] && !args[index + 1].startsWith('--'), `${key} needs a value`);
  return args[index + 1];
};
const check = args.includes('--check');
const out = path.resolve(option('--out', path.join(root, 'public/assets/lounge/login')));
const reportFile = option('--report', null);
const hash = (data) => createHash('sha256').update(data).digest('hex');
const html = `<!doctype html><meta charset="utf-8"><script type="module">
import { loungeSprites } from '/app/lounge-sprites.ts';
import { defaultLook } from '/app/lounge-look.ts';
import { ACTORS, ACCOUNT_IDS } from '/app/lounge-roster.ts';
window.renderLoginFigures = async () => {
  const sprites = await loungeSprites();
  const result = [];
  for (let actor = 0; actor < ACTORS.length; actor++) {
    const look = defaultLook(actor);
    await sprites.ensure(actor, look);
    const render = (portrait) => {
      const canvas = document.createElement('canvas');
      canvas.width = portrait ? 200 : 440;
      canvas.height = portrait ? 200 : 540;
      // Reduced motion fixes the idle pose: wall-clock breathing must not
      // produce different source files on every build.
      if (!sprites.draw(canvas, actor, look, 'idle', 0, portrait, true))
        throw new Error('The default figure did not draw: ' + actor);
      return { png: canvas.toDataURL('image/png'), rows: sprites.bodyRows(canvas) };
    };
    result.push({ actor, name: ACTORS[actor], id: ACCOUNT_IDS[actor], look,
      full: render(false), portrait: render(true) });
  }
  return result;
};
</script>`;

/** Meaningful alpha bounds: nearly transparent keying fringes do not set feet. */
function bounds(data, width, height) {
  let x0 = width, y0 = height, x1 = -1, y1 = -1, count = 0;
  for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
    if (data[(y * width + x) * 4 + 3] < 32) continue;
    count++;
    x0 = Math.min(x0, x); y0 = Math.min(y0, y);
    x1 = Math.max(x1, x); y1 = Math.max(y1, y);
  }
  return { x0, y0, x1, y1, count };
}
async function pixels(input) {
  const raw = await sharp(input).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  // Lossless WebP may choose any RGB beneath alpha zero. Those pixels are
  // invisible and canvas normalizes them to zero too; visible RGBA stays exact.
  for (let k = 0; k < raw.data.length; k += 4)
    if (raw.data[k + 3] === 0) raw.data[k] = raw.data[k + 1] = raw.data[k + 2] = 0;
  return raw;
}

let browser;
const errors = [];
const blocked = [];
const server = await createServer({
  configFile: false,
  root,
  appType: 'custom',
  logLevel: 'error',
  server: { host: '127.0.0.1', port: 0, strictPort: false },
  // Keep generated dependency cache out of the working tree.
  cacheDir: path.resolve(root, '../login-figure-vite-cache'),
});
server.middlewares.use((req, res, next) => {
  if (req.url?.split('?')[0] !== '/__login-figures') return next();
  res.setHeader('content-type', 'text/html; charset=utf-8');
  res.end(html);
});
const report = { renderer: 'loungeSprites.draw', size: [440, 540], check, figures: [], errors, blocked };
try {
  await server.listen();
  const address = server.httpServer.address();
  const base = `http://127.0.0.1:${address.port}`;
  let executablePath = process.env.CHROMIUM_PATH;
  if (!executablePath && process.platform === 'win32') {
    const chrome = 'C:/Program Files/Google/Chrome/Application/chrome.exe';
    try { await fs.access(chrome); executablePath = chrome; } catch { /* Use Playwright's installed Chromium. */ }
  }
  browser = await chromium.launch({ executablePath, headless: true });
  const context = await browser.newContext({ serviceWorkers: 'block' });
  await context.route('**/*', (route) => {
    const url = new URL(route.request().url());
    if (url.origin === base) return route.continue();
    blocked.push(url.origin);
    return route.abort();
  });
  const page = await context.newPage();
  page.on('pageerror', (error) => errors.push(error.message));
  await page.goto(`${base}/__login-figures`);
  await page.waitForFunction(() => typeof window.renderLoginFigures === 'function');
  const figures = await page.evaluate(() => window.renderLoginFigures());
  assert.equal(figures.length, 8, 'all eight friends must be rendered');
  assert.deepEqual(errors, [], 'renderer errors');
  assert.deepEqual(blocked, [], 'external requests');
  await fs.mkdir(out, { recursive: true });
  for (const figure of figures) {
    const png = Buffer.from(figure.full.png.split(',')[1], 'base64');
    const raw = await pixels(png);
    const box = bounds(raw.data, raw.info.width, raw.info.height);
    assert.equal(raw.info.width, 440);
    assert.equal(raw.info.height, 540);
    assert.ok(box.count > 5_000, `${figure.id}: empty figure`);
    assert.ok(box.x0 > 0 && box.x1 < 439 && box.y0 > 0 && box.y1 < 539, `${figure.id}: clipped head, hands or feet`);
    assert.ok(Math.abs(box.y1 - figure.full.rows.bottom) <= 3, `${figure.id}: feet disagree with the game's ground anchor`);
    assert.equal(raw.data[3], 0, `${figure.id}: background is not transparent`);
    const file = path.join(out, `${figure.id}.webp`);
    let previous = null;
    try { previous = await pixels(file); } catch (error) { if (check) throw error; }
    const equal = previous?.info.width === raw.info.width && previous?.info.height === raw.info.height && previous.data.equals(raw.data);
    if (check) assert.ok(equal, `${figure.id}: login art differs from the current default game renderer; rebuild it`);
    // Preserve existing encodings when their actual RGBA pixels already match.
    if (!check && !equal) {
      const encoded = await sharp(png).webp({ lossless: true, effort: 6 }).toBuffer();
      await fs.writeFile(file, encoded);
    }
    report.figures.push({ actor: figure.actor, name: figure.name, id: figure.id, look: figure.look,
      bounds: box, bodyRows: figure.full.rows, changed: !equal, rgbaSha256: hash(raw.data), file });
    if (reportFile) {
      const portraitFile = path.join(path.dirname(path.resolve(reportFile)), `${figure.id}-avatar.png`);
      await fs.mkdir(path.dirname(portraitFile), { recursive: true });
      await fs.writeFile(portraitFile, Buffer.from(figure.portrait.png.split(',')[1], 'base64'));
    }
  }
  report.status = 'passed';
} catch (error) {
  report.status = 'failed';
  report.problem = error.message;
  process.exitCode = 1;
} finally {
  await browser?.close();
  await server.close();
  if (reportFile) {
    await fs.mkdir(path.dirname(path.resolve(reportFile)), { recursive: true });
    await fs.writeFile(reportFile, JSON.stringify(report, null, 2) + '\n');
  }
}
console.log(JSON.stringify(report, null, 2));
