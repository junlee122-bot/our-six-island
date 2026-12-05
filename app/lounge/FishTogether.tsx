'use client';
// 함께 하는 낚시 (낚시 대확장 FX3) screens: the 협동 대물 bar over the water,
// its result card, the notices (돌아온 오늘 · 친구 목록 · 마을 게시판), the
// 유리병 편지 panel, the 배 위 사건 banner and the 수첩 pages (목격, 표류물,
// 함께 낚은 날). The server decides everything (lounge-fish-together.ts); these
// only read `life.fishx` and send the actions.
import { useEffect, useRef, useState, type ReactNode } from 'react';
import type { CloudRoom, CloudRoomView } from '../lounge-cloud-room';
import { FISH_BY_ID, SPOT_INFO, type Spot, type VillageSpot } from '../lounge-items';
import type { AnglerLast, AnglingView } from '../lounge-fish-engine';
import { BOTTLE_SPOTS, type FishxView } from '../lounge-fish-together';
import { SIGHTINGS, DRIFTS } from '../lounge-fish-sights-data';
import { FISHING_FINDS_PAINTED } from '../lounge-assets';
import { ACTORS } from '../lounge-roster';
import { formatBeom, josa } from '../lounge-text';
import { Modal } from './Modal';
import { FishArt } from './FishArt';
import { useLifeAction } from './LifePanels';
import { useNow } from './use-now';
import type { Notify } from './Toast';
import { GameButton } from '../ui/GameButton';
import { EmptyState } from '../ui/EmptyState';
import './fish-together.css';

type Boss = NonNullable<FishxView['boss']['current']>;
const nameOf = (a: number) => ACTORS[a] ?? '친구';
const fishName = (id: string) => FISH_BY_ID[id]?.name ?? '대물';
const spotName = (s: Spot) => SPOT_INFO[s]?.name ?? s;
const WEEK = ['일', '월', '화', '수', '목', '금', '토'];
/** "화요일 21:00" in KST. */
export function bossWhen(at: number) {
  const d = new Date(at + 9 * 3_600_000);
  return `${d.getUTCMonth() + 1}월 ${d.getUTCDate()}일 ${WEEK[d.getUTCDay()]}요일 ${String(d.getUTCHours()).padStart(2, '0')}:${String(d.getUTCMinutes()).padStart(2, '0')}`;
}
const agoText = (ms: number) => {
  const m = Math.max(0, Math.floor(ms / 60_000));
  if (m < 60) return m < 1 ? '방금' : `${m}분 전`;
  const h = Math.floor(m / 60);
  return h < 24 ? `${h}시간 전` : `${Math.floor(h / 24)}일 전`;
};
const leftText = (ms: number) => {
  const s = Math.max(0, Math.ceil(ms / 1000));
  return `${Math.floor(s / 60)}분 ${String(s % 60).padStart(2, '0')}초`;
};

/** The shared stamina bar and the 기여도 순위 (bigger fighters first). */
export function BossMeter({ boss, compact = false }: { boss: Boss; compact?: boolean }) {
  const left = Math.max(0, boss.hp - boss.dmg);
  const pct = Math.round((left / Math.max(1, boss.hp)) * 100);
  return (
    <div className="ft-meter" data-testid="boss-meter" data-status={boss.status}>
      <div className="ft-meter-bar" role="progressbar" aria-label={`${fishName(boss.fish)} 남은 힘`} aria-valuemin={0} aria-valuemax={boss.hp} aria-valuenow={left}>
        <span style={{ width: `${pct}%` }} />
      </div>
      <small>
        남은 힘 {left.toLocaleString()} / {boss.hp.toLocaleString()} · 함께 {boss.fighters.length}명
      </small>
      {!compact && boss.fighters.length > 0 && (
        <ol className="ft-rank" aria-label="기여도 순위">
          {boss.fighters.map((f, i) => (
            <li key={f.actor}>
              <b>{i + 1}</b> {nameOf(f.actor)} <small>{f.d.toLocaleString()} · {f.n}번{f.cm ? ` · ${f.cm}cm` : ''}</small>
            </li>
          ))}
        </ol>
      )}
    </div>
  );
}

/**
 * Over the water: the boss at this spot (bar, ranking, my hits), or a pointer
 * to the water where it is now; the 배 위 사건 banner; letters waiting.
 */
export function FishTogetherBar({ room, view, spot, notify }: { room: CloudRoom; view: CloudRoomView; spot: Spot; notify: Notify }) {
  const fx = view.life?.fishx;
  const now = useNow(!!fx?.boss.current || !!fx?.seaEvent, 1_000) + view.clockOffset;
  const sighted = useRef('');
  const ev = fx?.seaEvent;
  // 배 위 사건: write the 목격 once per event (the server checks the boat and the clock).
  useEffect(() => {
    if (!ev || spot !== 'offshore' || sighted.current === `${ev.kind}:${ev.start}`) return;
    sighted.current = `${ev.kind}:${ev.start}`;
    notify(`${ev.text} 3분 동안 희귀한 물고기가 두 배로 물어요.`, 'info');
    void room.life({ kind: 'fishSight' });
  }, [ev, spot, room, notify]);
  if (!fx) return null;
  const boss = fx.boss.current;
  const open = boss && boss.status === 'open' && now < boss.endsAt ? boss : null;
  return (
    <>
      {ev && spot === 'offshore' && now < ev.end && (
        <div className="ft-banner" data-kind="sea" data-testid="fish-sea-event" role="status">
          <strong>{ev.text}</strong>
          <small>희귀종 ×2 · {leftText(ev.end - now)} 남음</small>
        </div>
      )}
      {open && open.spot === spot && (
        <div className="ft-banner" data-kind="boss" data-testid="fish-boss-bar" role="status">
          <FishArt id={open.fish} size={40} />
          <span className="ft-banner-body">
            <strong>협동 대물 · {fishName(open.fish)}</strong>
            <small>
              던지면 대물이 물어요. 손맛으로 힘을 깎아요 · {open.myHits}/{open.hitsMax}번 · {leftText(open.endsAt - now)} 남음
            </small>
            <BossMeter boss={open} />
          </span>
        </div>
      )}
      {open && open.spot !== spot && (
        <div className="ft-banner" data-kind="hint" data-testid="fish-boss-elsewhere">
          <small>
            지금 {spotName(open.spot)}에서 {josa(fishName(open.fish), '이/가')} 기다려요 · {leftText(open.endsAt - now)} 남음
          </small>
        </div>
      )}
    </>
  );
}

/** The result card of one boss fight (reason 'boss'). */
export function FishBossResult({ view, spot, result, children }: { view: CloudRoomView; spot: Spot; result: Omit<AnglerLast, 'at'>; children?: ReactNode }) {
  const fx = view.life?.fishx;
  const hit = fx?.boss.myLastHit;
  const boss = fx?.boss.current;
  const id = result.fish ?? boss?.fish ?? '';
  return (
    <div className={`l-catch${hit?.won ? ' is-ok' : ''}`} data-testid="fish-result" data-fish={id} data-boss="1">
      <div className="l-catch-info ft-boss-info">
        <FishArt id={id} size={48} className="ft-boss-art" />
        <h3>{hit?.won ? `해냈어요! ${josa(fishName(id), '을/를')} 낚았어요` : result.ok ? '대물을 끌어당겼어요' : '대물이 줄을 끊고 달아났어요'}</h3>
        <p data-testid="boss-hit">
          {hit?.over
            ? '이번 대물 시간이 끝났거나 내 차례를 다 썼어요. 다음 대물 때 다시 만나요.'
            : `대물의 힘을 ${(hit?.d ?? 0).toLocaleString()} 깎았어요.`}
        </p>
        <span className="l-catch-tags">
          {result.perfect && <span className="l-catch-tag" data-kind="perfect">완벽하게 버팀</span>}
          {result.seconds !== undefined && <span className="l-catch-tag">겨루기 {result.seconds}초</span>}
          {result.easy && <span className="l-catch-tag">쉬운 손맛 · 받는 대물 크기 상한</span>}
        </span>
        {boss && (boss.status !== 'open' || boss.spot !== spot) && <BossMeter boss={boss} compact />}
        {hit?.won && boss?.myCm ? <p className="l-angler-tip">함께한 친구 모두가 {josa(fishName(id), '을/를')} 받았어요. 내 것은 {boss.myCm}cm · 가방과 추억 앨범을 확인해요.</p> : null}
      </div>
      {children}
    </div>
  );
}

/** A note on the catch card when that catch brought up a bottle. */
export function BottleFoundNote({ view }: { view: CloudRoomView }) {
  const b = view.life?.fishx?.bottles;
  const l = b?.got[0];
  const clock = useNow(true, 5_000);
  const now = (view.life?.serverNow ?? 0) || clock;
  if (!l || l.read || now - l.got > 20_000) return null;
  return (
    <p className="l-angler-tip ft-found" data-testid="bottle-found">
      유리병이 함께 걸려 올라왔어요! {josa(nameOf(l.a), '이/가')} {agoText(l.got - l.at)} 띄운 병이에요. 아래 ‘유리병’에서 읽어 봐요.
    </p>
  );
}

/** Notices: the next rounds (a week ahead), or the one open now. For 돌아온 오늘 · 친구 목록 · 마을 게시판. */
export function FishBossNotice({
  fx,
  clockOffset,
  onGuide,
  testid = 'boss-notice',
}: {
  fx: FishxView | undefined;
  clockOffset: number;
  onGuide?: (spot: VillageSpot) => void;
  testid?: string;
}) {
  const now = useNow(true, 30_000) + clockOffset;
  if (!fx) return null;
  const cur = fx.boss.current;
  const open = cur && cur.status === 'open' && now < cur.endsAt ? cur : null;
  const next = fx.boss.next.find((n) => n.startsAt > now);
  if (!open && !next) return null;
  const target = open ?? next!;
  return (
    <p className="ft-notice" data-testid={testid} data-open={open ? '1' : undefined}>
      <FishArt id={target.fish} size={24} />
      <span>
        {open ? (
          <>
            <b>협동 대물 진행 중</b> · {spotName(open.spot)}의 {fishName(open.fish)} · 남은 힘 {Math.max(0, open.hp - open.dmg).toLocaleString()}
          </>
        ) : (
          <>
            <b>협동 대물 예고</b> · {bossWhen(next!.startsAt)} {spotName(next!.spot)}에 {fishName(next!.fish)} (30분)
          </>
        )}
      </span>
      {onGuide && (
        <GameButton size="s" glyph="compass" onClick={() => onGuide(target.spot)} data-testid={`${testid}-guide`}>
          길 안내
        </GameButton>
      )}
    </p>
  );
}

/** 유리병 편지: launch at the water (with an empty bottle), read and answer letters fished up. */
export function BottlePanel({ room, view, spot, notify, onClose }: { room: CloudRoom; view: CloudRoomView; spot: Spot; notify: Notify; onClose: () => void }) {
  const b = view.life?.fishx?.bottles;
  const [run, busy] = useLifeAction(room, notify);
  const [text, setText] = useState('');
  const [re, setRe] = useState<string | null>(null);
  const clock = useNow(true, 5_000);
  const now = (view.life?.serverNow ?? 0) || clock;
  const canLaunch = BOTTLE_SPOTS.includes(spot);
  // Letters count as read once the panel has been opened with them on it.
  const marked = useRef(new Set<string>());
  useEffect(() => {
    for (const l of b?.got ?? [])
      if (!l.read && !marked.current.has(l.id)) {
        marked.current.add(l.id);
        void room.life({ kind: 'bottleRead', id: l.id });
      }
  }, [b?.got, room]);
  if (!b) return null;
  const replyTo = re ? b.got.find((l) => l.id === re) : undefined;
  const launch = async () => {
    const ok = await run({ kind: 'bottleLaunch', spot, text, ...(re ? { re } : {}) }, '유리병을 바다로 띄워 보냈어요.');
    if (ok) {
      setText('');
      setRe(null);
    }
  };
  return (
    <Modal title="유리병 편지" onClose={onClose} className="l-life-modal ft-bottle-modal">
      <section className="ft-bottle" data-testid="bottle-panel">
        <p>
          빈 유리병 <b data-testid="bottle-empty">{b.empty}</b>개 · 바다를 떠도는 병 {b.afloat}개 (내 병 {b.mine}개) · 빈 병은 시장 거리 등불 잡화점에서 {formatBeom(b.price)}
        </p>
        {canLaunch ? (
          <div className="ft-bottle-write">
            {replyTo && (
              <p className="ft-bottle-re">
                {nameOf(replyTo.a)}에게 답장 <button type="button" className="l-ink" onClick={() => setRe(null)}>답장 취소</button>
              </p>
            )}
            <textarea
              value={text}
              maxLength={b.textMax}
              onChange={(e) => setText(e.target.value)}
              placeholder="누가 건질지 모르는 편지를 써요 (우편과 같은 규칙)"
              aria-label="유리병 편지"
              data-testid="bottle-text"
            />
            <span className="ft-bottle-row">
              <small>
                {text.length}/{b.textMax}
              </small>
              <GameButton glyph="send" disabled={busy || !text.trim() || b.empty < 1} disabledReason={b.empty < 1 ? '빈 유리병이 없어요' : undefined} onClick={() => void launch()} data-testid="bottle-launch">
                띄우기
              </GameButton>
            </span>
          </div>
        ) : (
          <p className="l-angler-tip">유리병은 바다나 강 물가에서 띄울 수 있어요.</p>
        )}
        <h3>건진 편지</h3>
        {b.got.length ? (
          <ul className="ft-letters" data-testid="bottle-letters">
            {b.got.map((l) => (
              <li key={l.id}>
                <small>
                  {josa(nameOf(l.a), '이/가')} {agoText(now - l.at)} 띄운 병{l.re !== undefined ? ` · ${nameOf(l.re)}에게 보낸 답장` : ''}
                </small>
                <q>{l.text}</q>
                {canLaunch && (
                  <button type="button" className="l-ink" onClick={() => setRe(l.id)} data-testid="bottle-reply">
                    답장 띄우기
                  </button>
                )}
              </li>
            ))}
          </ul>
        ) : (
          <EmptyState glyph="wave" title="아직 건진 병이 없어요" hint="바다나 강에서 낚시하다 보면 가끔 걸려 올라와요." />
        )}
      </section>
    </Modal>
  );
}

/** The 잡화점's bottle shelf (inside 등불 잡화점). */
export function BottleShelf({ room, view, notify }: { room: CloudRoom; view: CloudRoomView; notify: Notify }) {
  const b = view.life?.fishx?.bottles;
  const [run, busy] = useLifeAction(room, notify);
  if (!b) return null;
  return (
    <div className="ft-shelf" data-testid="bottle-shelf">
      {/* oxlint-disable-next-line nextjs/no-img-element -- Painted icon at a fixed size. */}
      <img src={FISHING_FINDS_PAINTED.bottle} alt="" width={32} height={32} draggable={false} />
      <span>
        <b>빈 유리병</b> <small>편지를 넣어 물가에서 띄워요 · 가진 병 {b.empty}/5</small>
      </span>
      <GameButton size="s" glyph="coin" disabled={busy || b.empty >= 5} disabledReason={b.empty >= 5 ? '5개까지 가질 수 있어요' : undefined} onClick={() => void run({ kind: 'bottleBuy' }, '빈 유리병을 샀어요.')} data-testid="bottle-buy">
        {formatBeom(b.price)}
      </GameButton>
    </div>
  );
}

// ---------------------------------------------------------------- 수첩
const dateText = (at: number) => {
  const d = new Date(at + 9 * 3_600_000);
  return `${d.getUTCMonth() + 1}/${d.getUTCDate()}`;
};
/** 목격 (고래 · 돌고래 · 바다거북 · 어군). */
export function SeenPage({ a }: { a: AnglingView }) {
  const seen = a.me.seen ?? {};
  return (
    <section className="l-fj-section" aria-label="목격 기록" data-testid="fj-seen">
      <p>먼바다 배 위에서 가끔 바다 친구들이 지나가요. 그때 배에 탄 모두가 3분 동안 희귀한 물고기를 두 배로 만나요.</p>
      <ul className="ft-book">
        {SIGHTINGS.map((s) => {
          const e = seen[s.id];
          return (
            <li key={s.id} data-known={e ? '1' : undefined} data-testid={`fj-seen-${s.id}`}>
              <b>{e ? s.name : '???'}</b>
              <small>{e ? `${s.note} · ${e.n}번 · 처음 ${dateText(e.first)}` : '아직 못 봤어요'}</small>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
/** 표류물 (유리병 편지 and, later, FX7's drift finds). */
export function FlotPage({ a, view }: { a: AnglingView; view: CloudRoomView }) {
  const flot = a.me.flot ?? {};
  const got = view.life?.fishx?.bottles.got ?? [];
  const clock = useNow(true, 5_000);
  const now = (view.life?.serverNow ?? 0) || clock;
  return (
    <section className="l-fj-section" aria-label="표류물 기록" data-testid="fj-flot">
      <ul className="ft-book">
        {DRIFTS.map((d) => {
          const e = flot[d.id];
          return (
            <li key={d.id} data-known={e ? '1' : undefined}>
              <b>{e ? d.name : '???'}</b>
              <small>{e ? `${d.note} · ${e.n}번` : '아직 못 건졌어요'}</small>
            </li>
          );
        })}
      </ul>
      {got.length > 0 && (
        <>
          <h3>건진 유리병 편지</h3>
          <ul className="ft-letters">
            {got.slice(0, 8).map((l) => (
              <li key={l.id}>
                <small>
                  {josa(nameOf(l.a), '이/가')} {agoText(now - l.at)} 띄운 병
                </small>
                <q>{l.text}</q>
              </li>
            ))}
          </ul>
        </>
      )}
    </section>
  );
}
/** 함께 낚은 날 (모임 기록) and the bosses I fought, under the 기록 page. */
export function TogetherRecords({ view }: { view: CloudRoomView }) {
  const fx = view.life?.fishx;
  if (!fx || (!fx.meets.length && !fx.boss.current?.fighters.length)) return null;
  return (
    <section className="ft-records" aria-label="함께 낚은 날" data-testid="fj-together">
      <h3>함께 낚은 날</h3>
      <ul className="ft-book">
        {fx.meets.map((m) => (
          <li key={m.id} data-known="1">
            <b>
              {dateText(m.startsAt)} {spotName(m.spot)} 모임{m.done ? '' : ' (진행 중)'}
            </b>
            <small>
              {m.actors.map(nameOf).join('·') || '아직 아무도'} · {m.count}마리
              {m.big ? ` · 가장 큰 건 ${fishName(m.big.fish)} ${m.big.cm}cm` : ''}
            </small>
          </li>
        ))}
        {fx.boss.current && fx.boss.current.fighters.length > 0 && (
          <li data-known="1">
            <b>협동 대물 {fishName(fx.boss.current.fish)}</b>
            <small>
              {fx.boss.current.status === 'won' ? '성공' : fx.boss.current.status === 'lost' ? '놓쳤어요' : '진행 중'} · {fx.boss.current.fighters.map((f) => nameOf(f.actor)).join('·')}
            </small>
          </li>
        )}
      </ul>
    </section>
  );
}
