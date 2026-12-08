'use client';
// 낚시 FX5 UI bits (lounge-fish-season.ts · lounge-fish-festival.ts · lounge-fish-events.ts):
//   - FishFestNotice: one line announcing the next fishing festival a week ahead
//     (돌아온 오늘, 마을 게시판, 친구 목록), live while it runs, results after;
//   - FishFestHud: the live ranking over the village while a festival runs
//     (refreshed by every response and the 8 s poll; no timer of its own but
//     the countdown);
//   - FishEventTags: 어군 거품 / 유성우 밤 / 축제 tags on the fishing sheet.
import { MapPin, PartyPopper, Sparkles, Trophy } from '../ui/icons';
import type { LifeView } from '../lounge-life';
import type { Spot } from '../lounge-items';
import { ACTORS } from '../lounge-roster';
import { FISH_FEST_BY_KIND, fishFestWhen } from '../lounge-fish-festival';
import { bubbleAt, meteorNight } from '../lounge-fish-events';
import { kstDay } from '../lounge-economy';
import { useServerClock } from './use-server-clock';
import { FishFestGrill, FishFestSay, fishFestStand } from './FishFestFx9';
import type { VillagePoint } from '../lounge-village-layout';
import './fish-season.css';

type Fest = NonNullable<NonNullable<LifeView['fishSeason']>['fest']>;
const nameOf = (a: number) => ACTORS[a] ?? '친구';
const left = (ms: number) => {
  const m = Math.max(0, Math.ceil(ms / 60_000));
  return m >= 60 ? `${Math.floor(m / 60)}시간 ${m % 60}분` : `${m}분`;
};

/** "빙어 축제 · 12월 26일(토) 21시 · 얼음 구멍 (언 호수·연못) · 6일 남음" (or live / results). */
export function fishFestLine(fest: Fest, now: number): string {
  const def = FISH_FEST_BY_KIND[fest.kind];
  if (fest.phase === 'done') {
    const top = fest.ranks[0];
    return top ? `${def.name} 끝! 1위 ${nameOf(top.actor)} ${top.n}${def.unit} · 함께한 친구 ${fest.ranks.length}명` : `${def.name}가 끝났어요.`;
  }
  if (fest.phase === 'live') {
    const top = fest.ranks[0];
    return `${def.name} 진행 중 · ${left(fest.end - now)} 남음${top ? ` · 1위 ${nameOf(top.actor)} ${top.n}${def.unit}` : ''}`;
  }
  const days = kstDay(fest.start) - kstDay(now);
  const when = fishFestWhen({ kind: fest.kind, id: fest.id, day: kstDay(fest.start), start: fest.start, end: fest.end });
  return `${def.name} · ${when} · ${def.place} · ${days > 0 ? `${days}일 남음` : `${left(fest.start - now)} 뒤 시작`}`;
}

/** One-line notice for boards and lists (null when nothing to announce). */
export function FishFestNotice({ life, clockOffset }: { life: LifeView | null | undefined; clockOffset: number }) {
  const fest = life?.fishSeason?.fest;
  const now = useServerClock(clockOffset, [fest?.start, fest?.end], 30_000);
  if (!fest) return null;
  const def = FISH_FEST_BY_KIND[fest.kind];
  return (
    <p className="l-fishfest-notice" data-testid="fishfest-notice" data-phase={fest.phase}>
      <PartyPopper size={15} aria-hidden="true" />
      <span>
        <b>{fishFestLine(fest, now)}</b>
        {fest.phase === 'soon' && <small>{def.rules} 상품: 축제 가구 · 칭호 · 낚싯대 꾸미기</small>}
        {fest.phase === 'soon' && <FishFestSay fest={fest} />}
      </span>
    </p>
  );
}

/** The live ranking over the village while a festival runs (and its results for a while after). */
export function FishFestHud({
  life,
  clockOffset,
  actor,
  onGo,
  onLife,
}: {
  life: LifeView | null | undefined;
  clockOffset: number;
  actor: number;
  onGo?: (to: VillagePoint) => void;
  onLife?: (a: { kind: 'festGrill' }) => Promise<boolean>;
}) {
  const fest = life?.fishSeason?.fest;
  const now = useServerClock(clockOffset, [fest?.start, fest?.end], fest?.phase === 'live' ? 15_000 : 60_000);
  if (!fest || fest.phase === 'soon' || (fest.phase === 'live' && now >= fest.end)) return null;
  if (fest.phase === 'done' && now > fest.end + 30 * 60_000) return null;
  const def = FISH_FEST_BY_KIND[fest.kind];
  const mine = fest.ranks.findIndex((r) => r.actor === actor);
  return (
    <section className="l-fishfest-hud" aria-label={`${def.name} 순위`} data-testid="fishfest-hud" data-phase={fest.phase}>
      <header>
        <Trophy size={15} aria-hidden="true" />
        <b>{def.name}</b>
        <small>{fest.phase === 'live' ? `${left(fest.end - now)} 남음` : '끝났어요'}</small>
      </header>
      {fest.ranks.length ? (
        <ol>
          {fest.ranks.slice(0, 5).map((r, i) => (
            <li key={r.actor} data-me={r.actor === actor || undefined}>
              <span>{i + 1}</span> {nameOf(r.actor)} <b>{r.n}{def.unit}</b>
            </li>
          ))}
          {mine >= 5 && (
            <li data-me>
              <span>{mine + 1}</span> {nameOf(actor)} <b>{fest.ranks[mine].n}{def.unit}</b>
            </li>
          )}
        </ol>
      ) : (
        <p>아직 아무도 못 낚았어요. 첫 {def.noun}의 주인공이 되어 봐요!</p>
      )}
      {fest.phase === 'done' && <FishFestSay fest={fest} />}
      {fest.phase === 'done' && <FishFestGrill fest={fest} now={now} actor={actor} onLife={onLife} />}
      {fest.phase === 'live' && onGo && (
        <button type="button" className="l-secondary" onClick={() => onGo(fishFestStand(fest.kind))} data-testid="fishfest-go">
          <MapPin size={13} /> {def.place.split(' (')[0]}로 가기
        </button>
      )}
    </section>
  );
}

/** Tags for the fishing sheet: 어군 거품 here, 유성우 밤, a festival counting here. */
export function FishEventTags({ life, spot, clockOffset }: { life: LifeView | null | undefined; spot: Spot; clockOffset: number }) {
  // A bubble lasts 25 real seconds: a 5 s clock of its own (the sheet's is slower).
  const now = useServerClock(clockOffset, [], 5_000);
  const bubble = bubbleAt(now),
    meteor = meteorNight(now),
    fest = life?.fishSeason?.fest,
    def = fest ? FISH_FEST_BY_KIND[fest.kind] : null,
    festHere = fest?.phase === 'live' && now < fest.end && def?.spots.includes(spot);
  return (
    <>
      {bubble?.spot === spot && (
        <span className="l-tag l-tag-event" data-testid="fish-bubble" title="입질이 빨라지고 드문 물고기가 1.5배 와요 (게임 시각 10분)">
          <Sparkles size={12} /> 어군 거품!
        </span>
      )}
      {meteor && (
        <span className="l-tag l-tag-event" data-testid="fish-meteor" title="오늘 밤에만 별빛 물고기가 나와요">
          <Sparkles size={12} /> 유성우 밤
        </span>
      )}
      {festHere && (
        <span className="l-tag l-tag-event" data-testid="fish-fest-tag" title={def!.rules}>
          <Trophy size={12} /> {def!.name} 집계 중
        </span>
      )}
    </>
  );
}
