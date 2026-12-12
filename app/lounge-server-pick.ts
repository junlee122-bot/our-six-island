// Which game server hohyeon-api calls go to (server migration M1–M3,
// handover/design/server-migration-cloudflare-2026-12.md). Pure, so Node
// tests can drive it; lounge-auth.ts feeds it localStorage and the URL.
//
// - Default: the Supabase function (nothing stored).
// - localStorage 'bumtadew-server' = 'cf' (the deployed Worker) or a Worker /
//   localhost URL; ?server=cf|<url>|off sets or clears it.
// - Fallback: when the Cloudflare server fails FALLBACK_AFTER times in a row
//   (cannot connect, unreadable answer, 5xx other than a JSON 503), this page
//   goes back to Supabase until it reloads. Both servers write the same world
//   row with revision CAS, so a retry that lands on the other one is safe.

export const SERVER_KEY = 'bumtadew-server';
export const FALLBACK_AFTER = 3;
const ALLOWED = /^https:\/\/[a-z0-9.-]+\.workers\.dev$|^http:\/\/(localhost|127\.0\.0\.1):\d+$/;

type Store = { getItem(k: string): string | null; setItem(k: string, v: string): void; removeItem(k: string): void };

/** The Worker URL chosen by the hidden switch, or '' for Supabase. */
export function chosenServer(cfUrl: string, search: string, store: Store | null): string {
  if (!store) return '';
  const q = new URLSearchParams(search).get('server');
  if (q === 'off') store.removeItem(SERVER_KEY);
  else if (q) store.setItem(SERVER_KEY, q);
  const v = store.getItem(SERVER_KEY);
  const url = v === 'cf' ? cfUrl : (v ?? '');
  return ALLOWED.test(url) ? url : '';
}

/** Consecutive Cloudflare failures; trips once per page (no flapping back and forth). */
export class ServerFallback {
  failures = 0;
  tripped = false;
  private onTrip: () => void;
  constructor(onTrip: () => void = () => {}) {
    this.onTrip = onTrip;
  }
  /** Network failure, unreadable body, or a 5xx without a JSON error (1027, 502…). */
  static isOutage(r: { network?: boolean; status?: number; json?: boolean }) {
    if (r.network) return true;
    if (!r.json) return true;
    return r.status === 500 || r.status === 502 || r.status === 504;
  }
  note(outage: boolean) {
    if (this.tripped) return;
    if (!outage) {
      this.failures = 0;
      return;
    }
    if (++this.failures >= FALLBACK_AFTER) {
      this.tripped = true;
      this.onTrip();
    }
  }
}
