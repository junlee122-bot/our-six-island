// 낚시 FX9 UI check: the spring/summer/autumn festivals.
//   1. 공지 (today, 2026-12-07 12:00 KST): the 밤낚시 대회 line with 럭스's notice
//      on the friends list.
//   2. 진행 중 순위 (2026-12-12 21:05 KST): the 밤낚시 대회 ranking in 점 over the
//      village.
//   3. 진행 중 + 가기 (2027-01-02 21:05 KST): the 벚꽃 산천어 축제 ranking in cm;
//      "폭포로 가기" walks to the falls.
//   4. 시상 + 함께 굽기 (2026-12-19 21:33 KST): the 전어 축제 results with 샹크스's
//      award line; "전어 한 마리 올리기" sends festGrill and the fire lists me.
// Each step runs at its own pinned clock (the festivals are not on today).
// Synthetic friends and a local Pages build only: ui-harness answers every
// API call with the real cloud engine and blocks all other traffic.
// node --experimental-strip-types scripts/verify-fishing-fx9-ui.mjs --pages <build> --out <evidence-dir> [--views s,fhd]
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { farmToVillage, launchBrowser, login, serve, setup, VIEWS } from './ui-harness.mjs';
import { measureInPage } from './ui-measure.mjs';
import { readLife } from '../app/lounge-life.ts';
import { kstDay } from '../app/lounge-economy.ts';
import { FISH_STAND } from '../app/lounge-village-spots.ts';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf('--' + name);
  return i < 0 ? fallback : args[i + 1];
};
const pages = path.resolve(opt('pages', ''));
assert.ok(args.includes('--pages') && fs.existsSync(path.join(pages, 'index.html')), 'Pass --pages with a completed build; this script never builds or deploys.');
const out = path.resolve(opt('out', '.ui-shots/fishing-fx9'));
const views = opt('views', 's').split(',');
assert.ok(views.every((v) => VIEWS[v]));
fs.mkdirSync(out, { recursive: true });

const realNow = Date.now;
/** Pins this process's clock (the mock server) to `iso`, running from now. */
function pin(iso) {
  const at = performance.now(),
    t = Date.parse(iso);
  Date.now = () => Math.floor(t + performance.now() - at);
}
const report = { status: 'running', mockOnly: true, pages, runs: [] };
const persist = () => fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(report, null, 2));
persist();

const HOUR = 3_600_000;
const kst = (date, h, m = 0) => new Date(Date.parse(`${date}T00:00:00Z`) - 9 * HOUR + h * HOUR + m * 60_000).toISOString();
/** A festival record for the seed (start/end from the date, entries by actor). */
const festOf = (kind, date, minutes, e, extra = {}) => {
  const start = Date.parse(kst(date, 21));
  return { id: `${kind}-${kstDay(start)}`, kind, start, end: start + minutes * 60_000, e, ...extra };
};
const SCENES = [
  { label: 'notice', at: kst('2026-12-07', 12), seed: () => undefined },
  {
    label: 'night-live',
    at: kst('2026-12-12', 21, 5),
    seed: (now) => festOf('night', '2026-12-12', 20, { 0: { n: 46, at: now - 90_000 }, 6: { n: 21, at: now - 30_000 } }),
  },
  {
    label: 'blossom-live',
    at: kst('2027-01-02', 21, 5),
    seed: (now) => festOf('blossom', '2027-01-02', 30, { 6: { n: 128, at: now - 60_000 }, 0: { n: 73, at: now - 20_000 } }),
  },
  {
    label: 'shad-grill',
    at: kst('2026-12-19', 21, 33),
    seed: (now) => festOf('shad', '2026-12-19', 30, { 0: { n: 9, at: now - 10 * 60_000 }, 3: { n: 6, at: now - 9 * 60_000 }, 6: { n: 4, at: now - 8 * 60_000 } }, { done: true, g: { 0: now - 60_000 } }),
  },
];

let browser, server;
async function run(view, scene) {
  const actor = 3;
  const row = { actor, view, scene: scene.label, at: scene.at, viewport: VIEWS[view], status: 'running', steps: [], screenshots: [], pageErrors: [], consoleErrors: [], failedResources: [], apiFailures: [], actions: [] };
  report.runs.push(row);
  persist();
  pin(scene.at);
  const seedLife = (life, uid) => {
    const now = Date.now(),
      fest = scene.seed(now);
    if (scene.label === 'shad-grill') ((life.ext ??= {})[uid] ??= {}).inv = { ...(life.ext[uid].inv ?? {}), shad: 3 };
    if (fest) {
      life.fishSeason = { fest };
      assert.ok(readLife(life).fishSeason?.fest, 'the festival fixture survives canonical restoration');
    }
  };
  const H = await setup({ browser, base: server.url, actor, view, seedLife });
  const { page, ctx } = H;
  const state = () => readLife(H.world().life);
  const wait = async (fn, arg, ms = 30_000) => assert.notEqual(await H.until(fn, ms, arg), -1, `UI wait: ${fn.toString().slice(0, 160)}`);
  const waitState = async (fn, label) => {
    const end = performance.now() + 20_000;
    while (!fn() && performance.now() < end) await H.sleep(100);
    assert.ok(fn(), label);
  };
  await ctx.addInitScript((clock) => {
    localStorage.setItem('bumtadew-settings-v1', JSON.stringify({ version: 2, quality: 'low', fpsCap: 30, dayNight: false }));
    const at = performance.now();
    Date.now = () => Math.floor(clock + performance.now() - at);
  }, Date.now());
  await page.emulateMedia({ reducedMotion: 'reduce' });
  page.on('console', (m) => {
    if (m.type() === 'error') row.consoleErrors.push(m.text().slice(0, 600));
  });
  page.on('requestfailed', (r) => {
    if (r.url().startsWith(server.url) && r.failure()?.errorText !== 'net::ERR_ABORTED') row.failedResources.push({ url: r.url().replace(server.url, '/'), error: r.failure()?.errorText });
  });
  page.on('request', (r) => {
    if (!r.url().includes('/functions/v1/hohyeon-api')) return;
    try {
      const action = JSON.parse(r.postData() || '{}').command?.action;
      if (action) row.actions.push(action);
    } catch {}
  });
  page.on('response', (r) => {
    if (r.status() >= 400 && r.url().startsWith(server.url)) row.failedResources.push({ url: r.url().replace(server.url, '/'), status: r.status() });
    if (r.status() >= 400 && r.url().includes('/functions/v1/')) row.apiFailures.push({ status: r.status(), path: new URL(r.url()).pathname });
  });
  const shot = async (label) => {
    await page.evaluate(() => document.fonts.ready);
    const file = `${view}-${scene.label}-${label}.png`;
    await page.screenshot({ path: path.join(out, file), timeout: 90_000 });
    const metrics = await page.evaluate(measureInPage);
    row.screenshots.push({ label, file, metrics });
    persist();
    assert.deepEqual(metrics.low, [], `${label}: low contrast ${JSON.stringify(metrics)}`);
    for (const key of ['coveredCount', 'smallCount', 'cutCount']) assert.equal(metrics[key], 0, `${label}: ${key} ${JSON.stringify(metrics)}`);
    assert.equal(await page.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1), false, 'no page horizontal overflow');
  };
  const step = async (label, work) => {
    console.log(`${view} ${scene.label}: ${label}`);
    const at = performance.now();
    try {
      await work();
      row.steps.push({ label, pass: true, ms: Math.round(performance.now() - at) });
    } catch (error) {
      row.steps.push({ label, pass: false, error: error.message });
      throw error;
    } finally {
      persist();
    }
  };
  const closeDialogs = async () => {
    for (let i = 0; i < 6 && (await page.locator('dialog[open]').count()); i++) {
      await page.keyboard.press('Escape');
      await H.sleep(150);
    }
  };
  const toVillage = async () => {
    await closeDialogs();
    // The header can precede the bedroom chunk. Identify the starting scene
    // before deciding whether to walk out, even on a cold browser.
    await wait(() => !!document.querySelector('[data-testid=bedroom-3d], [data-testid=area-3d], [data-testid=village-3d]'), null, 90_000);
    if (await page.getByTestId('bedroom-3d').count()) await page.getByTestId('village-return').click();
    await wait(() => {
      const d = document.querySelector('[data-testid=area-3d]')?.dataset;
      return (d?.area === 'farm' && d.loadState === 'ready') || !!document.querySelector('[data-testid=village-3d]');
    }, null, 180_000);
    await farmToVillage(page);
    await wait(() => document.querySelector('[data-testid=village-3d]')?.dataset.loadState === 'ready', null, 180_000);
    await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
  };
  try {
    await login(H, server.url);
    await wait(() => !!document.querySelector('.l-world-header'), null, 90_000);
    if (scene.label === 'notice')
      await step('friends-notice-with-lux', async () => {
        await closeDialogs();
        await page.locator('.l-world-menu-button').click();
        await page.getByTestId('menu-friends').click();
        const notice = page.getByTestId('fishfest-notice').first();
        await notice.waitFor();
        const text = await notice.innerText();
        assert.match(text, /밤낚시 대회 · 12월 12일\(토\) 21시 · 밤 항구/);
        assert.match(text, /5일 남음/);
        assert.match(text, /럭스/);
        assert.match(text, /마지막 한 방/);
        await shot('friends-notice');
        await closeDialogs();
      });
    if (scene.label === 'night-live')
      await step('village-ranking-in-points', async () => {
        await toVillage();
        const hud = page.getByTestId('fishfest-hud');
        await hud.waitFor();
        const text = await hud.innerText();
        assert.match(text, /밤낚시 대회/);
        assert.ok(text.indexOf('46점') >= 0 && text.indexOf('21점') > text.indexOf('46점'), `ranks in order: ${text}`);
        await page.getByTestId('fishfest-go').waitFor();
        assert.match(await page.getByTestId('fishfest-go').innerText(), /밤 항구로 가기/);
        await shot('village-ranking');
      });
    if (scene.label === 'blossom-live')
      await step('village-ranking-in-cm-and-go', async () => {
        await toVillage();
        const hud = page.getByTestId('fishfest-hud');
        await hud.waitFor();
        const text = await hud.innerText();
        assert.match(text, /벚꽃 산천어 축제/);
        assert.ok(text.indexOf('128cm') >= 0 && text.indexOf('73cm') > text.indexOf('128cm'), `ranks in order: ${text}`);
        await shot('village-ranking');
        await page.getByTestId('fishfest-go').click();
        const to = FISH_STAND.falls;
        await wait(
          (p) => {
            const d = document.querySelector('[data-testid=village-3d]')?.dataset;
            return d?.walking === 'false' && Math.hypot(Number(d.avatarX) - p.x, Number(d.avatarZ) - p.z) < 1.5;
          },
          to,
          150_000,
        );
        await shot('at-the-falls');
      });
    if (scene.label === 'shad-grill')
      await step('results-award-and-grill', async () => {
        await toVillage();
        const hud = page.getByTestId('fishfest-hud');
        await hud.waitFor();
        assert.equal(await hud.getAttribute('data-phase'), 'done');
        const say = page.getByTestId('fishfest-say');
        await say.waitFor();
        assert.match(await say.innerText(), /샹크스/);
        await page.getByTestId('fishfest-grill').waitFor();
        assert.match(await page.getByTestId('fishfest-grill-by').innerText(), /1명이 굽는 중/);
        await shot('results-and-fire');
        await page.getByTestId('fishfest-grill-go').click();
        await waitState(() => state().fishSeason?.fest?.g?.[String(actor)] !== undefined, 'the server put my 전어 on the fire');
        assert.ok(row.actions.some((a) => a.kind === 'festGrill'));
        await wait(() => /2명이 굽는 중/.test(document.querySelector('[data-testid=fishfest-grill-by]')?.textContent ?? ''));
        assert.equal(state().ext[Object.keys(state().actors).find((id) => state().actors[id] === actor)].inv.shad, 2, 'one 전어 used');
        await shot('grilled-together');
      });
    row.pageErrors = [...H.errors];
    row.blockedExternalHosts = [...H.external];
    assert.deepEqual(row.pageErrors, []);
    assert.deepEqual(row.consoleErrors, []);
    assert.deepEqual(row.failedResources, []);
    assert.deepEqual(row.apiFailures, []);
    row.status = 'passed';
  } catch (error) {
    row.status = 'failed';
    row.error = error.stack ?? error.message;
    row.pageErrors = [...H.errors];
    await shot('failure').catch(() => {});
    throw error;
  } finally {
    persist();
    await H.close();
  }
}
try {
  server = await serve(pages);
  browser = await launchBrowser();
  const only = opt('scenes', '');
  for (const view of views) for (const scene of SCENES) if (!only || only.split(',').includes(scene.label)) await run(view, scene);
  report.status = 'passed';
} catch (error) {
  report.status = 'failed';
  report.error = error.stack ?? error.message;
  process.exitCode = 1;
  console.error(error);
} finally {
  report.finishedAt = new Date(realNow()).toISOString();
  persist();
  await browser?.close().catch(() => {});
  await server?.close();
  Date.now = realNow;
}
