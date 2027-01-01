// A friend's home as the others may see it: how large it is, what stands where, in the house and in the yard, and what they wear asleep in it.
// It is taken out of their own page, part by part. The money, the letters, the bag, the store room and who they are fond of never leave it.
import { theirs, wear_, type Wear } from './words.ts';

/** The small field in a yard: the middle of its first square, how it is turned, how large, which squares are turned over. */
export type Field = { at: number[]; a: number; n: number; tilled: number[] };
/** `put` [what, floor, x, z, turned], `yard` [what, x, z, turned], `crops` [what, x, z, day, watered], `odd` which of the crops had their compost */
export type Home = { size: number; up: boolean; look: Record<string, string>; put: (string | number)[][]; yard: (string | number)[][]; crops: (string | number | boolean)[][]; odd?: number[]; farm?: Field; paint?: Record<string, string>; hang?: unknown[][]; wear: Wear };
const MOST = { put: 240, yard: 24, crops: 40, hang: 24 }; // things in a home that are shown; so one home is never more than a small word on the line

const is = (v: unknown): Record<string, unknown> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {});
const name = (v: unknown): v is string => typeof v === 'string' && /^[a-z0-9_]{1,24}$/i.test(v);
const num = (v: unknown): v is number => typeof v === 'number' && Number.isFinite(v) && Math.abs(v) < 1e5;
const rows = (v: unknown, long: number, most: number): unknown[][] => (Array.isArray(v) ? v.filter((q): q is unknown[] => Array.isArray(q) && q.length >= long && name(q[0]) && q.slice(1, 4).every(num)).slice(0, most) : []);
const cut = (v: unknown): number => Math.round((v as number) * 1000) / 1000;

/** How a plant is written in `more` of the game's own page (godot/field.gd, key): the kind, two decimals twice, the day. */
const key = (q: unknown[]): string => `${q[0]} ${(q[1] as number).toFixed(2)} ${(q[2] as number).toFixed(2)} ${Math.trunc(q[3] as number)}`;
function field(v: unknown): Field | null {
  const f = is(v), at = f.at, n = f.n === 1 ? 1 : 0;
  if (!Array.isArray(at) || at.length !== 2 || !at.every(num) || !num(f.a)) return null;
  return { at: at.map(cut), a: cut(f.a), n, tilled: Array.isArray(f.tilled) ? [...new Set(f.tilled.filter((i) => Number.isInteger(i) && i >= 0 && i < 12))].slice(0, 12) as number[] : [] };
}
const short = (v: unknown): string => (name(v) ? v : '');
/** What hangs on the walls: [floor, wall, along, how high, frame, what is known of the picture]. The picture itself never leaves their computer; it is drawn anew from who was in it, and in what. Only what hangs there is told, and never where it was taken. */
function frames(v: unknown, l: unknown): unknown[][] {
  const taken = new Map((Array.isArray(l) ? l.slice(-200) : []).map(is).filter((q) => typeof q.id === 'string' && /^[0-9a-f-]{1,40}$/.test(q.id)).map((q) => [q.id as string, q]));
  return (Array.isArray(v) ? v : []).filter((q): q is unknown[] => Array.isArray(q) && q.length === 6 && ['B', 'L', 'R'].includes(q[1] as string) && num(q[2]) && num(q[3]) && name(q[4])).slice(0, MOST.hang).map((q) => {
    const p = taken.get(String(q[5])), two = (a: unknown): string[] => [0, 1].map((i) => short(Array.isArray(a) ? a[i] : ''));
    return [q[0] === 1 ? 1 : 0, q[1], cut(q[2]), cut(q[3]), q[4], p ? { id: p.id, w: short(p.w), d: Math.trunc(Number(p.d)) || 0, f: two(p.f), p: two(p.p), coat: short(p.coat), wear: wear_(p.wear) ?? {}, ...(p.o === true && { o: true }) } : {}];
  });
}
export function home(page: string, who = ''): Home {
  const p = is(JSON.parse(page)), mine = is(p.mine), h = is(mine.home), look = is(h.look), me = is(p.me);
  const crops = rows(mine.crops, 5, MOST.crops), more = is(is(mine.farm).more), farm = field(mine.farm), odd = crops.flatMap((q, i) => (more[key(q)] ? [i] : []));
  const coat = is(is(mine.paint).on), paint = Object.fromEntries(['roof', 'door', 'wall'].filter((k) => name(coat[k])).map((k) => [k, coat[k] as string])); // what it is painted with; what else they own of it is theirs to know
  const hang = frames(is(mine.frames).hang, mine.snaps);
  const sew = is(mine.trim)[String(me.top ?? '')];
  return {
    ...(farm && { farm }), ...(Object.keys(paint).length && { paint }), ...(odd.length && { odd }), ...(hang.length && { hang }), // only where there is something, so that a home without a field reads as it always did
    size: Math.min(2, Math.max(0, Math.trunc(Number(h.size)) || 0)), up: h.up === true,
    look: Object.fromEntries(['wall', 'floor', 'quilt'].map((k) => [k, name(look[k]) ? (look[k] as string) : ''])),
    put: rows(h.put, 5, MOST.put).filter((q) => num(q[4])).map((q) => [q[0] as string, q[1] === 1 ? 1 : 0, cut(q[2]), cut(q[3]), cut(q[4])]),
    yard: rows(mine.yard, 4, MOST.yard).map((q) => [q[0] as string, cut(q[1]), cut(q[2]), cut(q[3])]),
    crops: crops.map((q) => [q[0] as string, cut(q[1]), cut(q[2]), Math.trunc(q[3] as number), q[4] === true]),
    wear: theirs(who || String(me.who ?? ''), { ...wear_(me), ...(typeof sew === 'string' && /^[a-z]{1,16}:(chest|hem)$/.test(sew) && { sew }) }), // and what is sewn on the top they wear
  };
}
