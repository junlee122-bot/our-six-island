// Offline canvas checks against the same sprite renderer as the wardrobe and village.
// node --experimental-strip-types scripts/verify-lounge-layers.mjs --actors 7,2 --out .ui-shots/layers
// Omit --actors to exercise every enabled friend.
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { build } from 'esbuild';
import { launchBrowser, serve } from './ui-harness.mjs';
import { ACTORS, ACTOR_IDS, isActorKey } from '../app/lounge-roster.ts';
import { GAIT_CYCLES_PER_PHASE, RIG_POSES } from '../app/lounge-gait.ts';
import {
  canLayer,
  defaultLook,
  DEFAULT_SEPARATES,
  TOP_COLORS,
  SEPARATE_UPPERS,
  SEPARATE_LOWERS,
  SEPARATE_SHOES,
  SEPARATE_WASHES,
} from '../app/lounge-look.ts';

const root = fileURLToPath(new URL('../', import.meta.url));
const { values } = parseArgs({
  options: { actors: { type: 'string' }, out: { type: 'string' } },
});
const out = path.resolve(values.out ?? path.join(root, '.ui-shots/layers'));
const actors =
  values.actors?.split(',').map((v) => {
    assert.ok(isActorKey(v), 'Invalid actor id ' + v);
    return Number(v);
  }) ?? ACTOR_IDS.filter(canLayer);
assert.ok(
  actors.length && actors.every(canLayer),
  'Select only friends who can wear separates.',
);
assert.equal(
  actors.length,
  new Set(actors).size,
  'Each actor should appear once.',
);

const styles = [];
for (const { id: upper } of SEPARATE_UPPERS)
  for (const { id: lower } of SEPARATE_LOWERS)
    for (const { id: shoes } of SEPARATE_SHOES)
      styles.push({ ...DEFAULT_SEPARATES, upper, lower, shoes });
const variants = {
  upper: SEPARATE_UPPERS,
  lower: SEPARATE_LOWERS,
  shoes: SEPARATE_SHOES,
  color: TOP_COLORS,
  wash: SEPARATE_WASHES,
};

// Pilot and full runs use identical clothes. Each part appears in a moving look.
const moving = [
  DEFAULT_SEPARATES,
  {
    upper: 'tee',
    lower: 'shorts',
    shoes: 'black',
    color: 'ocean',
    wash: 'sand',
  },
  {
    upper: 'varsity',
    lower: 'joggers',
    shoes: 'high',
    color: 'berry',
    wash: 'charcoal',
  },
];

// Runs inside Chromium. Reuse a single target to expose stale sprite cache entries
// when the player switches outfits without changing pose.
async function checkFriend({
  actor,
  name,
  classic,
  moving,
  styles,
  variants,
  poses,
  rate,
}) {
  const sprites = await window.sprites;
  const canvas = document.createElement('canvas');
  const w = (canvas.width = 184),
    h = (canvas.height = 240);
  const ctx = canvas.getContext('2d', { willReadFrequently: true });
  const directions = ['front', 'side', 'back'];
  const row = {
    actor,
    name,
    standing: 0,
    active: 0,
    feet: [h, 0],
    headChanges: [],
    changes: {},
    failures: [],
  };
  const label = document.createElement('th');
  label.textContent = name;
  const tr = document.querySelector('table').insertRow();
  tr.append(label);
  let look;
  const wear = async (layers, extras = {}) => {
    look = layers ? { ...classic, layers, ...extras } : classic;
    await sprites.warmMotion(actor, look);
    if (!sprites.ready(actor, look))
      throw Error(name + ' wardrobe failed to load');
  };
  function render(
    direction,
    motion = 'idle',
    frame = 0,
    keep = false,
    facing = 1,
  ) {
    const idle = motion === 'idle';
    const phase = idle ? 0 : (frame + 0.25) / (poses * rate[motion]);
    sprites.draw(canvas, actor, look, motion, phase, false, idle, {
      direction,
      facing,
    });
    const pixels = ctx.getImageData(0, 0, w, h);
    const data = pixels.data;
    let count = 0,
      left = w,
      right = 0,
      top = h,
      bottom = 0;
    for (let k = 3; k < data.length; k += 4) {
      if (data[k] < 96) continue;
      const x = (k >> 2) % w,
        y = Math.floor(k / (4 * w));
      left = Math.min(x, left);
      right = Math.max(x, right);
      top = Math.min(y, top);
      bottom = Math.max(y, bottom);
      count++;
    }
    const anchor = sprites.bodyRows(canvas)?.bottom;
    if (
      count < w * h * 0.1 ||
      top === 0 ||
      bottom === h - 1 ||
      left === 0 ||
      right === w - 1 ||
      !Number.isFinite(anchor) ||
      Math.abs(bottom + 1 - anchor) > 3
    ) {
      row.failures.push({
        direction,
        motion,
        frame,
        layers: look.layers,
        count,
        top,
        bottom,
        left,
        right,
        anchor,
      });
    }
    row.feet = [Math.min(row.feet[0], bottom), Math.max(row.feet[1], bottom)];
    if (idle) row.standing++;
    else row.active++;
    if (keep) {
      const copy = canvas.cloneNode();
      copy.getContext('2d').putImageData(pixels, 0, 0);
      tr.insertCell().append(copy);
    }
    return data;
  }

  // Compare visible pixels, ignoring antialiasing differences in faint fringes.
  function changed(a, b, start = 0, end = 1) {
    let count = 0;
    for (
      let i = 4 * w * Math.round(start * h);
      i < 4 * w * Math.round(end * h);
      i += 4
    ) {
      if (Math.max(a[i + 3], b[i + 3]) < 32) continue;
      if (
        Math.abs(a[i] - b[i]) +
          Math.abs(a[i + 1] - b[i + 1]) +
          Math.abs(a[i + 2] - b[i + 2]) +
          Math.abs(a[i + 3] - b[i + 3]) >
        45
      )
        count++;
    }
    return count;
  }
  const check = (ok, message) => {
    if (!ok) row.failures.push(message);
  };
  function stills(keep = false) {
    return directions.map((d) => render(d, 'idle', 0, keep));
  }

  await wear();
  const original = stills(true);
  await wear(moving[0]);
  const dressed = stills(true);
  for (let i = 0; i < directions.length; i++) {
    const view = directions[i];
    row.headChanges.push(changed(original[i], dressed[i], 0, 0.3));
    // The front is resampled once onto the shared body grid. Allow fine edge
    // differences, but not a missing face or a shift in the hairline.
    check(row.headChanges[i] < w * h * 0.3 * 0.05, view + ' identity drift');
    check(
      changed(original[i], dressed[i], 0.42, 0.95) > 60,
      view + ' clothes missing',
    );
    check(
      changed(dressed[i], dressed[(i + 1) % 3], 0, 0.3) > 100,
      view + ' duplicate direction',
    );
  }
  check(
    changed(dressed[1], render('side', 'idle', 0, false, -1)) > 200,
    'cannot face left',
  );

  // Isolate a single control. A different shirt must not change the legs,
  // trousers must not recolor a sleeve, and shoes must not affect the torso.
  for (const [key, options] of Object.entries(variants)) {
    const [start, end] =
      key === 'upper' || key === 'color'
        ? [0.3, 0.81]
        : key === 'shoes'
          ? [0.76, 1]
          : [0.57, 0.95];
    for (const { id } of options) {
      if (id === moving[0][key]) continue;
      await wear({ ...moving[0], [key]: id });
      const diffs = stills().map((data, i) => {
        const inside = changed(dressed[i], data, start, end);
        const outside =
          changed(dressed[i], data, 0, start) +
          changed(dressed[i], data, end, 1);
        check(
          outside < 8,
          key +
            ' ' +
            id +
            ' leaked to ' +
            outside +
            ' other pixels in ' +
            directions[i],
        );
        return inside;
      });
      // The long hair can hide an entire jacket from behind.
      check(
        diffs[0] > 30 && diffs[1] > 15,
        key + ' ' + id + ' indistinguishable ' + diffs,
      );
      row.changes[key + '/' + id] = diffs;
    }
  }
  const fronts = new Set();
  for (const layers of styles) {
    await wear(layers);
    const frames = stills();
    // All triples must be distinct even when an earlier piece has already
    // changed. Single-control checks cannot detect a missing compound cache key.
    fronts.add(
      frames[0].reduce(
        (hash, channel) => Math.imul(hash ^ channel, 16777619),
        2166136261,
      ),
    );
    for (const [i, data] of frames.entries()) {
      check(
        changed(dressed[i], data, 0, 0.3) < 8,
        'head changed ' + directions[i] + ' ' + JSON.stringify(layers),
      );
    }
  }
  row.distinctOutfits = fronts.size;
  check(
    fronts.size === styles.length,
    'duplicate outfits ' + fronts.size + '/' + styles.length,
  );
  // Exercise these independently. A hair tint must not mask a lost accessory.
  for (const [key, value] of Object.entries({
    hairColor: '#5589df',
    skinColor: '#85583f',
    glasses: 'sun',
    clip: true,
  })) {
    await wear(moving[0], { [key]: value });
    for (const [i, data] of stills().entries()) {
      const view = directions[i];
      if (key === 'hairColor') {
        check(
          changed(dressed[i], data, 0, 0.3) > 150,
          'hair dye missing ' + view,
        );
      } else if (key === 'skinColor') {
        check(
          changed(dressed[i], data, 0.6, 0.78) > 15,
          'hand tint missing ' + view,
        );
      } else if (view !== 'back') {
        check(
          changed(dressed[i], data, 0, 0.42) > 15,
          key + ' missing ' + view,
        );
      }
      check(
        changed(dressed[i], data, 0.83, 1) < 8,
        key + ' leaked into jeans or shoes ' + view,
      );
    }
  }

  for (const [index, layers] of moving.entries()) {
    await wear(layers);
    for (const direction of directions) {
      for (const motion of ['walk', 'run']) {
        let first,
          delta = 0;
        for (let f = 0; f < poses; f++) {
          const keep =
            (index === 1 && motion === 'walk' && f === 2) ||
            (index === 2 && motion === 'run' && f === 0);
          const pixels = render(direction, motion, f, keep);
          first ??= pixels;
          delta = Math.max(delta, changed(first, pixels, 0.75, 1));
        }
        check(
          delta > 30,
          motion + ' feet stayed still ' + direction + ' ' + index,
        );
      }
    }
  }
  await wear();
  for (const [i, data] of stills().entries())
    check(
      changed(original[i], data) < 8,
      'classic did not restore ' + directions[i],
    );
  check(row.feet[1] - row.feet[0] <= 3, 'sole drift ' + row.feet);
  return row;
}

const bundle = await build({
  stdin: {
    resolveDir: root,
    contents:
      "import {loungeSprites} from './app/lounge-sprites.ts'; window.sprites=loungeSprites();",
  },
  write: false,
  bundle: true,
  format: 'iife',
  target: 'es2022',
});
const html = `<!doctype html><meta charset="utf-8"><style>
  body{background:#f7f2e8;color:#294e42;margin:0;font:16px system-ui}
  table{border-collapse:collapse}td,th{border-bottom:1px solid #ded7c8;padding:0}
  th{white-space:nowrap;padding:15px 12px}canvas{width:138px;display:block}
  td:nth-child(n+5):nth-child(-n+7),td:nth-child(n+11),tr:first-child th:nth-child(odd){background:#e8ede3}
</style><table><tr><th>친구</th><th colspan="3">기본복</th><th colspan="3">후드티 · 청바지</th><th colspan="3">반팔 · 반바지 / 걷기</th><th colspan="3">야구 점퍼 · 조거 팬츠 / 달리기</th></tr></table>`;
const report = { status: 'failed', friends: [], errors: [] };
await fs.mkdir(out, { recursive: true });
const server = await serve(path.join(root, 'public'));
let browser;
try {
  browser = await launchBrowser();
  const page = await browser.newPage({
    viewport: { width: 1800, height: 900 },
    serviceWorkers: 'block',
  });
  page.on('pageerror', (e) => report.errors.push(e.message));
  page.on('response', (res) => {
    if (!res.ok()) report.errors.push(res.status() + ' ' + res.url());
  });
  await page.route('**/*', (r) => {
    const url = r.request().url();
    if (url === server.url)
      return r.fulfill({ contentType: 'text/html', body: html });
    if (url.startsWith(server.url)) return r.continue();
    report.errors.push('Blocked ' + url);
    return r.abort();
  });
  await page.goto(server.url);
  await page.addScriptTag({ content: bundle.outputFiles[0].text });
  for (const actor of actors) {
    const result = await page.evaluate(checkFriend, {
      actor,
      name: ACTORS[actor],
      classic: defaultLook(actor),
      moving,
      styles,
      variants,
      poses: RIG_POSES,
      rate: GAIT_CYCLES_PER_PHASE,
    });
    report.friends.push(result);
    console.log(
      result.name,
      result.standing,
      'standing,',
      result.active,
      'in motion, soles',
      result.feet,
      'failures',
      result.failures.length,
    );
  }
  await page
    .locator('table')
    .screenshot({ path: path.join(out, 'layers.png') });
  assert.deepEqual(report.errors, []);
  assert.deepEqual(report.friends.flatMap((r) => r.failures).slice(0, 8), []);
  report.status = 'passed';
} catch (error) {
  report.problem = error.message;
  throw error;
} finally {
  await browser?.close();
  server.close();
  await fs.writeFile(
    path.join(out, 'summary.json'),
    JSON.stringify(report, null, 2) + '\n',
  );
}
