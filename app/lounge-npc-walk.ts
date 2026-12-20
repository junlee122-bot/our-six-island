import { LOUNGE_ASSETS } from './lounge-assets.ts';
import { gaitFrame } from './lounge-gait.ts';
import { initialLocomotion } from './lounge-locomotion.ts';
import type { NpcId } from './lounge-npc-data.ts';

// The same 4:5 canvas and 97% sole line as the resident portraits. Each row
// contains the two alternating contacts on either side of a neutral pose.
export const RESIDENT_WALKS: Record<NpcId, string> = {
  volibas: LOUNGE_ASSETS.residentWalkVolibas,
  janna: LOUNGE_ASSETS.residentWalkJanna,
  beatrice: LOUNGE_ASSETS.residentWalkBeatrice,
  bocchi: LOUNGE_ASSETS.residentWalkBocchi,
  captain: LOUNGE_ASSETS.residentWalkCaptain,
  carpenter: LOUNGE_ASSETS.residentWalkCarpenter,
  frieren: LOUNGE_ASSETS.residentWalkFrieren,
  gabung: LOUNGE_ASSETS.residentWalkGabung,
  gwen: LOUNGE_ASSETS.residentWalkGwen,
  haku: LOUNGE_ASSETS.residentWalkHaku,
  himmel: LOUNGE_ASSETS.residentWalkHimmel,
  lumi: LOUNGE_ASSETS.residentWalkLumi,
  lux: LOUNGE_ASSETS.residentWalkLux,
  maehwa: LOUNGE_ASSETS.residentWalkMaehwa,
  makima: LOUNGE_ASSETS.residentWalkMakima,
  mercy: LOUNGE_ASSETS.residentWalkMercy,
  misun: LOUNGE_ASSETS.residentWalkMisun,
  muzan: LOUNGE_ASSETS.residentWalkMuzan,
  nasera: LOUNGE_ASSETS.residentWalkNasera,
  nilah: LOUNGE_ASSETS.residentWalkNilah,
  nyamo: LOUNGE_ASSETS.residentWalkNyamo,
  ornn: LOUNGE_ASSETS.residentWalkOrnn,
  realtor: LOUNGE_ASSETS.residentWalkRealtor,
  rose: LOUNGE_ASSETS.residentWalkRose,
  shinichi: LOUNGE_ASSETS.residentWalkShinichi,
  sinjjajang: LOUNGE_ASSETS.residentWalkSinjjajang,
  thresh: LOUNGE_ASSETS.residentWalkThresh,
  tsunade: LOUNGE_ASSETS.residentWalkTsunade,
  yanineko: LOUNGE_ASSETS.residentWalkYanineko,
};

const ROW = { front: 0, side: 1, back: 2 } as const;
const STRIDE = [0, 1, 2, 1] as const;
type Point = { x: number; z: number };

/** Orient on the ground plane even when the camera looks steeply down.
 * A conversation changes only the view of a stationary resident. */
export function residentWalkPose(
  facing: number,
  right: Point,
  phase: number,
  walking: boolean,
  reduced: boolean,
  partner?: Point,
) {
  const turn = !walking && partner && Math.hypot(partner.x, partner.z) > 0.05;
  const x = turn ? partner.x : Math.sin(facing);
  const z = turn ? partner.z : Math.cos(facing);
  const { direction, facing: flip } = initialLocomotion({
    x: x * right.x + z * right.z,
    z: z * right.x - x * right.z,
  });
  const step = walking && !reduced ? STRIDE[gaitFrame('walk', phase, 4)] : 1;
  return { direction, flip, step, cell: ROW[direction] * 3 + step };
}

/** UV origin in Three.js is bottom left. Cell numbers start at the top left. */
export function walkOffset(cell: number) {
  return { x: (cell % 3) / 3, y: (2 - Math.floor(cell / 3)) / 3 };
}
