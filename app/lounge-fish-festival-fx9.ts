// 낚시 대확장 FX9: 봄·여름·가을 낚시 축제 (design-fishing-expansion-2026-12.md §3 B2).
// Data only, registered in lounge-fish-festival FISH_FESTS (the FX5 frame):
//   - 봄 벚꽃 산천어 축제 (폭포): 30분, 산천어류 길이 합계; 산천어를 풀어 줘요;
//   - 여름 밤낚시 대회 (항구, 럭스 주최): 20분, 밤 시간 가끔 이상 희귀종의 주간 대회 점수;
//   - 가을 전어 축제 (바다): 30분, 전어 마릿수; 끝나고 30분 함께 굽기.
// Same date rule as 빙어 축제: day 6 (토요일) of the game season in the
// 28-day cycle, 21:00 KST, announced a week before. Prizes are furniture,
// titles and 낚싯대 꾸미기 only (never 범).
//
// The 밤낚시 대회 runs 20 minutes: a game day is one real hour, and the 밤
// 항구 stays open through game 17:00–08:00 (real :43–:20), so 21:00–21:20
// is all game night and dawn (isNighttime).
import { FISHING_GEAR_PAINTED } from './lounge-assets.ts';
import type { FishFestDef } from './lounge-fish-festival.ts';
import type { FurnitureDef } from './lounge-items.ts';
import type { RodLook } from './lounge-fish-gear-data.ts';

/** Reward-only furniture (one per festival, the winner's). */
export const FEST_FURN_BLOSSOM = 'furn-fest-blossom-lamp';
export const FEST_FURN_NIGHT = 'furn-fest-squid-lamp';
export const FEST_FURN_SHAD = 'furn-fest-shad-grill';

export const FX9_FESTS: readonly FishFestDef[] = [
  {
    kind: 'blossom',
    name: '벚꽃 산천어 축제',
    host: '가붕',
    season: 'spring',
    day: 6,
    hour: 21,
    minutes: 30,
    spots: ['falls'],
    place: '폭포 (마을 서쪽 폭포 소)',
    fish: ['trout', 'rainbow', 'songeo', 'blossomtrout'],
    score: 'length',
    unit: 'cm',
    boost: 3,
    stock: ['trout'],
    rules: '30분 동안 폭포에서 낚은 산천어류(산천어·무지개송어·송어) 길이를 모두 더해 겨뤄요. 축제 동안 폭포에 산천어를 풀어 줘요.',
    join: { furniture: 'furn-festival-lantern', deco: 'deco-blossom-petal' },
    top: [
      { title: '벚꽃 산천어 왕', deco: 'deco-blossom-crown', furniture: FEST_FURN_BLOSSOM },
      { title: '폭포 명인', furniture: 'furn-festival-kite' },
      { title: '폭포 장인', furniture: 'furn-festival-fan' },
    ],
    total: '산천어류를 모두 {n}cm만큼 낚았어요',
    noun: '산천어',
    say: {
      notice: '기사는 꽃잎 지는 폭포 앞에서 물러서지 않는다! 산천어를 넉넉히 풀어 두겠다!',
      win: '훌륭한 낚시였다! 오늘 폭포의 기사로 인정한다!',
    },
  },
  {
    kind: 'night',
    name: '밤낚시 대회',
    host: '럭스',
    season: 'summer',
    day: 6,
    hour: 21,
    minutes: 20,
    spots: ['harbor', 'breakwater', 'pier'],
    place: '밤 항구 (방파제·잔교도 돼요)',
    fish: [],
    score: 'rarity',
    unit: '점',
    boost: 1,
    night: true,
    rareOnly: true,
    rules: '20분 동안 밤 항구에서 낚은 가끔·드묾·전설 물고기의 대회 점수를 더해 겨뤄요. 흔한 물고기는 점수가 없어요.',
    join: { furniture: 'furn-festival-lantern', deco: 'deco-night-lantern' },
    top: [
      { title: '밤바다의 별', deco: 'deco-prism-star', furniture: FEST_FURN_NIGHT },
      { title: '밤낚시 명인', furniture: 'furn-festival-kite' },
      { title: '밤낚시 장인', furniture: 'furn-festival-fan' },
    ],
    total: '희귀종으로 모두 {n}점을 모았어요',
    noun: '희귀종',
    say: {
      notice: '토요일 밤엔 항구 등불을 하나도 빠짐없이 켜 둘게요! 반짝이는 녀석 한 마리면 순위가 확 뒤집혀요. 마지막 한 방까지 눈 떼지 마요!',
      win: '오늘 밤 제일 반짝인 사람, 바로 당신이에요! 그 빛은 숨기지 말고 낚싯대에 달고 다녀요. 다들 수고했어요!',
    },
  },
  {
    kind: 'shad',
    name: '전어 축제',
    host: '샹크스',
    season: 'autumn',
    day: 6,
    hour: 21,
    minutes: 30,
    spots: ['sea'],
    place: '바다 (마을 잔교)',
    fish: ['shad'],
    score: 'count',
    unit: '마리',
    boost: 3,
    grill: true,
    rules: '30분 동안 바다에서 낚은 전어 마릿수로 겨뤄요. 축제 동안 전어가 세 배 잘 물고, 끝나면 다 같이 전어를 구워요.',
    join: { furniture: 'furn-festival-lantern', deco: 'deco-shad-scale' },
    top: [
      { title: '전어 대왕', deco: 'deco-ember-crown', furniture: FEST_FURN_SHAD },
      { title: '전어 명인', furniture: 'furn-festival-kite' },
      { title: '전어 장인', furniture: 'furn-festival-fan' },
    ],
    total: '전어 {n}마리를 낚았어요',
    noun: '전어',
    say: {
      notice: '하하하, 가을엔 전어지! 실컷 낚고 끝나면 다 같이 구워 먹자!',
      win: '다하하, 잘 낚았다! 자, 불 피웠으니 한 마리씩 올려라!',
    },
  },
];

/** 낚싯대 꾸미기 names (lounge-fish-festival ROD_DECO_NAME). */
export const FX9_DECO_NAME: Readonly<Record<string, string>> = {
  'deco-blossom-petal': '벚꽃잎 방울',
  'deco-blossom-crown': '벚꽃 왕관 찌',
  'deco-night-lantern': '꼬마 집어등',
  'deco-prism-star': '프리즘 별 찌',
  'deco-shad-scale': '전어 비늘 술',
  'deco-ember-crown': '숯불 왕관 찌',
};
/** Rod and charm colours (lounge-fish-gear-data ROD_DECO_LOOK; no effect). */
export const FX9_DECO_LOOK: Readonly<Record<string, RodLook>> = {
  'deco-blossom-petal': { rod: '#7d5a4a', charm: '#ffc4d8' },
  'deco-blossom-crown': { rod: '#8a4f68', charm: '#ff8fb8' },
  'deco-night-lantern': { rod: '#2c3e5c', charm: '#ffd86b' },
  'deco-prism-star': { rod: '#3a3f7a', charm: '#b8f0ff' },
  'deco-shad-scale': { rod: '#5b6470', charm: '#c3d1dc' },
  'deco-ember-crown': { rod: '#6a3320', charm: '#ff7a3a' },
};

/** lounge-items FURNITURE rows (not sold). */
export const FX9_FURNITURE: readonly FurnitureDef[] = [
  { ref: FEST_FURN_BLOSSOM, name: '벚꽃 축제 등', price: 0, unsold: true },
  { ref: FEST_FURN_NIGHT, name: '밤낚시 집어등', price: 0, unsold: true },
  { ref: FEST_FURN_SHAD, name: '전어 굽는 화로', price: 0, unsold: true },
];
/** Room catalog rows (ref, name, category, mount, w, d, h): lounge-bedroom-catalog. */
export const FX9_CATALOG_ROWS = [
  [FEST_FURN_BLOSSOM, '벚꽃 축제 등', 'rare', 'small', 0.5, 0.5, 1.0],
  [FEST_FURN_NIGHT, '밤낚시 집어등', 'rare', 'floor', 0.6, 0.6, 1.3],
  [FEST_FURN_SHAD, '전어 굽는 화로', 'rare', 'floor', 0.9, 0.6, 0.7],
] as const;

// ---------------------------------------------------------------- art (atlas 7, slice-fish-atlas.mjs)
/** Room / shop art (lounge-furniture-art FURNITURE_ART). */
export const FX9_FURNITURE_ART: Readonly<Record<string, string>> = {
  [FEST_FURN_BLOSSOM]: FISHING_GEAR_PAINTED['fest-blossom-lamp'],
  [FEST_FURN_NIGHT]: FISHING_GEAR_PAINTED['fest-squid-lamp'],
  [FEST_FURN_SHAD]: FISHING_GEAR_PAINTED['fest-shad-grill'],
};
