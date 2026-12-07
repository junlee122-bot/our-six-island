// Painted fish icons: every species in the catalog has one, and every file is
// on disk (atlases sliced by scripts/slice-fish-atlas.mjs).
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { FISH } from '../app/lounge-items.ts';
import { FISH_PAINTED, FISHING_FINDS_PAINTED, FISHING_GEAR_PAINTED } from '../app/lounge-assets.ts';
import { DRIFTS } from '../app/lounge-fish-sights-data.ts';

/**
 * New species waiting for their painting (the coordinator paints them in the
 * same style and removes the id here). Empty: every species is painted.
 */
// FX6: 태풍 돛새치 (the second event legend).
// FX7: 여섯섬 열대 바다 (20 + 전설 2) and 광산 지하호수 (8 + 전설 1).
const FISH_ART_TODO = [
  ...['damselfish', 'neondamsel', 'butterflyfish', 'stripedcatfish', 'bluestripe', 'goatfish', 'rabbitfish', 'needlefish', 'trevally', 'squirrelfish'],
  ...['batfish', 'greatbarracuda', 'parrotfish', 'picassotrigger', 'clownfish', 'moorishidol', 'peacockmantis', 'wahoo', 'giantgrouper', 'humphead'],
  ...['sunsetmarlin', 'coralqueen'],
  ...['cavefish', 'glowshrimp', 'cavecrab', 'cavesculpin', 'ghostfish', 'crystalloach', 'olm', 'gemeel', 'crystaldragon'],
];
/**
 * Fishing finds that are not fish (FX3 유리병, FX7 표류물): each has a painting
 * in FISHING_FINDS_PAINTED or waits here (the 난파선 상자 reuses 'driftcrate').
 */
const FISHING_FINDS = DRIFTS.map((d) => d.id);
const FISHING_FINDS_TODO = ['driftwood', 'seaglass', 'fishnet', 'buoy', 'coconut', 'shipbell', 'mapscrap', 'compass', 'pearlshell'];

const onDisk = (url) => fs.existsSync(new URL(`../public${url}`, import.meta.url));

test('every fish species has a painted icon on disk', () => {
  const missing = FISH.filter((f) => !FISH_PAINTED[f.id] && !FISH_ART_TODO.includes(f.id)).map((f) => f.id);
  assert.deepEqual(missing, []);
  // A painted TODO id should leave the list.
  assert.deepEqual(FISH_ART_TODO.filter((id) => FISH_PAINTED[id]), []);
  for (const [id, url] of Object.entries({ ...FISH_PAINTED, ...FISHING_FINDS_PAINTED, ...FISHING_GEAR_PAINTED })) assert.ok(onDisk(url), `${id}: ${url}`);
});

test('every fishing find (표류물) has a painting or waits in FISHING_FINDS_TODO', () => {
  assert.deepEqual(FISHING_FINDS.filter((id) => !FISHING_FINDS_PAINTED[id] && !FISHING_FINDS_TODO.includes(id)), []);
  assert.deepEqual(FISHING_FINDS_TODO.filter((id) => FISHING_FINDS_PAINTED[id] || !FISHING_FINDS.includes(id)), []);
});
