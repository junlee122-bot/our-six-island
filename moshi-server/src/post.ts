// Letters between two friends, a week in December. Both write, neither sees the other's; both say yes to the very two that lie there; then both are sent, in one stroke or not at all.
// A draft that is changed is another draft, and what was said yes to before is no yes to it. Whoever walks away, or falls off the line, leaves everything as it stood.
// What stands in a letter goes to the one it is for. A friend who is let in to watch it being opened sees the paper; the words only if the one who wrote it and the one who got it both say so, and only as long as both do.
import { dayOf } from './ledger.ts';
import { FOLD, paper } from './shared.ts';
import { FRIENDS, isFriend, tidy, type Who } from './words.ts';

export const TABLES = `CREATE TABLE IF NOT EXISTS boxes (who TEXT PRIMARY KEY, at INTEGER NOT NULL);
  CREATE TABLE IF NOT EXISTS drafts (id TEXT NOT NULL, who TEXT NOT NULL, n INTEGER NOT NULL, paper TEXT NOT NULL, words TEXT NOT NULL, may INTEGER NOT NULL, yes TEXT NOT NULL, PRIMARY KEY (id, who));
  CREATE TABLE IF NOT EXISTS letters (id TEXT NOT NULL, who TEXT NOT NULL, n INTEGER NOT NULL, paper TEXT NOT NULL, words TEXT NOT NULL, may INTEGER NOT NULL, at INTEGER NOT NULL, watch TEXT NOT NULL, aloud INTEGER NOT NULL, PRIMARY KEY (id, who));`;
export const COLUMNS: Record<string, string[]> = { boxes: ['who', 'at'], drafts: ['id', 'who', 'n', 'paper', 'words', 'may', 'yes'], letters: ['id', 'who', 'n', 'paper', 'words', 'may', 'at', 'watch', 'aloud'] };
export const KEYS: Record<string, string[]> = { boxes: ['who'], drafts: ['id', 'who'], letters: ['id', 'who'] };
export const NUMBERS = ['may', 'aloud'];
export const WORDS = 60; // the longest a letter may be

type Draft = { id: string; who: Who; n: number; paper: string; words: string; may: number; yes: string };
type Letter = { id: string; who: Who; n: number; paper: string; words: string; may: number; at: number; watch: string; aloud: number };
export type Sheet = { paper: string; words: string; may: boolean };
export type State = {
  open: boolean; ready: Who[]; // whether you take letters, and who else does
  pairs: Partial<Record<Who, { mine: (Sheet & { n: number }) | null; n: number; yes: boolean; theirs: boolean }>>; // n: which draft of theirs lies there, 0 for none; who has said yes to the two as they are
  got: (Sheet & { id: string; from: Who; at: number; watch: string; aloud: boolean })[]; sent: { id: string; to: Who; may: boolean }[];
  shown: { id: string; by: Who; paper: string; from?: Who; words?: string }[]; // what others are opening before your eyes
};
const clean = (v: unknown): string => (typeof v === 'string' ? Array.from(tidy(v)).slice(0, WORDS).join('') : '');
const year = (d: number): number => new Date(d * 86_400_000).getUTCFullYear();
export const between = (y: number, a: Who, b: Who): string => `fold-${y}-${FRIENDS.filter((w) => w === a || w === b).join('-')}`;
const pair = (id: string): Who[] => { const l = id.split('-').slice(2); return /^fold-\d{4}-/.test(id) && l.length === 2 && l.every(isFriend) && FRIENDS.indexOf(l[0]) < FRIENDS.indexOf(l[1]) ? l : []; };
const other = (id: string, who: Who): Who => pair(id).find((w) => w !== who)!;

export class Post {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  private takes(who: Who): boolean { return this.sql.exec('SELECT at FROM boxes WHERE who = ?', who).toArray().length > 0; }
  private drafts(id: string): Draft[] { return this.sql.exec<Draft>('SELECT id, who, n, paper, words, may, yes FROM drafts WHERE id = ?', id).toArray(); }
  private letter(id: string, who: Who): Letter | undefined { return this.sql.exec<Letter>('SELECT * FROM letters WHERE id = ? AND who = ?', id, who).toArray()[0]; }
  private all(): Letter[] { return this.sql.exec<Letter>('SELECT * FROM letters ORDER BY at, rowid').toArray(); }
  static on(d: number): boolean { return d >= FOLD.day(year(d))[0] && d <= FOLD.day(year(d))[1]; }
  state(who: Who, now: number): State {
    const d = dayOf(now), s: State = { open: this.takes(who), ready: FRIENDS.filter((w) => w !== who && this.takes(w)), pairs: {}, got: [], sent: [], shown: [] };
    if (Post.on(d)) for (const w of FRIENDS) {
      if (w === who) continue;
      const l = this.drafts(between(year(d), who, w)), a = l.find((q) => q.who === who), b = l.find((q) => q.who === w);
      if (a || b) s.pairs[w] = { mine: a ? { paper: a.paper, words: a.words, may: !!a.may, n: a.n } : null, n: b?.n ?? 0, yes: !!a && !!b && a.yes === `${a.n}.${b.n}`, theirs: !!a && !!b && b.yes === `${b.n}.${a.n}` };
    }
    for (const q of this.all()) {
      const [a, b] = pair(q.id), to = q.who === a ? b : a;
      if (q.who === who) s.sent.push({ id: q.id, to, may: !!q.may });
      if (to === who) s.got.push({ id: q.id, from: q.who, paper: q.paper, words: q.words, may: !!q.may, at: q.at, watch: q.watch, aloud: !!q.aloud });
      if (q.watch === who) s.shown.push({ id: q.id, by: to, paper: q.paper, ...(q.may && q.aloud ? { from: q.who, words: q.words } : {}) });
    }
    return s;
  }
  /** One friend's wish. "" when it is so now; or why not. Asked twice it is still once. */
  do(who: Who, o: Record<string, unknown>, now: number, here: Who[]): string {
    const d = dayOf(now), k = o.k, to = o.to;
    if (k === 'open') { this.sql.exec('INSERT OR IGNORE INTO boxes (who, at) VALUES (?, ?)', who, now); return ''; }
    if (k === 'shut') { // whatever was not yet sent is each one's own again
      this.sql.exec('DELETE FROM boxes WHERE who = ?', who);
      for (const w of FRIENDS) if (w !== who) this.sql.exec('DELETE FROM drafts WHERE id = ?', between(year(d), who, w));
      return '';
    }
    if (!isFriend(to) || to === who) return 'who?';
    if (k === 'may' || k === 'show') { // of letters that were sent, on any day
      const id = o.id; if (typeof id !== 'string' || !pair(id).includes(who) || other(id, who) !== to && k === 'may') return 'no such letter';
      if (k === 'may') { if (!this.letter(id, who)) return 'no such letter'; this.sql.exec('UPDATE letters SET may = ? WHERE id = ? AND who = ?', o.may === true ? 1 : 0, id, who); return ''; }
      const from = other(id, who); if (!this.letter(id, from)) return 'no such letter';
      if (o.on !== true) { this.sql.exec("UPDATE letters SET watch = '', aloud = 0 WHERE id = ? AND who = ?", id, from); return ''; }
      if (!here.includes(to)) return 'not here';
      this.hide(who, false); // one at a time
      this.sql.exec('UPDATE letters SET watch = ?, aloud = ? WHERE id = ? AND who = ?', to, o.aloud === true ? 1 : 0, id, from);
      return '';
    }
    if (!Post.on(d)) return 'not today';
    const id = between(year(d), who, to);
    if (this.letter(id, who)) return k === 'sure' && this.letter(id, who)?.n === o.n ? '' : 'sent already';
    if (k === 'back') { this.sql.exec('DELETE FROM drafts WHERE id = ?', id); return ''; }
    if (!this.takes(who) || !this.takes(to)) return 'not ready';
    const l = this.drafts(id), a = l.find((q) => q.who === who), b = l.find((q) => q.who === to);
    if (k === 'put') {
      const p = typeof o.paper === 'string' ? paper(o.paper) : '', words = clean(o.words), may = o.may === true ? 1 : 0;
      if (!p || !words) return 'nothing we know';
      if (a && a.paper === p && a.words === words && a.may === may) return '';
      // Its number is the time, so that no draft ever goes by the number of one that was there before it.
      this.sql.exec("INSERT INTO drafts (id, who, n, paper, words, may, yes) VALUES (?, ?, ?, ?, ?, ?, '') ON CONFLICT (id, who) DO UPDATE SET n = excluded.n, paper = excluded.paper, words = excluded.words, may = excluded.may, yes = ''", id, who, Math.max(now, (a?.n ?? 0) + 1, (b?.n ?? 0) + 1), p, words, may);
      return '';
    }
    if (k !== 'sure') return 'nothing we know';
    if (!a || !b || a.n !== o.n || b.n !== o.m) return 'changed';
    this.sql.exec('UPDATE drafts SET yes = ? WHERE id = ? AND who = ?', `${a.n}.${b.n}`, id, who);
    if (b.yes !== `${b.n}.${a.n}`) return '';
    for (const q of [a, b]) this.sql.exec("INSERT INTO letters (id, who, n, paper, words, may, at, watch, aloud) VALUES (?, ?, ?, ?, ?, ?, ?, '', 0)", id, q.who, q.n, q.paper, q.words, q.may, now);
    this.sql.exec('DELETE FROM drafts WHERE id = ?', id);
    return '';
  }
  /** Nobody watches any more what they are opening; and, when they are gone, nor do they. True if anybody did. */
  hide(who: Who, gone = true): boolean {
    const l = this.all().filter((q) => q.watch && (other(q.id, q.who) === who || gone && q.watch === who));
    for (const q of l) this.sql.exec("UPDATE letters SET watch = '', aloud = 0 WHERE id = ? AND who = ?", q.id, q.who);
    return l.length > 0;
  }
}
/** What is wrong with it in a copy, or "". */
export function wrong(o: Record<string, unknown>): string {
  for (const t of ['drafts', 'letters']) for (const r of (o[t] ?? []) as Record<string, unknown>[])
    if (!pair(String(r.id)).includes(r.who as Who) || paper(String(r.paper)) !== r.paper || clean(r.words) !== r.words || !r.words || ![0, 1].includes(r.may as number) || (t === 'letters' && (![0, 1].includes(r.aloud as number) || !(r.watch === '' || isFriend(r.watch))))) return 'a letter that does not fit';
  return '';
}
