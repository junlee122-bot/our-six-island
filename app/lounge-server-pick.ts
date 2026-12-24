// Both APIs use the same world row and command receipts. Only the configured
// Worker may receive a session token on a deployed client.
// v2 since the Cloudflare cutover: an 'off' stored during the M1/M2 trial
// (testers were told to use ?server=off to go back) must not pin a player to
// the Supabase fallback now that the Worker is the default.
export const SERVER_KEY = 'bumtadew-server-v2';
export const FALLBACK_AFTER = 2;
const LOOPBACK = /^http:\/\/(localhost|127\.0\.0\.1):\d+$/;
type Store = Pick<Storage, 'getItem' | 'setItem'>;

/** Cloudflare by default. ?server=off and ?server=cf remember an explicit choice. */
export function chosenServer(cfUrl: string, search: string, store: Store | null, hostname = ''): string {
  const q = new URLSearchParams(search).get('server');
  const local = hostname === 'localhost' || hostname === '127.0.0.1';
  const allowed = (v: string | null) => v === 'cf' || v === 'off' || (local && !!v && LOOPBACK.test(v));
  let value: string | null = null;
  if (allowed(q)) {
    value = q;
    try { store?.setItem(SERVER_KEY, q!); } catch { /* still honor this URL */ }
  } else {
    try { value = store?.getItem(SERVER_KEY) ?? null; } catch { /* disabled storage */ }
  }
  if (value === 'off') return '';
  return local && value && LOOPBACK.test(value) ? value : cfUrl;
}

/** Consecutive Cloudflare failures; trips once per page (no flapping back and forth). */
export class ServerFallback {
  failures = 0;
  tripped = false;
  private onTrip: () => void;
  constructor(onTrip: () => void = () => {}) {
    this.onTrip = onTrip;
  }
  /** A structured 503 can mean maintenance or a busy world. Respect both. */
  static isOutage(r: { network?: boolean; status?: number; json?: boolean }) {
    if (r.network) return true;
    if (!r.json) return true;
    return (r.status ?? 0) >= 500 && r.status !== 503;
  }
  note(outage: boolean, immediate = false) {
    if (this.tripped) return;
    if (!outage) {
      this.failures = 0;
      return;
    }
    if (++this.failures >= FALLBACK_AFTER || immediate) {
      this.tripped = true;
      this.onTrip();
    }
  }
}
