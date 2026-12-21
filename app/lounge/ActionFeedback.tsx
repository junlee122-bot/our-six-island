'use client';
import { useEffect, useState, useSyncExternalStore, type ReactNode } from 'react';
import { fieldActionsFor, type FieldActions, type ActionCue } from '../lounge-field-actions';
import type { CloudRoom } from '../lounge-cloud-room';
import { Glyph } from '../ui/Glyph';
import './action-feedback.css';

/** Fast responses just get the press animation. Never keep a response
 * waiting for the animation, or leave a delayed hint after the box closes. */
export function WaitText({ pending, children }: { pending?: string; children?: ReactNode }) {
  return pending ? <AfterDelay key={pending} label={pending}>{children}</AfterDelay> : children;
}

function AfterDelay({ label, children }: { label: string; children?: ReactNode }) {
  const [delayed, setDelayed] = useState(false);
  useEffect(() => {
    const timer = window.setTimeout(() => setDelayed(true), 450);
    return () => window.clearTimeout(timer);
  }, []);
  return delayed ? <output data-wait-text>{label}</output> : children;
}

export function usePanelCue(room: CloudRoom) {
  const actions = fieldActionsFor(room);
  const cue = useSyncExternalStore(actions.subscribe, actions.cue, actions.cue);
  return cue?.panel ? cue : undefined;
}

/** The existing toast owns error explanations and the confirmed item count.
 * A mark on the item itself acknowledges input without changing its price. */
export function TradeMark({ cue }: { cue: ActionCue }) {
  const glyph = cue.phase === 'pending' ? cue.glyph : cue.phase === 'confirmed' ? 'check' : 'close';
  return (
    <span key={cue.id} className="l-trade-mark" data-phase={cue.phase} aria-hidden="true">
      <Glyph name={glyph} size={16} />
    </span>
  );
}

export function FieldFeedback({ actions }: { actions: FieldActions }) {
  const active = useSyncExternalStore(actions.subscribe, actions.cue, actions.cue);
  if (!active || active.panel) return null;
  if (active.kind !== 'harvest') return (
    <div className="l-field-pulse" data-field-action={active.kind}>
      <Glyph name={active.glyph} size={22} />
      <WaitText key={active.id} pending={active.label + '…'} />
    </div>
  );
  return (
    <output className="l-field-pulse" data-field-action="harvest" data-phase={active.phase}>
      <span key={active.id} className="l-harvest-art">
        <Glyph name="basket" size={25} />
        {active.phase === 'confirmed' && <Glyph name="leaf" size={17} />}
        {active.phase !== 'pending' && <TradeMark cue={active} />}
      </span>
      {active.phase === 'pending' ? '수확 중…' : active.phase === 'confirmed' ? '수확 완료' : '확인하지 못했어요'}
    </output>
  );
}
