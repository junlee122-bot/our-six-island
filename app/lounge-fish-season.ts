// 겨울 낚시와 축제 상태 (낚시 대확장 FX5, design-fishing-expansion-2026-12.md §3 B2 · §5 D1·D5).
// One life key, `fishSeason`, for what FX5 stores:
//   - ice:  today's open ice holes (shared; cut with the 얼음 끌, closed by the next KST day);
//   - fest: the running/last fishing festival's scores (lounge-fish-festival.ts);
//   - hist: the last few festival results;
//   - u:    titles and 낚싯대 꾸미기 friends won.
// The fishing engine calls in with one line each: seasonCastCheck (frozen
// water, open hole), seasonCastMods (어군 거품, festival boost) and
// noteSeasonCatch (festival score). lounge-life calls settleFishSeason before
// every action, so a festival that ended hands out its prizes and leaves its
// album page on the first action anyone takes afterwards.
import { ACTOR_NAMES } from './lounge-calendar.ts';
import { kstDay, type LoungeLedger } from './lounge-economy.ts';
import { isActor, isActorKey } from './lounge-roster.ts';
import type { FishDef, Spot } from './lounge-items.ts';
import { festCatchOk, festGrill, festStock, grillView, readGrill, type GrillView } from './lounge-fish-fest-plus.ts';
import { LifeError, type LifeState } from './lounge-life.ts';
import { addMemory, addNews, bump, invCount } from './lounge-life-plus.ts';
import { ICE_CHISEL } from './lounge-fish-data-ice.ts';
import { ICE_HOLES, frozenSpot, iceFrozen, isIceHole, ICE_HOLE_BY_ID } from './lounge-fish-ice.ts';
import {
  FEST_SCORE_MAX,
  FISH_FEST_BY_KIND,
  RESULT_SHOW_MS,
  festAmount,
  fishFestAt,
  fishFestNoticed,
  fishFestPrizes,
  fishFestScore,
  nextFishFest,
  type FishFestKind,
  type FishFestSlot,
} from './lounge-fish-festival.ts';
import { BUBBLE_BITE, BUBBLE_RARE, inBubble } from './lounge-fish-events.ts';

export const FISH_SEASON_ACTION_KINDS = ['iceDrill', 'festGrill'] as const;
/**
 * 얼음 끌로 구멍 뚫기. `hole` is the hole I stand by: the cloud engine sets it
 * from where the server last saw me (lounge-fish-ice nearestIceHole), so a
 * client value is never trusted.
 */
export type FishSeasonAction = { kind: 'iceDrill'; hole?: string } | { kind: 'festGrill' };
export const isFishSeasonAction = (a: unknown): a is FishSeasonAction =>
  !!a && typeof a === 'object' && (FISH_SEASON_ACTION_KINDS as readonly string[]).includes((a as { kind?: unknown }).kind as string);

export const SEASON_REJECT = {
  notFrozen: '호수와 연못은 겨울에만 얼어요.',
  hole: '얼음 구멍 자리 가까이 가서 해 주세요.',
  chisel: '얼음 끌이 있어야 구멍을 뚫을 수 있어요. 마을 대장간에서 팔아요.',
  open: '이미 뚫린 구멍이에요. 바로 낚시할 수 있어요.',
  frozen: '물이 꽁꽁 얼었어요. 얼음 구멍에서 낚아 주세요.',
  closed: '얼음 구멍을 먼저 뚫어야 해요. 얼음 끌로 뚫을 수 있어요.',
} as const;
const fail = (message: string): never => {
  throw new LifeError(message);
};

// ---------------------------------------------------------------- state
export type IceState = { day: number; holes: Record<string, number> };
export type FestEntry = { n: number; at: number };
export type FestState = { id: string; kind: FishFestKind; start: number; end: number; e: Record<string, FestEntry>; done?: true; /** FX9 함께 굽기: actor → when. */ g?: Record<string, number> };
export type FestResult = { id: string; kind: FishFestKind; end: number; ranks: { actor: number; n: number }[] };
export type FishAward = { t?: string[]; d?: string[] };
export type FishSeasonState = { ice?: IceState; fest?: FestState; hist?: FestResult[]; u?: Record<string, FishAward> };
export type FishSeasonExt = { fishSeason?: FishSeasonState };

export const FEST_HISTORY = 4;
const AWARD_MAX = 32;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const ID = /^[a-z0-9-]{1,32}$/;
const nat = (n: unknown): n is number => typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const obj = (v: unknown): Record<string, unknown> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {});
const isKind = (k: unknown): k is FishFestKind => typeof k === 'string' && Object.hasOwn(FISH_FEST_BY_KIND, k);
const words = (v: unknown, max: number) =>
  Array.isArray(v) ? [...new Set(v.filter((s): s is string => typeof s === 'string' && s.length > 0 && s.length <= 24))].slice(0, max) : [];

function readEntries(v: unknown): Record<string, FestEntry> {
  const e: Record<string, FestEntry> = {};
  for (const [a, x] of Object.entries(obj(v))) {
    const r = obj(x);
    if (isActorKey(a) && nat(r.n) && r.n > 0 && nat(r.at)) e[a] = { n: Math.min(FEST_SCORE_MAX, r.n), at: r.at };
  }
  return e;
}
/** Reads `life.fishSeason` from storage (old saves: nothing; caps everywhere). */
export function readFishSeason(value: unknown): FishSeasonExt {
  const v = obj(value);
  if (!Object.keys(v).length) return {};
  const out: FishSeasonState = {};
  const ice = obj(v.ice);
  if (nat(ice.day)) {
    const holes: Record<string, number> = {};
    for (const [h, a] of Object.entries(obj(ice.holes))) if (isIceHole(h) && isActor(a)) holes[h] = a;
    if (Object.keys(holes).length) out.ice = { day: ice.day, holes };
  }
  const f = obj(v.fest);
  if (typeof f.id === 'string' && ID.test(f.id) && isKind(f.kind) && nat(f.start) && nat(f.end) && f.end > f.start)
    out.fest = { id: f.id, kind: f.kind, start: f.start, end: f.end, e: readEntries(f.e), ...(f.done === true ? { done: true as const } : {}), ...readGrill(f.g) };
  if (Array.isArray(v.hist)) {
    const hist = v.hist
      .slice(-FEST_HISTORY)
      .map(obj)
      .filter((h) => typeof h.id === 'string' && ID.test(h.id) && isKind(h.kind) && nat(h.end))
      .map((h) => ({
        id: h.id as string,
        kind: h.kind as FishFestKind,
        end: h.end as number,
        ranks: (Array.isArray(h.ranks) ? h.ranks : [])
          .slice(0, 8)
          .map(obj)
          .filter((r) => isActor(r.actor) && nat(r.n))
          .map((r) => ({ actor: r.actor as number, n: Math.min(FEST_SCORE_MAX, r.n as number) })),
      }));
    if (hist.length) out.hist = hist;
  }
  const u: Record<string, FishAward> = {};
  for (const [uid, x] of Object.entries(obj(v.u)).slice(0, 32)) {
    if (!UUID.test(uid) || Object.keys(u).length >= 16) continue;
    const r = obj(x),
      t = words(r.t, AWARD_MAX),
      d = words(r.d, AWARD_MAX);
    if (t.length || d.length) u[uid] = { ...(t.length ? { t } : {}), ...(d.length ? { d } : {}) };
  }
  if (Object.keys(u).length) out.u = u;
  return Object.keys(out).length ? { fishSeason: out } : {};
}

// ---------------------------------------------------------------- helpers
const nameOf = (actor: number) => ACTOR_NAMES[actor] ?? '친구';
const josaGa = (name: string) => {
  const code = name.charCodeAt(name.length - 1) - 0xac00;
  return name + (code >= 0 && code <= 11171 && code % 28 ? '이' : '가');
};
const uidOf = (life: LifeState, actor: number) => Object.keys(life.actors ?? {}).find((id) => life.actors[id] === actor);
/** Today's open holes (an older day's holes have frozen over). */
export function openHoles(life: Pick<LifeState, 'fishSeason'>, now: number): Record<string, number> {
  const ice = life.fishSeason?.ice;
  return ice && ice.day === kstDay(now) && iceFrozen(ice.day) ? ice.holes : {};
}
/** Ranks of a festival's entries: score, then who got there first. */
export const festRanks = (e: Readonly<Record<string, FestEntry>>) =>
  Object.entries(e)
    .map(([a, x]) => ({ actor: Number(a), n: x.n, at: x.at }))
    .filter((r) => r.n > 0)
    .sort((p, q) => q.n - p.n || p.at - q.at || p.actor - q.actor);

function award(life: LifeState, uid: string, title?: string, deco?: string) {
  if (!title && !deco) return;
  const s = (life.fishSeason ??= {}),
    a = ((s.u ??= {})[uid] ??= {});
  if (title && !(a.t ??= []).includes(title) && a.t.length < AWARD_MAX) a.t.push(title);
  if (deco && !(a.d ??= []).includes(deco) && a.d.length < AWARD_MAX) a.d.push(deco);
  if (!a.t?.length) delete a.t;
  if (!a.d?.length) delete a.d;
}

/**
 * Closes a festival that has ended: prizes (furniture, titles, 꾸미기; never
 * 범) to everyone who scored, one shared 추억 앨범 page and a news line.
 * Idempotent (marks it done). Returns whether it settled something.
 */
export function settleFishSeason(life: LifeState, now: number): boolean {
  const fest = life.fishSeason?.fest;
  if (!fest || fest.done || now < fest.end) return false;
  const def = FISH_FEST_BY_KIND[fest.kind],
    ranks = festRanks(fest.e);
  ranks.forEach((r, i) => {
    const uid = uidOf(life, r.actor);
    if (!uid) return;
    for (const p of fishFestPrizes(def, i)) {
      if (p.furniture) {
        const x = ((life.ext ??= {})[uid] ??= {}),
          furn = (x.furn ??= {});
        furn[p.furniture] = Math.min(99_999, (furn[p.furniture] ?? 0) + 1);
        bump(life, uid, 'furniture', 1);
      }
      award(life, uid, p.title, p.deco);
    }
  });
  if (ranks.length) {
    const top = ranks[0],
      total = ranks.reduce((s, r) => s + r.n, 0),
      text = `${def.name}: ${ranks.length}명이 ${def.total.replace('{n}', String(total))}. 1위 ${nameOf(top.actor)} ${top.n}${def.unit}`;
    addMemory(life, now, 'festival', ranks.map((r) => r.actor), text);
    addNews(life, now, `fishfest:${fest.id}:end`, 'festival', `${def.name}가 끝났어요! ${josaGa(nameOf(top.actor))} ${festAmount(def, top.n)} 1등이에요`, ranks.slice(0, 3).map((r) => r.actor));
  }
  const s = life.fishSeason!;
  s.hist = [...(s.hist ?? []).filter((h) => h.id !== fest.id), { id: fest.id, kind: fest.kind, end: fest.end, ranks: ranks.slice(0, 8).map(({ actor, n }) => ({ actor, n })) }].slice(-FEST_HISTORY);
  fest.done = true;
  return true;
}

// ---------------------------------------------------------------- fishing engine hooks
/**
 * Cast check (the engine's spotCheck): frozen 연못·호수 take no open-water
 * cast; the ice-hole spot needs the ice and an open hole where I stand.
 * `hole` comes from the cloud engine (my position); without one, any open
 * hole will do (local tests).
 */
export function seasonCastCheck(life: LifeState, spot: Spot, hole: unknown, now: number) {
  const day = kstDay(now);
  if (frozenSpot(spot, day)) fail(SEASON_REJECT.frozen);
  if (spot !== 'ice') return;
  if (!iceFrozen(day)) fail(SEASON_REJECT.notFrozen);
  const open = openHoles(life, now);
  if (hole !== undefined ? !isIceHole(hole) || open[hole] === undefined : !Object.keys(open).length) fail(SEASON_REJECT.closed);
}
/** Cast modifiers: 어군 거품 (sooner bite, rarer fish) and a running festival's boost on its fish. */
export function seasonCastMods(spot: Spot, now: number): { rare: number; bite: number; weight: (fish: string) => number; stock: readonly FishDef[] } {
  const bubble = inBubble(spot, now),
    slot = fishFestAt(now),
    def = slot ? FISH_FEST_BY_KIND[slot.kind] : null,
    boosted = def && def.spots.includes(spot) ? def : null;
  return {
    rare: bubble ? BUBBLE_RARE : 1,
    bite: bubble ? BUBBLE_BITE : 1,
    weight: (fish) => (boosted && boosted.fish.includes(fish) ? boosted.boost : 1),
    stock: festStock(spot, now),
  };
}
/**
 * A landed fish (engine anglerLand): scores at a running festival. Opens the
 * festival's record on its first catch (settling the one before).
 */
export function noteSeasonCatch(life: LifeState, actor: number, fish: string, spot: Spot, cm: number, cupPoints: number, now: number) {
  const slot = fishFestAt(now);
  if (!slot) return;
  const def = FISH_FEST_BY_KIND[slot.kind],
    score = festCatchOk(def, fish, now) ? fishFestScore(def, fish, spot, cm, cupPoints) : 0;
  if (!score) return;
  const s = (life.fishSeason ??= {});
  if (s.fest?.id !== slot.id) {
    if (s.fest) settleFishSeason(life, Math.max(now, s.fest.end));
    s.fest = { id: slot.id, kind: slot.kind, start: slot.start, end: slot.end, e: {} };
  }
  const fest = s.fest!,
    key = String(actor),
    before = festRanks(fest.e)[0];
  const prev = fest.e[key];
  fest.e[key] = { n: Math.min(FEST_SCORE_MAX, (prev?.n ?? 0) + score), at: now };
  const lead = festRanks(fest.e)[0];
  // The 8 s news feed tells everyone when the lead changes hands (once per friend per festival).
  if (lead.actor === actor && before?.actor !== actor)
    addNews(life, now, `fishfest:${fest.id}:lead:${actor}`, 'festival', `${def.name} ${josaGa(nameOf(actor))} ${festAmount(def, lead.n)} 1등에 올랐어요!`, [actor]);
}

// ---------------------------------------------------------------- actions
export function fishSeasonAction(
  life: LifeState,
  ledger: LoungeLedger,
  member: { id: string; actor: number },
  a: FishSeasonAction,
  now: number,
): { life: LifeState; ledger: LoungeLedger } {
  switch (a.kind) {
    case 'festGrill':
      festGrill(life, member, now);
      break;
    case 'iceDrill': {
      const day = kstDay(now);
      if (!iceFrozen(day)) fail(SEASON_REJECT.notFrozen);
      if (!isIceHole(a.hole)) fail(SEASON_REJECT.hole);
      if (invCount(life, member.id, ICE_CHISEL) < 1) fail(SEASON_REJECT.chisel);
      const s = (life.fishSeason ??= {});
      if (!s.ice || s.ice.day !== day) s.ice = { day, holes: {} };
      if (s.ice.holes[a.hole!] !== undefined) fail(SEASON_REJECT.open);
      s.ice.holes[a.hole!] = member.actor;
      // The first hole of the day is news (friends see it within one poll).
      if (Object.keys(s.ice.holes).length === 1)
        addNews(life, now, `ice:${day}`, 'fish', `${josaGa(nameOf(member.actor))} 언 ${ICE_HOLE_BY_ID[a.hole!].water === 'lake' ? '호수' : '연못'}에 얼음 구멍을 뚫었어요`, [member.actor]);
      break;
    }
    default:
      fail('요청을 처리할 수 없어요.');
  }
  return { life, ledger };
}

// ---------------------------------------------------------------- view
export type FishFestView = {
  kind: FishFestKind;
  id: string;
  start: number;
  end: number;
  phase: 'soon' | 'live' | 'done';
  ranks: { actor: number; n: number }[];
  /** FX9: the 전어 축제's 함께 굽기 while the fire burns. */
  grill?: GrillView;
};
export type FishSeasonView = {
  ice: { frozen: boolean; holes: { id: string; by?: number }[]; chisel: boolean };
  /** The festival to announce or show (coming within NOTICE_DAYS, running, or ended within a day). */
  fest: FishFestView | null;
  /** My titles and 낚싯대 꾸미기. */
  titles: string[];
  decos: string[];
};
const grillOf = (life: LifeState, uid: string, now: number) => {
  const g = grillView(life, uid, now);
  return g ? { grill: g } : {};
};
export function fishSeasonView(life: LifeState, uid: string, now: number): FishSeasonView {
  const day = kstDay(now),
    open = openHoles(life, now),
    s = life.fishSeason,
    award = s?.u?.[uid];
  let fest: FishFestView | null = null;
  const stored = s?.fest;
  const slot: FishFestSlot | null = nextFishFest(now);
  if (stored && now >= stored.end && now < stored.end + RESULT_SHOW_MS)
    fest = { kind: stored.kind, id: stored.id, start: stored.start, end: stored.end, phase: 'done', ranks: festRanks(stored.e).map(({ actor, n }) => ({ actor, n })), ...grillOf(life, uid, now) };
  else if (slot && fishFestNoticed(slot, now)) {
    const live = now >= slot.start;
    fest = {
      kind: slot.kind,
      id: slot.id,
      start: slot.start,
      end: slot.end,
      phase: live ? 'live' : 'soon',
      ranks: live && stored?.id === slot.id ? festRanks(stored.e).map(({ actor, n }) => ({ actor, n })) : [],
    };
  }
  return {
    ice: { frozen: iceFrozen(day), holes: ICE_HOLES.map((h) => ({ id: h.id, ...(open[h.id] !== undefined ? { by: open[h.id] } : {}) })), chisel: invCount(life, uid, ICE_CHISEL) > 0 },
    fest,
    titles: award?.t ?? [],
    decos: award?.d ?? [],
  };
}
