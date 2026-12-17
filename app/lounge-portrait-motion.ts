import type { Reaction } from './lounge-reaction.ts';

export type Expression = Reaction['face'];
// Settle into a quiet expression after each beat. Gaze is relative to the
// speaker's eyes, not the canvas. Negative curves turn the mouth down.
const features: Record<
  Expression,
  readonly [number, number, number, number, number]
> = {
  // eyelid openness, mouth curve, cheek warmth, pupil shift, resting tilt
  calm: [1, 0, 0, 0, 0],
  smile: [0.94, 0.21, 0.12, 0.02, -0.014],
  laugh: [0.04, 0.33, 0.27, 0, -0.024],
  wow: [1.1, 0, 0.08, 0, 0.016],
  shy: [0.84, 0.15, 0.57, -0.1, 0.048],
  fond: [0.89, 0.24, 0.37, 0.04, -0.033],
  worried: [0.96, -0.14, 0, 0.04, 0.03],
  think: [0.88, -0.015, 0, 0.11, -0.042],
  sorry: [0.8, -0.14, 0, -0.06, 0.04],
  jealous: [0.72, -0.12, 0.14, -0.13, 0.026],
};
export const reactionLabel: Record<Expression, string> = {
  calm: '차분한 표정',
  smile: '미소',
  laugh: '활짝 웃음',
  wow: '놀란 표정',
  shy: '수줍은 표정',
  fond: '다정한 미소',
  worried: '걱정스러운 표정',
  think: '생각에 잠긴 표정',
  sorry: '미안한 표정',
  jealous: '질투 어린 표정',
};
const clamp = (n: number) => Math.max(0, Math.min(1, n));
const smooth = (t: number) => clamp(t) ** 2 * (3 - 2 * clamp(t));
const pulse = (t: number, start: number, duration: number) =>
  Math.sin(Math.PI * clamp((t - start) / duration)) ** 2;

/** Pure timing in seconds since a new line. No timer state leaks between
 * dialogue scenes or into networked relationship data. */
export function portraitMotion(
  npc: string,
  r: Reaction,
  elapsed: number,
  talking: boolean,
  reduced: boolean,
) {
  const [open, curve, warmth, look, tilt] = features[r.face];
  let hash = 0;
  for (let i = 0; i < npc.length; i++)
    hash = (hash * 31 + npc.charCodeAt(i)) % 101;
  const seed = hash / 101;
  const time = Number.isFinite(elapsed) ? Math.max(0, elapsed) : 0;
  const t = reduced ? 0 : time * (0.94 + 0.12 * seed);
  const gentle =
    r.face === 'shy' ||
    r.face === 'smile' ||
    r.face === 'fond' ||
    r.face === 'laugh';
  const affection = gentle ? r.warmth / 3 : 0;
  const phase = (t + seed * 1.7) % (3.7 + seed * 1.22);
  const blink = reduced ? 0 : pulse(phase, 2.47, 0.185);
  const settle = reduced ? 1 : smooth(t / 0.35);
  const blush = reduced ? 1 : smooth((t - 0.05) / 0.47);
  const drawBack = pulse(t, 0, 0.36);
  let rotation = tilt * settle,
    dx = 0,
    dy = 0,
    scale = 1,
    eyes = open,
    glance = look;
  const beat = pulse(t, 0.05, 0.62);
  if (!reduced) {
    switch (r.gesture) {
      case 'nod':
        dy += 0.023 * beat;
        rotation += 0.014 * beat;
        break;
      case 'tilt':
        rotation -= 0.045 * pulse(t, 0, 0.86);
        dx -= 0.011 * beat;
        break;
      case 'laugh':
        dy -= 0.031 * pulse(t, 0.02, 0.33) + 0.018 * pulse(t, 0.35, 0.33);
        rotation += 0.034 * beat;
        break;
      case 'recoil':
        dy -= 0.022 * drawBack;
        scale -= 0.055 * drawBack;
        rotation -= 0.023 * drawBack;
        break;
      case 'shy':
        dy += 0.026 * beat;
        dx -= 0.021 * beat;
        rotation += 0.041 * beat;
        eyes *= 1 - 0.98 * pulse(t, 0.12, 0.46);
        glance *= 1 - 0.74 * smooth((t - 0.42) / 0.63);
        break;
      case 'lean':
        scale += 0.044 * beat + 0.019 * settle;
        dx += 0.018 * beat;
        break;
      case 'bow':
        dy += 0.039 * pulse(t, 0, 0.9);
        rotation += 0.028 * beat;
        eyes *= 1 - pulse(t, 0.1, 0.62);
        break;
      case 'still':
        break;
    }
    const breathe = Math.sin(2 * Math.PI * (t / (3.4 + seed) + seed));
    dy += 0.0028 * breathe;
    scale += 0.003 * breathe;
    if (r.face === 'laugh' && t > 0.8) eyes += 0.85 * smooth((t - 0.8) / 0.35);
    if (r.face === 'think' || r.face === 'jealous')
      glance *= 1 - 0.75 * smooth((t - 0.72) / 0.62);
  }
  const jaw =
    reduced || !talking
      ? 0
      : Math.max(0, Math.sin(t * 26)) * (0.62 + 0.38 * Math.sin(t * 11) ** 2);
  return {
    rotation,
    dx,
    dy,
    scale: scale + 0.023 * affection * settle,
    eye: eyes * (1 - blink),
    curve,
    glance,
    cheek: Math.min(0.68, (warmth + affection * 0.12) * blush),
    jaw,
  };
}
export type PortraitPose = ReturnType<typeof portraitMotion>;
