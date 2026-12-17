import type { NpcId } from './lounge-npc-data.ts';
import { hostCell, HOST_SHEET, HOST_CELL } from './lounge-host-sprites.ts';
import type { DealerMood } from './lounge-dealer-lines.ts';
import type { Reaction } from './lounge-reaction.ts';
import { NPCS } from './lounge-npc-data.ts';

// Landmarks in each source painting, never inferred from a resident's name,
// age or outfit. Two eyes also define the local angle of a tilted face.
export type Marks = readonly [
  leftX: number,
  leftY: number,
  rightX: number,
  rightY: number,
  eyeWidth: number,
  eyeHeight: number,
  mouthX: number,
  mouthY: number,
  mouthWidth: number,
  mouthHeight: number,
  portraitWidth: number,
];

const pictures: Record<Exclude<NpcId, 'lumi'>, Marks> = {
  maehwa: [287, 140, 331, 124, 21, 9, 316, 159, 23, 8, 265],
  captain: [294, 92, 327, 84, 14, 5, 315, 113, 31, 8, 245],
  realtor: [291, 107, 322, 101, 19, 4, 313, 152, 31, 5, 296],
  misun: [274, 151, 317, 141, 23, 23, 301, 184, 17, 20, 313],
  carpenter: [324, 125, 361, 140, 17, 10, 334, 161, 25, 11, 280],
  rose: [290, 236, 341, 217, 25, 23, 321, 255, 22, 6, 381],
  nyamo: [284, 256, 374, 251, 45, 32, 331, 292, 23, 5, 490],
  gwen: [285, 206, 347, 192, 30, 27, 321, 231, 26, 6, 352],
  nasera: [290, 185, 335, 170, 23, 11, 319, 209, 20, 5, 333],
  frieren: [298, 125, 340, 118, 17, 9, 322, 151, 13, 3, 284],
  thresh: [310, 119, 355, 113, 21, 14, 337, 144, 30, 11, 294],
  sinjjajang: [350, 184, 377, 186, 12, 5, 361, 212, 16, 3, 266],
  volibas: [318, 101, 351, 110, 15, 6, 329, 138, 20, 7, 260],
  janna: [271, 148, 316, 155, 22, 16, 286, 186, 25, 17, 314],
  gabung: [318, 135, 351, 136, 14, 6, 332, 169, 28, 14, 249],
  lux: [330, 111, 372, 130, 19, 12, 342, 150, 24, 15, 293],
  himmel: [293, 112, 331, 103, 16, 8, 316, 137, 21, 4, 254],
  beatrice: [297, 152, 342, 147, 19, 14, 324, 178, 10, 3, 309],
  bocchi: [286, 123, 337, 117, 21, 21, 313, 154, 11, 4, 297],
  tsunade: [295, 114, 339, 128, 15, 10, 307, 152, 23, 5, 278],
  makima: [334, 90, 370, 103, 15, 12, 348, 127, 18, 4, 240],
  yanineko: [295, 130, 338, 118, 17, 14, 317, 156, 12, 4, 274],
  muzan: [284, 114, 320, 99, 15, 7, 307, 136, 21, 4, 248],
  nilah: [316, 115, 359, 109, 20, 11, 341, 137, 23, 5, 269],
  haku: [305, 81, 343, 89, 14, 6, 317, 116, 17, 3, 260],
  ornn: [282, 200, 322, 187, 10, 7, 306, 213, 13, 3, 383],
  mercy: [284, 139, 322, 126, 17, 12, 308, 158, 18, 5, 274],
  shinichi: [302, 102, 344, 93, 18, 10, 332, 129, 24, 5, 252],
};
// This artist supplied full poses. Preserve the original expression on each
// cell, including the already closed eyes and the illustrated open mouth.
const poses: Record<DealerMood, Marks> = {
  calm: [185, 193, 255, 193, 41, 33, 220, 227, 27, 5, 379],
  smile: [177, 193, 261, 187, 39, 6, 220, 222, 32, 16, 379],
  focus: [189, 193, 259, 193, 43, 32, 221, 226, 15, 4, 379],
  wow: [184, 196, 255, 196, 41, 32, 220, 233, 14, 16, 379],
  sorry: [182, 200, 255, 197, 42, 30, 219, 234, 18, 5, 379],
};
export function portraitArt(npc: NpcId, face: Reaction['face']) {
  const mood: DealerMood =
    face === 'laugh'
      ? 'smile'
      : face === 'wow'
        ? 'wow'
        : face === 'think' || face === 'jealous'
          ? 'focus'
          : face === 'sorry' || face === 'worried'
            ? 'sorry'
            : 'calm';
  const art = NPCS[npc].art;
  if (npc === 'lumi' && art.kind === 'sheet') {
    const { x, y } = hostCell(mood);
    return {
      url: HOST_SHEET[art.host],
      x,
      y,
      w: HOST_CELL.w,
      h: HOST_CELL.h,
      marks: poses[mood],
      mood,
    };
  }
  if (npc === 'lumi' || art.kind !== 'image') return;
  return {
    url: art.asset,
    x: 0,
    y: 0,
    w: 660,
    h: 990,
    marks: pictures[npc],
    mood,
  };
}

export function portraitCrop(m: Marks, compact: boolean) {
  const [lx, ly, rx, ry, , , , , , , wide] = m;
  const eyeLine = (ly + ry) / 2;
  const w = compact ? wide * 0.71 : wide,
    h = compact ? w : w * 1.5;
  const x = (lx + rx) / 2 - w / 2;
  const y = Math.max(-20, eyeLine - h * (compact ? 0.52 : 0.325));
  return { x, y, w, h };
}
