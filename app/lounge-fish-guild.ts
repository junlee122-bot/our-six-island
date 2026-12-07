// 낚시 조합 (낚시 대확장 FX2, handover/design/design-fishing-expansion-2026-12.md):
//
//   A1 조합 등급 — 견습 → 조합원 → 선임 → 명인 → 장인 by 조합 점수 (requests,
//      new species in my 수첩, the week's first cup catch, 협동 대물 wins drained
//      from FX3's takeBossGuildPoints, 가붕's lessons, achievements). Each rank
//      hands out its prize once (titles, furniture, 낚싯대 꾸미기, bait, a little 범).
//      Shared readers for the other phases: guildRank, guildGearTier (FX8),
//      guildRumorTier (FX6), guildAquariumBonus (FX4).
//   A2 희귀 어종 의뢰 — three requests a KST day, the same for the whole village
//      (stored on the first touch of the day so a flag opening at noon does not
//      reshuffle them), each friend's progress apart. Only fish that can really
//      bite today are asked for (fishAvailable over a whole game day of today's
//      season and weather, open waters only: no ice hole, boat, event or boss fish).
//      Proof: the server writes the match when the fish is landed (fx2AfterCatch),
//      if it was cast after I took the request. Why the catch, not the bag: a
//      "비 오는 밤" or "after I took it" condition is only known at that moment;
//      the bag forgets weather, time and when a fish came in, and handing the fish
//      over would cost friends their 은별/금별 fish for 2,000범.
//   A4 가붕의 낚시 입문 — four steps (첫 입질 → 미끼 쓰기 → 통발 → 첫 의뢰), checked
//      from what the server already knows; finishing writes one line into the
//      village's 등대 일지.
//   C3 낚시 업적 20개 and the 수첩's 낚시터·계절 completion rewards.
//
// The fishing engine calls fx2Cast / fx2AfterCatch (one line each); lounge-life.ts
// registers the reader, settleGuild, the actions and the view. State lives in
// `life.fishGuild` ({board, u: {uid: {pts, rank, done[] …}}, log}), its own key.
import type { LifeState, Quality } from './lounge-life.ts';
import { LifeError } from './lounge-life.ts';
import {
  FISH,
  FISH_BY_ID,
  SPOT_INFO,
  type FishDef,
  type Spot,
} from './lounge-items.ts';
import {
  ACTOR_NAMES,
  GAME_HOUR_MS,
  hash32,
  isNighttime,
  seasonOfDay,
  weatherOf,
  type Season,
} from './lounge-calendar.ts';
import { grantBeom, kstDay, type LoungeLedger } from './lounge-economy.ts';
import { addInv, bump, weekOfDay } from './lounge-life-plus.ts';
import {
  fishAvailable,
  isLegend,
  profileOf,
  rarityOf,
} from './lounge-fish-engine.ts';
import { POT_FISH } from './lounge-fish-data.ts';
import { PACK_GATE, packEvent } from './lounge-fish-packs.ts';
import { ICE_FISH } from './lounge-fish-data-ice.ts';
import { EVENT_FISH } from './lounge-fish-data-event.ts';
import { frozenSpot } from './lounge-fish-ice.ts';
import { isBossFish, takeBossGuildPoints } from './lounge-fish-together.ts';
import { BOSS_GUILD_PTS } from './lounge-fish-boss-data.ts';
import { isActor } from './lounge-roster.ts';
import { josa } from './lounge-text.ts';
import {
  GUILD_ACHIEVEMENTS,
  GUILD_AQUARIUM_BONUS,
  GUILD_BAIT,
  GUILD_BAIT_EVERY,
  GUILD_BAIT_WEIGHT,
  GUILD_CUP_PTS,
  GUILD_DECO_NAME,
  GUILD_DONE_MAX,
  GUILD_GEAR_TIER,
  GUILD_MENTOR_STEP_PTS,
  GUILD_NEW_SPECIES_PTS,
  GUILD_PTS_MAX,
  GUILD_RANK_NAMES,
  GUILD_RANK_OPENS,
  GUILD_RANK_PRIZES,
  GUILD_RANK_PTS,
  GUILD_REQ_PAY,
  GUILD_REQ_PER_DAY,
  GUILD_RUMOR_TIER,
  GUILD_SIZE_PCT,
  MENTOR_DONE_ITEMS,
  MENTOR_DONE_PTS,
  MENTOR_LOG_MAX,
  MENTOR_STEPS,
  PLACE_DONE_PRIZE,
  PLACE_DONE_PTS,
  SEASON_DONE_PTS,
  SEASON_DONE_TITLE,
  type FishGuildAction,
  type GuildPrize,
  type GuildRank,
  type GuildRequestKind,
  type GuildStat,
  type MentorStep,
} from './lounge-fish-guild-data.ts';

// ---------------------------------------------------------------- constants
const DAY = 86_400_000;
const KST = 9 * 3_600_000;
const COUNT_MAX = 99_999;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const REQ_ID = /^\d{1,7}-[0-9]$/;
/** Open waters the board asks about (no boat, no ice hole, no night-only harbor, no rod-2 falls). */
export const GUILD_REQ_SPOTS: readonly Spot[] = [
  'river',
  'pond',
  'rapids',
  'lake',
  'rocks',
  'bridge',
  'sea',
  'breakwater',
  'pier',
];
const SEASONS: readonly Season[] = ['spring', 'summer', 'autumn', 'winter'];
const SIGHTS = ['school', 'dolphin', 'whale', 'turtle'];

export const GUILD_REJECT = {
  invalid: '요청을 확인한 뒤 다시 골라 주세요.',
  request: '오늘 게시판에 없는 의뢰예요.',
  accepted: '이미 받은 의뢰예요.',
  done: '이미 끝낸 의뢰예요.',
  notAccepted: '먼저 의뢰를 받아 주세요.',
  notMet:
    '아직 조건에 맞는 물고기를 낚지 않았어요. 의뢰를 받은 뒤 낚은 물고기만 인정돼요.',
} as const;
const fail = (m: string): never => {
  throw new LifeError(m);
};

// ---------------------------------------------------------------- state
export type GuildRequest = {
  /** `${kstDay}-${index}`. */
  id: string;
  kind: GuildRequestKind;
  /** size / quality: the species. */
  fish?: string;
  /** size: at least this many cm. */
  cm?: number;
  /** quality: at least 은별 (1) or 금별 (2). */
  q?: 1 | 2;
  /** size: on a rainy day (today's weather) / at night (game clock). */
  rain?: true;
  night?: true;
  /** Also hands over a 조합 표적 미끼. */
  bait?: true;
};
export type GuildBoard = { day: number; q: GuildRequest[] };
export type GuildUser = {
  pts: number;
  /** Rank prizes already handed out (0 = none). */
  rank: number;
  /** Request ids I finished (newest last). */
  done?: string[];
  /** Requests I took today, with when (only casts after it count). */
  acc?: { d: number; at: Record<string, number> };
  /** Taken requests a landed fish has met (claim at the board). */
  met?: string[];
  /** Lifetime: requests finished, 협동 대물 wins, perfect catches. */
  reqN?: number;
  boss?: number;
  perf?: number;
  /** Species caught on a rainy night. */
  rn?: string[];
  /** Cup week whose first catch already gave 조합 점수. */
  cupW?: number;
  /** 가붕 lesson steps done (0–4), the day the last one was done, and "a cast used bait". */
  ment?: number;
  mentDay?: number;
  bait?: true;
  /** Achievements and 수첩 completions already rewarded. */
  ach?: string[];
  comp?: string[];
  /** Bottle letters I answered. */
  re?: number;
  /** Guild titles and 낚싯대 꾸미기 I earned (FX8 draws the decos). */
  t?: string[];
  d?: string[];
};
export type FishGuildState = {
  board?: GuildBoard;
  u?: Record<string, GuildUser>;
  log?: { a: number; d: number }[];
};
export type FishGuildExt = { fishGuild?: FishGuildState };

const nat = (n: unknown): n is number =>
  typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const obj = (v: unknown): Record<string, unknown> =>
  v && typeof v === 'object' && !Array.isArray(v)
    ? (v as Record<string, unknown>)
    : {};
const isFish = (s: unknown): s is string =>
  typeof s === 'string' && Object.hasOwn(FISH_BY_ID, s);
const ids = (v: unknown, ok: (s: string) => boolean, max: number) =>
  Array.isArray(v)
    ? [
        ...new Set(
          v.filter((s): s is string => typeof s === 'string' && ok(s)),
        ),
      ].slice(-max)
    : [];
const isKind = (k: unknown): k is GuildRequestKind =>
  k === 'size' || k === 'quality' || k === 'new';
const ACH_IDS = new Set(GUILD_ACHIEVEMENTS.map((a) => a.id));
const COMP_ID = /^(spot|season):[a-z]{1,12}$/;
const AWARD_MAX = 32;
/** A guild title / 낚싯대 꾸미기 for `uid` (kept once each). */
function fishAward(
  life: LifeState,
  uid: string,
  title?: string,
  deco?: string,
) {
  if (!title && !deco) return;
  const g = userOf(life, uid);
  if (title && !(g.t ??= []).includes(title) && g.t.length < AWARD_MAX)
    g.t.push(title);
  if (deco && !(g.d ??= []).includes(deco) && g.d.length < AWARD_MAX)
    g.d.push(deco);
  if (!g.t?.length) delete g.t;
  if (!g.d?.length) delete g.d;
}

function readRequest(v: unknown): GuildRequest | undefined {
  const r = obj(v);
  if (typeof r.id !== 'string' || !REQ_ID.test(r.id) || !isKind(r.kind)) return;
  if (r.kind !== 'new' && !isFish(r.fish)) return;
  return {
    id: r.id,
    kind: r.kind,
    ...(r.kind !== 'new' ? { fish: r.fish as string } : {}),
    ...(r.kind === 'size' && nat(r.cm) && r.cm <= 1_000 ? { cm: r.cm } : {}),
    ...(r.kind === 'quality'
      ? { q: r.q === 2 ? (2 as const) : (1 as const) }
      : {}),
    ...(r.rain === true ? { rain: true as const } : {}),
    ...(r.night === true ? { night: true as const } : {}),
    ...(r.bait === true ? { bait: true as const } : {}),
  };
}
function readUser(v: unknown): GuildUser | undefined {
  const x = obj(v);
  const out: GuildUser = {
    pts: nat(x.pts) ? Math.min(GUILD_PTS_MAX, x.pts) : 0,
    rank: nat(x.rank) ? Math.min(4, x.rank) : 0,
  };
  const done = ids(x.done, (s) => REQ_ID.test(s), GUILD_DONE_MAX);
  if (done.length) out.done = done;
  const acc = obj(x.acc);
  if (nat(acc.d)) {
    const at: Record<string, number> = {};
    for (const [id, t] of Object.entries(obj(acc.at)).slice(
      0,
      GUILD_REQ_PER_DAY,
    ))
      if (REQ_ID.test(id) && nat(t)) at[id] = t;
    if (Object.keys(at).length) out.acc = { d: acc.d, at };
  }
  const met = ids(x.met, (s) => REQ_ID.test(s), GUILD_REQ_PER_DAY);
  if (met.length) out.met = met;
  for (const k of ['reqN', 'boss', 'perf', 're'] as const)
    if (nat(x[k]) && x[k] > 0) out[k] = Math.min(COUNT_MAX, x[k] as number);
  const rn = ids(x.rn, isFish, FISH.length);
  if (rn.length) out.rn = rn;
  if (nat(x.cupW)) out.cupW = x.cupW;
  if (nat(x.ment) && x.ment > 0)
    out.ment = Math.min(MENTOR_STEPS.length, x.ment);
  if (nat(x.mentDay)) out.mentDay = x.mentDay;
  if (x.bait === true) out.bait = true;
  const achs = ids(x.ach, (s) => ACH_IDS.has(s), GUILD_ACHIEVEMENTS.length);
  if (achs.length) out.ach = achs;
  const comp = ids(x.comp, (s) => COMP_ID.test(s), 32);
  if (comp.length) out.comp = comp;
  const t = ids(x.t, (s) => s.length > 0 && s.length <= 24, AWARD_MAX);
  if (t.length) out.t = t;
  const d = ids(x.d, (s) => Object.hasOwn(GUILD_DECO_NAME, s), AWARD_MAX);
  if (d.length) out.d = d;
  return out.pts || out.rank || Object.keys(out).length > 2 ? out : undefined;
}
/** Bounded, old-save compatible (a world without `fishGuild` reads as empty). */
export function readFishGuild(value: unknown): FishGuildExt {
  const v = obj(value),
    out: FishGuildState = {};
  const b = obj(v.board);
  if (nat(b.day) && Array.isArray(b.q)) {
    const day: number = b.day;
    const q = b.q
      .slice(0, GUILD_REQ_PER_DAY)
      .map(readRequest)
      .filter((r): r is GuildRequest => !!r && r.id.startsWith(`${day}-`));
    out.board = { day, q };
  }
  const u: Record<string, GuildUser> = {};
  for (const [uid, x] of Object.entries(obj(v.u)).slice(0, 32)) {
    if (!UUID.test(uid) || Object.keys(u).length >= 16) continue;
    const r = readUser(x);
    if (r) u[uid] = r;
  }
  if (Object.keys(u).length) out.u = u;
  if (Array.isArray(v.log)) {
    const log = v.log
      .slice(-MENTOR_LOG_MAX)
      .map(obj)
      .filter((l) => isActor(l.a) && nat(l.d))
      .map((l) => ({ a: l.a as number, d: l.d as number }));
    if (log.length) out.log = log;
  }
  return Object.keys(out).length ? { fishGuild: out } : {};
}
const stateOf = (life: LifeState): FishGuildState =>
  ((life as LifeState & FishGuildExt).fishGuild ??= {});
const peekUser = (life: LifeState, uid: string): GuildUser | undefined =>
  (life as LifeState & FishGuildExt).fishGuild?.u?.[uid];
const userOf = (life: LifeState, uid: string): GuildUser =>
  ((stateOf(life).u ??= {})[uid] ??= { pts: 0, rank: 0 });
const addPts = (g: GuildUser, n: number) => {
  g.pts = Math.min(GUILD_PTS_MAX, g.pts + Math.max(0, Math.round(n)));
};

// ---------------------------------------------------------------- ranks (shared readers)
export const rankOfPts = (pts: number): GuildRank => {
  let r = 0;
  for (let i = 1; i < GUILD_RANK_PTS.length; i++)
    if (pts >= GUILD_RANK_PTS[i]) r = i;
  return r as GuildRank;
};
/** My guild rank (0 견습 … 4 장인), from my 조합 점수. */
export const guildRank = (life: LifeState, uid: string): GuildRank =>
  rankOfPts(peekUser(life, uid)?.pts ?? 0);
/** FX8: how far the guild's gear counter is open for me (0 none … 4 all). */
export const guildGearTier = (life: LifeState, uid: string): number =>
  GUILD_GEAR_TIER[guildRank(life, uid)];
/** FX8: the 낚싯대 꾸미기 my guild rank and 수첩 completions gave (ids in GUILD_DECO_NAME). */
export const guildDecos = (life: LifeState, uid: string): string[] => [
  ...(peekUser(life, uid)?.d ?? []),
];
/** FX6: which legend-rumor stage I may hear (0 none … 3 all). */
export const guildRumorTier = (life: LifeState, uid: string): number =>
  GUILD_RUMOR_TIER[guildRank(life, uid)];
/** FX4: extra aquarium slots my rank gives (0 … 3). */
export const guildAquariumBonus = (life: LifeState, uid: string): number =>
  GUILD_AQUARIUM_BONUS[guildRank(life, uid)];

// ---------------------------------------------------------------- the daily board
const dayStart = (day: number) => day * DAY - KST;
const fishSeasons = (f: FishDef): readonly Season[] => {
  const p = profileOf(f);
  return p.season ? [p.season] : f.seasons;
};
/**
 * Fish the board may ask for: rod fish of the open waters, no legends, no
 * event, ice-hole, boss or gated (rod/bait/dawn) fish.
 */
function askable(f: FishDef) {
  const p = profileOf(f);
  return (
    f.spots.length > 0 &&
    !isLegend(f) &&
    !packEvent(f.id) &&
    !isBossFish(f.id) &&
    !Object.hasOwn(PACK_GATE, f.id) &&
    !p.need &&
    !p.dawn
  );
}
/** Game hours of KST day `day` (24 samples, one per game hour, all inside one real hour). */
const gameSamples = (day: number) =>
  Array.from(
    { length: 24 },
    (_, k) => dayStart(day) + k * GAME_HOUR_MS + GAME_HOUR_MS / 2,
  );
/** Which waters are open for the board today (village flags; frozen 연못·호수 in winter). */
export function guildBoardSpots(flags: readonly string[], day: number): Spot[] {
  return GUILD_REQ_SPOTS.filter(
    (s) =>
      (!SPOT_INFO[s].flag || flags.includes(SPOT_INFO[s].flag!)) &&
      !frozenSpot(s, day),
  );
}
/** Askable fish that really bite on `day` at the open waters, and whether at night. */
export function guildCandidates(
  flags: readonly string[],
  day: number,
): { fish: FishDef; night: boolean }[] {
  const spots = guildBoardSpots(flags, day),
    season = seasonOfDay(day),
    weather = weatherOf(day),
    samples = gameSamples(day);
  const out: { fish: FishDef; night: boolean }[] = [];
  for (const f of FISH) {
    if (!askable(f) || !f.spots.some((s) => spots.includes(s))) continue;
    let any = false,
      night = false;
    for (const t of samples) {
      if (
        !fishAvailable(f, {
          season,
          weather,
          now: t,
          level: 10,
          rod: 5,
          caught: [],
          events: [],
        })
      )
        continue;
      any = true;
      if (isNighttime(t)) night = true;
    }
    if (any) out.push({ fish: f, night });
  }
  return out;
}
/** The village's three requests for KST day `day` (deterministic). */
export function guildBoardOf(
  day: number,
  flags: readonly string[],
): GuildBoard {
  const pool = guildCandidates(flags, day).sort((a, b) =>
    a.fish.id.localeCompare(b.fish.id),
  );
  const rainy = ['rain', 'storm'].includes(weatherOf(day));
  const q: GuildRequest[] = [];
  const bait = (i: number) =>
    hash32(`guild-bait:${day}:${i}`) % GUILD_BAIT_EVERY === 0
      ? { bait: true as const }
      : {};
  // 0: a size request, preferring the rarer fish (a 가끔/드묾 one when there is one).
  const rare = pool.filter((c) => c.fish.weight < 20);
  const sizePool = rare.length ? rare : pool;
  const size = sizePool.length
    ? sizePool[hash32(`guild-size:${day}`) % sizePool.length]
    : null;
  if (size) {
    const [lo, hi] = size.fish.cm;
    const night =
      size.night &&
      (size.fish.time === 'night' || hash32(`guild-night:${day}`) % 2 === 0);
    q.push({
      id: `${day}-0`,
      kind: 'size',
      fish: size.fish.id,
      cm: Math.max(lo, Math.round(lo + (hi - lo) * GUILD_SIZE_PCT)),
      ...(rainy && size.fish.sky !== 'dry' ? { rain: true as const } : {}),
      ...(night ? { night: true as const } : {}),
      ...bait(0),
    });
  }
  // 1: a quality request on another fish (금별 now and then for a common one).
  const qPool = pool.filter((c) => c.fish.id !== size?.fish.id);
  const qual = qPool.length
    ? qPool[hash32(`guild-q:${day}`) % qPool.length]
    : null;
  if (qual)
    q.push({
      id: `${day}-1`,
      kind: 'quality',
      fish: qual.fish.id,
      q:
        qual.fish.weight >= 20 && hash32(`guild-gold:${day}`) % 4 === 0 ? 2 : 1,
      ...bait(1),
    });
  // 2: 처음 낚는 종 (a species new to my 수첩).
  q.push({ id: `${day}-2`, kind: 'new', ...bait(2) });
  return { day, q };
}
/** Today's board: the stored one, or a fresh one (stored when `store`). */
export function guildBoard(
  life: LifeState,
  now: number,
  store = false,
): GuildBoard {
  const day = kstDay(now),
    cur = (life as LifeState & FishGuildExt).fishGuild?.board;
  if (cur?.day === day) return cur;
  const fresh = guildBoardOf(day, life.flags ?? []);
  if (store) stateOf(life).board = fresh;
  return fresh;
}
/** "비 오는 밤의 뱀장어 40cm 이상" / "은별 이상 쏘가리" / "처음 낚는 종 한 마리". */
export function guildRequestText(r: GuildRequest): string {
  const name = r.fish ? (FISH_BY_ID[r.fish]?.name ?? '물고기') : '';
  if (r.kind === 'size') {
    const when =
      r.rain && r.night
        ? '비 오는 밤의 '
        : r.rain
          ? '비 오는 날의 '
          : r.night
            ? '밤에 낚은 '
            : '';
    return `${when}${name} ${r.cm}cm 이상`;
  }
  if (r.kind === 'quality')
    return `${r.q === 2 ? '금별' : '은별'} 이상 ${name}`;
  return '처음 낚는 종 한 마리';
}

// ---------------------------------------------------------------- what I have done (stats)
type Angler = {
  log?: Record<string, unknown>;
  legends?: string[];
  spots?: string[];
  seen?: Record<string, unknown>;
  pots?: unknown[];
};
const anglerOf = (life: LifeState, uid: string): Angler =>
  (life.angling?.u?.[uid] as Angler | undefined) ?? {};
/** Book fish: rod fish of the 수첩's pages (no legends, event or boss fish). */
const bookable = (f: FishDef) =>
  f.spots.length > 0 && !isLegend(f) && !packEvent(f.id) && !isBossFish(f.id);
export function placeBook(spot: Spot): string[] {
  return FISH.filter((f) => bookable(f) && f.spots.includes(spot)).map(
    (f) => f.id,
  );
}
export function seasonBook(season: Season): string[] {
  return FISH.filter((f) => bookable(f) && fishSeasons(f).includes(season)).map(
    (f) => f.id,
  );
}
/** Every 낚시터 / season with its fish, and how many I caught. */
export function guildBook(life: LifeState, uid: string) {
  const log = anglerOf(life, uid).log ?? {};
  const have = (list: string[]) =>
    list.filter((id) => Object.hasOwn(log, id)).length;
  const spots = (Object.keys(SPOT_INFO) as Spot[])
    .map((spot) => ({ spot, list: placeBook(spot) }))
    .filter((s) => s.list.length)
    .map(({ spot, list }) => ({
      spot,
      have: have(list),
      total: list.length,
      missing: list.filter((id) => !Object.hasOwn(log, id)),
    }));
  const seasons = SEASONS.map((season) => {
    const list = seasonBook(season);
    return {
      season,
      have: have(list),
      total: list.length,
      missing: list.filter((id) => !Object.hasOwn(log, id)),
    };
  });
  return { spots, seasons };
}
function statsOf(
  life: LifeState,
  uid: string,
  actor: number,
): Record<GuildStat, number> {
  const g = peekUser(life, uid),
    a = anglerOf(life, uid),
    log = a.log ?? {},
    book = guildBook(life, uid);
  const fs = life.fishSeason;
  const smelt =
    (fs?.hist ?? []).some(
      (h) => h.kind === 'smelt' && h.ranks.some((r) => r.actor === actor),
    ) ||
    (fs?.fest?.kind === 'smelt' && Object.hasOwn(fs.fest.e, String(actor)));
  return {
    requests: g?.reqN ?? 0,
    rank: rankOfPts(g?.pts ?? 0),
    rainNight: g?.rn?.length ?? 0,
    perfect: g?.perf ?? 0,
    species: Object.keys(log).length,
    legends: a.legends?.length ?? 0,
    spots: a.spots?.length ?? 0,
    placeDone: book.spots.filter((s) => s.have >= s.total).length,
    seasonDone: book.seasons.filter((s) => s.have >= s.total).length,
    boss: g?.boss ?? 0,
    bottleReply: g?.re ?? 0,
    sights: SIGHTS.filter((id) => Object.hasOwn(a.seen ?? {}, id)).length,
    smeltFest: smelt ? 1 : 0,
    meteorFish: EVENT_FISH.filter((f) => Object.hasOwn(log, f.id)).length,
    iceFish: ICE_FISH.filter((f) => Object.hasOwn(log, f.id)).length,
    mentor: g?.ment ?? 0,
  };
}

// ---------------------------------------------------------------- rewards
function givePrize(
  life: LifeState,
  ledger: LoungeLedger,
  uid: string,
  p: GuildPrize,
  tag: string,
  now: number,
): LoungeLedger {
  if (p.title || p.deco) fishAward(life, uid, p.title, p.deco);
  if (p.furniture) {
    const x = ((life.ext ??= {})[uid] ??= {}),
      furn = (x.furn ??= {});
    furn[p.furniture] = Math.min(COUNT_MAX, (furn[p.furniture] ?? 0) + 1);
    bump(life, uid, 'furniture', 1);
  }
  for (const [item, n] of p.items ?? []) addInv(life, uid, item, n);
  if (p.beom && Object.hasOwn(ledger.accounts, 'wallet-' + uid))
    ledger = grantBeom(
      ledger,
      'wallet-' + uid,
      p.beom,
      `life-guild-${tag}-${uid}-${++life.seq}`,
      now,
      'fish-guild',
    );
  return ledger;
}
/** Is mentor step `i` (0-based) done, from what the server already knows? */
function mentorStepMet(
  life: LifeState,
  uid: string,
  g: GuildUser | undefined,
  step: MentorStep,
) {
  const a = anglerOf(life, uid),
    log = a.log ?? {};
  if (step === 'bite') return Object.keys(log).length > 0;
  if (step === 'bait') return g?.bait === true;
  if (step === 'pot')
    return (
      (a.pots?.length ?? 0) > 0 ||
      POT_FISH.some((f) => Object.hasOwn(log, f.id))
    );
  return (g?.reqN ?? 0) > 0;
}

/**
 * Runs before every life action of `member` (lounge-life.ts): drains FX3's
 * 협동 대물 points, moves 가붕's lessons on, hands out 수첩 completions,
 * achievements and rank prizes (each once). Writes nothing for a friend who
 * has nothing new. Rank prizes wait for a registered wallet (like achievements).
 */
export function settleGuild(
  life: LifeState,
  ledger: LoungeLedger,
  member: { id: string; actor: number },
  now: number,
): LoungeLedger {
  const uid = member.id;
  if (!UUID.test(uid)) return ledger;
  // FX3: 협동 대물 wins (guildAward → takeBossGuildPoints).
  const boss = takeBossGuildPoints(life, uid);
  if (boss > 0) {
    const g = userOf(life, uid);
    addPts(g, boss);
    g.boss = Math.min(
      COUNT_MAX,
      (g.boss ?? 0) + Math.max(1, Math.round(boss / BOSS_GUILD_PTS)),
    );
  }
  // 가붕의 낚시 입문: steps in order.
  {
    let g = peekUser(life, uid);
    let step = g?.ment ?? 0;
    while (
      step < MENTOR_STEPS.length &&
      mentorStepMet(life, uid, g, MENTOR_STEPS[step])
    ) {
      g = userOf(life, uid);
      g.ment = ++step;
      addPts(g, GUILD_MENTOR_STEP_PTS);
      if (step === MENTOR_STEPS.length) {
        addPts(g, MENTOR_DONE_PTS);
        for (const [item, n] of MENTOR_DONE_ITEMS) addInv(life, uid, item, n);
        g.mentDay = kstDay(now);
        const st = stateOf(life);
        st.log = [
          ...(st.log ?? []).filter((l) => l.a !== member.actor),
          { a: member.actor, d: kstDay(now) },
        ].slice(-MENTOR_LOG_MAX);
      }
    }
  }
  // 수첩 completions.
  const book = guildBook(life, uid);
  for (const s of book.spots) {
    const id = `spot:${s.spot}`;
    if (s.have < s.total || peekUser(life, uid)?.comp?.includes(id)) continue;
    const g = userOf(life, uid);
    (g.comp ??= []).push(id);
    addPts(g, PLACE_DONE_PTS);
    ledger = givePrize(life, ledger, uid, PLACE_DONE_PRIZE, 'place', now);
  }
  for (const s of book.seasons) {
    const id = `season:${s.season}`;
    if (s.have < s.total || peekUser(life, uid)?.comp?.includes(id)) continue;
    const g = userOf(life, uid);
    (g.comp ??= []).push(id);
    addPts(g, SEASON_DONE_PTS);
    ledger = givePrize(
      life,
      ledger,
      uid,
      { title: SEASON_DONE_TITLE[s.season], deco: `deco-season-${s.season}` },
      'season',
      now,
    );
  }
  // Achievements and rank prizes (an achievement's points can lift the rank, a rank can finish an achievement).
  const wallet = Object.hasOwn(ledger.accounts, 'wallet-' + uid);
  for (let pass = 0; pass < 4; pass++) {
    let changed = false;
    const stats = statsOf(life, uid, member.actor);
    for (const a of GUILD_ACHIEVEMENTS) {
      if (stats[a.stat] < a.goal || peekUser(life, uid)?.ach?.includes(a.id))
        continue;
      const g = userOf(life, uid);
      (g.ach ??= []).push(a.id);
      addPts(g, a.pts);
      if (a.title) fishAward(life, uid, a.title);
      changed = true;
    }
    const g = peekUser(life, uid);
    if (g && wallet) {
      const target = rankOfPts(g.pts);
      while (g.rank < target) {
        g.rank += 1;
        ledger = givePrize(
          life,
          ledger,
          uid,
          GUILD_RANK_PRIZES[g.rank],
          `rank${g.rank}`,
          now,
        );
        changed = true;
      }
    }
    if (!changed) break;
  }
  return ledger;
}

// ---------------------------------------------------------------- fishing engine hooks
/** Open requests of mine today (taken, not met, not finished). */
function openRequests(
  life: LifeState,
  uid: string,
  now: number,
): GuildRequest[] {
  const g = peekUser(life, uid),
    day = kstDay(now);
  if (!g?.acc || g.acc.d !== day) return [];
  const board = guildBoard(life, now);
  return board.q.filter(
    (r) =>
      Object.hasOwn(g.acc!.at, r.id) &&
      !g.met?.includes(r.id) &&
      !g.done?.includes(r.id),
  );
}
/**
 * Called by anglerCast: notes that this friend used bait (가붕's step 2) and,
 * with a 조합 표적 미끼, returns the weight that makes my open requests' fish
 * (and, for 처음 낚는 종, fish missing from my 수첩) bite ×3.
 */
export function fx2Cast(
  life: LifeState,
  uid: string,
  bait: string | undefined,
  now: number,
): (fish: string) => number {
  if (!bait) return () => 1;
  const g = peekUser(life, uid);
  if (!g?.bait && (g?.ment ?? 0) < MENTOR_STEPS.length)
    userOf(life, uid).bait = true;
  if (bait !== GUILD_BAIT) return () => 1;
  const open = openRequests(life, uid, now);
  const want = new Set(open.filter((r) => r.fish).map((r) => r.fish!));
  const fresh = open.some((r) => r.kind === 'new');
  const log = anglerOf(life, uid).log ?? {};
  return (fish) =>
    want.has(fish) || (fresh && !Object.hasOwn(log, fish))
      ? GUILD_BAIT_WEIGHT
      : 1;
}
/** Does a landed fish meet request `r`? */
export function guildMatch(
  r: GuildRequest,
  c: {
    fish: string;
    cm: number;
    quality: Quality;
    isNew: boolean;
    rainy: boolean;
    night: boolean;
    allMet: boolean;
  },
): boolean {
  if (r.kind === 'size')
    return (
      c.fish === r.fish &&
      c.cm >= (r.cm ?? 0) &&
      (!r.rain || c.rainy) &&
      (!r.night || c.night)
    );
  if (r.kind === 'quality') return c.fish === r.fish && c.quality >= (r.q ?? 1);
  // 처음 낚는 종; a friend who has met every fish of today's board waters may bring any 드묾 or rarer one.
  const f = FISH_BY_ID[c.fish];
  return (
    c.isNew || (c.allMet && !!f && ['rare', 'legend'].includes(rarityOf(f)))
  );
}
/**
 * Called by anglerLand after an ordinary catch (log already written; `isNew`:
 * the species was not in my 수첩 before). 조합 점수 for a new species and the
 * week's first cup catch, the lifetime counters, and request matches for fish
 * cast after the request was taken.
 */
export function fx2AfterCatch(
  life: LifeState,
  uid: string,
  f: FishDef,
  cm: number,
  quality: Quality,
  perfect: boolean,
  isNew: boolean,
  castAt: number,
  now: number,
) {
  const day = kstDay(now),
    rainy = ['rain', 'storm'].includes(weatherOf(day)),
    night = isNighttime(now);
  const g = userOf(life, uid);
  if (isNew) addPts(g, GUILD_NEW_SPECIES_PTS);
  const week = weekOfDay(day);
  if (g.cupW !== week) {
    g.cupW = week;
    addPts(g, GUILD_CUP_PTS);
  }
  if (perfect) g.perf = Math.min(COUNT_MAX, (g.perf ?? 0) + 1);
  if (rainy && night && !(g.rn ??= []).includes(f.id)) g.rn.push(f.id);
  if (!g.rn?.length) delete g.rn;
  const open = openRequests(life, uid, now).filter(
    (r) => castAt >= (g.acc?.at[r.id] ?? Infinity),
  );
  if (!open.length) return;
  guildBoard(life, now, true);
  const log = anglerOf(life, uid).log ?? {};
  const allMet = guildCandidates(life.flags ?? [], day).every((c) =>
    Object.hasOwn(log, c.fish.id),
  );
  for (const r of open)
    if (guildMatch(r, { fish: f.id, cm, quality, isNew, rainy, night, allMet }))
      (g.met ??= []).push(r.id);
}
/** FX3 유리병 편지: I launched an answer (lounge-life.ts after a bottleLaunch with `re`). */
export function noteGuildBottleReply(life: LifeState, uid: string) {
  const g = userOf(life, uid);
  g.re = Math.min(COUNT_MAX, (g.re ?? 0) + 1);
}

// ---------------------------------------------------------------- actions
/**
 * Applies one guild action on an already-cloned life (lounge-life.ts clones,
 * registers the member and ran settleGuild). Where a claim happens is checked
 * by the cloud engine (fishGuildActionAreas).
 */
export function fishGuildAction(
  life: LifeState,
  ledger: LoungeLedger,
  member: { id: string; actor: number },
  a: FishGuildAction,
  now: number,
): { life: LifeState; ledger: LoungeLedger } {
  const uid = member.id,
    day = kstDay(now);
  if (typeof a.id !== 'string' || !REQ_ID.test(a.id))
    fail(GUILD_REJECT.invalid);
  const board = guildBoard(life, now, true);
  const r = board.q.find((x) => x.id === a.id);
  if (!r) fail(GUILD_REJECT.request);
  switch (a.kind) {
    case 'guildAccept': {
      const g = userOf(life, uid);
      if (g.done?.includes(r!.id)) fail(GUILD_REJECT.done);
      if (g.acc?.d !== day) {
        g.acc = { d: day, at: {} };
        delete g.met;
      }
      if (Object.hasOwn(g.acc.at, r!.id)) fail(GUILD_REJECT.accepted);
      g.acc.at[r!.id] = now;
      break;
    }
    case 'guildClaim': {
      const g = userOf(life, uid);
      if (g.done?.includes(r!.id)) fail(GUILD_REJECT.done);
      if (g.acc?.d !== day || !Object.hasOwn(g.acc.at, r!.id))
        fail(GUILD_REJECT.notAccepted);
      if (!g.met?.includes(r!.id)) fail(GUILD_REJECT.notMet);
      g.met = g.met!.filter((id) => id !== r!.id);
      if (!g.met.length) delete g.met;
      g.done = [...(g.done ?? []), r!.id].slice(-GUILD_DONE_MAX);
      g.reqN = Math.min(COUNT_MAX, (g.reqN ?? 0) + 1);
      const pay = GUILD_REQ_PAY[r!.kind];
      addPts(g, pay.pts);
      ledger = givePrize(
        life,
        ledger,
        uid,
        {
          beom: pay.beom,
          ...(r!.bait ? { items: [[GUILD_BAIT, 1]] as const } : {}),
        },
        'req',
        now,
      );
      ledger = settleGuild(life, ledger, member, now);
      break;
    }
    default:
      fail(GUILD_REJECT.invalid);
  }
  return { life, ledger };
}

// ---------------------------------------------------------------- view
export type GuildRequestView = GuildRequest & {
  text: string;
  beom: number;
  pts: number;
  accepted: boolean;
  met: boolean;
  done: boolean;
};
export type FishGuildView = {
  rank: GuildRank;
  rankName: string;
  pts: number;
  /** 협동 대물 points waiting to be counted (on my next action). */
  pending: number;
  next: {
    rank: GuildRank;
    name: string;
    pts: number;
    opens: string;
    prize: GuildPrize;
  } | null;
  board: {
    day: number;
    reqs: GuildRequestView[];
    resetAt: number;
    harbor: boolean;
  };
  mentor: { step: number; done: boolean; day?: number };
  ach: { id: string; progress: number; done: boolean }[];
  book: {
    spots: { spot: Spot; have: number; total: number; done: boolean }[];
    seasons: { season: Season; have: number; total: number; done: boolean }[];
  };
  titles: string[];
  decos: string[];
  stats: { requests: number; boss: number; perfect: number; rainNight: number };
  /** Village 등대 일지 lines: who finished 가붕's lessons, on which KST day. */
  logbook: { actor: number; day: number }[];
};
export function fishGuildView(
  life: LifeState,
  uid: string,
  actor: number,
  now: number,
): FishGuildView {
  const g = peekUser(life, uid),
    pts = g?.pts ?? 0,
    rank = rankOfPts(pts),
    day = kstDay(now);
  const board = guildBoard(life, now);
  const acc = g?.acc?.d === day ? g.acc.at : {};
  const stats = statsOf(life, uid, actor);
  const book = guildBook(life, uid);
  return {
    rank,
    rankName: GUILD_RANK_NAMES[rank],
    pts,
    pending: life.fishx?.u?.[uid]?.guild ?? 0,
    next:
      rank < 4
        ? {
            rank: (rank + 1) as GuildRank,
            name: GUILD_RANK_NAMES[rank + 1],
            pts: GUILD_RANK_PTS[rank + 1],
            opens: GUILD_RANK_OPENS[rank + 1],
            prize: GUILD_RANK_PRIZES[rank + 1],
          }
        : null,
    board: {
      day,
      resetAt: dayStart(day + 1),
      harbor: (life.flags ?? []).includes('district-harbor'),
      reqs: board.q.map((r) => ({
        ...r,
        text: guildRequestText(r),
        ...GUILD_REQ_PAY[r.kind],
        accepted: Object.hasOwn(acc, r.id),
        met: !!g?.met?.includes(r.id) && g?.acc?.d === day,
        done: !!g?.done?.includes(r.id),
      })),
    },
    mentor: {
      step: g?.ment ?? 0,
      done: (g?.ment ?? 0) >= MENTOR_STEPS.length,
      ...(g?.mentDay !== undefined ? { day: g.mentDay } : {}),
    },
    ach: GUILD_ACHIEVEMENTS.map((a) => ({
      id: a.id,
      progress: Math.min(a.goal, stats[a.stat]),
      done: !!g?.ach?.includes(a.id),
    })),
    book: {
      spots: book.spots.map(({ spot, have, total }) => ({
        spot,
        have,
        total,
        done: !!g?.comp?.includes(`spot:${spot}`),
      })),
      seasons: book.seasons.map(({ season, have, total }) => ({
        season,
        have,
        total,
        done: !!g?.comp?.includes(`season:${season}`),
      })),
    },
    titles: [...(g?.t ?? [])],
    decos: [...(g?.d ?? [])],
    stats: {
      requests: stats.requests,
      boss: stats.boss,
      perfect: stats.perfect,
      rainNight: stats.rainNight,
    },
    logbook: ((life as LifeState & FishGuildExt).fishGuild?.log ?? []).map(
      (l) => ({ actor: l.a, day: l.d }),
    ),
  };
}
/** 등대 일지 story lines (lounge-lighthouse.ts) from finished 가붕 lessons: each on its own day's page. */
export function guildLogbookStory(
  view: Pick<FishGuildView, 'logbook'> | undefined,
) {
  return (view?.logbook ?? []).map((l) => ({
    id: `fx2-mentor-${l.actor}-${l.day}`,
    kind: 'event' as const,
    title: '낚시 입문 수료',
    lines: [
      `${josa(ACTOR_NAMES[l.actor] ?? '친구', '이/가')} 낚시 기사단 견습 과정을 마쳤다. 첫 의뢰까지 해냈다! 바다가 증인이다.`,
    ],
    needs: { fromDay: l.day, toDay: l.day },
  }));
}
