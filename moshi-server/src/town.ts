// What the residents have between themselves: who asked whom along, who went, and which chapters of theirs have been. One for the whole island.
// Nothing here goes by the clock alone. A line is written only when a game that stands on the island says that the two have met, there and now;
// so while nobody is here nothing happens to anybody, however long that is, and there is nothing to be made up for afterwards (design paper 41).
// Everybody on the island sees the same two and says so at about the same moment: the first word counts, the others hear that it is written.
// Which of the friends said so is not written down: what each of them saw is on their own page.
// Two friends may have games of different days, with a story more in the one than in the other. So before anything begins the first of them says what it is to be,
// and from then on that is what it is for everybody (`called`): a game that does not know it shows nothing in its place, and never something else.
import { dayOf } from './ledger.ts';

export const TABLES = `CREATE TABLE IF NOT EXISTS met (r INTEGER NOT NULL, i INTEGER NOT NULL, a TEXT NOT NULL, b TEXT NOT NULL, k TEXT NOT NULL, v TEXT NOT NULL, PRIMARY KEY (r, i));
  CREATE TABLE IF NOT EXISTS ties (a TEXT NOT NULL, b TEXT NOT NULL, yes INTEGER NOT NULL, no INTEGER NOT NULL, r INTEGER NOT NULL, by TEXT NOT NULL, v TEXT NOT NULL, PRIMARY KEY (a, b));
  CREATE TABLE IF NOT EXISTS acts (id TEXT PRIMARY KEY, r INTEGER NOT NULL);
  CREATE TABLE IF NOT EXISTS called (r INTEGER NOT NULL, i INTEGER NOT NULL, a TEXT NOT NULL, b TEXT NOT NULL, k TEXT NOT NULL, v TEXT NOT NULL, PRIMARY KEY (r, i));`; // the last is good for an hour and in no copy
export const COLUMNS: Record<string, string[]> = { met: ['r', 'i', 'a', 'b', 'k', 'v'], ties: ['a', 'b', 'yes', 'no', 'r', 'by', 'v'], acts: ['id', 'r'] };
export const KEYS: Record<string, string[]> = { met: ['r', 'i'], ties: ['a', 'b'], acts: ['id'] };

export const ROUND = 3_600_000; // a day of the sky: the same as Net.DAYS in the game
export const START = [110, 620, 1130], LONG = 480; // seconds into it: the three things of a day, and how long each may take. The same as in godot/days.gd
const FOLK = /^[a-z][a-z0-9_]{0,23}$/, ACT = /^([A-Z]{2}\d\d)\.([1-9])$/, OUT = /^[a-z]{1,12}:[a-z]{1,12}:(yes|no):[01]$/; // where, where to after that, whether they come along, whether it makes up for a no
const EARLY = 150; // seconds before its time that a thing may be settled
export const roundOf = (now: number): number => Math.floor(now / ROUND);
type Met = { r: number; i: number; a: string; b: string; k: string; v: string };
type Pair = { a: string; b: string; yes: number; no: number; r: number; by: string; v: string };
/** ties: "a:b" (in the order of the alphabet) -> [times they went, times one of them did not, the round it was last, who asked, yes or no], as it was before this round began; now: what this round has seen so far. */
export type State = { r: number; ties: Record<string, [number, number, number, string, string]>; now: [number, string, string, string, string][]; acts: Record<string, number>; /** What this round is to see, as the first of the games said: known before it begins. */ call: [number, string, string, string, string][] };

export class Town {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  private add(o: Map<string, Pair>, m: Met): void {
    const [a, b] = [m.a, m.b].sort(), p = o.get(`${a}:${b}`) ?? { a, b, yes: 0, no: 0, r: 0, by: '', v: '' }, no = m.k === 'ask' && m.v === 'no';
    o.set(`${a}:${b}`, { a, b, yes: p.yes + (no ? 0 : 1), no: p.no + (no ? 1 : 0), r: m.r, by: m.a, v: no ? 'no' : 'yes' });
  }
  /** Nothing is written here: all the games are to hear the same, whenever they ask. */
  state(now: number): State {
    const r = roundOf(now), o = new Map(this.sql.exec<Pair>('SELECT a, b, yes, no, r, by, v FROM ties').toArray().map((p) => [`${p.a}:${p.b}`, p])), l = this.sql.exec<Met>('SELECT r, i, a, b, k, v FROM met ORDER BY r, i').toArray();
    for (const m of l) if (m.r < r) this.add(o, m);
    return { r, ties: Object.fromEntries([...o].map(([k, p]) => [k, [p.yes, p.no, p.r, p.by, p.v]])), now: l.filter((m) => m.r === r).map((m) => [m.i, m.a, m.b, m.k, m.v]), acts: Object.fromEntries(this.sql.exec<{ id: string; r: number }>('SELECT id, r FROM acts ORDER BY r').toArray().map((a) => [a.id, a.r])), call: this.sql.exec<Met>('SELECT r, i, a, b, k, v FROM called WHERE r = ? ORDER BY i', r).toArray().map((m) => [m.i, m.a, m.b, m.k, m.v]) };
  }
  /** Why this chapter may not be the one of this round, or "". */
  private turn(v: string, r: number): string {
    const [, s, n] = ACT.exec(v)!, all = this.sql.exec<{ id: string; r: number }>('SELECT id, r FROM acts').toArray(), day = (n: number) => dayOf(n * ROUND);
    if (all.some((o) => o.id === v)) return 'it has been';
    if (Number(n) > 1 && !all.some((o) => o.id === `${s}.${Number(n) - 1}`)) return 'not before the one before';
    return all.some((o) => day(o.r) >= day(r)) ? 'one a day' : '';
  }
  /** What is to be at this hour. Whoever says it first has said it for everybody: the second hears what it is, whether it is the same or not. */
  private call(m: Met, now: number, was: Met | undefined): string {
    if (was) return '';
    const t = (now - m.r * ROUND) / 1000 - START[m.i];
    if (m.r !== roundOf(now) || t < -EARLY || t > LONG) return 'not the hour';
    if (!(m.k === 'act' && ACT.test(String(m.v))) && !(m.k === 'ask' && OUT.test(String(m.v)))) return 'nothing we know';
    const why = m.k === 'act' ? this.turn(m.v, m.r) : '';
    if (why) return why;
    this.sql.exec('DELETE FROM called WHERE r < ?', m.r);
    this.sql.exec('INSERT INTO called (r, i, a, b, k, v) VALUES (?, ?, ?, ?, ?, ?)', m.r, m.i, m.a, m.b, m.k, m.v);
    return '';
  }
  /** `a` went up to `b`. "" when it stands written, whoever says so how often; or why not. */
  do(q: Record<string, unknown>, now: number): string {
    const { r, i, a, b, k, v } = q as Met, cur = roundOf(now);
    if (!Number.isInteger(r) || !Number.isInteger(i) || i < 0 || i >= START.length || ![a, b].every((w) => typeof w === 'string' && FOLK.test(w)) || a === b) return 'who?';
    const same = (m: Met) => m.a === a && m.b === b && m.k === k && (m.v === v || (k === 'ask' && OUT.exec(m.v)?.[1] === v)), one = (t: string) => this.sql.exec<Met>(`SELECT r, i, a, b, k, v FROM ${t} WHERE r = ? AND i = ?`, r, i).toArray()[0];
    if (q.call) return this.call({ r, i, a, b, k, v }, now, one('met') ?? one('called'));
    const was = one('met'), plan = one('called');
    if (was) return same(was) ? '' : 'something else is written'; // the first word stays; the answer says which
    const t = (now - r * ROUND) / 1000 - START[i];
    if (r !== cur || t < 45 || t > LONG + 30) return 'not the hour';
    if (plan && !same(plan)) return 'something else was called';
    const act = k === 'act' && typeof v === 'string' ? ACT.exec(v) : null;
    if (!(k === 'pair' && v === 'yes') && !(k === 'ask' && (v === 'yes' || v === 'no')) && !act) return 'nothing we know';
    if (act) {
      const why = this.turn(v, r);
      if (why) return why === 'it has been' ? '' : why;
      this.sql.exec('INSERT INTO acts (id, r) VALUES (?, ?)', v, r);
    }
    // what is over is laid together, so that the book does not grow with every hour
    const old = this.sql.exec<Met>('SELECT r, i, a, b, k, v FROM met WHERE r < ? ORDER BY r, i', cur).toArray(), o = new Map<string, Pair>();
    for (const m of old) {
      const [x, y] = [m.a, m.b].sort(), p = o.get(`${x}:${y}`) ?? this.sql.exec<Pair>('SELECT a, b, yes, no, r, by, v FROM ties WHERE a = ? AND b = ?', x, y).toArray()[0];
      if (p) o.set(`${x}:${y}`, p);
      this.add(o, m);
    }
    for (const p of o.values()) this.sql.exec('INSERT INTO ties (a, b, yes, no, r, by, v) VALUES (?, ?, ?, ?, ?, ?, ?) ON CONFLICT (a, b) DO UPDATE SET yes = excluded.yes, no = excluded.no, r = excluded.r, by = excluded.by, v = excluded.v', p.a, p.b, p.yes, p.no, p.r, p.by, p.v);
    if (old.length) this.sql.exec('DELETE FROM met WHERE r < ?', cur);
    this.sql.exec('INSERT INTO met (r, i, a, b, k, v) VALUES (?, ?, ?, ?, ?, ?)', r, i, a, b, k, v);
    return '';
  }
}
/** What is wrong with it in a copy, or "". A copy from before there was one has none of it, and that is well. */
export function wrong(o: Record<string, unknown>): string {
  const rows = (t: string) => (o[t] ?? []) as Record<string, unknown>[], whole = (v: unknown) => Number.isInteger(v) && Number(v) >= 0, folk = (v: unknown) => FOLK.test(String(v));
  if (rows('met').some((m) => !whole(m.r) || !whole(m.i) || Number(m.i) >= START.length || !folk(m.a) || !folk(m.b) || m.a === m.b || !(m.k === 'act' ? ACT.test(String(m.v)) : m.k === 'pair' ? m.v === 'yes' : m.k === 'ask' && ['yes', 'no'].includes(String(m.v))))) return 'a meeting that does not fit';
  if (rows('ties').some((p) => !folk(p.a) || !folk(p.b) || String(p.a) >= String(p.b) || ![p.yes, p.no, p.r].every(whole) || ![p.a, p.b].includes(p.by) || !['yes', 'no'].includes(String(p.v)))) return 'two who do not fit';
  const ids = new Set(rows('acts').map((a) => a.id));
  if (rows('acts').some((a) => { const m = ACT.exec(String(a.id)); return !m || !whole(a.r) || (Number(m[2]) > 1 && !ids.has(`${m[1]}.${Number(m[2]) - 1}`)); })) return 'a chapter without the one before';
  // As `do` writes them: one a day, each after the one before, and what is still in the round's own lines stands among the chapters at that very round.
  // A chapter with no line of its own is well: the lines of earlier rounds have been laid together.
  const at = new Map(rows('acts').map((a) => [String(a.id), Number(a.r)])), days = [...at.values()].map((r) => dayOf(r * ROUND)), told = rows('met').filter((m) => m.k === 'act');
  if ([...at].some(([id, r]) => (at.get(id.slice(0, -1) + (Number(id.slice(-1)) - 1)) ?? -1) >= r)) return 'a chapter before the one before';
  if (new Set(days).size !== days.length) return 'two chapters on one day';
  if (told.some((m) => at.get(String(m.v)) !== m.r) || new Set(told.map((m) => m.v)).size !== told.length) return 'a meeting without its chapter';
  return '';
}
