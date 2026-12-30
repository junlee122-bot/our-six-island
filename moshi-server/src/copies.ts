// Copies of the whole island in a store of their own. A copy counts only when it has been read back and is the same, letter for letter.
//   nightly/2026-01-01-3f9a1c2b.json          the copy. Every try has a name of its own, so two at once never touch each other's
//   proved/nightly/2026-01-01-3f9a1c2b.json   a small slip: this one was read back and is right. Without its slip a copy does not count
//   trouble/last.json                         the last time none could be made
// Older islands left copies without a slip: at first without any mark (nightly/<day>.json), later with a `sha` and still no slip. A night that broke
// off half way looks just like the second kind. So nobody guesses: whatever has no slip is never thrown out, and vouch() reads it, and gives a slip
// only to what is whole and says what it said when it was written. The copies themselves are never written to again.
import { whole } from './books.ts';

export const KEPT = 60, LEAST = 30; // a night's copy stays so many days; and the newest so many nights stay however old they are
const NIGHT = 86_400_000, HOUR = 3_600_000, JSON_ = { contentType: 'application/json' }, SLIP = 'proved/', TROUBLE = 'trouble/last.json', FORM = '2';
export type Copy = { name: string; at: number; size: number; books: number };
type Leaf = Copy & { day: string; up: number; sha: string; good: boolean };

const sum = async (s: string) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s)))].map((b) => b.toString(16).padStart(2, '0')).join('');
const slip = (box: R2Bucket, file: string, sha: string, size: number, books: number) => box.put(SLIP + file, JSON.stringify({ form: FORM, sha, size, books }), { httpMetadata: JSON_, customMetadata: { form: FORM, sha, size: String(size), books: String(books) } });

export async function keep(box: R2Bucket, name: string, text: string): Promise<Copy> {
  const island = JSON.parse(text) as { books: unknown[]; olds: unknown[] }, why = whole(island);
  if (why) throw new Error(`the copy is not whole: ${why}`);
  const sha = await sum(text), books = island.books.length, file = `${name}-${crypto.randomUUID().slice(0, 8)}.json`;
  try {
    await box.put(file, text, { httpMetadata: JSON_, customMetadata: { form: FORM, books: String(books), olds: String(island.olds.length), sha } });
    const back = await box.get(file), read = back && (await back.text());
    if (!back || read === null || (await sum(read)) !== sha) throw new Error('what was read back is not what was written');
    await slip(box, file, sha, back.size, books);
    return { name: file, at: back.uploaded.getTime(), size: back.size, books };
  } catch (e) {
    await box.delete([SLIP + file, file]).catch(() => {}); // only its own; should even this fail, it has no slip and does not count
    throw e;
  }
}
/** A night that could not be copied is written down, for the owner to see. The reason only, nothing of the island. */
export async function failed(box: R2Bucket, at: number, why: string): Promise<void> {
  await box.put(TROUBLE, JSON.stringify({ at, why: why.slice(0, 200) }), { httpMetadata: JSON_ }).catch(() => {});
}

const list = async (box: R2Bucket, prefix: string): Promise<R2Object[]> => {
  const l: R2Object[] = [];
  for (let cursor: string | undefined, more = true; more; ) {
    const r: R2Objects = await box.list({ prefix, cursor, include: ['customMetadata'] } as R2ListOptions); // the types do not know `include` yet
    l.push(...r.objects); more = r.truncated; cursor = r.truncated ? r.cursor : undefined;
  }
  return l;
};
/** The newest first. The day is in the name; how it got there does not matter. */
async function leaves(box: R2Bucket): Promise<Leaf[]> {
  const slips = new Map((await list(box, SLIP + 'nightly/')).map((o) => [o.key.slice(SLIP.length), o.customMetadata ?? {}]));
  return (await list(box, 'nightly/')).map((o) => {
    const day = o.key.slice(8, 18), sha = o.customMetadata?.sha ?? '', s = slips.get(o.key), up = o.uploaded.getTime();
    return { name: o.key, day, at: Date.parse(day) || up, up, sha, size: o.size, books: Number(s?.books ?? o.customMetadata?.books ?? -1), good: !!s && (!sha || s.sha === sha) && (!s.size || Number(s.size) === o.size) };
  }).sort((a, b) => b.at - a.at || b.up - a.up);
}
/** Those that count. */
export async function nights(box: R2Bucket): Promise<Copy[]> { return (await leaves(box)).filter((o) => o.good).map(({ name, at, size, books }) => ({ name, at, size, books })); }

/** Reads the older copies that nobody has vouched for yet, a few at a time. The whole ones get their slip; the others stay as they are and are told of. */
export async function vouch(box: R2Bucket, now: number, most = 20): Promise<{ good: string[]; doubtful: { name: string; why: string }[]; left: number }> {
  const l = (await leaves(box)).filter((o) => !o.good && now - o.up > HOUR), good: string[] = [], doubtful: { name: string; why: string }[] = []; // the last hour's may still be on its way
  for (const o of l.slice(0, most)) {
    let why = '', text = '', books = 0;
    try {
      text = (await (await box.get(o.name))?.text()) ?? '';
      const d = JSON.parse(text) as { books: unknown[] };
      why = whole(d) || (o.sha && (await sum(text)) !== o.sha ? 'not what was written' : '');
      if (!why) books = d.books.length;
    } catch (e) { why = e instanceof SyntaxError ? 'breaks off' : 'could not be read'; }
    if (!why) try { await slip(box, o.name, await sum(text), o.size, books); good.push(o.name); continue; } catch { why = 'the slip could not be written'; }
    doubtful.push({ name: o.name, why });
  }
  return { good, doubtful, left: Math.max(0, l.length - most) };
}
/** Only what was made by night and is proved is ever thrown out, and only when it is both old and not of the newest nights. What nobody vouched for stays. */
export async function prune(box: R2Bucket, now: number): Promise<number> {
  const good = (await leaves(box)).filter((o) => o.good), newest = new Set([...new Set(good.map((o) => o.day))].slice(0, LEAST)), old = good.filter((o) => !newest.has(o.day) && now - o.at > KEPT * NIGHT);
  for (let i = 0; i < old.length; i += 400) await box.delete(old.slice(i, i + 400).flatMap((o) => [o.name, SLIP + o.name]));
  return old.length;
}
/** What the owner is told: when the last good copy was made, whether anything is wrong, the last time one could not be made, and how many older ones are not looked through. */
export async function health(box: R2Bucket | undefined, now: number): Promise<{ last: string; at: number; books: number; count: number; unsure: number; wrong: '' | 'no bucket' | 'none yet' | 'late' | 'fewer' | 'failed' | 'unsure' | 'unreadable'; failed?: { at: number; why: string } }> {
  const none = { last: '', at: 0, books: 0, count: 0, unsure: 0 };
  if (!box) return { ...none, wrong: 'no bucket' };
  try {
    const all = await leaves(box), l = all.filter((o) => o.good), unsure = all.filter((o) => !o.good && now - o.up > HOUR).length;
    const bad = await box.get(TROUBLE).then((o) => o?.json<{ at: number; why: string }>()).catch(() => undefined), more = { unsure, ...(bad ? { failed: { at: Number(bad.at), why: String(bad.why) } } : {}) };
    if (!l.length) return { ...none, ...more, wrong: bad ? 'failed' : unsure ? 'unsure' : 'none yet' };
    const [a, b] = l;
    return { last: a.name, at: a.up, books: a.books, count: l.length, ...more, wrong: now - a.up > 26 * HOUR ? 'late' : bad && bad.at > a.up ? 'failed' : b && a.books < b.books ? 'fewer' : '' };
  } catch { return { ...none, wrong: 'unreadable' }; }
}
