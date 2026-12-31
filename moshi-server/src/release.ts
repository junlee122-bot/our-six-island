// Which games may come in, and what everybody is told without fetching anything: notices, and the hours of things the games already have.
// The number of a release (seq) goes up by one for both kinds of computer together; the name of a build is only for looking things up.
// Before a letter is opened, before a page is read or written, the same question is asked in the same way.
import { KNOWS_HOMES, OLDEST, VERSION } from './words.ts';

export const TABLES = 'CREATE TABLE IF NOT EXISTS release (k TEXT PRIMARY KEY, v TEXT NOT NULL);';
/** From the hour at which an older game no longer comes in, whoever is still here may bring their things home for so long. */
export const GRACE = 30 * 60_000;
export type Rule = { seq: number; min: number; from: number };
/** Every least number that was ever announced and still says something, each with its own hour. A later announcement adds one and takes none away:
 *  what was shut stays shut, and what was promised for an earlier hour still comes then. */
type Floors = { seq: number; floors: { min: number; from: number }[] };
export type Live = { notice: { id: string; text: string; until: number } | null; events: { id: string; kind: string; title: string; place: string; at: number; until: number }[] };
const NOTHING: Live = { notice: null, events: [] };
/** What the games know how to do when the hour comes, and where. Anything else is not taken, however it is asked. */
export const KINDS = ['gather'], PLACES = ['hall', 'plaza', 'pier'];
const LATE = ['/book', '/isle']; // open a while longer, so that nothing that was begun is lost

export class Release {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  private get<T>(k: string, none: T): T { const r = this.sql.exec<{ v: string }>('SELECT v FROM release WHERE k = ?', k).toArray()[0]; return r ? (JSON.parse(r.v) as T) : none; }
  private put(k: string, v: unknown): void { this.sql.exec('INSERT INTO release (k, v) VALUES (?, ?) ON CONFLICT (k) DO UPDATE SET v = excluded.v', k, JSON.stringify(v)); }
  private floors(): Floors {
    const r = this.get<Partial<Floors & Rule>>('rule', {});
    return { seq: r.seq ?? 0, floors: r.floors ?? (r.min ? [{ min: r.min, from: r.from ?? 0 }] : []) }; // the second: as it was written before there were several
  }
  /** As the games are told: the highest that has been announced, and its hour. */
  rule(): Rule { const { seq, floors } = this.floors(), last = floors.at(-1); return { seq, min: last?.min ?? 0, from: last?.from ?? 0 }; }
  live(): Live { return this.get('live', NOTHING); }
  /** null: come in. Otherwise what an older game is told, always the same and always with 426. */
  refuse(req: Request, path: string, few: boolean, now: number): { v: number; seq: number; min: number; why: string } | null {
    const { floors } = this.floors(), r = this.rule(), speaks = Number(req.headers.get('x-moshi') ?? 0), seq = Number(req.headers.get('x-moshi-seq') ?? 0), no = (why: string) => ({ v: VERSION, seq: r.seq, min: r.min, why });
    if (!(speaks >= (few ? KNOWS_HOMES : OLDEST))) return no('words');
    const at = now - (LATE.includes(path) ? GRACE : 0), least = Math.max(0, ...floors.filter((f) => f.from <= at).map((f) => f.min));
    return (Number.isInteger(seq) ? seq : 0) >= least ? null : no('release');
  }
  /** The owner says what is out. It never goes back: whoever takes one back gives out a higher number with the older things in it. "" or why not. */
  set(b: Record<string, unknown>, now: number): string {
    const was = this.rule(), seq = b.seq ?? was.seq, min = b.min ?? was.min, wait = b.wait ?? 30;
    if (![seq, min, wait].every((v) => Number.isSafeInteger(v) && (v as number) >= 0)) return 'whole numbers';
    if ((seq as number) < was.seq || (min as number) < was.min) return 'it never goes back';
    if ((min as number) > (seq as number)) return 'nobody has that one yet';
    if (min !== was.min && (wait as number) < 30 && b.urgent !== true) return 'half an hour at least';
    const { floors } = this.floors(), l = min === was.min ? floors : [...floors, { min: min as number, from: now + (wait as number) * 60_000 }];
    // One that a higher one overtook, even for those who may still bring things home, says nothing any more.
    this.put('rule', { seq: seq as number, floors: l.filter((f, i) => !l.slice(i + 1).some((g) => g.from <= Math.max(f.from, now - GRACE))) } satisfies Floors);
    return '';
  }
  tell(b: Record<string, unknown>): string {
    const o = live(b);
    if (typeof o === 'string') return o;
    this.put('live', o);
    return '';
  }
}
const ID = /^[\w-]{1,40}$/, words = (v: unknown, most: number): v is string => typeof v === 'string' && v.trim().length > 0 && v.length <= most && !/[\p{Cc}\p{Cf}<>[\]]/u.test(v), when = (v: unknown): v is number => Number.isSafeInteger(v) && (v as number) > 1.6e12 && (v as number) < 4e12;
/** Only the fields we know, and only what may be in them; one thing wrong and none of it is taken. */
export function live(b: Record<string, unknown>): Live | string {
  const n = b.notice as Record<string, unknown> | null | undefined, l = b.events ?? [];
  if (n && !(ID.test(String(n.id)) && words(n.text, 80) && when(n.until))) return 'the notice';
  if (!Array.isArray(l) || l.length > 12) return 'the hours';
  const events: Live['events'] = [];
  for (const e of l as Record<string, unknown>[]) {
    if (!e || !ID.test(String(e.id)) || !KINDS.includes(String(e.kind)) || !PLACES.includes(String(e.place)) || !words(e.title, 30) || !when(e.at) || !when(e.until) || e.until <= e.at || e.until - e.at > 6 * 3_600_000 || events.some((q) => q.id === e.id)) return 'the hours';
    events.push({ id: String(e.id), kind: String(e.kind), title: e.title, place: String(e.place), at: e.at, until: e.until });
  }
  return { notice: n ? { id: String(n.id), text: (n.text as string).trim(), until: n.until as number } : null, events };
}
