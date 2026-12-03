// 낚시 대확장 FX3 (함께 하는 낚시) UI check. Synthetic friends and a local
// Pages build only: ui-harness routes every API call through the actual cloud
// engine and blocks all other external traffic.
//
//   node --experimental-strip-types scripts/verify-fishing-together-ui.mjs --pages <build> --out <dir> [--views fhd,s]
//
// The clock is pinned to a Saturday 21:03 KST, when a 협동 대물 round is open
// at 갯바위. Steps: the notices (돌아온 오늘, 친구 목록) → 길 안내 to the boss
// water → the boss bar over the water → one boss fight (the server's shared
// stamina drops) → 유리병 편지 (read a letter, launch one) → the 수첩's 목격 /
// 표류물 / 함께 낚은 날 pages.
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { farmToVillage, launchBrowser, login, serve, setup, VIEWS } from './ui-harness.mjs';
import { measureInPage } from './ui-measure.mjs';
import { readLife } from '../app/lounge-life.ts';
import { bossOpenAt } from '../app/lounge-fish-together.ts';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf('--' + name);
  return i < 0 ? fallback : args[i + 1];
};
const pages = path.resolve(opt('pages', ''));
assert.ok(args.includes('--pages') && fs.existsSync(path.join(pages, 'index.html')), 'Pass --pages with a completed build; this script never builds or deploys.');
const out = path.resolve(opt('out', '.ui-shots/fishing-together'));
const views = opt('views', 'fhd,s').split(',');
assert.ok(views.every((v) => VIEWS[v]));
fs.mkdirSync(out, { recursive: true });
const realNow = Date.now,
  started = performance.now(),
  fixtureStart = Date.UTC(2026, 10, 14, 12, 3); // 2026-11-14 (Sat) 21:03 KST
Date.now = () => Math.floor(fixtureStart + performance.now() - started);
const round = bossOpenAt(Date.now());
assert.ok(round, 'the fixture clock is inside a boss round');
const MINUTE = 60_000;

function seedLife(life, uid) {
  const now = Date.now(),
    owner = (a) => Object.keys(life.actors).find((id) => life.actors[id] === a);
  life.fishx = {
    boss: [{ key: round.key, fish: round.fish, spot: round.spot, startsAt: round.startsAt, hits: { [owner(0)]: { a: 0, d: 3_200, n: 3 } } }],
    sea: [{ id: 'b-seed1', from: owner(6), a: 6, text: '이 병을 건진 사람, 오늘 밤 갯바위에서 대물 잡자!', at: now - 3 * 86_400_000 }],
    u: { [uid]: { empty: 2, got: [{ id: 'b-seed0', a: 2, text: '연못 메기 할멈 봤어? 수염이 진짜 하얘.', at: now - 2 * 86_400_000, got: now - 3_600_000 }] } },
  };
  (((life.angling ??= {}).u ??= {})[uid] ??= {}).seen = { dolphin: { n: 1, first: now - 86_400_000, last: now - 86_400_000, spot: 'offshore' } };
  ((life.ext ??= {})[uid] ??= {}).inv = { bait: 3 };
  assert.ok(readLife(life).fishx?.boss?.[0]?.hits, 'the fixture survives canonical restoration');
}

const report = { status: 'running', mockOnly: true, pages, startedAt: new Date(realNow()).toISOString(), fixtureAt: new Date(fixtureStart).toISOString(), round, runs: [] };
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
  const fishing = (phases, ms) => wait((list) => list.includes(document.querySelector('[data-testid=fishing]')?.getAttribute('data-phase')), phases, ms);
  const myRound = () => state().fishx?.boss?.find((r) => r.key === round.key);
  try {
    await login(H, server.url);
    await wait(() => !!document.querySelector('.l-world-header'), null, 90_000);
    await wait(() => document.querySelector('[data-testid=bedroom-3d]')?.dataset.loadState === 'ready', null, 180_000);
    await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));

    await step('notices', async () => {
      await menu('digest');
      await page.getByTestId('return-board-boss').waitFor();
      assert.match(await page.getByTestId('return-board-boss').innerText(), /협동 대물 진행 중/);
      await shot('return-board-boss');
      await menu('friends');
      await page.getByTestId('friends-boss').waitFor();
      await closeDialogs();
    });

    await step('guide-to-the-boss-water', async () => {
      // Out through the farm to the village, then the notice's 길 안내 walks to the stand.
      await closeDialogs();
      await page.keyboard.press('Escape');
      await H.sleep(250);
      await page.getByRole('button', { name: /마을로 나가기/ }).click();
      await farmToVillage(page);
      await wait(() => !!document.querySelector('[data-testid=village-3d]'), null, 120_000);
      await menu('digest');
      await page.getByTestId('return-board-boss-guide').click();
      await wait((spot) => document.querySelector('[data-testid=village-3d]')?.dataset.fishSpot === spot, round.spot, 120_000);
    });

    await step('boss-fight', async () => {
      const before = myRound()?.hits?.[H.uid]?.n ?? 0;
      await page.locator('[data-testid=action-button].hv-action').click();
      await page.getByTestId('fishing').waitFor();
      await page.getByTestId('fish-boss-bar').waitFor();
      await shot('boss-bar');
      await fishing(['bite'], 30_000);
      await page.keyboard.press('Space');
      await fishing(['fight', 'result'], 15_000);
      // Hold on now and then (the zone climbs), then let the fight end either way.
      for (let i = 0; i < 60 && (await page.getByTestId('fishing').getAttribute('data-phase')) === 'fight'; i++) {
        await page.keyboard.down('Space');
        await H.sleep(180);
        await page.keyboard.up('Space');
        await H.sleep(220);
      }
      await fishing(['result'], 60_000);
      await page.locator('[data-testid=fish-result][data-boss="1"]').waitFor();
      await waitState(() => (myRound()?.hits?.[H.uid]?.n ?? 0) === before + 1, 'the server counted one boss hit');
      row.bossHit = myRound().hits[H.uid];
      await page.getByTestId('boss-meter').first().waitFor();
      await shot('boss-result');
    });

    await step('bottles', async () => {
      await page.getByTestId('bottle-open-result').click();
      await page.getByTestId('bottle-panel').waitFor();
      assert.match(await page.getByTestId('bottle-letters').innerText(), /연못 메기 할멈/);
      await waitState(() => state().fishx.u[H.uid].got.every((l) => l.read), 'opening the panel reads the letter');
      await page.getByTestId('bottle-text').fill('갯바위 대물 같이 잡아요!');
      await page.getByTestId('bottle-launch').click();
      await waitState(() => state().fishx.sea?.some((b) => b.from === H.uid), 'the bottle is afloat');
      assert.equal(state().fishx.u[H.uid].empty, 1);
      await shot('bottle-panel');
      await page.keyboard.press('Escape');
      await wait(() => !document.querySelector('[data-testid=bottle-panel]'));
    });

    await step('journal-pages', async () => {
      await page.getByTestId('fish-journal-open').click();
      await page.locator('dialog[open] [data-testid=fj-detail]').waitFor();
      await page.keyboard.press('Digit5');
      await page.locator('dialog[open] [data-testid=fj-seen-dolphin][data-known]').waitFor();
      await shot('journal-seen');
      await page.keyboard.press('Digit6');
      await wait(() => document.querySelector('dialog[open] [data-testid=fj-flot]')?.textContent.includes('연못 메기 할멈'));
      await page.keyboard.press('Digit2');
      await page.locator('dialog[open] [data-testid=fj-together]').waitFor();
      await shot('journal-together');
      await closeDialogs();
    });
    assert.deepEqual(row.pageErrors, [], 'no page errors');
    row.status = 'pass';
  } catch (error) {
    row.status = 'fail';
    row.error = error.message;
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
  report.error = error.message;
  process.exitCode = 1;
} finally {
  report.finishedAt = new Date(realNow()).toISOString();
  persist();
  await browser?.close().catch(() => {});
  await server?.close();
  Date.now = realNow;
}
