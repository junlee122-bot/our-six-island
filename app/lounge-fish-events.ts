// 날씨 사건 (낚시 대확장 FX5 · D5, design-fishing-expansion-2026-12.md §5).
// Pure functions of the clock, so the server and every friend's screen agree
// without storing anything:
//   - 어군 거품: BUBBLES_PER_DAY times a game day, for BUBBLE_GAME_MIN game
//     minutes, a fish shoal boils up at one water. A cast there bites sooner
//     (BUBBLE_BITE) and rare fish come BUBBLE_RARE times as often.
//   - 유성우 밤: one real KST day a month (hashed), at game night, the 별빛
//     fish and the 꼬리별 가오리 bite (lounge-fish-data-event.ts).
//   - 폭풍 다음 날: the shared rule FX7's 표류물 will read (no drift here yet).
import { GAME_MINUTE_MS, gameDay, gameDayStart, hash32, isNighttime, kstDate, seasonOfDay, weatherOf } from './lounge-calendar.ts';
import { kstDay } from './lounge-economy.ts';
import type { Spot } from './lounge-items.ts';
import type { FishEventId } from './lounge-fish-data-event.ts';

// ---------------------------------------------------------------- 어군 거품
export const BUBBLES_PER_DAY = 3;
/** Game minutes a bubble lasts (= 25 real seconds; a game day is a real hour). */
export const BUBBLE_GAME_MIN = 10;
export const BUBBLE_RARE = 1.5;
/** Bite wait is divided by this inside a bubble. */
export const BUBBLE_BITE = 2;
/** Bubbles come up between these game hours (people are about). */
const BUBBLE_FROM_H = 6,
  BUBBLE_TO_H = 22;
/**
 * Waters a bubble can boil up at (every shore spot friends fish from on
 * foot; 먼바다 has its own 어군 in FX3). In winter the frozen 연못·호수 give
 * their turn to the ice holes.
 */
export const BUBBLE_SPOTS: readonly Spot[] = ['river', 'pond', 'sea', 'rapids', 'falls', 'lake', 'rocks', 'bridge', 'breakwater', 'pier'];
export type FishBubble = { spot: Spot; start: number; end: number };

/** The bubbles of game day `g` (start order, never overlapping). */
export function bubblesOfGameDay(g: number): FishBubble[] {
  const span = ((BUBBLE_TO_H - BUBBLE_FROM_H) * 60) / BUBBLES_PER_DAY,
    winter = seasonOfDay(kstDay(gameDayStart(g))) === 'winter';
  const out: FishBubble[] = [];
  for (let i = 0; i < BUBBLES_PER_DAY; i++) {
    const minute = BUBBLE_FROM_H * 60 + i * span + (hash32(`fish-bubble-at:${g}:${i}`) % Math.max(1, Math.floor(span - BUBBLE_GAME_MIN)));
    let spot = BUBBLE_SPOTS[hash32(`fish-bubble-spot:${g}:${i}`) % BUBBLE_SPOTS.length];
    if (winter && (spot === 'pond' || spot === 'lake')) spot = 'ice';
    const start = gameDayStart(g) + Math.round(minute) * GAME_MINUTE_MS;
    out.push({ spot, start, end: start + BUBBLE_GAME_MIN * GAME_MINUTE_MS });
  }
  return out;
}
/** The bubble boiling right now, if any. */
export function bubbleAt(now: number): FishBubble | null {
  return bubblesOfGameDay(gameDay(now)).find((b) => now >= b.start && now < b.end) ?? null;
}
/** The next bubble starting after `now` (this game day or the next). */
export function nextBubble(now: number): FishBubble {
  const g = gameDay(now);
  return [...bubblesOfGameDay(g), ...bubblesOfGameDay(g + 1)].find((b) => b.start > now)!;
}
/** Whether a cast at `spot` at `now` is inside a bubble. */
export const inBubble = (spot: Spot, now: number) => bubbleAt(now)?.spot === spot;

// ---------------------------------------------------------------- 유성우 밤
/** The real KST day of a month's meteor shower (`ym` = 'YYYY-MM'). Days 1–28. */
export function meteorDayOfMonth(ym: string): number {
  const dom = 1 + (hash32(`fish-meteor:${ym}`) % 28);
  return Math.round(Date.parse(`${ym}-${String(dom).padStart(2, '0')}T00:00:00Z`) / 86_400_000);
}
/** Whether KST day `day` is this month's 유성우 밤. */
export const meteorDay = (day: number) => meteorDayOfMonth(kstDate(day).slice(0, 7)) === day;
/** The shower is out at game night on its day. */
export const meteorNight = (now: number) => meteorDay(kstDay(now)) && isNighttime(now);
/** The next meteor day on or after KST day `day` (looks two months ahead). */
export function nextMeteorDay(day: number): number {
  const ym = kstDate(day).slice(0, 7);
  const here = meteorDayOfMonth(ym);
  if (here >= day) return here;
  const [y, m] = ym.split('-').map(Number);
  const next = m === 12 ? `${y + 1}-01` : `${y}-${String(m + 1).padStart(2, '0')}`;
  return meteorDayOfMonth(next);
}

/** Fishing events on at `now` (fish gates read these; lounge-fish-packs packGateOk). */
export function fishEventsAt(now: number): FishEventId[] {
  const on: FishEventId[] = meteorNight(now) ? ['meteor'] : [];
  // FX6: 태풍 돛새치 comes up the night after a storm (lounge-fish-data-legend.ts).
  if (afterStormNight(now)) on.push('afterstorm');
  return on;
}

// ---------------------------------------------------------------- 폭풍 다음 날
/** FX7's 표류물: the day after a storm (KST day numbers). */
export const afterStormDay = (day: number) => weatherOf(day - 1) === 'storm';
export const afterStorm = (now: number) => afterStormDay(kstDay(now));
/** FX6: game night on the day after a storm. */
export const afterStormNight = (now: number) => afterStorm(now) && isNighttime(now);
