// 낚시 대확장 FX8: 장비 깊이 (루어, 종별 표적 미끼, 대장간 찌, 낚싯대 꾸미기).
import test from 'node:test';
import assert from 'node:assert/strict';
import { emptyLife, ensureLifeMember, lifeAction, lifeView, readLife, packLife } from '../app/lounge-life.ts';
import { grantBeom, newLoungeLedger, registerWallet, validateLedger } from '../app/lounge-economy.ts';
import { FISH, FISH_BY_ID, ITEM_BY_ID } from '../app/lounge-items.ts';
import { FISHING_GEAR_PAINTED } from '../app/lounge-assets.ts';
import { TACKLES } from '../app/lounge-fish-data.ts';
import { GUILD_RANK_PTS } from '../app/lounge-fish-guild-data.ts';
import { TICK_MS, botPlay, replayTrace, FightSim } from '../app/lounge-fish-minigame.ts';
import { hash32 } from '../app/lounge-calendar.ts';
import {
  ACH_DECO,
  CALM_CUT,
  EGI_FISH,
  GEAR_ITEMS,
  GEAR_ITEM_ART,
  GEAR_RECIPES,
  LURES,
  LURE_DEFS,
  LURE_USES,
  ROD_DECO_LOOK,
  SPINNER_BAR,
  SPINNER_LOSS,
  TACKLE_CALM,
  TACKLE_TWIN,
  TARGET_MAX,
  TARGET_PER_FISH,
  TARGET_PER_ROE,
  TARGET_WEIGHT,
  TWIN_PCT,
  WORM_FISH,
  isFishGearAction,
} from '../app/lounge-fish-gear-data.ts';
import { GEAR_REJECT, canTarget, fx8Cast, fx8Hook, fx8Land, ownedDecos, readFishGear } from '../app/lounge-fish-gear.ts';
import { GUILD_DECO_NAME } from '../app/lounge-fish-guild-data.ts';
import { ROD_DECO_NAME } from '../app/lounge-fish-festival.ts';

const UIDS = [0, 1, 2].map((i) => `${i}${i}${i}${i}${i}${i}${i}${i}-1111-4111-8111-11111111111${i}`);
const T0 = Date.UTC(2026, 11, 1, 3); // 2026-12-01 12:00 KST

function world(n = 1) {
  const members = UIDS.slice(0, n).map((id, actor) => ({ id, actor }));
  let ledger = newLoungeLedger();
  let life = emptyLife();
  for (const m of members) {
    ledger = registerWallet(ledger, `wallet-${m.id}`);
    ledger = grantBeom(ledger, `wallet-${m.id}`, 100_000, `seed-${m.id}`, T0 - 1);
    life = ensureLifeMember(life, m.id, m.actor);
  }
  const s = { members, life, ledger };
  s.act = (m, a, now) => {
    const next = lifeAction(s.life, s.ledger, m, a, now);
    s.life = next.life;
    s.ledger = next.ledger;
    validateLedger(s.ledger);
    return next;
  };
  s.fails = (m, a, now, message) => assert.throws(() => s.act(m, a, now), { message });
  s.view = (m, now) => lifeView(s.life, m.id, m.actor, now);
  s.inv = (m, id) => s.life.ext?.[m.id]?.inv?.[id] ?? 0;
  s.give = (m, id, n) => {
    const x = ((s.life.ext ??= {})[m.id] ??= {});
    (x.inv ??= {})[id] = n;
  };
  s.rank = (m, r) => {
    ((s.life.fishGuild ??= {}).u ??= {})[m.id] = { ...(s.life.fishGuild.u[m.id] ?? {}), pts: GUILD_RANK_PTS[r] };
  };
  s.beom = (m) => s.ledger.accounts[`wallet-${m.id}`];
  return s;
}

// ------------------------------------------------------------ data
test('data: four lures (30 casts, painted), two new floats in TACKLES, all items registered with art', () => {
  assert.deepEqual([...LURES], ['lure-spinner', 'lure-egi', 'lure-jig', 'lure-worm']);
  assert.equal(LURE_USES, 30);
  for (const it of GEAR_ITEMS) {
    assert.ok(ITEM_BY_ID[it.id], `${it.id} is an item`);
    assert.equal(ITEM_BY_ID[it.id].sell, 0, 'gear is not sold back');
    assert.ok(Object.values(FISHING_GEAR_PAINTED).includes(GEAR_ITEM_ART[it.id]), `${it.id} has painted art`);
  }
  assert.ok(TACKLES.includes(TACKLE_CALM) && TACKLES.includes(TACKLE_TWIN));
  for (const id of [...EGI_FISH, ...WORM_FISH]) assert.ok(FISH_BY_ID[id], `${id} is a fish`);
  assert.equal(TARGET_WEIGHT, 3);
  assert.equal(CALM_CUT, 40);
  assert.equal(TWIN_PCT, 8);
  for (const r of GEAR_RECIPES) for (const n of r.needs) assert.ok(ITEM_BY_ID[n.item], `${r.id} needs ${n.item}`);
  for (const d of [...Object.keys(GUILD_DECO_NAME), ...Object.keys(ROD_DECO_NAME), ...Object.values(ACH_DECO)]) assert.ok(ROD_DECO_LOOK[d], `${d} has a look`);
  assert.ok(isFishGearAction({ kind: 'lureBuy', item: 'lure-egi', at: 'general' }));
  assert.ok(!isFishGearAction({ kind: 'anglerCast' }));
});

test('표적 미끼: legends, 대물, 사건 어종 and 통발 catches cannot be targeted', () => {
  const legend = FISH.find((f) => f.weight <= 1);
  assert.ok(legend && !canTarget(legend.id));
  assert.ok(!canTarget('bossmandarin'));
  assert.ok(!canTarget('starsaury'));
  assert.ok(!canTarget('nope'));
  assert.ok(canTarget('carp') && canTarget('squid'));
});

// ------------------------------------------------------------ lures
test('lureBuy: the fishing counter only, 조합 장비 단계 gates each lure, the price leaves the wallet', () => {
  const s = world(1);
  const [a] = s.members;
  s.fails(a, { kind: 'lureBuy', item: 'lure-spinner', at: 'general' }, T0, GEAR_REJECT.lureTier);
  s.rank(a, 1);
  s.fails(a, { kind: 'lureBuy', item: 'lure-spinner', at: 'fishmarket' }, T0, GEAR_REJECT.lureShop);
  const before = s.beom(a);
  s.act(a, { kind: 'lureBuy', item: 'lure-spinner', n: 2, at: 'general' }, T0);
  assert.equal(s.inv(a, 'lure-spinner'), 2);
  assert.equal(before - s.beom(a), LURE_DEFS['lure-spinner'].price * 2);
  s.fails(a, { kind: 'lureBuy', item: 'lure-egi', at: 'general' }, T0, GEAR_REJECT.lureTier);
  s.fails(a, { kind: 'lureBuy', item: 'lure-worm', n: 9, at: 'general' }, T0, GEAR_REJECT.invalid);
  s.fails(a, { kind: 'lureBuy', item: 'bait', at: 'general' }, T0, GEAR_REJECT.invalid);
  // Once the harbor opens the lures move to the 어시장.
  s.life.flags = [...(s.life.flags ?? []), 'district-harbor'];
  s.fails(a, { kind: 'lureBuy', item: 'lure-worm', at: 'general' }, T0, GEAR_REJECT.lureShop);
  s.rank(a, 3);
  s.act(a, { kind: 'lureBuy', item: 'lure-jig', at: 'fishmarket' }, T0);
  assert.equal(s.inv(a, 'lure-jig'), 1);
  const v = s.view(a, T0).fishGear;
  assert.equal(v.shop, 'fishmarket');
  assert.ok(LURES.every((id) => v.tier >= LURE_DEFS[id].tier), 'every lure is open at this rank');
});

test('lure slot: equip from the bag, worn one cast at a time, gone after 30 casts; unused comes back', () => {
  const s = world(1);
  const [a] = s.members;
  s.give(a, 'lure-worm', 2);
  s.act(a, { kind: 'lureSet', item: 'lure-worm' }, T0);
  assert.equal(s.inv(a, 'lure-worm'), 1);
  assert.deepEqual(s.view(a, T0).fishGear.lure, { id: 'lure-worm', uses: LURE_USES });
  // Taking it off unused gives it back.
  s.act(a, { kind: 'lureSet', item: null }, T0 + 1);
  assert.equal(s.inv(a, 'lure-worm'), 2);
  s.act(a, { kind: 'lureSet', item: 'lure-worm' }, T0 + 2);
  let at = T0 + 10;
  for (let i = 0; i < LURE_USES; i++) {
    s.act(a, { kind: 'anglerCast', spot: 'pond' }, at);
    const tok = s.view(a, at).angling.me.cast.token;
    s.act(a, { kind: 'anglerCancel', token: tok }, at + 1);
    at += 1_000;
    if (i === 0) assert.equal(s.view(a, at).fishGear.lure.uses, LURE_USES - 1);
  }
  assert.equal(s.view(a, at).fishGear.lure, null, 'worn out');
  assert.equal(s.inv(a, 'lure-worm'), 1);
  s.fails(a, { kind: 'lureSet', item: 'lure-jig' }, at, GEAR_REJECT.lure);
});

test('lure weights: 에기 ×2 on 두족류, 웜 ×2 on 배스·쏘가리류, 지그 on big 먼바다 fish only', () => {
  const s = world(1);
  const [a] = s.members;
  const g = (lure, spot = 'harbor') => {
    s.life.fishGear = { u: { [a.id]: { l: { id: lure, uses: 5 } } } };
    return fx8Cast(s.life, a.id, spot, undefined, 'tok1');
  };
  let w = g('lure-egi');
  assert.equal(w(FISH_BY_ID.squid), 2);
  assert.equal(w(FISH_BY_ID.beka), 2);
  assert.equal(w(FISH_BY_ID.carp), 1);
  w = g('lure-worm', 'lake');
  assert.equal(w(FISH_BY_ID.blackbass), 2);
  assert.equal(w(FISH_BY_ID.mandarin), 2);
  assert.equal(w(FISH_BY_ID.squid), 1);
  const big = FISH.find((f) => f.spots.includes('offshore') && f.cm[1] >= 80 && f.weight > 1);
  const small = FISH.find((f) => f.spots.includes('offshore') && f.cm[1] < 80 && f.weight > 1);
  w = g('lure-jig', 'offshore');
  assert.ok(w(big) > 1);
  if (small) assert.equal(w(small), 1);
  assert.equal(g('lure-jig', 'harbor')(big), 1, 'ashore the jig does nothing');
  assert.equal(s.life.fishGear.u[a.id].c.l, 'lure-jig', 'the hook knows the lure of this cast');
});

test('스피너 and 고요 찌: stored in the fight setup, so the server replay agrees with the client', () => {
  const s = world(1);
  const [a] = s.members;
  const base = { seed: 123, behaviour: 'dart', difficulty: 60, bar: 2_800, gain: 42, loss: 50, treasure: null, sway: 300 };
  s.life.fishGear = { u: { [a.id]: { c: { t: 'tk', l: 'lure-spinner' } } } };
  const spun = fx8Hook(s.life, a.id, 'tk', [], base);
  assert.equal(spun.bar, Math.round(2_800 * SPINNER_BAR));
  assert.equal(spun.loss, Math.round(50 * SPINNER_LOSS));
  assert.deepEqual(fx8Hook(s.life, a.id, 'other', [], base), base, 'another cast: no spinner');
  assert.deepEqual(fx8Hook(s.life, a.id, 'tk', [], { ...base, behaviour: 'calm' }).bar, 2_800, 'only darting fish');
  const calm = fx8Hook(s.life, a.id, 'x', [TACKLE_CALM], base);
  assert.equal(calm.calm, CALM_CUT);
  assert.equal(calm.sway, 180);
  // Same runs → same result on both sides, with and without calm.
  for (const setup of [base, calm, spun]) {
    const play = botPlay(setup);
    const check = replayTrace(setup, play.runs);
    assert.ok(check.ok);
    assert.deepEqual(check.result, play.result);
  }
  // Without the field the fish moves exactly as before (old fights replay unchanged).
  const a1 = new FightSim(base),
    a2 = new FightSim({ ...base, calm: 0 });
  for (let i = 0; i < 300; i++) assert.deepEqual(a1.step(i % 7 < 3), a2.step(i % 7 < 3));
});

test('고요 찌 through the engine: hook stores calm, the land replays and the save keeps it', () => {
  const s = world(1);
  const [a] = s.members;
  s.give(a, TACKLE_CALM, 1);
  s.life.growth = { u: { [a.id]: { tools: { rod: 3 } } } };
  s.act(a, { kind: 'anglerTackle', slot: 0, item: TACKLE_CALM }, T0);
  s.act(a, { kind: 'anglerCast', spot: 'pond' }, T0 + 10);
  const cast = s.view(a, T0 + 10).angling.me.cast;
  const hookAt = cast.biteAt + 120;
  s.act(a, { kind: 'anglerHook', token: cast.token }, hookAt);
  s.life = readLife(JSON.parse(JSON.stringify(packLife(s.life))));
  const fight = s.view(a, hookAt).angling.me.fight;
  assert.equal(fight.setup.calm, CALM_CUT);
  const play = botPlay(fight.setup);
  const landAt = hookAt + play.result.ticks * TICK_MS + 50;
  s.act(a, { kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
  const last = s.view(a, landAt).angling.me.last;
  assert.notEqual(last.reason, 'refused');
  assert.equal(last.ok, play.result.caught);
});

// ------------------------------------------------------------ target bait
test('표적 미끼: from one fish (3) or one 어란 (2, 수첩 species only); armed, rides bait-less casts at ×3', () => {
  const s = world(1);
  const [a] = s.members;
  s.give(a, 'carp', 1);
  s.act(a, { kind: 'targetMake', fish: 'carp', from: 'fish' }, T0);
  assert.equal(s.inv(a, 'carp'), 0);
  let v = s.view(a, T0).fishGear;
  assert.deepEqual(v.targets, [{ fish: 'carp', n: TARGET_PER_FISH }]);
  assert.equal(v.armed, 'carp', 'the first one is armed');
  s.fails(a, { kind: 'targetMake', fish: 'carp', from: 'fish' }, T0, GEAR_REJECT.noFish);
  s.give(a, 'roe', 2);
  s.fails(a, { kind: 'targetMake', fish: 'squid', from: 'roe' }, T0, GEAR_REJECT.roeBook);
  (((s.life.angling ??= {}).u ??= {})[a.id] ??= {}).log = { squid: { n: 1, cm: 30, g: 100, q: 0, first: T0 } };
  s.act(a, { kind: 'targetMake', fish: 'squid', from: 'roe' }, T0);
  assert.equal(s.view(a, T0).fishGear.targets.find((t) => t.fish === 'squid').n, TARGET_PER_ROE);
  const legend = FISH.find((f) => f.weight <= 1);
  s.give(a, legend.id, 1);
  s.fails(a, { kind: 'targetMake', fish: legend.id, from: 'fish' }, T0, GEAR_REJECT.fish);
  s.fails(a, { kind: 'targetArm', fish: 'mandarin' }, T0, GEAR_REJECT.noTarget);
  // With other bait on the cast the 표적 미끼 stays in the box.
  s.give(a, 'bait', 3);
  s.act(a, { kind: 'anglerCast', spot: 'pond', bait: 'bait' }, T0 + 10);
  assert.equal(s.view(a, T0 + 10).fishGear.targets.find((t) => t.fish === 'carp').n, TARGET_PER_FISH);
  s.act(a, { kind: 'anglerCancel', token: s.view(a, T0 + 10).angling.me.cast.token }, T0 + 11);
  s.act(a, { kind: 'anglerCast', spot: 'pond' }, T0 + 20);
  assert.equal(s.view(a, T0 + 20).fishGear.targets.find((t) => t.fish === 'carp').n, TARGET_PER_FISH - 1);
  // The weight itself.
  s.life.fishGear.u[a.id].arm = 'carp';
  const w = fx8Cast(s.life, a.id, 'pond', undefined, 'tk2');
  assert.equal(w(FISH_BY_ID.carp), TARGET_WEIGHT);
  assert.equal(w(FISH_BY_ID.crucian), 1);
  // Using the last one disarms it.
  s.life.fishGear.u[a.id].t.carp = 1;
  fx8Cast(s.life, a.id, 'pond', undefined, 'tk3');
  assert.equal(s.view(a, T0).fishGear.armed, null);
  // Capped per species.
  s.give(a, 'squid', 20);
  for (let i = 0; i < 10; i++) s.act(a, { kind: 'targetMake', fish: 'squid', from: 'fish' }, T0 + 100 + i);
  assert.equal(s.view(a, T0).fishGear.targets.find((t) => t.fish === 'squid').n, TARGET_MAX);
  s.fails(a, { kind: 'targetMake', fish: 'squid', from: 'fish' }, T0 + 200, GEAR_REJECT.targetFull);
});

test('표적 미끼 really shifts the catch: many casts at the pond land the target far more often', () => {
  const count = (armed) => {
    const s = world(1);
    const [a] = s.members;
    let hits = 0;
    for (let i = 0; i < 200; i++) {
      if (armed) s.life.fishGear = { u: { [a.id]: { t: { crucian: 10 }, arm: 'crucian' } } };
      const at = T0 + i * 60_000;
      s.act(a, { kind: 'anglerCast', spot: 'pond' }, at);
      if (s.life.angling.u[a.id].cast.fish === 'crucian') hits++;
      s.act(a, { kind: 'anglerCancel', token: s.view(a, at).angling.me.cast.token }, at + 1);
    }
    return hits;
  };
  const plain = count(false),
    target = count(true);
  assert.ok(target > plain * 1.5, `${plain} → ${target}`);
});

// ------------------------------------------------------------ forge floats
test('gearCraft: 대장간 only, 조합 단계 and materials checked, makes one float', () => {
  const s = world(1);
  const [a] = s.members;
  s.give(a, 'copper', 20);
  s.give(a, 'gem', 5);
  s.give(a, 'shell', 20);
  s.give(a, 'hardwood', 5);
  s.give(a, 'wood', 10);
  s.fails(a, { kind: 'gearCraft', recipe: 'tackle-float', at: 'forge' }, T0, GEAR_REJECT.forgeShut);
  s.life.growth = { u: {}, ...s.life.growth, r: { ...s.life.growth?.r, forge: { got: 0, mat: {}, by: {}, start: T0 - 2, doneAt: T0 - 1 } } };
  s.act(a, { kind: 'gearCraft', recipe: 'tackle-float', at: 'forge' }, T0);
  assert.equal(s.inv(a, 'tackle-float'), 1);
  assert.equal(s.inv(a, 'wood'), 4);
  s.fails(a, { kind: 'gearCraft', recipe: 'tackle-float', at: 'general' }, T0, GEAR_REJECT.forge);
  s.fails(a, { kind: 'gearCraft', recipe: TACKLE_CALM, at: 'forge' }, T0, GEAR_REJECT.tier);
  s.rank(a, 2);
  s.act(a, { kind: 'gearCraft', recipe: TACKLE_CALM, at: 'forge' }, T0);
  assert.equal(s.inv(a, TACKLE_CALM), 1);
  s.fails(a, { kind: 'gearCraft', recipe: TACKLE_TWIN, at: 'forge' }, T0, GEAR_REJECT.tier);
  s.rank(a, 3);
  s.give(a, 'gem', 0);
  s.fails(a, { kind: 'gearCraft', recipe: TACKLE_TWIN, at: 'forge' }, T0, GEAR_REJECT.stuff);
  s.give(a, 'gem', 2);
  s.act(a, { kind: 'gearCraft', recipe: TACKLE_TWIN, at: 'forge' }, T0);
  assert.equal(s.inv(a, TACKLE_TWIN), 1);
  s.fails(a, { kind: 'gearCraft', recipe: 'nope', at: 'forge' }, T0, GEAR_REJECT.recipe);
});

test('쌍둥이 찌: on the hooked fight, TWIN_PCT % of landings give one more of the fish', () => {
  const s = world(1);
  const [a] = s.members;
  const lucky = [...Array(500).keys()].map((i) => `t${i}`).find((t) => hash32(`twin:${t}`) % 100 < TWIN_PCT);
  const unlucky = [...Array(500).keys()].map((i) => `t${i}`).find((t) => hash32(`twin:${t}`) % 100 >= TWIN_PCT);
  const base = { seed: 1, behaviour: 'calm', difficulty: 20, bar: 2_800, gain: 42, loss: 40, treasure: null };
  fx8Hook(s.life, a.id, lucky, [TACKLE_TWIN], base);
  assert.ok(fx8Land(s.life, a.id, lucky, 'carp', T0));
  assert.equal(s.inv(a, 'carp'), 1);
  assert.equal(s.view(a, T0).fishGear.twinAt, T0);
  assert.ok(!fx8Land(s.life, a.id, lucky, 'carp', T0 + 1), 'once per fight');
  fx8Hook(s.life, a.id, unlucky, [TACKLE_TWIN], base);
  assert.ok(!fx8Land(s.life, a.id, unlucky, 'carp', T0 + 2));
  fx8Hook(s.life, a.id, lucky, [], base);
  assert.ok(!fx8Land(s.life, a.id, lucky, 'carp', T0 + 3), 'no float, no twin');
  const legend = FISH.find((f) => f.weight <= 1);
  fx8Hook(s.life, a.id, lucky, [TACKLE_TWIN], base);
  assert.ok(!fx8Land(s.life, a.id, lucky, legend.id, T0 + 4), 'never a second legend');
  // About TWIN_PCT % over many tokens.
  const n = [...Array(2_000).keys()].filter((i) => hash32(`twin:k${i}`) % 100 < TWIN_PCT).length;
  assert.ok(n > 120 && n < 200, String(n));
});

// ------------------------------------------------------------ rod decos
test('rodDeco: only owned decos (조합 등급, 계절·축제, 업적); friends see my choice by actor', () => {
  const s = world(2);
  const [a, b] = s.members;
  s.fails(a, { kind: 'rodDeco', deco: 'deco-guild-gold' }, T0, GEAR_REJECT.deco);
  s.fails(a, { kind: 'rodDeco', deco: 'nope' }, T0, GEAR_REJECT.deco);
  ((s.life.fishGuild ??= {}).u ??= {})[a.id] = { pts: 0, d: ['deco-guild-charm'], ach: ['fx-perfect-50'] };
  ((s.life.fishSeason ??= {}).u ??= {})[a.id] = { d: ['deco-smelt-bell'] };
  assert.deepEqual(ownedDecos(s.life, a.id).sort(), ['deco-ach-steady', 'deco-guild-charm', 'deco-smelt-bell']);
  s.act(a, { kind: 'rodDeco', deco: 'deco-smelt-bell' }, T0);
  assert.equal(s.view(a, T0).fishGear.deco, 'deco-smelt-bell');
  assert.equal(s.view(b, T0).fishGear.rods[a.actor], 'deco-smelt-bell');
  s.act(a, { kind: 'rodDeco', deco: 'deco-ach-steady' }, T0 + 1);
  s.act(a, { kind: 'rodDeco', deco: null }, T0 + 2);
  assert.equal(s.view(b, T0).fishGear.rods[a.actor], undefined);
});

// ------------------------------------------------------------ saves
test('saves: old saves have no fishGear; junk is dropped; a pack → read round trip keeps everything', () => {
  assert.deepEqual(readFishGear(undefined), {});
  assert.deepEqual(readFishGear({ u: { 'not-a-uid': { deco: 'deco-guild-gold' } } }), {});
  const read = readFishGear({
    u: {
      [UIDS[0]]: { l: { id: 'lure-egi', uses: 99 }, t: { carp: 999, goldcarp: 3, nope: 2 }, arm: 'nope', deco: 'zzz', c: { t: 'abc', l: 'x' }, h: '!!', tw: -1 },
    },
  });
  const g = read.fishGear.u[UIDS[0]];
  assert.deepEqual(g.l, { id: 'lure-egi', uses: LURE_USES });
  assert.deepEqual(g.t, { carp: TARGET_MAX });
  assert.equal(g.arm, undefined);
  assert.equal(g.deco, undefined);
  assert.deepEqual(g.c, { t: 'abc' });
  assert.equal(g.h, undefined);
  const s = world(1);
  const [a] = s.members;
  s.give(a, 'lure-egi', 1);
  s.give(a, 'carp', 1);
  s.act(a, { kind: 'lureSet', item: 'lure-egi' }, T0);
  s.act(a, { kind: 'targetMake', fish: 'carp', from: 'fish' }, T0);
  const back = readLife(JSON.parse(JSON.stringify(packLife(s.life))));
  assert.deepEqual(back.fishGear, s.life.fishGear);
});
