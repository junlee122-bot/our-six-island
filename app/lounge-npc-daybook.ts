import { gameDay, gameClockText, GAME_MINUTE_MS } from './lounge-calendar.ts';
import type { NpcId } from './lounge-npc-data.ts';
import { NPC_AREA_NAMES, NPC_PLACES, npcSpot, npcTimeline, type NpcWorld } from './lounge-npc-schedule.ts';

type Stop = {
  start: number;
  clock: string;
  tomorrow: boolean;
  place: string;
  venue: string;
  label: string;
  task: boolean;
};

/** Three actual stops, not departure times or destinations of intermediate
 * walks. Only called by the selected notebook page, never by the 3D loop. */
export function npcDaybook(id: NpcId, now: number, world: NpcWorld) {
  const current = npcSpot(id, now, world);
  const day = gameDay(now);
  const next: Stop[] = [];
  let last = current.walking || current.activity === 'transit' ? '' : current.place;
  for (let d = day; d <= day + 1 && !next.length; d++) {
    for (const event of npcTimeline(id, d, world)) {
      if (event.k !== 'stay' || event.t0 <= now || event.t1 - event.t0 < 5 * GAME_MINUTE_MS) continue;
      const p = NPC_PLACES[event.place];
      if (p.hidden || event.act === 'sleep' || ['home', 'away', 'fields', 'mountain', 'library'].includes(p.area)) {
        last = '';
        continue;
      }
      // A task ending at the same counter isn't another arrival there.
      if (last === event.place && !event.routine) continue;
      last = event.place;
      const area = NPC_AREA_NAMES[p.area];
      const fallback = area === p.name ? '근무 중' : area;
      next.push({
        start: event.t0,
        clock: gameClockText(event.t0),
        tomorrow: d !== day,
        place: event.place,
        venue: p.name,
        label: event.routine?.task ?? (event.label === p.name ? fallback : event.label),
        task: !!event.routine,
      });
      if (next.length === 3) break;
    }
  }
  const closed = current.area === 'fields' || current.area === 'mountain'
    ? current.label
    : id === 'shinichi' && !world.foothill
      ? '산기슭 마을이 열리면 점집 천막에 찾아와요.'
      : '당분간은 마을에서 만날 일정이 없어요.';
  return { current, next, closed };
}
