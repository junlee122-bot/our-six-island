'use client';
// 전설 사냥 (낚시 FX6 · A3): the 수첩's 전설 page (each legend's stage —
// 소문 / 흔적 / 결전 / 완료 — and its clue lines), the note under a cast that
// was a legend's 흔적 or a 결전 that got away, and the reel's 2단계 banner.
// Data from the server view (lounge-fish-legend.ts fishLegendView).
import type { CloudRoomView } from '../lounge-cloud-room';
import type { LifeView } from '../lounge-life';
import { josa } from '../lounge-text';
import { FISH_BY_ID, ITEM_BY_ID } from '../lounge-items';
import { LEGEND_STAGE_NAME, type LegendStage } from '../lounge-fish-legend';
import { LEGEND_STORY_BY_FISH, legendViewLocked } from '../lounge-fish-legend-data';
import { NPCS } from '../lounge-npc-data';
import { GUILD_RANK_NAMES } from '../lounge-fish-guild-data';
import { EmptyState } from '../ui/EmptyState';
import { Glyph } from '../ui/Glyph';
import { FishArt } from './FishArt';
import './fish-legend.css';

const STAGES: readonly LegendStage[] = ['rumor', 'trace', 'duel', 'done'];
/** The 조합 rank that opens a rumor tier (GUILD_RUMOR_TIER: 선임 1, 명인 2, 장인 3). */
const TIER_RANK: Readonly<Record<number, string>> = { 1: GUILD_RANK_NAMES[2], 2: GUILD_RANK_NAMES[3], 3: GUILD_RANK_NAMES[4] };

/** What to do next, one line. */
function nextLine(stage: LegendStage, locked: boolean, tier: number, tellers: string[], triedToday?: boolean) {
  if (stage === 'done') return '낚았어요. 어탁과 추억 앨범에 남았어요.';
  if (locked) return `낚시조합 ${TIER_RANK[tier] ?? '장인'} 등급이 되면 소문을 들을 수 있어요.`;
  if (stage === 'rumor') return `${tellers.join('·')}에게 말을 걸어 보세요. 언젠가 이야기를 꺼낼 거예요.`;
  if (stage === 'trace') return '소문의 장소와 때에 낚싯대를 던지면 특별한 입질이 와요.';
  return triedToday ? '오늘 결전은 끝났어요. 다음 게임일(늦어도 실제 1시간 안)에 다시 도전해요.' : '같은 장소와 때에 다시 던지면 전설이 물어요. 결전은 게임 하루에 한 번이에요.';
}

export function LegendBookPage({ view }: { view: CloudRoomView }) {
  const g = view.life?.fishLegend;
  if (!g) return <EmptyState glyph="star" title="전설 기록을 불러오는 중이에요" />;
  const done = g.rows.filter((r) => r.stage === 'done').length;
  return (
    <section className="l-fj-section fl" aria-label="전설 사냥" data-testid="fj-legend">
      <p className="fl-intro">
        전설은 소문 → 흔적 → 결전 순서로 만나요. 주민에게 소문을 듣고, 그 장소와 때에 흔적을 보고, 결전에서 2단계 손맛을 이겨 내면 낚을 수 있어요. 소문을 듣지 않은 전설은 물지 않아요.
        <small>
          낚은 전설 {done}/{g.rows.length} · 소문 단계 {g.tier}/3
        </small>
      </p>
      <ul className="fl-list">
        {g.rows.map((r) => {
          const f = FISH_BY_ID[r.fish],
            story = LEGEND_STORY_BY_FISH[r.fish];
          const stage = r.stage ?? 'rumor',
            locked = legendViewLocked(g, r),
            tier = story?.tier ?? 3;
          const known = stage !== 'rumor';
          const tellers = (story?.npcs ?? []).map((n) => NPCS[n].name);
          const baitName = story ? (ITEM_BY_ID[story.bait]?.name ?? story.bait) : undefined;
          return (
            <li key={r.fish} className="fl-row" data-stage={stage} data-locked={locked || undefined} data-testid={`legend-${r.fish}`}>
              <span className="fl-art" data-known={known || undefined}>
                <FishArt id={r.fish} size={48} unknown={stage !== 'done'} />
              </span>
              <div className="fl-body">
                <b className="fl-name">
                  {known ? (f?.name ?? r.fish) : '이름 모를 전설'}
                  {locked && <Glyph name="lock" size={13} />}
                </b>
                <ol className="fl-steps" aria-label={`단계: ${LEGEND_STAGE_NAME[stage]}`}>
                  {STAGES.map((s, i) => (
                    <li key={s} data-on={STAGES.indexOf(stage) >= i || undefined} data-now={stage === s || undefined}>
                      {LEGEND_STAGE_NAME[s]}
                    </li>
                  ))}
                </ol>
                {known && story && (
                  <p className="fl-clue" data-testid="legend-clue">
                    <span className="fl-tag">소문</span> {story.clue}
                    {r.toldBy && <small> · {NPCS[r.toldBy]?.name}에게 들음</small>}
                  </p>
                )}
                {r.seen && story && (
                  <p className="fl-clue" data-testid="legend-sign">
                    <span className="fl-tag" data-kind="sign">흔적</span> {story.sign}
                    {baitName && <small> · 맞는 미끼: {baitName}</small>}
                  </p>
                )}
                <small className="fl-next">{nextLine(stage, locked, tier, tellers, r.triedToday)}</small>
              </div>
            </li>
          );
        })}
      </ul>
    </section>
  );
}

/** Under a cast result: a legend's 흔적, or a 결전 that got away. Null otherwise. */
export function LegendResultNote({ sign, duel }: { sign?: string; duel?: string }) {
  if (sign) {
    const story = LEGEND_STORY_BY_FISH[sign];
    return (
      <div className="fl-note" data-kind="sign" data-testid="legend-sign-note">
        <strong>
          <Glyph name="spark" size={16} /> 특별한 입질이었어요!
        </strong>
        <p>{story?.sign ?? '무언가 커다란 것이 지나갔어요.'}</p>
        <small>
          수첩 전설 쪽에 흔적을 적었어요{story ? ` · 맞는 미끼: ${ITEM_BY_ID[story.bait]?.name ?? story.bait}` : ''}. 다음엔 결전이에요.
        </small>
      </div>
    );
  }
  if (duel) {
    return (
      <div className="fl-note" data-kind="duel" data-testid="legend-duel-note">
        <strong>{josa(FISH_BY_ID[duel]?.name ?? '전설', '이/가')} 깊은 물로 사라졌어요.</strong>
        <small>실패가 아니에요. 다음 게임일(늦어도 실제 1시간 안)에 같은 곳에서 다시 결전할 수 있어요.</small>
      </div>
    );
  }
  return null;
}

/** For the fishing sheet: is the hooked fight a 결전 (its setup has a turn). */
export const isDuelSetup = (setup: { phase2?: unknown } | null | undefined) => !!setup?.phase2;

/** 돌아온 오늘 / menus: legends in their 결전 stage (for a reminder line). */
export const duelsReady = (life: LifeView | null | undefined) => (life?.fishLegend?.rows ?? []).filter((r) => r.stage === 'duel' && !r.triedToday).length;
