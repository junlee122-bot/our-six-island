// 낚시 대확장 FX9: 봄 벚꽃 산천어 축제 · 여름 밤낚시 대회 · 가을 전어 축제 (B2).
// handover/design/design-fishing-expansion-2026-12.md §3 B2. The frame is FX5's
// (lounge-fish-festival.ts); these only add rows and a few rules.
import test from 'node:test';
import assert from 'node:assert/strict';
import { FISH_BY_ID, FURNITURE_BY_REF, SPOT_INFO } from '../app/lounge-items.ts';
import { FISH_FESTS, FISH_FEST_BY_KIND, NOTICE_DAYS, ROD_DECO_NAME, festAmount, fishFestAt, fishFestNoticed, fishFestOnDay, fishFestScore, fishFestSeasonOk, fishFestWhen, nextFishFest } from '../app/lounge-fish-festival.ts';
import { FX9_FESTS, FX9_FURNITURE, FX9_FURNITURE_ART } from '../app/lounge-fish-festival-fx9.ts';
import { GRILL_MS, GRILL_REJECT, festCatchOk, festStock } from '../app/lounge-fish-fest-plus.ts';
import { festRanks, noteSeasonCatch, readFishSeason, seasonCastMods } from '../app/lounge-fish-season.ts';
import { ROD_DECO_LOOK } from '../app/lounge-fish-gear-data.ts';
import { rodDecoName } from '../app/lounge-fish-gear.ts';
import { FURNITURE_ART } from '../app/lounge-furniture-art.ts';
import { catalogEntry } from '../app/lounge-bedroom-catalog.ts';
import { cycleSeasonOfDay, isNighttime, weekdayOf } from '../app/lounge-calendar.ts';
import { kstDay, newLoungeLedger, registerWallet, validateLedger } from '../app/lounge-economy.ts';
import { emptyLife, ensureLifeMember, lifeAction, lifeView, readLife } from '../app/lounge-life.ts';
import { spotBlock } from '../app/lounge-life-plus.ts';
import { TICK_MS, botPlay } from '../app/lounge-fish-minigame.ts';
import { rarityOf } from '../app/lounge-fish-engine.ts';

const HOUR = 3_600_000,
  MIN = 60_000;
const kst = (date, h, m = 0) => Date.parse(`${date}T00:00:00Z`) - 9 * HOUR + h * HOUR + m * MIN;
const UIDS = ['11111111-1111-4111-8111-111111111111', '22222222-2222-4222-8222-222222222222', '33333333-3333-4333-8333-333333333333'];
const SPRING = '2027-01-02',
  SUMMER = '2026-12-12',
  AUTUMN = '2026-12-19';

function world() {
  const members = UIDS.map((id, actor) => ({ id, actor }));
  let life = emptyLife(),
    ledger = newLoungeLedger();
  for (const m of members) {
    life = ensureLifeMember(life, m.id, m.actor);
    ledger = registerWallet(ledger, `wallet-${m.id}`);
  }
  const s = { life, ledger, members };
  s.act = (m, a, at) => {
    const next = lifeAction(s.life, s.ledger, m, a, at);
    s.life = next.life;
    s.ledger = next.ledger;
    validateLedger(s.ledger);
    return next;
  };
  s.fails = (m, a, at, message) => assert.throws(() => s.act(m, a, at), { message });
  s.view = (m, at) => lifeView(s.life, m.id, m.actor, at);
  s.give = (m, item, n) => {
    const x = ((s.life.ext ??= {})[m.id] ??= {});
    (x.inv ??= {})[item] = (x.inv[item] ?? 0) + n;
  };
  s.rod = (m, rod) => {
    const u = (((s.life.growth ??= {}).u ??= {})[m.id] ??= {});
    u.tools = { ...u.tools, rod };
  };
  s.wallets = () => members.map((m) => s.ledger.accounts[`wallet-${m.id}`].balance);
  s.fish = (m, at, spot) => {
    s.act(m, { kind: 'anglerCast', spot }, at);
    const cast = s.view(m, at).angling.me.cast;
    const hookAt = cast.biteAt + 100;
    s.act(m, { kind: 'anglerHook', token: cast.token, easy: true }, hookAt);
    const fight = s.view(m, hookAt).angling.me.fight;
    const play = botPlay(fight.setup);
    const landAt = hookAt + play.result.ticks * TICK_MS + 50;
    s.act(m, { kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
    const last = s.view(m, landAt).angling.me.last;
    return [last.ok ? last : null, landAt];
  };
  return s;
}

// ------------------------------------------------------------ dates and data
test('one festival per game season, day 6 (토) at 21:00 KST, a week of notice; smelt untouched', () => {
  assert.deepEqual(FISH_FESTS.map((f) => f.season).sort(), ['autumn', 'spring', 'summer', 'winter']);
  assert.equal(FX9_FESTS.length, 3);
  for (const def of FISH_FESTS) {
    assert.equal(def.hour, 21, def.kind);
    assert.equal(def.day, 6, def.kind);
  }
  for (const [date, kind] of [
    [SPRING, 'blossom'],
    [SUMMER, 'night'],
    [AUTUMN, 'shad'],
    ['2026-12-26', 'smelt'],
  ]) {
    const start = kst(date, 21),
      slot = fishFestAt(start);
    assert.equal(slot?.kind, kind, date);
    assert.equal(weekdayOf(slot.day), 6, `${kind} on a Saturday`);
    assert.ok(fishFestSeasonOk(slot));
    assert.equal(fishFestAt(start - 1), null);
    assert.equal(fishFestAt(slot.end), null);
    assert.equal(fishFestOnDay(slot.day + 28).kind, kind, 'every 28 days');
    assert.ok(!fishFestNoticed(slot, kst(date, 0) - (NOTICE_DAYS * 24 + 1) * HOUR));
    assert.ok(fishFestNoticed(slot, kst(date, 0) - NOTICE_DAYS * 24 * HOUR));
  }
  assert.equal(fishFestWhen(fishFestAt(kst(SUMMER, 21))), '12월 12일(토) 21시');
  // Today (12월 7일) the next one is the 밤낚시 대회, already on the notice board.
  const next = nextFishFest(kst('2026-12-07', 12));
  assert.equal(next.kind, 'night');
  assert.ok(fishFestNoticed(next, kst('2026-12-07', 12)));
  // The four never share a day.
  const days = new Set();
  for (let d = kstDay(kst('2026-11-30', 12)); d < kstDay(kst('2026-11-30', 12)) + 56; d++) if (fishFestOnDay(d)) days.add(d);
  assert.equal(days.size, 8);
  // Smelt kept its rules and text.
  const smelt = FISH_FEST_BY_KIND.smelt;
  assert.equal(smelt.minutes, 30);
  assert.equal(smelt.total.replace('{n}', '12'), '빙어 12마리를 낚았어요');
  assert.equal(smelt.night, undefined);
  assert.equal(smelt.stock, undefined);
});

test('밤낚시 대회 (20 min) sits inside the 밤 항구 hours the whole time', () => {
  const def = FISH_FEST_BY_KIND.night;
  assert.equal(def.host, '럭스');
  assert.equal(def.minutes, 20);
  assert.ok(SPOT_INFO.harbor.night);
  const start = kst(SUMMER, 21);
  for (let t = start; t < start + def.minutes * MIN; t += 15_000) {
    assert.ok(isNighttime(t), new Date(t).toISOString());
    assert.equal(spotBlock('harbor', [], 1, t), '');
  }
});

test('prizes: furniture, titles and 꾸미기 only (never 범); every piece has art, a room row and a rod look', () => {
  const titles = new Set();
  for (const def of FISH_FESTS) {
    for (const p of [def.join, ...def.top]) {
      assert.deepEqual(
        Object.keys(p).filter((k) => !['furniture', 'title', 'deco'].includes(k)),
        [],
        `${def.kind} prize keys`,
      );
      if (p.furniture) {
        assert.ok(FURNITURE_BY_REF[p.furniture]?.unsold, p.furniture);
        assert.equal(FURNITURE_BY_REF[p.furniture].price, 0);
        assert.ok(FURNITURE_ART[p.furniture], `${p.furniture} art`);
        assert.ok(catalogEntry(p.furniture), `${p.furniture} room row`);
      }
      if (p.deco) {
        assert.ok(ROD_DECO_LOOK[p.deco], `${p.deco} look`);
        assert.ok(ROD_DECO_NAME[p.deco], `${p.deco} name`);
        assert.notEqual(rodDecoName(p.deco), p.deco);
      }
      if (p.title) {
        assert.ok(!titles.has(p.title), p.title);
        titles.add(p.title);
      }
    }
    assert.equal(def.top.length, 3);
  }
  for (const f of FX9_FURNITURE) {
    assert.ok(FX9_FURNITURE_ART[f.ref].startsWith('/assets/lounge/fishing/'));
    assert.equal(catalogEntry(f.ref).name, f.name);
  }
});

// ------------------------------------------------------------ rules
test('score rules: 산천어류 length at the falls, 희귀종 points at night only, 전어 count at sea', () => {
  const spring = FISH_FEST_BY_KIND.blossom,
    night = FISH_FEST_BY_KIND.night,
    shad = FISH_FEST_BY_KIND.shad;
  assert.equal(fishFestScore(spring, 'trout', 'falls', 41, 30), 41);
  assert.equal(fishFestScore(spring, 'rainbow', 'falls', 52, 30), 52);
  assert.equal(fishFestScore(spring, 'trout', 'river', 41, 30), 0);
  assert.equal(fishFestScore(spring, 'crucian', 'falls', 20, 30), 0);
  assert.equal(fishFestScore(shad, 'shad', 'sea', 22, 10), 1);
  assert.equal(fishFestScore(shad, 'shad', 'rocks', 22, 10), 0);
  assert.equal(fishFestScore(night, 'saury', 'harbor', 10, 14), 14, 'the spot rule; rarity is festCatchOk');
  const start = kst(SUMMER, 21);
  const common = Object.values(FISH_BY_ID).find((f) => f.spots.includes('harbor') && rarityOf(f) === 'common'),
    rare = Object.values(FISH_BY_ID).find((f) => f.spots.includes('harbor') && rarityOf(f) !== 'common' && rarityOf(f) !== 'legend');
  assert.ok(common && rare);
  assert.equal(festCatchOk(night, common.id, start + MIN), false, 'common fish do not count');
  assert.equal(festCatchOk(night, rare.id, start + MIN), true);
  assert.equal(festCatchOk(night, rare.id, kst(SUMMER, 21, 30)), false, 'game day time does not count');
  assert.equal(festCatchOk(spring, 'trout', kst(SPRING, 21, 25)), true, 'spring counts any game hour');
  assert.equal(festAmount(night, 240), '240점으로');
  assert.equal(festAmount(spring, 83), '83cm로');
  // The falls get 산천어 released while the spring one runs (trout is a winter fish).
  assert.deepEqual(FISH_BY_ID.trout.seasons, ['winter']);
  assert.deepEqual(
    festStock('falls', kst(SPRING, 21, 1)).map((f) => f.id),
    ['trout'],
  );
  assert.deepEqual(festStock('falls', kst(SPRING, 20, 59)), []);
  assert.deepEqual(festStock('river', kst(SPRING, 21, 1)), []);
  assert.equal(seasonCastMods('falls', kst(SPRING, 21, 1)).weight('trout'), 3);
  assert.equal(seasonCastMods('sea', kst(AUTUMN, 21, 1)).weight('shad'), 3);
  assert.equal(seasonCastMods('harbor', kst(SUMMER, 21, 1)).weight(rare.id), 1, 'no boost: rarity decides');
});

test('벚꽃 산천어 축제 through the engine: 산천어류 lengths add up; the stocked 산천어 bites', () => {
  const s = world(),
    [a, b] = s.members,
    start = kst(SPRING, 21);
  s.rod(a, 3);
  s.rod(b, 3);
  const sums = [0, 0],
    seen = new Set();
  let t = start + 1000;
  for (let i = 0; i < 40 && t < start + 29 * MIN; i++) {
    for (const [k, m] of [a, b].entries()) {
      const [last, landAt] = s.fish(m, t, 'falls');
      if (last) {
        seen.add(last.fish);
        if (FISH_FEST_BY_KIND.blossom.fish.includes(last.fish)) sums[k] += Math.round(last.cm);
      }
      t = Math.max(t, landAt) + 500;
    }
  }
  assert.ok(seen.has('trout'), `stocked trout bites: ${[...seen].join()}`);
  const live = s.view(a, t).fishSeason.fest;
  assert.equal(live.kind, 'blossom');
  assert.equal(live.phase, 'live');
  assert.deepEqual(
    live.ranks.map((r) => r.n).sort((x, y) => y - x),
    sums.filter((n) => n > 0).sort((x, y) => y - x),
  );
  const before = s.wallets();
  s.act(b, { kind: 'status', text: '끝!' }, start + 31 * MIN);
  assert.deepEqual(s.wallets(), before, 'no 범');
  const winner = s.members[festRanks(s.life.fishSeason.fest.e)[0].actor];
  assert.ok(s.life.ext[winner.id].furn['furn-fest-blossom-lamp'] >= 1);
  assert.deepEqual(s.view(winner, start + 31 * MIN).fishSeason.titles, ['벚꽃 산천어 왕']);
  assert.ok(s.life.memories.some((m) => m.kind === 'festival' && m.text.includes('산천어류를 모두')));
});

test('밤낚시 대회: only 희귀종 points score; the lead news and the end news say 점으로', () => {
  const s = world(),
    [a, b, c] = s.members,
    start = kst(SUMMER, 21),
    rare = Object.values(FISH_BY_ID).find((f) => f.spots.includes('harbor') && rarityOf(f) === 'rare').id;
  noteSeasonCatch(s.life, a.actor, 'saury', 'harbor', 30, 9, start + MIN);
  assert.equal(s.life.fishSeason?.fest, undefined, 'a common fish opens nothing');
  noteSeasonCatch(s.life, a.actor, rare, 'harbor', 10, 14, start + 2 * MIN);
  noteSeasonCatch(s.life, b.actor, rare, 'pier', 12, 20, start + 3 * MIN);
  noteSeasonCatch(s.life, c.actor, rare, 'sea', 12, 99, start + 4 * MIN);
  const ranks = festRanks(s.life.fishSeason.fest.e);
  assert.deepEqual(
    ranks.map((r) => [r.actor, r.n]),
    [
      [b.actor, 20],
      [a.actor, 14],
    ],
  );
  assert.ok(JSON.stringify(s.life.news).includes('20점으로 1등에 올랐어요'));
  s.act(c, { kind: 'status', text: '밤' }, start + 21 * MIN);
  assert.ok(JSON.stringify(s.life.news).includes('밤낚시 대회가 끝났어요!'));
  assert.ok(s.life.memories.some((m) => m.text.includes('희귀종으로 모두 34점을 모았어요')));
  assert.deepEqual(s.view(b, start + 21 * MIN).fishSeason.titles, ['밤바다의 별']);
  assert.ok(s.view(b, start + 21 * MIN).fishSeason.decos.includes('deco-prism-star'));
});

test('전어 축제 → 함께 굽기: 30 minutes, one 전어 each, 함께 먹기 for everyone at the fire, one album page', () => {
  const s = world(),
    [a, b, c] = s.members,
    start = kst(AUTUMN, 21),
    end = start + 30 * MIN;
  noteSeasonCatch(s.life, a.actor, 'shad', 'sea', 20, 5, start + MIN);
  noteSeasonCatch(s.life, a.actor, 'shad', 'sea', 22, 5, start + 2 * MIN);
  noteSeasonCatch(s.life, b.actor, 'shad', 'sea', 22, 5, start + 3 * MIN);
  noteSeasonCatch(s.life, b.actor, 'mackerel', 'sea', 22, 5, start + 4 * MIN);
  assert.deepEqual(
    festRanks(s.life.fishSeason.fest.e).map((r) => r.n),
    [2, 1],
  );
  // Before the end: no fire.
  s.give(a, 'shad', 2);
  s.fails(a, { kind: 'festGrill' }, start + 10 * MIN, GRILL_REJECT.closed);
  assert.equal(s.view(a, start + 10 * MIN).fishSeason.fest.grill, undefined);
  const before = s.wallets();
  s.act(a, { kind: 'festGrill' }, end + MIN);
  assert.equal(s.life.fishSeason.fest.done, true, 'settled first');
  assert.ok(s.life.ext[a.id].furn['furn-fest-shad-grill'] >= 1);
  assert.equal(s.life.ext[a.id].inv.shad, 1, 'one 전어 used');
  s.fails(a, { kind: 'festGrill' }, end + 2 * MIN, GRILL_REJECT.done);
  // No 전어: c did not fish, but anyone with a 전어 can come.
  s.fails(c, { kind: 'festGrill' }, end + 2 * MIN, GRILL_REJECT.fish);
  s.give(c, 'shad', 1);
  const pages = () => s.life.memories.filter((m) => m.kind === 'festival').length;
  const p0 = pages();
  s.act(c, { kind: 'festGrill' }, end + 3 * MIN);
  assert.equal(pages(), p0 + 1, 'the second griller makes one page');
  const lets = (m) => (s.view(m, end + 3 * MIN).mood?.lets ?? []).map((l) => l.id);
  assert.ok(lets(a).includes('together'), JSON.stringify(lets(a)));
  assert.ok(lets(c).includes('together'), JSON.stringify(lets(c)));
  const view = s.view(b, end + 4 * MIN).fishSeason.fest;
  assert.equal(view.phase, 'done');
  assert.deepEqual(view.grill.by, [a.actor, c.actor]);
  assert.equal(view.grill.mine, false);
  assert.equal(view.grill.until, end + GRILL_MS);
  s.give(b, 'shad', 1);
  s.act(b, { kind: 'festGrill' }, end + 5 * MIN);
  assert.equal(pages(), p0 + 1, 'still one page');
  s.fails(b, { kind: 'festGrill' }, end + 6 * MIN, GRILL_REJECT.done);
  s.fails(c, { kind: 'festGrill' }, end + GRILL_MS, GRILL_REJECT.closed);
  assert.deepEqual(s.wallets(), before, 'no 범 from the fire');
  // After the fire is out.
  s.give(a, 'shad', 1);
  assert.equal(s.view(a, end + GRILL_MS).fishSeason.fest.grill, undefined);
  // Storage keeps who grilled; bad values are dropped; old saves read as before.
  const saved = readLife(JSON.parse(JSON.stringify(s.life)));
  assert.deepEqual(Object.keys(saved.fishSeason.fest.g).sort(), [a.actor, b.actor, c.actor].map(String).sort());
  const bad = readFishSeason({ fest: { ...s.life.fishSeason.fest, g: { 0: -1, 99: 5, x: 1, 1: 'a', 2: 7 } } });
  assert.deepEqual(bad.fishSeason.fest.g, { 2: 7 });
  const old = readFishSeason({ fest: { id: 'smelt-20813', kind: 'smelt', start: 1, end: 2, e: {} } });
  assert.equal(old.fishSeason.fest.g, undefined);
  assert.deepEqual(readFishSeason({ fest: { id: 'x-1', kind: 'gone', start: 1, end: 2, e: {} } }), {});
});

test('the 함께 굽기 only follows a festival that has one', () => {
  const s = world(),
    [a] = s.members,
    start = kst(SUMMER, 21),
    rare = Object.values(FISH_BY_ID).find((f) => f.spots.includes('harbor') && rarityOf(f) === 'rare').id;
  noteSeasonCatch(s.life, a.actor, rare, 'harbor', 10, 14, start + MIN);
  assert.ok(s.life.fishSeason.fest);
  s.give(a, 'shad', 1);
  s.fails(a, { kind: 'festGrill' }, start + 25 * MIN, GRILL_REJECT.closed);
});
