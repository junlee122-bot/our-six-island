// 낚시 대확장 FX7: 새 물 ② — 여섯섬 열대 바다 (D2), 표류물 (D3), 광산 지하호수 (D4),
// 어군 거품 (D5 확인), 도감·기록 한도. handover/design/design-fishing-expansion-2026-12.md §5.
import test from 'node:test';
import assert from 'node:assert/strict';
import { FISH, FISH_BY_ID, ITEM_BY_ID, SPOT_INFO } from '../app/lounge-items.ts';
import { FISH_PROFILE } from '../app/lounge-fish-data.ts';
import { TROPIC_FISH, TROPIC_GATE } from '../app/lounge-fish-data-tropic.ts';
import { CAVE_DEEP_FLOOR, CAVE_DEEP_ONLY, CAVE_FISH, CAVE_LAKE, CAVE_LAKE_FLOORS, caveLakeDistance } from '../app/lounge-fish-data-cave.ts';
import { DRIFT_POINTS, FX7_DRIFT_KINDS } from '../app/lounge-fish-data-drift.ts';
import { DRIFTS, DRIFT_BY_ID } from '../app/lounge-fish-sights-data.ts';
import { LEGEND_STORY_BY_FISH } from '../app/lounge-fish-legend-data.ts';
import { legendRumorTags, legendStage } from '../app/lounge-fish-legend.ts';
import { FISHING_FINDS_PAINTED } from '../app/lounge-assets.ts';
import { NPCS } from '../app/lounge-npc-data.ts';
import { anglerCandidates, fishAvailable, rarityOf } from '../app/lounge-fish-engine.ts';
import { packGateOk } from '../app/lounge-fish-packs.ts';
import { BUBBLE_GAME_MIN, BUBBLE_RARE, BUBBLE_BITE } from '../app/lounge-fish-events.ts';
import { ISLE_FARE, ISLE_MS, WATERS_REJECT, driftAt, driftDay, isleAt, readFishWaters } from '../app/lounge-fish-waters.ts';
import { castReachOk, driftPointAt } from '../app/lounge-fish-reach.ts';
import { regionToNetwork } from '../app/lounge-areas.ts';
import { RESEARCH_BY_ID, ROD_FORGE_FROM } from '../app/lounge-growth-data.ts';
import { mineFloor } from '../app/lounge-mine.ts';
import { DEX_MAX, readLifeExt } from '../app/lounge-life-plus.ts';
import { seasonOfDay, weatherOf, gameHour } from '../app/lounge-calendar.ts';
import { grantBeom, kstDay, newLoungeLedger, registerWallet, spendBeom, validateLedger } from '../app/lounge-economy.ts';
import { emptyLife, ensureLifeMember, lifeAction, lifeView, readLife } from '../app/lounge-life.ts';
import { TICK_MS, botPlay } from '../app/lounge-fish-minigame.ts';

const HOUR = 3_600_000;
const DAY = 24 * HOUR;
const kst = (date, h, m = 0) => Date.parse(`${date}T00:00:00Z`) - 9 * HOUR + h * HOUR + m * 60_000;
const UID = '11111111-1111-4111-8111-111111111111';
const UID2 = '22222222-2222-4222-8222-222222222222';
const T0 = kst('2026-12-10', 12);
const NEW = [...TROPIC_FISH, ...CAVE_FISH];

/** The first KST noon from `from` whose weather passes `ok`. */
function dayWhere(ok, from = T0) {
  for (let t = from; t < from + 400 * DAY; t += DAY) if (ok(kstDay(t))) return t;
  throw new Error('no day');
}

function world(now, { rod = 4, ferry = true, level = 10 } = {}) {
  const members = [
    { id: UID, actor: 0 },
    { id: UID2, actor: 1 },
  ];
  let life = emptyLife();
  let ledger = newLoungeLedger();
  for (const m of members) {
    life = ensureLifeMember(life, m.id, m.actor);
    ledger = registerWallet(ledger, `wallet-${m.id}`);
  }
  life.flags = ['bridge', 'district-harbor', 'lift', ...(ferry ? ['ferry'] : [])];
  life.growth = {
    u: Object.fromEntries(members.map((m) => [m.id, { xp: { fish: 4500 }, tools: { rod, pickaxe: 4 } }])),
    ...(ferry ? { r: { ferry: { got: 0, mat: {}, by: {}, start: now - DAY, doneAt: now - HOUR } } } : {}),
  };
  void level;
  const s = { life, ledger, members, now };
  s.act = (m, a, at = s.now) => {
    const next = lifeAction(s.life, s.ledger, m, a, at);
    s.life = next.life;
    s.ledger = next.ledger;
    validateLedger(s.ledger);
    return next;
  };
  s.fails = (m, a, at, message) => assert.throws(() => s.act(m, a, at), (e) => e.message === message);
  s.view = (m, at = s.now) => lifeView(s.life, m.id, m.actor, at);
  /** Sets a wallet through the ledger (grant up, spend down), so its totals stay whole. */
  s.fund = (m, n) => {
    const w = `wallet-${m.id}`,
      have = s.ledger.accounts[w] ?? 0;
    if (n > have) s.ledger = grantBeom(s.ledger, w, n - have, `test-fund-${m.id}-${++s.life.seq}`, s.now);
    else if (n < have) s.ledger = spendBeom(s.ledger, w, have - n, `test-fund-${m.id}-${++s.life.seq}`, s.now);
  };
  s.floor = (m, floor) => {
    s.life.growth.u[m.id].mine = { at: floor, deep: 20 };
  };
  /** One cast, played out by the reference player. Returns [fish, landAt, sign]. */
  s.fish = (m, at, spot) => {
    s.act(m, { kind: 'anglerCast', spot }, at);
    const cast = s.view(m, at).angling.me.cast;
    const hookAt = cast.biteAt + 100;
    s.act(m, { kind: 'anglerHook', token: cast.token, easy: true }, hookAt);
    const fight = s.view(m, hookAt).angling.me.fight;
    if (!fight) {
      const last = s.view(m, hookAt).angling.me.last;
      return [null, hookAt, last?.sign ?? null];
    }
    const play = botPlay(fight.setup);
    const landAt = hookAt + play.result.ticks * TICK_MS + 50;
    s.act(m, { kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
    const last = s.view(m, landAt).angling.me.last;
    return [last.ok ? last.fish : null, landAt, null];
  };
  return s;
}

// ------------------------------------------------------------ data
test('new species: 20 reef + 2 reef legends, 8 cave + 1 cave legend; unique, priced inside their rarity, donatable, with fight profiles', () => {
  assert.equal(TROPIC_FISH.filter((f) => f.weight > 1).length, 20);
  assert.equal(TROPIC_FISH.filter((f) => f.weight <= 1).length, 2);
  assert.equal(CAVE_FISH.filter((f) => f.weight > 1).length, 8);
  assert.equal(CAVE_FISH.filter((f) => f.weight <= 1).length, 1);
  const ids = FISH.map((f) => f.id),
    names = FISH.map((f) => f.name);
  assert.equal(new Set(ids).size, ids.length);
  assert.equal(new Set(names).size, names.length);
  for (const want of ['쏠종개', '나비고기', '청줄돔', '바라쿠다', '동굴 장님고기', '발광 새우']) assert.ok(names.includes(want), want);
  const old = FISH.filter((f) => !NEW.some((n) => n.id === f.id) && f.spots.length && f.sell > 0);
  for (const f of NEW) {
    assert.ok(ITEM_BY_ID[f.id]?.museum, `${f.id} can be donated`);
    assert.ok(FISH_PROFILE[f.id], `${f.id} has a fight profile`);
    const band = old.filter((o) => rarityOf(o) === rarityOf(f)).map((o) => o.sell);
    assert.ok(f.sell >= Math.min(...band) && f.sell <= Math.max(...band), `${f.id} ${f.sell} in ${Math.min(...band)}–${Math.max(...band)}`);
  }
  // Only their own water (the harbor and ice copies never pick them up).
  for (const f of TROPIC_FISH) assert.deepEqual(FISH_BY_ID[f.id].spots, ['tropic']);
  for (const f of CAVE_FISH) assert.deepEqual(FISH_BY_ID[f.id].spots, ['cave']);
  // Legends: weight 1, seasons [] (season on the profile), skill and rod gates; one wants the 5단계 rod.
  for (const id of ['sunsetmarlin', 'coralqueen', 'crystaldragon']) {
    assert.equal(rarityOf(FISH_BY_ID[id]), 'legend');
    assert.deepEqual(FISH_BY_ID[id].seasons, []);
    assert.ok(FISH_PROFILE[id].season && FISH_PROFILE[id].legend.level >= 8);
  }
  assert.equal(FISH_PROFILE.sunsetmarlin.legend.rod, 5);
  // 5단계 reasons: two reef fish are gated on it too.
  assert.ok(Object.values(TROPIC_GATE).every((g) => g.rod === 5) && Object.keys(TROPIC_GATE).length >= 2);
  assert.ok(!packGateOk('humphead', 4) && packGateOk('humphead', 5));
});

test('spots: 여섯섬 바다 needs the ferry research and a 4단계 rod; the 지하호수 the 광산 승강기; lakes on two floors of 11–20', () => {
  assert.equal(SPOT_INFO.tropic.flag, 'ferry');
  assert.equal(SPOT_INFO.tropic.rod, 4);
  assert.equal(SPOT_INFO.cave.flag, 'lift');
  assert.equal(CAVE_LAKE_FLOORS.length, 2);
  assert.ok(CAVE_LAKE_FLOORS.every((f) => f >= 11 && f <= 20));
  assert.ok(CAVE_LAKE_FLOORS.includes(CAVE_DEEP_FLOOR));
  // The pool keeps clear of every rock and ladder the floor can roll, on every day and template.
  for (let day = 20_000; day < 20_060; day++)
    for (const floor of CAVE_LAKE_FLOORS) {
      const f = mineFloor(day, floor, true);
      for (const r of f.rocks) assert.ok(Math.hypot(r.x - CAVE_LAKE.x, r.z - CAVE_LAKE.z) > CAVE_LAKE.r + 0.3, `rock ${r.x},${r.z} on ${floor}`);
      assert.ok(Math.hypot(f.ladder.x - CAVE_LAKE.x, f.ladder.z - CAVE_LAKE.z) > CAVE_LAKE.r + 0.5);
      for (const p of f.pillars) assert.ok(Math.hypot(p.x - CAVE_LAKE.stand.x, p.z - CAVE_LAKE.stand.z) > p.r + 0.4);
    }
  assert.equal(caveLakeDistance(CAVE_LAKE.stand), 0);
  // V7 is live now and opens the 4·5단계 rod at the forge.
  assert.equal(RESEARCH_BY_ID.ferry.live, true);
  assert.equal(ROD_FORGE_FROM, 4);
});

test('표류물: ten new kinds in the 수첩 list after the bottle; the crate is the painted driftcrate; rewards are goods the village has', () => {
  assert.equal(FX7_DRIFT_KINDS.length, 10);
  assert.equal(DRIFTS[0].id, 'bottle');
  assert.deepEqual(DRIFTS.slice(1).map((d) => d.id), FX7_DRIFT_KINDS.map((d) => d.id));
  assert.ok(!FX7_DRIFT_KINDS.some((d) => d.id === 'bottle'), 'the bottle stays FX3 (a fishing find)');
  assert.ok(DRIFT_BY_ID.driftcrate && FISHING_FINDS_PAINTED.driftcrate);
  assert.ok(FX7_DRIFT_KINDS.some((d) => d.name === '난파선 상자') && FX7_DRIFT_KINDS.some((d) => d.name === '오래된 지도 조각'));
  for (const d of FX7_DRIFT_KINDS) {
    for (const id of Object.keys(d.reward.items ?? {})) assert.ok(ITEM_BY_ID[id], `${d.id} gives ${id}`);
    assert.ok((d.reward.beom ?? 0) <= 600, `${d.id}: a little 범 at most (design §8)`);
  }
  // Expected value of one pickup stays tiny (≤ 300범 worth).
  const total = FX7_DRIFT_KINDS.reduce((s, d) => s + d.weight, 0);
  const ev = FX7_DRIFT_KINDS.reduce((s, d) => s + d.weight * ((d.reward.beom ?? 0) + Object.entries(d.reward.items ?? {}).reduce((v, [id, n]) => v + n * ITEM_BY_ID[id].sell, 0)), 0) / total;
  assert.ok(ev <= 300, `ev ${ev}`);
});

test('legend chain: the three new legends have stories, tellers who exist, rumor tiers and the 수첩 clue', () => {
  const tellers = { sunsetmarlin: ['captain', 'rose'], coralqueen: ['nilah'], crystaldragon: ['ornn', 'volibas'] };
  for (const [fish, npcs] of Object.entries(tellers)) {
    const story = LEGEND_STORY_BY_FISH[fish];
    assert.ok(story, fish);
    assert.deepEqual([...story.npcs], npcs);
    for (const n of npcs) {
      assert.ok(NPCS[n], n);
      assert.ok(story.talks[n]?.replies.length >= 2);
      for (const r of story.talks[n].replies) assert.ok(r.say.length <= 30, r.say);
    }
    assert.ok(story.clue && story.sign);
  }
  // A guild 장인 hears the 노을 청새치; nobody without rank hears it.
  const s = world(T0);
  assert.ok(!legendRumorTags(s.life, UID).includes('@rumor-sunsetmarlin'));
  assert.equal(legendStage(s.life, UID, 'crystaldragon'), 'rumor');
});

// ------------------------------------------------------------ 여섯섬 항로 배
test('여섯섬 배: locked before V7, needs a 4단계 rod, pays the fare once a day, never in a storm; the reef bites only while aboard', () => {
  const sunny = dayWhere((d) => weatherOf(d) !== 'storm' && weatherOf(d - 1) !== 'storm');
  const locked = world(sunny, { ferry: false }),
    [la] = locked.members;
  locked.fund(la, 100_000);
  locked.fails(la, { kind: 'isleSail' }, sunny, WATERS_REJECT.locked);
  const weak = world(sunny, { rod: 3 }),
    [wa] = weak.members;
  weak.fund(wa, 100_000);
  weak.fails(wa, { kind: 'isleSail' }, sunny, WATERS_REJECT.rod);

  const s = world(sunny),
    [a, b] = s.members;
  s.fails(a, { kind: 'anglerCast', spot: 'tropic' }, sunny, WATERS_REJECT.notIsle);
  s.fund(a, 0);
  s.fails(a, { kind: 'isleSail' }, sunny, WATERS_REJECT.balance);
  s.fund(a, 100_000);
  s.act(a, { kind: 'isleSail' }, sunny);
  assert.equal(s.ledger.accounts[`wallet-${a.id}`], 100_000 - ISLE_FARE);
  const v = s.view(a, sunny).fishWaters.isle;
  assert.ok(v.open && v.rodOk && v.sailedToday && v.trip && v.trip.end === sunny + ISLE_MS);
  s.fails(a, { kind: 'isleSail' }, sunny + 1000, WATERS_REJECT.aboard);
  // A friend who did not board cannot fish the reef.
  s.fails(b, { kind: 'anglerCast', spot: 'tropic' }, sunny + 1000, WATERS_REJECT.notIsle);
  // Aboard: reef fish land (and only reef fish).
  const seen = new Set();
  let t = sunny + 1000;
  for (let i = 0; i < 40 && t < sunny + ISLE_MS - 60_000; i++) {
    const [fish, landAt] = s.fish(a, t, 'tropic');
    if (fish) seen.add(fish);
    t = landAt + 3_000;
  }
  assert.ok(seen.size >= 5, [...seen].join());
  assert.ok([...seen].every((id) => FISH_BY_ID[id].spots.includes('tropic')), [...seen].join());
  assert.ok(s.view(a, t).fishWaters.isle.trip.casts >= 10);
  // 돌아오기: the trip ends, the reef closes, the same day stays used.
  s.act(a, { kind: 'isleLeave' }, t);
  assert.equal(isleAt(s.life, a.id, t + 1), null);
  s.fails(a, { kind: 'anglerCast', spot: 'tropic' }, t + 1000, WATERS_REJECT.notIsle);
  s.fails(a, { kind: 'isleSail' }, t + 2000, WATERS_REJECT.today);
  s.fails(a, { kind: 'isleLeave' }, t + 2000, WATERS_REJECT.none);
  // Next day: sails again (unless storm).
  const next = dayWhere((d) => weatherOf(d) !== 'storm', sunny + DAY);
  s.act(a, { kind: 'isleSail' }, next);
  assert.ok(isleAt(s.life, a.id, next + 1));
  // The trip ends on its own after ISLE_MS.
  assert.equal(isleAt(s.life, a.id, next + ISLE_MS), null);
  // Storm: 결항.
  const storm = dayWhere((d) => weatherOf(d) === 'storm', next + DAY);
  s.fails(a, { kind: 'isleSail' }, storm, WATERS_REJECT.storm);
});

test('reef: the 5단계 rod opens the rarest two; a 4단계 rod never hooks them', () => {
  const t = dayWhere((d) => weatherOf(d) === 'rain');
  const ctx = (rod) => ({ season: seasonOfDay(kstDay(t)), weather: 'rain', now: t, level: 10, rod, caught: [], events: [] });
  const at4 = anglerCandidates('tropic', ctx(4)).map((f) => f.id),
    at5 = anglerCandidates('tropic', ctx(5)).map((f) => f.id);
  assert.ok(!at4.includes('giantgrouper') && !at4.includes('humphead'));
  assert.ok(at5.includes('giantgrouper'), at5.join());
  // The sunset legend's rod gate.
  const marlin = FISH_BY_ID.sunsetmarlin;
  const summerSunset = { season: 'summer', weather: 'sunny', now: 0, level: 10, rod: 4, caught: [] };
  for (let h = 0; h < 48; h++) {
    const now = T0 + h * 150_000;
    if (gameHour(now) === 18) {
      assert.equal(fishAvailable(marlin, { ...summerSunset, now }), false);
      assert.equal(fishAvailable(marlin, { ...summerSunset, now, rod: 5 }), true);
      break;
    }
  }
});

// ------------------------------------------------------------ 지하호수
test('지하호수: only on a lake floor; the shallow lake keeps the deep fish away; every cave species can bite', () => {
  const s = world(T0),
    [a] = s.members;
  s.fails(a, { kind: 'anglerCast', spot: 'cave' }, T0, WATERS_REJECT.notLake);
  s.floor(a, 12);
  s.fails(a, { kind: 'anglerCast', spot: 'cave' }, T0, WATERS_REJECT.notLake);
  assert.equal(s.view(a).fishWaters.lake, false);
  s.floor(a, 13);
  assert.equal(s.view(a).fishWaters.lake, true);
  const shallow = new Set();
  let t = T0;
  for (let i = 0; i < 60; i++) {
    const [fish, landAt] = s.fish(a, t, 'cave');
    if (fish) shallow.add(fish);
    t = landAt + 3_000;
  }
  assert.ok(shallow.size >= 4, [...shallow].join());
  assert.ok([...shallow].every((id) => FISH_BY_ID[id].spots.includes('cave')));
  assert.ok(![...shallow].some((id) => CAVE_DEEP_ONLY.includes(id)), [...shallow].join());
  s.floor(a, CAVE_DEEP_FLOOR);
  const deep = new Set();
  for (let i = 0; i < 120; i++) {
    const [fish, landAt] = s.fish(a, t, 'cave');
    if (fish) deep.add(fish);
    t = landAt + 3_000;
  }
  assert.ok(deep.has('gemeel') || deep.has('olm'), [...deep].join());
});

// ------------------------------------------------------------ 표류물
test('표류물: only the day after a storm; each friend picks each point once; goods land, the 수첩 counts, the ledger balances', () => {
  const drift = dayWhere((d) => driftDay(d));
  const calm = dayWhere((d) => !driftDay(d));
  const s = world(calm),
    [a, b] = s.members;
  s.fails(a, { kind: 'driftPick', point: 'w' }, calm, WATERS_REJECT.noDrift);
  assert.equal(s.view(a, calm).fishWaters.drift.on, false);
  s.fails(a, { kind: 'driftPick', point: 'nowhere' }, drift, WATERS_REJECT.point);
  s.fails(a, { kind: 'driftPick' }, drift, WATERS_REJECT.point);
  const view = s.view(a, drift).fishWaters.drift;
  assert.equal(view.on, true);
  assert.equal(view.points.length, DRIFT_POINTS.length);
  const before = s.ledger.accounts[`wallet-${a.id}`] ?? 0;
  let beom = 0;
  for (const p of DRIFT_POINTS) {
    const kind = FX7_DRIFT_KINDS.find((d) => d.id === driftAt(kstDay(drift), p.id, a.id));
    const inv = { ...(s.life.ext?.[a.id]?.inv ?? {}) };
    s.act(a, { kind: 'driftPick', point: p.id }, drift);
    for (const [id, n] of Object.entries(kind.reward.items ?? {})) assert.equal(s.life.ext[a.id].inv[id], (inv[id] ?? 0) + n, `${kind.id} ${id}`);
    beom += kind.reward.beom ?? 0;
    assert.ok(s.life.angling.u[a.id].flot[kind.id], `${kind.id} in the 수첩`);
    s.fails(a, { kind: 'driftPick', point: p.id }, drift + 1000, WATERS_REJECT.picked);
  }
  assert.equal(s.ledger.accounts[`wallet-${a.id}`] ?? 0, before + beom);
  assert.ok(s.view(a, drift).fishWaters.drift.points.every((p) => p.got));
  // The other friend has their own copy (no race), and the news says it once.
  s.act(b, { kind: 'driftPick', point: 'w' }, drift + 2000);
  assert.equal(s.life.news.flatMap((d) => d.lines).filter((l) => l.key === `drift:${kstDay(drift)}`).length, 1);
  // Next day: what was picked is forgotten (no drift unless another storm).
  assert.ok(s.view(a, drift + DAY).fishWaters.drift.points.every((p) => !p.got));
});

test('reach: the reef from the ferry deck only; the lake from its stand in the mine; drift points stamped from my position', () => {
  const deck = { x: 0, y: 0 };
  assert.equal(castReachOk('tropic', 'offshore', deck), true);
  assert.equal(castReachOk('tropic', 'harbor', deck), false);
  const stand = regionToNetwork('mine', CAVE_LAKE.stand),
    far = regionToNetwork('mine', { x: -6, z: -5 });
  assert.equal(castReachOk('cave', 'mine', stand), true);
  assert.equal(castReachOk('cave', 'mine', far), false);
  assert.equal(castReachOk('cave', 'village', stand), false);
  for (const p of DRIFT_POINTS) assert.equal(driftPointAt('harbor', regionToNetwork('harbor', p)), p.id);
  assert.equal(driftPointAt('harbor', regionToNetwork('harbor', { x: 0, z: -15 })), null);
  assert.equal(driftPointAt('village', regionToNetwork('harbor', DRIFT_POINTS[0])), null);
});

// ------------------------------------------------------------ saves, caps, D5
test('saves: old worlds read as before; fishWaters keeps trips and today’s picks and drops junk', () => {
  assert.deepEqual(readFishWaters(undefined), {});
  assert.deepEqual(readFishWaters({ u: { nope: { isle: { dep: 1, fare: 1 } } } }), {});
  const r = readFishWaters({ u: { [UID]: { isle: { dep: 5, fare: ISLE_FARE, left: 9, n: 3, x: 1 }, drift: { day: 7, got: ['w', 'w', 'zz', 'e'] } } } });
  assert.deepEqual(r.fishWaters.u[UID], { isle: { dep: 5, fare: ISLE_FARE, left: 9, n: 3 }, drift: { day: 7, got: ['w', 'e'] } });
  const s = world(T0);
  s.fund(s.members[0], 50_000);
  s.act(s.members[0], { kind: 'isleSail' }, dayWhere((d) => weatherOf(d) !== 'storm'));
  const round = readLife(JSON.parse(JSON.stringify(s.life)));
  assert.deepEqual(round.fishWaters, s.life.fishWaters);
});

test('caps: 도감 800, museum and village fish records keep more than 100 species', () => {
  assert.equal(DEX_MAX, 800);
  const records = Object.fromEntries(FISH.slice(0, 150).map((f) => [f.id, { actor: 0, cm: 10, at: 1 }]));
  const museum = Object.fromEntries(Object.values(ITEM_BY_ID).filter((i) => i.museum).map((i) => [i.id, { actor: 0, at: 1 }]));
  const ext = readLifeExt({ records, museum });
  assert.equal(Object.keys(ext.records).length, 150);
  assert.equal(Object.keys(ext.museum).length, Object.keys(museum).length);
});

test('D5 어군 거품 is in (FX5): 10 game minutes, quicker bites, rare ×1.5', () => {
  assert.equal(BUBBLE_GAME_MIN, 10);
  assert.equal(BUBBLE_RARE, 1.5);
  assert.ok(BUBBLE_BITE > 1);
});
