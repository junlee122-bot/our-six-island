import { GAIT_CYCLES_PER_PHASE } from './lounge-gait.ts';

export type LocomotionMode = 'walk' | 'run';
export type LocomotionMotion = LocomotionMode | 'idle';
export type LocomotionState = {
  phase: number;
  /** The units in which phase is expressed, even while at rest. */
  mode?: LocomotionMode;
  facing: 1 | -1;
  direction: 'front' | 'back' | 'side';
  /** Smoothed speed of a remote player's displayed steps. */
  speed?: number;
};
export type LocomotionDelta = {
  distance: number;
  horizontal: number;
  /** Positive towards the camera (+z outdoors, +y on an interior floor). */
  vertical?: number;
};
type Step = { state: LocomotionState; motion: LocomotionMotion };

export const RUN_SPEED_MULTIPLIER = 1.65;
const MIN_STEP = 0.0001;

/** Use the door's inward vector at spawn without taking a step. */
export function initialLocomotion(inward?: {
  x: number;
  z: number;
}): LocomotionState {
  const state: LocomotionState = { phase: 0, facing: 1, direction: 'front' };
  return inward ? { ...state, ...heading(state, inward.x, inward.z) } : state;
}

function heading(
  state: LocomotionState,
  x: number,
  z: number,
): Pick<LocomotionState, 'direction' | 'facing'> {
  // Prefer side views for diagonals. A small dead band absorbs rounding at
  // bends and keeps near-vertical travel from repeatedly mirroring a face.
  const side =
    Math.abs(x) > MIN_STEP &&
    Math.abs(x) >= Math.abs(z) * (state.direction === 'side' ? 0.8 : 0.95);
  if (side) return { direction: 'side', facing: x < 0 ? -1 : 1 };
  if (Math.abs(z) > MIN_STEP)
    return { direction: z < 0 ? 'back' : 'front', facing: state.facing };
  return { direction: state.direction, facing: state.facing };
}

/** Bypass the usual texture throttle when changing pose or view. */
export function locomotionChanged(
  figure: { motion: LocomotionMotion; locomotion: LocomotionState },
  next: Step,
) {
  return (
    figure.motion !== next.motion ||
    figure.locomotion.facing !== next.state.facing ||
    figure.locomotion.direction !== next.state.direction
  );
}

export function advanceLocomotion(
  state: LocomotionState,
  delta: LocomotionDelta,
  mode: LocomotionMode,
  walkSpeed: number,
): Step & { footfall: boolean } {
  const distance = Number.isFinite(delta.distance)
    ? Math.max(0, delta.distance)
    : 0;
  if (distance <= MIN_STEP) return { state, motion: 'idle', footfall: false };

  const horizontal = Number.isFinite(delta.horizontal) ? delta.horizontal : 0;
  const vertical =
    delta.vertical && Number.isFinite(delta.vertical) ? delta.vertical : 0;
  // Only new travel gets the new cadence. Reinterpreting all previous travel
  // at the run rate can instantly swap the planted and swinging legs.
  const rate = GAIT_CYCLES_PER_PHASE[mode];
  const phase =
    state.mode && state.mode !== mode
      ? (state.phase * GAIT_CYCLES_PER_PHASE[state.mode]) / rate
      : state.phase;
  const next = phase + distance / Math.max(0.001, walkSpeed);
  // The two heels land half a cycle apart. Count crossings, including
  // the initial plant, so a skipped frame can't lose a footstep.
  const contact = (p: number) => Math.floor(p * rate * 2 + 1e-9);
  return {
    state: {
      phase: next,
      mode,
      ...heading(state, horizontal, vertical),
    },
    motion: mode,
    footfall: phase === 0 || contact(next) > contact(phase),
  };
}

/** Glide between position updates. Use the same catch-up distance in units
 * of walking time on the outdoor grid and the larger interior grid. */
export function remoteStepDistance(
  distance: number,
  dt: number,
  walkSpeed: number,
) {
  const speed = walkSpeed * (distance > walkSpeed * 0.23 ? 1.9 : 1.1);
  return Math.min(distance, speed * dt);
}

/**
 * Presence packets carry positions, not the run key. Measure actual motion
 * after interpolation in each scene's own units. Hysteresis smooths the
 * catch-up pulses between packets. Snaps never contribute speed or strides.
 */
export function advanceRemoteLocomotion(
  state: LocomotionState,
  delta: LocomotionDelta,
  dt: number,
  walkSpeed: number,
  snapped = false,
): Step {
  if (snapped || !(dt > 0) || !Number.isFinite(delta.distance))
    return { state: { ...state, speed: 0 }, motion: 'idle' };
  const previous = state.speed ?? 0;
  const instant = Math.min(Math.max(0, delta.distance) / dt, walkSpeed * 2);
  const speed = previous + (instant - previous) * (1 - Math.exp(-dt * 6));
  const mode =
    speed > walkSpeed * (state.mode === 'run' && previous > 0 ? 1.18 : 1.32)
      ? 'run'
      : 'walk';
  const step = advanceLocomotion(state, delta, mode, walkSpeed);
  if (step.motion === 'idle') {
    if (!state.mode || speed < walkSpeed * 0.5)
      return {
        state: previous ? { ...state, speed: 0 } : state,
        motion: 'idle',
      };
    // A short gap between samples must not re-time a frozen pose.
    return { state: { ...state, speed }, motion: state.mode };
  }
  return { state: { ...step.state, speed }, motion: step.motion };
}
