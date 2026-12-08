// 낚시 FX7 (새 물 ②) UI check. Synthetic friends and a local Pages build only:
// ui-harness routes every API call through the actual cloud engine and blocks
// all other external traffic.
//
//   node --experimental-strip-types scripts/verify-fishing-fx7-ui.mjs --pages <build> --out <dir> [--views fhd,s]
//
// The clock is pinned to 2026-12-10 (Thu) 14:05 KST: the day after a storm
// (rain, no storm: the ferry sails), so 표류물 lie on the harbor quay. The
// fixture opens the harbor, finishes the 여섯섬 항로 research (V7) and gives
// me a 4단계 낚싯대 and the fare; 산길·승강기 (V2·V3) are done and I have
// been down to 13층 with 광업 Lv9 (the lift stops at my deepest floor).
// Steps: 항구 → walk to a drift and pick it up (server: drift.got, 수첩 flot)
// → the pier's 출항 안내판 → 여섯섬 배 타기 (server: isle trip, fare paid) →
// on the deck: the HUD, a rail casts at 여섯섬 바다 (the fishing board opens on
// 'tropic') → 수첩 새 물 page → 항구로 돌아가기 (back on the pier) → 항구 포탈
// → 뒷산 → 광산 승강기 13층 (server: mine.at) → the 지하호수 reach → its board.
// Every change is checked in the server's state, not only on screen.
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { launchBrowser, login, serve, setup, VIEWS } from './ui-harness.mjs';
import { measureInPage } from './ui-measure.mjs';
import { readLife } from '../app/lounge-life.ts';
import { HARBOR_VOYAGE } from '../app/lounge-harbor-layout.ts';
import { DECK_RAILS } from '../app/lounge-voyage-data.ts';
import { DRIFT_POINTS } from '../app/lounge-fish-data-drift.ts';
import { ISLE_FARE } from '../app/lounge-fish-waters.ts';
import { CAVE_LAKE, CAVE_LAKE_FLOORS } from '../app/lounge-fish-data-cave.ts';
import { HILL_CAVE } from '../app/lounge-areas.ts';
import { portalAt } from '../app/lounge-portals.ts';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf('--' + name);
  return i < 0 ? fallback : args[i + 1];
};
const pages = path.resolve(opt('pages', ''));
assert.ok(args.includes('--pages') && fs.existsSync(path.join(pages, 'index.html')), 'Pass --pages with a completed build; this script never builds or deploys.');
const out = path.resolve(opt('out', '.ui-shots/fishing-fx7'));
const views = opt('views', 'fhd,s').split(',');
assert.ok(views.every((v) => VIEWS[v]));
fs.mkdirSync(out, { recursive: true });
const realNow = Date.now,
  started = performance.now(),
  fixtureStart = Date.UTC(2026, 11, 10, 5, 5); // 2026-12-10 (Thu) 14:05 KST, the day after a storm
Date.now = () => Math.floor(fixtureStart + performance.now() - started);

const DRIFT = DRIFT_POINTS.find((p) => p.id === 'me');
function seedLife(life, uid) {
  const now = Date.now();
  life.flags = [...new Set([...(life.flags ?? []), 'district-harbor', 'ferry', 'trail', 'lift'])];
  life.growth ??= { u: {} };
  const done = { got: 0, mat: {}, by: {}, start: now - 3 * 86_400_000, doneAt: now - 86_400_000 };
  life.growth.r = { ...life.growth.r, ferry: done, trail: done, lift: done };
  const g = (life.growth.u ??= {})[uid] ?? {};
  // 광업 Lv9 (the lift stops at my deepest floor) and 13층 reached: the 지하호수 floor.
  life.growth.u[uid] = { ...g, tools: { ...(g.tools ?? {}), rod: 4, pickaxe: 3 }, xp: { ...(g.xp ?? {}), mine: 3_200 }, mine: { at: 0, deep: CAVE_LAKE_FLOORS[0] } };
  const back = readLife(life);
  assert.equal(back.growth?.u?.[uid]?.mine?.deep, CAVE_LAKE_FLOORS[0], 'the mine depth survives canonical restoration');
  assert.ok(back.growth?.r?.ferry?.doneAt, 'the finished 여섯섬 항로 survives canonical restoration');
  assert.equal(back.growth?.u?.[uid]?.tools?.rod, 4, 'the 4단계 rod survives canonical restoration');
}

const report = { status: 'running', mockOnly: true, pages, startedAt: new Date(realNow()).toISOString(), fixtureAt: new Date(fixtureStart).toISOString(), runs: [] };
const persist = () => fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(report, null, 2));
persist();
let browser, server;

async function run(view) {
  const actor = 2;
  const row = { actor, view, viewport: VIEWS[view], status: 'running', steps: [], screenshots: [], pageErrors: [], consoleErrors: [], apiFailures: [], actions: [] };
  report.runs.push(row);
  persist();
  const H = await setup({ browser, base: server.url, actor, view, seedLife });
  const { page, ctx } = H;
  const state = () => readLife(H.world().life);
  const waters = () => state().fishWaters?.u?.[H.uid];
  const wallet = () => H.world().ledger?.accounts?.[`wallet-${H.uid}`];
  const wait = async (fn, arg, ms = 30_000) => assert.notEqual(await H.until(fn, ms, arg), -1, `UI wait: ${fn.toString().slice(0, 160)}`);
  const waitState = async (fn, label, ms = 20_000) => {
    const end = performance.now() + ms;
    while (!fn() && performance.now() < end) await H.sleep(100);
    assert.ok(fn(), label);
  };
  await ctx.addInitScript((clock) => {
    localStorage.setItem('bumtadew-settings-v1', JSON.stringify({ version: 2, quality: 'low', fpsCap: 30, dayNight: false }));
    const at = performance.now();
    Date.now = () => Math.floor(clock + performance.now() - at);
  }, Date.now());
  await page.emulateMedia({ reducedMotion: 'reduce' });
  page.on('pageerror', (e) => row.pageErrors.push(e.message.slice(0, 600)));
  page.on('console', (m) => {
    if (m.type() === 'error') row.consoleErrors.push(m.text().slice(0, 600));
  });
  page.on('request', (r) => {
    if (!r.url().includes('/functions/v1/hohyeon-api')) return;
    try {
      const action = JSON.parse(r.postData() || '{}').command?.action;
      if (action && action.kind !== 'move') row.actions.push(action);
    } catch {}
  });
  page.on('response', (r) => {
    if (r.status() >= 400 && r.url().includes('/functions/v1/')) {
      const item = { status: r.status(), path: new URL(r.url()).pathname };
      row.apiFailures.push(item);
      r.json().then((b) => { item.error = b.error; }).catch(() => {});
    }
  });
  const shot = async (label) => {
    await page.evaluate(() => document.fonts.ready);
    const file = `${view}-${label}.png`;
    await page.screenshot({ path: path.join(out, file), timeout: 90_000 });
    const metrics = await page.evaluate(measureInPage);
    row.screenshots.push({ label, file, metrics });
    persist();
    for (const key of ['coveredCount', 'cutCount']) assert.equal(metrics[key], 0, `${label}: ${key} ${JSON.stringify(metrics)}`);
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
  const areaIs = (a) => wait((x) => { const d = document.querySelector('[data-testid=area-3d]')?.dataset; return d?.area === x && d.loadState === 'ready'; }, a, 600_000);
  const walk = async (point) => {
    await page.evaluate(() => document.querySelector('[data-testid=area-3d]')?.focus({ preventScroll: true }));
    await page.evaluate((p) => window.dispatchEvent(new CustomEvent('bumtadew:go', { detail: p })), point);
    await wait(
      (p) => {
        const d = document.querySelector('[data-testid=area-3d]')?.dataset;
        return d?.walking === 'false' && Math.hypot(Number(d.avatarX) - p.x, Number(d.avatarZ) - p.z) < 1;
      },
      point,
      300_000,
    );
  };
  const pressE = async () => {
    await page.evaluate(() => document.querySelector('[data-testid=area-3d]')?.focus({ preventScroll: true }));
    await page.keyboard.press('KeyE');
  };
  try {
    await login(H, server.url);
    const loaded = (sels) => sels.some((s) => document.querySelector(s)?.getAttribute('data-load-state') === 'ready');
    await wait(loaded, ['[data-testid=bedroom-3d]', '[data-testid=village-3d]', '[data-testid=area-3d]'], 900_000);
    await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));

    await step('harbor-drift', async () => {
      if (!(await page.evaluate(() => !!document.querySelector('[data-testid=area-3d]')))) {
        await H.sleep(1_500);
        await page.evaluate(() => document.querySelector('[data-testid=bedroom-3d], [data-testid=village-3d]')?.focus({ preventScroll: true }));
        await page.keyboard.press('Escape');
        await page.getByRole('button', { name: /마을로 나가기/ }).first().click();
        await wait(loaded, ['[data-testid=area-3d]'], 600_000);
        await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
      }
      await page.locator('.l-world-menu-button').click();
      await page.getByRole('button', { name: /가게 안내/ }).first().click();
      await page.locator('li', { hasText: '항구' }).getByRole('button', { name: '가기' }).first().click();
      await areaIs('harbor');
      await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
      await walk({ x: DRIFT.x - 0.6, z: DRIFT.z - 0.4 });
      await wait(() => [...document.querySelectorAll('[data-testid=action-button]')].some((e) => e.textContent.includes('표류물 줍기')), null, 30_000);
      await shot('harbor-drift');
      await pressE();
      await waitState(() => waters()?.drift?.got?.includes(DRIFT.id), 'the server picked the drift I stood by');
      const flot = state().angling?.u?.[H.uid]?.flot ?? {};
      assert.ok(Object.keys(flot).length >= 1, 'the 수첩 counts the 표류물');
      assert.ok(row.actions.some((a) => a.kind === 'driftPick' && a.point === undefined), 'the client never names the point');
    });

    await step('ferry-board', async () => {
      await walk(HARBOR_VOYAGE.stand);
      await pressE();
      const card = page.locator('dialog[open] [data-testid=isle-card]');
      await card.waitFor();
      await card.scrollIntoViewIfNeeded();
      assert.equal(await card.getByTestId('isle-why').count(), 0, 'nothing stops the ferry');
      await shot('ferry-card');
      const before = wallet();
      await card.getByTestId('isle-sail').click();
      await waitState(() => !!waters()?.isle, 'the server put me on the ferry');
      if (typeof before === 'number') assert.equal(wallet(), before - ISLE_FARE, 'the fare left the wallet');
      await areaIs('offshore');
      await page.getByTestId('isle-hud').waitFor();
    });

    await step('reef-fishing', async () => {
      const rail = DECK_RAILS[1];
      await walk({ x: rail.x - 0.4, z: rail.z });
      await wait(() => document.querySelector('[data-testid=action-button]')?.textContent.includes('여섯섬 바다'), null, 30_000);
      await shot('ferry-deck');
      await pressE();
      await page.getByTestId('fishing').waitFor();
      await shot('reef-board');
      await page.getByTestId('fish-journal-open').click();
      await page.locator('dialog[open] [data-testid=fj-detail]').waitFor();
      await page.keyboard.press('Digit9');
      const book = page.locator('dialog[open] [data-testid=fj-waters]');
      await book.waitFor();
      assert.equal(await book.locator('.l-waters-fish li').count(), 31, '22 reef + 9 cave rows');
      assert.match(await book.innerText(), /지금 배에 타 있어요/);
      await shot('journal-waters');
      await closeDialogs();
      await page.keyboard.press('Escape');
      await wait(() => !document.querySelector('[data-testid=fishing]'), null, 20_000);
    });

    await step('ferry-back', async () => {
      await page.getByTestId('isle-leave').click();
      await waitState(() => waters()?.isle?.left !== undefined, 'the server ended my trip');
      await areaIs('harbor');
    });

    await step('cave-lake', async () => {
      // 항구 포탈 → 뒷산 → 곰 동굴 광산 → 승강기 (광업 Lv9: my deepest floor) → the 지하호수.
      await walk(portalAt('harbor').point);
      await wait(() => [...document.querySelectorAll('[data-testid=action-button]')].some((e) => e.textContent.includes('포탈')));
      await pressE();
      await page.getByTestId('portal-to-hill').click();
      await areaIs('hill');
      await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
      await walk({ x: HILL_CAVE.x, z: HILL_CAVE.z + 2.6 });
      await wait(() => [...document.querySelectorAll('[data-testid=action-button]')].some((e) => e.textContent.includes('광산 들어가기')));
      await pressE();
      await page.getByTestId('mine-lift').getByRole('button', { name: new RegExp(`^${CAVE_LAKE_FLOORS[0]}층`) }).click();
      await waitState(() => state().growth?.u?.[H.uid]?.mine?.at === CAVE_LAKE_FLOORS[0], 'the server took me to the lake floor');
      await areaIs('mine');
      await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
      await walk(CAVE_LAKE.stand);
      await wait(() => [...document.querySelectorAll('[data-testid=action-button]')].some((e) => e.textContent.includes('지하호수')), null, 30_000);
      await shot('cave-lake');
      await pressE();
      await page.getByTestId('fishing').waitFor();
      await shot('cave-board');
      await page.keyboard.press('Escape');
      await wait(() => !document.querySelector('[data-testid=fishing]'), null, 20_000);
    });
    row.pageErrors.push(...H.errors);
    assert.deepEqual(row.pageErrors, [], 'no page errors');
    assert.deepEqual(row.consoleErrors, [], 'no console errors');
    assert.deepEqual(row.apiFailures, [], 'no API failures');
    row.status = 'pass';
  } catch (error) {
    row.status = 'fail';
    row.error = error.stack ?? error.message;
    await page.screenshot({ path: path.join(out, `${view}-failure.png`) }).catch(() => {});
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
  report.status = 'pass';
} catch (error) {
  report.status = 'fail';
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
