'use client';
// 낚시 FX9 UI bits for the spring/summer/autumn festivals (FishSeason.tsx renders them):
//   - FishFestSay: the host's own line on the notice (공지) and on the results (시상);
//   - FishFestGrill: the 전어 축제's 함께 굽기 after the end (who is at the
//     fire, my "전어 올리기" button). Like the ranking, it refreshes with every
//     response and the 8 s poll (the "바뀌었어요" signal); its own clock only
//     counts down.
//   - fishFestStand: where "가기" walks for each festival.
import { useRef, useState } from 'react';
import { Flame, MessageSquareQuote } from '../ui/icons';
import { ACTORS } from '../lounge-roster';
import { FISH_FEST_BY_KIND, type FishFestKind } from '../lounge-fish-festival';
import { ICE_HOLE_BY_ID } from '../lounge-fish-ice';
import { FISH_STAND } from '../lounge-village-spots';
import type { VillagePoint } from '../lounge-village-layout';
import type { FishFestView } from '../lounge-fish-season';
import './fish-fest-fx9.css';

const nameOf = (a: number) => ACTORS[a] ?? '친구';

/** Where "가기" walks for a festival (빙어: the first ice hole; else its first village spot). */
export function fishFestStand(kind: FishFestKind): VillagePoint {
  const def = FISH_FEST_BY_KIND[kind];
  const spot = def.spots.find((s) => s in FISH_STAND) as keyof typeof FISH_STAND | undefined;
  return spot ? FISH_STAND[spot] : ICE_HOLE_BY_ID['lake-1'].stand;
}

/** The host's line: the notice before, the award after (null when the festival has none). */
export function FishFestSay({ fest }: { fest: Pick<FishFestView, 'kind' | 'phase' | 'ranks'> }) {
  const def = FISH_FEST_BY_KIND[fest.kind];
  if (!def.say || fest.phase === 'live') return null;
  const top = fest.ranks[0];
  if (fest.phase === 'done' && !top) return null;
  return (
    <p className="l-fishfest-say" data-testid="fishfest-say" data-phase={fest.phase}>
      <MessageSquareQuote size={13} aria-hidden="true" />
      <span>
        <b>{def.host}</b> {fest.phase === 'soon' ? def.say.notice : `${nameOf(top.actor)}! ${def.say.win}`}
      </span>
    </p>
  );
}

/** 함께 굽기 after the 전어 축제 (null when the fire is out or this festival has none). */
export function FishFestGrill({ fest, now, actor, onLife }: { fest: FishFestView; now: number; actor: number; onLife?: (a: { kind: 'festGrill' }) => Promise<boolean> }) {
  const busy = useRef(false);
  const [sent, setSent] = useState(false);
  const g = fest.grill;
  if (!g || now >= g.until) return null;
  const left = Math.max(1, Math.ceil((g.until - now) / 60_000));
  const mine = g.mine || (sent && g.by.includes(actor));
  const grill = async () => {
    if (busy.current || !onLife) return;
    busy.current = true;
    try {
      if (await onLife({ kind: 'festGrill' })) setSent(true);
    } finally {
      busy.current = false;
    }
  };
  return (
    <div className="l-fishfest-grill" data-testid="fishfest-grill">
      <p>
        <Flame size={13} aria-hidden="true" /> <b>함께 굽기</b> <small>{left}분 남음</small>
      </p>
      <p data-testid="fishfest-grill-by">{g.by.length ? `${g.by.map(nameOf).join(', ')} · ${g.by.length}명이 굽는 중` : '아직 불가에 아무도 없어요.'}</p>
      {mine ? (
        <p className="l-fishfest-grill-done">전어를 올렸어요. 같이 구운 친구와 함께 먹기!</p>
      ) : (
        <button type="button" className="l-secondary" onClick={grill} disabled={!onLife || g.fish < 1} data-testid="fishfest-grill-go">
          <Flame size={13} /> {g.fish < 1 ? '가방에 전어가 없어요' : `전어 한 마리 올리기 (${g.fish}마리)`}
        </button>
      )}
    </div>
  );
}
