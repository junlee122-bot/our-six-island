// 낚시 대확장 FX1 (handover/design/design-fishing-expansion-2026-12.md §7, §9):
// rarity names, the fish data registry, raised save limits, the shore line
// check, the busy lock, 쉬운 손맛 and the 수첩's 목격 / 표류물 slots.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { FISH, FISH_BY_ID, DISHES } from '../app/lounge-items.ts';
import { FISH_PROFILE } from '../app/lounge-fish-data.ts';
import { FRESH_FISH, FISH_GATE, fishGateOk } from '../app/lounge-fish-data-fresh.ts';
import { SEA_DISHES, SEA_FISH } from '../app/lounge-fish-sea-data.ts';
import { FISH_PACKS, PACK_FISH, PACK_GATE, packGateOk } from '../app/lounge-fish-packs.ts';
import { RARITY_NAME, rarityName, rarityOf } from '../app/lounge-fish-engine.ts';
import { QUALITY_LABEL } from '../app/lounge-life-ui.ts';

// ------------------------------------------------------------ rarity names
test('rarity names: 흔함 / 가끔 / 드묾 / 전설, never the quality word 보통', () => {
  assert.deepEqual(RARITY_NAME, { common: '흔함', uncommon: '가끔', rare: '드묾', legend: '전설' });
  const qualities = new Set(Object.values(QUALITY_LABEL));
  for (const name of Object.values(RARITY_NAME)) assert.equal(qualities.has(name), false, `${name} is not a quality word`);
  assert.equal(rarityName(FISH.find((f) => rarityOf(f) === 'uncommon')), '가끔');
  // No screen keeps its own copy of the old table.
  for (const file of ['app/lounge/Fishing.tsx', 'app/lounge/FishingJournal.tsx']) {
    const src = fs.readFileSync(new URL(`../${file}`, import.meta.url), 'utf8');
    assert.doesNotMatch(src, /uncommon: '보통'/, file);
    assert.doesNotMatch(src, /보통 20/, file);
  }
});

// ------------------------------------------------------------ data registry
test('fish packs: every registered data file reaches the catalogs, in order, ids unique', () => {
  assert.deepEqual(FISH_PACKS.map((p) => p.id), ['fresh', 'sea']);
  assert.deepEqual(PACK_FISH.map((f) => f.id), [...FRESH_FISH, ...SEA_FISH].map((f) => f.id));
  const ids = FISH.map((f) => f.id);
  assert.equal(new Set(ids).size, ids.length, 'fish ids are unique');
  // Packs come after the older fish, in registry order.
  assert.deepEqual(ids.slice(-PACK_FISH.length), PACK_FISH.map((f) => f.id));
  for (const p of FISH_PACKS) {
    for (const f of p.fish) assert.ok(FISH_BY_ID[f.id], `${p.id}: ${f.id} is in FISH`);
    for (const [id, prof] of Object.entries(p.profile ?? {})) assert.equal(FISH_PROFILE[id], prof, `${p.id}: ${id} profile`);
    for (const d of p.dishes ?? []) assert.ok(DISHES.some((x) => x.id === d.id), `${p.id}: ${d.id} dish`);
  }
  // The sea dishes are still the last dishes.
  assert.deepEqual(DISHES.slice(-SEA_DISHES.length).map((d) => d.id), SEA_DISHES.map((d) => d.id));
  // Gates: the registry and the old freshwater helper agree.
  assert.deepEqual(PACK_GATE, FISH_GATE);
  for (const id of [...Object.keys(FISH_GATE), 'crucian'])
    for (const rod of [undefined, 1, 2, 3, 5])
      for (const bait of [undefined, null, 'bait', 'bait-dough', 'bait-glow'])
        assert.equal(packGateOk(id, rod, bait), fishGateOk(id, rod, bait), `${id} rod ${rod} bait ${bait}`);
});
