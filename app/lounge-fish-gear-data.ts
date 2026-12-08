// 장비 깊이 (낚시 대확장 FX8, handover/design/design-fishing-expansion-2026-12.md
// §6): 루어 4종, 종별 표적 미끼, 대장간 찌 제작 (고요 찌·쌍둥이 찌 포함),
// 낚싯대 꾸미기. Leaf data (types, numbers, painted art) so lounge-items, the
// cloud engine and the UI can import it without the module cycle. The rules
// are in lounge-fish-gear.ts.
import { FISHING_GEAR_PAINTED } from './lounge-assets.ts';
import type { ItemDef } from './lounge-items.ts';
import { FX9_DECO_LOOK } from './lounge-fish-festival-fx9.ts';

// ---------------------------------------------------------------- 루어
export type LureId = 'lure-spinner' | 'lure-egi' | 'lure-jig' | 'lure-worm';
export const LURES: readonly LureId[] = ['lure-spinner', 'lure-egi', 'lure-jig', 'lure-worm'];
export const isLure = (s: unknown): s is LureId => typeof s === 'string' && (LURES as readonly string[]).includes(s);
/** Casts before a lure wears out (a lure is never used up by one cast, unlike bait). */
export const LURE_USES = 30;
export type LureDef = { id: LureId; name: string; note: string; price: number; /** 조합 장비 판매 단계 (guildGearTier) that opens it */ tier: number };
export const LURE_DEFS: Readonly<Record<LureId, LureDef>> = {
  'lure-spinner': { id: 'lure-spinner', name: '스피너', note: '쏜살같이 움직이는 물고기의 손맛이 쉬워져요', price: 1_500, tier: 1 },
  'lure-worm': { id: 'lure-worm', name: '웜', note: '배스·쏘가리류가 두 배 잘 물어요', price: 1_500, tier: 1 },
  'lure-egi': { id: 'lure-egi', name: '에기', note: '오징어·한치·주꾸미·꼴뚜기가 두 배 잘 물어요', price: 2_000, tier: 2 },
  'lure-jig': { id: 'lure-jig', name: '지그', note: '먼바다 대형어가 더 잘 물어요', price: 3_000, tier: 3 },
};
/** 에기: 두족류 ×2. */
export const EGI_FISH: readonly string[] = ['squid', 'mitre', 'webfoot', 'beka'];
export const EGI_WEIGHT = 2;
/** 웜: 배스·쏘가리류 ×2. */
export const WORM_FISH: readonly string[] = ['blackbass', 'mandarin', 'hwangssogari', 'kkeokji'];
export const WORM_WEIGHT = 2;
/** 지그: 먼바다 fish that grow to JIG_CM or more bite ×JIG_WEIGHT (legends and 대물 aside). */
export const JIG_CM = 80;
export const JIG_WEIGHT = 1.6;
/** 스피너: a darting fish's catch zone ×1.15 and gauge loss ×0.75 (stored in the setup, so the replay agrees). */
export const SPINNER_BAR = 1.15;
export const SPINNER_LOSS = 0.75;
/** At most this many lures bought per purchase. */
export const LURE_BUY_MAX = 5;

// ---------------------------------------------------------------- 표적 미끼 (종별)
/** The species bites this many times as often (the same weight as FX2's 조합 표적 미끼). */
export const TARGET_WEIGHT = 3;
/** Baits from one caught fish / one 어란 (the 어란 works for a species already in my 수첩). */
export const TARGET_PER_FISH = 3;
export const TARGET_PER_ROE = 2;
export const TARGET_ROE = 'roe';
/** Most baits of one species, and most species kept at once. */
export const TARGET_MAX = 30;
export const TARGET_KINDS = 12;
export const targetBaitName = (fishName: string) => `${fishName} 표적 미끼`;

// ---------------------------------------------------------------- 찌 (대장간)
export const TACKLE_CALM = 'tackle-calm';
export const TACKLE_TWIN = 'tackle-twin';
/** 고요 찌: the fish's wobble and the swell −40% (FightSetup.calm). */
export const CALM_CUT = 40;
/** 쌍둥이 찌: one more of the same fish this often (%) on a landed catch. */
export const TWIN_PCT = 8;
export type GearNeed = { item: string; n: number };
export type GearRecipe = { id: string; makes: string; name: string; needs: readonly GearNeed[]; /** guildGearTier needed */ tier: number };
export const GEAR_RECIPES: readonly GearRecipe[] = [
  { id: 'tackle-float', makes: 'tackle-float', name: '큰 찌', needs: [{ item: 'wood', n: 6 }, { item: 'copper', n: 2 }], tier: 0 },
  { id: 'tackle-trap', makes: 'tackle-trap', name: '덫 찌', needs: [{ item: 'stone', n: 6 }, { item: 'copper', n: 3 }], tier: 1 },
  { id: 'tackle-treasure', makes: 'tackle-treasure', name: '보물 찌', needs: [{ item: 'copper', n: 3 }, { item: 'gem', n: 1 }], tier: 1 },
  { id: TACKLE_CALM, makes: TACKLE_CALM, name: '고요 찌', needs: [{ item: 'hardwood', n: 2 }, { item: 'shell', n: 4 }, { item: 'copper', n: 4 }], tier: 2 },
  { id: TACKLE_TWIN, makes: TACKLE_TWIN, name: '쌍둥이 찌', needs: [{ item: 'copper', n: 6 }, { item: 'gem', n: 2 }, { item: 'shell', n: 6 }], tier: 3 },
];
export const GEAR_RECIPE_BY_ID: Readonly<Record<string, GearRecipe>> = Object.fromEntries(GEAR_RECIPES.map((r) => [r.id, r]));

// ---------------------------------------------------------------- 낚싯대 꾸미기
/** Rod and charm colours for each 꾸미기 (no effect on fishing). */
export type RodLook = { rod: string; charm: string };
export const ROD_DECO_LOOK: Readonly<Record<string, RodLook>> = {
  'deco-guild-charm': { rod: '#6b4a2e', charm: '#2f7dd1' },
  'deco-guild-gold': { rod: '#7a5a1c', charm: '#f2c230' },
  'deco-season-spring': { rod: '#8a6a52', charm: '#f6a9c4' },
  'deco-season-summer': { rod: '#3d6f8f', charm: '#4fc3e8' },
  'deco-season-autumn': { rod: '#7a4424', charm: '#e2672b' },
  'deco-season-winter': { rod: '#7e8fa3', charm: '#e8f4ff' },
  'deco-smelt-bell': { rod: '#5a6b7a', charm: '#c9d6e3' },
  'deco-ice-crown': { rod: '#4a7aa0', charm: '#9fe3ff' },
  ...FX9_DECO_LOOK,
  'deco-ach-steady': { rod: '#2e5a3e', charm: '#7fd08a' },
  'deco-ach-book': { rod: '#5a3e72', charm: '#c79bf0' },
  'deco-ach-regular': { rod: '#8a2e2e', charm: '#ff8a7a' },
};
/** 낚시 업적 (FX2) that hand out a 꾸미기, read from the achievements I already have. */
export const ACH_DECO: Readonly<Record<string, string>> = {
  'fx-perfect-50': 'deco-ach-steady',
  'fx-species-100': 'deco-ach-book',
  'fx-req-30': 'deco-ach-regular',
};
export const ACH_DECO_NAME: Readonly<Record<string, string>> = {
  'deco-ach-steady': '흔들림 없는 초록 매듭',
  'deco-ach-book': '수첩 보랏빛 방울',
  'deco-ach-regular': '단골의 붉은 술',
};
export const ROD_DEFAULT_LOOK: RodLook = { rod: '#6b4a2e', charm: '#e2433a' };

// ---------------------------------------------------------------- items
const tool = (id: string, name: string, note: string): ItemDef => ({ id, name, emoji: '', cat: 'tool', kind: 'tool', sell: 0, note });
export const GEAR_ITEMS: readonly ItemDef[] = [
  ...LURES.map((id) => tool(id, LURE_DEFS[id].name, `${LURE_DEFS[id].note} · 루어 칸 · ${LURE_USES}번`)),
  tool(TACKLE_CALM, '고요 찌', '물고기 흔들림과 너울이 40% 잔잔해져요 · 대장간'),
  tool(TACKLE_TWIN, '쌍둥이 찌', `${TWIN_PCT}% 확률로 같은 물고기를 한 마리 더 낚아요 · 대장간`),
];
/** Painted icons (ItemIcon). */
export const GEAR_ITEM_ART: Readonly<Record<string, string>> = {
  'lure-spinner': FISHING_GEAR_PAINTED['lure-spinner'],
  'lure-egi': FISHING_GEAR_PAINTED['lure-egi'],
  'lure-jig': FISHING_GEAR_PAINTED['lure-jig'],
  'lure-worm': FISHING_GEAR_PAINTED['lure-worm'],
  [TACKLE_CALM]: FISHING_GEAR_PAINTED['float-calm'],
  [TACKLE_TWIN]: FISHING_GEAR_PAINTED['float-twin'],
};
export const TARGET_ART = FISHING_GEAR_PAINTED['bait-target'];
export const ROE_BAIT_ART = FISHING_GEAR_PAINTED['bait-roe'];
export const ROD_CHARM_ART = FISHING_GEAR_PAINTED['rod-charm'];

// ---------------------------------------------------------------- actions
export type FishGearAction =
  /** Buy lures at the fishing counter (항구 어시장, or 등불 잡화점 before the harbor opens). */
  | { kind: 'lureBuy'; item: string; n?: number; at: string }
  /** Put a lure from the bag in the lure slot (null: take it off; an unused one goes back). */
  | { kind: 'lureSet'; item: string | null }
  /** Make 표적 미끼 for a species from one fish of it or one 어란. */
  | { kind: 'targetMake'; fish: string; from: 'fish' | 'roe' }
  /** Put a species' 표적 미끼 on the hook for the next casts without other bait (null: none). */
  | { kind: 'targetArm'; fish: string | null }
  /** Make a float at the 대장간. */
  | { kind: 'gearCraft'; recipe: string; at: string }
  /** Choose the 낚싯대 꾸미기 (null: plain rod). */
  | { kind: 'rodDeco'; deco: string | null };
export const FISH_GEAR_ACTION_KINDS = ['lureBuy', 'lureSet', 'targetMake', 'targetArm', 'gearCraft', 'rodDeco'] as const;
export const isFishGearAction = (a: unknown): a is FishGearAction =>
  !!a && typeof a === 'object' && (FISH_GEAR_ACTION_KINDS as readonly string[]).includes((a as { kind?: unknown }).kind as string);
