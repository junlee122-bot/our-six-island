// What was done together: who put what into the pot, who was there when it was shared out, who signed whose book.
// The server's own clock says whether it was the hour for it, and the first word counts: asking twice is asking once.
// A game that never heard "it is written" shows nothing as done; it asks again with the same words and gets the same answer.
import { dayOf } from './ledger.ts';
import { FRIENDS, isFriend, type Who } from './words.ts';
import { fits as eaten, meal, parse, type Did, type Meal } from './meal.ts';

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
  // Ninety seconds over the bay, three times a day. Each sends up one shape, in the order they came; then a colour for the ripples; and who was looking when all of it opened.
  lights: { from: [8, 10], to: [8, 16], hours: [clock(12, 50), clock(20, 50), clock(21, 50)], doing: {
    send: (v, t) => (t >= -600 * SEC && t < 20 * SEC ? one('coral', 'ring', 'star')(v) || cloth(v) : ''),
    wave: (v, t) => (t >= 20 * SEC && t < 64 * SEC ? one('coral', 'teal', 'honey', 'violet')(v) : ''),
    see: (_, t) => (t >= 66 * SEC && t < 90 * SEC ? 'yes' : ''),
  } },
};
/** Petals on one half of a handkerchief, three to eight: which, across, up, turned how. Numbers and places, never words. */
export const cloth = (v: string): string => (/^(?:[0-3][0-9a-z]{2}[0-7]){3,8}$/.test(v) ? v : '');
/** The line between the cherry trees on which the handkerchiefs hang for a week. */
export const WING: { from: [number, number]; to: [number, number] } = { from: [4, 8], to: [4, 14] };
/** Behind the shops in October: pictures of a carrot or a pumpkin on a line, each with a name that grows by a word from everybody who comes by. */
export const NAME: { from: [number, number]; to: [number, number] } = { from: [10, 8], to: [10, 14] };
const WORDS = 24, INKS = ['coral', 'teal', 'honey', 'violet']; // the words themselves are the games' (godot/harvest.gd): here they are numbers
const word = (v: string): string => (/^\d\d$/.test(v) && Number(v) < WORDS ? v : '');
/** One's own picture: which of the two, the first word of its name, whether there is room for more (o) or not (x), and what stands in its corner: nothing, a colour of August, a butterfly of April. */
export const picture = (v: string): string => { const m = /^[cp](\d\d)[ox]([0-9a-z]*)$/.exec(v); return m && word(m[1]) && (!m[2] || INKS.includes(m[2]) || cloth(m[2])) ? v : ''; };
/** By the post office in December: a string over the gap, and on it a folded star, mitten or boat from everybody who likes; no name on any of them. The letters themselves are nobody's business (post.ts). */
export const FOLD: { from: [number, number]; to: [number, number]; day: (y: number) => [number, number] } = { from: [12, 19], to: [12, 25], day: (y) => [day(y, FOLD.from), day(y, FOLD.to)] };
/** Wrapping paper: a star, a mitten or a boat; which corner opens last; and one's mark: nothing, a colour of August, a butterfly of April, a stamp of October, one of six snowflakes. */
export const paper = (v: string): string => { const m = /^[sgb][0-3]([0-9a-z]*)$/.exec(v); return m && (!m[1] || INKS.includes(m[1]) || cloth(m[1]) || /^(?:[cp]|f[0-5])$/.test(m[1])) ? v : ''; };
/** What may be thought better of while there is time: another shape, another cloth, another word. The place in the row stays. */
const AGAIN = ['hang', 'send', 'word'];
/** Month and day of those who told us; of the other three nobody knows. The same as godot/year.gd. */
export const BORN: Partial<Record<Who, [number, number]>> = { seungjun: [1, 22], hohyeon: [7, 10], dowon: [8, 2], minseo: [8, 2], gangjae: [10, 6], minjae: [11, 12] };
export const LATE = 7; // days in which a birthday's book may still be signed
const LINES = 6; // a book is signed with one of so many lines, which the games know; nobody's own words come here

const date = (d: number): [number, number, number] => { const o = new Date(d * DAY); return [o.getUTCFullYear(), o.getUTCMonth() + 1, o.getUTCDate()]; };
const day = (y: number, [m, d]: [number, number]): number => Date.UTC(y, m - 1, d) / DAY;
export type Round = { id: string; day: number; at: number; did: Record<string, Partial<Record<Who, string>>> };
export type State = { plan: Record<string, [number, number]>; rounds: Record<string, Round[]>; was: Record<string, Round>; books: Record<string, Partial<Record<Who, string>>>; meals: Meal[] };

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
  /** This spring's line, on the days it hangs; and when it hangs, or hangs next. */
  static wing(d: number): string { const y = date(d)[0]; return d >= day(y, WING.from) && d <= day(y, WING.to) ? `wing-${y}` : ''; }
  static spring(d: number): [number, number] { const y = date(d)[0] + (d > day(date(d)[0], WING.to) ? 1 : 0); return [day(y, WING.from), day(y, WING.to)]; }
  static harvest(d: number): [number, number] { const y = date(d)[0] + (d > day(date(d)[0], NAME.to) ? 1 : 0); return [day(y, NAME.from), day(y, NAME.to)]; }
  static winter(d: number): [number, number] { const y = date(d)[0]; return FOLD.day(y + (d > FOLD.day(y)[1] ? 1 : 0)); }
  /** Whose picture of this year it is, on the days they hang; or "". */
  static whose(id: string, d: number): Who | '' { const w = id.split('-')[2]; return isFriend(w) && d >= Shared.harvest(d)[0] && id === `name-${date(d)[0]}-${w}` ? w : ''; }
  /** Its own first, then the words in the order they came. */
  private named(id: string): Partial<Record<Who, string>> { const o = this.did(id); return { ...o.hang, ...o.word }; }
  /** Whose books lie open: from the morning of the day until a week later. */
  static open(d: number): [string, Who][] {
    const y = date(d)[0], l: [string, Who][] = [];
    for (const [w, b] of Object.entries(BORN) as [Who, [number, number]][]) for (const q of [y - 1, y]) if (d >= day(q, b) && d <= day(q, b) + LATE) l.push([`born-${q}-${w}`, w]);
    return l;
  }
  /** Every pot of today that has something in it or has been emptied, and those of yesterday, in the order they were begun. */
  meals(d: number): Meal[] {
    const l = new Map<string, Meal>();
    for (const day of [d - 1, d]) for (const r of this.sql.exec<{ id: string; who: Who; k: string; v: string }>('SELECT id, who, k, v FROM deeds WHERE id >= ? AND id < ? ORDER BY at, rowid', `meal-${day}-`, `meal-${day}.`).toArray()) {
      const p = parse(r.id); if (!p) continue;
      if (!l.has(r.id)) l.set(r.id, { id: r.id, day, dish: p.dish, did: {} });
      (l.get(r.id)!.did[r.k] ??= {})[r.who] = r.v;
    }
    return [...l.values()];
  }
  state(now: number): State {
    const d = dayOf(now), s: State = { plan: {}, rounds: {}, was: {}, books: {}, meals: this.meals(d) };
    for (const kind of Object.keys(PLANS)) {
      const [a, b] = s.plan[kind] = Shared.when(kind, d);
      if (d >= a && d <= b) s.rounds[kind] = PLANS[kind].hours.map((_, i) => this.round(kind, d, i));
      if (d - 1 >= Shared.when(kind, d - 1)[0]) { const r = this.round(kind, d - 1, PLANS[kind].hours.length - 1); if (Object.keys(r.did).length) s.was[kind] = r; }
    }
    s.plan.wing = Shared.spring(d); const line = Shared.wing(d); if (line) s.books[line] = this.did(line).hang ?? {};
    s.plan.name = Shared.harvest(d); if (d >= s.plan.name[0]) for (const w of FRIENDS) { const id = `name-${date(d)[0]}-${w}`, o = this.named(id); if (o[w]) s.books[id] = o; }
    s.plan.fold = Shared.winter(d); if (d >= s.plan.fold[0]) s.books[`fold-${date(d)[0]}`] = this.did(`fold-${date(d)[0]}`).hang ?? {};
    for (const [id] of Shared.open(d)) s.books[id] = this.did(id).sign ?? {};
    return s;
  }
  /** One friend did one thing. "" when it stands written, whoever asks how often; or why not. */
  do(who: Who, id: string, k: string, v: string, now: number): string {
    if (id.startsWith('meal-')) {
      const o = meal(who, id, k, v, dayOf(now), (i): Did => this.did(i)); if ('why' in o) return o.why;
      if (o.w) this.sql.exec('INSERT INTO deeds (id, who, k, v, at) VALUES (?, ?, ?, ?, ?) ON CONFLICT (id, who, k) DO UPDATE SET v = excluded.v', id, who, k, o.w, now);
      return '';
    }
    const was = this.sql.exec<{ v: string }>('SELECT v FROM deeds WHERE id = ? AND who = ? AND k = ?', id, who, k).toArray()[0];
    if (was && (!AGAIN.includes(k) || was.v === v)) return ''; // it is written already, and stays as it is
    const d = dayOf(now), book = Shared.open(d).find((b) => b[0] === id), whose = Shared.whose(id, d);
    let w = '';
    if (book) {
      if (k !== 'sign' || !/^\d$/.test(v) || Number(v) >= LINES) return 'not a line we know';
      if (book[1] === who) return 'your own book';
      w = v;
    } else if (whose) {
      const o = this.named(id), own = o[whose];
      if (whose === who) {
        if (k !== 'hang' || !picture(v)) return 'nothing we know';
        if (own && Object.keys(o).length > 1 && v.slice(0, 3) !== own.slice(0, 3)) return 'others have joined'; // what they added their words to stays; the room and the corner are still one's own
      } else {
        if (k !== 'word' || !word(v)) return 'nothing we know';
        if (own?.[3] !== 'o') return 'no room';
      }
      w = v;
    } else if (id === `fold-${date(d)[0]}` && d >= Shared.winter(d)[0]) {
      if (k !== 'hang' || !paper(v)) return 'nothing we know';
      w = v;
    } else if (id && id === Shared.wing(d)) {
      if (k !== 'hang' || !cloth(v)) return 'nothing we know';
      w = v;
    } else {
      const [kind, on, i] = id.split('-'), p = Object.hasOwn(PLANS, kind) ? PLANS[kind] : undefined;
      if (!p || Number(on) !== d || !Object.hasOwn(p.hours, i ?? '') || id !== `${kind}-${d}-${Number(i)}` || d < Shared.when(kind, d)[0]) return 'not today';
      if (!Object.hasOwn(p.doing, k)) return 'nothing we know';
      w = p.doing[k](v, now - (d * DAY - FIVE + p.hours[Number(i)]));
      if (!w) return 'not the hour';
    }
    this.sql.exec('INSERT INTO deeds (id, who, k, v, at) VALUES (?, ?, ?, ?, ?) ON CONFLICT (id, who, k) DO UPDATE SET v = excluded.v', id, who, k, w, now);
    return '';
  }
}
/** What is wrong with it in a copy, or "". */
export function wrong(o: Record<string, unknown>): string {
  for (const r of (o.deeds ?? []) as Record<string, unknown>[]) {
    const id = String(r.id), k = String(r.k), kind = id.split('-')[0];
    if (kind === 'meal') { if (!eaten(id, r.who, k, String(r.v))) return 'a deed that does not fit'; continue; }
    const v = String(r.v), fits = /^name-\d{4}-[a-z]+$/.test(id) ? isFriend(id.split('-')[2]) && (id.split('-')[2] === r.who ? k === 'hang' && !!picture(v) : k === 'word' && !!word(v)) : /^fold-\d{4}$/.test(id) ? k === 'hang' && !!paper(v) : /^wing-\d{4}$/.test(id) ? k === 'hang' && !!cloth(v) : /^born-\d{4}-[a-z]+$/.test(id) ? k === 'sign' && isFriend(id.split('-')[2]) && id.split('-')[2] !== r.who && /^\d$/.test(v) : /^[a-z]+-\d{5}-\d$/.test(id) && Object.hasOwn(PLANS, kind) && Object.hasOwn(PLANS[kind].doing, k);
    if (!fits || !(FRIENDS as readonly unknown[]).includes(r.who) || !(/^[a-z0-9]{1,12}$/.test(v) || (k === 'hang' || k === 'send') && (cloth(v) || picture(v) || paper(v)))) return 'a deed that does not fit';
  }
  return '';
}
