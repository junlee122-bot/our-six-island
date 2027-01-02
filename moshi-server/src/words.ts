// What the game and the island say to each other, and what is let through.
// Nothing a game sends is passed on as it came: every message is taken apart
// here and put together again from the parts we know.

/** Raised when an older game could no longer be understood. */
export const VERSION = 2;
export const OLDEST = 1;
/** From here on a game knows that not everybody lives on every island. An older one would show them all at home, so it stays out of an island that begins with a few. */
export const KNOWS_HOMES = 2;

export const FRIENDS = ['seungjun', 'dowon', 'gangjae', 'minseo', 'minjae', 'jaemin', 'hohyeon', 'yuchan', 'chaerin'] as const;
export type Who = (typeof FRIENDS)[number];
export const NAMES: Record<Who, string> = { seungjun: '승준', dowon: '도원', gangjae: '강재', minseo: '민서', minjae: '민재', jaemin: '유하', hohyeon: '호현', yuchan: '유찬', chaerin: '채린' };
export const isFriend = (v: unknown): v is Who => typeof v === 'string' && (FRIENDS as readonly string[]).includes(v);

/** Longest message, in characters, and longest thing said. */
export const MOST = 1200;
export const SAY = 80;

/** Where: x, y, z, which way, how fast; `s` is the sender's own clock in ms. */
export type At = { p: [number, number, number, number, number]; s: number };
/** What they are doing, as far as others can see it. */
export type As = Record<string, string | number | boolean>;
export type Wear = Record<string, string>;
/** How good their line is: ms there and back, the worst of late, times it was laid anew, pictures a second. Only the owner sees it. */
export type How = { ms: number; worst: number; again: number; fps: number };
export type ChatEvent =
  | { t: 'chat_ready' }
  | { t: 'typing'; on: boolean }
  | { t: 'invalid_chat'; id: number }
  | { t: 'chat'; id: number; scope: 'near' | 'island' | 'whisper'; text: string; to?: Who; feel?: string };

export type Heard = ChatEvent | { t: 'how'; how: How } | { t: 'at'; at: At; room?: string } | { t: 'as'; as: As } | { t: 'wear'; wear: Wear } | { t: 'say'; text: string } | { t: 'call' };

const num = (v: unknown, most: number): number | null => (typeof v === 'number' && Number.isFinite(v) && Math.abs(v) <= most ? Math.round(v * 1000) / 1000 : null);
const word = (v: unknown): string | null => (typeof v === 'string' && /^[a-z0-9_:-]{0,24}$/i.test(v) ? v : null);

const WORDS = ['act', 'pose', 'clip', 'feel', 'tool', 'carry', 'food', 'pot'];
const NUMBERS: Record<string, number> = { seat: 4, bed: 4, n: 1e9, wet: 2 };
const FLAGS = ['cup', 'soot', 'hop', 'low', 'sneak', 'off'];
const SLOTS = ['top', 'bottom', 'shoes', 'hair', 'dye', 'tips', 'brolly', 'glasses', 'sew', 'cap', 'bag'];
/** A colour of hair that is one friend's own. */
const ONLY: Record<string, string> = { dowon_miku: 'dowon' };
export const theirs = (who: string, w: Wear): Wear => { for (const k of ['dye', 'tips']) if ((ONLY[w[k]] ?? who) !== who) w[k] = ''; return w; };

export function as_(v: unknown): As | null {
  if (!v || typeof v !== 'object' || Array.isArray(v)) return null;
  const from = v as Record<string, unknown>, o: As = {};
  for (const k of WORDS) if (from[k] !== undefined) { const w = word(from[k]); if (w === null) return null; if (w) o[k] = w; }
  for (const k in NUMBERS) if (from[k] !== undefined) { const n = num(from[k], NUMBERS[k]); if (n === null) return null; if (n) o[k] = n; }
  for (const k of FLAGS) if (from[k] === true) o[k] = true;
  return o;
}
export function wear_(v: unknown): Wear | null {
  if (!v || typeof v !== 'object' || Array.isArray(v)) return null;
  const from = v as Record<string, unknown>, o: Wear = {};
  for (const k of SLOTS) if (from[k] !== undefined) { const w = word(from[k]); if (w === null) return null; o[k] = w; }
  return o;
}
/** One line, without anything that is not written or seen. */
const oneLine = (s: string): string => s.normalize('NFC').replace(/[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]/gu, (c) => (c === '\u200d' ? c : ' ')).replace(/\s+/gu, ' ').trim();
export const tidy = (s: string): string => Array.from(oneLine(s)).slice(0, SAY).join('');

const FEEL = ['laugh', 'sad', 'wow', 'thanks', 'wave', 'question', 'sleep', 'heart'];
function chat(m: Record<string, unknown>): ChatEvent {
  const { id, scope, to, feel } = m;
  if (typeof id !== 'number' || !Number.isSafeInteger(id) || id <= 0) return { t: 'invalid_chat', id: 0 };
  const invalid = { t: 'invalid_chat', id } as const;
  const text = typeof m.text === 'string' ? oneLine(m.text) : '';
  if (!/[^\p{Cf}\p{M}\s]/u.test(text) || /\p{Cs}/u.test(text) || Array.from(text).length > SAY) return invalid;
  if (scope === 'whisper') return isFriend(to) ? { t: 'chat', id, scope, text, to } : invalid;
  if (to !== undefined || (scope !== 'near' && scope !== 'island')) return invalid;
  const mood = scope === 'near' && typeof feel === 'string' && FEEL.includes(feel) ? { feel } : {};
  return { t: 'chat', id, scope, text, ...mood };
}

export function hear(raw: string): Heard | null {
  if (raw.length > MOST) return null;
  let m: Record<string, unknown>;
  try { m = JSON.parse(raw); } catch { return null; }
  if (!m || typeof m !== 'object') return null;
  switch (m.t) {
    case 'at': {
      if (!Array.isArray(m.p) || m.p.length !== 5) return null;
      const p = m.p.map((v, i) => num(v, [20000, 500, 20000, 1000, 20][i])), s = num(m.s, 1e13);
      const place = typeof m.room === 'string' && /^[a-z0-9_:-]{1,64}$/i.test(m.room) ? { room: m.room } : {};
      return s === null || p.includes(null) ? null : { t: 'at', at: { p: p as At['p'], s }, ...place };
    }
    case 'as': { const as = as_(m.as); return as && { t: 'as', as }; }
    case 'wear': { const wear = wear_(m.wear); return wear && { t: 'wear', wear }; }
    case 'how': { const [ms, worst, again, fps] = [m.ms, m.worst, m.again, m.fps].map((v) => num(v, 1e6)); return ms === null || worst === null || again === null || fps === null ? null : { t: 'how', how: { ms, worst, again, fps } }; }
    case 'call': return { t: 'call' }; // the bell of the hall
    case 'chat_ready': return { t: 'chat_ready' };
    case 'chat': return chat(m);
    case 'typing': return typeof m.on === 'boolean' && m.to === undefined && (m.scope === undefined || m.scope === 'near') ? { t: 'typing', on: m.on } : null;
    // Never reinterpret a targeted packet as an island-wide legacy message.
    case 'say': { if (m.scope !== undefined || m.to !== undefined || m.id !== undefined) return null; const text = typeof m.text === 'string' ? tidy(m.text) : ''; return text ? { t: 'say', text } : null; }
  }
  return null;
}
