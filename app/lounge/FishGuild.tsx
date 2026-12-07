'use client';
// 낚시조합 (낚시 대확장 FX2) screens: the guild board (오늘의 의뢰 3건, 등급과
// 조합 점수, 다음 등급 보상, 가붕의 낚시 입문), the 수첩's 조합 page (업적 20개,
// 낚시터·계절 완성), and the one-line notice on 돌아온 오늘. The server decides
// everything (lounge-fish-guild.ts); these only read `life.fishGuild` and send
// guildAccept / guildClaim.
import type { CloudRoom, CloudRoomView } from '../lounge-cloud-room';
import type { LifeView } from '../lounge-life';
import { ITEM_BY_ID, SPOT_INFO } from '../lounge-items';
import { SEASON_INFO } from '../lounge-calendar';
import { FISHING_GEAR_PAINTED } from '../lounge-assets';
import {
  GUILD_ACHIEVEMENTS,
  GUILD_BAIT,
  GUILD_DECO_NAME,
  GUILD_RANK_NAMES,
  GUILD_RANK_PTS,
  MENTOR_HELLO,
  MENTOR_STEPS,
  MENTOR_TEXT,
  type GuildPrize,
} from '../lounge-fish-guild-data';
import { formatBeom } from '../lounge-text';
import { Modal } from './Modal';
import { FishArt } from './FishArt';
import { ItemIcon } from './ItemIcon';
import { NpcPortrait } from './NpcPortrait';
import { useLifeAction } from './LifePanels';
import { useNow } from './use-now';
import type { Notify } from './Toast';
import { GameButton } from '../ui/GameButton';
import { Glyph } from '../ui/Glyph';
import { EmptyState } from '../ui/EmptyState';
import './fish-guild.css';

type Guild = NonNullable<LifeView['fishGuild']>;
type Req = Guild['board']['reqs'][number];
/** Where the board is open: 낚시조합 (harbor), 등불 잡화점 (before the harbor), or elsewhere (수첩, 돌아온 오늘). */
export type GuildBoardAt = 'harbor' | 'general' | 'away';

const ACH_BY_ID = new Map(GUILD_ACHIEVEMENTS.map((a) => [a.id, a]));
const itemName = (id: string) => ITEM_BY_ID[id]?.name ?? id;
const hhmm = (ms: number) => {
  const m = Math.max(0, Math.ceil(ms / 60_000));
  return m >= 60 ? `${Math.floor(m / 60)}시간 ${m % 60}분` : `${m}분`;
};
/** Where requests are reported, as the board names it. */
export const guildPlace = (harbor: boolean) => (harbor ? '항구 낚시조합' : '등불 잡화점');

/** "칭호 ‘선임 낚시꾼’ · 낚시조합 깃발 · 조합 표적 미끼 2개 · 500범" */
export function prizeParts(p: GuildPrize): string[] {
  return [
    ...(p.title ? [`칭호 ‘${p.title}’`] : []),
    ...(p.furniture ? [itemName(p.furniture) === p.furniture ? '낚시조합 깃발' : itemName(p.furniture)] : []),
    ...(p.deco ? [GUILD_DECO_NAME[p.deco] ?? '낚싯대 꾸미기'] : []),
    ...(p.items ?? []).map(([id, n]) => `${itemName(id)} ${n}개`),
    ...(p.beom ? [formatBeom(p.beom)] : []),
  ];
}

/** Rank and points with the bar to the next rank. */
function RankCard({ g }: { g: Guild }) {
  const cur = GUILD_RANK_PTS[g.rank],
    next = g.next?.pts;
  const pct = next ? Math.max(0, Math.min(100, Math.round(((g.pts - cur) / (next - cur)) * 100))) : 100;
  return (
    <section className="fg-rank" aria-label="조합 등급" data-testid="guild-rank" data-rank={g.rank}>
      <div className="fg-rank-head">
        <span className="fg-badge" data-rank={g.rank}>
          <Glyph name={g.rank >= 3 ? 'crown' : 'award'} size={16} />
          {g.rankName}
        </span>
        <b>조합 점수 {g.pts.toLocaleString()}</b>
        {g.pending > 0 && <small className="fg-pending">협동 대물 +{g.pending}점 (다음 행동 때 더해져요)</small>}
      </div>
      <ol className="fg-ladder" aria-label={`등급 ${g.rank + 1}/5`}>
        {GUILD_RANK_NAMES.map((n, i) => (
          <li key={n} data-on={i <= g.rank || undefined} aria-current={i === g.rank ? 'step' : undefined}>
            {n}
          </li>
        ))}
      </ol>
      {g.next ? (
        <>
          <div className="fg-bar" aria-hidden="true">
            <span style={{ width: `${pct}%` }} />
          </div>
          <div className="fg-next" data-testid="guild-next">
            {g.next.prize.furniture && (
              // oxlint-disable-next-line nextjs/no-img-element -- Painted icon at a fixed size.
              <img src={FISHING_GEAR_PAINTED['guild-flag']} alt="" width={40} height={40} draggable={false} />
            )}
            {!g.next.prize.furniture && g.next.prize.deco && (
              // oxlint-disable-next-line nextjs/no-img-element -- Painted icon at a fixed size.
              <img src={FISHING_GEAR_PAINTED['rod-charm']} alt="" width={40} height={40} draggable={false} />
            )}
            <span>
              <b>
                다음 등급 {g.next.name} · {(g.next.pts - g.pts).toLocaleString()}점 남음
              </b>
              <small>보상: {prizeParts(g.next.prize).join(' · ')}</small>
              {g.next.opens && <small>열리는 것: {g.next.opens}</small>}
            </span>
          </div>
        </>
      ) : (
        <p className="fg-note">최고 등급 장인이에요. 조합의 모든 문이 열려 있어요.</p>
      )}
    </section>
  );
}

function ReqRow({ r, at, harbor, busy, onAccept, onClaim }: { r: Req; at: GuildBoardAt; harbor: boolean; busy: boolean; onAccept: () => void; onClaim: () => void }) {
  const here = at !== 'away' && (at === 'harbor') === harbor;
  const state = r.done ? 'done' : r.met ? 'met' : r.accepted ? 'accepted' : 'open';
  return (
    <li className="fg-req" data-state={state} data-testid={`guild-req-${r.id}`}>
      {r.fish ? <FishArt id={r.fish} size={40} /> : <span className="fg-req-new"><Glyph name="book" size={22} /></span>}
      <span className="fg-req-body">
        <b>{r.text}</b>
        <small>
          {formatBeom(r.beom)} · 조합 점수 {r.pts}
          {r.bait && (
            <span className="fg-bait">
              <ItemIcon id={GUILD_BAIT} size={16} /> + {itemName(GUILD_BAIT)}
            </span>
          )}
        </small>
        {state === 'accepted' && <small className="fg-hint">받은 뒤 낚은 물고기만 인정돼요. 낚으면 조합에서 알아서 확인해요.</small>}
        {state === 'met' && !here && <small className="fg-hint">조건을 채웠어요! {guildPlace(harbor)} 게시판에서 보고해요.</small>}
      </span>
      {state === 'done' ? (
        <span className="l-tag" data-testid="guild-req-done">
          <Glyph name="check" size={12} /> 보고 끝
        </span>
      ) : state === 'met' ? (
        <GameButton size="s" variant="primary" glyph="send" disabled={busy || !here} disabledReason={here ? undefined : `${guildPlace(harbor)}에서 보고해요`} onClick={onClaim} data-testid="guild-claim">
          보고하기
        </GameButton>
      ) : state === 'accepted' ? (
        <span className="l-tag" data-testid="guild-req-accepted">
          <Glyph name="hook" size={12} /> 낚는 중
        </span>
      ) : (
        <GameButton size="s" glyph="clipboard" disabled={busy} onClick={onAccept} data-testid="guild-accept">
          의뢰 받기
        </GameButton>
      )}
    </li>
  );
}

/** 가붕의 낚시 입문: four steps, his voice. Hidden once finished, except a one-line 수료 note. */
export function MentorCard({ g }: { g: Guild }) {
  const step = Math.min(g.mentor.step, MENTOR_STEPS.length);
  if (g.mentor.done)
    return (
      <p className="fg-mentor-done" data-testid="guild-mentor-done">
        <Glyph name="shield" size={14} /> 가붕의 낚시 입문 수료 · {MENTOR_TEXT.request.done}
      </p>
    );
  const cur = MENTOR_STEPS[step];
  return (
    <section className="fg-mentor" aria-label="가붕의 낚시 입문" data-testid="guild-mentor" data-step={step}>
      <NpcPortrait npc="gabung" className="fg-mentor-face" />
      <div>
        <b>가붕의 낚시 입문 · {step}/{MENTOR_STEPS.length}</b>
        <p className="fg-say">“{step === 0 ? `${MENTOR_HELLO} ` : `${MENTOR_TEXT[MENTOR_STEPS[step - 1]].done} `}{MENTOR_TEXT[cur].ask}”</p>
        <ol className="fg-steps">
          {MENTOR_STEPS.map((s, i) => (
            <li key={s} data-done={i < step || undefined} data-now={i === step || undefined}>
              {i < step ? <Glyph name="check" size={12} /> : <span>{i + 1}</span>} {MENTOR_TEXT[s].title}
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}

/** The guild board: today's three requests, my rank, the next prize and 가붕's lessons. */
export function GuildBoard({ room, view, notify, at }: { room: CloudRoom; view: CloudRoomView; notify: Notify; at: GuildBoardAt }) {
  const g = view.life?.fishGuild;
  const [run, busy] = useLifeAction(room, notify);
  const now = useNow(true, 60_000) + view.clockOffset;
  if (!g) return <EmptyState glyph="clipboard" title="조합 게시판을 불러오는 중이에요" />;
  const harbor = g.board.harbor;
  const left = g.board.reqs.filter((r) => !r.done).length;
  return (
    <div className="fg" data-testid="guild-board" data-at={at}>
      <RankCard g={g} />
      <section className="fg-reqs" aria-label="오늘의 의뢰">
        <header>
          <b>오늘의 희귀 어종 의뢰</b>
          <small>
            마을 모두 같은 의뢰 · 남은 의뢰 {left}/{g.board.reqs.length} · 새 의뢰까지 {hhmm(g.board.resetAt - now)}
          </small>
        </header>
        {g.board.reqs.length ? (
          <ul>
            {g.board.reqs.map((r) => (
              <ReqRow
                key={r.id}
                r={r}
                at={at}
                harbor={harbor}
                busy={busy}
                onAccept={() => void run({ kind: 'guildAccept', id: r.id }, '의뢰를 받았어요. 이제부터 낚은 물고기가 인정돼요.')}
                onClaim={() => void run({ kind: 'guildClaim', id: r.id }, `의뢰를 보고했어요! ${formatBeom(r.beom)}과 조합 점수 ${r.pts}점을 받았어요.`, 'coin')}
              />
            ))}
          </ul>
        ) : (
          <EmptyState glyph="fish" title="오늘은 의뢰가 없어요" />
        )}
        {at === 'away' && <p className="fg-note">의뢰는 어디서나 받을 수 있고, 보고는 {guildPlace(harbor)} 게시판에서 해요.</p>}
      </section>
      <MentorCard g={g} />
    </div>
  );
}

/** 수첩 조합 page: board (accept only), achievements and 수첩 completion. */
export function GuildBookPage({ room, view, notify }: { room: CloudRoom; view: CloudRoomView; notify: Notify }) {
  const g = view.life?.fishGuild;
  if (!g) return <EmptyState glyph="clipboard" title="조합 기록을 불러오는 중이에요" />;
  const doneN = g.ach.filter((a) => a.done).length;
  return (
    <section className="l-fj-section" aria-label="낚시조합" data-testid="fj-guild">
      <GuildBoard room={room} view={view} notify={notify} at="away" />
      <h4 className="fg-h">
        낚시 업적 {doneN}/{g.ach.length}
      </h4>
      <ul className="fg-ach" data-testid="guild-ach">
        {g.ach.map((a) => {
          const def = ACH_BY_ID.get(a.id);
          if (!def) return null;
          return (
            <li key={a.id} data-done={a.done || undefined}>
              <b>
                {a.done && <Glyph name="check" size={12} />} {def.name}
              </b>
              <small>{def.text}</small>
              <small>
                {Math.min(a.progress, def.goal)}/{def.goal}
                {def.pts ? ` · 조합 점수 ${def.pts}` : ''}
                {def.title ? ` · 칭호 ‘${def.title}’` : ''}
              </small>
            </li>
          );
        })}
      </ul>
      <h4 className="fg-h">수첩 완성</h4>
      <p className="fg-note">낚시터 하나를 다 채우면 미끼 묶음, 계절 하나를 다 채우면 칭호와 찌 꾸미기를 받아요.</p>
      <ul className="fg-comp" data-testid="guild-comp">
        {g.book.spots.map((s) => (
          <li key={s.spot} data-done={s.done || undefined}>
            <b>{SPOT_INFO[s.spot]?.name ?? s.spot}</b>
            <small>
              {s.have}/{s.total}
              {s.done ? ' · 완성' : ''}
            </small>
          </li>
        ))}
        {g.book.seasons.map((s) => (
          <li key={s.season} data-done={s.done || undefined} data-kind="season">
            <b>{SEASON_INFO[s.season].name} 물고기</b>
            <small>
              {s.have}/{s.total}
              {s.done ? ' · 완성' : ''}
            </small>
          </li>
        ))}
      </ul>
      {(g.titles.length > 0 || g.decos.length > 0) && (
        <p className="fg-note" data-testid="guild-titles">
          받은 칭호: {g.titles.join(' · ') || '없음'}
          {g.decos.length ? ` · 낚싯대 꾸미기: ${g.decos.map((d) => GUILD_DECO_NAME[d] ?? d).join(' · ')}` : ''}
        </p>
      )}
      <p className="fg-note">
        지금까지 의뢰 {g.stats.requests}건 · 협동 대물 {g.stats.boss}번 · 놓치지 않고 잡기 {g.stats.perfect}번 · 비 오는 밤 {g.stats.rainNight}종
      </p>
    </section>
  );
}

/** The board as its own window (from 돌아온 오늘 and the menu). */
export function GuildBoardModal({ room, view, notify, onClose }: { room: CloudRoom; view: CloudRoomView; notify: Notify; onClose: () => void }) {
  return (
    <Modal title="낚시조합 게시판" onClose={onClose} wide className="l-life-modal">
      <GuildBoard room={room} view={view} notify={notify} at="away" />
    </Modal>
  );
}

/** 돌아온 오늘: one line about today's requests (null before the view arrives). */
export function GuildTodayNotice({ life, onOpen }: { life: LifeView | null | undefined; onOpen?: () => void }) {
  const g = life?.fishGuild;
  if (!g || !g.board.reqs.length) return null;
  const reqs = g.board.reqs;
  const met = reqs.filter((r) => r.met && !r.done).length,
    taken = reqs.filter((r) => r.accepted && !r.done && !r.met).length,
    open = reqs.filter((r) => !r.accepted && !r.done).length;
  const line =
    met > 0
      ? `보고할 의뢰 ${met}건! ${guildPlace(g.board.harbor)} 게시판에서 보상을 받아요.`
      : open === 0 && taken === 0
        ? '오늘 의뢰를 모두 끝냈어요. 내일 새 의뢰가 붙어요.'
        : `${reqs.filter((r) => !r.done).map((r) => r.text).join(' · ')}${taken ? ` · 받은 의뢰 ${taken}건` : ''}`;
  return (
    <p className="fg-notice" data-testid="return-board-guild" data-met={met || undefined}>
      <Glyph name="clipboard" size={15} />
      <span>
        <b>오늘의 조합 의뢰</b> · {g.rankName} {g.pts.toLocaleString()}점
        <small>{line}</small>
      </span>
      {onOpen && (
        <button type="button" className="l-secondary" onClick={onOpen} data-testid="return-board-guild-open">
          게시판 보기
        </button>
      )}
    </p>
  );
}
