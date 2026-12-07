'use client';
// 박물관 수족관관 (보여 주는 수집 FX4): every fish donated to the village museum
// swims in one big tank, with how complete each water (민물·바다·먼바다·얼음·
// 사건) and each season is.
import { useMemo, useState } from 'react';
import { Check } from '../ui/icons';
import { FISH_BY_ID } from '../lounge-items';
import { ACTORS } from '../lounge-roster';
import {
  AQUA_REGIONS,
  AQUA_REGION_NAME,
  AQUA_SEASONS,
  AQUA_SEASON_NAME,
  museumAquaProgress,
  type AquaProgress,
} from '../lounge-fish-aqua-ui';
import { AquaSwim } from './Aquarium';
import { FishArt } from './FishArt';

/** How many donated fish swim at once (the rest wait their turn on the shelf below). */
const HALL_SWIM = 24;

export function AquaHall({ museum, dex }: { museum: Readonly<Record<string, { actor: number; at: number }>>; dex: ReadonlySet<string> }) {
  const progress = useMemo(() => museumAquaProgress((id) => !!museum[id]), [museum]);
  const [pick, setPick] = useState<string>('all');
  const donated = useMemo(() => Object.keys(museum).filter((id) => FISH_BY_ID[id]), [museum]);
  const list: AquaProgress | null =
    pick === 'all' ? null : (progress.region as Record<string, AquaProgress>)[pick] ?? (progress.season as Record<string, AquaProgress>)[pick] ?? null;
  const shown = (list ? list.ids.filter((id) => museum[id]) : donated).slice(0, HALL_SWIM);
  const swim = shown.map((id) => ({ id: `hall-${id}`, fish: id, cm: Math.round(((FISH_BY_ID[id]?.cm[0] ?? 10) + (FISH_BY_ID[id]?.cm[1] ?? 30)) / 2) }));
  const row = (key: string, name: string, p: AquaProgress) => (
    <li key={key} data-done={p.done >= p.total || undefined}>
      <button type="button" className="l-link" aria-pressed={pick === key} onClick={() => setPick(pick === key ? 'all' : key)} data-testid={`aqua-hall-${key}`}>
        <strong>
          {p.done >= p.total && <Check size={12} aria-hidden="true" />} {name}
        </strong>
      </button>
      <progress max={p.total} value={p.done} aria-label={`${name} 완성`} />
      <small>
        {p.done}/{p.total}
        {p.done >= p.total ? ' · 완성!' : ''}
      </small>
    </li>
  );
  return (
    <div className="aq-hall" data-testid="aqua-hall">
      <p className="l-help-text">
        박물관에 기증한 물고기가 큰 수조에서 헤엄쳐요. 물가와 계절을 누르면 그 물고기만 보여요. 기증은 박물관 탭에서 해요.
      </p>
      <div className="aq-hall-tank">
        <AquaSwim fish={swim} label={`수족관관 · ${donated.length}종`} />
      </div>
      <h3>물가별 완성</h3>
      <ul className="aq-hall-rows" data-testid="aqua-hall-regions">
        {AQUA_REGIONS.map((r) => row(r, AQUA_REGION_NAME[r], progress.region[r]))}
      </ul>
      <h3>계절별 완성</h3>
      <ul className="aq-hall-rows" data-testid="aqua-hall-seasons">
        {AQUA_SEASONS.map((s) => row(s, AQUA_SEASON_NAME[s], progress.season[s]))}
      </ul>
      {list && (
        <ul className="l-dex-grid" data-testid="aqua-hall-list">
          {list.ids.map((id) => (
            <li key={id}>
              <span className="l-dex-cell" data-shown={museum[id] ? true : undefined}>
                <FishArt id={id} size={34} unknown={!museum[id] && !dex.has(id)} />
                <small>{museum[id] ? ACTORS[museum[id].actor] : dex.has(id) ? FISH_BY_ID[id]?.name : '???'}</small>
              </span>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
