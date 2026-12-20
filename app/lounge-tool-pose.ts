import { NODE_BY_ID } from './lounge-growth-data.ts';
import type { LifeAction } from './lounge-life.ts';

type Tool = 'hoe' | 'can' | 'axe' | 'pickaxe';
type Swing = { tool: Tool; start: number; result?: { time: number; accepted: boolean } };

function workTool(action: LifeAction): Tool | undefined {
  switch (action.kind) {
    case 'till':
      return 'hoe';
    case 'water':
    case 'waterFriend':
      return 'can';
    case 'chop':
      return NODE_BY_ID[action.node]?.kind === 'shroom' ? undefined : 'axe';
    case 'clearGate':
      return 'axe';
    case 'smash':
    case 'mineRock':
      return 'pickaxe';
  }
}

/** A room-local visual cue, sampled by the active scene on its own frame clock.
 * A slow reply to the previous tile cannot interrupt the next swing. */
export class ToolActions {
  current?: Swing;

  begin(action: LifeAction, start = performance.now()) {
    const tool = workTool(action);
    if (!tool) return;
    const swing: Swing = { tool, start };
    this.current = swing;
    return (accepted: boolean, time = performance.now()) => {
      if (this.current === swing && !swing.result) swing.result = { time, accepted };
    };
  }
}

const ease = (v: number) => {
  const t = Math.min(1, Math.max(0, v));
  return t * t * (3 - 2 * t);
};
const LIFT_MS = 125;

// In the sprite's canonical 320 px frame. Angles are measured clockwise
// from the horizontal. Rotate the upper arm first, then pivot the forearm
// at its new elbow and close the glove around the tool's local origin.
export function toolPose({ tool, start, result }: Swing, now: number, side = false, back = false) {
  const age = Math.max(0, now - start);
  if (age >= 5000) return null;
  const can = tool === 'can';
  const hold = can ? 205 : 42;
  const sinceReply = result ? now - result.time : -Infinity;
  const cancel = result && !result.accepted;
  const stroke = cancel ? -Infinity : Math.min(age - LIFT_MS, sinceReply);
  const release = stroke - 100 - hold;
  if ((cancel && sinceReply >= 120) || release >= 155) return null;
  const retract = ease((cancel ? sinceReply : release) / (cancel ? 120 : 155));
  const lift = ease((cancel ? result.time - start : age) / LIFT_MS) * (1 - retract);
  const strike = ease(stroke / 100) * (1 - retract);
  const phase = cancel ? 'cancel' : release >= 0 ? 'recover' : stroke >= 100 ? (can ? 'pour' : 'contact')
    : stroke >= 0 ? 'strike' : age >= LIFT_MS ? 'ready' : 'lift';
  const shoulderX = side ? -6 : 33;
  const shoulderY = 152;
  const upper = (side ? 1.58 : 1.33) - lift * (can ? 0.35 : 0.53) + strike * (back ? -0.18 : 0.07);
  const elbowX = shoulderX + 34 * Math.cos(upper);
  const elbowY = shoulderY + 34 * Math.sin(upper);
  const forearm = 1.4 - lift * (can ? 1.65 : 2.28) + strike * (back ? 0.45 : can ? 0.33 : 1.54);
  const handX = elbowX + 39 * Math.cos(forearm);
  const handY = elbowY + 39 * Math.sin(forearm);
  const angle = can
    ? -0.17 * lift + 0.88 * strike
    : 0.24 - 1.48 * lift + (back ? 1.24 : tool === 'axe' ? 1.89 : 2.17) * strike;
  return { tool, phase, shoulderX, shoulderY, elbowX, elbowY, handX, handY, angle, pour: phase === 'pour' ? (stroke - 100) / hold : 0 };
}

export type ToolPose = NonNullable<ReturnType<typeof toolPose>>;
