// 계절 낚시 축제 틀 (낚시 대확장 FX5 · B2, design-fishing-expansion-2026-12.md §3).
// A festival is data: where (spots), which fish count, how a catch scores,
// which day of which season and at what real KST hour, and what the top
// places and every participant get. FX5 runs the winter 빙어 축제; FX9 adds
// spring, summer and autumn by adding rows to FISH_FESTS (nothing else here
// changes). Pure: no state; lounge-fish-season.ts keeps the scores.
//
// Timing: real KST, not the game clock. A festival runs on the `day`-th day
// (1–7) of every game `season` of the 7-day cycle (lounge-calendar
// cycleSeasonOfDay: once per 28-day game year, so roughly monthly), from
// `hour`:00 KST for `minutes`, and is announced NOTICE_DAYS before.
import { CALENDAR_ANCHOR_DAY, SEASON_DAYS, YEAR_DAYS, cycleSeasonOfDay, dayStart, kstDate, weekdayOf, type Season } from './lounge-calendar.ts';
import { kstDay } from './lounge-economy.ts';
import type { Spot } from './lounge-items.ts';
import { FX9_DECO_NAME, FX9_FESTS } from './lounge-fish-festival-fx9.ts';

export type FishFestKind = 'smelt' | 'blossom' | 'night' | 'shad';
/** What a festival rewards (never 범; design §8). */
export type FishFestPrize = {
  /** Room furniture (reward-only pieces). */
  furniture?: string;
  /** A title shown on the festival card and the 수첩. */
  title?: string;
  /** A 낚싯대 꾸미기 id (cosmetic; FX8 draws it on the rod). */
  deco?: string;
};
/**
 * How a catch scores: 'count' 1 a fish (빙어 마릿수), 'length' its cm
 * (산천어 길이 합계), 'rarity' the weekly cup points (밤낚시 희귀종).
 */
export type FishFestScore = 'count' | 'length' | 'rarity';
export type FishFestDef = {
  kind: FishFestKind;
  name: string;
  /** Who runs it (shown on the card). */
  host: string;
  season: Season;
  /** Day of that season (1–7). */
  day: number;
  /** Real KST start hour and length in minutes. */
  hour: number;
  minutes: number;
  /** Where catches count, and how to say it. */
  spots: readonly Spot[];
  place: string;
  /** Fish that count (empty: any). */
  fish: readonly string[];
  score: FishFestScore;
  /** Unit after a score ('마리', 'cm', '점'). */
  unit: string;
  /** The counted fish bite this many times as often at the festival spots while it runs. */
  boost: number;
  /** One line about the rules. */
  rules: string;
  /** Everyone who scored, then 1st/2nd/3rd on top. */
  join: FishFestPrize;
  /** The settle line after "N명이": '{n}' is the total (e.g. '빙어 {n}마리를 낚았어요'). */
  total: string;
  /** What the first catch is called on the empty ranking ('빙어', '전어'). */
  noun: string;
  /** FX9: only catches in game night count (lounge-calendar isNighttime). */
  night?: true;
  /** FX9: only fish of rarity 가끔 and up count (밤낚시 희귀종). */
  rareOnly?: true;
  /** FX9: fish the festival releases at its spots while it runs (they bite out of season). */
  stock?: readonly string[];
  /** FX9: the host's own lines on the notice and the results (해요체, the host's voice). */
  say?: { notice: string; win: string };
  /** FX9: a 함께 굽기 after the end (lounge-fish-fest-plus.ts). */
  grill?: true;
  top: readonly FishFestPrize[];
};

export const FISH_FESTS: readonly FishFestDef[] = [
  {
    kind: 'smelt',
    name: '빙어 축제',
    host: '럭스',
    season: 'winter',
    day: 6,
    hour: 21,
    minutes: 30,
    spots: ['ice'],
    place: '얼음 구멍 (언 호수·연못)',
    fish: ['smelt'],
    score: 'count',
    unit: '마리',
    boost: 3,
    rules: '30분 동안 얼음 구멍에서 낚은 빙어 마릿수로 겨뤄요. 축제 동안 빙어가 세 배 잘 물어요.',
    join: { furniture: 'furn-festival-lantern', deco: 'deco-smelt-bell' },
    total: '빙어 {n}마리를 낚았어요',
    noun: '빙어',
    top: [
      { title: '얼음 구멍의 왕', deco: 'deco-ice-crown', furniture: 'furn-festival-drum' },
      { title: '빙어 명인', furniture: 'furn-festival-kite' },
      { title: '빙어 장인', furniture: 'furn-festival-fan' },
    ],
  },
  ...FX9_FESTS,
];
export const FISH_FEST_BY_KIND: Readonly<Record<FishFestKind, FishFestDef>> = Object.fromEntries(FISH_FESTS.map((f) => [f.kind, f])) as Record<FishFestKind, FishFestDef>;
/** 낚싯대 꾸미기 names (FX8 draws them; FX5 only hands them out). */
export const ROD_DECO_NAME: Readonly<Record<string, string>> = {
  'deco-smelt-bell': '빙어 방울',
  'deco-ice-crown': '얼음 왕관 찌',
  ...FX9_DECO_NAME,
};
/** Announced this many days before (돌아온 오늘, 마을 게시판, 친구 목록). */
export const NOTICE_DAYS = 7;
/** Results stay on the cards this long after the end. */
export const RESULT_SHOW_MS = 24 * 3_600_000;
/** Most fish one friend can score at one festival (a sanity cap). */
export const FEST_SCORE_MAX = 99_999;

export type FishFestSlot = { kind: FishFestKind; id: string; day: number; start: number; end: number };
const mod = (a: number, n: number) => ((a % n) + n) % n;
/** The slot of festival `def` held on or after KST day `from` (within a game year). */
function slotFrom(def: FishFestDef, from: number): FishFestSlot {
  const seasonIndex = ['spring', 'summer', 'autumn', 'winter'].indexOf(def.season);
  const offset = seasonIndex * SEASON_DAYS + (def.day - 1);
  const day = from + mod(CALENDAR_ANCHOR_DAY + offset - from, YEAR_DAYS);
  const start = dayStart(day) + def.hour * 3_600_000;
  return { kind: def.kind, id: `${def.kind}-${day}`, day, start, end: start + def.minutes * 60_000 };
}
/** The festival running at `now`, if any. */
export function fishFestAt(now: number): FishFestSlot | null {
  const today = kstDay(now);
  for (const def of FISH_FESTS) {
    const s = slotFrom(def, today);
    if (s.day === today && now >= s.start && now < s.end) return s;
  }
  return null;
}
/** The next festival that has not ended yet at `now` (running or coming). */
export function nextFishFest(now: number): FishFestSlot | null {
  const today = kstDay(now);
  let best: FishFestSlot | null = null;
  for (const def of FISH_FESTS) {
    let s = slotFrom(def, today);
    if (s.end <= now) s = slotFrom(def, today + 1);
    if (!best || s.start < best.start) best = s;
  }
  return best;
}
/** A festival on KST day `day` (any hour), if any. */
export function fishFestOnDay(day: number): FishFestSlot | null {
  for (const def of FISH_FESTS) {
    const s = slotFrom(def, day);
    if (s.day === day) return s;
  }
  return null;
}
/** Whether `slot` should be announced at `now` (from NOTICE_DAYS before until it ends). */
export const fishFestNoticed = (slot: FishFestSlot, now: number) => now < slot.end && kstDay(now) >= slot.day - NOTICE_DAYS;
/** Sanity: a festival's day is in its own game season of the cycle. */
export const fishFestSeasonOk = (slot: FishFestSlot) => cycleSeasonOfDay(slot.day) === FISH_FEST_BY_KIND[slot.kind].season;

/** What one catch scores at a running festival (0: does not count here). */
export function fishFestScore(def: FishFestDef, fish: string, spot: Spot, cm: number, cupPoints: number): number {
  if (!def.spots.includes(spot) || (def.fish.length && !def.fish.includes(fish))) return 0;
  return def.score === 'count' ? 1 : def.score === 'length' ? Math.max(0, Math.round(cm)) : Math.max(0, Math.round(cupPoints));
}
/** The prizes for a rank (0-based) among those who scored. */
export const fishFestPrizes = (def: FishFestDef, rank: number): FishFestPrize[] => [def.join, ...(def.top[rank] ? [def.top[rank]] : [])];

/** "12마리" / "830cm" / "240점", and the 로/으로 after it. */
export const festAmount = (def: FishFestDef, n: number) => `${n}${def.unit}${def.unit === '점' ? '으로' : '로'}`;

const WEEKDAY = ['일', '월', '화', '수', '목', '금', '토'];
/** "12월 26일(토) 21시" */
export function fishFestWhen(slot: FishFestSlot): string {
  const [, m, d] = kstDate(slot.day).split('-').map(Number);
  const def = FISH_FEST_BY_KIND[slot.kind];
  return `${m}월 ${d}일(${WEEKDAY[weekdayOf(slot.day)]}) ${def.hour}시`;
}
