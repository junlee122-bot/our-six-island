'use client';
// 보여 주는 수집 (낚시 대확장 FX4): the swimming fish (room aquariums, the
// panel's tank, the museum 수족관관), the aquarium panel (내 방: 넣기·꺼내기;
// 친구 방: 구경만) and the 어탁 / 대물 트로피 card. Rules: lounge-fish-aqua.ts.
import { useEffect, useRef, useState, type CSSProperties, type RefObject } from 'react';
import { FISH_PAINTED } from '../lounge-assets';
import { FISH_BY_ID, FURNITURE_BY_REF } from '../lounge-items';
import { ACTORS } from '../lounge-roster';
import { josa } from '../lounge-text';
import type { CloudRoom } from '../lounge-cloud-room';
import type { AquaFishView, AquaRoomView, AquaView, TakuView } from '../lounge-fish-aqua';
import { AQUA_REFS, AQUA_SLOTS } from '../lounge-fish-aqua-data';
import { TAKU_WHY, aquaDate, swimPath } from '../lounge-fish-aqua-ui';
import { lifeSfx } from '../lounge-audio-life';
import { FishArt } from './FishArt';
import { Modal } from './Modal';
import { useLifeAction } from './LifePanels';
import type { Notify } from './Toast';
import './aquarium.css';

const nameOf = (id: string) => FISH_BY_ID[id]?.name ?? id;
const Q_WORD = ['', '은별', '금별'] as const;
const sizeText = (f: { cm: number; est?: true }) => (f.est || !f.cm ? '크기 기록 없음' : `${f.cm}cm`);

/**
 * Swimming stops while the element is off screen or the tab is hidden
 * (`data-paused` freezes every CSS animation inside).
 */
export function useSwimPaused(ref: RefObject<HTMLElement | null>) {
  const [off, setOff] = useState(false);
  const [hidden, setHidden] = useState(() => typeof document !== 'undefined' && document.hidden);
  useEffect(() => {
    const el = ref.current;
    const vis = () => setHidden(document.hidden);
    document.addEventListener('visibilitychange', vis);
    let io: IntersectionObserver | undefined;
    if (el && typeof IntersectionObserver !== 'undefined') {
      io = new IntersectionObserver(([e]) => setOff(!e.isIntersecting));
      io.observe(el);
    }
    return () => {
      document.removeEventListener('visibilitychange', vis);
      io?.disconnect();
    };
  }, [ref]);
  return off || hidden;
}

/** Painted fish swimming left and right inside a box (the box sets the size). */
export function AquaSwim({ fish, paused, label }: { fish: readonly { id: string; fish: string; cm: number }[]; paused?: boolean; label?: string }) {
  const ref = useRef<HTMLDivElement>(null);
  const off = useSwimPaused(ref);
  const stop = paused || off;
  return (
    <div ref={ref} className="aq-swim" data-paused={stop || undefined} data-testid="aqua-swim" data-count={fish.length} aria-label={label} role={label ? 'img' : undefined}>
      {fish.map((f, i) => {
        const p = swimPath(f.id, f.cm, i, fish.length);
        const src = FISH_PAINTED[f.fish];
        const style = {
          '--aq-y': `${p.y * 100}%`,
          '--aq-dur': `${p.dur}s`,
          '--aq-delay': `${p.delay}s`,
          '--aq-size': `${p.size * 100}%`,
          '--aq-bob': `${p.bob}s`,
        } as CSSProperties;
        return (
          <span key={f.id} className="aq-fish" style={style} data-fish={f.fish}>
            <span className="aq-fish-mover">
              {src ? (
                // oxlint-disable-next-line nextjs/no-img-element -- Painted fish sprite.
                <img src={src} alt="" draggable={false} />
              ) : (
                <span className="aq-fish-dot" />
              )}
            </span>
          </span>
        );
      })}
    </div>
  );
}

function TankList({ tank, onTake, busy }: { tank: readonly AquaFishView[]; onTake?: (f: AquaFishView) => void; busy?: boolean }) {
  if (!tank.length) return <p className="l-help-text">수족관이 비어 있어요.</p>;
  return (
    <ul className="aq-list" data-testid="aqua-tank-list">
      {tank.map((f) => (
        <li key={f.id} data-testid={`aqua-tank-${f.fish}`}>
          <FishArt id={f.fish} size={36} />
          <span className="aq-list-text">
            <strong>
              {nameOf(f.fish)}
              {f.q > 0 && <em className="aq-q" data-q={f.q}>{Q_WORD[f.q]}</em>}
            </strong>
            <small>
              {sizeText(f)} · {aquaDate(f.at)}
            </small>
          </span>
          {onTake && (
            <button type="button" className="l-secondary" disabled={busy} onClick={() => onTake(f)} data-testid={`aqua-take-${f.id}`}>
              꺼내기
            </button>
          )}
        </li>
      ))}
    </ul>
  );
}

export function TakuList({ taku }: { taku: readonly TakuView[] }) {
  if (!taku.length) return null;
  return (
    <ul className="aq-taku-list" data-testid="aqua-taku-list">
      {taku.map((t) => (
        <li key={t.kind + t.fish}>
          <TakuPlate t={t} />
        </li>
      ))}
    </ul>
  );
}

/** The carving: species, size, day, catcher (and why). */
export function TakuPlate({ t }: { t: TakuView }) {
  return (
    <figure className="aq-taku" data-kind={t.kind} data-testid={`taku-${t.kind}-${t.fish}`}>
      <span className="aq-taku-print">
        <FishArt id={t.fish} size={64} />
      </span>
      <figcaption>
        <strong>
          {t.kind === 'boss' ? '대물 트로피' : '어탁'} · {nameOf(t.fish)} {t.cm}cm
        </strong>
        <small>
          {aquaDate(t.at)} · {ACTORS[t.actor] ?? '친구'} · {TAKU_WHY[t.why]}
        </small>
      </figcaption>
    </figure>
  );
}

/**
 * 내 수족관 (own: room + view + notify) or a friend's (read-only: owner + their
 * room view). Opened from the aquarium in the room.
 */
export function AquaPanel({
  aqua,
  owner,
  own,
  room,
  notify,
  onClose,
  placedSlots,
}: {
  aqua: AquaView | undefined;
  /** Whose tank (friend visits). */
  owner?: number;
  own: boolean;
  room?: CloudRoom;
  notify: Notify;
  onClose: () => void;
  /** Slots of the aquariums standing in the room (fish beyond them rest in storage). */
  placedSlots?: number;
}) {
  const [run, busy] = useLifeAction(room ?? ({ life: async () => false } as unknown as CloudRoom), notify);
  const view: AquaRoomView | undefined = own ? aqua?.me : owner !== undefined ? aqua?.rooms[String(owner)] : undefined;
  const tank = view?.tank ?? [];
  const title = own ? '내 수족관' : `${ACTORS[owner ?? -1] ?? '친구'}의 수족관`;
  const put = async (fish: string, q: 0 | 1 | 2) => {
    const ok = await run({ kind: 'aquaPut', fish, q }, `${josa(nameOf(fish), '을/를')} 수족관에 넣었어요.`);
    if (ok) lifeSfx('donate');
  };
  const take = (f: AquaFishView) => void run({ kind: 'aquaTake', id: f.id }, `${josa(nameOf(f.fish), '을/를')} 가방에 다시 넣었어요.`);
  const cap = aqua?.cap ?? 0;
  return (
    <Modal title={title} onClose={onClose} className="l-life-modal aq-modal" wide>
      <div className="aq-panel" data-testid="aqua-panel" data-own={own || undefined}>
        <div className="aq-tank-big">
          <AquaSwim fish={tank} label={`${title} · ${tank.length}마리`} />
        </div>
        {own ? (
          <p className="l-modal-intro" data-testid="aqua-cap">
            {tank.length}/{cap}칸
            {aqua && aqua.guild > 0 ? ` (조합 보너스 +${aqua.guild})` : ''}
            {placedSlots !== undefined && placedSlots < Math.min(cap, tank.length) ? ` · 방에 놓인 수족관에서는 ${placedSlots}마리까지 헤엄쳐요` : ''}
          </p>
        ) : (
          <p className="l-modal-intro">구경만 할 수 있어요. {tank.length}마리가 헤엄치고 있어요.</p>
        )}
        {own && (
          <p className="l-help-text">
            {AQUA_REFS.map((r) => `${FURNITURE_BY_REF[r]?.name ?? r} ${AQUA_SLOTS[r]}칸${aqua?.owned[r] ? ` ×${aqua.owned[r]}` : ''}`).join(' · ')}. 넣은 물고기는 가방에서 빠져서 팔거나 선물할 수 없어요.
          </p>
        )}
        <section aria-label="수족관 물고기">
          <h3>헤엄치는 물고기</h3>
          <TankList tank={tank} onTake={own ? take : undefined} busy={busy} />
        </section>
        {own && (
          <section aria-label="가방의 물고기">
            <h3>가방에서 넣기</h3>
            {cap < 1 ? (
              <p className="l-help-text">수족관이 없어요. 나무결 가구점에서 작은 어항이나 중간 수족관을 들여 주세요.</p>
            ) : !aqua?.bag.length ? (
              <p className="l-help-text">가방에 물고기가 없어요.</p>
            ) : (
              <ul className="aq-list" data-testid="aqua-bag-list">
                {aqua.bag.map((b) => (
                  <li key={`${b.fish}-${b.q}`}>
                    <FishArt id={b.fish} size={36} />
                    <span className="aq-list-text">
                      <strong>
                        {nameOf(b.fish)}
                        {b.q > 0 && <em className="aq-q" data-q={b.q}>{Q_WORD[b.q]}</em>} ×{b.n}
                      </strong>
                      <small>{b.cm === null ? '크기 기록 없음' : `가장 큰 ${b.cm}cm`}</small>
                    </span>
                    <button
                      type="button"
                      className="l-primary"
                      disabled={busy || tank.length >= cap}
                      onClick={() => void put(b.fish, b.q)}
                      data-testid={`aqua-put-${b.fish}-${b.q}`}
                    >
                      넣기
                    </button>
                  </li>
                ))}
              </ul>
            )}
          </section>
        )}
        {!!view?.taku.length && (
          <section aria-label="어탁과 트로피">
            <h3>어탁 · 트로피</h3>
            <TakuList taku={view.taku} />
          </section>
        )}
      </div>
    </Modal>
  );
}

/** One wall piece, opened from the room. */
export function TakuModal({ t, onClose }: { t: TakuView; onClose: () => void }) {
  return (
    <Modal title={t.kind === 'boss' ? '대물 트로피' : '어탁'} onClose={onClose} panel="note">
      <TakuPlate t={t} />
    </Modal>
  );
}

/**
 * A new 어탁 / 대물 트로피 (or a bigger re-carving) since the last view: one
 * toast. The first view after loading only sets the baseline.
 */
export function TakuNotices({ taku, notify }: { taku: readonly TakuView[] | undefined; notify: Notify }) {
  const seen = useRef<Map<string, number> | null>(null);
  useEffect(() => {
    const list = taku ?? [];
    const prev = seen.current;
    seen.current = new Map(list.map((t) => [t.kind + t.fish, t.cm]));
    if (!prev) return;
    for (const t of list) {
      const was = prev.get(t.kind + t.fish);
      const what = t.kind === 'boss' ? '대물 트로피' : '어탁';
      if (was === undefined) notify(`${josa(what, '을/를')} 받았어요! ${nameOf(t.fish)} ${t.cm}cm. 내 방 꾸미기에서 벽에 걸 수 있어요.`, 'success');
      else if (t.cm > was) notify(`${nameOf(t.fish)} ${josa(what, '을/를')} 더 큰 ${t.cm}cm 기록으로 다시 새겼어요.`, 'success');
    }
  }, [taku, notify]);
  return null;
}
