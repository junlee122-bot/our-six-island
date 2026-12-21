// 낚시 FX4 UI check (보여 주는 수집): fish swim in my room's aquarium, putting a
// fish in from the bag and taking it out (server-judged), the 어탁 hung on my
// wall (its card), a friend's aquarium on a visit (list only), and the museum
// 수족관관 (big tank, region and season completion). Synthetic friends and a
// local Pages build only: ui-harness answers every API call with the real cloud
// engine and blocks all other traffic. The clock is pinned (2026-12-07 15:00 KST).
// node --experimental-strip-types scripts/verify-fishing-fx4-ui.mjs --pages <build> --out <evidence-dir> [--views s,fhd]
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { launchBrowser, login, serve, setup, VIEWS } from './ui-harness.mjs';
import { measureInPage } from './ui-measure.mjs';
import { freshLounge } from '../app/lounge-look.ts';
import { ensureLifeMember, readLife } from '../app/lounge-life.ts';
import { DEFAULT_BED } from '../app/lounge-bedroom-data.ts';
import { AQUA_LARGE, AQUA_MID, AQUA_SMALL, GYOTAKU } from '../app/lounge-fish-aqua-data.ts';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf('--' + name);
  return i < 0 ? fallback : args[i + 1];
};
const pages = path.resolve(opt('pages', ''));
assert.ok(args.includes('--pages') && fs.existsSync(path.join(pages, 'index.html')), 'Pass --pages with a completed build; this script never builds or deploys.');
const out = path.resolve(opt('out', '.ui-shots/fishing-fx4'));
const views = opt('views', 's').split(',');
assert.ok(views.every((v) => VIEWS[v]));
fs.mkdirSync(out, { recursive: true });
const realNow = Date.now,
  started = performance.now(),
  fixtureStart = Date.parse('2026-12-07T06:00:00Z');
Date.now = () => Math.floor(fixtureStart + performance.now() - started);
const report = { status: 'running', mockOnly: true, pages, fixtureAt: new Date(fixtureStart).toISOString(), runs: [] };
const persist = () => fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(report, null, 2));
persist();

const FRIEND = 1;
const FRIEND_UID = '11111111-2222-4333-8444-' + String(FRIEND).padStart(12, '9');
const item = (id, ref, x, z, extra = {}) => ({ id, kind: 'prop', ref, x, z, rotY: 0, scale: 1, ...extra });
const room = (items) => ({ version: 4, theme: 'friends', items: [{ ...DEFAULT_BED }, ...items] });
const mySave = (actor) => ({
  ...freshLounge(actor),
  bedroom: room([item('aq-large', AQUA_LARGE, -1.2, -3.3), item('aq-small', AQUA_SMALL, 1.4, -3.4), item('taku-1', GYOTAKU, 1.8, -4, { wall: 'back', y: 2 })]),
});
const friendSave = { ...freshLounge(FRIEND), bedroom: room([item('aq-mid', AQUA_MID, -1, -3.4)]) };

function seedLife(life, uid, actor) {
  const now = Date.now();
  Object.assign(life, ensureLifeMember(life, FRIEND_UID, FRIEND));
  const ext = (life.ext ??= {});
  ext[uid] = { ...(ext[uid] ?? {}), furn: { ...(ext[uid]?.furn ?? {}), [AQUA_LARGE]: 1, [AQUA_SMALL]: 1, [GYOTAKU]: 1 }, inv: { ...(ext[uid]?.inv ?? {}), crucian: 3, goldfish: 1 } };
  ext[FRIEND_UID] = { ...(ext[FRIEND_UID] ?? {}), furn: { [AQUA_MID]: 1 } };
  life.aqua = {
    u: {
      [uid]: {
        a: actor,
        tank: [
          { id: 't-k1', f: 'koi', cm: 62, q: 2, at: now - 86_400_000, in: now - 3_600_000 },
          { id: 't-k2', f: 'mackerel', cm: 38, q: 0, at: now - 2 * 86_400_000, in: now - 3_600_000 },
        ],
        fresh: [{ f: 'crucian', cm: 27, q: 0, at: now - 600_000 }],
        taku: [{ k: 't', f: 'carp', cm: 66, at: now - 86_400_000, a: actor, why: 'record' }],
      },
      [FRIEND_UID]: { a: FRIEND, tank: [{ id: 't-f1', f: 'goldfish', cm: 14, q: 1, at: now - 86_400_000, in: now - 600_000 }] },
    },
  };
  // The village museum: a few fish already donated (the 수족관관 shows them).
  life.museum = { ...(life.museum ?? {}), crucian: { actor: 0, at: now - 86_400_000 }, mackerel: { actor: 6, at: now - 86_400_000 }, capelin: { actor: actor, at: now - 3_600_000 } };
  const back = readLife(life);
  assert.equal(back.aqua?.u?.[uid]?.tank?.length, 2, 'the tank fixture survives canonical restoration');
  assert.ok(back.museum?.capelin, 'museum fixture');
}

let browser, server;
async function run(view) {
  const actor = 3;
  const row = { actor, view, viewport: VIEWS[view], status: 'running', steps: [], screenshots: [], pageErrors: [], consoleErrors: [], failedResources: [], apiFailures: [], actions: [] };
  report.runs.push(row);
  persist();
  const H = await setup({ browser, base: server.url, actor, view, seedSave: mySave(actor), friendSaves: { [FRIEND]: friendSave }, seedLife: (life, uid) => seedLife(life, uid, actor) });
  const { page, ctx } = H;
  const mine = () => readLife(H.world().life).aqua?.u?.[H.uid];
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
  /** `water`: the swimming tank is a painted gradient the contrast meter cannot read through. */
  const shot = async (label) => {
    await page.evaluate(() => document.fonts.ready);
    const file = `${view}-actor${actor}-${label}.png`;
    await page.screenshot({ path: path.join(out, file), timeout: 90_000 });
    const metrics = await page.evaluate(measureInPage);
    row.screenshots.push({ label, file, metrics });
    persist();
    assert.deepEqual(metrics.low, [], `${label}: low contrast ${JSON.stringify(metrics.low)}`);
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
  const roomReady = async () => {
    await wait(() => document.querySelector('[data-testid=bedroom-3d]')?.dataset.loadState === 'ready', null, 180_000);
    await wait(() => !document.querySelector('[data-testid=scene-fade].is-active'));
  };
  /** The swim layer of a window: fish count, every fish animating unless paused. */
  const swimState = (sel) =>
    page.evaluate((s) => {
      const el = document.querySelector(s);
      if (!el) return null;
      const fish = [...el.querySelectorAll('.aq-fish')];
      return {
        count: fish.length,
        paused: el.hasAttribute('data-paused'),
        running: fish.filter((f) => getComputedStyle(f.querySelector('.aq-fish-mover')).animationPlayState === 'running').length,
        lefts: fish.map((f) => f.querySelector('.aq-fish-mover').getBoundingClientRect().left),
        visible: getComputedStyle(el.closest('.aq-room-window') ?? el).visibility !== 'hidden',
      };
    }, sel);
  try {
    await login(H, server.url);
    await wait(() => !!document.querySelector('.l-world-header'), null, 90_000);
    await closeDialogs();
    await step('room-aquarium-swims', async () => {
      // A returning friend wakes up in their own room.
      await page.getByTestId('bedroom-3d').waitFor({ state: 'attached', timeout: 90_000 });
      await roomReady();
      // Large tank first (12 slots): both fish swim there; the small bowl is empty.
      await wait(() => [...document.querySelectorAll('[data-testid=aqua-room-window]')].filter((w) => w.style.visibility !== 'hidden').length === 2, null, 60_000);
      const first = await swimState('[data-testid=aqua-room-window] [data-testid=aqua-swim]');
      assert.equal(first.count, 2, 'two fish in the large tank');
      assert.equal(first.paused, false);
      assert.equal(first.running, 2, 'fish animate');
      await H.sleep(1200);
      const later = await swimState('[data-testid=aqua-room-window] [data-testid=aqua-swim]');
      assert.ok(later.lefts.some((x, i) => Math.abs(x - first.lefts[i]) > 0.5), `fish moved ${JSON.stringify([first.lefts, later.lefts])}`);
      await shot('room-aquarium');
    });
    await step('swim-pauses-when-hidden', async () => {
      await page.evaluate(() => {
        Object.defineProperty(document, 'hidden', { configurable: true, get: () => true });
        document.dispatchEvent(new Event('visibilitychange'));
      });
      await wait(() => !!document.querySelector('[data-testid=aqua-room-window] [data-testid=aqua-swim][data-paused]'));
      const s = await swimState('[data-testid=aqua-room-window] [data-testid=aqua-swim]');
      assert.equal(s.running, 0, 'no fish animates while the tab is hidden');
      await page.evaluate(() => {
        delete document.hidden;
        document.dispatchEvent(new Event('visibilitychange'));
      });
      await wait(() => !document.querySelector('[data-testid=aqua-room-window] [data-testid=aqua-swim][data-paused]'));
    });
    await step('put-and-take', async () => {
      await page.getByTestId('aqua-room-window').first().click();
      await page.getByTestId('aqua-panel').waitFor();
      assert.match(await page.getByTestId('aqua-cap').innerText(), /2\/15칸/);
      const putButton = page.getByTestId('aqua-put-crucian-0');
      const fades = await putButton.evaluate((button) => {
        const style = getComputedStyle(button);
        const durations = style.transitionDuration.split(',').map(parseFloat);
        return style.transitionProperty.split(',').some((p, i) =>
          durations[i % durations.length] > 0 && ['all', 'color', 'background', 'background-color'].includes(p.trim()));
      });
      assert.equal(fades, false, 'aquarium ink and background must switch together while saving');
      await putButton.click();
      await waitState(() => mine()?.tank?.length === 3, 'the server put the fish in');
      const put = mine().tank.find((t) => t.f === 'crucian');
      assert.equal(put.cm, 27, 'the recent catch size came along');
      assert.equal(readLife(H.world().life).ext[H.uid].inv.crucian, 2, 'one fewer in the bag');
      await page.getByTestId('aqua-tank-crucian').waitFor();
      assert.match(await page.getByTestId('aqua-tank-crucian').innerText(), /27cm/);
      await shot('aqua-panel-put');
      await page.getByTestId(`aqua-take-${put.id}`).click();
      await waitState(() => mine()?.tank?.length === 2, 'the server took it out');
      assert.equal(readLife(H.world().life).ext[H.uid].inv.crucian, 3, 'back in the bag');
      assert.ok(row.actions.some((a) => a.kind === 'aquaPut') && row.actions.some((a) => a.kind === 'aquaTake'));
      // In again for the visit check: the friend should see three fish later (own tank).
      await page.getByTestId('aqua-put-goldfish-0').click();
      await waitState(() => mine()?.tank?.length === 3, 'goldfish in');
      await closeDialogs();
      await wait(() => document.querySelector('[data-testid=aqua-room-window] [data-testid=aqua-swim]')?.dataset.count === '3');
    });
    await step('gyotaku-on-the-wall', async () => {
      const print = page.getByTestId('aqua-room-taku-carp');
      await wait(() => document.querySelector('[data-testid=aqua-room-taku-carp]')?.style.visibility === '', null, 30_000);
      assert.equal(await print.locator('img').count(), 1, 'the carp ink print');
      await print.click();
      const plate = page.getByTestId('taku-gyotaku-carp');
      await plate.waitFor();
      const text = await plate.innerText();
      assert.match(text, /잉어 66cm/);
      assert.match(text, /2026년 12월 6일/);
      assert.match(text, /마을 기록/);
      await shot('gyotaku-card');
      await closeDialogs();
    });
    await step('friend-room-aquarium', async () => {
      await page.locator('.l-world-menu-button').click();
      await page.getByTestId('menu-friends').click();
      await page.getByTestId(`resting-${FRIEND}`).getByRole('button', { name: '방에 놀러 가기' }).click();
      await page.getByTestId('friend-visit').waitFor({ state: 'attached' });
      await roomReady();
      await wait(() => [...document.querySelectorAll('[data-testid=aqua-room-window]')].some((w) => w.style.visibility !== 'hidden'), null, 60_000);
      const s = await swimState('[data-testid=aqua-room-window] [data-testid=aqua-swim]');
      assert.equal(s.count, 1);
      await shot('friend-room');
      await page.getByTestId('aqua-room-window').first().click();
      await page.getByTestId('aqua-panel').waitFor();
      assert.equal(await page.locator('[data-testid=aqua-panel][data-own]').count(), 0, 'read-only');
      assert.equal(await page.locator('[data-testid^=aqua-take-], [data-testid^=aqua-put-]').count(), 0, 'no put/take on a visit');
      assert.match(await page.getByTestId('aqua-tank-goldfish').innerText(), /금붕어.*은별/s);
      await shot('friend-aqua-list');
      await closeDialogs();
      await page.getByTestId('visit-back').click().catch(() => {});
    });
    await step('museum-aquarium-hall', async () => {
      await closeDialogs();
      await page.locator('.l-world-menu-button').click();
      await page.getByTestId('menu-book').click();
      await page.getByTestId('book-tab-aquarium').click();
      await page.getByTestId('aqua-hall').waitFor();
      assert.equal((await swimState('[data-testid=aqua-hall] [data-testid=aqua-swim]')).count, 3);
      const regions = await page.getByTestId('aqua-hall-regions').innerText();
      assert.match(regions, /민물[\s\S]*1\/\d+/);
      assert.match(regions, /얼음[\s\S]*1\/7/);
      await page.getByTestId('aqua-hall-winter').click();
      await page.getByTestId('aqua-hall-list').waitFor();
      await shot('museum-aquarium-hall');
      await closeDialogs();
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
