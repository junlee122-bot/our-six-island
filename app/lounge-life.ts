// "범타듀의 하루" life engine: farming, fruit, selling/buying, guestbook,
// mail and status text. Pure functions with injected `now`; the Edge function
// (lounge-cloud-engine.ts) stores the result in `world.life`. Safe to import in
// the client for catalog data and helpers (no room or chess imports).
import {
  grantBeom,
  spendBeom,
  kstDay,
  nextKstMidnight,
  type LoungeLedger,
} from './lounge-economy.ts';
import { hash32, seasonOf, type Season } from './lounge-calendar.ts';
import { isActor } from './lounge-roster.ts';
import { GROW_WET, legacyWet, soilGrowth, soilReadyAt, soilWetBy, tilledMask } from './lounge-farm-soil.ts';
import { cleanText, hasUnsafeText, textLength } from './text-clean.ts';
import { ITEM_BY_ID, isItemId, PLUS_ACTION_KINDS } from './lounge-items.ts';
import { craftTargetKey, readCraftTargets, type CraftTarget } from './lounge-craft-tracker.ts';
import { communityOrderAction, communityOrdersView, readCommunityOrders, type CommunityOrderAction, type CommunityOrdersExt, type CommunityOrdersView } from './lounge-community-orders.ts';
import { gatheringAction, gatheringsView, readGatherings, type GatheringAction, type GatheringsExt, type GatheringsView } from './lounge-gatherings.ts';
// Cycle-safe: lounge-life-plus.ts imports this module back, so neither module
// may use the other's bindings at the top level (only inside functions).
import {
  farmSizeOf,
  plusAction,
  plusView,
  readLifeExt,
  afterCoreAction,
  plantSpeed,
  villageGrowSpeed,
  demandSold,
  noteDemand,
  sellTotal,
  sellUnit,
  demandSoft,
  soldBeomToday,
  bump,
  addCropQ,
  cropQCount,
  takeCrop,
  invCount,
  addInv,
  onGift,
  shopSaleAmount,
  type LifeExt,
  type PlusAction,
  type PlusView,
  type PlusMe,
} from './lounge-life-plus.ts';
import { SOCIAL_ACTION_KINDS } from './lounge-social-defs.ts';
// 텃밭 확장: static data (leaf) and the farm engine (same cycle rule: functions only).
import {
  CORE_TILES,
  FARM_ACTION_KINDS,
  GRID_TILES,
  IMPROVED_GOLD_PTS,
  LEGACY_SIZES,
  NEW_CROP_IDS,
  NEW_CROP_INFO,
  STAR_CHANCE,
  STAR_MULT,
  legacyTile,
  tileOpen,
  tileSeed,
  tileBed,
  type NewCrop,
} from './lounge-farm-data.ts';
import { basketExtra, smithTier } from './lounge-stage3-data.ts';
import { CAN_FORGE_REACH, reachTiles, soilWater, trellisOver } from './lounge-farm-soil.ts';
import {
  farmAction,
  farmsPublic,
  farmXView,
  fairView,
  fixtureAt,
  giantBeds,
  giantChance,
  growthStage,
  harvestFarm,
  projectFarms,
  readFarmExt,
  settleFarm,
  shadeFor,
  sprinklerCovering,
  syncSprinklers,
  witherAt,
  farmSheltered,
  frostCovered,
  improvedSeeds,
  spendImprovedSeed,
  type FairView,
  type FarmAction,
  type FarmExt,
  type FarmXView,
} from './lounge-farm.ts';
// 성장 P1 (skills, blacksmith, 마을 개척): same cycle rule as lounge-life-plus.
import { GROWTH_ACTION_KINDS, XP } from './lounge-growth-data.ts';
import {
  VENUE_ACTION_KINDS,
  readVenues,
  venueAction,
  venuesView,
  type VenueAction,
  type VenueExt,
  type VenueUpgradeView,
} from './lounge-venue-upgrades.ts';
import {
  gainXp,
  growthAction,
  growthChance,
  growthMods,
  growthNeedsSettle,
  growthView,
  readGrowth,
  settleResearch,
  toolTier,
  touchGrowth,
  type GrowthAction,
  type GrowthExt,
  type GrowthView,
} from './lounge-growth.ts';
import { socialAction, socialView, type SocialAction, type SocialView } from './lounge-life-social.ts';
// 낚시 업그레이드: same cycle rule; the action kinds come from the leaf data module.
import { ANGLING_ACTION_KINDS } from './lounge-fish-data.ts';
import { anglingAction, anglingView, readAngling, type AnglingAction, type AnglingExt, type AnglingView } from './lounge-fish-engine.ts';
// 먼바다 낚싯배 (design-sea-fishing.md): same cycle rule; the action kinds come from the leaf data module.
import { VOYAGE_ACTION_KINDS, type VoyageAction } from './lounge-voyage-data.ts';
import { readVoyage, voyageAction, voyageView, type VoyageExt, type VoyageView } from './lounge-voyage.ts';
// 함께 하는 낚시 (FX3): 유리병 편지, 배 위 목격, 협동 대물 and 모임 기록 views (lounge-fish-together.ts).
import { fishxAction, fishxView, readFishx, type FishxExt, type FishxView } from './lounge-fish-together.ts';
import { FISHX_ACTION_KINDS, type FishxAction } from './lounge-fish-together-data.ts';
// 보여 주는 수집 (FX4): 수족관 and 어탁 (lounge-fish-aqua.ts).
import { aquaAction, aquaView, readAqua, registerGuildAquariumBonus, type AquaExt, type AquaView } from './lounge-fish-aqua.ts';
import { AQUA_ACTION_KINDS, type AquaAction } from './lounge-fish-aqua-data.ts';
// 낚시 FX5: 얼음 구멍, 낚시 축제 (lounge-fish-season.ts).
// 낚시 FX2: 낚시조합 등급·의뢰·가붕 입문·낚시 업적 (lounge-fish-guild.ts).
import { fishGuildAction, fishGuildView, guildAquariumBonus, noteGuildBottleReply, readFishGuild, settleGuild, type FishGuildExt, type FishGuildView } from './lounge-fish-guild.ts';
// FX4 수족관 칸 + FX2 조합 등급 보너스 (both modules load here, so neither imports the other).
registerGuildAquariumBonus(guildAquariumBonus);
import { FISH_GUILD_ACTION_KINDS, type FishGuildAction } from './lounge-fish-guild-data.ts';
// 낚시 FX6: 전설 사냥 (소문 → 흔적 → 결전; no actions of its own, lounge-fish-legend.ts).
import { fishLegendView, readFishLegend, type FishLegendExt, type FishLegendView } from './lounge-fish-legend.ts';
// 낚시 FX8: 루어·표적 미끼·대장간 찌·낚싯대 꾸미기 (lounge-fish-gear.ts).
import { fishGearAction, fishGearView, readFishGear, type FishGearExt, type FishGearView } from './lounge-fish-gear.ts';
import { FISH_GEAR_ACTION_KINDS, type FishGearAction } from './lounge-fish-gear-data.ts';
// 낚시 FX7: 여섯섬 항로 배, 표류물 (lounge-fish-waters.ts).
import { FISH_WATERS_ACTION_KINDS, fishWatersAction, fishWatersView, readFishWaters, type FishWatersAction, type FishWatersExt, type FishWatersView } from './lounge-fish-waters.ts';
import { FISH_SEASON_ACTION_KINDS, fishSeasonAction, fishSeasonView, readFishSeason, settleFishSeason, type FishSeasonAction, type FishSeasonExt, type FishSeasonView } from './lounge-fish-season.ts';
// 무드(기분): same cycle rule (functions only); the action kinds come from the leaf data module.
import { MOOD_ACTION_KINDS } from './lounge-mood-data.ts';
import {
  moodAction,
  moodAfterLifeAction,
  moodBeforeLifeAction,
  moodHarvestQuality,
  moodView,
  readMood,
  type MoodAction,
  type MoodExt,
  type MoodView,
} from './lounge-mood.ts';
// 마을 확장 2단계: same cycle rule; the action kinds come from the leaf data module.
import { TOWN_ACTION_KINDS, type TownAction } from './lounge-town-data.ts';
import { townAction, townView, type TownView } from './lounge-town.ts';
import { STAGE3_ACTION_KINDS, type Stage3Action } from './lounge-stage3-data.ts';
import { stage3Action, stage3View, type Stage3View } from './lounge-stage3.ts';
// 가게 나누기 · 음식 (design-food-and-shops.md): where goods are bought, 함께 먹기.
import { isShopId, shopOffer, type ShopId } from './lounge-shops.ts';
import { foodAfterAction } from './lounge-food.ts';
// 주민 동행 (design-npc-companion.md): invite, the bond, effects after an action.
import { COMPANION_ACTION_KINDS } from './lounge-companion-data.ts';
import { companionAction, companionAfterAction, companionView, readCompanions, settleCompanion, type CompanionAction, type CompanionExt, type CompanionView } from './lounge-companion.ts';
import { districtsView, settleDistrictUnlocks, type DistrictsView } from './lounge-district-unlocks.ts';
// 우리 농장 F3: facility sites, the 공동 밭 (same cycle rule; kinds from the leaf data module).
import { SITE_ACTION_KINDS } from './lounge-farm-sites-data.ts';
import { farmSitesView, legacyShelter, readFarmCommons, siteAction, type FarmSitesExt, type FarmSitesView, type SiteAction } from './lounge-farm-sites.ts';
import { settleBirthdayNews } from './lounge-birthday.ts';
// 시간 체계 P1: 나의 하루 and 하루 마감 (lounge-myday.ts).
import { endDayAction, myDayView, noteActive, readMyDay, type MyDayExt, type MyDayView } from './lounge-myday.ts';
// 우리 농장 F4: the farm's barn and coop (lounge-farm-barn.ts).
import { BARN_ACTION_KINDS, type BarnAction } from './lounge-farm-barn-data.ts';
import { barnAction, barnView, type BarnView } from './lounge-farm-barn.ts';

/** Base crops (all seasons) first, then the seasonal crops of the life expansion. */
export type Crop =
  | 'carrot'
  | 'tomato'
  | 'pumpkin'
  | 'strawberry'
  | 'potato'
  | 'spinach'
  | 'corn'
  | 'watermelon'
  | 'sweetpotato'
  | 'cabbage'
  /** 텃밭 확장: 16 seasonal crops (lounge-farm-data.ts). */
  | NewCrop;
export const BASE_CROPS: Crop[] = ['carrot', 'tomato', 'pumpkin', 'strawberry'];
export const CROPS: Crop[] = [
  ...BASE_CROPS,
  'potato',
  'spinach',
  'corn',
  'watermelon',
  'sweetpotato',
  'cabbage',
  ...NEW_CROP_IDS,
];
const MIN = 60_000,
  HOUR = 3_600_000;
/*
 * Economy (documented in GAME_PROGRESS / POLISH-B / LIFE-A notes; tests pin it):
 * - Start 100,000범, daily grant 3,000범, table stakes ~10,000범.
 * - Profit per hour of the starting 6-tile farm, all watered (growth × 0.6),
 *   at full price, rises with the crop's length, so the "twice a day" rhythm
 *   (long crops) beats clicking carrots every few minutes: carrot 2,000/h <
 *   tomato 2,800/h < pumpkin ~4,300/h ≈ strawberry ~4,400/h (per 6 tiles).
 *   우리 농장 fields open 24, then 48 and 80 tiles (FARM_SIZES); the daily sell
 *   cap and the demand curve below stay, so a bigger field feeds machines,
 *   the fair, bundles and gifts more than the wallet: six strawberries fetch
 *   ~18,000범, not 27,000.
 * - The four base crops grow in every season (old bags stay useful). The six
 *   seasonal crops grow only in their seasons (or anywhere once the village
 *   greenhouse is restored) and land in the same 3,000–5,400/h band; corn
 *   regrows twice after the first harvest.
 * - ECON-2 (demand curves): every crop, fruit and item has its own daily
 *   demand. The k-th unit of the same thing sold today pays
 *   unit × max(DEMAND_FLOOR, 0.5^(k / half-life)), recovering at KST midnight
 *   (lounge-life-plus.ts demandMult). Selling a mix pays; one crop in bulk
 *   soon drops below its seed price. Seasonal crops pay +10% in season.
 *   Past MARKET_SOFT범 of sales in a day everything tapers (marketMult).
 *   SELL_CAP_PER_DAY is now only a safety ceiling. Quality: silver ×1.25, gold ×1.5.
 *   Fish (2026-10-02): 4 of a species a day at the full price, and neither
 *   the market saturation nor the cap; their 범 stay out of life.sold.
 * - Sinks: trophies need a harvest milestone *and* 20k–150k범, palettes come
 *   in tiers (30k → 80k → 150k), seed bundles. All unlocks ≈ 580,000범.
 *   The life expansion adds furniture (5k–40k each), fertilizer, farm
 *   expansion (150k + 400k), rod upgrades (30k + 120k) and the shared village
 *   bundles (1.6M범 in 범 slots) — see lounge-life-plus.ts.
 */
export type CropInfo = {
  name: string;
  growMs: number;
  seed: number;
  sell: number;
  emoji: string;
  /** Seasons it can be planted in (absent = every season). */
  seasons?: readonly Season[];
  /** Regrows after harvest: time to the next harvest and total harvests. */
  regrow?: { ms: number; harvests: number };
  /** Grows up a stake and shades the tile behind it (텃밭 확장). */
  trellis?: true;
  /** 덩굴 작물: planted only under a 덩굴 시렁 (우리 농장 F2, farm Lv5). */
  vine?: true;
};
/**
 * The catalog below is written in the old "unwatered" times; wet soil (F2)
 * grows a crop only while it is wet and every time is GROW_WET (0.6×) of
 * these, so a crop watered every day comes up exactly as fast as a watered
 * one did before (lounge-farm-soil.ts).
 */
const RAW_CROP_INFO: Record<Crop, CropInfo> = {
  carrot: { name: '당근', growMs: 30 * MIN, seed: 100, sell: 200, emoji: '🥕' },
  tomato: { name: '토마토', growMs: HOUR, seed: 200, sell: 480, emoji: '🍅' },
  pumpkin: { name: '호박', growMs: 3 * HOUR, seed: 500, sell: 1_800, emoji: '🎃' },
  strawberry: {
    name: '딸기',
    growMs: 8 * HOUR,
    seed: 1_000,
    sell: 4_500,
    emoji: '🍓',
  },
  potato: { name: '감자', growMs: 2 * HOUR, seed: 300, sell: 900, emoji: '🥔', seasons: ['spring'] },
  spinach: {
    name: '시금치',
    growMs: 4 * HOUR,
    seed: 600,
    sell: 2_200,
    emoji: '🥬',
    seasons: ['winter', 'spring'],
  },
  corn: {
    name: '옥수수',
    growMs: 6 * HOUR,
    seed: 800,
    sell: 2_400,
    emoji: '🌽',
    seasons: ['summer', 'autumn'],
    regrow: { ms: 3 * HOUR, harvests: 3 },
  },
  watermelon: {
    name: '수박',
    growMs: 12 * HOUR,
    seed: 2_000,
    sell: 8_000,
    emoji: '🍉',
    seasons: ['summer'],
  },
  sweetpotato: {
    name: '고구마',
    growMs: 6 * HOUR,
    seed: 700,
    sell: 3_000,
    emoji: '🍠',
    seasons: ['autumn'],
  },
  cabbage: {
    name: '배추',
    growMs: 8 * HOUR,
    seed: 1_000,
    sell: 3_600,
    emoji: '🥬',
    seasons: ['autumn', 'winter'],
  },
  ...NEW_CROP_INFO,
};
export const CROP_INFO: Record<Crop, CropInfo> = Object.fromEntries(
  Object.entries(RAW_CROP_INFO).map(([id, info]) => [
    id,
    {
      ...info,
      growMs: Math.round(info.growMs * GROW_WET),
      ...(info.regrow ? { regrow: { ...info.regrow, ms: Math.round(info.regrow.ms * GROW_WET) } } : {}),
    },
  ]),
) as Record<Crop, CropInfo>;
/** Whether a crop can be planted in a season (base crops: always). */
export const cropInSeason = (crop: Crop, season: Season) =>
  !CROP_INFO[crop].seasons || CROP_INFO[crop].seasons!.includes(season);
/** Quality stars: 0 normal, 1 silver, 2 gold, 3 별빛 (텃밭 확장; only with 별빛 비료). */
export type Quality = 0 | 1 | 2 | 3;
export const QUALITIES: readonly Quality[] = [0, 1, 2, 3];
export const isQuality = (q: unknown): q is Quality => q === 0 || q === 1 || q === 2 || q === 3;
export const QUALITY_MULT: Record<Quality, number> = { 0: 1, 1: 1.25, 2: 1.5, 3: STAR_MULT };
export const QUALITY_NAME: Record<Quality, string> = { 0: '', 1: '은별', 2: '금별', 3: '별빛' };
/** Fertilizer level on a plot: 1 비료, 2 고급 비료, 3 별빛 비료. */
export type FertLevel = 1 | 2 | 3;
/** [gold below, silver below] out of 100 per fertilizer level (level 3: 별빛 first, see plotQuality). */
export const QUALITY_ODDS: Record<0 | FertLevel, [number, number]> = {
  0: [5, 25],
  1: [15, 50],
  2: [35, 80],
  3: [55, 90],
};
/** Deluxe fertilizer growth bonus (percent faster). */
export const DELUXE_SPEED = 10;
export const MAX_SPEED = 40;
export const FRUIT_SELL = 150;
/** 우리 농장: a field starts with 24 open tiles (6 × 4 of its 12 × 10 grid). */
export const PLOTS_PER_USER = 24;
/** Field sizes: 24 tiles, expandable to 48, 80 and (F5, farm Lv10) 120 (see FARM_EXPAND_PRICE). */
export const FARM_SIZES = [24, 48, 80, 120] as const;
export type FarmSize = (typeof FARM_SIZES)[number];
export const FRUIT_TREES = [
  'tree-1',
  'tree-2',
  'tree-3',
  'tree-4',
  'tree-5',
  'tree-6',
] as const;
export type FruitTree = (typeof FRUIT_TREES)[number];
export const FRUIT_COOLDOWN_MS = 6 * HOUR;
/** 재능 열매 털기: the village trees refill 20% sooner for me. */
const fruitCooldown = (mods: { fruitFast: number }) => Math.round(FRUIT_COOLDOWN_MS * (1 - Math.min(0.9, mods.fruitFast)));
/** Safety ceiling of 범 from selling per KST day (demand curves do the pacing). */
export const SELL_CAP_PER_DAY = 100_000;
export const GUESTBOOK_MAX = 30;
export const GUESTBOOK_TEXT_MAX = 80;
export const MAIL_MAX = 30;
export const MAIL_TEXT_MAX = 80;
export const STATUS_TEXT_MAX = 40;
export const TEXT_COOLDOWN_MS = 3_000;
export const SELL_MAX_N = 999;
export const BUY_MAX_N = 20;
export const GIFT_MAX_N = 99;
const BAG_MAX = 99_999;
const MAX_USERS = 16;
export const STARTER_SEEDS: Partial<Record<Crop, number>> = {
  carrot: 3,
  tomato: 2,
};

/** What a milestone counts: harvested crops or picked fruit. */
export type HarvestKind = Crop | 'fruit';
export const HARVEST_KINDS: HarvestKind[] = [...CROPS, 'fruit'];
export type ShopItem = {
  id: string;
  name: string;
  price: number;
  kind: 'seed' | 'bundle' | 'trophy' | 'palette';
  crop?: Crop;
  /** Seeds per purchase ('bundle' only). */
  seeds?: number;
  /** Harvest milestone that must be reached before buying. */
  requires?: { kind: HarvestKind; n: number };
  /** Another unlock that must be owned first (palette tiers). */
  after?: string;
  /** A village flag (마을 공사) that must exist first. */
  flag?: string;
  description: string;
};
/** Korean thousands format without importing UI helpers into the engine. */
const beom = (n: number) => n.toLocaleString('en-US') + '범';
/** Wet-soil grow time as 시간·분 ("1시간 48분"). */
const growText = (crop: Crop) => {
  const minutes = Math.round(CROP_INFO[crop].growMs / MIN),
    h = Math.floor(minutes / 60),
    m = minutes % 60;
  return h ? (m ? `${h}시간 ${m}분` : `${h}시간`) : `${m}분`;
};
const trophy = (
  id: string,
  name: string,
  price: number,
  kind: HarvestKind,
  n: number,
): ShopItem => ({
  id,
  name,
  price,
  kind: 'trophy',
  requires: { kind, n },
  description: `내 방에 놓는 희귀 소품 · ${kind === 'fruit' ? '과일' : CROP_INFO[kind].name} ${n}개를 ${kind === 'fruit' ? '따면' : '수확하면'} 살 수 있어요`,
});
/** Seed bundles: six seeds (one full bed) at 10% off. */
export const BUNDLE_SEEDS = 6;
export const SHOP: ShopItem[] = [
  ...CROPS.map(
    (crop): ShopItem => ({
      id: 'seed-' + crop,
      name: CROP_INFO[crop].name + ' 씨앗',
      price: CROP_INFO[crop].seed,
      kind: 'seed',
      crop,
      description: `물 준 흙에서 ${growText(crop)} 뒤 수확 · ${beom(CROP_INFO[crop].sell)}에 팔려요${CROP_INFO[crop].vine ? ' · 덩굴 시렁 아래에 심어요' : ''}`,
    }),
  ),
  ...(['pumpkin', 'strawberry', 'legendarytomato'] as const).map(
    (crop): ShopItem => ({
      id: 'bundle-' + crop,
      name: CROP_INFO[crop].name + ' 씨앗 꾸러미',
      price: Math.round((CROP_INFO[crop].seed * BUNDLE_SEEDS * 0.9) / 10) * 10,
      kind: 'bundle',
      crop,
      seeds: BUNDLE_SEEDS,
      description: `밭 한 판(${BUNDLE_SEEDS}칸)을 10% 싸게 · 씨앗 ${BUNDLE_SEEDS}개`,
    }),
  ),
  trophy('trophy-carrot', '황금 당근 트로피', 20_000, 'carrot', 30),
  trophy('trophy-tomato', '루비 토마토 트로피', 40_000, 'tomato', 30),
  trophy('trophy-pumpkin', '대왕 호박 트로피', 80_000, 'pumpkin', 24),
  trophy('trophy-strawberry', '별빛 딸기 트로피', 150_000, 'strawberry', 24),
  trophy('fruit-basket', '과일 바구니', 30_000, 'fruit', 40),
  {
    id: 'palette-pastel',
    name: '파스텔 팔레트',
    price: 30_000,
    kind: 'palette',
    description: '머리색에 파스텔 색 한 줄이 더 생겨요',
  },
  {
    id: 'palette-neon',
    name: '네온 팔레트',
    price: 80_000,
    kind: 'palette',
    after: 'palette-pastel',
    description: '머리색에 네온 색 한 줄 · 파스텔 팔레트 다음 단계',
  },
  {
    id: 'palette-sunset',
    name: '노을 팔레트',
    price: 150_000,
    kind: 'palette',
    after: 'palette-neon',
    description: '머리색에 노을빛 한 줄 · 네온 팔레트 다음 단계',
  },
  {
    id: 'palette-pearl',
    name: '진주 팔레트',
    price: 250_000,
    kind: 'palette',
    after: 'palette-sunset',
    description: '은은한 진줏빛 한정 염색 · 노을 팔레트 다음 단계',
  },
  {
    id: 'palette-aurora',
    name: '오로라 팔레트',
    price: 500_000,
    kind: 'palette',
    after: 'palette-pearl',
    description: '오로라빛 명품 염색 · 진주 팔레트 다음 단계',
  },
  {
    id: 'palette-fountain',
    name: '분수 물빛 팔레트',
    price: 300_000,
    kind: 'palette',
    flag: 'plaza',
    description: '광장 대분수 물빛 염색 · 마을 공사 “광장 대분수”가 끝나면 열려요',
  },
];
export const SHOP_BY_ID: Record<string, ShopItem> = Object.fromEntries(
  SHOP.map((s) => [s.id, s]),
);
export const UNLOCK_IDS = SHOP.filter(
  (s) => s.kind === 'trophy' || s.kind === 'palette',
).map((s) => s.id);
export const PALETTES: Record<
  | 'palette-pastel'
  | 'palette-neon'
  | 'palette-sunset'
  | 'palette-pearl'
  | 'palette-aurora'
  | 'palette-fountain',
  string[]
> = {
  'palette-pastel': ['#f7c6d9', '#c9e4f5', '#d7f2c8', '#fff1b8', '#e3d4f7'],
  'palette-neon': ['#ff2e88', '#00e5ff', '#39ff14', '#ffe600', '#b026ff'],
  'palette-sunset': ['#ff7e5f', '#feb47b', '#c94b4b', '#7b4397', '#f9d423'],
  'palette-pearl': ['#f4efe6', '#e8dfd3', '#dcd6e4', '#efe2e6', '#d9e4e2'],
  'palette-aurora': ['#3ee0b0', '#5a8dee', '#9b6cf0', '#e46fd2', '#1c2f5e'],
  'palette-fountain': ['#8fd0e6', '#5fb7d4', '#bfe8f2', '#3f8fb0', '#e6f7fb'],
};
/** Why an unlock cannot be bought yet (null = buyable apart from 범). */
export function shopLock(
  item: ShopItem,
  owned: readonly string[],
  harvested: Partial<Record<HarvestKind, number>>,
  flags: readonly string[] = [],
): string | null {
  if (item.flag && !flags.includes(item.flag))
    return '마을 공사가 끝나면 열려요';
  if (item.after && !owned.includes(item.after))
    return `${SHOP_BY_ID[item.after]?.name ?? '이전 단계'}부터 사야 해요`;
  if (item.requires) {
    const have = harvested[item.requires.kind] ?? 0;
    if (have < item.requires.n) {
      const what =
        item.requires.kind === 'fruit' ? '과일' : CROP_INFO[item.requires.kind].name;
      return `${what} ${have}/${item.requires.n}개 ${item.requires.kind === 'fruit' ? '땀' : '수확'}`;
    }
  }
  return null;
}

export type Plot = {
  crop: Crop | null;
  plantedAt: number;
  /** 우리 농장 F2: tilled soil (a crop's tile always is; it stays tilled after the harvest). */
  t?: 1;
  /** F2 wet soil: growth (ms) by `wetUntil` (lounge-farm-soil.ts). */
  wetMs?: number;
  /** F2 wet soil: when the last hand watering dries out (06:00 KST). */
  wetUntil?: number;
  /** F2: under a sprinkler since then. */
  sp?: number;
  /** Fertilizer level (quality odds; deluxe also grows faster; 3 = 별빛 비료). */
  fert?: FertLevel;
  /** 텃밭 확장: 성장 촉진제 given (its speed is already in `speed`). */
  sg?: 1;
  /** 텃밭 확장: 보습 흙 (wet at once and on every regrow). */
  rs?: 1;
  /** 텃밭 확장: % slower (shade of a trellis crop in front, set at planting). */
  sl?: number;
  /** 텃밭 확장: an empty tile still showing the crop that withered there. */
  dead?: Crop;
  /** Percent faster growth (deluxe fertilizer, 초록 손 buff), ≤ MAX_SPEED. */
  speed?: number;
  /** Harvests already taken from a regrowing crop. */
  n?: number;
  /** 성장: gold-star chance +%p from the planter's hoe and farming (set at planting). */
  g?: number;
  /** 우리 농장 F5: planted from an improved seed (품종 개량소): more gold, giant beds twice as likely. */
  iv?: 1;
};
export type Bag = {
  seeds: Record<Crop, number>;
  produce: Record<Crop, number>;
  fruit: number;
};
export type GuestEntry = { from: string; actor: number; text: string; at: number };
export type Gift =
  | { kind: 'produce'; crop: Crop; n: number }
  | { kind: 'fruit'; n: number }
  /** Life-expansion items (fish, bugs, forage, dishes, materials). */
  | { kind: 'item'; item: string; n: number };
export type MailItem = {
  id: string;
  from: string;
  actor: number;
  text: string;
  sticker?: string;
  gift?: Gift;
  at: number;
  read: boolean;
};
export type LifeState = {
  /**
   * 우리 농장 fields: in memory the whole 12 × 10 grid (GRID_TILES plots, index
   * by lounge-farm-data tileRC); stored sparse as { tile: plot } (packLife), and old
   * 6 / 9 / 12-plot yards are moved into the top-left block on read.
   */
  farms: Record<string, Plot[]>;
  bag: Record<string, Bag>;
  fruitPickedAt: Record<string, Record<string, number>>;
  unlocks: Record<string, string[]>;
  guestbook: Record<string, GuestEntry[]>;
  mail: Record<string, MailItem[]>;
  status: Record<string, { text: string; at: number }>;
  /** uid → actor for everyone who has used the life engine. */
  actors: Record<string, number>;
  /** 범 sold per user on a KST day (daily sell cap). */
  sold: Record<string, { day: number; amount: number }>;
  /** Last guestbook/mail/status write per user (3s rate limit). */
  lastText: Record<string, number>;
  /** Monotonic counter for unique ledger entry and mail ids. */
  seq: number;
  /**
   * Each member's room: who may walk in, and a revision the owner bumps after
   * saving decoration edits so visitors refetch the room. Optional in older worlds.
   */
  rooms?: Record<string, RoomState>;
  /** When each owner last opened their guestbook (entries after it are unread). */
  guestbookSeen?: Record<string, number>;
  /** Lifetime harvest/pick counts per user (trophy milestones). Optional. */
  harvested?: Record<string, Partial<Record<HarvestKind, number>>>;
} & LifeExt &
  GrowthExt &
  VenueExt &
  MoodExt &
  AnglingExt &
  FishSeasonExt &
  VoyageExt &
  FishxExt &
  AquaExt &
  FishGuildExt &
  FishLegendExt &
  FishGearExt &
  FishWatersExt &
  FarmExt &
  FarmSitesExt &
  MyDayExt &
  CompanionExt &
  CommunityOrdersExt &
  GatheringsExt;
export type RoomAccess = 'public' | 'friends' | 'closed';
export const ROOM_ACCESS_VALUES: readonly RoomAccess[] = ['public', 'friends', 'closed'];
export type RoomState = { access: RoomAccess; rev: number };
export type LifeAction =
  /** `improved`: plant 품종 개량소 seeds (lounge-farm.ts improvedSeeds) instead of shop seeds. */
  | { kind: 'plant'; plot: number; crop: Crop; improved?: boolean }
  /** 우리 농장 F2: grass → tilled soil (plot -1: the whole stage-1 field). */
  | { kind: 'till'; plot: number }
  | { kind: 'water'; plot: number }
  | { kind: 'harvest'; plot: number }
  | { kind: 'pick'; tree: string }
  /** `at`: the shop I stand at (농협 pays 100%); from the bag it is 85% (lounge-shops.ts). */
  | { kind: 'sell'; crop: Crop | 'fruit'; n: number; quality?: Quality; at?: ShopId }
  /** Seeds, bundles, 희귀 소품 and palettes, at the 등불 잡화점 (or the 농협's Sunday seeds). */
  | { kind: 'buy'; item: string; n?: number; at?: ShopId }
  | { kind: 'guestbook'; owner: number | string; text: string }
  | {
      kind: 'mail';
      to: number | string;
      text: string;
      sticker?: string;
      gift?: Gift;
    }
  | { kind: 'readMail'; id: string }
  | { kind: 'status'; text: string }
  /** Room access setting and/or "my room changed" revision bump (owner only). */
  | { kind: 'room'; access?: RoomAccess }
  /** The owner looked at their guestbook (clears the unread badge). */
  | { kind: 'readGuestbook' }
  /** Personal goals: update the server's current list atomically, without consuming anything. */
  | { kind: 'craftTarget'; op: 'pin' | 'remove' | 'quantity'; target: CraftTarget }
  | CommunityOrderAction
  | GatheringAction
  | PlusAction
  /** Friend NPC talk, my NPC lines, festivals, 마을 적응하기 (lounge-life-social.ts). */
  | SocialAction
  /** Skills, blacksmith, 마을 개척, material nodes (lounge-growth.ts). */
  | GrowthAction
  /** 가게 업그레이드 (lounge-venue-upgrades.ts). */
  | VenueAction
  /** 무드: snack, bed rest, bar drink, 촌장님 찻잔, sharing, 응원하기 (lounge-mood.ts). */
  | MoodAction
  /** 낚시 업그레이드: cast/hook/fight, tackle, crab pots, weekly cup (lounge-fish-engine.ts). */
  | AnglingAction
  /** 낚시 FX5: 얼음 끌로 구멍 뚫기 (lounge-fish-season.ts). */
  | FishSeasonAction
  /** 먼바다 낚싯배: board, come back, the dawn knock, 멀미약 (lounge-voyage.ts). */
  | VoyageAction
  /** 함께 하는 낚시 (FX3): bottles, 배 위 목격 (lounge-fish-together.ts). */
  | FishxAction
  /** 보여 주는 수집 (FX4): 수족관 넣기·꺼내기 (lounge-fish-aqua.ts). */
  | AquaAction
  /** 낚시 FX2: 낚시조합 의뢰 받기·보고 (lounge-fish-guild.ts). */
  | FishGuildAction
  /** 낚시 FX8: 루어·표적 미끼·찌 제작·낚싯대 꾸미기 (lounge-fish-gear.ts). */
  | FishGearAction
  /** 낚시 FX7: 여섯섬 항로 배 타기·돌아오기, 표류물 줍기 (lounge-fish-waters.ts). */
  | FishWatersAction
  /** 텃밭 확장: fixtures, machines, shipping bin, helping, 품평회 (lounge-farm.ts). */
  | FarmAction
  /** 우리 농장 F3: facility sites (build, fund, demolish, greenhouses, orchard) and the 공동 밭. */
  | SiteAction
  /** 시간 체계 P1: 하루 마감 at my bed (lounge-myday.ts; the cloud op 'endDay'). */
  | { kind: 'endDay' }
  /** 우리 농장 F4: animals to the farm, care there, the 사일로, 거름 and 퇴비 (lounge-farm-barn.ts). */
  | BarnAction
  /** 마을 확장 2단계: dawn auction, 농협 weekly notice, bakery, market-day stalls, reading club (lounge-town.ts). */
  | TownAction
  | Stage3Action
  /** 주민 동행: 같이 다닐래요? · 보내기 · 한 번뿐인 순간 (lounge-companion.ts). */
  | CompanionAction;
export const LIFE_ACTION_KINDS = [
  'plant',
  'till',
  'water',
  'harvest',
  'pick',
  'sell',
  'buy',
  'guestbook',
  'mail',
  'readMail',
  'status',
  'room',
  'readGuestbook',
  'craftTarget',
  'communityOrder',
  'gathering',
  ...PLUS_ACTION_KINDS,
  ...SOCIAL_ACTION_KINDS,
  ...GROWTH_ACTION_KINDS,
  ...VENUE_ACTION_KINDS,
  ...MOOD_ACTION_KINDS,
  ...ANGLING_ACTION_KINDS,
  ...FISH_SEASON_ACTION_KINDS,
  ...VOYAGE_ACTION_KINDS,
  ...FISHX_ACTION_KINDS,
  ...AQUA_ACTION_KINDS,
  ...FISH_GUILD_ACTION_KINDS,
  ...FISH_GEAR_ACTION_KINDS,
  ...FISH_WATERS_ACTION_KINDS,
  ...FARM_ACTION_KINDS,
  ...SITE_ACTION_KINDS,
  'endDay',
  ...BARN_ACTION_KINDS,
  ...TOWN_ACTION_KINDS,
  ...STAGE3_ACTION_KINDS,
  ...COMPANION_ACTION_KINDS,
] as const;
export const isLifeAction = (a: unknown): a is LifeAction =>
  !!a &&
  typeof a === 'object' &&
  (LIFE_ACTION_KINDS as readonly string[]).includes(
    (a as { kind?: unknown }).kind as string,
  );

export const LIFE_REJECT = {
  invalid: '요청을 처리할 수 없어요. 화면을 새로 고친 뒤 다시 시도해 주세요.',
  plot: '밭 칸을 확인해 주세요.',
  occupied: '이미 작물이 자라고 있는 칸이에요.',
  noSeed: '씨앗이 없어요. 상점에서 씨앗을 사 주세요.',
  empty: '비어 있는 칸이에요.',
  watered: '이미 물을 줬어요. 내일 아침 6시까지 촉촉해요.',
  grown: '이미 다 자랐어요. 수확해 주세요.',
  notReady: '아직 다 자라지 않았어요.',
  nothingReady: '수확할 작물이 없어요.',
  tree: '과일나무를 확인해 주세요.',
  treeWait: '이 나무의 과일은 아직 익지 않았어요. 나중에 다시 와 주세요.',
  notEnough: '가방에 그만큼 없어요.',
  sellCap: `오늘 팔 수 있는 한도(${SELL_CAP_PER_DAY.toLocaleString('en-US')}범)를 넘어요.`,
  noEmpty: '빈 칸이 없어요.',
  nothingToWater: '물을 줄 작물이 없어요.',
  locked: '아직 살 수 없는 물건이에요.',
  item: '상점에 없는 물건이에요.',
  shopHere: '가게에 가서 사 주세요. 씨앗과 비료는 시장 거리 등불 잡화점에 있어요.',
  shopItem: '이 가게에서는 팔지 않는 물건이에요.',
  owned: '이미 가지고 있는 물건이에요.',
  balance: '잔액이 부족해요.',
  text: '글자를 확인해 주세요.',
  textLong: '글이 너무 길어요.',
  textRate: '잠시 후에 다시 써 주세요.',
  friend: '아직 마을에 온 적 없는 친구예요.',
  self: '나에게는 편지를 보낼 수 없어요.',
  mail: '편지를 찾을 수 없어요.',
  sticker: '스티커를 확인해 주세요.',
  gift: '선물을 확인해 주세요.',
  season: '지금은 심을 수 없는 계절이에요.',
  rained: '비가 와서 이미 촉촉해요.',
  quality: '품질을 확인해 주세요.',
  fixture: '설비가 놓인 칸이에요.',
  wholeField: '밭이 넓어져서 한 번에 다 할 수는 없어요. 바라보는 칸부터 도구 범위만큼 가꿔요.',
  untilled: '아직 풀밭이에요. 괭이로 먼저 갈아 주세요.',
  tilled: '이미 갈아 둔 칸이에요.',
  noGrass: '갈 풀밭이 없어요.',
  vineOnly: '덩굴 작물은 덩굴 시렁 아래에만 심을 수 있어요.',
  trellisOnly: '덩굴 시렁 아래에는 덩굴 작물만 심어요.',
  sprinkled: '스프링클러가 물을 주고 있어요.',
  retaining: '보습 흙이라 늘 촉촉해요.',
} as const;
export class LifeError extends Error {
  status = 409;
}
function fail(message: string): never {
  throw new LifeError(message);
}

// ---------------------------------------------------------------- helpers
const UUID =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const safe = (n: unknown): n is number =>
  typeof n === 'number' && Number.isSafeInteger(n);
const time = (n: unknown) => (safe(n) && n >= 0 ? n : 0);
const count = (n: unknown) =>
  safe(n) && n >= 0 ? Math.min(n, BAG_MAX) : 0;
const isCrop = (c: unknown): c is Crop => CROPS.includes(c as Crop);
const actorValid = isActor;
const cropCounts = (): Record<Crop, number> =>
  Object.fromEntries(CROPS.map((c) => [c, 0])) as Record<Crop, number>;
const emptyPlot = (): Plot => ({ crop: null, plantedAt: 0 });
export const emptyBag = (): Bag => ({
  seeds: cropCounts(),
  produce: cropCounts(),
  fruit: 0,
});
const starterBag = (): Bag => {
  const bag = emptyBag();
  for (const crop of CROPS) bag.seeds[crop] = STARTER_SEEDS[crop] ?? 0;
  return bag;
};
export const emptyLife = (): LifeState => ({
  farms: {},
  bag: {},
  fruitPickedAt: {},
  unlocks: {},
  guestbook: {},
  mail: {},
  status: {},
  actors: {},
  sold: {},
  lastText: {},
  seq: 0,
});
/**
 * Text for guestbook/mail/status: trimmed, bounded, and REJECTED (not
 * silently changed) when it holds control/bidi characters or a lone surrogate.
 * Stored text is re-read with the shared lenient `cleanText` (text-clean.ts).
 */
export function lifeText(value: unknown, max: number, allowEmpty = false) {
  if (typeof value !== 'string') return fail(LIFE_REJECT.text);
  const text = value.trim().replace(/\s+/g, ' ');
  if (!text && !allowEmpty) return fail(LIFE_REJECT.text);
  if (hasUnsafeText(value.trim())) return fail(LIFE_REJECT.text);
  if (textLength(text) > max) return fail(LIFE_REJECT.textLong);
  return text;
}

// ---------------------------------------------------------------- growth
/** Growth time of this plot's current cycle (regrow cycles are shorter). */
export function plotGrowMs(plot: Plot) {
  if (!plot.crop) return 0;
  const info = CROP_INFO[plot.crop],
    base = (plot.n ?? 0) > 0 && info.regrow ? info.regrow.ms : info.growMs;
  return Math.ceil((base * (100 - Math.min(MAX_SPEED, plot.speed ?? 0) + (plot.sl ?? 0))) / 100);
}
/**
 * What keeps this crop's soil wet at `now` (hand, rain, sprinkler, 보습 흙),
 * or null when it is dry (lounge-farm-soil.ts soilWetBy).
 */
export function plotWetBy(plot: Plot, now: number) {
  return plot.crop ? soilWetBy(plot, now) : null;
}
/** Wet growth (ms) the crop has at `now`, at most its grow time. */
export function plotGrowth(plot: Plot, now: number) {
  return plot.crop ? soilGrowth(plot, now, plotGrowMs(plot)) : 0;
}
/**
 * When a planted crop is ripe (server clock), or null for an empty plot:
 * when it ripened, else when it will if its soil stays wet the way it is at
 * `now` (default: with the whole rain forecast); Infinity while it is dry
 * and waits for water (lounge-farm-soil.ts).
 */
export function plotReadyAt(plot: Plot, now = Infinity): number | null {
  if (!plot.crop) return null;
  return soilReadyAt(plot, plotGrowMs(plot), now);
}
/** Whether a growing crop wants water now (not ripe, soil dry). */
export const plotThirsty = (plot: Plot, now: number) => !!plot.crop && plotWetBy(plot, now) === null && now < plotReadyAt(plot, now)!;
/** Quality this plot will give at harvest (deterministic per planting). */
export function plotQuality(uid: string, index: number, plot: Plot): Quality {
  if (!plot.crop) return 0;
  const roll = hash32(`q:${uid}:${tileSeed(index)}:${plot.plantedAt}:${plot.crop}`) % 100,
    [gold, silver] = QUALITY_ODDS[plot.fert ?? 0],
    bonus = plot.g ?? 0;
  // 별빛 비료: the lowest rolls become 별빛 (farming/hoe bonus adds half).
  if (plot.fert === 3 && roll < STAR_CHANCE + Math.floor(bonus / 2)) return 3;
  return roll < gold + bonus ? 2 : roll < silver + bonus ? 1 : 0;
}
export function plotProgress(plot: Plot, now: number) {
  if (!plot.crop) return 0;
  const grow = plotGrowMs(plot);
  return grow <= 0 ? 1 : Math.min(1, plotGrowth(plot, now) / grow);
}
/** 0 = empty or just planted, 1 = sprout, 2 = growing, 3 = ready. */
export function plotStage(plot: Plot, now: number): 0 | 1 | 2 | 3 {
  if (!plot.crop) return 0;
  const p = plotProgress(plot, now);
  return p >= 1 ? 3 : p >= 2 / 3 ? 2 : p >= 1 / 3 ? 1 : 0;
}
/** Deterministic 1–3 fruit per pick (no RNG in the pure engine). */
function fruitYield(uid: string, tree: string, now: number, seq: number) {
  let h = 2166136261;
  for (const ch of `${uid}:${tree}:${now}:${seq}`) {
    h ^= ch.charCodeAt(0);
    h = Math.imul(h, 16777619);
  }
  return ((h >>> 0) % 3) + 1;
}

// ---------------------------------------------------------------- loading
/** A plot saved before wet soil (F2) still has `wateredAt` (null or a time). */
const legacyPlot = (value: unknown) => !!value && typeof value === 'object' && Object.hasOwn(value, 'wateredAt');
function readPlot(value: unknown): Plot {
  const p = (value ?? {}) as Partial<Plot> & { wateredAt?: unknown; w?: unknown };
  if (!isCrop(p.crop)) {
    if (isCrop(p.dead)) return { ...emptyPlot(), t: 1, dead: p.dead };
    return p.t === 1 ? { ...emptyPlot(), t: 1 } : emptyPlot();
  }
  const out: Plot = { crop: p.crop, plantedAt: time(p.plantedAt), t: 1 };
  if (p.fert === 1 || p.fert === 2 || p.fert === 3) out.fert = p.fert;
  if (p.sg === 1) out.sg = 1;
  if (p.rs === 1) out.rs = 1;
  if (safe(p.sl) && p.sl > 0) out.sl = Math.min(30, p.sl);
  if (safe(p.speed) && p.speed > 0) out.speed = Math.min(MAX_SPEED, p.speed);
  const regrow = CROP_INFO[p.crop].regrow;
  if (regrow && safe(p.n) && p.n > 0) out.n = Math.min(regrow.harvests - 1, p.n);
  if (safe(p.g) && p.g > 0) out.g = Math.min(40, p.g);
  if (p.iv === 1) out.iv = 1;
  if (legacyPlot(p)) {
    // Read-time migration (F2): the old save reads as already watered.
    const at = p.wateredAt === null || p.wateredAt === undefined ? null : time(p.wateredAt);
    Object.assign(out, legacyWet(out.plantedAt, at, plotGrowMs(out), safe(p.w) && p.w > 0 ? Math.min(30, p.w) : 0));
  } else if (safe(p.wetUntil) && p.wetUntil >= 0 && safe(p.wetMs) && p.wetMs >= 0) {
    out.wetMs = Math.min(p.wetMs, 400 * 86_400_000);
    out.wetUntil = p.wetUntil;
  }
  if (safe(p.sp) && p.sp >= 0) out.sp = p.sp;
  return out;
}
/**
 * A stored field → the full grid (read-time migration, design-our-farm.md §6):
 *  - sparse { "tile": plot } (how fields are stored now, packLife),
 *  - a full GRID_TILES array (in memory, or an unpacked write),
 *  - an old yard array of 6 / 9 / 12 plots (anything else counts as 6): old
 *    tile i lands on legacyTile(i), the field's top-left 3 × 4 block.
 * Idempotent: reading its own output (or packLife's) gives the same field.
 */
export function readField(f: unknown): Plot[] {
  const field = Array.from({ length: GRID_TILES }, emptyPlot);
  // Tilling (F2): the tiles a save from before it was already working stay tilled.
  let legacy: number[] = [];
  // A full grid (before F5's stage 4 it was the 80-tile 10 × 8 block, same tile numbers).
  if (Array.isArray(f) && (f.length === GRID_TILES || f.length === CORE_TILES)) {
    for (let i = 0; i < f.length; i++) field[i] = readPlot(f[i]);
    if (f.some(legacyPlot)) legacy = LEGACY_BLOCK;
  } else if (Array.isArray(f)) {
    const n = (LEGACY_SIZES as readonly number[]).includes(f.length) ? f.length : LEGACY_SIZES[0];
    for (let i = 0; i < n; i++) field[legacyTile(i)!] = readPlot(f[i]);
    legacy = LEGACY_BLOCK.slice(0, n);
  } else {
    const entries = Object.entries(obj(f)).slice(0, GRID_TILES * 2);
    for (const [k, p] of entries) {
      if (!/^\d{1,3}$/.test(k) || Number(k) >= GRID_TILES) continue;
      field[Number(k)] = readPlot(p);
    }
    if (entries.some(([, p]) => legacyPlot(p))) legacy = LEGACY_BLOCK;
  }
  for (const i of legacy) field[i].t = 1;
  return field;
}
/** The old yard's 12 tiles on the new field (lounge-farm-data legacyTile). */
const LEGACY_BLOCK: number[] = Array.from({ length: 12 }, (_, i) => legacyTile(i)!);
/** A field as stored: only tiles with something on them (tilled soil, a crop or a withered plant). */
export function packField(field: readonly Plot[]): Record<string, Plot> {
  const out: Record<string, Plot> = {};
  field.forEach((p, i) => {
    if (p.crop || p.dead || p.t) out[String(i)] = p;
  });
  return out;
}
/**
 * `life` as it is written to the world row: fields sparse (packField). Pure;
 * readLife(packLife(x)) equals readLife(x).
 */
export function packLife(life: LifeState): Omit<LifeState, 'farms'> & { farms: Record<string, Record<string, Plot>> } {
  return { ...life, farms: Object.fromEntries(Object.entries(life.farms).map(([uid, f]) => [uid, packField(readField(f))])) };
}
function readBag(value: unknown): Bag {
  const b = (value ?? {}) as Partial<Bag>,
    bag = emptyBag();
  for (const crop of CROPS) {
    bag.seeds[crop] = count(b.seeds?.[crop]);
    bag.produce[crop] = count(b.produce?.[crop]);
  }
  bag.fruit = count(b.fruit);
  return bag;
}
function readGift(value: unknown): Gift | undefined {
  const g = value as Partial<{ kind: string; crop: unknown; n: unknown }> | null;
  if (!g || typeof g !== 'object' || !safe(g.n) || g.n < 1 || g.n > GIFT_MAX_N)
    return;
  if (g.kind === 'fruit') return { kind: 'fruit', n: g.n };
  if (g.kind === 'produce' && isCrop(g.crop))
    return { kind: 'produce', crop: g.crop, n: g.n };
  const item = (g as { item?: unknown }).item;
  if (g.kind === 'item' && isItemId(item) && ITEM_BY_ID[item].kind !== 'tool')
    return { kind: 'item', item, n: g.n };
}
const obj = (v: unknown): Record<string, unknown> =>
  v && typeof v === 'object' && !Array.isArray(v)
    ? (v as Record<string, unknown>)
    : {};
function users<T>(
  value: unknown,
  read: (v: unknown) => T | undefined,
): Record<string, T> {
  const out: Record<string, T> = {};
  for (const [k, v] of Object.entries(obj(value)).slice(0, MAX_USERS * 2)) {
    if (!UUID.test(k) || Object.keys(out).length >= MAX_USERS) continue;
    const r = read(v);
    if (r !== undefined) out[k] = r;
  }
  return out;
}
/** Room access/revision per member; omitted when empty (older worlds stay equal). */
function guestbookSeenOf(value: unknown): { guestbookSeen?: Record<string, number> } {
  const seen = users(value, (t) => (safe(t) && t > 0 ? t : undefined));
  return Object.keys(seen).length ? { guestbookSeen: seen } : {};
}
function roomsOf(value: unknown): { rooms?: Record<string, RoomState> } {
  const rooms = users(value, (r) => {
    const x = obj(r);
    return ROOM_ACCESS_VALUES.includes(x.access as RoomAccess)
      ? { access: x.access as RoomAccess, rev: safe(x.rev) && x.rev >= 0 ? x.rev : 0 }
      : undefined;
  });
  return Object.keys(rooms).length ? { rooms } : {};
}
/**
 * Normalizes `world.life` (absent in older worlds → empty). Everything is
 * bounded so a corrupt or hostile value cannot grow the world row.
 */
export function readLife(value: unknown): LifeState {
  const v = obj(value);
  const entry = (e: unknown): GuestEntry | null => {
    const x = obj(e);
    if (typeof x.from !== 'string' || !UUID.test(x.from) || !actorValid(x.actor))
      return null;
    const text = cleanText(x.text, GUESTBOOK_TEXT_MAX);
    return text ? { from: x.from, actor: x.actor, text, at: time(x.at) } : null;
  };
  const mail = (e: unknown): MailItem | null => {
    const x = obj(e);
    if (
      typeof x.id !== 'string' ||
      !/^[A-Za-z0-9-]{1,64}$/.test(x.id) ||
      typeof x.from !== 'string' ||
      !UUID.test(x.from) ||
      !actorValid(x.actor)
    )
      return null;
    const gift = readGift(x.gift),
      sticker =
        typeof x.sticker === 'string' && /^[a-z0-9-]{1,24}$/.test(x.sticker)
          ? x.sticker
          : undefined;
    return {
      id: x.id,
      from: x.from,
      actor: x.actor,
      text: cleanText(x.text, MAIL_TEXT_MAX),
      ...(sticker ? { sticker } : {}),
      ...(gift ? { gift } : {}),
      at: time(x.at),
      read: x.read === true,
    };
  };
  return {
    farms: users(v.farms, readField),
    bag: users(v.bag, readBag),
    fruitPickedAt: users(v.fruitPickedAt, (t) => {
      const out: Record<string, number> = {};
      for (const tree of FRUIT_TREES) {
        const at = obj(t)[tree];
        if (safe(at) && at > 0) out[tree] = at;
      }
      return out;
    }),
    unlocks: users(v.unlocks, (u) =>
      Array.isArray(u)
        ? [...new Set(u.filter((id) => UNLOCK_IDS.includes(id)))]
        : [],
    ),
    guestbook: users(v.guestbook, (g) =>
      Array.isArray(g)
        ? g
            .slice(-GUESTBOOK_MAX)
            .map(entry)
            .filter((e): e is GuestEntry => !!e)
        : [],
    ),
    mail: users(v.mail, (m) =>
      Array.isArray(m)
        ? m
            .slice(-MAIL_MAX)
            .map(mail)
            .filter((e): e is MailItem => !!e)
        : [],
    ),
    status: users(v.status, (s) => {
      const x = obj(s),
        text = cleanText(x.text, STATUS_TEXT_MAX);
      return text ? { text, at: time(x.at) } : undefined;
    }),
    actors: users(v.actors, (a) => (actorValid(a) ? a : undefined)),
    sold: users(v.sold, (s) => {
      const x = obj(s);
      return safe(x.day) && safe(x.amount) && x.amount >= 0
        ? { day: x.day, amount: x.amount }
        : undefined;
    }),
    lastText: users(v.lastText, (t) => (safe(t) && t > 0 ? t : undefined)),
    seq: safe(v.seq) && v.seq >= 0 ? v.seq : 0,
    ...roomsOf(v.rooms),
    ...guestbookSeenOf(v.guestbookSeen),
    ...harvestedOf(v.harvested),
    ...readLifeExt(v),
    ...readGrowth(v.growth),
    ...readVenues(v.venues),
    ...readMood(v.mood),
    ...readAngling(v.angling),
    ...readFishSeason(v.fishSeason),
    ...readVoyage(v.voyage),
    ...readFishx(v.fishx),
    ...readAqua(v.aqua),
    ...readFishGuild(v.fishGuild),
    ...readFishLegend(v.fishLegend),
    ...readFishGear(v.fishGear),
    ...readFishWaters(v.fishWaters),
    ...readFarmExt(v),
    ...readFarmCommons(v.farm),
    ...readMyDay(v.myday),
    ...readCompanions(v.companions),
    ...readCommunityOrders(v.communityOrders),
    ...readGatherings(v.gatherings),
  };
}
function harvestedOf(value: unknown): Pick<LifeState, 'harvested'> {
  const harvested = users(value, (h) => {
    const x = obj(h),
      out: Partial<Record<HarvestKind, number>> = {};
    for (const kind of HARVEST_KINDS) {
      const n = count(x[kind]);
      if (n > 0) out[kind] = n;
    }
    return Object.keys(out).length ? out : undefined;
  });
  return Object.keys(harvested).length ? { harvested } : {};
}
export const countHarvest = (life: LifeState, uid: string, kind: HarvestKind, n: number) => {
  const mine = ((life.harvested ??= {})[uid] ??= {});
  mine[kind] = addCount(mine[kind] ?? 0, n);
};
/** Registers a member: actor mapping, starter seeds and an empty farm. */
export function ensureLifeMember(
  life: LifeState,
  uid: string,
  actor: number,
): LifeState {
  if (!UUID.test(uid) || !actorValid(actor)) fail(LIFE_REJECT.invalid);
  if (life.actors[uid] === actor && life.bag[uid] && life.farms[uid]?.length === GRID_TILES)
    return life;
  const next = cloneLife(life);
  // One uid per actor: a re-created account replaces the old mapping.
  for (const [id, a] of Object.entries(next.actors))
    if (a === actor && id !== uid) delete next.actors[id];
  next.actors[uid] = actor;
  next.bag[uid] ??= starterBag();
  const farm = (next.farms[uid] ??= []);
  while (farm.length < GRID_TILES) farm.push(emptyPlot());
  farm.length = GRID_TILES;
  return next;
}
export const uidOf = (life: LifeState, target: unknown): string | null => {
  if (typeof target === 'string' && UUID.test(target))
    return target in life.actors ? target : null;
  if (!actorValid(target)) return null;
  return (
    Object.entries(life.actors).find(([, a]) => a === target)?.[0] ?? null
  );
};
export function sellCapLeft(life: LifeState, uid: string, now: number) {
  const s = life.sold[uid];
  return SELL_CAP_PER_DAY - (s && s.day === kstDay(now) ? s.amount : 0);
}
/** A tile of my field that is open at its size tier (24 / 48 / 80). */
const plotIndex = (plot: unknown, size: number) =>
  safe(plot) && tileOpen(size, plot) ? plot : fail(LIFE_REJECT.plot);
const pushBounded = <T>(list: T[] | undefined, item: T, max: number) =>
  [...(list ?? []), item].slice(-max);
export const addCount = (n: number, add: number) => Math.min(BAG_MAX, n + add);

// ---------------------------------------------------------------- actions
/**
 * Copy of the life state for one transition. Mail, guestbooks and memories
 * are only ever replaced (never mutated in place), so their per-user lists are
 * shared; everything else is deep-copied. Keeps key order.
 */
const SHARED_KEYS = new Set(['mail', 'guestbook', 'memories']);
export function cloneLife(life: LifeState): LifeState {
  const out: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(life))
    out[key] = SHARED_KEYS.has(key)
      ? Array.isArray(value)
        ? value
        : { ...(value as object) }
      : typeof value === 'object' && value !== null
        ? structuredClone(value)
        : value;
  return out as LifeState;
}
/** A preference update must not settle farming, award XP or spend materials. */
function craftTargetAction(
  original: LifeState,
  member: { id: string; actor: number },
  action: Extract<LifeAction, { kind: 'craftTarget' }>,
): LifeState {
  const invalid = '제작 목표를 확인한 뒤 다시 골라 주세요.';
  if (
    !UUID.test(member.id) || !actorValid(member.actor) ||
    Object.keys(action).some((key) => !['kind', 'op', 'target'].includes(key)) ||
    !['pin', 'remove', 'quantity'].includes(action.op) ||
    !action.target || typeof action.target !== 'object' || Array.isArray(action.target) ||
    Object.keys(action.target).length !== 3 ||
    Object.keys(action.target).some((key) => !['kind', 'id', 'quantity'].includes(key))
  ) fail(invalid);
  // Save recovery is deliberately tolerant. A new request must match its
  // normalized form exactly, so malformed quantities/ids are never clamped.
  const [target] = readCraftTargets([action.target]);
  if (!target || target.kind !== action.target.kind || target.id !== action.target.id || target.quantity !== action.target.quantity) fail(invalid);
  const base = ensureLifeMember(original, member.id, member.actor);
  const current = readCraftTargets(base.ext?.[member.id]?.craftTargets);
  const key = craftTargetKey(target), index = current.findIndex((x) => craftTargetKey(x) === key);
  let targets: CraftTarget[];
  if (action.op === 'pin') {
    if (index >= 0) return base;
    if (current.length >= 3) fail('제작 목표는 세 개까지 고정할 수 있어요. 먼저 목표 하나를 해제해 주세요.');
    targets = [...current, target];
  } else {
    // A delayed quantity request cannot recreate a goal another device removed.
    if (index < 0) return base;
    if (action.op === 'remove') targets = current.filter((_, i) => i !== index);
    else {
      if (current[index].quantity === target.quantity) return base;
      targets = current.map((x, i) => i === index ? target : x);
    }
  }
  const life = cloneLife(base);
  const user = ((life.ext ??= {})[member.id] ??= {});
  if (targets.length) user.craftTargets = targets;
  else delete user.craftTargets;
  return life;
}
/**
 * Applies one life action for `member`. Returns new state and ledger (inputs
 * are not mutated). Throws LifeError with a Korean message on rejection.
 */
export function lifeAction(
  original: LifeState,
  ledger: LoungeLedger,
  member: { id: string; actor: number },
  action: LifeAction,
  now: number,
): { life: LifeState; ledger: LoungeLedger } {
  if (isLifeAction(action) && action.kind === 'craftTarget')
    return { life: craftTargetAction(original, member, action), ledger };
  if (isLifeAction(action) && action.kind === 'gathering') {
    // RSVP is metadata: no farming settlement, activity day, XP or rewards.
    if (original.actors[member.id] !== undefined && original.actors[member.id] !== member.actor) fail(LIFE_REJECT.invalid);
    const life = cloneLife(ensureLifeMember(original, member.id, member.actor));
    gatheringAction(life, member, action, now);
    return { life, ledger };
  }
  if (isLifeAction(action) && action.kind === 'communityOrder') {
    // Order bookkeeping/donations have no wallet, XP, farm-settlement or
    // daily-reward side effects. The outer cloud transaction supplies CAS.
    if (original.actors[member.id] !== undefined && original.actors[member.id] !== member.actor) fail(LIFE_REJECT.invalid);
    const life = cloneLife(ensureLifeMember(original, member.id, member.actor));
    communityOrderAction(life, member, action, now);
    // Real deliveries/keepsake pickups count as a visit for makeup days;
    // choosing an order or marking a role stays metadata-only.
    if (action.op === 'deliver' || action.op === 'claim') noteActive(life, member.id, now);
    return { life, ledger };
  }
  // Closing a finished/already-cancelled cast is an idempotent acknowledgement,
  // not a new activity that changes mood, growth or daily state.
  if (isLifeAction(action) && action.kind === 'cancelCast' && original.actors[member.id] === member.actor && !original.ext?.[member.id]?.pending) {
    if (typeof action.token !== 'string' || !/^[a-z0-9]{1,24}$/.test(action.token)) fail('낚싯대를 다시 던져 주세요.');
    return { life: original, ledger };
  }
  // 무드: brought up to now first (XP multiplier, inspirations), then the
  // events of what the action changed (lounge-mood.ts).
  const before = moodBeforeLifeAction(original, member, now);
  const next = lifeActionCore(before, ledger, member, action, now);
  moodAfterLifeAction(before, next.life, member, action, now);
  // 함께 먹기: after any meal, snack or shop food.
  foodAfterAction(next.life, member, action as { kind: string }, now);
  // 주민 동행: the bond hours, the companion's bubble, and its effect for this activity.
  companionAfterAction(before, next.life, member, action as { kind: string }, now);
  // 마을 확장 2단계: record a district whose village goal was just reached.
  settleDistrictUnlocks(next.life, now);
  // 생일 잔치: the morning news line (once per birthday per year).
  settleBirthdayNews(next.life, now);
  return next;
}
function lifeActionCore(
  original: LifeState,
  ledger: LoungeLedger,
  member: { id: string; actor: number },
  action: LifeAction,
  now: number,
): { life: LifeState; ledger: LoungeLedger } {
  if (!isLifeAction(action)) fail(LIFE_REJECT.invalid);
  const life = cloneLife(ensureLifeMember(original, member.id, member.actor));
  const uid = member.id,
    wallet = 'wallet-' + uid,
    bag = life.bag[uid],
    farm = life.farms[uid],
    a = action as LifeAction;
  const textGate = () => {
    if (now - (life.lastText[uid] ?? 0) < TEXT_COOLDOWN_MS)
      fail(LIFE_REJECT.textRate);
    life.lastText[uid] = now;
  };
  const nextId = (prefix: string) => `${prefix}-${uid}-${++life.seq}`;
  let nextLedger = ledger;
  const kind = a.kind as string;
  // 시간 체계 P1: I was around today (밀린 기회, lounge-myday.ts).
  noteActive(life, uid, now);
  // 성장: today's fields, rested/retro XP and finished 마을 개척 settle first.
  touchGrowth(life, uid, now);
  // 낚시 FX5: a fishing festival that ended hands out its prizes.
  settleFishSeason(life, now);
  // 낚시 FX2: 협동 대물 points, 가붕's lessons, 수첩 completions, achievements, rank prizes.
  ledger = settleGuild(life, ledger, member, now);
  // 텃밭 확장: crows, withering, my shipping bin and last week's 품평회.
  ledger = settleFarm(life, ledger, member, now);
  nextLedger = ledger;
  if ((FARM_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = farmAction(life, ledger, member, a as FarmAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((SITE_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = siteAction(life, ledger, member, a as SiteAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if (kind === 'endDay') {
    const next = endDayAction(life, ledger, member, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((BARN_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = barnAction(life, ledger, member, a as BarnAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((GROWTH_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = growthAction(life, ledger, member, a as GrowthAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((VENUE_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = venueAction(life, ledger, member, a as VenueAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((PLUS_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = plusAction(life, ledger, member, a as PlusAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((ANGLING_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = anglingAction(life, ledger, member, a as AnglingAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((FISH_SEASON_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = fishSeasonAction(life, ledger, member, a as FishSeasonAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((VOYAGE_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = voyageAction(life, ledger, member, a as VoyageAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((FISHX_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = fishxAction(life, ledger, member, a as FishxAction, now);
    // 낚시 FX2: 병 편지 답장 (업적).
    if (kind === 'bottleLaunch' && (a as { re?: unknown }).re !== undefined) noteGuildBottleReply(next.life, uid);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((FISH_GUILD_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = fishGuildAction(life, ledger, member, a as FishGuildAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((FISH_GEAR_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = fishGearAction(life, ledger, member, a as FishGearAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((FISH_WATERS_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = fishWatersAction(life, ledger, member, a as FishWatersAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((AQUA_ACTION_KINDS as readonly string[]).includes(kind)) return afterCoreAction(aquaAction(life, member, a as AquaAction, now), ledger, member, now);
  if ((MOOD_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = moodAction(life, ledger, member, a as MoodAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((SOCIAL_ACTION_KINDS as readonly string[]).includes(kind)) {
    const next = socialAction(life, ledger, member, a as SocialAction, now);
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((STAGE3_ACTION_KINDS as readonly string[]).includes(kind)) {
    // 오른's ore counter runs the ordinary sale first (same rules, same caps).
    const next = stage3Action(life, ledger, member, a as Stage3Action, now, (l, lg, sale) => lifeActionCore(l, lg, member, sale, now));
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  if ((COMPANION_ACTION_KINDS as readonly string[]).includes(kind)) {
    const flags = life.flags ?? [];
    settleCompanion(life, uid, now);
    companionAction(life, member, a as CompanionAction, now, {
      hill: flags.includes('district-hillside'),
      ranch: flags.includes('district-ranch'),
      foothill: flags.includes('district-foothill'),
    });
    return afterCoreAction(life, ledger, member, now);
  }
  if ((TOWN_ACTION_KINDS as readonly string[]).includes(kind)) {
    // The auction and the 농협 notice run the ordinary sale first (same rules, same caps).
    const next = townAction(life, ledger, member, a as TownAction, now, (l, lg, sale) => lifeActionCore(l, lg, member, sale, now));
    return afterCoreAction(next.life, next.ledger, member, now);
  }
  const size = farmSizeOf(life, uid);
  const mods = growthMods(life, uid);
  // 우리 농장 F5: in winter the 서리 덮개's quarter of the field takes any crop.
  const frost = seasonOf(now) === 'winter' ? new Set(frostCovered(life, uid)) : new Set<number>();
  /** Whether `crop` may go in now (on tile `i`: under the frost cover in winter, anything may). */
  const seasonFits = (crop: Crop, i?: number) => cropInSeason(crop, seasonOf(now)) || mods.offSeason || (i !== undefined && frost.has(i));
  const plantOk = (crop: Crop, i?: number) => {
    // 우리 농장 F3: off-season seeds grow only inside a greenhouse (lounge-farm-sites.ts) or with 온실지기.
    if (!seasonFits(crop, i)) fail(`지금은 ${CROP_INFO[crop].name} 철이 아니라 심을 수 없어요.`);
  };
  const newPlot = (crop: Crop, improved = false): Plot => {
    const speed = Math.min(MAX_SPEED, plantSpeed(life, uid, now) + villageGrowSpeed(life) + mods.growSpeed),
      g = mods.goldPts + (improved ? IMPROVED_GOLD_PTS : 0);
    return { crop, plantedAt: now, t: 1, ...(speed ? { speed } : {}), ...(g ? { g } : {}), ...(improved ? { iv: 1 as const } : {}) };
  };
  /**
   * 우리 농장 F2 (design-our-farm.md §3-4, §12-1): a stage-1 field (24
   * tiles) is still worked all at once (plot -1); a bigger one tile by tile,
   * as far as the tool reaches.
   */
  const whole = (plot: unknown) => {
    if (plot !== -1) return false;
    if (size !== PLOTS_PER_USER) fail(LIFE_REJECT.wholeField);
    return true;
  };
  /**
   * Tiles a tool reaches from `i` (open ones, `i` first): the hoe (tilling,
   * planting) by 오른's range upgrade, the can by that or its forge tier,
   * bare hands (harvest) as far as the longer of the two.
   */
  const reachOf = (tool: 'can' | 'hoe' | 'hand', i: number) => {
    const hoe = smithTier(life, uid, 'hoe'),
      can = Math.max(smithTier(life, uid, 'can'), CAN_FORGE_REACH[toolTier(life, uid, 'can')] ?? 1);
    return reachTiles(i, tool === 'hoe' ? hoe : tool === 'can' ? can : Math.max(hoe, can)).filter((j) => tileOpen(size, j));
  };
  const tilled = (i: number) => !!(farm[i].t || farm[i].crop || farm[i].dead);
  const trellises = life.farmx?.[uid]?.tr;
  /** Why `crop` cannot go on tile `i` (덩굴 시렁: vines only under one, nothing else there), or null. */
  const tileFor = (crop: Crop, i: number) =>
    !!CROP_INFO[crop].vine !== (trellisOver(trellises, i) !== null) ? (CROP_INFO[crop].vine ? LIFE_REJECT.vineOnly : LIFE_REJECT.trellisOnly) : null;
  const plantable = (crop: Crop, i: number) => tileOpen(size, i) && tilled(i) && !farm[i].crop && !fixtureAt(life, uid, i) && !tileFor(crop, i);
  /** 텃밭 확장: shade from a trellis crop in front, then sprinklers, for tiles just planted. */
  const afterPlant = (tiles: number[]) => {
    for (const i of tiles) {
      // 재능 덩굴 손질: my trellis crops cast no shade.
      const sl = mods.noShade ? 0 : shadeFor(life, uid, i);
      if (sl) farm[i].sl = sl;
    }
    syncSprinklers(life, uid, now);
  };
  /** 재능 씨앗 아끼기: a planted seed is sometimes not used up. */
  const spendShopSeed = (crop: Crop, tile: number) => {
    if (!growthChance(life, uid, `seed:${tile}`, mods.seedKeep, now)) bag.seeds[crop] -= 1;
  };
  const waterTiles = (tiles: number[]) => {
    for (const i of tiles) soilWater(farm[i], now);
    bump(life, uid, 'water', tiles.length);
    gainXp(life, uid, 'farm', XP.water * tiles.length, now);
  };
  switch (a.kind) {
    case 'till': {
      // 괭이 (F2): grass → tilled soil, as far as the hoe reaches.
      const grass = (i: number) => tileOpen(size, i) && !tilled(i) && !fixtureAt(life, uid, i);
      let targets: number[];
      if (whole(a.plot)) targets = farm.flatMap((_, i) => (grass(i) ? [i] : []));
      else {
        const i = plotIndex(a.plot, size);
        if (fixtureAt(life, uid, i)) fail(LIFE_REJECT.fixture);
        targets = reachOf('hoe', i).filter(grass);
        if (!targets.length) fail(tilled(i) ? LIFE_REJECT.tilled : LIFE_REJECT.plot);
      }
      if (!targets.length) fail(LIFE_REJECT.noGrass);
      for (const i of targets) farm[i] = { ...emptyPlot(), t: 1 };
      break;
    }
    case 'plant': {
      // plot -1 (stage-1 field) plants every tilled empty tile, as many as
      // there are seeds: one request and one friend broadcast.
      if (!isCrop(a.crop)) fail(LIFE_REJECT.invalid);
      // 우리 농장 F5: 품종 개량소 seeds (kept with the farm, not in the seed bag).
      const improved = a.improved === true,
        crop = a.crop;
      const seeds = () => (improved ? improvedSeeds(life, uid, crop) : bag.seeds[crop]);
      const spendSeed = (tile: number) => (improved ? spendImprovedSeed(life, uid, crop) : spendShopSeed(crop, tile));
      if (whole(a.plot)) {
        if (!farm.some((_, i) => seasonFits(crop, i))) plantOk(crop);
        const empty = farm.flatMap((_, i) => (plantable(crop, i) && seasonFits(crop, i) ? [i] : []));
        if (!empty.length) fail(CROP_INFO[crop].vine ? LIFE_REJECT.vineOnly : farm.some((p, i) => tileOpen(size, i) && !tilled(i)) ? LIFE_REJECT.untilled : LIFE_REJECT.noEmpty);
        if (seeds() < 1) fail(LIFE_REJECT.noSeed);
        const planted: number[] = [];
        for (const i of empty) {
          if (seeds() < 1) break;
          spendSeed(i);
          farm[i] = newPlot(crop, improved);
          planted.push(i);
        }
        afterPlant(planted);
        break;
      }
      const i = plotIndex(a.plot, size);
      plantOk(crop, i);
      if (farm[i].crop) fail(LIFE_REJECT.occupied);
      if (fixtureAt(life, uid, i)) fail(LIFE_REJECT.fixture);
      if (!tilled(i)) fail(LIFE_REJECT.untilled);
      const why = tileFor(crop, i);
      if (why) fail(why);
      if (seeds() < 1) fail(LIFE_REJECT.noSeed);
      spendSeed(i);
      farm[i] = newPlot(crop, improved);
      // 괭이 범위: the same seed on the tilled empty tiles in reach while seeds last.
      const planted = [i];
      for (const j of reachOf('hoe', i)) {
        if (j === i || seeds() < 1 || !plantable(crop, j) || !seasonFits(crop, j)) continue;
        spendSeed(j);
        farm[j] = newPlot(crop, improved);
        planted.push(j);
      }
      afterPlant(planted);
      break;
    }
    case 'water': {
      // Wet soil (F2): a watered tile stays wet until the next 06:00 KST.
      if (whole(a.plot)) {
        const thirsty = farm.flatMap((p, i) => (tileOpen(size, i) && plotThirsty(p, now) ? [i] : []));
        if (!thirsty.length) fail(LIFE_REJECT.nothingToWater);
        waterTiles(thirsty);
        break;
      }
      const i = plotIndex(a.plot, size),
        plot = farm[i];
      // 물뿌리개 범위: every thirsty tile in reach (the one I face first).
      const targets = reachOf('can', i).filter((j) => plotThirsty(farm[j], now));
      if (!targets.length) {
        if (!plot.crop) fail(fixtureAt(life, uid, i) ? LIFE_REJECT.fixture : LIFE_REJECT.empty);
        if (now >= plotReadyAt(plot, now)!) fail(LIFE_REJECT.grown);
        const by = plotWetBy(plot, now);
        fail(by === 'rain' ? LIFE_REJECT.rained : by === 'sprinkler' ? LIFE_REJECT.sprinkled : by === 'soil' ? LIFE_REJECT.retaining : LIFE_REJECT.watered);
      }
      waterTiles(targets);
      break;
    }
    case 'harvest': {
      // 텃밭 확장: giant beds, regrow + sprinklers (lounge-farm.ts harvestFarm).
      // F2: every ripe tile within reach of the one I face.
      const tiles = whole(a.plot) ? -1 : reachOf('hand', plotIndex(a.plot, size));
      harvestFarm(life, uid, tiles, now, {
        xpTo: uid,
        // 무드: 풍작 영감 lifts the plot one quality step.
        lift: (q) => moodHarvestQuality(life, uid, q, now),
      });
      break;
    }
    case 'pick': {
      if (!(FRUIT_TREES as readonly string[]).includes(a.tree))
        fail(LIFE_REJECT.tree);
      const picked = (life.fruitPickedAt[uid] ??= {});
      if (now - (picked[a.tree] ?? -Infinity) < fruitCooldown(mods))
        fail(LIFE_REJECT.treeWait);
      picked[a.tree] = now;
      // 채집 바구니 (오른's range upgrade): sometimes one more.
      const got = fruitYield(uid, a.tree, now, ++life.seq) + basketExtra(life, uid, `pick:${a.tree}:${life.seq}`);
      bag.fruit = addCount(bag.fruit, got);
      countHarvest(life, uid, 'fruit', got);
      break;
    }
    case 'sell': {
      // No quality: lowest stars first (older clients); a quality sells only that tier.
      const fruit = a.crop === 'fruit';
      if (!fruit && !isCrop(a.crop)) fail(LIFE_REJECT.invalid);
      if (!safe(a.n) || a.n < 1 || a.n > SELL_MAX_N) fail(LIFE_REJECT.invalid);
      const q = a.quality;
      if (q !== undefined && !isQuality(q)) fail(LIFE_REJECT.quality);
      if (fruit && q) fail(LIFE_REJECT.quality);
      const have = fruit
        ? bag.fruit
        : q === undefined
          ? bag.produce[a.crop as Crop]
          : cropQCount(life, uid, a.crop as Crop, q);
      if (have < a.n) fail(LIFE_REJECT.notEnough);
      // Demand curve: each unit of the same crop sold today pays a bit less.
      const id = a.crop as Crop | 'fruit',
        flags = life.flags ?? [];
      let amount = 0,
        sold = demandSold(life, uid, now, id);
      const soldBeom = soldBeomToday(life, uid, now);
      const tiers: number[] = fruit
        ? [a.n, 0, 0]
        : q === undefined
          ? takeCrop(life, uid, a.crop as Crop, a.n)
          : [0, 1, 2, 3].map((t) => (t === q ? a.n : 0));
      if (fruit) bag.fruit -= a.n;
      else if (q !== undefined) addCropQ(life, uid, a.crop as Crop, q, -a.n);
      tiers.forEach((n, t) => {
        if (!n) return;
        // 성장: 장터 농부 / 명인 add a share on top (the demand curve stays the same).
        const bonus = fruit ? 0 : mods.cropSell + (t > 0 ? mods.starSell : 0);
        amount += Math.round(sellTotal(id, sellUnit(id, t as Quality, now, flags), sold, n, soldBeom + amount, demandSoft(mods, id)) * (1 + bonus));
        sold += n;
      });
      // 가게 나누기: 100% at the 농협, 85% from the bag; 흥정 on top at the shop.
      amount = shopSaleAmount(life, uid, member.actor, a.at, id, amount, now);
      const left = sellCapLeft(life, uid, now);
      if (amount > left)
        fail(`오늘은 ${beom(Math.max(0, left))}어치까지만 더 팔 수 있어요.`);
      noteDemand(life, uid, now, id, a.n);
      const day = kstDay(now),
        prev = life.sold[uid];
      life.sold[uid] = {
        day,
        amount: (prev?.day === day ? prev.amount : 0) + amount,
      };
      bump(life, uid, 'earned', amount);
      nextLedger = grantBeom(
        ledger,
        wallet,
        amount,
        nextId('life-sell'),
        now,
        'sell-' + a.crop,
      );
      break;
    }
    case 'buy': {
      const item = typeof a.item === 'string' && Object.hasOwn(SHOP_BY_ID, a.item) ? SHOP_BY_ID[a.item] : undefined;
      if (!item) fail(LIFE_REJECT.item);
      if (!isShopId(a.at)) fail(LIFE_REJECT.shopHere);
      const offer = shopOffer(life, member.actor, a.at!, item!.id, now);
      if (!offer) fail(LIFE_REJECT.shopItem);
      const n = a.n ?? 1;
      const stacks = item!.kind === 'seed' || item!.kind === 'bundle';
      if (!safe(n) || n < 1 || n > (stacks ? BUY_MAX_N : 1))
        fail(LIFE_REJECT.invalid);
      const owned = (life.unlocks[uid] ??= []);
      if (!stacks && owned.includes(item!.id)) fail(LIFE_REJECT.owned);
      if (shopLock(item!, owned, life.harvested?.[uid] ?? {}, life.flags ?? []))
        fail(LIFE_REJECT.locked);
      const price = offer!.price * n;
      if ((ledger.accounts[wallet] ?? 0) < price) fail(LIFE_REJECT.balance);
      nextLedger = spendBeom(
        ledger,
        wallet,
        price,
        nextId('life-buy'),
        now,
        'buy-' + item!.id,
      );
      if (stacks)
        bag.seeds[item!.crop!] = addCount(
          bag.seeds[item!.crop!],
          n * (item!.seeds ?? 1),
        );
      else owned.push(item!.id);
      break;
    }
    case 'guestbook': {
      const owner = uidOf(life, a.owner);
      if (!owner) fail(LIFE_REJECT.friend);
      const text = lifeText(a.text, GUESTBOOK_TEXT_MAX);
      textGate();
      life.guestbook[owner!] = pushBounded(
        life.guestbook[owner!],
        { from: uid, actor: member.actor, text, at: now },
        GUESTBOOK_MAX,
      );
      break;
    }
    case 'mail': {
      const to = uidOf(life, a.to);
      if (!to) fail(LIFE_REJECT.friend);
      if (to === uid) fail(LIFE_REJECT.self);
      const text = lifeText(a.text, MAIL_TEXT_MAX, !!a.gift || !!a.sticker);
      if (
        a.sticker !== undefined &&
        (typeof a.sticker !== 'string' || !/^[a-z0-9-]{1,24}$/.test(a.sticker))
      )
        fail(LIFE_REJECT.sticker);
      let gift: Gift | undefined;
      if (a.gift !== undefined) {
        gift = readGift(a.gift);
        if (!gift) fail(LIFE_REJECT.gift);
        const theirs = (life.bag[to] ??= starterBag());
        if (gift!.kind === 'item') {
          const { item, n } = gift as { item: string; n: number };
          if (invCount(life, uid, item) < n) fail(LIFE_REJECT.notEnough);
          addInv(life, uid, item, -n);
          addInv(life, to!, item, n);
        } else if (gift!.kind === 'fruit') {
          if (bag.fruit < gift!.n) fail(LIFE_REJECT.notEnough);
          bag.fruit -= gift!.n;
          theirs.fruit = addCount(theirs.fruit, gift!.n);
        } else {
          // Stars travel with the gift (lowest first).
          const crop = gift!.crop;
          if (bag.produce[crop] < gift!.n) fail(LIFE_REJECT.notEnough);
          takeCrop(life, uid, crop, gift!.n).forEach((n, t) => {
            if (n) addCropQ(life, to!, crop, t as Quality, n);
          });
        }
      }
      textGate();
      life.mail[to] = pushBounded(
        life.mail[to],
        {
          id: `m${now.toString(36)}-${++life.seq}`,
          from: uid,
          actor: member.actor,
          text,
          ...(a.sticker ? { sticker: a.sticker } : {}),
          ...(gift ? { gift } : {}),
          at: now,
          read: false,
        },
        MAIL_MAX,
      );
      if (gift) onGift(life, member, to!, gift, now);
      break;
    }
    case 'readMail': {
      const box = (life.mail[uid] ?? []).map((m) => ({ ...m }));
      if (a.id === 'all') for (const m of box) m.read = true;
      else {
        const m = box.find((m) => m.id === a.id);
        if (!m) fail(LIFE_REJECT.mail);
        m!.read = true;
      }
      life.mail[uid] = box;
      break;
    }
    case 'readGuestbook': {
      (life.guestbookSeen ??= {})[uid] = now;
      break;
    }
    case 'room': {
      if (a.access !== undefined && !ROOM_ACCESS_VALUES.includes(a.access))
        fail(LIFE_REJECT.invalid);
      const rooms = (life.rooms ??= {}),
        prev = rooms[uid] ?? { access: 'friends', rev: 0 };
      rooms[uid] = {
        access: a.access ?? prev.access,
        rev: (prev.rev + 1) % Number.MAX_SAFE_INTEGER,
      };
      break;
    }
    case 'status': {
      const text = lifeText(a.text, STATUS_TEXT_MAX, true);
      textGate();
      if (text) life.status[uid] = { text, at: now };
      else delete life.status[uid];
      break;
    }
  }
  return afterCoreAction(life, nextLedger, member, now);
}

// ---------------------------------------------------------------- views
export type PlotView = Plot & {
  /** When it is ripe; null for an empty tile, or a crop waiting dry for water. */
  readyAt: number | null;
  stage: 0 | 1 | 2 | 3;
  ready: boolean;
  /** Rain keeps the soil wet right now (no watering can needed). */
  rained: boolean;
  /**
   * F2 wet soil: watered by hand, a sprinkler or 보습 흙 and still wet now —
   * until when (null: not wet that way). The name stays from before wet soil.
   */
  wateredAt: number | null;
  /** F2: a growing crop whose soil is dry (it waits for water). */
  thirsty?: true;
  /** F2: the 덩굴 시렁 over this tile (its anchor tile). */
  trellis?: number;
  /** Quality the harvest will have (0 normal, 1 silver, 2 gold). */
  quality: Quality;
  /** Harvests left including the next one (regrowing crops), else 1. */
  harvestsLeft: number;
  /** 텃밭 확장: visual stage 0–4, when the crop withers (seasonal), on a giant bed, under a sprinkler. */
  growth?: 0 | 1 | 2 | 3 | 4;
  witherAt?: number | null;
  giant?: boolean;
  sprinkled?: boolean;
  /** 텃밭 확장: the fixture standing on this tile (the plot is then empty). */
  fixture?: string;
  /**
   * 우리 농장: a tile beyond my field's size tier (not tilled yet; expand to
   * use it). Such a tile is sent as { crop: null, plantedAt: 0, locked } only.
   */
  locked?: true;
  /** F5: under my 서리 덮개 (any crop may go in in winter, and none withers when winter comes). */
  frost?: true;
};
/** What a locked tile looks like in the view (the rest of PlotView is left out). */
const lockedTile = () => ({ crop: null, plantedAt: 0, locked: true }) as PlotView;
/** A friend's plot as the village draws it (optional fields: 텃밭 확장). */
export type PublicPlotView = {
  /** 우리 농장: the field tile (only tiles with a crop or a withered plant are listed). */
  tile: number;
  crop: Crop | null;
  stage: 0 | 1 | 2 | 3;
  needsWater: boolean;
  growth?: 0 | 1 | 2 | 3 | 4;
  fert?: FertLevel;
  wet?: boolean;
  dead?: Crop;
};
export type LifeView = {
  /** Shared weekly choice/progress; stock and reward eligibility are personal. */
  communityOrders?: CommunityOrdersView;
  /** Shared plans; participants are RSVP, not live presence or reserved seats. */
  gatherings?: GatheringsView;
  me: {
    farm: PlotView[];
    bag: Bag;
    unlocks: string[];
    mailUnread: number;
    /** Guestbook entries friends wrote since I last opened it. */
    guestbookUnread: number;
    mail: MailItem[];
    status: { text: string; at: number } | null;
    guestbook: GuestEntry[];
    fruitReadyAt: Record<string, number>;
    /** Lifetime harvest/pick counts (trophy milestones). */
    harvested: Partial<Record<HarvestKind, number>>;
  } & PlusMe;
  statuses: Record<string, { actor: number; text: string; at: number }>;
  /** Friends' fields, sparse: the tiles with something on them. */
  housesPlotsPublic: Record<string, PublicPlotView[]>;
  /** 우리 농장: every friend's field size tier (24 / 48 / 80), by uid. */
  fieldSizes?: Record<string, FarmSize>;
  /** F2: every friend's tilled tiles, by uid (lounge-farm-soil tilledMask: 20 hex digits). */
  fieldTilled?: Record<string, string>;
  /** 텃밭 확장: my yard's fixtures, machines, goods, shipping bin and farm news. */
  farmx?: FarmXView;
  /** 텃밭 확장: this week's 품평회 and past results (judge: 나세라). */
  fair?: FairView;
  /** 텃밭 확장: friends' fixtures / machines / giant beds for the 3D village. */
  farmsPublic?: ReturnType<typeof farmsPublic>;
  /** 우리 농장 F3: the facility sites, the 공동 밭, its store and goal (absent until the farm has any). */
  farmSites?: FarmSitesView;
  actors: Record<string, number>;
  /** Room access and revision per owner actor (absent = 'friends', rev 0). */
  rooms: Record<number, RoomState>;
  sellCapLeft: number;
  /** 범 sold today (all goods but fish; drives the market saturation, see marketMult). */
  soldToday: number;
  sellCapResetAt: number;
  serverNow: number;
  /** Friend-life view (absent from older servers). */
  social?: SocialView;
  /** 성장: skills, tools, 마을 개척, material nodes (absent from older servers). */
  growth?: GrowthView;
  /** 가게 업그레이드 progress (static defs: VENUE_UPGRADES, same order; absent from older servers). */
  venues?: VenueUpgradeView[];
  /** 무드: my mood (projected to serverNow, never written by a read) and friends' faces. */
  mood?: MoodView;
  /** 낚시 업그레이드: my cast/fight, tackle, pots, log; the weekly cup (lounge-fish-engine.ts). */
  angling?: AnglingView;
  /** 낚시 FX5: ice holes, the fishing festival card, my festival titles (lounge-fish-season.ts). */
  fishSeason?: FishSeasonView;
  /** 먼바다 낚싯배: timetable, my trip, the dawn knock, 멀미약 (lounge-voyage.ts). */
  voyage?: VoyageView;
  /** 함께 하는 낚시 (FX3): 협동 대물, 유리병 편지, 배 위 사건, 모임 기록. */
  fishx?: FishxView;
  /** 보여 주는 수집 (FX4): my tank, bag fish that may go in, every friend's tank and 어탁. */
  aqua?: AquaView;
  /** 낚시 FX2: 낚시조합 등급·오늘의 의뢰·가붕 입문·낚시 업적·수첩 완성. */
  fishGuild?: FishGuildView;
  /** 낚시 FX6: 전설 사냥 단계와 실마리 (lounge-fish-legend.ts). */
  fishLegend?: FishLegendView;
  /** 낚시 FX8: 루어 칸, 표적 미끼, 대장간 찌, 낚싯대 꾸미기. */
  fishGear?: FishGearView;
  fishWaters?: FishWatersView;
  /** 마을 확장 2단계: which districts are open and the goals behind the locked ones. */
  districts?: DistrictsView;
  /** 마을 확장 2단계: auction, shops, stalls, reading club, visited districts (lounge-town.ts). */
  town?: TownView;
  /** 마을 확장 3단계: my animals, fruit trees, range upgrades, clinic and fortune (lounge-stage3.ts). */
  stage3?: Stage3View;
  /** 주민 동행: who walks with whom, and my outing (absent from older servers). */
  companion?: CompanionView;
  /** 시간 체계 P1: 나의 하루, 하루 마감 left, the last 결산 card, friends' 💤. */
  myday?: MyDayView;
  /** 우리 농장 F4: my room in the farm barn / coop, 거름, grass to cut (absent until one stands). */
  barn?: BarnView;
} & PlusView;
export function lifeView(
  state: LifeState,
  uid: string,
  actor: number,
  now: number,
): LifeView {
  let life =
    UUID.test(uid) && actorValid(actor)
      ? ensureLifeMember(state, uid, actor)
      : state;
  // 성장: finished 마을 개척 shows (flags) before anyone acts again.
  if (growthNeedsSettle(life, now)) {
    life = cloneLife(life);
    settleResearch(life, now);
  }
  // 텃밭 확장: crows and withering as they will be settled (a view never writes).
  life = projectFarms(life, now);
  const farm = life.farms[uid] ?? [];
  const mail = life.mail[uid] ?? [];
  const picked = life.fruitPickedAt[uid] ?? {};
  const statuses: LifeView['statuses'] = {};
  for (const [id, s] of Object.entries(life.status))
    if (id in life.actors)
      statuses[id] = { actor: life.actors[id], text: s.text, at: s.at };
  const housesPlotsPublic: LifeView['housesPlotsPublic'] = {};
  const fieldSizes: Record<string, FarmSize> = {};
  const fieldTilled: Record<string, string> = {};
  for (const [id, plots] of Object.entries(life.farms)) {
    fieldSizes[id] = farmSizeOf(life, id);
    fieldTilled[id] = tilledMask(plots);
    housesPlotsPublic[id] = plots.flatMap((p, tile) => {
      if (!p.crop && !p.dead) return [];
      const wet = !!p.crop && plotWetBy(p, now) !== null;
      return {
        tile,
        crop: p.crop,
        stage: plotStage(p, now),
        needsWater: plotThirsty(p, now),
        ...(p.crop ? { growth: growthStage(p, now) } : {}),
        ...(p.fert ? { fert: p.fert } : {}),
        ...(wet ? { wet } : {}),
        ...(p.dead ? { dead: p.dead } : {}),
      };
    });
  }
  const sitesView = farmSitesView(life, now);
  const sheltered = farmSheltered(life, uid),
    giants = giantBeds(farm, uid, now, giantChance(life, uid)),
    size = farmSizeOf(life, uid),
    frost = new Set(frostCovered(life, uid));
  const base = {
    me: {
      farm: farm.map((p, i): PlotView => {
        // Tiles beyond my size tier: only the mark (F5: up to 96 of the 120 tiles; keeps the view small).
        if (!tileOpen(size, i)) return lockedTile();
        // Empty tiles: just the plot and its marks.
        const empty = { readyAt: null, stage: 0, ready: false, rained: false, wateredAt: null, quality: 0, harvestsLeft: 1 } as const;
        const trellis = trellisOver(life.farmx?.[uid]?.tr, i),
          cover = frost.has(i) ? { frost: true as const } : {};
        if (!p.crop) {
          const f = fixtureAt(life, uid, i);
          return { ...p, ...empty, ...cover, ...(f ? { fixture: f.k } : {}), ...(sprinklerCovering(life, uid, i) ? { sprinkled: true } : {}), ...(trellis !== null ? { trellis } : {}) };
        }
        const ready = plotReadyAt(p, now)!,
          regrow = p.crop ? CROP_INFO[p.crop].regrow : undefined,
          wet = plotWetBy(p, now);
        return {
          ...p,
          readyAt: Number.isFinite(ready) ? ready : null,
          stage: plotStage(p, now),
          ready: now >= ready,
          rained: wet === 'rain',
          wateredAt: wet === 'hand' ? p.wetUntil! : wet ? now : null,
          ...(!wet && now < ready ? { thirsty: true as const } : {}),
          ...(trellis !== null ? { trellis } : {}),
          quality: plotQuality(uid, i, p),
          harvestsLeft: regrow ? regrow.harvests - (p.n ?? 0) : 1,
          growth: growthStage(p, now),
          // Only when set (80 tiles a view): absent = no / never.
          ...cover,
          ...(witherAt(p, sheltered || legacyShelter(life, p), frost.has(i)) !== null ? { witherAt: witherAt(p, sheltered || legacyShelter(life, p), frost.has(i)) } : {}),
          ...(giants.includes(tileBed(i) ?? -1) ? { giant: true } : {}),
          ...(sprinklerCovering(life, uid, i) ? { sprinkled: true } : {}),
          ...(fixtureAt(life, uid, i) ? { fixture: fixtureAt(life, uid, i)!.k } : {}),
        };
      }),
      bag: structuredClone(life.bag[uid] ?? emptyBag()),
      unlocks: [...(life.unlocks[uid] ?? [])],
      harvested: { ...life.harvested?.[uid] },
      mailUnread: mail.filter((m) => !m.read).length,
      guestbookUnread: (life.guestbook[uid] ?? []).filter(
        (g) => g.from !== uid && g.at > (life.guestbookSeen?.[uid] ?? 0),
      ).length,
      mail: structuredClone(mail),
      status: life.status[uid] ? { ...life.status[uid] } : null,
      guestbook: structuredClone(life.guestbook[uid] ?? []),
      fruitReadyAt: Object.fromEntries(
        FRUIT_TREES.map((t) => [
          t,
          picked[t] && now - picked[t] < fruitCooldown(growthMods(life, uid))
            ? picked[t] + fruitCooldown(growthMods(life, uid))
            : 0,
        ]),
      ),
    },
    statuses,
    housesPlotsPublic,
    fieldSizes,
    fieldTilled,
    actors: { ...life.actors },
    rooms: Object.fromEntries(
      Object.entries(life.rooms ?? {})
        .filter(([id]) => id in life.actors)
        .map(([id, room]) => [life.actors[id], { ...room }]),
    ),
    sellCapLeft: Math.max(0, sellCapLeft(life, uid, now)),
    soldToday: soldBeomToday(life, uid, now),
    sellCapResetAt: nextKstMidnight(now),
    serverNow: now,
    ...(UUID.test(uid) && actorValid(actor) ? { farmx: farmXView(life, uid, now), fair: fairView(life, uid, now) } : {}),
    farmsPublic: farmsPublic(life, now),
    ...(sitesView ? { farmSites: sitesView } : {}),
  };
  const { me, ...plus } = plusView(life, uid, actor, now);
  return {
    ...base,
    ...plus,
    me: { ...base.me, ...me },
    ...(UUID.test(uid) && actorValid(actor) ? { social: socialView(life, uid, actor, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { growth: growthView(life, uid, now) } : {}),
    venues: venuesView(life),
    ...(UUID.test(uid) && actorValid(actor) ? { angling: anglingView(life, uid, actor, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { fishSeason: fishSeasonView(life, uid, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { voyage: voyageView(life, uid, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { fishx: fishxView(life, uid, actor, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { aqua: aquaView(life, uid) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { fishGuild: fishGuildView(life, uid, actor, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { fishLegend: fishLegendView(life, uid, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { fishGear: fishGearView(life, uid, actor, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { fishWaters: fishWatersView(life, uid, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { mood: moodView(life, uid, now) } : {}),
    districts: districtsView(life, actorValid(actor) ? actor : undefined, now),
    ...(UUID.test(uid) && actorValid(actor) ? { town: townView(life, uid, now), stage3: stage3View(life, uid, now) } : {}),
    companion: companionView(life, uid, now),
    ...(UUID.test(uid) && actorValid(actor) ? { myday: myDayView(life, uid, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) && barnView(life, uid, now) ? { barn: barnView(life, uid, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { communityOrders: communityOrdersView(life, uid, actor, now) } : {}),
    ...(UUID.test(uid) && actorValid(actor) ? { gatherings: gatheringsView(life, uid, actor, now) } : {}),
  };
}
/** Read-only parts of a friend's life shown when visiting their room. */
export function friendLife(state: LifeState, actor: number) {
  const uid = uidOf(state, actor);
  return {
    guestbook: uid ? structuredClone(state.guestbook[uid] ?? []) : [],
    status: uid && state.status[uid] ? { ...state.status[uid] } : null,
    unlocks: uid ? [...(state.unlocks[uid] ?? [])] : [],
    access: roomAccessOf(state, actor),
  };
}
/** Who may enter `owner`'s room right now (default: all friends). */
export function roomAccessOf(state: LifeState, owner: number): RoomAccess {
  const uid = uidOf(state, owner);
  return (uid && state.rooms?.[uid]?.access) || 'friends';
}
/** Whether `visitor` may walk into `owner`'s room. The owner always may. */
export const mayEnterRoom = (state: LifeState, owner: number, visitor: number) =>
  owner === visitor || roomAccessOf(state, owner) !== 'closed';
