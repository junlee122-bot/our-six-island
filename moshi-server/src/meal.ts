// One dish made by several hands, behind the bakery: who laid what by, who cut, who stirred, who ate. Written among the other deeds (shared.ts), each once.
//   meal-<day>-<dish>-<n>   a0 a1: laid by for the first, the second place of the dish; a9: a dish already cooked, set on the table whole. The value counts how often
//   b0 b1 b9: and taken back. What is laid by lies there as long as its a is greater than its b.   cut, stir, eat: done.
// The thing itself waits on the giver's own page until this says what became of it (godot/meal.gd): cooked, and it is gone; taken back, and it is in the bag again. So
// nothing is ever in two places, and nothing in none. Skills, jobs and money have no say here.
import { isFriend, type Who } from './words.ts';
export const DISHES: Record<string, readonly string[]> = { soup: ['carrot', 'carrot'], braised: ['radish', 'mackerel'], compote: ['apple', 'honey'], stew: [] }; // the same as godot/meal.gd; stew only comes ready
export const WHOLE = 9; // of one dish there may be twenty pots in a day (parse)
export type Did = Record<string, Partial<Record<Who, string>>>;
export type Meal = { id: string; day: number; dish: string; did: Did };
const times = (v: unknown): number => (typeof v === 'string' && /^[1-9]\d?$/.test(v) ? Number(v) : 0);
export const parse = (id: string): { day: number; dish: string; n: number } | undefined => { const m = /^meal-(\d{5})-([a-z]+)-(\d|1\d)$/.exec(id); return m && Object.hasOwn(DISHES, m[2]) ? { day: Number(m[1]), dish: m[2], n: Number(m[3]) } : undefined; };
/** Whose it is that lies in this place, or "". */
export const holder = (did: Did, i: number): Who | '' => (Object.keys(did[`a${i}`] ?? {}) as Who[]).find((w) => times(did[`a${i}`]?.[w]) > times(did[`b${i}`]?.[w])) ?? '';
const some = (did: Did, k: string): boolean => Object.keys(did[k] ?? {}).length > 0;
export const laid = (did: Did): boolean => [0, 1, WHOLE].some((i) => holder(did, i));
export const full = (did: Did, dish: string): boolean => DISHES[dish].length > 0 && DISHES[dish].every((_, i) => holder(did, i));
export const ready = (did: Did): boolean => some(did, 'stir') || !!holder(did, WHOLE);

/** What is to be written, { w }, or why not, { why }. `of` tells how another pot stands. "" to write means: it is so already. */
export function meal(who: Who, id: string, k: string, v: string, today: number, of: (id: string) => Did): { w: string } | { why: string } {
  const p = parse(id); if (!p || p.day > today) return { why: 'nothing we know' };
  const did = of(id), slot = /^[ab]([019])$/.exec(k), i = slot ? Number(slot[1]) : -1;
  if (slot && i !== WHOLE && i >= DISHES[p.dish].length) return { why: 'nothing we know' };
  if (k[0] === 'b' && slot) { // asked on any later day too: it is how a thing that was never used comes home
    const n = times(v), back = times(did[k]?.[who]); if (!n) return { why: 'nothing we know' };
    if (back >= n) return { w: '' };
    if (holder(did, i) === who) { // of what does not lie there it is only noted that it never will
      if (times(did[`a${i}`]?.[who]) < n && (some(did, 'cut') || ready(did))) return { w: '' }; // another of theirs lies there; this one never came
      if (i === WHOLE ? some(did, 'eat') : some(did, 'stir')) return { why: 'cooked' };
      if (some(did, 'cut') && p.day === today) return { why: 'cut' };
    }
    return { w: v };
  }
  if (k === 'eat') return !ready(did) ? { why: 'not ready' } : p.day < today - 1 ? { why: 'not today' } : { w: p.day === today ? 'warm' : 'kept' };
  if (p.day !== today) return { why: 'not today' };
  if (slot) {
    const n = times(v), was = times(did[k]?.[who]); if (!n) return { why: 'nothing we know' };
    if (times(did[`b${i}`]?.[who]) >= n) return { why: 'given back' };
    if (was >= n) return { w: '' };
    if (holder(did, i)) return { why: 'taken' };
    if (ready(did) || some(did, 'cut') || (i === WHOLE && laid(did))) return { why: 'too late' };
    if (!laid(did)) for (let j = 0; j < p.n; j++) { // one pot of a kind at a time, and none left out
      const o = of(`meal-${p.day}-${p.dish}-${j}`); if (!Object.keys(o).length) return { why: 'an earlier one' };
      if (i !== WHOLE && laid(o) && !ready(o)) return { why: 'an earlier one' };
    }
    return { w: v };
  }
  if (k === 'cut') return !full(did, p.dish) ? { why: 'something is missing' } : some(did, 'cut') ? { why: 'done' } : { w: 'yes' };
  if (k === 'stir') return !some(did, 'cut') ? { why: 'not cut' } : some(did, 'stir') ? { why: 'done' } : { w: 'yes' };
  return { why: 'nothing we know' };
}
/** Does a line of a copy make sense? */
export const fits = (id: string, who: unknown, k: string, v: string): boolean => !!parse(id) && isFriend(who as string) && (/^[ab][019]$/.test(k) ? times(v) > 0 : k === 'eat' ? v === 'warm' || v === 'kept' : (k === 'cut' || k === 'stir') && v === 'yes');
