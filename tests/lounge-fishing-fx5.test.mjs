// 낚시 대확장 FX5: 얼음낚시 (D1), 빙어 축제 (B2) and 날씨 사건 (D5).
// handover/design/design-fishing-expansion-2026-12.md §3 B2, §5.
import test from 'node:test';
import assert from 'node:assert/strict';
import { FISH, FISH_BY_ID, ITEM_BY_ID, SPOT_INFO } from '../app/lounge-items.ts';
import { ICE_BUILD, ICE_CHISEL, ICE_CHISEL_PRICE, ICE_FISH, ICE_PROFILE } from '../app/lounge-fish-data-ice.ts';
import { EVENT_FISH, EVENT_GATE, EVENT_PROFILE } from '../app/lounge-fish-data-event.ts';
import { FISH_PROFILE } from '../app/lounge-fish-data.ts';
import { anglerCandidates, fishAvailable, rarityOf } from '../app/lounge-fish-engine.ts';
import { packEvent, packGateOk } from '../app/lounge-fish-packs.ts';
import {
  BUBBLES_PER_DAY,
  BUBBLE_GAME_MIN,
  afterStormDay,
  bubbleAt,
  bubblesOfGameDay,
  fishEventsAt,
  meteorDay,
  meteorDayOfMonth,
  meteorNight,
  nextBubble,
  nextMeteorDay,
} from '../app/lounge-fish-events.ts';
import { FISH_FESTS, FISH_FEST_BY_KIND, NOTICE_DAYS, fishFestAt, fishFestNoticed, fishFestOnDay, fishFestScore, fishFestSeasonOk, fishFestWhen, nextFishFest } from '../app/lounge-fish-festival.ts';
import { ICE_HOLES, ICE_REACH, iceFrozen, nearestIceHole } from '../app/lounge-fish-ice.ts';
import { SEASON_REJECT, festRanks, readFishSeason, seasonCastMods } from '../app/lounge-fish-season.ts';
import { GAME_MINUTE_MS, cycleSeasonOfDay, gameDay, gameDayStart, gameHour, isNighttime, kstDate, seasonOfDay, weatherOf } from '../app/lounge-calendar.ts';
import { kstDay, newLoungeLedger, registerWallet, validateLedger } from '../app/lounge-economy.ts';
import { emptyLife, ensureLifeMember, lifeAction, lifeView, readLife } from '../app/lounge-life.ts';
import { addInv } from '../app/lounge-life-plus.ts';
import { TICK_MS, botPlay } from '../app/lounge-fish-minigame.ts';
import { shopOffer } from '../app/lounge-shops.ts';
import { villageCanWalk } from '../app/lounge-village-layout.ts';

const HOUR = 3_600_000;
/** KST date + hour → epoch ms. */
const kst = (date, h, m = 0) => Date.parse(`${date}T00:00:00Z`) - 9 * HOUR + h * HOUR + m * 60_000;
const UID = '11111111-1111-4111-8111-111111111111';
const UID2 = '22222222-2222-4222-8222-222222222222';
const FEST_DAY = '2026-12-26';
const WINTER_NOON = kst('2026-12-22', 12);
const AUTUMN_NOON = kst('2026-12-15', 12);

// ------------------------------------------------------------ data
test('new species: 6 ice + 1 ice legend, 2 starlight + 1 meteor legend; unique, priced inside their rarity', () => {
  const ice = ICE_FISH.filter((f) => f.weight > 1),
    star = EVENT_FISH.filter((f) => f.weight > 1);
  assert.equal(ice.length, 6);
  assert.equal(ICE_FISH.length - ice.length, 1);
  assert.equal(star.length, 2);
  assert.equal(EVENT_FISH.length - star.length, 1);
  const ids = FISH.map((f) => f.id),
    names = FISH.map((f) => f.name);
  assert.equal(new Set(ids).size, ids.length);
  assert.equal(new Set(names).size, names.length);
  // Price bands per rarity from the older fish (design §8).
  const old = FISH.filter((f) => ![...ICE_FISH, ...EVENT_FISH].includes(FISH_BY_ID[f.id]) && f.spots.length && f.sell > 0);
  for (const f of [...ICE_FISH, ...EVENT_FISH]) {
    assert.ok(FISH_BY_ID[f.id], f.id);
    assert.ok(ITEM_BY_ID[f.id]?.museum, `${f.id} can be donated`);
    assert.ok(FISH_PROFILE[f.id], `${f.id} has a fight profile`);
    const band = old.filter((o) => rarityOf(o) === rarityOf(f)).map((o) => o.sell);
    assert.ok(f.sell >= Math.min(...band) && f.sell <= Math.max(...band), `${f.id} ${f.sell} in ${Math.min(...band)}–${Math.max(...band)}`);
  }
  // Ice fish live only in the ice holes, in winter.
  for (const f of ICE_FISH) {
    assert.deepEqual(FISH_BY_ID[f.id].spots, ['ice']);
    assert.ok(f.weight <= 1 ? ICE_PROFILE[f.id].season === 'winter' : f.seasons.join() === 'winter');
  }
  // Legends follow the old rules: weight 1, seasons [] (legacy cast never picks them), skill and rod gates.
  for (const id of ['icekingsalmon', 'cometray']) {
    const f = FISH_BY_ID[id];
    assert.equal(rarityOf(f), 'legend');
    assert.deepEqual(f.seasons, []);
    assert.ok(FISH_PROFILE[id].legend.level >= 6 && FISH_PROFILE[id].legend.rod >= 3);
  }
  // Event fish: catalog seasons stay empty; the gate names the event.
  for (const f of EVENT_FISH) {
    assert.deepEqual(f.seasons, []);
    assert.equal(packEvent(f.id), 'meteor');
    assert.ok(f.weight < 10, `${f.id} never a quiet-water visitor`);
  }
  assert.deepEqual(Object.keys(EVENT_GATE).sort(), EVENT_FISH.map((f) => f.id).sort());
  assert.ok(Object.keys(ICE_BUILD).every((id) => ICE_PROFILE[id]));
  assert.ok(Object.keys(EVENT_PROFILE).every((id) => EVENT_GATE[id]));
  // The winter 연못·호수 fish come to the ice holes too; summer ones do not.
  assert.ok(FISH_BY_ID.smelt.spots.includes('ice'));
  assert.ok(!FISH_BY_ID.snakehead.spots.includes('ice'));
  assert.ok(SPOT_INFO.ice.name);
  // The chisel is a kept tool sold by the village 대장간 only.
  assert.equal(ITEM_BY_ID[ICE_CHISEL].kind, 'tool');
  const life = { flags: [] };
  assert.deepEqual(shopOffer(life, 0, 'forge', ICE_CHISEL, WINTER_NOON), { price: ICE_CHISEL_PRICE, max: 1 });
  for (const shop of ['general', 'fishmarket', 'smithy', 'peddler']) assert.equal(shopOffer(life, 0, shop, ICE_CHISEL, WINTER_NOON), null, shop);
});

// ------------------------------------------------------------ 날씨 사건
test('어군 거품: 3 a game day, 10 game minutes each, deterministic; frozen waters hand theirs to the ice holes', () => {
  for (let g = gameDay(WINTER_NOON) - 30; g < gameDay(WINTER_NOON) + 30; g++) {
    const list = bubblesOfGameDay(g);
    assert.equal(list.length, BUBBLES_PER_DAY);
    assert.deepEqual(list, bubblesOfGameDay(g), 'same for every friend');
    list.forEach((b, i) => {
      assert.equal(b.end - b.start, BUBBLE_GAME_MIN * GAME_MINUTE_MS);
      assert.ok(gameHour(b.start) >= 6 && b.end <= gameDayStart(g) + 22 * 60 * GAME_MINUTE_MS);
      if (i) assert.ok(b.start >= list[i - 1].end, 'no overlap');
      const winter = seasonOfDay(kstDay(b.start)) === 'winter';
      if (winter) assert.ok(b.spot !== 'pond' && b.spot !== 'lake');
      if (!winter) assert.notEqual(b.spot, 'ice');
    });
  }
  const b = bubblesOfGameDay(gameDay(WINTER_NOON))[1];
  assert.deepEqual(bubbleAt(b.start + 1000), b);
  assert.equal(bubbleAt(b.end), null);
  assert.deepEqual(nextBubble(b.start - 1), b);
  // Inside the bubble: sooner bite and rare ×1.5 there only.
  assert.deepEqual([seasonCastMods(b.spot, b.start).rare, seasonCastMods(b.spot, b.start).bite], [1.5, 2]);
  const other = b.spot === 'river' ? 'bridge' : 'river';
  assert.deepEqual([seasonCastMods(other, b.start).rare, seasonCastMods(other, b.start).bite], [1, 1]);
});

test('유성우 밤: one KST day a month, at game night; event fish bite only then (any season)', () => {
  for (const ym of ['2026-12', '2027-01', '2027-02', '2027-06']) {
    const day = meteorDayOfMonth(ym);
    assert.equal(kstDate(day).slice(0, 7), ym);
    assert.ok(meteorDay(day) && !meteorDay(day + 1) && !meteorDay(day - 1));
  }
  const today = kstDay(WINTER_NOON),
    next = nextMeteorDay(today);
  assert.ok(next >= today && meteorDay(next));
  // Find a game-night moment and a daytime moment on that day.
  const t0 = Date.parse(`${kstDate(next)}T00:00:00Z`) - 9 * HOUR;
  let night = t0,
    day = t0;
  while (!isNighttime(night) || gameHour(night) < 22) night += GAME_MINUTE_MS;
  while (isNighttime(day)) day += GAME_MINUTE_MS;
  assert.ok(meteorNight(night) && !meteorNight(day));
  assert.deepEqual(fishEventsAt(night), ['meteor']);
  assert.deepEqual(fishEventsAt(day), []);
  const season = seasonOfDay(next),
    weather = weatherOf(next);
  const ctx = (now, events) => ({ season, weather, now, level: 10, rod: 5, caught: [], events });
  assert.ok(fishAvailable(FISH_BY_ID.starminnow, ctx(night, ['meteor'])));
  assert.ok(!fishAvailable(FISH_BY_ID.starminnow, ctx(night, [])));
  assert.ok(!fishAvailable(FISH_BY_ID.starminnow, ctx(night, undefined)), 'no events given: not on');
  assert.ok(packGateOk('starsaury', 1, null, ['meteor']) && !packGateOk('starsaury', 1, null, []));
  // Never in the quiet-water fill-ins, never outside the night.
  assert.ok(!anglerCandidates('river', ctx(night, [])).some((f) => f.id === 'starminnow'));
  assert.ok(anglerCandidates('river', ctx(night, ['meteor'])).some((f) => f.id === 'starminnow'));
  assert.ok(!anglerCandidates('river', ctx(day, ['meteor'])).some((f) => f.id === 'starminnow'));
});

test('폭풍 다음 날: shared rule for FX7', () => {
  let found = 0;
  for (let d = kstDay(WINTER_NOON) - 400; d < kstDay(WINTER_NOON); d++) {
    assert.equal(afterStormDay(d), weatherOf(d - 1) === 'storm');
    if (afterStormDay(d)) found++;
  }
  assert.ok(found > 0);
});

// ------------------------------------------------------------ 축제 틀
test('빙어 축제: winter day 6 at 21:00 KST for 30 minutes, every 28 days; noticed a week before', () => {
  const def = FISH_FEST_BY_KIND.smelt;
  assert.equal(def.hour, 21);
  assert.equal(def.minutes, 30);
  assert.deepEqual(def.spots, ['ice']);
  assert.equal(FISH_FESTS.length, 4, 'FX9 added spring, summer and autumn');
  const start = kst(FEST_DAY, 21);
  assert.equal(fishFestAt(start - 1), null);
  assert.equal(fishFestAt(start).id, `smelt-${kstDay(start)}`);
  assert.equal(fishFestAt(start + 29 * 60_000).end, start + 30 * 60_000);
  assert.equal(fishFestAt(start + 30 * 60_000), null);
  assert.equal(fishFestWhen(fishFestAt(start)), '12월 26일(토) 21시');
  const slot = nextFishFest(kst('2026-12-20', 9));
  assert.equal(slot.start, start);
  assert.ok(fishFestSeasonOk(slot));
  assert.equal(cycleSeasonOfDay(slot.day), 'winter');
  assert.equal(fishFestOnDay(slot.day + 28).kind, 'smelt');
  assert.equal(nextFishFest(start + 31 * 60_000).day, slot.day + 7, 'FX9: spring comes next');
  assert.ok(!fishFestNoticed(slot, kst('2026-12-18', 23)));
  assert.ok(fishFestNoticed(slot, kst('2026-12-19', 0)));
  assert.equal(kstDay(kst('2026-12-19', 0)), slot.day - NOTICE_DAYS);
  assert.ok(!fishFestNoticed(slot, slot.end));
  assert.equal(fishFestOnDay(slot.day).id, slot.id);
  // Score rules are data: count / length / rarity, only at its spots and fish.
  assert.equal(fishFestScore(def, 'smelt', 'ice', 12, 10), 1);
  assert.equal(fishFestScore(def, 'smelt', 'river', 12, 10), 0);
  assert.equal(fishFestScore(def, 'capelin', 'ice', 12, 10), 0);
  assert.equal(fishFestScore({ ...def, score: 'length', fish: [] }, 'capelin', 'ice', 17, 10), 17);
  assert.equal(fishFestScore({ ...def, score: 'rarity' }, 'smelt', 'ice', 17, 24), 24);
  // While it runs, smelt bite three times as often at the holes.
  assert.equal(seasonCastMods('ice', start + 60_000).weight('smelt'), 3);
  assert.equal(seasonCastMods('ice', start + 60_000).weight('capelin'), 1);
  assert.equal(seasonCastMods('ice', start - 60_000).weight('smelt'), 1);
});

// ------------------------------------------------------------ 얼음
test('ice: holes sit on the ice beside walkable shore; waters freeze in winter only', () => {
  assert.ok(ICE_HOLES.length >= 3);
  for (const h of ICE_HOLES) {
    assert.ok(villageCanWalk(h.stand), `${h.id} stand is walkable`);
    assert.ok(!villageCanWalk(h.point), `${h.id} is on the water`);
    assert.ok(Math.hypot(h.point.x - h.stand.x, h.point.z - h.stand.z) <= ICE_REACH, `${h.id} reachable from its stand`);
    assert.equal(nearestIceHole(h.stand).distance, 0);
  }
  assert.ok(iceFrozen(kstDay(WINTER_NOON)));
  assert.ok(!iceFrozen(kstDay(AUTUMN_NOON)));
});

function world(now) {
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
  /** One cast at the holes, played out by the reference player. Returns [fish, landAt]. */
  s.fish = (m, at, spot = 'ice', hole = 'lake-1') => {
    s.act(m, { kind: 'anglerCast', spot, hole }, at);
    const cast = s.view(m, at).angling.me.cast;
    const hookAt = cast.biteAt + 100;
    s.act(m, { kind: 'anglerHook', token: cast.token, easy: true }, hookAt);
    const fight = s.view(m, hookAt).angling.me.fight;
    const play = botPlay(fight.setup);
    const landAt = hookAt + play.result.ticks * TICK_MS + 50;
    s.act(m, { kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
    const last = s.view(m, landAt).angling.me.last;
    return [last.ok ? last.fish : null, landAt];
  };
  return s;
}

test('ice holes: frozen 연못·호수 refuse casts; 얼음 끌 cuts a shared hole for the KST day; then the hole fishes', () => {
  const s = world(WINTER_NOON),
    [a, b] = s.members;
  s.fails(a, { kind: 'anglerCast', spot: 'pond' }, WINTER_NOON, SEASON_REJECT.frozen);
  s.fails(a, { kind: 'anglerCast', spot: 'lake' }, WINTER_NOON, SEASON_REJECT.frozen);
  s.fails(a, { kind: 'anglerCast', spot: 'ice', hole: 'lake-1' }, WINTER_NOON, SEASON_REJECT.closed);
  s.fails(a, { kind: 'iceDrill', hole: 'lake-1' }, WINTER_NOON, SEASON_REJECT.chisel);
  s.fails(a, { kind: 'iceDrill', hole: 'nowhere' }, WINTER_NOON, SEASON_REJECT.hole);
  addInv(s.life, a.id, ICE_CHISEL, 1);
  s.act(a, { kind: 'iceDrill', hole: 'lake-1' });
  assert.equal(s.view(a).fishSeason.ice.holes.find((h) => h.id === 'lake-1').by, 0);
  s.fails(a, { kind: 'iceDrill', hole: 'lake-1' }, WINTER_NOON, SEASON_REJECT.open);
  assert.equal(s.life.ext[a.id].inv[ICE_CHISEL], 1, 'the chisel is kept');
  // A friend without a chisel fishes the open hole; another hole stays shut.
  s.fails(b, { kind: 'anglerCast', spot: 'ice', hole: 'pond' }, WINTER_NOON + 1000, SEASON_REJECT.closed);
  const [fish] = s.fish(b, WINTER_NOON + 2000);
  if (fish) assert.ok(FISH_BY_ID[fish].spots.includes('ice'), fish);
  // News once for the first hole of the day.
  assert.ok(s.life.news.some((d) => d.lines.some((l) => l.key.startsWith('ice:'))));
  // Next KST day: frozen over again.
  const tomorrow = WINTER_NOON + 24 * HOUR;
  assert.deepEqual(s.view(a, tomorrow).fishSeason.ice.holes.filter((h) => h.by !== undefined), []);
  s.fails(b, { kind: 'anglerCast', spot: 'ice', hole: 'lake-1' }, tomorrow, SEASON_REJECT.closed);
  // Out of winter: no ice, open water again.
  s.fails(a, { kind: 'iceDrill', hole: 'lake-1' }, AUTUMN_NOON + 28 * 24 * HOUR, SEASON_REJECT.notFrozen);
  assert.equal(s.view(a, AUTUMN_NOON).fishSeason.ice.frozen, false);
});

test('ice fish land, and over a winter day every new ice species can show up', () => {
  const s = world(WINTER_NOON),
    [a] = s.members;
  addInv(s.life, a.id, ICE_CHISEL, 1);
  ((s.life.ext[a.id] ??= {}).growth ??= {});
  s.act(a, { kind: 'iceDrill', hole: 'pond' });
  const seen = new Set();
  let t = WINTER_NOON;
  for (let i = 0; i < 60; i++) {
    const [fish, landAt] = s.fish(a, t, 'ice', 'pond');
    if (fish) seen.add(fish);
    t = landAt + 5_000;
  }
  assert.ok(seen.size >= 5, [...seen].join());
  assert.ok([...seen].every((id) => FISH_BY_ID[id].spots.includes('ice')));
  assert.ok([...seen].some((id) => ICE_FISH.some((f) => f.id === id)), 'new ice species bite');
});

test('빙어 축제 through the engine: smelt at the holes score; the end hands out prizes (no 범) and one album page', () => {
  const start = kst(FEST_DAY, 21);
  const s = world(start),
    [a, b] = s.members;
  addInv(s.life, a.id, ICE_CHISEL, 1);
  s.act(a, { kind: 'iceDrill', hole: 'lake-1' }, kst(FEST_DAY, 20));
  // Before it opens: the card says soon, nothing scores.
  assert.equal(s.view(a, kst(FEST_DAY, 20)).fishSeason.fest.phase, 'soon');
  const wallets = () => s.members.map((m) => s.ledger.accounts[`wallet-${m.id}`].balance);
  const before = wallets();
  const counts = [0, 0];
  let t = start + 1000;
  for (let i = 0; i < 16; i++) {
    for (const [k, m] of [a, b].entries()) {
      const [fish, landAt] = s.fish(m, t, 'ice', 'lake-1');
      if (fish === 'smelt') counts[k]++;
      t = Math.max(t, landAt);
    }
    t += 2_000;
    if (t > start + 29 * 60_000) break;
  }
  assert.ok(counts[0] + counts[1] > 0, 'boosted smelt bite during the festival');
  const live = s.view(a, t).fishSeason.fest;
  assert.equal(live.phase, 'live');
  assert.deepEqual(
    live.ranks.map((r) => r.n).sort((x, y) => y - x),
    counts.filter((n) => n > 0).sort((x, y) => y - x),
  );
  // Anyone's next action after the end settles it.
  const after = start + 31 * 60_000;
  s.act(b, { kind: 'status', text: '축제 끝!' }, after);
  const fest = s.life.fishSeason.fest;
  assert.equal(fest.done, true);
  assert.deepEqual(wallets(), before, 'no 범 from the festival');
  const ranks = festRanks(fest.e);
  const winner = s.members.find((m) => m.actor === ranks[0].actor);
  assert.ok(s.life.ext[winner.id].furn['furn-festival-lantern'] >= 1);
  assert.ok(s.life.ext[winner.id].furn['furn-festival-drum'] >= 1);
  assert.deepEqual(s.view(winner, after).fishSeason.titles, ['얼음 구멍의 왕']);
  assert.ok(s.view(winner, after).fishSeason.decos.includes('deco-ice-crown'));
  const page = s.life.memories.filter((m) => m.kind === 'festival');
  assert.equal(page.length, 1);
  assert.deepEqual([...page[0].actors].sort((x, y) => x - y), ranks.map((r) => r.actor).sort((x, y) => x - y));
  assert.equal(s.view(a, after).fishSeason.fest.phase, 'done');
  // Settling again does nothing.
  s.act(a, { kind: 'status', text: '또' }, after + 1000);
  assert.equal(s.life.memories.filter((m) => m.kind === 'festival').length, 1);
  assert.equal(s.life.fishSeason.hist.length, 1);
  // Outside the window a smelt does not score.
  const e = structuredClone(s.life.fishSeason.fest.e);
  s.fish(a, after + 5_000, 'ice', 'lake-1');
  assert.deepEqual(s.life.fishSeason.fest.e, e);
});

test('fishSeason storage: old saves read empty; bad and oversized values are dropped or capped', () => {
  assert.deepEqual(readFishSeason(undefined), {});
  assert.deepEqual(readFishSeason({}), {});
  const r = readFishSeason({
    ice: { day: 20813, holes: { 'lake-1': 0, nowhere: 1, pond: 99 } },
    fest: { id: 'smelt-20813', kind: 'smelt', start: 10, end: 20, e: { 0: { n: 5, at: 15 }, 1: { n: -1, at: 1 }, x: { n: 1, at: 1 }, 2: { n: 1e9, at: 3 } } },
    hist: Array.from({ length: 9 }, (_, i) => ({ id: `smelt-${i}`, kind: 'smelt', end: i, ranks: [{ actor: 0, n: 3 }, { actor: 'x', n: 1 }] })),
    u: { [UID]: { t: ['얼음 구멍의 왕', '얼음 구멍의 왕', 7, 'x'.repeat(40)], d: ['deco-ice-crown'] }, bad: { t: ['a'] } },
    junk: 1,
  }).fishSeason;
  assert.deepEqual(r.ice, { day: 20813, holes: { 'lake-1': 0 } });
  assert.deepEqual(Object.keys(r.fest.e).sort(), ['0', '2']);
  assert.equal(r.fest.e[2].n, 99_999);
  assert.equal(r.hist.length, 4);
  assert.deepEqual(r.hist[0].ranks, [{ actor: 0, n: 3 }]);
  assert.deepEqual(r.u, { [UID]: { t: ['얼음 구멍의 왕'], d: ['deco-ice-crown'] } });
  assert.equal(r.junk, undefined);
  // Through readLife too.
  const life = readLife({ ...structuredClone(ensureLifeMember(emptyLife(), UID, 0)), fishSeason: { ice: { day: 1, holes: { pond: 0 } } } });
  assert.deepEqual(life.fishSeason, { ice: { day: 1, holes: { pond: 0 } } });
});

// ------------------------------------------------------------ cloud: the server names the hole
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';
import { villageToNetwork } from '../app/lounge-village-layout.ts';
import { castReachOk, iceHoleAt } from '../app/lounge-fish-reach.ts';

function cloud(now0) {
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
  return s;
}

test('cloud: 구멍 뚫기 and 얼음 구멍 casts use the hole where the server saw me, never a client-named one', async () => {
  const hole = ICE_HOLES.find((h) => h.id === 'lake-2');
  const net = villageToNetwork(hole.stand);
  assert.equal(iceHoleAt('village', net), 'lake-2');
  assert.equal(iceHoleAt('harbor', net), null);
  assert.ok(castReachOk('ice', 'village', net));
  assert.ok(!castReachOk('ice', 'village', villageToNetwork({ x: 0, z: 0 })));
  const s = cloud(WINTER_NOON);
  assert.equal((await s.run('open')).ok, true);
  // In the hall: refused with the position message.
  assert.equal((await s.act({ kind: 'iceDrill', hole: 'lake-2' })).ok, false);
  assert.equal((await s.act({ kind: 'area', area: 'village', ...net })).ok, true);
  // No chisel: the engine's own message.
  assert.equal((await s.act({ kind: 'iceDrill', hole: 'pond' })).error, SEASON_REJECT.chisel);
  addInv(s.w.life, s.p.id, ICE_CHISEL, 1);
  // The client names 'pond'; the server cuts the hole I stand by.
  assert.equal((await s.act({ kind: 'iceDrill', hole: 'pond' })).ok, true);
  assert.deepEqual(Object.keys(s.w.life.fishSeason.ice.holes), ['lake-2']);
  const cast = await s.act({ kind: 'anglerCast', spot: 'ice', hole: 'pond' });
  assert.equal(cast.ok, true, cast.error);
});
