// 낚시 대확장 FX2 (낚시조합) UI check. Synthetic friends and a local Pages build
// only: ui-harness routes every API call through the actual cloud engine and
// blocks all other external traffic.
//
//   node --experimental-strip-types scripts/verify-fishing-fx2-ui.mjs --pages <build> --out <dir> [--views fhd,s]
//
// The clock is pinned to 2026-12-08 (Tue) 14:05 KST, outside the 협동 대물
// hours. The fixture makes me a 조합원 (130점) who took today's first request and
// already met it, with 가붕's lessons at step 2/4 and a friend's 수료 line.
// Steps: 돌아온 오늘's request line → the board window (accept the second
// request; the met one cannot be reported away from the board) → the 수첩's
// 조합 page at the pond (업적 · 수첩 완성) → 등불 잡화점's 조합 의뢰 tab (report
// the met request: the server pays and marks it done).
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { farmToVillage, launchBrowser, login, serve, setup, VIEWS } from './ui-harness.mjs';
import { measureInPage } from './ui-measure.mjs';
import { readLife } from '../app/lounge-life.ts';
import { guildBoard } from '../app/lounge-fish-guild.ts';
import { kstDay } from '../app/lounge-economy.ts';
import { FISH_STAND } from '../app/lounge-village-spots.ts';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf('--' + name);
  return i < 0 ? fallback : args[i + 1];
};
const pages = path.resolve(opt('pages', ''));
assert.ok(args.includes('--pages') && fs.existsSync(path.join(pages, 'index.html')), 'Pass --pages with a completed build; this script never builds or deploys.');
const out = path.resolve(opt('out', '.ui-shots/fishing-fx2'));
const views = opt('views', 'fhd,s').split(',');
assert.ok(views.every((v) => VIEWS[v]));
fs.mkdirSync(out, { recursive: true });
const realNow = Date.now,
  started = performance.now(),
  fixtureStart = Date.UTC(2026, 11, 8, 5, 5); // 2026-12-08 (Tue) 14:05 KST
Date.now = () => Math.floor(fixtureStart + performance.now() - started);

let reqIds = [];
function seedLife(life, uid) {
  const now = Date.now(),
    day = kstDay(now);
  const board = guildBoard(readLife(life), now);
  assert.equal(board.q.length, 3, 'three requests today');
  reqIds = board.q.map((r) => r.id);
  life.fishGuild = {
    board: { day: board.day, q: board.q },
    u: { [uid]: { pts: 130, rank: 1, t: ['조합원'], acc: { d: day, at: { [reqIds[0]]: now - 30 * 60_000 } }, met: [reqIds[0]], ment: 2, reqN: 3 } },
    log: [{ a: 0, d: day }],
  };
  ((life.ext ??= {})[uid] ??= {}).inv = { bait: 3 };
  const back = readLife(life).fishGuild;
  assert.ok(back?.u?.[uid]?.met?.length === 1 && back.board?.q.length === 3, 'the fixture survives canonical restoration');
}

const report = { status: 'running', mockOnly: true, pages, startedAt: new Date(realNow()).toISOString(), fixtureAt: new Date(fixtureStart).toISOString(), runs: [] };
const persist = () => fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(report, null, 2));
persist();
let browser, server;

async function run(view) {
  const actor = 3;
  const row = { actor, view, viewport: VIEWS[view], status: 'running', steps: [], screenshots: [], pageErrors: [], consoleErrors: [], apiFailures: [], actions: [] };
  report.runs.push(row);
  persist();
  const H = await setup({ browser, base: server.url, actor, view, seedLife });
  const { page, ctx } = H;
  const state = () => readLife(H.world().life);
  const me = () => state().fishGuild?.u?.[H.uid];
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

    await step('return-board-line', async () => {
      await menu('digest');
      const line = page.getByTestId('return-board-guild');
      await line.waitFor();
      assert.match(await line.innerText(), /오늘의 조합 의뢰/);
      assert.match(await line.innerText(), /보고할 의뢰 1건/);
      await shot('return-board-guild');
    });

    await step('board-window-accept', async () => {
      await page.getByTestId('return-board-guild-open').click();
      const board = page.locator('dialog[open] [data-testid=guild-board]');
      await board.waitFor();
      assert.equal(await board.locator('.fg-req').count(), 3);
      assert.match(await page.locator('dialog[open] [data-testid=guild-rank]').innerText(), /조합원/);
      assert.match(await page.locator('dialog[open] [data-testid=guild-next]').innerText(), /선임/);
      await page.locator('dialog[open] [data-testid=guild-mentor][data-step="2"]').waitFor();
      // The met request cannot be reported away from the board.
      assert.equal(await page.getByTestId(`guild-req-${reqIds[0]}`).getByTestId('guild-claim').isDisabled(), true);
      await page.getByTestId(`guild-req-${reqIds[1]}`).getByTestId('guild-accept').click();
      await waitState(() => Object.hasOwn(me()?.acc?.at ?? {}, reqIds[1]), 'the server took the second request');
      await page.getByTestId(`guild-req-${reqIds[1]}`).getByTestId('guild-req-accepted').waitFor();
      await shot('guild-board-window');
      await closeDialogs();
    });

    await step('journal-guild-page', async () => {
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
      await page.getByTestId('fish-journal-open').click();
      await page.locator('dialog[open] [data-testid=fj-detail]').waitFor();
      await page.keyboard.press('Digit7');
      await page.locator('dialog[open] [data-testid=fj-guild]').waitFor();
      assert.equal(await page.locator('dialog[open] [data-testid=guild-ach] li').count(), 20);
      await page.locator('dialog[open] [data-testid=guild-comp]').waitFor();
      await shot('journal-guild');
      await page.locator('dialog[open] [data-testid=guild-ach]').scrollIntoViewIfNeeded();
      await shot('journal-guild-ach');
      await closeDialogs();
      await page.keyboard.press('Escape');
      await wait(() => !document.querySelector('[data-testid=fishing]'), null, 20_000);
    });

    await step('report-at-general-store', async () => {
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
      await page.getByRole('tab', { name: '조합 의뢰' }).click();
      const board = page.locator('dialog[open] [data-testid=guild-board][data-at=general]');
      await board.waitFor();
      await shot('general-guild-tab');
      const ptsBefore = me().pts;
      await page.getByTestId(`guild-req-${reqIds[0]}`).getByTestId('guild-claim').click();
      await waitState(() => me()?.done?.includes(reqIds[0]), 'the server marked the request done');
      assert.ok(me().pts > ptsBefore, '조합 점수 went up');
      await page.getByTestId(`guild-req-${reqIds[0]}`).getByTestId('guild-req-done').waitFor();
      assert.ok(row.actions.some((a) => a.kind === 'guildClaim' && a.id === reqIds[0]));
      await shot('general-guild-claimed');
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
