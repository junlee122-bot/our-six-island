// Invitations and keys. Only their fingerprints are ever kept.

/** No 0/O, 1/I/L, U/V: nothing that is misread aloud or on a small screen. */
const LETTERS = '23456789ABCDEFGHJKMNPQRSTWXYZ'; // 29 of them
export const CODE = 12;

/** Twelve letters in threes of four, about 58 bits. */
export function newCode(): string {
  let s = '';
  while (s.length < CODE) for (const b of crypto.getRandomValues(new Uint8Array(24))) if (b < 232 && s.length < CODE) s += LETTERS[b % 29]; // 232 = 8 * 29: every letter equally likely
  return s;
}
export const spoken = (code: string): string => code.replace(/(.{4})(?=.)/g, '$1-');
/** As typed: small letters, spaces and dashes do not matter. */
export function readCode(v: unknown): string | null {
  if (typeof v !== 'string' || v.length > 40) return null;
  const s = v.toUpperCase().replace(/[\s-]/g, '');
  return new RegExp(`^[${LETTERS}]{${CODE}}$`).test(s) ? s : null;
}
export function newKey(): string {
  return btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(32)))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}
export async function print(kind: 'code' | 'key' | 'from', s: string): Promise<string> {
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(`moshi:${kind}:${s}`));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, '0')).join('');
}
export const bearer = (req: Request): string => /^Bearer ([A-Za-z0-9_\-.~+/=]{8,200})$/.exec(req.headers.get('authorization') ?? '')?.[1] ?? '';
/** The same time whether the first letter is wrong or the last. */
export async function same(a: string, b: string): Promise<boolean> {
  const [x, y] = await Promise.all([print('key', a), print('key', b)]);
  let d = 0; for (let i = 0; i < x.length; i++) d |= x.charCodeAt(i) ^ y.charCodeAt(i);
  return d === 0;
}
