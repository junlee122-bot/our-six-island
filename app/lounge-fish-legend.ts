// 전설 사냥: 소문 → 흔적 → 결전 (낚시 대확장 FX6 · A3,
// handover/design/design-fishing-expansion-2026-12.md §2 A3). Stories in
// lounge-fish-legend-data.ts; this file keeps each friend's progress and hooks
// into the shared flows with one line each:
//   소문  a resident's memory callback `lr-<fish>` (npc talk engine), open while
//         my 조합 rank lets me hear it (guildRumorTier) → noteLegendRumor
//   흔적  the first cast at the legend's water and hour after the rumor is a
//         "special bite" instead of a fish (fx6Cast → sign); hooking it, early
//         or late, fills the 흔적 (fx6Sign): it is never a failure
//   결전  from then on the legend can bite (×LEGEND_BAIT_BOOST with the bait the
//         흔적 pointed to). Hooking it is the day's one try (fx6Setup marks the
//         game day): a two-phase fight (FightSetup.phase2, replayed by the
//         server like any fight). Lost: try again the next game day. Caught:
//         the engine's legend path (어탁, 추억 앨범, 마을 소식) and done.
// Legends bite only in the 결전 stage (story first: no chance legend for a
// friend who never heard of it). A legend caught before FX6 reads as done.
//
// Saved: life.fishLegend.u[uid][fish] = { r: rumor at, n: who told it,
// t: 흔적 at, d: game day of the last 결전 try }.
import type { LifeState } from './lounge-life.ts';
import { FISH_BY_ID, ITEM_BY_ID, type FishDef, type Spot } from './lounge-items.ts';
import { NPCS, isNpcId, type NpcId } from './lounge-npc-data.ts';
import { gameDay } from './lounge-calendar.ts';
import { fishAvailable, isLegend, type AnglerContext } from './lounge-fish-engine.ts';
import { guildRumorTier } from './lounge-fish-guild.ts';
import type { BaitId } from './lounge-fish-data.ts';
import type { FightSetup } from './lounge-fish-minigame.ts';
import {
  LEGEND_BAIT_BOOST,
  LEGEND_DUEL_BOOST,
  LEGEND_STORIES,
  LEGEND_STORY_BY_FISH,
  LEGEND_TURN_AT,
  LEGEND_TURN_DROP,
  LEGEND_TURN_SURGE,
} from './lounge-fish-legend-data.ts';

export type LegendRow = { r?: number; n?: NpcId; t?: number; d?: number };
export type FishLegendState = { u?: Record<string, Record<string, LegendRow>> };
export type FishLegendExt = { fishLegend?: FishLegendState };
/** 소문 (not heard yet) · 흔적 (heard, look for the sign) · 결전 (sign seen) · 완료. */
export type LegendStage = 'rumor' | 'trace' | 'duel' | 'done';
export const LEGEND_STAGE_NAME: Readonly<Record<LegendStage, string>> = { rumor: '소문', trace: '흔적', duel: '결전', done: '완료' };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const nat = (n: unknown): n is number => typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const obj = (v: unknown): Record<string, unknown> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {});

// ---------------------------------------------------------------- saved state
export function readFishLegend(v: unknown): FishLegendExt {
  const u: Record<string, Record<string, LegendRow>> = {};
  for (const [uid, rowsV] of Object.entries(obj(obj(v).u))) {
    if (!UUID.test(uid) || Object.keys(u).length >= 16) continue;
    const rows: Record<string, LegendRow> = {};
    for (const [fish, rowV] of Object.entries(obj(rowsV))) {
      if (!Object.hasOwn(LEGEND_STORY_BY_FISH, fish)) continue;
      const x = obj(rowV),
        row: LegendRow = {};
      if (nat(x.r)) row.r = x.r;
      if (row.r !== undefined && isNpcId(x.n)) row.n = x.n;
      if (row.r !== undefined && nat(x.t)) row.t = x.t;
      if (row.t !== undefined && nat(x.d)) row.d = x.d;
      if (Object.keys(row).length) rows[fish] = row;
    }
    if (Object.keys(rows).length) u[uid] = rows;
  }
  return Object.keys(u).length ? { fishLegend: { u } } : {};
}
const peek = (life: LifeState, uid: string, fish: string): LegendRow | undefined =>
  (life as LifeState & FishLegendExt).fishLegend?.u?.[uid]?.[fish];
const rowOf = (life: LifeState, uid: string, fish: string): LegendRow =>
  ((((life as LifeState & FishLegendExt).fishLegend ??= {}).u ??= {})[uid] ??= {})[fish] ??= {};
const caughtLegend = (life: LifeState, uid: string, fish: string) => !!life.angling?.u?.[uid]?.legends?.includes(fish);

export function legendStage(life: LifeState, uid: string, fish: string): LegendStage {
  if (caughtLegend(life, uid, fish)) return 'done';
  const row = peek(life, uid, fish);
  return row?.t !== undefined ? 'duel' : row?.r !== undefined ? 'trace' : 'rumor';
}
const tierOk = (life: LifeState, uid: string, fish: string) => (LEGEND_STORY_BY_FISH[fish]?.tier ?? 9) <= guildRumorTier(life, uid);

// ---------------------------------------------------------------- 소문
/** The '@' memories that open rumor talks for me ('@rumor-<fish>'): rank allows, not heard, not caught. */
export function legendRumorTags(life: LifeState, uid: string): string[] {
  return LEGEND_STORIES.filter((s) => tierOk(life, uid, s.fish) && legendStage(life, uid, s.fish) === 'rumor').map((s) => `@rumor-${s.fish}`);
}
/** After a talk (npcChat): a rumor talk records the 소문 (the server checks rank, teller and stage again). */
export function noteLegendRumor(life: LifeState, uid: string, a: { npc?: unknown; op?: unknown; id?: unknown }, now: number) {
  if (a.op !== 'talk' || typeof a.id !== 'string' || !a.id.startsWith('lr-') || !isNpcId(a.npc)) return;
  const story = LEGEND_STORY_BY_FISH[a.id.slice(3)];
  if (!story || !story.npcs.includes(a.npc) || !tierOk(life, uid, story.fish) || legendStage(life, uid, story.fish) !== 'rumor') return;
  const row = rowOf(life, uid, story.fish);
  row.r = now;
  row.n = a.npc;
}

// ---------------------------------------------------------------- 흔적 · 결전 (cast, hook, land)
/**
 * At a cast: `sign` is a legend whose 흔적 I am looking for and whose water,
 * season, hour, weather and event hold right now (its level/rod gates wait
 * for the 결전); `w` scales each fish's bite weight: a legend bites only in
 * its 결전 stage, once a game day.
 */
export function fx6Cast(life: LifeState, uid: string, spot: Spot, ctx: AnglerContext, bait: BaitId | undefined, now: number): { sign?: FishDef; w: (id: string) => number } {
  const day = gameDay(now);
  const open = { ...ctx, level: 99, rod: 5, bait: undefined, caught: [] };
  const sign = LEGEND_STORIES.map((s) => FISH_BY_ID[s.fish]).find(
    (f) => f && f.spots.includes(spot) && legendStage(life, uid, f.id) === 'trace' && fishAvailable(f, open),
  );
  return {
    ...(sign ? { sign } : {}),
    w: (id) => {
      const story = LEGEND_STORY_BY_FISH[id];
      if (!story) return 1;
      if (legendStage(life, uid, id) !== 'duel' || peek(life, uid, id)?.d === day) return 0;
      return bait === story.bait ? LEGEND_BAIT_BOOST : LEGEND_DUEL_BOOST;
    },
  };
}
/** A hooked 흔적 cast (any timing): the 흔적 is filled; what the engine stores as my last cast. */
export function fx6Sign(life: LifeState, uid: string, fish: string, now: number): { ok: false; at: number; sign: string } {
  if (legendStage(life, uid, fish) === 'trace') rowOf(life, uid, fish).t = now;
  return { ok: false, at: now, sign: fish };
}
/** A hooked legend in its 결전: today's try is used and the fight gets its turn. */
export function fx6Setup(life: LifeState, uid: string, fish: string, setup: FightSetup, now: number): FightSetup {
  const story = LEGEND_STORY_BY_FISH[fish];
  if (!story || legendStage(life, uid, fish) !== 'duel') return setup;
  rowOf(life, uid, fish).d = gameDay(now);
  return { ...setup, phase2: { at: LEGEND_TURN_AT, drop: LEGEND_TURN_DROP, behaviour: story.turn.behaviour, difficulty: story.turn.difficulty, surge: LEGEND_TURN_SURGE } };
}
/** A 결전 that got away: marks my last cast so the sheet can say "다음 게임일에". */
export const fx6Escaped = (fight: { fish: string; setup: FightSetup }): { duel?: string } => (fight.setup.phase2 ? { duel: fight.fish } : {});

// ---------------------------------------------------------------- view (수첩)
export type LegendViewRow = {
  fish: string;
  stage: LegendStage;
  /** guildRumorTier needed; `locked` while my rank is below it. */
  tier: number;
  locked: boolean;
  /** Who can tell the rumor (names). */
  tellers: string[];
  /** Set once heard: the rumor line and who told it. */
  clue?: string;
  toldBy?: string;
  /** Set once the 흔적 is seen: what it showed and the bait it points to. */
  sign?: string;
  bait?: string;
  baitName?: string;
  /** The 결전 was tried this game day (next try: the next game day). */
  triedToday?: boolean;
};
export type FishLegendView = { tier: number; rows: LegendViewRow[]; rumorTags: string[] };
export function fishLegendView(life: LifeState, uid: string, now: number): FishLegendView {
  const tier = guildRumorTier(life, uid),
    day = gameDay(now);
  return {
    tier,
    rumorTags: legendRumorTags(life, uid),
    rows: LEGEND_STORIES.map((s) => {
      const stage = legendStage(life, uid, s.fish),
        row = peek(life, uid, s.fish),
        heard = stage !== 'rumor' && (row?.r !== undefined || stage === 'done');
      return {
        fish: s.fish,
        stage,
        tier: s.tier,
        locked: s.tier > tier && stage === 'rumor',
        tellers: s.npcs.map((n) => NPCS[n].name),
        ...(heard ? { clue: s.clue } : {}),
        ...(row?.n ? { toldBy: NPCS[row.n].name } : {}),
        ...(stage === 'duel' || (stage === 'done' && row?.t !== undefined) ? { sign: s.sign, bait: s.bait, baitName: ITEM_BY_ID[s.bait]?.name ?? s.bait } : {}),
        ...(stage === 'duel' && row?.d === day ? { triedToday: true } : {}),
      };
    }),
  };
}
/** 결전 sheet / reel: is this fish one of the story legends. */
export const isStoryLegend = (fish: string) => Object.hasOwn(LEGEND_STORY_BY_FISH, fish) && !!FISH_BY_ID[fish] && isLegend(FISH_BY_ID[fish]);
