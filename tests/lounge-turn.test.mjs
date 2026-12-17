import test from 'node:test';
import assert from 'node:assert/strict';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';
import { ACTOR_IDS } from '../app/lounge-roster.ts';
import { collectionsFor, defaultLook } from '../app/lounge-look.ts';
import { LOUNGE_ASSETS } from '../app/lounge-assets.ts';
import {
  turnCell,
  turnSheets,
  TURN_WIDTH,
  TURN_FLOOR,
  TURN_HEIGHT,
} from '../app/lounge-turn.ts';
import { depthStep, frontGait, RIG_POSES } from '../app/lounge-gait.ts';

test('every wearable outfit, including all eleven double buns, owns a unique pair of views', () => {
  const cells = new Set();
  for (const actor of ACTOR_IDS) {
    for (const { id: collection } of collectionsFor(actor)) {
      for (const hairstyle of actor === 0
        ? ['signature', 'buns']
        : ['signature']) {
        const { name, index } = turnCell(actor, {
          ...defaultLook(actor),
          collection,
          hairstyle,
        });
        assert.ok(index >= 0 && index < (name === 'buns' ? 12 : 8));
        const key = name + '/' + index;
        assert.ok(!cells.has(key), key);
        cells.add(key);
        if (collection === 'classic' && hairstyle === 'signature') {
          assert.equal(name, 'classic');
          assert.equal(index, actor);
        }
      }
    }
  }
  assert.equal(cells.size, 60);
});

test('120 transparent poses have margins and the same crown and sole anchors', async () => {
  const sheets = Object.entries(LOUNGE_ASSETS).filter(([key]) =>
    key.startsWith('turn'),
  );
  assert.equal(sheets.length, 7);
  let count = 0;
  for (const [name, url] of sheets) {
    const { data, info } = await sharp(
      fileURLToPath(new URL('../public' + url, import.meta.url)),
    )
      .extractChannel('alpha')
      .raw()
      .toBuffer({ resolveWithObject: true });
    assert.equal(info.width, 4 * TURN_WIDTH);
    assert.equal(info.height, 320 * (name === 'turnBuns' ? 6 : 4));
    for (let y0 = 0; y0 < info.height; y0 += 320)
      for (let x0 = 0; x0 < info.width; x0 += TURN_WIDTH) {
        let top = 320,
          bottom = 0,
          area = 0;
        for (let y = 0; y < 320; y++)
          for (let x = 0; x < TURN_WIDTH; x++) {
            if (data[(y + y0) * info.width + x + x0] < 125) continue;
            assert.ok(x > 0 && x < TURN_WIDTH - 1);
            top = Math.min(y, top);
            bottom = Math.max(y, bottom);
            area++;
          }
        const key = [name, x0, y0].join('/');
        assert.ok(area > 12000, key);
        assert.ok(
          Math.abs(top - (TURN_FLOOR - TURN_HEIGHT)) <= 1,
          key + ' top ' + top,
        );
        assert.ok(
          Math.abs(bottom + 1 - TURN_FLOOR) <= 1,
          key + ' bottom ' + bottom,
        );
        count++;
      }
  }
  assert.equal(count, 120);
});

test('one shared download, no swapping to a different outfit on failure or an invalid image', async () => {
  const requests = [];
  const bank = turnSheets(async (url) => {
    requests.push(url);
    if (url === LOUNGE_ASSETS.turnMaid) throw Error('offline');
    if (url === LOUNGE_ASSETS.turnSmart) return { width: 960, height: 640 };
    return { width: 960, height: 1280, url };
  });
  const bare = { ...defaultLook(1), glasses: 'none' };
  assert.equal(bank.read(1, bare, 'side'), undefined);
  await Promise.all(ACTOR_IDS.map((i) => bank.prefetch(i, defaultLook(i))));
  await bank.prefetch(1, bare);
  assert.deepEqual(requests, [
    LOUNGE_ASSETS.turnClassic,
    LOUNGE_ASSETS.turnStreet,
  ]);
  assert.equal(
    bank.read(1, bare, 'side').alternate.url,
    LOUNGE_ASSETS.turnStreet,
  );
  assert.equal(bank.read(1, bare, 'back').alternate, undefined);
  assert.equal(bank.read(1, defaultLook(1), 'side').alternate, undefined);
  for (const collection of ['smart', 'maid']) {
    const look = { ...defaultLook(7), collection };
    await bank.prefetch(7, look);
    assert.equal(bank.read(7, look, 'back'), undefined);
  }
  assert.equal(requests.length, 4);
});

test('a frontal stride keeps each foot in its lane and one sole on the ground', () => {
  const geometry = {
    height: 300,
    legs: [{ foot: [-15, 300] }, { foot: [15, 300] }],
  };
  for (const gait of ['walk', 'run'])
    for (let i = 0; i < RIG_POSES; i++) {
      const u = i / RIG_POSES;
      const { legs, drop } = frontGait(gait, u, geometry);
      for (const side of [0, 1]) {
        assert.equal(legs[side].foot[0], geometry.legs[side].foot[0]);
        assert.ok(
          Math.abs(
            legs[side].lift -
              drop -
              depthStep(gait, u, side).rise * geometry.height,
          ) < 1e-8,
        );
      }
      assert.ok(
        Math.abs(Math.max(...legs.map((leg) => leg.foot[1] + drop)) - 300) <
          1e-8,
      );
    }
  assert.ok(depthStep('run', 0.25, 1).rise > depthStep('walk', 0.25, 1).rise);
});
