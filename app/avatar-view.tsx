'use client';
/* oxlint-disable jsx-a11y/prefer-tag-over-role -- Canvas is the accessible image because its pixels are drawn locally. */
import { memo, useEffect, useRef, useState } from 'react';
import { ACTORS } from './lounge-roster';
import { loungeSprites } from './lounge-sprites';
import { RUN_SPEED_MULTIPLIER } from './lounge-locomotion';
import type { Look } from './lounge-look';
import type { Motion } from './character-style';
import type { Reaction } from './lounge-reaction';
import { reactionLabel } from './lounge-portrait-motion';
export const AvatarView = memo(function AvatarView({
  actor,
  look,
  motion = 'idle',
  animated = false,
  portrait = false,
  className = '',
  facing = 1,
  direction,
  reaction,
  cueKey,
  talking = false,
}: {
  actor: number;
  look: Look;
  motion?: Motion;
  animated?: boolean;
  portrait?: boolean;
  className?: string;
  facing?: 1 | -1;
  direction?: 'front' | 'side' | 'back';
  reaction?: Reaction;
  cueKey?: string;
  talking?: boolean;
}) {
  const lookSnapshot = JSON.stringify(look);
  const reactionSnapshot = reaction ? JSON.stringify([reaction, cueKey]) : '';
  const animate = animated || !!reaction;
  const ref = useRef<HTMLCanvasElement>(null),
    speaking = useRef(talking),
    animationTime = useRef(0),
    [error, setError] = useState(false);
  useEffect(() => {
    speaking.current = talking;
  }, [talking]);
  useEffect(() => {
    let raf = 0,
      timer = 0,
      visible = false,
      pageVisible = document.visibilityState !== 'hidden',
      disposed = false,
      sprites: Awaited<ReturnType<typeof loungeSprites>> | null = null,
      lastFrame = 0,
      reactedAt: number | undefined,
      lastAnimationTime: number | null = null;
    const c = ref.current!,
      media = matchMedia('(prefers-reduced-motion: reduce)'),
      frameInterval =
        motion === 'idle' && !reactionSnapshot ? 1000 / 8 : 1000 / 24,
      stableReaction = reactionSnapshot
        ? (JSON.parse(reactionSnapshot)[0] as Reaction)
        : undefined,
      stableLook = JSON.parse(lookSnapshot) as Look;
    const drawOnce = () => {
      if (disposed || !sprites) return;
      const now = performance.now();
      if (stableReaction) reactedAt ??= now;
      sprites.draw(
        c,
        actor,
        stableLook,
        motion,
        animationTime.current,
        portrait,
        media.matches,
        {
          facing,
          direction,
          reaction: stableReaction,
          talking: speaking.current,
          blink: animate,
          reactionTime:
            reactedAt === undefined ? undefined : (now - reactedAt) / 1000,
        },
      );
    };
    const stop = () => {
      if (raf) cancelAnimationFrame(raf);
      if (timer) window.clearTimeout(timer);
      raf = 0;
      timer = 0;
      lastAnimationTime = null;
    };
    const tick = (timestamp: number) => {
      raf = 0;
      if (disposed || !visible || !pageVisible || media.matches) return;
      if (timestamp - lastFrame >= frameInterval) {
        const delta =
          lastAnimationTime === null
            ? 0
            : Math.min(
                0.1,
                Math.max(0, (timestamp - lastAnimationTime) / 1000),
              );
        // Previews use the same locomotion clock as the world: running covers
        // ground 1.65× faster, so its stride phase advances that much faster.
        animationTime.current +=
          delta * (motion === 'run' ? RUN_SPEED_MULTIPLIER : 1);
        lastAnimationTime = timestamp;
        lastFrame = timestamp;
        drawOnce();
      }
      timer = window.setTimeout(
        () => {
          timer = 0;
          if (!disposed && visible && pageVisible && !media.matches)
            raf = requestAnimationFrame(tick);
        },
        reactedAt !== undefined &&
          timestamp - reactedAt > 1200 &&
          !speaking.current
          ? 80
          : frameInterval,
      );
    };
    const sync = () => {
      if (disposed || !sprites) return;
      if (!animate) {
        drawOnce();
        return;
      }
      if (!visible || !pageVisible) {
        stop();
        return;
      }
      if (media.matches) {
        stop();
        drawOnce();
        return;
      }
      if (!raf && !timer) {
        lastFrame = 0;
        lastAnimationTime = null;
        raf = requestAnimationFrame(tick);
      }
    };
    const io = new IntersectionObserver((entries) => {
      visible = entries[0]?.isIntersecting ?? false;
      sync();
    });
    io.observe(c);
    const onMotionChange = () => sync();
    const onVisibilityChange = () => {
      pageVisible = document.visibilityState !== 'hidden';
      sync();
    };
    media.addEventListener('change', onMotionChange);
    document.addEventListener('visibilitychange', onVisibilityChange);
    loungeSprites()
      .then(async (s) => {
        // Only this look's atlases are downloaded (not every outfit sheet).
        // A reduced-motion preview only draws once. Wait for its alternate
        // view, so that frame isn't the front-facing download fallback.
        if (direction && direction !== 'front' && !portrait)
          await s.warmMotion(actor, stableLook);
        else await s.ensure(actor, stableLook);
        return s;
      })
      .then((s) => {
        if (disposed) return;
        setError(false);
        sprites = s;
        if (!animate) {
          visible = true;
          drawOnce();
        } else sync();
      })
      .catch(() => {
        if (!disposed) setError(true);
      });
    return () => {
      disposed = true;
      stop();
      io.disconnect();
      media.removeEventListener('change', onMotionChange);
      document.removeEventListener('visibilitychange', onVisibilityChange);
    };
  }, [
    actor,
    lookSnapshot,
    motion,
    animate,
    portrait,
    facing,
    direction,
    reactionSnapshot,
  ]);
  return (
    <span className={'avatar-view ' + className}>
      <canvas
        ref={ref}
        data-face={reaction?.face}
        data-gesture={reaction?.gesture}
        width={portrait ? 200 : 440}
        height={portrait ? 200 : 540}
        role="img"
        aria-label={
          `${ACTORS[actor]} 2D 캐릭터` +
          (reaction ? ', ' + reactionLabel[reaction.face] : '')
        }
      />
      {error && (
        <span className="avatar-error">
          그림을 불러오지 못했어요. 새로고침해 주세요.
        </span>
      )}
    </span>
  );
});
