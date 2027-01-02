// What has truly come of a resident's own doings, where everybody can see it: as yet only the quiet cup of the tea house (design paper 54). One for the whole island.
// As with town.ts nothing goes by the clock alone. A line is written when a game that stands on the island says that it has been, there and now, and that could be so:
// the hour of it, rain by the island's own sky, what has to come before it, and one step a day. While nobody is here nothing happens, and there is nothing to be made up for.
// Who was there and saw it is not written down here. That is on each friend's own page.
import { dayOf } from './ledger.ts';

export const TABLES = `CREATE TABLE IF NOT EXISTS lived (id TEXT PRIMARY KEY, r INTEGER NOT NULL);`;
export const COLUMNS: Record<string, string[]> = { lived: ['id', 'r'] };
export const KEYS: Record<string, string[]> = { lived: ['id'] };
export const ROUND = 3_600_000, DAY = 1980; // a day of the sky, and how many seconds of it are day: as in the game
export const VISIT = [200, 1060]; // 뚜깡 is at the tea house between these, in two of three hours with rain. The same as in godot/hush.gd
/** after: what must have been; never: what must not; when: a visit, any rainy day, or any time at all. */
const STEPS: Record<string, { after: string[]; never: string[]; when: 'visit' | 'rain' | 'any' }> = {
  'hush.heard': { after: [], never: [], when: 'visit' }, // she has heard it with her own ears
  'hush.made': { after: ['hush.heard'], never: [], when: 'any' }, // the coaster stands still, in the forge
  'hush.try': { after: [], never: ['hush.set'], when: 'rain' }, // 차롱 tries a cloth by herself
  'hush.cloth': { after: ['hush.try'], never: ['hush.set'], when: 'rain' }, // and folds it: that will do
  'hush.set': { after: ['hush.made'], never: ['hush.cloth'], when: 'visit' }, // it lies under her cup
  'hush.back': { after: ['hush.made', 'hush.cloth'], never: [], when: 'visit' }, // or is given back with thanks
};
export const roundOf = (now: number): number => Math.floor(now / ROUND);
/** Rain at that hour: the same dice as Net.sky in the game. */
export function rains(now: number): boolean {
  const k = new Date(now + 9 * 3_600_000), m = k.getUTCMonth() + 1, d = k.getUTCDate(), h = k.getUTCHours();
  if (m === 8 && d >= 10 && d <= 16 && [12, 20, 21].includes(h)) return false;
  return ![12, 1, 2].includes(m) && Math.floor((roundOf(now) * 1103515245 + 12345) / 256) % 100 >= 78;
}
export type State = { r: number; facts: Record<string, number> };

export class Life {
  sql: SqlStorage;
  constructor(sql: SqlStorage) { this.sql = sql; sql.exec(TABLES); }
  state(now: number): State {
    return { r: roundOf(now), facts: Object.fromEntries(this.sql.exec<{ id: string; r: number }>('SELECT id, r FROM lived ORDER BY r').toArray().map((f) => [f.id, f.r])) };
  }
  /** "" when it stands written, whoever says so how often; or why not. */
  do(q: Record<string, unknown>, now: number): string {
    const { r, id } = q as { r: number; id: string }, s = typeof id === 'string' && Object.hasOwn(STEPS, id) ? STEPS[id] : null, { facts } = this.state(now);
    if (!s) return 'nothing we know';
    if (Object.hasOwn(facts, id)) return '';
    const u = (now - r * ROUND) / 1000;
    if (!Number.isInteger(r) || r !== roundOf(now)) return 'not the hour';
    if (s.when !== 'any' && (u > DAY || !rains(now))) return 'no rain';
    if (s.when === 'visit' && (r % 3 === 0 || u < VISIT[0] || u > VISIT[1] + 30)) return 'not the hour';
    if (s.after.some((k) => !(k in facts))) return 'not before the one before';
    if (s.never.some((k) => k in facts)) return 'it went another way';
    if (Object.values(facts).some((n) => dayOf(n * ROUND) >= dayOf(r * ROUND))) return 'one a day';
    this.sql.exec('INSERT INTO lived (id, r) VALUES (?, ?)', id, r);
    return '';
  }
}
/** What is wrong with it in a copy, or "". A copy from before there was one has none of it, and that is well. */
export function wrong(o: Record<string, unknown>): string {
  const l = (o.lived ?? []) as { id: string; r: number }[], at = new Map(l.map((f) => [f.id, f.r]));
  if (l.some((f) => !Object.hasOwn(STEPS, String(f.id)) || !Number.isInteger(f.r) || f.r < 0)) return 'something nobody lived';
  if (new Set(l.map((f) => dayOf(f.r * ROUND))).size !== l.length) return 'two steps on one day';
  return l.some((f) => STEPS[f.id].after.some((k) => !at.has(k) || at.get(k)! >= f.r) || STEPS[f.id].never.some((k) => at.has(k) && at.get(k)! < f.r)) ? 'a step without the one before' : '';
}
