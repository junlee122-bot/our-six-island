// 새 물 ② (낚시 대확장 FX7, handover/design/design-fishing-expansion-2026-12.md §5 D2 · D3 · D4).
// One life key, `fishWaters`, for what FX7 stores per friend:
//   - isle:  my 여섯섬 항로 ferry trip today (V7 research). While it is out I
//            stand on the ferry's deck (the 먼바다 deck scene is reused) and
//            cast at 'tropic', the reef off 여섯섬. One trip a KST day, none
//            in a storm, a 4단계 낚싯대 to board (the reef needs it).
//   - drift: the 표류물 I picked up today (the day after a storm, 항구 구역).
// The 광산 지하호수 ('cave') stores nothing: the server knows the floor I am
// on (growth mine.at) and the lake floors are fixed (lounge-fish-data-cave.ts).
//
// The fishing engine calls in with one line each: watersCastCheck (spotCheck)
// and fx7Cast (the bite weights: the deep lake keeps its two deepest fish, and
// a legend's 흔적 shows only where its 결전 can happen). The cloud engine
// stamps the drift point I stand by and lets me onto the deck while my ferry
// is out (isleAt), like it does for the voyage.
//
// Cycle-safe like lounge-fish-season: lounge-life imports this module and it
// imports the life modules back, so their bindings are used only inside functions.
import { ACTOR_NAMES, GAME_HOUR_MS, hash32, weatherOf } from './lounge-calendar.ts';
import { grantBeom, kstDay, spendBeom, type LoungeLedger } from './lounge-economy.ts';
import type { FishDef, Spot } from './lounge-items.ts';
import { LifeError, type LifeState } from './lounge-life.ts';
import { addInv, addNews } from './lounge-life-plus.ts';
import { researchDone, toolTier } from './lounge-growth.ts';
import { voyageAt } from './lounge-voyage.ts';
import { noteFlot } from './lounge-fish-engine.ts';
import { afterStormDay } from './lounge-fish-events.ts';
import { CAVE_DEEP_FLOOR, CAVE_DEEP_ONLY, isCaveLakeFloor } from './lounge-fish-data-cave.ts';
import { DRIFT_POINTS, FX7_DRIFT_BY_ID, FX7_DRIFT_KINDS, isDriftPoint, type DriftReward } from './lounge-fish-data-drift.ts';

export const FISH_WATERS_ACTION_KINDS = ['isleSail', 'isleLeave', 'driftPick'] as const;
/**
 * 여섯섬 배 타기 / 돌아오기, 표류물 줍기. `point` is the drift I stand by: the
 * cloud engine sets it from where the server last saw me (driftPointAt), so a
 * client value is never trusted there.
 */
export type FishWatersAction = { kind: 'isleSail' } | { kind: 'isleLeave' } | { kind: 'driftPick'; point?: string };
export const isFishWatersAction = (a: unknown): a is FishWatersAction =>
  !!a && typeof a === 'object' && (FISH_WATERS_ACTION_KINDS as readonly string[]).includes((a as { kind?: unknown }).kind as string);
/** Where an action must be taken (the cloud engine checks my area). */
export const fishWatersActionArea = (a: FishWatersAction): string | null => (a.kind === 'isleSail' || a.kind === 'driftPick' ? 'harbor' : null);

// ---------------------------------------------------------------- rules
/** 여섯섬 항로 뱃삯 (a little over the 먼바다 boat's 15,000: a longer way). */
export const ISLE_FARE = 20_000;
/** A trip lasts this long (real time: twelve game hours, so a noon boat sees the sunset). */
export const ISLE_MS = 30 * 60_000;
/** The rod the reef needs (SPOT_INFO.tropic.rod). */
export const ISLE_ROD = 4;
/** Drifts each friend can pick up on a drift day (one per point). */
export const DRIFTS_PER_DAY = DRIFT_POINTS.length;

export const WATERS_REJECT = {
  locked: '“여섯섬 항로” 연구가 끝나야 여섯섬 배가 떠요.',
  rod: '여섯섬 바다는 물살이 세서 낚싯대 4단계가 있어야 해요. 대장간에서 두드려 주세요.',
  storm: '오늘은 폭풍이라 여섯섬 배가 뜨지 않아요(결항).',
  today: '여섯섬 배는 하루에 한 번만 탈 수 있어요. 내일 또 와 주세요.',
  aboard: '이미 여섯섬 배에 타 있어요.',
  voyage: '먼바다 낚싯배에 타 있는 동안은 여섯섬 배를 탈 수 없어요.',
  balance: '뱃삯이 모자라요.',
  none: '타고 있는 여섯섬 배가 없어요.',
  notIsle: '여섯섬 배 위에서만 여섯섬 바다 낚시를 할 수 있어요.',
  notLake: '지하호수가 있는 층(광산 13층·18층)에서만 낚을 수 있어요.',
  noDrift: '오늘은 밀려온 표류물이 없어요. 폭풍이 지나간 다음 날 항구 바닷가에 와 보세요.',
  point: '표류물 가까이 가서 주워 주세요.',
  picked: '이 표류물은 벌써 주웠어요.',
} as const;
const fail = (message: string): never => {
  throw new LifeError(message);
};

// ---------------------------------------------------------------- state
export type IsleTrip = { dep: number; fare: number; left?: number; n?: number };
export type DriftDay = { day: number; got: string[] };
export type WatersUser = { isle?: IsleTrip; drift?: DriftDay };
export type FishWatersState = { u?: Record<string, WatersUser> };
export type FishWatersExt = { fishWaters?: FishWatersState };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const nat = (n: unknown): n is number => typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const obj = (v: unknown): Record<string, unknown> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {});

/** Reads `life.fishWaters` from storage (old saves: nothing; caps everywhere). */
export function readFishWaters(value: unknown): FishWatersExt {
  const u: Record<string, WatersUser> = {};
  for (const [uid, x] of Object.entries(obj(obj(value).u)).slice(0, 32)) {
    if (!UUID.test(uid) || Object.keys(u).length >= 16) continue;
    const r = obj(x),
      out: WatersUser = {};
    const t = obj(r.isle);
    if (nat(t.dep) && nat(t.fare) && t.fare <= 1_000_000) {
      out.isle = { dep: t.dep, fare: t.fare };
      if (nat(t.left) && t.left >= t.dep) out.isle.left = t.left;
      if (nat(t.n) && t.n > 0) out.isle.n = Math.min(9_999, t.n);
    }
    const d = obj(r.drift);
    if (nat(d.day) && Array.isArray(d.got)) {
      const got = [...new Set(d.got.filter(isDriftPoint))].slice(0, DRIFT_POINTS.length);
      if (got.length) out.drift = { day: d.day, got };
    }
    if (Object.keys(out).length) u[uid] = out;
  }
  return Object.keys(u).length ? { fishWaters: { u } } : {};
}
const peek = (life: LifeState, uid: string): WatersUser | undefined => (life as LifeState & FishWatersExt).fishWaters?.u?.[uid];
const userOf = (life: LifeState, uid: string): WatersUser => ((((life as LifeState & FishWatersExt).fishWaters ??= {}).u ??= {})[uid] ??= {});

/** When a ferry trip is over: ISLE_MS after it left, or when I came back early. */
export const isleEnd = (t: IsleTrip) => Math.min(t.dep + ISLE_MS, t.left ?? Infinity);
/** The ferry trip I am out on right now (`early`: clock slack for the deck check). */
export function isleAt(life: LifeState, uid: string, now: number, early = 0): IsleTrip | null {
  const t = (life as LifeState & FishWatersExt).fishWaters?.u?.[uid]?.isle;
  return t && now + early >= t.dep && now < isleEnd(t) ? t : null;
}
const sailedToday = (t: IsleTrip | undefined, now: number) => !!t && kstDay(t.dep) === kstDay(now);
/** The 여섯섬 항로 is open: the V7 research is done. */
export const isleOpen = (life: LifeState, now: number) => researchDone(life, 'ferry', now) || !!life.flags?.includes('ferry');
/** Whether the ferry runs on KST day `day` (폭풍 = 결항). */
export const isleSails = (day: number) => weatherOf(day) !== 'storm';

/** The floor I am on in the mine (0 outside). */
const mineFloorOf = (life: LifeState, uid: string) => life.growth?.u?.[uid]?.mine?.at ?? 0;

// ---------------------------------------------------------------- fishing engine hooks
/** Cast check (the engine's spotCheck): the reef only from the ferry, the lake only on a lake floor. */
export function watersCastCheck(life: LifeState, uid: string, spot: Spot, now: number) {
  if (spot === 'tropic' && !isleAt(life, uid, now)) fail(WATERS_REJECT.notIsle);
  if (spot === 'cave' && !isCaveLakeFloor(mineFloorOf(life, uid))) fail(WATERS_REJECT.notLake);
}
/**
 * Bite weights and the 흔적 filter for a cast: at the shallower lake the deep
 * lake's fish (and its legend's sign) do not come. A tally of reef casts for
 * the trip card.
 */
export function fx7Cast(life: LifeState, uid: string, spot: Spot): { w: (id: string) => number; sign: (f: FishDef | undefined) => FishDef | undefined } {
  const shallow = spot === 'cave' && mineFloorOf(life, uid) !== CAVE_DEEP_FLOOR;
  const w = (id: string) => (shallow && CAVE_DEEP_ONLY.includes(id) ? 0 : 1);
  if (spot === 'tropic') {
    const t = peek(life, uid)?.isle;
    if (t) t.n = Math.min(9_999, (t.n ?? 0) + 1);
  }
  return { w, sign: (f) => (f && w(f.id) > 0 ? f : undefined) };
}

// ---------------------------------------------------------------- 표류물
/** The day after a storm (KST day numbers): things wash up at the harbor. */
export const driftDay = (day: number) => afterStormDay(day);
/** What point `point` holds for friend `uid` on KST day `day` (deterministic; every friend has their own). */
export function driftAt(day: number, point: string, uid: string): string {
  const total = FX7_DRIFT_KINDS.reduce((s, d) => s + d.weight, 0);
  let roll = hash32(`fish-drift:${day}:${point}:${uid}`) % total;
  for (const d of FX7_DRIFT_KINDS) {
    roll -= d.weight;
    if (roll < 0) return d.id;
  }
  return FX7_DRIFT_KINDS[0].id;
}
const pickedToday = (life: LifeState, uid: string, day: number) => {
  const d = peek(life, uid)?.drift;
  return d && d.day === day ? d.got : [];
};
/** A drift's reward in words (the toast and the card). */
export function driftRewardText(r: DriftReward, name: (id: string) => string): string {
  const parts = Object.entries(r.items ?? {}).map(([id, n]) => `${name(id)} ${n}`);
  if (r.beom) parts.push(`${r.beom.toLocaleString('ko-KR')}범`);
  return parts.join(' · ');
}

// ---------------------------------------------------------------- actions
const nameOf = (actor: number) => ACTOR_NAMES[actor] ?? '친구';
const josaGa = (name: string) => {
  const code = name.charCodeAt(name.length - 1) - 0xac00;
  return name + (code >= 0 && code <= 11171 && code % 28 ? '이' : '가');
};
export function fishWatersAction(
  life: LifeState,
  ledger: LoungeLedger,
  member: { id: string; actor: number },
  a: FishWatersAction,
  now: number,
): { life: LifeState; ledger: LoungeLedger } {
  const uid = member.id,
    wallet = 'wallet-' + uid,
    day = kstDay(now);
  let next = ledger;
  switch (a.kind) {
    case 'isleSail': {
      if (!isleOpen(life, now)) fail(WATERS_REJECT.locked);
      if (toolTier(life, uid, 'rod') < ISLE_ROD) fail(WATERS_REJECT.rod);
      if (!isleSails(day)) fail(WATERS_REJECT.storm);
      const u = userOf(life, uid);
      if (isleAt(life, uid, now)) fail(WATERS_REJECT.aboard);
      if (sailedToday(u.isle, now)) fail(WATERS_REJECT.today);
      if (voyageAt(life, uid, now) || (life.voyage?.u?.[uid]?.trip && now < life.voyage.u[uid].trip!.dep)) fail(WATERS_REJECT.voyage);
      if ((next.accounts[wallet] ?? 0) < ISLE_FARE) fail(WATERS_REJECT.balance);
      next = spendBeom(next, wallet, ISLE_FARE, `life-isle-${uid}-${++life.seq}`, now, 'voyage');
      u.isle = { dep: now, fare: ISLE_FARE };
      addNews(life, now, `isle:${day}:${member.actor}`, 'fish', `${josaGa(nameOf(member.actor))} 여섯섬 항로 배를 타고 산호초 바다로 떠났어요`, [member.actor]);
      break;
    }
    case 'isleLeave': {
      const t = isleAt(life, uid, now);
      if (!t) fail(WATERS_REJECT.none);
      t!.left = now;
      break;
    }
    case 'driftPick': {
      if (!driftDay(day)) fail(WATERS_REJECT.noDrift);
      if (!isDriftPoint(a.point)) fail(WATERS_REJECT.point);
      const u = userOf(life, uid);
      if (!u.drift || u.drift.day !== day) u.drift = { day, got: [] };
      if (u.drift.got.includes(a.point!)) fail(WATERS_REJECT.picked);
      u.drift.got.push(a.point!);
      const kind = FX7_DRIFT_BY_ID[driftAt(day, a.point!, uid)];
      for (const [id, n] of Object.entries(kind.reward.items ?? {})) addInv(life, uid, id, n);
      if (kind.reward.beom) next = grantBeom(next, wallet, kind.reward.beom, `life-fish-drift-${uid}-${++life.seq}`, now, 'fish-drift');
      noteFlot(life, uid, kind.id, now);
      // The first pick of a drift day is news (friends see it within one poll).
      addNews(life, now, `drift:${day}`, 'fish', `폭풍이 지나간 항구 바닷가에 표류물이 밀려왔어요. ${josaGa(nameOf(member.actor))} 처음 주웠어요`, [member.actor]);
      break;
    }
    default:
      fail('요청을 처리할 수 없어요.');
  }
  return { life, ledger: next };
}

// ---------------------------------------------------------------- view
export type FishWatersView = {
  isle: {
    /** V7 research done. */
    open: boolean;
    rodOk: boolean;
    fare: number;
    storm: boolean;
    sailedToday: boolean;
    /** My trip while it is out. */
    trip: { dep: number; end: number; casts: number } | null;
  };
  /** Today's drift points and what is still lying there for me (only on a drift day). */
  drift: { on: boolean; points: { id: string; x: number; z: number; kind: string; got: boolean }[] };
  /** The mine floor I am on has a lake. */
  lake: boolean;
};
export function fishWatersView(life: LifeState, uid: string, now: number): FishWatersView {
  const day = kstDay(now),
    t = isleAt(life, uid, now),
    got = pickedToday(life, uid, day),
    on = driftDay(day);
  return {
    isle: {
      open: isleOpen(life, now),
      rodOk: toolTier(life, uid, 'rod') >= ISLE_ROD,
      fare: ISLE_FARE,
      storm: !isleSails(day),
      sailedToday: sailedToday(peek(life, uid)?.isle, now),
      trip: t ? { dep: t.dep, end: isleEnd(t), casts: t.n ?? 0 } : null,
    },
    drift: { on, points: on ? DRIFT_POINTS.map((p) => ({ ...p, kind: driftAt(day, p.id, uid), got: got.includes(p.id) })) : [] },
    lake: isCaveLakeFloor(mineFloorOf(life, uid)),
  };
}
/** Game hours a ferry trip lasts (the board's line). */
export const ISLE_GAME_HOURS = ISLE_MS / GAME_HOUR_MS;
