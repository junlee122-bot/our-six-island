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

// ------------------------------------------------------------ save limits
import { LEGENDS_MAX, readAngling } from '../app/lounge-fish-engine.ts';
import { DEX_MAX, discover } from '../app/lounge-life-plus.ts';
import { HAUL_MAX, noteVoyageCatch, readVoyage } from '../app/lounge-voyage.ts';
import { emptyLife, ensureLifeMember, readLife } from '../app/lounge-life.ts';

const UID = '11111111-1111-4111-8111-111111111111';
test('save limits: legends 32, 도감 800, one trip catch log 120 species (old saves read as before)', () => {
  assert.equal(LEGENDS_MAX, 32);
  assert.equal(DEX_MAX, 800);
  assert.equal(HAUL_MAX, 120);
  const ids = FISH.filter((f) => f.spots.length).map((f) => f.id);
  assert.ok(ids.length > HAUL_MAX, 'enough species to test the trip cap');
  // Legends: an old 16-entry list stays; a longer list is cut at 32 (was 16).
  const old = ids.slice(0, 16);
  assert.deepEqual(readAngling({ u: { [UID]: { legends: old } } }).angling.u[UID].legends, old);
  assert.deepEqual(readAngling({ u: { [UID]: { legends: ids.slice(0, 40) } } }).angling.u[UID].legends, ids.slice(0, 32));
  // 도감: discover stops at DEX_MAX; the reader keeps every real id.
  let life = ensureLifeMember(emptyLife(), UID, 0);
  ((life.ext ??= {})[UID] ??= {}).dex = Array.from({ length: DEX_MAX - 1 }, (_, i) => `x${i}`);
  discover(life, UID, 'crucian');
  discover(life, UID, 'carp');
  assert.equal(life.ext[UID].dex.length, DEX_MAX);
  assert.ok(life.ext[UID].dex.includes('crucian') && !life.ext[UID].dex.includes('carp'));
  const real = readLife({ ...structuredClone(ensureLifeMember(emptyLife(), UID, 0)), ext: { [UID]: { dex: ids } } });
  assert.deepEqual(real.ext[UID].dex, ids, `${ids.length} fish ids survive a read (old cap 400 → 800)`);
  // Trip catch log: 120 species read back; a new species past that is not logged, a known one still counts.
  const haul = Object.fromEntries(ids.slice(0, HAUL_MAX + 10).map((id) => [id, 1]));
  const trip = { id: 's1', dep: 1_000, fare: 0, haul };
  const read = readVoyage({ u: { [UID]: { trip } } }).voyage.u[UID].trip;
  assert.equal(Object.keys(read.haul).length, HAUL_MAX);
  const t = { id: 's1', dep: Date.now() - 60_000, fare: 0, haul: Object.fromEntries(ids.slice(0, HAUL_MAX).map((id) => [id, 1])) };
  life = ensureLifeMember(emptyLife(), UID, 0);
  life.voyage = { u: { [UID]: { trip: t } } };
  noteVoyageCatch(life, UID, ids[HAUL_MAX], Date.now());
  noteVoyageCatch(life, UID, ids[0], Date.now());
  assert.equal(t.haul[ids[HAUL_MAX]], undefined);
  assert.equal(t.haul[ids[0]], 2);
});
