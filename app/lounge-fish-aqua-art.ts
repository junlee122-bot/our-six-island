// 보여 주는 수집 (FX4) art: the painted 낚시 keepsakes (atlas 5) as room and
// shop art for the new pieces. 대형 수족관 keeps its furniture-sheet painting.
// The tank windows say where the swimming fish go (fractions of the card).
import { FISHING_GEAR_PAINTED } from './lounge-assets.ts';
import { AQUA_LARGE, AQUA_MID, AQUA_SMALL, GYOTAKU, TROPHY_BOSS } from './lounge-fish-aqua-data.ts';

export const AQUA_FURNITURE_ART: Readonly<Record<string, string>> = {
  [AQUA_SMALL]: FISHING_GEAR_PAINTED['aqua-small'],
  [AQUA_MID]: FISHING_GEAR_PAINTED['aqua-mid'],
  [GYOTAKU]: FISHING_GEAR_PAINTED.gyotaku,
  [TROPHY_BOSS]: FISHING_GEAR_PAINTED['trophy-boss'],
};
/** Water inside each aquarium's painting: x0, x1, y0, y1 as fractions of the card (y from the top). */
export const AQUA_WINDOW: Readonly<Record<string, readonly [number, number, number, number]>> = {
  [AQUA_SMALL]: [0.16, 0.84, 0.36, 0.8],
  [AQUA_MID]: [0.1, 0.9, 0.26, 0.82],
  [AQUA_LARGE]: [0.07, 0.93, 0.17, 0.55],
};
/** The paper inside the 어탁 frame and the whole 대물 plaque (clickable; the 어탁 shows the species' ink print). */
export const TAKU_WINDOW: Readonly<Record<string, readonly [number, number, number, number]>> = {
  [GYOTAKU]: [0.17, 0.83, 0.27, 0.86],
  [TROPHY_BOSS]: [0.05, 0.95, 0.12, 0.88],
};
