// What stands in the museum: one of a kind for the whole island, and the name of whoever brought it first.
// A gift leaves the bag for `mine.gift` on the giver's own page { id, l: [[kind, length], ...] } before anybody is asked (godot/hall.gd), and that page has to lie here
// already: so what is asked for is what the island itself has read, and it is in nobody's bag any more. Then this says of each kind whether it stands now or goes
// home again. Asked twice by the same name it says the same twice. An ordinary page never changes what stands here, and one friend's page turned back does not either.
//
// Before there was one for all, everybody had a museum of their own, on their own page. When this first opens those are laid together, once: nothing is taken from
// anybody or given back, and where several have brought the same kind nobody knows who was first, so all of them are named.
import { isFriend, type Who } from './words.ts';

export const TABLES = `CREATE TABLE IF NOT EXISTS shown (k TEXT PRIMARY KEY, givers TEXT NOT NULL, at INTEGER NOT NULL, id TEXT NOT NULL);
  CREATE TABLE IF NOT EXISTS hall (one TEXT PRIMARY KEY, at INTEGER NOT NULL);`;
export const COLUMNS: Record<string, string[]> = { shown: ['k', 'givers', 'at', 'id'], hall: ['one', 'at'] };
export const KEYS: Record<string, string[]> = { shown: ['k'], hall: ['one'] };

const KIND = /^[a-z][a-z0-9_]{0,31}$/, ID = /^[\w-]{8,64}$/, MOST = 100;
/** What is taken: the same list as TAKES in godot/hall.gd, and each game is told it, so that a newer one does not offer what this island would send home again. What stands here
 *  already stays, on the list or not. */
export const TAKES = ['minnow', 'crucian', 'carp', 'mackerel', 'seabream', 'tiger', 'dragon', 'cicada', 'hopper', 'firefly', 'rhino', 'shell', 'glass', 'stone', 'camellia', 'daisy', 'wood', 'cone', 'apple', 'honey', 'fossil', 'conch', 'urchin', 'abalone',
  'catfish', 'goldfish', 'sculpin', 'salmon', 'olive_flounder'];
type Row = { k: string; givers: string; at: number; id: string };
type Bag = { k?: unknown; n?: unknown }[];
type Page = { museum?: unknown; mine?: { bag?: unknown; gift?: { id?: unknown; l?: unknown } } };
/** kind -> who brought it: one name, or all of those from before. */
export type State = { shown: Record<string, Who[]>; takes: string[] };
const parse = (page: string): Page => { try { return (JSON.parse(page) ?? {}) as Page; } catch { return {}; } };

export class Museum {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  /** Once for every island: a new one, one from before this, and one put back from a copy that knew nothing of it. */
  open(now: number): void {
    if (this.sql.exec('SELECT at FROM hall').toArray().length) return;
    const by = new Map<string, Set<Who>>();
    for (const b of this.sql.exec<{ page: string }>('SELECT page FROM books ORDER BY who').toArray()) for (const [k, w] of Object.entries((parse(b.page).museum ?? {}) as Record<string, unknown>)) if (KIND.test(k) && isFriend(w)) by.set(k, (by.get(k) ?? new Set()).add(w));
    for (const [k, l] of by) this.sql.exec('INSERT INTO shown (k, givers, at, id) VALUES (?, ?, ?, ?)', k, [...l].sort().join(), now, '');
    this.sql.exec('INSERT INTO hall (one, at) VALUES (?, ?)', 'open', now);
  }
  state(): State { return { shown: Object.fromEntries(this.sql.exec<Row>('SELECT k, givers, at, id FROM shown ORDER BY k').toArray().map((r) => [r.k, r.givers.split(',') as Who[]])), takes: TAKES }; }
  /** What became of the gift that is written on their page: the kinds that stand here by it. `why`: it cannot be said, and nothing has changed. */
  give(who: Who, id: unknown, page: string | undefined, now: number): { got: string[] } | { why: string } {
    const g = page ? parse(page).mine?.gift : undefined;
    if (typeof id !== 'string' || !ID.test(id)) return { why: 'what?' };
    const mine = this.sql.exec<Row>('SELECT k, givers, at, id FROM shown WHERE id = ? AND givers = ?', id, who).toArray().map((r) => r.k);
    if (mine.length) return { got: mine }; // it is settled, whatever their page says by now
    if (g?.id !== id || !Array.isArray(g.l) || g.l.length > MOST) return { why: 'not on your page' };
    const got: string[] = [];
    for (const q of g.l as unknown[]) {
      const k = Array.isArray(q) ? q[0] : null;
      if (typeof k !== 'string' || !TAKES.includes(k) || got.includes(k) || this.sql.exec('SELECT k FROM shown WHERE k = ?', k).toArray().length) continue;
      this.sql.exec('INSERT INTO shown (k, givers, at, id) VALUES (?, ?, ?, ?)', k, who, now, id);
      got.push(k);
    }
    return { got };
  }
  /** An old page of theirs, as it may be read again: what they have given since then stands here and is not in their bag a second time. */
  since(who: Who, page: string, at: number, told: (id: string) => boolean = () => false): string {
    const p = parse(page), bag = p.mine?.bag, on = p.mine?.gift?.id;
    if (!Array.isArray(bag)) return page;
    let n = 0;
    for (const r of this.sql.exec<Row>("SELECT k, givers, at, id FROM shown WHERE givers = ? AND id <> '' AND at >= ?", who, at).toArray()) {
      if (told(r.id)) continue; // there is a line of it (parcel.ts), and their game does those by itself
      const i = r.id === on ? -1 : (bag as Bag).findIndex((q) => q?.k === r.k && Number(q.n) > 0);
      if (i < 0) continue; // on its way here on that page too, or it was only found later
      const q = (bag as { n: number }[])[i];
      if (--q.n <= 0) bag.splice(i, 1);
      n++;
    }
    return n ? JSON.stringify(p) : page;
  }
}
/** What is wrong with it in a copy, or "". A copy from before there was one has none of it, which is not the same as an empty one. */
export function wrong(o: Record<string, unknown>): string {
  const shown = (o.shown ?? []) as Row[], hall = (o.hall ?? []) as { one: string }[];
  if (hall.length > 1 || hall.some((h) => h.one !== 'open') || (shown.length && !hall.length)) return 'a museum that was never opened';
  return shown.some((r) => { const l = r.givers.split(','); return !KIND.test(r.k) || r.at < 0 || !l.every(isFriend) || l.some((w, i) => i > 0 && l[i - 1] >= w) || (r.id !== '' && (!ID.test(r.id) || l.length !== 1)); }) ? 'a stand that does not fit' : '';
}
