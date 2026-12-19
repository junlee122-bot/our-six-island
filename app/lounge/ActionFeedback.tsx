'use client';
import { useEffect, useState, useSyncExternalStore, type ReactNode } from 'react';
import type { FieldActions } from '../lounge-field-actions';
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

export function FieldFeedback({ actions }: { actions: FieldActions }) {
  const active = useSyncExternalStore(actions.subscribe, actions.latest, actions.latest);
  return active ? (
    <div className="l-field-pulse" data-field-action={active.kind}>
      <Glyph name={active.glyph} size={22} />
      <WaitText pending={active.label + '…'} />
    </div>
  ) : null;
}
