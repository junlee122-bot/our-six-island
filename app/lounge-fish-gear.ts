// 장비 깊이 (낚시 대확장 FX8, handover/design/design-fishing-expansion-2026-12.md
// §6). Server-authoritative rules for:
//   - 루어 칸: one lure beside the bait, never used up by a cast, worn out
//     after LURE_USES casts. 스피너 eases darting fish (the hook stores the
//     easier setup, so the replay agrees), 에기/웜/지그 weight the bite.
//   - 표적 미끼: made from one fish of a species (or one 어란 for a species in
//     my 수첩); armed, it rides the next casts that carry no other bait and
//     makes that species bite ×3. Legends, 대물 and 사건 어종 are left out.
//   - 대장간 찌: the three old floats plus 고요 찌 (FightSetup.calm) and 쌍둥이
//     찌 (TWIN_PCT % one more of the landed fish), gated by 조합 장비 단계.
//   - 낚싯대 꾸미기: picks one of the decos my 조합 등급, 수첩 계절 완성, 낚시
//     축제 and 업적 gave; looks only.
// Hooks for the fishing engine: fx8Cast (anglerCast), fx8Hook (anglerHook),
// fx8Land (anglerLand). Cycle-safe like lounge-fish-guild.ts: the life
// modules' bindings are only used inside functions.
import type { LifeState } from './lounge-life.ts';
import { LifeError } from './lounge-life.ts';
import { hash32 } from './lounge-calendar.ts';
import { spendBeom, type LoungeLedger } from './lounge-economy.ts';
import { FISH_BY_ID, type FishDef, type Spot } from './lounge-items.ts';
import { addInv, invCount } from './lounge-life-plus.ts';
import { guildDecos, guildGearTier } from './lounge-fish-guild.ts';
import { GUILD_DECO_NAME } from './lounge-fish-guild-data.ts';
import { ROD_DECO_NAME } from './lounge-fish-festival.ts';
import { fishShopFor, isShopId, type ShopId } from './lounge-shops.ts';
import { BOSS_FISH } from './lounge-fish-boss-data.ts';
import { EVENT_FISH } from './lounge-fish-data-event.ts';
import { POT_FISH } from './lounge-fish-data.ts';
import type { FightSetup } from './lounge-fish-minigame.ts';
import {
  ACH_DECO,
  ACH_DECO_NAME,
  CALM_CUT,
  EGI_FISH,
  EGI_WEIGHT,
  GEAR_RECIPES,
  GEAR_RECIPE_BY_ID,
  JIG_CM,
  JIG_WEIGHT,
  LURES,
  LURE_BUY_MAX,
  LURE_DEFS,
  LURE_USES,
  ROD_DECO_LOOK,
  SPINNER_BAR,
  SPINNER_LOSS,
  TACKLE_CALM,
  TACKLE_TWIN,
  TARGET_KINDS,
  TARGET_MAX,
  TARGET_PER_FISH,
  TARGET_PER_ROE,
  TARGET_ROE,
  TARGET_WEIGHT,
  TWIN_PCT,
  WORM_FISH,
  WORM_WEIGHT,
  isLure,
  type FishGearAction,
  type GearNeed,
  type LureId,
} from './lounge-fish-gear-data.ts';

// ---------------------------------------------------------------- state
export type GearUser = {
  /** The lure in the lure slot and its casts left. */
  l?: { id: LureId; uses: number };
  /** 표적 미끼 per species. */
  t?: Record<string, number>;
  /** The species whose 표적 미끼 rides the next bait-less casts. */
  arm?: string;
  /** The 낚싯대 꾸미기 shown. */
  deco?: string;
  /** The last cast's token and the lure on it (스피너 reads it at the hook). */
  c?: { t: string; l?: LureId };
  /** The hooked fight's token when a 쌍둥이 찌 was on (read at landing). */
  h?: string;
  /** When a 쌍둥이 찌 last gave a second fish (the result card). */
  tw?: number;
};
export type FishGearState = { u?: Record<string, GearUser> };
export type FishGearExt = { fishGear?: FishGearState };

export const GEAR_REJECT = {
  invalid: '요청을 확인해 주세요.',
  lure: '그 루어가 가방에 없어요.',
  lureShop: '루어는 낚시 가게에서 사요.',
  lureTier: '낚시조합 등급이 더 높아야 살 수 있어요.',
  balance: '범이 부족해요.',
  fish: '표적 미끼로 만들 수 없는 물고기예요.',
  noFish: '그 물고기가 가방에 없어요.',
  noRoe: '어란이 없어요.',
  roeBook: '어란으로는 수첩에 있는 물고기의 미끼만 만들 수 있어요.',
  targetFull: '표적 미끼를 더 담을 자리가 없어요.',
  noTarget: '그 물고기의 표적 미끼가 없어요.',
  recipe: '만들 수 없는 찌예요.',
  forge: '찌는 대장간에서 만들어요.',
  forgeShut: '대장간이 다시 열리면 찌를 만들 수 있어요.',
  tier: '낚시조합 등급이 더 높아야 만들 수 있어요.',
  stuff: '재료가 모자라요.',
  deco: '아직 받지 못한 꾸미기예요.',
} as const;
const fail = (m: string): never => {
  throw new LifeError(m);
};

const obj = (v: unknown): Record<string, unknown> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {});
const nat = (n: unknown): n is number => typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const TOKEN = /^[0-9a-z]{1,32}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const NO_TARGET = new Set<string>([...BOSS_FISH.map((f) => f.id), ...EVENT_FISH.map((f) => f.id), ...POT_FISH.map((f) => f.id)]);
/** Whether a species can have a 표적 미끼 (rod fish, not legend, 대물 or 사건 어종). */
export const canTarget = (id: unknown): id is string => {
  if (typeof id !== 'string' || !Object.hasOwn(FISH_BY_ID, id) || NO_TARGET.has(id)) return false;
  const f = FISH_BY_ID[id];
  return f.weight > 1 && f.spots.length > 0;
};
const knownDeco = (d: unknown): d is string => typeof d === 'string' && Object.hasOwn(ROD_DECO_LOOK, d);
export const rodDecoName = (d: string) => GUILD_DECO_NAME[d] ?? ROD_DECO_NAME[d] ?? ACH_DECO_NAME[d] ?? d;

/** Old saves (no fishGear) and anything malformed read as empty. */
export function readFishGear(value: unknown): FishGearExt {
  const v = obj(value),
    users = obj(v.u),
    u: Record<string, GearUser> = {};
  for (const [id, raw] of Object.entries(users)) {
    if (!UUID.test(id)) continue;
    const r = obj(raw),
      g: GearUser = {};
    const l = obj(r.l);
    if (isLure(l.id) && nat(l.uses) && l.uses >= 1) g.l = { id: l.id, uses: Math.min(LURE_USES, l.uses) };
    const t: Record<string, number> = {};
    for (const [f, n] of Object.entries(obj(r.t)).slice(0, TARGET_KINDS)) if (canTarget(f) && nat(n) && n > 0) t[f] = Math.min(TARGET_MAX, n);
    if (Object.keys(t).length) g.t = t;
    if (canTarget(r.arm)) g.arm = r.arm;
    if (knownDeco(r.deco)) g.deco = r.deco;
    const c = obj(r.c);
    if (typeof c.t === 'string' && TOKEN.test(c.t)) g.c = { t: c.t, ...(isLure(c.l) ? { l: c.l } : {}) };
    if (typeof r.h === 'string' && TOKEN.test(r.h)) g.h = r.h;
    if (nat(r.tw)) g.tw = r.tw;
    if (Object.keys(g).length) u[id] = g;
  }
  return Object.keys(u).length ? { fishGear: { u } } : {};
}

type GearLife = LifeState & FishGearExt;
const peek = (life: LifeState, uid: string): GearUser | undefined => (life as GearLife).fishGear?.u?.[uid];
const userOf = (life: LifeState, uid: string): GearUser => (((life as GearLife).fishGear ??= {}).u ??= {})[uid] ??= {};
function tidy(life: LifeState, uid: string) {
  const s = (life as GearLife).fishGear,
    g = s?.u?.[uid];
  if (!s || !g) return;
  if (g.t && !Object.keys(g.t).length) delete g.t;
  if (!Object.keys(g).length) delete s.u![uid];
  if (s.u && !Object.keys(s.u).length) delete (life as GearLife).fishGear;
}

// ---------------------------------------------------------------- decos
type DecoLife = {
  fishGuild?: { u?: Record<string, { ach?: string[] }> };
  fishSeason?: { u?: Record<string, { d?: string[] }> };
};
/** Every 낚싯대 꾸미기 I own: 조합 등급·수첩 완성 (FX2), 낚시 축제 (FX5), 업적 (FX2 업적 → ACH_DECO). */
export function ownedDecos(life: LifeState, uid: string): string[] {
  const l = life as LifeState & DecoLife;
  const ach = (l.fishGuild?.u?.[uid]?.ach ?? []).map((a) => ACH_DECO[a]).filter(Boolean);
  return [...new Set([...guildDecos(life, uid), ...(l.fishSeason?.u?.[uid]?.d ?? []), ...ach])].filter(knownDeco);
}

// ---------------------------------------------------------------- engine hooks
const isJigFish = (f: FishDef, spot: Spot) => spot === 'offshore' && f.cm[1] >= JIG_CM && f.weight > 1 && !NO_TARGET.has(f.id);
/**
 * anglerCast: wears the lure one cast, uses one armed 표적 미끼 when the cast
 * carries no other bait, notes the lure for the hook, and returns the bite
 * weight per species.
 */
export function fx8Cast(life: LifeState, uid: string, spot: Spot, bait: string | undefined, token: string): (f: FishDef) => number {
  const g0 = peek(life, uid);
  if (!g0?.l && !g0?.arm && !g0?.c) return () => 1;
  const g = userOf(life, uid);
  const lure = g.l?.id;
  if (g.l) {
    g.l.uses -= 1;
    if (g.l.uses <= 0) delete g.l;
  }
  let target: string | undefined;
  if (!bait && g.arm && (g.t?.[g.arm] ?? 0) > 0) {
    target = g.arm;
    g.t![target] -= 1;
    if (g.t![target] <= 0) {
      delete g.t![target];
      delete g.arm;
    }
  }
  g.c = { t: token, ...(lure ? { l: lure } : {}) };
  tidy(life, uid);
  return (f) =>
    (target === f.id ? TARGET_WEIGHT : 1) *
    (lure === 'lure-egi' && EGI_FISH.includes(f.id) ? EGI_WEIGHT : 1) *
    (lure === 'lure-worm' && WORM_FISH.includes(f.id) ? WORM_WEIGHT : 1) *
    (lure === 'lure-jig' && isJigFish(f, spot) ? JIG_WEIGHT : 1);
}
/** anglerHook: the fight setup with 스피너 and 고요 찌 applied; notes a 쌍둥이 찌 for the landing. */
export function fx8Hook(life: LifeState, uid: string, token: string, tackle: readonly string[], setup: FightSetup): FightSetup {
  const g0 = peek(life, uid);
  const spinner = g0?.c?.t === token && g0.c.l === 'lure-spinner' && setup.behaviour === 'dart';
  const calm = tackle.includes(TACKLE_CALM),
    twin = tackle.includes(TACKLE_TWIN);
  if (g0?.h || twin) {
    const g = userOf(life, uid);
    if (twin) g.h = token;
    else delete g.h;
    tidy(life, uid);
  }
  let s = setup;
  if (spinner) s = { ...s, bar: Math.min(10_000, Math.round(s.bar * SPINNER_BAR)), loss: Math.max(1, Math.round(s.loss * SPINNER_LOSS)) };
  if (calm) s = { ...s, calm: CALM_CUT, ...(s.sway ? { sway: Math.round((s.sway * (100 - CALM_CUT)) / 100) } : {}) };
  return s;
}
/** anglerLand (a fish in the bag): a 쌍둥이 찌 hands over one more of it now and then. */
export function fx8Land(life: LifeState, uid: string, token: string, fish: string, now: number): boolean {
  const g0 = peek(life, uid);
  if (g0?.h !== token) return false;
  const g = userOf(life, uid);
  delete g.h;
  const f = FISH_BY_ID[fish];
  const twin = !!f && f.weight > 1 && !NO_TARGET.has(fish) && hash32(`twin:${token}`) % 100 < TWIN_PCT;
  if (twin) {
    addInv(life, uid, fish, 1);
    g.tw = now;
  }
  tidy(life, uid);
  return twin;
}

// ---------------------------------------------------------------- actions
const wallet = (uid: string) => 'wallet-' + uid;
const has = (life: LifeState, uid: string, need: GearNeed) => invCount(life, uid, need.item) >= need.n;
export function fishGearAction(
  life: LifeState,
  ledger: LoungeLedger,
  member: { id: string; actor: number },
  a: FishGearAction,
  now: number,
): { life: LifeState; ledger: LoungeLedger } {
  const uid = member.id;
  let next = ledger;
  switch (a.kind) {
    case 'lureBuy': {
      if (!isLure(a.item)) fail(GEAR_REJECT.invalid);
      const def = LURE_DEFS[a.item as LureId];
      if (!isShopId(a.at) || a.at !== fishShopFor(life, member.actor, now)) fail(GEAR_REJECT.lureShop);
      if (guildGearTier(life, uid) < def.tier) fail(GEAR_REJECT.lureTier);
      const n = a.n === undefined ? 1 : a.n;
      if (!nat(n) || n < 1 || n > LURE_BUY_MAX) fail(GEAR_REJECT.invalid);
      const price = def.price * n;
      if ((next.accounts[wallet(uid)] ?? 0) < price) fail(GEAR_REJECT.balance);
      next = spendBeom(next, wallet(uid), price, `life-lure-${uid}-${++life.seq}`, now, 'buy-' + def.id);
      addInv(life, uid, def.id, n);
      break;
    }
    case 'lureSet': {
      if (a.item !== null && !isLure(a.item)) fail(GEAR_REJECT.invalid);
      if (a.item !== null && invCount(life, uid, a.item) < 1) fail(GEAR_REJECT.lure);
      const g = userOf(life, uid);
      // An unused lure goes back to the bag; a worn one is spent.
      if (g.l && g.l.uses >= LURE_USES) addInv(life, uid, g.l.id, 1);
      delete g.l;
      if (a.item !== null) {
        addInv(life, uid, a.item, -1);
        g.l = { id: a.item as LureId, uses: LURE_USES };
      }
      tidy(life, uid);
      break;
    }
    case 'targetMake': {
      if (!canTarget(a.fish)) fail(GEAR_REJECT.fish);
      if (a.from !== 'fish' && a.from !== 'roe') fail(GEAR_REJECT.invalid);
      const g = userOf(life, uid),
        t = (g.t ??= {});
      if (!Object.hasOwn(t, a.fish) && Object.keys(t).length >= TARGET_KINDS) fail(GEAR_REJECT.targetFull);
      if ((t[a.fish] ?? 0) >= TARGET_MAX) fail(GEAR_REJECT.targetFull);
      if (a.from === 'fish') {
        if (invCount(life, uid, a.fish) < 1) fail(GEAR_REJECT.noFish);
        // The bag's quality marks clamp to the count, so a plain fish goes first.
        addInv(life, uid, a.fish, -1);
      } else {
        if (invCount(life, uid, TARGET_ROE) < 1) fail(GEAR_REJECT.noRoe);
        const log = (life as LifeState & { angling?: { u?: Record<string, { log?: Record<string, unknown> }> } }).angling?.u?.[uid]?.log ?? {};
        if (!Object.hasOwn(log, a.fish)) fail(GEAR_REJECT.roeBook);
        addInv(life, uid, TARGET_ROE, -1);
      }
      t[a.fish] = Math.min(TARGET_MAX, (t[a.fish] ?? 0) + (a.from === 'fish' ? TARGET_PER_FISH : TARGET_PER_ROE));
      g.arm ??= a.fish;
      tidy(life, uid);
      break;
    }
    case 'targetArm': {
      const g = userOf(life, uid);
      if (a.fish === null) delete g.arm;
      else {
        if (!canTarget(a.fish)) fail(GEAR_REJECT.fish);
        if ((g.t?.[a.fish] ?? 0) < 1) fail(GEAR_REJECT.noTarget);
        g.arm = a.fish;
      }
      tidy(life, uid);
      break;
    }
    case 'gearCraft': {
      const r = typeof a.recipe === 'string' && Object.hasOwn(GEAR_RECIPE_BY_ID, a.recipe) ? GEAR_RECIPE_BY_ID[a.recipe] : undefined;
      if (!r) fail(GEAR_REJECT.recipe);
      if (a.at !== 'forge') fail(GEAR_REJECT.forge);
      // The same test as lounge-growth researchDone('forge'): 대장간 재건 is finished.
      const rebuilt = (life as LifeState & { growth?: { r?: Record<string, { doneAt?: number }> } }).growth?.r?.forge?.doneAt;
      if (!rebuilt || rebuilt > now) fail(GEAR_REJECT.forgeShut);
      if (guildGearTier(life, uid) < r!.tier) fail(GEAR_REJECT.tier);
      if (!r!.needs.every((n) => has(life, uid, n))) fail(GEAR_REJECT.stuff);
      for (const n of r!.needs) addInv(life, uid, n.item, -n.n);
      addInv(life, uid, r!.makes, 1);
      break;
    }
    case 'rodDeco': {
      const g = userOf(life, uid);
      if (a.deco === null) delete g.deco;
      else {
        if (!knownDeco(a.deco) || !ownedDecos(life, uid).includes(a.deco)) fail(GEAR_REJECT.deco);
        g.deco = a.deco;
      }
      tidy(life, uid);
      break;
    }
    default:
      fail(GEAR_REJECT.invalid);
  }
  return { life, ledger: next };
}

// ---------------------------------------------------------------- view
export type FishGearView = {
  lure: { id: LureId; uses: number } | null;
  lureUses: number;
  targets: { fish: string; n: number }[];
  armed: string | null;
  deco: string | null;
  decos: string[];
  tier: number;
  shop: ShopId;
  lures: { id: LureId; price: number; tier: number; open: boolean }[];
  recipes: { id: string; makes: string; name: string; needs: GearNeed[]; tier: number; open: boolean }[];
  /** When a 쌍둥이 찌 last gave a second fish (0: never). */
  twinAt: number;
  /** Every friend's chosen 꾸미기 (actor → deco), for the rods in the village scene. */
  rods: Record<number, string>;
};
export function fishGearView(life: LifeState, uid: string, actor: number, now: number): FishGearView {
  const g = peek(life, uid),
    tier = guildGearTier(life, uid);
  const rods: Record<number, string> = {};
  for (const [id, x] of Object.entries((life as GearLife).fishGear?.u ?? {})) {
    const a = life.actors[id];
    if (x.deco && a !== undefined) rods[a] = x.deco;
  }
  return {
    lure: g?.l ? { ...g.l } : null,
    lureUses: LURE_USES,
    targets: Object.entries(g?.t ?? {}).map(([fish, n]) => ({ fish, n })),
    armed: g?.arm ?? null,
    deco: g?.deco ?? null,
    decos: ownedDecos(life, uid),
    tier,
    shop: fishShopFor(life, actor, now),
    lures: LURES.map((id) => ({ id, price: LURE_DEFS[id].price, tier: LURE_DEFS[id].tier, open: tier >= LURE_DEFS[id].tier })),
    recipes: GEAR_RECIPES.map((r) => ({ id: r.id, makes: r.makes, name: r.name, needs: r.needs.map((n) => ({ ...n })), tier: r.tier, open: tier >= r.tier })),
    twinAt: g?.tw ?? 0,
    rods,
  };
}
