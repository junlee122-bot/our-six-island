// Copies of the whole island in a store of their own. A copy counts only when it has been read back and is the same, letter for letter.
import { whole } from './books.ts';

export const KEPT = 60, LEAST = 30; // days a night's copy stays; and so many of the newest stay however old they are
const NIGHT = 86_400_000;
export type Copy = { name: string; at: number; size: number; books: number };

const sum = async (s: string) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s)))].map((b) => b.toString(16).padStart(2, '0')).join('');

export async function keep(box: R2Bucket, name: string, text: string): Promise<Copy> {
  const island = JSON.parse(text) as { books: unknown[]; olds: unknown[] }, why = whole(island);
  if (why) throw new Error(`the copy is not whole: ${why}`);
  const mark = await sum(text), file = `${name}.json`, trial = `trying/${file}`;
  const lay = async (at: string) => { // written, read back, and out again at once when it is not the same: nothing unproved keeps a copy's name
    await box.put(at, text, { httpMetadata: { contentType: 'application/json' }, customMetadata: { books: String(island.books.length), olds: String(island.olds.length), sha: mark } });
    const back = await box.get(at), read = back && (await back.text());
    if (!back || read === null || (await sum(read)) !== mark) { await box.delete(at).catch(() => {}); throw new Error('what was read back is not what was written'); }
    return back;
  };
  await lay(trial); // under another name first, so that a night that goes wrong never lies over a good one
  const back = await lay(file);
  await box.delete(trial).catch(() => {});
  return { name: file, at: back.uploaded.getTime(), size: back.size, books: island.books.length };
}
/** Only copies made by night are ever thrown out, and only those that are both old and not among the newest. */
export async function prune(box: R2Bucket, now: number): Promise<number> {
  const all = await nights(box), old = all.slice(LEAST).filter((o) => now - o.at > KEPT * NIGHT);
  for (let i = 0; i < old.length; i += 500) await box.delete(old.slice(i, i + 500).map((o) => o.name));
  return old.length;
}
/** The newest first. The day is in the name; how it got there does not matter. */
export async function nights(box: R2Bucket): Promise<Copy[]> {
  const l: Copy[] = [];
  for (let cursor: string | undefined, more = true; more; ) {
    const r: R2Objects = await box.list({ prefix: 'nightly/', cursor, include: ['customMetadata'] } as R2ListOptions); // the types do not know `include` yet
    l.push(...r.objects.map((o) => ({ name: o.key, at: Date.parse(o.key.slice(8, 18)) || o.uploaded.getTime(), size: o.size, books: Number(o.customMetadata?.books ?? -1) })));
    more = r.truncated; cursor = r.truncated ? r.cursor : undefined;
  }
  return l.sort((a, b) => b.at - a.at);
}
/** What the owner is told: when the last night's copy was made, and whether anything is wrong with it. */
export async function health(box: R2Bucket | undefined, now: number): Promise<{ last: string; at: number; books: number; count: number; wrong: '' | 'no bucket' | 'none yet' | 'late' | 'fewer' | 'unreadable' }> {
  const none = { last: '', at: 0, books: 0, count: 0 };
  if (!box) return { ...none, wrong: 'no bucket' };
  try {
    const l = await nights(box);
    if (!l.length) return { ...none, wrong: 'none yet' };
    const [a, b] = l, made = (await box.head(a.name))?.uploaded.getTime() ?? 0;
    return { last: a.name, at: made, books: a.books, count: l.length, wrong: now - made > 26 * 3_600_000 ? 'late' : b && a.books >= 0 && a.books < b.books ? 'fewer' : '' };
  } catch { return { ...none, wrong: 'unreadable' }; }
}
