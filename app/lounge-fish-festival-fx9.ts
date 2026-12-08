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

// ---------------------------------------------------------------- art (inline, no image files)
const W = 200,
  OUT = '#5a4636';
const svg = (h: number, body: string) =>
  'data:image/svg+xml;charset=utf-8,' +
  encodeURIComponent(
    `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${h}" viewBox="0 0 ${W} ${h}"><g stroke="${OUT}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">${body}</g></svg>`,
  );
const petals = (cx: number, cy: number, r: number) =>
  [0, 72, 144, 216, 288]
    .map((a) => {
      const x = cx + Math.cos((a * Math.PI) / 180) * r,
        y = cy + Math.sin((a * Math.PI) / 180) * r;
      return `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${(r * 0.7).toFixed(1)}" fill="#ffc4d8"/>`;
    })
    .join('') + `<circle cx="${cx}" cy="${cy}" r="${(r * 0.5).toFixed(1)}" fill="#ff8fb8"/>`;
/** Room / shop art (lounge-furniture-art FURNITURE_ART). */
export const FX9_FURNITURE_ART: Readonly<Record<string, string>> = {
  // A paper lantern on a short stand, painted with cherry blossoms.
  [FEST_FURN_BLOSSOM]: svg(
    400,
    `<rect x="92" y="300" width="16" height="80" fill="#8a6a52"/><rect x="60" y="370" width="80" height="18" rx="6" fill="#6b4a2e"/>
     <rect x="70" y="80" width="60" height="16" rx="4" fill="#6b4a2e"/><rect x="70" y="290" width="60" height="16" rx="4" fill="#6b4a2e"/>
     <rect x="52" y="94" width="96" height="198" rx="40" fill="#fff4f0"/>${petals(84, 150, 14)}${petals(120, 220, 12)}${petals(90, 260, 9)}`,
  ),
  // A harbor squid-boat lamp: a tall post with a big glowing bulb.
  [FEST_FURN_NIGHT]: svg(
    433,
    `<circle cx="100" cy="110" r="78" fill="#ffe9a8" stroke="none" opacity=".45"/>
     <rect x="92" y="150" width="16" height="250" fill="#4a5a6e"/><rect x="50" y="396" width="100" height="22" rx="6" fill="#2c3e5c"/>
     <path d="M60 150 H140 L128 168 H72 Z" fill="#2c3e5c"/><ellipse cx="100" cy="104" rx="40" ry="50" fill="#ffd86b"/>
     <path d="M84 84 Q100 70 116 84" fill="none" stroke="#fff6d0" stroke-width="5"/>`,
  ),
  // A charcoal brazier with a grill and two shad on it.
  [FEST_FURN_SHAD]: svg(
    156,
    `<path d="M30 70 H170 L150 130 H50 Z" fill="#5a5a60"/><rect x="40" y="128" width="12" height="22" fill="#3c3c42"/><rect x="148" y="128" width="12" height="22" fill="#3c3c42"/>
     <path d="M48 80 H152" stroke="#ff7a3a" stroke-width="10" opacity=".8"/><path d="M26 62 H174" stroke-width="5"/>
     <path d="M50 62 V56 M80 62 V56 M110 62 V56 M140 62 V56" stroke-width="3"/>
     <path d="M42 50 Q70 30 96 48 L106 40 L104 58 L96 52 Q70 66 42 50 Z" fill="#c3d1dc"/><path d="M104 46 Q130 26 158 44 L168 36 L166 54 L158 48 Q130 62 104 46 Z" fill="#aebdc9"/>
     <circle cx="52" cy="47" r="3" fill="${OUT}" stroke="none"/><circle cx="114" cy="43" r="3" fill="${OUT}" stroke="none"/>`,
  ),
};
