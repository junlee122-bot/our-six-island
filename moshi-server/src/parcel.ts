// What goes from one friend to another: a thing in an envelope, and things and 범 changed hands for hands.
//
// Everybody's bag and purse lie on their own page, and only the computer they walk with writes it. So nothing here reaches into a page. Instead
//   - what somebody gives away leaves the bag for `mine.out` on their own page before anybody is asked, and that page has to lie here already (as with the museum);
//   - what this then settles is written down as a numbered line for each of those it touches: so much out of the bag, so much into it, so much 범;
//   - and a page says up to which line it has been brought: `mine.tab`. The game does the lines after that, in their order, each once (godot/parcel.gd).
// Asked twice, a thing is settled once: the line has its name, and nobody gets two of one name. And an older page of theirs, from another computer or turned back to,
// is brought up to date by the same lines, so that what was given away is not in the bag again, nor what was received gone.
//
// Lines are numbered by the clock, so that an island put back from a copy never gives a new line a number that some page has behind it already.
import { isFriend, type Who } from './words.ts';

export const TABLES = `CREATE TABLE IF NOT EXISTS lines (who TEXT NOT NULL, no INTEGER NOT NULL, id TEXT NOT NULL, j TEXT NOT NULL, PRIMARY KEY (who, no));
  CREATE TABLE IF NOT EXISTS parcels (id TEXT PRIMARY KEY, who TEXT NOT NULL, dest TEXT NOT NULL, j TEXT NOT NULL, state TEXT NOT NULL, at INTEGER NOT NULL);
  CREATE TABLE IF NOT EXISTS swaps (id TEXT PRIMARY KEY, who TEXT NOT NULL, dest TEXT NOT NULL, rev INTEGER NOT NULL, j TEXT NOT NULL, yes TEXT NOT NULL, state TEXT NOT NULL, at INTEGER NOT NULL);`;
export const COLUMNS: Record<string, string[]> = { lines: ['who', 'no', 'id', 'j'], parcels: ['id', 'who', 'dest', 'j', 'state', 'at'], swaps: ['id', 'who', 'dest', 'rev', 'j', 'yes', 'state', 'at'] };
export const KEYS: Record<string, string[]> = { lines: ['who', 'no'], parcels: ['id'], swaps: ['id'] };

export const MOST = 10, EACH = 3; // envelopes of one friend that nobody has opened yet; and to one and the same
export const IDLE = 120_000; // so long a swap waits for either of them
const PILE = 20, ROWS = 3, RICH = 1_000_000_000, CM = 1000;
const KIND = /^[a-z][a-z0-9_]{0,31}$/, ID = /^[\w-]{8,48}$/;
/** What, how many, and how long each of them is (fish; else nothing). */
export type Thing = [string, number, number[]];
type Side = { i: Thing[]; b: number };
/** One line: what goes into the bag (or out of it, where the number is below nothing), and 범. */
export type Line = { no: number; id: string; i: Thing[]; b: number };
type Parcel = { id: string; who: Who; dest: Who; j: string; state: 'sent' | 'taken' | 'back' | 'home' | 'no'; at: number };
type Swap = { id: string; who: Who; dest: Who; rev: number; j: string; yes: string; state: 'open' | 'done' | 'shut'; at: number };
export type State = {
  no: number; // the last line there is for them
  in: { id: string; who: Who; i: Thing; at: number }[]; // for them, and still shut
  out: { id: string; to: Who; i: Thing; at: number; back: boolean }[]; // from them: waiting there, or sent back and to be fetched
  swap?: { id: string; with: Who; rev: number; mine: Side; theirs: Side; yes: Who[]; mineFirst: boolean };
};

const whole = (v: unknown, a: number, b: number): v is number => Number.isSafeInteger(v) && (v as number) >= a && (v as number) <= b;
function thing(v: unknown): Thing | null {
  const q = v as unknown[];
  if (!Array.isArray(q) || typeof q[0] !== 'string' || !KIND.test(q[0]) || !whole(q[1], 1, PILE)) return null;
  const l = q[2] ?? [];
  return Array.isArray(l) && (l.length === 0 || l.length === q[1]) && l.every((x) => typeof x === 'number' && x >= 0 && x < CM) ? [q[0], q[1], l as number[]] : null;
}
function side(v: unknown): Side | null {
  const q = v as { i?: unknown; b?: unknown } | null;
  if (!q || !Array.isArray(q.i) || q.i.length > ROWS || !whole(q.b, 0, RICH)) return null;
  const i = q.i.map(thing);
  return i.every((t) => t !== null) && new Set(i.map((t) => t![0])).size === i.length ? { i: i as Thing[], b: q.b } : null;
}
const parse = (s: string | undefined): unknown => { try { return JSON.parse(s ?? 'null'); } catch { return null; } };
/** What has left their bag and waits on their page. */
const out = (page: string | undefined): Record<string, unknown> => ((parse(page) as { mine?: { out?: Record<string, unknown> } } | null)?.mine?.out ?? {});
const alike = (a: Side, b: Side): boolean => a.b === b.b && a.i.length === b.i.length && a.i.every((t) => b.i.some((u) => t[0] === u[0] && t[1] === u[1]));
const some = (s: Side): boolean => s.i.length > 0 || s.b > 0;
const none = (): Side => ({ i: [], b: 0 });
const less = (i: Thing[]): Thing[] => i.map(([k, n, l]) => [k, -n, l]);

export class Parcels {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }

  // ---- lines
  last(who: Who): number { return this.sql.exec<{ no: number | null }>('SELECT MAX(no) AS no FROM lines WHERE who = ?', who).one().no ?? 0; }
  /** Those a page has still to do. */
  after(who: Who, no: number): Line[] { return this.sql.exec<{ no: number; id: string; j: string }>('SELECT no, id, j FROM lines WHERE who = ? AND no > ? ORDER BY no', who, no).toArray().map((r) => ({ no: r.no, id: r.id, ...(JSON.parse(r.j) as Side) })); }
  has(who: Who, id: string): boolean { return this.sql.exec('SELECT no FROM lines WHERE who = ? AND id = ?', who, id).toArray().length > 0; }
  /** Each name once for each friend. */
  line(who: Who, id: string, i: Thing[], b: number, now: number): void {
    if (!this.has(who, id)) this.sql.exec('INSERT INTO lines (who, no, id, j) VALUES (?, ?, ?, ?)', who, Math.max(this.last(who) + 1, now), id, JSON.stringify({ i, b }));
  }

  // ---- what each of them is told
  state(who: Who): State {
    const box = (sql: string, ...a: string[]): Parcel[] => this.sql.exec<Parcel>(`SELECT * FROM parcels WHERE ${sql} ORDER BY at, id`, ...a).toArray(), i = (p: Parcel): Thing => JSON.parse(p.j) as Thing;
    const s: State = { no: this.last(who), in: box("dest = ? AND state = 'sent'", who).map((p) => ({ id: p.id, who: p.who, i: i(p), at: p.at })), out: box("who = ? AND state IN ('sent', 'back')", who).map((p) => ({ id: p.id, to: p.dest, i: i(p), at: p.at, back: p.state === 'back' })) };
    const w = this.open(who);
    if (w) { const [a, b] = JSON.parse(w.j) as [Side, Side], first = w.who === who; s.swap = { id: w.id, with: first ? w.dest : w.who, rev: w.rev, mine: first ? a : b, theirs: first ? b : a, yes: Object.keys(JSON.parse(w.yes) as object) as Who[], mineFirst: first }; }
    return s;
  }
  open(who: Who): Swap | undefined { return this.sql.exec<Swap>("SELECT * FROM swaps WHERE state = 'open' AND (who = ? OR dest = ?)", who, who).toArray()[0]; }

  // ---- a thing in an envelope
  parcel(id: string): Parcel | undefined { return this.sql.exec<Parcel>('SELECT * FROM parcels WHERE id = ?', id).toArray()[0]; }
  /** "" when it is so, whoever asks how often; or why it never will be. 'wait' is neither: their page is not here yet. */
  send(who: Who, id: string, page: string | undefined, known: (w: Who) => boolean, now: number): string {
    const was = this.parcel(id);
    if (was) return was.who !== who ? 'not yours' : was.state === 'no' ? JSON.parse(was.j) as string : '';
    const o = out(page);
    if (o.id !== id || o.t !== 'gift') return 'wait';
    const i = thing(o.i), to = o.to, l = this.sql.exec<{ dest: Who }>("SELECT dest FROM parcels WHERE who = ? AND state IN ('sent', 'back')", who).toArray();
    const why = !i || !isFriend(to) || to === who ? 'not like this' : !known(to) ? 'not here yet' : l.length >= MOST ? 'too many' : l.filter((p) => p.dest === to).length >= EACH ? 'enough for them' : '';
    // What is refused stays refused: a question that was long on its way cannot come after the thing is back in the bag.
    this.sql.exec('INSERT INTO parcels (id, who, dest, j, state, at) VALUES (?, ?, ?, ?, ?, ?)', id, who, why && !isFriend(to) ? who : to as Who, JSON.stringify(why || i), why ? 'no' : 'sent', now);
    if (!why) this.line(who, id, less([i as Thing]), 0, now);
    return why;
  }
  take(who: Who, id: string, now: number): string {
    const p = this.parcel(id);
    if (!p || p.dest !== who || p.state === 'no') return 'not yours';
    if (p.state === 'taken') return '';
    if (p.state !== 'sent') return 'gone back';
    this.sql.exec("UPDATE parcels SET state = 'taken', at = ? WHERE id = ?", now, id);
    this.line(who, id, [JSON.parse(p.j) as Thing], 0, now);
    return '';
  }
  /** Only with thanks: it waits for the one who sent it. */
  refuse(who: Who, id: string, now: number): string {
    const p = this.parcel(id);
    if (!p || p.dest !== who || p.state === 'no') return 'not yours';
    if (p.state === 'taken') return 'taken';
    if (p.state === 'sent') this.sql.exec("UPDATE parcels SET state = 'back', at = ? WHERE id = ?", now, id);
    return '';
  }
  /** Back into the bag it came from, as long as nobody has opened it. */
  home(who: Who, id: string, now: number): string {
    const p = this.parcel(id);
    if (!p || p.who !== who || p.state === 'no') return 'not yours';
    if (p.state === 'taken') return 'taken';
    if (p.state === 'home') return '';
    this.sql.exec("UPDATE parcels SET state = 'home', at = ? WHERE id = ?", now, id);
    this.line(who, `${id}/home`, [JSON.parse(p.j) as Thing], 0, now);
    return '';
  }

  // ---- hands for hands. What is laid out binds nobody. Whoever says yes puts their side into `mine.out`, named `<swap>.<rev>`; when both have, it is done, all of it at once.
  // Anything changed, or a yes taken back, makes another rev of it, and whoever had said yes to the one before has to look again: that yes is good for nothing any more, however late it comes.
  swap(id: unknown): Swap | undefined { return typeof id === 'string' ? this.sql.exec<Swap>('SELECT * FROM swaps WHERE id = ?', id).toArray()[0] : undefined; }
  begin(who: Who, id: string, to: unknown, here: (w: Who) => boolean, now: number): string {
    const was = this.swap(id);
    if (was) return was.who === who && was.dest === to ? '' : 'not yours';
    if (!isFriend(to) || to === who) return 'not like this';
    if (!here(to)) return 'not here';
    if (this.open(who)) return 'you are at one';
    if (this.open(to)) return 'they are at one';
    this.sql.exec("INSERT INTO swaps (id, who, dest, rev, j, yes, state, at) VALUES (?, ?, ?, 1, ?, '{}', 'open', ?)", id, who, to, JSON.stringify([none(), none()]), now);
    return '';
  }
  lay(who: Who, id: unknown, rev: unknown, give: unknown, now: number): string {
    const w = this.swap(id), s = side(give);
    if (!w || (w.who !== who && w.dest !== who)) return 'not yours';
    if (w.state !== 'open') return 'shut';
    if (w.rev !== rev) return 'changed';
    if (!s) return 'not like this';
    const j = JSON.parse(w.j) as [Side, Side], mine = w.who === who ? 0 : 1;
    if (s.b && j[1 - mine].b) return 'only one of you pays';
    j[mine] = s;
    this.sql.exec("UPDATE swaps SET rev = rev + 1, j = ?, yes = '{}', at = ? WHERE id = ?", JSON.stringify(j), now, w.id);
    return '';
  }
  yes(who: Who, id: unknown, rev: unknown, page: (w: Who) => string | undefined, now: number): string {
    const w = this.swap(id);
    if (!w || (w.who !== who && w.dest !== who)) return 'not yours';
    if (w.state === 'done' && this.has(who, `${w.id}.${rev}`)) return '';
    if (w.state !== 'open') return 'shut';
    if (w.rev !== rev) return 'changed';
    const j = JSON.parse(w.j) as [Side, Side], all = [w.who, w.dest], name = `${w.id}.${w.rev}`;
    if (!some(j[0]) || !some(j[1])) return 'nothing for nothing';
    /** Their side as it lies on their page, out of the bag. */
    const laid = (i: number): Side | null => { const o = out(page(all[i])), s = o.id === name && o.t === 'swap' ? side(o) : null; return s && alike(s, j[i]) ? s : null; };
    const yes = JSON.parse(w.yes) as Record<string, number>, mine = all.indexOf(who);
    if (!laid(mine)) return 'wait';
    if (yes[who] && !yes[all[1 - mine]]) return ''; // said before: saying it again does not keep the other waiting any longer
    yes[who] = 1;
    if (yes[all[1 - mine]]) {
      const a = laid(0), b = laid(1);
      if (!a || !b) { this.sql.exec("UPDATE swaps SET rev = rev + 1, yes = '{}', at = ? WHERE id = ?", now, w.id); return 'changed'; }
      this.line(w.who, name, [...less(a.i), ...b.i], b.b - a.b, now); this.line(w.dest, name, [...less(b.i), ...a.i], a.b - b.b, now);
      this.sql.exec("UPDATE swaps SET j = ?, yes = ?, state = 'done', at = ? WHERE id = ?", JSON.stringify([a, b]), JSON.stringify(yes), now, w.id);
      return '';
    }
    this.sql.exec('UPDATE swaps SET yes = ?, at = ? WHERE id = ?', JSON.stringify(yes), now, w.id);
    return '';
  }
  /** "" : what they had laid by for this rev is theirs again, and no yes to it that is still on its way will count. 'done': it was settled before this came. */
  no(who: Who, id: unknown, rev: unknown, leave: boolean, now: number): string {
    const w = this.swap(id);
    if (!w || (w.who !== who && w.dest !== who)) return ''; // there is no such swap, so nothing was ever settled by it, nor will be
    if (w.state === 'done') return this.has(who, `${w.id}.${rev}`) ? 'done' : '';
    if (w.state === 'open' && leave) this.sql.exec("UPDATE swaps SET rev = rev + 1, yes = '{}', state = 'shut', at = ? WHERE id = ?", now, w.id);
    else if (w.state === 'open' && w.rev === rev) this.sql.exec("UPDATE swaps SET rev = rev + 1, yes = '{}', at = ? WHERE id = ?", now, w.id);
    return '';
  }
  /** Somebody has left the island, or both have looked away for too long. Who is to hear of it. */
  quiet(now: number, gone?: Who): Who[] {
    const l = this.sql.exec<Swap>("SELECT * FROM swaps WHERE state = 'open'").toArray().filter((w) => (gone ? w.who === gone || w.dest === gone : now - w.at > IDLE));
    for (const w of l) this.sql.exec("UPDATE swaps SET rev = rev + 1, yes = '{}', state = 'shut', at = ? WHERE id = ?", now, w.id);
    return l.flatMap((w) => [w.who, w.dest]);
  }

  /** One question of one friend. */
  do(who: Who, q: Record<string, unknown>, p: { page: (w: Who) => string | undefined; known: (w: Who) => boolean; here: (w: Who) => boolean }, now: number): string {
    const { op, id } = q;
    if (op === 'look') return '';
    if (typeof id !== 'string' || !ID.test(id)) return 'what?';
    this.quiet(now);
    if (op === 'send') return this.send(who, id, p.page(who), p.known, now);
    if (op === 'take') return this.take(who, id, now);
    if (op === 'refuse') return this.refuse(who, id, now);
    if (op === 'home') return this.home(who, id, now);
    if (op === 'begin') return this.begin(who, id, q.to, p.here, now);
    if (op === 'lay') return this.lay(who, id, q.rev, q.give, now);
    if (op === 'yes') return this.yes(who, id, q.rev, p.page, now);
    if (op === 'no' || op === 'leave') return this.no(who, id, q.rev, op === 'leave', now);
    return 'what?';
  }
}

/** A copy is put back into a world where nobody stands before anybody. */
export const shut = <R extends Record<string, unknown>>(t: string, r: R): R => (t === 'swaps' && r.state === 'open' ? { ...r, state: 'shut', yes: '{}' } : r);
/** What is wrong with it in a copy, or "". */
export function wrong(o: Record<string, unknown>): string {
  const lines = (o.lines ?? []) as { who: string; no: number; id: string; j: string }[], parcels = (o.parcels ?? []) as Parcel[], swaps = (o.swaps ?? []) as Swap[], names = new Map<string, string>();
  const signed = (v: unknown): boolean => Array.isArray(v) && v.every((t) => Array.isArray(t) && typeof t[1] === 'number' && !!thing([t[0], Math.abs(t[1]), t[2]]));
  for (const r of lines) {
    const j = parse(r.j) as Side | null, name = `${r.who} ${r.id}`;
    if (r.no < 1 || !/^[\w./-]{8,64}$/.test(r.id) || names.has(name) || !j || !signed(j.i) || !whole(Math.abs(j.b), 0, RICH)) return 'a line that does not fit';
    names.set(name, JSON.stringify([j.i, j.b]));
  }
  for (const p of parcels) {
    if (!ID.test(p.id) || !isFriend(p.dest) || !['sent', 'taken', 'back', 'home', 'no'].includes(p.state) || p.at < 0) return 'a parcel that does not fit';
    if (p.state === 'no') { if (typeof parse(p.j) !== 'string') return 'a parcel that does not fit'; continue; }
    // whoever gave it or got it has a line of it, and nobody else has
    const t = thing(parse(p.j)), says = (name: string, i: Thing[]): boolean => !names.has(name) || names.get(name) === JSON.stringify([i, 0]);
    if (!t || p.dest === p.who || !names.has(`${p.who} ${p.id}`) || names.has(`${p.dest} ${p.id}`) !== (p.state === 'taken') || names.has(`${p.who} ${p.id}/home`) !== (p.state === 'home')) return 'a parcel that does not fit';
    if (!says(`${p.who} ${p.id}`, less([t])) || !says(`${p.dest} ${p.id}`, [t]) || !says(`${p.who} ${p.id}/home`, [t])) return 'a parcel that does not add up'; // what, how many and how long, on both sides
  }
  for (const w of swaps) {
    const j = parse(w.j) as unknown[] | null, name = `${w.id}.${w.rev}`;
    if (!ID.test(w.id) || !isFriend(w.dest) || w.dest === w.who || w.rev < 1 || w.at < 0 || !['open', 'done', 'shut'].includes(w.state) || !Array.isArray(j) || j.length !== 2 || !j.every(side) || !parse(w.yes)) return 'a swap that does not fit';
    if (w.state === 'done' ? !names.has(`${w.who} ${name}`) || !names.has(`${w.dest} ${name}`) : names.has(`${w.who} ${name}`) || names.has(`${w.dest} ${name}`)) return 'a swap that does not fit';
    if (w.state === 'done') {
      const [a, b] = j as [Side, Side];
      if (names.get(`${w.who} ${name}`) !== JSON.stringify([[...less(a.i), ...b.i], b.b - a.b]) || names.get(`${w.dest} ${name}`) !== JSON.stringify([[...less(b.i), ...a.i], a.b - b.b])) return 'a swap that does not add up';
    }
  }
  return '';
}
