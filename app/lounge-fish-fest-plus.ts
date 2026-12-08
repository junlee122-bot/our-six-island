// 낚시 대확장 FX9: what the spring/summer/autumn festivals add to the FX5
// frame (lounge-fish-season.ts calls in here):
//   - festCatchOk: 밤낚시 대회 counts only game-night catches of 가끔 and up;
//   - festStock: 벚꽃 산천어 축제 releases 산천어 at the 폭포 while it runs;
//   - 함께 굽기 (festGrill): for GRILL_MS after the 전어 축제 ends, any friend
//     grills one 전어 from the bag at the shared fire. Everyone at the fire
//     gets 함께 먹기 (lounge-mood moodTogether); the second griller makes one
//     추억 앨범 page. No 범 either way (the 전어 is used up).
// Stored on the festival record as `g` (actor → when), so it ends with it.
import { ACTOR_NAMES, isNighttime } from './lounge-calendar.ts';
import { FISH_BY_ID, type FishDef, type Spot } from './lounge-items.ts';
import { LifeError, type LifeState } from './lounge-life.ts';
import { addInv, addMemory, addNews, invCount } from './lounge-life-plus.ts';
import { moodTogether } from './lounge-mood.ts';
import { TOGETHER_SOCIAL } from './lounge-food-data.ts';
import { isActorKey } from './lounge-roster.ts';
import { FISH_FEST_BY_KIND, fishFestAt, type FishFestDef } from './lounge-fish-festival.ts';

/** How long the fire burns after the 전어 축제. */
export const GRILL_MS = 30 * 60_000;
export const GRILL_FISH = 'shad';
export const GRILL_REJECT = {
  closed: '지금은 함께 굽기 시간이 아니에요. 전어 축제가 끝나면 30분 동안 불을 피워요.',
  done: '이미 전어를 올렸어요. 친구들이 오면 같이 먹어요!',
  fish: '가방에 전어가 있어야 함께 구울 수 있어요.',
} as const;

/** Whether a catch can score at this festival beyond spot and fish (FX9 rules). */
export function festCatchOk(def: FishFestDef, fish: string, now: number): boolean {
  if (def.night && !isNighttime(now)) return false;
  // 희귀종: 가끔 and up (lounge-fish-engine rarityOf: weight under 20).
  if (def.rareOnly && !((FISH_BY_ID[fish]?.weight ?? 99) < 20)) return false;
  return true;
}
/** Fish a running festival releases at `spot` (added to the cast's pool). */
export function festStock(spot: Spot, now: number): readonly FishDef[] {
  const slot = fishFestAt(now),
    def = slot ? FISH_FEST_BY_KIND[slot.kind] : null;
  if (!def?.stock || !def.spots.includes(spot)) return [];
  return def.stock.map((id) => FISH_BY_ID[id]).filter((f): f is FishDef => !!f && f.spots.includes(spot));
}

// ---------------------------------------------------------------- 함께 굽기
type FestLike = { kind: keyof typeof FISH_FEST_BY_KIND; end: number; g?: Record<string, number> };
const nameOf = (actor: number) => ACTOR_NAMES[actor] ?? '친구';
const josaGa = (name: string) => {
  const code = name.charCodeAt(name.length - 1) - 0xac00;
  return name + (code >= 0 && code <= 11171 && code % 28 ? '이' : '가');
};
export const grillOpen = (fest: FestLike | undefined, now: number) =>
  !!fest && !!FISH_FEST_BY_KIND[fest.kind]?.grill && now >= fest.end && now < fest.end + GRILL_MS;

/** Reads the stored `g` (old saves: none). */
export function readGrill(v: unknown): { g?: Record<string, number> } {
  if (!v || typeof v !== 'object' || Array.isArray(v)) return {};
  const g: Record<string, number> = {};
  for (const [a, at] of Object.entries(v as Record<string, unknown>).slice(0, 16))
    if (isActorKey(a) && typeof at === 'number' && Number.isSafeInteger(at) && at >= 0) g[a] = at;
  return Object.keys(g).length ? { g } : {};
}

/** One 전어 onto the shared fire. */
export function festGrill(life: LifeState, member: { id: string; actor: number }, now: number) {
  const fest = life.fishSeason?.fest as (FestLike & { id: string }) | undefined;
  if (!fest || !grillOpen(fest, now)) throw new LifeError(GRILL_REJECT.closed);
  const key = String(member.actor);
  if (fest.g?.[key] !== undefined) throw new LifeError(GRILL_REJECT.done);
  if (invCount(life, member.id, GRILL_FISH) < 1) throw new LifeError(GRILL_REJECT.fish);
  addInv(life, member.id, GRILL_FISH, -1);
  const others = Object.keys(fest.g ?? {}).map(Number);
  (fest.g ??= {})[key] = now;
  // 함께 먹기: me and everyone already at the fire.
  if (others.length) {
    moodTogether(life, member.id, now, false, TOGETHER_SOCIAL);
    const uids = Object.entries(life.actors ?? {});
    for (const a of others) {
      const uid = uids.find(([, x]) => x === a)?.[0];
      if (uid) moodTogether(life, uid, now, false, TOGETHER_SOCIAL);
    }
  }
  const def = FISH_FEST_BY_KIND[fest.kind];
  if (!others.length) addNews(life, now, `fishfest:${fest.id}:grill`, 'festival', `${josaGa(nameOf(member.actor))} ${def.name} 불에 첫 전어를 올렸어요. 같이 구워요!`, [member.actor]);
  if (others.length === 1) addMemory(life, now, 'festival', [...others, member.actor], `${def.name} 뒤에 ${nameOf(others[0])}, ${josaGa(nameOf(member.actor))} 함께 전어를 구워 먹었어요`);
}

export type GrillView = { open: boolean; until: number; by: number[]; mine: boolean; fish: number };
export function grillView(life: LifeState, uid: string, now: number): GrillView | undefined {
  const fest = life.fishSeason?.fest as FestLike | undefined;
  if (!fest || !FISH_FEST_BY_KIND[fest.kind]?.grill || now < fest.end || now >= fest.end + GRILL_MS) return undefined;
  const actor = life.actors?.[uid];
  const by = Object.entries(fest.g ?? {})
    .sort(([, p], [, q]) => p - q)
    .map(([a]) => Number(a));
  return { open: true, until: fest.end + GRILL_MS, by, mine: actor !== undefined && by.includes(actor), fish: invCount(life, uid, GRILL_FISH) };
}
