// 낚시 대확장 FX3: 함께 하는 낚시 (협동 대물, 유리병 편지, 배 위 사건, 모임 기록).
import test from 'node:test';
import assert from 'node:assert/strict';
import { emptyLife, ensureLifeMember, lifeAction, lifeView, readLife } from '../app/lounge-life.ts';
import { newLoungeLedger, registerWallet, validateLedger, kstDay } from '../app/lounge-economy.ts';
import { FISH, FISH_BY_ID } from '../app/lounge-items.ts';
import { FISH_PROFILE } from '../app/lounge-fish-data.ts';
import { seasonOfDay, weekdayOf } from '../app/lounge-calendar.ts';
import { TICK_MS, botPlay } from '../app/lounge-fish-minigame.ts';
import { anglerCandidates, readAngling } from '../app/lounge-fish-engine.ts';
import {
  BOSS_FISH,
  BOSS_HITS_MAX,
  BOSS_HIT_MAX,
  BOSS_HP_BASE,
  BOSS_HP_PER,
  BOSS_OPEN_MS,
  BOSS_SCHEDULE,
  BOSS_GUILD_PTS,
  BOSS_DMG_LAND,
  BOSS_EASY_DMG,
} from '../app/lounge-fish-boss-data.ts';
import {
  BOTTLE_PRICE,
  BOTTLE_SEA_MAX,
  BOTTLE_TEXT_MAX,
  FX3_REJECT,
  SEA_EVENT_MS,
  bossDamage,
  bossHp,
  bossOpenAt,
  bossSlotOfDay,
  bossUpcoming,
  fx3AfterCatch,
  fx3Cast,
  readFishx,
  seaEventOf,
  takeBossGuildPoints,
} from '../app/lounge-fish-together.ts';
import { SIGHT_BY_ID } from '../app/lounge-fish-sights-data.ts';

const DAY = 86_400_000;
const UIDS = [0, 1, 2, 3].map((i) => `${i}${i}${i}${i}${i}${i}${i}${i}-1111-4111-8111-11111111111${i}`);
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
  s.fails = (m, a, now, message) => assert.throws(() => s.act(m, a, now), { message });
  s.view = (m, now) => lifeView(s.life, m.id, m.actor, now);
  s.inv = (m, id) => s.life.ext?.[m.id]?.inv?.[id] ?? 0;
  return s;
}
/** The next boss round from `from`. */
function nextRound(from = T0) {
  for (let d = kstDay(from); d < kstDay(from) + 14; d++) {
    const s = bossSlotOfDay(d);
    if (s && s.startsAt >= from) return s;
  }
  throw new Error('no round');
}
/** One boss fight: cast at the round's water, hook at the bite, play, land. */
function bossFight(s, m, slot, at, bot) {
  s.act(m, { kind: 'anglerCast', spot: slot.spot }, at);
  const cast = s.life.angling.u[m.id].cast;
  s.act(m, { kind: 'anglerHook', token: cast.token }, cast.biteAt + 100);
  const fight = s.life.angling.u[m.id].fight;
  const play = botPlay(fight.setup, bot);
  const landAt = cast.biteAt + 100 + play.result.ticks * TICK_MS + 50;
  s.act(m, { kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
  return { cast, fight, play, landAt, last: s.view(m, landAt).angling.me.last };
}

// ------------------------------------------------------------ B1 schedule and data
test('boss data: eight new species, two per season, never rolled at an ordinary water', () => {
  assert.equal(BOSS_FISH.length, 8);
  for (const f of BOSS_FISH) {
    assert.ok(FISH_BY_ID[f.id], `${f.id} is in the catalog`);
    assert.deepEqual(f.spots, [], 'no ordinary spot');
    assert.ok(FISH_PROFILE[f.id], `${f.id} has a fight profile`);
    assert.ok(f.sell >= 2_000 && f.sell <= 3_000, 'price inside the rare range (§8)');
  }
  for (const season of ['spring', 'summer', 'autumn', 'winter']) {
    const slots = BOSS_SCHEDULE[season];
    assert.deepEqual(slots.map((x) => x.weekday), [2, 6], 'Tuesday and Saturday');
    for (const x of slots) assert.ok(FISH_BY_ID[x.fish].seasons.includes(season), `${x.fish} in ${season}`);
  }
  assert.equal(new Set(Object.values(BOSS_SCHEDULE).flat().map((x) => x.fish)).size, 8, 'every boss has a round');
  for (const spot of ['river', 'pond', 'lake', 'rocks', 'rapids', 'bridge'])
    assert.ok(!anglerCandidates(spot, { season: 'spring', weather: 'sunny', now: T0 }).some((f) => f.id.startsWith('boss')));
});

test('boss schedule: Tuesday and Saturday 21:00 KST for 30 minutes, noticed a week ahead', () => {
  let found = 0;
  for (let d = kstDay(T0); d < kstDay(T0) + 28; d++) {
    const s = bossSlotOfDay(d);
    if (![2, 6].includes(weekdayOf(d))) {
      assert.equal(s, null);
      continue;
    }
    found += 1;
    const kst = new Date(s.startsAt + 9 * 3_600_000);
    assert.equal(kst.getUTCHours(), 21);
    assert.equal(kst.getUTCMinutes(), 0);
    assert.equal(s.endsAt - s.startsAt, BOSS_OPEN_MS);
    assert.equal(s.fish, BOSS_SCHEDULE[seasonOfDay(d)].find((x) => x.weekday === weekdayOf(d)).fish);
    assert.equal(bossOpenAt(s.startsAt - 1), null);
    assert.equal(bossOpenAt(s.startsAt).key, s.key);
    assert.equal(bossOpenAt(s.endsAt - 1).key, s.key);
    assert.equal(bossOpenAt(s.endsAt), null);
  }
  assert.equal(found, 8, 'two a week');
  const ahead = bossUpcoming(T0);
  assert.ok(ahead.length >= 2 && ahead.length <= 3, 'one week of notices');
  assert.ok(ahead.every((s) => s.startsAt - T0 <= 7 * DAY && s.endsAt > T0));
});

test('boss stamina: more friends need fewer hits each; one friend can still win', () => {
  assert.equal(bossHp(0), BOSS_HP_BASE + BOSS_HP_PER);
  const clean = 1_300; // about one landed fight
  const each = (n) => Math.ceil(bossHp(n) / n / clean);
  assert.ok(each(1) <= BOSS_HITS_MAX, 'solo is possible');
  assert.ok(each(2) < each(1) && each(4) < each(2) && each(8) <= each(4), [1, 2, 4, 8].map(each).join(","));
});

// ------------------------------------------------------------ B1 fights
test('boss damage: 쉬운 손맛 counts ×0.8 (its zone is 1.4× wider)', () => {
  const slot = nextRound(), s = world(1);
  const { setup } = bossFight(s, s.members[0], slot, slot.startsAt + 10_000).fight;
  const landed = { caught: true, perfect: false, ticks: 0 };
  assert.equal(bossDamage(setup, [], landed), BOSS_DMG_LAND);
  assert.equal(bossDamage({ ...setup, easy: true }, [], landed), Math.round(BOSS_DMG_LAND * BOSS_EASY_DMG));
});

test('boss round: a cast at its water hooks the boss, the replayed fight becomes damage, hits are capped', () => {
  const slot = nextRound();
  const s = world(2);
  const [a, b] = s.members;
  // Before the round: an ordinary fish.
  s.act(a, { kind: 'anglerCast', spot: slot.spot }, slot.startsAt - 60_000);
  assert.ok(!s.life.angling.u[a.id].cast.fish.startsWith('boss'));
  s.act(a, { kind: 'anglerCancel', token: s.life.angling.u[a.id].cast.token }, slot.startsAt - 50_000);
  // Another water during the round: ordinary.
  const other = slot.spot === 'pond' ? 'river' : 'pond';
  s.act(a, { kind: 'anglerCast', spot: other }, slot.startsAt + 1_000);
  assert.ok(!s.life.angling.u[a.id].cast.fish.startsWith('boss'));
  s.act(a, { kind: 'anglerCancel', token: s.life.angling.u[a.id].cast.token }, slot.startsAt + 2_000);
  // The round's water: the boss.
  const r = bossFight(s, a, slot, slot.startsAt + 10_000);
  assert.equal(r.cast.fish, slot.fish);
  assert.equal(r.fight.setup.treasure, null, 'no chest in a boss fight');
  assert.equal(r.last.reason, 'boss');
  assert.equal(r.last.fish, slot.fish);
  const round = s.life.fishx.boss.find((x) => x.key === slot.key);
  const d = round.hits[a.id].d;
  assert.equal(d, bossDamage(r.fight.setup, r.play.runs, r.play.result));
  assert.ok(d > 0 && d <= BOSS_HIT_MAX);
  assert.equal(s.inv(a, slot.fish), 0, 'no boss in the bag from a hit');
  assert.equal(s.life.angling.u[a.id].log?.[slot.fish], undefined);
  // The view: progress bar, ranking and my last hit.
  const v = s.view(b, r.landAt).fishx.boss;
  assert.equal(v.current.status, 'open');
  assert.equal(v.current.dmg, d);
  assert.equal(v.current.hp, bossHp(1));
  assert.deepEqual(v.current.fighters.map((f) => f.actor), [0]);
  assert.equal(s.view(a, r.landAt).fishx.boss.myLastHit.d, d);
  // Cap: after BOSS_HITS_MAX hits the water gives ordinary fish again.
  round.hits[a.id].n = BOSS_HITS_MAX;
  round.hits[a.id].d = 1;
  s.act(a, { kind: 'anglerCast', spot: slot.spot }, r.landAt + 1_000);
  assert.ok(!s.life.angling.u[a.id].cast.fish.startsWith('boss'), 'cap reached');
  // Another friend still gets the boss.
  s.act(b, { kind: 'anglerCast', spot: slot.spot }, r.landAt + 2_000);
  assert.equal(s.life.angling.u[b.id].cast.fish, slot.fish);
});

test('boss win: every fighter gets the boss (own size), the album photo, the news and 조합 점수 for FX2', () => {
  const slot = nextRound();
  const s = world(3);
  const [a, b, c] = s.members;
  s.act(a, { kind: 'anglerCast', spot: slot.spot }, slot.startsAt + 5_000);
  // Friends b and c have already fought hard this round.
  const round = s.life.fishx.boss.find((x) => x.key === slot.key);
  round.hits[b.id] = { a: b.actor, d: 9_000, n: 6 };
  round.hits[c.id] = { a: c.actor, d: 8_000, n: 6, e: true };
  s.act(a, { kind: 'anglerCancel', token: s.life.angling.u[a.id].cast.token }, slot.startsAt + 6_000);
  // a's hit tips it over (3 fighters: 22,000).
  round.hits[a.id] = { a: a.actor, d: bossHp(3) - 17_000 - 1, n: 2 };
  let r;
  for (let i = 0; i < 6; i++) {
    r = bossFight(s, a, slot, slot.startsAt + 60_000 * (i + 1));
    if (s.life.fishx.boss.find((x) => x.key === slot.key).won) break;
  }
  const won = s.life.fishx.boss.find((x) => x.key === slot.key);
  assert.ok(won.won, 'the round is won');
  const f = FISH_BY_ID[slot.fish];
  for (const m of [a, b, c]) {
    assert.equal(s.inv(m, slot.fish), 1, `${m.actor} got the boss`);
    const cm = won.sizes[m.id];
    assert.ok(cm >= f.cm[0] && cm <= f.cm[1]);
    assert.equal(s.life.angling.u[m.id].log[slot.fish].cm, cm);
    assert.ok(s.life.ext[m.id].dex.includes(slot.fish));
    assert.equal(takeBossGuildPoints(s.life, m.id), BOSS_GUILD_PTS);
  }
  // 쉬운 손맛 caps the size (one reward lowered).
  assert.ok(won.sizes[c.id] <= f.cm[0] + Math.floor((f.cm[1] - f.cm[0]) * 0.8));
  assert.ok(s.life.memories.some((x) => x.kind === 'bigfish' && x.actors.length === 3));
  assert.ok(s.life.news.some((d) => d.lines.some((l) => l.key === `boss:${slot.key}`)));
  const v = s.view(a, r.landAt).fishx.boss.current;
  assert.equal(v.status, 'won');
  assert.equal(v.dmg, v.hp);
  assert.deepEqual(v.fighters.map((x) => x.actor), [1, 2, 0].sort((p, q) => won.hits[UIDS[q]].d - won.hits[UIDS[p]].d));
  // After the win the water is ordinary again.
  s.act(a, { kind: 'anglerCast', spot: slot.spot }, r.landAt + 1_000);
  assert.ok(!s.life.angling.u[a.id].cast.fish.startsWith('boss'));
});

test('boss loss: 30 minutes out it got away (one news line); a fight cast in time may land a little later', () => {
  const slot = nextRound();
  const s = world(1);
  const [a] = s.members;
  s.act(a, { kind: 'anglerCast', spot: slot.spot }, slot.endsAt - 20_000);
  const cast = s.life.angling.u[a.id].cast;
  assert.equal(cast.fish, slot.fish);
  s.act(a, { kind: 'anglerHook', token: cast.token }, cast.biteAt + 100);
  const fight = s.life.angling.u[a.id].fight;
  const play = botPlay(fight.setup);
  s.act(a, { kind: 'anglerLand', token: fight.token, runs: play.runs }, cast.biteAt + 100 + play.result.ticks * TICK_MS + 50);
  assert.equal(s.life.fishx.boss[0].hits[a.id].n, 1, 'counted after the bell');
  // The next morning: any cast settles the round.
  s.act(a, { kind: 'anglerCast', spot: 'pond' }, slot.endsAt + 12 * 3_600_000);
  assert.equal(s.life.fishx.boss[0].lost, true);
  assert.ok(s.life.news.some((d) => d.lines.some((l) => l.key === `boss-lost:${slot.key}`)));
  assert.equal(s.view(a, slot.endsAt + 12 * 3_600_000).fishx.boss.current.status, 'lost');
});

// ------------------------------------------------------------ B3 bottles
test('bottles: buy 500범, launch at the water with the mail checks, 50 afloat, never my own back', () => {
  const s = world(2);
  const [a, b] = s.members;
  const before = s.ledger.accounts[`wallet-${a.id}`];
  s.fails(a, { kind: 'bottleLaunch', spot: 'sea', text: '안녕' }, T0, FX3_REJECT.bottleNone);
  s.act(a, { kind: 'bottleBuy' }, T0);
  assert.equal(s.ledger.accounts[`wallet-${a.id}`], before - BOTTLE_PRICE);
  s.act(a, { kind: 'bottleBuy' }, T0 + 1);
  assert.equal(s.view(a, T0).fishx.bottles.empty, 2);
  s.fails(a, { kind: 'bottleLaunch', spot: 'pond', text: '안녕' }, T0 + 10_000, FX3_REJECT.bottleSpot);
  assert.throws(() => s.act(a, { kind: 'bottleLaunch', spot: 'sea', text: '가'.repeat(BOTTLE_TEXT_MAX + 1) }, T0 + 10_000));
  assert.throws(() => s.act(a, { kind: 'bottleLaunch', spot: 'sea', text: '   ' }, T0 + 10_000));
  s.act(a, { kind: 'bottleLaunch', spot: 'sea', text: '가'.repeat(BOTTLE_TEXT_MAX) }, T0 + 10_000);
  // Same text cooldown as mail.
  s.fails(a, { kind: 'bottleLaunch', spot: 'river', text: '두 번째' }, T0 + 11_000, FX3_REJECT.textRate);
  assert.equal(s.life.fishx.sea.length, 1);
  assert.equal(s.view(a, T0).fishx.bottles.mine, 1);
  // My own bottle never comes back to me.
  for (let i = 0; i < 400; i++) fx3AfterCatch(s.life, a.id, a.actor, 'sea', `t${i}`, 'crucian', 20, T0 + 20_000);
  assert.equal(s.life.fishx.sea.length, 1);
  assert.equal(s.life.fishx.u[a.id].got, undefined);
  // A friend fishes it up sooner or later (sea/river only).
  for (let i = 0; i < 400 && s.life.fishx.sea; i++) fx3AfterCatch(s.life, b.id, b.actor, 'pond', `p${i}`, 'crucian', 20, T0 + 20_000);
  assert.equal(s.life.fishx.sea.length, 1, 'never from a pond');
  let found = -1;
  for (let i = 0; i < 400 && s.life.fishx.sea; i++) {
    fx3AfterCatch(s.life, b.id, b.actor, 'river', `r${i}`, 'crucian', 20, T0 + 3 * DAY);
    found = i;
  }
  assert.ok(!s.life.fishx.sea, `found after ${found + 1} catches`);
  const v = s.view(b, T0 + 3 * DAY).fishx.bottles;
  assert.equal(v.got.length, 1);
  assert.equal(v.got[0].a, a.actor);
  assert.equal(v.got[0].at, T0 + 10_000, '○○가 3일 전에 띄운 병');
  assert.equal(v.unread, 1);
  assert.equal(s.life.angling.u[b.id].flot.bottle.n, 1, '표류물 수첩');
  s.act(b, { kind: 'bottleRead', id: v.got[0].id }, T0 + 3 * DAY);
  assert.equal(s.view(b, T0 + 3 * DAY).fishx.bottles.unread, 0);
  // A reply goes back to sea, marked for the writer.
  s.act(b, { kind: 'bottleBuy' }, T0 + 3 * DAY);
  s.fails(b, { kind: 'bottleLaunch', spot: 'rocks', text: '답장', re: 'b-zzz' }, T0 + 3 * DAY + 5_000, FX3_REJECT.letter);
  s.act(b, { kind: 'bottleLaunch', spot: 'rocks', text: '답장이에요', re: v.got[0].id }, T0 + 3 * DAY + 5_000);
  assert.equal(s.life.fishx.sea.at(-1).re, a.actor);
  // The sea keeps 50 (oldest drift away).
  s.life.fishx.sea = Array.from({ length: BOTTLE_SEA_MAX }, (_, i) => ({ id: `b-x${i}`, from: b.id, a: b.actor, text: `병 ${i}`, at: T0 + i }));
  s.act(a, { kind: 'bottleLaunch', spot: 'sea', text: '새 병' }, T0 + 4 * DAY);
  assert.equal(s.life.fishx.sea.length, BOTTLE_SEA_MAX);
  assert.equal(s.life.fishx.sea[0].id, 'b-x1');
  assert.equal(s.life.fishx.sea.at(-1).text, '새 병');
});

// ------------------------------------------------------------ B4 배 위 사건
test('배 위 사건: one sailing, one shared event; rare ×2 for three minutes and a 목격 entry', () => {
  let trip;
  for (let i = 0; i < 200 && !trip; i++) if (seaEventOf({ id: `sail-${i}`, dep: T0 })) trip = { id: `sail-${i}`, dep: T0, fare: 0 };
  let quiet = 0;
  for (let i = 0; i < 1_000; i++) if (!seaEventOf({ id: `q-${i}`, dep: T0 })) quiet += 1;
  assert.ok(quiet > 600 && quiet < 800, `about 70% of sailings stay quiet (${quiet})`);
  const ev = seaEventOf(trip);
  assert.ok(SIGHT_BY_ID[ev.kind], `${ev.kind} is a 목격 id`);
  assert.equal(ev.end - ev.start, SEA_EVENT_MS);
  const s = world(2);
  const [a, b] = s.members;
  s.life.voyage = { u: { [a.id]: { trip: { ...trip } }, [b.id]: { trip: { ...trip } } } };
  assert.equal(fx3Cast(s.life, a.id, 'offshore', ev.start - 1).rare, 1);
  assert.equal(fx3Cast(s.life, a.id, 'offshore', ev.start).rare, 2);
  assert.equal(fx3Cast(s.life, a.id, 'pond', ev.start).rare, 1);
  assert.equal(fx3Cast(s.life, a.id, 'offshore', ev.end).rare, 1);
  assert.equal(s.life.angling.u[a.id].seen[ev.kind].n, 1);
  fx3Cast(s.life, a.id, 'offshore', ev.start + 1_000);
  assert.equal(s.life.angling.u[a.id].seen[ev.kind].n, 1, 'one sailing counts once');
  assert.equal(s.view(b, ev.start + 10).fishx.seaEvent.kind, ev.kind, 'the friend aboard sees it too');
  s.fails(b, { kind: 'fishSight' }, ev.start - 10, FX3_REJECT.sight);
  s.act(b, { kind: 'fishSight' }, ev.start + 10);
  s.act(b, { kind: 'fishSight' }, ev.start + 20);
  assert.equal(s.life.angling.u[b.id].seen[ev.kind].n, 1);
});

// ------------------------------------------------------------ 함께 낚시 모임 기록
test('함께 낚시 모임: catches at its water during the meeting, one album photo when it ends', () => {
  const s = world(3);
  const [a, b, c] = s.members;
  s.act(a, { kind: 'gathering', op: 'create', place: 'pond-fishing', duration: 30 }, T0);
  const id = s.life.gatherings.records[0].id;
  s.act(b, { kind: 'gathering', op: 'join', id }, T0 + 1_000);
  fx3AfterCatch(s.life, a.id, a.actor, 'pond', 'x1', 'crucian', 22, T0 + 60_000);
  fx3AfterCatch(s.life, b.id, b.actor, 'pond', 'x2', 'koi', 61, T0 + 120_000);
  fx3AfterCatch(s.life, c.id, c.actor, 'pond', 'x3', 'crucian', 25, T0 + 130_000); // not in the meeting
  fx3AfterCatch(s.life, a.id, a.actor, 'river', 'x4', 'crucian', 25, T0 + 140_000); // another water
  assert.equal(s.life.fishx.meets[0].catches.length, 2);
  const running = s.view(b, T0 + 200_000).fishx.meets[0];
  assert.equal(running.done, false);
  assert.equal(running.count, 2);
  s.act(a, { kind: 'gathering', op: 'finish', id }, T0 + 300_000);
  // The next fishing action anywhere settles it.
  fx3Cast(s.life, c.id, 'river', T0 + 400_000);
  const m = s.life.fishx.meets[0];
  assert.equal(m.done, true);
  const photo = s.life.memories.filter((x) => x.kind === 'fishmeet');
  assert.equal(photo.length, 1);
  assert.deepEqual(photo[0].actors, [0, 1]);
  assert.match(photo[0].text, /비단잉어 61cm/);
  fx3Cast(s.life, c.id, 'river', T0 + 500_000);
  assert.equal(s.life.memories.filter((x) => x.kind === 'fishmeet').length, 1, 'once');
  assert.equal(s.view(a, T0 + 500_000).fishx.meets[0].done, true);
});

// ------------------------------------------------------------ saves
test('old saves read as empty; the reader drops junk and keeps the limits', () => {
  const life = readLife({ ...structuredClone(ensureLifeMember(emptyLife(), UIDS[0], 0)) });
  assert.equal(life.fishx, undefined);
  assert.deepEqual(readFishx(undefined), {});
  assert.deepEqual(readFishx({ boss: 'x', sea: [{ id: 'nope' }], u: { bad: {} } }), {});
  const sea = Array.from({ length: 70 }, (_, i) => ({ id: `b-${i}`, from: UIDS[0], a: 0, text: `t${i}`, at: i }));
  const r = readFishx({
    sea,
    boss: [{ key: '20000-pond', fish: 'bosscatfish', spot: 'pond', startsAt: 5, hits: { [UIDS[0]]: { a: 0, d: 10, n: 99 }, [UIDS[1]]: { a: 1, d: 10, n: 2 } } }],
    u: { [UIDS[0]]: { empty: 99, got: [{ id: 'b-1', a: 1, text: 'hi', at: 1, got: 2 }] } },
  }).fishx;
  assert.equal(r.sea.length, BOTTLE_SEA_MAX);
  assert.equal(r.sea[0].id, 'b-20', 'the newest 50');
  assert.deepEqual(Object.keys(r.boss[0].hits), [UIDS[1]], 'hits past the cap are dropped');
  assert.equal(r.u[UIDS[0]].empty, 5);
  // The angling reader keeps the new 'boss' result and the 목격 id 'school'.
  const a = readAngling({ u: { [UIDS[0]]: { last: { ok: true, at: 5, reason: 'boss', fish: 'bosskoi' }, seen: { school: { n: 1, first: 1 } } } } }).angling.u[UIDS[0]];
  assert.equal(a.last.reason, 'boss');
  assert.equal(a.seen.school.n, 1);
  assert.ok(FISH.filter((f) => f.id.startsWith('boss')).length === 8);
});

// ------------------------------------------------------------ cloud: where it happens
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';
import { FISH_STAND } from '../app/lounge-village-spots.ts';
import { villageToNetwork } from '../app/lounge-village-layout.ts';
import { CAST_REJECT } from '../app/lounge-fish-reach.ts';

function cloud(now0 = T0) {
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

test('cloud: bottles are bought at 등불 잡화점 and launched at the water (like a cast)', async () => {
  const s = cloud();
  assert.equal((await s.run('open')).ok, true);
  s.w.life.flags = [...(s.w.life.flags ?? []), 'district-market'];
  const away = await s.act({ kind: 'bottleBuy' });
  assert.equal(away.ok, false);
  assert.match(away.error, /등불 잡화점/);
  assert.equal((await s.act({ kind: 'area', area: 'market' })).ok, true, 'to 시장 거리');
  const bought = await s.act({ kind: 'bottleBuy' });
  assert.equal(bought.ok, true, bought.error);
  assert.equal(s.w.life.fishx.u[s.p.id].empty, 1);
  // Launch: not from the market; at the river stand it goes.
  s.now += 10_000;
  assert.equal((await s.act({ kind: 'bottleLaunch', spot: 'river', text: '안녕, 누구든' })).error, CAST_REJECT);
  const river = FISH_STAND.river;
  assert.equal((await s.act({ kind: 'area', area: 'village', ...villageToNetwork({ x: river.x, z: river.z }) })).ok, true);
  s.now += 10_000;
  const sent = await s.act({ kind: 'bottleLaunch', spot: 'river', text: '안녕, 누구든' });
  assert.equal(sent.ok, true, sent.error);
  assert.equal(s.w.life.fishx.sea.length, 1);
});
