// 우리 농장 손맛 (D4): world pops — a harvested crop rising from its
// plot, earth puffs where the hoe bit, droplets where the can poured, and a
// little sparkle (and shake) for a gold-star harvest. Pure helpers only (no
// DOM, no three.js): what changed on my field between two snapshots, which
// particles a pop throws, and the capped queue the overlay
// (lounge/WorldPops.tsx) draws. The hub (lounge-village.tsx) and the farm
// district (lounge-area-3d.tsx) project the world point to screen px.

import type { Crop, LifeView } from './lounge-life.ts';

export type ImpactKind = 'chop' | 'smash';
export type WorldPopKind = 'harvest' | 'till' | 'water' | ImpactKind;
type HarvestLabel = {
  crop?: string;
  quality?: number;
  count?: number;
  /** Multiple grades in one harvest, in normal, silver, gold, star order. */
  grades?: number[];
};
export type WorldPopBirth = HarvestLabel & { kind: WorldPopKind; x: number; y: number };

/** The fields of a plot the diff reads (lounge-life PlotView). */
export type FarmFxPlot = {
  crop: string | null;
  t?: 1;
  readyAt?: number | null;
  wateredAt?: number | null;
  quality?: number;
  locked?: true;
};

/** Something that just happened on a field tile. */
export type FarmFx = HarvestLabel & { kind: WorldPopKind; tile: number };

/** One particle: where it flies (px from the pop), how big, when and how long. */
export type WorldParticle = { dx: number; dy: number; size: number; delay: number; ms: number };

/** A pop on screen (px inside the scene). */
export type WorldPop = WorldPopBirth & {
  id: string;
  /** ms before it starts (several tiles at once ripple). */
  delay: number;
  /** Reduced motion: no particles, no shake; the pop only fades. */
  still: boolean;
  /** Gold star or better: sparkle and a small shake. */
  gold: boolean;
  /** Crop rarity is independent of the quality actually received. */
  legendary: boolean;
  parts: WorldParticle[];
};

/** Pops on screen at once (older ones drop first). */
export const POP_MAX = 16;
/** Fx from one snapshot at most (a sprinkler morning wets many tiles at once). */
export const FX_BATCH_MAX = 10;
/** Delay between the pops of one batch. */
export const POP_STAGGER_MS = 70;

/** 금별 (2) and 별빛 (3) harvests sparkle and shake. */
export const isGoldHarvest = (quality: number | undefined) => (quality ?? 0) >= 2;

const ripeAt = (p: FarmFxPlot | undefined, now: number) => !!p?.crop && p.readyAt !== null && p.readyAt !== undefined && p.readyAt <= now;

/**
 * What changed on my field from `prev` to `next` (same tile numbering):
 * a ripe crop gone or regrowing (harvest), bare soil now tilled (till), a
 * crop's soil changing from dry to wet (water). Locked or new tiles are
 * skipped; at most FX_BATCH_MAX, harvests first.
 */
export function farmFxDiff(prev: readonly FarmFxPlot[], next: readonly FarmFxPlot[], now: number, limit = FX_BATCH_MAX): FarmFx[] {
  const harvests: FarmFx[] = [],
    rest: FarmFx[] = [];
  const n = Math.min(prev.length, next.length);
  for (let tile = 0; tile < n; tile++) {
    const was = prev[tile],
      is = next[tile];
    if (!was || !is || was.locked || is.locked) continue;
    if (ripeAt(was, now) && (is.crop !== was.crop || !ripeAt(is, now))) {
      harvests.push({ kind: 'harvest', tile, crop: was.crop!, quality: was.quality ?? 0 });
      continue;
    }
    if (!was.t && !was.crop && is.t && !is.crop) {
      rest.push({ kind: 'till', tile });
      continue;
    }
    const wet = is.wateredAt ?? null,
      dry = was.wateredAt ?? null;
    if (is.crop && is.crop === was.crop && wet !== null && dry === null) rest.push({ kind: 'water', tile });
  }
  return [...harvests, ...rest].slice(0, limit);
}

type FarmMe = Pick<LifeView['me'], 'farm' | 'bag'> & Partial<Pick<LifeView['me'], 'quality' | 'harvested'>>;
function byGrade(me: FarmMe, crop: Crop) {
  const silver = me.quality?.silver?.[crop] ?? 0,
    gold = me.quality?.gold?.[crop] ?? 0,
    star = me.quality?.star?.[crop] ?? 0;
  return [me.bag.produce[crop] - silver - gold - star, silver, gold, star];
}

/**
 * Both scenes read the same confirmed inventory. One pop per crop keeps a
 * giant bed (+12) together, including when the crop ripens just before the
 * action. A changed plot alone (e.g. withering) is not a reward. Plot quality
 * is only a preview: 풍작 영감 can raise the grade at harvest time.
 */
export function farmViewFx(prev: FarmMe, next: FarmMe, now: number): FarmFx[] {
  const changes = farmFxDiff(prev.farm, next.farm, now, Infinity);
  const out: FarmFx[] = [];
  const seen = new Set<Crop>();
  for (const fx of changes) {
    if (fx.kind !== 'harvest') out.push(fx);
    else {
      const crop = prev.farm[fx.tile].crop!;
      if (seen.has(crop)) continue;
      seen.add(crop);
      const gain = (next.bag.produce[crop] ?? 0) - (prev.bag.produce[crop] ?? 0);
      const earned = next.harvested && prev.harvested ? (next.harvested[crop] ?? 0) - (prev.harvested[crop] ?? 0) : gain;
      const count = Math.min(earned, gain);
      if (count <= 0) continue;
      const before = byGrade(prev, crop);
      const grades = byGrade(next, crop).map((n, q) => n - before[q]);
      // If harvesting and spending/gifting overlap, don't guess the grades.
      const known = !!prev.quality && !!next.quality && grades.every((n) => n >= 0) && grades.reduce((sum, n) => sum + n, 0) === count;
      const mixed = known && grades.filter((n) => n > 0).length > 1;
      const quality = grades.reduce((highest, n, q) => n > 0 ? q : highest, 0);
      const reward = { ...fx, count, quality: known ? quality : 0, ...(mixed ? { grades } : {}) };
      // A large batch must not hide a rare crop at the far end of the bed.
      if (crop === 'legendarytomato') out.unshift(reward);
      else out.push(reward);
    }
    if (fx.kind !== 'harvest' && out.length >= FX_BATCH_MAX) break;
  }
  return out.slice(0, FX_BATCH_MAX);
}

/** A small deterministic random (mulberry32) so a pop's particles are stable per id. */
function rng(seed: number) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/**
 * The particles a pop throws: hoe dust puffs out low and sideways, droplets
 * splash up and fall, a gold harvest sparkles in a ring. None for a plain
 * harvest, and none at all with reduced motion.
 */
export function particleSpec(kind: WorldPopKind, seed: number, opts: { gold?: boolean; legendary?: boolean; reduced?: boolean } = {}): WorldParticle[] {
  if (opts.reduced) return [];
  const r = rng(seed);
  const round = (v: number) => Math.round(v * 10) / 10;
  if (kind === 'harvest' && opts.legendary) {
    // Two alternating fans leave the count and mixed grade row unobstructed.
    return Array.from({ length: 12 }, (_, i) => {
      const angle = (Math.floor(i / 2) - 2.5) * 0.46;
      const radius = 54 + r() * 17;
      return {
        dx: round((i % 2 ? 1 : -1) * (18 + Math.cos(angle) * radius)),
        dy: round(Math.sin(angle) * radius * 0.78),
        size: i % 3 === 0 ? 15 : 9,
        delay: 110 + i * 31,
        ms: 800 + Math.round(r() * 240),
      };
    });
  }
  if (kind === 'chop' || kind === 'smash') {
    const wood = kind === 'chop';
    return Array.from({ length: wood ? 7 : 9 }, (_, i) => ({
      dx: round((i % 2 ? 1 : -1) * (10 + r() * (wood ? 34 : 24))),
      dy: round(-(8 + r() * (wood ? 26 : 19))),
      size: Math.round((wood ? 7 : 4) + r() * 5),
      delay: Math.round(r() * 55),
      ms: Math.round(390 + r() * 160),
    }));
  }
  if (kind === 'till')
    return Array.from({ length: 6 }, (_, i) => {
      const side = i % 2 ? 1 : -1;
      return { dx: round(side * (10 + r() * 22)), dy: round(-(4 + r() * 14)), size: Math.round(7 + r() * 7), delay: Math.round(r() * 80), ms: Math.round(520 + r() * 220) };
    });
  if (kind === 'water')
    return Array.from({ length: 7 }, (_, i) => {
      const a = Math.PI * (0.15 + (0.7 * i) / 6) + (r() - 0.5) * 0.3;
      return { dx: round(-Math.cos(a) * (12 + r() * 14)), dy: round(-(10 + r() * 16)), size: Math.round(4 + r() * 3), delay: Math.round(r() * 120), ms: Math.round(560 + r() * 200) };
    });
  if (!opts.gold) return [];
  return Array.from({ length: 8 }, (_, i) => {
    const a = (Math.PI * 2 * i) / 8 + (r() - 0.5) * 0.4,
      d = 26 + r() * 14;
    return { dx: round(Math.cos(a) * d), dy: round(Math.sin(a) * d - 18), size: Math.round(5 + r() * 4), delay: Math.round(120 + r() * 160), ms: Math.round(620 + r() * 260) };
  });
}

/** How long a pop stays mounted (its animation plus its delay and particles). */
export function popLifetime(pop: Pick<WorldPop, 'kind' | 'delay' | 'parts' | 'legendary'>): number {
  const base = pop.legendary ? 1850 : pop.kind === 'harvest' ? 1350 : 200;
  const tail = pop.parts.reduce((m, p) => Math.max(m, p.delay + p.ms), 0);
  return pop.delay + Math.max(base, tail) + 100;
}

let popSeq = 0;
/**
 * Pops for a batch of fx at screen points. Reduced motion: dust and drops
 * are left out (only harvests show, still); the batch staggers by
 * POP_STAGGER_MS.
 */
export function makePops(
  born: readonly WorldPopBirth[],
  reduced: boolean,
  stamp = Date.now(),
): WorldPop[] {
  const out: WorldPop[] = [];
  for (const b of born) {
    if (reduced && b.kind !== 'harvest') continue;
    const seq = ++popSeq,
      gold = b.kind === 'harvest' && isGoldHarvest(b.quality),
      legendary = b.kind === 'harvest' && b.crop === 'legendarytomato';
    out.push({
      id: `${stamp}-${seq}`,
      kind: b.kind,
      x: Math.round(b.x),
      y: Math.round(b.y),
      delay: out.length * POP_STAGGER_MS,
      ...(b.crop ? { crop: b.crop } : {}),
      ...(b.quality !== undefined ? { quality: b.quality } : {}),
      ...(b.count !== undefined ? { count: b.count } : {}),
      ...(b.grades ? { grades: b.grades } : {}),
      still: reduced,
      gold,
      legendary,
      parts: particleSpec(b.kind, stamp + seq * 7919, { gold, legendary, reduced }),
    });
  }
  return out;
}

/** The queue after adding `born`: the newest POP_MAX. */
export const queuePops = (list: readonly WorldPop[], born: readonly WorldPop[], max = POP_MAX): WorldPop[] => [...list, ...born].slice(-max);

/** prefers-reduced-motion (false where matchMedia is missing). */
export function prefersReducedMotion(): boolean {
  try {
    return typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches;
  } catch {
    return false;
  }
}
