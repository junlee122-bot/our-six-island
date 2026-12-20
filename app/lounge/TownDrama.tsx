'use client';

import { useEffect, useRef, useState } from 'react';
import { ArrowLeft, ArrowRight, Check, Lock, Moon, Sparkles } from '../ui/icons';
import { actionForCode } from '../lounge-keybinds';
import { getSettings } from '../lounge-settings';
import { npcChibi } from '../lounge-npc-chibi';
import { NPCS, type NpcId } from '../lounge-npc-data';
import { reactionFor } from '../lounge-reaction';
import {
  DRAMA_IDS, DRAMA_INDEX, nextDrama, type DramaChoice, type DramaId, type DramaRecord,
} from '../lounge-town-drama';
import { dramaScript } from '../lounge-town-drama-script';
import { ReactionPortrait } from './ReactionPortrait';
import { Modal } from './Modal';
import './town-drama.css';

type Props = {
  record: DramaRecord;
  onSave: (id: DramaId, choice: DramaChoice) => Promise<boolean>;
  onClose: () => void;
  initial?: DramaId;
};

const series = '늦은 사람들의 축제';
const number = (id: DramaId) => DRAMA_IDS.indexOf(id) + 1;
const opposite = (choice: DramaChoice) => choice === 0 ? 1 : 0;

/** Night sets are built from the same silhouettes, with a changing sky,
 * shoreline, lights and the village's own resident illustrations. */
function Stage({ id, speaker, finale }: {
  id: DramaId;
  speaker?: NpcId | null;
  finale?: DramaChoice;
}) {
  const { cast } = DRAMA_INDEX[id];
  // The finale cuts between two groups at the same square.
  const offset = speaker && cast.indexOf(speaker) >= 5 ? 5 : 0;
  const group = cast.length > 6 ? cast.slice(offset, offset + 5) : cast;
  return (
    <div className="td-stage" data-id={id} data-ending={finale} aria-hidden="true">
      <svg viewBox="0 0 800 240" preserveAspectRatio="none" focusable="false">
        <path d="M0 120 Q90 38 218 128 Q318 60 472 124 Q540 58 649 112 Q745 59 800 92 V220 H0Z" fill="var(--pal-blue-34)" opacity=".58" />
        <path d="M0 130 Q68 80 124 138 Q260 52 347 136 Q590 50 701 130 L800 102 V220 H0Z" fill="var(--pal-teal-31)" />
        {id === 'bell' ? (
          <>
            <path d="M0 143 H800 V218 H0Z" fill="var(--water-600)" />
            <path d="M638 147 h69 m-90 11 h52 m6 4 h38 m-95 12 h64 M85 163h65 M210 172h96 M22 192h79" stroke="var(--pal-amber-91)" strokeWidth="4" opacity=".75" />
            <path d="M38 156 L55 66 H82 L98 156 Z" fill="var(--paper-200)" />
            <path d="M48 105 H89 L92 121 H45Z M41 62 H96 L68 40 Z" fill="var(--pal-red-41)" />
            <path d="M51 65 H86 V82 H51Z" fill="var(--pal-amber-84)" />
          </>
        ) : id === 'orchard' ? (
          [18, 126, 695, 782].map((x) => (
            <g key={x} transform={`translate(${x} 104)`}>
              <path d="M-7 101 V9 H7 V101Z" fill="var(--wood-700)" />
              <circle r="48" fill="var(--pal-teal-33)" />
              <circle cx="-19" cy="-13" r="31" fill="var(--pal-teal-43)" />
              <circle cx="-25" r="8" fill="var(--pal-red-52)" />
              <circle cx="20" cy="-20" r="8" fill="var(--pal-red-60)" />
              <circle cx="12" cy="23" r="8" fill="var(--pal-red-52)" />
            </g>
          ))
        ) : (
          [0, 102, 215, 360, 525, 635, 735].map((x, i) => (
            <g key={x} transform={`translate(${x} ${90 + (i % 3) * 13})`}>
              <path d="M0 24 L43 -7 L86 24 V118 H0Z" fill="var(--pal-blue-16)" />
              <path d="M-10 28 L43 -14 L96 28 H82 L43 0 L4 28Z" fill="var(--pal-red-31)" />
              <path d="M14 41h18v19H14z M52 41h18v19H52z" fill="var(--pal-amber-89)" />
            </g>
          ))
        )}
        <path d="M0 202 H800 V240 H0Z" fill="var(--wood-700)" />
        <path d="M0 206 H800 M0 221 H800 M0 239 H800" stroke="var(--wood-300)" strokeWidth="3" />
        <g className="td-garland">
          <path d="M0 0 Q400 108 800 0" stroke="var(--wood-700)" strokeWidth="3" fill="none" />
          {Array.from({ length: 13 }, (_, i) => (
            <g key={i} transform={`translate(${40 + i * 60} ${54 - 1.215 * (6 - i) ** 2})`}>
              <path d="M0 0 v12" stroke="var(--wood-700)" strokeWidth="3" />
              <circle cy="16" r="12" fill="var(--pal-amber-91)" opacity=".25" />
              <circle cy="16" r="6" fill="var(--pal-amber-95)" />
            </g>
          ))}
        </g>
        {id === 'stage' && (
          <g fill="var(--pal-red-41)">
            <path d="M0 0 H124 Q106 96 38 135 L80 220 H0Z M800 0 H676 Q694 96 762 135 L720 220 H800Z" />
            <path d="M0 131 H44 M756 131 H800" stroke="var(--gold-400)" strokeWidth="9" />
          </g>
        )}
        {id === 'ledger' && (
          <g fill="var(--pal-blue-24)">
            <path d="M0 74 L78 36 L157 74 V84 H0Z" />
            <path d="M7 84 V202 M46 84 V202 M83 84 V202 M123 84 V202" stroke="var(--paper-300)" strokeWidth="16" />
            <circle cx="78" cy="63" r="10" fill="var(--gold-400)" />
          </g>
        )}
        {id === 'table' && (
          <g fill="var(--wood-300)" stroke="var(--wood-900)" strokeWidth="4">
            <path d="M20 149 H42 V205 H20Z M758 149 H780 V205 H758Z" />
            <path d="M0 145H129L119 156L126 164H0Z M800 145H681L689 153L675 164H800Z" />
          </g>
        )}
        {finale === 0 && Array.from({ length: 27 }, (_, i) => (
          <circle key={i} cx={(i * 73) % 791} cy={48 + (i * 59) % 147} r={2 + (i % 3)} fill="var(--pal-amber-89)" />
        ))}
      </svg>
      <div className="td-cast">
        {group.map((npc) => (
          <img key={npc} alt="" src={npcChibi(npc)?.asset} data-speaking={speaker ? npc === speaker : undefined} />
        ))}
      </div>
    </div>
  );
}

function ChapterList({ record, open }: { record: DramaRecord; open: (id: DramaId) => void }) {
  const next = nextDrama(record);
  return (
    <section data-testid="drama-list">
      <div className="td-banner">
        <div>
          <h3>{series}</h3>
          <p>마지막 배가 돌아오는 밤, 일하느라 자리를 비운 이웃들을 위해 축제를 다시 엽니다.</p>
        </div>
        <b>{next ? number(next) - 1 : DRAMA_IDS.length} / {DRAMA_IDS.length}편</b>
      </div>
      <p className="td-note">혼자 이어 가는 이야기예요. 한 편을 끝까지 보고 기록하면 다음 편이 열려요.</p>
      <div className="td-grid">
        {DRAMA_IDS.map((id) => {
          const chapter = DRAMA_INDEX[id];
          const saved = record[id];
          const locked = id !== next && saved === undefined;
          return (
            <button type="button" data-testid={`drama-open-${id}`} key={id}
              aria-label={`${number(id)}편 ${chapter.title} · ${locked ? '앞 편을 먼저 보세요' : saved === undefined ? '시작하기' : '다시 보기'}`}
              onClick={() => open(id)} disabled={locked} data-current={id === next || undefined}>
              <span className="td-ticket">
                <img src={npcChibi(chapter.cast[0])?.asset} alt="" />
                <img src={npcChibi(chapter.cast[1])?.asset} alt="" />
              </span>
              <span>
                <small>{number(id)}편 · {chapter.place}</small>
                <strong>{chapter.title}</strong>
                <span>{saved !== undefined ? chapter.memory[saved] : chapter.hook}</span>
                <b>{locked ? <><Lock size={14} /> 앞 편을 먼저 보세요</> : saved === undefined
                  ? <>시작하기 <ArrowRight size={15} /></> : <><Check size={15} /> 다시 보기</>}</b>
              </span>
            </button>
          );
        })}
      </div>
    </section>
  );
}

function Episode({ id, record, onSave, open, back, setBusy }: Pick<Props, 'onSave' | 'record'> & {
  id: DramaId;
  open: (id: DramaId) => void;
  back: () => void;
  setBusy: (busy: boolean) => void;
}) {
  const chapter = DRAMA_INDEX[id];
  const script = dramaScript(id, record);
  const saved = record[id];
  const [openedAsReplay] = useState(saved !== undefined);
  const [step, setStep] = useState(0);
  const [pick, setPick] = useState<DramaChoice>();
  const [complete, setComplete] = useState(false);
  const [error, setError] = useState(false);
  const [saving, setSaving] = useState(false);
  const inflight = useRef(false);
  const box = useRef<HTMLElement>(null);
  const prefix = [...script.opening, ...script.conflict];
  const fork = prefix.length;
  const end = pick === undefined ? undefined : script.routes[pick];
  const line = step < fork ? prefix[step] : end?.lines[step - fork];
  const [speaker, text, mood] = line ?? [];
  const atChoice = !complete && !end && step === fork;
  const last = !!end && step === fork + end.lines.length - 1;
  const alternate = saved !== undefined && pick !== undefined && saved !== pick;
  const act = step < script.opening.length ? 0 : step < fork || atChoice ? 1 : 2;
  const heading = act === 2 ? end?.ending : script.acts[act];
  const next = DRAMA_IDS[number(id)];
  const go = (where: number) => {
    setError(false);
    if (where < fork) setPick(undefined);
    setStep(where);
  };
  const choose = (choice: DramaChoice) => {
    setPick(choice);
    setStep(fork);
  };
  const previous = () => {
    if (step === fork && pick !== undefined) setPick(undefined);
    else if (step > 0) go(step - 1);
    setError(false);
  };
  const finish = async () => {
    if (pick === undefined || inflight.current) return;
    if (saved !== undefined) {
      setComplete(true);
      return;
    }
    inflight.current = true;
    setSaving(true);
    setBusy(true);
    setError(false);
    try {
      if (await onSave(id, pick)) setComplete(true);
      else setError(true);
    } catch {
      setError(true);
    } finally {
      setBusy(false);
      setSaving(false);
      inflight.current = false;
    }
  };

  // Keep keyboard navigation local to this modal. Enter / Space use the
  // focused button's native behavior. Number keys select a route explicitly.
  useEffect(() => {
    const root = box.current;
    const dialog = root?.closest('dialog');
    if (!root || !dialog) return;
    const focus = () => root.querySelector<HTMLButtonElement>('[data-primary]');
    focus()?.focus({ preventScroll: true });
    const keys = (e: KeyboardEvent) => {
      if (e.altKey || e.metaKey || e.ctrlKey || e.isComposing) return;
      const action = actionForCode(getSettings().keys, e.code) === 'action';
      const route = atChoice && (e.key === '1' || e.key === '2');
      const arrows = ['ArrowLeft', 'ArrowRight', 'ArrowDown', 'ArrowUp'].includes(e.key);
      if (!route && !arrows && !action && e.key !== 'Enter' && e.code !== 'Space') return;
      if (!e.repeat && !action && !route && !arrows) return;
      e.preventDefault();
      e.stopPropagation();
      if (e.repeat || inflight.current) return;
      if (route) root.querySelector<HTMLButtonElement>(`[data-testid="drama-choice-${Number(e.key) - 1}"]`)?.click();
      else if (arrows && atChoice) {
        const choices = root.querySelectorAll<HTMLButtonElement>('[data-branch]');
        choices[document.activeElement === choices[0] ? 1 : 0]?.focus();
      } else if (e.key === 'ArrowLeft') root.querySelector<HTMLButtonElement>('[data-prev]')?.click();
      else if (action && root.contains(document.activeElement) && document.activeElement instanceof HTMLButtonElement) document.activeElement.click();
      else if (action || e.key === 'ArrowRight') focus()?.click();
    };
    dialog.addEventListener('keydown', keys);
    return () => dialog.removeEventListener('keydown', keys);
  }, [step, atChoice, complete, error]);

  return (
    <article className="td-episode" data-testid="drama-episode" data-id={id} ref={box}>
      <div className="td-top">
        <button type="button" data-testid="drama-back" disabled={saving} onClick={back}><ArrowLeft size={15} /> 목록</button>
        <b>{number(id)}편 · {chapter.title}</b>
        <small>{saved !== undefined ? (alternate || openedAsReplay ? '다시 보기' : '기록 완료') : chapter.place}</small>
      </div>
      <Stage id={id} speaker={speaker} finale={id === 'lights' && act === 2 ? pick : undefined} />
      {complete && pick !== undefined ? (
        <div className="td-result" data-testid="drama-finished" aria-live="polite">
          <strong><Sparkles size={20} /> {end?.ending}</strong>
          <p>{chapter.memory[pick]}</p>
          <small>{alternate ? '다른 결말을 살펴봤어요. 첫 기록은 그대로예요.' : '주민 수첩에 추억이 남았어요.'}</small>
          <div className="td-actions">
            <button type="button" data-testid="drama-alternate" onClick={() => {
              setComplete(false);
              choose(opposite(pick));
            }}>다른 결말 보기</button>
            <button type="button" data-primary data-testid="drama-continue" onClick={() => next ? open(next) : back()}>
              {next ? '다음 편' : '전체 이야기'} <ArrowRight size={16} />
            </button>
          </div>
        </div>
      ) : (
        <>
          <div className="td-speech">
            <div className="td-face" aria-hidden="true">
              {speaker && text ? (
                <ReactionPortrait compact npc={speaker} cueKey={`${id}-${step}-${pick}`}
                  reaction={reactionFor({ event: 'friend', text, face: mood === 'focus' ? 'think' : mood })} />
              ) : atChoice ? <Sparkles size={32} /> : <Moon size={32} />}
            </div>
            <div aria-live="polite" aria-atomic="true">
              <b>{speaker ? NPCS[speaker].name : atChoice ? '내 선택' : chapter.place}</b>
              <small>{act + 1}막 · {heading}</small>
              <p data-testid="drama-line">{atChoice ? script.prompt : text}</p>
              {alternate && <small>다른 결말을 보는 중이에요. 첫 기록은 바뀌지 않아요.</small>}
            </div>
          </div>
          {atChoice ? (
            <>
              <div className="td-choices">
                {script.routes.map((route, i) => (
                  <button type="button" data-testid={`drama-choice-${i}`} data-branch key={route.choice}
                    data-primary={i === (saved ?? 0) || undefined} onClick={() => choose(i === 0 ? 0 : 1)}>
                    <b>{i + 1}</b> {route.choice} {saved === i && <small>첫 선택</small>}
                  </button>
                ))}
              </div>
              <div className="td-actions">
                <button type="button" data-prev onClick={previous}>이전 대사</button>
                <small>{saved === undefined ? '결말에서 기록하기를 누르면 저장돼요.' : '첫 선택은 바뀌지 않아요.'}</small>
              </div>
            </>
          ) : (
            <>
              {error && <p role="alert">기록을 확인하지 못했어요. 연결을 확인하고 다시 시도해 주세요.</p>}
              <div className="td-actions">
                <button type="button" data-prev disabled={saving || step === 0} onClick={previous}>이전</button>
                <small>{step < fork ? step + 1 : step - fork + 1} / {step < fork ? fork : end?.lines.length}</small>
                {last ? (
                  <button type="button" data-primary data-testid="drama-save" disabled={saving} onClick={() => void finish()}>
                    {saving ? '기록 중…' : saved === undefined ? '기록하기' : '결말 보기'} <Check size={16} />
                  </button>
                ) : (
                  <button type="button" data-primary data-testid="drama-next" onClick={() => go(step + 1)}>
                    {step === fork - 1 ? '선택하기' : '다음'} <ArrowRight size={16} />
                  </button>
                )}
              </div>
            </>
          )}
        </>
      )}
    </article>
  );
}

export function TownDrama({ record, onSave, onClose, initial }: Props) {
  const [id, setId] = useState(initial && (initial === nextDrama(record) || record[initial] !== undefined) ? initial : undefined);
  const [busy, setBusy] = useState(false);
  // Keep a successful write visible while the next room snapshot is in flight.
  const [confirmed, setConfirmed] = useState<DramaRecord>({});
  const current = { ...confirmed, ...record };
  const save = async (episode: DramaId, choice: DramaChoice) => {
    if (episode !== nextDrama(current)) return false;
    const ok = await onSave(episode, choice);
    if (ok) setConfirmed((last) => ({ ...last, [episode]: choice }));
    return ok;
  };
  return (
    <Modal title="마을 극장" onClose={onClose} wide closable={!busy} className="td-modal">
      {id ? (
        <Episode key={id} id={id} record={current} onSave={save} open={setId} back={() => setId(undefined)} setBusy={setBusy} />
      ) : <ChapterList record={current} open={setId} />}
    </Modal>
  );
}
