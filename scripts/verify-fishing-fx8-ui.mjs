// 낚시 FX8 (장비) UI check. Synthetic friends and a local Pages build only:
// ui-harness routes every API call through the actual cloud engine and blocks
// all other external traffic.
//
//   node --experimental-strip-types scripts/verify-fishing-fx8-ui.mjs --pages <build> --out <dir> [--views fhd,s]
//
// The clock is pinned to 2026-12-08 (Tue) 14:05 KST. The fixture makes me a
// 명인 (1,000점) with the 조합 매듭 장식, a 웜 and two 붕어 in the bag, the
// materials for a 고요 찌 and a rebuilt 대장간; the harbor is still closed, so
// the 등불 잡화점 sells the lures.
// Steps: the pond's fishing board (루어 칸 → 웜; 장비 창: 붕어 표적 미끼,
// 낚싯대 꾸미기) → the 대장간 (고요 찌) → 등불 잡화점's lures (buy a 스피너).
// Every change is checked in the server's state, not only on screen.
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { farmToVillage, launchBrowser, login, serve, setup, VIEWS } from './ui-harness.mjs';
import { measureInPage } from './ui-measure.mjs';
import { readLife } from '../app/lounge-life.ts';
import { FISH_STAND } from '../app/lounge-village-spots.ts';
import { FORGE_FRONT } from '../app/lounge-village-growth.ts';
import { TACKLE_CALM } from '../app/lounge-fish-gear-data.ts';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf('--' + name);
  return i < 0 ? fallback : args[i + 1];
};
const pages = path.resolve(opt('pages', ''));
assert.ok(args.includes('--pages') && fs.existsSync(path.join(pages, 'index.html')), 'Pass --pages with a completed build; this script never builds or deploys.');
const out = path.resolve(opt('out', '.ui-shots/fishing-fx8'));
const views = opt('views', 'fhd,s').split(',');
assert.ok(views.every((v) => VIEWS[v]));
fs.mkdirSync(out, { recursive: true });
const realNow = Date.now,
  started = performance.now(),
  fixtureStart = Date.UTC(2026, 11, 8, 5, 5); // 2026-12-08 (Tue) 14:05 KST
Date.now = () => Math.floor(fixtureStart + performance.now() - started);

const BAG_FISH = 'crucian';
function seedLife(life, uid) {
  const now = Date.now();
  life.fishGuild = { u: { [uid]: { pts: 1_000, rank: 3, d: ['deco-guild-charm'] } } };
  ((life.ext ??= {})[uid] ??= {}).inv = { bait: 3, 'lure-worm': 1, [BAG_FISH]: 2, hardwood: 2, shell: 4, copper: 4 };
  life.growth ??= { u: {} };
  life.growth.r = { ...(life.growth.r ?? {}), forge: { got: 0, mat: {}, by: {}, start: now - 3 * 86_400_000, doneAt: now - 86_400_000 } };
  const back = readLife(life);
  assert.equal(back.fishGuild?.u?.[uid]?.d?.[0], 'deco-guild-charm', 'the guild deco survives canonical restoration');
  assert.equal(back.ext?.[uid]?.inv?.['lure-worm'], 1, 'the lure survives canonical restoration');
  assert.ok(back.growth?.r?.forge?.doneAt, 'the rebuilt 대장간 survives canonical restoration');
}

const report = { status: 'running', mockOnly: true, pages, startedAt: new Date(realNow()).toISOString(), fixtureAt: new Date(fixtureStart).toISOString(), runs: [] };
const persist = () => fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(report, null, 2));
persist();
let browser, server;

async function run(view) {
  const actor = 2; // not the explorer-pass friend: the harbor stays closed, so the 잡화점 sells lures
  const row = { actor, view, viewport: VIEWS[view], status: 'running', steps: [], screenshots: [], pageErrors: [], consoleErrors: [], apiFailures: [], actions: [] };
  report.runs.push(row);
  persist();
  const H = await setup({ browser, base: server.url, actor, view, seedLife });
  const { page, ctx } = H;
  const state = () => readLife(H.world().life);
  const gear = () => state().fishGear?.u?.[H.uid];
  const inv = (id) => state().ext?.[H.uid]?.inv?.[id] ?? 0;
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
  const menu = async (item) => {
    await closeDialogs();
    await page.locator('.l-world-menu-button').click();
    await page.getByTestId(`menu-${item}`).click();
  };
  const walk = async (point) => {
    await page.evaluate((p) => window.dispatchEvent(new CustomEvent('bumtadew:go', { detail: p })), point);
    await wait(
      (p) => {
        const d = document.querySelector('[data-testid=village-3d]')?.dataset;
        return d?.walking === 'false' && Math.hypot(Number(d.avatarX) - p.x, Number(d.avatarZ) - p.z) < 1;
      },
      point,
      180_000,
    );
  };
  try {
    await login(H, server.url);
    await wait(() => !!document.querySelector('.l-world-header'), null, 90_000);
    await wait(() => document.querySelector('[data-testid=bedroom-3d]')?.dataset.loadState === 'ready', null, 180_000);
    await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));

    await step('fishing-board-gear', async () => {
      await page.keyboard.press('Escape');
      await H.sleep(250);
      await page.getByRole('button', { name: /마을로 나가기/ }).click();
      await farmToVillage(page);
      await wait(() => document.querySelector('[data-testid=village-3d]')?.dataset.loadState === 'ready', null, 180_000);
      await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
      await walk(FISH_STAND.pond);
      await wait(() => document.querySelector('[data-testid=village-3d]')?.dataset.fishSpot === 'pond');
      await page.locator('[data-testid=action-button].hv-action').click();
      await page.getByTestId('fishing').waitFor();
      await page.getByTestId('gear-lure').locator('select').selectOption('lure-worm');
      await waitState(() => gear()?.l?.id === 'lure-worm', 'the server put the 웜 in the lure slot');
      assert.equal(inv('lure-worm'), 0, 'the lure left the bag');
      await shot('fishing-gear-slots');
    });

    await step('gear-window', async () => {
      await page.getByTestId('gear-open').click();
      const panel = page.locator('dialog[open] [data-testid=gear-panel]');
      await panel.waitFor();
      await panel.getByTestId('gear-target-make').getByRole('button', { name: '물고기로' }).first().click();
      await waitState(() => gear()?.t?.[BAG_FISH] === 3 && gear()?.arm === BAG_FISH, 'the server made three 표적 미끼 from one fish and armed them');
      assert.equal(inv(BAG_FISH), 1, 'one fish was used');
      await page.getByTestId('gear-target').locator('select').locator(`option[value="${BAG_FISH}"]`).waitFor({ state: 'attached' });
      await panel.getByTestId('deco-deco-guild-charm').click();
      await waitState(() => gear()?.deco === 'deco-guild-charm', 'the server set my 낚싯대 꾸미기');
      await panel.locator('[data-testid=deco-deco-guild-charm][aria-pressed=true]').waitFor();
      await shot('gear-window');
      await panel.getByTestId('gear-deco').scrollIntoViewIfNeeded();
      await shot('gear-window-deco');
      await closeDialogs();
      await page.keyboard.press('Escape');
      await wait(() => !document.querySelector('[data-testid=fishing]'), null, 20_000);
    });

    await step('forge-floats', async () => {
      await walk(FORGE_FRONT);
      await wait(() => document.querySelector('[data-testid=action-button]')?.textContent.includes('대장간'), null, 60_000);
      await page.locator('[data-testid=action-button].hv-action').click();
      const forge = page.locator('dialog[open] [data-testid=gear-forge]');
      await forge.waitFor();
      await forge.scrollIntoViewIfNeeded();
      // A 명인 opens every recipe; the 쌍둥이 찌 still lacks gems.
      assert.equal(await forge.getByTestId('gear-craft-tackle-twin').getByRole('button', { name: '만들기' }).isDisabled(), true);
      await forge.getByTestId(`gear-craft-${TACKLE_CALM}`).getByRole('button', { name: '만들기' }).click();
      await waitState(() => inv(TACKLE_CALM) === 1, 'the server made the 고요 찌');
      assert.equal(inv('copper'), 0, 'the materials were used');
      await forge.getByTestId('gear-craft-tackle-twin').evaluate((el) => el.scrollIntoView({ block: 'end' }));
      await H.sleep(200);
      await shot('forge-floats');
      await closeDialogs();
    });

    await step('lures-at-general-store', async () => {
      await menu('shop');
      await page.getByTestId('guide-general').getByRole('button', { name: '가기', exact: true }).click();
      await wait(() => { const d = document.querySelector('[data-testid=area-3d]')?.dataset; return d?.area === 'market' && d.loadState === 'ready'; }, null, 180_000);
      await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
      if (!(await page.locator('[data-minimap-place=general]').isVisible())) await page.getByTestId('minimap-toggle').click();
      await page.locator('[data-minimap-place=general]').click();
      await wait(() => document.querySelector('[data-testid=area-3d]')?.dataset.walking === 'false' && document.querySelector('[data-testid=action-button]')?.textContent.includes('등불 잡화점 들어가기'), null, 120_000);
      await page.getByTestId('area-3d').focus();
      await page.keyboard.press('KeyE');
      await wait(() => { const d = document.querySelector('[data-testid=interior-3d]')?.dataset; return d?.area === 'general' && d.loadState === 'ready'; }, null, 180_000);
      await page.getByTestId('interior-counter-route').click();
      await wait(() => document.querySelector('[data-testid=interior-3d]')?.dataset.walking === 'false' && document.querySelector('[data-testid=action-button]')?.textContent.includes('잡화점 이용하기'), null, 120_000);
      await page.getByTestId('interior-3d').focus();
      await page.keyboard.press('KeyE');
      const shop = page.locator('dialog[open] [data-testid=lure-shop]');
      await shop.waitFor();
      await shop.evaluate((el) => el.scrollIntoView({ block: 'start' }));
      await H.sleep(200);
      assert.equal(await shop.locator('li[data-open]').count(), 4, 'a 명인 sees all four lures open');
      const before = H.world().ledger?.accounts?.[`wallet-${H.uid}`];
      await shop.getByTestId('lure-buy-lure-spinner').getByRole('button', { name: '사기' }).click();
      await waitState(() => inv('lure-spinner') === 1, 'the server sold one 스피너');
      const after = H.world().ledger?.accounts?.[`wallet-${H.uid}`];
      if (typeof before === 'number') assert.ok(after < before, 'the price left the wallet');
      assert.ok(row.actions.some((a) => a.kind === 'lureBuy' && a.at === 'general'));
      await shot('general-lures');
      await closeDialogs();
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
