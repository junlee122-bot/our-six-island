'use client';
import { useContext, useEffect, useRef, useState } from 'react';
import type { NpcId } from '../lounge-npc-data';
import type { Reaction } from '../lounge-reaction';
import { portraitArt, type Marks } from '../lounge-expression-marks';
import { createSpeaker } from '../lounge-portrait-canvas';
import { reactionLabel } from '../lounge-portrait-motion';
import { NpcFigure } from './NpcPortrait';
import { SpeechTyping } from './SpeechBox';
import { useTalkStance } from './use-talk-stance';

type Props = {
  npc: NpcId;
  reaction: Reaction;
  cueKey: string;
  compact?: boolean;
};
function Stance({ npc, reaction, cueKey }: Props) {
  useTalkStance({ npc }, reaction, cueKey);
  return null;
}

/** Reuse the loaded illustration across lines. The cue, not React render
 * count or repeated room snapshots, starts each gesture. */
export function ReactionPortrait({
  npc,
  reaction,
  cueKey,
  compact = false,
}: Props) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const typing = useContext(SpeechTyping);
  const speaking = useRef(typing);
  const { face, gesture, warmth } = reaction;
  const [loaded, setLoaded] = useState<NpcId>();
  const source = useRef<HTMLImageElement | null>(null);
  const rig = useRef<{
    image: HTMLImageElement;
    marks: Marks;
    compact: boolean;
    paint: ReturnType<typeof createSpeaker>;
  } | null>(null);
  useEffect(() => {
    speaking.current = typing;
  }, [typing]);

  useEffect(() => {
    const el = canvas.current;
    const art = portraitArt(npc, face);
    if (!el || !art) return;
    const media = window.matchMedia('(prefers-reduced-motion: reduce)');
    const img =
      source.current?.getAttribute('src') === art.url
        ? source.current
        : new Image();
    let disposed = false,
      timer = 0;
    let paint: ReturnType<typeof createSpeaker> | undefined;
    let start = 0;
    function cancel() {
      window.clearTimeout(timer);
    }
    function draw() {
      cancel();
      if (!paint || disposed || document.hidden) return;
      const t = (performance.now() - start) / 1000;
      paint({ face, gesture, warmth }, t, speaking.current, media.matches);
      if (!media.matches) {
        // Burst for the gesture and syllables, coast while awaiting a choice.
        timer = window.setTimeout(draw, t < 1.15 || speaking.current ? 40 : 75);
      }
    }
    function ready() {
      if (disposed || !el || !art || !img.naturalWidth) return;
      try {
        const last = rig.current;
        paint =
          last &&
          last.image === img &&
          last.marks === art.marks &&
          last.compact === compact
            ? last.paint
            : createSpeaker(el, img, art, npc, compact);
        rig.current = { image: img, marks: art.marks, compact, paint };
        start = performance.now();
        draw();
        setLoaded(npc);
      } catch {
        // If pixel access is unavailable, keep the ordinary portrait.
        setLoaded(undefined);
      }
    }
    if (source.current !== img) {
      source.current = img;
      img.src = art.url;
    }
    if (img.complete) ready();
    else img.addEventListener('load', ready);
    media.addEventListener('change', draw);
    document.addEventListener('visibilitychange', draw);
    return () => {
      disposed = true;
      cancel();
      img.removeEventListener('load', ready);
      media.removeEventListener('change', draw);
      document.removeEventListener('visibilitychange', draw);
    };
  }, [npc, face, gesture, warmth, cueKey, compact]);

  const ready = loaded === npc;
  return (
    <span
      className={compact ? 'l-speaking-face is-compact' : 'l-speaking-face'}
      data-npc={npc}
      data-face={face}
      data-gesture={gesture}
      data-warmth={warmth}
      data-speaking={typing || undefined}
      data-ready={ready || undefined}
    >
      {!compact && <Stance npc={npc} reaction={reaction} cueKey={cueKey} />}
      {!ready && <NpcFigure npc={npc} mood={portraitArt(npc, face)?.mood} />}
      <canvas
        ref={canvas}
        aria-hidden="true"
        hidden={!ready}
        width={compact ? 180 : 360}
        height={compact ? 180 : 540}
      />
      <span className="sr-only" data-testid="npc-emote">
        {reactionLabel[face]}
      </span>
    </span>
  );
}
