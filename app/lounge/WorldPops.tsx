'use client';
// 우리 농장 손맛 (D4): the world-pop overlay shared by the hub and the
// districts — collected crops rising from their plot, hoe dust, watering
// droplets, a gold-star sparkle. The scene projects the world point and
// calls push(); the pops clean themselves up (lounge-world-pops.ts).
import { useCallback, useMemo, useState, type CSSProperties } from 'react';
import { ItemIcon } from './ItemIcon';
import { QUALITY_NAME, type Quality } from '../lounge-life';
import { makePops, popLifetime, prefersReducedMotion, queuePops, type WorldPop, type WorldPopBirth } from '../lounge-world-pops';
import './world-pops.css';

export type { WorldPopBirth };

/** The pops on screen and push() for a scene (stable; safe from a frame loop). */
export function useWorldPops(scene?: string): [WorldPop[], (born: readonly WorldPopBirth[]) => void] {
  // An area/floor change may keep this component mounted. Keep bursts
  // local to the originating scene, even during a rapid round trip.
  const scope = useMemo(() => ({ scene }), [scene]);
  const [batch, setBatch] = useState<{ scope: typeof scope; list: WorldPop[] }>({ scope, list: [] });
  const push = useCallback((born: readonly WorldPopBirth[]) => {
    const made = makePops(born, prefersReducedMotion());
    if (!made.length) return;
    setBatch((last) => ({ scope, list: queuePops(last.scope === scope ? last.list : [], made) }));
    const ids = new Set(made.map((p) => p.id));
    // Each batch clears itself (after unmount this is a no-op).
    setTimeout(() => setBatch((last) => last.scope === scope ? { scope, list: last.list.filter((p) => !ids.has(p.id)) } : last), Math.max(...made.map(popLifetime)));
  }, [scope]);
  return [batch.scope === scope ? batch.list : [], push];
}

const at = (style: Record<string, string | number>) => style as CSSProperties;

/** The overlay: absolute over the scene, no pointer events. */
export function WorldPops({ pops, className = '' }: { pops: readonly WorldPop[]; className?: string }) {
  return (
    <div className={`wp-pops ${className}`.trim()} aria-hidden="true">
      {pops.map((p) => (
        <span
          key={p.id}
          className={`wp-pop wp-${p.kind}`}
          data-q={p.quality ?? undefined}
          data-gold={p.gold || undefined}
          data-legendary={p.legendary || undefined}
          data-still={p.still || undefined}
          style={{
            left: p.legendary ? `clamp(96px, ${p.x}px, 100% - 96px)` : p.x,
            // Anchor the bottom of the label above the farmer's head. Keep
            // enough room for the icon and mixed grades near the top edge.
            top: p.kind === 'harvest' ? `max(${p.legendary ? 165 : 140}px, ${p.y}px - clamp(60px, 9.5vh, 118px))` : p.y,
            animationDelay: `${p.delay}ms`,
          }}
        >
          {p.kind === 'harvest' && p.crop && (
            <span className="wp-pop-item" style={{ animationDelay: `${p.delay + 220}ms` }}>
              <ItemIcon id={p.crop} size={44} quality={p.grades ? undefined : (p.quality || undefined) as Quality | undefined} />
              <b>{p.legendary && '전설의 토마토 '}+{p.count ?? 1}</b>
              {p.grades && <small>{p.grades.map((n, q) => n ? `${QUALITY_NAME[q as Quality] || '보통'} ${n}` : '').filter(Boolean).join(' · ')}</small>}
            </span>
          )}
          {p.parts.map((q, i) => (
            <i
              key={i}
              className="wp-part"
              style={at({
                '--dx': `${q.dx}px`,
                '--dy': `${q.dy}px`,
                width: q.size,
                height: q.size,
                animationDelay: `${p.delay + q.delay}ms`,
                animationDuration: `${q.ms}ms`,
              })}
            />
          ))}
        </span>
      ))}
    </div>
  );
}
