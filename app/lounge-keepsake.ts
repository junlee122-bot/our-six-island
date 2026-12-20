// Shared gates for private, optional scenes. The text stays on the client.
// Picks are attached to one relationship, independent of chapter/memory caps.
import { NPC_HEART_POINTS, npcSpouseOf, type NpcId, type NpcLove } from './lounge-npc-data.ts';

export type Keepsake = { picks: (0 | 1)[]; day: number };
type Bond = { points: number; love?: NpcLove; keepsake?: Keepsake };

const FRIEND_HEARTS = [3, 5, 7] as const;
const ROMANCE = ['연인', '약혼', '결혼'] as const;
const depth = (love?: NpcLove) => love === 'married' ? 3 : love === 'engaged' ? 2 : love === 'dating' ? 1 : 0;

export function readKeepsake(value: unknown, npc: NpcId, love?: NpcLove): Keepsake | undefined {
  if (!value || typeof value !== 'object') return;
  const { picks, day } = value as Partial<Keepsake>;
  if (!Array.isArray(picks) || !picks.length || picks.length > (npcSpouseOf(npc) ? 3 : depth(love))) return;
  if (typeof day !== 'number' || !Number.isSafeInteger(day) || day < 0) return;
  for (const pick of picks) if (pick !== 0 && pick !== 1) return;
  return { picks: [...picks], day };
}

/** Already engaged or married? Catch up in order without skipping a choice.
 * A new day follows the bouquet / wedding clock (midnight in Korea). */
export function keepsakeStatus(npc: NpcId, row: Bond, day: number) {
  const friendly = !!npcSpouseOf(npc);
  const step = row.keepsake?.picks.length ?? 0;
  const complete = step >= 3;
  const ready = !complete && (friendly ? row.points >= FRIEND_HEARTS[step] * NPC_HEART_POINTS : depth(row.love) > step);
  const later = !!row.keepsake && row.keepsake.day < day;
  const open = ready && (!row.keepsake || later);
  const hint = complete ? '세 장을 모두 채웠어요.'
    : open ? '곁에서 말을 걸면 다음 장이 열려요.'
    : ready ? '내일 다시 말을 걸어 보세요.'
    : friendly ? `하트 ${FRIEND_HEARTS[step]}개부터 다음 장이 열려요.`
    : ['연인이 되면 첫 장이 열려요.', '약혼하면 다음 장이 열려요.', '결혼하면 마지막 장이 열려요.'][step];
  const label = friendly ? '우정' : ROMANCE[Math.min(2, step)];
  return { step, friendly, complete, open, hint, label, later };
}
