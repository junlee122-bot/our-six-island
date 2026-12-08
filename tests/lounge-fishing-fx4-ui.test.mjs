// 낚시 대확장 FX4 화면 도우미: 방 수족관 배치, 어탁 판, 헤엄 경로, 박물관 수족관관.
import test from 'node:test';
import assert from 'node:assert/strict';
import { FISH, FISH_BY_ID } from '../app/lounge-items.ts';
import { AQUA_LARGE, AQUA_MID, AQUA_SMALL, GYOTAKU, TROPHY_BOSS } from '../app/lounge-fish-aqua-data.ts';
import { AQUA_WINDOW, TAKU_WINDOW } from '../app/lounge-fish-aqua-art.ts';
import { FISH_PAINTED } from '../app/lounge-assets.ts';
import {
  AQUA_REGIONS,
  AQUA_SEASONS,
  aquaDate,
  aquaFishPerItem,
  aquaPlacedSlots,
  fishRegion,
  museumAquaProgress,
  swimPath,
  takuPerItem,
} from '../app/lounge-fish-aqua-ui.ts';

const fish = (n) => Array.from({ length: n }, (_, i) => ({ id: `t-${i}`, fish: 'crucian', cm: 10 + i, q: 0, at: 0 }));

test('tank fish fill the placed aquariums in room order, each by its slots', () => {
  const items = [
    { id: 'a', ref: AQUA_SMALL },
    { id: 'b', ref: 'bed' },
    { id: 'c', ref: AQUA_MID },
    { id: 'd', ref: AQUA_LARGE },
  ];
  const m = aquaFishPerItem(items, fish(11));
  assert.deepEqual([...m.keys()], ['a', 'c', 'd']);
  assert.equal(m.get('a').length, 3);
  assert.equal(m.get('c').length, 6);
  assert.equal(m.get('d').length, 2);
  assert.equal(m.get('d')[0].id, 't-9');
  assert.equal(aquaPlacedSlots(items), 21);
  // More fish than placed slots: the rest swim nowhere (still in the panel list).
  assert.equal([...aquaFishPerItem([{ id: 'a', ref: AQUA_SMALL }], fish(9)).values()].flat().length, 3);
});

test('어탁 and 대물 트로피 pieces each take the next record of their kind', () => {
  const taku = [
    { kind: 'gyotaku', fish: 'carp', cm: 60, at: 0, actor: 1, why: 'record' },
    { kind: 'boss', fish: 'bosskoi', cm: 150, at: 0, actor: 2, why: 'boss' },
    { kind: 'gyotaku', fish: 'koi', cm: 70, at: 0, actor: 1, why: 'legend' },
  ];
  const m = takuPerItem(
    [
      { id: 'w1', ref: TROPHY_BOSS },
      { id: 'w2', ref: GYOTAKU },
      { id: 'w3', ref: GYOTAKU },
      { id: 'w4', ref: GYOTAKU },
    ],
    taku,
  );
  assert.equal(m.get('w1').fish, 'bosskoi');
  assert.equal(m.get('w2').fish, 'carp');
  assert.equal(m.get('w3').fish, 'koi');
  assert.equal(m.has('w4'), false);
});

test('swim paths are stable per fish and stay inside the water', () => {
  const a = swimPath('t-1', 30, 0, 3),
    b = swimPath('t-1', 30, 0, 3);
  assert.deepEqual(a, b);
  for (let i = 0; i < 12; i++) {
    const p = swimPath(`t-${i}`, i * 40, i, 12);
    assert.ok(p.y >= 0.15 && p.y <= 0.8, `y ${p.y}`);
    assert.ok(p.size >= 0.3 && p.size <= 0.5);
    assert.ok(p.dur >= 9 && p.delay <= 0);
  }
});

test('every aquarium and wall piece has a window inside its card', () => {
  for (const w of [...Object.values(AQUA_WINDOW), ...Object.values(TAKU_WINDOW)]) {
    const [x0, x1, y0, y1] = w;
    assert.ok(0 <= x0 && x0 < x1 && x1 <= 1 && 0 <= y0 && y0 < y1 && y1 <= 1);
  }
  for (const ref of [AQUA_SMALL, AQUA_MID, AQUA_LARGE]) assert.ok(AQUA_WINDOW[ref], ref);
  for (const ref of [GYOTAKU, TROPHY_BOSS]) assert.ok(TAKU_WINDOW[ref], ref);
});

test('museum 수족관관: every fish sits in one water, seasons count each listed season', () => {
  assert.equal(fishRegion('crucian'), 'fresh');
  assert.equal(fishRegion('mackerel'), 'sea');
  assert.equal(fishRegion('capelin'), 'ice');
  assert.equal(fishRegion('starsaury'), 'event');
  assert.equal(fishRegion('clam'), 'sea');
  assert.ok(FISH.some((f) => fishRegion(f.id) === 'offshore'), 'some 먼바다 fish');
  const none = museumAquaProgress(() => false);
  assert.equal(AQUA_REGIONS.reduce((s, r) => s + none.region[r].total, 0), FISH.length);
  for (const r of AQUA_REGIONS) assert.equal(none.region[r].done, 0);
  const all = museumAquaProgress(() => true);
  for (const r of AQUA_REGIONS) assert.equal(all.region[r].done, all.region[r].total);
  for (const s of AQUA_SEASONS) {
    assert.ok(all.season[s].total > 0, s);
    assert.equal(all.season[s].done, all.season[s].total);
  }
  const winter = museumAquaProgress((id) => id === 'smelt');
  assert.equal(winter.season.winter.done, 1);
  assert.equal(winter.season.summer.done, 0);
});

test('every fish that can swim has a painting (else a plain dot)', () => {
  // FX6: 태풍 돛새치 waits for its painting (tests/lounge-fish-art.test.mjs FISH_ART_TODO).
  // FX7: the 여섯섬 바다 and 지하호수 fish wait for theirs too.
  const missing = FISH.filter((f) => !FISH_PAINTED[f.id] && f.id !== 'stormsail' && !f.spots.includes('tropic') && !f.spots.includes('cave')).map((f) => f.id);
  assert.deepEqual(missing, [], 'fish without FISH_PAINTED');
  assert.ok(FISH_BY_ID.crucian);
});

test('dates read in island time', () => {
  assert.equal(aquaDate(Date.UTC(2026, 11, 6, 16, 0)), '2026년 12월 7일');
});
