// Local graphical regression. All API and WebSocket traffic is intercepted by
// ui-harness; only the loopback static server handles actual network requests.
// node --experimental-strip-types scripts/verify-village-streaming.mjs <pages-dir> [s|fhd] [out-dir]
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { farmToVillage, launchBrowser, login, serve, setup } from './ui-harness.mjs';
import { VILLAGE_VALLEY_PROPS } from '../app/lounge-village-layout.ts';
import { DISTRICTS } from '../app/lounge-districts.ts';
const [dir, view = 's', output] = process.argv.slice(2);
assert.ok(dir && ['s', 'fhd'].includes(view), 'Expected <pages-dir> [s|fhd] [out-dir]');
const out = path.resolve(output ?? 'tmp/village-streaming-' + view);
fs.mkdirSync(out, { recursive: true });
const all = new Set([...VILLAGE_VALLEY_PROPS.filter(p => p.s !== 0).map(p => p.model), 'campChair']).size;
const server = await serve(dir);
let browser, h;
const result = { view, all, stages: [], failed: [], models: {}, consoleErrors: [] };
const persist = () => fs.writeFileSync(path.join(out, 'zones.json'), JSON.stringify(result, null, 2));
try {
  browser = await launchBrowser();
  h = await setup({ browser, base: server.url, view, actor: 7 });
  const { page, ctx } = h;
  await ctx.addInitScript(() => localStorage.setItem('bumtadew-settings-v1', JSON.stringify({
    version: 2, quality: 'low', fpsCap: 30, dayNight: false, sound: false,
  })));
  page.setDefaultTimeout(90000);
  const get = id => page.getByTestId(id);
  const hub = get('village-3d');
  const wait = (fn, arg, timeout = 120000) => page.waitForFunction(fn, arg, { timeout });
  const ready = area => wait(a => {
    const d = document.querySelector('[data-testid=' + (a === 'village' ? 'village-3d' : 'area-3d') + ']')?.dataset;
    return d?.loadState === 'ready' && (a === 'village' || d.area === a) && !document.querySelector('[data-testid=scene-fade].is-active');
  }, area);
  const modelPath = url => url.startsWith(server.url) && /\.glb(?:$|\?)/i.test(url) ? new URL(url).pathname : '';
  page.on('response', r => {
    const file = modelPath(r.url());
    if (!file) return;
    if (r.status() >= 400) result.failed.push({ file, status: r.status() });
    else result.models[file] = (result.models[file] ?? 0) + 1;
  });
  page.on('requestfailed', r => {
    const file = modelPath(r.url());
    if (file) result.failed.push({ file, error: r.failure()?.errorText });
  });
  page.on('console', m => {
    if (m.type() === 'error' && /THREE|WebGL|GLTF|model|\.glb/i.test(m.text())) result.consoleErrors.push(m.text().slice(0, 180));
  });
  const metrics = () => hub.evaluate(el => {
    const d = el.dataset;
    return {
      follow: d.follow, overview: d.overview, zoom: +d.zoom, x: +d.targetX, z: +d.targetZ,
      avatarX: +d.avatarX, avatarZ: +d.avatarZ, models: +d.modelsLoaded,
      kinds: +d.valleyKinds, cells: +d.valleyCells, mib: +d.valleyTextures,
      pending: +d.valleyLoading, failed: +d.valleyFailed,
      drawCalls: +d.drawCalls, triangles: +d.triangles,
    };
  });
  async function capture(label) {
    await wait(() => {
      const d = document.querySelector('[data-testid=village-3d]')?.dataset;
      return d?.loadState === 'ready' && +d.valleyKinds > 0 && d.valleyLoading === '0' &&
        d.valleyFailed === '0' && +d.triangles > 0 && +d.drawCalls > 0;
    });
    const m = await metrics();
    result.stages.push({ label, ...m });
    persist();
    console.log(label, JSON.stringify(m));
    await page.screenshot({ path: path.join(out, label + '.png') });
    assert.equal(m.failed, 0);
    assert.ok(m.kinds > 0 && m.kinds <= all && m.cells >= m.kinds && m.mib > 0);
    return m;
  }
  async function overview(label) {
    const mini = page.locator('.hv-minimap-overview');
    if (!await mini.isVisible()) await get('minimap-toggle').click();
    // Landmark buttons cover part of the map, including its center.
    const exposed = await mini.evaluate(el => {
      const r = el.getBoundingClientRect();
      for (let y = 0.12; y < 0.96; y += 0.1) for (let x = 0.12; x < 0.96; x += 0.1) {
        const px = Math.round(r.left + r.width * x), py = Math.round(r.top + r.height * y);
        if (el.contains(document.elementFromPoint(px, py))) return { x: px, y: py };
      }
      return null;
    });
    assert.ok(exposed, 'no exposed minimap area');
    await page.mouse.click(exposed.x, exposed.y);
    await wait(n => {
      const d = document.querySelector('[data-testid=village-3d]')?.dataset;
      return d?.overview === 'true' && d.follow === 'false' && +d.zoom <= 1.03 &&
        +d.valleyKinds === n && +d.valleyLoading === 0 && Math.abs(+d.targetZ) < 0.4;
    }, all);
    const info = await capture(label);
    if (await mini.isVisible()) await get('minimap-toggle').click();
    return info;
  }
  async function home(label, max) {
    await page.getByRole('button', { name: '내 위치 보기', exact: true }).click();
    await wait(() => {
      const d = document.querySelector('[data-testid=village-3d]')?.dataset;
      return d?.follow === 'true' && d.overview === 'false' && +d.zoom > 2;
    });
    // The 2.5 s hysteresis is followed by eviction of one kind per render.
    await h.sleep(5200);
    await wait(n => {
      const d = document.querySelector('[data-testid=village-3d]')?.dataset;
      return +d?.valleyKinds < n && +d.valleyLoading === 0 && d.follow === 'true';
    }, max.kinds);
    const info = await capture(label);
    assert.ok(info.mib < max.mib && info.cells < max.cells);
    return info;
  }
  async function pan() {
    const canvas = page.locator('[data-testid=village-3d] > canvas').first();
    const before = await metrics();
    const start = await canvas.evaluate(el => {
      const r = el.getBoundingClientRect();
      for (const y of [0.62,0.55,0.45,0.68]) for (const x of [0.65,0.58,0.7,0.52]) {
        const px = Math.round(r.left + r.width*x), py = Math.round(r.top + r.height*y);
        if (document.elementFromPoint(px,py) === el) return { x:px, y:py, dx: Math.round(r.width*0.38), dy: Math.round(r.height*0.34) };
      }
      return null;
    });
    assert.ok(start, 'no exposed map canvas for drag');
    await page.mouse.move(start.x, start.y);
    await page.mouse.down();
    try { await page.mouse.move(start.x - start.dx, start.y - start.dy, { steps: 9 }); }
    finally { await page.mouse.up(); }
    await wait(b => {
      const d = document.querySelector('[data-testid=village-3d]')?.dataset;
      return d?.follow === 'false' && Math.hypot(+d.targetX - b.x, +d.targetZ - b.z) > 4;
    }, before);
    await h.sleep(1150);
    const after = await metrics();
    assert.ok(Math.hypot(before.avatarX - after.avatarX, before.avatarZ - after.avatarZ) < 0.2,
      'panning should not walk');
  }

  await login(h, server.url);
  await get('village-return').click({ timeout: 135000 });
  await farmToVillage(page);
  await ready('village');
  await h.sleep(1300);
  const initial = await capture('01-north');
  const full = await overview('02-overview');
  assert.ok(full.kinds > initial.kinds, 'overview should stream additional zone kinds');
  const firstHome = await home('03-follow', full);
  await pan();
  await pan();
  await h.sleep(3200);
  const moved = await capture('04-pan');
  assert.ok(moved.x > firstHome.x + 7 && moved.z > firstHome.z + 5);
  const returned = await home('05-recenter', full);
  assert.ok(Math.hypot(returned.x - firstHome.x, returned.z - firstHome.z) < 0.5);

  // Use the same route mechanism as the guide, then enter the nearby farm.
  await page.evaluate(point => window.dispatchEvent(new CustomEvent('bumtadew:go', { detail: point })), DISTRICTS.farm.gate.stand);
  await wait(p => {
    const d = document.querySelector('[data-testid=village-3d]')?.dataset;
    return !d || (d.walking === 'false' && Math.hypot(+d.avatarX - p.x, +d.avatarZ - p.z) < 0.55);
  }, DISTRICTS.farm.gate.stand);
  if (await hub.isVisible()) {
    await hub.focus();
    await page.keyboard.press('KeyE');
  }
  await ready('farm');
  console.log('farm entered, waiting past the 30 s release timer');
  await h.sleep(31500);
  const before = Object.values(result.models).reduce((s, n) => s + n, 0);
  await farmToVillage(page);
  await ready('village');
  await h.sleep(1200);
  const again = await capture('06-reentry');
  assert.ok(again.kinds < full.kinds);
  const second = await overview('07-overview-reloaded');
  assert.deepEqual([second.kinds,second.cells,second.mib], [full.kinds,full.cells,full.mib], 'restored map budget');
  result.modelsAfterReentry = Object.values(result.models).reduce((s, n) => s + n, 0) - before;
  assert.ok(result.modelsAfterReentry > 0, 'unmounted zone models should reload');
  await home('08-follow-reloaded', full);
  assert.deepEqual(result.failed, []);
  assert.deepEqual(result.consoleErrors, []);
  assert.deepEqual(h.errors, []);
  result.ok = true;
  console.log('Zone lifecycle OK', result.modelsAfterReentry, 'downloads after long trip');
} catch(e) {
  console.error(e);
  result.ok = false;
  result.error = String(e);
  if (h) {
    console.error(h.errors, await h.page.locator('body').innerText({ timeout: 3000 }).then(s=>s.slice(-420)).catch(()=>''));
    console.error(await h.page.getByTestId('village-3d').evaluate(el => ({ ...el.dataset }),undefined,{ timeout: 2000 }).catch(()=>null));
    await h.page.screenshot({ path:path.join(out, 'error.png'), timeout: 15000 }).catch(()=>{});
  }
  process.exitCode = 1;
} finally {
  if (h) { result.errors = h.errors; await h.close(); }
  persist();
  await browser?.close();
  server.close();
}
