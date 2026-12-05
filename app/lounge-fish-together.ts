// 함께 하는 낚시 (낚시 대확장 FX3, handover/design/design-fishing-expansion-2026-12.md §3):
//
//   B1 협동 대물 — twice a week at 21:00 KST a boss fish waits at one village
//      water for 30 minutes (lounge-fish-boss-data.ts). A cast there puts the
//      boss on the hook; the ordinary fight is replayed by the fishing engine
//      and bossLand turns it into damage on one shared stamina bar. Win: every
//      fighter gets the boss (same species, own size), a 조합 점수 record for
//      FX2, one album photo and the village news. 30 minutes out: it got away.
//   B3 유리병 편지 — an empty bottle (500범 at 등불 잡화점), a letter of up to
//      100 characters (the mail checks: lifeText, the text cooldown), launched
//      from the water into one shared sea list (50, oldest drift away). Sea and
//      river catches now and then bring up someone else's bottle.
//   B4 배 위 사건 — a sailing may meet a school of fish, dolphins, a whale or
//      a turtle: three minutes of rare ×2 for everyone on that boat, and a
//      목격 entry in the 수첩.
//   함께 낚시 모임 기록 — catches at a running 함께 낚시 모임's water by its
//      participants are written down; when the meeting ends, one album photo.
//
// The fishing engine calls fx3Cast / bossLand / fx3AfterCatch (three lines);
// lounge-life.ts registers the reader, the actions and the view. State lives in
// `life.fishx` (own key, so other FX sessions do not touch it).
import type { LifeState } from './lounge-life.ts';
import { LifeError, lifeText, TEXT_COOLDOWN_MS } from './lounge-life.ts';
import { FISH_BY_ID, type FishDef, type Spot } from './lounge-items.ts';
import { ACTOR_NAMES, hash32, seasonOfDay, weekdayOf } from './lounge-calendar.ts';
import { kstDay, spendBeom, type LoungeLedger } from './lounge-economy.ts';
import { addMemory, addNews } from './lounge-life-plus.ts';
import { gainXp } from './lounge-growth.ts';
import { FightSim, TICK_MS, type FightResult, type FightSetup } from './lounge-fish-minigame.ts';
import { catchQuality, grantFishCatch, noteFlot, noteSeen, type AnglerFight, type AnglerLast } from './lounge-fish-engine.ts';
import { voyageAt, type VoyageTrip } from './lounge-voyage.ts';
import { gatheringPlace } from './lounge-gatherings-data.ts';
import { isActor } from './lounge-roster.ts';
import { cleanText } from './text-clean.ts';
import { josa } from './lounge-text.ts';
import type { FishxAction } from './lounge-fish-together-data.ts';
import {
  BOSS_DMG_ESCAPE,
  BOSS_DMG_LAND,
  BOSS_DMG_PERFECT,
  BOSS_DMG_TICK,
  BOSS_EASY_DMG,
  BOSS_EASY_SIZE,
  BOSS_FISH,
  BOSS_GUILD_PTS,
  BOSS_HISTORY,
  BOSS_HITS_MAX,
  BOSS_HIT_MAX,
  BOSS_HOUR,
  BOSS_HP_BASE,
  BOSS_HP_PER,
  BOSS_NOTICE_DAYS,
  BOSS_OPEN_MS,
  BOSS_SCHEDULE,
  BOSS_WEEKDAYS,
  BOSS_XP,
  type BossSpot,
} from './lounge-fish-boss-data.ts';

// ---------------------------------------------------------------- constants
const DAY = 86_400_000;
const KST = 9 * 3_600_000;
const MIN = 60_000;
/** A boss fight cast inside the window may land this long after it closes. */
export const BOSS_LAND_SLACK_MS = 90_000;
/** 유리병 편지. */
export const BOTTLE_PRICE = 500;
export const BOTTLE_TEXT_MAX = 100;
export const BOTTLE_SEA_MAX = 50;
export const BOTTLE_EMPTY_MAX = 5;
export const BOTTLE_GOT_MAX = 20;
/** Chance (of 1,000) that a sea or river catch brings up a bottle. */
export const BOTTLE_FIND_PERMILLE = 60;
/** Where bottles drift (launch and find): the sea and the river waters. */
export const BOTTLE_SPOTS: readonly Spot[] = ['river', 'rapids', 'bridge', 'sea', 'rocks', 'harbor', 'breakwater', 'pier', 'offshore'];
/** 배 위 사건: chance (%) per sailing, when it may start after the departure, how long it lasts, rare ×. */
export const SEA_EVENT_PCT = 30;
export const SEA_EVENT_FROM_MS = 3 * MIN;
export const SEA_EVENT_SPREAD_MS = 12 * MIN;
export const SEA_EVENT_MS = 3 * MIN;
export const SEA_EVENT_RARE = 2;
export type SeaEventKind = 'school' | 'dolphin' | 'whale' | 'turtle';
export const SEA_EVENT_KINDS: readonly SeaEventKind[] = ['school', 'dolphin', 'whale', 'turtle'];
export const SEA_EVENT_TEXT: Readonly<Record<SeaEventKind, string>> = {
  school: '은빛 어군이 배 밑을 지나가요!',
  dolphin: '돌고래 떼가 뱃전을 따라 뛰어올라요!',
  whale: '멀리서 고래가 물을 뿜었어요!',
  turtle: '바다거북이 배 곁으로 헤엄쳐 와요!',
};
/** 함께 낚시 모임 기록: places and their water, catches kept per meeting, meetings kept. */
const MEET_SPOT: Readonly<Record<string, Spot>> = { 'river-fishing': 'river', 'pond-fishing': 'pond' };
export const MEET_CATCH_MAX = 80;
export const MEET_MAX = 12;
const BOTTLE_ID = /^b-[a-z0-9]{1,24}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const GATHER_ID = /^gathering-[1-9]\d{0,15}$/;
const ROUND_KEY = /^\d{1,7}-[a-z]{1,12}$/;

export const FX3_REJECT = {
  invalid: '요청을 확인한 뒤 다시 골라 주세요.',
  bottleShop: '빈 유리병은 시장 거리 등불 잡화점에서 팔아요.',
  bottleFull: `빈 유리병은 ${BOTTLE_EMPTY_MAX}개까지 가지고 다닐 수 있어요.`,
  bottleNone: '빈 유리병이 없어요. 등불 잡화점에서 사 주세요.',
  bottleSpot: '바다나 강 물가에서 띄워 주세요.',
  balance: '범이 모자라요.',
  textRate: '조금 천천히 써 주세요.',
  letter: '답장할 편지를 찾을 수 없어요.',
  sight: '지금은 배 곁에 보이는 게 없어요.',
} as const;
const fail = (m: string): never => {
  throw new LifeError(m);
};

// ---------------------------------------------------------------- state
/** One fighter of a round: actor, total damage, hits, and whether any hit used 쉬운 손맛. */
export type BossFighter = { a: number; d: number; n: number; e?: true };
export type BossRound = {
  /** `${kstDay}-${spot}`. */
  key: string;
  fish: string;
  spot: BossSpot;
  startsAt: number;
  hits: Record<string, BossFighter>;
  /** When the shared stamina ran out (won), and each fighter's reward size. */
  won?: number;
  sizes?: Record<string, number>;
  /** The round closed without a win (written once, for the news). */
  lost?: true;
};
export type Bottle = { id: string; from: string; a: number; text: string; at: number; re?: number };
export type Letter = { id: string; a: number; text: string; at: number; got: number; re?: number; read?: true };
export type FxUser = {
  /** Empty bottles in the pocket. */
  empty?: number;
  /** Letters fished up (newest last). */
  got?: Letter[];
  /** Bottles I launched (lifetime). */
  sent?: number;
  /** 조합 점수 earned here and not yet handed to FX2's guild (guildAward drains it). */
  guild?: number;
  /** Sailings whose 배 위 사건 is already in my 목격 (newest last). */
  trips?: string[];
  /** My last boss hit (the fishing result card reads it). */
  hit?: { key: string; d: number; at: number; won?: true; over?: true };
};
export type MeetCatch = { a: number; fish: string; cm: number };
export type MeetLog = { id: string; spot: Spot; startsAt: number; endsAt: number; catches: MeetCatch[]; done?: true };
export type FishxState = { boss?: BossRound[]; sea?: Bottle[]; u?: Record<string, FxUser>; meets?: MeetLog[] };
export type FishxExt = { fishx?: FishxState };

const nat = (n: unknown): n is number => typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const obj = (v: unknown): Record<string, unknown> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {});
const isBossSpot = (s: unknown): s is BossSpot => typeof s === 'string' && ['river', 'pond', 'rapids', 'lake', 'rocks', 'bridge'].includes(s);
const isSpotStr = (s: unknown): s is Spot => typeof s === 'string' && /^[a-z]{1,12}$/.test(s);
export const BOSS_IDS: readonly string[] = BOSS_FISH.map((f) => f.id);
export const isBossFish = (id: string) => BOSS_IDS.includes(id);
const fighterOk = (v: unknown): BossFighter | undefined => {
  const f = obj(v);
  if (!isActor(f.a) || !nat(f.d) || !nat(f.n) || f.n < 1 || f.n > BOSS_HITS_MAX) return;
  return { a: f.a, d: Math.min(f.d, BOSS_HIT_MAX * BOSS_HITS_MAX), n: f.n, ...(f.e === true ? { e: true as const } : {}) };
};
function readRound(v: unknown): BossRound | undefined {
  const r = obj(v);
  if (typeof r.key !== 'string' || !ROUND_KEY.test(r.key) || typeof r.fish !== 'string' || !isBossFish(r.fish) || !isBossSpot(r.spot) || !nat(r.startsAt)) return;
  const hits: Record<string, BossFighter> = {};
  for (const [uid, h] of Object.entries(obj(r.hits)).slice(0, 16)) {
    const f = UUID.test(uid) ? fighterOk(h) : undefined;
    if (f) hits[uid] = f;
  }
  const out: BossRound = { key: r.key, fish: r.fish, spot: r.spot, startsAt: r.startsAt, hits };
  if (nat(r.won) && r.won >= r.startsAt) {
    out.won = r.won;
    const sizes: Record<string, number> = {};
    for (const [uid, cm] of Object.entries(obj(r.sizes))) if (Object.hasOwn(hits, uid) && nat(cm) && cm <= 1_000) sizes[uid] = cm;
    out.sizes = sizes;
  } else if (r.lost === true) out.lost = true;
  return out;
}
function readBottle(v: unknown): Bottle | undefined {
  const b = obj(v);
  const text = cleanText(b.text, BOTTLE_TEXT_MAX * 2);
  if (typeof b.id !== 'string' || !BOTTLE_ID.test(b.id) || typeof b.from !== 'string' || !UUID.test(b.from) || !isActor(b.a) || !text || !nat(b.at)) return;
  return { id: b.id, from: b.from, a: b.a, text, at: b.at, ...(isActor(b.re) ? { re: b.re } : {}) };
}
function readLetter(v: unknown): Letter | undefined {
  const l = obj(v);
  const text = cleanText(l.text, BOTTLE_TEXT_MAX * 2);
  if (typeof l.id !== 'string' || !BOTTLE_ID.test(l.id) || !isActor(l.a) || !text || !nat(l.at) || !nat(l.got)) return;
  return { id: l.id, a: l.a, text, at: l.at, got: l.got, ...(isActor(l.re) ? { re: l.re } : {}), ...(l.read === true ? { read: true as const } : {}) };
}
function readFxUser(v: unknown): FxUser | undefined {
  const x = obj(v),
    out: FxUser = {};
  if (nat(x.empty) && x.empty > 0) out.empty = Math.min(BOTTLE_EMPTY_MAX, x.empty);
  if (Array.isArray(x.got)) {
    const got = x.got.slice(-BOTTLE_GOT_MAX * 2).map(readLetter).filter((l): l is Letter => !!l).slice(-BOTTLE_GOT_MAX);
    if (got.length) out.got = got;
  }
  if (nat(x.sent) && x.sent > 0) out.sent = Math.min(99_999, x.sent);
  if (nat(x.guild) && x.guild > 0) out.guild = Math.min(99_999, x.guild);
  if (Array.isArray(x.trips)) {
    const trips = x.trips.filter((t): t is string => typeof t === 'string' && /^[a-z0-9:-]{1,48}$/i.test(t)).slice(-8);
    if (trips.length) out.trips = trips;
  }
  const h = obj(x.hit);
  if (typeof h.key === 'string' && ROUND_KEY.test(h.key) && nat(h.d) && h.d <= BOSS_HIT_MAX && nat(h.at))
    out.hit = { key: h.key, d: h.d, at: h.at, ...(h.won === true ? { won: true as const } : {}), ...(h.over === true ? { over: true as const } : {}) };
  return Object.keys(out).length ? out : undefined;
}
function readMeet(v: unknown): MeetLog | undefined {
  const m = obj(v);
  if (typeof m.id !== 'string' || !GATHER_ID.test(m.id) || !isSpotStr(m.spot) || !nat(m.startsAt) || !nat(m.endsAt) || m.endsAt < m.startsAt) return;
  const catches = (Array.isArray(m.catches) ? m.catches : [])
    .slice(0, MEET_CATCH_MAX)
    .map((c) => obj(c))
    .filter((c) => isActor(c.a) && typeof c.fish === 'string' && !!FISH_BY_ID[c.fish] && nat(c.cm) && c.cm <= 1_000)
    .map((c) => ({ a: c.a as number, fish: c.fish as string, cm: c.cm as number }));
  return { id: m.id, spot: m.spot, startsAt: m.startsAt, endsAt: m.endsAt, catches, ...(m.done === true ? { done: true as const } : {}) };
}
/** Bounded, old-save compatible (a world without `fishx` reads as empty). */
export function readFishx(value: unknown): FishxExt {
  const v = obj(value),
    out: FishxState = {};
  if (Array.isArray(v.boss)) {
    const seen = new Set<string>();
    const boss = v.boss
      .slice(0, BOSS_HISTORY * 2)
      .map(readRound)
      .filter((r): r is BossRound => !!r && !seen.has(r.key) && !!seen.add(r.key))
      .slice(0, BOSS_HISTORY);
    if (boss.length) out.boss = boss;
  }
  if (Array.isArray(v.sea)) {
    const seen = new Set<string>();
    const sea = v.sea
      .slice(-BOTTLE_SEA_MAX * 2)
      .map(readBottle)
      .filter((b): b is Bottle => !!b && !seen.has(b.id) && !!seen.add(b.id))
      .slice(-BOTTLE_SEA_MAX);
    if (sea.length) out.sea = sea;
  }
  const u: Record<string, FxUser> = {};
  for (const [uid, x] of Object.entries(obj(v.u)).slice(0, 64)) {
    const r = UUID.test(uid) ? readFxUser(x) : undefined;
    if (r) u[uid] = r;
  }
  if (Object.keys(u).length) out.u = u;
  if (Array.isArray(v.meets)) {
    const seen = new Set<string>();
    const meets = v.meets
      .slice(-MEET_MAX * 2)
      .map(readMeet)
      .filter((m): m is MeetLog => !!m && !seen.has(m.id) && !!seen.add(m.id))
      .slice(-MEET_MAX);
    if (meets.length) out.meets = meets;
  }
  return Object.keys(out).length ? { fishx: out } : {};
}
const stateOf = (life: LifeState): FishxState => ((life as LifeState & FishxExt).fishx ??= {});
const fxUser = (life: LifeState, uid: string): FxUser => ((stateOf(life).u ??= {})[uid] ??= {});
const nameOf = (actor: number) => ACTOR_NAMES[actor] ?? '친구';

// ---------------------------------------------------------------- B1 schedule
export type BossSlotAt = { key: string; fish: string; spot: BossSpot; startsAt: number; endsAt: number };
/** The round of KST day `day`, if that weekday has one. */
export function bossSlotOfDay(day: number): BossSlotAt | null {
  const wd = weekdayOf(day);
  if (!(BOSS_WEEKDAYS as readonly number[]).includes(wd)) return null;
  const slot = BOSS_SCHEDULE[seasonOfDay(day)].find((s) => s.weekday === wd);
  if (!slot) return null;
  const startsAt = day * DAY - KST + BOSS_HOUR * 3_600_000;
  return { key: `${day}-${slot.spot}`, fish: slot.fish, spot: slot.spot, startsAt, endsAt: startsAt + BOSS_OPEN_MS };
}
/** The round open right now (startsAt ≤ now < endsAt), if any. */
export function bossOpenAt(now: number): BossSlotAt | null {
  const s = bossSlotOfDay(kstDay(now));
  return s && now >= s.startsAt && now < s.endsAt ? s : null;
}
/** Rounds still ahead within the notice week (soonest first; includes one open now). */
export function bossUpcoming(now: number, days = BOSS_NOTICE_DAYS): BossSlotAt[] {
  const out: BossSlotAt[] = [],
    today = kstDay(now);
  for (let d = today; d <= today + days; d++) {
    const s = bossSlotOfDay(d);
    if (s && s.endsAt > now && s.startsAt - now <= days * DAY) out.push(s);
  }
  return out;
}
/** Shared stamina for `fighters` friends (at least one). */
export const bossHp = (fighters: number) => BOSS_HP_BASE + BOSS_HP_PER * Math.max(1, fighters);
const roundDamage = (r: BossRound) => Object.values(r.hits).reduce((s, h) => s + h.d, 0);
function roundOf(life: LifeState, slot: BossSlotAt, create: boolean): BossRound | undefined {
  const st = stateOf(life);
  let r = st.boss?.find((x) => x.key === slot.key);
  if (!r && create) {
    r = { key: slot.key, fish: slot.fish, spot: slot.spot, startsAt: slot.startsAt, hits: {} };
    st.boss = [r, ...(st.boss ?? [])].slice(0, BOSS_HISTORY);
  }
  return r;
}
/** Closes rounds that ran out without a win (one news line each, when someone fought). */
function settleBoss(life: LifeState, now: number) {
  for (const r of stateOf(life).boss ?? []) {
    if (r.won || r.lost || now < r.startsAt + BOSS_OPEN_MS + BOSS_LAND_SLACK_MS) continue;
    r.lost = true;
    const actors = Object.values(r.hits).map((h) => h.a);
    if (actors.length) addNews(life, now, `boss-lost:${r.key}`, 'bigfish', `${josa(FISH_BY_ID[r.fish]?.name ?? '대물', '이/가')} 물속으로 사라졌어요. 다음 주에 다시 와요`, actors);
  }
}

/**
 * Damage of one replayed fight: ticks with the fish inside the zone, a bonus
 * for landing it and for a perfect fight (a fish that got away: 60% of its
 * ticks, no bonus), ×0.8 with 쉬운 손맛, at most BOSS_HIT_MAX. Pure and
 * deterministic: the same setup and runs the engine just replayed.
 */
export function bossDamage(setup: FightSetup, runs: readonly number[], result: FightResult): number {
  const sim = new FightSim(setup);
  let hold = false,
    inside = 0;
  for (const n of runs) {
    for (let k = 0; k < n && !sim.state.done; k++) {
      sim.step(hold);
      if (sim.inZone()) inside += 1;
    }
    hold = !hold;
  }
  const d = result.caught ? inside * BOSS_DMG_TICK + BOSS_DMG_LAND + (result.perfect ? BOSS_DMG_PERFECT : 0) : inside * BOSS_DMG_TICK * BOSS_DMG_ESCAPE;
  return Math.max(0, Math.min(BOSS_HIT_MAX, Math.round(d * (setup.easy ? BOSS_EASY_DMG : 1))));
}

// ---------------------------------------------------------------- hooks from the fishing engine
/**
 * Called by anglerCast. At an open boss round's water (the cloud engine has
 * checked I stand there), a friend with hits left hooks the boss instead of an
 * ordinary fish. On a boat during a 배 위 사건: rare ×2 (and the 목격).
 */
export function fx3Cast(life: LifeState, uid: string, spot: Spot, now: number): { boss?: FishDef; rare: number } {
  settleBoss(life, now);
  settleMeets(life, now);
  let rare = 1;
  if (spot === 'offshore') {
    const trip = voyageAt(life, uid, now);
    const ev = trip ? seaEventOf(trip) : null;
    if (trip && ev && now >= ev.start && now < ev.end) {
      rare = SEA_EVENT_RARE;
      noteTripSight(life, uid, trip, ev.kind, now);
    }
  }
  const slot = bossOpenAt(now);
  if (slot && slot.spot === spot) {
    const r = roundOf(life, slot, true)!;
    const mine = r.hits[uid];
    if (!r.won && (mine?.n ?? 0) < BOSS_HITS_MAX) return { boss: FISH_BY_ID[slot.fish], rare };
  }
  return { rare };
}

/**
 * Called by anglerLand for a boss fight (after the engine's replay accepted
 * the runs). Applies the damage to the shared stamina, closes the round when
 * it runs out, and returns the 'boss' result for the fishing card.
 */
export function bossLand(
  life: LifeState,
  uid: string,
  actor: number,
  fight: AnglerFight,
  runs: readonly number[],
  result: FightResult,
  grade: Pick<AnglerLast, 'reactionMs' | 'grade'>,
  now: number,
): AnglerLast {
  const seconds = Math.round((result.ticks * TICK_MS) / 1000);
  const easy = fight.setup.easy === true;
  const out: AnglerLast = { ok: result.caught, at: now, fish: fight.fish, seconds, reason: 'boss', ...grade, ...(result.perfect && result.caught ? { perfect: true } : {}), ...(easy ? { easy: true } : {}) };
  gainXp(life, uid, 'fish', BOSS_XP, now);
  const slot = bossSlotOfDay(kstDay(fight.castAt));
  const u = fxUser(life, uid);
  // Participation: the fight was cast inside this round's window at its water.
  if (!slot || slot.fish !== fight.fish || slot.spot !== fight.spot || fight.castAt < slot.startsAt || fight.castAt >= slot.endsAt || now > slot.endsAt + BOSS_LAND_SLACK_MS) {
    u.hit = { key: slot?.key ?? `${kstDay(now)}-${fight.spot}`, d: 0, at: now, over: true };
    return out;
  }
  const r = roundOf(life, slot, true)!;
  const mine = r.hits[uid];
  if (r.won || (mine?.n ?? 0) >= BOSS_HITS_MAX) {
    u.hit = { key: r.key, d: 0, at: now, over: true };
    return out;
  }
  const d = bossDamage(fight.setup, runs, result);
  r.hits[uid] = { a: actor, d: (mine?.d ?? 0) + d, n: (mine?.n ?? 0) + 1, ...(mine?.e || easy ? { e: true as const } : {}) };
  u.hit = { key: r.key, d, at: now };
  if (roundDamage(r) >= bossHp(Object.keys(r.hits).length)) {
    winRound(life, r, now);
    u.hit.won = true;
  }
  return out;
}

/** The stamina ran out: every fighter's boss, sizes, the album photo, the news and the 조합 점수 record. */
function winRound(life: LifeState, r: BossRound, now: number) {
  const f = FISH_BY_ID[r.fish];
  r.won = now;
  r.sizes = {};
  const ranked = Object.entries(r.hits).sort((p, q) => q[1].d - p[1].d || p[1].a - q[1].a);
  const [lo, hi] = f.cm;
  ranked.forEach(([uid, h], i) => {
    // Each fighter rolls their own size; the strongest arm gets a small +5% (rewards stay close).
    const top = i === 0 && ranked.length > 1 ? 1.05 : 1;
    const cap = h.e ? lo + Math.floor((hi - lo) * BOSS_EASY_SIZE) : hi;
    const cm = Math.min(cap, Math.round((lo + (hash32(`boss-cm:${r.key}:${uid}`) % (hi - lo + 1))) * top));
    r.sizes![uid] = cm;
    grantFishCatch(life, uid, f, cm, catchQuality(f, cm, false, !!h.e), now);
    const x = fxUser(life, uid);
    x.guild = Math.min(99_999, (x.guild ?? 0) + BOSS_GUILD_PTS);
  });
  const actors = ranked.map(([, h]) => h.a);
  const names = actors.map(nameOf).join('·');
  const text = actors.length > 1 ? `${josa(names, '이/가')} 힘을 모아 ${josa(f.name, '을/를')} 낚았어요!` : `${josa(nameOf(actors[0]), '이/가')} 혼자서 ${josa(f.name, '을/를')} 낚았어요!`;
  addMemory(life, now, 'bigfish', actors, text);
  addNews(life, now, `boss:${r.key}`, 'bigfish', text, actors);
}

/** 조합 점수 waiting for FX2 (its guildAward reads and clears this). */
export function bossGuildPending(life: LifeState, uid: string): number {
  return (life as LifeState & FishxExt).fishx?.u?.[uid]?.guild ?? 0;
}
export function takeBossGuildPoints(life: LifeState, uid: string): number {
  const x = (life as LifeState & FishxExt).fishx?.u?.[uid];
  const n = x?.guild ?? 0;
  if (x) delete x.guild;
  return n;
}

/**
 * Called by anglerLand after an ordinary catch: a drifting bottle now and then
 * (sea and river waters), and the 함께 낚시 모임 log.
 */
export function fx3AfterCatch(life: LifeState, uid: string, actor: number, spot: Spot, token: string, fish: string, cm: number, now: number) {
  settleMeets(life, now);
  noteMeetCatch(life, actor, spot, fish, cm, now);
  if (!BOTTLE_SPOTS.includes(spot) || hash32(`fx3-bottle:${token}:${uid}`) % 1_000 >= BOTTLE_FIND_PERMILLE) return;
  const st = stateOf(life),
    sea = st.sea ?? [];
  const others = sea.filter((b) => b.from !== uid);
  if (!others.length) return;
  const pick = others[hash32(`fx3-bottle-pick:${token}`) % others.length];
  st.sea = sea.filter((b) => b.id !== pick.id);
  if (!st.sea.length) delete st.sea;
  const u = fxUser(life, uid);
  u.got = [...(u.got ?? []), { id: pick.id, a: pick.a, text: pick.text, at: pick.at, got: now, ...(pick.re !== undefined ? { re: pick.re } : {}) }].slice(-BOTTLE_GOT_MAX);
  noteFlot(life, uid, 'bottle', now, spot);
}

// ---------------------------------------------------------------- B4 배 위 사건
/** The event of one sailing (shared by everyone aboard: it hangs on the sailing id), or none. */
export function seaEventOf(trip: Pick<VoyageTrip, 'id' | 'dep'>): { kind: SeaEventKind; start: number; end: number } | null {
  const h = hash32(`fx3-sea:${trip.id}`);
  if (h % 100 >= SEA_EVENT_PCT) return null;
  const start = trip.dep + SEA_EVENT_FROM_MS + (hash32(`fx3-sea-at:${trip.id}`) % SEA_EVENT_SPREAD_MS);
  return { kind: SEA_EVENT_KINDS[hash32(`fx3-sea-kind:${trip.id}`) % SEA_EVENT_KINDS.length], start, end: start + SEA_EVENT_MS };
}
function noteTripSight(life: LifeState, uid: string, trip: VoyageTrip, kind: SeaEventKind, now: number) {
  const u = fxUser(life, uid);
  if ((u.trips ?? []).includes(trip.id)) return false;
  u.trips = [...(u.trips ?? []), trip.id].slice(-8);
  noteSeen(life, uid, kind, now, 'offshore');
  return true;
}

// ---------------------------------------------------------------- 함께 낚시 모임 기록
type GatherRow = { id: string; place: string; startsAt: number; endsAt: number; participants: number[]; closed?: string; closedAt?: number };
const gatherRows = (life: LifeState): GatherRow[] => (life.gatherings?.records ?? []) as GatherRow[];
const meetEnd = (g: GatherRow) => (g.closed && g.closedAt !== undefined ? Math.min(g.closedAt, g.endsAt) : g.endsAt);
function noteMeetCatch(life: LifeState, actor: number, spot: Spot, fish: string, cm: number, now: number) {
  for (const g of gatherRows(life)) {
    if (MEET_SPOT[g.place] !== spot || !g.participants.includes(actor) || now < g.startsAt || now >= meetEnd(g) || g.closed === 'cancelled') continue;
    const st = stateOf(life);
    let m = st.meets?.find((x) => x.id === g.id);
    if (!m) {
      m = { id: g.id, spot, startsAt: g.startsAt, endsAt: g.endsAt, catches: [] };
      st.meets = [...(st.meets ?? []), m].slice(-MEET_MAX);
    }
    if (!m.done && m.catches.length < MEET_CATCH_MAX) m.catches.push({ a: actor, fish, cm });
  }
}
/** A meeting that is over gets its one album photo (once). */
function settleMeets(life: LifeState, now: number) {
  const st = stateOf(life);
  for (const m of st.meets ?? []) {
    if (m.done) continue;
    const g = gatherRows(life).find((x) => x.id === m.id);
    const end = g ? meetEnd(g) : m.endsAt;
    if (now < end) continue;
    m.done = true;
    if (g?.closedAt !== undefined && g.closedAt < m.endsAt) m.endsAt = Math.max(m.startsAt, g.closedAt);
    if (!m.catches.length) continue;
    const actors = [...new Set(m.catches.map((c) => c.a))].sort((a, b) => a - b);
    const big = [...m.catches].sort((a, b) => b.cm - a.cm)[0];
    const where = gatheringPlace(g?.place ?? '')?.label ?? '물가';
    addMemory(life, now, 'fishmeet', actors, `${where} 함께 낚시: ${actors.map(nameOf).join('·')} ${m.catches.length}마리, 가장 큰 건 ${FISH_BY_ID[big.fish]?.name ?? '물고기'} ${big.cm}cm`);
  }
}

// ---------------------------------------------------------------- actions
/**
 * Applies one FX3 action on an already-cloned life (lounge-life.ts clones and
 * registers the member). Where it happens is checked by the cloud engine
 * (bottleBuy: inside 등불 잡화점; bottleLaunch: at the water, like a cast).
 */
export function fishxAction(
  life: LifeState,
  ledger: LoungeLedger,
  member: { id: string; actor: number },
  a: FishxAction,
  now: number,
): { life: LifeState; ledger: LoungeLedger } {
  const uid = member.id;
  settleBoss(life, now);
  settleMeets(life, now);
  switch (a.kind) {
    case 'bottleBuy': {
      const u = fxUser(life, uid);
      if ((u.empty ?? 0) >= BOTTLE_EMPTY_MAX) fail(FX3_REJECT.bottleFull);
      const wallet = 'wallet-' + uid;
      if ((ledger.accounts[wallet] ?? 0) < BOTTLE_PRICE) fail(FX3_REJECT.balance);
      ledger = spendBeom(ledger, wallet, BOTTLE_PRICE, `life-bottle-${uid}-${++life.seq}`, now, 'buy-bottle');
      u.empty = (u.empty ?? 0) + 1;
      break;
    }
    case 'bottleLaunch': {
      if (!BOTTLE_SPOTS.includes(a.spot)) fail(FX3_REJECT.bottleSpot);
      const u = fxUser(life, uid);
      if ((u.empty ?? 0) < 1) fail(FX3_REJECT.bottleNone);
      const text = lifeText(a.text, BOTTLE_TEXT_MAX);
      let re: number | undefined;
      if (a.re !== undefined) {
        const l = typeof a.re === 'string' ? u.got?.find((x) => x.id === a.re) : undefined;
        if (!l) fail(FX3_REJECT.letter);
        re = l!.a;
      }
      if (now - (life.lastText[uid] ?? 0) < TEXT_COOLDOWN_MS) fail(FX3_REJECT.textRate);
      life.lastText[uid] = now;
      u.empty = (u.empty ?? 0) - 1;
      if (!u.empty) delete u.empty;
      u.sent = Math.min(99_999, (u.sent ?? 0) + 1);
      const st = stateOf(life);
      const id = `b-${(++life.seq).toString(36)}`;
      st.sea = [...(st.sea ?? []), { id, from: uid, a: member.actor, text, at: now, ...(re !== undefined ? { re } : {}) }].slice(-BOTTLE_SEA_MAX);
      break;
    }
    case 'bottleRead': {
      const l = typeof a.id === 'string' ? fxUser(life, uid).got?.find((x) => x.id === a.id) : undefined;
      if (!l) fail(FX3_REJECT.letter);
      l!.read = true;
      break;
    }
    case 'fishSight': {
      const trip = voyageAt(life, uid, now);
      const ev = trip ? seaEventOf(trip) : null;
      if (!trip || !ev || now < ev.start || now >= ev.end) fail(FX3_REJECT.sight);
      noteTripSight(life, uid, trip!, ev!.kind, now);
      break;
    }
    default:
      fail(FX3_REJECT.invalid);
  }
  return { life, ledger };
}
// ---------------------------------------------------------------- view
export type BossRoundView = {
  key: string;
  fish: string;
  spot: BossSpot;
  startsAt: number;
  endsAt: number;
  status: 'soon' | 'open' | 'won' | 'lost';
  hp: number;
  dmg: number;
  /** Fighters by damage (기여도 순위). */
  fighters: { actor: number; d: number; n: number; cm?: number }[];
  myHits: number;
  hitsMax: number;
  wonAt?: number;
  myCm?: number;
};
export type FishxView = {
  boss: {
    /** The round open now, or the latest one of the last two days (result), else null. */
    current: BossRoundView | null;
    /** Rounds ahead within the week (notices). */
    next: { key: string; fish: string; spot: BossSpot; startsAt: number; endsAt: number }[];
    myLastHit: FxUser['hit'] | null;
    guildPending: number;
  };
  bottles: { empty: number; price: number; afloat: number; mine: number; sent: number; got: Letter[]; unread: number; textMax: number };
  /** My sailing's 배 위 사건 (only while on board and once it has started). */
  seaEvent: { kind: SeaEventKind; start: number; end: number; text: string } | null;
  /** 함께 낚시 모임 records I am in (newest first). */
  meets: { id: string; spot: Spot; startsAt: number; endsAt: number; done: boolean; count: number; actors: number[]; big?: MeetCatch }[];
};
function roundView(r: BossRound | undefined, slot: BossSlotAt, uid: string, now: number): BossRoundView {
  const hits = r?.hits ?? {};
  const fighters = Object.entries(hits)
    .sort((p, q) => q[1].d - p[1].d || p[1].a - q[1].a)
    .map(([id, h]) => ({ actor: h.a, d: h.d, n: h.n, ...(r?.sizes?.[id] !== undefined ? { cm: r.sizes[id] } : {}) }));
  const status: BossRoundView['status'] = r?.won ? 'won' : now < slot.startsAt ? 'soon' : now < slot.endsAt ? 'open' : 'lost';
  return {
    key: slot.key,
    fish: slot.fish,
    spot: slot.spot,
    startsAt: slot.startsAt,
    endsAt: slot.endsAt,
    status,
    hp: bossHp(fighters.length),
    dmg: Math.min(bossHp(fighters.length), r ? roundDamage(r) : 0),
    fighters,
    myHits: hits[uid]?.n ?? 0,
    hitsMax: BOSS_HITS_MAX,
    ...(r?.won ? { wonAt: r.won } : {}),
    ...(r?.sizes?.[uid] !== undefined ? { myCm: r.sizes[uid] } : {}),
  };
}
export function fishxView(life: LifeState, uid: string, actor: number, now: number): FishxView {
  const st = (life as LifeState & FishxExt).fishx ?? {};
  const u = st.u?.[uid] ?? {};
  const today = kstDay(now);
  let current: BossRoundView | null = null;
  const open = bossOpenAt(now);
  if (open) current = roundView(st.boss?.find((r) => r.key === open.key), open, uid, now);
  else
    for (const d of [today, today - 1, today - 2]) {
      const s = bossSlotOfDay(d);
      if (s && s.startsAt <= now) {
        current = roundView(st.boss?.find((r) => r.key === s.key), s, uid, now);
        break;
      }
    }
  const next = bossUpcoming(now)
    .filter((s) => s.startsAt > now)
    .map(({ key, fish, spot, startsAt, endsAt }) => ({ key, fish, spot, startsAt, endsAt }));
  const trip = voyageAt(life, uid, now);
  const ev = trip ? seaEventOf(trip) : null;
  const got = (u.got ?? []).map((l) => ({ ...l }));
  return {
    boss: { current, next, myLastHit: u.hit ? { ...u.hit } : null, guildPending: u.guild ?? 0 },
    bottles: {
      empty: u.empty ?? 0,
      price: BOTTLE_PRICE,
      afloat: st.sea?.length ?? 0,
      mine: (st.sea ?? []).filter((b) => b.from === uid).length,
      sent: u.sent ?? 0,
      got: got.reverse(),
      unread: got.filter((l) => !l.read).length,
      textMax: BOTTLE_TEXT_MAX,
    },
    seaEvent: ev && now >= ev.start && now < ev.end ? { ...ev, text: SEA_EVENT_TEXT[ev.kind] } : null,
    meets: (st.meets ?? [])
      .filter((m) => m.catches.some((c) => c.a === actor) || gatherRows(life).some((g) => g.id === m.id && g.participants.includes(actor)))
      .map((m) => ({
        id: m.id,
        spot: m.spot,
        startsAt: m.startsAt,
        endsAt: m.endsAt,
        done: !!m.done,
        count: m.catches.length,
        actors: [...new Set(m.catches.map((c) => c.a))].sort((a, b) => a - b),
        ...(m.catches.length ? { big: { ...[...m.catches].sort((a, b) => b.cm - a.cm)[0] } } : {}),
      }))
      .reverse(),
  };
}
