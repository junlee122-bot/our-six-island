import assert from 'node:assert/strict';
import test from 'node:test';
import { ACTOR_IDS } from '../app/lounge-roster.ts';
import {
  collectionsFor,
  defaultLook,
  readLook,
  DEFAULT_SEPARATES,
} from '../app/lounge-look.ts';
import {
  faceColors,
  playerBlink,
  playerLandmarks,
} from '../app/lounge-player-face.ts';

test('each supported standing face has a matched pair of eyes and mouth', () => {
  let count = 0;
  for (const actor of ACTOR_IDS) {
    for (const { id: collection } of collectionsFor(actor)) {
      for (const hairstyle of actor === 0
        ? ['signature', 'buns']
        : ['signature']) {
        const look = { ...defaultLook(actor), collection, hairstyle };
        const [lx, ly, rx, ry, mx, my] = playerLandmarks(actor, look);
        assert.ok(lx < -15 && rx > 15 && Math.abs(ly - ry) <= 5);
        assert.ok(
          Math.abs(mx - (lx + rx) / 2) < 5 && my - Math.max(ly, ry) > 15,
        );
        assert.ok(my < 115 && Math.min(ly, ry) > 60);
        count++;
      }
    }
    // Garments and dye use the same landmarks, even with custom eyewear.
    const normal = defaultLook(actor);
    const layered = readLook(
      {
        ...normal,
        layers: DEFAULT_SEPARATES,
        glasses: 'silver',
        skinColor: '#82583f',
      },
      actor,
    );
    assert.equal(
      playerLandmarks(actor, normal),
      playerLandmarks(actor, layered),
    );
  }
  assert.equal(count, 60);
});

test('skin samples use the dyed frame and ignore isolated shadow and highlight pixels', () => {
  const width = 230,
    height = 360;
  const data = new Uint8ClampedArray(width * height * 4);
  const tone = [97, 70, 65];
  for (let i = 0; i < width * height; i++)
    data.set(
      i % 7 === 0
        ? [255, 255, 255, 255]
        : i % 5 === 0
          ? [12, 9, 10, 255]
          : [...tone, 255],
      i * 4,
    );
  const frame = { x: 45, y: 25, w: 145, h: 300 };
  for (const actor of ACTOR_IDS) {
    const face = faceColors(
      actor,
      { ...defaultLook(actor), glasses: 'sun' },
      { width, height, data },
      frame,
    );
    assert.deepEqual(face.cheeks, [tone, tone]);
    assert.deepEqual(face.lip, tone);
    assert.equal(face.shades, true);
  }
  assert.equal(
    faceColors(90, defaultLook(0), { width, height, data }, frame),
    undefined,
  );
});

test('idle blinks are brief, infrequent, and staggered between actors', () => {
  const first = new Set();
  for (const actor of ACTOR_IDS) {
    const samples = Array.from({ length: 3000 }, (_, k) =>
      playerBlink(actor, k / 100),
    );
    const closed = samples.filter(Boolean).length;
    assert.ok(closed > 80 && closed < 175);
    first.add(samples.indexOf(true));
    let consecutive = 0;
    for (const blinking of samples) {
      consecutive = blinking ? consecutive + 1 : 0;
      assert.ok(consecutive <= 16);
    }
  }
  assert.equal(first.size, ACTOR_IDS.length);
});
