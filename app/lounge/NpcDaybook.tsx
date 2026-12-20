import { npcDaybook } from '../lounge-npc-daybook';
import type { NpcId } from '../lounge-npc-data';
import type { NpcWorld } from '../lounge-npc-schedule';
import './npc-daybook.css';

export function NpcDaybook({ npc, now, world }: { npc: NpcId; now: number; world: NpcWorld }) {
  const { current, next, closed } = npcDaybook(npc, now, world);
  const first = next[0];
  return (
    <details key={npc} className="l-daybook" data-testid="npc-daybook">
      <summary>
        하루 일과
        {first && <span>{first.tomorrow ? '다음 날' : '다음'} · {first.clock} {first.venue}</span>}
      </summary>
      {current.routine && <p>“{current.routine.line}”</p>}
      {first ? (
        <>
          <ol>
            {next.map((stop) => (
              <li key={stop.start}>
                <span>{stop.tomorrow && '다음 날 '}{stop.clock}</span>
                <div>
                  <strong>{stop.venue}</strong>
                  <small data-task={stop.task || undefined}>{stop.label}</small>
                </div>
              </li>
            ))}
          </ol>
          <small>마을 시계 기준이에요. 날씨와 장날, 축제에 따라 일과가 달라져요.</small>
        </>
      ) : <p>{closed}</p>}
    </details>
  );
}
