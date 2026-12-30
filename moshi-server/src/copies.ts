// Copies of the whole island in a store of their own. A copy counts only when it has been read back and is the same, letter for letter:
// it is written under a name nothing else has, read back, and then a small slip `proved/<its name>` says so. Without its slip it is no copy,
// so a night that goes wrong half way neither looks well nor lies over an earlier one. (Copies from before there were slips carry no `sha` and still count.)
import { whole } from './books.ts';

export const KEPT = 60, LEAST = 30; // days a night's copy stays; and so many of the newest stay however old they are
const NIGHT = 86_400_000;
export type Copy = { name: string; at: number; size: number; books: number };

const sum = async (s: string) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s)))].map((b) => b.toString(16).padStart(2, '0')).join('');

const JSON_ = { contentType: 'application/json' }, SLIP = 'proved/', TROUBLE = 'trouble/last.json';

export async function keep(box: R2Bucket, name: string, text: string): Promise<Copy> {
  const island = JSON.parse(text) as { books: unknown[]; olds: unknown[] }, why = whole(island);
  if (why) throw new Error(`the copy is not whole: ${why}`);
  const mark = await sum(text), books = island.books.length;
  let file = `${name}.json`;
  for (let n = 2; await box.head(file); n++) file = `${name}-${n}.json`; // a second one of the same night goes beside the first
  try {
    await box.put(file, text, { httpMetadata: JSON_, customMetadata: { books: String(books), olds: String(island.olds.length), sha: mark } });
    const back = await box.get(file), read = back && (await back.text());
    if (!back || read === null || (await sum(read)) !== mark) throw new Error('what was read back is not what was written');
    await box.put(SLIP + file, JSON.stringify({ sha: mark, size: back.size, books }), { httpMetadata: JSON_, customMetadata: { books: String(books), sha: mark } });
    return { name: file, at: back.uploaded.getTime(), size: back.size, books };
  } catch (e) {
    await box.delete([SLIP + file, file]).catch(() => {}); // best left tidy; should even this fail, it has no slip and does not count
    throw e;
  }
}
/** A night that could not be copied is written down, for the owner to see. The reason only, nothing of the island. */
export async function failed(box: R2Bucket, at: number, why: string): Promise<void> {
  await box.put(TROUBLE, JSON.stringify({ at, why: why.slice(0, 200) }), { httpMetadata: JSON_ }).catch(() => {});
}
/** Only copies made by night are ever thrown out: the proved ones when both old and not among the newest, the others when they are old. */
export async function prune(box: R2Bucket, now: number): Promise<number> {
  const all = await all_(box), good = all.filter((o) => o.good), old = [...good.slice(LEAST), ...all.filter((o) => !o.good)].filter((o) => now - o.at > KEPT * NIGHT);
  for (let i = 0; i < old.length; i += 400) await box.delete(old.slice(i, i + 400).flatMap((o) => [o.name, SLIP + o.name]));
  return old.length;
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
async function all_(box: R2Bucket): Promise<(Copy & { good: boolean })[]> {
  const slips = new Map((await list(box, SLIP + 'nightly/')).map((o) => [o.key.slice(SLIP.length), o.customMetadata?.sha]));
  return (await list(box, 'nightly/')).map((o) => ({ name: o.key, at: Date.parse(o.key.slice(8, 18)) || o.uploaded.getTime(), size: o.size, books: Number(o.customMetadata?.books ?? -1), good: !o.customMetadata?.sha || slips.get(o.key) === o.customMetadata.sha, up: o.uploaded.getTime() }))
    .sort((a, b) => b.at - a.at || b.up - a.up);
}
/** Those that count. */
export async function nights(box: R2Bucket): Promise<Copy[]> { return (await all_(box)).filter((o) => o.good).map(({ name, at, size, books }) => ({ name, at, size, books })); }
/** What the owner is told: when the last good copy was made, whether anything is wrong, and the last time one could not be made. */
export async function health(box: R2Bucket | undefined, now: number): Promise<{ last: string; at: number; books: number; count: number; wrong: '' | 'no bucket' | 'none yet' | 'late' | 'fewer' | 'failed' | 'unreadable'; failed?: { at: number; why: string } }> {
  const none = { last: '', at: 0, books: 0, count: 0 };
  if (!box) return { ...none, wrong: 'no bucket' };
  try {
    const l = await nights(box);
    const bad = await box.get(TROUBLE).then((o) => o?.json<{ at: number; why: string }>()).catch(() => undefined), more = bad ? { failed: { at: Number(bad.at), why: String(bad.why) } } : {};
    if (!l.length) return { ...none, wrong: bad ? 'failed' : 'none yet', ...more };
    const [a, b] = l, made = (await box.head(a.name))?.uploaded.getTime() ?? 0;
    return { last: a.name, at: made, books: a.books, count: l.length, wrong: now - made > 26 * 3_600_000 ? 'late' : bad && bad.at > made ? 'failed' : b && a.books >= 0 && a.books < b.books ? 'fewer' : '', ...more };
  } catch { return { ...none, wrong: 'unreadable' }; }
}
