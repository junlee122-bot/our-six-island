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
/** Where an FX3 action must happen (the cloud engine's check): a shop room, the water, or nowhere special. */
export function fishxActionPlace(a: FishxAction): { area: string } | { spot: Spot } | null {
  if (a.kind === 'bottleBuy') return { area: 'general' };
  if (a.kind === 'bottleLaunch') return { spot: a.spot };
  return null;
}
