import type { CloudRoomView } from '../lounge-cloud-room';
import { npcWorldFromFlags } from '../lounge-npc-schedule.ts';
import type { NpcSocialContext } from '../lounge-romance';

/** Both the speech box and notebook must check the world the player sees. */
export function npcInteractionContext(me: CloudRoomView['players'][number] | undefined, life: CloudRoomView['life']): NpcSocialContext {
  return {
    area: me?.area ?? 'village',
    home: me?.home,
    actor: me?.actor ?? -1,
    x: me?.x,
    y: me?.y,
    fishing: !!life?.me.fishing.pending,
    companion: life?.companion?.me.out?.npc ?? null,
    ...npcWorldFromFlags(life?.flags),
  };
}
