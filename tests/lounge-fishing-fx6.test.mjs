// 낚시 대확장 FX6: 전설 사냥 (소문 → 흔적 → 결전), 2단계 손맛, 태풍 돛새치.
// handover/design/design-fishing-expansion-2026-12.md §2 A3.
import test from 'node:test';
import assert from 'node:assert/strict';
import { NPC_TALK } from '../app/npc-talk/index.ts';
import { npcTalkBook, registerTalkBooks, condHolds } from '../app/lounge-npc-talk.ts';
import { FISH, FISH_BY_ID, ITEM_BY_ID } from '../app/lounge-items.ts';
import { fishAvailable, isLegend, readAngling } from '../app/lounge-fish-engine.ts';
import { FISH_PROFILE } from '../app/lounge-fish-data.ts';
import { packEvent } from '../app/lounge-fish-packs.ts';
import { LEGEND_EVENT_FISH } from '../app/lounge-fish-data-legend.ts';
import { afterStormNight, fishEventsAt } from '../app/lounge-fish-events.ts';
import { LEGEND_BAIT_BOOST, LEGEND_DUEL_BOOST, LEGEND_STORIES, LEGEND_STORY_BY_FISH, LEGEND_TURN_AT, LEGEND_TURN_DROP, legendViewLocked, legendViewRumorTags, withLegendRumors } from '../app/lounge-fish-legend-data.ts';
import { fishLegendView, fx6Cast, fx6Setup, legendRumorTags, legendStage, readFishLegend } from '../app/lounge-fish-legend.ts';
import { GUILD_RANK_PTS, GUILD_RUMOR_TIER } from '../app/lounge-fish-guild-data.ts';
import { guildRumorTier } from '../app/lounge-fish-guild.ts';
import { FightSim, TICK_MS, botPlay, easySetup, readPhase2, replayTrace } from '../app/lounge-fish-minigame.ts';
import { gameDay, gameDayStart, isNighttime, seasonOf, weatherOf } from '../app/lounge-calendar.ts';
import { kstDay, newLoungeLedger, registerWallet, validateLedger } from '../app/lounge-economy.ts';
import { emptyLife, ensureLifeMember, lifeAction, lifeView, readLife } from '../app/lounge-life.ts';
import { CHANGELOG } from '../app/lounge-changelog.ts';

registerTalkBooks(NPC_TALK);

const HOUR = 3_600_000;
const kst = (date, h, m = 0) => Date.parse(`${date}T00:00:00Z`) - 9 * HOUR + h * HOUR + m * 60_000;
const UID = '11111111-1111-4111-8111-111111111111';
const T0 = kst('2026-12-10', 12);

function world() {
  const m = { id: UID, actor: 0 };
  const s = { m, life: ensureLifeMember(emptyLife(), m.id, m.actor), ledger: registerWallet(newLoungeLedger(), `wallet-${m.id}`) };
  s.act = (a, now) => {
    const next = lifeAction(s.life, s.ledger, m, a, now);
    s.life = next.life;
    s.ledger = next.ledger;
    validateLedger(s.ledger);
    return next;
  };
  s.view = (now) => lifeView(s.life, m.id, m.actor, now);
  s.rank = (r) => {
    const g = ((s.life.fishGuild ??= {}).u ??= {});
    g[UID] = { ...g[UID], pts: GUILD_RANK_PTS[r] };
  };
  s.inv = (id) => s.life.ext?.[UID]?.inv?.[id] ?? 0;
  return s;
}
/** Cast at the river with `fish` put on the hook (the real pick is tested through fx6Cast). */
function castWith(s, fish, at, extra = {}) {
  s.act({ kind: 'anglerCast', spot: 'river', ...extra }, at);
  const c = s.life.angling.u[UID].cast;
  c.fish = fish;
  c.cm = 60;
  return c;
}
function hookFight(s, fish, at, extra) {
  const c = castWith(s, fish, at, extra);
  s.act({ kind: 'anglerHook', token: c.token }, c.biteAt + 100);
  return s.life.angling.u[UID].fight;
}
const land = (s, fight, runs, ticks) => s.act({ kind: 'anglerLand', token: fight.token, runs }, fight.hookAt + ticks * TICK_MS + 50);

// ------------------------------------------------------------ data
test('stories: every legend has one, 1–2 tellers with a rumor talk, a real bait, a tier 1–3', () => {
  const legends = FISH.filter((f) => isLegend(f)).map((f) => f.id);
  for (const id of legends) assert.ok(LEGEND_STORY_BY_FISH[id], `${id} has a story`);
  assert.equal(new Set(LEGEND_STORIES.map((s) => s.fish)).size, LEGEND_STORIES.length);
  for (const s of LEGEND_STORIES) {
    assert.ok(isLegend(FISH_BY_ID[s.fish]), s.fish);
    assert.ok(s.npcs.length >= 1 && s.npcs.length <= 2, s.fish);
    assert.ok([1, 2, 3].includes(s.tier));
    assert.ok(ITEM_BY_ID[s.bait], `${s.fish} bait ${s.bait}`);
    assert.ok(s.clue && s.sign);
    assert.ok(s.turn.difficulty >= 80 && s.turn.difficulty <= 100);
    assert.deepEqual(Object.keys(s.talks).sort(), [...s.npcs].sort(), `${s.fish}: each teller has a talk`);
    for (const n of s.npcs) {
      const book = npcTalkBook(n);
      assert.ok(book, `${n} has a book`);
      const e = book.callbacks.find((c) => c.id === `lr-${s.fish}`);
      assert.ok(e, `${n} tells lr-${s.fish}`);
      assert.deepEqual(e.when, { mem: `@rumor-${s.fish}` });
      assert.ok(e.replies.length >= 2 && e.replies.every((r) => ['great', 'good', 'meh'].includes(r.tier)));
    }
  }
  // Idempotent: registering again keeps one talk each.
  const again = withLegendRumors({ haku: npcTalkBook('haku') });
  assert.equal(again.haku.callbacks.filter((c) => c.id === 'lr-goldcarp').length, 1);
  // Rank → tier: 선임 1, 명인 2, 장인 3.
  assert.deepEqual(GUILD_RUMOR_TIER, [0, 0, 1, 2, 3]);
});

// ------------------------------------------------------------ 소문
test('소문: only my 조합 rank opens it; the teller records it; others and repeats do nothing', () => {
  const s = world();
  assert.equal(guildRumorTier(s.life, UID), 0);
  assert.deepEqual(legendRumorTags(s.life, UID), []);
  const facts = () => ({ season: 'winter', time: 'day', weather: 'sun', mem: [], virtual: legendRumorTags(s.life, UID), level: 9 });
  assert.equal(condHolds({ mem: '@rumor-goldcarp' }, facts()), false);
  assert.throws(() => s.act({ kind: 'npcChat', npc: 'haku', op: 'talk', id: 'lr-goldcarp', pick: 0 }, T0), { message: '지금은 그 이야기를 꺼낼 때가 아니에요.' });
  assert.equal(legendStage(s.life, UID, 'goldcarp'), 'rumor');
  // 선임: tier 1 rumors only.
  s.rank(2);
  const tags = legendRumorTags(s.life, UID);
  assert.ok(tags.includes('@rumor-goldcarp'));
  assert.ok(!tags.includes('@rumor-lakelord'), 'tier 2 waits for 명인');
  assert.throws(() => s.act({ kind: 'npcChat', npc: 'frieren', op: 'talk', id: 'lr-lakelord', pick: 0 }, T0));
  s.act({ kind: 'npcChat', npc: 'haku', op: 'talk', id: 'lr-goldcarp', pick: 0 }, T0);
  assert.equal(legendStage(s.life, UID, 'goldcarp'), 'trace');
  assert.deepEqual(s.life.fishLegend.u[UID].goldcarp, { r: T0, n: 'haku' });
  assert.ok(!legendRumorTags(s.life, UID).includes('@rumor-goldcarp'), 'heard: the talk closes');
  // The view: clue and teller once heard; locked rows above my tier.
  const v = s.view(T0).fishLegend;
  assert.equal(v.tier, 1);
  const gold = v.rows.find((r) => r.fish === 'goldcarp');
  assert.equal(gold.stage, 'trace');
  assert.equal(gold.toldBy, 'haku');
  assert.equal(gold.seen, undefined);
  const lake = v.rows.find((r) => r.fish === 'lakelord');
  assert.equal(lake.stage, undefined, '소문 is the default');
  assert.equal(legendViewLocked(v, lake), true);
  assert.equal(legendViewLocked(v, v.rows.find((r) => r.fish === 'moonhairtail')), false, 'tier 1 is open for a 선임');
  // The page derives the same rumor talks the server opens.
  assert.deepEqual(legendViewRumorTags(v), legendRumorTags(s.life, UID));
  assert.deepEqual(legendViewRumorTags(undefined), []);
  // Flags only: the words stay in the shared data module (the view has a byte budget).
  assert.ok(JSON.stringify(v).length < 600, `legend view ${JSON.stringify(v).length} bytes`);
  // 장인 opens everything still unheard.
  s.rank(4);
  assert.equal(legendRumorTags(s.life, UID).length, LEGEND_STORIES.length - 1);
});

// ------------------------------------------------------------ 흔적
test('흔적: the first bite at the right water and hour is the sign; early or late it fills the 수첩 and points to a bait', () => {
  // fx6Cast picks the sign only where the fish could be (ignoring my level and rod) and only in the 흔적 stage.
  const s = world();
  s.rank(2);
  s.act({ kind: 'npcChat', npc: 'haku', op: 'talk', id: 'lr-goldcarp', pick: 0 }, T0);
  let found = 0;
  for (let t = T0; t < T0 + 40 * 24 * HOUR && found < 3; t += HOUR) {
    const ctx = { season: seasonOf(t), weather: weatherOf(kstDay(t)), now: t, level: 1, rod: 1, caught: [], events: fishEventsAt(t), bait: null };
    const open = fishAvailable(FISH_BY_ID.goldcarp, { ...ctx, level: 99, rod: 5, bait: undefined });
    const r = fx6Cast(s.life, UID, 'river', ctx, undefined, t);
    assert.equal(r.sign?.id === 'goldcarp', open, `sign ⇔ the fish's own water, sky and hour at ${t}`);
    assert.equal(fx6Cast(s.life, UID, 'sea', ctx, undefined, t).sign?.id === 'goldcarp', false);
    assert.equal(r.w('goldcarp'), 0, 'no legend bite before the 결전');
    assert.equal(r.w('crucian'), 1);
    if (open) found++;
  }
  assert.ok(found > 0, 'a rainy river hour exists in 40 days');
  // Through the engine: a hooked sign cast (here: early) is no fish and no failure.
  const at = T0 + HOUR;
  const c = castWith(s, 'goldcarp', at);
  c.sign = true;
  const before = s.inv('goldcarp');
  s.act({ kind: 'anglerHook', token: c.token }, c.biteAt - 5_000);
  const last = s.view(at + 1).angling.me.last;
  assert.equal(last.ok, false);
  assert.equal(last.sign, 'goldcarp');
  assert.equal(last.reason, undefined, 'not an early miss');
  assert.equal(s.life.angling.u[UID].fight, undefined);
  assert.equal(s.inv('goldcarp'), before);
  assert.equal(legendStage(s.life, UID, 'goldcarp'), 'duel');
  const row = s.view(at + 1).fishLegend.rows.find((r) => r.fish === 'goldcarp');
  assert.equal(row.seen, true);
  assert.equal(LEGEND_STORY_BY_FISH.goldcarp.bait, 'bait-dough');
  // No second sign once in the 결전.
  for (let t = T0; t < T0 + 10 * 24 * HOUR; t += HOUR) {
    const ctx = { season: seasonOf(t), weather: weatherOf(kstDay(t)), now: t, level: 1, rod: 1, caught: [], events: fishEventsAt(t), bait: null };
    assert.equal(fx6Cast(s.life, UID, 'river', ctx, undefined, t).sign, undefined);
  }
});

// ------------------------------------------------------------ 결전
test('2단계 손맛: the turn drops the gauge and changes the swim; phase one never lands; replay = client', () => {
  const base = { seed: 777, behaviour: 'calm', difficulty: 60, bar: 3_000, gain: 42, loss: 20, treasure: null };
  const p2 = { at: LEGEND_TURN_AT, drop: LEGEND_TURN_DROP, behaviour: 'dart', difficulty: 93, surge: 220 };
  for (const setup of [{ ...base, phase2: p2 }, easySetup({ ...base, phase2: p2 })]) {
    const play = botPlay(setup);
    const again = replayTrace(setup, play.runs);
    assert.ok(again.ok);
    assert.deepEqual(again.result, play.result);
    // Step it by hand: the turn happens once, at the gauge, and drops it.
    const sim = new FightSim(setup);
    let turned = 0;
    for (let i = 0; i < 3000 && !sim.state.done; i++) {
      const before = sim.state.phase;
      sim.step(sim.state.fishY > sim.bar + setup.bar / 2);
      if (before === 1 && sim.state.phase === 2) {
        turned++;
        assert.ok(sim.state.progress <= LEGEND_TURN_DROP);
      }
    }
    assert.ok(turned <= 1);
    if (sim.state.done === 'caught') assert.equal(sim.state.phase, 2, 'only phase two lands a legend');
  }
  // Without phase2 the fight plays exactly as before.
  const plain = botPlay(base);
  assert.deepEqual(replayTrace(base, plain.runs).result, plain.result);
  // readPhase2: malformed turns are refused.
  assert.deepEqual(readPhase2(p2), p2);
  for (const bad of [null, [], { ...p2, at: -1 }, { ...p2, behaviour: 'zoom' }, { ...p2, difficulty: 101 }, { ...p2, surge: 1.5 }]) assert.equal(readPhase2(bad), undefined);
});

test('결전: bites only in its stage (bait ×), one try a game day, lost → next day, caught → 어탁·앨범·마을 소식', () => {
  const s = world();
  s.rank(2);
  s.act({ kind: 'npcChat', npc: 'haku', op: 'talk', id: 'lr-goldcarp', pick: 0 }, T0);
  s.life.fishLegend.u[UID].goldcarp.t = T0;
  const ctx = { season: 'spring', weather: 'rain', now: T0, level: 9, rod: 5, caught: [], events: [], bait: null };
  const r = fx6Cast(s.life, UID, 'river', ctx, 'bait-dough', T0);
  assert.equal(r.w('goldcarp'), LEGEND_BAIT_BOOST);
  assert.equal(fx6Cast(s.life, UID, 'river', ctx, 'bait', T0).w('goldcarp'), LEGEND_DUEL_BOOST);
  assert.equal(r.w('moonhairtail'), 0, 'other legends wait for their own story');
  // Hook: the setup gets the turn and the day is used.
  const t1 = T0 + HOUR;
  const fight = hookFight(s, 'goldcarp', t1);
  assert.ok(fight.setup.phase2);
  assert.equal(fight.setup.phase2.behaviour, LEGEND_STORY_BY_FISH.goldcarp.turn.behaviour);
  assert.equal(s.life.fishLegend.u[UID].goldcarp.d, gameDay(fight.hookAt));
  assert.equal(fx6Cast(s.life, UID, 'river', ctx, 'bait-dough', fight.hookAt).w('goldcarp'), 0, 'no second try today');
  // The stored setup survives a save read; a broken turn drops the fight.
  const raw = structuredClone(s.life.angling);
  assert.deepEqual(readAngling(raw).angling.u[UID].fight.setup.phase2, fight.setup.phase2);
  raw.u[UID].fight.setup.phase2 = { at: 'x' };
  assert.equal(readAngling(raw).angling?.u?.[UID]?.fight, undefined);
  // Let it go: no inputs at all.
  const idle = new FightSim(fight.setup);
  while (!idle.state.done) idle.step(false);
  assert.equal(idle.state.done, 'escaped');
  land(s, fight, [idle.state.tick], idle.state.tick);
  const lost = s.view(fight.hookAt + 5_000).angling.me.last;
  assert.equal(lost.ok, false);
  assert.equal(lost.reason, 'escaped');
  assert.equal(lost.duel, 'goldcarp');
  assert.equal(legendStage(s.life, UID, 'goldcarp'), 'duel');
  assert.equal(s.view(fight.hookAt + 5_000).fishLegend.rows.find((x) => x.fish === 'goldcarp').triedToday, true);
  // Next game day: open again.
  const next = gameDayStart(gameDay(fight.hookAt) + 1) + 60_000;
  assert.equal(fx6Cast(s.life, UID, 'river', { ...ctx, now: next }, 'bait-dough', next).w('goldcarp'), LEGEND_BAIT_BOOST);
  assert.equal(s.view(next).fishLegend.rows.find((x) => x.fish === 'goldcarp').triedToday, undefined);
  // Win it (easy 손맛 too): the engine replays the runs and lands the legend.
  const f2 = hookFight(s, 'goldcarp', next, { easy: true });
  assert.equal(f2.setup.easy, true);
  assert.ok(f2.setup.phase2);
  f2.setup.loss = 1;
  f2.setup.difficulty = 1;
  f2.setup.phase2.difficulty = 1;
  const play = botPlay(f2.setup);
  assert.equal(play.result.caught, true);
  const news0 = (s.life.news ?? []).flatMap((d) => d.lines).length;
  land(s, f2, play.runs, play.result.ticks);
  const won = s.view(next + HOUR).angling.me.last;
  assert.equal(won.ok, true);
  assert.equal(won.legend, true);
  assert.equal(won.easy, true);
  assert.equal(legendStage(s.life, UID, 'goldcarp'), 'done');
  assert.ok(s.life.angling.u[UID].legends.includes('goldcarp'));
  assert.ok(s.life.aqua.u[UID].taku.some((t) => t.f === 'goldcarp' && t.k === 't'), '어탁 (a first catch is also the village record)');
  assert.ok(s.life.memories.some((m) => m.kind === 'legend' && m.text.includes(FISH_BY_ID.goldcarp.name)), '추억 앨범');
  const lines = s.life.news.flatMap((d) => d.lines);
  assert.ok(lines.length > news0 && lines.some((l) => l.key === 'legend:goldcarp:0'), '마을 소식');
  // Done: never bites again, the row says 완료 with its 흔적 kept.
  assert.equal(fx6Cast(s.life, UID, 'river', { ...ctx, now: next + 2 * HOUR }, 'bait-dough', next + 2 * HOUR).w('goldcarp'), 0);
  const row = s.view(next + HOUR).fishLegend.rows.find((x) => x.fish === 'goldcarp');
  assert.equal(row.stage, 'done');
  assert.equal(row.seen, true, 'its 흔적 stays in the 수첩');
  // fx6Setup leaves every other fight alone.
  const plain = { seed: 1, behaviour: 'calm', difficulty: 10, bar: 3000, gain: 40, loss: 30, treasure: null };
  assert.equal(fx6Setup(s.life, UID, 'crucian', plain, next), plain);
  assert.equal(fx6Setup(s.life, UID, 'goldcarp', plain, next), plain, 'done: no duel');
});

// ------------------------------------------------------------ saves
test('saves: junk dropped, old saves read as before, a legend caught before FX6 reads 완료', () => {
  assert.deepEqual(readFishLegend(undefined), {});
  assert.deepEqual(readFishLegend({ u: { 'not-a-uid': { goldcarp: { r: 1 } } } }), {});
  const got = readFishLegend({
    u: {
      [UID]: {
        goldcarp: { r: 5, n: 'haku', t: 9, d: 3 },
        nofish: { r: 1 },
        moonhairtail: { n: 'thresh', t: 2 },
        icecod: { r: 1.5, n: 'nobody' },
        lakelord: { r: 4, n: 'ghost', t: -1, d: 2 },
      },
    },
  });
  assert.deepEqual(got, { fishLegend: { u: { [UID]: { goldcarp: { r: 5, n: 'haku', t: 9, d: 3 }, lakelord: { r: 4 } } } } });
  // Through readLife: the field round-trips; an old save has none.
  const s = world();
  assert.equal(readLife(JSON.parse(JSON.stringify(s.life))).fishLegend, undefined);
  s.life.fishLegend = got.fishLegend;
  assert.deepEqual(readLife(JSON.parse(JSON.stringify(s.life))).fishLegend, got.fishLegend);
  // Caught before FX6 (no story progress): done, its clue shown.
  const old = world();
  old.life.angling = { u: { [UID]: { legends: ['lakelord'] } } };
  old.life = readLife(JSON.parse(JSON.stringify(old.life)));
  assert.equal(legendStage(old.life, UID, 'lakelord'), 'done');
  const row = fishLegendView(old.life, UID, T0).rows.find((r) => r.fish === 'lakelord');
  assert.equal(row.stage, 'done');
  assert.equal(row.seen, undefined);
});

// ------------------------------------------------------------ 태풍 돛새치
test('태풍 돛새치: a legend of the night after a storm, at the 바닷가 and 갯바위, with its own story', () => {
  assert.equal(LEGEND_EVENT_FISH.length, 1);
  const f = FISH_BY_ID.stormsail;
  assert.ok(f && isLegend(f));
  assert.deepEqual(f.seasons, []);
  assert.deepEqual([...f.spots].sort(), ['rocks', 'sea']);
  assert.equal(packEvent('stormsail'), 'afterstorm');
  assert.ok(FISH_PROFILE.stormsail.legend.level >= 6 && FISH_PROFILE.stormsail.legend.rod >= 3);
  assert.ok(ITEM_BY_ID.stormsail?.museum);
  assert.equal(LEGEND_STORY_BY_FISH.stormsail.tier, 3);
  // The event: only at night on a day after a storm.
  let nights = 0;
  for (let t = T0; t < T0 + 120 * 24 * HOUR; t += HOUR) {
    const on = fishEventsAt(t).includes('afterstorm');
    assert.equal(on, afterStormNight(t));
    if (on) {
      assert.ok(isNighttime(t));
      assert.equal(weatherOf(kstDay(t) - 1), 'storm');
      nights++;
    } else {
      const ctx = { season: seasonOf(t), weather: weatherOf(kstDay(t)), now: t, level: 10, rod: 5, caught: [], events: fishEventsAt(t) };
      assert.equal(fishAvailable(f, ctx), false);
    }
  }
  assert.ok(nights > 0, 'a storm in 120 days');
});

test('마을 소식: the FX6 entry', () => {
  const e = CHANGELOG.find((c) => /^2026-12-0\d-fx6$/.test(c.id));
  assert.ok(e);
  assert.ok(e.items.length >= 3);
  assert.equal(new Set(CHANGELOG.map((c) => c.id)).size, CHANGELOG.length);
});
