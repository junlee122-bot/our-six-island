// A friend's home as the others may see it: how large it is, what stands where, in the house and in the yard, and what they wear asleep in it.
// It is taken out of their own page, part by part. The money, the letters, the bag, the store room and who they are fond of never leave it.
import { theirs, wear_, type Wear } from './words.ts';

/** `put` [what, floor, x, z, turned], `yard` [what, x, z, turned], `crops` [what, x, z, day, watered] */
export type Home = { size: number; up: boolean; look: Record<string, string>; put: (string | number)[][]; yard: (string | number)[][]; crops: (string | number | boolean)[][]; wear: Wear };
const MOST = { put: 240, yard: 24, crops: 40 }; // things in a home that are shown; so one home is never more than a small word on the line

const is = (v: unknown): Record<string, unknown> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {});
const name = (v: unknown): v is string => typeof v === 'string' && /^[a-z0-9_]{1,24}$/i.test(v);
const num = (v: unknown): v is number => typeof v === 'number' && Number.isFinite(v) && Math.abs(v) < 1e5;
const rows = (v: unknown, long: number, most: number): unknown[][] => (Array.isArray(v) ? v.filter((q): q is unknown[] => Array.isArray(q) && q.length >= long && name(q[0]) && q.slice(1, 4).every(num)).slice(0, most) : []);
const cut = (v: unknown): number => Math.round((v as number) * 1000) / 1000;

export function home(page: string, who = ''): Home {
  const p = is(JSON.parse(page)), mine = is(p.mine), h = is(mine.home), look = is(h.look), me = is(p.me);
  return {
    size: Math.min(2, Math.max(0, Math.trunc(Number(h.size)) || 0)), up: h.up === true,
    look: Object.fromEntries(['wall', 'floor', 'quilt'].map((k) => [k, name(look[k]) ? (look[k] as string) : ''])),
    put: rows(h.put, 5, MOST.put).filter((q) => num(q[4])).map((q) => [q[0] as string, q[1] === 1 ? 1 : 0, cut(q[2]), cut(q[3]), cut(q[4])]),
    yard: rows(mine.yard, 4, MOST.yard).map((q) => [q[0] as string, cut(q[1]), cut(q[2]), cut(q[3])]),
    crops: rows(mine.crops, 5, MOST.crops).map((q) => [q[0] as string, cut(q[1]), cut(q[2]), Math.trunc(q[3] as number), q[4] === true]),
    wear: theirs(who || String(me.who ?? ''), wear_(me) ?? {}),
  };
}
