// 낚시 대확장 FX2: 낚시조합 등급, 희귀 어종 의뢰, 가붕의 낚시 입문, 낚시 업적 20개, 수첩 완성.
import test from 'node:test';
import assert from 'node:assert/strict';
import {
  emptyLife,
  ensureLifeMember,
  lifeAction,
  lifeView,
  readLife,
} from '../app/lounge-life.ts';
import {
  newLoungeLedger,
  registerWallet,
  validateLedger,
  kstDay,
} from '../app/lounge-economy.ts';
import {
  FISH,
  FISH_BY_ID,
  ITEM_BY_ID,
  FURNITURE_BY_REF,
} from '../app/lounge-items.ts';
import {
  GAME_HOUR_MS,
  isNighttime,
  seasonOfDay,
  weatherOf,
} from '../app/lounge-calendar.ts';
import { TICK_MS, botPlay } from '../app/lounge-fish-minigame.ts';
import { fishAvailable, isLegend } from '../app/lounge-fish-engine.ts';
import { packEvent } from '../app/lounge-fish-packs.ts';
import { ICE_FISH } from '../app/lounge-fish-data-ice.ts';
import { BAITS } from '../app/lounge-fish-data.ts';
import { BOSS_GUILD_PTS } from '../app/lounge-fish-boss-data.ts';
import { isBossFish } from '../app/lounge-fish-together.ts';
import { FURNITURE_ART } from '../app/lounge-furniture-art.ts';
import { logbookPage } from '../app/lounge-lighthouse.ts';
import {
  GUILD_ACHIEVEMENTS,
  GUILD_BAIT,
  GUILD_BAIT_WEIGHT,
  GUILD_CUP_PTS,
  GUILD_NEW_SPECIES_PTS,
  GUILD_RANK_NAMES,
  GUILD_RANK_PRIZES,
  GUILD_RANK_PTS,
  GUILD_REQ_DAY_BEOM,
  GUILD_REQ_PAY,
  GUILD_REQ_PER_DAY,
  MENTOR_STEPS,
  fishGuildActionAreas,
  isFishGuildAction,
} from '../app/lounge-fish-guild-data.ts';
import {
  GUILD_REJECT,
  fx2Cast,
  guildAquariumBonus,
  guildBoardOf,
  guildBoardSpots,
  guildGearTier,
  guildLogbookStory,
  guildMatch,
  guildRank,
  guildRequestText,
  guildRumorTier,
  placeBook,
  rankOfPts,
  readFishGuild,
} from '../app/lounge-fish-guild.ts';

const DAY = 86_400_000;
const KST = 9 * 3_600_000;
const UIDS = [0, 1, 2, 3].map(
  (i) => `${i}${i}${i}${i}${i}${i}${i}${i}-1111-4111-8111-11111111111${i}`,
);
const T0 = Date.UTC(2026, 11, 1, 3); // 2026-12-01 12:00 KST

function world(n = 1) {
  const members = UIDS.slice(0, n).map((id, actor) => ({ id, actor }));
  let ledger = newLoungeLedger();
  let life = emptyLife();
  for (const m of members) {
    ledger = registerWallet(ledger, `wallet-${m.id}`);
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
  s.fails = (m, a, now, message) =>
    assert.throws(() => s.act(m, a, now), { message });
  s.view = (m, now) => lifeView(s.life, m.id, m.actor, now);
  s.inv = (m, id) => s.life.ext?.[m.id]?.inv?.[id] ?? 0;
  s.wallet = (m) => s.ledger.accounts[`wallet-${m.id}`] ?? 0;
  s.guild = (m) => s.life.fishGuild?.u?.[m.id];
  return s;
}
/** Cast at the river, put `fish` of `cm` on the hook, play it out (an easy gauge) and land it. */
function landFish(s, m, fish, cm, at) {
  s.act(m, { kind: 'anglerCast', spot: 'river' }, at);
  const cast = s.life.angling.u[m.id].cast;
  cast.fish = fish;
  cast.cm = cm;
  s.act(m, { kind: 'anglerHook', token: cast.token }, cast.biteAt + 100);
  const fight = s.life.angling.u[m.id].fight;
  fight.setup.loss = 1;
  const play = botPlay(fight.setup);
  const landAt = cast.biteAt + 100 + play.result.ticks * TICK_MS + 50;
  s.act(m, { kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
  return { landAt, last: s.view(m, landAt).angling.me.last };
}
/** A time on KST day `day` at game hour `h`. */
const atHour = (day, h) =>
  day * DAY - KST + h * GAME_HOUR_MS + GAME_HOUR_MS / 3;

// ------------------------------------------------------------ data
test('guild data: five ranks, rising points, prizes mostly not 범, three requests under ~6,000범 a day', () => {
  assert.deepEqual(GUILD_RANK_NAMES, [
    '견습',
    '조합원',
    '선임',
    '명인',
    '장인',
  ]);
  for (let i = 1; i < GUILD_RANK_PTS.length; i++)
    assert.ok(GUILD_RANK_PTS[i] > GUILD_RANK_PTS[i - 1]);
  assert.ok(
    GUILD_RANK_PRIZES.reduce((t, p) => t + (p.beom ?? 0), 0) <= 3_500,
    'rank 범 stays small',
  );
  assert.equal(GUILD_RANK_PRIZES[2].furniture, 'furn-guild-flag');
  assert.ok(
    FURNITURE_BY_REF['furn-guild-flag']?.unsold,
    'the flag is a reward, never sold',
  );
  assert.match(FURNITURE_ART['furn-guild-flag'], /guild-flag\.webp$/);
  assert.equal(GUILD_REQ_PER_DAY, 3);
  assert.ok(GUILD_REQ_DAY_BEOM <= 6_000);
  assert.equal(GUILD_ACHIEVEMENTS.length, 20);
  assert.equal(new Set(GUILD_ACHIEVEMENTS.map((a) => a.id)).size, 20);
  assert.ok(BAITS.includes(GUILD_BAIT));
  assert.equal(ITEM_BY_ID[GUILD_BAIT].sell, 0, 'target bait cannot be sold');
  assert.equal(MENTOR_STEPS.length, 4);
  assert.ok(
    isFishGuildAction({ kind: 'guildClaim', id: '1-0' }) &&
      !isFishGuildAction({ kind: 'bottleBuy' }),
  );
  assert.deepEqual(
    fishGuildActionAreas({ kind: 'guildClaim', id: '1-0' }, true),
    ['harbor'],
  );
  assert.deepEqual(
    fishGuildActionAreas({ kind: 'guildClaim', id: '1-0' }, false),
    ['general', 'market'],
  );
  assert.equal(
    fishGuildActionAreas({ kind: 'guildAccept', id: '1-0' }, true),
    null,
  );
});

// ------------------------------------------------------------ the board
test('board: three requests a day, the same for everyone, only fish that really bite that day', () => {
  const flags = ['bridge', 'district-harbor'];
  const start = kstDay(T0);
  for (let day = start; day < start + 120; day++) {
    const b = guildBoardOf(day, flags);
    assert.deepEqual(b, guildBoardOf(day, flags), 'deterministic');
    assert.ok(b.q.length >= 1 && b.q.length <= 3);
    assert.equal(b.q.at(-1).kind, 'new');
    const spots = guildBoardSpots(flags, day);
    for (const r of b.q.filter((x) => x.fish)) {
      const f = FISH_BY_ID[r.fish];
      assert.ok(
        !isLegend(f) && !packEvent(f.id) && !isBossFish(f.id),
        `${f.id} is askable`,
      );
      assert.ok(!ICE_FISH.some((x) => x.id === f.id), 'no ice-hole fish');
      assert.ok(
        f.spots.some((s) => spots.includes(s)),
        `${f.id} lives at an open water`,
      );
      const season = seasonOfDay(day),
        weather = weatherOf(day);
      const hours = Array.from({ length: 24 }, (_, h) => atHour(day, h));
      const ok = hours.filter((t) =>
        fishAvailable(f, {
          season,
          weather,
          now: t,
          level: 10,
          rod: 5,
          caught: [],
          events: [],
        }),
      );
      assert.ok(ok.length > 0, `${f.id} bites some time on day ${day}`);
      if (r.night) assert.ok(ok.some(isNighttime), `${f.id} bites at night`);
      if (r.rain) assert.ok(['rain', 'storm'].includes(weather));
      if (r.kind === 'size') assert.ok(r.cm >= f.cm[0] && r.cm <= f.cm[1]);
    }
    assert.ok(b.q.filter((x) => x.fish).length <= 2);
    if (b.q.length === 3) assert.notEqual(b.q[0].fish, b.q[1].fish);
  }
  // Frozen 연못·호수 in winter are not on the board.
  const winter = Array.from({ length: 200 }, (_, i) => start + i).find(
    (d) => seasonOfDay(d) === 'winter',
  );
  if (winter !== undefined) {
    const spots = guildBoardSpots(flags, winter);
    assert.ok(!spots.includes('ice') && !spots.includes('offshore'));
  }
  // Without the bridge flag the 바다 데크 fish are not asked for there.
  assert.ok(!guildBoardSpots([], start).includes('sea'));
});

test('request texts read like the design ("비 오는 밤의 … 40cm 이상", "은별 이상 …", "처음 낚는 종")', () => {
  assert.equal(
    guildRequestText({
      id: '1-0',
      kind: 'size',
      fish: 'eel',
      cm: 40,
      rain: true,
      night: true,
    }),
    `비 오는 밤의 ${FISH_BY_ID.eel.name} 40cm 이상`,
  );
  assert.equal(
    guildRequestText({ id: '1-1', kind: 'quality', fish: 'eel', q: 1 }),
    `은별 이상 ${FISH_BY_ID.eel.name}`,
  );
  assert.equal(
    guildRequestText({ id: '1-2', kind: 'new' }),
    '처음 낚는 종 한 마리',
  );
});

test('match: size with rain and night, quality at least, 처음 낚는 종', () => {
  const size = {
    id: '1-0',
    kind: 'size',
    fish: 'eel',
    cm: 40,
    rain: true,
    night: true,
  };
  const c = {
    fish: 'eel',
    cm: 41,
    quality: 0,
    isNew: false,
    rainy: true,
    night: true,
    allMet: false,
  };
  assert.ok(guildMatch(size, c));
  assert.ok(!guildMatch(size, { ...c, cm: 39 }));
  assert.ok(!guildMatch(size, { ...c, rainy: false }));
  assert.ok(!guildMatch(size, { ...c, night: false }));
  assert.ok(!guildMatch(size, { ...c, fish: 'crucian' }));
  const q = { id: '1-1', kind: 'quality', fish: 'eel', q: 1 };
  assert.ok(
    guildMatch(q, { ...c, quality: 1 }) &&
      guildMatch(q, { ...c, quality: 2 }) &&
      !guildMatch(q, { ...c, quality: 0 }),
  );
  assert.ok(!guildMatch({ ...q, q: 2 }, { ...c, quality: 1 }));
  const fresh = { id: '1-2', kind: 'new' };
  assert.ok(guildMatch(fresh, { ...c, isNew: true }));
  assert.ok(!guildMatch(fresh, c));
  const rare = FISH.find(
    (f) => f.weight < 10 && f.weight > 1 && f.spots.length,
  );
  assert.ok(
    guildMatch(fresh, { ...c, fish: rare.id, allMet: true }),
    'a friend who met everything may bring a rare one',
  );
});

// ------------------------------------------------------------ the request flow
test('requests: take one, only fish cast after it count, report at the board for 범 · 조합 점수, once', () => {
  const s = world(2);
  const [a, b] = s.members;
  const t = T0;
  const board = s.view(a, t).fishGuild.board;
  assert.equal(board.reqs.length, 3);
  const fresh = board.reqs.find((r) => r.kind === 'new');
  // A fish caught before taking the request does not count.
  landFish(s, a, 'crucian', 20, t);
  s.fails(
    a,
    { kind: 'guildClaim', id: fresh.id },
    t + 60_000,
    GUILD_REJECT.notAccepted,
  );
  s.act(a, { kind: 'guildAccept', id: fresh.id }, t + 61_000);
  s.fails(
    a,
    { kind: 'guildAccept', id: fresh.id },
    t + 62_000,
    GUILD_REJECT.accepted,
  );
  s.fails(
    a,
    { kind: 'guildClaim', id: fresh.id },
    t + 63_000,
    GUILD_REJECT.notMet,
  );
  // An old species again: no. A new one: yes.
  const r1 = landFish(s, a, 'crucian', 22, t + 120_000);
  assert.ok(
    !s.view(a, r1.landAt).fishGuild.board.reqs.find((r) => r.id === fresh.id)
      .met,
  );
  const other = FISH.find(
    (f) => f.spots.includes('river') && f.weight >= 20 && f.id !== 'crucian',
  );
  const r2 = landFish(s, a, other.id, other.cm[0], r1.landAt + 60_000);
  const v = s.view(a, r2.landAt).fishGuild;
  assert.ok(v.board.reqs.find((r) => r.id === fresh.id).met);
  const before = s.wallet(a),
    pts = s.guild(a).pts;
  s.act(a, { kind: 'guildClaim', id: fresh.id }, r2.landAt + 1_000);
  assert.equal(
    s.wallet(a) - before,
    GUILD_REQ_PAY.new.beom + (fresh.bait ? 0 : 0),
  );
  assert.ok(s.guild(a).pts >= pts + GUILD_REQ_PAY.new.pts);
  assert.equal(s.guild(a).reqN, 1);
  if (fresh.bait) assert.ok(s.inv(a, GUILD_BAIT) >= 1);
  s.fails(
    a,
    { kind: 'guildClaim', id: fresh.id },
    r2.landAt + 2_000,
    GUILD_REJECT.done,
  );
  // The board is the village's; b's progress is b's own.
  assert.deepEqual(
    s.view(b, r2.landAt).fishGuild.board.reqs.map((r) => r.id),
    board.reqs.map((r) => r.id),
  );
  assert.ok(
    !s.view(b, r2.landAt).fishGuild.board.reqs.find((r) => r.id === fresh.id)
      .done,
  );
  // Unknown or yesterday's requests are refused; tomorrow brings a new board.
  s.fails(
    a,
    { kind: 'guildAccept', id: '1-0' },
    r2.landAt + 3_000,
    GUILD_REJECT.request,
  );
  s.fails(
    a,
    { kind: 'guildAccept', id: 'x' },
    r2.landAt + 3_000,
    GUILD_REJECT.invalid,
  );
  const tomorrow = (kstDay(t) + 1) * DAY - KST + 3_600_000;
  const nb = s.view(a, tomorrow).fishGuild.board;
  assert.equal(nb.day, kstDay(t) + 1);
  assert.ok(nb.reqs.every((r) => !r.accepted && !r.done));
});

test('requests: a size request is met by its fish, big enough, under its sky and clock', () => {
  const start = kstDay(T0);
  // A day whose size request has no night condition keeps the test short; any day works with the clock.
  for (let day = start; day < start + 30; day++) {
    const s = world(1);
    const [a] = s.members;
    const board = guildBoardOf(day, s.life.flags ?? []);
    const size = board.q.find((r) => r.kind === 'size');
    if (!size) continue;
    const t = size.night ? atHour(day, 22) : atHour(day, 12);
    s.act(a, { kind: 'guildAccept', id: size.id }, t);
    const small = landFish(s, a, size.fish, size.cm - 1, t + 10_000);
    assert.ok(
      !s
        .view(a, small.landAt)
        .fishGuild.board.reqs.find((r) => r.id === size.id).met,
      'too small',
    );
    const t2 = size.night ? atHour(day, 23) : atHour(day, 13);
    const big = landFish(
      s,
      a,
      size.fish,
      size.cm,
      Math.max(t2, small.landAt + 1_000),
    );
    assert.ok(
      s.view(a, big.landAt).fishGuild.board.reqs.find((r) => r.id === size.id)
        .met,
      'big enough',
    );
    return;
  }
  assert.fail('no size request in a month');
});

// ------------------------------------------------------------ points and ranks
test("조합 점수: new species, the week's first cup catch, 협동 대물 points from FX3, rank prizes once", () => {
  const s = world(1);
  const [a] = s.members;
  const r1 = landFish(s, a, 'crucian', 20, T0);
  // New species (+10) and the week's first catch (+20); 가붕's first lesson (+5).
  assert.ok(s.guild(a).pts >= GUILD_NEW_SPECIES_PTS + GUILD_CUP_PTS);
  const p1 = s.guild(a).pts;
  const r2 = landFish(s, a, 'crucian', 21, r1.landAt + 60_000);
  assert.ok(
    s.guild(a).pts - p1 < GUILD_NEW_SPECIES_PTS,
    "same species, same week: no species or cup points (가붕's first step may count)",
  );
  // FX3: a won 협동 대물 left points; my next action drains them (guildAward → takeBossGuildPoints).
  s.life.fishx = { u: { [a.id]: { guild: BOSS_GUILD_PTS } } };
  assert.equal(s.view(a, r2.landAt).fishGuild.pending, BOSS_GUILD_PTS);
  s.act(
    a,
    {
      kind: 'guildAccept',
      id: s.view(a, r2.landAt).fishGuild.board.reqs[0].id,
    },
    r2.landAt + 1_000,
  );
  assert.equal(s.life.fishx?.u?.[a.id]?.guild, undefined, 'drained');
  assert.equal(s.guild(a).boss, 1);
  assert.equal(s.view(a, r2.landAt + 1_000).fishGuild.pending, 0);
  // Rank prizes: 조합원 (title, bait, a little 범), then 선임 (the guild flag), each once.
  const w0 = s.wallet(a);
  s.guild(a).pts = GUILD_RANK_PTS[2];
  s.act(
    a,
    {
      kind: 'guildAccept',
      id: s.view(a, r2.landAt).fishGuild.board.reqs[1].id,
    },
    r2.landAt + 2_000,
  );
  const g = s.guild(a);
  assert.equal(g.rank, 2);
  assert.ok(s.wallet(a) - w0 >= GUILD_RANK_PRIZES[1].beom);
  assert.ok(g.t.includes('조합원') && g.t.includes('선임 낚시꾼'));
  assert.equal(
    s.life.fishSeason?.u?.[a.id],
    undefined,
    "festival titles stay FX5's",
  );
  assert.equal(s.life.ext[a.id].furn['furn-guild-flag'], 1);
  assert.ok(s.inv(a, GUILD_BAIT) >= 2);
  const w1 = s.wallet(a);
  s.act(
    a,
    {
      kind: 'guildAccept',
      id: s.view(a, r2.landAt).fishGuild.board.reqs[2].id,
    },
    r2.landAt + 3_000,
  );
  assert.equal(s.life.ext[a.id].furn['furn-guild-flag'], 1, 'not twice');
  assert.equal(s.wallet(a), w1);
  const v = s.view(a, r2.landAt + 3_000).fishGuild;
  assert.equal(v.rank, 2);
  assert.equal(v.rankName, '선임');
  assert.equal(v.next.name, '명인');
});

test('shared readers: rank, gear tier (FX8), rumor tier (FX6), aquarium bonus (FX4)', () => {
  const s = world(1);
  const [a] = s.members;
  assert.equal(guildRank(s.life, a.id), 0);
  assert.equal(guildAquariumBonus(s.life, a.id), 0);
  s.life.fishGuild = { u: { [a.id]: { pts: GUILD_RANK_PTS[4], rank: 0 } } };
  assert.equal(guildRank(s.life, a.id), 4);
  assert.equal(guildGearTier(s.life, a.id), 4);
  assert.equal(guildRumorTier(s.life, a.id), 3);
  assert.equal(guildAquariumBonus(s.life, a.id), 3);
  assert.equal(rankOfPts(GUILD_RANK_PTS[3] - 1), 2);
  assert.equal(guildAquariumBonus(s.life, UIDS[3]), 0, 'a stranger is 견습');
});

// ------------------------------------------------------------ 가붕의 낚시 입문
test('가붕의 낚시 입문: 첫 입질 → 미끼 → 통발 → 첫 의뢰, in order, then a line in the 등대 일지', () => {
  const s = world(1);
  const [a] = s.members;
  assert.equal(s.view(a, T0).fishGuild.mentor.step, 0);
  const r1 = landFish(s, a, 'crucian', 20, T0);
  s.act(
    a,
    {
      kind: 'guildAccept',
      id: s.view(a, r1.landAt).fishGuild.board.reqs[2].id,
    },
    r1.landAt + 1_000,
  );
  assert.equal(s.guild(a).ment, 1, '첫 입질');
  // Bait on a cast.
  s.life.ext[a.id].inv = {
    ...(s.life.ext[a.id].inv ?? {}),
    bait: 3,
    crabpot: 1,
  };
  s.act(
    a,
    { kind: 'anglerCast', spot: 'river', bait: 'bait' },
    r1.landAt + 2_000,
  );
  s.act(
    a,
    { kind: 'anglerCancel', token: s.life.angling.u[a.id].cast.token },
    r1.landAt + 3_000,
  );
  assert.equal(s.guild(a).ment, 2, '미끼 쓰기 (counted on the next action)');
  // A pot at the river.
  s.act(a, { kind: 'crabSet', spot: 'river' }, r1.landAt + 4_000);
  s.act(
    a,
    {
      kind: 'guildAccept',
      id: s.view(a, r1.landAt).fishGuild.board.reqs[0].id,
    },
    r1.landAt + 5_000,
  );
  assert.equal(s.guild(a).ment, 3, '통발');
  // The first request: a new species.
  const other = FISH.find(
    (f) => f.spots.includes('river') && f.weight >= 20 && f.id !== 'crucian',
  );
  const r2 = landFish(s, a, other.id, other.cm[0], r1.landAt + 60_000);
  s.act(
    a,
    { kind: 'guildClaim', id: s.view(a, r2.landAt).fishGuild.board.reqs[2].id },
    r2.landAt + 1_000,
  );
  const g = s.guild(a);
  assert.equal(g.ment, 4);
  assert.equal(g.mentDay, kstDay(r2.landAt));
  const v = s.view(a, r2.landAt).fishGuild;
  assert.ok(v.mentor.done);
  assert.deepEqual(v.logbook, [{ actor: a.actor, day: kstDay(r2.landAt) }]);
  assert.ok(v.ach.find((x) => x.id === 'fx-mentor').done);
  // The logbook shows it on that day's page only.
  const story = guildLogbookStory(v);
  const day = kstDay(r2.landAt);
  assert.ok(
    logbookPage({ day, today: day, story }).lines.some(
      (l) => l.kind === 'story' && l.text.includes('낚시 입문'),
    ),
  );
  assert.ok(
    !logbookPage({ day: day + 1, today: day + 1, story }).lines.some(
      (l) => l.kind === 'story',
    ),
  );
});

// ------------------------------------------------------------ achievements and the 수첩
test('achievements: counted from FX1/FX3/FX5 records, each once, 조합 점수 and titles', () => {
  const s = world(1);
  const [a] = s.members;
  landFish(s, a, 'crucian', 20, T0);
  const g = s.guild(a);
  g.perf = 50;
  g.rn = FISH.slice(0, 10).map((f) => f.id);
  g.re = 1;
  s.life.angling.u[a.id].seen = Object.fromEntries(
    ['school', 'dolphin', 'whale', 'turtle'].map((k) => [
      k,
      { n: 1, first: T0, last: T0 },
    ]),
  );
  s.life.angling.u[a.id].log.starminnow = {
    n: 1,
    cm: 10,
    g: 10,
    q: 0,
    first: T0,
  };
  for (const f of ICE_FISH.slice(0, 3))
    s.life.angling.u[a.id].log[f.id] = {
      n: 1,
      cm: f.cm[0],
      g: 10,
      q: 0,
      first: T0,
    };
  s.life.fishSeason = {
    ...(s.life.fishSeason ?? {}),
    hist: [
      {
        id: 'smelt-1',
        kind: 'smelt',
        end: T0,
        ranks: [{ actor: a.actor, n: 3 }],
      },
    ],
  };
  const pts = g.pts;
  s.act(
    a,
    {
      kind: 'guildAccept',
      id: s.view(a, T0 + 600_000).fishGuild.board.reqs[0].id,
    },
    T0 + 600_000,
  );
  const v = s.view(a, T0 + 600_000).fishGuild;
  for (const id of [
    'fx-perfect-50',
    'fx-rain-10',
    'fx-bottle-re',
    'fx-sights-4',
    'fx-meteor',
    'fx-ice-3',
    'fx-smelt',
  ])
    assert.ok(v.ach.find((x) => x.id === id).done, id);
  assert.ok(s.guild(a).pts > pts);
  assert.ok(s.guild(a).t.includes('빗속의 낚시꾼'));
  const after = s.guild(a).pts;
  s.act(a, { kind: 'guildAccept', id: v.board.reqs[1].id }, T0 + 601_000);
  assert.equal(s.guild(a).pts, after, 'not twice');
});

test('수첩 완성: every fish of a 낚시터 → 미끼 묶음 · 조합 점수; of a season → title · 찌 꾸미기', () => {
  const s = world(1);
  const [a] = s.members;
  landFish(s, a, 'crucian', 20, T0);
  const log = s.life.angling.u[a.id].log;
  for (const id of placeBook('pond'))
    log[id] ??= { n: 1, cm: FISH_BY_ID[id].cm[0], g: 10, q: 0, first: T0 };
  s.act(
    a,
    {
      kind: 'guildAccept',
      id: s.view(a, T0 + 600_000).fishGuild.board.reqs[0].id,
    },
    T0 + 600_000,
  );
  const v = s.view(a, T0 + 600_000).fishGuild;
  assert.ok(v.book.spots.find((x) => x.spot === 'pond').done);
  assert.ok(s.inv(a, GUILD_BAIT) >= 1 && s.inv(a, 'bait-glow') >= 2);
  assert.ok(v.ach.find((x) => x.id === 'fx-place-1').done);
  const winter = v.book.seasons.find((x) => x.season === 'winter');
  assert.ok(winter.total > 0 && !winter.done);
});

// ------------------------------------------------------------ 조합 표적 미끼
test("조합 표적 미끼: my open requests' fish bite ×3; pots never take it", () => {
  const s = world(1);
  const [a] = s.members;
  const board = s.view(a, T0).fishGuild.board;
  const size = board.reqs.find((r) => r.fish);
  s.act(a, { kind: 'guildAccept', id: size.id }, T0);
  const w = fx2Cast(s.life, a.id, GUILD_BAIT, T0 + 1_000);
  assert.equal(w(size.fish), GUILD_BAIT_WEIGHT);
  assert.equal(fx2Cast(s.life, a.id, 'bait', T0 + 1_000)(size.fish), 1);
  assert.equal(fx2Cast(s.life, a.id, undefined, T0 + 1_000)(size.fish), 1);
  // Only target bait in the bag: the pot asks for ordinary bait.
  ((s.life.ext ??= {})[a.id] ??= {}).inv = { [GUILD_BAIT]: 3, crabpot: 1 };
  assert.throws(() => s.act(a, { kind: 'crabSet', spot: 'river' }, T0 + 2_000));
  assert.equal(s.inv(a, GUILD_BAIT), 3);
});

// ------------------------------------------------------------ saves
test('old saves read as empty; the reader drops junk, keeps limits and round-trips', () => {
  assert.deepEqual(readFishGuild(undefined), {});
  assert.deepEqual(readFishGuild({}), {});
  const uid = UIDS[0];
  const r = readFishGuild({
    board: {
      day: 20_000,
      q: [
        { id: '20000-0', kind: 'size', fish: 'eel', cm: 40 },
        { id: '19999-1', kind: 'new' },
        { id: '20000-2', kind: 'bogus' },
      ],
    },
    u: {
      [uid]: {
        pts: 1e12,
        rank: 9,
        done: Array.from({ length: 30 }, (_, i) => `20000-${i % 10}`),
        acc: { d: 20000, at: { '20000-0': 5, nope: 1 } },
        ach: ['fx-req-1', 'zzz'],
        rn: ['eel', 'nofish'],
        ment: 99,
      },
      'not-a-uid': { pts: 5 },
    },
    log: [
      { a: 0, d: 1 },
      { a: 99, d: 1 },
    ],
  });
  const g = r.fishGuild.u[uid];
  assert.equal(r.fishGuild.board.q.length, 1);
  assert.ok(g.pts <= 999_999 && g.rank <= 4 && g.ment === 4);
  assert.ok(g.done.length <= 9);
  assert.deepEqual(Object.keys(g.acc.at), ['20000-0']);
  assert.deepEqual(g.ach, ['fx-req-1']);
  assert.deepEqual(g.rn, ['eel']);
  assert.equal(Object.keys(r.fishGuild.u).length, 1);
  assert.equal(r.fishGuild.log.length, 1);
  // Through the whole life reader.
  const life = readLife({ ...emptyLife(), fishGuild: r.fishGuild });
  assert.deepEqual(life.fishGuild, r.fishGuild);
  assert.equal(readLife(emptyLife()).fishGuild, undefined);
});

// ------------------------------------------------------------ cloud: where to report
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';

function cloud(now0 = T0) {
  const s = {
    w: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} },
    now: now0,
  };
  const p = {
    id: crypto.randomUUID(),
    actor: 0,
    username: ACCOUNT_IDS[0],
    connection: crypto.randomUUID(),
    sequence: 0,
    epoch: 0,
    code: '',
  };
  s.p = p;
  s.run = async (op, extra = {}) => {
    const command = {
      op,
      connection: p.connection,
      ...(p.code ? { code: p.code } : {}),
      ...(!['read', 'wallet'].includes(op)
        ? { requestId: crypto.randomUUID(), sequence: ++p.sequence }
        : {}),
      ...(['open', 'join'].includes(op) ? { epoch: p.epoch } : {}),
      ...extra,
    };
    const r = cloudTransition(
      s.w,
      p,
      command,
      await commandHash(command),
      s.now,
    );
    s.w = r.state;
    p.epoch = r.response.epoch;
    if (r.response.code) p.code = r.response.code;
    return r.response;
  };
  s.act = (action) => s.run('action', { action });
  return s;
}

test('cloud: requests are taken anywhere and reported at the board (잡화점 before the harbor, then 낚시조합)', async () => {
  const s = cloud();
  assert.equal((await s.run('open')).ok, true);
  s.w.life.flags = [...(s.w.life.flags ?? []), 'district-market'];
  const id = `${kstDay(s.now)}-2`;
  const took = await s.act({ kind: 'guildAccept', id });
  assert.equal(took.ok, true, took.error);
  const away = await s.act({ kind: 'guildClaim', id });
  assert.equal(away.ok, false);
  assert.match(away.error, /등불 잡화점/);
  assert.equal((await s.act({ kind: 'area', area: 'market' })).ok, true);
  const there = await s.act({ kind: 'guildClaim', id });
  assert.equal(there.ok, false);
  assert.equal(
    there.error,
    GUILD_REJECT.notMet,
    'at the board the engine judges it',
  );
  s.w.life.flags = [...(s.w.life.flags ?? []), 'district-harbor'];
  const moved = await s.act({ kind: 'guildClaim', id });
  assert.match(moved.error, /낚시조합/);
});

// ------------------------------------------------------------ screens are wired
test('screens: board at 낚시조합 and 잡화점, 수첩 조합 쪽, 돌아온 오늘 line, menu window, 등대 일지 lines', async () => {
  const { readFileSync } = await import('node:fs');
  const src = (f) => readFileSync(new URL(`../app/${f}`, import.meta.url), 'utf8');
  const town = src('lounge/TownPanel.tsx');
  assert.match(town, /<GuildBoard \{\.\.\.base\} at="harbor" \/>/);
  assert.match(town, /<GuildBoard \{\.\.\.base\} at="general" \/>/);
  // The 잡화점 tab only before the harbor opens (then reports move to 낚시조합).
  assert.match(town, /life\.fishGuild && !life\.fishGuild\.board\.harbor/);
  const journal = src('lounge/FishingJournal.tsx');
  assert.match(journal, /id: 'guild'/);
  assert.match(journal, /<GuildBookPage /);
  assert.match(src('lounge/ReturnBoard.tsx'), /<GuildTodayNotice life=\{life\} onOpen=\{onFishGuild\} \/>/);
  const game = src('lounge-game.tsx');
  assert.match(game, /modal === 'fishGuild' && <GuildBoardModal /);
  assert.match(game, /onFishGuild=\{\(\) => setModal\('fishGuild'\)\}/);
  assert.match(game, /story=\{guildStory\}/);
  const board = src('lounge/FishGuild.tsx');
  // Only the server's two actions; reporting away from the board is disabled, not sent.
  assert.deepEqual([...new Set(board.match(/kind: '(guild\w+)'/g))].sort(), ["kind: 'guildAccept'", "kind: 'guildClaim'"]);
  assert.match(board, /disabled=\{busy \|\| !here\}/);
});
