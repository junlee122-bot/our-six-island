// Painted fish icons: every species in the catalog has one, and every file is
// on disk (atlases sliced by scripts/slice-fish-atlas.mjs).
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { FISH } from '../app/lounge-items.ts';
import { FISH_PAINTED, FISHING_FINDS_PAINTED, FISHING_GEAR_PAINTED } from '../app/lounge-assets.ts';

/**
 * New species waiting for their painting (the coordinator paints them in the
 * same style and removes the id here). Empty: every species is painted.
 */
// FX6: 태풍 돛새치 (the second event legend).
const FISH_ART_TODO = ['stormsail'];

const onDisk = (url) => fs.existsSync(new URL(`../public${url}`, import.meta.url));

test('every fish species has a painted icon on disk', () => {
  const missing = FISH.filter((f) => !FISH_PAINTED[f.id] && !FISH_ART_TODO.includes(f.id)).map((f) => f.id);
  assert.deepEqual(missing, []);
  // A painted TODO id should leave the list.
  assert.deepEqual(FISH_ART_TODO.filter((id) => FISH_PAINTED[id]), []);
  for (const [id, url] of Object.entries({ ...FISH_PAINTED, ...FISHING_FINDS_PAINTED, ...FISHING_GEAR_PAINTED })) assert.ok(onDisk(url), `${id}: ${url}`);
});
