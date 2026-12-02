// Painted fish icons: every species in the catalog has one, and every file is
// on disk (atlases sliced by scripts/slice-fish-atlas.mjs).
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { FISH } from '../app/lounge-items.ts';
import { FISH_PAINTED, FISHING_FINDS_PAINTED } from '../app/lounge-assets.ts';

const onDisk = (url) => fs.existsSync(new URL(`../public${url}`, import.meta.url));

test('every fish species has a painted icon on disk', () => {
  const missing = FISH.filter((f) => !FISH_PAINTED[f.id]).map((f) => f.id);
  assert.deepEqual(missing, []);
  for (const [id, url] of Object.entries({ ...FISH_PAINTED, ...FISHING_FINDS_PAINTED })) assert.ok(onDisk(url), `${id}: ${url}`);
});
