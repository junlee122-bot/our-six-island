// 함께 하는 낚시 (FX3) actions: leaf data for lounge-life.ts and the cloud
// engine (no engine imports, so the module cycle with the life engine stays
// safe at load). The rules are in lounge-fish-together.ts.
import type { Spot } from './lounge-items.ts';

export type FishxAction =
  /** 빈 유리병 (500범), inside 등불 잡화점. */
  | { kind: 'bottleBuy' }
  /** A letter (100자, the mail checks) into the shared sea, at the water; `re`: the letter I answer. */
  | { kind: 'bottleLaunch'; spot: Spot; text: string; re?: string }
  | { kind: 'bottleRead'; id: string }
  /** 배 위 사건 seen from the deck (목격). */
  | { kind: 'fishSight' };
export const FISHX_ACTION_KINDS = ['bottleBuy', 'bottleLaunch', 'bottleRead', 'fishSight'] as const;
export const isFishxAction = (a: unknown): a is FishxAction =>
  !!a && typeof a === 'object' && (FISHX_ACTION_KINDS as readonly string[]).includes((a as { kind?: unknown }).kind as string);
/**
 * Where an FX3 action must happen (the cloud engine's check): 등불 잡화점 (its
 * room, or its counter on 시장 거리 like the other 잡화점 goods), the water, or
 * nowhere special.
 */
export function fishxActionPlace(a: FishxAction): { areas: readonly string[] } | { spot: Spot } | null {
  if (a.kind === 'bottleBuy') return { areas: ['general', 'market'] };
  if (a.kind === 'bottleLaunch') return { spot: a.spot };
  return null;
}
