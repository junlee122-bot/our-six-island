// 낚시 수첩 확장 자리 (낚시 대확장 FX1, design-fishing-expansion-2026-12.md §C3):
// what can be written into `angling.u[uid].seen` (목격: 고래, 돌고래, 거북 …)
// and `angling.u[uid].flot` (표류물·유리병). FX1 only makes room for them: the
// lists start with the design's first entries, nothing writes them yet, and
// the 수첩's 목격 / 표류물 tabs say "곧 생겨요".
//
// Later sessions (FX3 배 위 어군·돌고래, 유리병 편지; FX7 D3 표류물) add their
// ids here and write with lounge-fish-engine.ts noteSeen / noteFlot. The reader
// drops ids that are not listed, so add an id before writing it.
// Pure data (FX7's 표류물 come from their own pure data file).
import { FX7_DRIFTS } from './lounge-fish-data-drift.ts';

export type SightDef = { id: string; name: string; note: string };
export type DriftDef = { id: string; name: string; note: string };

/** 목격: sea life seen, not caught (FX3 배 위 사건). */
export const SIGHTINGS: readonly SightDef[] = [
  { id: 'whale', name: '고래', note: '먼바다에서 물을 뿜는 커다란 등.' },
  { id: 'dolphin', name: '돌고래', note: '뱃전을 따라 뛰어오르는 무리.' },
  { id: 'turtle', name: '바다거북', note: '물 위로 머리를 내밀고 숨을 쉬어요.' },
  // FX3 배 위 사건: the fourth kind of event (lounge-fish-together.ts SEA_EVENT_KINDS).
  { id: 'school', name: '은빛 어군', note: '배 밑을 지나가는 수천 마리의 반짝임.' },
];
/** 표류물·유리병: things the sea brings ashore (FX3 유리병 편지, FX7 태풍 다음 날 해변). */
export const DRIFTS: readonly DriftDef[] = [{ id: 'bottle', name: '유리병 편지', note: '누군가 띄워 보낸 편지가 든 병.' }, ...FX7_DRIFTS];

export const SIGHT_BY_ID: Readonly<Record<string, SightDef>> = Object.fromEntries(SIGHTINGS.map((s) => [s.id, s]));
export const DRIFT_BY_ID: Readonly<Record<string, DriftDef>> = Object.fromEntries(DRIFTS.map((d) => [d.id, d]));
/** Entries one friend keeps in each list (room for every later id). */
export const SEEN_MAX = 64;
export const FLOT_MAX = 64;
