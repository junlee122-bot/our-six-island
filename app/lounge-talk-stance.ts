import type { NpcId } from './lounge-npc-data.ts';
import {
  initialLocomotion,
  type LocomotionState,
} from './lounge-locomotion.ts';
import type { Reaction } from './lounge-reaction.ts';

type Point = { x: number; z: number };
export type TalkTarget =
  | { npc: NpcId; friend?: never }
  | { friend: number; npc?: never };
type TalkStance = TalkTarget & { reaction: Reaction; started: number };

// Owned only by the currently visible speech box. The scene's already-running
// frame loop reads this, without waking React, the world clock, or the server.
let current: TalkStance | undefined;
export function showTalkStance(
  target: TalkTarget,
  reaction: Reaction,
  started: number,
) {
  const stance = { ...target, reaction, started };
  current = stance;
  // Late unmounts (e.g. switching from a companion to a normal conversation)
  // must never dismiss a more recent speaker.
  return () => {
    if (current === stance) current = undefined;
  };
}

export const talkStance = () => current;

/** Temporary draw options only. Never overwrite a walk's phase, target or facing. */
export function facePartner(
  normal: LocomotionState,
  me: Point,
  partner?: Point,
  reaction?: Reaction,
): LocomotionState & { reaction?: Reaction } {
  if (!partner) return normal;
  const x = partner.x - me.x,
    z = partner.z - me.z;
  const { direction, facing } =
    Math.hypot(x, z) < 0.04 ? normal : initialLocomotion({ x, z });
  return { ...normal, direction, facing, reaction };
}

export type TalkPose = { tilt: number; height: number };
/** A single beat per page, eased back to standing. The sprite pivots at the
 * soles and the sign follows the listener's side of the screen. */
export function talkPose(
  stance: TalkStance | undefined,
  now: number,
  right: number,
  reduced: boolean,
): TalkPose | undefined {
  if (!stance || reduced) return;
  const { gesture, warmth } = stance.reaction;
  if (gesture === 'still') return;
  const duration =
    gesture === 'recoil'
      ? 490
      : gesture === 'lean' || gesture === 'shy'
        ? 970
        : 710;
  const u = (now - stance.started) / duration;
  if (!(u >= 0 && u < 1)) return;
  const pulse = Math.sin(Math.PI * u) ** 2;
  const towards = right < 0 ? 1 : -1;
  const lean = towards * pulse;
  switch (gesture) {
    case 'tilt':
      return { tilt: -lean * 0.066, height: 1 };
    case 'nod':
      return { tilt: lean * 0.015, height: 1 - pulse * 0.041 };
    case 'laugh':
      return {
        tilt: -lean * 0.035,
        height: 1 + Math.sin(4 * Math.PI * u) * pulse * 0.041,
      };
    case 'recoil':
      return { tilt: -lean * 0.076, height: 1 + pulse * 0.025 };
    case 'bow':
      return { tilt: lean * 0.048, height: 1 - pulse * 0.069 };
    case 'shy':
      return { tilt: -lean * 0.043, height: 1 - pulse * 0.036 };
    case 'lean':
      return {
        tilt: lean * (0.037 + 0.012 * warmth),
        height: 1 - pulse * 0.013,
      };
  }
}

/** Upright sprites with a pivot at the soles. */
export function applyTalkPose(
  mesh: { rotation: { z: number }; scale: { y: number } },
  pose?: TalkPose,
  baseHeight = 1,
) {
  const tilt = pose?.tilt ?? 0;
  const height = pose?.height ?? baseHeight;
  if (mesh.rotation.z === tilt && mesh.scale.y === height) return false;
  mesh.rotation.z = tilt;
  mesh.scale.y = height;
  return true;
}

/** A standing guest or a shopkeeper with a single drawing. */
export function poseStandingNpc(
  mesh: {
    position: { x: number };
    rotation: { z: number };
    scale: { x: number; y: number };
  },
  id: NpcId | undefined,
  listenerX: number,
  t: number,
  reduced: boolean,
) {
  const stance = talkStance();
  const speaking = id && id === stance?.npc;
  const towards = listenerX - mesh.position.x;
  const flip = speaking && towards < -0.05 ? -1 : 1;
  const turned = mesh.scale.x !== flip;
  if (turned) mesh.scale.x = flip;
  return (
    applyTalkPose(
      mesh,
      speaking ? talkPose(stance, t, towards, reduced) : undefined,
    ) || turned
  );
}
