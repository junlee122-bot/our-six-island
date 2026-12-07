'use client';
// 새 물 ② 화면 (낚시 대확장 FX7, design-fishing-expansion-2026-12.md §5 D2 · D3 · D4):
//   - IsleFerryCard: the 여섯섬 항로 part of the pier's 출항 안내판 (board, fare, why not);
//   - IsleHud: on the ferry's deck (the 먼바다 deck reused), time left and 돌아가기;
//   - useIsleFlow: onto the deck when my ferry leaves, back to the pier when it is over;
//   - WatersPage: the 수첩's 새 물 page (여섯섬 바다, 지하호수, 표류물 today).
// Everything the server decides comes from `view.life.fishWaters`
// (lounge-fish-waters.ts fishWatersView).
import { useEffect, useRef, useState } from 'react';
import type { CloudRoom, CloudRoomView } from '../lounge-cloud-room';
import { FISH, FISH_BY_ID } from '../lounge-items';
import { CAVE_DEEP_ONLY, CAVE_LAKE_FLOORS } from '../lounge-fish-data-cave';
import { FX7_DRIFT_BY_ID } from '../lounge-fish-data-drift';
import { ISLE_MS, driftRewardText } from '../lounge-fish-waters';
import { itemName } from '../lounge-life-plus';
import { formatBeom, josa } from '../lounge-text';
import { lifeSfx } from '../lounge-audio-life';
import { ItemIcon } from './ItemIcon';
import type { Notify } from './Toast';
import { useNow } from './use-now';
import './fish-waters.css';

const mmss = (ms: number) => {
  const s = Math.max(0, Math.ceil(ms / 1000));
  return `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
};
const TROPIC = FISH.filter((f) => f.spots.includes('tropic'));
const CAVE = FISH.filter((f) => f.spots.includes('cave'));

// ---------------------------------------------------------------- 출항 안내판: 여섯섬 항로
export function IsleFerryCard({ room, view, notify, onSailed }: { room: CloudRoom; view: CloudRoomView; notify: Notify; onSailed?: () => void }) {
  const w = view.life?.fishWaters?.isle;
  const [busy, setBusy] = useState(false);
  if (!w) return null;
  const voyageOn = !!view.life?.voyage?.trip && view.life.voyage.trip.phase !== 'back';
  const why = !w.open
    ? '“여섯섬 항로” 연구(V7)가 끝나면 배가 떠요. 마을 개척 게시판에서 함께 모아요.'
    : !w.rodOk
      ? '여섯섬 바다는 낚싯대 4단계가 있어야 해요. 대장간 오른에게 두드려 달라고 해요.'
      : w.storm
        ? '오늘은 폭풍이라 결항이에요.'
        : w.trip
          ? '지금 여섯섬 배에 타 있어요.'
          : w.sailedToday
            ? '오늘은 이미 다녀왔어요. 내일 또 떠요.'
            : voyageOn
              ? '먼바다 배를 탄 동안은 탈 수 없어요.'
              : (view.wallet?.balance ?? 0) < w.fare
                ? '뱃삯이 모자라요.'
                : '';
  const sail = async () => {
    if (busy || why) return;
    setBusy(true);
    try {
      if (await room.life({ kind: 'isleSail' })) {
        notify('여섯섬 항로 배가 떠요! 산호초 바다에 닿으면 뱃전에서 낚시해요.');
        lifeSfx('pop');
        onSailed?.();
      }
    } finally {
      setBusy(false);
    }
  };
  return (
    <section className="l-isle-card" aria-label="여섯섬 항로" data-testid="isle-card">
      <h3>여섯섬 항로</h3>
      <p className="l-help-text">
        야자수와 현무암 섬 앞 산호초 바다로 가는 배예요. {ISLE_MS / 60_000}분 동안 머물며 열대 물고기 {TROPIC.length}종을 낚을 수 있어요. 하루 한 번 · 친구 몇 명이든 함께 · 가장 드문 물고기는 낚싯대 5단계.
      </p>
      {why && <p className="l-why" data-testid="isle-why">{why}</p>}
      <button type="button" className="l-primary" disabled={busy || !!why} onClick={() => void sail()} data-testid="isle-sail">
        여섯섬 배 타기 · {formatBeom(w.fare)}
      </button>
    </section>
  );
}

// ---------------------------------------------------------------- deck HUD
export function IsleHud({ room, view }: { room: CloudRoom; view: CloudRoomView }) {
  const trip = view.life?.fishWaters?.isle.trip;
  const now = useNow(!!trip, 500) + view.clockOffset;
  if (!trip) return null;
  return (
    <output className="l-voyage-hud l-isle-hud" data-testid="isle-hud">
      <strong>여섯섬 바다</strong>
      <span>
        돌아가는 배까지 <b data-testid="isle-left">{mmss(trip.end - now)}</b>
      </span>
      <small>뱃전에서 낚시 · 산호초 물고기</small>
      <button type="button" className="l-secondary" onClick={() => void room.life({ kind: 'isleLeave' })} data-testid="isle-leave">
        항구로 돌아가기
      </button>
    </output>
  );
}

/**
 * Onto the deck when my ferry is out and I am at the harbor; back on the pier
 * when it is over (the server also puts me back with my next command).
 */
export function useIsleFlow({ view, area, busy, toDeck, toPier }: { view: CloudRoomView; area: string | null; busy: boolean; toDeck: () => void; toPier: () => void }) {
  const trip = view.life?.fishWaters?.isle.trip ?? null;
  const now = useNow(!!trip || area === 'offshore', 1000) + view.clockOffset;
  const on = !!trip && now < trip.end;
  const voyage = !!view.life?.voyage?.trip && view.life.voyage.trip.phase !== 'back';
  const go = useRef({ toDeck, toPier });
  useEffect(() => {
    go.current = { toDeck, toPier };
  });
  const moved = useRef<'deck' | null>(null);
  useEffect(() => {
    if (busy) return;
    // (A reload on the deck mid-trip counts as aboard too.)
    if (on && area === 'offshore') moved.current = 'deck';
    if (on && area === 'harbor' && moved.current !== 'deck') {
      moved.current = 'deck';
      go.current.toDeck();
    } else if (!on && !voyage && area === 'offshore' && moved.current === 'deck') {
      moved.current = null;
      go.current.toPier();
    }
  }, [busy, on, voyage, area]);
}

// ---------------------------------------------------------------- 수첩: 새 물
function Species({ list, dex, deepOnly }: { list: readonly (typeof FISH)[number][]; dex: Set<string>; deepOnly?: readonly string[] }) {
  return (
    <ul className="l-waters-fish">
      {list.map((f) => {
        const known = dex.has(f.id);
        return (
          <li key={f.id} data-known={known || undefined} data-legend={f.weight <= 1 || undefined}>
            {known ? <ItemIcon id={f.id} size={24} /> : <span className="l-waters-unknown" aria-hidden="true" />}
            <b>{known ? f.name : '???'}</b>
            {deepOnly?.includes(f.id) && <small>18층</small>}
          </li>
        );
      })}
    </ul>
  );
}
export function WatersPage({ view }: { view: CloudRoomView }) {
  const life = view.life;
  const w = life?.fishWaters;
  const dex = new Set(life?.me.dex ?? []);
  if (!w) return null;
  const count = (list: readonly { id: string }[]) => list.filter((f) => dex.has(f.id)).length;
  return (
    <section className="l-fj-section l-waters" aria-label="새 물" data-testid="fj-waters">
      <article>
        <h3>
          여섯섬 바다 <small>{count(TROPIC)}/{TROPIC.length}</small>
        </h3>
        <p className="l-help-text">
          {w.isle.open ? '항구 큰 선착장의 출항 안내판에서 여섯섬 배를 타요(하루 한 번).' : '“여섯섬 항로” 연구(V7)가 끝나면 열려요.'} 낚싯대 4단계, 대왕바리·나폴레옹피시와 노을 청새치는 5단계.
          {w.isle.trip ? ' 지금 배에 타 있어요!' : w.isle.sailedToday ? ' 오늘은 다녀왔어요.' : ''}
        </p>
        <Species list={TROPIC} dex={dex} />
      </article>
      <article>
        <h3>
          광산 지하호수 <small>{count(CAVE)}/{CAVE.length}</small>
        </h3>
        <p className="l-help-text">
          광산 {CAVE_LAKE_FLOORS.join('층·')}층 남동쪽 구석의 캄캄한 호수예요. 승강기(V3)로 내려가 사다리를 찾아요. 더 깊은 호수에만 사는 물고기도 있어요.
          {w.lake ? ' 지금 호수가 있는 층이에요!' : ''}
        </p>
        <Species list={CAVE} dex={dex} deepOnly={CAVE_DEEP_ONLY} />
      </article>
      <article>
        <h3>표류물</h3>
        <p className="l-help-text">
          {w.drift.on
            ? `폭풍이 지나간 다음 날이에요. 항구 바닷가에 표류물이 ${w.drift.points.filter((p) => !p.got).length}개 남아 있어요.`
            : '폭풍이 지나간 다음 날, 항구 바닷가에 표류물이 밀려와요. 친구마다 따로 주워요.'}
        </p>
        {w.drift.on && (
          <ul className="l-waters-drift">
            {w.drift.points.map((p) => {
              const d = FX7_DRIFT_BY_ID[p.kind];
              return (
                <li key={p.id} data-got={p.got || undefined}>
                  <b>{p.got ? d.name : '무언가 밀려왔어요'}</b>
                  {p.got && <small>{driftRewardText(d.reward, itemName)}</small>}
                </li>
              );
            })}
          </ul>
        )}
      </article>
    </section>
  );
}

/** The toast after a pickup: what it was and what it gave. */
export function driftToast(kind: string): string {
  const d = FX7_DRIFT_BY_ID[kind];
  return d ? `${josa(d.name, '을/를')} 주웠어요! ${driftRewardText(d.reward, itemName)} · 수첩 표류물 쪽에 적었어요.` : '표류물을 주웠어요!';
}
/** Whether a fish id belongs to the new waters (the catch sheet's place line). */
export const isNewWaterFish = (id: string) => !!FISH_BY_ID[id] && (FISH_BY_ID[id].spots.includes('tropic') || FISH_BY_ID[id].spots.includes('cave'));
