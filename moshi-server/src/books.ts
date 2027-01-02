// What each friend has, one page each. The game writes its own page and says
// which one it had read before; a page nobody has read is never written over.
// Pages that were written over are kept: by the hour for two days, by the day for a month.
import { COLUMNS, KEYS, TABLES as HOMES, wrong } from './ledger.ts';
import { COLUMNS as DEEDS, KEYS as DEED, TABLES as DID, wrong as odd } from './shared.ts';
import { COLUMNS as LIVES, KEYS as LIFE, TABLES as LIVED, wrong as unlived } from './life.ts';
import { COLUMNS as TOWNS, KEYS as TOWN, TABLES as MET, wrong as amiss } from './town.ts';
import { COLUMNS as STANDS, KEYS as STAND, TABLES as GLASS, wrong as askew } from './museum.ts';
import { COLUMNS as GOODS, KEYS as GOOD, TABLES as SENT, shut, wrong as lost } from './parcel.ts';
import { COLUMNS as SHOTS, KEYS as SHOT, TABLES as FILM, sealed, wrong as blurred } from './photos.ts';
import { COLUMNS as POSTS, KEYS as POST, TABLES as MAIL, wrong as torn } from './post.ts';
import { isFriend, type Who } from './words.ts';

export const LONGEST = 256 * 1024; // a page, in letters; a full one today is about 20 thousand
const HOUR = 3_600_000, DAY = 24 * HOUR, SEOUL = 9 * HOUR;
type Row = { rev: number; at: number; id: string; page: string };
export type Page = { who: Who; v: number; mine: { beom: number } };

export const TABLES = `CREATE TABLE IF NOT EXISTS books (who TEXT PRIMARY KEY, rev INTEGER NOT NULL, at INTEGER NOT NULL, id TEXT NOT NULL, page TEXT NOT NULL);
  CREATE TABLE IF NOT EXISTS olds (who TEXT NOT NULL, rev INTEGER NOT NULL, at INTEGER NOT NULL, page TEXT NOT NULL, PRIMARY KEY (who, rev));
  CREATE TABLE IF NOT EXISTS writes (id TEXT PRIMARY KEY, who TEXT NOT NULL, rev INTEGER NOT NULL);
  ${HOMES}
  ${DID}
  ${MET}
  ${LIVED}
  ${MAIL}
  ${GLASS}
  ${SENT}
  ${FILM}`;

/** Only the shape: the game knows its own things best. But it must be this friend's own page. */
export function sound(v: unknown, who: Who): v is Page {
  const p = v as Page | null;
  return !!p && typeof p === 'object' && p.who === who && Number.isInteger(p.v) && !!p.mine && typeof p.mine === 'object' && Number.isFinite(p.mine.beom) && p.mine.beom >= 0 && p.mine.beom < 1e12;
}
export class Books {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  read(who: Who): Row | undefined { return this.sql.exec<Row>('SELECT rev, at, id, page FROM books WHERE who = ?', who).toArray()[0]; }
  when(who: Who): { rev: number; at: number } { return this.sql.exec<{ rev: number; at: number }>('SELECT rev, at FROM books WHERE who = ?', who).toArray()[0] ?? { rev: 0, at: 0 }; }
  /** `base` is the page they had read; `id` names this one writing, so that asking twice writes once.
   *  `over`: they chose this page over the one here, so that one is laid aside whatever the hour. */
  write(who: Who, base: number, id: string, page: string, over = false, now = Date.now()): { ok: boolean; rev: number; at: number } {
    const was = this.read(who);
    if (was?.id === id) return { ok: true, rev: was.rev, at: was.at };
    if ((was?.rev ?? 0) !== base) return { ok: false, rev: was?.rev ?? 0, at: was?.at ?? 0 };
    if (was) this.keep(who, was, over || page.length < was.page.length * 0.6, now);
    this.sql.exec('INSERT INTO books (who, rev, at, id, page) VALUES (?, ?, ?, ?, ?) ON CONFLICT (who) DO UPDATE SET rev = excluded.rev, at = excluded.at, id = excluded.id, page = excluded.page', who, base + 1, now, id, page);
    this.sql.exec('INSERT OR REPLACE INTO writes (id, who, rev) VALUES (?, ?, ?)', id, who, base + 1);
    this.sql.exec('DELETE FROM writes WHERE who = ? AND rev < ?', who, base - 200);
    return { ok: true, rev: base + 1, at: now };
  }
  /** Lays the page aside if the last one laid aside is an hour old, or if much of it is about to go. */
  keep(who: Who, was: Row, much: boolean, now: number): void {
    const last = this.sql.exec<{ at: number | null }>('SELECT MAX(at) AS at FROM olds WHERE who = ?', who).one().at ?? 0;
    if (!much && was.at - last < HOUR) return;
    this.sql.exec('INSERT OR REPLACE INTO olds (who, rev, at, page) VALUES (?, ?, ?, ?)', who, was.rev, was.at, was.page);
    this.sql.exec('DELETE FROM olds WHERE who = ? AND at < ?', who, now - 31 * DAY);
    this.sql.exec(`DELETE FROM olds WHERE who = ? AND at < ? AND rev NOT IN (SELECT MAX(rev) FROM olds WHERE who = ? GROUP BY (at + ${SEOUL}) / ${DAY})`, who, now - 2 * DAY, who);
  }
  /** Did this one writing ever arrive? A game that was switched off before it heard so asks when it comes back. */
  had(who: Who, id: string): boolean { return this.sql.exec('SELECT rev FROM writes WHERE id = ? AND who = ?', id, who).toArray().length > 0; }
  olds(who: Who): { rev: number; at: number; size: number; beom: number }[] {
    return this.sql.exec<{ rev: number; at: number; page: string }>('SELECT rev, at, page FROM olds WHERE who = ? ORDER BY rev DESC', who).toArray().map((r) => ({ rev: r.rev, at: r.at, size: r.page.length, beom: (JSON.parse(r.page) as Page).mine.beom }));
  }
  /** An older page becomes the newest. What was there is laid aside, so that this can be undone too. */
  turn(who: Who, rev: number, now = Date.now(), as = (page: string, _at: number): string => page): number | null {
    const old = this.sql.exec<{ at: number; page: string }>('SELECT at, page FROM olds WHERE who = ? AND rev = ?', who, rev).toArray()[0], was = this.read(who);
    if (!old || !was) return null;
    this.sql.exec('INSERT OR REPLACE INTO olds (who, rev, at, page) VALUES (?, ?, ?, ?)', who, was.rev, was.at, was.page);
    this.sql.exec('UPDATE books SET rev = ?, at = ?, id = ?, page = ? WHERE who = ?', was.rev + 1, now, `turned back to ${rev}`, as(old.page, old.at), who);
    return was.rev + 1;
  }
}

/** Everything the island knows, as one text; and back again, all or nothing. */
const KEEP: Record<string, string[]> = { invites: ['code', 'who', 'until'], keys: ['key', 'who', 'made', 'seen'], books: ['who', 'rev', 'at', 'id', 'page'], olds: ['who', 'rev', 'at', 'page'], days: ['day', 'k', 'n'], writes: ['id', 'who', 'rev'], ...COLUMNS, ...DEEDS, ...POSTS, ...TOWNS, ...LIVES, ...STANDS, ...GOODS, ...SHOTS };
const NEW: Record<string, string[]> = { ...COLUMNS, ...DEEDS, ...POSTS, ...TOWNS, ...LIVES, ...STANDS, ...GOODS, ...SHOTS }; // what an island may well have nothing of
// Which of them are numbers is read from the tables themselves: `yes` is a count in one of them and words in another.
const NUMBERS: Record<string, string[]> = { invites: ['until'], keys: ['made', 'seen'], days: ['n'], ...Object.fromEntries([...TABLES.matchAll(/TABLE IF NOT EXISTS (\w+) \((.*)\);/g)].map((m) => [m[1], [...m[2].matchAll(/(\w+) INTEGER/g)].map((c) => c[1])])) };
const ONCE: Record<string, string[]> = { invites: ['code'], keys: ['key'], books: ['who'], olds: ['who', 'rev'], days: ['day', 'k'], writes: ['id'], ...KEYS, ...DEED, ...POST, ...TOWN, ...LIFE, ...STAND, ...GOOD, ...SHOT }; // as the tables have it: what is no number there, and what may not be there twice
/** Who is just now being shown a letter lasts as long as they stand there: it is in no copy, and an old copy that has it brings back the letter and not that. */
export const still = <R extends Record<string, unknown>>(t: string, r: R): R => (t === 'letters' ? { ...r, watch: '', aloud: 0 } : sealed(t, shut(t, r)));
export function dump(sql: SqlStorage, now = Date.now()): string {
  // An island without a book of homes says nothing of one: its copies are what they always were, and an older server can read them.
  return JSON.stringify({ moshi: 1, at: now, ...Object.fromEntries(Object.entries(KEEP).map(([t, c]) => [t, sql.exec(`SELECT ${c.join(', ')} FROM ${t}`).toArray().map((r) => still(t, r))] as const).filter(([t, l]) => l.length || !NEW[t])) });
}
/** Whether nobody has ever come here or been asked to. */
export const bare = (sql: SqlStorage): boolean => ['books', 'olds', 'keys', 'invites'].every((t) => !sql.exec<{ n: number }>(`SELECT COUNT(*) AS n FROM ${t}`).one().n);
/** Why it cannot be put back, or "". Nothing is touched before the whole of it has been looked through. */
export function whole(d: unknown): string {
  const o = d as Record<string, unknown> | null;
  if (!o || typeof o !== 'object' || o.moshi !== 1) return 'not a copy of the island';
  const more = Object.keys(o).find((t) => Array.isArray(o[t]) && !KEEP[t]);
  if (more) return `a newer island's copy: ${more.slice(0, 20)}`; // to put it back here would lose that without a word
  for (const [t, cols] of Object.entries(KEEP)) {
    const rows = o[t] === undefined && NEW[t] ? [] : o[t], seen = new Set<string>();
    if (!Array.isArray(rows)) return `no ${t}`;
    for (const r of rows as Record<string, unknown>[]) {
      if (!r || cols.some((c) => (NUMBERS[t].includes(c) ? !Number.isSafeInteger(r[c]) : typeof r[c] !== 'string'))) return `a broken line in ${t}`;
      const own = JSON.stringify(ONCE[t].map((c) => r[c]));
      if (seen.has(own)) return `the same line twice in ${t}`;
      seen.add(own);
      if ('who' in r && !isFriend(r.who)) return `a stranger in ${t}`;
      if (t === 'books' || t === 'olds') try { if (!sound(JSON.parse(String(r.page)), r.who as Who)) return `a broken page in ${t}`; } catch { return `a broken page in ${t}`; }
    }
  }
  return wrong(o) || odd(o) || torn(o) || amiss(o) || unlived(o) || askew(o) || lost(o) || blurred(o);
}
export function putBack(sql: SqlStorage, d: Record<string, Record<string, SqlStorageValue>[]>): void {
  for (const [t, cols] of Object.entries(KEEP)) {
    sql.exec(`DELETE FROM ${t}`);
    for (const r of d[t] ?? []) sql.exec(`INSERT INTO ${t} (${cols.join(', ')}) VALUES (${cols.map(() => '?').join(', ')})`, ...cols.map((c) => still(t, r)[c]));
  }
}
