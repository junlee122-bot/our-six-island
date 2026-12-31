// A word that is good for fetching parcels and for nothing else, for two hours. The island writes it; the place where the parcels lie (moshi-patch/) reads it.
// Both know one secret (PASS_KEY), and neither asks the other: the parcels never go through the island, and that place knows no friend, no key and no page.
export const LIFE = 2 * 60 * 60_000;
const b64 = (d: ArrayBuffer): string => btoa(String.fromCharCode(...new Uint8Array(d))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
const mark = async (secret: string, said: string): Promise<ArrayBuffer> => crypto.subtle.sign('HMAC', await crypto.subtle.importKey('raw', new TextEncoder().encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']), new TextEncoder().encode(said));
const said = (stage: string, until: number): string => `moshi-parcels:${stage}:${until}`; // whose it is stands nowhere in it
export const long = (secret: string | undefined): secret is string => typeof secret === 'string' && secret.length >= 32;
export async function give(secret: string, stage: string, now: number): Promise<{ pass: string; until: number }> {
  const until = Math.floor((now + LIFE) / 1000);
  return { pass: `${until}.${b64(await mark(secret, said(stage, until)))}`, until };
}
/** Good here and now? Compared in the same time wherever it is wrong. */
export async function good(secret: string, stage: string, pass: string, now: number): Promise<boolean> {
  const m = /^(\d{10})\.([\w-]{43})$/.exec(pass);
  if (!m || Number(m[1]) * 1000 <= now || Number(m[1]) * 1000 > now + LIFE + 60_000) return false;
  const ours = b64(await mark(secret, said(stage, Number(m[1])))), theirs = m[2] as string;
  let d = 0; for (let i = 0; i < ours.length; i++) d |= ours.charCodeAt(i) ^ theirs.charCodeAt(i);
  return d === 0;
}
