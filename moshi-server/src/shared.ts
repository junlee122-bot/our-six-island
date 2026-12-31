// What was done together: who put what into the pot, who was there when it was shared out, who signed whose book.
// The server's own clock says whether it was the hour for it, and the first word counts: asking twice is asking once.
// A game that never heard "it is written" shows nothing as done; it asks again with the same words and gets the same answer.
import { dayOf } from './ledger.ts';
import { FRIENDS, isFriend, type Who } from './words.ts';

export const TABLES = 'CREATE TABLE IF NOT EXISTS deeds (id TEXT NOT NULL, who TEXT NOT NULL, k TEXT NOT NULL, v TEXT NOT NULL, at INTEGER NOT NULL, PRIMARY KEY (id, who, k));';
export const COLUMNS: Record<string, string[]> = { deeds: ['id', 'who', 'k', 'v', 'at'] };
export const KEYS: Record<string, string[]> = { deeds: ['id', 'who', 'k'] };

const DAY = 86_400_000, SEC = 1000, FIVE = 4 * 3_600_000; // the island's day begins at five in Seoul, which is so long before midnight in Greenwich
const clock = (h: number, m: number): number => ((h - 5) * 60 + m) * 60 * SEC;
/** `t`: from the hour it is all about, before or after. What is to be written, or "" when it is not the time for it or not a word we know. */
type Rule = (v: string, t: number) => string;
type Plan = { from: [number, number]; to: [number, number]; hours: number[]; doing: Record<string, Rule> };
const one = (...l: string[]) => (v: string): string => (l.includes(v) ? v : '');

/** Month and day, first and last. Each evening is an evening of its own. */
export const PLANS: Record<string, Plan> = {
  soup: { from: [1, 14], to: [1, 17], hours: [clock(20, 50)], doing: {
    add: (v, t) => (t < 60 * SEC ? one('carrot', 'radish')(v) : ''),
    stir: (_, t) => (t >= 20 * SEC && t < 62 * SEC ? 'yes' : ''),
    eat: (_, t) => (t < 60 * SEC ? '' : t < 150 * SEC ? 'warm' : 'kept'), // together round the fire, or the bowl that was kept for whoever comes later
  } },
};
/** Month and day of those who told us; of the other three nobody knows. The same as godot/year.gd. */
export const BORN: Partial<Record<Who, [number, number]>> = { seungjun: [1, 22], hohyeon: [7, 10], dowon: [8, 2], minseo: [8, 2], gangjae: [10, 6], minjae: [11, 12] };
export const LATE = 7; // days in which a birthday's book may still be signed
const LINES = 6; // a book is signed with one of so many lines, which the games know; nobody's own words come here

const date = (d: number): [number, number, number] => { const o = new Date(d * DAY); return [o.getUTCFullYear(), o.getUTCMonth() + 1, o.getUTCDate()]; };
const day = (y: number, [m, d]: [number, number]): number => Date.UTC(y, m - 1, d) / DAY;
export type Round = { id: string; day: number; at: number; did: Record<string, Partial<Record<Who, string>>> };
export type State = { plan: Record<string, [number, number]>; rounds: Record<string, Round[]>; was: Record<string, Round>; books: Record<string, Partial<Record<Who, string>>> };

export class Shared {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  private did(id: string): Round['did'] {
    const o: Round['did'] = {};
    for (const r of this.sql.exec<{ who: Who; k: string; v: string }>('SELECT who, k, v FROM deeds WHERE id = ? ORDER BY at, rowid', id).toArray()) (o[r.k] ??= {})[r.who] = r.v;
    return o;
  }
  private round(kind: string, d: number, i: number): Round {
    const id = `${kind}-${d}-${i}`;
    return { id, day: d, at: d * DAY - FIVE + PLANS[kind].hours[i], did: this.did(id) };
  }
  /** The days of it that are on, or come next. */
  static when(kind: string, d: number): [number, number] {
    const p = PLANS[kind], y = date(d)[0], to = day(y, p.to);
    return d <= to ? [day(y, p.from), to] : [day(y + 1, p.from), day(y + 1, p.to)];
  }
  /** Whose books lie open: from the morning of the day until a week later. */
  static open(d: number): [string, Who][] {
    const y = date(d)[0], l: [string, Who][] = [];
    for (const [w, b] of Object.entries(BORN) as [Who, [number, number]][]) for (const q of [y - 1, y]) if (d >= day(q, b) && d <= day(q, b) + LATE) l.push([`born-${q}-${w}`, w]);
    return l;
  }
  state(now: number): State {
    const d = dayOf(now), s: State = { plan: {}, rounds: {}, was: {}, books: {} };
    for (const kind of Object.keys(PLANS)) {
      const [a, b] = s.plan[kind] = Shared.when(kind, d);
      if (d >= a && d <= b) s.rounds[kind] = PLANS[kind].hours.map((_, i) => this.round(kind, d, i));
      if (d - 1 >= Shared.when(kind, d - 1)[0]) { const r = this.round(kind, d - 1, PLANS[kind].hours.length - 1); if (Object.keys(r.did).length) s.was[kind] = r; }
    }
    for (const [id] of Shared.open(d)) s.books[id] = this.did(id).sign ?? {};
    return s;
  }
  /** One friend did one thing. "" when it stands written, whoever asks how often; or why not. */
  do(who: Who, id: string, k: string, v: string, now: number): string {
    if (this.sql.exec('SELECT v FROM deeds WHERE id = ? AND who = ? AND k = ?', id, who, k).toArray().length) return ''; // it is written already, and stays as it is
    const d = dayOf(now), book = Shared.open(d).find((b) => b[0] === id);
    let w = '';
    if (book) {
      if (k !== 'sign' || !/^\d$/.test(v) || Number(v) >= LINES) return 'not a line we know';
      if (book[1] === who) return 'your own book';
      w = v;
    } else {
      const [kind, on, i] = id.split('-'), p = Object.hasOwn(PLANS, kind) ? PLANS[kind] : undefined;
      if (!p || Number(on) !== d || !Object.hasOwn(p.hours, i ?? '') || id !== `${kind}-${d}-${Number(i)}` || d < Shared.when(kind, d)[0]) return 'not today';
      if (!Object.hasOwn(p.doing, k)) return 'nothing we know';
      w = p.doing[k](v, now - (d * DAY - FIVE + p.hours[Number(i)]));
      if (!w) return 'not the hour';
    }
    this.sql.exec('INSERT INTO deeds (id, who, k, v, at) VALUES (?, ?, ?, ?, ?)', id, who, k, w, now);
    return '';
  }
}
/** What is wrong with it in a copy, or "". */
export function wrong(o: Record<string, unknown>): string {
  for (const r of (o.deeds ?? []) as Record<string, unknown>[]) {
    const id = String(r.id), k = String(r.k), kind = id.split('-')[0];
    const fits = /^born-\d{4}-[a-z]+$/.test(id) ? k === 'sign' && isFriend(id.split('-')[2]) && id.split('-')[2] !== r.who && /^\d$/.test(String(r.v)) : /^[a-z]+-\d{5}-\d$/.test(id) && Object.hasOwn(PLANS, kind) && Object.hasOwn(PLANS[kind].doing, k);
    if (!fits || !(FRIENDS as readonly unknown[]).includes(r.who) || !/^[a-z0-9]{1,12}$/.test(String(r.v))) return 'a deed that does not fit';
  }
  return '';
}
