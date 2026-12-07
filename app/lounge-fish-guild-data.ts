// 낚시 조합 (낚시 대확장 FX2, handover/design/design-fishing-expansion-2026-12.md
// §2 A1·A2·A4, §4 C3): the five guild ranks and what each hands out, the daily
// request kinds and their pay, 가붕's four-step 낚시 입문, the 20 fishing
// achievements and the 수첩 completion rewards. Leaf data (types and the
// painted asset table only), so lounge-life.ts, the cloud engine and the UI can
// import it without the module cycle. The rules are in lounge-fish-guild.ts.
import { FISHING_GEAR_PAINTED } from './lounge-assets.ts';
import type { ItemDef } from './lounge-items.ts';

// ---------------------------------------------------------------- ranks
export type GuildRank = 0 | 1 | 2 | 3 | 4;
export const GUILD_RANK_NAMES: readonly string[] = [
  '견습',
  '조합원',
  '선임',
  '명인',
  '장인',
];
/** 조합 점수 needed for each rank (견습 → 장인). */
export const GUILD_RANK_PTS: readonly number[] = [0, 100, 400, 1_000, 2_200];
export const GUILD_PTS_MAX = 999_999;
/**
 * What reaching a rank hands out, once: furniture, titles, 낚싯대 꾸미기 and
 * bait first, very little 범 (design §8: at most 3,500 over all four ranks).
 */
export type GuildPrize = {
  title?: string;
  furniture?: string;
  deco?: string;
  items?: readonly (readonly [string, number])[];
  beom?: number;
};
export const GUILD_RANK_PRIZES: readonly GuildPrize[] = [
  {},
  { title: '조합원', items: [['bait', 5]], beom: 500 },
  {
    title: '선임 낚시꾼',
    furniture: 'furn-guild-flag',
    items: [['bait-target', 2]],
  },
  {
    title: '낚시 명인',
    deco: 'deco-guild-charm',
    items: [['bait-glow', 3]],
    beom: 1_000,
  },
  {
    title: '낚시 장인',
    deco: 'deco-guild-gold',
    items: [['bait-target', 5]],
    beom: 2_000,
  },
];
/**
 * What each rank opens elsewhere (shared readers in lounge-fish-guild.ts):
 * 장비 판매 단계 (FX8), 전설 소문 단계 (FX6), 수족관 칸 보너스 (FX4).
 */
export const GUILD_GEAR_TIER: readonly number[] = [0, 1, 2, 3, 4];
export const GUILD_RUMOR_TIER: readonly number[] = [0, 0, 1, 2, 3];
export const GUILD_AQUARIUM_BONUS: readonly number[] = [0, 0, 1, 2, 3];
/** One line per rank for the board's "다음 등급" card (what the other phases will open). */
export const GUILD_RANK_OPENS: readonly string[] = [
  '',
  '조합 장비 판매 1단계',
  '전설 소문 첫 단계 · 수족관 1칸 더',
  '전설 소문 둘째 단계 · 수족관 2칸 더 · 장비 판매 3단계',
  '모든 전설 소문 · 수족관 3칸 더 · 장비 판매 전부',
];
/** 낚싯대 꾸미기 names (FX8 draws them on the rod). */
export const GUILD_DECO_NAME: Readonly<Record<string, string>> = {
  'deco-guild-charm': '조합 매듭 장식',
  'deco-guild-gold': '장인의 금빛 찌',
  'deco-season-spring': '벚꽃 찌',
  'deco-season-summer': '파도 찌',
  'deco-season-autumn': '단풍 찌',
  'deco-season-winter': '눈꽃 찌',
};

// ---------------------------------------------------------------- points
/** 조합 점수 for a new species in my 수첩, the first cup catch of a week, a 가붕 lesson step. */
export const GUILD_NEW_SPECIES_PTS = 10;
export const GUILD_CUP_PTS = 20;
export const GUILD_MENTOR_STEP_PTS = 5;

// ---------------------------------------------------------------- requests
export type GuildRequestKind = 'size' | 'quality' | 'new';
/** Requests on the board each KST day (the same three for the whole village). */
export const GUILD_REQ_PER_DAY = 3;
/** 범 and 조합 점수 per request; the three together stay under ~6,000범 a day (design §8). */
export const GUILD_REQ_PAY: Readonly<
  Record<GuildRequestKind, { beom: number; pts: number }>
> = {
  size: { beom: 2_200, pts: 25 },
  quality: { beom: 2_000, pts: 25 },
  new: { beom: 1_500, pts: 20 },
};
export const GUILD_REQ_DAY_BEOM =
  GUILD_REQ_PAY.size.beom + GUILD_REQ_PAY.quality.beom + GUILD_REQ_PAY.new.beom;
/** A size request asks for at least this share of the species' size range. */
export const GUILD_SIZE_PCT = 0.55;
/** One request in this many also hands over a 조합 표적 미끼. */
export const GUILD_BAIT_EVERY = 3;
/** Requests I finished, kept for the board (three days' worth). */
export const GUILD_DONE_MAX = 9;

// ---------------------------------------------------------------- 조합 표적 미끼
export const GUILD_BAIT = 'bait-target';
/** On a cast with it, the fish of my open requests bite this many times as often. */
export const GUILD_BAIT_WEIGHT = 3;
export const GUILD_ITEMS: readonly ItemDef[] = [
  {
    id: GUILD_BAIT,
    name: '조합 표적 미끼',
    emoji: '',
    cat: 'tool',
    kind: 'tool',
    sell: 0,
    note: '받아 둔 의뢰의 물고기가 세 배 잘 물어요 (낚시조합 보상)',
  },
];
/** Painted icons for the guild's items (ItemIcon) and its reward furniture (room art). */
export const GUILD_ITEM_ART: Readonly<Record<string, string>> = {
  [GUILD_BAIT]: FISHING_GEAR_PAINTED['bait-target'],
};
export const GUILD_FURNITURE_ART: Readonly<Record<string, string>> = {
  'furn-guild-flag': FISHING_GEAR_PAINTED['guild-flag'],
};

// ---------------------------------------------------------------- 가붕의 낚시 입문 (A4)
export type MentorStep = 'bite' | 'bait' | 'pot' | 'request';
export const MENTOR_STEPS: readonly MentorStep[] = [
  'bite',
  'bait',
  'pot',
  'request',
];
/** 가붕's voice (app/npc-talk/gabung.ts): loud knightly 반말, "~다!", "기사는 ~한다". */
export const MENTOR_TEXT: Readonly<
  Record<MentorStep, { title: string; ask: string; done: string }>
> = {
  bite: {
    title: '첫 입질',
    ask: '낚시 기사단 견습 첫 임무다! 아무 물가에서나 찌를 던지고, 찌가 쑥 들어가면 바로 챈다! 한 마리면 된다!',
    done: '잡았다! 그 손맛을 잊지 마라! 기사는 첫 승리를 오래 기억한다!',
  },
  bait: {
    title: '미끼 쓰기',
    ask: '둘째 임무다! 낚시 창에서 미끼를 골라 끼우고 던져라. 맨바늘로 기다리는 건 방패 없이 싸우는 거다!',
    done: '좋다! 미끼 하나가 물고기의 마음을 바꾼다! 반딧불 미끼는 밤에 특히 강하다!',
  },
  pot: {
    title: '통발',
    ask: '셋째 임무! 통발을 하나 물가에 놓아라. 잡화점에서 사도 되고 나무랑 구리로 만들어도 된다. 기사도 쉬는 동안 일하는 덫이 필요하다!',
    done: '통발을 놓았군! 몇 시간 뒤에 꼭 거두러 가라. 약속을 지키는 게 기사다!',
  },
  request: {
    title: '첫 의뢰',
    ask: '마지막 임무다! 낚시조합 게시판에서 의뢰를 하나 받고, 조건에 맞는 물고기를 낚아 보고해라! 럭스가 기다린다!',
    done: '해냈다! 오늘부로 낚시 기사단 견습 수료다! 등대 일지에 똑똑히 적어 두겠다!',
  },
};
/** 가붕's opening line on the card, before the first step is done. */
export const MENTOR_HELLO =
  '어이, 새 얼굴! 등대지기 가붕이다! 이 마을 바다를 지키려면 낚시부터 알아야 한다! 네 가지만 따라 해라!';
/** Finishing the four steps: a small 조합 점수 bonus and two target baits. */
export const MENTOR_DONE_PTS = 20;
export const MENTOR_DONE_ITEMS: readonly (readonly [string, number])[] = [
  [GUILD_BAIT, 2],
];
/** Logbook lines from finished lessons, kept village-wide. */
export const MENTOR_LOG_MAX = 16;

// ---------------------------------------------------------------- achievements (C3: 낚시 업적 20개)
export type GuildStat =
  | 'requests'
  | 'rank'
  | 'rainNight'
  | 'perfect'
  | 'species'
  | 'legends'
  | 'spots'
  | 'placeDone'
  | 'seasonDone'
  | 'boss'
  | 'bottleReply'
  | 'sights'
  | 'smeltFest'
  | 'meteorFish'
  | 'iceFish'
  | 'mentor';
export type GuildAchDef = {
  id: string;
  name: string;
  text: string;
  stat: GuildStat;
  goal: number;
  pts: number;
  title?: string;
};
const ach = (
  id: string,
  name: string,
  text: string,
  stat: GuildStat,
  goal: number,
  pts: number,
  title?: string,
): GuildAchDef => ({
  id,
  name,
  text,
  stat,
  goal,
  pts,
  ...(title ? { title } : {}),
});
export const GUILD_ACHIEVEMENTS: readonly GuildAchDef[] = [
  ach(
    'fx-mentor',
    '견습 수료',
    '가붕의 낚시 입문 네 단계 마치기',
    'mentor',
    4,
    10,
  ),
  ach('fx-req-1', '첫 의뢰', '낚시조합 의뢰 하나 끝내기', 'requests', 1, 10),
  ach(
    'fx-req-30',
    '조합 단골',
    '의뢰 30건 끝내기',
    'requests',
    30,
    60,
    '조합 단골',
  ),
  ach('fx-rank-4', '조합 장인', '장인 등급 되기', 'rank', 4, 0),
  ach(
    'fx-rain-10',
    '빗속의 낚시꾼',
    '비 오는 밤에 10종 낚기',
    'rainNight',
    10,
    40,
    '빗속의 낚시꾼',
  ),
  ach(
    'fx-perfect-50',
    '흔들림 없는 손',
    '놓치지 않고 잡기 50번',
    'perfect',
    50,
    40,
  ),
  ach('fx-species-50', '수첩 반 권', '수첩에 50종', 'species', 50, 30),
  ach(
    'fx-species-100',
    '수첩 한 권',
    '수첩에 100종',
    'species',
    100,
    60,
    '걸어 다니는 수첩',
  ),
  ach('fx-legend-1', '전설과의 만남', '전설 물고기 한 마리', 'legends', 1, 30),
  ach(
    'fx-legend-5',
    '전설 사냥꾼',
    '전설 물고기 5종',
    'legends',
    5,
    80,
    '전설 사냥꾼',
  ),
  ach('fx-spots-8', '물가 순례', '낚시터 8곳에서 낚기', 'spots', 8, 20),
  ach(
    'fx-place-1',
    '한 물가의 주인',
    '낚시터 하나의 물고기 모두 낚기',
    'placeDone',
    1,
    30,
  ),
  ach(
    'fx-season-1',
    '사계의 한 철',
    '한 계절의 물고기 모두 낚기',
    'seasonDone',
    1,
    40,
  ),
  ach('fx-boss-1', '함께 든 낚싯대', '협동 대물 잡기', 'boss', 1, 10),
  ach(
    'fx-boss-5',
    '대물 사냥단',
    '협동 대물 5번 잡기',
    'boss',
    5,
    50,
    '대물 사냥단',
  ),
  ach(
    'fx-bottle-re',
    '물결 위의 답장',
    '건진 병 편지에 답장 띄우기',
    'bottleReply',
    1,
    15,
  ),
  ach(
    'fx-sights-4',
    '바다의 목격자',
    '어군·돌고래·고래·거북 모두 목격',
    'sights',
    4,
    30,
  ),
  ach(
    'fx-smelt',
    '빙어 축제 손님',
    '빙어 축제에서 한 마리라도 낚기',
    'smeltFest',
    1,
    20,
  ),
  ach('fx-meteor', '별똥 낚시', '유성우 밤 어종 낚기', 'meteorFish', 1, 20),
  ach('fx-ice-3', '얼음 구멍 단골', '얼음 구멍 어종 3종', 'iceFish', 3, 20),
];

// ---------------------------------------------------------------- 수첩 완성 (C3)
/** Completing every fish of a 낚시터: a 미끼 묶음 and 조합 점수. */
export const PLACE_DONE_PRIZE: GuildPrize = {
  items: [
    ['bait', 5],
    ['bait-glow', 2],
    [GUILD_BAIT, 1],
  ],
};
export const PLACE_DONE_PTS = 30;
/** Completing every fish of a season: a title and a 찌 꾸미기. */
export const SEASON_DONE_TITLE: Readonly<Record<string, string>> = {
  spring: '봄 물가의 주인',
  summer: '여름 물가의 주인',
  autumn: '가을 물가의 주인',
  winter: '겨울 물가의 주인',
};
export const SEASON_DONE_PTS = 40;

// ---------------------------------------------------------------- actions
export type FishGuildAction =
  /** Take one of today's requests (anywhere); only fish caught after it count. */
  | { kind: 'guildAccept'; id: string }
  /** Report a met request at the board (낚시조합, or 등불 잡화점 before the harbor opens). */
  | { kind: 'guildClaim'; id: string };
export const FISH_GUILD_ACTION_KINDS = ['guildAccept', 'guildClaim'] as const;
export const isFishGuildAction = (a: unknown): a is FishGuildAction =>
  !!a &&
  typeof a === 'object' &&
  (FISH_GUILD_ACTION_KINDS as readonly string[]).includes(
    (a as { kind?: unknown }).kind as string,
  );
/** Where the board hangs: 항구 낚시조합 once the harbor is open, else 등불 잡화점 (its room or 시장 거리). */
export const guildBoardAreas = (harborOpen: boolean): readonly string[] =>
  harborOpen ? ['harbor'] : ['general', 'market'];
/** Where an action must happen (the cloud engine checks it); accepting works anywhere. */
export const fishGuildActionAreas = (
  a: FishGuildAction,
  harborOpen: boolean,
): readonly string[] | null =>
  a.kind === 'guildClaim' ? guildBoardAreas(harborOpen) : null;
