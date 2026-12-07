// 표류물 (낚시 대확장 FX7 · D3, handover/design/design-fishing-expansion-2026-12.md §5, §C3).
// The day after a storm (lounge-fish-events.ts afterStormDay), the sea leaves
// things on the 항구 구역 quay edge. Not fish: ten kinds of 표류물, written into
// the 수첩's 표류물 tab (angling.u[uid].flot, noteFlot) and paid out in plain
// goods the village already has (wood, ore, bait, a little 범; design §8).
// FX3's 유리병 편지 ('bottle') stays a fishing find of its own (it never washes
// up here); the 난파선 상자 is the 'driftcrate' FX3 already painted.
// Every friend finds their own copy at each point (friends never race for it).
// Pure data: spread into DRIFTS (lounge-fish-sights-data.ts), no imports.

export type DriftReward = { items?: Readonly<Record<string, number>>; beom?: number };
export type DriftKind = { id: string; name: string; note: string; weight: number; reward: DriftReward };

/** Order = 수첩 order (after FX3's bottle). Weights: how often each washes up. */
export const FX7_DRIFT_KINDS: readonly DriftKind[] = [
  { id: 'driftwood', name: '하얀 유목', note: '파도에 오래 씻겨 뼈처럼 하얘진 나무. 장작으로 쓸 만해요.', weight: 22, reward: { items: { wood: 5 } } },
  { id: 'seaglass', name: '바다 유리 조각', note: '모서리가 둥글게 닳은 초록 유리. 햇빛에 비추면 예뻐요.', weight: 18, reward: { beom: 200 } },
  { id: 'fishnet', name: '찢어진 그물', note: '어디서 끊겨 온 그물 뭉치. 걸린 새우를 미끼로 쓸 수 있어요.', weight: 16, reward: { items: { 'bait-shrimp': 3 } } },
  { id: 'buoy', name: '길 잃은 부표', note: '먼 항구 이름이 적힌 빨간 부표. 구리 고리가 달려 있어요.', weight: 13, reward: { items: { copper: 3 } } },
  { id: 'coconut', name: '떠내려온 야자열매', note: '여섯섬 쪽에서 흘러온 걸까요? 흔들면 찰랑 소리가 나요.', weight: 12, reward: { items: { shell: 2 } } },
  { id: 'driftcrate', name: '난파선 상자', note: '바닷물에 불은 나무 상자. 못과 판자를 쓸 수 있어요.', weight: 9, reward: { items: { wood: 6, iron: 2 } } },
  { id: 'shipbell', name: '녹슨 배 종', note: '바다 밑에서 오래 울렸을 종. 두드리면 아직 맑게 울려요.', weight: 5, reward: { items: { iron: 3 }, beom: 300 } },
  { id: 'mapscrap', name: '오래된 지도 조각', note: '여섯섬 바닷길이 그려진 낡은 지도 한 귀퉁이. 신문사에서 사 갔어요.', weight: 5, reward: { beom: 600 } },
  { id: 'compass', name: '고장 난 나침반', note: '바늘이 늘 바다 쪽만 가리켜요. 금 테두리를 녹이면 쓸 만해요.', weight: 4, reward: { items: { gold: 1 } } },
  { id: 'pearlshell', name: '진주조개', note: '입을 살짝 벌린 커다란 조개. 안에 작은 원석이 박혀 있어요.', weight: 3, reward: { items: { gem: 1 } } },
];
export const FX7_DRIFT_BY_ID: Readonly<Record<string, DriftKind>> = Object.fromEntries(FX7_DRIFT_KINDS.map((d) => [d.id, d]));
/** For DRIFTS (the 수첩 표류물 tab): id, name and note only. */
export const FX7_DRIFTS: readonly { id: string; name: string; note: string }[] = FX7_DRIFT_KINDS.map(({ id, name, note }) => ({ id, name, note }));

/**
 * Where things wash up: the 항구 구역 quay edge, just north of the shore line
 * (HARBOR_SHORE_Z 3), clear of the benches, lamps, crates and the pier root.
 */
export const DRIFT_POINTS: readonly { id: string; x: number; z: number }[] = [
  { id: 'w', x: -25, z: 2.3 },
  { id: 'mw', x: -12.5, z: 2.4 },
  { id: 'me', x: 7.5, z: 2.4 },
  { id: 'e', x: 14, z: 2.3 },
];
export const isDriftPoint = (id: unknown): id is string => typeof id === 'string' && DRIFT_POINTS.some((p) => p.id === id);
/** How close to a drift you must stand to pick it up (client; the server adds CAST_SLACK). */
export const DRIFT_REACH = 1.3;
