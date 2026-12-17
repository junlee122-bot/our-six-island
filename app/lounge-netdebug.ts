// Hidden network overlay (server M2.1): `?netdebug=1` (kept in localStorage,
// `?netdebug=0` clears it). Pure: no React, no Supabase import, so the room
// and the socket can feed it and tests can read it.
//
// Shown (lounge-netdebug-overlay.tsx): how this page talks to the village
// (socket / Cloudflare HTTP / old server), the median server round trip
// (socket ping–pong while the overlay is on; else request answers), how many
// friend positions arrive per second, and the scenes' interpolation delay.

export const NETDEBUG_KEY = 'bumtadew-netdebug';

export type NetMode = 'socket' | 'cf-http' | 'supabase' | 'offline';

const KEEP = 31;

function push(list: number[], v: number) {
  if (!Number.isFinite(v) || v < 0) return;
  list.push(v);
  if (list.length > KEEP) list.splice(0, list.length - KEEP);
}

export function median(list: readonly number[]): number | null {
  if (!list.length) return null;
  const s = [...list].sort((a, b) => a - b);
  const m = s.length >> 1;
  return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2;
}

export const netStats = {
  /** Socket ping–pong round trips (ms; the runtime answers without waking the object). */
  pings: [] as number[],
  /** Request → answer times (ms), per path; includes server work. */
  socketAnswers: [] as number[],
  httpAnswers: [] as number[],
  /** Set by the room: how this page reaches the village now. */
  mode: (() => 'offline') as () => NetMode,
  ping(ms: number) {
    push(this.pings, ms);
  },
  answer(ms: number, via: 'socket' | 'http') {
    push(via === 'socket' ? this.socketAnswers : this.httpAnswers, ms);
  },
  /** The best round-trip figure we have and where it came from. */
  rtt(): { ms: number | null; from: 'ping' | 'socket' | 'http' | null } {
    if (this.pings.length) return { ms: median(this.pings), from: 'ping' };
    if (this.socketAnswers.length) return { ms: median(this.socketAnswers), from: 'socket' };
    if (this.httpAnswers.length) return { ms: median(this.httpAnswers), from: 'http' };
    return { ms: null, from: null };
  },
};

/**
 * Whether the overlay is on. `?netdebug=1|0` switches it and is remembered;
 * otherwise the remembered value (default off).
 */
export function netDebugOn(search: string, storage: Pick<Storage, 'getItem' | 'setItem' | 'removeItem'> | null): boolean {
  let q: string | null = null;
  try {
    q = new URLSearchParams(search).get('netdebug');
  } catch {}
  try {
    if (q === '1' || q === 'on') storage?.setItem(NETDEBUG_KEY, '1');
    else if (q === '0' || q === 'off') storage?.removeItem(NETDEBUG_KEY);
    return storage?.getItem(NETDEBUG_KEY) === '1' || q === '1' || q === 'on';
  } catch {
    return q === '1' || q === 'on';
  }
}

let cached: boolean | null = null;
/** Same, for this page (read once). */
export function netDebugEnabled(): boolean {
  if (cached !== null) return cached;
  if (typeof window === 'undefined') return (cached = false);
  let storage: Storage | null = null;
  try {
    storage = window.localStorage;
  } catch {}
  return (cached = netDebugOn(window.location?.search ?? '', storage));
}
