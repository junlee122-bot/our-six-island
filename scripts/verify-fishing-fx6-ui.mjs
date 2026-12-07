// 낚시 FX6 UI check: 전설 사냥. The 수첩's 전설 page (소문 / 흔적 / 결전 / 완료
// rows, clue and bait lines, locked tiers), a cast that turns out to be a
// legend's 흔적 (the note under the result) and a 결전 hook (the reel's 2단계
// banner). Synthetic friends and a local Pages build only: ui-harness answers
// every API call with the real cloud engine and blocks all other traffic. The
// clock is pinned (2026-12-08 14:05 KST). The hidden server cast is set by
// hand (the bite itself is random): what it holds is what fx6Cast would pick.
// node --experimental-strip-types scripts/verify-fishing-fx6-ui.mjs --pages <build> --out <evidence-dir> [--views s,fhd]
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { farmToVillage, launchBrowser, login, serve, setup, VIEWS } from './ui-harness.mjs';
import { measureInPage } from './ui-measure.mjs';
import { readLife } from '../app/lounge-life.ts';
import { FISH_STAND } from '../app/lounge-village-spots.ts';
import { GUILD_RANK_PTS } from '../app/lounge-fish-guild-data.ts';
import { LEGEND_STORIES, LEGEND_STORY_BY_FISH } from '../app/lounge-fish-legend-data.ts';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf('--' + name);
  return i < 0 ? fallback : args[i + 1];
};
const pages = path.resolve(opt('pages', ''));
assert.ok(args.includes('--pages') && fs.existsSync(path.join(pages, 'index.html')), 'Pass --pages with a completed build; this script never builds or deploys.');
const out = path.resolve(opt('out', '.ui-shots/fishing-fx6'));
const views = opt('views', 's').split(',');
assert.ok(views.every((v) => VIEWS[v]));
fs.mkdirSync(out, { recursive: true });
const realNow = Date.now,
  started = performance.now(),
  fixtureStart = Date.UTC(2026, 11, 8, 5, 5); // 2026-12-08 (Tue) 14:05 KST
Date.now = () => Math.floor(fixtureStart + performance.now() - started);
const report = { status: 'running', mockOnly: true, pages, fixtureAt: new Date(fixtureStart).toISOString(), runs: [] };
const persist = () => fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(report, null, 2));
persist();

// 선임 (rumor tier 1): 황금 잉어 heard (흔적 next), 달빛 갈치 in its 결전, 호수의 주인 caught before FX6.
function seedLife(life, uid) {
  const now = Date.now();
  (life.fishGuild ??= {}).u = { ...life.fishGuild.u, [uid]: { pts: GUILD_RANK_PTS[2], rank: 2 } };
  life.fishLegend = { u: { [uid]: { goldcarp: { r: now - 3_600_000, n: 'haku' }, moonhairtail: { r: now - 7_200_000, n: 'thresh', t: now - 3_000_000 } } } };
  const a = ((life.angling ??= {}).u ??= {});
  a[uid] = { ...a[uid], legends: ['lakelord'] };
  const back = readLife(life);
  assert.equal(back.fishLegend?.u?.[uid]?.moonhairtail?.t, now - 3_000_000, 'the fixture survives canonical restoration');
  assert.deepEqual(back.angling?.u?.[uid]?.legends, ['lakelord']);
}

let browser, server;
async function run(view) {
  const actor = 3;
  const row = { actor, view, viewport: VIEWS[view], status: 'running', steps: [], screenshots: [], pageErrors: [], consoleErrors: [], failedResources: [], apiFailures: [], actions: [] };
  report.runs.push(row);
  persist();
  const H = await setup({ browser, base: server.url, actor, view, seedLife });
  const { page, ctx } = H;
  const me = () => readLife(H.world().life);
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
   * `water`: the sheet's painted water panel hides its own two lines from the meter (see FX5).
   * `fight`: the journal button is disabled while a fish is on (its faded "J" key, older than FX6).
   */
  const shot = async (label, { water = false, fight = false } = {}) => {
    await page.evaluate(() => document.fonts.ready);
    const file = `${view}-actor${actor}-${label}.png`;
    await page.screenshot({ path: path.join(out, file), timeout: 90_000 });
    const metrics = await page.evaluate(measureInPage);
    row.screenshots.push({ label, file, metrics });
    persist();
    const low = (water ? metrics.low.filter((l) => l.cls !== 'l-angler-say' && !l.t.startsWith('너무 일찍 채면')) : metrics.low).filter((l) => !(fight && l.cls === 'kbd' && l.t === 'J'));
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
      180_000,
    );
  };
  const phase = () => page.getByTestId('fishing').getAttribute('data-phase');
  /** Waits for the float to sit, then makes the hidden server cast `fish` biting now (optionally a 흔적) and hooks it. */
  const hookAs = async (fish, sign) => {
    await wait(() => ['wait', 'bite'].includes(document.querySelector('[data-testid=fishing]')?.dataset.phase), null, 30_000);
    const c = H.world().life.angling?.u?.[H.uid]?.cast;
    assert.ok(c, 'the server holds the cast');
    const now = Date.now();
    Object.assign(c, { fish, cm: 120, biteAt: now - 200, windowMs: 60_000, expiresAt: now + 120_000 });
    if (sign) c.sign = true;
    else delete c.sign;
    await page.keyboard.press('Space');
  };
  try {
    await login(H, server.url);
    await wait(() => !!document.querySelector('.l-world-header'), null, 90_000);
    await wait(() => document.querySelector('[data-testid=bedroom-3d]')?.dataset.loadState === 'ready', null, 180_000);
    await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
    await closeDialogs();

    await step('to-the-pond', async () => {
      // Esc opens the room menu with its way out.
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
    });

    await step('journal-legend-page', async () => {
      await page.getByTestId('fish-journal-open').click();
      await page.locator('dialog[open] [data-testid=fj-detail]').waitFor();
      await page.keyboard.press('Digit8');
      const book = page.locator('dialog[open] [data-testid=fj-legend]');
      await book.waitFor();
      assert.equal(await book.locator('.fl-row').count(), LEGEND_STORIES.length);
      const rowOf = (fish) => book.getByTestId(`legend-${fish}`);
      assert.equal(await rowOf('goldcarp').getAttribute('data-stage'), 'trace');
      assert.match(await rowOf('goldcarp').innerText(), new RegExp(LEGEND_STORY_BY_FISH.goldcarp.clue.slice(0, 8)));
      assert.match(await rowOf('goldcarp').innerText(), /하쿠|에게 들음/);
      assert.equal(await rowOf('moonhairtail').getAttribute('data-stage'), 'duel');
      assert.match(await rowOf('moonhairtail').getByTestId('legend-sign').innerText(), /맞는 미끼/);
      assert.equal(await rowOf('lakelord').getAttribute('data-stage'), 'done');
      assert.equal(await rowOf('icekingsalmon').getAttribute('data-locked'), 'true', '명인 tier is locked for a 선임');
      assert.match(await rowOf('icekingsalmon').innerText(), /명인/);
      await shot('journal-legend');
      await rowOf('lakelord').scrollIntoViewIfNeeded();
      await shot('journal-legend-done');
      await closeDialogs();
      await page.getByTestId('fishing').waitFor();
    });

    await step('trace-bite-note', async () => {
      await hookAs('goldcarp', true);
      await wait(() => document.querySelector('[data-testid=fishing]')?.dataset.phase === 'result', null, 20_000);
      await page.getByTestId('legend-sign-note').waitFor();
      assert.match(await page.getByTestId('legend-sign-note').innerText(), /특별한 입질/);
      await waitState(() => me().fishLegend?.u?.[H.uid]?.goldcarp?.t !== undefined, 'the server filled the 흔적');
      assert.ok(row.actions.some((a) => a.kind === 'anglerHook'), 'hooked from the page');
      await shot('trace-note', { water: true });
    });

    await step('duel-reel-phase-banner', async () => {
      await page.getByTestId('fish-again').click();
      await hookAs('moonhairtail', false);
      await wait(() => document.querySelector('[data-testid=fishing]')?.dataset.phase === 'fight', null, 20_000);
      assert.equal(await phase(), 'fight');
      const fight = H.world().life.angling?.u?.[H.uid]?.fight;
      assert.ok(fight?.setup?.phase2, 'the 결전 setup carries the turn');
      const reel = page.getByTestId('fish-reel');
      assert.equal(await reel.getAttribute('data-duel'), 'true');
      assert.match(await page.getByTestId('reel-duel').innerText(), /전설 결전 · 1단계/);
      assert.equal(typeof me().fishLegend?.u?.[H.uid]?.moonhairtail?.d, 'number', "today's try is used");
      await shot('duel-reel', { water: true, fight: true });
      await page.keyboard.press('Escape');
      await wait(() => !document.querySelector('[data-testid=fishing]'), null, 20_000);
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
