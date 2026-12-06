// 보여 주는 수집 (낚시 대확장 FX4, handover/design/design-fishing-expansion-2026-12.md §4):
//
//   C1 살아 있는 수족관 — fish from the bag go into my room's aquarium and swim
//      there. Slots come from the aquariums I own (작은 어항 3, 중간 수족관 6,
//      대형 수족관 12, plus FX2's 조합 bonus), at most AQUA_MAX. A fish in the
//      tank is out of the bag, so it can be neither sold nor given; it keeps its
//      quality, size and the day it was caught, and can be taken back out.
//   C2 어탁 — a village record or a legend gives an 어탁 (wall piece) with the
//      species, size, day and catcher; a 협동 대물 win gives the 대물 트로피.
//      One per species and kind: a later, bigger catch re-carves it (no new piece).
//
// Where it lives: the world (`life.aqua`, own key), not the profile save. The
// move bag → tank must be one server-judged step with the bag (also world
// state) — a client-written profile could duplicate or forge fish — and
// friends visiting my room read it from the same world view they already
// poll. The room layout (profile save, 64KB) only says where the aquariums
// stand; this module never writes it.
//
// Bag fish have no size of their own (ext.inv counts + quality marks), so the
// last FRESH_MAX catches are remembered here (fx4AfterCatch / fx4Granted, one
// line each in the fishing engine) and a fish put in takes the biggest recent
// catch of its species and quality. Older fish read as "크기 기록 없음" (est).
import type { LifeState } from './lounge-life.ts';
import { LifeError } from './lounge-life.ts';
import { FISH_BY_ID } from './lounge-items.ts';
import { fishQualitySplit } from './lounge-fish-quality.ts';
import { isActor } from './lounge-roster.ts';
import {
  AQUA_MAX,
  AQUA_SLOTS,
  FRESH_MAX,
  GYOTAKU,
  TAKU_MAX,
  TROPHY_BOSS,
  type AquaAction,
  type AquaQuality,
} from './lounge-fish-aqua-data.ts';

const COUNT_MAX = 99_999;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const TANK_ID = /^t-[a-z0-9]{1,24}$/;

export const AQUA_REJECT = {
  invalid: '요청을 확인한 뒤 다시 골라 주세요.',
  fish: '가방에 그 물고기가 없어요.',
  noTank: '수족관이 없어요. 나무결 가구점에서 어항이나 수족관을 들여 주세요.',
  full: '수족관이 가득 찼어요. 더 큰 수족관을 들이거나 한 마리를 꺼내 주세요.',
  gone: '수족관에서 그 물고기를 찾을 수 없어요.',
} as const;
const fail = (m: string): never => {
  throw new LifeError(m);
};

// ---------------------------------------------------------------- state
/** A fish in the tank: id, species, cm, quality, caught at, put in at; est = size unknown (older catch). */
export type AquaFish = { id: string; f: string; cm: number; q: AquaQuality; at: number; in: number; est?: true };
/** A recent catch (its size, for the tank). */
export type AquaFresh = { f: string; cm: number; q: AquaQuality; at: number };
/** 어탁 ('t') or 대물 트로피 ('b'): species, cm, day, catcher, why. */
export type Taku = { k: 't' | 'b'; f: string; cm: number; at: number; a: number; why: 'record' | 'legend' | 'boss' };
export type AquaUser = { a?: number; tank?: AquaFish[]; fresh?: AquaFresh[]; taku?: Taku[] };
export type AquaState = { u?: Record<string, AquaUser> };
export type AquaExt = { aqua?: AquaState };

const nat = (n: unknown): n is number => typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const obj = (v: unknown): Record<string, unknown> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {});
const isFish = (s: unknown): s is string => typeof s === 'string' && Object.hasOwn(FISH_BY_ID, s);
const isQ = (q: unknown): q is AquaQuality => q === 0 || q === 1 || q === 2;
const cmOk = (n: unknown): n is number => nat(n) && n <= 1_000;

function readTankFish(v: unknown): AquaFish | undefined {
  const t = obj(v);
  if (typeof t.id !== 'string' || !TANK_ID.test(t.id) || !isFish(t.f) || !cmOk(t.cm) || !isQ(t.q) || !nat(t.at) || !nat(t.in)) return;
  return { id: t.id, f: t.f, cm: t.cm, q: t.q, at: t.at, in: t.in, ...(t.est === true ? { est: true as const } : {}) };
}
function readFresh(v: unknown): AquaFresh | undefined {
  const t = obj(v);
  if (!isFish(t.f) || !cmOk(t.cm) || !isQ(t.q) || !nat(t.at)) return;
  return { f: t.f, cm: t.cm, q: t.q, at: t.at };
}
function readTaku(v: unknown): Taku | undefined {
  const t = obj(v);
  if ((t.k !== 't' && t.k !== 'b') || !isFish(t.f) || !cmOk(t.cm) || !nat(t.at) || !isActor(t.a)) return;
  const why = t.why === 'record' || t.why === 'legend' || t.why === 'boss' ? t.why : t.k === 'b' ? 'boss' : 'record';
  return { k: t.k, f: t.f, cm: t.cm, at: t.at, a: t.a, why };
}
function readUser(v: unknown): AquaUser | undefined {
  const x = obj(v),
    out: AquaUser = {};
  if (isActor(x.a)) out.a = x.a;
  if (Array.isArray(x.tank)) {
    const seen = new Set<string>();
    const tank = x.tank
      .slice(0, AQUA_MAX * 2)
      .map(readTankFish)
      .filter((t): t is AquaFish => !!t && !seen.has(t.id) && !!seen.add(t.id))
      .slice(0, AQUA_MAX);
    if (tank.length) out.tank = tank;
  }
  if (Array.isArray(x.fresh)) {
    const fresh = x.fresh.slice(-FRESH_MAX * 2).map(readFresh).filter((t): t is AquaFresh => !!t).slice(-FRESH_MAX);
    if (fresh.length) out.fresh = fresh;
  }
  if (Array.isArray(x.taku)) {
    const seen = new Set<string>();
    const taku = x.taku
      .slice(0, TAKU_MAX * 2)
      .map(readTaku)
      .filter((t): t is Taku => !!t && !seen.has(t.k + t.f) && !!seen.add(t.k + t.f))
      .slice(0, TAKU_MAX);
    if (taku.length) out.taku = taku;
  }
  return Object.keys(out).length ? out : undefined;
}
/** Bounded, old-save compatible (a world without `aqua` reads as empty). */
export function readAqua(value: unknown): AquaExt {
  const v = obj(value),
    u: Record<string, AquaUser> = {};
  for (const [uid, x] of Object.entries(obj(v.u)).slice(0, 32)) {
    const r = UUID.test(uid) ? readUser(x) : undefined;
    if (r) u[uid] = r;
  }
  return Object.keys(u).length ? { aqua: { u } } : {};
}
const stateOf = (life: LifeState) => ((life as LifeState & AquaExt).aqua ??= {});
const userOf = (life: LifeState, uid: string) => ((stateOf(life).u ??= {})[uid] ??= {});

// ---------------------------------------------------------------- slots
type GuildBonus = (life: LifeState, uid: string) => number;
/**
 * 조합 등급 보너스 칸 (FX2 builds `guildAquariumBonus(life, uid)`). Until FX2
 * registers it here the bonus is 0; a throwing or odd value also reads as 0.
 */
let guildBonus: GuildBonus = () => 0;
export function registerGuildAquariumBonus(fn: GuildBonus) {
  guildBonus = fn;
}
export function aquaGuildBonus(life: LifeState, uid: string): number {
  try {
    const n = guildBonus(life, uid);
    return nat(n) ? Math.min(AQUA_MAX, n) : 0;
  } catch {
    return 0;
  }
}
/** Owned aquariums by ref (the furniture counts the room is also checked against). */
export function aquaOwned(life: LifeState, uid: string): Record<string, number> {
  const furn = life.ext?.[uid]?.furn ?? {};
  return Object.fromEntries(Object.keys(AQUA_SLOTS).map((ref) => [ref, Math.min(COUNT_MAX, furn[ref] ?? 0)]));
}
/** Fish slots: every owned aquarium's slots, plus FX2's guild bonus once I have any tank, at most AQUA_MAX. */
export function aquaCap(life: LifeState, uid: string): number {
  const owned = aquaOwned(life, uid);
  const base = Object.entries(owned).reduce((s, [ref, n]) => s + AQUA_SLOTS[ref] * n, 0);
  return base > 0 ? Math.min(AQUA_MAX, base + aquaGuildBonus(life, uid)) : 0;
}

// ---------------------------------------------------------------- bag (quality marks)
type AnglerQ = { angling?: { u?: Record<string, { fq?: Record<string, [number, number]> }> } };
/** Writes the bag's silver/gold marks of a fish after a change (mark = the new [silver, gold]). */
function setMarks(life: LifeState, uid: string, id: string, silver: number, gold: number) {
  const ang = ((life as LifeState & AnglerQ).angling ??= {}),
    u = ((ang.u ??= {})[uid] ??= {});
  const fq = (u.fq ??= {});
  if (silver > 0 || gold > 0) fq[id] = [Math.min(COUNT_MAX, silver), Math.min(COUNT_MAX, gold)];
  else delete fq[id];
  if (!Object.keys(fq).length) delete u.fq;
}
function bagAdd(life: LifeState, uid: string, id: string, n: number) {
  const x = ((life.ext ??= {})[uid] ??= {}),
    inv = (x.inv ??= {});
  const next = Math.max(0, Math.min(COUNT_MAX, (inv[id] ?? 0) + n));
  if (next > 0) inv[id] = next;
  else delete inv[id];
  if (!Object.keys(inv).length) delete x.inv;
}
/** Takes one fish of quality q out of the bag (false: none of that tier). */
function bagTake(life: LifeState, uid: string, id: string, q: AquaQuality): boolean {
  const [normal, silver, gold] = fishQualitySplit(life as never, uid, id);
  if ([normal, silver, gold][q] < 1) return false;
  setMarks(life, uid, id, silver - (q === 1 ? 1 : 0), gold - (q === 2 ? 1 : 0));
  bagAdd(life, uid, id, -1);
  return true;
}
/** Gives one fish of quality q back to the bag. */
function bagGive(life: LifeState, uid: string, id: string, q: AquaQuality) {
  const [, silver, gold] = fishQualitySplit(life as never, uid, id);
  bagAdd(life, uid, id, 1);
  setMarks(life, uid, id, silver + (q === 1 ? 1 : 0), gold + (q === 2 ? 1 : 0));
}

// ---------------------------------------------------------------- hooks (fishing engine)
const toQ = (q: number): AquaQuality => (q >= 2 ? 2 : q >= 1 ? 1 : 0);
function noteFresh(life: LifeState, uid: string, f: string, cm: number, q: number, now: number) {
  const u = userOf(life, uid);
  u.fresh = [...(u.fresh ?? []), { f, cm: Math.min(1_000, Math.max(0, Math.round(cm))), q: toQ(q), at: now }].slice(-FRESH_MAX);
}
/**
 * Writes an 어탁 / 트로피 for (kind, species). New: one more piece of furniture
 * (unsold, so it is never taken for debts). Known and bigger: re-carved in place.
 * Returns 'new' | 'bigger' | null.
 */
function carve(life: LifeState, uid: string, k: Taku['k'], f: string, cm: number, a: number, why: Taku['why'], now: number) {
  const u = userOf(life, uid),
    list = (u.taku ??= []),
    prev = list.find((t) => t.k === k && t.f === f);
  if (prev) {
    if (cm <= prev.cm) return null;
    Object.assign(prev, { cm, at: now, a, why });
    return 'bigger';
  }
  if (list.length >= TAKU_MAX) return null;
  list.push({ k, f, cm, at: now, a, why });
  const x = ((life.ext ??= {})[uid] ??= {}),
    furn = (x.furn ??= {}),
    ref = k === 't' ? GYOTAKU : TROPHY_BOSS;
  furn[ref] = Math.min(COUNT_MAX, (furn[ref] ?? 0) + 1);
  return 'new';
}
/** After an ordinary landed catch: remember its size; a village record or a legend carves an 어탁. */
export function fx4AfterCatch(life: LifeState, uid: string, actor: number, f: string, cm: number, q: number, record: boolean, legend: boolean, now: number) {
  if (!UUID.test(uid) || !isFish(f)) return;
  const u = userOf(life, uid);
  if (isActor(actor)) u.a = actor;
  noteFresh(life, uid, f, cm, q, now);
  if ((record || legend) && isActor(actor)) carve(life, uid, 't', f, cm, actor, record ? 'record' : 'legend', now);
}
/** A fish handed over without a fight (FX3 협동 대물 win): its size, and the 대물 트로피 for a boss. */
export function fx4Granted(life: LifeState, uid: string, f: string, cm: number, q: number, boss: boolean, now: number) {
  if (!UUID.test(uid) || !isFish(f)) return;
  noteFresh(life, uid, f, cm, q, now);
  if (!boss) return;
  const a = aquaActorOf(life, uid);
  if (isActor(a)) carve(life, uid, 'b', f, cm, a, 'boss', now);
}
/** My actor: written on my catches; a boss win before any catch reads it from FX3's round. */
function aquaActorOf(life: LifeState, uid: string): number {
  const mine = (life as LifeState & AquaExt).aqua?.u?.[uid]?.a;
  if (isActor(mine)) return mine;
  const rounds = (life as LifeState & { fishx?: { boss?: { hits?: Record<string, { a?: number }> }[] } }).fishx?.boss ?? [];
  for (const r of rounds) {
    const a = r.hits?.[uid]?.a;
    if (isActor(a)) return a;
  }
  return -1;
}

// ---------------------------------------------------------------- actions
export function aquaAction(life: LifeState, member: { id: string; actor: number }, a: AquaAction, now: number): LifeState {
  const uid = member.id;
  const u = userOf(life, uid);
  if (isActor(member.actor)) u.a = member.actor;
  switch (a.kind) {
    case 'aquaPut': {
      if (!isFish(a.fish)) fail(AQUA_REJECT.fish);
      const q: AquaQuality = a.q === undefined ? 0 : isQ(a.q) ? a.q : fail(AQUA_REJECT.invalid);
      const cap = aquaCap(life, uid);
      if (cap < 1) fail(AQUA_REJECT.noTank);
      if ((u.tank?.length ?? 0) >= cap) fail(AQUA_REJECT.full);
      // How many of that tier I hold bounds which recent catches can still be in the bag (newest first).
      const have = fishQualitySplit(life as never, uid, a.fish)[q];
      if (!bagTake(life, uid, a.fish, q)) fail(AQUA_REJECT.fish);
      const fresh = u.fresh ?? [];
      const mine = fresh
        .map((x, i) => ({ x, i }))
        .filter(({ x }) => x.f === a.fish && x.q === q)
        .reverse()
        .slice(0, have);
      const best = mine.sort((p, r) => r.x.cm - p.x.cm || r.x.at - p.x.at)[0];
      if (best) {
        fresh.splice(best.i, 1);
        if (fresh.length) u.fresh = fresh;
        else delete u.fresh;
      }
      const id = `t-${(++life.seq).toString(36)}`;
      const fish: AquaFish = best
        ? { id, f: a.fish, cm: best.x.cm, q, at: best.x.at, in: now }
        : { id, f: a.fish, cm: 0, q, at: now, in: now, est: true };
      u.tank = [...(u.tank ?? []), fish];
      break;
    }
    case 'aquaTake': {
      const i = typeof a.id === 'string' ? (u.tank ?? []).findIndex((t) => t.id === a.id) : -1;
      if (i < 0) fail(AQUA_REJECT.gone);
      const [t] = u.tank!.splice(i, 1);
      if (!u.tank!.length) delete u.tank;
      bagGive(life, uid, t.f, t.q);
      // Its size comes back with it (put it in again: same size).
      if (!t.est) u.fresh = [...(u.fresh ?? []), { f: t.f, cm: t.cm, q: t.q, at: t.at }].slice(-FRESH_MAX);
      break;
    }
    default:
      fail(AQUA_REJECT.invalid);
  }
  return life;
}

// ---------------------------------------------------------------- view
export type AquaFishView = { id: string; fish: string; cm: number; q: AquaQuality; at: number; est?: true };
export type TakuView = { kind: 'gyotaku' | 'boss'; fish: string; cm: number; at: number; actor: number; why: Taku['why'] };
export type AquaRoomView = { tank: AquaFishView[]; taku: TakuView[] };
export type AquaBagRow = { fish: string; q: AquaQuality; n: number; cm: number | null };
export type AquaView = {
  cap: number;
  owned: Record<string, number>;
  guild: number;
  me: AquaRoomView;
  /** Fish in my bag that may go in (by quality tier), with the size they would bring. */
  bag: AquaBagRow[];
  /** Every friend's tank and keepsakes by actor (visits are read-only). */
  rooms: Record<string, AquaRoomView>;
};
const fishView = (t: AquaFish): AquaFishView => ({ id: t.id, fish: t.f, cm: t.cm, q: t.q, at: t.at, ...(t.est ? { est: true as const } : {}) });
const takuView = (t: Taku): TakuView => ({ kind: t.k === 'b' ? 'boss' : 'gyotaku', fish: t.f, cm: t.cm, at: t.at, actor: t.a, why: t.why });
const roomView = (u: AquaUser | undefined): AquaRoomView => ({ tank: (u?.tank ?? []).map(fishView), taku: (u?.taku ?? []).map(takuView) });
export function aquaView(life: LifeState, uid: string): AquaView {
  const st = (life as LifeState & AquaExt).aqua ?? {};
  const me = st.u?.[uid];
  const bag: AquaBagRow[] = [];
  for (const [id, n] of Object.entries(life.ext?.[uid]?.inv ?? {})) {
    if (!isFish(id) || !nat(n) || n < 1) continue;
    const split = fishQualitySplit(life as never, uid, id);
    for (const q of [2, 1, 0] as const) {
      if (split[q] < 1) continue;
      const recent = (me?.fresh ?? []).filter((x) => x.f === id && x.q === q).slice(-split[q]);
      bag.push({ fish: id, q, n: split[q], cm: recent.length ? Math.max(...recent.map((x) => x.cm)) : null });
    }
  }
  const rooms: Record<string, AquaRoomView> = {};
  for (const x of Object.values(st.u ?? {})) if (isActor(x.a) && (x.tank?.length || x.taku?.length)) rooms[String(x.a)] = roomView(x);
  return { cap: aquaCap(life, uid), owned: aquaOwned(life, uid), guild: aquaGuildBonus(life, uid), me: roomView(me), bag, rooms };
}
