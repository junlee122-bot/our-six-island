import { NPCS, type NpcId } from '../lounge-npc-data';
import { keepsakeStatus } from '../lounge-keepsake';
import { KEEPSAKES } from '../lounge-keepsake-lines';
import type { NpcRelation } from '../lounge-romance';
import './keepsake-log.css';

export function KeepsakeLog({ npc, row, day }: { npc: NpcId; row: NpcRelation; day: number }) {
  const { step, open, hint, friendly, complete, later } = keepsakeStatus(npc, row, day);
  const { title, scenes } = KEEPSAKES[npc];
  return (
    <section className="l-npc-story l-keepsake" data-testid="npc-keepsake-log" data-ready={open || undefined}>
      <h4>{friendly ? '우정' : '연애'} 수첩 · {title} <span>{step}/3</span></h4>
      <p className="l-npc-next">{complete && later ? '곁에서 ‘그날의 기억’을 골라 뒷이야기를 들어 보세요.' : hint}</p>
      {step > 0 && (
        <details className="l-npc-details" key={npc}>
          <summary>나눈 이야기 다시 읽기</summary>
          {row.keepsake?.picks.map((pick, i) => {
            const part = scenes[i];
            const [said, answer] = part.replies[pick];
            const earlier = row.keepsake?.picks[i - 1];
            return (
              <div key={part.open}>
                <strong>{i + 1}장 · {NPCS[npc].name}</strong>
                {earlier !== undefined && <p>{scenes[i - 1].replies[earlier][2]}</p>}
                <p>{part.open}</p>
                <p className="l-keepsake-me">나 · {said}</p>
                <p>{answer}</p>
              </div>
            );
          })}
        </details>
      )}
    </section>
  );
}
