import { useEffect } from 'react';
import type { Reaction } from '../lounge-reaction';
import { showTalkStance, type TalkTarget } from '../lounge-talk-stance';

/** Keep the pose stable as text types and clock/room snapshots arrive. */
export function useTalkStance(
  { npc, friend }: TalkTarget,
  { face, gesture, warmth }: Reaction,
  cueKey: string,
) {
  useEffect(() => {
    const target: TalkTarget = npc !== undefined ? { npc } : { friend };
    return showTalkStance(target, { face, gesture, warmth }, performance.now());
  }, [npc, friend, face, gesture, warmth, cueKey]);
}
