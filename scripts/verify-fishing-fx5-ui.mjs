// 낚시 FX5 UI check: the 빙어 축제 notice and live ranking, the frozen 호수 with
// its ice holes, cutting a hole with the 얼음 끌 and fishing it, the festival
// tag on the fishing sheet. Synthetic friends and a local Pages build only:
// ui-harness answers every API call with the real cloud engine and blocks all
// other traffic. The clock is pinned to the festival (2026-12-26 21:05 KST).
// node --experimental-strip-types scripts/verify-fishing-fx5-ui.mjs --pages <build> --out <evidence-dir> [--views s,fhd]
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { farmToVillage, launchBrowser, login, serve, setup, VIEWS } from './ui-harness.mjs';
import { measureInPage } from './ui-measure.mjs';
import { readLife } from '../app/lounge-life.ts';
import { ICE_HOLE_BY_ID } from '../app/lounge-fish-ice.ts';
import { ICE_CHISEL } from '../app/lounge-fish-data-ice.ts';
import { kstDay } from '../app/lounge-economy.ts';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf('--' + name);
  return i < 0 ? fallback : args[i + 1];
};
const pages = path.resolve(opt('pages', ''));
assert.ok(args.includes('--pages') && fs.existsSync(path.join(pages, 'index.html')), 'Pass --pages with a completed build; this script never builds or deploys.');
const out = path.resolve(opt('out', '.ui-shots/fishing-fx5'));
const views = opt('views', 's').split(',');
assert.ok(views.every((v) => VIEWS[v]));
fs.mkdirSync(out, { recursive: true });
// 2026-12-26 21:05 KST: game winter, the 빙어 축제 has been running five minutes.
const realNow = Date.now,
  started = performance.now(),
  fixtureStart = Date.parse('2026-12-26T12:05:00Z');
Date.now = () => Math.floor(fixtureStart + performance.now() - started);
const report = { status: 'running', mockOnly: true, pages, fixtureAt: new Date(fixtureStart).toISOString(), runs: [] };
const persist = () => fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(report, null, 2));
persist();

function seedLife(life, uid) {
  const now = Date.now(),
    day = kstDay(now),
    uidOf = (a) => Object.keys(life.actors).find((id) => life.actors[id] === a);
  ((life.ext ??= {})[uid] ??= {}).inv = { ...(life.ext[uid].inv ?? {}), [ICE_CHISEL]: 1 };
  // A friend already cut 호수 구멍 1 and two friends are on the board.
  life.fishSeason = {
    ice: { day, holes: { 'lake-1': 0 } },
    fest: { id: `smelt-${day}`, kind: 'smelt', start: Date.parse('2026-12-26T12:00:00Z'), end: Date.parse('2026-12-26T12:30:00Z'), e: { 0: { n: 4, at: now - 60_000 }, 6: { n: 2, at: now - 30_000 } } },
  };
  assert.ok(uidOf(0) && uidOf(6), 'two synthetic friends');
  assert.ok(readLife(life).fishSeason?.fest, 'the festival fixture survives canonical restoration');
}

let browser, server;
async function run(view) {
  const actor = 3;
  const row = { actor, view, viewport: VIEWS[view], status: 'running', steps: [], screenshots: [], pageErrors: [], consoleErrors: [], failedResources: [], apiFailures: [], actions: [] };
  report.runs.push(row);
  persist();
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
  /**
   * `water`: the fishing sheet's water panel is a painted gradient the meter
   * cannot see, so its own two lines (찌를 지켜봐요 …, unchanged by FX5) read as
   * low contrast there; nothing else may.
   */
  const shot = async (label, { water = false } = {}) => {
    await page.evaluate(() => document.fonts.ready);
    const file = `${view}-actor${actor}-${label}.png`;
    await page.screenshot({ path: path.join(out, file), timeout: 90_000 });
    const metrics = await page.evaluate(measureInPage);
    row.screenshots.push({ label, file, metrics });
    persist();
    const low = water ? metrics.low.filter((l) => l.cls !== 'l-angler-say' && !l.t.startsWith('너무 일찍 채면')) : metrics.low;
    assert.deepEqual(low, [], `${label}: low contrast ${JSON.stringify(metrics)}`);
    for (const key of ['coveredCount', 'smallCount', 'cutCount']) assert.equal(metrics[key], 0, `${label}: ${key} ${JSON.stringify(metrics)}`);
    assert.equal(await page.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1), false, 'no page horizontal overflow');
  };
  const step = async (label, work) => {
    console.log(`${view}: ${label}`);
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
  const walk = async (point) => {
    await page.evaluate((p) => window.dispatchEvent(new CustomEvent('bumtadew:go', { detail: p })), point);
    await wait(
      (p) => {
        const d = document.querySelector('[data-testid=village-3d]')?.dataset;
        return d?.walking === 'false' && Math.hypot(Number(d.avatarX) - p.x, Number(d.avatarZ) - p.z) < 1;
      },
      point,
      120_000,
    );
  };
  try {
    await login(H, server.url);
    await wait(() => !!document.querySelector('.l-world-header'), null, 90_000);
    await step('return-board-and-friends-notice', async () => {
      // 돌아온 오늘 opens on login for a returning friend; the festival line sits on it.
      const board = page.getByTestId('return-board');
      if (await board.count()) {
        await page.getByTestId('fishfest-notice').first().waitFor();
        assert.match(await page.getByTestId('fishfest-notice').first().innerText(), /빙어 축제 진행 중/);
        await shot('return-board-notice');
      }
      await closeDialogs();
      await page.locator('.l-world-menu-button').click();
      await page.getByTestId('menu-friends').click();
      await page.getByTestId('fishfest-notice').first().waitFor();
      assert.match(await page.getByTestId('fishfest-notice').first().innerText(), /빙어 축제 진행 중 · .*1위 /);
      await shot('friends-notice');
      await closeDialogs();
    });
    await step('village-live-ranking', async () => {
      if (await page.getByTestId('bedroom-3d').count()) await page.getByTestId('village-return').click();
      await wait(() => {
        const d = document.querySelector('[data-testid=area-3d]')?.dataset;
        return (d?.area === 'farm' && d.loadState === 'ready') || !!document.querySelector('[data-testid=village-3d]');
      }, null, 180_000);
      await farmToVillage(page);
      await wait(() => document.querySelector('[data-testid=village-3d]')?.dataset.loadState === 'ready', null, 180_000);
      await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
      const hud = page.getByTestId('fishfest-hud');
      await hud.waitFor();
      const text = await hud.innerText();
      assert.match(text, /빙어 축제/);
      assert.ok(text.indexOf('4마리') >= 0 && text.indexOf('2마리') > text.indexOf('4마리'), `ranks in order: ${text}`);
    });
    await step('frozen-lake-cut-a-hole', async () => {
      const hole = ICE_HOLE_BY_ID['lake-2'];
      await walk(hole.stand);
      await wait(() => document.querySelector('[data-testid=village-3d]')?.dataset.spot === 'iceDrill');
      await shot('ice-hole-to-cut');
      await page.getByTestId('village-3d').focus();
      await page.keyboard.press('KeyE');
      await waitState(() => state().fishSeason?.ice?.holes?.['lake-2'] === actor, 'the server cut the hole I stand by');
      await wait(() => document.querySelector('[data-testid=village-3d]')?.dataset.fishSpot === 'ice');
      assert.ok(row.actions.some((a) => a.kind === 'iceDrill'));
    });
    await step('fish-the-hole-with-festival-tag', async () => {
      await page.getByTestId('village-3d').focus();
      await page.keyboard.press('KeyE');
      const sheet = page.locator('[data-testid=fishing][data-spot=ice]');
      await sheet.waitFor();
      await page.getByTestId('fish-fest-tag').waitFor();
      assert.ok(row.actions.some((a) => a.kind === 'anglerCast' && a.spot === 'ice'), 'cast at the ice hole');
      await shot('ice-fishing-sheet', { water: true });
      await page.keyboard.press('Escape');
      await wait(() => !document.querySelector('[data-testid=fishing]'), null, 20_000);
      await shot('village-ice-and-ranking');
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
  for (const view of views) await run(view);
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
