// The island's own book: who lives in which house. One for everybody, and only the server writes it.
// An island that is already lived on has none of this: there everyone lives, as before. It is opened once, on an island
// where nobody has ever been, and only when it is asked for (ISLE=few). From then on the book itself says which way the island goes, not the setting.
// Whatever a friend's page says about where somebody lives is never read. A page is only asked how well the two know each other.
import { isFriend, type Who } from './words.ts';

export const TABLES = `CREATE TABLE IF NOT EXISTS isle (k TEXT PRIMARY KEY, v TEXT NOT NULL);
  CREATE TABLE IF NOT EXISTS homes (folk TEXT PRIMARY KEY, nest TEXT NOT NULL, day INTEGER NOT NULL);
  CREATE TABLE IF NOT EXISTS moves (id TEXT PRIMARY KEY, folk TEXT NOT NULL, nest TEXT NOT NULL, who TEXT NOT NULL, day INTEGER NOT NULL, came INTEGER NOT NULL);
  CREATE TABLE IF NOT EXISTS awake (day INTEGER PRIMARY KEY);`;
export const COLUMNS: Record<string, string[]> = { isle: ['k', 'v'], homes: ['folk', 'nest', 'day'], moves: ['id', 'folk', 'nest', 'who', 'day', 'came'], awake: ['day'] };
export const KEYS: Record<string, string[]> = { isle: ['k'], homes: ['folk'], moves: ['id'], awake: ['day'] };

/** Who lives here from the first day, and where: eight of them in seven houses. */
export const FIRST: Record<string, string> = { fortune: 'prow', jjajang: 'quarters', hyungman: 'couple', bongmison: 'couple', gabung: 'lighthouse', nasera: 'ward', thresh: 'nest', jeong: 'plum' };
/** Who may move in, to which house, how well one friend must know them (정), and what the two must have done together. */
export const COMING: Record<string, { nest: string; need: number; sign: string }> = {
  naru: { nest: 'nh3', need: 15, sign: 'boat' }, ttukkang: { nest: 'mend', need: 30, sign: 'did' }, charong: { nest: 'pantry', need: 30, sign: 'did' }, // the last two: the rooms behind their work
};
const QUICK = 4, SOON = 3, LATER = 14; // the first four with three days between on which somebody was here; after that a fortnight by the calendar
export type State = { way: 'all' } | { way: 'few'; day: number; live: Record<string, [string, number]>; coming: { folk: string; nest: string; day: number } | null };

/** The island's day begins at five in the morning in Seoul; the same number as in the game. */
export const dayOf = (now: number): number => Math.floor((now + 4 * 3_600_000) / 86_400_000);

export class Ledger {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  few(): boolean { return this.sql.exec<{ v: string }>("SELECT v FROM isle WHERE k = 'way'").toArray()[0]?.v === 'few'; }
  /** Opens the book of an island nobody has been to. */
  open(now: number): void {
    if (this.few()) return;
    this.sql.exec("INSERT INTO isle (k, v) VALUES ('way', 'few')");
    for (const [folk, nest] of Object.entries(FIRST)) this.sql.exec('INSERT INTO homes (folk, nest, day) VALUES (?, ?, ?)', folk, nest, dayOf(now));
  }
  /** Somebody is here. True when that changed who lives here: whoever was asked on an earlier day has come this morning. */
  wake(now: number): boolean {
    if (!this.few()) return false;
    const day = dayOf(now);
    if (this.sql.exec('SELECT day FROM awake WHERE day >= ?', day).toArray().length) return false;
    this.sql.exec('INSERT INTO awake (day) VALUES (?)', day);
    const m = this.sql.exec<{ id: string; folk: string; nest: string }>('SELECT id, folk, nest FROM moves WHERE came = 0 AND day < ? ORDER BY day LIMIT 1', day).toArray()[0];
    if (!m) return false;
    this.sql.exec('UPDATE moves SET came = ? WHERE id = ?', day, m.id);
    this.sql.exec('INSERT INTO homes (folk, nest, day) VALUES (?, ?, ?)', m.folk, m.nest, day);
    return true;
  }
  state(now: number): State {
    if (!this.few()) return { way: 'all' };
    const m = this.sql.exec<{ folk: string; nest: string; day: number }>('SELECT folk, nest, day FROM moves WHERE came = 0').toArray()[0];
    return { way: 'few', day: dayOf(now), live: Object.fromEntries(this.sql.exec<{ folk: string; nest: string; day: number }>('SELECT folk, nest, day FROM homes').toArray().map((h) => [h.folk, [h.nest, h.day]])), coming: m ?? null };
  }
  /** One friend asks somebody to stay. `id` names this one asking, so that asking twice is asking once. "" when it is settled, or why not. */
  ask(who: Who, id: string, folk: string, page: string | undefined, now: number): string {
    if (!this.few()) return 'everyone lives here';
    const was = this.sql.exec<{ who: string; folk: string }>('SELECT who, folk FROM moves WHERE id = ?', id).toArray()[0];
    if (was) return was.who === who && was.folk === folk ? '' : 'another asking';
    const c = Object.hasOwn(COMING, folk) ? COMING[folk] : undefined;
    if (!c) return 'not yet to be asked';
    if (this.sql.exec('SELECT folk FROM homes WHERE folk = ?', folk).toArray().length) return ''; // somebody else was first, and it is as you wished
    const now_ = this.sql.exec<{ folk: string }>('SELECT folk FROM moves WHERE came = 0').toArray()[0];
    if (now_) return now_.folk === folk ? '' : 'one at a time';
    if (this.sql.exec('SELECT folk FROM homes WHERE nest = ?', c.nest).toArray().length) return 'the house is taken';
    if (!close(page, folk, c)) return 'not close enough';
    const last = this.sql.exec<{ n: number; day: number | null }>('SELECT COUNT(*) AS n, MAX(came) AS day FROM moves WHERE came > 0').one();
    if (last.day && (last.n < QUICK ? this.sql.exec<{ n: number }>('SELECT COUNT(*) AS n FROM awake WHERE day > ?', last.day).one().n < SOON : dayOf(now) - last.day < LATER)) return 'so soon after the last';
    this.sql.exec('INSERT INTO moves (id, folk, nest, who, day, came) VALUES (?, ?, ?, ?, ?, 0)', id, folk, c.nest, who, dayOf(now));
    return '';
  }
}
/** Their page as the island has it: are the two close enough, and did they do the one thing together? */
function close(page: string | undefined, folk: string, c: { need: number; sign: string }): boolean {
  try {
    const r = JSON.parse(page ?? '').mine.bond[folk];
    return Number.isFinite(r.n) && r.n >= c.need && Number.isInteger(r.stay?.[c.sign]) && r.stay[c.sign] >= 0;
  } catch { return false; }
}
const PLACE = /^[a-z0-9_]{1,24}$/;
/** What is wrong with the island's own book in a copy, or "". A copy from before there was one has none of it, and that is well. */
export function wrong(o: Record<string, unknown>): string {
  const rows = (t: string) => (o[t] ?? []) as Record<string, unknown>[], live = new Set(rows('homes').map((h) => h.folk)), way = rows('isle').find((q) => q.k === 'way')?.v;
  if (rows('isle').some((q) => q.k !== 'way' || q.v !== 'few')) return 'an unknown way of the island';
  if (way !== 'few') return rows('homes').length || rows('moves').length || rows('awake').length ? 'homes without the island\'s way' : '';
  if (Object.keys(FIRST).some((f) => !live.has(f))) return 'somebody who lived there is missing';
  if ([...rows('homes'), ...rows('moves')].some((h) => !PLACE.test(String(h.folk)) || !PLACE.test(String(h.nest)) || Number(h.day) < 0)) return 'a broken home';
  if (rows('moves').some((m) => !isFriend(m.who) || (Number(m.came) ? !live.has(m.folk) || Number(m.came) <= Number(m.day) : live.has(m.folk)))) return 'a move that does not fit';
  if (rows('moves').filter((m) => !m.came).length > 1) return 'two moves at once';
  if (live.size !== rows('homes').length) return 'somebody in two houses';
  // Every house in it is one that is really built. A copy from a later server may know more of them: it is turned away as it is, never mended.
  const built = new Set([...Object.values(FIRST), ...Object.values(COMING).map((c) => c.nest)]);
  if ([...rows('homes'), ...rows('moves')].some((h) => !built.has(String(h.nest)))) return 'a house that is not built';
  // One house, one household, in whatever order the rows come: only those who came together from the first day share theirs. Whoever is asked counts as well.
  const by = new Map<string, Set<string>>();
  for (const h of [...rows('homes'), ...rows('moves').filter((m) => !m.came)]) by.set(String(h.nest), (by.get(String(h.nest)) ?? new Set()).add(String(h.folk)));
  for (const [nest, who] of by) if (who.size > 1 && [...who].some((f) => FIRST[f] !== nest)) return 'two in one house';
  return '';
}
