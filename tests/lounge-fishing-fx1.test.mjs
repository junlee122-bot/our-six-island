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
import { ICE_FISH } from '../app/lounge-fish-data-ice.ts';
import { EVENT_FISH, EVENT_GATE } from '../app/lounge-fish-data-event.ts';
import { LEGEND_EVENT_GATE } from '../app/lounge-fish-data-legend.ts';
import { TROPIC_GATE } from '../app/lounge-fish-data-tropic.ts';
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
  // Later FX packs (boss, ice, …) register after these two.
  assert.deepEqual(FISH_PACKS.map((p) => p.id).slice(0, 2), ['fresh', 'sea']);
  assert.deepEqual(PACK_FISH.slice(0, FRESH_FISH.length + SEA_FISH.length).map((f) => f.id), [...FRESH_FISH, ...SEA_FISH].map((f) => f.id));
  assert.deepEqual(PACK_FISH.map((f) => f.id), FISH_PACKS.flatMap((p) => p.fish.map((f) => f.id)));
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
  // Gates: the registry and the old freshwater helper agree (FX5 adds the event gates).
  // FX7 adds the 여섯섬 바다 rod-5 gates.
  assert.deepEqual(PACK_GATE, { ...FISH_GATE, ...EVENT_GATE, ...LEGEND_EVENT_GATE, ...TROPIC_GATE });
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

// ------------------------------------------------------------ shore position + busy lock (cloud)
import { newLoungeLedger } from '../app/lounge-economy.ts';
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';
import { FISH_STAND } from '../app/lounge-village-spots.ts';
import { villageToNetwork } from '../app/lounge-village-layout.ts';
import { regionToNetwork } from '../app/lounge-areas.ts';
import { HARBOR_SPOTS } from '../app/lounge-harbor-layout.ts';
import { CAST_REJECT, CAST_SLACK, castReachOk } from '../app/lounge-fish-reach.ts';
import { fishingBusy } from '../app/lounge-fish-engine.ts';

const NOON = Date.UTC(2026, 8, 24, 3);
function cloud(now0 = NOON) {
  const s = { w: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} }, now: now0 };
  const p = { id: crypto.randomUUID(), actor: 0, username: ACCOUNT_IDS[0], connection: crypto.randomUUID(), sequence: 0, epoch: 0, code: '' };
  s.p = p;
  s.run = async (op, extra = {}) => {
    const command = {
      op,
      connection: p.connection,
      ...(p.code ? { code: p.code } : {}),
      ...(!['read', 'wallet'].includes(op) ? { requestId: crypto.randomUUID(), sequence: ++p.sequence } : {}),
      ...(['open', 'join'].includes(op) ? { epoch: p.epoch } : {}),
      ...extra,
    };
    const r = cloudTransition(s.w, p, command, await commandHash(command), s.now);
    s.w = r.state;
    p.epoch = r.response.epoch;
    if (r.response.code) p.code = r.response.code;
    return r.response;
  };
  s.act = (action) => s.run('action', { action });
  s.at = (x, z) => s.act({ kind: 'move', ...villageToNetwork({ x, z }) });
  s.me = () => s.w.rooms[p.code].snapshot.players.find((x) => x.id === p.id);
  return s;
}

test('shore casts: the server checks the line reaches that water from where I last stood', async () => {
  const s = cloud();
  assert.equal((await s.run('open')).ok, true);
  s.w.life.flags = [...(s.w.life.flags ?? []), 'district-harbor', 'bridge'];
  const river = FISH_STAND.river;
  // The hall is not a shore.
  assert.equal((await s.act({ kind: 'anglerCast', spot: 'river' })).error, CAST_REJECT);
  // Far from any water: refused with the shore message, nothing stored.
  assert.equal((await s.act({ kind: 'area', area: 'village', x: 50, y: 60 })).ok, true);
  const far = await s.act({ kind: 'anglerCast', spot: 'river' });
  assert.equal(far.ok, false);
  assert.equal(far.error, CAST_REJECT);
  assert.equal(s.w.life.angling?.u?.[s.p.id]?.cast, undefined);
  // At the river stand: accepted. A step behind (inside the slack) also counts.
  assert.equal((await s.at(river.x, river.z)).ok, true);
  const ok = await s.act({ kind: 'anglerCast', spot: 'river' });
  assert.equal(ok.ok, true, ok.error);
  const token = s.w.life.angling.u[s.p.id].cast.token;
  // Busy: the server holds moves, area changes and the portal until the cast ends (FX1 lock).
  assert.equal(fishingBusy(s.w.life, s.p.id, s.now), true);
  const held = await s.act({ kind: 'move', x: 40, y: 60 });
  assert.equal(held.ok, false);
  assert.match(held.error, /낚시를 마치거나 취소한 뒤/);
  assert.equal((await s.act({ kind: 'area', area: 'harbor' })).ok, false);
  // Cancelling frees me again.
  assert.equal((await s.act({ kind: 'anglerCancel', token })).ok, true);
  assert.equal(fishingBusy(s.w.life, s.p.id, s.now), false);
  assert.equal((await s.at(river.x, river.z - (1.2 + CAST_SLACK) + 0.5)).ok, true);
  s.now += 60_000;
  assert.equal((await s.act({ kind: 'anglerCast', spot: 'river' })).ok, true, 'a step behind the stand is inside the slack');
  // The wrong water from here: the pond is across the village.
  s.now += 120_000;
  assert.equal((await s.act({ kind: 'anglerCast', spot: 'pond' })).error, CAST_REJECT);
  // 항구 구역: the pier needs a pier stand, not the breakwater's.
  s.now += 120_000;
  const pier = HARBOR_SPOTS.find((x) => x.id === 'pier-end'),
    bw = HARBOR_SPOTS.find((x) => x.id === 'bw-end');
  assert.equal((await s.act({ kind: 'area', area: 'harbor', ...regionToNetwork('harbor', bw.stand) })).ok, true);
  assert.equal((await s.act({ kind: 'anglerCast', spot: 'pier' })).error, CAST_REJECT);
  assert.equal((await s.act({ kind: 'anglerCast', spot: 'breakwater' })).ok, true);
  s.now += 120_000;
  assert.equal((await s.act({ kind: 'move', ...regionToNetwork('harbor', pier.stand) })).ok, true);
  assert.equal((await s.act({ kind: 'anglerCast', spot: 'pier' })).ok, true);
  // A hub spot is never cast from the harbor.
  assert.equal(castReachOk('river', 'harbor', regionToNetwork('harbor', pier.stand)), false);
});

test('shore reach: every stand works, the slack is bounded, other areas never count', () => {
  for (const [spot, at] of Object.entries(FISH_STAND)) {
    assert.equal(castReachOk(spot, 'village', villageToNetwork(at)), true, `${spot} stand`);
    assert.equal(castReachOk(spot, 'market', villageToNetwork(at)), false, `${spot} only in the village`);
  }
  for (const h of HARBOR_SPOTS) {
    assert.equal(castReachOk(h.spot, 'harbor', regionToNetwork('harbor', h.stand)), true, h.id);
    const away = { x: h.stand.x - (h.reach + CAST_SLACK + 1), z: h.stand.z };
    assert.equal(castReachOk(h.spot, 'harbor', regionToNetwork('harbor', away)), false, `${h.id} too far`);
  }
  // The pond: from its rim plus reach and slack, not beyond.
  const pond = FISH_STAND.pond;
  assert.equal(castReachOk('pond', 'village', villageToNetwork({ x: pond.x, z: pond.z + CAST_SLACK + 3 })), false);
  assert.equal(castReachOk('offshore', 'offshore', { x: 50, y: 50 }), true);
  assert.equal(castReachOk('offshore', 'harbor', { x: 50, y: 50 }), false);
  assert.equal(castReachOk('river', 'village', { x: NaN, y: 50 }), false);
});

// ------------------------------------------------------------ 쉬운 손맛
import { lifeAction, lifeView } from '../app/lounge-life.ts';
import { registerWallet, validateLedger } from '../app/lounge-economy.ts';
import { EASY_BAR, EASY_LOSS_CUT, TICK_MS, botPlay, easySetup, replayTrace } from '../app/lounge-fish-minigame.ts';
import { CUP_POINTS, EASY_CUP, catchQuality, cupScore, sizePct } from '../app/lounge-fish-engine.ts';
const CUP_POINTS_OF = (f) => CUP_POINTS[rarityOf(f)];
import { DEFAULT_SETTINGS, readSettings } from '../app/lounge-settings.ts';

function lifeWorld() {
  const m = { id: UID, actor: 0 };
  const s = { life: ensureLifeMember(emptyLife(), m.id, m.actor), ledger: registerWallet(newLoungeLedger(), `wallet-${m.id}`), m };
  s.act = (a, now) => {
    const next = lifeAction(s.life, s.ledger, m, a, now);
    s.life = next.life;
    s.ledger = next.ledger;
    validateLedger(s.ledger);
    return next;
  };
  s.view = (now) => lifeView(s.life, m.id, m.actor, now).angling.me;
  return s;
}
/** Cast (optionally easy) → hook (optionally overriding) → the reference player → land. */
function fishEasy(s, at, castEasy, hookEasy) {
  s.act({ kind: 'anglerCast', spot: 'pond', ...(castEasy !== undefined ? { easy: castEasy } : {}) }, at);
  const cast = s.view(at).cast;
  const hookAt = cast.biteAt + 120;
  s.act({ kind: 'anglerHook', token: cast.token, ...(hookEasy !== undefined ? { easy: hookEasy } : {}) }, hookAt);
  const fight = s.view(hookAt).fight;
  const play = botPlay(fight.setup);
  const landAt = hookAt + play.result.ticks * TICK_MS + 50;
  s.act({ kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
  return { setup: fight.setup, play, last: s.view(landAt).last, landAt };
}

test('쉬운 손맛: wider zone and gentler loss in the stored setup; the server replay matches the client', () => {
  // The same fight, normal and easy: only bar, loss and the flag change.
  const base = { seed: 12345, behaviour: 'dart', difficulty: 70, bar: 3_100, gain: 42, loss: 53, treasure: null };
  const easy = easySetup(base);
  assert.equal(easy.bar, Math.round(3_100 * EASY_BAR));
  assert.equal(easy.loss, Math.round(53 * (1 - EASY_LOSS_CUT)));
  assert.equal(easy.easy, true);
  assert.deepEqual({ ...easy, bar: base.bar, loss: base.loss, easy: undefined }, { ...base, easy: undefined });
  // A replay of the easy fight's own runs gives the client's result again.
  const play = botPlay(easy),
    again = replayTrace(easy, play.runs);
  assert.ok(again.ok);
  assert.deepEqual(again.result, play.result);
  // Through the engine: the flag rides the cast and the hook stores it.
  const s = lifeWorld();
  let t = NOON;
  for (let i = 0; i < 6; i++, t += 10 * 60_000) {
    const r = fishEasy(s, t, true);
    assert.equal(r.setup.easy, true, 'the cast flag reaches the fight');
    const local = replayTrace(r.setup, r.play.runs);
    assert.ok(local.ok);
    assert.equal(r.last.ok, local.result.caught, 'server result = client replay of the same runs');
    if (r.last.ok) assert.equal(r.last.easy, true, 'the card says 쉬운 손맛');
  }
  // The hook's flag wins over the cast's (turned on or off in between).
  t += 10 * 60_000;
  assert.equal(fishEasy(s, t, true, false).setup.easy, undefined);
  t += 10 * 60_000;
  assert.equal(fishEasy(s, t, undefined, true).setup.easy, true);
  t += 10 * 60_000;
  const plain = fishEasy(s, t);
  assert.equal(plain.setup.easy, undefined);
  assert.equal(plain.last.easy, undefined);
  // A stored easy fight survives a save read; a bad flag drops the fight.
  s.act({ kind: 'anglerCast', spot: 'pond', easy: true }, t + 600_000);
  const c = s.view(t + 600_000).cast;
  s.act({ kind: 'anglerHook', token: c.token }, c.biteAt + 100);
  const raw = structuredClone(s.life.angling);
  assert.equal(readAngling(raw).angling.u[UID].fight.setup.easy, true);
  raw.u[UID].fight.setup.easy = 'yes';
  assert.equal(readAngling(raw).angling.u[UID].fight, undefined);
});

test('쉬운 손맛: quality by size only (금별 at most), cup ×0.8, village records still count', () => {
  const f = FISH_BY_ID.crucian;
  const small = f.cm[0],
    mid = Math.ceil(f.cm[0] + (f.cm[1] - f.cm[0]) * 0.7),
    top = f.cm[1];
  // Perfect lifts a normal fight by one; easy does not.
  assert.equal(catchQuality(f, small, true), 1);
  assert.equal(catchQuality(f, small, true, true), 0);
  assert.equal(catchQuality(f, mid, true, true), 1);
  assert.equal(catchQuality(f, top, true, true), 2, '금별 by size');
  assert.ok(sizePct(f, mid) >= 0.6);
  assert.equal(EASY_CUP, 0.8);
  for (const cm of [small, mid, top])
    for (const perfect of [false, true])
      assert.equal(cupScore(f, cm, perfect, true), Math.round(CUP_POINTS_OF(f) * (1 + sizePct(f, cm)) * (perfect ? 1.2 : 1) * EASY_CUP));
  // Engine: an easy perfect catch keeps its size quality, scores ×0.8 and still sets the village record.
  const s = lifeWorld();
  let t = NOON,
    got = null;
  for (let i = 0; i < 20 && !got; i++, t += 10 * 60_000) {
    const r = fishEasy(s, t, true);
    if (r.last.ok && r.last.perfect) got = r;
  }
  assert.ok(got, 'a perfect easy catch');
  const fish = FISH_BY_ID[got.last.fish];
  assert.equal(got.last.quality, catchQuality(fish, got.last.cm, false), 'perfect does not raise quality');
  const full = Math.round(cupScore(fish, got.last.cm, true));
  assert.equal(got.last.cupScore, Math.round(CUP_POINTS_OF(fish) * (1 + sizePct(fish, got.last.cm)) * 1.2 * 0.8));
  assert.ok(got.last.cupScore < full);
  assert.equal(s.life.records[got.last.fish].cm >= got.last.cm, true, 'village record kept');
  // The setting: off by default, read from storage.
  assert.equal(DEFAULT_SETTINGS.easyReel, false);
  assert.equal(readSettings(JSON.stringify({ easyReel: true })).easyReel, true);
  assert.equal(readSettings(JSON.stringify({ easyReel: 'yes' })).easyReel, false);
});

// ------------------------------------------------------------ 수첩 확장 자리: 목격 / 표류물
import { noteFlot, noteSeen } from '../app/lounge-fish-engine.ts';
import { DRIFTS, FLOT_MAX, SEEN_MAX, SIGHTINGS } from '../app/lounge-fish-sights-data.ts';

test('수첩 목격 / 표류물: listed ids only, counts and caps, old saves read as before, view and tabs', () => {
  // FX3 adds 'school' (배 위 어군) after the design's first three; later FX may add more.
  assert.deepEqual(SIGHTINGS.map((s) => s.id).slice(0, 3), ['whale', 'dolphin', 'turtle']);
  assert.ok(DRIFTS.some((d) => d.id === 'bottle'));
  // Old saves (no seen / flot) keep reading the same.
  const old = { u: { [UID]: { legends: ['goldcarp'], spots: ['pond'] } } };
  assert.deepEqual(readAngling(old), { angling: { u: { [UID]: { legends: ['goldcarp'], spots: ['pond'] } } } });
  // Writers: first time true, again false, unlisted refused.
  const life = ensureLifeMember(emptyLife(), UID, 0);
  assert.equal(noteSeen(life, UID, 'whale', 1_000, 'offshore'), true);
  assert.equal(noteSeen(life, UID, 'whale', 5_000), false);
  assert.equal(noteSeen(life, UID, 'kraken', 5_000), false);
  assert.equal(noteFlot(life, UID, 'bottle', 2_000), true);
  assert.deepEqual(life.angling.u[UID].seen, { whale: { n: 2, first: 1_000, last: 5_000, spot: 'offshore' } });
  assert.deepEqual(life.angling.u[UID].flot, { bottle: { n: 1, first: 2_000, last: 2_000 } });
  // A save read normalizes: bad entries out, counts capped, last never before first.
  const raw = structuredClone(life.angling);
  raw.u[UID].seen.dolphin = { n: 1e9, first: 10, last: 3 };
  raw.u[UID].seen.kraken = { n: 1, first: 1 };
  raw.u[UID].seen.turtle = { n: 0, first: 1 };
  raw.u[UID].flot.bottle.spot = 'moon';
  const read = readAngling(raw).angling.u[UID];
  assert.deepEqual(Object.keys(read.seen).sort(), ['dolphin', 'whale']);
  assert.deepEqual(read.seen.dolphin, { n: 99_999, first: 10, last: 10 });
  assert.deepEqual(read.flot.bottle, { n: 1, first: 2_000, last: 2_000 });
  // The cap holds on read (only listed ids exist today, so the cap is far above them).
  assert.ok(SEEN_MAX >= 64 && FLOT_MAX >= 64);
  assert.ok(SIGHTINGS.length <= SEEN_MAX && DRIFTS.length <= FLOT_MAX);
  // The view carries both (empty when nothing is written yet).
  const fresh = ensureLifeMember(emptyLife(), UID, 0);
  const v = lifeView(fresh, UID, 0, NOON).angling.me;
  assert.deepEqual([v.seen, v.flot], [{}, {}]);
  assert.equal(lifeView(life, UID, 0, NOON).angling.me.seen.whale.n, 2);
  // The 수첩 has both tabs (FX3 fills them: FishTogether.tsx SeenPage / FlotPage).
  const src = fs.readFileSync(new URL('../app/lounge/FishingJournal.tsx', import.meta.url), 'utf8');
  assert.match(src, /id: 'seen', label: '목격'/);
  assert.match(src, /id: 'flot', label: '표류물'/);
  assert.match(src, /<SeenPage a=\{a\} \/>/);
  assert.match(src, /<FlotPage a=\{a\} view=\{view\} \/>/);
});
