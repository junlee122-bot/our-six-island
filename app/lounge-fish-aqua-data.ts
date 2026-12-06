// 보여 주는 수집 (낚시 대확장 FX4) — leaf data: the aquarium and 어탁 pieces,
// their room catalog rows, the action kinds. No engine imports (type-only), so
// lounge-items, the room catalog, lounge-life and the cloud engine can all
// register from here without a module cycle. The rules are in lounge-fish-aqua.ts.
import type { FurnitureDef } from './lounge-items.ts';

/** 수족관 pieces → fish slots (design §4 C1: 소 3 · 중 6 · 대 12). 대 is the old 대형 수족관. */
export const AQUA_SMALL = 'furn-aquarium-small';
export const AQUA_MID = 'furn-aquarium-mid';
export const AQUA_LARGE = 'furn-aquarium';
export const AQUA_SLOTS: Readonly<Record<string, number>> = { [AQUA_SMALL]: 3, [AQUA_MID]: 6, [AQUA_LARGE]: 12 };
export const AQUA_REFS: readonly string[] = [AQUA_LARGE, AQUA_MID, AQUA_SMALL];
export const isAquaRef = (ref: string) => Object.hasOwn(AQUA_SLOTS, ref);
/** Wall keepsakes: 어탁 (village record / legend) and the 대물 trophy (FX3 협동 대물). */
export const GYOTAKU = 'furn-gyotaku';
export const TROPHY_BOSS = 'furn-trophy-boss';
export const isTakuRef = (ref: string) => ref === GYOTAKU || ref === TROPHY_BOSS;

/** Prices inside the furniture range (가구 10,000–40,000 · 명품 110,000–280,000). */
export const AQUA_SMALL_PRICE = 30_000;
export const AQUA_MID_PRICE = 90_000;
/** One friend's tank: slots over all owned aquariums (and FX2's guild bonus) never exceed this. */
export const AQUA_MAX = 48;
/** Recent catches remembered for their size (a bag fish has no size of its own). */
export const FRESH_MAX = 24;
/** 어탁 + 트로피 one friend keeps (one per species and kind). */
export const TAKU_MAX = 40;

/**
 * 나무결 가구점's 기본 가구 shelf (always for sale), and the two rewards (not sold).
 * Registered in lounge-items FURNITURE.
 */
export const AQUA_FURNITURE: readonly FurnitureDef[] = [
  { ref: AQUA_SMALL, name: '작은 어항', price: AQUA_SMALL_PRICE, basic: true },
  { ref: AQUA_MID, name: '중간 수족관', price: AQUA_MID_PRICE, basic: true },
  { ref: GYOTAKU, name: '어탁', price: 0, unsold: true },
  { ref: TROPHY_BOSS, name: '대물 트로피', price: 0, unsold: true },
];
/** Room catalog rows (ref, name, category, mount, w, d, h): registered in lounge-bedroom-catalog. */
export const AQUA_CATALOG_ROWS = [
  [AQUA_SMALL, '작은 어항', 'furniture', 'small', 0.7, 0.5, 0.68],
  [AQUA_MID, '중간 수족관', 'furniture', 'small', 1.1, 0.5, 0.88],
  [GYOTAKU, '어탁', 'rare', 'wall', 0.9, 0.04, 0.78],
  [TROPHY_BOSS, '대물 트로피', 'rare', 'wall', 0.9, 0.04, 0.72],
] as const;

export type AquaQuality = 0 | 1 | 2;
export type AquaAction =
  /** A fish from my bag into my room's aquarium (the quality tier I pick; best size of that tier). */
  | { kind: 'aquaPut'; fish: string; q?: AquaQuality }
  /** A fish from my aquarium back into the bag. */
  | { kind: 'aquaTake'; id: string };
export const AQUA_ACTION_KINDS = ['aquaPut', 'aquaTake'] as const;
export const isAquaAction = (a: unknown): a is AquaAction =>
  !!a && typeof a === 'object' && (AQUA_ACTION_KINDS as readonly string[]).includes((a as { kind?: unknown }).kind as string);
export const AQUA_PLACE_REJECT = '수족관은 내 방에서 돌봐요.';
