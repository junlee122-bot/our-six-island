// 협동 대물 길 안내 (FX3): the same one-step-at-a-time walk as a 함께 낚시
// 모임 (lounge-gatherings-navigation.ts), ending at the boss round's water
// stand instead of the river's. Never changes area, position or seats.
import { gatheringNavigation, type GatheringNavigation } from './lounge-gatherings-navigation.ts';
import { FISH_STAND } from './lounge-village-spots.ts';
import { SPOT_INFO, type VillageSpot } from './lounge-items.ts';

export function fishSpotNavigation(spot: VillageSpot, currentArea: string): GatheringNavigation {
  const step = gatheringNavigation('river-fishing', currentArea);
  if (step.kind !== 'outdoor' || !step.final) return step;
  return {
    ...step,
    point: { ...FISH_STAND[spot] },
    label: `${SPOT_INFO[spot]?.name ?? '물가'} (협동 대물)`,
    hint: '물가에 도착하면 E로 직접 낚시를 시작하세요. 던지면 대물이 물어요.',
  };
}
