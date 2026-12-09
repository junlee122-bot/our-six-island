// 낚시 FX-ART: every legend and 협동 대물 shows a 3D trophy on its catch card.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { createHash } from 'node:crypto';
import { FISH } from '../app/lounge-items.ts';
import { isLegend } from '../app/lounge-fish-engine.ts';
import { FISH_TROPHY_MODELS } from '../app/lounge-model-assets.ts';

// The two legends that reuse a kArchive model (FishCatchModel: 달빛 갈치 → 갈치, 겨울 왕대구 → 대구).
const KARCHIVE = new Set(['moonhairtail', 'icecod']);
const record = JSON.parse(fs.readFileSync('public/models/village/fish-legends/generation.json', 'utf8'));

test('every legend and boss fish has a trophy model', () => {
  const want = FISH.filter((f) => isLegend(f) || f.id.startsWith('boss')).map((f) => f.id);
  assert.ok(want.length >= 24);
  assert.deepEqual(want.filter((id) => !FISH_TROPHY_MODELS[id] && !KARCHIVE.has(id)), []);
  for (const id of Object.keys(FISH_TROPHY_MODELS)) assert.ok(FISH.some((f) => f.id === id), id);
});

test('trophy models: originals match generation.json, web copies are smaller glTF', () => {
  assert.deepEqual(record.assets.map((a) => a.id).sort(), Object.keys(FISH_TROPHY_MODELS).sort());
  for (const a of record.assets) {
    assert.equal(FISH_TROPHY_MODELS[a.id], `/models/village/fish-legends/${a.file}`);
    const original = fs.readFileSync(`public/models/_originals/village/fish-legends/${a.file}`);
    assert.equal(original.length, a.bytes, a.id);
    assert.equal(createHash('sha256').update(original).digest('hex'), a.sha256, a.id);
    const web = fs.readFileSync(`public/models/village/fish-legends/${a.file}`);
    assert.equal(web.toString('ascii', 0, 4), 'glTF', a.id);
    assert.ok(web.length < original.length && web.length < 800 * 1024, `${a.id} web ${web.length}`);
  }
});
