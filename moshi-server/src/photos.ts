// Pictures taken in the hall, and the wall they hang on. A picture is not a file: it is who stood where, in what, and with which face, and every game draws it again for itself.
// Two things are asked, never one for the other. "Shall we take one together?": whoever comes along is in it, and has it in their album. "May it hang in the hall?": only when all
// who are in it have said so to that very question does everybody on the island see it. Until then the island tells nobody else that there is one.
// Whoever is in a picture may take it off the wall again, alone and without a word; and may be in it no longer, and then there is no such picture. What is written under it goes with it.
// Nobody is told who did not want to. Nothing is counted, nothing is won.
import { FRIENDS, isFriend, theirs, tidy, wear_, type Wear, type Who } from './words.ts';

export const TABLES = `CREATE TABLE IF NOT EXISTS sittings (id TEXT PRIMARY KEY, who TEXT NOT NULL, at INTEGER NOT NULL, rev INTEGER NOT NULL, until INTEGER NOT NULL, snap INTEGER NOT NULL, seats TEXT NOT NULL);
  CREATE TABLE IF NOT EXISTS shots (id TEXT PRIMARY KEY, who TEXT NOT NULL, at INTEGER NOT NULL, v INTEGER NOT NULL, slots TEXT NOT NULL, sure TEXT NOT NULL, ask TEXT NOT NULL, slot INTEGER NOT NULL, frame TEXT NOT NULL, hung INTEGER NOT NULL);
  CREATE TABLE IF NOT EXISTS notes (id TEXT PRIMARY KEY, who TEXT NOT NULL, at INTEGER NOT NULL, until INTEGER NOT NULL, kind TEXT NOT NULL, photo TEXT NOT NULL, words TEXT NOT NULL);`;
/** Standing together lasts a minute or two and is in no copy. */
export const COLUMNS: Record<string, string[]> = { shots: ['id', 'who', 'at', 'v', 'slots', 'sure', 'ask', 'slot', 'frame', 'hung'], notes: ['id', 'who', 'at', 'until', 'kind', 'photo', 'words'] };
export const KEYS: Record<string, string[]> = { shots: ['id'], notes: ['id'] };

const MIN = 60_000, DAY = 24 * 60 * MIN;
export const SCENE = 1; // how the hall was set up for it; a game that does not know it says so
export const CALL = 45_000, COUNT = 3000, LATE = 10_000, LONG = 10 * MIN; // how long an invitation holds; three, two, one; what came of a count nobody was there for; how long they may stand about
export const EACH = 12, ALL = 72, FRAMES = 5; // pictures one friend may have taken, and the island keep; the first frame is the great one
export const ASKED = DAY, NOTES = 18, MINE = 3, SPACE = 10_000, WEEK = 7 * DAY, WORDS = 60;
const POSES = ['still', 'wave'], FACES = ['plain', 'glad', 'wink', 'oh'], EDGES = ['paper', 'oak'], KINDS = ['day', 'together', 'thanks', 'photo'];

type Seat = { who: Who; in: boolean; no?: boolean; pose: string; face: string; ready: boolean; wear: Wear };
type Sitting = { id: string; who: Who; at: number; rev: number; until: number; snap: number; seats: Seat[] };
export type Slot = { who: Who; pose: string; face: string; wear: Wear };
/** A question about the wall. `no` is its name: a yes to another one is no yes to this. `shut`: it was decided to keep it among themselves, and until when nobody asks again. */
type Ask = { by: Who; no: number; slot: number; frame: string; yes: Who[]; shut?: number };
type Shot = { id: string; who: Who; at: number; v: number; slots: Slot[]; sure: Who[]; ask: Ask | null; slot: number; frame: string; hung: number };
type Note = { id: string; who: Who; at: number; until: number; kind: string; photo: string; words: string };
export type State = {
  sit: { id: string; host: Who; rev: number; in: boolean; wait: number; snap: number; seats: Omit<Seat, 'in' | 'no'>[] } | null;
  mine: { id: string; who: Who; at: number; v: number; with: Who[]; slots?: Slot[]; kept: boolean; slot: number; frame: string; ask?: { by: Who; no: number; until: number; slot: number; frame: string; yes: boolean; all: boolean }; shut?: number }[];
  wall: { slot: number; id: string; frame: string; at: number; v: number; slots: Slot[] }[];
  notes: Note[];
};
const MARK = /^[\w-]{8,64}$/, parse = <A>(s: string): A => JSON.parse(s) as A;
const parts = new Intl.Segmenter('ko', { granularity: 'grapheme' });
/** Two lines at most and sixty letters, as one counts them by eye. */
export const written = (v: unknown): string => {
  if (typeof v !== 'string' || v.length > 600) return '';
  const l = v.replace(/\r\n?/g, '\n').split('\n').map(tidy).filter(Boolean);
  return [...parts.segment([l[0] ?? '', l.slice(1).join(' ')].filter(Boolean).join('\n'))].slice(0, WORDS).map((q) => q.segment).join('').trim();
};

export class Photos {
  sql: SqlStorage;
  /** Who was asked by whom a moment ago. Forgotten when the island sleeps, and that is no harm. */
  lately = new Map<string, number>();
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  // ---- what is written down
  private sittings(): Sitting[] { return this.sql.exec<Omit<Sitting, 'seats'> & { seats: string }>('SELECT * FROM sittings ORDER BY at, id').toArray().map((r) => ({ ...r, seats: parse<Seat[]>(r.seats) })); }
  private sitting(id: unknown, who: Who): Sitting | undefined { return this.sittings().find((s) => s.id === id && s.seats.some((q) => q.who === who && !q.no)); }
  private seat(s: Sitting): void { this.sql.exec('INSERT INTO sittings (id, who, at, rev, until, snap, seats) VALUES (?, ?, ?, ?, ?, ?, ?) ON CONFLICT (id) DO UPDATE SET rev = excluded.rev, until = excluded.until, snap = excluded.snap, seats = excluded.seats', s.id, s.who, s.at, s.rev, s.until, s.snap, JSON.stringify(s.seats)); }
  private rise(id: string): void { this.sql.exec('DELETE FROM sittings WHERE id = ?', id); }
  private shots(): Shot[] { return this.sql.exec<Omit<Shot, 'slots' | 'sure' | 'ask'> & { slots: string; sure: string; ask: string }>('SELECT * FROM shots ORDER BY at DESC, id').toArray().map((r) => ({ ...r, slots: parse<Slot[]>(r.slots), sure: parse<Who[]>(r.sure), ask: r.ask ? parse<Ask>(r.ask) : null })); }
  private keep(s: Shot): void { this.sql.exec('INSERT INTO shots (id, who, at, v, slots, sure, ask, slot, frame, hung) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT (id) DO UPDATE SET sure = excluded.sure, ask = excluded.ask, slot = excluded.slot, frame = excluded.frame, hung = excluded.hung', s.id, s.who, s.at, s.v, JSON.stringify(s.slots), JSON.stringify(s.sure), s.ask ? JSON.stringify(s.ask) : '', s.slot, s.frame, s.hung); }
  private notes(now: number): Note[] { const up = new Set(this.shots().filter((s) => s.slot).map((s) => s.id)); return this.sql.exec<Note>('SELECT * FROM notes WHERE until > ? ORDER BY at DESC, id', now).toArray().filter((n) => !n.photo || up.has(n.photo)); }
  private bare(id: string): void { this.sql.exec('DELETE FROM notes WHERE photo = ?', id); }

  state(who: Who, now: number): State {
    const s = this.sittings().find((q) => q.seats.some((x) => x.who === who && !x.no && (x.in || q.until > now))), all = this.shots();
    return {
      // Whoever has not come yet and whoever does not want to look the same from here.
      sit: s ? { id: s.id, host: s.who, rev: s.rev, in: s.seats.some((q) => q.who === who && q.in), wait: s.until > now && s.seats.some((q) => !q.in) ? s.until : 0, snap: s.snap, seats: s.seats.filter((q) => q.in).map(({ who: w, pose, face, ready, wear }) => ({ who: w, pose, face, ready, wear })) } : null,
      mine: all.filter((q) => q.slots.some((x) => x.who === who)).map((q) => {
        const a = q.ask, open = a && !a.shut && a.no + ASKED > now, seen = q.slots.every((x) => q.sure.includes(x.who));
        return { id: q.id, who: q.who, at: q.at, v: q.v, with: q.slots.map((x) => x.who), ...(seen ? { slots: q.slots } : {}), kept: q.sure.includes(who), slot: q.slot, frame: q.frame, ...(open ? { ask: { by: a.by, no: a.no, until: a.no + ASKED, slot: a.slot, frame: a.frame, yes: a.yes.includes(who), all: a.yes.length === q.slots.length } } : {}), ...(a?.shut && a.shut > now ? { shut: a.shut } : {}) };
      }),
      wall: all.filter((q) => q.slot).sort((a, b) => a.slot - b.slot).map(({ slot, id, frame, at, v, slots }) => ({ slot, id, frame, at, v, slots })),
      notes: this.notes(now),
    };
  }

  /** One friend's wish. "" when it is so now, or why not. Asked twice it is still once. `near` says who stands in the same room with them. */
  do(who: Who, o: Record<string, unknown>, now: number, near: (w: Who) => boolean): string {
    this.quiet(now);
    const { k, id } = o;
    if (typeof id !== 'string' || !MARK.test(id)) return 'what?';
    switch (k) {
      case 'call': return this.call(who, id, o.with, now, near);
      case 'in': case 'no': case 'look': case 'ready': case 'snap': case 'wait': case 'out': return this.stand(who, k, o, now);
      case 'note': return this.note(who, o, now);
      case 'unnote': { const n = this.sql.exec<Note>('SELECT * FROM notes WHERE id = ?', id).toArray()[0]; if (n && n.who !== who) return 'not yours'; this.sql.exec('DELETE FROM notes WHERE id = ?', id); return ''; }
    }
    const s = this.shots().find((q) => q.id === id && q.slots.some((x) => x.who === who));
    if (k === 'gone') { if (s) { this.sql.exec('DELETE FROM shots WHERE id = ?', id); this.bare(id); } return ''; }
    if (!s) return 'no such picture';
    if (k === 'keep') { if (!s.sure.includes(who)) this.keep({ ...s, sure: [...s.sure, who] }); return ''; }
    if (!s.slots.every((q) => s.sure.includes(q.who))) return 'not all of us yet';
    if (k === 'down') { if (s.slot) { this.keep({ ...s, slot: 0, ask: null, hung: 0 }); this.bare(id); } return ''; }
    return this.ask(who, s, o, now);
  }

  // ---- standing together
  private call(who: Who, id: string, with_: unknown, now: number, near: (w: Who) => boolean): string {
    // Asked and not answered in time, one is free again, for the next who asks and for one's own.
    const all = this.sittings(), at = (w: Who) => all.find((s) => s.seats.some((q) => q.who === w && !q.no && (q.in || s.until > now))), mine = at(who);
    if (mine) return mine.id === id ? '' : 'you are at one';
    if (!Array.isArray(with_) || with_.length > 8 || !with_.every(isFriend) || new Set([who, ...with_]).size !== with_.length + 1) return 'not like this';
    if (this.shots().some((s) => s.id === id)) return 'taken already';
    const shots = this.shots();
    if (shots.length >= ALL) return 'the album is full';
    if (shots.filter((s) => s.who === who).length >= EACH) return 'yours is full';
    for (const w of with_) { if (!near(w)) return 'not here'; if (at(w)) return 'they are at one'; if ((this.lately.get(`${who} ${w}`) ?? 0) > now) return 'asked lately'; }
    const seat = (w: Who, yes: boolean): Seat => ({ who: w, in: yes, pose: 'still', face: 'plain', ready: false, wear: {} });
    this.seat({ id, who, at: now, rev: 1, until: with_.length ? now + CALL : 0, snap: 0, seats: [seat(who, true), ...with_.map((w) => seat(w, false))] });
    return '';
  }
  private stand(who: Who, k: string, o: Record<string, unknown>, now: number): string {
    const s = this.sitting(o.id, who), q = s?.seats.find((x) => x.who === who);
    if (!s || !q) return k === 'out' || k === 'no' ? '' : this.shots().some((x) => x.id === o.id && x.slots.some((y) => y.who === who)) ? '' : 'over';
    const again = (): void => { s.rev++; s.snap = 0; for (const x of s.seats) x.ready = false; }; // it is another picture now, and everybody looks at it once more
    if (k === 'no' || k === 'out') {
      if (k === 'no') this.lately.set(`${s.who} ${who}`, now + 2 * MIN);
      if (s.who === who) { this.rise(s.id); return ''; }
      if (q.in) again();
      q.in = false; q.no = true;
      this.seat(s); return '';
    }
    if (k === 'in') {
      if (q.in) return '';
      if (s.until <= now || s.snap) return 'over';
      q.in = true; again();
      this.seat(s); return '';
    }
    if (!q.in) return 'over';
    if (k === 'wait') { if (s.who !== who) return 'not yours'; s.until = 0; s.seats = s.seats.filter((x) => x.in); this.seat(s); return ''; } // no longer, with whoever is here
    if (k === 'look') {
      if (!POSES.includes(o.pose as string) || !FACES.includes(o.face as string)) return 'not like this';
      if (q.pose === o.pose && q.face === o.face) return '';
      q.pose = o.pose as string; q.face = o.face as string; q.ready = false; s.snap = 0;
      this.seat(s); return '';
    }
    if (k === 'ready' && o.on !== true) { q.ready = false; s.snap = 0; this.seat(s); return ''; }
    if (o.rev !== s.rev) return 'changed';
    const wear = wear_(o.wear);
    if (!wear) return 'not like this';
    if (k === 'snap' && s.who !== who) return 'not yours';
    if (k === 'snap' && s.snap) return ''; // pressed twice: one picture
    q.ready = true; q.wear = Object.fromEntries(Object.entries(theirs(who, wear)).filter(([, v]) => v));
    if (k === 'snap') {
      if (s.seats.some((x) => x.in && !x.ready)) { this.seat(s); return 'not all ready'; }
      s.seats = s.seats.filter((x) => x.in); s.until = 0; s.snap = now + COUNT;
    }
    this.seat(s); return '';
  }

  // ---- the wall
  private ask(who: Who, s: Shot, o: Record<string, unknown>, now: number): string {
    const a = s.ask && !s.ask.shut && s.ask.no + ASKED > now ? s.ask : null, free = (n: number): boolean => !this.shots().some((q) => q.slot === n);
    const hang = (q: Ask): string => { const all = q.yes.length === s.slots.length, up = all && free(q.slot); this.keep({ ...s, ask: up ? null : q, ...(up ? { slot: q.slot, frame: q.frame, hung: now } : {}) }); return up || !all ? '' : 'that frame is taken'; };
    if (o.k === 'hang') {
      const slot = o.slot as number, frame = o.frame as string;
      if (!Number.isInteger(slot) || slot < 1 || slot > FRAMES || !EDGES.includes(frame)) return 'not like this';
      if (s.slot) return s.slot === slot ? '' : 'it hangs already';
      if (slot === 1 && s.slots.length < 2) return 'not like this'; // the great one is for more than one
      if (a && a.by !== who) return 'asked already';
      if (!a && s.ask?.shut && s.ask.shut > now) return 'not today';
      if (!free(slot)) return 'that frame is taken';
      return hang(a ? { ...a, slot, frame } : { by: who, no: now, slot, frame, yes: [who] }); // another place on the same wall is the same question
    }
    if (o.k === 'yes' || o.k === 'us') {
      if (s.slot && o.k === 'yes') return '';
      if (!a || a.no !== o.no) return 'over';
      if (o.k === 'us') { this.keep({ ...s, ask: { ...a, yes: [], shut: now + DAY } }); return ''; }
      return a.yes.includes(who) ? '' : (hang({ ...a, yes: [...a.yes, who] }), '');
    }
    if (o.k === 'unask') { if (a && a.by !== who) return 'not yours'; if (a) this.keep({ ...s, ask: null }); return ''; }
    return 'what?';
  }

  // ---- notes
  private note(who: Who, o: Record<string, unknown>, now: number): string {
    const words = written(o.words), kind = o.kind as string, photo = typeof o.photo === 'string' ? o.photo : '', all = this.notes(now), was = all.find((n) => n.id === o.id);
    if (!words || !KINDS.includes(kind) || (kind === 'photo') !== (photo !== '')) return 'nothing we know';
    if (was) { if (was.who !== who) return 'not yours'; this.sql.exec('UPDATE notes SET words = ? WHERE id = ?', words, was.id); return ''; }
    if (this.sql.exec('SELECT id FROM notes WHERE id = ?', o.id as string).toArray().length) return 'over';
    if (photo && !this.shots().some((s) => s.id === photo && s.slot)) return 'no such picture';
    const mine = all.filter((n) => n.who === who);
    if (mine.length >= MINE) return 'three already';
    if (all.length >= NOTES) return 'the wall is full';
    if (mine.some((n) => now - n.at < SPACE)) return 'a little later';
    this.sql.exec('INSERT INTO notes (id, who, at, until, kind, photo, words) VALUES (?, ?, ?, ?, ?, ?, ?)', o.id as string, who, now, now + (kind === 'together' ? DAY : WEEK), kind, photo, words);
    return '';
  }

  // ---- from moment to moment
  /** What time does by itself, and what comes of somebody going. True if anything is otherwise now. */
  quiet(now: number, gone?: Who): boolean {
    let any = false;
    if (gone) for (const s of this.sittings()) if (s.seats.some((q) => q.who === gone && !q.no)) { this.stand(gone, 'out', { id: s.id }, now); any = true; }
    for (const s of this.sittings()) {
      if (s.snap && s.snap <= now) {
        this.rise(s.id); any = true;
        if (now - s.snap <= LATE) this.keep({ id: s.id, who: s.who, at: s.snap, v: SCENE, slots: s.seats.map(({ who, pose, face, wear }) => ({ who, pose, face, wear })), sure: s.seats.map((q) => q.who), ask: null, slot: 0, frame: 'paper', hung: 0 });
      } else if (now - s.at > LONG) { this.rise(s.id); any = true; }
    }
    if (this.sql.exec('SELECT id FROM notes WHERE until <= ?', now).toArray().length) { this.sql.exec('DELETE FROM notes WHERE until <= ?', now); any = true; }
    return any;
  }
}
/** In a copy nothing hangs and nobody has said yes: who took theirs back since then, a copy cannot know. So whatever is put back stays shut until all who are in it want it again. */
export const sealed = <R extends Record<string, unknown>>(t: string, r: R): R => (t === 'shots' ? { ...r, sure: '[]', ask: '', slot: 0, hung: 0 } : r);
/** What is wrong with it in a copy, or "". */
export function wrong(o: Record<string, unknown>): string {
  const own = (l: unknown): l is Slot[] => Array.isArray(l) && l.length > 0 && l.length <= FRIENDS.length && new Set(l.map((q) => q?.who)).size === l.length && l.every((q) => q && isFriend(q.who) && POSES.includes(q.pose) && FACES.includes(q.face) && !!wear_(q.wear));
  for (const r of (o.shots ?? []) as Record<string, string>[]) { let l: unknown; try { l = JSON.parse(r.slots); } catch { /* not that */ } if (!MARK.test(r.id) || !own(l) || !l.some((q) => q.who === r.who) || !EDGES.includes(r.frame)) return 'a picture that does not fit'; }
  for (const r of (o.notes ?? []) as Record<string, string>[]) if (!MARK.test(r.id) || !KINDS.includes(r.kind) || (r.kind === 'photo') !== (r.photo !== '') || written(r.words) !== r.words || !r.words) return 'a note that does not fit';
  return '';
}
